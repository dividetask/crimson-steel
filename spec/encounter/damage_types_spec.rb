require 'spec_helper'
require 'tmpdir'
require_relative '../../app'

# encounter_design.md → Damage types.
RSpec.describe 'What the damage types do' do
  describe 'damage_type_effects.yaml' do
    let(:types) { YAML.load_file('docs/common/encounter/damage_type_effects.yaml')['Damage Type Effects'] }

    it 'names conditions that exist' do
      known = Conditions::Catalog.load.effect_names.keys.map(&:to_s)
      expect(types.values.flat_map { |t| t.values_at('lighter', 'heavier') }.compact.map { |n| n.tr(' ', '_') } - known).to eq(['pushed'])
    end

    it 'covers every type but the physical ones, and nothing applies it' do
      expect(types.keys).to match_array(Encounter::Config.damage_types.keys - %w[physical bludgeoning slashing piercing elemental])
      expect(Dir['{lib,views}/**/*.{rb,erb}'].select { |f| File.read(f).include?('damage_type_effects') }).to eq([])
    end

    it 'prints in the book with the config values filled in' do
      html = CommonDocs.render_design(CommonDocs.concepts.find { |c| c.key == 'encounter' }, audience: :player)
      expect(html).to match(/5 or more damage leaves the target hampered for 1 turn.*partially.frozen/im)
      types.values.filter_map { |t| t['design_note'] }.each { |note| expect(html).not_to include(CGI.escapeHTML(note)) }
    end
  end

  it 'deals a quarter of radiant damage as major to undead, shadow creatures and demons, by Race or by tag' do
    s = Encounter::State.new({}, data_path: File.join(Dir.tmpdir, "undead-#{Process.pid}.json"))
    map  = lambda do |race, *tags|
      found = s.send(:damage_tags, Struct.new(:tags, :race).new(tags, race))
      Encounter::Severity.compute(raw: 9, type: 'radiant', target_tags: found)[:severity_map]
    end
    %w[undead banshee shadow_creature demon].each { |race| expect(map.call(race)).to eq(moderate: 7, major: 2) }
    %w[undead shadow_creature demon].each { |tag| expect(map.call('human', tag)).to eq(moderate: 7, major: 2) }
    expect(map.call('human')).to eq(moderate: 9)
  end

  it 'heals undead by the necrotic damage it would have dealt, the worst wounds first' do
    cond = Conditions::Instance.new(catalog: Conditions::Catalog.load)
    undead = Struct.new(:tier, :tags, :race, :max_hit_points, :max_mana).new(0, [], 'undead', 60, 8)
    s = Encounter::State.new({}, data_path: File.join(Dir.tmpdir, "necrotic-#{Process.pid}.json"),
                                 creature_lookup: ->(_i) { undead }, conditions_for: ->(_i) { cond })
    c = s.add_combatant('2')
    cond.state.hp_damage = { major: 2, moderate: 3, minor: 4 }
    expect(s.apply_damage(c[:id], 6, 'necrotic')[:severity_map]).to eq({})
    expect(cond.state.hp_damage).to eq(minor: 3)
    undead.race = 'human'
    expect(s.apply_damage(c[:id], 6, 'necrotic')[:severity_map]).to eq(major: 6)
  end

  describe 'acid and lightning on armor' do
    let(:tmp) { Dir.mktmpdir('dmg-types') }
    let(:gear) { Hash.new { |h, k| h[k] = [] } }
    after { FileUtils.remove_entry(tmp) if File.exist?(tmp) }

    before do
      inst = Equipment.instance
      allow(inst).to receive(:read_inventory) { |o| gear[o.to_s] }
      allow(inst).to receive(:write_inventory) { |o, inv| gear[o.to_s] = inv }
      gear['creature:2'] = [Equipment::Stack.normalize(item: 'Plate mail', equipped: true)]
      catalog = Conditions::Catalog.load
      @cond = Hash.new { |h, k| h[k] = Conditions::Instance.new(catalog: catalog) }
      acc = Struct.new(:tier, :tags, :max_hit_points, :max_mana) { def ranks_for(_) = 0; def attribute_value(_) = 10 }.new(0, [], 60, 8)
      @state = Encounter::State.new({}, data_path: File.join(tmp, 'e.json'), creature_lookup: ->(_i) { acc }, conditions_for: ->(i) { @cond[i.to_s] })
      Encounter.state = @state
      @target = @state.add_combatant('2')
    end

    def left = Equipment::Details.durability(gear['creature:2'].first, Equipment.catalog)[:left]

    it 'takes the hit over its hardness, then each round of the counter whole' do
      @state.apply_damage(@target[:id], 14, 'acid')
      expect(left).to eq(86)
      lefts = Array.new(4) { @state.send(:apply_acid_counter, @state.combatant(@target[:id])); left }
      expect(lefts).to eq([79, 76, 75, 75])
    end

    it 'burns for a tenth of the damage that set the target alight, never below the Tier of the Spell' do
      caster = @state.add_combatant('1')
      gear['creature:2'].clear
      [[44, 3, 4], [24, 3, 3], [6, 3, 3], [24, 1, 2], [6, 1, 1]].each do |damage, tier, n|
        @cond.clear
        @state.resolve_cast_payload(
          caster: { id: caster[:id], dice: 0, speed: 0, successes: 2 }, spell: { name: 'Test', tier: tier },
          targets: [{ id: @target[:id], effects: [{ kind: 'damage', damage_type: 'fire', amount: damage }, { kind: 'effect', name: 'burning' }] }], commit: true
        )
        expect(@cond['2'].burning_amount).to eq(n)
      end
    end

    it 'gives electricity alone a bonus against the wearer' do
      h = Sinatra::Application.new!
      bonus = ->(type) { h.send(:metal_armor_bonuses, @target[:id], [type]) }
      expect(bonus.call('electricity')).to eq([['Circumstance', 1, 'metal armor']])
      expect(bonus.call('fire')).to eq([])
      gear['creature:2'].clear
      expect(bonus.call('electricity')).to eq([])
    end
  end
end
