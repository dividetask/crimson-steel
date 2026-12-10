require 'spec_helper'
require 'tmpdir'
require 'creatures'
require 'equipment'
require 'feats'
require 'sheet_math'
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

  # The weapon-group Feats are pending and no group is defined (author,
  # 2026-12-10); their rules are tested with groups of the spec's own.
  WEAPON_GROUPS = { 'Long Blades' => { 'weapons' => ['Long sword', 'Rapier'] },
                    'Axes' => { 'weapons' => ['Hand axe', 'Great axe'] },
                    'Thrown' => { 'tag' => 'thrown' }, 'Natural' => { 'natural' => true } }.freeze

  def with_weapon_groups
    allow(Feats).to receive(:pending?).and_return(false)
    allow(Equipment.catalog).to receive(:weapon_groups).and_return(WEAPON_GROUPS)
  end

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
    it 'takes the penalty for Armor or a shield the Classes do not list, and none for clothing' do
      expect(described_class.untrained_armor(wear(wizard, 'Leather armor', 'Robes'))).to eq(['Leather armor'])
      expect(wear(wizard, 'Leather armor').armor_penalty).to eq(-2)
      expect(wear(wizard, 'Robes').armor_penalty).to eq(0)
      expect(wear(fighter, 'Plate mail', 'Tower shield').armor_penalty).to eq(0)
      expect(wear(wizard, 'Light wooden shield').armor_penalty).to eq(-2)
    end

    it 'lets a Class listed for non-metal Armor only wear that' do
      expect(wear(druid, 'Hide armor').armor_penalty).to eq(0)
      expect(wear(druid, 'Chain mail').armor_penalty).to eq(-2)
    end

    it 'counts a Creature whose Class lists nothing as proficient with everything' do
      expect(wear(monster, 'Plate mail').armor_penalty).to eq(0)
      expect(described_class.weapon_penalty(monster, 'Great axe')).to eq(0)
    end

    it 'adds one category with each Armor Training' do
      one = wizard(held('Armor Training'))
      expect(wear(one, 'Leather armor').armor_penalty).to eq(0)
      expect(wear(one, 'Chain mail').armor_penalty).to eq(-2)
      two = wizard(held('Armor Training'), held('Armor Training'))
      expect(wear(two, 'Chain mail').armor_penalty).to eq(0)
      expect(wear(two, 'Plate mail').armor_penalty).to eq(-2)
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

    it 'does not add to the penalty of an untrained Skill: the worst Competency penalty counts' do
      armored = wear(wizard, 'Chain mail')
      b = Proficiencies::Compute.breakdown(key: 'stealth', creature: armored)
      expect(b[:penalty]).to eq([Proficiencies::Config.non_proficiency_penalty, -2].min)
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

    it 'never takes it for a natural weapon' do
      expect(described_class.weapon_penalty(wizard, 'Claw')).to eq(0)
      expect(described_class.weapon_penalty(wizard, 'Unarmed')).to eq(0)
    end

    it 'gives Weapon Training its weapon group, or its one weapon' do
      with_weapon_groups
      expect(described_class.weapon_penalty(wizard(held('Weapon Training', 'Long Blades')), 'Long sword')).to eq(0)
      expect(described_class.weapon_penalty(wizard(held('Weapon Training', 'Long Blades')), 'Great axe')).to eq(-2)
      expect(described_class.weapon_penalty(wizard(held('Weapon Training', 'Whip')), 'Whip')).to eq(0)
    end
  end

  describe 'weapon groups' do
    before { with_weapon_groups }

    it 'puts a weapon in each group that names it, carries its tag, or is natural' do
      expect(described_class.weapon_groups('Hand axe')).to eq(%w[Axes Thrown])
      expect(described_class.weapon_groups('Claw')).to eq(['Natural'])
      expect(described_class.weapon_groups('Long sword')).to eq(['Long Blades'])
    end

    it 'gives Weapon Focus its damage and Weapon Specialization its attack, for the group chosen' do
      a = acc(FT.record(id: 9306, classes: { fighter: 12 },
                        feats: [held('Weapon Focus', 'Axes'), held('Weapon Specialization', 'Axes')]))
      expect(Feats.competency(a, 'weapon_damage', weapon_groups: %w[Axes Thrown])).to eq(1)
      expect(Feats.competency(a, 'weapon_attack', weapon_groups: ['Axes'])).to eq(1)
      expect(Feats.competency(a, 'weapon_damage', weapon_groups: ['Long Blades'])).to eq(0)
      expect(Feats.competency(a, 'weapon_attack', weapon_groups: [])).to eq(0)
    end
  end
end
