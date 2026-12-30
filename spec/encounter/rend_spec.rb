require 'spec_helper'
require 'encounter'
require 'tmpdir'

# Rend (encounter_design.md → Rend; talents.yaml → Rend): a first Claw hit is
# held until the second Claw resolves, and the two land as one wound.
RSpec.describe 'Encounter — Rend' do
  let(:tmpdir)    { Dir.mktmpdir('enc-rend') }
  let(:data_path) { File.join(tmpdir, 'encounter_data.json') }
  after { FileUtils.remove_entry(tmpdir) if File.exist?(tmpdir) }

  def creature(rend: false, reduction: 0)
    obj = Object.new
    obj.define_singleton_method(:tier) { 1 }
    obj.define_singleton_method(:damage_reduction) { reduction }
    obj.define_singleton_method(:attribute_value) { |_a| 10 }
    obj.define_singleton_method(:ranks_for) { |_k| 4 }
    obj.define_singleton_method(:max_hit_points) { 200 }
    obj.define_singleton_method(:max_mana) { 8 }
    obj.define_singleton_method(:tags) { [] }
    obj.define_singleton_method(:name) { 'c' }
    obj.define_singleton_method(:has_ability) { |n| rend && n == 'Rend' }
    obj
  end

  def build(round: 5)
    @cond = {}
    @round = round
    creatures = { '1' => creature(rend: true), '2' => creature(reduction: 2) }
    Encounter::State.new({}, data_path: data_path,
                         creature_lookup: ->(id) { creatures[id.to_s] },
                         conditions_for: ->(id) { @cond[id] ||= Conditions::Instance.new },
                         current_timestamp_fn: -> { { day_index: 0, round_of_day: @round } },
                         rounds_per_day: 10_000)
  end

  let(:claw) { { base_damage: 4, threshold: 5, damage_types: ['physical'], bleed: 3 } }

  def attack(s, atk, dfn, successes:, commit:, weapon_type: 'Claw', rend: nil)
    s.resolve_attack_payload(target_id: dfn[:id], weapon_type: weapon_type, weapon: claw, rend: rend,
                             attacker: { id: atk[:id], dice: 6, speed: 0, successes: successes },
                             defense: { choice: 'none' }, allies: [], commit: commit)
  end

  def taken(dfn) = (@cond[dfn[:creature_id]]&.state&.hp_damage || {}).values.sum

  it 'offers Rend on a Claw hit, and not on a miss or another weapon' do
    s = build
    atk = s.add_combatant('1'); dfn = s.add_combatant('2')
    expect(attack(s, atk, dfn, successes: 4, commit: false)[:rend_available]).to be(true)
    expect(attack(s, atk, dfn, successes: 0, commit: false)[:rend_available]).to be_falsey
    expect(attack(s, atk, dfn, successes: 4, commit: false, weapon_type: 'Bite (Jaws)')[:rend_available]).to be(false)
    expect(attack(s, atk, dfn, successes: 4, commit: false, rend: 'decline')[:rend_available]).to be(false)
  end

  it 'holds the first claw, then lands both together after each loses its own reduction' do
    s = build
    atk = s.add_combatant('1'); dfn = s.add_combatant('2')
    first = attack(s, atk, dfn, successes: 4, commit: true, rend: 'hold')
    expect(first).to include(rend_held: true, damage: 6) # 4 + 4 - 2
    expect(taken(dfn)).to eq(0)
    second = attack(s, atk, dfn, successes: 3, commit: false)
    expect(second[:damage]).to eq(11) # (4 + 3 - 2) + 6
    expect(second[:damage_math][:rend_first]).to eq(6)
    expect(second[:bleed]).to eq(14) # one Bleed on the total: 3 + 11
    expect(second[:rend_available]).to be_falsey
    attack(s, atk, dfn, successes: 3, commit: true)
    expect(taken(dfn)).to eq(11)
    expect(s.rend_held(atk[:id])).to be_nil
  end

  it 'lands the held claw alone when the second claw misses' do
    s = build
    atk = s.add_combatant('1'); dfn = s.add_combatant('2')
    attack(s, atk, dfn, successes: 4, commit: true, rend: 'hold')
    out = attack(s, atk, dfn, successes: 0, commit: true)
    expect(out).to include(damage: 6, rend_second_missed: true)
    expect(taken(dfn)).to eq(6)
  end

  it 'is used once per round' do
    s = build
    atk = s.add_combatant('1'); dfn = s.add_combatant('2')
    attack(s, atk, dfn, successes: 4, commit: true, rend: 'hold')
    attack(s, atk, dfn, successes: 4, commit: true)
    expect(attack(s, atk, dfn, successes: 4, commit: false)[:rend_available]).to be(false)
    @round = 6
    expect(attack(s, atk, dfn, successes: 4, commit: false)[:rend_available]).to be(true)
  end

  it 'lands a held claw alone when the DM lands it or the turn ends' do
    s = build
    atk = s.add_combatant('1'); dfn = s.add_combatant('2')
    attack(s, atk, dfn, successes: 4, commit: true, rend: 'hold')
    s.land_rend!(atk[:id])
    expect(taken(dfn)).to eq(6)
    expect(s.rend_held(atk[:id])).to be_nil

    @round = 6
    attack(s, atk, dfn, successes: 4, commit: true, rend: 'hold')
    s.send(:apply_per_turn_cleanup, atk[:id])
    expect(taken(dfn)).to eq(12)
  end

  it 'keeps a held claw across a save and load' do
    s = build
    atk = s.add_combatant('1'); dfn = s.add_combatant('2')
    attack(s, atk, dfn, successes: 4, commit: true, rend: 'hold')
    data = JSON.parse(File.read(data_path))
    row = data['combatants'].find { |c| c['id'] == atk[:id] }
    expect(row['rend_held']).to include('damage' => 6, 'target_id' => dfn[:id])
  end
end
