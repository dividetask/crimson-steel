require 'spec_helper'
require 'abilities'

# The author's rulings of 2026-12-30 (thread log of session_013XLu2bWop2LSEvnczHFjdj).
RSpec.describe 'Fetter' do
  def version(tier) = Abilities.lookup('Fetter', axis_index: tier)

  it 'tethers an object with no save, which then makes light saves' do
    expect(version(0)).to include('target' => 'object', 'duration' => 'rank hours')
    expect(version(0)['save'].to_a).to be_empty
    expect(version(0)['description']).to include('light saves using your save bonus')
  end

  it 'asks an unwilling creature a Charisma save from Tier 1' do
    (1..3).each { |t| expect(version(t)['save']).to match([hash_including('attribute' => 'cha')]) }
  end

  it 'blocks spells of its own Tier or lower' do
    (1..3).each { |t| expect(version(t)['description']).to include("Tier #{t} or lower") }
  end

  it 'lasts a day at Tier 1, and holds one creature or object per rank at Tier 3 in no area' do
    expect(version(1)['duration']).to eq('1 day')
    expect(version(3)['target'].to_s).to eq('rank')
    expect(version(3)['area']).to be_nil
  end
end
