require 'spec_helper'
require 'creature_sheet'
require 'encounter'
require_relative 'creatures/fixtures'

# Always-on Ability Modifiers on Damage Reduction / Resilience (natural_armor_2
# from a parent Race, ferocity) count on the sheet and in combat alike.
RSpec.describe 'Ability Modifiers on Damage Reduction and Resilience' do
  include CreaturesFixtures

  def beast(race)
    Creatures::Accessor.new(record(race: race, tier: 2, classes: { 'warrior' => { level: 4, skills: [] } }))
  end

  let(:combat) { Encounter::State.allocate }

  it 'adds natural armor inherited from the parent Race (tiger <- large_beast)' do
    v = CreatureSheet.build(beast('tiger'))[:vitals]
    expect(v[:damage_reduction]).to eq(2)
    expect(v[:defense_breakdown][:damage_reduction][:components])
      .to include(amount: 2, label: 'natural armor 2', applied: true)
    expect(combat.send(:equipped_defensive_totals, beast('tiger'))[:damage_reduction]).to eq(2)
  end

  it 'adds ferocity to Damage Resilience on top of the Tier' do
    v = CreatureSheet.build(beast('boar'))[:vitals]
    expect(v[:damage_reduction]).to eq(2)
    expect(v[:damage_resilience]).to eq(5)
    expect(combat.send(:equipped_defensive_totals, beast('boar'))).to eq(damage_reduction: 2, damage_resilience: 5)
  end
end
