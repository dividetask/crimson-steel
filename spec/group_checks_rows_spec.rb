require 'spec_helper'
require 'rack/test'
require 'tmpdir'
require_relative '../app'

# android_app.md → Group checks (author, 2026-12-21)
RSpec.describe 'Group checks with two rows', type: :request do
  include Rack::Test::Methods
  def app = Sinatra::Application

  let(:tmp) { Dir.mktmpdir('gc') }
  let(:tab) { { 'REMOTE_ADDR' => '192.168.1.60', 'HTTP_COOKIE' => 'crimson_device_id=0123456789abcdef', 'CONTENT_TYPE' => 'application/json' } }
  let(:phone) { { 'REMOTE_ADDR' => '192.168.1.50', 'HTTP_COOKIE' => 'crimson_device_id=fedcba9876543210' } }
  let(:es) { Encounter.state }
  let(:pc_ids) { Creatures.player_controlled.map { |c| c[:id].to_s } }

  around do |ex|
    Creatures::Dataset.data_dir = tmp
    Creatures::Dataset.load!
    ex.run
  ensure
    Creatures::Dataset.reset!
  end

  before do
    header 'Host', '192.168.1.10:4567'
    DeviceRegistry.instance_variable_set(:@instance, DeviceRegistry.new(File.join(tmp, 'devices.json')))
    DiceColors.instance_variable_set(:@instance, DiceColors.new(File.join(tmp, 'dice_colors.json')))
    GROUP_CHECKS.clear
    Encounter.state = Encounter::State.new({}, data_path: File.join(tmp, 'encounter.json'),
                                               creature_lookup: ->(id) { Creatures.lookup(id) })
    es.reconcile_pcs(pc_ids)
    es.add_combatant('2001')
    es.add_combatant('2002')
    DeviceRegistry.instance.touch('0123456789abcdef')
    DeviceRegistry.instance.assign_dm('0123456789abcdef')
    DeviceRegistry.instance.touch('fedcba9876543210')
    DeviceRegistry.instance.assign_character('fedcba9876543210', 3)
  end

  after do
    GROUP_CHECKS.clear
    DeviceRegistry.reset!
    DiceColors.reset!
    FileUtils.remove_entry(tmp) if File.exist?(tmp)
  end

  def cid(creature) = es.combatants.find { |c| c[:creature_id] == creature.to_s }[:id]
  def check!(body)
    post '/api/dm/group_check', body.to_json, tab
    expect(last_response.status).to eq(200), last_response.body
    JSON.parse(last_response.body)['check']
  end
  def mine
    get '/api/initiative', {}, phone
    JSON.parse(last_response.body)['group_checks'].first
  end
  def stealth_perception = GROUP_CHECK_PAIRS.index { |p| p[0] == 'Stealth / Perception' }

  it 'offers every creature for both rows, the Player Characters first, and Stealth pairs' do
    get '/api/initiative', {}, tab
    panel = JSON.parse(last_response.body).dig('dm', 'group_panel')
    pcs = panel['creatures'].take_while { |c| c['pc'] }
    expect(pcs.size).to eq(pc_ids.size)
    expect(panel['creatures'].drop(pcs.size)).to all(include('pc' => false))
    expect(panel['pairs'].map { |p| p['name'] }).to include('Stealth / Perception', 'Perception / Stealth')
  end

  it 'reads All, All PCs and All NPCs' do
    expect(check!(first_mode: 'npcs', skill: 'perception')['rolls'].map { |r| r['side'] }).to eq(%w[npcs npcs])
    expect(check!(first_mode: 'pcs', skill: 'perception')['rolls'].size).to eq(pc_ids.size)
    expect(check!(first_mode: 'all', skill: 'perception')['rolls'].size).to eq(pc_ids.size + 2)
  end

  # author, 2026-12-26: Stumpy's Deception read as a success before the Nametaker had rolled.
  it 'gives an opposed roll no outcome of its own, and says who is still to roll' do
    other = (pc_ids - ['3']).first
    check!(public: true, first_mode: 'pick', first: [cid(3), cid(other)], second: [cid(2001)], pair: stealth_perception)
    post "/api/group_checks/#{mine['id']}/roll", '{}', phone
    expect(last_response.status).to eq(200)
    expect(mine).to include('outcome' => nil, 'against' => [])
    expect(mine['waiting_for']).to eq([Creatures.lookup(other).name])
  end

  it 'tells a player outside a public check who is rolling, until they have, and lets them dismiss it' do
    other = (pc_ids - ['3']).first
    gc = check!(public: true, first_mode: 'pick', first: [cid(other)], skill: 'perception')
    expect(mine).to include('watching' => true, 'title' => 'Perception check', 'waiting_for' => [Creatures.lookup(other).name])
    post "/api/group_checks/#{gc['id']}/dismiss", '{}', phone
    expect(last_response.status).to eq(200)
    expect(mine).to be_nil
  end

  it 'offers no group checks in the combat phase, even before Start Combat' do
    es.set_phase(:combat)
    get '/api/initiative', {}, tab
    expect(JSON.parse(last_response.body).dig('dm', 'group_panel')).to be_nil
    post '/api/dm/group_check', { first_mode: 'pcs', skill: 'perception' }.to_json, tab
    expect(last_response.status).to eq(409)
  end

  it 'gives the first row the Circumstance and the second its inverse' do
    natural = check!(first_mode: 'pick', first: [cid(3)], second: [cid(2001)], pair: stealth_perception)
    shifted = check!(first_mode: 'pick', first: [cid(3)], second: [cid(2001)], pair: stealth_perception, circumstance: 2)
    a, b = natural['rolls'], shifted['rolls']
    expect(b[0]['bonus'] - a[0]['bonus']).to eq(2)
    expect(b[1]['bonus'] - a[1]['bonus']).to eq(-2)
    expect(b.map { |r| r['row'] }).to eq(%w[first second])
    expect(b.map { |r| r['skill'] }).to eq(%w[Stealth Perception])
  end

  it 'rolls the NPCs only once every player has rolled' do
    gc = check!(public: true, first_mode: 'pick', first: [cid(3), cid(1)], second: [cid(2001)], pair: stealth_perception)
    npc = ->(g) { g['rolls'].find { |r| r['side'] == 'npcs' } }
    expect(npc.call(gc)['dice']).to be_nil
    expect(gc['waiting']).to eq(2)
    post "/api/group_checks/#{mine['id']}/roll", {}, phone
    expect(npc.call(GROUP_CHECKS.map { |g| group_view(g) }.last)).to include('dice' => nil)
    post "/api/dm/group_checks/#{gc['id']}/roll_players", '', tab
    done = JSON.parse(last_response.body)['check']
    expect(done['waiting']).to eq(0)
    expect(done['rolls']).to all(include('dice' => be_an(Array)))
    expect(mine['against'].size).to eq(1)
    expect(mine['title']).to eq("Stealth check against #{Creatures.lookup(2001).name}")
  end

  it 'lets a player dismiss a check only once they have rolled it' do
    gc = check!(public: true, first_mode: 'pick', first: [cid(3)], second: [cid(2001)], pair: stealth_perception)
    post "/api/group_checks/#{gc['id']}/dismiss", {}, phone
    expect(last_response.status).to eq(422)
    expect(mine['id']).to eq(gc['id'])
    post "/api/group_checks/#{gc['id']}/roll", {}, phone
    post "/api/group_checks/#{gc['id']}/dismiss", {}, phone
    expect(last_response.status).to eq(200)
    expect(mine).to be_nil
  end

  it 'rolls NPCs at once when no Player Character is in it' do
    gc = check!(public: true, first_mode: 'npcs', skill: 'perception')
    expect(gc['rolls']).to all(include('dice' => be_an(Array)))
  end

  it 'lets a player be on the second row, against another player' do
    gc = check!(public: true, first_mode: 'pick', first: [cid(1)], second: [cid(3)], pair: 0)
    expect(gc['rolls'].map { |r| [r['row'], r['side']] }).to eq([%w[first players], %w[second players]])
    expect(mine['title']).to start_with('Sense Motive check against')
    post "/api/group_checks/#{mine['id']}/roll", {}, phone
    post "/api/dm/group_checks/#{gc['id']}/roll_players", '', tab
    expect(mine['against'].first).to match(/\A(Succeeded|Failed) against /)
  end

  def group_view(g) = JSON.parse(JSON.generate(Sinatra::Application.new!.send(:group_check_dm_view, g)))
end
