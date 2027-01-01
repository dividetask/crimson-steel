require 'spec_helper'
require_relative 'support'

# equipment_design.md → Hardness and durability.
RSpec.describe 'Hardness and durability' do
  let(:catalog) { Equipment.catalog }
  let(:accessor) { FakeCreatureAccessor.new('1' => gear) }
  let(:inst) { Equipment::Instance.new(catalog: catalog, creature_accessor: accessor) }
  let(:gear) { [] }
  def stack(item, **more) = Equipment::Stack.normalize({ item: item }.merge(more))
  def wear(item, **more) = Equipment::Details.durability(stack(item, **more), catalog)
  def armor(item, **more) = Equipment::Details.armor_details(stack(item, **more), catalog)
  def worn = inst.get_inventory('creature:1').find(&:equipped)

  it 'comes from the material and thickness, and doubles with each bonus' do
    numbers = ->(item) { (0..4).map { |t| wear(item, tier: t).values_at(:hardness, :max) } }
    expect(numbers.call('Chain mail')).to eq([[10, 60], [15, 80], [20, 100], [30, 140], [50, 220]])
    expect(numbers.call('Leather armor')).to eq([[2, 5], [7, 25], [12, 45], [22, 85], [42, 165]])
    expect(wear('Long sword')).to be_nil
  end

  it 'costs damage reduction and resilience alike when damaged and broken' do
    dr = ->(lost) { armor('Chain mail', durability_damage: lost)[:damage_reduction] }
    expect([14, 15, 29, 30].map(&dr)).to eq([3, 2, 2, 1])
    both = ->(lost) { armor('Chain mail', tier: 2, durability_damage: lost).values_at(:damage_reduction, :resilience) }
    expect([24, 25, 50].map(&both)).to eq([[3, 4], [2, 3], [1, 2]])
    expect(armor('Leather armor', tier: 1, durability_damage: 13)).to include(damage_reduction: 0, resilience: 0)
  end

  it 'is unchanged while the magic is suppressed' do
    mundane = stack('Leather armor', tier: 1, durability_damage: 6).mundane
    expect(Equipment::Details.durability(mundane, catalog)).to include(max: 25, state: nil)
  end

  context 'with armor worn' do
    let(:gear) { [{ item: 'Plate mail', equipped: true }, { item: 'Light metal shield', equipped: true }] }

    it 'loses what is over its hardness, or all of it, and the shield nothing' do
      expect(inst.damage_armor('creature:1', 14)).to include(lost: 4, state: nil)
      expect(inst.damage_armor('creature:1', 8)).to be_nil
      expect(inst.damage_armor('creature:1', 8, ignore_hardness: true)).to include(lost: 8)
      expect(inst.get_inventory('creature:1').map(&:durability_damage)).to eq([12, 0])
    end
  end

  context 'with leather worn' do
    let(:gear) { [{ item: 'Leather armor', equipped: true }] }

    it 'gives nothing once destroyed, and is not damaged further' do
      expect(inst.damage_armor('creature:1', 14)).to include(lost: 5, state: 'destroyed')
      expect(Equipment::Details.defensive_totals(inst.inventory_in_effect('creature:1'), catalog).values.map(&:to_i)).to all(eq(0))
      expect(inst.damage_armor('creature:1', 14)).to be_nil
    end
  end

  context 'with a damaged shield' do
    let(:gear) { [{ item: 'Light wooden shield', equipped: true, durability_damage: 5 }] }

    it('penalizes blocks') { expect(inst.shield_wear_penalty('creature:1')).to eq(-2) }
  end

  it 'marks who wears metal by the Armor table' do
    acc = FakeCreatureAccessor.new('1' => [{ item: 'Chain mail', equipped: true }], '2' => [{ item: 'Hide armor', equipped: true }],
                                   '3' => [{ item: 'Chain mail' }])
    i = Equipment::Instance.new(catalog: catalog, creature_accessor: acc)
    expect(%w[1 2 3].map { |n| i.metal_armor?("creature:#{n}") }).to eq([true, false, false])
  end
end
