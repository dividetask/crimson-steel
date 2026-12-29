require 'spec_helper'
require_relative '../app'

# Talents that change a spell series show above its versions on the spell
# screen (docs/project/player_creation.md → Spells).
RSpec.describe 'PlayerCreation.catalog spell_talents and activation' do
  it "gives the Arcane Trickster's Mage Hand Legerdemain under Mage Hand" do
    notes = PlayerCreation.catalog[:spell_talents]['arcane_trickster']['Mage Hand']
    expect(notes.map { |n| n[:name] }).to eq(['Mage Hand Legerdemain'])
    expect(notes.first[:description]).to include('invisible')
  end

  it 'says Bonus Action, as it says Main Action' do
    expect(SpellDetail.view(Abilities.lookup('Sift', axis_index: 1))[:activation]).to eq('Bonus Action')
  end
end
