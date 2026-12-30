require 'spec_helper'
require 'creatures'
require 'creatures/advancement'
require 'creature_modifiers'
require 'abilities'
require 'conditions'
require 'tmpdir'
require_relative 'fixtures'

# Ability Damage lowers the Effective Attribute (creatures_design.md →
# Effective Attribute Computation; conditions_design.md → Ability Damage).
RSpec.describe 'Ability Damage on Attribute scores', type: :model do
  include CreaturesFixtures

  let(:tens) { { str: 10, dex: 10, con: 10, int: 10, wis: 10, cha: 10 } }
  let(:dir) { Dir.mktmpdir('ability-damage') }

  around do |ex|
    was = Conditions.store
    Conditions.store = Conditions::Store.new({}, data_path: File.join(dir, 'c.json'))
    ex.run
  ensure
    Conditions.store = was
    FileUtils.remove_entry(dir)
  end

  def human = Creatures::Accessor.new(record(id: 77, name: 'Hurt', race: 'human', tier: 2, attributes: tens))
  def cond = Conditions.store.instance_for('77')

  it 'lowers the score, but not the score the at-zero and death checks compare it to' do
    full = human.attribute_value(:str)
    cond.apply_ability_damage(:str, { minor: 2, moderate: 3 })
    expect(human.attribute_value(:str)).to eq(full - 5)
    expect(human.scored_attributes[:str]).to eq(full)
  end

  it 'lowers max HP with Constitution damage, and gives it back when healed' do
    full = human.max_hit_points
    cond.apply_ability_damage(:con, { moderate: 2 })
    expect(human.max_hit_points).to be < full
    cond.apply_ability_heal({ moderate: 2 })
    expect(human.max_hit_points).to eq(full)
  end

  it 'keeps Current Mana under the lowered Mana Max, and does not give back Mana lost to it' do
    full = human.max_mana
    cond.apply_ability_damage(:int, { major: 4 })
    low = human.max_mana
    expect(low).to be < full
    expect(low - cond.state.mana_spent).to eq(low) # was full: capped at the new max
    cond.apply_ability_heal({ major: 4 })
    expect(human.max_mana).to eq(full)
    expect(full - cond.state.mana_spent).to eq(low) # the capped Mana stays lost
  end

  it 'keeps Current Mana that was already under the lowered Mana Max, healed or not' do
    full = human.max_mana
    cond.apply_mana_cost(amount: full - 1, mana_max: full)
    cond.apply_ability_damage(:int, { major: 2 })
    expect(human.max_mana - cond.state.mana_spent).to eq(1)
    cond.apply_ability_heal({ major: 2 })
    expect(human.max_mana - cond.state.mana_spent).to eq(1)
  end
end
