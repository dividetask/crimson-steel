require 'spec_helper'
require 'rack/test'
require 'json'
require 'cgi'
require 'tmpdir'
require_relative '../../app'

# Standard Spiritual Weapon / Shield grant free attacks and blocks each round
# (spells.yaml free_attacks / free_blocks). The app uses a free one first: its
# dice cost no Combat Pool, a free attack takes no Main Action, and the free
# count shows on the Spell's button and badge.
RSpec.describe 'Spiritual free attacks and blocks', type: :request do
  include Rack::Test::Methods
  def app = Sinatra::Application

  let(:tmp) { Dir.mktmpdir('sw-free') }
  after { FileUtils.remove_entry(tmp) if File.exist?(tmp) }

  def creature(spells:)
    obj = Object.new
    obj.define_singleton_method(:tier) { 2 }
    obj.define_singleton_method(:total_level) { 3 }
    obj.define_singleton_method(:attribute_value) { |_a| 14 }
    obj.define_singleton_method(:ranks_for) { |_k| 4 }
    obj.define_singleton_method(:trained_skills) { [] }
    obj.define_singleton_method(:max_mana) { 8 }
    obj.define_singleton_method(:max_hit_points) { 30 }
    obj.define_singleton_method(:tags) { ['player_character'] }
    obj.define_singleton_method(:name) { spells ? 'Cleric' : 'Goblin' }
    obj.define_singleton_method(:granted_abilities) do
      spells ? [{ name: 'Spiritual Weapon', source: 'class:cleric' }] : []
    end
    obj
  end

  before do
    allow_any_instance_of(Sinatra::Application).to receive(:dm_host?).and_return(true)
    allow(Creatures).to receive(:lookup) { |cid| creature(spells: cid.to_s == '1') }
    Conditions.store = Conditions::Store.new({}, data_path: File.join(tmp, 'c.json'))
    cat = Conditions::Catalog.load
    @cond = Hash.new { |h, k| h[k] = Conditions::Instance.new(catalog: cat) }
    Encounter.state = Encounter::State.new(
      {}, data_path: File.join(tmp, 'e.json'),
      creature_lookup: ->(id) { creature(spells: id.to_s == '1') },
      conditions_for: ->(cid) { @cond[cid] }
    )
    @caster = Encounter.state.add_combatant('1')
    @target = Encounter.state.add_combatant('2')
    header 'Host', 'localhost'
  end

  def builder_blob(body)
    JSON.parse(CGI.unescapeHTML(body.match(/data-builder="([^"]*)"/)[1]))
  end

  # Conjure the weapon (mirrors a committed cast): fill the Reservoir + flag.
  def conjure!(name = 'Standard Spiritual Weapon')
    Encounter.state.send(:begin_concentration, @caster[:id], spell_name: name,
                         source: 'x', spell_tier: 2, cast_skill: 'invocation',
                         mode: 'auto', reservoir_reset: 'persistent', initial_reservoir: 4)
  end

  def strike!(dice)
    post '/encounter/resolve_attack', JSON.generate(
      weapon_type: 'spiritual_weapon', active_spell_name: 'Standard Spiritual Weapon',
      target_id: @target[:id],
      attacker: { id: @caster[:id], dice: dice, speed: 0, successes: 1 },
      defense: { choice: 'none' }, commit: true
    ), 'CONTENT_TYPE' => 'application/json', 'REMOTE_ADDR' => '127.0.0.1'
    expect(last_response.status).to eq(200)
  end

  def spent = Encounter.state.combatant(@caster[:id])[:combat_pool_spent].to_i

  it 'reads one light free attack a turn from Standard Spiritual Weapon' do
    helper = Sinatra::Application.new!
    expect(helper.send(:spell_free_spec, 'Standard Spiritual Weapon', :attack)).to eq('per_turn' => 1, 'kind' => 'light')
    expect(helper.send(:spell_free_spec, 'Lesser Spiritual Weapon', :attack)).to be_nil
    expect(helper.send(:spell_free_spec, 'Superior Spiritual Shield', :block)).to eq('per_round' => 'all', 'kind' => 'heavy')
  end

  it 'uses the free attack first: its 4 dice cost nothing, the rest come from the pool' do
    conjure!
    strike!(6)
    expect(spent).to eq(2)
    strike!(5)                       # the free attack is used up this round
    expect(spent).to eq(7)
  end

  # encounter_tests.md → A free attack is a Free action.
  it 'leaves a full round attack standing; a strike made as a Main Action ends it' do
    conjure!
    Encounter.state.begin_turn_for(@caster[:id])
    mine = -> { Encounter.state.combatant(@caster[:id]) }
    expect(mine.call).to include(main_actions_remaining: 2, weapon_attacks_only: true)
    strike!(4)
    expect(mine.call).to include(main_actions_remaining: 2, weapon_attacks_only: true)
    strike!(4)
    expect(mine.call).to include(main_actions_remaining: 1, weapon_attacks_only: false)
  end

  it 'shows the free attack on the Spell and in the strike builder' do
    conjure!
    get "/encounter/active_spells_builder?attacker_id=#{@caster[:id]}"
    blob = JSON.parse(CGI.unescapeHTML(last_response.body.match(/data-builder="([^"]*)"/)[1]))
    action = blob['steps'].find { |s| s['key'] == 'action' }
    expect(action['options'].map { |o| o['summary'] }.compact.join(' ')).to include('(4 free)')
    helper = Sinatra::Application.new!
    expect(helper.send(:free_uses_note, @caster[:id], 'Standard Spiritual Weapon', :attack)).to eq(' · 1 free')
    strike!(4)
    expect(helper.send(:free_uses_note, @caster[:id], 'Standard Spiritual Weapon', :attack)).to eq('')
  end

  # Author, 2026-12-17: free attacks are counted per the caster's turn.
  it "gives the free attack back on the caster's next turn, in the same round too" do
    conjure!
    helper = Sinatra::Application.new!
    strike!(4)
    expect(helper.send(:free_uses_left, @caster[:id], 'Standard Spiritual Weapon', :attack)).to eq(0)
    Encounter.state.instance_variable_set(:@time_tick, Encounter.state.time_tick.to_i + 1)
    expect(helper.send(:free_uses_left, @caster[:id], 'Standard Spiritual Weapon', :attack)).to eq(1)
  end

  # Author, 2026-12-17: the strike is activated like a channeled Spell.
  it 'lists the strike with the Spells in the Cast builder, free while a free attack is left, greyed with its reason' do
    Encounter.state.start_combat
    conjure!
    get "/encounter/cast_builder?caster_id=#{@caster[:id]}"
    spell = builder_blob(last_response.body)['steps'].find { |st| st['key'] == 'spell' }
    opt = spell['options'].find { |o| o['value'] == 'strike:Standard Spiritual Weapon' }
    expect(opt).to include('label' => 'Standard Spiritual Weapon (channel) (free)', 'strike' => 'Standard Spiritual Weapon',
                           'group' => 'tier-2')
    # Greyed with the reason the tablets give (this stand-in creature has no Dice Cap).
    expect(opt).to include('disabled' => true, 'title' => 'Dice Cap 0 is below the 4-dice minimum')
  end
end
