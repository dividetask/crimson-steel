require 'spec_helper'
require 'rack/test'
require 'tmpdir'
require 'json'
require 'yaml'
require_relative '../app'

# encounter_design.md → A Spell's action; Long Cast → From a Scroll.
RSpec.describe 'A Potion or a Scroll', type: :request do
  include Rack::Test::Methods
  def app = Sinatra::Application

  let(:tmp) { Dir.mktmpdir('item-action') }
  let(:pc)  { Creatures.player_controlled.first }
  let(:player_env) { { 'REMOTE_ADDR' => '192.168.1.50' } }
  let(:dm_env) { { 'REMOTE_ADDR' => '127.0.0.1', 'CONTENT_TYPE' => 'application/json' } }
  let(:es) { Encounter.state }
  let(:helpers) { Sinatra::Application.new! }
  let(:main_min) { Encounter::Config.main_action_minimum }

  INVENTORY = [['Scroll of Hearsay', 0], ['Scroll of Detect Magic', 0], ['Scroll of Divine Favor', 0],
               ['Scroll of Glamour', 0], ['Potion of Heal', 0]].freeze

  before do
    header 'Host', '192.168.1.10:4567'
    DeviceRegistry.instance_variable_set(:@instance, DeviceRegistry.new(File.join(tmp, 'devices.json')))
    PlayerRequests.instance = PlayerRequests.new
    DiceColors.instance_variable_set(:@instance, DiceColors.new(File.join(tmp, 'dice_colors.json')))
    ActionFlows.instance = ActionFlows.new
    Conditions.store = Conditions::Store.new({}, data_path: File.join(tmp, 'conditions.json'))
    File.write(File.join(tmp, 'equipment_data.yaml'), YAML.dump(
      'characters' => { pc[:id].to_s => { 'inventory' => INVENTORY.map { |item, tier| { 'item' => item, 'tier' => tier } } } }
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

  def carried = Equipment.instance.get_inventory("creature:#{pc[:id]}").map(&:item_type)

  def items
    acc = Creatures.lookup(pc[:id])
    helpers.send(:consumable_castables, @mine, acc, 20).to_h { |sp| [sp[:item][:item_type], sp] }
  end

  def phone_items
    get '/api/initiative', {}, player_env
    JSON.parse(last_response.body)['options'].select { |o| o['kind'] == 'item' }.to_h { |o| [o['name'], o] }
  end

  # The Game Master commits the use of one carried Item.
  def use(item_type, commit: true, dice: 0, successes: 0)
    sp = items.fetch(item_type)
    it = sp[:item]
    post '/encounter/resolve_cast', JSON.generate(
      commit: commit, spell_name: it[:spell], spell: { name: it[:spell], tier: it[:tier], cast_skill: sp[:skill] },
      item: { ref: it[:ref], owner_id: it[:owner_id], form: it[:form], tier: it[:tier], item_type: it[:item_type], display: it[:display] },
      caster: { id: @mine[:id], dice: dice, speed: 0, successes: successes }, targets: []
    ), dm_env
    expect(last_response.status).to eq(200), last_response.body
    JSON.parse(last_response.body)
  end

  describe 'its action' do
    it 'is a Main Action, whatever the Spell\'s own' do
      expect(items.fetch('Scroll of Divine Favor')).to include(action_min: main_min)                 # a Bonus Action Spell
      expect(items.fetch('Scroll of Glamour')).to include(action_min: main_min, reaction: false)     # a Reaction Spell
      expect(items.fetch('Potion of Heal')).to include(action_min: main_min)
    end

    it 'is a Main Action for a Potion of a Bonus Action Spell' do
      acc = Creatures.lookup(pc[:id])
      potion = helpers.send(:castable_descriptor, acc, 'Divine Favor', 0, 20, nil, mana_cost: 0, item: { form: 'potion' })
      expect(potion).to include(action_min: main_min)
    end

    it 'reads as a Main Action on the phone' do
      expect(phone_items.values.map { |o| o['category'] }.uniq).to eq(['main'])
    end

    # android_app.md → Initiative screen → Consumables.
    it 'carries its picture and how many are carried, for its tile' do
      Equipment.instance.get_inventory("creature:#{pc[:id]}").find { |st| st.item_type == 'Potion of Heal' }.quantity = 3
      potion = phone_items.values.find { |o| o['name'].include?('Heal') }
      expect(potion['quantity']).to eq(3)
      expect(potion['icon']).to eq(helpers.send(:item_icon_web_path, 'Potion of Heal'))
      expect(phone_items.values.map { |o| o['quantity'] }).to all(be >= 1)
    end

    it 'spends a Main Action' do
      before = es.main_actions_remaining(@mine[:id])
      use('Scroll of Divine Favor', dice: main_min)
      expect(es.main_actions_remaining(@mine[:id])).to eq(before - 1)
    end
  end

  describe 'a Potion\'s toxicity' do
    it 'reads on the phone as what the Potion lands: its own and its Spell\'s' do
      sp = items.fetch('Potion of Heal')
      it = sp[:item]
      post '/encounter/resolve_cast', JSON.generate(
        commit: false, spell_name: it[:spell], spell: { name: it[:spell], tier: it[:tier], cast_skill: sp[:skill] },
        item: { ref: it[:ref], owner_id: it[:owner_id], form: it[:form], tier: it[:tier], item_type: it[:item_type], display: it[:display] },
        caster: { id: @mine[:id], dice: 0, speed: 0, successes: 0 }, targets: [{ id: @mine[:id] }]
      ), dm_env
      landed = JSON.parse(last_response.body).dig('toxicity', 'requested')
      own = Equipment.instance.item_form_toxicity(item_tier: it[:tier], target_tier: Creatures.lookup(pc[:id]).tier)
      expect(landed).to be > own
      expect(phone_items.fetch(sp[:display])['toxicity']).to eq(landed)
    end
  end

  describe 'a Scroll of a Spell with a longer casting time' do
    it 'is offered, as a cast to begin' do
      expect(items.fetch('Scroll of Hearsay')).to include(begins: true, cast_time: '3d10 minutes')
      expect(items.fetch('Scroll of Detect Magic')).to include(begins: true, cast_time: '10 turns')
      opt = phone_items.fetch(items.fetch('Scroll of Hearsay')[:display])
      expect(opt).to include('category' => 'main')
      expect(opt['detail']).to include('takes 3d10 minutes')
    end

    it 'begins a Long Cast and is used up as it begins' do
      out = use('Scroll of Hearsay')
      expect(out).to include('begun' => true, 'spell' => 'Whisper to Spirits', 'item_consumed' => a_kind_of(String))
      expect(out).not_to include('draws')
      expect(carried).not_to include('Scroll of Hearsay')
      expect(es.casting(@mine[:id]).map { |e| e[:spell_name] }).to eq(['Whisper to Spirits'])
      expect(Conditions.store.instance_for(@mine[:creature_id]).active_effect_names).to include('casting')
    end

    it 'keeps the Scroll in a preview' do
      expect(use('Scroll of Hearsay', commit: false)).to include('begun' => true, 'committed' => false)
      expect(carried).to include('Scroll of Hearsay')
      expect(es.casting?(@mine[:id])).to be false
    end

    it 'is finished by its reader once the time is up, for no Mana' do
      use('Scroll of Hearsay')
      @round = 100 + (30 * 60 / 6) + 1
      acc = Creatures.lookup(pc[:id])
      ready = helpers.send(:spell_castables, @mine, acc, 20, 0).find { |sp| sp[:finishing] }
      expect(ready).to include(name: 'Whisper to Spirits', mana_cost: 0, affordable: true)
      post '/encounter/resolve_cast', JSON.generate(
        commit: true, spell_name: 'Whisper to Spirits', spell: { name: 'Whisper to Spirits' },
        caster: { id: @mine[:id], dice: main_min, speed: 0, successes: 1 }, targets: []
      ), dm_env
      out = JSON.parse(last_response.body)
      expect(out).to include('finished' => true, 'mana_spent' => 0)
      expect(out['draws'].size).to eq(1)
      expect(es.casting?(@mine[:id])).to be false
    end

    it 'takes its turns in Combat' do
      out = use('Scroll of Detect Magic')
      expect(out).to include('begun' => true)
      expect(es.casting(@mine[:id]).first).to include(turns_remaining: 9)
      expect(carried).not_to include('Scroll of Detect Magic')
    end
  end

  it 'uses a Scroll of any other Spell at once' do
    out = use('Scroll of Divine Favor', dice: main_min)
    expect(out).not_to include('begun')
    expect(carried).not_to include('Scroll of Divine Favor')
    expect(es.casting?(@mine[:id])).to be false
  end
end
