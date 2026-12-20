require 'spec_helper'
require 'tmpdir'
require 'rack/test'
require 'json'
require 'cgi'
require_relative '../../app'
require_relative '../creatures/fixtures'

# docs/common/feats/feats_design.md → Effects; feats_tests.md → Effects.
RSpec.describe 'Feat effects' do
  FX = CreaturesFixtures

  def acc(record) = Creatures::Accessor.new(record)
  def with(record, *feats) = acc(record.merge(feats: feats))
  def feat(name, grant = 'martial_feat', choice = nil) = { name: name, grant: grant, choice: choice }

  let(:brenna) { acc(FX.brenna) }

  describe 'the catalog' do
    it 'names only targets something reads' do
      Feats.catalog.each do |name, entry|
        Array(entry['effects']).each do |e|
          expect(Feats::EFFECT_TARGETS).to include(e['target']), "#{name}: #{e['target']}"
        end
      end
    end

    it 'gives no Prerequisite to a Feat that raises an Attribute' do
      Feats.catalog.each do |name, entry|
        next if Feats.effect_entries(name, 'chosen_attributes').empty?
        expect(entry['prerequisites']).to be_nil, name
      end
    end
  end

  describe 'totals' do
    it 'adds Agile to the Combat Pool each time it is held' do
      expect(Feats.total(brenna, 'combat_pool')).to eq(0)
      a = with(FX.brenna, feat('Agile'), feat('Agile', 'combat_feat'))
      expect(Feats.total(a, 'combat_pool')).to eq(4)
      expect(Feats.total_parts(a, 'combat_pool')).to eq([{ name: 'Agile', amount: 4 }])
    end

    it 'gives nothing from an inactive Feat' do
      weak = FX.brenna.merge(attributes: FX.brenna[:attributes].merge(dex: 8))
      expect(Feats.total(with(weak, feat('Agile')), 'combat_pool')).to eq(0)
    end

    it 'adds Toughness to Damage Resilience and Saturation Resistance to the toxicity taken off' do
      expect(Feats.total(with(FX.brenna, feat('Toughness')), 'damage_resilience')).to eq(1)
      charming = FX.brenna.merge(attributes: FX.brenna[:attributes].merge(cha: 14))
      a = with(charming, feat('Saturation Resistance'), feat('Saturation Resistance', 'combat_feat'))
      expect(Feats.toxicity_reduction(a)).to eq(2)
    end
  end

  describe 'attributes and skills' do
    it 'raises the Attributes Prodigy chose, in the score Prerequisites read too' do
      a = with(FX.brenna, feat('Prodigy', 'bonus_feat', %w[str wis]))
      expect(a.attribute_value(:str)).to eq(brenna.attribute_value(:str) + 1)
      expect(a.attribute_value(:wis)).to eq(brenna.attribute_value(:wis) + 1)
      expect(a.attribute_value(:dex)).to eq(brenna.attribute_value(:dex))
      expect(a.unmodified_attribute_value(:str)).to eq(brenna.unmodified_attribute_value(:str) + 1)
      expect(a.attribute_breakdown(:str)).to include({ label: 'feat', amount: 1 })
    end

    it 'trains the Skill Skilled chose, which then gains ranks' do
      a = with(FX.brenna, feat('Skilled', 'bonus_feat', 'stealth'))
      expect(brenna.ranks_for('stealth')).to eq(0)
      expect(a.trained_skills).to include('stealth')
      expect(a.ranks_for('stealth')).to be > 0
      expect(CreatureSheet.skills(a).map { |s| s[:key] || s[:name] }.join(' ').downcase).to include('stealth')
    end
  end

  describe 'movement and defense' do
    it 'sets Fleet of Foot\'s speed, never lowering a faster one' do
      expect(with(FX.vex, feat('Fleet of Foot', 'bonus_racial_feat_elf')).speed).to eq(35)
      expect(Feats.speed(brenna, 40)).to eq(40)
    end

    it 'dodges with the Dexterity save: the Dodge Feat gives proficiency, not martial ranks' do
      expect(Feats.dodge_proficiency(brenna)).to eq('dex_save')
      expect(Feats.dodge_proficiency(with(FX.brenna, feat('Dodge')))).to eq('dex_save')
      expect(Feats.dodge_proficiency(nil)).to eq('dex_save')
    end
  end

  describe 'Feat Competency' do
    let(:korth) { with(FX.korth, feat('School Specialization', 'invocation_feat', 'convergence'), feat('Shield Focus')) }

    it 'gives School Specialization to its school, with the Skill it is bound to' do
      expect(Feats.competency(korth, 'spell_check', skill: 'invocation', schools: ['convergence'])).to eq(1)
      expect(Feats.competency(korth, 'spell_check', skill: 'invocation', schools: %w[resonance illusion])).to eq(0)
      expect(Feats.competency(korth, 'spell_check', skill: 'arcana', schools: ['convergence'])).to eq(0)
      bard = with(FX.birch, feat('School Specialization', 'performance_feat', 'illusion'))
      expect(Feats.competency(bard, 'spell_check', skill: 'perform_sing', schools: %w[resonance illusion])).to eq(1)
    end

    it 'raises the roll\'s own Competency, or stands as it when the roll has none' do
      expect(Feats.raise_competency(['Competency', 2], 1)).to eq(['Competency', 3])
      expect(Feats.raise_competency(nil, 1)).to eq(['Competency', 1])
      expect(Feats.raise_competency(['Competency', 2], 0)).to eq(['Competency', 2])
      expect(Feats.competency(korth, 'block')).to eq(1)
    end
  end

  describe 'initiative, temporary hit points, drawing' do
    it 'raises one die for Improved Initiative, the one that leaves the best roll' do
      wise = FX.brenna.merge(attributes: FX.brenna[:attributes].merge(wis: 14))
      once  = with(wise, feat('Improved Initiative'))
      twice = with(wise, feat('Improved Initiative'), feat('Improved Initiative', 'combat_feat'))
      expect(Feats.raise_initiative(once, [9, 7, 3], 10)).to eq([10, 7, 3])
      expect(Feats.raise_initiative(once, [10, 7, 3], 10)).to eq([10, 8, 3])
      expect(Feats.raise_initiative(twice, [9, 7, 3], 10)).to eq([10, 7, 3])
      expect(Feats.raise_initiative(twice, [10, 10], 10)).to eq([10, 10])
      expect(Feats.raise_initiative(brenna, [9, 7, 3], 10)).to eq([9, 7, 3])
    end

    it 'doubles how long temporary hit points last with Extended Health' do
      expect(Feats.temp_hp_duration_factor(brenna)).to eq(1)
      expect(Feats.temp_hp_duration_factor(with(FX.brenna, feat('Extended Health')))).to eq(2)
      expect(Feats.temp_hp_duration_factor(nil)).to eq(1)
    end

    it 'draws ammunition for nothing with Rapid Shot, a thrown weapon at the usual cost' do
      a = with(FX.brenna, feat('Rapid Shot'))
      expect(Feats.draw_cost(a, { key: 'ammo:Arrow', thrown: false }, 1)).to eq(0)
      expect(Feats.draw_cost(a, { key: 'thrown:javelin', thrown: true }, 1)).to eq(1)
      expect(Feats.draw_cost(brenna, { key: 'ammo:Arrow', thrown: false }, 1)).to eq(1)
    end
  end

  describe 'Spell choices' do
    it 'offers Intuitive Caster the Slot Skill\'s Spells up to half its Competency bonus' do
      korth = acc(FX.korth)
      max = Feats.skill_competency(korth, 'invocation') / 2
      names = Feats.choice_question(korth, 'Intuitive Caster', 'invocation_feat')[:options]
      expect(names).not_to be_empty
      tiers = names.map { |o| o[:group][/\d+/].to_i }
      expect(tiers.max).to be <= max
      invocation = Abilities.list(type: 'spell').select { |sp| Array(sp['skills']).include?('invocation') }
                            .flat_map { |sp| Creatures::SpellPoints.versions(sp['name']).map { |v| v[:name] } }
      expect(names.map { |o| o[:value] } - invocation).to eq([])
    end

    it 'does not offer a Feat whose Choice has nothing to choose' do
      korth = acc(FX.korth)
      slot = Feats.open_slots(korth).find { |s| Feats.selectable(korth, s[:key]).any? { |o| o[:name] == 'Intuitive Caster' } }
      expect(slot).not_to be_nil
      allow(Feats).to receive(:spell_options).and_return([])
      expect(Feats.selectable(korth, slot[:key]).map { |o| o[:name] }).not_to include('Intuitive Caster')
      expect(Feats.refused(korth, slot[:key], 'Intuitive Caster', nil, check_choice: false)).to eq('Intuitive Caster has nothing to choose yet.')
    end

    it 'offers Signature Spell the Spells of a school held with School Specialization once per Tier' do
      once = with(FX.vex, feat('School Specialization', 'arcana_feat', 'illusion'))
      opts = Feats.choice_question(once, 'Signature Spell', 'arcana_feat')[:options]
      expect(opts.map { |o| o[:value] }).to include('Faint Illusion')
      expect(opts.map { |o| o[:value] }).not_to include('Fire Dart')
      expect(opts.map { |o| o[:tier] }.max).to eq(1)
      twice = with(FX.vex, *[feat('School Specialization', 'arcana_feat', 'illusion')] * 2)
      expect(Feats.choice_question(twice, 'Signature Spell', 'arcana_feat')[:options].map { |o| o[:tier] }.max).to eq(2)
    end
  end

  describe 'on the sheet' do
    it 'shows the Feats in the Combat Pool and the Damage Resilience' do
      a = with(FX.brenna, feat('Agile'), feat('Toughness'))
      plain = CreatureSheet.build(brenna)[:vitals]
      v = CreatureSheet.build(a)[:vitals]
      expect(v[:combat_pool]).to eq(plain[:combat_pool] + 2)
      expect(v[:combat_pool_breakdown]).to include(feats: [{ name: 'Agile', amount: 2 }], total: plain[:combat_pool] + 2)
      expect(SheetMath.combat_pool(v[:combat_pool_breakdown])[:note]).to include("+ 2 Agile = #{plain[:combat_pool] + 2} dice")
      expect(v[:damage_resilience]).to eq(plain[:damage_resilience] + 1)
      expect(v[:defense_breakdown][:damage_resilience][:components]).to include({ amount: 1, label: 'Toughness', applied: true })
    end
  end

  describe 'in combat' do
    let(:tmp) { Dir.mktmpdir('feat-fx') }
    after { FileUtils.remove_entry(tmp) if File.exist?(tmp) }

    def state(*records)
      by_id = records.to_h { |r| [r[:id].to_s, acc(r)] }
      Conditions.store = Conditions::Store.new({}, data_path: File.join(tmp, 'c.json'))
      Encounter::State.new({}, data_path: File.join(tmp, 'e.json'), creature_lookup: ->(id) { by_id[id.to_s] })
    end

    it 'counts Agile in the Combat Pool and Toughness in the Resilience a hit meets' do
      tough = FX.brenna.merge(id: 9102, feats: [feat('Agile'), feat('Toughness')])
      s = state(FX.brenna, tough)
      a = s.add_combatant('9002')
      b = s.add_combatant('9102')
      expect(s.get_combat_pool(b[:id])).to eq(s.get_combat_pool(a[:id]) + 2)
      expect(s.send(:defender_resilience, b[:id])).to eq(s.send(:defender_resilience, a[:id]) + 1)
    end

    it 'charges Rapid Shot nothing to draw ammunition' do
      quick = FX.brenna.merge(id: 9103, feats: [feat('Rapid Shot')])
      s = state(FX.brenna, quick)
      a = s.add_combatant('9002')
      b = s.add_combatant('9103')
      arrow = { key: 'ammo:Arrow', label: 'Arrow', thrown: false }
      expect(s.draw_cost_for(a[:id], arrow)).to eq(Encounter::Config.draw_cost)
      expect(s.draw_cost_for(b[:id], arrow)).to eq(0)
    end

    it 'rolls Improved Initiative\'s raise into the Initiative String' do
      wise = FX.brenna.merge(id: 9104, attributes: FX.brenna[:attributes].merge(wis: 14), feats: [feat('Improved Initiative')])
      s = state(wise)
      c = s.add_combatant('9104')
      n = Encounter::Initiative.dice_count_for(acc(wise))
      s.reroll_initiative(roller: ->(count) { Array.new(count, 5) })
      expect(s.combatants.find { |x| x[:id] == c[:id] }[:initiative_string]).to eq('6' + ('5' * (n - 1)))
    end

    it 'raises the Improved Initiative die after Luck has rerolled' do
      wise = FX.brenna.merge(id: 9106, attributes: FX.brenna[:attributes].merge(wis: 14), feats: [feat('Improved Initiative')])
      s = state(wise)
      c = s.add_combatant('9106')
      n = Encounter::Initiative.dice_count_for(acc(wise))
      calls = 0
      roller = ->(count) { calls += 1; Array.new(count, calls == 1 ? 5 : 9) }
      s.reroll_initiative(luck_insight: { c[:id] => [1, 0] }, roller: roller)
      expect(s.combatants.find { |x| x[:id] == c[:id] }[:initiative_string])
        .to eq(DiceResolution.dice_result_string([10] + Array.new(n - 1, 5)))
    end

    it 'adds Shield Focus to the Resilience against a hit the Block did not stop, unless a Condition gives as much' do
      shield = FX.brenna.merge(id: 9105, feats: [feat('Shield Focus')])
      s = state(shield)
      c = s.add_combatant('9105')
      expect(s.send(:failed_block_resilience, c[:id])).to eq(1)
      Conditions.store.instance_for('9105').apply_named_effect('rage', source_id: 'spec:rage')
      rage = Conditions.store.instance_for('9105').get_modifiers('damage_resilience')
                       .select { |type, amount| type == 'Circumstance' && amount.positive? }.map(&:last).max.to_i
      expect(s.send(:failed_block_resilience, c[:id])).to eq([1 - rage, 0].max)
    end

    it 'buckets a weapon hit by the Resilience it reports when Shield Focus meets a failed Block' do
      shield = FX.brenna.merge(id: 9107, feats: [feat('Shield Focus')])
      hit = lambda do |record, commit|
        s = state(FX.brenna.merge(id: 9108), record)
        atk = s.add_combatant('9108')
        dfn = s.add_combatant(record[:id].to_s)
        s.resolve_attack_payload(
          target_id: dfn[:id], commit: commit, weapon: { base_damage: 0, threshold: 1, damage_types: ['physical'], bleed: 0 },
          attacker: { id: atk[:id], dice: 6, speed: 0, successes: 8 },
          defense: { choice: 'block', id: dfn[:id], dice: 2, speed: 0, successes: 1 }, allies: [])
      end
      [false, true].each do |commit|
        plain = hit.call(FX.brenna.merge(id: 9109), commit)
        focus = hit.call(shield, commit)
        expect(focus[:damage]).to eq(plain[:damage])
        expect(focus[:damage_resilience]).to eq(plain[:damage_resilience] + 1)
        expect(focus[:severity_map]).not_to eq(plain[:severity_map])
        expect(focus[:severity_map][:minor].to_i).to be > plain[:severity_map][:minor].to_i
      end
    end
  end
