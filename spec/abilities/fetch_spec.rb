require 'spec_helper'
require 'abilities'

# The author's rulings of 2026-12-30 (thread log of session_013XLu2bWop2LSEvnczHFjdj).
RSpec.describe 'Fetch' do
  def version(tier) = Abilities.lookup('Fetch', axis_index: tier)

  it 'takes only unattended objects at Tier 0, with no save' do
    expect(version(0)).to include('target' => 'object', 'activation_time' => 'main')
    expect(version(0)['save'].to_a).to be_empty
  end

  it 'asks the owner a Charisma save from Tier 1, and none for an unattended object' do
    (1..3).each do |t|
      expect(version(t)['save']).to match([hash_including('attribute' => 'cha')])
      expect(version(t)).to include('target' => '1', 'alt_target' => 'object', 'activation_time' => 'bonus')
    end
  end

  it 'takes one object of up to 25 lb with Plunder, in no area' do
    expect(version(3)['area']).to be_nil
    expect(version(3)['description']).to include('one object of up to 25 lb')
  end
end
