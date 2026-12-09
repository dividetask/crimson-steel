require 'spec_helper'
require 'rack/test'
require 'json'
require 'cgi'
require 'tmpdir'
require_relative '../../app'

# encounter_design.md → A Reaction Spell: cases in encounter_tests.md → A Reaction Spell.
RSpec.describe 'A Reaction Spell', type: :request do
  include Rack::Test::Methods
  def app = Sinatra::Application

  let(:tmp) { Dir.mktmpdir('reaction-spell') }
  after { FileUtils.remove_entry(tmp) if File.exist?(tmp) }

  REACTION_GLAMOUR = 'Faint Glamour'.freeze
  REACTION_GRASP   = 'Trivial Grasp'.freeze
  REACTION_KNOWN   = [REACTION_GLAMOUR, REACTION_GRASP, 'Fire Dart', 'Divine Favor', 'Lesser Healing Word', 'Timely Inspiration'].freeze

  def creature(id)
    id = id.to_s
    obj = Object.new
    obj.define_singleton_method(:id) { id }
    obj.define_singleton_method(:tier) { 1 }
    obj.define_singleton_method(:total_level) { 4 }
    obj.define_singleton_method(:attribute_value) { |_a| 14 }
    obj.define_singleton_method(:ranks_for) { |_k| 3 }
    obj.define_singleton_method(:trained_skills) { [] }
    obj.define_singleton_method(:max_mana) { 50 }
    obj.define_singleton_method(:max_hit_points) { 30 }
    obj.define_singleton_method(:tags) { [] }
    obj.define_singleton_method(:name) { "Creature #{id}" }
    obj.define_singleton_method(:granted_abilities) do
      id == 'c1' ? REACTION_KNOWN.map { |n| { name: n, source: 'class:bard' } } : []
    end
    obj
  end

  before do
    allow_any_instance_of(Sinatra::Application).to receive(:dm_host?).and_return(true)
    allow_any_instance_of(Sinatra::Application).to receive(:roll_inputs_for).and_return(dice_cap: 6, competency_modifier: nil)
    allow(Creatures).to receive(:lookup) { |cid| creature(cid) }
    Conditions.store = Conditions::Store.new({}, data_path: File.join(tmp, 'c.json'))
    Atlas.state = Atlas::State.new({}, data_path: File.join(tmp, 'atlas.json'))
    ActionFlows.instance = ActionFlows.new
    Encounter.state = Encounter::State.new({}, data_path: File.join(tmp, 'e.json'),
                                               creature_lookup: ->(id) { creature(id) })
    @bard, @orc, @wolf = %w[c1 c2 c3].map { |id| Encounter.state.add_combatant(id) }
    es.start_combat
    es.set_phase('combat')
    header 'Host', 'localhost'
  end

  let(:es) { Encounter.state }
  let(:minimum) { Encounter::Config.reaction_action_minimum }

  def acts(combatant)
    es.set_acting_combatant(combatant[:id])
    es.begin_turn_for(combatant[:id])
  end

  def builder(reaction: false)
    get "/encounter/cast_builder?caster_id=#{@bard[:id]}#{'&reaction=1' if reaction}"
    JSON.parse(CGI.unescapeHTML(last_response.body.match(/data-builder="([^"]*)"/)[1]))
  end

  def step(blob, key) = blob['steps'].find { |st| st['key'] == key }
  def spells(blob) = step(blob, 'spell')['options'].reject { |o| o['value'].to_s.end_with?('|label') }

  # The dice counts the builder offers for a Spell ("2", "Light 4", "2 dice").
  def dice_counts(blob, spell)
    step(blob, 'dice')['options_map'][spell].filter_map { |o| o['label'].to_s[/\A(?:Light |Heavy )?(\d+)/, 1]&.to_i }
  end

  def page
    # The page draws the acting Creature's sheet below the panel: not this spec's.
    allow(CreatureSheet).to receive(:build).and_return(nil)
    get '/encounter'
    expect(last_response.status).to eq(200)
    last_response.body.force_encoding('UTF-8')
  end

  def cast(name, dice:, target: @orc, commit: true)
    post '/encounter/resolve_cast', JSON.generate(
      commit: commit, spell_name: name, spell: { name: name },
      caster: { id: @bard[:id], dice: dice, speed: 0, successes: 2 },
      targets: [{ id: target[:id], save: { successes: 0 } }]
    ), 'CONTENT_TYPE' => 'application/json'
    JSON.parse(last_response.body)
  end

  describe 'in its caster\'s own Cast list' do
    before { acts(@bard) }

    it 'is marked, and rolled from the Reaction Action Minimum' do
      blob = builder
      glamour = spells(blob).find { |o| o['value'] == REACTION_GLAMOUR }
      expect(glamour['label']).to include('(reaction)')
      expect(dice_counts(blob, REACTION_GLAMOUR)).to eq((minimum..6).to_a)
      # A Spell that rolls no check costs the minimum, no more.
      expect(dice_counts(blob, REACTION_GRASP)).to eq([minimum])
      # Fire Dart is a Main Action: from the Main Action Minimum.
      expect(dice_counts(blob, 'Fire Dart').first).to eq(Encounter::Config.main_action_minimum)
    end

    it 'spends no Main Action and leaves a full round attack' do
      before_left = es.main_actions_remaining(@bard[:id])
      out = cast(REACTION_GLAMOUR, dice: minimum)
      expect(out['ok']).not_to be(false), out.inspect
      expect(es.main_actions_remaining(@bard[:id])).to eq(before_left)
      expect(es.weapon_attacks_only?(@bard[:id])).to be(true)
    end

    it 'a Bonus-action Spell spends no Main Action either; a Main-action one does' do
      before_left = es.main_actions_remaining(@bard[:id])
      cast('Divine Favor', dice: 2, target: @bard)
      expect(es.main_actions_remaining(@bard[:id])).to eq(before_left)
      cast('Fire Dart', dice: 4)
      expect(es.main_actions_remaining(@bard[:id])).to eq(before_left - 1)
      expect(es.weapon_attacks_only?(@bard[:id])).to be(false)
    end
  end

  describe 'on another Combatant\'s turn' do
    before do
      acts(@bard) # its Combat Pool is filled on its own turn
      acts(@orc)
    end

    it 'has a builder of its own, holding the Reaction Spells alone' do
      blob = builder(reaction: true)
      expect(blob['title']).to eq('Creature c1 reacts')
      # Healing Word answers a wound where the wound is resolved; Timely Inspiration, an attack on an ally.
      expect(spells(blob).map { |o| o['label'] }).to contain_exactly(REACTION_GLAMOUR, REACTION_GRASP)
      expect(dice_counts(blob, REACTION_GLAMOUR).first).to eq(minimum)
    end

    it 'is cast with its caster\'s dice and Mana, on nobody\'s Main Action' do
      pool = es.combat_pool_remaining(@bard[:id])
      mine = es.main_actions_remaining(@bard[:id])
      theirs = es.main_actions_remaining(@orc[:id])
      out = cast(REACTION_GLAMOUR, dice: 3)
      expect(out['ok']).not_to be(false), out.inspect
      expect(es.combat_pool_remaining(@bard[:id])).to eq(pool - 3)
      expect(out['mana_spent']).to be_positive
      expect(Conditions.store.instance_for('c1').state.mana_spent).to eq(out['mana_spent'])
      expect(es.main_actions_remaining(@bard[:id])).to eq(mine)
      expect(es.main_actions_remaining(@orc[:id])).to eq(theirs)
      expect(es.weapon_attacks_only?(@orc[:id])).to be(true)
    end

    it 'is refused to a caster who cannot react' do
      es.add_condition(@bard[:id], 'distracted')
      out = cast(REACTION_GLAMOUR, dice: 3)
      expect(last_response.status).to eq(422)
      expect(out['error']).to eq('Creature c1 cannot react')
    end

    it 'is offered on the acting Combatant\'s panel, one button per caster' do
      body = page
      expect(body).to include(%(data-ta-action="react:#{@bard[:id]}" title="#{REACTION_GLAMOUR}, #{REACTION_GRASP}">Creature c1 reacts</button>))
      expect(body).to include(%(class="ta-cast ta-react" data-caster-id="#{@bard[:id]}" data-reaction="1"))
      # Nobody else knows one.
      expect(body.scan(/data-ta-action="react:\d+"/).size).to eq(1)
    end

    it 'is not offered while its caster cannot react' do
      es.add_condition(@bard[:id], 'distracted')
      expect(page).not_to include('data-ta-action="react:')
    end
  end

  it 'is not among the Reactions on its caster\'s own turn' do
    acts(@bard)
    expect(page).not_to include('data-ta-action="react:')
  end
end
