require 'spec_helper'
require_relative '../support/archetypes_before'
require 'tmpdir'
require 'creature_modifiers'
require_relative 'fixtures'

# creatures_design.md → Level Up (cases in creatures_tests.md → Level Up).
RSpec.describe 'Level Up', type: :model do
  include CreaturesFixtures

  let(:level_up) { Creatures::LevelUp }
  include ArchetypesBefore
  before { keep_archetypes_as_before }
  let(:bard_picks) { %w[biting_words lesser_charm light detect_overt_magic sift faint_illusion] }

  # A Bard 3 on the Player Character breakpoints: Tier 1, with every one of
  # its 8 Spell Points spent. Its next level reaches Tier 2 and 12 points.
  # Intelligence 12 is 13 at Tier 1 and 14 at Tier 2: the same Skill Pick Budget.
  def bard(**over)
    record(**{ id: 9010, name: 'Pim', tags: ['player_character'],
               attributes: { str: 10, dex: 10, con: 10, int: 12, wis: 10, cha: 10 },
               classes: { bard: { level: 3, choices: { 'spellcasting' => bard_picks.dup } } } }.merge(over))
  end

  def draft(rec, key) = level_up::Draft.new(rec, key)

  def option(rec, key = nil)
    list = level_up.options(rec)
    key ? list.find { |o| o[:class_key] == key } : list.first
  end

  def spells(rec, key = 'bard') = rec[:classes][key][:choices]['spellcasting']

  describe 'what a level would bring' do
    it 'lists each leveling Class with its level and the Tier before and after' do
      rec = bard(classes: { bard: 3, fighter: { level: 1, borrowed: true } })
      expect(level_up.options(rec).map { |o| o.slice(:class_key, :level, :tier, :new_tier) })
        .to eq([{ class_key: 'bard', level: 3, tier: 1, new_tier: 2 }])
    end

    it 'tells the Tier the level would reach under a Tier Override' do
      expect(option(bard)[:tier_by_level]).to be_nil
      expect(option(bard(tier: 1))).to include(new_tier: 1, tier_by_level: 2)
      expect(option(bard(tier: 3))).to include(new_tier: 3, tier_by_level: 2)
    end

    it 'names the abilities the level grants' do
      expect(option(bard)[:gains]).to eq(['versatile_performance'])
      expect(option(brenna)[:gains]).to eq([])
    end

    it 'counts the chosen bonuses the new Tier grants and the list does not hold' do
      expect(option(bard)[:tier_picks]).to eq(2)
      expect(option(bard(tier_attribute_advancement: %i[str con]))[:tier_picks]).to eq(0)
      # Owed until chosen, Tier-Up or not.
      expect(option(bard(tier: 2))[:tier_picks]).to eq(2)
      expect(option(bard(tier: 2, tier_attribute_advancement: %i[cha]))[:tier_picks]).to eq(1)
    end

    it 'offers a Spontaneous Caster its points at the new level and what they buy' do
      buys = option(bard)[:purchases]
      expect(buys[:free]).to eq(4)
      # Once outright, once in place of the lower version it holds.
      expect(buys[:learn].select { |l| l[:name] == 'Lesser Illusion' }.map { |l| l.values_at(:replaces, :cost) })
        .to eq([[nil, 2], ['Faint Illusion', 1]])
      expect(buys[:learn].map { |l| l[:tier] }.max).to eq(1) # a Bard's Spell Tier Limit
    end

    it 'offers no purchases to a Class that buys none when it levels up' do
      expect(option(record(classes: { wizard: { level: 3, choices: { 'spellcasting' => ['light'] } } }))[:purchases]).to be_nil
      expect(option(korth)[:purchases]).to be_nil
      expect(option(brenna)[:purchases]).to be_nil
    end

    it 'offers a Prepared Caster its points while it holds no spell' do
      buys = option(record(classes: { wizard: 3 }))[:purchases]
      expect(buys[:free]).to be > 0
      expect(buys[:learn].map { |l| l[:name] }).to include('Light')
    end
  end

  describe 'the change' do
    it 'raises the Class by one level' do
      rec = record(name: 'Dunn', tier: 2, classes: { fighter: 4 }, tier_attribute_advancement: %i[str con])
      expect(level_up.apply(rec, 'fighter')).to be_nil
      expect(rec[:classes]['fighter'][:level]).to eq(5)
      expect(rec[:tier_attribute_advancement]).to eq(%i[str con])
    end

    it 'asks for the chosen bonuses the new Tier grants, and stores them' do
      rec = bard
      expect(level_up.apply(rec, 'bard')).to eq('Choose 2 attributes to raise.')
      expect(level_up.apply(rec, 'bard', tier_picks: %w[cha])).to eq('Choose 2 attributes to raise.')
      expect(rec[:classes]['bard'][:level]).to eq(3)
      before = Creatures::Accessor.new(rec).attribute_value(:cha)

      expect(level_up.apply(rec, 'bard', tier_picks: %w[cha cha])).to be_nil
      expect(rec[:classes]['bard'][:level]).to eq(4)
      expect(rec[:tier_attribute_advancement]).to eq(%i[cha cha])
      after = Creatures::Accessor.new(rec)
      amount = Creatures::Config.per_tier_inherent_chosen_bonus_amount
      per_tier = Creatures::Config.tier_minimum_inherent_bonus
      expect(after.tier).to eq(2)
      expect(after.attribute_value(:cha)).to eq(before + (per_tier[2] - per_tier[1]) + amount + amount / 2)
    end

    it 'refuses an attribute it does not know, and a pick nobody is owed' do
      expect(level_up.apply(bard, 'bard', tier_picks: %w[cha luck])).to eq('Unknown attribute luck.')
      rec = brenna
      expect(level_up.apply(rec, 'barbarian', archetype: 'berserker', tier_picks: %w[str])).to eq('No attribute bonus is owed.')
      expect(rec[:classes]['barbarian'][:level]).to eq(4)
    end

    it 'reaches no new Tier under a Tier Override' do
      rec = bard(tier: 1)
      expect(option(rec)).to include(tier: 1, new_tier: 1, tier_picks: 0)
      expect(level_up.apply(rec, 'bard')).to be_nil
      expect(Creatures::Accessor.new(rec).tier).to eq(1)
    end

    it 'buys a Spontaneous Caster\'s versions in order, with the new level\'s points' do
      rec = bard
      buys = [{ learn: 'Lesser Illusion', replace: 'Faint Illusion' }, { learn: 'Bright Light' }, { learn: 'Petty Mockery' }]
      expect(level_up.apply(rec, 'bard', tier_picks: %w[cha dex], purchases: buys)).to be_nil
      expect(spells(rec)).to eq(bard_picks - %w[faint_illusion] + %w[lesser_illusion bright_light petty_mockery])
      sel = Creatures::Advancement.look_up_class('bard')['spell_selection']
      expect(Creatures::SpellPoints.check(sel, spells(rec))[:spent]).to eq(12)
    end

    it 'is refused whole when a purchase breaks a rule' do
      rec = bard
      buys = [{ learn: 'Bright Light' }, { learn: 'Laughing Fit' }, { learn: 'Grease' }]
      expect(level_up.apply(rec, 'bard', tier_picks: %w[cha dex], purchases: buys))
        .to eq('Grease costs 2 more than there is left.')
      expect(level_up.apply(rec, 'bard', tier_picks: %w[cha dex], purchases: [{ learn: 'Light' }]))
        .to eq('Light is already known.')
      expect(rec[:classes]['bard'][:level]).to eq(3)
      expect(rec[:tier_attribute_advancement]).to eq([])
      expect(spells(rec)).to eq(bard_picks)
    end

    it 'ignores a purchase left blank' do
      rec = bard
      expect(level_up.apply(rec, 'bard', tier_picks: %w[cha dex], purchases: [{ learn: '' }, { learn: nil }])).to be_nil
      expect(spells(rec)).to eq(bard_picks)
    end

    it 'sells nothing to a Class that buys no spell versions when it levels up' do
      rec = record(name: 'Lyr', tags: ['player_character'],
                   classes: { wizard: { level: 1, choices: { 'spellcasting' => ['light'] } } })
      expect(level_up.apply(rec, 'wizard', purchases: [{ learn: 'Detect Overt Magic' }]))
        .to eq('Wizard buys no spell versions when it levels up.')
      expect(rec[:classes]['wizard'][:level]).to eq(1)
    end

    it 'needs a Class the Creature levels in, or one it could add' do
      rec = bard(classes: { bard: 3, fighter: { level: 1, borrowed: true } })
      expect(level_up.apply(rec, 'fighter')).to eq('Pim cannot take a level in Fighter.')
      expect(level_up.apply(rec, 'berserker')).to eq('Pim cannot take a level in Berserker.')
      expect(level_up.apply(rec, 'warrior')).to eq('Pim cannot take a level in Warrior.')
      expect(level_up.apply(rec, 'dragon')).to eq('Pim cannot take a level in Dragon.')
    end
  end

  describe 'a level in a new Class' do
    it 'is open in any Class but an Archetype, one it has, or the Parent Class of its Archetype' do
      keys = level_up.new_class_keys(bard)
      expect(keys).to include('fighter', 'rogue', 'barbarian', 'cleric', 'wizard')
      expect(keys).not_to include('bard', 'berserker', 'arcane_trickster', 'warrior', 'serf')
      expect(level_up.new_class_keys(vex)).not_to include('rogue', 'arcane_trickster')
      expect(level_up.new_class_keys(vex)).to include('fighter')
    end

    it 'offers an NPC Class to a Creature that is not a Player Character' do
      expect(level_up.new_class_keys(record(classes: { fighter: 1 }))).to include('warrior', 'serf', 'bard')
    end

    it 'trains the Skills of the Multiclass Skill Pick Formula, by its own bonus Skills' do
      rec = bard(tier: 1) # Intelligence 13
      expect(draft(rec, 'fighter').skills_owed).to eq('fighter' => 5) # floor(13 / 4) + 2
      expect(draft(rec, 'rogue').skills_owed).to eq('rogue' => 7)     # floor(13 / 4) + 4
      expect(level_up.apply(rec, 'fighter')).to eq('Choose 5 Skills for Fighter to train.')
      skills = %w[athletics intimidate survival stealth craft_arms]
      expect(level_up.apply(rec, 'fighter', skills: { 'fighter' => skills })).to be_nil
      expect(rec[:classes].keys).to eq(%w[bard fighter])
      expect(rec[:classes]['fighter']).to include(level: 1, skills: skills, choices: {})
      expect(rec[:classes]['bard'][:level]).to eq(3)
    end

    it 'counts toward the Tier, and is asked for its chosen bonuses' do
      rec = bard
      expect(level_up.block(rec, 'fighter')).to include(class_key: 'fighter', level: 0, new_class: true, tier: 1,
                                                        new_tier: 2, tier_picks: 2)
      expect(level_up.apply(rec, 'fighter', skills: { 'fighter' => %w[athletics] })).to eq('Choose 2 attributes to raise.')
    end

    it 'lets a Spontaneous Caster buy with its first level' do
      rec = record(name: 'Dunn', tags: ['player_character'], classes: { fighter: 2 })
      owed = draft(rec, 'sorcerer').skills_owed.fetch('sorcerer')
      skills = %w[arcana athletics intimidate survival stealth acrobatics].first(owed)
      expect(level_up.apply(rec, 'sorcerer', skills: { 'sorcerer' => skills }, purchases: [{ learn: 'Light' }])).to be_nil
      expect(rec[:classes]['sorcerer']).to include(level: 1, choices: { 'spellcasting' => ['light'] })
    end

    it 'lets a Prepared Caster buy its first spells, each needing the versions below it' do
      rec = record(name: 'Dunn', tags: ['player_character'], classes: { fighter: 2 })
      skills = { 'wizard' => %w[arcana athletics intimidate survival stealth acrobatics].first(draft(rec, 'wizard').skills_owed['wizard']) }
      expect(level_up.apply(rec, 'wizard', skills: skills, purchases: [{ learn: 'Lesser Illusion' }]))
        .to eq('Lesser Illusion needs Faint Illusion.')
      expect(level_up.apply(rec, 'wizard', skills: skills, purchases: [{ learn: 'Faint Illusion' }, { learn: 'Light' }])).to be_nil
      expect(rec[:classes]['wizard'][:choices]['spellcasting']).to eq(%w[faint_illusion light])
    end

    it 'asks a Cleric for its deity, its domains and its spell series' do
      rec = record(name: 'Dunn', tags: ['player_character'], classes: { fighter: 2 })
      d = draft(rec, 'cleric')
      expect(d.deity_owed?).to be(true)
      deity   = d.deity_options.first
      domains = d.domain_options(deity).first(d.domain_count(deity))
      series  = d.series_options(domains).first(d.series_count(domains))
      skills  = { 'cleric' => %w[invocation athletics intimidate survival stealth acrobatics].first(d.skills_owed['cleric']) }
      expect(level_up.apply(rec, 'cleric', skills: skills)).to eq('Choose a deity.')
      expect(level_up.apply(rec, 'cleric', skills: skills, deity: deity, domains: domains.first(1), spells: series))
        .to eq("Choose #{domains.length} domains open to #{deity}.")
      expect(level_up.apply(rec, 'cleric', skills: skills, deity: deity, domains: domains, spells: series.first(2)))
        .to eq("Choose #{series.length} spell series.")
      expect(level_up.apply(rec, 'cleric', skills: skills, deity: deity, domains: domains, spells: series)).to be_nil
      expect(rec[:classes]['cleric'][:choices]).to eq('deity' => deity, 'domains' => domains, 'spellcasting' => series)
      expect(draft(rec, 'cleric').deity_owed?).to be(false)
      expect(draft(rec, 'cleric').choose_deity(deity, domains, [])).to eq('Cleric chooses no deity with this level.')
    end

    it 'refuses a domain that is anathema to the deity' do
      rec = record(name: 'Dunn', tags: ['player_character'], classes: { fighter: 2 })
      deity, entry = Creatures::Deities.deities.find { |name, god| Creatures::Deities.selectable?(name) && !Array(god['anathema']).empty? }
      d = draft(rec, 'cleric')
      expect(d.domain_options(deity)).not_to include(*entry['anathema'])
      domains = [entry['anathema'].first] + d.domain_options(deity).first(d.domain_count(deity) - 1)
      skills  = { 'cleric' => %w[invocation athletics intimidate survival stealth acrobatics].first(d.skills_owed['cleric']) }
      expect(level_up.apply(rec, 'cleric', skills: skills, deity: deity, domains: domains, spells: []))
        .to eq("Choose #{domains.length} domains open to #{deity}.")
    end
  end

  describe 'new Skills' do
    it 'are owed when the level raises the Skill Pick Budget: one for each point it rises' do
      rec = bard(attributes: { str: 10, dex: 10, con: 10, int: 10, wis: 10, cha: 10 }) # 11 at Tier 1, 12 at Tier 2
      expect(draft(rec, 'bard').skills_owed).to eq('bard' => 1)
      expect(draft(bard, 'bard').skills_owed).to eq({})
      expect(draft(bard(tier: 1), 'bard').skills_owed).to eq({})
    end

    it 'count the chosen bonuses the level puts on Intelligence' do
      d = draft(bard, 'bard')
      d.raise_attributes(%w[int cha]) # 12 base + 2 inherent + 2 chosen
      expect(d.skills_owed).to eq('bard' => 1)
    end

    it 'are owed to every Class of the Creature\'s own, not to a borrowed one' do
      rec = bard(attributes: { str: 10, dex: 10, con: 10, int: 10, wis: 10, cha: 10 },
                 classes: { bard: 2, fighter: 1, rogue: { level: 2, borrowed: true } })
      expect(draft(rec, 'bard').skills_owed).to eq('bard' => 1, 'fighter' => 1)
    end

    it 'leave out an item, an Ability or a Condition on Intelligence' do
      allow(CreatureModifiers).to receive(:attribute_bonus).and_return(4)
      a = Creatures::Accessor.new(bard)
      expect(a.attribute_value(:int)).to eq(17)
      expect(a.unmodified_attribute_value(:int)).to eq(13)
      expect(level_up.skill_budget(a, 'bard')).to eq(3 + 4) # floor(13 / 4) + 4, not floor(17 / 4) + 4
    end

    it 'are trained in the Class they are owed to, with the level' do
      rec = bard(attributes: { str: 10, dex: 10, con: 10, int: 10, wis: 10, cha: 10 },
                 classes: { bard: { level: 3, skills: %w[deception perform_sing] } })
      picks = { tier_picks: %w[cha cha] }
      expect(level_up.apply(rec, 'bard', **picks)).to eq('Choose 1 Skill for Bard to train.')
      expect(level_up.apply(rec, 'bard', **picks, skills: { 'bard' => %w[stealth arcana] })).to eq('Choose 1 Skill for Bard to train.')
      expect(level_up.apply(rec, 'bard', **picks, skills: { 'bard' => %w[juggling] })).to eq('Unknown Skill juggling.')
      expect(level_up.apply(rec, 'bard', **picks, skills: { 'bard' => %w[perform_] })).to eq('Unknown Skill perform_.')
      expect(level_up.apply(rec, 'bard', **picks, skills: { 'bard' => %w[deception] })).to eq('Bard trains Deception already.')
      expect(level_up.apply(rec, 'bard', **picks, skills: { 'bard' => %w[stealth], 'fighter' => %w[athletics] }))
        .to eq('Fighter trains no new Skill with this level.')
      expect(rec[:classes]['bard']).to include(level: 3, skills: %w[deception perform_sing])

      expect(level_up.apply(rec, 'bard', **picks, skills: { 'bard' => %w[perform_dance] }, performance: 'perform_sing')).to be_nil
      expect(rec[:classes]['bard']).to include(level: 4, skills: %w[deception perform_sing perform_dance])
    end

    it 'are refused when none is owed' do
      expect(level_up.apply(bard, 'bard', tier_picks: %w[cha dex], skills: { 'bard' => %w[stealth] }))
        .to eq('Bard trains no new Skill with this level.')
    end
  end

  describe 'an Archetype' do
    let(:rogue) { record(name: 'Sly', tier: 1, classes: { rogue: { level: 2, skills: %w[stealth], choices: { 'note' => 'kept' } }, fighter: 1 }) }

    it 'is open once the Class has the Archetype Level, and not before' do
      expect(Creatures::Config.archetype_level).to eq(3)
      expect(option(rogue, 'rogue')[:archetypes]).to eq(required: false, keys: %w[arcane_trickster poisoner])
      expect(option(record(tier: 1, classes: { rogue: 1 }))[:archetypes]).to be_nil
      expect(option(record(tier: 1, classes: { fighter: 5 }))[:archetypes]).to be_nil
      expect(level_up.apply(record(name: 'Sly', tier: 1, classes: { rogue: 1 }), 'rogue', archetype: 'poisoner'))
        .to eq('Poisoner cannot be taken with this level.')
    end

    it 'has to be taken when the Class offers the Archetype Required Count' do
      expect(option(brenna)[:archetypes]).to eq(required: true, keys: %w[berserker weretouched_barbarian bloodrager])
      rec = brenna
      expect(level_up.apply(rec, 'barbarian')).to eq('Choose an Archetype for Barbarian.')
      expect(level_up.apply(rec, 'barbarian', archetype: 'poisoner')).to eq('Poisoner cannot be taken with this level.')
      expect(rec[:classes].keys).to eq(%w[barbarian])
    end

    it 'may be left for a later level when the Class offers fewer' do
      rec = rogue
      expect(level_up.apply(rec, 'rogue')).to be_nil
      expect(rec[:classes]['rogue'][:level]).to eq(3)
      expect(option(rec, 'rogue')[:archetypes]).to eq(required: false, keys: %w[arcane_trickster poisoner])
    end

    it 'takes the Class Entry over: its place, level, Skills and choices' do
      rec = rogue
      held = rec[:classes]['rogue'][:skills].dup
      expect(level_up.apply(rec, 'rogue', archetype: 'poisoner', skills: { 'poisoner' => %w[stealth] }))
        .to eq('Poisoner trains no new Skill with this level.')
      expect(level_up.apply(rec, 'rogue', archetype: 'poisoner')).to be_nil
      expect(rec[:classes].keys).to eq(%w[poisoner fighter])
      expect(rec[:classes]['poisoner']).to include(level: 3, skills: held, choices: { 'note' => 'kept' })
      expect { Creatures::Record.validate_archetype_exclusivity!(rec[:classes], rec[:id], nil) }.not_to raise_error
      expect(level_up.new_class_keys(rec)).not_to include('rogue')
      expect(option(rec, 'poisoner')[:archetypes]).to be_nil
    end

    it 'lets an Arcane Trickster buy its first spells with the level' do
      rec = rogue
      expect(level_up.apply(rec, 'rogue', archetype: 'arcane_trickster', purchases: [{ learn: 'Faint Illusion' }])).to be_nil
      expect(rec[:classes]['arcane_trickster']).to include(level: 3)
      expect(rec[:classes]['arcane_trickster'][:choices]['spellcasting']).to eq(%w[faint_illusion])
    end

    it 'asks a Bloodrager for the spells its level gives it, by Tier' do
      rec = record(name: 'Rok', tier: 1, classes: { barbarian: 2 })
      d = draft(rec, 'barbarian')
      d.take_archetype('bloodrager')
      expect(d.spells_owed).to eq(0 => 3, 1 => 1)
      pool   = Creatures::Advancement.spell_pool('arcana')
      cheap  = pool.select { |s| s[:tier].zero? }.map { |s| s[:key] }
      dear   = pool.select { |s| s[:tier] == 1 }.map { |s| s[:key] }
      expect(cheap).to include('Phase')
      expect(dear).to include('Flicker', 'Summon Mount')
      expect(cheap + dear).not_to include('Blink')
      picks  = { archetype: 'bloodrager' }
      expect(level_up.apply(rec, 'barbarian', **picks)).to eq('Choose 3 Tier 0 spells.')
      expect(level_up.apply(rec, 'barbarian', **picks, spells: cheap.first(4))).to eq('Choose 3 Tier 0 spells.')
      expect(level_up.apply(rec, 'barbarian', **picks, spells: cheap.first(3))).to eq('Choose 1 Tier 1 spell.')
      expect(level_up.apply(rec, 'barbarian', **picks, spells: cheap.first(3) + ['Heal'])).to eq('Bloodrager cannot learn Heal.')
      expect(level_up.apply(rec, 'barbarian', **picks, spells: cheap.first(3) + dear.first(1))).to be_nil
      expect(rec[:classes]['bloodrager'][:choices]['spellcasting']).to eq(cheap.first(3) + dear.first(1))

      # Its next level gives one more Tier 0 spell.
      expect(draft(rec, 'bloodrager').spells_owed).to eq(0 => 1)
      expect(level_up.apply(rec, 'bloodrager', spells: [cheap[0]])).to eq("Bloodrager cannot learn #{cheap[0]}.")
      expect(level_up.apply(rec, 'bloodrager', spells: [cheap[3]])).to be_nil
    end

    it 'picks no spell for a Class that learns none this way' do
      expect(level_up.apply(bard, 'bard', tier_picks: %w[cha dex], spells: ['Light'])).to eq('Bard picks no spell with this level.')
    end
  end

  describe 'the Skill Pick Formula' do
    it 'reads floor(…), which division already is' do
      expect(Creatures::Formula.eval('floor(int / 4) + bonus_skills', int: 15, bonus_skills: 2)).to eq(5)
      expect(Creatures::Formula.eval(Creatures::Config.multiclass_skill_pick_formula, int: 8, bonus_skills: 4)).to eq(6)
    end
  end

  describe 'Creatures.level_up' do
    around(:each) do |ex|
      Dir.mktmpdir('level-up') do |dir|
        @dir = dir
        Creatures::Dataset.data_dir = dir
        ex.run
      ensure
        Creatures::Dataset.reset!
      end
    end
    before(:each) { Creatures::Dataset.load! }

    # Ash Windmere (1) is the example Bard 3; Vessa Thornbridge (11) the Sorcerer 4.
    it 'writes the Creature\'s data file, so the level survives a reload' do
      buys = [{ learn: 'Lesser Illusion', replace: 'Faint Illusion' }]
      # Intelligence 15 at Tier 1 is 16 at Tier 2: one more Skill.
      expect(Creatures.level_up(1, 'bard', tier_picks: %w[cha dex], purchases: buys, skills: { 'bard' => %w[craft_baskets] },
                                                  performance: 'perform_dance')).to be_nil
      expect(File.exist?(File.join(@dir, 'creatures_data_pcs.yaml'))).to be(true)
      Creatures::Dataset.load!
      ash = Creatures.lookup(1)
      expect([ash.level_for_class('bard'), ash.tier, ash.tier_attribute_advancement]).to eq([4, 2, %i[cha dex]])
      expect(ash.record[:classes]['bard'][:choices]['spellcasting']).to include('lesser_illusion')
      expect(ash.record[:classes]['bard'][:choices]['spellcasting']).not_to include('faint_illusion')
      expect(ash.has_ability('versatile_performance')).to be(true)
      expect(ash.record[:classes]['bard'][:skills]).to include('craft_baskets')
    end

    it 'returns why it was refused and writes nothing' do
      expect(Creatures.level_up(1, 'bard')).to eq('Choose 2 attributes to raise.')
      expect(Creatures.lookup(1).level_for_class('bard')).to eq(3)
      expect(Dir.children(@dir)).to eq([])
    end

    it 'raises for a Creature that does not exist' do
      expect { Creatures.level_up(10_999_999, 'bard') }.to raise_error(ArgumentError, /no Creature/)
    end

    it 'is listed by the Accessor, per Class' do
      vessa = Creatures.lookup(11).level_up_options
      expect(vessa.map { |o| o.slice(:class_key, :level, :tier, :new_tier, :tier_picks) })
        .to eq([{ class_key: 'sorcerer', level: 4, tier: 2, new_tier: 2, tier_picks: 0 }])
      expect(vessa.first[:purchases][:free]).to eq(9)
    end
  end
end
