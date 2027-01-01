require 'spec_helper'
require 'abilities'
require 'creatures'

# The author's rulings of 2026-12-30 (thread log of session_013XLu2bWop2LSEvnczHFjdj).
RSpec.describe 'Grudge' do
  def version(tier) = Abilities.lookup('Grudge', axis_index: tier)

  it 'asks a Wisdom save when cast, at every Tier' do
    (0..3).each { |t| expect(version(t)['save']).to match([hash_including('attribute' => 'wis')]) }
  end

  it 'has an orb and needs no shared language' do
    (0..3).each do |t|
      expect(version(t)['items']).to include('orb')
      expect(Array(version(t)['properties'])).not_to include('language_dependent')
    end
  end

  it 'reaches a 30-foot radius of enemies as Blood Feud, and everyone as Seething Feud' do
    expect(version(2)['area']).to include('size' => 2)
    expect(version(2)['area']['foes']).to be_falsey
    expect(version(3)['area']).to include('size' => 6, 'foes' => true)
  end

  it 'is learned by Bards, Arcana casters and Clerics of Vengeance and Glory' do
    classes = Creatures::Advancement.classes
    %w[bard wizard sorcerer].each do |c|
      expect(Creatures::SpellPoints.allowed_series(classes[c]['spell_selection'])).to include('Grudge')
    end
    expect(Creatures::Deities.candidate_series?('Grudge')).to be(true)
    expect(Array(Abilities.catalog.ability('Grudge')['domains'])).to eq(%w[Vengeance Glory])
  end
end
