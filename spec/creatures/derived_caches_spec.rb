require 'spec_helper'
require 'creatures'
require 'creature_modifiers'
require 'abilities'
require 'equipment'
require 'feats'
require_relative 'fixtures'

# docs/project/server_performance.md → Creature values: what is worked out
# once from the rules files must give the answers it gave when worked out
# every time.
RSpec.describe 'Creatures derived-value caches' do
  include CreaturesFixtures

  def names(accessor)
    accessor.granted_abilities.map { |g| g[:name] }
  end

  describe 'Accessor#granted_abilities' do
    it 'gives the same answer on every call' do
      a = Creatures::Accessor.new(korth)
      first = a.granted_abilities
      expect(a.granted_abilities).to eq(first)
      expect(Creatures::Accessor.new(korth).granted_abilities).to eq(first)
    end

    it 'reads fresh from the record: a level gained shows on the next call' do
      rec = record(race: 'human', tier: 1, classes: { barbarian: 1 })
      a = Creatures::Accessor.new(rec)
      before = names(a)

      rec[:classes]['barbarian'][:level] = 6
      after = names(a)

      expect(after).not_to eq(before)
      expect(after).to include('uncanny_dodge')
      expect(after).to eq(names(accessor(race: 'human', tier: 1, classes: { barbarian: 6 })))
      expect(a.has_ability('uncanny_dodge')).to be(true)

      rec[:classes]['barbarian'][:level] = 1
      expect(names(a)).to eq(before)
      expect(a.has_ability('uncanny_dodge')).to be(false)
    end

    it 'reads fresh from the record: a changed Tier, race or Class choice shows on the next call' do
      rec = record(race: 'hill_dwarf', tier: 0, classes: { cleric: { level: 4, choices: { 'domain' => 'War' } } })
      a = Creatures::Accessor.new(rec)
      war = names(a)

      rec[:tier] = 5
      expect(names(a)).to eq(names(accessor(race: 'hill_dwarf', tier: 5,
                                            classes: { cleric: { level: 4, choices: { 'domain' => 'War' } } })))

      rec[:tier] = 0
      rec[:race] = 'human'
      expect(names(a)).to eq(names(accessor(race: 'human', tier: 0,
                                            classes: { cleric: { level: 4, choices: { 'domain' => 'War' } } })))

      rec[:race] = 'hill_dwarf'
      rec[:classes]['cleric'][:choices]['domain'] = 'Life'
      expect(names(a)).to eq(names(accessor(race: 'hill_dwarf', tier: 0,
                                            classes: { cleric: { level: 4, choices: { 'domain' => 'Life' } } })))
      expect(war).not_to be_empty
    end

    it 'keeps two Creatures with the same Classes in a different order apart' do
      forward  = accessor(race: 'human', tier: 1, classes: { fighter: 3, barbarian: 3 })
      backward = accessor(race: 'human', tier: 1, classes: { barbarian: 3, fighter: 3 })

      sources = ->(a) { a.granted_abilities.map { |g| g[:source] }.uniq.grep(/\Aclass:/) }
      expect(sources.call(forward)).to eq(%w[class:fighter class:barbarian])
      expect(sources.call(backward)).to eq(%w[class:barbarian class:fighter])
    end

    it 'adds what a held Feat grants, without remembering it for other Creatures' do
      plain = accessor(race: 'human', tier: 1, classes: { fighter: 1 })
      held  = accessor(race: 'human', tier: 1, classes: { fighter: 1 },
                       feats: [{ name: 'Envoy', grant: 'race', choice: nil }])

      expect(held.granted_abilities).to include(name: 'Emergency Languages', source: 'feat:Envoy')
      expect(names(held) - ['Emergency Languages']).to eq(names(plain))
      expect(names(plain)).not_to include('Emergency Languages')
      expect(names(accessor(race: 'human', tier: 1, classes: { fighter: 1 }))).to eq(names(plain))
    end

    it 'does not remember a list read from a record that changed meanwhile' do
      rec = record(race: 'human', tier: 1, classes: { barbarian: 1 })
      a = Creatures::Accessor.new(rec)
      allow(a).to receive(:derive_rules_granted_abilities).and_wrap_original do |derive|
        rec[:classes]['barbarian'][:level] = 6
        derive.call
      end
      Creatures::Accessor.granted_cache.clear

      expect(names(a)).to include('uncanny_dodge')
      expect(names(accessor(race: 'human', tier: 1, classes: { barbarian: 1 }))).not_to include('uncanny_dodge')
    end

    it 'works a record out each time when its Tier cannot be read' do
      broken = Creatures::Accessor.new(record(race: 'humanoid', tier: nil, tags: nil, classes: {}))
      expect { broken.tier }.to raise_error(NoMethodError)
      expect(broken.granted_abilities).to eq([])
    end

    it 'credits an Ability two Classes share to the Class held first' do
      shared = (Creatures::Advancement.look_up_class('barbarian')['ability_progression']['1'] &
                Creatures::Advancement.look_up_class('berserker')['ability_progression']['1']).first
      skip 'barbarian and berserker share no 1st-level ability' unless shared

      first  = accessor(race: 'human', tier: 1, classes: { barbarian: 2, berserker: 5 })
      second = accessor(race: 'human', tier: 1, classes: { berserker: 5, barbarian: 2 })
      expect(first.level_for_ability(shared)).to eq(2)
      expect(second.level_for_ability(shared)).to eq(5)
    end

    it 'hands each caller its own list' do
      a = Creatures::Accessor.new(korth)
      expected = names(a)

      list = a.granted_abilities
      list.clear
      list << { name: 'made_up', source: 'race' }

      expect(names(a)).to eq(expected)
      expect(names(Creatures::Accessor.new(korth))).to eq(expected)
    end

    it 'still filters by source' do
      a = Creatures::Accessor.new(korth)
      expect(a.granted_abilities(source: 'race')).to all(include(source: 'race'))
      expect(a.granted_abilities(source: 'class')).to all(include(source: a_string_starting_with('class:')))
      expect(a.granted_abilities(source: 'race') + a.granted_abilities(source: 'class'))
        .to match_array(a.granted_abilities)
    end

    it 'starts over when a rules catalog is reloaded' do
      a = Creatures::Accessor.new(korth)
      before = a.granted_abilities
      cache  = Creatures::Accessor.granted_cache
      expect(cache).not_to be_empty

      Creatures::Advancement.reset!
      expect(Creatures::Accessor.granted_cache).not_to equal(cache)
      expect(a.granted_abilities).to eq(before)
    ensure
      Creatures::Advancement.reset!
    end
  end

  describe 'Races.look_up' do
    it 'hands out one resolved entry per race' do
      expect(Creatures::Races.look_up('hill_dwarf')).to equal(Creatures::Races.look_up(:hill_dwarf))
    end

    it 'cannot be altered by a caller' do
      entry = Creatures::Races.look_up('hill_dwarf')
      expect { entry[:speed] = 99 }.to raise_error(FrozenError)
      expect { entry[:attribute_adjustments][:con] = 99 }.to raise_error(FrozenError)
      expect { entry[:abilities] << { name: 'x', min_level: 0 } }.to raise_error(FrozenError)
      expect(Creatures::Races.look_up('hill_dwarf')[:attribute_adjustments][:con]).to eq(2)
    end

    it 'resolves again after the catalog is reloaded' do
      before = Creatures::Races.look_up('human')
      Creatures::Races.reset!
      after = Creatures::Races.look_up('human')
      expect(after).to eq(before)
      expect(after).not_to equal(before)
    end

    it 'does not remember unknown races' do
      expect(Creatures::Races.look_up('merfolk')).to be_nil
      expect(Creatures::Races.resolved_entries).not_to have_key('merfolk')
    end
  end

  describe 'CreatureModifiers.attribute_bonuses' do
    it 'matches attribute_bonus for every attribute' do
      keys = Creatures::Config.attribute_keys
      [korth, brenna, vex, birch, ghoul, brown_bear].each do |rec|
        a = Creatures::Accessor.new(rec)
        expected = keys.to_h { |k| [k, CreatureModifiers.attribute_bonus(a, k)] }
        expect(CreatureModifiers.attribute_bonuses(a, keys)).to eq(expected)
      end
    end

    it 'gathers the equipped effects and ability modifiers once for all attributes' do
      a = Creatures::Accessor.new(korth)
      effects = [{ target_key: 'str', bonus_type: 'Guidance', amount: 4 },
                 { target_key: 'wis', bonus_type: 'Guidance', amount: 2 }]
      expect(CreatureModifiers).to receive(:equipped_effects).once.and_return(effects)
      expect(CreatureModifiers).to receive(:ability_modifier_entries).once.and_return([])

      bonuses = CreatureModifiers.attribute_bonuses(a, Creatures::Config.attribute_keys)
      expect(bonuses).to include(str: 4, wis: 2, dex: 0)
    end

    it 'counts an attribute whose bonus cannot be worked out as 0' do
      a = Creatures::Accessor.new(korth)
      allow(CreatureModifiers).to receive(:attribute_bonus) do |_acc, attr|
        attr == :dex ? raise('boom') : 3
      end
      expect(CreatureModifiers.attribute_bonuses(a, %i[str dex])).to eq(str: 3, dex: 0)
    end

    it 'feeds Effective Attributes' do
      rec = korth
      plain = Creatures::Accessor.new(rec).effective_attributes
      allow(CreatureModifiers).to receive(:equipped_effects)
        .and_return([{ target_key: 'con', bonus_type: 'Guidance', amount: 4 }])
      boosted = Creatures::Accessor.new(rec).effective_attributes
      expect(boosted).to eq(plain.merge(con: plain[:con] + 4))
    end
  end

  describe 'Formula.eval' do
    it 'evaluates a repeated formula against each call\'s own variables' do
      expect(Creatures::Formula.eval('2 * con + tier', con: 14, tier: 2)).to eq(30)
      expect(Creatures::Formula.eval('2 * con + tier', con: 10, tier: 0)).to eq(20)
      expect(Creatures::Formula.eval('con / 2', con: 15)).to eq(7)
      expect(Creatures::Formula.eval('con / 2', con: 9)).to eq(4)
    end

    it 'raises for a bad formula every time' do
      2.times { expect { Creatures::Formula.eval('con $ 2', con: 1) }.to raise_error(ArgumentError) }
      2.times { expect { Creatures::Formula.eval('con +', con: 1) }.to raise_error(ArgumentError) }
      2.times { expect { Creatures::Formula.eval('missing + 1', con: 1) }.to raise_error(ArgumentError) }
    end
  end
