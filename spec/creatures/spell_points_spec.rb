require 'spec_helper'
require_relative 'fixtures'
require 'class_list'

RSpec.describe 'Spell versions bought with points', type: :model do
  include CreaturesFixtures

  let(:points) { Creatures::SpellPoints }

  def selection(class_key)
    Creatures::Advancement.look_up_class(class_key)['spell_selection']
  end

  # Tier is left to the level: a Player Character is Tier 1 to level 3,
  # Tier 2 from level 4.
  def caster(class_key, picks, level:, int: 9)
    record(id: 9101, name: 'Sly', race: 'human', tags: ['player_character'],
           attributes: { str: 7, dex: 13, con: 11, int: int, wis: 13, cha: 11 },
           classes: { class_key => { level: level, skills: %w[arcana stealth],
                                     choices: { 'spellcasting' => picks } } })
  end

  def sheet_line(class_key, picks, **opts)
    Creatures::Accessor.new(caster(class_key, picks, **opts)).spell_points.first
  end

  describe 'Arcane Study' do
    let(:sel) { selection('arcane_trickster') }

    it 'gives a Wizard arcana and craft spells, and an Arcane Trickster arcana ones alone' do
      craft = { 'skills' => ['craft_masonry'], 'school' => 'enchantment' }
      expect(points.in_pool?(selection('wizard'), craft)).to be(true)
      expect(points.in_pool?(selection('wizard'), craft.merge('skills' => ['craft_']))).to be(true)
      expect(points.in_pool?(selection('wizard'), craft.merge('skills' => ['druidic']))).to be(false)
      expect(points.in_pool?(sel, craft)).to be(false)
      expect(points.allowed_series(selection('wizard'))).to include('Warded Walls')
      expect(ClassList.spellcasting_note(Creatures::Advancement.look_up_class('wizard'))).to include('any arcana or craft spell')
    end

    it 'gives a Sorcerer every spell a Wizard can learn, and no other' do
      expect(points.allowed_series(selection('sorcerer'))).to match_array(points.allowed_series(selection('wizard')))
    end

    it 'gives Sorcerers and Bloodragers craft spells, cast with evocation' do
      expect(points.allowed_series(selection('sorcerer'))).to include('Warded Walls', 'Daze')
      expect(points.allowed_series(selection('bloodrager'))).to include('Warded Walls', 'Daze')
      expect(%w[sorcerer bloodrager].map { |c| Creatures::Advancement.casting_skill(c) }).to eq(%w[evocation evocation])
    end

    it 'costs 1 AP at Tier 0, doubling each Tier' do
      expect((0..5).map { |t| points.cost(sel, t) }).to eq([1, 2, 4, 8, 16, 32])
    end

    it 'budgets Quarter Mod Intelligence + 2 per level + 2, from level 3' do
      expect(points.budget(sel, level: 4, int: 9)).to eq(12)
      expect(points.budget(sel, level: 2, int: 20)).to eq(0)
    end

    it 'allows arcana enchantment and illusion spells plus the roguish extras' do
      allowed = points.allowed_series(sel)
      expect(allowed).to include('Phantasm', 'Hideous Laughter', 'Illusion', 'Illusion of Calm', 'Blur', 'Mage Hand', 'Message')
      expect(allowed).not_to include('Fire', 'Web', 'Heal', 'Light', 'Dazzle', 'Spark Shower', 'Rending Chord')
    end

    it 'spends AP per version and reports missing lower versions' do
      out = sheet_line(:arcane_trickster, ['Message', 'Laughing Fit', 'Phantasmal Speech'], level: 4)
      expect(out).to include(mode: 'prepared', spent: 5)
      expect(out[:missing]).to contain_exactly('Giggles', 'Fleeting Sound')
    end

    it 'flags a spell the class may not study' do
      expect(sheet_line(:arcane_trickster, ['Fire Dart'], level: 4)[:not_allowed]).to eq(['Fire Dart'])
    end

    it 'keeps advanced spells for the Classes that learn them' do
      expect(points.allowed_series(sel)).not_to include('Paralysis')
      expect(Creatures::Advancement.spell_pool('arcana').map { |s| s[:key] }).to include('Daze').and(satisfy { |keys| !keys.include?('Paralysis') })
      feat = Feats.spell_options({ 'choice_filter' => { 'tier' => 0, 'skill' => 'arcana' } }).map { |o| o[:value] }
      expect(feat).to include('Daze').and(satisfy { |names| !names.include?('Stiffen') })
      expect(sheet_line(:arcane_trickster, ['Lesser Paralyze'], level: 4)[:not_allowed]).to eq(['Lesser Paralyze'])
      expect(points.allowed_series(selection('wizard'))).to include('Paralysis')
    end

    it 'holds an Arcane Trickster to Tier 1 spells before level 6' do
      picks = ['Trivial Charm', 'Lesser Charm', 'Standard Charm']
      expect(sheet_line(:arcane_trickster, picks, level: 5)).to include(max_tier: 1, over_tier: ['Standard Charm'])
      expect(sheet_line(:arcane_trickster, picks, level: 6)).to include(max_tier: 2, over_tier: [])
    end

    it "gives a Bloodrager the Arcane Trickster's progression, from level alone" do
      blood = selection('bloodrager')
      expect((1..9).map { |l| points.budget(blood, level: l) }).to eq((1..9).map { |l| points.budget(sel, level: l, int: 16) })
      tiers = ->(s) { (3..9).map { |l| points.max_tier(s, level: l, tier: l < 4 ? 1 : l < 8 ? 2 : 3) } }
      expect(tiers.(blood)).to eq(tiers.(sel)).and eq([1, 1, 1, 2, 2, 3, 3])
      expect(sheet_line(:bloodrager, ['Standard Charm'], level: 5)).to include(over_tier: ['Standard Charm'], missing: [])
      expect(sheet_line(:bloodrager, ['Standard Charm'], level: 6)).to include(over_tier: [])
    end

    it 'grants a Bloodrager the spells it picked' do
      granted = Creatures::Accessor.new(caster(:bloodrager, ['trivial_charm'], level: 3)).granted_abilities
      expect(granted).to include(hash_including(name: 'trivial_charm', source: 'class:bloodrager'))
    end
  end

  describe 'Spell Points' do
    let(:sorcerer) { selection('sorcerer') }
    let(:bard) { selection('bard') }

    it 'gives a Sorcerer its level squared + 5' do
      expect((1..6).map { |l| points.budget(sorcerer, level: l) }).to eq([6, 9, 14, 21, 30, 41])
    end

    it 'gives a Bard half its level squared + 4' do
      expect((1..6).map { |l| points.budget(bard, level: l) }).to eq([4, 6, 8, 12, 16, 22])
    end

    it 'offers a Bard only spells cast with a Perform skill' do
      allowed = points.allowed_series(bard)
      expect(allowed).to include('Mockery', 'Charm', 'Hearsay', 'Timely Inspiration')
      expect(allowed).not_to include('Fire', 'Mage Hand', 'Message')
    end

    it 'buys a version without its lower versions' do
      vessa = ['Fireball', 'Standard Charm', 'Laughing Fit', 'Giggles', 'Lesser Illusion', 'Lesser Disguise',
               'Detect Stationary Magic', 'Message', 'Light', 'Mage Hand', 'Wisp']
      expect(sheet_line(:sorcerer, vessa, level: 4))
        .to include(mode: 'spontaneous', budget: 21, spent: 21, missing: [], not_allowed: [], over_tier: [])
    end

    it 'charges the difference for swapping a version for a higher one' do
      before = points.check(bard, ['Petty Mockery', 'Trivial Charm', 'Light', 'Detect Overt Magic'])[:spent]
      after  = points.check(bard, ['Petty Mockery', 'Lesser Charm', 'Light', 'Detect Overt Magic'])[:spent]
      expect([before, after]).to eq([4, 5])
    end

    it 'lets a caster keep both versions by paying for both' do
      expect(points.check(bard, ['Petty Mockery', 'Biting Words'])[:spent]).to eq(3)
    end

    it 'counts a version once however it is written' do
      expect(points.check(bard, ['Biting Words', 'biting_words'])[:spent]).to eq(2)
    end

    it 'holds a Bard to Tier 1 spells before level 6, a Sorcerer to its own Tier' do
      expect(sheet_line(:bard, ['Ridicule'], level: 5)).to include(max_tier: 1, over_tier: ['Ridicule'])
      expect(sheet_line(:bard, ['Ridicule'], level: 6)).to include(max_tier: 2, over_tier: [])
      expect(sheet_line(:sorcerer, ['Fireball'], level: 3)).to include(max_tier: 1, over_tier: ['Fireball'])
      expect(sheet_line(:sorcerer, ['Fireball'], level: 4)).to include(max_tier: 2, over_tier: [])
    end

    it 'lets a Sorcerer learn advanced spells and a Bard none' do
      expect(sheet_line(:sorcerer, ['Lesser Paralyze'], level: 4)).to include(spent: 4, not_allowed: [])
      expect(points.buyable_versions(sorcerer, 'Paralysis', level: 30, tier: 3).map { |v| v[:name] })
        .to eq(['Stiffen', 'Seize Up', 'Lesser Paralyze', 'Paralyze'])
      expect(points.allowed_series(bard)).not_to include('Paralysis')
    end

    it 'flags a spell outside the pool' do
      expect(sheet_line(:bard, ['Fire Dart'], level: 3)).to include(spent: 0, not_allowed: ['Fire Dart'])
    end

    it 'keeps a Sorcerer to the spells cast with Arcana' do
      expect(sheet_line(:sorcerer, ['Healing Word'], level: 4)).to include(spent: 0, not_allowed: ['Healing Word'])
      pool = points.allowed_series(sorcerer)
      expect(pool).to include('Charm', 'Fire')
      expect(pool).not_to include('Heal', 'Entangle', 'Mockery')
    end

    it 'reads `filter` as one casting skill or a list of them' do
      wider = sorcerer.except('spells_of').merge('filter' => %w[arcana healing])
      expect(points.allowed_series(wider)).to include('Charm', 'Heal')
      expect(points.allowed_series(wider)).not_to include('Entangle')
      expect(points.allowed_series(sorcerer.merge('extra_spells' => ['Entangle']))).to include('Entangle')
    end
  end

  it 'lists each version of a series with its Tier' do
    expect(points.versions('Cold').map { |v| [v[:name], v[:tier]] }).to eq([['Cold Dart', 0], ['Frost Burst', 1], ['Ice Ball', 2], ['Ice Storm', 3]])
    expect(points.versions('Grease').map { |v| [v[:name], v[:tier]] }).to eq([['Slick', 0], ['Grease', 1], ['Oil Spill', 2], ['Grease Fire', 3]])
    expect(points.check(selection('wizard'), ['Cold Dart'])).to include(spent: 1, missing: [], not_allowed: [])
  end

  it 'gives Murderous Command a version at every Tier' do
    expect(points.versions('Murderous Command').map { |v| [v[:name], v[:tier]] }.first(2))
      .to eq([['Spiteful Command', 0], ['Murderous Command', 1]])
    expect(points.versions('Murderous Command').length).to eq(4)
  end

end
