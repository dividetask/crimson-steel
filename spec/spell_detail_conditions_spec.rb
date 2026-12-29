require 'spec_helper'
require_relative '../app'

# The conditions a spell's description area defines above its versions
# (docs/project/player_creation.md → Spells).
RSpec.describe 'SpellDetail conditions' do
  def conditions(series, axis) = SpellDetail.view(Abilities.lookup(series, axis_index: axis))[:conditions].map { |c| c[:name] }

  it 'names the condition a Save inflicts, with what it does' do
    c = SpellDetail.view(Abilities.lookup('Confusion', axis_index: 0))[:conditions]
    expect(c.map { |x| x[:name] }).to eq(['Confused'])
    expect(c.first[:description]).not_to be_empty
  end

  it 'adds the conditions a higher version names in its text' do
    expect(conditions('Fear', 0)).to eq(['Shaken'])
    expect(conditions('Fear', 1)).to include('Frightened', 'Panicked')
  end

  it 'reads an Area Save too' do
    expect(conditions('Grease', 0)).to eq(['Prone'])
  end
end
