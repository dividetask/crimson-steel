require 'spec_helper'
require 'encounter'
require 'tmpdir'

# encounter_design.md → Start Turn.
RSpec.describe 'Encounter::State Start Turn' do
  let(:tmpdir) { Dir.mktmpdir('enc-start') }
  let(:data_path) { File.join(tmpdir, 'encounter_data.json') }
  after { FileUtils.remove_entry(tmpdir) if File.exist?(tmpdir) }

  def creature
    obj = Object.new
    obj.define_singleton_method(:tier) { 1 }
    obj.define_singleton_method(:attribute_value) { |_a| 10 }
    obj.define_singleton_method(:ranks_for) { |_k| 4 }
    obj.define_singleton_method(:max_hit_points) { 30 }
    obj.define_singleton_method(:max_mana) { 8 }
    obj.define_singleton_method(:tags) { [] }
    obj.define_singleton_method(:name) { 'Mob' }
    obj
  end

  let(:conditions) do
    Hash.new { |h, k| h[k] = Conditions::Instance.new(catalog: Conditions::Catalog.load) }
  end

  def state(data = {})
    Encounter::State.new(data, data_path: data_path,
                         creature_lookup: ->(_id) { creature },
                         conditions_for: ->(id) { conditions[id.to_s] },
                         current_timestamp_fn: -> { { day_index: 0, round_of_day: 100 } },
                         rounds_per_day: 1000)
  end

  def two(s)
    a = s.add_combatant('101'); b = s.add_combatant('102')
    s.start_combat
    s.set_initiative(a[:id], '9'); s.set_initiative(b[:id], '7')
    [a, b]
  end

  it 'leaves a turn the DM hands over unstarted: no Combat Pool, no Main Actions' do
    s = state
    a, = two(s)
    s.set_acting_combatant(a[:id])
    expect(s.turn_started?(a[:id])).to be false
    expect(s.combat_pool_remaining(a[:id])).to eq(0)
    expect(s.main_actions_remaining(a[:id])).to eq(-1)
  end

  it 'fills the Combat Pool and grants the Main Actions when the turn is started, once' do
    s = state
    a, = two(s)
    s.set_acting_combatant(a[:id])
    expect(s.start_turn(a[:id])).to include(:cleared)
    expect(s.turn_started?(a[:id])).to be true
    expect(s.combat_pool_remaining(a[:id])).to eq(s.get_combat_pool(a[:id]))
    expect(s.main_actions_remaining(a[:id])).to eq(Encounter::State::MAIN_ACTIONS_PER_TURN)
    s.spend_combat_pool(a[:id], 2)
    expect(s.start_turn(a[:id])).to be_nil
    expect(s.combatant(a[:id])[:combat_pool_spent]).to eq(2)
  end

  it 'starts nobody\'s turn but the Acting Combatant\'s' do
    s = state
    a, b = two(s)
    s.set_acting_combatant(a[:id])
    expect(s.start_turn(b[:id])).to be_nil
    expect(s.turn_started?(a[:id])).to be false
  end

  it 'keeps a started turn started when the DM picks the same Combatant again' do
    s = state
    a, = two(s)
    s.set_acting_combatant(a[:id])
    s.start_turn(a[:id])
    s.spend_combat_pool(a[:id], 1)
    s.set_acting_combatant(a[:id])
    expect(s.turn_started?(a[:id])).to be true
  end

  describe 'stepping back to a Combatant that has acted' do
    it 'asks for no Start Turn and leaves its Combat Pool as it was' do
      s = state
      a, b = two(s)
      s.set_acting_combatant(a[:id])
      s.start_turn(a[:id])
      s.spend_combat_pool(a[:id], 1)
      expect(s.advance_turn).to eq(b[:id])
      s.set_acting_combatant(a[:id])
      expect(s.turn_started?(a[:id])).to be true
      expect(s.start_turn(a[:id])).to be_nil
      expect(s.combatant(a[:id])[:combat_pool_spent]).to eq(1)
    end

    it 'ends that turn once: the second End Turn only moves on' do
      s = state
      a, b = two(s)
      allow(s).to receive(:apply_per_turn_cleanup).and_call_original
      s.set_acting_combatant(a[:id])
      s.start_turn(a[:id])
      s.advance_turn
      s.set_acting_combatant(a[:id])
      expect(s.advance_turn).to eq(b[:id])
      expect(s).to have_received(:apply_per_turn_cleanup).with(a[:id]).once
      expect(s.turn_started?(b[:id])).to be false
    end

    it 'asks for Start Turn again on its next turn' do
      s = state
      a, b = two(s)
      s.set_acting_combatant(a[:id])
      s.start_turn(a[:id])
      s.advance_turn
      s.start_turn(b[:id])
      expect(s.advance_turn).to eq(a[:id])
      expect(s.turn_started?(a[:id])).to be false
    end

    it 'asks for Start Turn on a Combatant that has not acted yet' do
      s = state
      a, b = two(s)
      s.set_acting_combatant(a[:id])
      s.start_turn(a[:id])
      s.set_acting_combatant(b[:id])
      expect(s.turn_started?(b[:id])).to be false
    end

    it 'forgets it all when a new fight starts' do
      s = state
      a, = two(s)
      s.set_acting_combatant(a[:id])
      s.start_turn(a[:id])
      s.start_combat
      s.set_acting_combatant(a[:id])
      expect(s.turn_started?(a[:id])).to be false
    end
  end

  it 'starts a turn that is ended before it was started, then hands the next one over unstarted' do
    s = state
    a, b = two(s)
    s.set_acting_combatant(a[:id])
    s.spend_combat_pool(a[:id], 3)
    expect(s.advance_turn).to eq(b[:id])
    expect(s.combatant(a[:id])[:combat_pool_spent]).to eq(0)
    expect(s.turn_started?(b[:id])).to be false
    expect(s.combat_pool_remaining(b[:id])).to eq(0)
  end

  it 'runs the upkeep at Start Turn, not when the turn comes round' do
    s = state
    a, b = two(s)
    conditions['102'].apply_effect(target_key: 'martial', bonus_type: 'Circumstance', amount: 2,
                                   source_id: 'test:expiring', ends_on_round: 100)
    s.set_acting_combatant(a[:id])
    s.start_turn(a[:id])
    s.advance_turn
    expect(conditions['102'].state.effects.map { |e| e[:source_id] }).to eq(['test:expiring'])
    expect(s.start_turn(b[:id])[:cleared].map { |e| e[:source_id] }).to eq(['test:expiring'])
    expect(conditions['102'].state.effects).to be_empty
  end

  it 'keeps started and unstarted turns across a restart, and reads an older file as started' do
    s = state
    a, b = two(s)
    s.set_acting_combatant(a[:id])
    again = state(JSON.parse(File.read(data_path)))
    expect(again.turn_started?(a[:id])).to be false
    expect(again.turn_started?(b[:id])).to be true
    old = JSON.parse(File.read(data_path))
    old['combatants'].each { |c| c.delete('turn_started') }
    expect(state(old).turn_started?(a[:id])).to be true
  end
end