end

RSpec.describe 'Creatures::SpellPoints kept versions' do
  def sp = Creatures::SpellPoints

  # The versions as they were read before they were kept.
  def read_each_time(series)
    Array.new(Abilities.catalog.variant_count(series)) do |i|
      v = Abilities.lookup(series, axis_index: i) or next
      { name: v['name'].to_s, tier: v['tier'].to_i, axis: i, advanced: v['advanced'] == true }
    end.compact.uniq { |v| v[:name] }
  end

  def locate_each_time(pick, allowed)
    key = sp.norm(pick)
    allowed.each do |series|
      read_each_time(series).each { |v| return v.merge(series: series) if sp.norm(v[:name]) == key }
    end
    series = allowed.find { |s| sp.norm(s) == key }
    series && read_each_time(series).first&.merge(series: series)
  end

  let(:spells) { Abilities.list(type: 'spell').map { |sp| sp['name'] } }
  let(:series) { spells.find { |name| read_each_time(name).length > 1 } }

  it 'agrees with the catalog for every Spell in the shipped rules' do
    expect(spells.length).to be > 50
    2.times do
      spells.each { |name| expect(sp.versions(name)).to eq(read_each_time(name)), name }
    end
  end

  it 'hands each caller its own versions' do
    expected = read_each_time(series)
    list = sp.versions(series)
    list.first[:name] << ' (changed)'
    list.first[:tier] = 99
    list.clear

    expect(sp.versions(series)).to eq(expected)
  end

  it 'finds a pick by version name, by key, and not at all, as before' do
    %w[sorcerer wizard].each do |class_key|
      sel = Creatures::Advancement.look_up_class(class_key)['spell_selection']
      allowed = sp.allowed_series(sel)
      expect(allowed).not_to be_empty
      picks = allowed.flat_map { |s| read_each_time(s).map { |v| v[:name] } + [s, sp.norm(s)] } + ['No Such Spell', '']
      picks.each { |pick| expect(sp.locate(pick, allowed)).to eq(locate_each_time(pick, allowed)), pick }

      name = read_each_time(allowed.first).first[:name]
      sp.locate(name, allowed)[:name] << '!'
      expect(sp.locate(name, allowed)).to eq(locate_each_time(name, allowed))
    end
  end

  it 'lists the buyable versions as before' do
    sel = Creatures::Advancement.look_up_class('sorcerer')['spell_selection']
    sp.allowed_series(sel).each do |s|
      [[1, 0], [5, 1], [20, 5]].each do |level, tier|
        cap = sp.max_tier(sel, level: level, tier: tier)
        expected = read_each_time(s).select { |v| v[:tier] <= cap && (sel['advanced'] || !v[:advanced]) }
        expect(sp.buyable_versions(sel, s, level: level, tier: tier)).to eq(expected), s
      end
    end
  end

  it 'reads the catalog once per series, and again after it is reloaded' do
    kept = sp.version_entry(series)
    allow(Abilities).to receive(:lookup).and_call_original
    expect(sp.version_entry(series)).to equal(kept)
    expect(Abilities).not_to have_received(:lookup)

    Abilities.reset!
    expect(sp.version_entry(series)).not_to equal(kept)
    expect(Abilities).to have_received(:lookup).at_least(:once)
    expect(sp.versions(series)).to eq(read_each_time(series))
  end

  it 'does not keep a name the catalog does not know' do
    2.times { expect(sp.versions('No Such Spell')).to eq([]) }
    expect(sp.instance_variable_get(:@version_entries)[:series]).not_to have_key('No Such Spell')
  end
