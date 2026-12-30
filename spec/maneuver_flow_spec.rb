require 'spec_helper'
require 'rack/test'
require 'tmpdir'
require_relative '../app'

# combat_maneuvers_design.md: a Maneuver asked for on the phone, the target's
# Athletics defense, and what a success does.
RSpec.describe 'A Combat Maneuver run on the server', type: :request do
  include Rack::Test::Methods
  def app = Sinatra::Application

  MAN_TAB = '2123456789abcdef'.freeze
  MAN_PHONE = 'fedcba9876543210'.freeze
  MAN_LIRA_PHONE = 'cccccccccccccccc'.freeze
  let(:tmp) { Dir.mktmpdir('maneuver-flow') }
  let(:tab) { { 'REMOTE_ADDR' => '192.168.1.60', 'HTTP_COOKIE' => "crimson_device_id=#{MAN_TAB}" } }
  let(:phone) { { 'REMOTE_ADDR' => '192.168.1.50', 'HTTP_COOKIE' => "crimson_device_id=#{MAN_PHONE}" } }
  let(:lira_phone) { { 'REMOTE_ADDR' => '192.168.1.51', 'HTTP_COOKIE' => "crimson_device_id=#{MAN_LIRA_PHONE}" } }
  let(:es) { Encounter.state }
  let(:inst) { Equipment.instance }
  let(:minimum) { Encounter::Config.main_action_minimum }
  let(:cleric_id) { Creatures.player_controlled.find { |c| Creatures.lookup(c[:id]).record[:classes].key?('cleric') }[:id] }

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
    es.start_combat
    es.set_phase('combat')
    DeviceRegistry.instance.touch(MAN_TAB)
    DeviceRegistry.instance.assign_dm(MAN_TAB)
    DeviceRegistry.instance.touch(MAN_PHONE)
    DeviceRegistry.instance.assign_character(MAN_PHONE, cleric_id)
    DeviceRegistry.instance.touch(MAN_LIRA_PHONE)
    DeviceRegistry.instance.assign_character(MAN_LIRA_PHONE, 3)
    @saved = [cleric_id, 3].to_h { |id| [id, Marshal.load(Marshal.dump(inst.get_inventory("creature:#{id}")))] }
    inst.send(:write_inventory, 'creature:3', [Equipment::Stack.new(item_type: 'Quarterstaff', equipped: true),
                                               Equipment::Stack.new(item_type: 'Hat', equipped: true)])
    inst.send(:write_inventory, "creature:#{cleric_id}", [Equipment::Stack.new(item_type: 'Mace', equipped: true)])
    map = Atlas.state.add_map(name: 'Yard', width: 20, height: 20)
    Atlas.state.set_active_map(map)
    { cleric => [5, 5], wolf => [6, 5], lira => [5, 6] }.each do |c, (x, y)|
      Atlas.state.place_token(map_id: map, creature_id: c[:creature_id], x: x, y: y)
    end
    [wolf, lira, cleric].each do |c|
      es.set_acting_combatant(c[:id])
      es.begin_turn_for(c[:id])
    end
  end

  after do
    @saved.each { |id, stacks| inst.send(:write_inventory, "creature:#{id}", stacks) }
    DeviceRegistry.reset!
    DiceColors.reset!
    FileUtils.remove_entry(tmp) if File.exist?(tmp)
  end

  def by(creature_id) = es.combatants.find { |c| c[:creature_id].to_s == creature_id.to_s }
  def wolf = by(2003)
  def cleric = by(cleric_id)
  def lira = by(3)
  def token(c) = Atlas.state.list_tokens(map_id: Atlas.state.active_map_id, creature_id: c[:creature_id]).first

  def get_json(path, env)
    get path, {}, env
    [last_response.status, JSON.parse(last_response.body)]
  end

  def post_json(path, body, env)
    post path, JSON.generate(body), env.merge('CONTENT_TYPE' => 'application/json')
    [last_response.status, JSON.parse(last_response.body)]
  end

  def option(kind) = get_json('/api/initiative', phone)[1]['options'].find { |o| o['key'] == "maneuver:#{kind}" }
  def prompt(env, f, step) = get_json('/api/initiative', env)[1]['prompts'].find { |p| p['flow_id'] == f.id && p['status'] == 'waiting' && p['step'] == step }

  def ask(kind, target, dice: minimum)
    status, body = post_json('/api/turn/requests', { key: "maneuver:#{kind}", dice: dice, target_id: target[:id] }, phone)
    expect(status).to eq(200), body.inspect
    ActionFlows.instance.active.last
  end

  def answer(env, f, step, &pick)
    pr = prompt(env, f, step)
    expect(pr).not_to be_nil, "no #{step} prompt; tasks: #{f.tasks.map { |t| [t["step"], t["status"], t["owner_id"]] }.inspect}"
    opt = pr['options'].reject { |o| o['disabled'] }.find(&pick)
    expect(post_json("/api/prompts/#{f.id}/#{pr['task_id']}", { value: opt['value'] }, env)[0]).to eq(200)
  end

  def roll(env, f, roll_id, die, faces: nil)
    t = f.roll_tasks.find { |x| x['roll']['roll_id'] == roll_id }
    expect(t).not_to be_nil, "no #{roll_id} roll; rolls: #{f.roll_tasks.map { |x| x['roll']['roll_id'] }.inspect}"
    post_json("/api/dm/flows/#{f.id}/rolls/#{t['id']}/release", {}, tab) if f.locked?(t)
    n = t['roll']['dice_count']
    dice = faces ? (faces + [1] * n).first(n) : [die] * n
    status, body = post_json("/api/prompts/#{f.id}/#{t['id']}", { roll: { dice: dice, rerolled: [nil] * dice.size, final: dice } }, env)
    expect(status).to eq(200), body.inspect
  end

  def finish(f)
    get_json('/api/initiative', tab)
    post_json("/api/dm/flows/#{f.id}/command", { action: 'commit' }, tab) unless f.status == 'done'
  end

  it 'offers the three Maneuvers as Main Actions at a creature' do
    %w[bull_rush steal disarm].each do |k|
      expect(option(k)).to include('kind' => 'maneuver', 'category' => 'main', 'target' => 'creature', 'disabled' => false)
    end
    expect(option('steal')['skill']['name']).to eq('Larceny')
  end

  it 'cannot be attempted on a target 10 ft away' do
    Atlas.state.move_token(token(wolf)[:id], 7, 5)
    status, body = post_json('/api/turn/requests', { key: 'maneuver:bull_rush', dice: minimum, target_id: wolf[:id] }, phone)
    expect(status).to eq(422)
    expect(body['error']).to match(/10 ft away/)
  end

  it 'pushes the target directly away on a Bull Rush, and spends the Combat Pools and a Main Action' do
    pool = es.combat_pool_remaining(cleric[:id])
    main = es.main_actions_remaining(cleric[:id])
    f = ask('bull_rush', wolf)
    expect(f).to be_server_run
    answer(phone, f, 'charge') { |o| o['value'].to_s == '20' }
    answer(tab, f, 'defense') { |o| o['value'].to_s.start_with?('athletics') }
    expect(f.roll_tasks.map { |t| t['roll']['roll_id'] }).to contain_exactly('maneuver', 'maneuver_defense')
    roll(phone, f, 'maneuver', 9)
    roll(tab, f, 'maneuver_defense', 1)
    finish(f)

    expect(f.status).to eq('done')
    expect(f.outcome).to match(/pushes Wolf \d+ ft/)
    expect(token(wolf)[:x]).to be > 6
    expect(token(wolf)[:y]).to eq(5)
    expect(es.combat_pool_remaining(cleric[:id])).to eq(pool - minimum)
    expect(es.main_actions_remaining(cleric[:id])).to eq(main - 1)
  end

  it 'fails when the target out-rolls it' do
    f = ask('bull_rush', wolf)
    answer(phone, f, 'charge') { |o| o['value'].to_s == '0' }
    answer(tab, f, 'defense') { |o| o['value'].to_s.start_with?('athletics') }
    roll(phone, f, 'maneuver', 1)
    roll(tab, f, 'maneuver_defense', 9)
    finish(f)
    expect(f.outcome).to eq("#{cleric_name}'s Bull Rush against Wolf fails.")
    expect(token(wolf)[:x]).to eq(6)
  end

  def cleric_name = f_name(cleric)
  def f_name(c) = app.new!.tracker_name(c)

  it 'knocks the held item to the ground on a Disarm' do
    f = ask('disarm', lira)
    answer(lira_phone, f, 'defense') { |o| o['value'] == 'none' }
    roll(phone, f, 'maneuver', 9)
    finish(f)
    expect(f.outcome).to include('knocks Quarterstaff out of')
    expect(inst.get_inventory('creature:3').map(&:item_type)).not_to include('Quarterstaff')
    pile = inst.get_inventory(app.new!.combat_pile_owner)
    expect(pile.map(&:item_type)).to include('Quarterstaff')
    expect(pile.find { |s| s.item_type == 'Quarterstaff' }.equipped).to be(false)
  end

  it 'makes the target drop the item on a Steal that is not a Critical' do
    f = ask('steal', lira)
    answer(lira_phone, f, 'defense') { |o| o['value'] == 'none' }
    roll(phone, f, 'maneuver', 10, faces: [10, 10, 5, 5])
    finish(f)
    expect(f.outcome).to eq('Lira Duskmoor drops Quarterstaff.')
    expect(inst.get_inventory(app.new!.combat_pile_owner).map(&:item_type)).to include('Quarterstaff')
  end

  it 'lets the attacker catch it on a Critical with a free hand' do
    f = ask('steal', lira)
    answer(lira_phone, f, 'defense') { |o| o['value'] == 'none' }
    roll(phone, f, 'maneuver', 10)
    get_json('/api/initiative', tab)
    answer(phone, f, 'catch') { |o| o['value'] == 'catch' }
    finish(f)
    expect(f.outcome).to include('steals Quarterstaff from')
    staff = inst.get_inventory("creature:#{cleric_id}").find { |s| s.item_type == 'Quarterstaff' }
    expect(staff&.equipped).to be(true)
  end

  it 'lets the item fall when the attacker lets it go, and asks nothing with both hands full' do
    f = ask('steal', lira)
    answer(lira_phone, f, 'defense') { |o| o['value'] == 'none' }
    roll(phone, f, 'maneuver', 10)
    get_json('/api/initiative', tab)
    answer(phone, f, 'catch') { |o| o['value'] == 'drop' }
    finish(f)
    expect(f.outcome).to eq('Lira Duskmoor drops Quarterstaff.')

    inst.send(:write_inventory, 'creature:3', [Equipment::Stack.new(item_type: 'Quarterstaff', equipped: true)])
    inst.send(:write_inventory, "creature:#{cleric_id}", [Equipment::Stack.new(item_type: 'Great sword', equipped: true)])
    es.begin_turn_for(cleric[:id])
    f = ask('steal', lira)
    answer(lira_phone, f, 'defense') { |o| o['value'] == 'none' }
    roll(phone, f, 'maneuver', 10)
    finish(f)
    expect(prompt(phone, f, 'catch')).to be_nil
    expect(f.outcome).to eq('Lira Duskmoor drops Quarterstaff.')
  end
end
