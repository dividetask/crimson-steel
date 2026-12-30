require 'spec_helper'
require_relative 'fixtures'

RSpec.describe 'Creatures ranks_for', type: :model do
  include CreaturesFixtures

  describe 'skills' do
    it 'aligned skill (inclusion form): Korth Cleric 4 invocation' do
      # Cleric has `aligned_proficiencies` including `invocation` (its divine
      # casting skill). Aligned = floor(5*4/3) = 6.
      a = Creatures::Accessor.new(korth)
      expect(a.ranks_for('invocation')).to eq(6)
    end

    it 'untrained skill returns 0' do
      a = Creatures::Accessor.new(korth)
      expect(a.ranks_for('stealth')).to eq(0)
    end

    it 'inclusion-form default (unaligned) for trained skill not in aligned list' do
      # Cleric inclusion form; intimidate is not in cleric.aligned_proficiencies.
      # Unaligned = level = 4.
      a = Creatures::Accessor.new(korth)
      expect(a.ranks_for('intimidate')).to eq(4)
    end

    it 'inverse form: Birch Bard 4 perform_sing → aligned via inverse default' do
      # Bard `unaligned_proficiencies` lists arcana, survival, restricted_magic; perform_ is not in it.
      # Inverse default = aligned = floor(5*4/3) = 6.
      a = Creatures::Accessor.new(birch)
      expect(a.ranks_for('perform_sing')).to eq(6)
    end

    it 'inverse form: a Bard trained in restricted_magic → unaligned via the listed override' do
      rec = birch
      rec[:classes]['bard'][:skills] << 'restricted_magic'
      a = Creatures::Accessor.new(rec)
      expect(a.ranks_for('restricted_magic')).to eq(4)
    end

    it 'a Bard is unaligned with survival and arcana, aligned with their Lore skills' do
      rec = birch
      rec[:classes]['bard'][:skills].push('survival', 'arcana', 'lore_nature', 'lore_arcana')
      a = Creatures::Accessor.new(rec)
      expect([a.ranks_for('survival'), a.ranks_for('arcana')]).to eq([4, 4])
      expect([a.ranks_for('lore_nature'), a.ranks_for('lore_arcana')]).to eq([6, 6])
    end

    it 'every Lore is aligned for a Wizard and a Bard' do
      %w[lore_arcana lore_nature lore_history lore_cheese].each do |lore|
        expect(Proficiencies::Ranks.skill_rate('wizard', lore, trained: true)).to eq(:aligned)
        expect(Proficiencies::Ranks.skill_rate('bard', lore, trained: true)).to eq(:aligned)
      end
      expect(Proficiencies::Ranks.skill_rate('wizard', 'stealth', trained: true)).to eq(:unaligned)
    end

    it 'Druidic is aligned for a Druid and its Ranger, unaligned for a Wizard, opposed for every other Class' do
      rate = ->(c) { Proficiencies::Ranks.skill_rate(c, 'druidic', trained: true) }
      expect([rate.call('druid'), rate.call('ranger'), rate.call('wizard')]).to eq(%i[aligned aligned unaligned])
      %w[barbarian berserker bard cleric fighter rogue arcane_trickster sorcerer paragon].each do |c|
        expect(rate.call(c)).to eq(:opposed), c
      end
    end

    it 'Game is aligned for Wizard, Rogue and Bard (and their Archetypes), unaligned for every other Class' do
      rate = ->(c) { Proficiencies::Ranks.skill_rate(c, 'game_board', trained: true) }
      Creatures::Advancement.classes.each_key do |c|
        family = [c, Creatures::Advancement.classes[c]['parent_class']]
        want = (family & %w[wizard rogue bard]).any? ? :aligned : :unaligned
        expect(rate.call(c)).to eq(want), c
      end
    end

    it 'a Cleric of Drennar or Nyrene advances Druidic at the unaligned rate' do
      rate = ->(d) { Proficiencies::Ranks.skill_rate('cleric', 'druidic', trained: true, deity: d) }
      expect([rate.call('Drennar'), rate.call('Nyrene'), rate.call('Karthak'), rate.call(nil)])
        .to eq(%i[unaligned unaligned opposed opposed])
      rec = korth
      rec[:classes]['cleric'][:skills] << 'druidic'
      rec[:classes]['cleric'][:choices] = { 'deity' => 'Drennar' }
      expect(Creatures::Accessor.new(rec).ranks_for('druidic')).to eq(4)
    end

    it 'Set Skill prefix match: cleric craft_blacksmith via craft_ → aligned' do
      rec = korth
      rec[:classes]['cleric'][:skills] << 'craft_blacksmith'
      a = Creatures::Accessor.new(rec)
      expect(a.ranks_for('craft_blacksmith')).to eq(6)
    end

    it 'archetype unaligned list lifts a parent-opposed Skill: Vex arcana → unaligned' do
      # Rogue opposes arcana; Arcane Trickster makes it unaligned = level = 4.
      a = Creatures::Accessor.new(vex)
      expect(a.ranks_for('arcana')).to eq(4)
      expect(Proficiencies::Ranks.skill_rate('rogue', 'arcana', trained: true)).to eq(:opposed)
    end

    it 'archetype keeps the inverse-form parent default: Vex stealth → aligned' do
      a = Creatures::Accessor.new(vex)
      expect(a.ranks_for('stealth')).to eq(6)
      expect(Proficiencies::Ranks.skill_rate('arcane_trickster', 'game_board', trained: true)).to eq(:aligned)
    end

    it 'multi-class summation: Fighter 3 + Rogue 2 trained in athletics on both' do
      rec = record(
        id: 99, name: 'Multi', race: 'human',
        classes: {
          fighter: { level: 3, skills: %w[athletics] },
          rogue:   { level: 2, skills: %w[athletics] }
        }
      )
      # Fighter has athletics aligned (5×3/3 = 5). Rogue has unaligned_proficiencies
      # not containing athletics, so inverse default = aligned (5×2/3 = 3).
      expect(Creatures::Accessor.new(rec).ranks_for('athletics')).to eq(5 + 3)
    end

    it 'unknown key returns zero' do
      a = Creatures::Accessor.new(korth)
      expect(a.ranks_for('homebrew_skill')).to eq(0)
    end
  end

  describe 'saves' do
    it 'an aligned save uses the aligned rate' do
      # wis is in cleric's saves.aligned → floor(5*4/3) = 6.
      a = Creatures::Accessor.new(korth)
      expect(a.ranks_for('wis_save')).to eq(6)
    end

    it 'an explicitly opposed save uses the opposed rate' do
      # str is in cleric's saves.opposed → opposed = floor(2*4/3) = 2.
      a = Creatures::Accessor.new(korth)
      expect(a.ranks_for('str_save')).to eq(2)
    end

    it 'every Class contributes to every Save' do
      rec = record(
        id: 99, name: 'Multi', race: 'human',
        classes: { fighter: { level: 3 }, rogue: { level: 2 } }
      )
      # Fighter: dex is in saves.opposed → floor(2*3/3) = 2.
      # Rogue: dex is in saves.aligned → floor(5*2/3) = 3.
      expect(Creatures::Accessor.new(rec).ranks_for('dex_save')).to eq(2 + 3)
    end
  end

  describe 'martial' do
    it 'cleric martial_advancement = unaligned' do
      a = Creatures::Accessor.new(korth)
      expect(a.ranks_for('martial')).to eq(4)
    end

    it 'barbarian martial_advancement = aligned' do
      a = Creatures::Accessor.new(brenna)
      expect(a.ranks_for('martial')).to eq(6) # floor(5*4/3)
    end
  end
end
