require 'spec_helper'
require 'abilities'
require 'creatures'

RSpec.describe 'Spells more than one kind of caster learns' do
  def skills(name) = Abilities.catalog.catalog[name]['skills']

  it 'has the attribute Spells cast with Arcana and Druidic' do
    %w[Might Grace Vigor Wit Insight Presence].each { |n| expect(skills(n)).to eq(%w[arcana druidic]) }
  end

  it 'has Fear learned by Wizards, Sorcerers and Bards alike' do
    %w[wizard sorcerer bard].each do |c|
      expect(Creatures::SpellPoints.allowed_series(Creatures::Advancement.classes[c]['spell_selection'])).to include('Fear')
    end
  end

  it 'has Cleanse reach the caster\'s allies from Tier 2, with concentration at every Tier' do
    versions = (0..3).map { |t| Abilities.lookup('Cleanse', axis_index: t) }
    expect(versions.map { |v| v['channel']['mode'] }.uniq).to eq(['maintain'])
    expect(versions.map { |v| v.dig('area', 'size') }).to eq([nil, nil, 2, 2])
  end
end
