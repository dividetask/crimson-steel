require 'spec_helper'
require 'creatures'
require 'creatures/spell_loadouts'
require 'character_creation'
require 'creature_sheet'
require 'tmpdir'
require_relative '../../app'

# Spell Loadouts (spell_loadouts.yaml): rolled at spawn into the caster
# Class's choices.spellcasting within its spell_selection budget, and read
# by the spawn's equipment_table (`when: { spell: X }`, Spellbook).
RSpec.describe 'Spell Loadouts' do
  around(:each) do |ex|
    Dir.mktmpdir('creatures-data') do |dir|
      @tmp = dir
      Creatures::Dataset.data_dir = dir
      ex.run
    ensure
      Creatures::Dataset.reset!
    end
  end

  let(:templates) do
    Creatures::Dataset.load!
    Creatures::Dataset.all.values.select { |r| r[:tags].include?('enemy_template') && r[:spell_loadout] }
  end

  def sel_for(cls) = Creatures::Advancement.look_up_class(cls)['spell_selection']

  it 'resolves every loadout entry to at least one spell' do
    Creatures::SpellLoadouts.all.each do |id, spec|
      (Array(spec['always']) + Array(spec['from'])).each do |e|
        expect(Creatures::SpellLoadouts.expand(e, 5)).not_to be_empty, "#{id}: #{e.inspect}"
      end
    end
  end

  it 'gives every loadout template a caster Class whose spell filter allows the whole loadout' do
    expect(templates).not_to be_empty
    templates.reject { |r| Array(r[:class_table]).any? }.each do |rec|
      key, _entry, sel = Creatures::SpellLoadouts.caster_class(rec[:classes])
      expect(key).not_to be_nil, rec[:name]
      spec = Creatures::SpellLoadouts.all.fetch(rec[:spell_loadout])
      (Array(spec['always']) + Array(spec['from'])).each do |e|
        Creatures::SpellLoadouts.expand(e, 5).each do |s|
          base = CreatureSheet.spell_info(s[:name])[:base]
          skills = Array(Abilities.catalog.catalog[base]['skills'])
          skills = ['arcana'] if skills.empty?
          expect(CharacterCreation.spell_matches?(skills, sel['filter'])).to be(true), "#{rec[:name]}: #{s[:name]}"
        end
      end
    end
  end

  it 'stays within a points budget and never picks above the Creature Tier' do
    sel = sel_for('wizard')
    20.times do |seed|
      picks = Creatures::SpellLoadouts.roll('battle_wizard_spell_loadout', sel: sel, level: 7, tier: 2, rng: Random.new(seed))
      tiers = picks.map { |n| CreatureSheet.spell_info(n)[:tier] }
      cost = tiers.sum { |t| Creatures::Formula.eval(sel['cost'], tier: t.zero? ? 0.5 : t).floor }
      expect(cost).to be <= Creatures::Formula.eval(sel['budget'], level: 7)
      expect(tiers.max).to be <= 2
      expect(picks).to include('Elemental Dart')
    end
  end

  it 'stays within a tiered_count budget (bard)' do
    sel = sel_for('bard')
    picks = Creatures::SpellLoadouts.roll('court_bard_spell_loadout', sel: sel, level: 5, tier: 1, rng: Random.new(3))
    by_tier = picks.group_by { |n| CreatureSheet.spell_info(n)[:tier] }.transform_values(&:size)
    caps = sel['tiers'].zip(sel['by_level']['5']).to_h
    by_tier.each { |t, n| expect(n).to be <= caps.fetch(t) }
  end

  it 'writes the rolled spells to the spawn and clears its spell_loadout' do
    id = Creatures.spawn_from_template(319)
    rec = Creatures::Dataset.get(id)
    picks = rec[:classes]['wizard'][:choices]['spellcasting']
    expect(picks).to include('Elemental Dart')
    expect(rec[:spell_loadout]).to be_nil
    names = Creatures.lookup(id).granted_abilities.map { |g| g[:name] }
    expect(names).to include(*picks)
  end

  it 'rolls a cleric template a deity, 2 non-anathema domains and 8 legal series' do
    sel = sel_for('cleric')
    [304, 317, 510, 611].each do |tid|
      5.times do
        ch = Creatures::Dataset.get(Creatures.spawn_from_template(tid))[:classes]['cleric'][:choices]
        anathema = Creatures::Deities.deities[ch['deity']]['anathema']
        expect(ch['domains'].size).to eq(2)
        expect(ch['domains'] & anathema).to be_empty
        allowed = sel['common'] + ch['domains'].flat_map { |d| Creatures::SpellSeries.domain_series(d) }
        expect(ch['spellcasting'].size).to eq([8, allowed.uniq.size].min)
        expect(ch['spellcasting'] - allowed).to be_empty
      end
    end
  end

  it 'matches `when` against a list-valued variable by inclusion' do
    row = { 'when' => { 'spell' => 'Fireball' } }
    inst = Equipment::Instance.new(catalog: Equipment.catalog, loot: Equipment::LootTables.load)
    expect(inst.send(:when_satisfied?, row['when'], { 'spell' => %w[Fireball Web] })).to be(true)
    expect(inst.send(:when_satisfied?, row['when'], { 'spell' => %w[Web] })).to be(false)
  end

  it 'fills a spawned wizard Spellbook with its spells and gates scrolls on them' do
    ds = Equipment::Dataset.load(data_path: File.join(@tmp, 'equipment_data.yaml'))
    Equipment.instance_variable_set(:@instance, Equipment::Instance.new(
      catalog: Equipment.catalog,
      store: Equipment::Dataset::StoreAdapter.new(ds),
      creature_accessor: Equipment::Dataset::CreatureAdapter.new(ds),
      loot: Equipment::LootTables.load
    ))
    id = Creatures.spawn_from_template(612) # Archmage — always knows Fireball
    Sinatra::Application.new!.send(:equip_spawned_creature, id)
    inv = Equipment.instance.get_inventory("creature:#{id}")
    book = inv.find { |s| s.item_type == 'Spellbook' }
    expect(book.inscribed_spells).to match_array(Creatures::Dataset.get(id)[:classes]['wizard'][:choices]['spellcasting'])
    expect(inv.map(&:item_type)).to include('Scroll of Fireball')
  ensure
    Equipment.reset!
  end
end
