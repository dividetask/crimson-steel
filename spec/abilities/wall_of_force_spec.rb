require 'spec_helper'
require 'abilities'
require 'dice_resolution'

# The author's rulings of 2026-12-30 (thread log of session_013XLu2bWop2LSEvnczHFjdj).
RSpec.describe 'Wall of Force' do
  def version(tier) = Abilities.lookup('Wall of Force', axis_index: tier)

  it 'grows stronger at each Tier, and costs ranged attacks double the Tier' do
    [[12, 1], [16, 2], [20, 4], [24, 6]].each_with_index do |(strength, penalty), t|
      expect(version(t)['description']).to include("Strength #{strength}").and match(/-#{penalty}\b/)
    end
  end

  it 'needs concentration at Tier 0 alone' do
    expect((0..3).map { |t| version(t)['channel'] && version(t)['channel']['mode'] }).to eq(['maintain', nil, nil, nil])
  end

  it 'is advanced and belongs to the Protection domain' do
    expect((0..3).map { |t| version(t)['advanced'] }).to all(be(true))
    expect(Abilities.catalog.ability('Wall of Force')['domains']).to eq(['Protection'])
  end

  # abilities_tests.md → Spells with a Strength
  it 'throws 7, 9, 6 and 8 dice for its Strength' do
    rolls = [12, 16, 20, 24].map { |str| DiceResolution.translate_prowess((str - 10) / 2) }
    expect(rolls).to eq([[7, 0], [9, 0], [6, 1], [8, 1]])
  end
end
