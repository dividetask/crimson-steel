require 'spec_helper'
require 'creatures'
require 'live_roster'
require 'tmpdir'

# Category headings come from template_categories.yaml: display name and
# order there, unlisted keys after, by key.
RSpec.describe 'Template categories' do
  around(:each) do |ex|
    Dir.mktmpdir('creatures-data') do |dir|
      Creatures::Dataset.data_dir = dir
      ex.run
    ensure
      Creatures::Dataset.reset!
    end
  end

  it 'names catalogued keys and Title Cases the rest' do
    expect(LiveRoster.category_name('general_red_tier')).to eq('General Tier 0 (Red)')
    expect(LiveRoster.category_name('some_new_place')).to eq('Some New Place')
  end

  it 'sorts catalogued keys in catalog order, then the rest by key' do
    keys = %w[zeta humanoids alpha general_green_tier general_red_tier]
    expect(LiveRoster.sort_categories(keys)).to eq(%w[general_red_tier general_green_tier humanoids alpha zeta])
  end

  it 'gives each General Tier at least 10 templates, all of that Tier' do
    Creatures::Dataset.load!
    { 'general_red_tier' => 0, 'general_orange_tier' => 1, 'general_yellow_tier' => 2, 'general_green_tier' => 3 }.each do |key, tier|
      recs = Creatures::Dataset.all.values.select { |r| r[:tags].include?('enemy_template') && LiveRoster.category_of(r) == key }
      expect(recs.size).to be >= 10, key
      expect(recs.map { |r| Creatures.lookup(r[:id]).tier }.uniq).to eq([tier]), key
    end
  end

  it 'lists the General Tiers first in the roster, by Tier' do
    names = LiveRoster.build[:categories].map { |c| c[:name] }
    expect(names.first(4)).to eq(['General Tier 0 (Red)', 'General Tier 1 (Orange)', 'General Tier 2 (Yellow)', 'General Tier 3 (Green)'])
  end
end
