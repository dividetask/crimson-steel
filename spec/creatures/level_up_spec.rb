require 'spec_helper'
require 'tmpdir'
require_relative 'fixtures'

# creatures_design.md → Level Up (cases in creatures_tests.md → Level Up).
RSpec.describe 'Level Up', type: :model do
  include CreaturesFixtures

  let(:level_up) { Creatures::LevelUp }
  let(:bard_picks) { %w[biting_words lesser_charm light detect_overt_magic sift faint_illusion] }

  # A Bard 3 on the Player Character breakpoints: Tier 1, with every one of
  # its 8 Spell Points spent. Its next level reaches Tier 2 and 12 points.
  def bard(**over)
    record(**{ id: 9010, name: 'Pim', tags: ['player_character'],
               classes: { bard: { level: 3, choices: { 'spellcasting' => bard_picks.dup } } } }.merge(over))
  end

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
      expect(option(record(classes: { wizard: 3 }))[:purchases]).to be_nil
      expect(option(korth)[:purchases]).to be_nil
      expect(option(brenna)[:purchases]).to be_nil
    end
  end

  describe 'the change' do
    it 'raises the Class by one level' do
      rec = brenna
      expect(level_up.apply(rec, 'barbarian')).to be_nil
      expect(rec[:classes]['barbarian'][:level]).to eq(5)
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
      expect(after.attribute_value(:cha)).to eq(before + (per_tier[2] - per_tier[1]) + 2 * amount)
    end

    it 'refuses an attribute it does not know, and a pick nobody is owed' do
      expect(level_up.apply(bard, 'bard', tier_picks: %w[cha luck])).to eq('Unknown attribute luck.')
      rec = brenna
      expect(level_up.apply(rec, 'barbarian', tier_picks: %w[str])).to eq('No attribute bonus is owed.')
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
      buys = [{ learn: 'Lesser Illusion', replace: 'Faint Illusion' }, { learn: 'Bright Light' }, { learn: 'Vicious Mockery' }]
      expect(level_up.apply(rec, 'bard', tier_picks: %w[cha dex], purchases: buys)).to be_nil
      expect(spells(rec)).to eq(bard_picks - %w[faint_illusion] + %w[lesser_illusion bright_light vicious_mockery])
      sel = Creatures::Advancement.look_up_class('bard')['spell_selection']
      expect(Creatures::SpellPoints.check(sel, spells(rec))[:spent]).to eq(12)
    end

    it 'is refused whole when a purchase breaks a rule' do
      rec = bard
      buys = [{ learn: 'Bright Light' }, { learn: 'Hideous Laughter' }, { learn: 'Grease' }]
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
      rec = record(name: 'Lyr', tags: ['player_character'], classes: { wizard: 1 })
      expect(level_up.apply(rec, 'wizard', purchases: [{ learn: 'Light' }]))
        .to eq('Wizard buys no spell versions when it levels up.')
      expect(rec[:classes]['wizard'][:level]).to eq(1)
    end

    it 'needs a Class the Creature has levels of its own in' do
      rec = bard(classes: { bard: 3, fighter: { level: 1, borrowed: true } })
      expect(level_up.apply(rec, 'rogue')).to eq('Pim has no levels in Rogue.')
      expect(level_up.apply(rec, 'fighter')).to eq('Pim has no levels in Fighter.')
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
      expect(Creatures.level_up(1, 'bard', tier_picks: %w[cha dex], purchases: buys)).to be_nil
      expect(File.exist?(File.join(@dir, 'creatures_data_pcs.yaml'))).to be(true)
      Creatures::Dataset.load!
      ash = Creatures.lookup(1)
      expect([ash.level_for_class('bard'), ash.tier, ash.tier_attribute_advancement]).to eq([4, 2, %i[cha dex]])
      expect(ash.record[:classes]['bard'][:choices]['spellcasting']).to include('lesser_illusion')
      expect(ash.record[:classes]['bard'][:choices]['spellcasting']).not_to include('faint_illusion')
      expect(ash.has_ability('versatile_performance')).to be(true)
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