end

RSpec.describe 'Feats kept lists' do
  include CreaturesFixtures

  # A list as it was read before it was kept.
  def read_each_time(list_name)
    list = Feats.lists[list_name.to_s] || {}
    out = Array(list['feats']).map do |f|
      f.is_a?(Hash) ? { name: f['feat'].to_s, choice: f['choice']&.to_s } : { name: f.to_s, choice: nil }
    end
    if list['skill']
      cats = Array(list['categories']).map(&:to_s)
      Feats.catalog.each do |name, e|
        next unless e['skill'].to_s == list['skill'].to_s
        next unless cats.empty? || cats.include?(e['category'].to_s)
        out << { name: name, choice: nil }
      end
    end
    Feats.catalog.each { |name, e| out << { name: name, choice: nil } unless e['skill'] } if list['any_generic']
    out.uniq.reject { |o| Feats.pending?(o[:name]) }
  end

  it 'offers every list and every Grant what the Feat files say' do
    expect(Feats.lists.keys.length).to be > 3
    2.times do
      Feats.lists.each_key { |l| expect(Feats.offered(l)).to eq(read_each_time(l)), l }
      Feats.grants.each do |key, g|
        except = Array(g['except'])
        expected = Feats.grant_lists(g).flat_map { |l| read_each_time(l) }.uniq.reject { |o| except.include?(o[:name]) }
        expect(Feats.grant_offered(g)).to eq(expected), key
        live = Feats.grant_lists(g).reject { |l| read_each_time(l).empty? }
        expect(Feats.list_label(g)).to eq((live.empty? ? Feats.grant_lists(g) : live).join(' and ')), key
      end
    end
    expect(Feats.offered('No Such List')).to eq([])
  end

  it 'hands each caller its own list' do
    expected = read_each_time('Martial Feats')
    list = Feats.offered('Martial Feats')
    list.first[:choice] = 'changed'
    list.clear

    expect(Feats.offered('Martial Feats')).to eq(expected)
    expect(Feats.grant_offered(Feats.grant('martial_feat'))).to include(*expected)
  end

  it 'leaves out a Feat as soon as it is pending' do
    expect(Feats.offered('Martial Feats').map { |o| o[:name] }).to include('Toughness')
    allow(Feats).to receive(:pending?).and_wrap_original { |m, n| n == 'Toughness' || m.call(n) }

    expect(Feats.offered('Martial Feats').map { |o| o[:name] }).not_to include('Toughness')
    expect(Feats.grant_offered(Feats.grant('martial_feat')).map { |o| o[:name] }).not_to include('Toughness')
  end

  it 'looks the open Slot up once for a whole list, and picks the same Feats' do
    fighter = accessor(race: 'human', tier: 1, classes: { fighter: 12 })
    slot = Feats.open_slots(fighter).find { |s| s[:grant] == 'martial_feat' }
    one_by_one = Feats.grant_offered(Feats.grant(slot[:grant])).select do |o|
      Feats.refused(fighter, slot[:key], o[:name], o[:choice], check_choice: !o[:choice].nil?).nil?
    end
    expect(one_by_one).not_to be_empty

    expect(Feats).to receive(:open_slot).once.and_call_original
    expect(Feats.selectable(fighter, slot[:key])).to eq(one_by_one)
  end

  it 'says the same of a Creature with no open Slot' do
    commoner = accessor(race: 'human', tier: 0, classes: {})
    expect(Feats.selectable(commoner, 'martial_feat')).to eq([])
    expect(Feats.refused(commoner, 'martial_feat', 'Weapon Specialization', 'Axes')).to match(/no open Feat Slot/)
  end
