require 'spec_helper'
require 'abilities'
require 'creatures'

# The author, 2026-12-31: Restricted Magic, never Invocation.
RSpec.describe 'Who learns Call of Kali Ma' do
  it 'is no spell of every Cleric' do
    skills = Abilities.catalog.ability('Call of Kali Ma')['skills']
    expect(skills).to eq(['restricted_magic'])
    (0..3).each { |t| expect(Abilities.lookup('Call of Kali Ma', axis_index: t)['skills']).not_to include('invocation') }
    expect(Creatures::Deities.candidate_series(nil, [])).to include('Paralysis')
    expect(Creatures::Deities.candidate_series(nil, [])).not_to include('Call of Kali Ma')
  end

  it 'is offered to Clerics of Death and of Ruin alone' do
    offered = Creatures::Deities.domains.keys.select { |d| Creatures::Deities.candidate_series(nil, [d]).include?('Call of Kali Ma') }
    expect(offered).to contain_exactly('Death', 'Ruin')
  end
end
