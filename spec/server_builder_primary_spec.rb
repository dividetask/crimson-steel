require 'spec_helper'
require_relative '../lib/dice_resolution'
require_relative '../lib/server_builder'

# check_resolution_design.md → Kinds of Check and the primary roller: only a
# primary roller keeps its Starting Value; helpers start from zero.
RSpec.describe ServerBuilder, 'primary rollers' do
  def roll(id, side, bpl, extra = {})
    { id: id, side: side, creature_name: id, roll_name: id, die_size: 10, base_tn: 8, tn: 8, starting_value: 0,
      bonus_penalty_list: bpl, dice_count: 4, speed: 0 }.merge(extra)
  end

  def built(rolls, patch = nil)
    b = described_class.new(title: 'T', rolls: rolls,
                            steps: [{ key: 'go', label: 'Go', options: [{ value: 'x', key: 'x', label: 'x', patch: patch || {} }] }])
    b.pick('go', 'x')
    b
  end

  it 'leaves an attack helper (a shield block) no Starting Failures; the attacker keeps its own' do
    b = built([roll('attacker', 'supporting', [['Competency', 15]]),
               roll('shield', 'opposing', [['Competency', 2], ['Inherent', 2], ['Guidance', 2]])])
    expect(b.roll('attacker')['starting_value']).to be > 0
    expect(b.roll('shield')['tn']).to eq(9)
    expect(b.roll('shield')['starting_value']).to eq(0)
  end

  it 'gives the save, not the casting check, its Starting Value (set_primary)' do
    b = built([roll('caster', 'supporting', [['Competency', 9]]), roll('target', 'opposing', [['Competency', -9]])],
              set_primary: [{ id: 'caster', primary: false }, { id: 'target', primary: true }])
    expect(b.roll('caster')['starting_value']).to eq(0)
    expect(b.roll('target')['starting_value']).to be < 0
  end

  it 'sends what an Ace counts for to the phone that rolls (set_critical)' do
    b = built([roll('caster', 'supporting', []), roll('target', 'opposing', [])], set_critical: [{ id: 'caster', value: 3 }])
    expect(b.send(:rolls_state).to_h { |r| [r['id'], r['critical_modifier']] }).to eq('caster' => 3, 'target' => nil)
  end
end
