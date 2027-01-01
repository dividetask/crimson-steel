require 'spec_helper'

# The spell series each cleric domain offers (abilities_design.md → domains).
RSpec.describe 'The spells of the cleric domains' do
  # The author's list of 2027-01-01 (thread log of session_013XLu2cWjd6ZadaqhCaXMcr, entries 142, 143, 147, 148, 150, 151 and 153).
  {
    'Artifice' => 'Recharge', 'Chaos' => 'Hideous Laughter', 'Cunning' => 'Distract', 'Darkness' => 'Darkness',
    'Death' => 'Death Knell', 'Earth' => 'Expeditious Excavation', 'Fire' => ['Fire', 'Resist Energy'], 'Glory' => ['Timely Inspiration', 'Grudge'],
    'Greed' => ['Fetch', 'Beguiling Gift'], 'Harmony' => 'Calm', 'Hearth' => ['Warded Walls', 'Calm'], 'Hope' => 'Timely Inspiration',
    'Humility' => 'Blindspot', 'Knowledge' => ['Languages', 'Detect Magic'], 'Life' => 'Vigor', 'Light' => 'Light',
    'Madness' => ['Phantasm', 'Beguiling Gift'], 'Nature' => 'Entangle', 'Order' => 'Calm', 'Ruin' => 'Acid', 'Secrets' => 'Scry', 'Strength' => 'Grasp',
    'Tempest' => ['Electricity', 'Resist Energy'], 'Travel' => 'Expeditious Retreat', 'Trickery' => 'Disguise', 'Truth' => 'Surface Thoughts',
    'Water' => ['Cold', 'Resist Energy'], 'Wisdom' => 'Insight'
  }.each do |domain, spells|
    it "offers #{Array(spells).join(' and ')} to #{domain}" do
      expect(Creatures::Deities.domain_candidates(domain)).to include(*Array(spells))
    end
  end

  it 'leaves no domain without one' do
    expect(Creatures::Deities.domains.keys.select { |d| Creatures::Deities.domain_candidates(d).empty? }).to eq([])
  end
end
