require 'spec_helper'
require_relative '../../app'
require_relative '../creatures/fixtures'

# Sneak Attack is a Competency Bonus to weapon damage against a flat-footed
# target; it does not stack with the Martial Competency Bonus (author, 2026-12-18).
RSpec.describe 'Sneak Attack damage' do
  let(:helpers) { Sinatra::Application.new! }
  let(:rogue)   { Creatures::Accessor.new(CreaturesFixtures.record(id: 9401, classes: { rogue: 5 })) }
  let(:target)  { { id: 77, creature_id: 9999 } }

  before do
    state = instance_double(Encounter::State, combatant: target)
    allow(helpers).to receive(:encounter_state).and_return(state)
    allow(helpers).to receive(:flatfooted_immune?).and_return(false)
    allow(Creatures).to receive(:lookup).and_call_original
    allow(Creatures).to receive(:lookup).with(9999).and_return(nil)
  end

  def raise_for(defense) = helpers.sneak_attack_raise(rogue, { 'target_id' => 77, 'defense' => defense })

  it 'adds its whole Training bonus, stacking with Martial Competency, when the target does not defend' do
    expect(raise_for({ 'choice' => 'none' })).to eq(3)
  end

  it 'adds nothing when the target dodges' do
    expect(raise_for({ 'choice' => 'dodge' })).to eq(0)
  end

  it 'adds nothing against Uncanny Dodge' do
    allow(helpers).to receive(:flatfooted_immune?).and_return(true)
    expect(raise_for({ 'choice' => 'none' })).to eq(0)
  end

  it 'grows with the Rogue level: 1 + (level − 1) / 2' do
    expect(helpers.sneak_attack_bonus(rogue)).to eq(3)
  end
end
