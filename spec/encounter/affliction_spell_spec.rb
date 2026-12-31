require 'spec_helper'
require 'rack/test'
require 'json'
require 'tmpdir'
require_relative '../../app'

# abilities_design.md → Affliction Spells; encounter_design.md → Afflicting Areas.
RSpec.describe 'A Spell that inflicts an Affliction', type: :request do
  include Rack::Test::Methods
  def app = Sinatra::Application

  let(:tmp) { Dir.mktmpdir('linger') }
  after { FileUtils.remove_entry(tmp) if File.exist?(tmp) }

  def creature(id)
    id = id.to_s
    obj = Object.new
    obj.define_singleton_method(:id) { id }
    obj.define_singleton_method(:tier) { 3 }
    obj.define_singleton_method(:total_level) { 20 }
    obj.define_singleton_method(:attribute_value) { |_a| 18 }
    obj.define_singleton_method(:ranks_for) { |_k| 3 }
    obj.define_singleton_method(:trained_skills) { [] }
    obj.define_singleton_method(:max_mana) { 200 }
    obj.define_singleton_method(:max_hit_points) { 60 }
    obj.define_singleton_method(:tags) { [] }
    obj.define_singleton_method(:name) { "Creature #{id}" }
    obj.define_singleton_method(:granted_abilities) do
      id == 'l1' ? ['Poisonous Vapors', 'Poisonous Cloud', 'Deadly Cloud'].map { |n| { name: n, source: 'class:sorcerer' } } : []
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

  # Successes of each target's Constitution save, by Combatant.
  def cast(spell, saves, at: nil, commit: true, successes: 5)
    post '/encounter/resolve_cast', JSON.generate({
      commit: commit, spell_name: spell, spell: { name: spell, cast_competency: 2, cast_skill: 'arcana' },
      caster: { id: @caster[:id], dice: 6, speed: 0, successes: successes },
      targets: saves.map { |c, n| { id: c[:id], save: { successes: n } } }, placement: at
    }.compact), 'CONTENT_TYPE' => 'application/json'
    expect(last_response.status).to eq(200), last_response.body
    JSON.parse(last_response.body)
  end

  def poison(c) = Conditions.store.instance_for(c[:creature_id]).state.afflictions.transform_keys(&:to_s)['choking_death']
  def potency(c) = poison(c)&.fetch(:potency)

  # Attribute 18: Quarter Mod 4. Inherent 3, Competency 2, and twice the Spell's Tier.
  describe 'Poisonous Vapors' do
    let(:base) { (2 * 1) + 2 + 3 + 4 }

    it 'gives every bonus, Quarter Mod and the net Successes against the save' do
      cast('Poisonous Vapors', { @inside => 2 })
      expect(potency(@inside)).to eq(base + 3)
      expect(poison(@inside)[:inflicting_tier]).to eq(3)
    end

    it 'inflicts it on a made save too, at no less than its bonuses' do
      out = cast('Poisonous Vapors', { @inside => 9 })
      expect(out['targets'].first).to include('outcome' => 'afflicted')
      expect(potency(@inside)).to eq(base)
    end

    it 'adds what a save below zero lost' do
      cast('Poisonous Vapors', { @inside => -2 })
      expect(potency(@inside)).to eq(base + 7)
    end

    it 'previews the potency and inflicts nothing' do
      out = cast('Poisonous Vapors', { @inside => 2 }, commit: false)
      expect(out['targets'].first['applied']).to eq([{ 'kind' => 'affliction', 'name' => 'choking_death', 'amount' => base + 3 }])
      expect(poison(@inside)).to be_nil
    end
  end

  describe 'Poisonous Cloud' do
    let(:base) { (2 * 2) + 2 + 3 + 4 }
    let(:at) { { x: 10, y: 10 } }

    before do
      Atlas.state.place_token(map_id: @map_id, creature_id: 'l2', x: 9, y: 9)
      cast('Poisonous Cloud', { @giant => 1 }, at: at)
    end

    it 'gives nothing until the creature starts its turn in the cloud' do
      expect(poison(@giant)).to be_nil
      Encounter.state.begin_turn_for(@giant[:id])
      expect(potency(@giant)).to eq(base + 4)
      expect(Encounter.state.turn_start(@giant[:id])).to contain_exactly(include(spell: 'Poisonous Cloud', affliction: 'choking_death', amount: base + 4))
    end

    it 'adds a dose without Successes on each later turn' do
      2.times { Encounter.state.begin_turn_for(@giant[:id]) }
      expect(potency(@giant)).to eq((base + 4) + base)
    end

    it 'makes the first save of the poison on the turn after the first dose' do
      Encounter.state.start_combat
      Encounter.state.set_acting_combatant(@giant[:id])
      Encounter.state.begin_turn_for(@giant[:id])
      round = Encounter.state.current_round
      expect(poison(@giant)[:next_resolution_round]).to eq(round + 1)
    end

    it 'spares who is outside, and doses who walks in without the cast' do
      Encounter.state.begin_turn_for(@outside[:id])
      expect(poison(@outside)).to be_nil
      token = Atlas.state.list_tokens(map_id: @map_id).find { |t| t[:creature_id] == 'l3' }
      Atlas.state.move_token(token[:id], 9, 9)
      Encounter.state.begin_turn_for(@outside[:id])
      expect(potency(@outside)).to eq(base)
    end

    it 'is named on the turn panel' do
      Encounter.state.start_combat
      Encounter.state.set_phase('combat')
      Encounter.state.set_acting_combatant(@giant[:id])
      Encounter.state.begin_turn_for(@giant[:id])
      # These stand-in creatures have no sheet and no save rows for the page to draw.
      allow(CreatureSheet).to receive(:build).and_return(nil)
      Conditions.store.instance_for('l4').state.afflictions.clear
      get '/encounter'
      expect(last_response.body).to include("Started the turn in Poisonous Cloud: choking death #{base + 4}")
    end
  end

  it 'is learned by Clerics of Plague, not of other domains, and not by Druids' do
    v = Abilities.catalog.ability('Deadly Cloud')
    expect(v).to include('advanced' => true, 'domains' => ['Plague'], 'skills' => ['arcana'])
  end

  it 'shows what choking death does' do
    row = SpellDetail.view(Abilities.lookup('Deadly Cloud', axis_index: 3))[:conditions].find { |c| c[:name] == 'Choking Death' }
    expect(row[:description]).to eq('Poison. Constitution save every round. Minor Constitution damage.')
  end
end
