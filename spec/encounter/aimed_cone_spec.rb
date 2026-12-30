require 'spec_helper'
require 'rack/test'
require 'json'
require 'cgi'
require 'tmpdir'
require_relative '../../app'

# encounter_design.md → An aimed cone: cases in encounter_tests.md → An aimed cone.
RSpec.describe 'An aimed cone', type: :request do
  include Rack::Test::Methods
  def app = Sinatra::Application

  let(:tmp) { Dir.mktmpdir('aimed-cone') }
  after { FileUtils.remove_entry(tmp) if File.exist?(tmp) }

  THOUGHTS = 'Trivial Surface Thoughts'.freeze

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
      id == 'c1' ? [THOUGHTS, 'Fire Dart'].map { |n| { name: n, source: 'class:wizard' } } : []
    end
    obj
  end

  before do
    allow_any_instance_of(Sinatra::Application).to receive(:dm_host?).and_return(true)
    allow_any_instance_of(Sinatra::Application).to receive(:roll_inputs_for).and_return(dice_cap: 6, competency_modifier: nil)
    allow(Creatures).to receive(:lookup) { |cid| creature(cid) }
    Conditions.store = Conditions::Store.new({}, data_path: File.join(tmp, 'c.json'))
    Atlas.state = Atlas::State.new({}, data_path: File.join(tmp, 'atlas.json'))
    Encounter.state = Encounter::State.new({}, data_path: File.join(tmp, 'e.json'),
                                               creature_lookup: ->(id) { creature(id) })
    @caster, @goblin, @orc, @wolf = %w[c1 c2 c3 c4].map { |id| Encounter.state.add_combatant(id) }
    header 'Host', 'localhost'
  end

  let(:es) { Encounter.state }

  # Cast at +saves+: { combatant => the Successes of its Save, or [its
  # Successes, its Aces] }. +spell+: the Spell, or the key of a held cast's
  # channel (aim_key) to aim that cast again.
  def cast(saves, commit: true, successes: 3, spell: THOUGHTS)
    post '/encounter/resolve_cast', JSON.generate(
      commit: commit, spell_name: spell, spell: { name: spell },
      caster: { id: @caster[:id], dice: 4, speed: 0, successes: successes },
      targets: saves.map do |c, n|
        { id: c[:id], save: n.is_a?(Array) ? { successes: n[0], aces: n[1] } : { successes: n } }
      end
    ), 'CONTENT_TYPE' => 'application/json'
    expect(last_response.status).to eq(200), last_response.body
    JSON.parse(last_response.body)
  end

  def mana_spent = Conditions.store.instance_for('c1').state.mana_spent

  def builder
    get "/encounter/cast_builder?caster_id=#{@caster[:id]}"
    JSON.parse(CGI.unescapeHTML(last_response.body.match(/data-builder="([^"]*)"/)[1]))
  end

  def step(blob, key) = blob['steps'].find { |st| st['key'] == key }

  def save_rolls(*combatants, spell: THOUGHTS)
    get '/encounter/cast_area_rolls', caster_id: @caster[:id], spell: spell, affected: combatants.map { |c| c[:id] }
    last_response.body.scan(/data-roll-id="save-(\d+)"/).flatten.map(&:to_i)
  end

  def held = es.combatant(@caster[:id])[:concentration]

  # The key of the first held cast's channel.
  def aim_key = "channel:#{held.first[:id]}"

  describe 'the cast' do
    it 'is aimed at the creatures the Game Master names, when its caster has no Token' do
      blob = builder
      opts = step(blob, 'target')['options_map'][THOUGHTS]
      expect(opts.map { |o| o['value'] }).to eq([@goblin[:id], @orc[:id], @wolf[:id]])
      expect(step(blob, 'target')['multi_map'][THOUGHTS]).to be > 1
    end

    it 'is aimed on the Map from its caster\'s Token' do
      map = Atlas.state.add_map(name: 'Hall', width: 20, height: 20)
      Atlas.state.set_active_map(map)
      Atlas.state.place_token(map_id: map, creature_id: 'c1', x: 5, y: 5)
      opts = step(builder, 'target')['options_map'][THOUGHTS]
      expect(opts).to match([a_hash_including('value' => 'place',
                                              'place' => { 'shape' => 'cone', 'size' => 6, 'angle' => 90, 'save' => true,
                                                           'origin' => @caster[:id] })])
    end

    it 'keeps a fumble with the Save: two net failures on its own Roll' do
      cast({ @goblin => -2, @orc => 0 })
      expect(es.cast_saves(@caster[:id], THOUGHTS)).to eq(
        [{ id: @goblin[:id], outcome: 'failed_save', margin: -5, fumbled: true },
         { id: @orc[:id], outcome: 'failed_save', margin: -3 }]
      )
      expect(Sinatra::Application.new!.cast_saves_text(@caster[:id], THOUGHTS))
        .to eq('Failed: Creature c2 (by 5, fumbled), Creature c3 (by 3)')
    end

    it 'has each creature it catches roll the Save, and keeps what each rolled' do
      out = cast({ @goblin => 0, @orc => 1, @wolf => 5 })
      expect(out['targets'].map { |t| t['outcome'] }).to eq(%w[failed_save failed_save saved_negated])
      expect(out['sustain']).to include('kind' => 'concentration', 'spell_name' => THOUGHTS)
      expect(es.cast_saves(@caster[:id], THOUGHTS)).to eq(
        [{ id: @goblin[:id], outcome: 'failed_save', margin: -3 },
         { id: @orc[:id], outcome: 'failed_save', margin: -2 },
         { id: @wolf[:id], outcome: 'saved_negated', margin: 2 }]
      )
    end

    it 'keeps nothing in a preview' do
      cast({ @goblin => 0 }, commit: false)
      expect(es.concentrating_on?(@caster[:id], THOUGHTS)).to be false
    end

    it 'leaves no Zone on the Map' do
      map = Atlas.state.add_map(name: 'Hall', width: 20, height: 20)
      Atlas.state.set_active_map(map)
      Atlas.state.place_token(map_id: map, creature_id: 'c1', x: 5, y: 5)
      out = cast({ @goblin => 0 })
      expect(out).not_to include('zone')
      expect(Atlas.state.list_zones(map_id: map)).to eq([])
    end
  end

  describe 'aimed again' do
    before do
      cast({ @goblin => 0, @wolf => 5 })
      @paid = mana_spent
      es.apply_per_turn_cleanup(@caster[:id])
    end

    it 'is offered in the Cast list as its own channel, beside the Spell' do
      labels = step(builder, 'spell')['options'].to_h { |o| [o['value'], o['label']] }
      expect(labels).to include(aim_key => "#{THOUGHTS} (aim again)", THOUGHTS => THOUGHTS)
    end

    it 'asks a Save of the creatures that have not rolled one for this cast' do
      expect(save_rolls(@goblin, @orc, @wolf, @caster, spell: aim_key)).to eq([@orc[:id]])
      opts = step(builder, 'target')['options_map'][aim_key]
      expect(opts.map { |o| o['value'] }).to eq([@orc[:id]])
    end

    it 'is the turn\'s channel: no Mana, no second Concentration, the Saves added to' do
      out = cast({ @goblin => 9, @orc => 0 }, successes: 2, spell: aim_key)
      expect(out).to include('channeled' => true, 'mana_spent' => 0)
      expect(out['targets'].map { |t| [t['id'], t['outcome']] }).to eq([[@orc[:id], 'failed_save']])
      expect(out['rolled_before'].map { |s| [s['name'], s['outcome']] })
        .to eq([['Creature c2', 'failed_save'], ['Creature c4', 'saved_negated']])
      expect(mana_spent).to eq(@paid)
      entries = es.combatant(@caster[:id])[:concentration]
      expect(entries.size).to eq(1)
      expect(entries.first[:channeled_this_turn]).to be true
      expect(es.cast_saves(@caster[:id], THOUGHTS).map { |s| [s[:id], s[:outcome], s[:margin]] })
        .to eq([[@goblin[:id], 'failed_save', -3], [@wolf[:id], 'saved_negated', 2], [@orc[:id], 'failed_save', -2]])
    end

    it 'asks no second Save of a creature that left the cone and came back into it' do
      # Aimed away from the goblin, then back onto it.
      cast({ @orc => 1 }, spell: aim_key)
      es.apply_per_turn_cleanup(@caster[:id])
      expect(save_rolls(@goblin, @orc, spell: aim_key)).to eq([])
      out = cast({ @goblin => 9 }, successes: 1, spell: aim_key)
      expect(out['targets']).to eq([])
      expect(out['rolled_before'].find { |s| s['id'] == @goblin[:id] }).to include('outcome' => 'failed_save', 'margin' => -3)
      expect(es.cast_saves(@caster[:id], THOUGHTS).find { |s| s[:id] == @goblin[:id] })
        .to include(outcome: 'failed_save', margin: -3)
    end

    it 'ends at the end of a turn it was not aimed in' do
      es.apply_per_turn_cleanup(@caster[:id])
      expect(es.concentrating_on?(@caster[:id], THOUGHTS)).to be false
    end

    it 'goes on when it was' do
      cast({ @orc => 1 }, spell: aim_key)
      es.apply_per_turn_cleanup(@caster[:id])
      expect(es.concentrating_on?(@caster[:id], THOUGHTS)).to be true
    end

    # encounter_design.md → Channel a held Spell: a cast is always a cast.
    it 'cast again is a cast of its own: its Mana, its Concentration, its own Saves' do
      first = held.first[:id]
      out = cast({ @goblin => 9, @orc => 0 }, successes: 2)
      expect(out).not_to include('channeled', 'rolled_before')
      expect(mana_spent).to be > @paid
      expect(out['targets'].map { |t| [t['id'], t['outcome']] })
        .to eq([[@goblin[:id], 'saved_negated'], [@orc[:id], 'failed_save']])
      expect(held.size).to eq(2)
      expect(es.cast_saves(@caster[:id], first).map { |s| s[:id] }).to eq([@goblin[:id], @wolf[:id]])
      expect(es.cast_saves(@caster[:id], held.last[:id]).map { |s| s[:id] }).to eq([@goblin[:id], @orc[:id]])
      # The first was not aimed this turn: it ends, the new one goes on.
      es.apply_per_turn_cleanup(@caster[:id])
      expect(held.map { |e| e[:id] }).to eq([out.dig('sustain', 'id')])
    end

    it 'cannot be aimed once it has ended' do
      key = aim_key
      es.apply_per_turn_cleanup(@caster[:id])
      post '/encounter/resolve_cast', JSON.generate(
        commit: true, spell_name: key, spell: { name: key },
        caster: { id: @caster[:id], dice: 4, speed: 0, successes: 3 }, targets: []
      ), 'CONTENT_TYPE' => 'application/json'
      expect(last_response.status).to eq(422)
      expect(JSON.parse(last_response.body)['error']).to eq('that Spell is no longer held')
    end

    it 'keeps its Saves over a restart' do
      again = Encounter::State.load(data_path: File.join(tmp, 'e.json'), creature_lookup: ->(id) { creature(id) })
      expect(again.cast_saves(@caster[:id], THOUGHTS).map { |s| s[:id] }).to eq([@goblin[:id], @wolf[:id]])
    end

    it 'reads who failed and who saved, and by how much' do
      text = Sinatra::Application.new!.cast_saves_text(@caster[:id], THOUGHTS)
      expect(text).to eq('Failed: Creature c2 (by 3) · Saved: Creature c4 (by 2)')
    end
  end

  # encounter_design.md → A Critical.
  describe 'a Save that is a Critical' do
    let(:aces) { DiceResolution.config.critical_ace_threshold }
    let(:by)   { DiceResolution.config.critical_success_threshold }

    before { cast({ @goblin => [3 + by, aces], @orc => [3 + by, aces - 1], @wolf => [2 + by, aces] }) }

    it 'is made by enough, with Aces enough' do
      expect(JSON.parse(last_response.body)['targets'].map { |t| t['critical'] }).to eq([true, nil, nil])
      expect(es.cast_saves(@caster[:id], THOUGHTS)).to eq(
        [{ id: @goblin[:id], outcome: 'saved_negated', margin: by, critical: true },
         { id: @orc[:id], outcome: 'saved_negated', margin: by },
         { id: @wolf[:id], outcome: 'saved_negated', margin: by - 1 }]
      )
    end

    it 'is read in the Saves' do
      text = Sinatra::Application.new!.cast_saves_text(@caster[:id], THOUGHTS)
      expect(text).to eq("Saved: Creature c2 (by #{by}, critical), Creature c3 (by #{by}), Creature c4 (by #{by - 1})")
    end

    it 'stands when the cone is aimed again' do
      es.end_turn_for(@caster[:id]) rescue nil
      out = cast({ @goblin => 0 }, successes: 9, spell: aim_key)
      expect(out['rolled_before'].find { |s| s['id'] == @goblin[:id] }).to include('outcome' => 'saved_negated', 'critical' => true)
    end
  end

  it 'has its Active Spells pane in Combat: the Saves, Aim and End, and no Retarget' do
    es.start_combat
    es.set_phase('combat')
    es.set_acting_combatant(@caster[:id])
    es.begin_turn_for(@caster[:id])
    cast({ @goblin => 0, @wolf => 5 })
    # The page draws the acting Creature's sheet below the panel: not this spec's.
    allow(CreatureSheet).to receive(:build).and_return(nil)
    get '/encounter'
    body = last_response.body.force_encoding('UTF-8')
    pane = body[/<div class="ta-conc" data-spell-name="#{THOUGHTS}">.*?<\/form>\s*<\/div>/m]
    expect(pane).to include('Failed: Creature c2 (by 3) · Saved: Creature c4 (by 2)',
                            %(class="cr-mod-btn cb-opt ta-conc-aim" data-aim-spell="#{aim_key}"), '>Aim</button>',
                            %(name="entry_id" value="#{held.first[:id]}"), 'ta-conc-end')
    expect(pane).not_to include('ta-conc-retarget', 'ta-conc-attack', 'ta-conc-refill')
  end

  it 'leaves a Spell with no cone as it was' do
    post '/encounter/resolve_cast', JSON.generate(
      commit: true, spell_name: 'Fire Dart', spell: { name: 'Fire Dart' },
      caster: { id: @caster[:id], dice: 4, speed: 0, successes: 3 }, targets: [{ id: @goblin[:id], defense: { choice: 'none' } }]
    ), 'CONTENT_TYPE' => 'application/json'
    out = JSON.parse(last_response.body)
    expect(out).not_to include('channeled', 'rolled_before')
  end
end
