require 'spec_helper'
require_relative '../../app'

# docs/common/combat_maneuvers/combat_maneuvers_tests.md
RSpec.describe CombatManeuvers do
  let(:cat) { Equipment.catalog }
  def st(type, equipped: true) = Equipment::Stack.new(item_type: type, equipped: equipped)

  it 'pushes a Bull Rush 5 ft per success and Ace' do
    expect(described_class.bull_rush_feet(true, 2)).to eq(15)
    expect(described_class.bull_rush_feet(false, 2)).to eq(0)
  end

  it 'gives +1 Circumstance per 10 ft charged in a straight line' do
    expect(described_class.circumstance('bull_rush', feet_charged: 30)).to eq(3)
    expect(described_class.circumstance('bull_rush', feet_charged: 25)).to eq(2)
  end

  it 'gives Disarm and Steal no modifier, and Steal rolls Larceny' do
    expect(described_class.circumstance('disarm')).to eq(0)
    expect(described_class.circumstance('steal')).to eq(0)
    expect(described_class.skill('steal')).to eq('larceny')
    expect(described_class.skill('disarm')).to eq('athletics')
    expect(described_class::DEFENSE_SKILL).to eq('athletics')
  end

  it "is the attacker's Check" do
    expect(described_class.success?(3, 2)).to be(false)
    expect(described_class.success?(4, 2)).to be(true)
  end

  it 'cannot be attempted on a target 10 ft away' do
    expect(described_class.blocked_reason('bull_rush', feet: 10)).to match(/10 ft away/)
    expect(described_class.blocked_reason('bull_rush', feet: 5)).to be_nil
  end

  it 'can Steal with both hands full, but catches only on a Critical with a free hand' do
    full = [st('Battleaxe'), st('Light wooden shield')]
    target = [st('Club')]
    expect(described_class.blocked_reason('steal', feet: 5, attacker_inventory: full, catalog: cat, target_inventory: target)).to be_nil
    expect(described_class.can_catch?(3, 6, 2, full, cat)).to be(false)
    expect(described_class.can_catch?(3, 6, 2, [st('Battleaxe')], cat)).to be(true)
    expect(described_class.can_catch?(2, 6, 2, [st('Battleaxe')], cat)).to be(false)
    expect(described_class.can_catch?(3, 5, 2, [st('Battleaxe')], cat)).to be(false)
  end

  it 'takes only held items, never worn ones' do
    inv = [st('Hat'), st('Leather armor'), st('Club'), st('Dagger', equipped: false)]
    expect(described_class.held_items(inv, cat).map(&:last)).to eq([2])
    expect(described_class.blocked_reason('disarm', feet: 5, catalog: cat, target_inventory: [st('Hat')])).to eq('target holds nothing')
  end

  it 'moves the target directly away' do
    expect(described_class.push_position([0, 0], [5, 0], 15)).to eq([20.0, 0.0])
  end
end
