require 'spec_helper'
require_relative '../../app'
require_relative '../creatures/fixtures'

# proficiencies_design.md → Skill Uses; Skill Specialization picks one.
RSpec.describe Proficiencies::SkillUses do
  FXU = CreaturesFixtures

  def question(skill) = Feats.choice_question(Creatures::Accessor.new(FXU.brenna), 'Skill Specialization', "skill_feat@#{skill}")

  it 'offers a Skill’s own Uses' do
    q = question('survival')
    expect(q[:kind]).to eq('one')
    expect(q[:options].map { |o| o[:value] }).to eq(%w[tracking foraging navigation shelter])
  end

  it 'gives a Magical Skill the Magical Uses but spellcasting' do
    expect(described_class.options('arcana').map { |o| o[:value] }).to eq(%w[concentration rituals reading_magic])
  end

  it 'reads a Defined Skill’s Uses besides its Set Skill’s, and lets the player name an open one' do
    expect(described_class.options('lore_arcana').map { |o| o[:value] }).to include('identifying_spells')
    expect(question('lore_history')[:kind]).to eq('text')
  end

  it 'refuses a Use the Skill does not have' do
    acc = Creatures::Accessor.new(FXU.brenna)
    expect(Feats.choice_refused(acc, 'Skill Specialization', 'tracking', 'skill_feat@survival')).to be_nil
    expect(Feats.choice_refused(acc, 'Skill Specialization', 'climbing', 'skill_feat@survival'))
      .to eq('Skill Specialization cannot take climbing.')
  end

  it 'has Endurance, a Constitution Skill, Aligned for the Barbarian, Fighter and Ranger and Unaligned for the Druid, Bard and Rogue' do
    expect(Proficiencies.attribute_for('endurance').to_s).to eq('con')
    rate = ->(c) { Proficiencies::Ranks.skill_rate(c, 'endurance', trained: true) }
    expect(%w[barbarian fighter ranger druid bard rogue arcane_trickster].map(&rate))
      .to eq(%i[aligned aligned aligned unaligned unaligned unaligned unaligned])
  end
end
