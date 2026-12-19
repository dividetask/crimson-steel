require 'spec_helper'
require 'rack/test'
require 'tmpdir'
require_relative '../app'

# docs/project/scenes.md
RSpec.describe 'Scenes', type: :request do
  include Rack::Test::Methods
  def app = Sinatra::Application

  let(:tmp) { Dir.mktmpdir('scenes') }
  let(:tab) { { 'REMOTE_ADDR' => '192.168.1.60', 'HTTP_COOKIE' => 'crimson_device_id=0123456789abcdef' } }
  let(:phone) { { 'REMOTE_ADDR' => '192.168.1.50', 'HTTP_COOKIE' => 'crimson_device_id=fedcba9876543210' } }
  let(:host) { { 'REMOTE_ADDR' => '127.0.0.1' } }
  let(:es) { Encounter.state }
  let(:store) { Chronicle.store }
  let(:pc_ids) { Creatures.player_controlled.map { |c| c[:id].to_s } }

  around do |ex|
    chronicle_was = Chronicle.store
    Creatures::Dataset.data_dir = tmp
    Creatures::Dataset.load!
    ex.run
  ensure
    Creatures::Dataset.reset!
    Chronicle.store = chronicle_was
  end

  before do
    header 'Host', '192.168.1.10:4567'
    DeviceRegistry.instance_variable_set(:@instance, DeviceRegistry.new(File.join(tmp, 'devices.json')))
    DiceColors.instance_variable_set(:@instance, DiceColors.new(File.join(tmp, 'dice_colors.json')))
    ActionFlows.instance = ActionFlows.new
    Chronicle.store = Chronicle::Store.new({ 'chapters' => [{ 'number' => 1, 'name' => 'One' }] },
                                           data_path: File.join(tmp, 'chronicle.json'))
    Atlas.state = Atlas::State.new({}, data_path: File.join(tmp, 'atlas.json'))
    allow_any_instance_of(Sinatra::Application).to receive(:equip_spawned_creature)
    Encounter.state = Encounter::State.new({}, data_path: File.join(tmp, 'encounter.json'),
                                               creature_lookup: ->(id) { Creatures.lookup(id) })
    es.reconcile_pcs(pc_ids)
    es.add_combatant('2003')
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

  let(:map_id) { Atlas.state.add_map(name: 'Tavern', width: 10, height: 8) }
  let!(:scene_id) do
    store.add_entry(entry_type: 'scene', title: 'The Tavern', public_description: 'Smoke and song.',
                    dm_description: 'The barkeep is a spy.', active: true, image: '/uploads/tavern.webp',
                    scene_creatures: [{ creature_id: 100, count: 2 }], map_id: map_id)
  end

  def get_json(path, env)
    get path, {}, env
    [last_response.status, JSON.parse(last_response.body)]
  end

  def post_json(path, body, env)
    post path, JSON.generate(body), env.merge('CONTENT_TYPE' => 'application/json')
    [last_response.status, JSON.parse(last_response.body)]
  end

  def roster_ids = es.combatants.map { |c| c[:creature_id].to_s }

  it 'is a private note with its creatures and map' do
    e = store.get_entry(scene_id)
    expect(e['shared']).to be(false)
    expect(e['scene_creatures']).to eq([{ 'creature_id' => 100, 'count' => 2 }])
    expect(e['map_id']).to eq(map_id)
  end

  it 'adds counts of the same creature together and drops empty rows' do
    rows = Chronicle::Entry.normalize_scene_creatures([{ creature_id: 100, count: 1 }, { creature_id: '', count: 3 },
                                                       { creature_id: '100', count: '2' }, { creature_id: 101, count: 0 }])
    expect(rows).to eq([{ 'creature_id' => 100, 'count' => 3 }])
  end

  context 'when the DM tablet brings the party to a Scene' do
    before { post_json('/api/dm/phase', { phase: 'social', scene_id: scene_id }, tab) }

    it 'makes it public, replaces everyone but the PCs, and makes its map active' do
      expect(last_response.status).to eq(200)
      expect(es.phase).to eq(:social)
      expect(es.current_scene_id).to eq(scene_id)
      expect(store.get_entry(scene_id)['shared']).to be(true)
      expect(roster_ids).not_to include('2003')
      expect(roster_ids & pc_ids).to match_array(pc_ids)
      spawned = (roster_ids - pc_ids).map { |id| Creatures::Dataset.get(id)[:spawned_from].to_s }
      expect(spawned).to eq(%w[100 100])
      expect(Atlas.state.active_map_id).to eq(map_id)
    end

    it 'shows the players its image, text and map, and the DM its DM text' do
      _, mine = get_json('/api/initiative', phone)
      expect(mine['scene']).to include('title' => 'The Tavern', 'body' => 'Smoke and song.',
                                       'image' => '/uploads/tavern.webp', 'dm_body' => nil)
      expect(mine['scene']['map']).to include('width' => 10)
      _, dm = get_json('/api/initiative', tab)
      expect(dm['scene']['dm_body']).to eq('The barkeep is a spy.')
      expect(dm['scene_id']).to eq(scene_id)
      expect(dm['scenes']).to eq([{ 'id' => scene_id, 'title' => 'The Tavern' }])
    end

    it 'keeps the Scene through another Phase, but shows it only in a Social Encounter' do
      post_json('/api/dm/phase', { phase: 'downtime' }, tab)
      expect(es.current_scene_id).to eq(scene_id)
      _, mine = get_json('/api/initiative', phone)
      expect(mine['scene']).to be_nil
      post_json('/api/dm/phase', { phase: 'social' }, tab) # an older app sends no scene_id
      _, mine = get_json('/api/initiative', phone)
      expect(mine['scene']['title']).to eq('The Tavern')
    end

    it 'shows no Scene after None, and leaves the roster' do
      before = roster_ids
      post_json('/api/dm/phase', { phase: 'social', scene_id: nil }, tab)
      expect(es.current_scene_id).to be_nil
      expect(roster_ids).to eq(before)
      _, mine = get_json('/api/initiative', phone)
      expect(mine['scene']).to be_nil
    end

    it 'leaves the Scene off the Scene tab' do
      _, scene = get_json('/api/scene', phone)
      expect(scene['entries'].map { |e| e['type'] }).not_to include('scene')
    end
  end

  it 'refuses an inactive Scene' do
    store.edit_entry(scene_id, 'active' => false)
    status, = post_json('/api/dm/phase', { phase: 'social', scene_id: scene_id }, tab)
    expect(status).to eq(404)
    expect(es.current_scene_id).to be_nil
  end

  it 'ends a fight under way' do
    es.start_combat
    post_json('/api/dm/phase', { phase: 'social', scene_id: scene_id }, tab)
    expect(es.combat_active?).to be(false)
  end

  it "shows no Recent Action from before the Scene, nor a Roll from another Scene" do
    log = RollLog::Store.new({}, data_path: File.join(tmp, 'roll_log.json'))
    allow(RollLog).to receive(:store).and_return(log)
    log.add('creature_id' => 3, 'creature_name' => 'Lysander', 'roll_name' => 'Arcana check', 'at' => Time.now.to_i - 5)
    post_json('/api/dm/phase', { phase: 'social', scene_id: scene_id }, tab)
    expect(get_json('/api/initiative', phone)[1]['latest']).to be_nil

    log.add('creature_id' => 3, 'creature_name' => 'Lysander', 'roll_name' => 'Arcana check', 'at' => Time.now.to_i + 5)
    expect(get_json('/api/initiative', phone)[1]['latest']).to be_nil
    log.add('scene_id' => scene_id, 'creature_id' => 3, 'creature_name' => 'Lysander', 'roll_name' => 'Lore check',
            'at' => Time.now.to_i + 5)
    expect(get_json('/api/initiative', phone)[1]['latest']['headline']).to include('Lore check')
  end

  it 'is picked from the web menu bar, and listed there only in a Social Encounter' do
    header 'Host', 'localhost'
    get '/notes', {}, host
    expect(last_response.body).not_to include('action="/encounter/set_scene"')
    post '/encounter/set_phase', { phase: 'social' }, host
    get '/notes', {}, host
    expect(last_response.body).to include('action="/encounter/set_scene"')
    post '/encounter/set_scene', { scene_id: scene_id }, host
    expect(es.current_scene_id).to eq(scene_id)
    post '/encounter/set_scene', { scene_id: 'none' }, host
    expect(es.current_scene_id).to be_nil
  end

  it 'is made and edited from the Notes page' do
    header 'Host', 'localhost'
    post '/chronicle/entries', { entry_type: 'scene', title: 'Docks', chapter: 1, active: 'true',
                                 scene_creature_id: ['101', ''], scene_creature_count: %w[3 1], map_id: map_id.to_s }, host
    docks = store.list_entries(entry_type: 'scene').find { |e| e['title'] == 'Docks' }
    expect(docks).to include('shared' => false, 'active' => true, 'map_id' => map_id,
                             'scene_creatures' => [{ 'creature_id' => 101, 'count' => 3 }])
    post "/chronicle/entries/#{docks['id']}", { scene_form: '1', scene_creature_id: ['100'], scene_creature_count: ['1'], map_id: '' }, host
    docks = store.get_entry(docks['id'])
    expect(docks['scene_creatures']).to eq([{ 'creature_id' => 100, 'count' => 1 }])
    expect(docks['map_id']).to be_nil
    get '/notes', {}, host
    expect(last_response.body).to include('Docks', 'Add Scene')
  end

  it 'offers the monsters grouped by their category' do
    header 'Host', 'localhost'
    get '/notes', {}, host
    expect(last_response.body).to include('<optgroup label="Slave Lords Caravan">', '<optgroup label="General">')
    expect(last_response.body).not_to include('<optgroup label="Monsters">')
  end

  it 'is not on the web Notes page for players' do
    store.edit_entry(scene_id, 'shared' => true)
    get '/notes', {}, phone
    expect(last_response.body).not_to include('The Tavern')
  end
end
