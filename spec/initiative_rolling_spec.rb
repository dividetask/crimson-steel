require 'spec_helper'
require 'rack/test'
require 'tmpdir'
require_relative '../app'

# encounter_design.md → Rolling Initiative / Fudged Initiative;
# docs/project/android_app.md → Phase, Roll Initiative; device_assignment.md → Shared tablets.
RSpec.describe 'Rolling Initiative at Start Combat', type: :request do
  include Rack::Test::Methods
  def app = Sinatra::Application

  TABLET = 'fedcba9876543210'.freeze
  DMTAB  = '0123456789abcdef'.freeze
  SHARED = 'aaaabbbbccccdddd'.freeze
  let(:tmp) { Dir.mktmpdir('init-roll') }
  let(:phone)  { { 'REMOTE_ADDR' => '192.168.1.50', 'HTTP_COOKIE' => "crimson_device_id=#{TABLET}" } }
  let(:dmtab)  { { 'REMOTE_ADDR' => '192.168.1.60', 'HTTP_COOKIE' => "crimson_device_id=#{DMTAB}" } }
  let(:shared) { { 'REMOTE_ADDR' => '192.168.1.70', 'HTTP_COOKIE' => "crimson_device_id=#{SHARED}" } }
  let(:host)   { { 'REMOTE_ADDR' => '127.0.0.1' } }
  let(:es) { Encounter.state }
  let(:pcs) { Creatures.player_controlled }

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
    DeviceRegistry.instance.touch(DMTAB)
    DeviceRegistry.instance.assign_dm(DMTAB)
    DeviceRegistry.instance.touch(TABLET)
    DeviceRegistry.instance.assign_character(TABLET, pcs.first[:id])
  end

  after do
    DeviceRegistry.reset!
    DiceColors.reset!
    FileUtils.remove_entry(tmp) if File.exist?(tmp)
  end

  def post_json(path, body, env)
    post path, JSON.generate(body), env.merge('CONTENT_TYPE' => 'application/json')
    [last_response.status, JSON.parse(last_response.body)]
  end

  def get_json(path, env)
    get path, {}, env
    [last_response.status, JSON.parse(last_response.body)]
  end

  def mine = es.combatants.find { |c| c[:creature_id].to_s == pcs.first[:id].to_s }
  def wolf = es.combatants.find { |c| c[:creature_id].to_s == '2003' }

  it 'holds every roll back until the players with a tablet have rolled, then shows the rest until the DM starts combat' do
    _, j = post_json('/api/dm/phase', { phase: 'combat' }, dmtab)
    expect(j['phase']).to eq('combat')
    expect(es.combat_active?).to be(true)
    expect(es.combatants.map { |c| c[:initiative_string] }).to all(eq(''))
    expect(es.acting_combatant_id).to be_nil

    _, init = get_json('/api/initiative', phone)
    expect(init['tab_title']).to eq('Initiative')
    expect(init['initiative_roll']['names']).to eq([mine[:name].to_s.empty? ? pcs.first[:name] : mine[:name]])
    _, dm = get_json('/api/initiative', dmtab)
    expect(dm['initiative_pending']).to be(true)
    expect(dm['initiative_waiting']).to eq(init['initiative_roll']['names'])
    expect(init['initiative_waiting']).to eq(init['initiative_roll']['names'])
    expect(init['initiative_rolled']).to eq([])

    held = mine[:initiative_preroll]
    _, r = post_json('/api/initiative/roll', {}, phone)
    expect(r['rolls'].first['dice']).to eq(Encounter::Initiative.decode(held))
    expect(mine[:initiative_string]).to eq(held)
    # Only tablet players roll by hand: the wolf and the other PCs are shown now.
    expect(wolf[:initiative_string]).not_to be_empty
    expect(es.initiative_pending?).to be(false)
    expect(es.acting_combatant_id).to be_nil
    _, dm = get_json('/api/initiative', dmtab)
    expect(dm['initiative_waiting']).to eq([])
    expect(dm['initiative_ready']).to be(true)
    expect(dm['initiative_board'].map { |b| b['name'] }).to include(wolf[:name].to_s.empty? ? 'Wolf' : wolf[:name])
    post_json('/api/dm/start_first_turn', {}, dmtab)
    expect(es.acting_combatant_id).to eq(es.acting_combatants.first[:id])
    expect(get_json('/api/initiative', dmtab)[1]['initiative_board']).to eq([])
  end

  it 'shows HP as a bar only to players, with the numbers on the DM tablet' do
    post_json('/api/dm/phase', { phase: 'combat' }, dmtab)
    post_json('/api/initiative/roll', {}, phone)
    _, init = get_json('/api/initiative', phone)
    bar = init['initiative_board'].first['hp_bar']
    expect(bar.keys).to match_array(%w[current minor moderate major])
    expect(get_json('/api/initiative', dmtab)[1]['initiative_board'].first['hp_bar']).to include('hp', 'max')
    post_json('/api/dm/start_first_turn', {}, dmtab)
    _, init = get_json('/api/initiative', phone)
    expect(init['order'].map { |o| o['hp_bar']&.keys }.compact).to all(match_array(%w[current minor moderate major]))
  end

  it 'shows every tablet the rolls so far, first to last, then who still rolls with a blank die per die' do
    other = 'eeeeffff00001111'
    oenv = { 'REMOTE_ADDR' => '192.168.1.80', 'HTTP_COOKIE' => "crimson_device_id=#{other}" }
    DeviceRegistry.instance.touch(other)
    DeviceRegistry.instance.assign_character(other, pcs[1][:id])
    post_json('/api/dm/phase', { phase: 'combat' }, dmtab)
    them = -> { es.combatants.find { |c| c[:creature_id].to_s == pcs[1][:id].to_s } }
    _, dm = get_json('/api/initiative', dmtab)
    expect(dm['initiative_board'].map { |b| b['rolled'] }).to eq([false, false])
    expect(dm['initiative_board'].map { |b| b['dice_count'] })
      .to match_array([mine, them.call].map { |c| c[:initiative_preroll].length })
    post_json('/api/initiative/roll', {}, oenv)
    _, init = get_json('/api/initiative', phone)
    board = init['initiative_board']
    expect(board.first).to include('rolled' => true, 'string' => them.call[:initiative_string])
    expect(board.first['dice']).to eq(Encounter::Initiative.decode(them.call[:initiative_string]))
    expect(board.last).to include('rolled' => false, 'dice' => [])
    post_json('/api/initiative/roll', {}, phone)
    board = get_json('/api/initiative', dmtab)[1]['initiative_board']
    expect(board.map { |b| b['rolled'] }).to all(be(true))
    expect(board.length).to eq(es.combatants.length)
  end

  it 'starts combat on the Map the DM picked, or with none' do
    a = Atlas.state.add_map(name: 'Cave')
    b = Atlas.state.add_map(name: 'Road')
    Atlas.state.set_active_map(a)
    _, dm = get_json('/api/initiative', dmtab)
    expect(dm['maps'].map { |m| m['name'] }).to eq(%w[Cave Road])
    expect(dm['active_map_id']).to eq(a)
    expect(post_json('/api/dm/phase', { phase: 'combat', map_id: b }, dmtab)[0]).to eq(200)
    expect(Atlas.state.active_map_id).to eq(b)
    post_json('/api/dm/phase', { phase: 'downtime' }, dmtab)
    post_json('/api/dm/phase', { phase: 'combat', map_id: nil }, dmtab)
    expect(Atlas.state.active_map_id).to be_nil
    post_json('/api/dm/phase', { phase: 'downtime' }, dmtab)
    expect(post_json('/api/dm/phase', { phase: 'combat', map_id: 999 }, dmtab)[0]).to eq(422)
  end

  it 'lets the DM roll everything still held back' do
    post_json('/api/dm/phase', { phase: 'combat' }, dmtab)
    expect(es.initiative_pending?).to be(true)
    post_json('/api/dm/roll_all_initiative', {}, dmtab)
    expect(es.initiative_pending?).to be(false)
    expect(es.acting_combatant_id).to be_nil
    post_json('/api/dm/start_first_turn', {}, dmtab)
    expect(es.acting_combatant_id).not_to be_nil
  end

  it 'fudges a creature to the place the DM picked' do
    3.times do
      post_json('/api/dm/phase', { phase: 'downtime' }, dmtab)
      post_json('/api/dm/phase', { phase: 'combat', places: { wolf[:id].to_s => 1 } }, dmtab)
      post_json('/api/dm/roll_all_initiative', {}, dmtab)
      expect(es.acting_combatants.first[:id]).to eq(wolf[:id])
    end
  end

  it 'starts combat from the website with the fudge form' do
    header 'Host', 'localhost'
    post '/encounter/start_combat', { "place_#{wolf[:id]}" => "99" }, host
    post '/encounter/roll_all_initiative', {}, host
    expect(es.acting_combatants.last[:id]).to eq(wolf[:id])
  end

  it 'ends the fight when the DM tablet picks another Phase, and names the tab after it' do
    post_json('/api/dm/phase', { phase: 'combat' }, dmtab)
    post_json('/api/dm/phase', { phase: 'social' }, dmtab)
    expect(es.combat_active?).to be(false)
    _, h = get_json('/api/hello', phone)
    expect(h['tab_title']).to eq('Encounter')
    post_json('/api/dm/phase', { phase: 'looting' }, dmtab)
    expect(get_json('/api/hello', phone)[1]['tab_title']).to eq('Loot')
    post_json('/api/dm/phase', { phase: 'traveling' }, dmtab)
    expect(get_json('/api/hello', phone)[1]['tab_title']).to eq('Traveling')
  end

  it 'keeps a creature that joins mid-fight out of the order until the Round ends' do
    post_json('/api/dm/phase', { phase: 'combat' }, dmtab)
    post_json('/api/dm/roll_all_initiative', {}, dmtab)
    late = es.add_combatant('2003')
    expect(es.acting_combatants.map { |c| c[:id] }).not_to include(late[:id])
    guard = 0
    guard += 1 until es.advance_turn.nil? || es.time_tick == 1 && es.elapsed_time_ticks.positive? || guard > 50
    expect(es.combatant(late[:id])[:initiative_string]).not_to be_empty
    expect(es.acting_combatants.map { |c| c[:id] }).to include(late[:id])
  end

  describe 'a Shared tablet' do
    before do
      DeviceRegistry.instance.touch(SHARED)
      DeviceRegistry.instance.assign_shared(SHARED)
    end

    it 'plays every Player Character no device is assigned, following the turn, and rolls them all at once' do
      _, h = get_json('/api/hello', shared)
      others = pcs.drop(1).map { |c| c[:id].to_i }
      expect(h['shared'].map { |c| c['id'] }).to eq(others)

      post_json('/api/dm/phase', { phase: 'combat' }, dmtab)
      _, init = get_json('/api/initiative', shared)
      expect(init['initiative_roll']['names'].size).to eq(others.size)
      _, r = post_json('/api/initiative/roll', {}, shared)
      expect(r['rolls'].size).to eq(others.size)
      # Rolled, the shared tablet shows its dice under "Waiting for: <the phone's Character>".
      _, init = get_json('/api/initiative', shared)
      expect(init['initiative_roll']).to be_nil
      expect(init['initiative_waiting']).to eq([pcs.first[:name]])
      expect(init['initiative_rolled'].map { |x| [x['name'], x['dice']] }).to eq(r['rolls'].map { |x| [x['name'], x['dice']] })
      expect(init['initiative_rolled'].map { |x| Encounter::Initiative.decode(x['string']) }).to eq(r['rolls'].map { |x| x['dice'] })
      post_json('/api/initiative/roll', {}, phone)
      expect(es.initiative_pending?).to be(false)

      them = es.combatants.find { |c| c[:creature_id].to_i == others.last }
      es.set_acting_combatant(them[:id])
      expect(get_json('/api/hello', shared)[1]['character']['id']).to eq(others.last)
      picked = shared.merge('HTTP_X_CRIMSON_AS' => others.first.to_s)
      expect(get_json('/api/hello', picked)[1]['character']['id']).to eq(others.first)
    end
  end

  def tracker_name_of(c) = c[:name].to_s.empty? ? Creatures.lookup(c[:creature_id]).name : c[:name]

  # android_app.md → Character bar: the DM tablet views as any Player Character.
  it 'lets the DM tablet view as a Player Character, as that Character\'s own tablet' do
    _, h = get_json('/api/hello', dmtab)
    expect(h['dm']).to be(true)
    expect(h['dm_tablet']).to be(true)
    expect(h['characters'].reject { |c| c['npc'] }.map { |c| c['id'] }).to eq(pcs.map { |c| c[:id].to_i })
    as = dmtab.merge('HTTP_X_CRIMSON_AS' => pcs.first[:id].to_s)
    _, v = get_json('/api/hello', as)
    expect(v['dm']).to be(false)
    expect(v['dm_tablet']).to be(true)
    expect(v['character']['id']).to eq(pcs.first[:id].to_i)
    expect(v['levels_owed']).to eq(0)
    _, init = get_json('/api/initiative', as)
    expect(init['dm']).to be_nil
    expect(init['character_name']).to eq(pcs.first[:name])
    # Anyone else's X-Crimson-As changes nothing.
    expect(get_json('/api/hello', phone.merge('HTTP_X_CRIMSON_AS' => pcs.last[:id].to_s))[1]['character']['id'])
      .to eq(pcs.first[:id].to_i)
  end

  # frame.md → Character bar: the NPCs in the encounter have tabs too (author, 2026-12-26).
  it 'lets the DM tablet view as an NPC in the encounter, and no other' do
    npc = es.combatants.find { |c| c[:creature_id].to_s == '2003' }
    _, h = get_json('/api/hello', dmtab)
    expect(h['characters'].find { |c| c['npc'] && c['id'] == 2003 }).to include('name' => tracker_name_of(npc))
    as = dmtab.merge('HTTP_X_CRIMSON_AS' => '2003')
    _, v = get_json('/api/hello', as)
    expect(v['dm']).to be(false)
    expect(v['character']['id']).to eq(2003)
    _, init = get_json('/api/initiative', as)
    expect(init['dm']).to be_nil
    expect(init['options']).not_to be_empty
    # A creature not in the encounter cannot be picked.
    expect(get_json('/api/hello', dmtab.merge('HTTP_X_CRIMSON_AS' => '999999'))[1]['dm']).to be(true)
  end

  # android_app.md → Combat → turn order; Social Encounter → Downtime bar.
  it 'gives every tablet each creature\'s conditions without Potency, and the clock' do
    post_json('/api/dm/phase', { phase: 'combat' }, dmtab)
    enemy = es.combatants.find { |c| c[:creature_id].to_s == '2003' }
    Conditions.store.instance_for(enemy[:creature_id]).state.afflictions['bleed'] = { potency: 3 }
    _, init = get_json('/api/initiative', phone)
    row = init['order'].find { |r| r['combatant_id'] == enemy[:id] }
    expect(row['conditions']).to be_nil
    expect(row['states']).to include('Bleed')
    expect(row['states'].join).not_to include('3')
    expect(init['clock']).to include('date', 'minute', 'title')
  end

  it 'gives the DM tablet every note with its DM text' do
    _, j = get_json('/api/notes', dmtab)
    expect(j['notes']).to be_an(Array)
    expect(j['notes'].first.keys).to include('dm_body') unless j['notes'].empty?
  end
end
