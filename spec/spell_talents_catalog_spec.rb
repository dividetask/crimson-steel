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

RSpec.describe 'An Arcane Trickster’s required Mage Hand' do
  let(:sel) { Creatures::Advancement.look_up_class('arcane_trickster')['spell_selection'] }

  it 'is offered as required, at its usual cost' do
    offer = Creatures::SpellPoints.study_offer(sel, [], level: 3, tier: 1, int: 3)
    hand = offer[:learn].find { |e| e[:name] == 'Mage Hand' }
    expect(hand).to include(required: true, cost: 1)
    expect(offer[:learn].reject { |e| e[:name] == 'Mage Hand' }.map { |e| e[:required] }.uniq).to eq([nil])
  end

  it 'is not offered again once held' do
    offer = Creatures::SpellPoints.study_offer(sel, ['Mage Hand'], level: 4, tier: 1, int: 3)
    expect(offer[:learn].select { |e| e[:required] }).to be_empty
  end
end
