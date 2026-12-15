require 'spec_helper'
require 'encounter'
require 'tmpdir'

# encounter_design.md → Break Free (cases in encounter_tests.md).
RSpec.describe 'Break Free' do
  let(:tmpdir) { Dir.mktmpdir('enc-break-free') }
  let(:conditions) { Hash.new { |h, k| h[k] = build_instance } }
  let(:creatures) { Hash.new { |h, k| h[k] = creature } }
  after { FileUtils.remove_entry(tmpdir) if File.exist?(tmpdir) }

  def creature
    obj = Object.new
    obj.define_singleton_method(:tier) { 0 }
    obj.define_singleton_method(:attribute_value) { |_a| 10 }
    obj.define_singleton_method(:ranks_for) { |_k| 4 }
    obj.define_singleton_method(:max_hit_points) { 20 }
    obj.define_singleton_method(:max_mana) { 8 }
    obj.define_singleton_method(:tags) { [] }
    obj.define_singleton_method(:name) { 'Mob' }
    obj.define_singleton_method(:has_ability) { |_n| false }
    obj
  end

  # Two Combatants in Combat; a's turn has begun.
  def pair
    s = Encounter::State.new({}, data_path: File.join(tmpdir, 'encounter_data.json'),
                             creature_lookup: ->(id) { creatures[id.to_s] },
                             conditions_for: ->(id) { conditions[id.to_s] },
                             current_timestamp_fn: -> { { day_index: 0, round_of_day: 0 } })
    list = %w[1 2].map { |id| s.add_combatant(id) }
    s.start_combat
    s.reroll_initiative(prerolled_initiatives: list.map { |c| c[:id] }.zip(%w[9 8]).to_h)
    a, b = list.map { |c| c[:id] }
    s.set_acting_combatant(a)
    s.begin_turn_for(a)
    [s, a, b]
  end

  def names(creature_id) = conditions[creature_id].active_conditions.map { |c| c[:name] }

  let(:minimum) { Encounter::Config.main_action_minimum }

  it 'has nothing to break free of without such a Condition' do
    s, a, = pair
    s.add_condition(a, 'prone')
    expect(s.break_free_condition(a)).to be_nil
    pool = s.combat_pool_remaining(a)
    expect(s.break_free(a, successes: 3, dice: 5)).to eq(ok: false, error: 'nothing to break free of')
    expect(s.main_actions_remaining(a)).to eq(2)
    expect(s.combat_pool_remaining(a)).to eq(pool)
  end

  it 'frees a held Creature on Break Free Successes, as a Main Action that ends the full round attack' do
    s, a, = pair
    s.add_condition(a, 'held')
    expect(s.combatant(a)[:weapon_attacks_only]).to be(true)
    pool = s.combat_pool_remaining(a)
    expect(s.break_free(a, successes: 2, dice: 5))
      .to eq(ok: true, freed: true, condition: 'held', leaves: nil, pool_spent: 5, pool_remaining: pool - 5)
    expect(names('1')).to eq([])
    expect(s.main_actions_remaining(a)).to eq(1)
    expect(s.combatant(a)[:weapon_attacks_only]).to be(false)
  end

  it 'costs the Main Action and its dice, and changes nothing else, when the check fails' do
    s, a, = pair
    s.add_condition(a, 'held')
    pool = s.combat_pool_remaining(a)
    expect(s.break_free(a, successes: 0, dice: minimum))
      .to eq(ok: true, freed: false, condition: 'held', leaves: nil, pool_spent: minimum, pool_remaining: pool - minimum)
    expect(names('1')).to eq(['held'])
    expect(s.main_actions_remaining(a)).to eq(1)
  end

  describe 'its dice' do
    it 'cost a Combat Pool die each, and never less than the Main Action Minimum' do
      s, = pair
      expect(s.break_free_cost(minimum + 2)).to eq(minimum + 2)
      expect(s.break_free_cost(minimum)).to eq(minimum)
      expect(s.break_free_cost(minimum - 1)).to eq(minimum)
    end

    it 'are refused, spending nothing, when the Combat Pool cannot pay them' do
      s, a, = pair
      s.add_condition(a, 'held')
      pool = s.combat_pool_remaining(a)
      s.spend_combat_pool(a, pool - (minimum - 1))
      expect(s.break_free(a, successes: 2, dice: minimum)).to eq(ok: false, error: 'not enough Combat Pool')
      expect(names('1')).to eq(['held'])
      expect(s.main_actions_remaining(a)).to eq(2)
      expect(s.combat_pool_remaining(a)).to eq(minimum - 1)
    end

    it 'cost what the Game Master entered instead, when a figure is sent' do
      s, a, = pair
      s.add_condition(a, 'held')
      pool = s.combat_pool_remaining(a)
      expect(s.break_free(a, successes: 1, dice: 6, pool: 2)).to include(ok: true, pool_spent: 2, pool_remaining: pool - 2)
    end
  end

  it 'leaves a pinned Creature held, and a frozen one hampered' do
    s, a, b = pair
    s.add_condition(a, 'pinned')
    expect(s.break_free(a, successes: 2, dice: minimum)).to include(freed: true, condition: 'pinned', leaves: 'held')
    expect(names('1')).to eq(['held'])
    s.add_condition(b, 'frozen')
    s.begin_turn_for(b)
    expect(s.break_free(b, successes: 2, dice: minimum)).to include(freed: true, condition: 'frozen', leaves: 'hampered')
    expect(names('2')).to eq(['hampered'])
    expect(s.break_free_condition(b)).to be_nil
  end

  it 'gives what is left the turns the Condition still had' do
    s, _a, b = pair
    s.add_condition(b, 'pinned', turns: 3)
    s.begin_turn_for(b)
    expect(s.break_free(b, successes: 2, dice: minimum)).to include(ok: true, freed: true)
    expect(conditions['2'].active_conditions).to eq([{ name: 'held', turns_left: 3 }])
  end

  it 'breaks free first of the Condition that leaves no other action' do
    s, a, = pair
    s.add_condition(a, 'held')
    s.add_condition(a, 'pinned')
    expect(s.break_free_condition(a)[:name]).to eq('pinned')
  end

  describe 'what the Conditions lock' do
    it 'stops a held, frozen or pinned Creature moving; a hampered one still moves' do
      s, a, = pair
      expect(s.can_move?(a)).to be(true)
      %w[held frozen pinned].each do |name|
        s.add_condition(a, name)
        expect(s.can_move?(a)).to be(false)
        expect(s.apply_move(a)).to eq(ok: false, error: 'cannot move')
        s.remove_condition(a, name)
      end
      s.add_condition(a, 'hampered')
      expect(s.can_move?(a)).to be(true)
      expect(s.apply_move(a)).to include(ok: true)
    end

    it 'leaves a frozen or pinned Creature no action but Break Free, and no Reaction' do
      s, a, = pair
      s.add_condition(a, 'held')
      expect(s.break_free_only?(a)).to be(false)
      expect(s.creature_can_react?(a)).to be(true)
      %w[frozen pinned].each do |name|
        s.add_condition(a, name)
        expect(s.break_free_only?(a)).to be(true)
        expect(s.creature_can_react?(a)).to be(false)
        s.remove_condition(a, name)
      end
    end
  end
end
