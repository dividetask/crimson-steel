require 'spec_helper'
require 'rack/test'
require 'json'
require 'tmpdir'
require_relative '../../app'

# encounter_design.md → Area Saves.
RSpec.describe 'Saves a Spell area asks after the cast', type: :request do
  include Rack::Test::Methods
  def app = Sinatra::Application

  AREA_TAB = '0123456789abcdef'.freeze
  AREA_PHONE = 'fedcba9876543210'.freeze
  let(:tmp) { Dir.mktmpdir('area-saves') }
  let(:tab) { { 'REMOTE_ADDR' => '192.168.1.60', 'HTTP_COOKIE' => "crimson_device_id=#{AREA_TAB}" } }
  let(:phone) { { 'REMOTE_ADDR' => '192.168.1.50', 'HTTP_COOKIE' => "crimson_device_id=#{AREA_PHONE}" } }
  let(:host) { { 'REMOTE_ADDR' => '127.0.0.1', 'HTTP_HOST' => 'localhost' } }
  let(:es) { Encounter.state }

  before do
    header 'Host', '192.168.1.10:4567'
    DeviceRegistry.instance_variable_set(:@instance, DeviceRegistry.new(File.join(tmp, 'devices.json')))
    DiceColors.instance_variable_set(:@instance, DiceColors.new(File.join(tmp, 'dice_colors.json')))
    RollLog.instance_variable_set(:@store, RollLog::Store.new({}, data_path: File.join(tmp, 'rolls.json')))
    PlayerRequests.instance = PlayerRequests.new
    CheckRequests.instance = CheckRequests.new
    ActionFlows.instance = ActionFlows.new
    TurnSaveFeed.instance = TurnSaveFeed.new
    Conditions.store = Conditions::Store.new({}, data_path: File.join(tmp, 'conditions.json'))
    Atlas.state = Atlas::State.new({}, data_path: File.join(tmp, 'atlas.json'))
    Encounter.state = Encounter::State.new({}, data_path: File.join(tmp, 'encounter.json'),
                                               creature_lookup: ->(id) { Creatures.lookup(id) })
    @map = Atlas.state.add_map(name: 'Field', width: 40, height: 40)
    Atlas.state.set_active_map(@map)
    es.add_combatant('2003')
    es.reconcile_pcs(Creatures.player_controlled.map { |c| c[:id] })
    es.start_combat
    es.set_phase('combat')
    DeviceRegistry.instance.touch(AREA_TAB)
    DeviceRegistry.instance.assign_dm(AREA_TAB)
    DeviceRegistry.instance.touch(AREA_PHONE)
    DeviceRegistry.instance.assign_character(AREA_PHONE, 3)
    @tokens = [wolf, lira].to_h { |c| [c[:id], Atlas.state.place_token(map_id: @map, creature_id: c[:creature_id], x: 30, y: 30)] }
  end

  after do
    DeviceRegistry.reset!
    DiceColors.reset!
    RollLog.reset!
    FileUtils.remove_entry(tmp) if File.exist?(tmp)
  end

  def wolf = es.combatants.find { |c| c[:creature_id].to_s == '2003' }
  def lira = es.combatants.find { |c| c[:creature_id].to_s == '3' }
  def on(c) = es.condition_names(c[:id])

  def cast(name, targets: [])
    post '/encounter/resolve_cast', JSON.generate(
      commit: true, spell_name: name, spell: { name: name }, caster: { id: lira[:id], dice: 2, speed: 0, successes: 2 },
      placement: { x: 10, y: 10 }, targets: targets
    ), host.merge('CONTENT_TYPE' => 'application/json')
    expect(last_response.status).to eq(200), last_response.body
    JSON.parse(last_response.body)
  end

  def move(c, x, y)
    post '/atlas/move_token', { token_id: @tokens[c[:id]], x: x, y: y }, host
    expect(last_response.status).to eq(200)
  end

  def json(verb, path, body, env)
    verb == :get ? get(path, {}, env) : post(path, JSON.generate(body || {}), env.merge('CONTENT_TYPE' => 'application/json'))
    [last_response.status, JSON.parse(last_response.body)]
  end

  def asked = es.area_saves_due.map { |s| [s[:combatant_id], s[:trigger]] }
  def notice = json(:get, '/api/initiative', nil, tab).last['dm']['requests'].find { |r| r['id'].to_s.start_with?('area-') }

  def approve(**body)
    status, = json(:post, "/api/dm/checks/#{notice['id']}/approve", body, tab)
    expect(status).to eq(200)
  end

  # Turns pass until this one's next has ended.
  def end_turn_of(c)
    40.times do
      acting = es.acting_combatant_id
      post '/encounter/end_turn', {}, host
      return if acting == c[:id]
    end
    raise 'its turn never came'
  end

  it 'asks a creature that enters, once, and not one that moves about inside or leaves' do
    cast('Lesser Web')
    move(wolf, 20, 20)
    expect(asked).to be_empty
    move(wolf, 10, 10)
    expect(asked).to eq([[wolf[:id], 'on_enter']])
    json(:post, "/api/dm/checks/#{notice['id']}/deny", nil, tab)
    move(wolf, 9, 9)
    move(wolf, 30, 30)
    expect(asked).to be_empty
  end

  it "rolls a creature nobody plays on the DM's Approve, and lays what the Save says, off the players' tablets" do
    cast('Web')
    move(wolf, 10, 10)
    expect(notice).to include('kind' => 'check', 'text' => a_string_matching(/\ADexterity save, entered Web \(\d+ dice @ TN \d\)\z/))
    approve(fudge: 'failure')
    expect(on(wolf)).to include('held')
    expect(asked).to be_empty
    expect(RollLog.store.recent.first).to include('dm_only' => true, 'roll_name' => 'Dexterity save, entered Web: Held')
    expect(json(:get, '/api/history', nil, phone).last['actions'].to_s).not_to include('entered Web')
    get '/dm/notices', {}, host
    expect(last_response.body).to include('Dexterity save, entered Web: failed, Held', 'Dismiss')
  end

  it 'lays nothing on a made Save' do
    cast('Web')
    move(wolf, 10, 10)
    approve(fudge: 'success')
    expect(on(wolf)).not_to include('held')
  end

  it 'has a player roll on their tablet, once the DM approves' do
    cast('Web')
    move(lira, 10, 10)
    prompt = -> { json(:get, '/api/prompts', nil, phone).last['prompts'].find { |p| p['step'] == 'roll:area_save' } }
    p = prompt.call
    expect(p['roll']['locked']).to be(true)
    path = "/api/prompts/#{p['flow_id']}/#{p['task_id']}"
    ones = { roll: { dice: [1] * p['roll']['dice_count'] } }
    expect(json(:post, path, ones, phone).first).to eq(422)
    approve
    expect(prompt.call['roll']).not_to have_key('locked')
    expect(json(:post, path, ones, phone).first).to eq(200)
    expect(on(lira)).to include('held')
    expect(prompt.call).to be_nil
    expect(RollLog.store.recent.first['dm_only']).to be(false)
  end

  it 'asks again at the end of a turn there, unless nothing it could do is new' do
    cast('Lesser Web')
    Atlas.state.move_token(@tokens[wolf[:id]], 10, 10)
    end_turn_of(wolf)
    expect(asked).to eq([[wolf[:id], 'on_end_of_turn']])
    approve(fudge: 'failure')
    expect(on(wolf)).to include('hampered')
    end_turn_of(wolf)
    expect(asked).to eq([[wolf[:id], 'on_end_of_turn']])
    approve(fudge: 'fumble')
    expect(on(wolf)).to include('held')
    end_turn_of(wolf)
    expect(asked).to be_empty
  end

  it 'does not ask one the cast itself already holds' do
    Atlas.state.move_token(@tokens[wolf[:id]], 10, 10)
    cast('Web', targets: [{ id: wolf[:id], save: { successes: 0 } }])
    expect(on(wolf)).to include('held')
    end_turn_of(wolf)
    expect(asked).to be_empty
  end

  it 'asks nothing at the end of a turn in an Area that only asks on entering' do
    cast('Create Pit')
    Atlas.state.move_token(@tokens[wolf[:id]], 10, 10)
    end_turn_of(wolf)
    expect(asked).to be_empty
  end

  it 'forgets a Save whose Spell has ended, and keeps one across a restart' do
    zone = cast('Web')['zone']
    move(wolf, 10, 10)
    saved = Encounter::State.new(JSON.parse(JSON.generate(es.to_h)), data_path: File.join(tmp, 'e2.json'),
                                                                     creature_lookup: ->(id) { Creatures.lookup(id) })
    expect(saved.area_saves_due.size).to eq(1)
    Conditions.store.remove_zone_effect(source_id: zone['source_id'])
    expect(asked).to be_empty
  end

  describe 'Quicksand' do
    it 'asks the Strength Save of a creature that failed to jump clear, and lays nothing before it' do
      Atlas.state.move_token(@tokens[wolf[:id]], 10, 10)
      cast('Quicksand', targets: [{ id: wolf[:id], save: { successes: 0 } }])
      expect(on(wolf)).not_to include('held')
      expect(asked).to eq([[wolf[:id], 'on_enter']])
      expect(notice['text']).to start_with('Strength save, entered Quicksand')
    end

    it 'asks nothing of one that jumped clear' do
      cast('Quicksand', targets: [{ id: wolf[:id], save: { successes: 6 } }])
      expect(asked).to be_empty
    end

    it 'drags a creature one step deeper with each failure: held, pinned, buried' do
      cast('Quicksand')
      move(wolf, 10, 10)
      approve(fudge: 'failure')
      expect(on(wolf)).to include('held')
      end_turn_of(wolf)
      approve(fudge: 'failure')
      expect(on(wolf)).to include('pinned')
      end_turn_of(wolf)
      expect(notice).to include('fudge' => false, 'text' => 'Strength save, ended its turn in Quicksand (cannot react: it fails)')
      approve
      expect(es.area_saves_landed.last[:result]).to end_with('failed, Buried')
    end
  end
end
