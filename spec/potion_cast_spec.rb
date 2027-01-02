require 'spec_helper'
require 'rack/test'
require 'tmpdir'
require 'json'
require 'yaml'
require_relative '../app'

# equipment_design.md → Item Forms (Casting skill, Rank);
# encounter_design.md → Channel a held Spell.
RSpec.describe 'A Potion or a Scroll, cast by whoever uses it', type: :request do
  include Rack::Test::Methods
  def app = Sinatra::Application

  POTION_CARRIED = [['Potion of Heal', 0, 3], ['Potion of Heal', 1, 1], ['Scroll of Heal', 0, 1],
                    ['Potion of Expeditious Retreat', 1, 1], ['Potion of Recharge', 1, 1], ['Scroll of Recharge', 1, 1]].freeze
  HEAL_PETTY = 'Heal Petty Wounds'.freeze

  let(:tmp) { Dir.mktmpdir('potion-cast') }
  let(:pc)  { Creatures.player_controlled.to_a[3] } # a fighter: no ranks in any casting Skill
  let(:player_env) { { 'REMOTE_ADDR' => '192.168.1.50' } }
  let(:dm_env) { { 'REMOTE_ADDR' => '127.0.0.1', 'CONTENT_TYPE' => 'application/json' } }
  let(:es) { Encounter.state }
  let(:helpers) { Sinatra::Application.new! }
  let(:conditions) { Conditions.store.instance_for(pc[:id].to_s) }

  before do
    header 'Host', '192.168.1.10:4567'
    DeviceRegistry.instance_variable_set(:@instance, DeviceRegistry.new(File.join(tmp, 'devices.json')))
    PlayerRequests.instance = PlayerRequests.new
    DiceColors.instance_variable_set(:@instance, DiceColors.new(File.join(tmp, 'dice_colors.json')))
    ActionFlows.instance = ActionFlows.new
    Conditions.store = Conditions::Store.new({}, data_path: File.join(tmp, 'conditions.json'))
    File.write(File.join(tmp, 'equipment_data.yaml'), YAML.dump(
      'characters' => { pc[:id].to_s => { 'inventory' => POTION_CARRIED.map do |item, tier, n|
        { 'item' => item, 'tier' => tier, 'quantity' => n }
      end } }
    ))
    ds = Equipment::Dataset.load(data_path: File.join(tmp, 'equipment_data.yaml'))
    Equipment.instance_variable_set(:@instance, Equipment::Instance.new(
      catalog: Equipment.catalog, store: Equipment::Dataset::StoreAdapter.new(ds),
      creature_accessor: Equipment::Dataset::CreatureAdapter.new(ds), loot: Equipment::LootTables.load
    ))
    @round = 100
    Encounter.state = Encounter::State.new(
      {}, data_path: File.join(tmp, 'encounter.json'), creature_lookup: ->(id) { Creatures.lookup(id) },
          current_timestamp_fn: -> { { day_index: 0, round_of_day: @round } }, rounds_per_day: 14_400
    )
    get '/api/hello', {}, player_env
    DeviceRegistry.instance.assign_character(rack_mock_session.cookie_jar['crimson_device_id'], pc[:id])
    es.reconcile_pcs(Creatures.player_controlled.map { |c| c[:id] })
    es.start_combat
    es.set_phase('combat')
    @mine = es.combatants.find { |c| c[:creature_id].to_s == pc[:id].to_s }
    es.set_acting_combatant(@mine[:id])
    es.begin_turn_for(@mine[:id])
  end

  after do
    Equipment.reset!
    DeviceRegistry.reset!
    DiceColors.reset!
    FileUtils.remove_entry(tmp) if File.exist?(tmp)
  end

  # The user's ranks, Skill by Skill; every other Skill keeps its own.
  def ranks(table)
    allow_any_instance_of(Creatures::Accessor).to receive(:ranks_for).and_wrap_original do |original, skill|
      table.fetch(skill.to_s) { original.call(skill) }
    end
  end

  def items
    acc = Creatures.lookup(pc[:id])
    helpers.send(:consumable_castables, @mine, acc, 20).to_h { |sp| [[sp[:item][:item_type], sp[:item][:tier]], sp] }
  end

  def phone_options
    get '/api/initiative', {}, player_env
    JSON.parse(last_response.body)['options']
  end

  # The Game Master commits the use of one carried Item, as the Item pane sends it.
  def use(item_type, tier = 0, successes: 0, skill: nil)
    sp = items.fetch([item_type, tier])
    it = sp[:item]
    post '/encounter/resolve_cast', JSON.generate(
      commit: true, spell_name: it[:spell], spell: { name: it[:spell], tier: it[:tier], cast_skill: skill || sp[:skill] },
      item: { ref: it[:ref], owner_id: it[:owner_id], form: it[:form], tier: it[:tier], item_type: it[:item_type], display: it[:display] },
      caster: { id: @mine[:id], dice: 4, speed: 0, successes: successes }, targets: [{ id: @mine[:id] }]
    ), dm_env
    JSON.parse(last_response.body)
  end

  def channel(entry, successes:)
    post '/encounter/resolve_cast', JSON.generate(
      commit: true, spell_name: "channel:#{entry[:id]}", spell: { name: "channel:#{entry[:id]}" },
      caster: { id: @mine[:id], dice: 4, speed: 0, successes: successes }, targets: []
    ), dm_env
    JSON.parse(last_response.body)
  end

  def next_turn
    es.apply_per_turn_cleanup(@mine[:id])
    @round += 1
    es.begin_turn_for(@mine[:id])
  end

  def held = es.combatant(@mine[:id])[:concentration]
  def applied(out) = out['targets'].flat_map { |t| t['applied'].map { |a| a['kind'] } }
  def bleeding = (conditions.state.afflictions['bleeding'] || {})[:potency].to_i
  def channel_names = phone_options.select { |o| o['key'].start_with?('cast:channel:') }.map { |o| o['name'] }

  it 'asks its drinker no Save, as a Scroll of the same Spell does (encounter_design.md → Saving Throws)' do
    get "/encounter/item_builder?actor_id=#{@mine[:id]}", {}, dm_env
    steps = JSON.parse(CGI.unescapeHTML(last_response.body.match(/data-builder="([^"]*)"/)[1]))['steps']
    asked = lambda do |type|
      steps.find { |s| s['key'] == 'defense' }['options_map']["#{@mine[:id]}|#{items.fetch([type, 1])[:key]}"].map { |o| o['label'] }
    end
    expect(asked.call('Potion of Recharge')).to eq(['No save (potion)'])
    expect(asked.call('Scroll of Recharge').first).to start_with('Charisma save')
  end

  describe 'its rank (Potion Minimum Rank)' do
    it 'is at least the Formula of the Potion\'s Tier, Tier 0 counting as a half' do
      expect((0..2).map { |t| Equipment.instance.potion_minimum_rank(t) }).to eq([1, 2, 3])
    end

    it 'holds a Potion for that many turns when its drinker has no ranks' do
      ranks('healing' => 0, 'druidic' => 0, 'evocation' => 0)
      use('Potion of Heal', 0)
      use('Potion of Heal', 1)
      expect(held.map { |e| e[:expires_on_round] - @round }).to eq([1, 2])
    end

    it 'leaves a drinker with more ranks their own' do
      ranks('healing' => 0, 'druidic' => 0, 'evocation' => 5)
      use('Potion of Heal', 0)
      expect(held.first[:expires_on_round] - @round).to eq(5)
    end

    it 'times a Potion\'s bonus by it' do
      ranks('evocation' => 0)
      use('Potion of Expeditious Retreat', 1)
      minute = (60 / Encounter::Duration.round_length).ceil
      speed = conditions.state.effects.find { |e| e[:target_key].to_s == 'speed' }
      expect(speed[:ends_on_round] - @round).to eq(2 * minute)
    end

    it 'reads a Tier 1 Potion of Expeditious Retreat as Personal Retreat' do
      expect(CreatureSheet.spell_variant_name('Expeditious Retreat', 1)).to eq('Personal Retreat')
    end

    it 'is a Potion\'s alone: a Scroll is read with its reader\'s ranks' do
      ranks('healing' => 0, 'druidic' => 0, 'evocation' => 0)
      use('Scroll of Heal', 0)
      expect(held.first[:expires_on_round]).to eq(@round)
    end

    it 'is not the page\'s to set' do
      ranks('healing' => 0, 'druidic' => 0, 'evocation' => 0)
      sp = items.fetch(['Scroll of Heal', 0])
      it = sp[:item]
      post '/encounter/resolve_cast', JSON.generate(
        commit: true, spell_name: it[:spell], spell: { name: it[:spell], tier: 0, min_rank: 9 },
        item: { ref: it[:ref], owner_id: it[:owner_id], form: it[:form], tier: 0 },
        caster: { id: @mine[:id], dice: 4, speed: 0, successes: 0 }, targets: [{ id: @mine[:id] }]
      ), dm_env
      expect(held.first[:expires_on_round]).to eq(@round)
    end
  end

  describe 'its Skill' do
    it 'is the one its user is best at: the Spell\'s own, or evocation' do
      ranks('healing' => 0, 'druidic' => 0, 'evocation' => 3)
      expect(items.fetch(['Potion of Heal', 0])).to include(skill: 'evocation')
      ranks('healing' => 0, 'druidic' => 6, 'evocation' => 3)
      expect(items.fetch(['Potion of Heal', 0])).to include(skill: 'druidic')
      expect(items.fetch(['Scroll of Heal', 0])).to include(skill: 'druidic')
    end

    it 'is the Spell\'s first listed when its user is as good at each' do
      ranks('healing' => 0, 'druidic' => 0, 'evocation' => 0)
      expect(items.fetch(['Potion of Heal', 0])).to include(skill: 'healing')
    end

    # Prowess 5 is a +1 bonus on 6 dice, Prowess 4 no bonus on 10: the bonus counts first.
    it 'is ranked by bonus, then Prowess, then the order listed' do
      spell = { 'skills' => %w[healing druidic] }
      best = lambda do |standing|
        allow(helpers).to receive(:skill_standing) { |_acc, skill| standing.fetch(skill.to_s) }
        helpers.send(:best_item_skill, double('user', trained_skills: []), spell)
      end
      expect(best.call('healing' => [0, 4], 'druidic' => [1, 5], 'evocation' => [0, 3])).to eq('druidic')
      expect(best.call('healing' => [-2, 4], 'druidic' => [-2, 4], 'evocation' => [0, 1])).to eq('evocation')
      expect(best.call('healing' => [1, 5], 'druidic' => [1, 7], 'evocation' => [1, 6])).to eq('druidic')
      expect(best.call('healing' => [1, 6], 'druidic' => [1, 6], 'evocation' => [1, 6])).to eq('healing')
    end

    it 'reads a Skill\'s bonus as its roll carries it, and its Prowess' do
      acc = Creatures.lookup(pc[:id])
      planes = Proficiencies::Compute.breakdown(key: 'lore_planes', creature: acc)
      expect(planes[:trained]).to be(false)
      expect(helpers.send(:skill_standing, acc, 'lore_planes'))
        .to eq([planes[:bonus] + Proficiencies::Config.non_proficiency_penalty, planes[:prowess]])
      ranks('lore_planes' => 9)
      trained = Proficiencies::Compute.breakdown(key: 'lore_planes', creature: acc)
      expect(helpers.send(:skill_standing, acc, 'lore_planes')).to eq([trained[:prowess] / 5, trained[:prowess]])
      expect(helpers.send(:skill_standing, nil, 'lore_planes')).to eq([0, 0])
    end

    it 'takes a family of Skills as each one its user has trained' do
      acc = double('user', trained_skills: %w[perform_sing arcana perform_dance])
      expect(helpers.send(:item_skill_options, { 'skills' => %w[perform_ arcana] }, acc))
        .to eq(%w[perform_dance perform_sing arcana evocation])
      expect(helpers.send(:item_skill_options, { 'skills' => %w[perform_] }, nil)).to eq(%w[evocation])
    end

    it 'is not asked for: one Skill on the page, none to pick on the phone' do
      ranks('healing' => 2, 'druidic' => 6, 'evocation' => 3)
      expect(items.values.map { |sp| sp[:skill_options].size }.uniq).to eq([1])
      potion = phone_options.find { |o| o['kind'] == 'item' && o['name'].include?('Heal') }
      expect(potion).not_to have_key('skills')
      expect(potion['skill']).to include('name' => 'Druidic')
    end

    it 'is the server\'s to pick, whatever the page sends' do
      ranks('healing' => 0, 'druidic' => 6, 'evocation' => 3)
      expect(use('Potion of Heal', 0, skill: 'evocation')).to include('cast_skill' => 'druidic')
      expect(held.first).to include(cast_skill: 'druidic')
    end
  end

  describe 'a Potion of Heal, drunk' do
    before do
      ranks('healing' => 0, 'druidic' => 0, 'evocation' => 4)
      conditions.apply_hit_point_damage({ minor: 6 })
      conditions.inflict_affliction('bleeding', inflicter_tier: 0, delta: 9)
    end

    it 'heals, and is held: its drinker channels it on themselves' do
      expect(applied(use('Potion of Heal', 0, successes: 0))).to include('heal')
      next_turn
      expect(channel_names).to eq(["Potion of #{HEAL_PETTY} (channel)"])
      out = channel(held.first, successes: 2)
      expect(out).to include('channeled' => true, 'mana_spent' => 0, 'cast_skill' => 'evocation')
      expect(applied(out)).to eq(%w[bleed_reduction])
      expect(bleeding).to eq(6) # (Tier 0 as 0.5, + 1) × 2 Successes, rounded down: 3 less
    end

    # conditions_design.md → Magic toxicity.
    it 'does an Oversaturated drinker no good, and costs it Charisma' do
      conditions.set_magic_toxicity(500)
      before = conditions.state.hp_damage.dup
      out = use('Potion of Heal', 0, successes: 2)
      expect(out['targets'].first).to include('oversaturated' => true, 'applied' => [])
      expect(conditions.state.hp_damage).to eq(before)
      expect(bleeding).to eq(9)
      added = conditions.state.magic_toxicity - 500
      expect(added).to be_positive
      expect(out['toxicity']).to include('requested' => added, 'charisma_damage' => added)
      expect(conditions.ability_damage_to(:cha)).to eq(added)
    end

    it 'is channeled from the drinker\'s own phone, with nobody to pick' do
      use('Potion of Heal', 0)
      next_turn
      opt = phone_options.find { |o| o['key'] == "cast:channel:#{held.first[:id]}" }
      expect(opt).to include('target' => 'self', 'mana_cost' => 0, 'category' => 'main')
      expect(opt['skill']).to include('name' => 'Evocation')
      post '/api/turn/requests', JSON.generate(key: opt['key'], dice: opt['dice'].first['dice']),
           player_env.merge('CONTENT_TYPE' => 'application/json')
      expect(JSON.parse(last_response.body)).to include('ok' => true)
    end

    it 'out of a fight is held until the clock passes it, with its channel in the Cast list' do
      post '/encounter/end_combat', {}, 'REMOTE_ADDR' => '127.0.0.1'
      header 'Host', '127.0.0.1:4567'
      expect(applied(use('Potion of Heal', 0))).to include('heal')
      expect(helpers.send(:dm_actor_has_spells?, pc[:id])).to be(false) # it knows no Spell: the held cast is why
      get '/dm/actor_panel', { 'actor_id' => @mine[:id] }, 'REMOTE_ADDR' => '127.0.0.1'
      expect(last_response.body).to include('data-ta-action="cast"')
      get '/encounter/cast_builder', { 'caster_id' => @mine[:id] }, 'REMOTE_ADDR' => '127.0.0.1'
      expect(last_response.body).to include("channel:#{held.first[:id]}")
      @round += 4 # its 4 "rank turns" are over
      expect(es.end_expired_channels.map { |e| e[:spell_name] }).to eq(['Heal'])
      expect(held).to eq([])
    end

    it 'a second heals too, and each is channeled on its own' do
      use('Potion of Heal', 0)
      next_turn
      expect(applied(use('Potion of Heal', 0))).to include('heal')
      expect(held.size).to eq(2)
      expect(channel_names).to eq(["Potion of #{HEAL_PETTY} (channel 1)", "Potion of #{HEAL_PETTY} (channel 2)"])
    end

    it 'loses the one a turn goes by without channeling' do
      use('Potion of Heal', 0)
      next_turn
      first = held.first
      use('Potion of Heal', 0)
      channel(first, successes: 1)
      next_turn
      expect(held.size).to eq(2)
      second = held.last
      channel(second, successes: 1)
      next_turn
      expect(held.map { |e| e[:id] }).to eq([second[:id]])
      expect(channel(first, successes: 1)).to include('ok' => false, 'error' => 'that Spell is no longer held')
    end
  end
end
