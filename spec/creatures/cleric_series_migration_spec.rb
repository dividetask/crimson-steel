require 'spec_helper'
require 'creatures'
require 'data_migrations'
require 'tmpdir'
require 'yaml'

# A cleric made under the old rule (3 domains, automatic Sacred Flame /
# Spiritual Shield / spell_choice / domain spells) keeps all of it, as
# series picks, under the new pick-8 rule.
RSpec.describe 'Data migration: clerics pick series' do
  around(:each) do |ex|
    Dir.mktmpdir('creatures-data') do |dir|
      File.write(File.join(dir, 'creatures_data_pcs.yaml'), {
        'characters' => [{
          'id' => 1, 'name' => 'Old Cleric', 'race' => 'human', 'tier' => 2,
          'attributes' => { 'str' => 10, 'dex' => 10, 'con' => 10, 'int' => 10, 'wis' => 10, 'cha' => 10 },
          'advancement' => { 'classes' => { 'cleric' => { 'level' => 4, 'choices' => {
            'deity' => 'Karthak', 'domains' => %w[War Strength Fire], 'spell_choice' => 'Ward',
            'spellcasting' => %w[heal_petty_wounds lesser_ward standard_silence]
          } } } }
        }]
      }.to_yaml)
      Creatures::Dataset.data_dir = dir
      Creatures::Dataset.load!
      ex.run
    ensure
      Creatures::Dataset.reset!
    end
  end

  it 'turns every old spell into a series pick and reports the clerics over the limits' do
    note = DataMigrations::MIGRATIONS.fetch('2026-12-01-clerics-pick-series').call
    Creatures::Dataset.load!
    ch = Creatures::Dataset.get(1)[:classes]['cleric'][:choices]
    expect(ch['spellcasting']).to include('Heal', 'Ward', 'Silence', 'Sacred Flame', 'Spiritual Shield',
                                          'Spiritual Weapon', 'Divine Favor', 'Might')
    expect(ch).not_to have_key('spell_choice')
    expect(note).to match(/Old Cleric \(\d+ spells, 3 domains — trim to 8 and 2\)/)
    names = Creatures.lookup(1).granted_abilities.map { |g| g[:name] }
    expect(names).to include('Standard Ward', 'Heal Simple Wounds')
  end
end