end

RSpec.describe 'Equipment::Catalog#item_type lookups' do
  let(:data) do
    {
      'Weapons' => { 'Long sword' => { 'damage' => '1d8', 'base_price' => 15 } },
      'Items'   => {
        'Ring'          => { 'slot' => 'ring', 'base_price' => 5 },
        'Ring of Parry' => { 'inherits_from' => 'Ring', 'base_price' => 500, 'uses_per_day' => 1 },
        'Loop A'        => { 'inherits_from' => 'Loop B' },
        'Loop B'        => { 'inherits_from' => 'Loop A' }
      }
    }
  end
  let(:catalog) { Equipment::Catalog.new(data) }

  it 'resolves a type once and hands out the same result afterwards' do
    first = catalog.item_type('Long sword')
    expect(first).to eq(definition: { 'damage' => '1d8', 'base_price' => 15 }, category: 'Weapon')
    expect(catalog.item_type('Long sword')).to equal(first)
    expect(catalog.item_type(:'Long sword')).to equal(first)
  end

  it 'merges an inherited type exactly as before' do
    ring = catalog.item_type('Ring of Parry')
    expect(ring[:category]).to eq('Item')
    expect(ring[:definition]).to eq('slot' => 'ring', 'inherits_from' => 'Ring',
                                    'base_price' => 500, 'uses_per_day' => 1)
    expect(catalog.definition_of('Ring of Parry')).to equal(ring[:definition])
    expect(catalog.category_of('Ring of Parry')).to eq('Item')
  end

  it 'still stops at an inheritance loop' do
    expect(catalog.item_type('Loop A')[:definition]).to include('inherits_from' => 'Loop B')
    expect(catalog.item_type('Loop B')[:definition]).to include('inherits_from' => 'Loop A')
  end

  it 'answers nil for an unknown type every time, without remembering it' do
    2.times { expect(catalog.item_type('Nonesuch')).to be_nil }
    expect(catalog.instance_variable_get(:@item_types).keys).not_to include('Nonesuch')
  end

  it 'cannot be altered by a caller' do
    expect { catalog.item_type('Long sword')[:category] = 'Armor' }.to raise_error(FrozenError)
    expect { catalog.item_type('Ring of Parry')[:definition]['slot'] = 'head' }.to raise_error(FrozenError)
    expect(catalog.item_type('Ring of Parry')[:definition]['slot']).to eq('ring')
  end

  it 'keeps each Catalog instance separate' do
    other = Equipment::Catalog.new({ 'Weapons' => { 'Long sword' => { 'damage' => '2d6' } } })
    expect(catalog.item_type('Long sword')[:definition]['damage']).to eq('1d8')
    expect(other.item_type('Long sword')[:definition]['damage']).to eq('2d6')
  end

  it 'agrees with an uncached lookup for every type in the shipped rules' do
    shipped = Equipment::Catalog.load
    names = (Equipment::Catalog::CLOSED_BLOCKS.keys + Equipment::Catalog::OPEN_BLOCKS.keys)
            .flat_map { |block| (shipped.data[block] || {}).keys } + shipped.generated_forms.keys + ['Gem']
    expect(names.length).to be > 100

    2.times do
      names.each do |name|
        expect(shipped.item_type(name)).to eq(shipped.resolve_item_type(name, [])), name
      end
    end
  end
end
