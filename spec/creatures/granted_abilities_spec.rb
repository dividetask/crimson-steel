require 'spec_helper'
require_relative 'fixtures'

RSpec.describe 'Creatures granted_abilities', type: :model do
  include CreaturesFixtures

  it 'class progression collects abilities up to Class Level' do
    a = Creatures::Accessor.new(korth)
    names = a.granted_abilities.map { |g| g[:name] }
    # Cleric levels 1-2 abilities (Cleric 4 reaches both):
    %w[see_injury improved_healing domain
       channel_divinity turn_undead casting_feat].each do |ab|
      expect(names).to include(ab)
    end
    # Combat Healing was removed from the Cleric list; Destroy Undead is level 5
    # (a Cleric 4 has neither).
    expect(names).not_to include('combat_healing', 'destroy_undead')
  end

  it 'a cleric is granted no spells it did not pick' do
    names = Creatures::Accessor.new(korth).granted_abilities.map { |g| g[:name] }
    expect(names).not_to include('Trivial Ward', 'Sacred Dart', 'Lesser Divine Favor', 'Standard Silence')
    expect(names).to include('Martial Devotion') # War is Karthak's: its Channel Divinity still comes
  end

  it "a picked cleric series is known at every Tier up to the cleric's" do
    rec = korth
    rec[:classes]['cleric'][:choices]['spellcasting'] = ['Spiritual Weapon', 'Ward']
    names = Creatures::Accessor.new(rec).granted_abilities.map { |g| g[:name] }
    expect(names).to include('Trivial Spiritual Weapon', 'Lesser Spiritual Weapon', 'Standard Spiritual Weapon',
                             'Trivial Ward', 'Lesser Ward', 'Standard Ward')
    expect(names).not_to include('Improved Spiritual Weapon', 'Improved Ward')
  end

  describe 'an Attuned Caster' do
    def druid(tier, key = 'druid', **choices)
      Creatures::Accessor.new(record(tier: tier, classes: { key => { level: 3, skills: ['druidic'], choices: choices } }))
    end

    def spells_of(accessor) = accessor.granted_abilities.select { |g| CreatureSheet.spell_info(g[:name]) }

    # Every variant that lists druidic, read from the Catalog itself.
    def druidic_variants(tier)
      Abilities.catalog.catalog.select { |_, e| e['type'] == 'spell' && Array(e['skills']).include?('druidic') }.keys
               .flat_map { |n| Creatures::SpellPoints.versions(n) }.select { |v| v[:tier] <= tier }.map { |v| v[:name] }
    end

    it 'knows every druidic spell at every Tier up to its own, with nothing picked' do
      (0..3).each do |tier|
        known = spells_of(druid(tier))
        expect(known.map { |g| g[:name] }).to match_array(druidic_variants(tier))
        expect(known.map { |g| g[:source] }.uniq).to eq(['class:druid'])
      end
      expect(spells_of(druid(1)).map { |g| g[:name] }).to include('Fire Dart', 'Fire Burst', 'Knit Flesh')
    end

    it 'takes an advanced spell too, and no draft' do
      real = Abilities.list(type: 'spell')
      extra = [{ 'name' => 'Fire', 'skills' => ['druidic'], 'advanced' => true },
               { 'name' => 'Cold', 'skills' => ['druidic'], 'status' => 'draft' }]
      allow(Abilities).to receive(:list).and_return(real.reject { |s| %w[Fire Cold].include?(s['name']) } + extra)
      series = Creatures::SpellPoints.attuned_series('mode' => 'attuned', 'filter' => 'druidic')
      expect(series).to include('Fire')
      expect(series).not_to include('Cold')
    end

    it 'includes its Archetypes, and ignores picks left on the Class Entry' do
      %w[ranger domain_druid].each do |key|
        expect(spells_of(druid(1, key)).map { |g| g[:name] }).to match_array(druidic_variants(1))
      end
      expect(druid(1, 'druid', 'spellcasting' => ['Petty Mockery']).has_ability('Petty Mockery')).to be(false)
    end
  end

  it "cleric candidates are the class list plus each chosen domain's series" do
    cls = Creatures::Advancement.look_up_class('cleric')
    list = Creatures::Deities.candidate_series(cls, %w[War Healing])
    expect(list).to include('Sacred Flame', 'Spiritual Shield', 'Ward', 'Heal',
                            'Divine Favor', 'Spiritual Weapon', 'Silence', 'Restoration', 'Cleanse')
    # Surgery is cast with Healing only (author, 2026-12-11).
    expect(list).not_to include('Might', 'Surgery', 'Illusion of Calm')
    expect(Creatures::Deities.domain_candidates('Trickery')).to eq(['Illusion of Calm', 'Web', 'Disguise'])
    # Cast with Invocation, and so common to every cleric (author, 2027-01-02).
    expect(Creatures::Deities.candidate_series(cls, [])).to include('Daze')
    expect(Creatures::Deities.domain_candidates('Strength')).to eq(%w[Grasp Might])
  end

  it 'source filter narrows to race only' do
    a = Creatures::Accessor.new(korth)
    sources = a.granted_abilities(source: 'race').map { |g| g[:source] }.uniq
    expect(sources).to eq(['race']).or eq([])
  end

  it 'source filter "class" narrows to class:* sources' do
    a = Creatures::Accessor.new(korth)
    expect(a.granted_abilities(source: 'class')).to all(
      satisfy { |g| g[:source].start_with?('class:') }
    )
  end

  it 'archetype emits source = class:<archetype_key>' do
    a = Creatures::Accessor.new(vex)
    combat_trickery = a.granted_abilities.find { |g| g[:name] == 'combat_trickery' }
    expect(combat_trickery[:source]).to eq('class:arcane_trickster')
  end

  it 'level_for_ability returns Class Level for class-sourced abilities' do
    a = Creatures::Accessor.new(korth)
    expect(a.level_for_ability('see_injury')).to eq(4) # cleric level
    expect(a.level_for_ability('nonexistent')).to eq(0)
  end

  it 'has_ability is true for granted, false otherwise' do
    a = Creatures::Accessor.new(korth)
    expect(a.has_ability('channel_divinity')).to be true
    expect(a.has_ability('nonexistent')).to be false
  end

  it 'choices.spellcasting picks contribute only when a Spellcasting ability is granted' do
    # Barbarian has no Spellcasting-type ability; choices.spellcasting is ignored.
    rec = record(
      id: 88, name: 'Spurious', race: 'human',
      classes: { barbarian: { level: 4, choices: { 'spellcasting' => ['fire_dart'] } } }
    )
    a = Creatures::Accessor.new(rec)
    expect(a.granted_abilities.map { |g| g[:name] }).not_to include('fire_dart')
  end

  it 'choices.spellcasting picks contribute when a Spellcasting ability is in progression' do
    # Bard at level 1 gets `bardic_spellcasting`; spellcasting picks then count.
    rec = record(
      id: 88, name: 'Caster', race: 'human',
      classes: { bard: { level: 1, choices: { 'spellcasting' => ['sift'] } } }
    )
    a = Creatures::Accessor.new(rec)
    expect(a.granted_abilities.map { |g| g[:name] }).to include('sift')
  end

  it 'ignores a picked spell the Catalog no longer has, converting none' do
    rec = record(
      id: 89, name: 'Caster', race: 'human',
      classes: { bard: { level: 1, choices: { 'spellcasting' => %w[sift charm_person friends] } } }
    )
    names = Creatures::Accessor.new(rec).granted_abilities.map { |g| g[:name] }
    expect(names).to include('sift')
    expect(names).not_to include('charm_person', 'friends')
  end

  context 'borrowed class entry (Borrowed Talent persona)' do
    # A doppelganger-style persona: a borrowed wizard 4 layered on a
    # paragon 8. It should grant the wizard's abilities/spells but add no
    # Character Levels.
    def borrower
      record(
        id: 89, name: 'Borrower', race: 'human',
        classes: {
          paragon: { level: 8, skills: %w[arcana perception] },
          wizard:  { level: 4, borrowed: true,
                     choices: { 'spellcasting' => ['Trivial Charm'] } }
        }
      )
    end

    it 'grants the borrowed class abilities and spells' do
      names = Creatures::Accessor.new(borrower).granted_abilities.map { |g| g[:name] }
      expect(names).to include('arcane_study', 'Trivial Charm')
    end

    it 'contributes no Character Levels (excluded from total_level)' do
      expect(Creatures::Accessor.new(borrower).total_level).to eq(8)
    end

    it 'does not advance Martial / Saves / Skill ranks off the borrowed level' do
      borrowed = Creatures::Accessor.new(borrower)
      paragon_only = Creatures::Accessor.new(
        record(id: 90, name: 'Plain', race: 'human',
               classes: { paragon: { level: 8, skills: %w[arcana perception] } })
      )
      expect(borrowed.ranks_for('martial')).to eq(paragon_only.ranks_for('martial'))
      expect(borrowed.ranks_for('str_save')).to eq(paragon_only.ranks_for('str_save'))
      expect(borrowed.ranks_for('arcana')).to eq(paragon_only.ranks_for('arcana'))
    end
  end
end
