require 'spec_helper'
require 'abilities'
require 'proficiencies'

# The author's rulings of 2026-12-30 (thread log of session_013XLu2bWop2LSEvnczHFjdj).
RSpec.describe 'Warded Walls' do
  def text(tier) = Abilities.lookup('Warded Walls', axis_index: tier)['description']

  it 'covers more at each Tier' do
    ['rank*100 square', 'rank*500 square', 'rank*1,000 square', 'rank*5,000 square'].each_with_index do |area, t|
      expect(text(t)).to include(area)
    end
  end

  it 'says how long a charge lasts and when the dormant magic unravels' do
    [['1 day', '1 week'], ['1 week', '1 month'], ['1 month', '1 season'], ['1 season', '1 year']].each_with_index do |(charge, dormant), t|
      expect(text(t)).to include("lasts #{charge}")
      expect(text(t)).to match(/dormant for #{dormant}|after #{dormant} dormant/)
    end
  end

  it 'is cast with crafts that the Skill catalog defines' do
    crafts = YAML.safe_load_file(File.expand_path('../../docs/common/proficiencies/skills.yaml', __dir__), aliases: true)
                 .fetch('Skills').fetch('craft_').fetch('defined').keys
    series = Abilities.catalog.ability('Warded Walls')['skills']
    expect(series.map { |s| s.delete_prefix('craft_') } - crafts).to be_empty
  end
end