end

RSpec.describe 'Blind Fight' do
  def fighter(wis, *feats)
    Creatures::Accessor.new(CreaturesFixtures.record(classes: { fighter: 6 }, feats: feats,
                                                     attributes: { str: 14, dex: 12, con: 12, int: 10, wis: wis, cha: 10 }))
  end

  let(:held)  { { name: 'Blind Fight', grant: 'martial_feat', choice: nil } }
  let(:blind) { [{ name: 'blind', scope: 'successes' }] }

  it 'makes the blind attacker\'s reroll the lesser one, each Ace' do
    expect(Feats.ease_rerolls(fighter(14, held), blind)).to eq([{ name: 'blind', scope: 'criticals' }])
  end

  it 'changes nothing without the Feat, with the Feat inactive, or for another reroll' do
    expect(Feats.ease_rerolls(fighter(14), blind)).to eq(blind)
    expect(Feats.ease_rerolls(fighter(10, held), blind)).to eq(blind)
    other = [{ name: 'full_concealment', scope: 'successes' }]
    expect(Feats.ease_rerolls(fighter(14, held), other)).to eq(other)
    expect(Feats.ease_rerolls(nil, blind)).to eq(blind)
  end
end

# The builders read the Feats of real Creatures (example data).
RSpec.describe 'Feat effects in the builders', type: :request do
  include Rack::Test::Methods
  def app = Sinatra::Application

  let(:lira)  { 3 } # Elf Wizard 3
  let(:brynn) { 2 }

  around(:each) do |ex|
    Dir.mktmpdir('feat-builders') do |dir|
      @dir = dir
      Creatures::Dataset.reset!
      Creatures::Dataset.data_dir = dir
      ex.run
    ensure
      Creatures::Dataset.reset!
    end
  end

  before do
    Creatures::Dataset.load!
    allow_any_instance_of(Sinatra::Application).to receive(:dm_host?).and_return(true)
    Conditions.store = Conditions::Store.new({}, data_path: File.join(@dir, 'c.json'))
    Encounter.state = Encounter::State.new({}, data_path: File.join(@dir, 'e.json'),
                                               creature_lookup: ->(id) { Creatures.lookup(id) })
    @caster = Encounter.state.add_combatant(lira.to_s)
    @other  = Encounter.state.add_combatant(brynn.to_s)
    header 'Host', 'localhost'
  end

  def blob(path)
    get path
    JSON.parse(CGI.unescapeHTML(last_response.body.match(/data-builder="([^"]*)"/)[1]))
  end

  def caster_competency(spell)
    steps = blob("/encounter/cast_builder?caster_id=#{@caster[:id]}")['steps']
    lists = steps.flat_map { |s| (s['options_map'] || {}).select { |k, _| k.split('|').include?(spell) }.values.flatten }
                 .filter_map { |o| o.dig('patch', 'set_bpl')&.find { |e| e['id'] == 'caster' } }
    lists.map { |e| e['bonus_penalty_list'].find { |type, _| type == 'Competency' }&.at(1).to_i }.max
  end

  it 'rerolls each Ace, not each Success, of a blind attacker with Blind Fight' do
    reroll = lambda do
      get "/encounter/attack_builder?attacker_id=#{@other[:id]}"
      JSON.parse(CGI.unescapeHTML(last_response.body.match(/data-roll-id="attacker"[^>]*data-config='([^']*)'/)[1]))['condition_reroll']
    end
    Conditions.store.instance_for(brynn.to_s).apply_named_effect('blind', source_id: 'test:blind')
    expect(reroll.call).to eq('scope' => 'successes', 'label' => 'Blind')
    Creatures::Dataset.get(brynn)[:feats] = [{ name: 'Blind Fight', grant: 'martial_feat', choice: nil }]
    allow(Feats).to receive(:active?).and_return(true)
    expect(reroll.call).to eq('scope' => 'criticals', 'label' => 'Blind')
  end

  it 'takes the weapon penalty on the martial roll an attack is built from' do
    helper = Sinatra::Application.new!
    wizard = Creatures.lookup(lira)
    sword  = { item_type: 'Long sword', ranged: false, groups: ['Long Blades'] }
    dagger = { item_type: 'Dagger', ranged: false, groups: ['Short Blades'] }
    comp   = ->(w) { helper.send(:weapon_roll_inputs, wizard, w)[:competency_modifier].to_a[1].to_i }
    expect(EquipmentTraining.weapon_penalty(wizard, 'Long sword')).to eq(-2)
    plain = Proficiencies::Compute.breakdown(key: 'martial', creature: wizard, attribute_override: :str)
    worst = [plain[:penalty], -2].min
    expect(comp.call(sword)).to eq(plain[:bonus] + worst)
    expect(comp.call(dagger)).to eq(plain[:bonus] + plain[:penalty])
  end

  describe 'Power Attack' do
    def preview(extra = {})
      post '/encounter/resolve_attack', JSON.generate({
        'commit' => false, 'target_id' => @caster[:id], 'weapon_type' => 'Unarmed', 'defense' => { 'choice' => 'none' },
        'attacker' => { 'id' => @other[:id], 'dice' => 2, 'successes' => 2 }
      }.merge(extra)), 'CONTENT_TYPE' => 'application/json'
      JSON.parse(last_response.body)
    end

    def power_step
      blob("/encounter/attack_builder?attacker_id=#{@other[:id]}")['steps'].find { |s| s['key'] == 'power' }
    end

    it 'is not offered without the Feat, and holding dice back then changes nothing' do
      expect(power_step).to be_nil
      expect(preview('power_attack' => 2)).to eq(preview)
    end

    it 'holds dice back for 2 damage each, at the price of the dice it would have rolled' do
      plain = preview
      Creatures::Dataset.get(brynn)[:feats] = [{ name: 'Power Attack', grant: 'martial_feat', choice: nil }]
      allow(Feats).to receive(:active?).and_return(true)
      step = power_step
      expect(step).to include('options_by' => ['action'], 'options_by_value' => true)
      four = step['options_map']['Unarmed|4']
      expect(four.map { |o| o['value'] }).to eq(%w[power|0 power|1 power|2 power|3])
      expect(four[2]).to include('label' => 'Hold back 2: roll 2, +4 damage')
      speed = four[0]['patch']['set_speed'][0]['speed']
      expect(four[2]['patch']).to eq('set_dice' => [{ 'id' => 'attacker', 'count' => 2 }],
                                    'set_speed' => [{ 'id' => 'attacker', 'speed' => speed + 2 }])
      held = preview('power_attack' => 2)
      expect(held['damage']).to eq(plain['damage'] + 4)
      spend = ->(out) { out['pool_spends'].find { |s| s['id'] == @other[:id] }['amount'] }
      expect(spend.call(held)).to eq(spend.call(plain) + 2)
    end
  end

  it 'raises the casting Competency of a Spell of the School Specialization school' do
    before_focus = caster_competency('Fire Dart')
    expect(before_focus).not_to be_nil
    reason = Creatures.take_feat(lira, grant: 'arcana_feat', feat: 'School Specialization', choice: 'resonance')
    expect(Creatures.lookup(lira).feats.map { |f| f[:name] }).to include('School Specialization'), reason.inspect
    expect(caster_competency('Fire Dart')).to eq(before_focus + 1)
  end
end
