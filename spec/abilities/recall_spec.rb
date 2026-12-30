require 'spec_helper'
require 'abilities'

# The author's rulings of 2026-12-30 (thread log of session_013XLu2bWop2LSEvnczHFjdj).
RSpec.describe 'Recall' do
  def version(tier) = Abilities.lookup('Recall', axis_index: tier)

  it 'reaches farther and lasts longer at each Tier, and stuns every time' do
    [['Close range', 'rank turns'], ['Medium range', 'rank minutes'],
     ['Long range', 'rank hours'], ['rank miles', 'rank days']].each_with_index do |(reach, duration), t|
      expect(version(t)['description']).to include("within #{reach}", 'as a move action', 'stunned for 1 turn')
      expect(version(t)['duration']).to eq(duration)
    end
  end

  it 'brings willing creatures within 10 feet at Tier 2 and 20 feet at Tier 3, with no Zone' do
    expect((0..1).map { |t| version(t)['area'] }).to all(be_nil)
    expect(version(2)['area']).to include('size' => 2, 'zone' => false)
    expect(version(3)['area']).to include('size' => 4, 'zone' => false)
  end

  it 'belongs to the Travel domain' do
    expect(Abilities.catalog.ability('Recall')['domains']).to eq(['Travel'])
  end
end
