require 'spec_helper'
require_relative '../app'

# docs/project/android_app.md → Items: an Item's card says what it does by the rules.
RSpec.describe ItemMechanics do
  let(:cat) { Equipment.catalog }

  def stack(**h) = Equipment::Stack.normalize(**h)

  it "names a named magic weapon by its kind and explains its +X and enchantment" do
    m = described_class.for(stack(item: 'Longbow', tier: 1, properties: ['Emotional'], name: 'Wyrd Bow of Myrth'), cat)
    expect(m[:kind]).to eq('+1 Wrathful Longbow')
    expect(m[:lines].first).to start_with('+1: +1 Guidance on the attack, +1 bonus damage, and 1 extra die')
    expect(m[:lines].last).to include('Wrathful (emotional)', '3 on a Critical')
  end

  it "explains an Armor's Damage Reduction and Resilience" do
    m = described_class.for(stack(item: 'Leather armor', tier: 1), cat)
    expect(m[:kind]).to be_nil
    expect(m[:lines]).to eq(["Damage Reduction 1: every hit's damage is reduced by 1 (Light armor).",
                             "Damage Resilience 1: Tier 1 × 1 for Light armor — more damage is needed to raise a wound's Severity.",
                             'Hardness 7. Durability 25 of 25.'])
  end

  it 'says nothing of a mundane weapon' do
    expect(described_class.for(stack(item: 'Dagger'), cat)).to be_nil
  end

  it 'marks enhanced, spell-form and granting Items as magic, and plain gear not' do
    expect(described_class.magic?(stack(item: 'Leather armor', tier: 1), cat)).to be(true)
    expect(described_class.magic?(stack(item: 'Potion of Heal', tier: 1), cat)).to be(true)
    expect(described_class.magic?(stack(item: 'Ring of Parry'), cat)).to be(true)
    expect(described_class.magic?(stack(item: 'Dagger'), cat)).to be(false)
    expect(described_class.magic?(stack(item: 'Kerosene'), cat)).to be(false)
  end
end
