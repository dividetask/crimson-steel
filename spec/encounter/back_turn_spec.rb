require 'spec_helper'
require 'encounter'
require 'tmpdir'

# encounter_design.md → Back A Turn: the turn goes back to the Combatant whose
# turn ended last with its Main Actions, and nothing is undone.
RSpec.describe 'Encounter::State Back A Turn' do
  let(:tmpdir) { Dir.mktmpdir('enc-back') }
  let(:data_path) { File.join(tmpdir, 'encounter_data.json') }
  after { FileUtils.remove_entry(tmpdir) if File.exist?(tmpdir) }

  def creature(tier: 0)
    obj = Object.new
    obj.define_singleton_method(:tier) { tier }
    obj.define_singleton_method(:attribute_value) { |a| a == :wis ? 12 : 10 }
    obj.define_singleton_method(:ranks_for) { |_k| 4 }
    obj.define_singleton_method(:max_hit_points) { 20 }
    obj.define_singleton_method(:max_mana) { 8 }
    obj.define_singleton_method(:tags) { [] }
    obj.define_singleton_method(:name) { 'Mob' }
    obj
  end

  let(:conditions) { Hash.new { |h, k| h[k] = Conditions::Instance.new } }
  let(:rounds) { [0] }

  def build(raw = {}, creatures: Hash.new { |_h, _k| creature })
    Encounter::State.new(raw, data_path: data_path,
                              creature_lookup: ->(id) { creatures[id.to_s] },
                              conditions_for: ->(id) { conditions[id.to_s] },
                              current_timestamp_fn: -> { { day_index: 0, round_of_day: rounds[0] } },
                              round_elapsed_fn: -> { rounds[0] += 1 })
  end

  # A fight of +count+ Combatants acting in the order they were added, the
  # first one's turn started.
  def fight(count = 3, **opts)
    s = build(**opts)
    ids = (1..count).map { |n| s.add_combatant((100 + n).to_s)[:id] }
    s.start_combat
    ids.each_with_index { |id, i| s.set_initiative(id, (9 - i).to_s) }
    s.set_acting_combatant(ids.first)
    s.start_turn(ids.first)
    [s, *ids]
  end

  def start(s) = s.start_turn(s.acting_combatant_id)
  def clock(s) = [s.elapsed_time_ticks, s.round_label, rounds[0]]

  it 'has no turn to give back until one has ended' do
    s, a, = fight
    expect(s.back_turn_to).to be_nil
    expect(s.back_turn).to be_nil
    s.advance_turn
    expect(s.back_turn_to).to eq(a)
  end

  it 'gives the turn back with its Main Actions: nothing else is refilled, started again or undone' do
    s, a, b, = fight
    s.spend_combat_pool(a, 5)
    2.times { s.spend_main_action(a) }
    left = s.combat_pool_remaining(a)
    s.advance_turn
    start(s)
    s.spend_combat_pool(b, 3)
    spent = s.combat_pool_remaining(b)
    time = clock(s)

    expect(s.back_turn).to eq(a)
    expect(s.acting_combatant_id).to eq(a)
    expect(s.turn_started?(a)).to be true
    expect([s.combat_pool_remaining(a), s.main_actions_remaining(a)]).to eq([left, 2])
    expect(s.combat_pool_remaining(b)).to eq(spent)
    expect(clock(s)).to eq(time)
    expect(s.turn_returns).to eq([{ id: b, started: true }])
    expect(s.back_turn_to).to be_nil
  end

  it 'gives back only the Main Actions a Condition allows' do
    s, a, = fight
    s.advance_turn
    (conditions['101'] = build_instance).apply_named_effect('distracted', source_id: 'test')
    s.back_turn
    expect(s.main_actions_remaining(a)).to eq(1)
  end

  it 'does not end that turn a second time, and hands the turn back to who was up as they left it' do
    s, a, b, = fight
    %w[Shield Bless].each do |spell|
      s.begin_concentration(a, spell_name: spell, source: 'x', spell_tier: 1, cast_skill: 'arcana',
                               mode: 'reservoir', reservoir_reset: 'per_turn')
    end
    expect(conditions['101']).to receive(:end_turn).once.and_call_original
    s.advance_turn
    start(s)
    s.spend_combat_pool(b, 3)
    left = [s.combat_pool_remaining(b), s.main_actions_remaining(b)]
    time = clock(s)
    s.back_turn
    expect(s.channel(a, 'Shield', dice_spent: 4, reservoir_delta: 4)).not_to be_nil
    held = -> { s.combatant(a)[:concentration].to_h { |e| [e[:spell_name], e[:channeled_this_turn]] } }
    expect(held.call).to eq('Shield' => true, 'Bless' => false)

    expect(s.advance_turn).to eq(b)
    # Bless was not channeled again and is still held; neither counts as channeled next turn.
    expect(held.call).to eq('Shield' => false, 'Bless' => false)
    expect(s.turn_started?(b)).to be true
    expect([s.combat_pool_remaining(b), s.main_actions_remaining(b)]).to eq(left)
    expect(clock(s)).to eq(time)
    expect(s.turn_returns).to be_empty
    expect(s.ended_turns).to eq([a])
  end

  it 'leaves who was up waiting for Start Turn, with the Saves rolled for it, when its turn had not begun' do
    s, a, b, = fight
    s.advance_turn
    s.note_turn_save(b, 'bleeding', potency: 2)
    s.back_turn
    expect(s.turn_returns).to eq([{ id: b, started: false }])
    expect(s.advance_turn).to eq(b)
    expect(s.turn_started?(b)).to be false
    expect(s.turn_saves(b)).to eq('bleeding' => { potency: 2 })
  end

  it 'passes no time twice when the turn that ended closed the Round' do
    s, a, b, c = fight
    2.times { s.advance_turn; start(s) }
    expect(s.acting_combatant_id).to eq(c)
    s.advance_turn
    expect(clock(s)).to eq([1, 'Round 2', 1])
    start(s)
    s.spend_combat_pool(a, 2)
    left = s.combat_pool_remaining(a)

    expect(s.back_turn).to eq(c)
    expect(clock(s)).to eq([1, 'Round 2', 1])
    expect(s.advance_turn).to eq(a)
    expect(clock(s)).to eq([1, 'Round 2', 1])
    expect([s.turn_started?(a), s.combat_pool_remaining(a)]).to eq([true, left])

    # The Round goes on as any other, and that Combatant's own next turn is a new one.
    expect(s.advance_turn).to eq(b)
    start(s)
    expect(s.advance_turn).to eq(c)
    expect(s.turn_started?(c)).to be false
  end

  it 'gives a Combatant its ended turn back when its own next turn is the one waiting' do
    s = build(creatures: { '1' => creature(tier: 3), '2' => creature(tier: 0) })
    fast = s.add_combatant('1')[:id]
    slow = s.add_combatant('2')[:id]
    s.start_combat
    s.set_initiative(fast, '9')
    s.set_initiative(slow, '8')
    s.set_acting_combatant(fast)
    start(s)
    # Play on until the fast one's turn is followed by its own next turn.
    10.times do
      was = s.acting_combatant_id
      s.advance_turn
      break if was == fast && s.acting_combatant_id == fast
      start(s)
    end
    expect([s.acting_combatant_id, s.turn_started?(fast)]).to eq([fast, false])
    s.spend_combat_pool(slow, 1)
    left = s.combat_pool_remaining(fast)
    time = clock(s)

    expect(s.back_turn).to eq(fast)
    expect([s.turn_started?(fast), s.combat_pool_remaining(fast)]).to eq([true, left])
    expect(s.advance_turn).to eq(fast)
    expect(s.turn_started?(fast)).to be false
    expect(clock(s)).to eq(time)

    # Once that next turn has begun there is nothing to give back: it is acting.
    start(s)
    expect(s.back_turn_to).to be_nil
    expect(s.back_turn).to be_nil
  end

  it 'goes back one turn a press, and End Turn comes forward again through the same turns' do
    s, a, b, c = fight
    s.advance_turn
    start(s)
    s.advance_turn
    start(s)
    expect(s.back_turn).to eq(b)
    expect(s.back_turn).to eq(a)
    expect(s.back_turn).to be_nil
    expect(s.turn_returns).to eq([{ id: c, started: true }, { id: b, started: true }])
    expect(s.advance_turn).to eq(b)
    expect(s.turn_started?(b)).to be true
    expect(s.advance_turn).to eq(c)
    expect(s.turn_started?(c)).to be true
    expect(s.ended_turns).to eq([a, b])
  end

  it 'gives no turn back to the Dead' do
    s, a, = fight
    s.advance_turn
    conditions['101'].set_hit_point_damage(:major, 10_000)
    expect(s.creature_dead?(a)).to be true
    expect(s.back_turn_to).to be_nil
  end

  it 'passes over who was up when they have died or left the Combat' do
    s, _a, b, c = fight
    s.advance_turn
    start(s)
    s.back_turn
    conditions['102'].set_hit_point_damage(:major, 10_000)
    expect(s.advance_turn).to eq(c)

    s, a, b, c = fight
    s.advance_turn
    start(s)
    s.back_turn
    s.remove_combatant(b)
    expect(conditions['101']).not_to receive(:end_turn)
    expect(s.advance_turn).to eq(c)
    expect(s.ended_turns).to eq([a])
  end

  it 'lands a Rend held during the turn given back when it ends' do
    s, a, b, = fight
    s.advance_turn
    start(s)
    s.back_turn
    s.hold_rend!(a, target_id: b, damage: 3, dtype: 'physical', threshold: 0, extra_resilience: 0, bleed: 0)
    s.advance_turn
    expect(s.rend_held(a)).to be_nil
    expect(conditions['102'].state.hp_damage).not_to be_empty
  end

  it 'holds no more ended turns than Turns Kept' do
    allow(Encounter::Config).to receive(:turns_kept).and_return(2)
    s, _a, b, c = fight
    3.times { s.advance_turn; start(s) }
    expect(s.ended_turns).to eq([b, c])
  end

  it 'forgets them when a Combat starts or ends' do
    s, = fight
    s.advance_turn
    start(s)
    s.back_turn
    s.end_combat
    expect([s.ended_turns, s.turn_returns, s.back_turn_to]).to eq([[], [], nil])
    s.start_combat
    expect([s.ended_turns, s.turn_returns, s.back_turn_to]).to eq([[], [], nil])
  end

  it 'lets nobody wait once the Game Master names the Acting Combatant by hand' do
    s, a, _b, c = fight
    s.advance_turn
    start(s)
    s.back_turn
    s.set_acting_combatant(c)
    expect(s.turn_returns).to be_empty
    start(s)
    expect(s.advance_turn).to eq(a)
    expect(clock(s).first).to eq(1)
  end

  it 'counts who waits among the turns before a Combatant\'s own' do
    s = build(creatures: { '1' => creature(tier: 3), '2' => creature(tier: 3), '3' => creature(tier: 0) })
    w, g, slow = %w[1 2 3].map { |id| s.add_combatant(id)[:id] }
    s.start_combat
    [w, g, slow].each_with_index { |id, i| s.set_initiative(id, (9 - i).to_s) }
    s.set_acting_combatant(w)
    start(s)
    # On to the turn with which G closes the Round.
    10.times do
      break if s.acting_combatant_id == g && s.time_tick == s.time_ticks_per_round
      s.advance_turn
      start(s)
    end
    s.advance_turn
    expect([s.acting_combatant_id, s.round_label]).to eq([w, 'Round 2 0/2'])
    start(s)
    expect(s.back_turn).to eq(g)
    expect(s.turns_before(w)).to eq([g])
    expect(s.turns_before(slow)).to eq([g, w, g])
    expect(s.turns_before(g)).to eq([])
  end

  it 'is saved with the Combat State' do
    s, a, b, c = fight
    s.advance_turn
    start(s)
    s.advance_turn
    s.back_turn
    saved = build(JSON.parse(File.read(data_path)))
    expect([saved.acting_combatant_id, saved.ended_turns, saved.turn_returns]).to eq([b, [a], [{ id: c, started: false }]])
    expect(saved.advance_turn).to eq(c)
    expect(saved.turn_started?(c)).to be false
  end
end
