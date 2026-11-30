require 'spec_helper'
require 'creatures'
require 'tmpdir'
require_relative '../equipment/support'

# Every humanoid enemy template (race chain reaches `humanoid`, or a Sidhe)
# carries an equipment_table, and every template's table rolls into real
# Items — a typo in loot_tables.yaml fails here, not mid-session.
RSpec.describe 'Enemy template loadouts' do
  around(:each) do |ex|
    Dir.mktmpdir('creatures-data') do |dir|
      Creatures::Dataset.data_dir = dir
      ex.run
    ensure
      Creatures::Dataset.reset!
    end
  end

  let(:templates) do
    Creatures::Dataset.load!
    Creatures::Dataset.all.values.select { |r| r[:tags].include?('enemy_template') }
  end

  def humanoid?(race)
    race == 'sidhe' || Creatures::Races.walk_chain_keys(race).include?('humanoid')
  end

  it 'gives every humanoid template an equipment_table' do
    missing = templates.select { |r| humanoid?(r[:race]) && r[:equipment_table].nil? }.map { |r| r[:name] }
    expect(missing).to be_empty
  end

  it 'rolls every template equipment_table into known Items' do
    catalog = Equipment::Catalog.load
    loot = Equipment::LootTables.load
    templates.map { |r| [r[:equipment_table], r[:race]] }.select(&:first).uniq.each do |table, race|
      25.times do |seed|
        out = Equipment::Instance.new(catalog: catalog, loot: loot, rng: SequenceRng.new)
                                 .roll_loot_table(table, seed: seed, vars: { 'race' => race })
        expect(out).not_to equal(Equipment::ERROR), "#{table} seed #{seed}"
        out.each do |stack|
          expect(catalog.item_type(stack.item_type)).to be_truthy, "#{table}: #{stack.item_type.inspect}"
        end
      end
    end
  end
end
