require 'spec_helper'
require 'abilities'
require 'creatures'

# The author's rulings of 2026-12-30 (thread log of session_013XLu2bWop2LSEvnczHFjdj).
RSpec.describe 'Creation' do
  def version(tier) = Abilities.lookup('Creation', axis_index: tier)

  it 'conjures any number of objects up to a combined weight at Tiers 0 to 2' do
    ['1 lb', '10 lb', '100 lb'].each_with_index do |weight, t|
      expect(version(t)['description']).to include("up to #{weight} combined")
    end
  end

  it 'conjures a structure in a 20-foot square at Tier 3, with no weight to count' do
    expect(version(3)['area']).to include('shape' => 'square', 'size' => 4)
    expect(version(3)['target']).to be_nil
    expect(version(3)['description']).not_to include('lb')
  end

  it 'lasts longer at each Tier up to 2' do
    expect((0..3).map { |t| version(t)['duration'] }).to eq(['rank minutes', 'rank hours', 'rank days', 'rank days'])
  end

  it 'is a craft spell: Wizards, Sorcerers and Artifice Clerics learn it, Arcane Tricksters do not' do
    learns = lambda do |klass|
      Creatures::SpellPoints.allowed_series(Creatures::Advancement.look_up_class(klass)['spell_selection']).include?('Creation')
    end
    expect(%w[wizard sorcerer arcane_trickster].map(&learns)).to eq([true, true, false])
    expect(Abilities.catalog.ability('Creation')['domains']).to eq(['Artifice'])
  end
end
