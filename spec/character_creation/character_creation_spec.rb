require 'spec_helper'
require 'tmpdir'
require 'character_creation'

RSpec.describe CharacterCreation, type: :model do
  describe '.attribute_allocation' do
    it 'exposes the Point Buy rules from character_creation.yaml' do
      a = CharacterCreation.attribute_allocation
      expect(a[:starting]).to eq(10)
      expect(a[:pool]).to eq(15)
      expect(a[:min]).to eq(7)
      expect(a[:max]).to eq(16)
      # Cumulative cost table, keyed by integer attribute value.
      expect(a[:cost][7]).to eq(-3)
      expect(a[:cost][10]).to eq(0)
      expect(a[:cost][16]).to eq(12)
    end
  end

  describe '.races' do
    it 'offers only the configured playable sub-races, in order' do
      keys = CharacterCreation.races.map { |r| r[:key] }
      expect(keys).to eq(%w[human hill_dwarf mountain_dwarf high_elf wood_elf
                            forest_gnome rock_gnome halfling satyr])
    end

    it 'never offers abstract parent races or the half-races' do
      keys = CharacterCreation.races.map { |r| r[:key] }
      expect(keys).not_to include('humanoid', 'fey', 'animal', 'dwarf', 'elf', 'gnome',
                                  'half_orc', 'half_elf')
    end

    it 'resolves each race’s accumulated attribute modifiers' do
      by_key = CharacterCreation.races.each_with_object({}) { |r, h| h[r[:key]] = r }
      expect(by_key['human'][:adjustments]).to eq(
        'str' => 1, 'dex' => 1, 'con' => 1, 'int' => 1, 'wis' => 1, 'cha' => 1
      )
      expect(by_key['hill_dwarf'][:adjustments].select { |_, v| v != 0 }).to eq('con' => 2, 'wis' => 2)
      expect(by_key['mountain_dwarf'][:adjustments].select { |_, v| v != 0 }).to eq('str' => 2, 'con' => 2)
      expect(by_key['high_elf'][:adjustments].select { |_, v| v != 0 }).to eq('dex' => 2, 'int' => 2)
      expect(by_key['wood_elf'][:adjustments].select { |_, v| v != 0 }).to eq('dex' => 2, 'wis' => 2)
      expect(by_key['forest_gnome'][:adjustments].select { |_, v| v != 0 }).to eq('dex' => 2, 'int' => 2)
      expect(by_key['rock_gnome'][:adjustments].select { |_, v| v != 0 }).to eq('con' => 2, 'int' => 2)
      expect(by_key['halfling'][:adjustments].select { |_, v| v != 0 }).to eq('cha' => 2, 'dex' => 2)
      expect(by_key['satyr'][:adjustments].select { |_, v| v != 0 }).to eq('dex' => 2, 'cha' => 2)
    end
  end

  describe '.blob classes' do
    let(:by_key) { CharacterCreation.classes.each_with_object({}) { |c, h| h[c[:key]] = c } }

    it 'includes the Sorcerer class added in character creation' do
      expect(by_key).to have_key('sorcerer')
    end

    it 'categorizes every Skill into aligned / unaligned / opposed for a class' do
      groups = by_key['fighter'][:skill_groups]
      total = groups[:aligned].length + groups[:unaligned].length + groups[:opposed].length
      expect(total).to eq(CharacterCreation.pickable_skill_keys.length)
      expect(groups[:aligned]).to include('athletics')
    end

    it 'surfaces level-1 abilities for the class' do
      expect(by_key['fighter'][:abilities]).to include('Weapon Training', 'Armor Training')
    end
  end

  describe '.blob spell_selection' do
    let(:by_key) { CharacterCreation.classes.each_with_object({}) { |c, h| h[c[:key]] = c } }

    it 'gives Wizards Arcane Study: half Intelligence + level^2 + 5 AP, any arcana spell' do
      sel = by_key['wizard'][:spell_selection]
      expect(sel[:mode]).to eq('prepared')
      expect(sel[:budget_by_int][20]).to eq(16) # 20 / 2 + 1 * 1 + 5 at level 1
      fire = sel[:series].find { |s| s[:series] == 'Fire' }
      expect(fire[:versions].reject { |v| v[:locked] }.map { |v| [v[:name], v[:cost]] }).to eq([['Fire Dart', 1], ['Fire Burst', 2]])
      expect(fire[:versions].select { |v| v[:locked] }).to all(include(unlock_level: be > 1))
      expect(sel[:series].map { |s| s[:series] }).not_to include('Sacred Flame')
    end

    it 'gives Sorcerers level^2 + 5 Spell Points on Arcana spell versions up to Tier 1' do
      sel = by_key['sorcerer'][:spell_selection]
      expect(sel[:mode]).to eq('spontaneous')
      expect(sel[:budget_by_int].values.uniq).to eq([6]) # 1 * 1 + 5, whatever the Intelligence
      fire = sel[:series].find { |s| s[:series] == 'Fire' }
      expect(fire[:versions].reject { |v| v[:locked] }.map { |v| [v[:name], v[:cost]] }).to eq([['Fire Dart', 1], ['Fire Burst', 2]])
      # Tiers 2 and up are learnable by a Sorcerer, but not at level 1, so they show locked.
      names = sel[:series].map { |s| s[:series] }
      expect(names).to include('Charm')
      # Arcane spells only: nothing cast with Invocation, Druidic or Perform alone.
      expect(names).not_to include('Heal', 'Entangle', 'Mockery')
      hold = sel[:series].find { |s| s[:series] == 'Paralysis' }
      expect(hold[:versions].select { |v| v[:locked] }.map { |v| v[:name] }).to eq(['Lesser Paralyze', 'Paralyze'])
    end

    it 'gives Bards level^2 / 2 + 4 Spell Points on Perform spells' do
      sel = by_key['bard'][:spell_selection]
      expect(sel[:mode]).to eq('spontaneous')
      expect(sel[:budget_by_int].values.uniq).to eq([4])
      names = sel[:series].map { |s| s[:series] }
      expect(names).to include('Mockery', 'Charm')
      # Every offered spell is castable with a perform_ skill, or one of the Bard's extra spells (Sift).
      expect(names).to include('Sift')
      every_perform = (names - ['Sift']).all? do |name|
        skills = Array(Abilities.catalog.ability(name)['skills'])
        skills = ['arcana'] if skills.empty?
        skills.any? { |s| s.start_with?('perform') }
      end
      expect(every_perform).to be(true)
      mockery = sel[:series].find { |s| s[:series] == 'Mockery' }
      expect(mockery[:versions].reject { |v| v[:locked] }.map { |v| v[:name] }).to eq(['Petty Mockery', 'Biting Words'])
    end

    it 'does not offer archetypes or NPC classes at creation (archetypes are chosen at level 3)' do
      expect(by_key).not_to have_key('arcane_trickster')
      expect(by_key).not_to have_key('poisoner')
      expect(by_key).not_to have_key('ranger')
      expect(by_key).not_to have_key('berserker')
      expect(by_key).not_to have_key('warrior')   # npc_class
      expect(by_key).not_to have_key('serf')  # npc_class
      # base classes are still offered
      expect(by_key).to include('barbarian', 'rogue', 'wizard', 'cleric')
    end

    it 'has the Cleric pick a deity and domains (any but anathema)' do
      sel = by_key['cleric'][:spell_selection]
      expect(sel[:mode]).to eq('divine')
      expect(sel[:max_domains]).to eq(2)
      expect(sel[:series_picks]).to eq(8)
      expect(sel[:class_candidates]).to include('Sacred Flame', 'Spiritual Shield')
      # The global domain catalog carries each domain's candidate series.
      war = sel[:domains].find { |d| d[:name] == 'War' }
      expect(war[:spells]).to include('Spiritual Weapon')
      # Each series' lowest version's Tier, for the colour of its name (new_character.md → Spells).
      expect(sel[:series_tiers]).to include('Sacred Flame' => Integer, 'Spiritual Weapon' => Integer)
      # Deities carry favored (ability-granting) and anathema (forbidden) lists.
      karthak = sel[:deities].find { |d| d[:name] == 'Karthak' }
      expect(karthak[:favored]).to include('War')
      expect(karthak[:anathema]).to include('Humility')
    end

    it 'skips the step for attuned casters (Druid) and non-casters (Fighter)' do
      expect(by_key['druid'][:spell_selection]).to be_nil
      expect(by_key['fighter'][:spell_selection]).to be_nil
    end
  end

  describe '.create!' do
    around do |example|
      Dir.mktmpdir do |dir|
        # reset! clears @data_dir, so it must run BEFORE pointing the dataset at
        # the tmpdir — otherwise create! falls back to the real data/ overlay
        # and leaks test PCs into the live campaign file.
        Creatures::Dataset.reset!
        Creatures::Dataset.data_dir = dir
        example.run
      ensure
        Creatures::Dataset.reset!
        Creatures::Dataset.data_dir = nil
      end
    end

    it 'builds and persists a level-1 Player Character' do
      id = CharacterCreation.create!(
        'name' => 'Mira', 'player' => 'Sam', 'race' => 'human', 'class' => 'wizard',
        'attributes' => { 'str' => 8, 'dex' => 14, 'con' => 12, 'int' => 16, 'wis' => 10, 'cha' => 10 },
        'skills' => %w[arcana history], 'spells' => ['Mage Hand', 'Trivial Charm']
      )
      a = Creatures.lookup(id)
      expect(a.name).to eq('Mira')
      expect(a.player).to eq('Sam')
      expect(a.tags).to include('player_character')
      expect(a.class_summary).to eq([['wizard', 1]])
      expect(a.base_attribute_value(:int)).to eq(16)
      # Effective Int = base 16 + Human all:+1 racial + Tier-1 inherent +1.
      expect(a.attribute_value(:int)).to eq(18)
      names = a.granted_abilities.map { |g| g[:name] }
      expect(names).to include('arcane_study', 'Mage Hand', 'Trivial Charm')
    end

    it 'persists a Bard’s Spell Point picks' do
      id = CharacterCreation.create!(
        'name' => 'Lyric', 'race' => 'human', 'class' => 'bard',
        'attributes' => { 'str' => 8, 'dex' => 14, 'con' => 12, 'int' => 12, 'wis' => 10, 'cha' => 16 },
        'skills' => %w[persuasion deception],
        'spells' => ['Petty Mockery', 'Trivial Charm', 'Light', 'Detect Overt Magic']
      )
      bard = Creatures.lookup(id)
      expect(bard.granted_abilities.map { |g| g[:name] })
        .to include('Petty Mockery', 'Trivial Charm', 'Light', 'Detect Overt Magic')
      expect(bard.spell_points.first).to include(mode: 'spontaneous', budget: 4, spent: 4, not_allowed: [], over_tier: [])
    end

    it 'records a deity / domains for the Cleric domain flow' do
      id = CharacterCreation.create!(
        'name' => 'Brother Vael', 'race' => 'hill_dwarf', 'class' => 'cleric',
        'attributes' => { 'str' => 12, 'dex' => 10, 'con' => 14, 'int' => 10, 'wis' => 15, 'cha' => 13 },
        'skills' => %w[healing religion], 'deity' => 'Karthak', 'domains' => %w[War Fire],
        'spells' => ['Spiritual Weapon', 'Heal']
      )
      names = Creatures.lookup(id).granted_abilities.map { |g| g[:name] }
      # A new PC is Tier 1: each picked series up to its Tier 1 version.
      expect(names).to include('Trivial Spiritual Weapon', 'Lesser Spiritual Weapon', 'Heal Petty Wounds')
      expect(names).not_to include('Standard Spiritual Weapon', 'Trivial Ward')
    end

    it 'rejects a character with no name' do
      expect do
        CharacterCreation.create!('race' => 'human', 'class' => 'fighter', 'attributes' => {})
      end.to raise_error(ArgumentError, /name is required/)
    end

    it 'rejects a non-playable race (e.g. an abstract parent)' do
      expect do
        CharacterCreation.create!(
          'name' => 'Y', 'race' => 'humanoid', 'class' => 'fighter', 'attributes' => {}
        )
      end.to raise_error(ArgumentError, /not a playable race/)
    end

    it 'rejects a bare Set Skill key (instance suffix required)' do
      expect do
        CharacterCreation.create!(
          'name' => 'X', 'race' => 'human', 'class' => 'fighter',
          'attributes' => {}, 'skills' => ['craft_']
        )
      end.to raise_error(ArgumentError, /Set Skill/)
    end
  end
end
