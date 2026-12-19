require 'spec_helper'
require 'encounter'
require 'tmpdir'

# Damage cards on every phone (action_flow.md → Damage cards) and the DM's
# damage math (turn_action_stub.md → Attack).
RSpec.describe DamageFeed do
  let(:tmpdir)    { Dir.mktmpdir('enc-df') }
  let(:data_path) { File.join(tmpdir, 'encounter_data.json') }
  before do
    DamageFeed.reset!
    DamageFeed.namer = ->(cid) { "C#{cid}" }
  end
  after do
    DamageFeed.namer = nil
    FileUtils.remove_entry(tmpdir) if File.exist?(tmpdir)
  end

  def creature_for(tier, abilities = [])
    obj = Object.new
    obj.define_singleton_method(:granted_abilities) { abilities.map { |n| { name: n } } }
    obj.define_singleton_method(:tier) { tier }
    obj.define_singleton_method(:attribute_value) { |_a| 10 }
    obj.define_singleton_method(:ranks_for) { |_k| 4 }
    obj.define_singleton_method(:max_hit_points) { 40 }
    obj.define_singleton_method(:max_mana) { 8 }
    obj.define_singleton_method(:tags) { ['player_character'] }
    obj.define_singleton_method(:name) { 't' }
    obj
  end

  let(:conds) { Hash.new { |h, k| h[k] = Conditions::Instance.new(catalog: Conditions::Catalog.load) } }

  def build(tiers, abilities = {})
    Encounter::State.new({}, data_path: data_path,
                         creature_lookup: ->(id) { (t = tiers[id.to_s]) && creature_for(t, abilities.fetch(id.to_s, [])) },
                         conditions_for: ->(id) { conds[id.to_s] },
                         current_timestamp_fn: -> { { day_index: 0, round_of_day: 0 } },
                         rounds_per_day: 10_000)
  end

  def attack(s, atk, dfn, successes:, commit:, weapon: nil)
    s.resolve_attack_payload(
      target_id: dfn[:id], damage_bonus: 0, weapon: weapon,
      attacker: { id: atk[:id], dice: 6, speed: 0, successes: successes },
      defense: { choice: 'none' }, allies: [], commit: commit)
  end

  it 'a committed hit makes one event: who, how much, to whom, and its Bleed' do
    s = build('1' => 1, '2' => 1)
    atk = s.add_combatant('1'); dfn = s.add_combatant('2')
    attack(s, atk, dfn, successes: 4, commit: true,
           weapon: { base_damage: 3, damage_types: ['slashing'], bleed: 2 })
    ev = DamageFeed.recent
    expect(ev.size).to eq(1)
    expect(ev[0]).to include(by: "C#{atk[:id]}", target: "C#{dfn[:id]}", target_id: dfn[:id])
    expect(ev[0][:damage]).to eq([{ amount: 7, type: 'slashing' }])
    expect(ev[0][:afflictions]).to eq(['Bleed 9'])
  end

  it 'a hit that deals no physical damage opens no wound: Bleed 0, and the reckoning says how Bleed is reached' do
    s = build('1' => 1, '2' => 1)
    atk = s.add_combatant('1'); dfn = s.add_combatant('2')
    res = attack(s, atk, dfn, successes: 4, commit: false,
                 weapon: { base_damage: 3, damage_types: ['slashing'], bleed: 2 })
    expect([res[:bleed], res[:damage_math][:bleed]]).to eq([9, { weapon: 2, damage: 7 }])
    allow(s).to receive(:defender_reduction).and_return(50)
    res = attack(s, atk, dfn, successes: 4, commit: false,
                 weapon: { base_damage: 3, damage_types: ['slashing'], bleed: 2 })
    expect([res[:damage], res[:bleed]]).to eq([0, 0])
  end

  it 'an Undead target never bleeds, and the reckoning names the Ability' do
    s = build({ '1' => 1, '2' => 1 }, { '2' => ['undead_traits'] })
    atk = s.add_combatant('1'); dfn = s.add_combatant('2')
    res = attack(s, atk, dfn, successes: 4, commit: true,
                 weapon: { base_damage: 3, damage_types: ['slashing'], bleed: 2 })
    expect([res[:damage], res[:bleed]]).to eq([7, 0])
    expect(res[:damage_math][:bleed]).to include(immune: 'undead_traits')
    expect(conds[dfn[:creature_id].to_s].state.afflictions).not_to have_key('bleeding')
  end

  it 'names the bonus damage: Competency and Guidance' do
    s = build('1' => 1, '2' => 1)
    atk = s.add_combatant('1'); dfn = s.add_combatant('2')
    res = attack(s, atk, dfn, successes: 3, commit: false,
                 weapon: { base_damage: 3, bonus_damage: 3, bonus_parts: { 'competency' => 2, 'guidance' => 1 },
                           damage_types: ['slashing'] })
    expect(res[:damage_math]).to include(bonus: 3, bonus_parts: { 'competency' => 2, 'guidance' => 1 })
  end

  it 'a preview, a miss or no damage makes none' do
    s = build('1' => 1, '2' => 1)
    atk = s.add_combatant('1'); dfn = s.add_combatant('2')
    attack(s, atk, dfn, successes: 4, commit: false)
    attack(s, atk, dfn, successes: 0, commit: true)
    expect(DamageFeed.recent).to be_empty
  end

  it 'spell damage is dealt by its caster' do
    s = build('1' => 1, '2' => 1)
    caster = s.add_combatant('1'); tgt = s.add_combatant('2')
    s.resolve_cast_payload(
      caster: { id: caster[:id], dice: 3, speed: 0, successes: 3 },
      spell:  { name: 'Bolt', tier: 1, mana_cost: 0 },
      targets: [{ id: tgt[:id], effects: [{ kind: 'damage', amount: 5, damage_type: 'fire', threshold: 0 }] }],
      commit: true)
    ev = DamageFeed.recent
    expect(ev.map { |e| [e[:by], e[:target], e[:damage]] })
      .to eq([["C#{caster[:id]}", "C#{tgt[:id]}", [{ amount: 6, type: 'fire' }]]]) # fire adds 1 per hit
  end

  it 'events older than an hour are gone' do
    s = build('1' => 1, '2' => 1)
    atk = s.add_combatant('1'); dfn = s.add_combatant('2')
    attack(s, atk, dfn, successes: 4, commit: true)
    expect(DamageFeed.recent(Time.now + 61)).not_to be_empty
    expect(DamageFeed.recent(Time.now + 3601)).to be_empty
  end

  it 'the attack result carries the damage math' do
    s = build('1' => 1, '3' => 3)
    atk = s.add_combatant('1'); dfn = s.add_combatant('3')
    out = attack(s, atk, dfn, successes: 9, commit: false,
                 weapon: { base_damage: 6, bonus_damage: 2, damage_types: ['slashing'] })
    expect(out[:damage_math]).to include(base: 6, bonus: 2, successes: 9, inherent_dr: 10,
                                         passive_dr: 0, reaction_dr: 0, computed: 7)
    expect(out[:damage]).to eq(7)
  end
end
