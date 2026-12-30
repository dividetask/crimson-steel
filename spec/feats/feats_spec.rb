require 'spec_helper'
require 'creatures'
require 'character_creation'
require 'feat_wizard'
require 'creature_sheet'
require_relative '../creatures/fixtures'

# docs/common/feats/feats_design.md and feats_tests.md.
RSpec.describe Feats do
  F = CreaturesFixtures

  def acc(record) = Creatures::Accessor.new(record)
  def with(record, *feats) = acc(record.merge(feats: feats))
  def feat(name, grant, choice = nil) = { name: name, grant: grant, choice: choice }

  describe 'the catalog' do
    it 'lists only Feats that exist, and Grants only lists that exist' do
      described_class.lists.each_key do |list|
        described_class.offered(list).each { |o| expect(described_class.feat(o[:name])).not_to be_nil, "#{list}: #{o[:name]}" }
      end
      described_class.grants.each { |key, g| expect(described_class.lists).to include(*Array(g['list'])), key }
    end

    it 'names only Feats that exist as Prerequisites' do
      described_class.catalog.each do |name, entry|
        Array(entry['prerequisites']).each do |p|
          expect(described_class.feat(p['feat'])).not_to be_nil, name if p['feat']
        end
      end
    end

    it 'offers every Generic Feat, and the Feats it names, on a list with any_generic' do
      names = described_class.offered('Human Bonus Feats').map { |o| o[:name] }
      expect(names).to include('Armor Proficiency', 'Prodigy', 'Dwarven Magic', 'Elven Study')
      expect(names).not_to include('Weapon Specialization', 'School Specialization', 'Saturation Resistance')
    end

    it 'offers a Skill list by Skill' do
      expect(described_class.offered('Magical Feats').map { |o| o[:name] }).to include('Familiar', 'Quicken Spell')
      expect(described_class.offered('Ritual Magic Feats').map { |o| o[:name] }).to eq(['Spend Thrift', 'Ritual Casting', 'Memorized Rituals'])
      expect(described_class.offered('Martial Feats').map { |o| o[:name] }).to include('Agile', 'Toughness')
      expect(described_class.offered('Martial Feats').map { |o| o[:name] }).not_to include('Greater Cleave', 'Shield Focus')
      expect(described_class.grant_offered(described_class.grant('combat_feat')).map { |o| o[:name] })
        .to include('Greater Cleave', 'Shield Focus', 'Agile')
    end

    it 'offers from a magic Class\'s Slot what its casting Skill offers' do
      offers = ->(key) { described_class.grant_offered(described_class.grant(key)) }
      expect(offers.call('performance_feat')).to eq(offers.call('perform_feat'))
      expect(offers.call('casting_feat')).to eq(offers.call('invocation_feat'))
    end
  end

  describe 'Slots' do
    def rows(record) = described_class.slots(acc(record)).map { |s| s.values_at(:grant, :source, :count) }

    it 'gives a Race its Slot, and a Race without a Feat Grant none' do
      expect(rows(F.brenna)).to include(['bonus_feat', 'race', 1])
      expect(rows(F.korth)).to include(['bonus_racial_feat_dwarf', 'race', 1])
      expect(rows(F.vex)).to include(['bonus_racial_feat_elf', 'race', 1])
      expect(rows(F.birch).map { |r| r[1] }).not_to include('race')
    end

    it 'gives a Class the Slots its levels list' do
      expect(rows(F.brenna)).to include(['combat_feat', 'class', 1])
      expect(rows(F.birch)).to include(['performance_feat', 'class', 1])
      expect(rows(F.korth)).to include(['casting_feat', 'class', 1])
      first = F.record(race: 'human', classes: { barbarian: 1 })
      expect(rows(first)).not_to include(['combat_feat', 'class', 1])
    end

    it 'gives a Skill one Slot per Skill Ranks Per Feat ranks' do
      per = described_class.config['Skill Ranks Per Feat']
      brenna = acc(F.brenna)
      expect(rows(F.brenna)).to include(['martial_feat', 'skill', brenna.ranks_for('martial') / per])
      low = F.record(classes: { wizard: 1 })
      expect(rows(low).map(&:first)).not_to include('martial_feat')
    end

    it 'gives each Magical Skill its own Slots, and no other casting Skill any' do
      grants = described_class.grants.select { |_, g| g['source'] == 'skill' }.transform_values { |g| g['skill'] }
      expect(grants).to eq('martial_feat' => 'martial', 'arcana_feat' => 'arcana',
                           'restricted_magic_feat' => 'restricted_magic', 'evocation_feat' => 'evocation',
                           'invocation_feat' => 'invocation', 'druidic_feat' => 'druidic',
                           'perform_feat' => 'perform_', 'healing_feat' => 'healing', 'skill_feat' => 'any',
                           'athletics_feat' => 'athletics', 'acrobatics_feat' => 'acrobatics',
                           'appraisal_feat' => 'appraisal', 'craft_feat' => 'craft_', 'disguise_feat' => 'disguise')
      per = described_class.config['Skill Ranks Per Feat']
      korth = acc(F.korth.merge(classes: F.normalize_classes(cleric: { level: 6, skills: %w[invocation arcana] })))
      expect(described_class.slots(korth).map { |s| s.values_at(:grant, :count) })
        .to include(['invocation_feat', korth.ranks_for('invocation') / per])
      expect(korth.ranks_for('invocation')).to be >= per
    end

    it 'offers a Magical Skill the Magical, Ritual Magic and Skill Feats, and Healing the Ritual Magic and Skill Feats' do
      lists = ->(key) { described_class.grant_lists(described_class.grant(key)) }
      %w[arcana_feat restricted_magic_feat evocation_feat invocation_feat druidic_feat perform_feat].each do |key|
        expect(lists.call(key)).to eq(['Magical Feats', 'Ritual Magic Feats', 'Skill Feats']), key
      end
      expect(lists.call('healing_feat')).to eq(['Ritual Magic Feats', 'Skill Feats'])
      expect(described_class.magical_skills).to eq(%w[arcana restricted_magic evocation invocation druidic perform_])
      expect(described_class.list_label(described_class.grant('arcana_feat'))).to eq('Magical Feats and Ritual Magic Feats and Skill Feats')
    end

    it 'earns each Perform skill its own Slots, bound to that Perform skill alone' do
      record = F.birch.merge(classes: F.normalize_classes(bard: { level: 6, skills: %w[perform_sing perform_dance] }))
      bard = acc(record)
      per  = described_class.config['Skill Ranks Per Feat']
      rows = described_class.slots(bard).select { |s| s[:grant] == 'perform_feat' }
      expect(rows.map { |s| s.values_at(:key, :skill, :from, :count) })
        .to eq([['perform_feat@perform_dance', 'perform_dance', 'Perform (Dance)', bard.ranks_for('perform_dance') / per],
                ['perform_feat@perform_sing', 'perform_sing', 'Perform (Sing)', bard.ranks_for('perform_sing') / per]])
      sung = with(record, feat('Silent Spell', 'perform_feat').merge(skill: 'perform_sing'))
      held = described_class.held(sung).first
      expect(described_class.applies_with?(held, 'perform_sing')).to be(true)
      expect(described_class.applies_with?(held, 'perform_dance')).to be(false)
      expect(described_class.refused(sung, 'perform_feat@perform_sing', 'Silent Spell')).to match(/for Perform \(Sing\) already/)
      expect(described_class.refused(sung, 'perform_feat@perform_dance', 'Silent Spell')).to be_nil
    end

    it 'binds a Bard\'s Class Feat to the one trained Perform skill picked for it' do
      take = ->(a, skill) { described_class.refused(a, 'performance_feat', 'Silent Spell', skill: skill) }
      expect(take.call(acc(F.birch), 'perform_sing')).to be_nil
      expect(take.call(acc(F.birch), nil)).to eq('Choose a trained Perform skill.')
      expect(take.call(acc(F.birch), 'perform_brass')).to eq('Choose a trained Perform skill.')

      rec = F.birch.dup
      expect(Creatures.add_feat(rec, grant: 'performance_feat', feat: 'Silent Spell', skill: 'perform_sing')).to be_nil
      expect(rec[:feats]).to eq([{ name: 'Silent Spell', grant: 'performance_feat', choice: nil, skill: 'perform_sing' }])
      expect(described_class.applies_with?(rec[:feats].first, 'perform_dance')).to be(false)
      expect(take.call(acc(rec), 'perform_dance')).to match(/no open Feat Slot/)
    end

    it 'keeps a Bard\'s Class Feat saved without its Perform skill working with all of them, its Slot spent' do
      bard   = with(F.birch, feat('Silent Spell', 'performance_feat'))
      classy = described_class.held(bard).first
      expect(%w[perform_sing perform_dance arcana].map { |s| described_class.applies_with?(classy, s) }).to eq([true, true, false])
      expect(described_class.open_slots(bard).map { |s| s[:grant] }).not_to include('performance_feat')
    end

    it 'does not offer a pending Feat, and gives nothing for one held' do
      expect(described_class.offered('Martial Feats').map { |o| o[:name] }).to include('Weapon Specialization')
      allow(described_class).to receive(:pending?).and_wrap_original { |m, n| n == 'Weapon Specialization' || m.call(n) }
      names = described_class.offered('Martial Feats').map { |o| o[:name] }
      expect(names).not_to include('Weapon Specialization')
      fighter = F.record(race: 'human', classes: { fighter: 12 })
      expect(described_class.refused(acc(fighter), 'martial_feat', 'Weapon Specialization', 'Axes')).to match(/not on the Martial Feats and Skill Feats list/)
      expect(described_class.active?(acc(fighter), feat('Weapon Specialization', 'martial_feat', 'Axes'))).to be(false)
    end

    it 'offers Ritual Casting for Invocation to a Creature that is no Cleric' do
      wizard = acc(F.record(race: 'human', classes: F.normalize_classes(wizard: { level: 12, skills: %w[invocation] })))
      expect(described_class.refused(wizard, 'invocation_feat', 'Ritual Casting')).to be_nil
    end

    it 'offers a Healing Slot the Ritual Magic Feats' do
      healer = acc(F.korth.merge(classes: F.normalize_classes(cleric: { level: 6, skills: %w[invocation healing] })))
      slot = described_class.pickable_slots(healer).find { |s| s[:grant] == 'healing_feat' }
      expect(slot[:feats].map { |f| f[:name] }).to eq(['Spend Thrift', 'Ritual Casting', 'Memorized Rituals', 'Skill Specialization', 'Methodical', 'Multidisciplinary'])
    end

    it 'binds a Class Slot to the Skill of the Class that gives it' do
      skill = ->(record, grant) { described_class.slots(acc(record)).find { |s| s[:grant] == grant }[:skill] }
      expect(skill.call(F.brenna, 'combat_feat')).to eq('martial')
      expect(skill.call(F.korth, 'casting_feat')).to eq('invocation')
      expect(skill.call(F.birch, 'performance_feat')).to eq('perform_')
      expect(skill.call(F.brenna, 'bonus_feat')).to be_nil
    end

    it 'counts a Slot as open until a Feat is taken from its Grant' do
      open = ->(a) { described_class.open_slots(a).map { |s| s[:grant] } }
      expect(open.call(acc(F.vex))).to include('bonus_racial_feat_elf')
      expect(open.call(with(F.vex, feat('Envoy', 'bonus_racial_feat_elf')))).not_to include('bonus_racial_feat_elf')
    end

    it 'leaves out of the pickable Slots one whose list is empty' do
      halfling = F.record(race: 'halfling', tags: ['player_character'])
      expect(described_class.open_slots(acc(halfling)).map { |s| s[:grant] }).to eq(['bonus_racial_feat_halfling'])
      expect(described_class.pickable_slots(acc(halfling))).to eq([])
    end
  end

  describe 'taking a Feat' do
    def refused(a, grant, name, choice = nil) = described_class.refused(a, grant, name, choice)

    it 'takes a Feat on the list of an open Slot' do
      expect(refused(acc(F.vex), 'bonus_racial_feat_elf', 'Envoy')).to be_nil
    end

    it 'refuses a Feat that is not on the list, and a Grant with no open Slot' do
      expect(refused(acc(F.vex), 'bonus_racial_feat_elf', 'Rock Runner')).to match(/not on the Elven Feats list/)
      expect(refused(acc(F.birch), 'bonus_feat', 'Prodigy')).to match(/no open Feat Slot/)
      taken = with(F.vex, feat('Envoy', 'bonus_racial_feat_elf'))
      expect(refused(taken, 'bonus_racial_feat_elf', 'Drow Heritage')).to match(/no open Feat Slot/)
    end

    it 'checks a Race Prerequisite against the Race and its parents' do
      expect(refused(acc(F.vex), 'bonus_racial_feat_elf', 'Elven Study', 'Light')).to be_nil
      wood = acc(F.vex.merge(race: 'wood_elf'))
      expect(refused(wood, 'bonus_racial_feat_elf', 'Elven Study', 'Light')).to eq('Elven Study requires the High Elf race.')
    end

    it 'checks an Ability Prerequisite against the Race' do
      expect(described_class.unmet(acc(F.record(race: 'orc')), 'Superior Low Light')).to be_nil
      expect(described_class.unmet(acc(F.record(race: 'human')), 'Superior Low Light')).to eq('Low Light Vision')
      expect(refused(acc(F.record(race: 'human')), 'bonus_feat', 'Superior Low Light'))
        .to eq('Superior Low Light requires Low Light Vision.')
    end

    it 'checks an Attribute Prerequisite against the default minimum, without items or Conditions' do
      min = described_class.config['Default Attribute Prerequisite']
      weak = F.record(race: 'human', attributes: { str: 10, dex: 10, con: 10, int: 10, wis: 10, cha: 10 },
                      classes: { fighter: 6 })
      expect(refused(acc(weak), 'martial_feat', 'Agile')).to eq("Agile requires #{min}+ Dexterity.")
      strong = weak.merge(attributes: weak[:attributes].merge(dex: min))
      expect(refused(acc(strong), 'martial_feat', 'Agile')).to be_nil
    end

    it 'holds Weapon Specialization for one group as many times as its Tier' do
      fighter = F.record(race: 'human', classes: { fighter: 12 })
      tier = acc(fighter).tier
      spec = Array.new(tier) { feat('Weapon Specialization', 'martial_feat', 'Light Blades') }
      expect(refused(with(fighter, *spec[1..]), 'martial_feat', 'Weapon Specialization', 'Light Blades')).to be_nil
      expect(refused(with(fighter, *spec), 'martial_feat', 'Weapon Specialization', 'light blades'))
        .to match(/#{tier} times already, the most at Tier #{tier}/)
      expect(refused(with(fighter, *spec), 'martial_feat', 'Weapon Specialization', 'Axes')).to be_nil
      held = with(fighter, *spec, *spec)
      expect(described_class.competency(held, 'weapon_attack', weapon_groups: ['Light Blades'])).to eq(tier)
      expect(described_class.competency(with(fighter, spec.first), 'weapon_attack', weapon_groups: ['Light Blades'])).to eq(1)
    end

    it 'holds Skill Specialization for one part up to the Tier' do
      entry = described_class.feat('Skill Specialization')
      expect(entry['stacks']).to eq('tier')
      expect(described_class.stack_max(acc(F.record(race: 'human', classes: { fighter: 1 })), entry)).to eq(1)
    end

    it 'holds a Feat once unless it is Repeatable, and a Repeatable one once per Choice' do
      fighter = F.record(race: 'human', classes: { fighter: 12 })
      careful = with(fighter, feat('Methodical', 'martial_feat'))
      expect(refused(careful, 'martial_feat', 'Methodical')).to match(/has Methodical already/)
      expect(refused(with(fighter), 'martial_feat', 'Greater Cleave')).to match(/not on the/)
      expect(refused(with(fighter), 'martial_feat', 'Skill Specialization')).to match(/not on the/)
    end

    it 'holds a Feat once for each Skill it is bound to' do
      cleric = F.korth.merge(classes: F.normalize_classes(cleric: { level: 6, skills: %w[invocation arcana] }))
      silent = with(cleric, feat('Silent Spell', 'invocation_feat'))
      expect(refused(silent, 'arcana_feat', 'Silent Spell')).to be_nil
      expect(refused(silent, 'casting_feat', 'Silent Spell')).to eq("#{silent.name} has Silent Spell for Invocation already.")
      tier = [acc(cleric).tier, 1].max
      full = with(cleric, *[feat('School Specialization', 'invocation_feat', 'enchantment')] * tier)
      expect(refused(full, 'arcana_feat', 'School Specialization', 'enchantment')).to be_nil
      expect(refused(full, 'casting_feat', 'School Specialization', 'enchantment')).to match(/#{tier} times already/)
      expect(refused(with(cleric, *[feat('School Specialization', 'invocation_feat', 'enchantment')] * (tier - 1)),
                     'casting_feat', 'School Specialization', 'enchantment')).to be_nil
    end

    it 'holds a Feat marked once only once, whatever Skill it is bound to' do
      cleric = F.korth.merge(classes: F.normalize_classes(cleric: { level: 6, skills: %w[invocation arcana] }))
      held = with(cleric, feat('Familiar', 'invocation_feat'))
      expect(refused(acc(cleric), 'arcana_feat', 'Familiar')).to be_nil
      expect(refused(held, 'arcana_feat', 'Familiar')).to eq("#{held.name} has Familiar already.")
    end

    it 'asks for the Choice the Feat names, from its own options' do
      expect(refused(acc(F.vex), 'bonus_racial_feat_elf', 'Elven Study')).to match(/choose 1/)
      expect(refused(acc(F.vex), 'bonus_racial_feat_elf', 'Elven Study', 'Rain of Fire')).to eq('Elven Study cannot take Rain of Fire.')
      expect(refused(acc(F.vex), 'bonus_racial_feat_elf', 'Envoy', 'Light')).to eq('Envoy asks for no choice.')
      expect(refused(acc(F.brenna), 'bonus_feat', 'Prodigy', %w[str])).to match(/choose 2/)
      expect(refused(acc(F.brenna), 'bonus_feat', 'Prodigy', %w[str con])).to be_nil
    end

    it 'lets a Bard\'s Class Feat specialize in any school' do
      %w[enchantment illusion amplification dampening].each do |school|
        expect(refused(acc(F.birch), 'performance_feat@perform_sing', 'School Specialization', school)).to be_nil, school
      end
    end

    it 'holds a list to the Choice it fixes' do
      fixed = described_class.lists.merge('Elven Feats' => { 'feats' => [{ 'feat' => 'Elven Study', 'choice' => 'Light' }] })
      allow(described_class).to receive(:lists).and_return(fixed)
      allow(described_class).to receive(:kept_lists).and_return({})
      expect(refused(acc(F.vex), 'bonus_racial_feat_elf', 'Elven Study', 'Light')).to be_nil
      expect(refused(acc(F.vex), 'bonus_racial_feat_elf', 'Elven Study', 'Message')).to match(/only for Light/)
    end

    it 'narrows a spell Choice by the Feat\'s filter' do
      values = ->(name) { described_class.choice_question(acc(F.brenna), name)[:options].map { |o| o[:value] } }
      expect(values.call('Elven Study')).to contain_exactly('Detect Overt Magic', 'Fire Dart', 'Light', 'Mage Hand', 'Message')
      expect(values.call('Magical Training')).to include('Light', 'Fire Dart')
      expect(values.call('Magical Training')).not_to include('Fire Burst')
      expect(values.call('Dwarven Magic')).to include('Fire Burst')
      expect(values.call('Dwarven Magic')).not_to include('Fire Dart')
    end
  end

  describe 'a held Feat' do
    it 'grants the Spell it chose as a spell-like ability, and the abilities it names' do
      study = with(F.vex, feat('Elven Study', 'bonus_racial_feat_elf', 'Light'))
      expect(study.granted_abilities).to include({ name: 'Light', source: 'feat:Elven Study' })
      envoy = with(F.vex, feat('Envoy', 'bonus_racial_feat_elf'))
      expect(envoy.granted_abilities).to include({ name: 'Emergency Languages', source: 'feat:Envoy' })
      expect(Abilities.lookup('Languages', axis_index: 1)['name']).to eq('Emergency Languages')
      drow = with(F.record(race: 'human'), feat('Drow Heritage', 'bonus_feat'))
      expect(drow.granted_abilities).to include({ name: 'low_light_vision', source: 'feat:Drow Heritage' })
    end

    it 'is inactive, and grants nothing, while a Prerequisite is not met' do
      wood = with(F.vex.merge(race: 'wood_elf'), feat('Elven Study', 'bonus_racial_feat_elf', 'Light'))
      expect(described_class.active?(wood, wood.feats.first)).to be(false)
      expect(wood.granted_abilities.map { |g| g[:name] }).not_to include('Light')
      expect(described_class.open_slots(wood).map { |s| s[:grant] }).not_to include('bonus_racial_feat_elf')
    end

    it 'is inactive while the Feat it requires is' do
      fighter = F.record(race: 'human', classes: { fighter: 12 },
                         attributes: { str: 14, dex: 10, con: 10, int: 10, wis: 10, cha: 10 })
      a = with(fighter, feat('Greater Cleave', 'martial_feat'))
      expect(described_class.unmet(a, 'Greater Cleave')).to eq('Cleave')
      a = with(fighter, feat('Cleave', 'martial_feat'), feat('Greater Cleave', 'martial_feat'))
      expect(described_class.unmet(a, 'Greater Cleave')).to be_nil
    end
  end

  describe 'the Skill a Feat is bound to' do
    it 'binds a Feat from a Skill Slot to that Skill, and one from a Class Slot to the Skill of its Class' do
      silent = feat('Silent Spell', 'invocation_feat')
      expect(described_class.bound_skill(silent)).to eq('invocation')
      expect(described_class.spell_skill(silent)).to eq('invocation')
      expect(described_class.applies_with?(silent, 'invocation')).to be(true)
      expect(described_class.applies_with?(silent, 'arcana')).to be(false)
      classy = with(F.korth, feat('Silent Spell', 'casting_feat'))
      held   = described_class.held(classy).first
      expect(held[:skill]).to eq('invocation')
      expect(described_class.applies_with?(held, 'arcana')).to be(false)
      expect(described_class.bound_skill(feat('Cleave', 'combat_feat'))).to eq('martial')
      expect(described_class.bound_skill(feat('Prodigy', 'bonus_feat'))).to be_nil
      expect(described_class.spell_skill(feat('Agile', 'martial_feat'))).to be_nil
    end

    it 'says on the sheet which Skill a Magical Feat works with' do
      a = with(F.korth, feat('Silent Spell', 'invocation_feat'))
      lines = CreatureSheet.feats(a).to_h { |l| [l[:name], l[:description]] }
      expect(lines['Feat: Silent Spell']).to start_with('Invocation spells only. ')
      a = with(F.korth, feat('Still Spell', 'casting_feat'))
      expect(CreatureSheet.feats(a).first[:description]).to start_with('Invocation spells only. ')
    end
  end

  describe 'the Record' do
    it 'reads a Feat saved with a renamed Grant as held from the new one' do
      raw = { 'id' => 9103, 'name' => 'X', 'race' => 'human',
              'attributes' => { 'str' => 9, 'dex' => 14, 'con' => 9, 'int' => 9, 'wis' => 9, 'cha' => 9 },
              'feats' => [{ 'feat' => 'Agile', 'grant' => 'base_attack_bonus_feat' }] }
      expect(Creatures::Record.normalize(raw)[:feats]).to eq([{ name: 'Agile', grant: 'martial_feat', choice: nil }])
    end

    it 'reads and writes the Feats a Creature holds' do
      raw = { 'id' => 9100, 'name' => 'Vex', 'race' => 'high_elf',
              'attributes' => { 'str' => 9, 'dex' => 19, 'con' => 13, 'int' => 14, 'wis' => 15, 'cha' => 15 },
              'advancement' => { 'classes' => { 'wizard' => 1 } },
              'feats' => [{ 'feat' => 'Elven Study', 'grant' => 'bonus_racial_feat_elf', 'choice' => 'Light' },
                          { 'feat' => 'Prodigy', 'grant' => 'bonus_feat', 'choice' => %w[str con] }] }
      rec = Creatures::Record.normalize(raw)
      expect(rec[:feats]).to eq([{ name: 'Elven Study', grant: 'bonus_racial_feat_elf', choice: 'Light' },
                                 { name: 'Prodigy', grant: 'bonus_feat', choice: %w[str con] }])
      expect(Creatures::Record.serialize(rec)['feats']).to eq(raw['feats'])
    end

    it 'reads an old race_choices Elven Study pick as the Feat' do
      raw = { 'id' => 9101, 'name' => 'Lys', 'race' => 'high_elf', 'race_choices' => { 'elven_study' => 'Fire Dart' },
              'attributes' => { 'str' => 9, 'dex' => 19, 'con' => 13, 'int' => 14, 'wis' => 15, 'cha' => 15 },
              'advancement' => { 'classes' => { 'wizard' => 1 } } }
      rec = Creatures::Record.normalize(raw)
      expect(rec[:feats]).to eq([{ name: 'Elven Study', grant: 'bonus_racial_feat_elf', choice: 'Fire Dart' }])
      out = Creatures::Record.serialize(rec)
      expect(out).not_to have_key('race_choices')
      expect(Creatures::Accessor.new(rec).granted_abilities).to include({ name: 'Fire Dart', source: 'feat:Elven Study' })
    end

    it 'refuses a Feat written without its Grant' do
      raw = { 'id' => 9102, 'name' => 'X', 'race' => 'human',
              'attributes' => { 'str' => 9, 'dex' => 9, 'con' => 9, 'int' => 9, 'wis' => 9, 'cha' => 9 },
              'feats' => [{ 'feat' => 'Prodigy' }] }
      expect { Creatures::Record.normalize(raw) }.to raise_error(ArgumentError, /`feat` and `grant`/)
    end
  end

  describe FeatWizard do
    def walk(record, *answers) = described_class.walk(record, answers)

    it 'asks for one Slot at a time, named by its kind, then the Feat\'s Choice' do
      rec = F.vex
      feats = walk(rec)
      expect(feats[:question]).to include(title: 'Elven Feat · 7 Feats left', kind: 'one')
      expect(feats[:summary]).to eq(['Elven Feat'])
      expect(feats[:question][:options].map { |o| o[:value] }).to include('Elven Study', 'Envoy')
      expect(feats[:question][:options].first).to include(:detail, group: 'Elf Feats')
      choice = walk(rec, 'Elven Study')
      expect(choice[:question]).to include(title: 'Elven Study: Spell', kind: 'one')
      done = walk(rec, 'Elven Study', 'Light')
      expect(done[:ready]).to eq(grant: 'bonus_racial_feat_elf', feat: 'Elven Study', choice: 'Light')
      expect(done[:summary].last).to eq('Elven Study (Light)')
    end

    it 'names a Class Slot by its Skill and Class' do
      rec = F.birch.merge(classes: F.normalize_classes(bard: { level: 2, skills: %w[perform_sing] }))
      expect(walk(rec)[:question][:title]).to eq('Perform (Sing) Feat (Bard)')
      done = walk(rec, 'School Specialization', 'dampening')
      expect(done[:ready]).to eq(grant: 'performance_feat', feat: 'School Specialization', choice: 'dampening', skill: 'perform_sing')
    end

    it 'asks a Bard with several Perform skills which one its Class Feat is for' do
      rec = F.birch.merge(classes: F.normalize_classes(bard: { level: 2, skills: %w[perform_sing perform_dance] }))
      asked = walk(rec)[:question]
      expect(asked[:title]).to eq('Perform Feat (Bard): Perform skill')
      expect(asked[:options].map { |o| o[:value] }).to eq(%w[perform_dance perform_sing])
      expect(walk(rec, 'perform_dance')[:question][:title]).to eq('Perform (Dance) Feat (Bard)')
      expect(walk(rec, 'perform_dance', 'Methodical')[:ready])
        .to eq(grant: 'performance_feat', feat: 'Methodical', choice: nil, skill: 'perform_dance')
    end

    it 'takes several picks as one answer, and a weapon group from the groups there are' do
      rec = F.record(race: 'human')
      done = walk(rec, 'Prodigy', 'str;con')
      expect(done[:ready]).to eq(grant: 'bonus_feat', feat: 'Prodigy', choice: %w[str con])
      fighter = F.record(race: 'humanoid', classes: { fighter: 6 })
      asked = walk(fighter, 'Weapon Specialization')[:question]
      expect(asked[:options].map { |o| o[:value] }).to eq(EquipmentTraining.group_names)
      picked = walk(fighter, 'Weapon Specialization', 'Axes')
      expect(picked[:ready][:choice]).to eq('Axes')
      training = walk(fighter, 'Weapon Proficiency')[:question][:options].map { |o| o[:value] }
      expect(training).to include('Axes', 'Whip')
      expect(training).not_to include('Claw')
    end

    it 'has nothing to ask a Creature with no Slot to fill' do
      out = walk(F.record(race: 'satyr'))
      expect(out[:question]).to be_nil
      expect(out[:ready]).to be_nil
    end

    it 'asks again when an answer does not stand' do
      out = walk(F.vex, 'Rock Runner')
      expect(out[:error]).to eq('Choose one of these.')
      expect(out[:answers]).to eq([])
    end
  end
end
