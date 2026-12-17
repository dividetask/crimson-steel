require 'spec_helper'
require 'rack/test'
require 'tmpdir'
require_relative '../app'

# docs/project/action_flow.md → On the server: an action the DM tablet approved
# runs with no Encounter page open.
RSpec.describe 'Actions run on the server', type: :request do
  include Rack::Test::Methods
  def app = Sinatra::Application

  SF_TAB = '0123456789abcdef'.freeze
  SF_PHONE = 'fedcba9876543210'.freeze
  let(:tmp) { Dir.mktmpdir('server-flows') }
  let(:tab) { { 'REMOTE_ADDR' => '192.168.1.60', 'HTTP_COOKIE' => "crimson_device_id=#{SF_TAB}" } }
  let(:phone) { { 'REMOTE_ADDR' => '192.168.1.50', 'HTTP_COOKIE' => "crimson_device_id=#{SF_PHONE}" } }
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
    es.start_combat
    es.set_phase('combat')
    DeviceRegistry.instance.touch(SF_TAB)
    DeviceRegistry.instance.assign_dm(SF_TAB)
    DeviceRegistry.instance.touch(SF_PHONE)
    DeviceRegistry.instance.assign_character(SF_PHONE, 3)
  end

  after do
    DeviceRegistry.reset!
    DiceColors.reset!
    FileUtils.remove_entry(tmp) if File.exist?(tmp)
  end

  def wolf = es.combatants.find { |c| c[:creature_id].to_s == '2003' }
  def lira = es.combatants.find { |c| c[:creature_id].to_s == '3' }
  def ash = es.combatants.find { |c| c[:creature_id].to_s == '1' }

  def turn_of(combatant)
    es.set_acting_combatant(combatant[:id])
    es.begin_turn_for(combatant[:id])
  end

  def get_json(path, env)
    get path, {}, env
    [last_response.status, JSON.parse(last_response.body)]
  end

  def post_json(path, body, env)
    post path, JSON.generate(body), env.merge('CONTENT_TYPE' => 'application/json')
    [last_response.status, JSON.parse(last_response.body)]
  end

  # Ask for the acting creature's option +match+ picks, from +env+'s device.
  def ask(env, target: nil, &match)
    opt = get_json('/api/initiative', env)[1]['options'].find { |o| !o['disabled'] && match.call(o) }
    dice = Array(opt['dice']).find { |d| d['affordable'] != false }&.dig('dice')
    status, body = post_json('/api/turn/requests', { key: opt['key'], dice: dice, target_id: target && target[:id] }.compact, env)
    expect(status).to eq(200), body.inspect
    ActionFlows.instance.active.last
  end

  def prompts(env, f) = get_json('/api/initiative', env)[1]['prompts'].select { |p| p['flow_id'] == f.id && p['status'] == 'waiting' && !p['task_id'].start_with?('early:') }
  def prompt(env, f, step) = prompts(env, f).find { |p| p['step'] == step }
  def dm_action(f) = get_json('/api/initiative', tab)[1]['dm']['actions'].find { |a| a['flow_id'] == f.id }
  def line(action, label) = action['result'].find { |l| l['label'] == label }

  def choose(env, f, step, value = nil, &pick)
    pr = prompt(env, f, step)
    expect(pr).not_to be_nil, "no #{step} prompt; waiting: #{f.tasks.map { |t| [t['step'], t['status']] }.inspect}"
    value ||= pr['options'].reject { |o| o['disabled'] }.find(&pick)['value']
    status, body = post_json("/api/prompts/#{f.id}/#{pr['task_id']}", { value: value }, env)
    expect(status).to eq(200), body.inspect
  end

  def roll(env, f, roll_id, die)
    t = f.roll_tasks.find { |x| x['roll']['roll_id'] == roll_id }
    expect(t).not_to be_nil, "no #{roll_id} roll; rolls: #{f.roll_tasks.map { |x| x['roll']['roll_id'] }.inspect}"
    dice = [die] * t['roll']['dice_count']
    status, body = post_json("/api/prompts/#{f.id}/#{t['id']}", { roll: { dice: dice, rerolled: [nil] * dice.size, final: dice } }, env)
    expect(status).to eq(200), body.inspect
  end

  def press(f, action) = post_json("/api/dm/flows/#{f.id}/command", { action: action }, tab)

  describe 'a weapon attack' do
    before { turn_of(wolf) }

    def bite = ask(tab, target: lira) { |o| o['kind'] == 'attack' && o['label'].include?('Bite') }

    it 'asks the defense on the phone, the Roll on the tablet, then shows the damage and applies it' do
      pool = es.combat_pool_remaining(wolf[:id])
      f = bite
      expect(f).to have_attributes(stage: 'builder', server_run?: true)
      expect(dm_action(f)).to include('live' => true, 'waiting_on' => 'Lira Duskmoor', 'confirm' => false, 'commit' => false)
      expect(prompts(tab, f)).to be_empty
      choose(phone, f, 'defense', 'none')
      expect(prompts(tab, f).map { |p| p['title'] }).to eq(['Wolf: Roll Attack'])
      roll(tab, f, 'attacker', 10)

      action = dm_action(f)
      expect(action).to include('commit' => true, 'confirm' => false)
      expect(action['card']).to include('title' => 'Wolf Hits Lira Duskmoor with Bite (jaws)')
      damage = action['card']['lines'].first
      expect(damage).to include('key' => 'damage')
      expect(damage['amount']).to be_positive
      expect(line(action, 'Combat Pool — Wolf')).to include('key' => "pool:#{wolf[:id]}")

      expect(post_json("/api/dm/flows/#{f.id}/field", { key: 'damage', value: 2 }, tab)[0]).to eq(200)
      expect(dm_action(f)['card']['lines'].first).to include('amount' => 2, 'severity' => '2 Minor')
      expect(press(f, 'commit')[0]).to eq(200)
      expect(f.status).to eq('done')
      expect(f.outcome).to include('for 2 Piercing damage')
      expect(es.combat_pool_remaining(wolf[:id])).to be < pool
      expect(dm_action(f)).to be_nil
    end

    it "rolls the defender's Dodge against it: both Rolls in before the outcome shows" do
      # Her Combat Pool fills on her own turn.
      turn_of(lira)
      turn_of(wolf)
      f = bite
      choose(phone, f, 'defense') { |o| o['value'].start_with?('dodge') }
      expect(f.roll_tasks.map { |t| t['roll']['roll_id'] }).to contain_exactly('attacker', 'defender')
      roll(tab, f, 'attacker', 10)
      expect(dm_action(f)).to include('commit' => false)
      # A player's Roll waits for the DM's Approve on the tablet.
      dodge = f.roll_tasks.find { |t| t['roll']['roll_id'] == 'defender' }
      post_json("/api/dm/flows/#{f.id}/rolls/#{dodge['id']}/release", {}, tab) if f.locked?(dodge)
      roll(phone, f, 'defender', 1)
      expect(dm_action(f)).to include('commit' => true)
      expect(press(f, 'commit')[0]).to eq(200)
      expect(f.status).to eq('done')
    end

    it "leaves the DM's page out of it: a page's sync changes nothing, and the panel says where it runs" do
      f = bite
      header 'Host', 'localhost'
      _, view = post_json('/encounter/live/sync', { 'flow_id' => f.id, 'choices' => {}, 'rolls' => [] }, host)
      expect(view['ok']).to be(true)
      expect(f.choice_tasks.map { |t| t['step'] }).to eq(['defense'])
      expect(get_json('/encounter/live/open', host)[1].to_s).not_to include(f.id)
      get '/encounter/flows_panel', {}, host
      expect(last_response.body).to include('On the DM tablet')
      expect(last_response.body).not_to include('af-open-builder')
    end

    it 'can be cancelled on the tablet before anything is spent' do
      pool = es.combat_pool_remaining(wolf[:id])
      f = bite
      expect(post_json("/api/dm/flows/#{f.id}/cancel", {}, tab)[0]).to eq(200)
      expect(f.status).to eq('cancelled')
      expect(es.combat_pool_remaining(wolf[:id])).to eq(pool)
    end

    it "sets a Roll's Circumstance from the tablet: the TN follows" do
      f = bite
      choose(phone, f, 'defense', 'none')
      task = f.roll_tasks.find { |t| t['roll']['roll_id'] == 'attacker' }
      before = task['roll']['tn']
      expect(post_json("/api/dm/flows/#{f.id}/rolls/#{task['id']}/circumstance", { circumstance: -4 }, tab)[0]).to eq(200)
      get_json('/api/initiative', tab)
      after = f.roll_tasks.find { |t| t['roll']['roll_id'] == 'attacker' }['roll']['tn']
      expect(after).to be > before
    end
  end

  describe "a player's request the tablet approves" do
    before { turn_of(lira) }

    it 'runs a Spell: the target defends on the tablet, the caster rolls on the phone, Mana is spent on Approve' do
      mana = -> { Creatures.lookup('3').then { |a| app.new.helpers.combatant_mana_left('3', a) } }
      before = mana.call
      f = ask(phone, target: wolf) { |o| o['kind'] == 'cast' && o['name'] == 'Fire Bolt' }
      expect(f.stage).to eq('declare')
      expect(post_json("/api/dm/flows/#{f.id}/approve", { hold: true }, tab)[0]).to eq(200)
      expect(f).to have_attributes(stage: 'builder', server_run?: true)
      choose(tab, f, 'defense', 'none')
      cast = f.roll_tasks.find { |t| t['roll']['roll_id'] == 'caster' }
      expect(f.locked?(cast)).to be(true)
      expect(post_json("/api/dm/flows/#{f.id}/rolls/#{cast['id']}/release", {}, tab)[0]).to eq(200)
      roll(phone, f, 'caster', 10)

      action = dm_action(f)
      expect(action).to include('commit' => true, 'card' => nil)
      expect(line(action, 'Mana')).to include('key' => 'mana')
      expect(line(action, 'Wolf')['value']).to start_with('hit')
      expect(line(action, 'Damage')).to include('key' => "damage:#{wolf[:id]}")
      expect(press(f, 'commit')[0]).to eq(200)
      expect(f.status).to eq('done')
      expect(mana.call).to be < before
    end

    it 'runs a Spell that rolls nothing: one Confirm on the tablet applies it' do
      f = ask(phone, target: lira) { |o| o['kind'] == 'cast' && o['name'] == 'Light' }
      post_json("/api/dm/flows/#{f.id}/approve", {}, tab)
      action = dm_action(f)
      expect(action).to include('confirm' => true, 'commit' => false)
      expect(action['rolls']).to be_empty
      expect(press(f, 'confirm')[0]).to eq(200)
      expect(f.status).to eq('done')
      expect(f.outcome).to include('cast Light')
    end

    it 'has the DM name who an area Spell catches, on the tablet' do
      f = ask(phone) { |o| o['kind'] == 'cast' && o['target'] == 'area' }
      post_json("/api/dm/flows/#{f.id}/approve", {}, tab)
      pr = prompt(tab, f, 'target')
      expect(pr['options'].map { |o| o['label'] }).to include('Wolf', 'Done')
      choose(tab, f, 'target') { |o| o['label'] == 'Wolf' }
      expect(prompt(tab, f, 'target')['options'].map { |o| o['label'] }).to include("\u2713 Wolf")
      choose(tab, f, 'target', ServerBuilder::DONE)
      expect(prompt(tab, f, 'target')).to be_nil
    end

    it 'runs Break Free: the pool it costs and whether it worked' do
      es.add_condition(lira[:id], 'held')
      f = ask(phone) { |o| o['kind'] == 'break_free' }
      post_json("/api/dm/flows/#{f.id}/approve", {}, tab)
      t = f.roll_tasks.find { |x| x['roll']['roll_id'] == 'break_free' }
      post_json("/api/dm/flows/#{f.id}/rolls/#{t['id']}/release", {}, tab) if f.locked?(t)
      roll(phone, f, 'break_free', 10)
      action = dm_action(f)
      expect(line(action, 'Result')['value']).to eq('No longer Held')
      expect(line(action, 'Successes')['key']).to be_nil
      expect(press(f, 'commit')[0]).to eq(200)
      expect(f.status).to eq('done')
      expect(Conditions.store.instance_for('3').active_conditions.map { |c| c[:name] }).not_to include('held')
    end
  end

  describe 'luck' do
    it "fills a Bard's Luck with a Performance, then asks it on another creature's Roll and spends it" do
      turn_of(ash)
      f = ask(tab) { |o| o['kind'] == 'special' }
      roll(tab, f, 'performance', 10)
      action = dm_action(f)
      gained = line(action, 'Luck')['value'][/\d+/].to_i
      expect(gained).to be_positive
      press(f, 'commit')
      expect(f.status).to eq('done')
      expect(ash[:luck_points]).to eq(gained)

      turn_of(lira)
      f = ask(tab, target: wolf) { |o| o['kind'] == 'attack' }
      choose(tab, f, 'defense', 'none')
      luck = prompt(tab, f, "luck:#{ash[:id]}")
      spend = luck['options'].reject { |o| o['disabled'] }.find { |o| o['value'] =~ /\|pos\|1\|/ } ||
              luck['options'].reject { |o| o['disabled'] }.find { |o| !o['value'].end_with?('|none') }
      choose(tab, f, "luck:#{ash[:id]}", spend['value'])
      roll(tab, f, 'attacker', 10)
      expect(press(f, 'commit')[0]).to eq(200)
      expect(f.status).to eq('done')
      expect(ash[:luck_points]).to be < gained
    end
  end

  it 'shows why an action stopped, and lets the DM cancel it' do
    turn_of(wolf)
    f = ask(tab, target: lira) { |o| o['kind'] == 'attack' }
    choose(phone, f, 'defense', 'none')
    allow(es).to receive(:resolve_attack_payload).and_return(ok: false, error: 'No such weapon.')
    roll(tab, f, 'attacker', 10)
    action = dm_action(f)
    expect(action).to include('commit' => false, 'confirm' => false)
    expect(line(action, 'Stopped')['value']).to eq('No such weapon.')
    expect(post_json("/api/dm/flows/#{f.id}/cancel", {}, tab)[0]).to eq(200)
  end

  it "leaves an action approved on the DM's page to that page's builder" do
    turn_of(lira)
    f = ask(phone, target: wolf) { |o| o['kind'] == 'attack' }
    header 'Host', 'localhost'
    post "/encounter/flows/#{f.id}/tasks/#{f.tasks.first['id']}/approve", {}, host
    expect(f).to have_attributes(stage: 'builder', server_run?: false, needs_open: true)
  end
end
