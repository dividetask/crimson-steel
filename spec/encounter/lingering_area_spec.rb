require 'spec_helper'
require 'rack/test'
require 'json'
require 'tmpdir'
require_relative '../../app'

# encounter_design.md → Lingering Areas (abilities_design.md → Elemental
# Ladder, Tier 3): cases in encounter_tests.md → Lingering Areas.
RSpec.describe 'A lingering Area', type: :request do
  include Rack::Test::Methods
  def app = Sinatra::Application

  let(:tmp) { Dir.mktmpdir('linger') }
  after { FileUtils.remove_entry(tmp) if File.exist?(tmp) }

  LINGER_KNOWN = ['Rain of Fire', 'Sacred Pyre', 'Firestorm'].freeze

  def creature(id)
    id = id.to_s
    obj = Object.new
    obj.define_singleton_method(:id) { id }
    obj.define_singleton_method(:tier) { id == 'l4' ? 5 : 4 }
    obj.define_singleton_method(:total_level) { 20 }
    obj.define_singleton_method(:attribute_value) { |_a| 18 }
    obj.define_singleton_method(:ranks_for) { |_k| 3 }
    obj.define_singleton_method(:trained_skills) { [] }
    obj.define_singleton_method(:max_mana) { 200 }
    obj.define_singleton_method(:max_hit_points) { 60 }
    obj.define_singleton_method(:tags) { [] }
    obj.define_singleton_method(:name) { "Creature #{id}" }
    obj.define_singleton_method(:granted_abilities) do
      id == 'l1' ? LINGER_KNOWN.map { |n| { name: n, source: 'class:sorcerer' } } : []
    end
    obj
  end

  before do
    allow_any_instance_of(Sinatra::Application).to receive(:dm_host?).and_return(true)
    allow(Creatures).to receive(:lookup) { |cid| creature(cid) }
    Atlas.state = Atlas::State.new({}, data_path: File.join(tmp, 'atlas.json'))
    @map_id = Atlas.state.add_map(name: 'Field', width: 30, height: 30)
    Atlas.state.set_active_map(@map_id)
    Conditions.store = Conditions::Store.new({}, data_path: File.join(tmp, 'c.json'))
    @round = 10
    Encounter.state = Encounter::State.new({}, data_path: File.join(tmp, 'e.json'),
                                               creature_lookup: ->(id) { creature(id) },
                                               current_timestamp_fn: -> { { day_index: 0, round_of_day: @round } },
                                               rounds_per_day: 10_000)
    @caster, @inside, @outside, @giant = %w[l1 l2 l3 l4].map { |id| Encounter.state.add_combatant(id) }
    # The area is cast on (10, 10): a 20-foot radius, 4 squares.
    Atlas.state.place_token(map_id: @map_id, creature_id: 'l1', x: 25, y: 25)
    Atlas.state.place_token(map_id: @map_id, creature_id: 'l2', x: 10, y: 10)
    Atlas.state.place_token(map_id: @map_id, creature_id: 'l3', x: 13, y: 13) # inside its square, outside its circle
    Atlas.state.place_token(map_id: @map_id, creature_id: 'l4', x: 9, y: 9)
    header 'Host', 'localhost'
  end

  def cast(spell, at: { x: 10, y: 10 })
    post '/encounter/resolve_cast', JSON.generate(
      commit: true, spell_name: spell, spell: { name: spell, cast_competency: 0 },
      caster: { id: @caster[:id], dice: 4, speed: 0, successes: 3 }, targets: [], placement: at
    ), 'CONTENT_TYPE' => 'application/json'
    expect(last_response.status).to eq(200), last_response.body
    JSON.parse(last_response.body)
  end

  def damage_on(id) = Conditions.store.instance_for(id).state.hp_damage.values.sum
  def linger_of(zone_effect) = zone_effect[:metadata]['linger']

  describe 'cast' do
    it 'keeps what Rain of Fire deals each turn with its Zone: Quarter Mod + the casting bonuses' do
      cast('Rain of Fire')
      # Quarter Mod 4 (attribute 18) + Inherent 4.
      expect(linger_of(Conditions.store.list_zone_effects.first))
        .to eq('spell' => 'Rain of Fire', 'amount' => 8, 'damage_type' => 'fire', 'caster_tier' => 4)
    end

    it 'does the same for Sacred Pyre, as radiant damage' do
      cast('Sacred Pyre')
      expect(linger_of(Conditions.store.list_zone_effects.first)).to include('spell' => 'Sacred Pyre', 'damage_type' => 'radiant')
    end

    it 'gives a second cast a Zone of its own' do
      cast('Rain of Fire')
      cast('Rain of Fire', at: { x: 20, y: 20 })
      expect(Conditions.store.list_zone_effects.length).to eq(2)
      expect(Atlas.state.list_zones(map_id: @map_id).length).to eq(2)
    end
  end

  describe 'at the start of a turn' do
    before { cast('Rain of Fire') }

    it 'deals its damage to a creature inside, with no roll and no save' do
      upkeep = Encounter.state.begin_turn_for(@inside[:id])
      expect(upkeep[:lingering]).to contain_exactly(include(spell: 'Rain of Fire', amount: 9, damage_type: 'fire'))
      expect(damage_on('l2')).to eq(9)
      expect(Encounter.state.turn_start(@inside[:id]).first).to include(spell: 'Rain of Fire', amount: 9)
    end

    it 'deals it again on each of its turns' do
      2.times { Encounter.state.begin_turn_for(@inside[:id]) }
      expect(damage_on('l2')).to eq(18)
    end

    it 'passes over a creature outside the circle, even inside its bounding square' do
      upkeep = Encounter.state.begin_turn_for(@outside[:id])
      expect(upkeep[:lingering]).to be_nil
      expect(damage_on('l3')).to eq(0)
      expect(Encounter.state.turn_start(@outside[:id])).to eq([])
    end

    it 'is reduced by Tier Mismatch like any Spell damage' do
      Encounter.state.begin_turn_for(@giant[:id])
      # One Tier above the caster: 5 less, before fire's 1 more.
      expect(damage_on('l4')).to eq(4)
    end

    it 'still deals the 1 of all fire damage when reductions leave nothing' do
      allow(Encounter.state).to receive(:defender_reduction).and_return(50)
      Encounter.state.begin_turn_for(@inside[:id])
      expect(damage_on('l2')).to eq(1)
    end

    it 'reaches a creature that cannot act, once its turn is started' do
      Encounter.state.start_combat
      Encounter.state.set_acting_combatant(@caster[:id])
      Encounter.state.add_condition(@inside[:id], 'paralyzed')
      expect(Encounter.state.advance_turn).to eq(@inside[:id])
      expect(damage_on('l2')).to eq(0)
      Encounter.state.start_turn(@inside[:id])
      expect(damage_on('l2')).to eq(9)
    end

    it 'waits for the turn to be started when the creature can act' do
      Encounter.state.start_combat
      Encounter.state.set_acting_combatant(@caster[:id])
      expect(Encounter.state.advance_turn).to eq(@inside[:id])
      expect(damage_on('l2')).to eq(0)
      Encounter.state.start_turn(@inside[:id])
      expect(damage_on('l2')).to eq(9)
    end

    it 'leaves a creature that has walked out alone' do
      token = Atlas.state.list_tokens(map_id: @map_id).find { |t| t[:creature_id] == 'l2' }
      Atlas.state.move_token(token[:id], 20, 20)
      expect(Encounter.state.begin_turn_for(@inside[:id])[:lingering]).to be_nil
    end

    it 'burns through its last Round, and no longer' do
      # Rank 3, cast in Round 10: its caster's turn ends it in Round 13.
      @round = 13
      expect(Encounter.state.begin_turn_for(@inside[:id])[:lingering]).not_to be_nil
      @round = 14
      expect(Encounter.state.begin_turn_for(@inside[:id])[:lingering]).to be_nil
    end

    it 'is named on the turn panel of the creature it burned' do
      Encounter.state.start_combat
      Encounter.state.set_phase('combat')
      Encounter.state.set_acting_combatant(@inside[:id])
      Encounter.state.begin_turn_for(@inside[:id])
      allow(CreatureSheet).to receive(:build).and_return(nil)
      get '/encounter'
      expect(last_response.status).to eq(200)
      expect(last_response.body).to include('Started the turn in Rain of Fire: 9 fire damage')
    end
  end

  describe 'a Zone past its end' do
    it 'leaves the Map when its caster takes no turn to end it' do
      cast('Rain of Fire')
      Encounter.state.start_combat
      Encounter.state.set_acting_combatant(@inside[:id])
      @round = 14
      post '/encounter/start_turn'
      expect(Conditions.store.list_zone_effects).to be_empty
      expect(Atlas.state.list_zones(map_id: @map_id)).to be_empty
    end
  end

  describe Encounter::Lingering do
    it 'reads a Token as inside by its centre, as the Map does for a cast' do
      circle = { shape: 'circle', size: 4, anchor: { x: 10, y: 10 } }
      square = { shape: 'square', size: 4, anchor: { x: 10, y: 10 } }
      expect(described_class.inside?({ x: 13, y: 10, size: 1 }, circle)).to be(true)   # centre 3.5 away
      expect(described_class.inside?({ x: 14, y: 10, size: 1 }, circle)).to be(false)  # centre 4.5 away
      expect(described_class.inside?({ x: 11, y: 11, size: 1 }, square)).to be(true)   # 1.5 from the middle
      expect(described_class.inside?({ x: 12, y: 10, size: 1 }, square)).to be(false)  # 2.5 from the middle
    end
  end
end
