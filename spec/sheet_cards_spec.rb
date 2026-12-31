require 'spec_helper'
require_relative '../app'

# docs/project/android_app.md → Character sheet → Vitals
RSpec.describe SheetCards do
  def texts(card) = card[:sections].flat_map { |s| s[:lines].map { |l| l[:text] } }

  it 'names equipped Armor "Armor" and sums the rest' do
    breakdown = { total: 2, components: [{ amount: 1, label: '+1 Leather armor' }, { amount: 1, label: 'rage' }] }
    card = described_class.defense_card('Damage Reduction', 'x', 'Points of Damage Reduction', breakdown, ['+1 Leather armor'])
    expect(texts(card)).to eq(['2 Points of Damage Reduction (+ 1 Armor + 1 Rage)'])
    one = described_class.defense_card('Damage Reduction', 'x', 'Points of Damage Reduction',
                                       { total: 1, components: [{ amount: 1, label: 'Toughness' }] }, [])
    expect(texts(one)).to eq(['1 Point of Damage Reduction (+ 1 Toughness)'])
  end

  it 'words the Combat Pool budget, its blocks and what is left' do
    b = { size: 16, total: 16, feats: [], budget: 25, martial_ranks: 3, attribute_key: :wis, attribute: 13, turns: 1,
          blocks: [{ from: 1, to: 4, cost_each: 0, spent: 0 }, { from: 5, to: 8, cost_each: 1, spent: 4 },
                   { from: 9, to: 12, cost_each: 2, spent: 8 }, { from: 13, to: 16, cost_each: 3, spent: 12 }],
          remaining: 1, next_die_cost: 4 }
    expect(texts(described_class.combat_pool(b))).to eq(
      ['16 Dice', "Budget 25 (3 martial prowess × #{Encounter::Config.combat_pool_martial_multiplier} + 13 Wisdom)",
       '16 dice = 4 (free) + 4 (costs 4) + 4 (costs 8) + 4 (costs 12)',
       '1 Remaining with the next die costing 4'])
  end

  it 'names the dice Major damage takes off the Combat Pool' do
    b = { size: 16, total: 10, major_loss: 6, feats: [], budget: 25, martial_ranks: 3, attribute_key: :wis, attribute: 13,
          turns: 1, blocks: [], remaining: 1, next_die_cost: 4 }
    expect(texts(described_class.combat_pool(b))).to include('10 Dice', '−6 major damage')
    expect(SheetMath.combat_pool(b)[:note]).to eq('16 − 6 major damage = 10 dice. Next die costs 4')
  end

  it 'writes a Hit Points formula attribute first, with its Tier' do
    b = { formula: '2 * con', vars: { con: 17 }, tier: 2 }
    expect(described_class.formula(b)).to eq('17 Con × 2 [Tier 2]')
  end

  it 'reads the "?" text from the player manual and the Glossary' do
    expect(described_class::MANUAL.keys.map { |key| described_class.manual(key) }).to all(include(:heading, :text))
    expect(described_class.manual(:hp)).to include(heading: 'Hit Points', text: start_with('Every point of damage has a severity'))
    expect(described_class.manual(:mana)[:text]).to start_with('Your maximum mana is your base mana')
    expect(described_class.manual(:hp)[:text]).not_to include('**')
    expect(described_class.manual(:combat_pool)).to eq(heading: 'Combat Pool',
                                                       text: "A Combatant's maximum spendable dice on one of their turns.")
    expect(described_class.manual(:damage_reduction)[:text]).to start_with('A flat amount')
  end
end
