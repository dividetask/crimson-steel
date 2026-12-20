require 'spec_helper'
require 'tmpdir'
require 'creatures'
require 'equipment'
require 'feats'
require 'sheet_math'
require 'creature_sheet'
require_relative '../creatures/fixtures'

# docs/common/equipment/equipment_design.md → Armor and Weapon Proficiency.
RSpec.describe EquipmentTraining do
  FT = CreaturesFixtures

  let(:tmp) { Dir.mktmpdir('training') }
  after do
    Equipment.reset!
    FileUtils.remove_entry(tmp) if File.exist?(tmp)
  end

  def acc(record) = Creatures::Accessor.new(record)


  def wizard(*feats) = acc(FT.record(id: 9301, classes: { wizard: { level: 6, skills: %w[arcana] } }, feats: feats))
  def fighter        = acc(FT.record(id: 9302, classes: { fighter: 6 }))
  def monster        = acc(FT.record(id: 9303, race: 'humanoid'))
  def druid          = acc(FT.record(id: 9304, classes: { druid: 6 }))
  def held(name, choice = nil) = { name: name, grant: 'martial_feat', choice: choice }

  def wear(creature, *items)
    rows = items.map { |i| "    - item: #{i}\n      equipped: true\n" }.join
    File.write(File.join(tmp, 'equipment_data.yaml'), "characters:\n  '#{creature.id}':\n    inventory:\n#{rows}")
    ds = Equipment::Dataset.load(data_path: File.join(tmp, 'equipment_data.yaml'))
    Equipment.instance_variable_set(:@instance, Equipment::Instance.new(
      catalog: Equipment.catalog, store: Equipment::Dataset::StoreAdapter.new(ds),
      creature_accessor: Equipment::Dataset::CreatureAdapter.new(ds), loot: Equipment::LootTables.load))
    creature
  end

  describe 'Armor' do
    it 'takes the penalty by the Armor category the Classes do not list, and none for clothing' do
      expect(described_class.untrained_armor(wear(wizard, 'Leather armor', 'Robes'))).to eq('Leather armor' => 'Light')
      expect(wear(wizard, 'Leather armor').armor_penalty).to eq(-1)
      expect(wear(wizard, 'Chain mail').armor_penalty).to eq(-2)
      expect(wear(wizard, 'Plate mail').armor_penalty).to eq(-4)
      expect(wear(wizard, 'Robes').armor_penalty).to eq(0)
      expect(wear(fighter, 'Plate mail', 'Tower shield').armor_penalty).to eq(0)
    end

    it 'treats a shield as a weapon: its penalty falls on its Blocks only' do
      shielded = wear(wizard, 'Light wooden shield')
      expect(shielded.armor_penalty).to eq(0)
      expect(described_class.shield_penalty(shielded)).to eq(Equipment.catalog.non_proficient_weapon_penalty)
      expect(described_class.shield_penalty(wear(fighter, 'Tower shield'))).to eq(0)
    end

    it 'lets a Class listed for non-metal Armor only wear that' do
      expect(wear(druid, 'Hide armor').armor_penalty).to eq(0)
      expect(wear(druid, 'Chain mail').armor_penalty).to eq(-2)
    end

    it 'counts a Creature whose Class lists nothing as proficient with everything' do
      expect(wear(monster, 'Plate mail').armor_penalty).to eq(0)
      expect(described_class.weapon_penalty(monster, 'Great axe')).to eq(0)
    end

    it 'adds one category with each Armor Proficiency' do
      one = wizard(held('Armor Proficiency'))
      expect(wear(one, 'Leather armor').armor_penalty).to eq(0)
      expect(wear(one, 'Chain mail').armor_penalty).to eq(-2)
      two = wizard(held('Armor Proficiency'), held('Armor Proficiency'))
      expect(wear(two, 'Chain mail').armor_penalty).to eq(0)
      expect(wear(two, 'Plate mail').armor_penalty).to eq(-4)
    end

    it 'lays the penalty on every check and Saving Throw as a Competency penalty' do
      plain = wear(wizard, 'Robes')
      skill = Proficiencies::Compute.roll_inputs(key: 'arcana', creature: plain)[:competency_modifier].to_a[1].to_i
      save  = Proficiencies::Compute.roll_inputs(key: 'dex_save', creature: plain, attribute_override: :dex)[:competency_modifier].to_a[1].to_i
      armored = wear(wizard, 'Chain mail')
      inputs = ->(key, **o) { Proficiencies::Compute.roll_inputs(key: key, creature: armored, **o)[:competency_modifier].to_a[1].to_i }
      expect(inputs.call('arcana')).to eq(skill - 2)
      expect(inputs.call('dex_save', attribute_override: :dex)).to eq(save - 2)
      b = Proficiencies::Compute.breakdown(key: 'arcana', creature: armored)
      expect(b).to include(penalty: -2, penalty_source: 'Armor without proficiency')
    end

    it 'adds to the Focus penalty of an untrained Skill: Armor is Circumstance' do
      armored = wear(wizard, 'Chain mail')
      b = Proficiencies::Compute.breakdown(key: 'stealth', creature: armored)
      expect(b[:penalty]).to eq(Proficiencies::Config.non_proficiency_penalty - 2)
      expect(b[:penalty_source]).to eq('Untrained + Armor without proficiency')
    end
  end

  describe 'weapons' do
    it 'takes the penalty for a weapon the Classes list neither by proficiency nor by name' do
      expect(described_class.weapon_penalty(wizard, 'Dagger')).to eq(0)
      expect(described_class.weapon_penalty(wizard, 'Long sword')).to eq(-2)
      expect(described_class.weapon_penalty(fighter, 'Long sword')).to eq(0)
      bard = acc(FT.record(id: 9305, classes: { bard: 3 }))
      expect(described_class.weapon_penalty(bard, 'Rapier')).to eq(0)
      expect(described_class.weapon_penalty(bard, 'Great axe')).to eq(-2)
    end

    it 'trains every elf with the Longbow and the Rapier, whatever its Class' do
      elf = ->(race) { acc(FT.record(id: 9305, race: race, classes: { wizard: { level: 6, skills: %w[arcana] } })) }
      %w[high_elf wood_elf eladrin].each do |race|
        expect(described_class.weapon_penalty(elf.(race), 'Longbow')).to eq(0)
        expect(described_class.weapon_penalty(elf.(race), 'Rapier')).to eq(0)
        expect(described_class.weapon_penalty(elf.(race), 'Long sword')).to eq(-2)
      end
      expect(described_class.weapon_penalty(wizard, 'Longbow')).to eq(-2)
    end

    it 'never takes it for a natural weapon' do
      expect(described_class.weapon_penalty(wizard, 'Claw')).to eq(0)
      expect(described_class.weapon_penalty(wizard, 'Unarmed')).to eq(0)
    end

    it 'gives Weapon Proficiency its weapon group, or its one weapon' do
      expect(described_class.weapon_penalty(wizard(held('Weapon Proficiency', 'Light Blades')), 'Long sword')).to eq(0)
      expect(described_class.weapon_penalty(wizard(held('Weapon Proficiency', 'Light Blades')), 'Great axe')).to eq(-2)
      expect(described_class.weapon_penalty(wizard(held('Weapon Proficiency', 'Whip')), 'Whip')).to eq(0)
    end

    it 'counts the Race: every Elf is proficient with the Longbow and the Rapier (author, 2026-12-18)' do
      elf = ->(race) { acc(FT.record(id: 9305, race: race, classes: { wizard: { level: 6, skills: %w[arcana] } })) }
      expect(described_class.weapon_penalty(elf.('high_elf'), 'Longbow')).to eq(0)
      expect(described_class.weapon_penalty(elf.('high_elf'), 'Rapier')).to eq(0)
      expect(described_class.weapon_penalty(elf.('high_elf'), 'Long sword')).to eq(-2)
      expect(described_class.weapon_penalty(elf.('human'), 'Longbow')).to eq(-2)
    end

    it "counts the deity: a Cleric of Karthak is proficient with the Battleaxe" do
      cleric = ->(deity) { acc(FT.record(id: 9306, classes: { cleric: { level: 4, skills: %w[invocation], choices: { 'deity' => deity } } })) }
      expect(described_class.weapon_penalty(cleric.('Karthak'), 'Battleaxe')).to eq(0)
      expect(described_class.weapon_penalty(cleric.('Karthak'), 'Greataxe')).to eq(-2)
      expect(described_class.weapon_penalty(cleric.('Kesser'), 'Battleaxe')).to eq(-2)
    end
  end

  describe 'the sheet' do
    def row(creature, weapon) = CreatureSheet.actions(creature).find { |r| r[:name] == weapon }

    it 'shows the proficiency penalty and Weapon Specialization on the attack row' do
      plain = wear(fighter, 'Hand axe', 'Long sword')
      a = acc(FT.record(id: 9302, classes: { fighter: 6 }, feats: [held('Weapon Specialization', 'Axes')]))
      expect(row(a, 'Hand axe')[:attack_bonus]).to eq(row(plain, 'Hand axe')[:attack_bonus] + 1)
      expect(row(a, 'Hand axe')[:dmg_bonus]).to eq(row(plain, 'Hand axe')[:dmg_bonus])
      expect(row(a, 'Long sword')).to eq(row(plain, 'Long sword'))
      w = wear(wizard, 'Dagger', 'Long sword')
      expect(row(w, 'Long sword')[:attack_bonus]).to eq(row(w, 'Dagger')[:attack_bonus] - 2)
    end
  end

  describe 'weapon groups' do

    it 'puts a weapon in each group that names it, carries its tag, or is natural' do
      expect(described_class.weapon_groups('Hand axe')).to eq(['Axes', 'Thrown Weapons'])
      expect(described_class.weapon_groups('Javelin')).to eq(['Spears', 'Thrown Weapons'])
      expect(described_class.weapon_groups('Claw')).to eq(['Natural'])
      expect(described_class.weapon_groups('Long sword')).to eq(['Light Blades'])
      expect(described_class.weapon_groups('Unarmed')).to eq(['Monk Weapons', 'Natural'])
    end

    it 'names only catalog weapons, and leaves no weapon out' do
      weapons = Equipment.catalog.weapons.keys
      Equipment.catalog.weapon_groups.each_value { |g| expect(Array(g['weapons']) - weapons).to be_empty }
      weapons.each { |w| expect(described_class.weapon_groups(w)).not_to be_empty, w }
    end

    it 'gives Weapon Specialization its checks, for the group chosen' do
      a = acc(FT.record(id: 9306, classes: { fighter: 12 }, feats: [held('Weapon Specialization', 'Axes')]))
      expect(Feats.competency(a, 'weapon_attack', weapon_groups: ['Axes', 'Thrown Weapons'])).to eq(1)
      expect(Feats.competency(a, 'weapon_attack', weapon_groups: ['Light Blades'])).to eq(0)
      expect(Feats.competency(a, 'weapon_attack', weapon_groups: [])).to eq(0)
    end
  end
end
