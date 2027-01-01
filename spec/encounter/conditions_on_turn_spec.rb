require 'spec_helper'
require 'encounter'
require 'tmpdir'

# encounter_design.md → Conditions on a turn (cases in encounter_tests.md).
RSpec.describe 'Conditions on a turn' do
  # End Turn, then the DM's Start Turn for whoever is next.
  def next_turn(state)
    state.advance_turn.tap { |id| state.start_turn(id) if id }
  end

  let(:tmpdir) { Dir.mktmpdir('enc-cond-turn') }
  let(:data_path) { File.join(tmpdir, 'encounter_data.json') }
  let(:conditions) { Hash.new { |h, k| h[k] = build_instance } }
  let(:creatures) { Hash.new { |h, k| h[k] = creature } }
  after { FileUtils.remove_entry(tmpdir) if File.exist?(tmpdir) }

  def creature(tier: 0, max_hp: 20, abilities: [])
    obj = Object.new
    obj.define_singleton_method(:tier) { tier }
    obj.define_singleton_method(:attribute_value) { |_a| 10 }
    obj.define_singleton_method(:ranks_for) { |_k| 4 }
    obj.define_singleton_method(:max_hit_points) { max_hp }
    obj.define_singleton_method(:max_mana) { 8 }
    obj.define_singleton_method(:tags) { [] }
    obj.define_singleton_method(:name) { 'Mob' }
    obj.define_singleton_method(:has_ability) { |n| abilities.include?(n.to_s) }
    obj
  end

  def state
    Encounter::State.new({}, data_path: data_path,
                         creature_lookup: ->(id) { creatures[id.to_s] },
                         conditions_for: ->(id) { conditions[id.to_s] },
                         current_timestamp_fn: -> { { day_index: 0, round_of_day: 0 } })
  end

  # Three one-turn Combatants in Combat, acting in the order a, b, c; a's turn
  # has begun.
  def three
    s = state
    list = %w[1 2 3].map { |id| s.add_combatant(id) }
    s.start_combat
    s.reroll_initiative(prerolled_initiatives: list.map { |c| c[:id] }.zip(%w[9 8 7]).to_h)
    a = list.first[:id]
    s.set_acting_combatant(a)
    s.begin_turn_for(a)
    [s, *list.map { |c| c[:id] }]
  end

  describe 'the Main Actions a turn grants' do
    it 'is two, with a full round attack, for a Combatant under no Condition' do
      s, _a, b, = three
      next_turn(s)
      expect(s.acting_combatant_id).to eq(b)
      expect(s.main_actions_remaining(b)).to eq(2)
      expect(s.combatant(b)[:weapon_attacks_only]).to be(true)
    end

    it 'is one, with no full round attack, while distracted' do
      s, _a, b, = three
      s.add_condition(b, 'distracted')
      next_turn(s)
      expect(s.main_actions_remaining(b)).to eq(1)
      expect(s.combatant(b)[:weapon_attacks_only]).to be(false)
    end

    it 'is none while stunned: the turn comes up with an empty Combat Pool' do
      s, _a, b, = three
      full = s.get_combat_pool(b)
      s.add_condition(b, 'stunned')
      expect(full).to be_positive
      expect(next_turn(s)).to eq(b) # not passed over
      expect(s.main_actions_remaining(b)).to eq(0)
      expect(s.combatant(b)[:weapon_attacks_only]).to be(false)
      expect(s.get_combat_pool(b)).to eq(0)
    end
  end

  describe 'a Condition timed in turns' do
    it 'costs a one-turn stun exactly one turn' do
      s, a, b, c = three
      s.add_condition(b, 'stunned', turns: 1)
      next_turn(s)
      expect(s.main_actions_remaining(b)).to eq(0)
      expect(next_turn(s)).to eq(c)
      expect(conditions['2'].active_effect_names).to eq([])
      expect(next_turn(s)).to eq(a)
      expect(next_turn(s)).to eq(b)
      expect(s.main_actions_remaining(b)).to eq(2)
    end

    it 'does not count the turn the Combatant is in the middle of' do
      s, a, = three
      s.add_condition(a, 'stunned', turns: 1)
      expect(conditions['1'].active_conditions).to eq([{ name: 'stunned', turns_left: 2 }])
      next_turn(s) # a's current turn ends: one left
      expect(conditions['1'].active_conditions).to eq([{ name: 'stunned', turns_left: 1 }])
    end

    it 'leaves a Condition laid without a turn count until it is removed' do
      s, _a, b, = three
      s.add_condition(b, 'prone')
      6.times { next_turn(s) }
      expect(conditions['2'].active_effect_names).to eq(['prone'])
      s.remove_condition(b, 'prone')
      expect(conditions['2'].active_effect_names).to eq([])
    end
  end

  describe 'Burning' do
    it 'deals N fire damage, +1 as all fire damage, at the start of the turn' do
      s, _a, b, = three
      s.add_condition(b, 'burning', amount: 3)
      next_turn(s)
      expect(conditions['2'].state.hp_damage).to eq(moderate: 4)
      next_turn(s)
      next_turn(s)
      next_turn(s) # b again
      expect(conditions['2'].state.hp_damage).to eq(moderate: 8)
    end

    it 'keeps a regenerating Creature from mending' do
      creatures['2'] = creature(abilities: %w[regeneration])
      s, _a, b, = three
      conditions['2'].state.hp_damage = { minor: 5 }
      s.add_condition(b, 'burning', amount: 3)
      next_turn(s)
      expect(conditions['2'].state.hp_damage).to eq(minor: 5, moderate: 4)
    end
  end

  describe 'Shock' do
    it 'takes its dice from the pool the turn starts with, and is spent' do
      s, _a, b, = three
      pool = s.get_combat_pool(b)
      conditions['2'].state.shock = 3
      next_turn(s)
      expect(s.combat_pool_remaining(b)).to eq(pool - 3)
      expect(conditions['2'].state.shock).to eq(0)
      3.times { next_turn(s) } # b again
      expect(s.combat_pool_remaining(b)).to eq(pool)
    end

    it 'keeps what the pool could not cover for the next turn' do
      s, _a, b, = three
      pool = s.get_combat_pool(b)
      conditions['2'].state.shock = pool + 2
      next_turn(s)
      expect(s.combat_pool_remaining(b)).to eq(0)
      expect(conditions['2'].state.shock).to eq(2)
      3.times { next_turn(s) }
      expect(s.combat_pool_remaining(b)).to eq(pool - 2)
      expect(conditions['2'].state.shock).to eq(0)
    end
  end

  describe 'the Acid Counter' do
    it 'halves at the start of the turn and deals what is left as Minor damage' do
      s, _a, _b, = three
      conditions['2'].state.acid_counter = 7
      next_turn(s)
      expect(conditions['2'].state.acid_counter).to eq(3)
      expect(conditions['2'].state.hp_damage).to eq(minor: 3)
      3.times { next_turn(s) } # b again
      expect(conditions['2'].state.acid_counter).to eq(1)
      expect(conditions['2'].state.hp_damage).to eq(minor: 4)
      3.times { next_turn(s) }
      expect(conditions['2'].state.acid_counter).to eq(0)
      expect(conditions['2'].state.hp_damage).to eq(minor: 4)
    end

    it 'keeps a regenerating Creature from mending' do
      creatures['2'] = creature(abilities: %w[regeneration])
      s, _a, _b, = three
      conditions['2'].state.acid_counter = 6
      next_turn(s)
      expect(conditions['2'].state.hp_damage).to eq(minor: 3)
    end

    it 'leaves the other Combatants alone' do
      s, = three
      conditions['2'].state.acid_counter = 6
      next_turn(s)
      expect(conditions['1'].state.hp_damage).to eq({})
      expect(conditions['3'].state.hp_damage).to eq({})
    end
  end

  describe 'Regeneration' do
    it 'mends 1 Minor a turn at Tier 0 (Tier 0 counts as 0.5)' do
      creatures['2'] = creature(tier: 0, abilities: %w[regeneration])
      s, _a, b, = three
      conditions['2'].state.hp_damage = { minor: 5 }
      next_turn(s)
      expect(s.acting_combatant_id).to eq(b)
      expect(conditions['2'].state.hp_damage).to eq(minor: 4)
    end

    it 'mends Tier + 1 Minor a turn' do
      creatures['1'] = creature(tier: 2, abilities: %w[regeneration])
      s = state
      id = s.add_combatant('1')[:id]
      conditions['1'].state.hp_damage = { minor: 5 }
      s.begin_turn_for(id)
      expect(conditions['1'].state.hp_damage).to eq(minor: 2)
    end
  end

  describe 'the turn of a Creature that cannot act' do
    it 'is still its turn, and counts for the Condition holding it' do
      s, a, b, c = three
      s.add_condition(b, 'paralyzed', turns: 1)
      expect(next_turn(s)).to eq(b)
      expect(s.creature_can_act?(b)).to be(false)
      expect(next_turn(s)).to eq(c)
      expect(conditions['2'].active_effect_names).to eq([])
      expect(next_turn(s)).to eq(a)
      expect(next_turn(s)).to eq(b)
    end

    it 'is the Creature\'s own after all when the upkeep frees it, and the upkeep runs once' do
      creatures['2'] = creature(abilities: %w[regeneration])
      s, _a, b, = three
      conditions['2'].state.hp_damage = { minor: 20 } # Dying: at its 20 Hit Points
      expect(s.creature_can_act?(b)).to be(false)
      expect(next_turn(s)).to eq(b)
      expect(conditions['2'].state.hp_damage).to eq(minor: 19)
      expect(s.main_actions_remaining(b)).to eq(2)
    end

    # conditions_design.md → Attributes at zero. The stub Creature's Charisma is 10.
    it 'comes to a Combatant whose Charisma is at zero: unconscious, not dead' do
      s, _a, b, = three
      conditions['2'].state.ability_damage = { major: { cha: 10 } }
      expect(s.creature_zero_effects(b)).to eq([{ attribute: :cha, effects: ['unconscious'] }])
      expect(s.creature_can_act?(b)).to be(false)
      expect(s.creature_can_react?(b)).to be(false)
      expect(s.creature_dead?(b)).to be(false)
      expect(next_turn(s)).to eq(b)

      conditions['2'].state.ability_damage = { major: { cha: 9 } }
      expect(s.creature_zero_effects(b)).to eq([])
      expect(s.creature_can_act?(b)).to be(true)
    end

    it 'does not read a Creature with no toxicity as dead of it' do
      weak = creature
      weak.define_singleton_method(:attribute_value) { |_a| 1 } # Charisma 1 at Tier 0
      creatures['2'] = weak
      s, _a, b, = three
      expect(s.creature_dead?(b)).to be(false)
      expect(s.creature_can_act?(b)).to be(true)
    end

    it 'gives the Dead no upkeep' do
      s, _a, b, c = three
      conditions['2'].state.hp_damage = { major: 40 }
      s.add_condition(b, 'burning', amount: 3)
      expect(s.creature_dead?(b)).to be(true)
      expect(next_turn(s)).to eq(c)
      expect(conditions['2'].state.hp_damage).to eq(major: 40)
    end
  end

  describe '#creature_can_react?' do
    it 'is closed by distracted, which still lets the Combatant act' do
      s, _a, b, = three
      expect(s.creature_can_react?(b)).to be(true)
      s.add_condition(b, 'distracted')
      expect(s.creature_can_react?(b)).to be(false)
      expect(s.creature_can_act?(b)).to be(true)
    end

    it 'is open to the sickened, who keep both Main Actions, and closed to the nauseated, who may only Move' do
      s, _a, b, = three
      s.add_condition(b, 'sickened')
      expect([s.creature_can_react?(b), s.main_actions_for('2'), s.move_only?(b)]).to eq([true, 2, false])
      expect(conditions['2'].state.effects.map { |e| [e[:bonus_type].to_s, e[:amount]] }).to eq([['Circumstance', -1]])
      s.add_condition(b, 'nauseated')
      expect([s.creature_can_react?(b), s.main_actions_for('2'), s.move_only?(b)]).to eq([false, 1, true])
    end

    it 'is closed to a Combatant that cannot act' do
      s, _a, b, = three
      s.add_condition(b, 'paralyzed')
      expect(s.creature_can_act?(b)).to be(false)
      expect(s.creature_can_react?(b)).to be(false)
    end
  end

  describe '#add_condition / #remove_condition' do
    it 'replaces a Condition the DM lays twice' do
      s, _a, b, = three
      expect(s.add_condition(b, 'burning', amount: 3)).to be(true)
      expect(s.add_condition(b, 'burning', amount: 5)).to be(true)
      expect(conditions['2'].burning_amount).to eq(5)
      expect(conditions['2'].state.named_effect_mechanics.map { |m| m[:source_id] }).to eq(['dm:burning:0'])
    end

    it 'refuses a name the catalog does not hold' do
      s, _a, b, = three
      expect(s.add_condition(b, 'not_a_condition')).to be(false)
      expect(s.add_condition(999, 'prone')).to be(false)
      expect(conditions['2'].active_effect_names).to eq([])
    end

    it 'removes a Condition whatever laid it' do
      s, _a, b, = three
      conditions['2'].apply_named_effect('stunned', source_id: 'spell:x:stunned', turns: 3)
      expect(s.remove_condition(b, 'stunned')).to be(true)
      expect(conditions['2'].active_effect_names).to eq([])
    end
  end

  describe 'Conditions from a Save (resolve_cast_payload)' do
    def cast(s, caster, target, save:, fail: nil, success: nil)
      s.resolve_cast_payload(
        caster: { id: caster, dice: 2, speed: 1, successes: 2 },
        spell:  { name: 'Daze', tier: 1, mana_cost: 0 },
        targets: [{ id: target, effects: [], save: save,
                    fail_conditions: fail, success_conditions: success }.compact]
      )
    end

    let(:stun) { [{ kind: 'effect', name: 'stunned', duration: '1 turn' }] }

    it 'lays the fail Conditions on a target that fails, timed in its own turns' do
      s, a, b, = three
      out = cast(s, a, b, save: { successes: 0, on_success: 'negated' }, fail: stun)
      expect(out[:targets].first[:outcome]).to eq('failed_save')
      expect(out[:targets].first[:applied]).to include(kind: 'effect', name: 'stunned', turns: 1)
      expect(conditions['2'].active_conditions).to eq([{ name: 'stunned', turns_left: 1 }])
    end

    it 'lays nothing on a target that saves' do
      s, a, b, = three
      cast(s, a, b, save: { successes: 5, on_success: 'negated' }, fail: stun)
      expect(conditions['2'].active_effect_names).to eq([])
    end

    it 'lays every Condition a list outcome names' do
      s, a, b, = three
      both = stun + [{ kind: 'effect', name: 'prone' }]
      cast(s, a, b, save: { successes: 0, on_success: 'negated' }, fail: both)
      expect(conditions['2'].active_conditions).to contain_exactly(
        { name: 'stunned', turns_left: 1 }, { name: 'prone', turns_left: nil }
      )
    end

    it 'lays the success Conditions on a target that saves' do
      s, a, b, = three
      dazzle = [{ kind: 'effect', name: 'dazzled', duration: '2 turns' }]
      cast(s, a, b, save: { successes: 5, on_success: 'negated' }, fail: stun, success: dazzle)
      expect(conditions['2'].active_conditions).to eq([{ name: 'dazzled', turns_left: 2 }])
    end

    it 'counts a duration in minutes as 10 Rounds a minute' do
      s, a, b, = three
      held = [{ kind: 'effect', name: 'held', duration: 'rank minutes' }]
      cast(s, a, b, save: { successes: 0, on_success: 'negated' }, fail: held)
      expect(conditions['2'].active_conditions).to eq([{ name: 'held', turns_left: 40 }])
    end

    it 'gives an open-ended duration no turn count' do
      s, a, b, = three
      held = [{ kind: 'effect', name: 'held', duration: 'until removed' }]
      cast(s, a, b, save: { successes: 0, on_success: 'negated' }, fail: held)
      expect(conditions['2'].active_conditions).to eq([{ name: 'held', turns_left: nil }])
    end

    it 'previews the Condition without laying it' do
      s, a, b, = three
      out = s.resolve_cast_payload(
        commit: false,
        caster: { id: a, dice: 2, speed: 1, successes: 2 },
        spell:  { name: 'Daze', tier: 1, mana_cost: 0 },
        targets: [{ id: b, effects: [], save: { successes: 0, on_success: 'negated' }, fail_conditions: stun }]
      )
      expect(out[:targets].first[:applied]).to include(kind: 'effect', name: 'stunned', turns: 1)
      expect(conditions['2'].active_effect_names).to eq([])
    end
  end
end
