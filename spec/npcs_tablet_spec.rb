require 'spec_helper'
require 'rack/test'
require 'tmpdir'
require_relative '../app'

# docs/project/device_assignment.md → NPCs tablets.
RSpec.describe 'The NPCs tablet', type: :request do
  include Rack::Test::Methods
  def app = Sinatra::Application

  NPC_TAB = 'aaaabbbbccccdddd'.freeze
  DM_TAB  = '0123456789abcdef'.freeze
  let(:tmp) { Dir.mktmpdir('npcs-tablet') }
  let(:tab) { { 'REMOTE_ADDR' => '192.168.1.61', 'HTTP_COOKIE' => "crimson_device_id=#{NPC_TAB}" } }
  let(:dm_tab) { { 'REMOTE_ADDR' => '192.168.1.60', 'HTTP_COOKIE' => "crimson_device_id=#{DM_TAB}" } }
  let(:host) { { 'REMOTE_ADDR' => '127.0.0.1' } }
  let(:es) { Encounter.state }

  before do
    header 'Host', '192.168.1.10:4567'
    DeviceRegistry.instance_variable_set(:@instance, DeviceRegistry.new(File.join(tmp, 'devices.json')))
    DiceColors.instance_variable_set(:@instance, DiceColors.new(File.join(tmp, 'dice_colors.json')))
    PlayerRequests.instance = PlayerRequests.new
    CheckRequests.instance = CheckRequests.new
    ActionFlows.instance = ActionFlows.new
    Conditions.store = Conditions::Store.new({}, data_path: File.join(tmp, 'conditions.json'))
    Atlas.state = Atlas::State.new({}, data_path: File.join(tmp, 'atlas.json'))
    Encounter.state = Encounter::State.new({}, data_path: File.join(tmp, 'encounter.json'),
                                               creature_lookup: ->(id) { Creatures.lookup(id) })
    es.add_combatant('2003')
    es.reconcile_pcs(Creatures.player_controlled.map { |c| c[:id] })
    DeviceRegistry.instance.touch(NPC_TAB)
    DeviceRegistry.instance.assign_npcs(NPC_TAB)
  end

  after do
    DeviceRegistry.reset!
    DiceColors.reset!
    FileUtils.remove_entry(tmp) if File.exist?(tmp)
  end

  def wolf = es.combatants.find { |c| c[:creature_id].to_s == '2003' }
  def lira = es.combatants.find { |c| c[:creature_id].to_s == '3' }

  def fight!(acting = wolf)
    es.start_combat
    es.set_phase('combat')
    es.set_acting_combatant(acting[:id])
    es.begin_turn_for(acting[:id])
  end

  def get_json(path, env)
    get path, {}, env
    [last_response.status, JSON.parse(last_response.body)]
  end

  def post_json(path, body, env)
    post path, JSON.generate(body), env.merge('CONTENT_TYPE' => 'application/json')
    [last_response.status, JSON.parse(last_response.body)]
  end

  it 'is a choice in the Status page device table' do
    DeviceRegistry.instance.assign_character(NPC_TAB, nil)
    header 'Host', 'localhost'
    post '/devices/save', { assign: { NPC_TAB => 'npcs' } }, host
    expect(DeviceRegistry.instance.npcs?(NPC_TAB)).to be(true)
    get '/status', { view: 'devices' }, host
    expect(last_response.body).to include('<option value="npcs" selected>NPCs</option>')
    post '/devices/save', { assign: { NPC_TAB => '3' } }, host
    expect(DeviceRegistry.instance.npcs?(NPC_TAB)).to be(false)
  end

  it 'plays nobody out of combat: the waiting screen' do
    _, hello = get_json('/api/hello', tab)
    expect(hello['character']).to be_nil
    expect(get_json('/api/initiative', tab)[0]).to eq(409)
  end

  it "plays the acting NPC as a player plays their Character, its own row in full" do
    fight!
    _, hello = get_json('/api/hello', tab)
    expect(hello).to include('dm' => false, 'levels_owed' => 0)
    expect(hello['character']['id']).to eq(2003)
    expect(hello['shared'].map { |c| c['id'] }).to eq([2003])
    status, init = get_json('/api/initiative', tab)
    expect(status).to eq(200)
    expect(init).to include('my_turn' => true)
    expect(init).not_to have_key('dm')
    expect(init['me']['combatant_id']).to eq(wolf[:id])
    expect(init['options'].map { |o| o['kind'] }).to include('attack', 'end_turn')
    own = init['order'].find { |o| o['is_you'] }
    expect(own['combatant_id']).to eq(wolf[:id])
    expect(own['hp']).to include('current')
  end

  it "runs its actions on the server at once, as a player's, its own Roll waiting for the DM's Approve" do
    fight!
    _, init = get_json('/api/initiative', tab)
    opt = init['options'].find { |o| o['kind'] == 'attack' }
    expect(post_json('/api/turn/requests', { key: opt['key'], dice: opt['dice'].first['dice'], target_id: lira[:id] }, tab)[0])
      .to eq(200)
    f = ActionFlows.instance.active.first
    expect(f.stage).to eq('builder')
    expect(f.server_run?).to be(true)
    expect(f.instance_variable_get(:@hold_request_rolls)).to be(true)
  end

  it "has the NPCs' steps while it is on, and leaves them to the DM tablet too" do
    fight!
    DeviceRegistry.instance.touch(DM_TAB)
    DeviceRegistry.instance.assign_dm(DM_TAB)
    get '/api/hello', {}, tab
    helpers = Sinatra::Application.new!
    expect(helpers.send(:claimed_combatant?, wolf[:id])).to be(true)
    expect(helpers.send(:dm_combatant_ids)).to include(wolf[:id])
  end

  it 'gives no DM routes' do
    fight!
    expect(get_json('/api/dm/sheets', tab)[0]).to eq(403)
  end
end
