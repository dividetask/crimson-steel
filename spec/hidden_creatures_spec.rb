require 'spec_helper'
require 'rack/test'
require 'tmpdir'
require_relative '../app'

# docs/project/scenes.md → Hidden creatures
RSpec.describe 'Hidden creatures', type: :request do
  include Rack::Test::Methods
  def app = Sinatra::Application

  let(:tmp) { Dir.mktmpdir('hidden') }
  let(:tab) { { 'REMOTE_ADDR' => '192.168.1.60', 'HTTP_COOKIE' => 'crimson_device_id=0123456789abcdef' } }
  let(:phone) { { 'REMOTE_ADDR' => '192.168.1.50', 'HTTP_COOKIE' => 'crimson_device_id=fedcba9876543210' } }
  let(:host) { { 'REMOTE_ADDR' => '127.0.0.1' } }
  let(:es) { Encounter.state }
  let(:store) { Chronicle.store }
  let(:pc_ids) { Creatures.player_controlled.map { |c| c[:id].to_s } }
  def json = JSON.parse(last_response.body)

  around do |ex|
    chronicle_was = Chronicle.store
    conditions_was = Conditions.store
    Creatures::Dataset.data_dir = tmp
    Creatures::Dataset.load!
    ex.run
  ensure
    Creatures::Dataset.reset!
    Chronicle.store = chronicle_was
    Conditions.store = conditions_was
  end

  before do
    header 'Host', '192.168.1.10:4567'
    DeviceRegistry.instance_variable_set(:@instance, DeviceRegistry.new(File.join(tmp, 'devices.json')))
    DiceColors.instance_variable_set(:@instance, DiceColors.new(File.join(tmp, 'dice_colors.json')))
    ActionFlows.instance = ActionFlows.new
    GROUP_CHECKS.clear
    Conditions.store = Conditions::Store.new({}, data_path: File.join(tmp, 'conditions.json'))
    Chronicle.store = Chronicle::Store.new({ 'chapters' => [{ 'number' => 1, 'name' => 'One' }] },
                                           data_path: File.join(tmp, 'chronicle.json'))
    Atlas.state = Atlas::State.new({}, data_path: File.join(tmp, 'atlas.json'))
    allow_any_instance_of(Sinatra::Application).to receive(:equip_spawned_creature)
    Encounter.state = Encounter::State.new({}, data_path: File.join(tmp, 'encounter.json'),
                                               creature_lookup: ->(id) { Creatures.lookup(id) })
    es.reconcile_pcs(pc_ids)
    DeviceRegistry.instance.touch('0123456789abcdef')
    DeviceRegistry.instance.assign_dm('0123456789abcdef')
    DeviceRegistry.instance.touch('fedcba9876543210')
    DeviceRegistry.instance.assign_character('fedcba9876543210', 3)
  end

  after do
    DeviceRegistry.reset!
    DiceColors.reset!
    FileUtils.remove_entry(tmp) if File.exist?(tmp)
  end

  let(:map_id) { Atlas.state.add_map(name: 'Glade', width: 10, height: 8) }
  # 2001 is a named NPC, 310 a monster template.
  let!(:scene_id) do
    store.add_entry(entry_type: 'scene', title: 'The Glade', active: true, map_id: map_id,
                    scene_creatures: [{ creature_id: 2001, count: 1 }, { creature_id: 310, count: 1, hidden: true }])
  end

  def enter!
    post '/api/dm/phase', { phase: 'social', scene_id: scene_id }.to_json, tab.merge('CONTENT_TYPE' => 'application/json')
    expect(last_response.status).to eq(200)
  end

  def npc = es.combatants.find { |c| c[:creature_id] == '2001' }
  def lurker = es.combatants.find { |c| c[:hidden] }
  def initiative(env)
    get '/api/initiative', {}, env
    expect(last_response.status).to eq(200)
    JSON.parse(last_response.body)
  end

  it 'keeps a hidden row apart from a shown one of the same creature' do
    rows = Chronicle::Entry.normalize_scene_creatures([{ creature_id: 100, count: 1 }, { creature_id: 100, count: 2, hidden: true },
                                                       { creature_id: 100, count: 1, hidden: '1' }])
    expect(rows).to eq([{ 'creature_id' => 100, 'count' => 1 }, { 'creature_id' => 100, 'count' => 3, 'hidden' => true }])
  end

  it 'saves the form\'s Shown / Hidden choice' do
    header 'Host', 'localhost'
    post '/chronicle/entries', { entry_type: 'scene', title: 'Docks', chapter: 1, active: 'true', scene_creature_id: %w[100 2003],
                                 scene_creature_count: %w[1 2], scene_creature_hidden: %w[0 1] }, host
    docks = store.list_entries(entry_type: 'scene').find { |e| e['title'] == 'Docks' }
    expect(docks['scene_creatures']).to eq([{ 'creature_id' => 100, 'count' => 1 }, { 'creature_id' => 2003, 'count' => 2, 'hidden' => true }])
  end

  it 'brings a hidden row in hidden, and tells the players nothing of it' do
    enter!
    expect(lurker).not_to be_nil
    expect(npc[:hidden]).to be(false)
    Atlas.state.place_token(map_id: map_id, creature_id: lurker[:creature_id], x: 1, y: 1)
    Atlas.state.place_token(map_id: map_id, creature_id: '2001', x: 2, y: 2)

    seen = initiative(phone)
    expect(seen['order'].map { |r| r['combatant_id'] }).to include(npc[:id])
    expect(seen['order'].map { |r| r['combatant_id'] }).not_to include(lurker[:id])
    expect(seen['targets'].map { |t| t['combatant_id'] }).not_to include(lurker[:id])
    expect(seen['scene']['map']['tokens'].map { |t| t['combatant_id'] }).to eq([npc[:id]])
    expect(last_response.body).not_to include(Creatures.lookup(lurker[:creature_id]).name)

    dm = initiative(tab)
    row = dm['order'].find { |r| r['combatant_id'] == lurker[:id] }
    expect(row['name']).to end_with('(hidden)')
    expect(dm['dm_actors'].find { |a| a['combatant_id'] == lurker[:id] }['name']).to end_with('(hidden)')
  end

  it 'refuses a player aiming at a hidden creature, or giving it something' do
    enter!
    post '/api/turn/requests', { key: 'attack:unarmed', dice: 3, target_id: lurker[:id] }.to_json,
         phone.merge('CONTENT_TYPE' => 'application/json')
    expect(last_response.status).to eq(422)
    expect(json['error']).to eq('choose a target')
    post '/api/downtime/give', { ref: 0, combatant_id: lurker[:id], quantity: 1 }.to_json,
         phone.merge('CONTENT_TYPE' => 'application/json')
    expect(last_response.status).not_to eq(200)
  end

  it 'lets the DM show it again, on the web and from the tablet\'s Adjust' do
    enter!
    id = lurker[:id]
    get "/api/dm/adjust/#{id}", {}, tab
    expect(json['fields'].find { |f| f['key'] == 'hidden' }['value']).to eq(1)
    post "/api/dm/adjust/#{id}", { values: { hidden: 0 } }.to_json, tab.merge('CONTENT_TYPE' => 'application/json')
    expect(last_response.status).to eq(200)
    expect(es.combatant(id)[:hidden]).to be(false)
    expect(initiative(phone)['order'].map { |r| r['combatant_id'] }).to include(id)

    post '/encounter/set_hidden', { combatant_id: id, hidden: 1 }, host
    expect(es.combatant(id)[:hidden]).to be(true)
    # A Player Character has no such field.
    get "/api/dm/adjust/#{es.combatants.find { |c| pc_ids.include?(c[:creature_id]) }[:id]}", {}, tab
    expect(json['fields'].map { |f| f['key'] }).not_to include('hidden')
  end

  it 'shows everyone once a fight starts' do
    enter!
    id = lurker[:id]
    es.start_combat
    expect(es.combatant(id)[:hidden]).to be(false)
    expect(es.set_hidden(id, true)).to be(false)
  end

  it 'asks the players only for their roll in a public check against a hidden creature' do
    enter!
    name = Creatures.lookup(lurker[:creature_id]).name
    # Perception / Disguise: the players' Perception against the creature's Disguise.
    post '/api/dm/group_check', { public: true, players: [], npcs: [lurker[:id]], pair: 3 }.to_json,
         tab.merge('CONTENT_TYPE' => 'application/json')
    expect(last_response.status).to eq(200)
    expect(json['check']['rolls'].map { |r| r['name'] }).to include("#{name} (hidden)")

    check = initiative(phone)['group_checks'].first
    expect(check['title']).to eq('Perception check')
    post "/api/group_checks/#{check['id']}/roll", {}, phone
    expect(last_response.status).to eq(200)
    check = initiative(phone)['group_checks'].first
    expect(check['against']).to eq([])
    expect(RollLog.store.recent(1).first['roll_name']).to eq('Perception check')
    get '/api/history', {}, phone
    expect(last_response.body).not_to include(name)

    # Shown later: the earlier check still does not name it.
    es.set_hidden(lurker[:id], false)
    expect(initiative(phone)['group_checks'].first['title']).to eq('Perception check')
  end

  # The author, 2026-12-21: Dismiss on both tablets; a Phase change ends the checks.
  it 'lets a player dismiss a check, the DM close it, and a Phase change end it' do
    enter!
    json_env = tab.merge('CONTENT_TYPE' => 'application/json')
    post '/api/dm/group_check', { public: true, players: [], npcs: [npc[:id]], pair: 3 }.to_json, json_env
    check = initiative(phone)['group_checks'].first
    post "/api/group_checks/#{check['id']}/roll", {}, phone
    post "/api/group_checks/#{check['id']}/dismiss", {}, phone
    expect(last_response.status).to eq(200)
    expect(initiative(phone)['group_checks']).to eq([])
    expect(GROUP_CHECKS.map { |g| g['id'] }).to include(check['id'])

    post "/api/dm/group_checks/#{check['id']}/close", {}, tab
    expect(GROUP_CHECKS).to be_empty

    post '/api/dm/group_check', { public: true, players: [], npcs: [npc[:id]], pair: 3 }.to_json, json_env
    expect(initiative(phone)['group_checks'].size).to eq(1)
    post '/api/dm/phase', { phase: 'traveling' }.to_json, json_env
    expect(last_response.status).to eq(200)
    expect(GROUP_CHECKS).to be_empty
    expect(initiative(phone)['group_checks']).to eq([])
  end

  it 'names a shown creature in a public check as before' do
    enter!
    post '/api/dm/group_check', { public: true, players: [], npcs: [npc[:id]], pair: 3 }.to_json,
         tab.merge('CONTENT_TYPE' => 'application/json')
    expect(initiative(phone)['group_checks'].first['title']).to eq("Perception check against #{Creatures.lookup(2001).name}")
  end

  it 'keeps a hidden creature\'s action from the players with no part in it' do
    enter!
    mine = es.combatants.find { |c| c[:creature_id] == '3' }
    other = es.combatants.find { |c| pc_ids.include?(c[:creature_id]) && c[:creature_id] != '3' }
    flow = ActionFlow.new(kind: 'cast', actor_id: lurker[:id], actor_name: 'Lurker', turn_key: 'k', blob: nil,
                          declare: [['target', other[:id].to_s]], summary: 'Charm', names: {})
    expect(flow.note_hidden!(es.hidden_combatant_ids).unseen?).to be(true)
    expect(flow.part_of?([mine[:id]])).to be(false)
    expect(flow.part_of?([other[:id]])).to be(true)
    # It sticks once the creature is shown.
    expect(flow.note_hidden!([]).unseen?).to be(true)
    plain = ActionFlow.new(kind: 'cast', actor_id: npc[:id], actor_name: 'NPC', turn_key: 'k', blob: nil,
                           declare: [['target', other[:id].to_s]], summary: 'Charm', names: {})
    expect(plain.note_hidden!(es.hidden_combatant_ids).unseen?).to be(false)
  end
end
