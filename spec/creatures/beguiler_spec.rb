require 'spec_helper'
require_relative '../../app'

# creatures_advancement.yaml → beguiler: a Spontaneous Caster that knows its whole list.
RSpec.describe 'The Beguiler' do
  def beguiler(level, tier: 0)
    veyl = Creatures::Dataset.all.values.find { |r| r[:name] == 'Veyl Aetheris' }
    rec = Marshal.load(Marshal.dump(veyl))
    entry = rec[:classes].delete('arcane_trickster')
    rec[:classes]['beguiler'] = entry.merge(level: level, choices: {})
    rec[:tier] = tier
    Creatures::Accessor.new(rec)
  end


  it 'casts with Evocation, trained at the Rogue\'s Aligned rate' do
    expect(Creatures::Advancement.casting_skill('beguiler')).to eq('evocation')
    expect(Proficiencies::Ranks.skill_rate('beguiler', 'evocation', trained: true)).to eq(:aligned)
  end

  it 'knows nothing of its list before level 3' do
    names = beguiler(2).send(:rules_granted_abilities).map { |a| a[:name] }
    expect(names).not_to include('Trivial Charm')
  end

  it 'knows every version of its list up to its Tier, and no spell off it' do
    names = beguiler(3, tier: 1).send(:rules_granted_abilities).map { |a| a[:name] }
    expect(names).to include('Trivial Charm', 'Lesser Charm', 'beguiler_spellcasting')
    expect(names.grep(/Charm/)).to eq(['Trivial Charm', 'Lesser Charm'])
    expect(names.grep(/Mage Hand/)).to be_empty
  end

  it 'stays at Tier 1 before level 6' do
    early = beguiler(5, tier: 2).send(:rules_granted_abilities).map { |a| a[:name] }
    later = beguiler(6, tier: 2).send(:rules_granted_abilities).map { |a| a[:name] }
    expect(early).not_to include('Hold Person')
    expect(later).to include('Hold Person')
  end

  it 'has nothing to pick at creation, level up or a Spot Check' do
    expect(CharacterCreation.spell_selection_blob(Creatures::Advancement.look_up_class('beguiler'))).to be_nil
  end

  it 'reads its list on the class page' do
    expect(ClassList.spellcasting_note(Creatures::Advancement.look_up_class('beguiler')))
      .to start_with('From level 3, knows every version up to its Tier of: Beguiling Gift, Charm')
  end
end
