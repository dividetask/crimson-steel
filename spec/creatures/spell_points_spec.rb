require 'spec_helper'
require_relative 'fixtures'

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
      expect(allowed).not_to include('Fire', 'Web', 'Heal', 'Light')
    end

    it 'spends AP per version and reports missing lower versions' do
      out = sheet_line(:arcane_trickster, ['Message', 'Hideous Laughter', 'Lesser Phantasm'], level: 4)
      expect(out).to include(mode: 'arcane_study', spent: 5)
      expect(out[:missing]).to contain_exactly('Giggles', 'Faint Phantasm')
    end

    it 'flags a spell the class may not study' do
      expect(sheet_line(:arcane_trickster, ['Fire Dart'], level: 4)[:not_allowed]).to eq(['Fire Dart'])
    end

    it 'keeps advanced spells for the Classes that learn them' do
      expect(points.allowed_series(sel)).not_to include('Hold Person')
      expect(sheet_line(:arcane_trickster, ['Hold Person'], level: 4)[:not_allowed]).to eq(['Hold Person'])
      expect(points.allowed_series(selection('wizard'))).to include('Hold Person')
    end

    it 'holds an Arcane Trickster to Tier 1 spells before level 6' do
      picks = ['Trivial Charm', 'Lesser Charm', 'Standard Charm']
      expect(sheet_line(:arcane_trickster, picks, level: 5)).to include(max_tier: 1, over_tier: ['Standard Charm'])
      expect(sheet_line(:arcane_trickster, picks, level: 6)).to include(max_tier: 2, over_tier: [])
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
      vessa = ['Fire Burst', 'Standard Charm', 'Hideous Laughter', 'Giggles', 'Lesser Illusion', 'Lesser Disguise',
               'Detect Stationary Magic', 'Message', 'Light', 'Mage Hand', 'Sift']
      expect(sheet_line(:sorcerer, vessa, level: 4))
        .to include(mode: 'points', budget: 21, spent: 21, missing: [], not_allowed: [], over_tier: [])
    end

    it 'charges the difference for swapping a version for a higher one' do
      before = points.check(bard, ['Vicious Mockery', 'Trivial Charm', 'Light', 'Detect Overt Magic'])[:spent]
      after  = points.check(bard, ['Vicious Mockery', 'Lesser Charm', 'Light', 'Detect Overt Magic'])[:spent]
      expect([before, after]).to eq([4, 5])
    end

    it 'lets a caster keep both versions by paying for both' do
      expect(points.check(bard, ['Vicious Mockery', 'Biting Words'])[:spent]).to eq(3)
    end

    it 'counts a version once however it is written' do
      expect(points.check(bard, ['Biting Words', 'biting_words'])[:spent]).to eq(2)
    end

    it 'holds a Bard to Tier 1 spells before level 6, a Sorcerer to its own Tier' do
      expect(sheet_line(:bard, ['Cutting Words'], level: 5)).to include(max_tier: 1, over_tier: ['Cutting Words'])
      expect(sheet_line(:bard, ['Cutting Words'], level: 6)).to include(max_tier: 2, over_tier: [])
      expect(sheet_line(:sorcerer, ['Fire Burst'], level: 3)).to include(max_tier: 1, over_tier: ['Fire Burst'])
      expect(sheet_line(:sorcerer, ['Fire Burst'], level: 4)).to include(max_tier: 2, over_tier: [])
    end

    it 'lets a Sorcerer learn advanced spells and a Bard none' do
      expect(sheet_line(:sorcerer, ['Hold Person'], level: 4)).to include(spent: 4, not_allowed: [])
      expect(points.buyable_versions(sorcerer, 'Mage Hand', level: 30, tier: 5).map { |v| v[:name] })
        .to include('Greater Telekinesis')
      expect(points.allowed_series(bard)).not_to include('Hold Person')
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
      wider = sorcerer.merge('filter' => %w[arcana healing])
      expect(points.allowed_series(wider)).to include('Charm', 'Heal')
      expect(points.allowed_series(wider)).not_to include('Entangle')
      expect(points.allowed_series(sorcerer.merge('extra_spells' => ['Entangle']))).to include('Entangle')
    end
  end

  it 'lists each named aspect of a spell as its own version, none needing another' do
    expect(points.versions('Elemental Dart').map { |v| [v[:name], v[:tier]] })
      .to eq([['Acid Dart', 0], ['Electricity Dart', 0], ['Cold Dart', 0]])
    expect(points.versions('Grease').map { |v| v[:name] }).to eq(['Grease'])
    expect(points.check(selection('wizard'), ['Cold Dart'])).to include(spent: 1, missing: [], not_allowed: [])
  end

  it 'names a spell that inherits from another by its own key' do
    expect(points.versions('Murderous Command').map { |v| v[:name] }).to eq(['Murderous Command'])
  end

  it 'Elven Study grants the high elf its chosen Tier 0 spell' do
    rec = caster(:arcane_trickster, [], level: 4).merge(race: 'high_elf', race_choices: { 'elven_study' => 'Fire Dart' })
    names = Creatures::Accessor.new(rec).granted_abilities.map { |g| g[:name] }
    expect(names).to include('elven_study', 'Fire Dart')
    rec[:race_choices] = { 'elven_study' => 'Fireball' }
    expect(Creatures::Accessor.new(rec).granted_abilities.map { |g| g[:name] }).not_to include('Fireball')
  end
end
