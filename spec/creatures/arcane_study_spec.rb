require 'spec_helper'
require_relative 'fixtures'

RSpec.describe 'Arcane Study', type: :model do
  include CreaturesFixtures

  let(:sel) { Creatures::Advancement.look_up_class('arcane_trickster')['spell_selection'] }

  def trickster(picks, level: 4, int: 9)
    record(id: 9101, name: 'Sly', race: 'human', tier: 2, tags: ['player_character'],
           attributes: { str: 7, dex: 13, con: 11, int: int, wis: 13, cha: 11 },
           classes: { arcane_trickster: { level: level, skills: %w[arcana stealth],
                                          choices: { 'spellcasting' => picks } } })
  end

  it 'costs 1 AP at Tier 0, doubling each Tier' do
    expect((0..5).map { |t| Creatures::ArcaneStudy.cost(sel, t) }).to eq([1, 2, 4, 8, 16, 32])
  end

  it 'budgets Quarter Mod Intelligence + 2 per level + 2, from level 3' do
    expect(Creatures::ArcaneStudy.budget(sel, level: 4, int: 9)).to eq(12)
    expect(Creatures::ArcaneStudy.budget(sel, level: 2, int: 20)).to eq(0)
  end

  it 'allows arcana enchantment and illusion spells plus the roguish extras' do
    allowed = Creatures::ArcaneStudy.allowed_series(sel)
    expect(allowed).to include('Phantasm', 'Hideous Laughter', 'Illusion', 'Illusion of Calm', 'Blur', 'Mage Hand', 'Message')
    expect(allowed).not_to include('Fire', 'Web', 'Heal', 'Light')
  end

  it 'spends AP per version and reports missing lower versions' do
    out = Creatures::Accessor.new(trickster(['Message', 'Hideous Laughter', 'Lesser Phantasm'])).arcane_study.first
    expect(out[:spent]).to eq(5)
    expect(out[:missing]).to contain_exactly('Giggles', 'Faint Phantasm')
  end

  it 'flags a spell the class may not study' do
    out = Creatures::Accessor.new(trickster(['Fire Dart'])).arcane_study.first
    expect(out[:not_allowed]).to eq(['Fire Dart'])
  end

  it 'Elven Study grants the high elf its chosen Tier 0 spell' do
    rec = trickster([]).merge(race: 'high_elf', race_choices: { 'elven_study' => 'Fire Dart' })
    names = Creatures::Accessor.new(rec).granted_abilities.map { |g| g[:name] }
    expect(names).to include('elven_study', 'Fire Dart')
    rec[:race_choices] = { 'elven_study' => 'Fireball' }
    expect(Creatures::Accessor.new(rec).granted_abilities.map { |g| g[:name] }).not_to include('Fireball')
  end
end
