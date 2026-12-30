require 'spec_helper'
require 'creatures'
require 'equipment'
require 'tmpdir'

# Every shipped template's equipment_table rolls into real Items: a typo in
# loot_tables.yaml fails here, not mid-session.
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

  it 'rolls every template equipment_table into known Items, whatever spells the spawn knows' do
    catalog = Equipment::Catalog.load
    loot = Equipment::LootTables.load
    spells = Abilities.list(type: 'spell').flat_map { |sp| [sp['name']] + Creatures::SpellPoints.versions(sp['name']).map { |v| v[:name] } }
    templates.map { |r| [r[:equipment_table], r[:race]] }.select(&:first).uniq.each do |table, race|
      expect(loot.table(table)).not_to be_nil, table
      [[], spells].each do |known|
        20.times do |seed|
          out = Equipment::Instance.new(catalog: catalog, loot: loot, rng: Random.new(seed))
                                   .roll_loot_table(table, seed: seed, vars: { 'race' => race, 'spell' => known })
          expect(out).not_to equal(Equipment::ERROR), "#{table} seed #{seed}"
          out.each { |stack| expect(catalog.item_type(stack.item_type)).to be_truthy, "#{table}: #{stack.item_type.inspect}" }
        end
      end
    end
  end

  it 'gates a loadout row on a spell the spawn knows' do
    catalog = Equipment::Catalog.load
    loot = Equipment::LootTables.load
    roll = lambda do |known|
      Equipment::Instance.new(catalog: catalog, loot: loot, rng: Random.new(1))
                         .roll_loot_table('wizard_loadout', seed: 1, vars: { 'race' => 'human', 'spell' => known })
                         .map(&:item_type)
    end
    expect(roll.call(%w[Fireball Fire])).to include('Scroll of Fire')
    expect(roll.call(%w[Light])).not_to include('Scroll of Fire')
  end
end
