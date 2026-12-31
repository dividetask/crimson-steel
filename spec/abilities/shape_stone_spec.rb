require 'spec_helper'
require 'abilities'

# The author's rulings of 2026-12-30 (thread log of session_013XLu2bWop2LSEvnczHFjdj).
RSpec.describe 'Shape Stone' do
  def version(tier) = Abilities.lookup('Shape Stone', axis_index: tier)

  it 'hinders dodging in the mud by double the Tier' do
    [[0, 1], [1, 2], [3, 6]].each { |t, penalty| expect(version(t)['description']).to match(/-#{penalty}\b/) }
  end

  it 'reshapes stone for good, leaving no Zone' do
    expect(version(2)['duration']).to eq('permanent')
    expect(version(2)['area']).to include('size' => 6, 'zone' => false)
  end

  it 'lets creatures jump clear of Quicksand as it is cast, and holds those that enter or stay' do
    expect(version(3)['save'].map { |s| s['attribute'] }).to eq(['dex'])
    %w[on_enter on_end_of_turn].each do |trigger|
      expect(version(3)['area'][trigger].first).to include('attribute' => 'str', 'fail' => 'held')
    end
  end

  it 'belongs to Arcana, Druidic and the Earth domain, and is not advanced' do
    series = Abilities.catalog.ability('Shape Stone')
    expect(series['skills']).to include('arcana', 'druidic')
    expect(series['domains']).to eq(['Earth'])
    expect(version(3)['advanced']).not_to be(true)
  end
end
