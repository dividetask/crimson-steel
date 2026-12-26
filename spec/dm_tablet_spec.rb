require 'spec_helper'
require 'rack/test'
require 'tmpdir'
require_relative '../app'

# docs/project/device_assignment.md → DM devices → The DM tablet.
RSpec.describe 'The DM tablet', type: :request do
  include Rack::Test::Methods
  def app = Sinatra::Application

  TAB_ID = '0123456789abcdef'.freeze
  let(:tmp) { Dir.mktmpdir('dm-tablet') }
  let(:tab) { { 'REMOTE_ADDR' => '192.168.1.60', 'HTTP_COOKIE' => "crimson_device_id=#{TAB_ID}" } }
  let(:phone) { { 'REMOTE_ADDR' => '192.168.1.50', 'HTTP_COOKIE' => 'crimson_device_id=fedcba9876543210' } }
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
    es.set_acting_combatant(wolf[:id])
    es.begin_turn_for(wolf[:id])
    DeviceRegistry.instance.touch(TAB_ID)
    DeviceRegistry.instance.assign_dm(TAB_ID)
    DeviceRegistry.instance.touch('fedcba9876543210')
    DeviceRegistry.instance.assign_character('fedcba9876543210', 3)
  end

  after do
    DeviceRegistry.reset!
    DiceColors.reset!
    FileUtils.remove_entry(tmp) if File.exist?(tmp)
  end

  def wolf = es.combatants.find { |c| c[:creature_id].to_s == '2003' }
  def lira = es.combatants.find { |c| c[:creature_id].to_s == '3' }

  def get_json(path, env)
    get path, {}, env
    [last_response.status, JSON.parse(last_response.body)]
  end

  def post_json(path, body, env)
    post path, JSON.generate(body), env.merge('CONTENT_TYPE' => 'application/json')
    [last_response.status, JSON.parse(last_response.body)]
  end

  def laptop_sync(flow, extra = {})
    header 'Host', 'localhost'
    post_json('/encounter/live/sync', { 'flow_id' => flow.id, 'choices' => {},
                                        'rolls' => [{ 'id' => 'attacker', 'dice_count' => 3, 'tn' => 5, 'roll_name' => 'Attack' },
                                                    { 'id' => 'defender', 'dice_count' => 2, 'tn' => 5, 'roll_name' => 'Dodge' }] }
                                       .merge(extra), host)
  ensure
    header 'Host', '192.168.1.10:4567'
  end

  def ask_bite
    _, init = get_json('/api/initiative', tab)
    opt = init['options'].find { |o| o['kind'] == 'attack' }
    post_json('/api/turn/requests', { key: opt['key'], dice: opt['dice'].first['dice'], target_id: lira[:id] }, tab)
    ActionFlows.instance.active.first
  end

  it 'offers only the second Claw, at the same target, while a first one is held (Rend)' do
    claw = { item_type: 'Claw', display_name: 'Claw', speed: 0, dice_cap: 5, natural: true }
    allow_any_instance_of(Sinatra::Application).to receive(:attack_weapons)
      .and_return([claw, claw.merge(item_type: 'Unarmed', display_name: 'Unarmed')])
    attacks = -> { get_json('/api/initiative', tab)[1]['options'].select { |o| o['kind'] == 'attack' } }
    expect(attacks.call.map { |o| o['name'] }).to eq(%w[Claw Unarmed])
    es.hold_rend!(wolf[:id], target_id: lira[:id], damage: 3)
    expect(attacks.call.map { |o| o['name'] }).to eq(%w[Claw])
    expect(attacks.call.first['not_targets']).to match_array(es.combatants.map { |c| c[:id] } - [lira[:id]])
  end

  it "plays the acting NPC: its options, every creature's full status, the bar following the acting creature" do
    status, init = get_json('/api/initiative', tab)
    expect(status).to eq(200)
    expect(init['my_turn']).to be(true)
    expect(init['options'].map { |o| o['kind'] }).to include('attack', 'end_turn')
    expect(init['order'].find { |o| o['is_you'] }['combatant_id']).to eq(wolf[:id])
    expect(init['order'].find { |o| o['combatant_id'] == wolf[:id] }['hp']).to include('current')
    expect(init['dm']).to include('requests' => [], 'actions' => [])
  end

  it "offers the player's own actions on their turn, so the DM may step in" do
    es.set_acting_combatant(lira[:id])
    es.begin_turn_for(lira[:id])
    _, init = get_json('/api/initiative', tab)
    expect(init['my_turn']).to be(true)
    expect(init['me']['combatant_id']).to eq(lira[:id])
    _, mine = get_json('/api/initiative', phone)
    expect(init['options'].map { |o| o['key'] }).to eq(mine['options'].map { |o| o['key'] })
    expect(post_json('/api/turn/requests', { key: 'end_turn' }, tab)[0]).to eq(200)
    expect(es.acting_combatant_id).not_to eq(lira[:id])
  end

  # docs/project/action_flow.md → On the server.
  it "approves the NPC's own action at once: the server runs it, with no page" do
    f = ask_bite
    expect(f.stage).to eq('builder')
    expect(f.server_run?).to be(true)
    expect(f.needs_open).to be(false)
    expect(dm_action(f)).to include('live' => true, 'page_outdated' => false)
  end

  # A player's request approved on the DM's page: its builder runs there.
  it "asks the NPC's roll on the tablet and the player's on their phone; fudges the player's" do
    f, view = wolf_bites_lira('ui' => { 'confirm' => true, 'result' => [] })
    expect(view['rolls'].values.map { |r| r['claimed'] }).to eq([true, true])
    _, init = get_json('/api/initiative', tab)
    expect(init['prompts'].map { |p| p['title'] }).to eq(['Wolf: Roll Attack'])
    expect(init['prompts'].first['action_line']).to start_with('Wolf Attacks')
    action = init['dm']['actions'].first
    expect(action['confirm']).to be(true)
    dodge = action['rolls'].find { |r| r['name'] == 'Dodge' }
    expect(dodge['fudge']).to eq('none')
    expect(action['rolls'].find { |r| r['name'] == 'Attack' }['fudge']).to be_nil
    expect(post_json("/api/dm/flows/#{f.id}/rolls/#{dodge['task_id']}/fudge", { fudge: 'failure' }, tab)[0]).to eq(200)
    expect(f.task(dodge['task_id'])['fudge']).to eq('failure')
    roll = init['prompts'].first
    expect(post_json("/api/prompts/#{f.id}/#{roll['task_id']}", { roll: { dice: [5, 6, 1], rerolled: [nil, nil, nil], final: [5, 6, 1] } }, tab)[0])
      .to eq(200)
  end

  it "presses Confirm and Commit on the DM's page" do
    f, = wolf_bites_lira
    expect(post_json("/api/dm/flows/#{f.id}/command", { action: 'confirm' }, tab)[0]).to eq(200)
    _, view = laptop_sync(f)
    expect(view['command']).to include('action' => 'confirm', 'seq' => 1)
    expect(post_json("/api/dm/flows/#{f.id}/command", { action: 'explode' }, tab)[0]).to eq(422)
  end

  def dm_action(f) = get_json('/api/initiative', tab)[1]['dm']['actions'].find { |a| a['flow_id'] == f.id }

  it 'shows the buttons of the action open in the builder only' do
    f, = wolf_bites_lira('ui' => { 'confirm' => true })
    expect(dm_action(f)).to include('live' => true, 'confirm' => true, 'page_outdated' => false)
    header 'Host', 'localhost'
    post_json('/encounter/live/left', { flow_ids: [f.id] }, host)
    header 'Host', '192.168.1.10:4567'
    expect(dm_action(f)).to include('live' => false, 'confirm' => false)
    expect(post_json("/api/dm/flows/#{f.id}/command", { action: 'confirm' }, tab)[0]).to eq(409)
  end

  it "warns when the DM's page runs code that predates the tablet" do
    f, = wolf_bites_lira
    expect(dm_action(f)['page_outdated']).to be(true)
  end

  it "asks the DM's page to open an action again" do
    f, = wolf_bites_lira
    expect(f.server_run?).to be(false)
    seq = f.open_seq.to_i
    expect(post_json("/api/dm/flows/#{f.id}/open", {}, tab)[0]).to eq(200)
    expect(f.open_seq).to eq(seq + 1)
  end

  def bleed_wolf
    Conditions.store.instance_for(wolf[:creature_id])
              .inflict_affliction('bleeding', inflicter_tier: 1, delta: 3, current_round: es.current_abs_round - 1)
  end

  # The rest: spec/encounter/turn_saves_spec.rb.
  it "lists the acting creature's saves before its turn is started, with no dice to roll" do
    bleed_wolf
    expect(get_json('/api/initiative', tab)[1]['turn_saves']).to eq([])
    es.await_turn_start(wolf[:id])
    _, init = get_json('/api/initiative', tab)
    expect(init['turn_saves'].map { |s| s['name'] }).to eq(['bleeding'])
    expect(init['prompts']).to eq([])
  end

  it 'starts a turn: nothing to play before, the options after' do
    es.await_turn_start(wolf[:id])
    _, init = get_json('/api/initiative', tab)
    expect(init).to include('awaiting_start' => true, 'my_turn' => true, 'options' => [])
    expect(post_json('/api/dm/start_turn', {}, phone)[0]).to eq(403)
    expect(post_json('/api/dm/start_turn', {}, tab)[0]).to eq(200)
    _, init = get_json('/api/initiative', tab)
    expect(init['awaiting_start']).to be(false)
    expect(init['options'].map { |o| o['kind'] }).to include('attack', 'end_turn')
    expect(post_json('/api/dm/start_turn', {}, tab)[0]).to eq(409)
  end

  it 'automates a turn nobody has started' do
    es.await_turn_start(wolf[:id])
    expect(post_json('/api/dm/automate_turn', {}, phone)[0]).to eq(403)
    expect(post_json('/api/dm/automate_turn', {}, tab)[0]).to eq(200)
    expect(es.acting_combatant_id).not_to eq(wolf[:id])
    expect(es.combat_pool_remaining(wolf[:id])).to eq(es.get_combat_pool(wolf[:id]))
    es.set_acting_combatant(wolf[:id])
    expect(post_json('/api/dm/automate_turn', {}, tab)[0]).to eq(409)
  end

  it "starts a player's turn, whose phone waits until then" do
    es.set_acting_combatant(lira[:id])
    _, mine = get_json('/api/initiative', phone)
    expect(mine).to include('awaiting_start' => true, 'my_turn' => true, 'options' => [])
    expect(post_json('/api/turn/requests', { key: 'end_turn' }, phone)[0]).to eq(409)
    expect(get_json('/api/initiative', tab)[1]).to include('awaiting_start' => true, 'my_turn' => true)
    expect(post_json('/api/dm/start_turn', {}, tab)[0]).to eq(200)
    _, mine = get_json('/api/initiative', phone)
    expect(mine['awaiting_start']).to be(false)
    expect(mine['options'].map { |o| o['kind'] }).to include('end_turn')
    expect(es.combat_pool_remaining(lira[:id])).to eq(es.get_combat_pool(lira[:id]))
  end

  it 'rolls the saves nobody rolled when the turn is started' do
    bleed_wolf
    es.await_turn_start(wolf[:id])
    expect(post_json('/api/dm/start_turn', {}, tab)[0]).to eq(200)
    expect(es.pending_afflictions(wolf[:id])).to eq([])
  end

  it "leaves another creature's save for its own turn when a turn ends from the app" do
    Conditions.store.instance_for(lira[:creature_id])
              .inflict_affliction('bleeding', inflicter_tier: 1, delta: 3, current_round: es.current_abs_round - 1)
    _, init = get_json('/api/initiative', tab)
    opt = init['options'].find { |o| o['kind'] == 'end_turn' }
    expect(post_json('/api/turn/requests', { key: opt['key'] }, tab)[0]).to eq(200)
    expect(es.pending_afflictions(lira[:id])).to eq(['bleeding'])
  end

  it "tells the DM's page to follow a new turn at once while the tablet is on" do
    header 'Host', 'localhost'
    expect(get_json('/encounter/live/turn', host)[1]['dm_tablet']).to be(true)
    DeviceRegistry.instance.find(TAB_ID)['last_seen'] = (Time.now - 600).iso8601
    expect(get_json('/encounter/live/turn', host)[1]['dm_tablet']).to be(false)
  ensure
    header 'Host', '192.168.1.10:4567'
  end

  # Author, 2026-12-18: nothing a player asks for waits for the DM's Approve.
  it "runs a player's request at once, and applies a Move at once" do
    es.set_acting_combatant(lira[:id])
    es.begin_turn_for(lira[:id])
    _, init = get_json('/api/initiative', phone)
    opt = init['options'].find { |o| o['kind'] == 'attack' }
    post_json('/api/turn/requests', { key: opt['key'], dice: opt['dice'].first['dice'], target_id: wolf[:id] }, phone)
    _, init = get_json('/api/initiative', tab)
    expect(init['dm']['requests']).to eq([])
    f = ActionFlows.instance.active.first
    expect(f).to have_attributes(stage: 'builder', server_run?: true)
    f.cancel!

    pool = es.combat_pool_remaining(lira[:id])
    expect(post_json('/api/turn/requests', { key: 'move' }, phone)[0]).to eq(200)
    expect(PlayerRequests.instance.for_turn(lira[:id], PlayerRequests.turn_key(es, lira[:id]))).to be_empty
    expect(es.combat_pool_remaining(lira[:id])).to be < pool
  end

  it "holds a player's roll until the tablet approves it, with its fudge" do
    f = ActionFlow.new(kind: 'attack', actor_id: wolf[:id], actor_name: 'Wolf', blob: nil, dm_started: true,
                       turn_key: PlayerRequests.turn_key(es, wolf[:id]), names: {})
    ActionFlows.instance.add(f)
    _, view = laptop_sync(f, 'target_id' => lira[:id])
    expect(view['rolls']['attacker']['locked']).to be(false)
    dodge = view['rolls']['defender']['task_id']
    _, init = get_json('/api/initiative', tab)
    roll = init['dm']['actions'].first['rolls'].find { |r| r['task_id'] == dodge }
    expect(roll).to include('locked' => true, 'fudge' => 'none')
    expect(post_json("/api/prompts/#{f.id}/#{dodge}", { roll: { dice: [5, 5], final: [5, 5] } }, phone)[0]).to eq(422)
    expect(post_json("/api/dm/flows/#{f.id}/rolls/#{dodge}/release", { fudge: 'failure' }, tab)[0]).to eq(200)
    expect(f.task(dodge)['fudge']).to eq('failure')
    expect(post_json("/api/prompts/#{f.id}/#{dodge}", { roll: { dice: [5, 5], final: [5, 5] } }, phone)[0]).to eq(200)
  end

  # Author, 2026-12-16 / 12-18: the request runs at once; the Roll waits for
  # its own Approve, where fudge and Circumstance are asked once.
  it "holds the requester's own roll until the tablet approves it, asking its fudge once" do
    # The Wolf's Combat Pool fills on its own turn, so it has a defense to pick.
    es.set_acting_combatant(wolf[:id])
    es.begin_turn_for(wolf[:id])
    es.set_acting_combatant(lira[:id])
    es.begin_turn_for(lira[:id])
    _, init = get_json('/api/initiative', phone)
    opt = init['options'].find { |o| o['kind'] == 'attack' }
    post_json('/api/turn/requests', { key: opt['key'], dice: opt['dice'].first['dice'], target_id: wolf[:id] }, phone)
    f = ActionFlows.instance.active.first
    # The Wolf's defense is the DM's to pick, on the tablet.
    defense = get_json('/api/initiative', tab)[1]['prompts'].find { |p| p['step'] == 'defense' }
    expect(post_json("/api/prompts/#{f.id}/#{defense['task_id']}", { value: 'none' }, tab)[0]).to eq(200)
    attack = f.roll_tasks.find { |t| t['roll']['roll_id'] == 'attacker' }['id']
    dice = [5] * f.task(attack)['roll']['dice_count']
    roll = get_json('/api/initiative', tab)[1]['dm']['actions'].first['rolls'].find { |r| r['task_id'] == attack }
    expect(roll).to include('locked' => true, 'fudge' => 'none', 'circumstance' => f.natural_circumstance(f.task(attack)))
    expect(post_json("/api/prompts/#{f.id}/#{attack}", { roll: { dice: dice, final: dice } }, phone)[0]).to eq(422)
    expect(post_json("/api/dm/flows/#{f.id}/rolls/#{attack}/release", {}, tab)[0]).to eq(200)
    roll = get_json('/api/initiative', tab)[1]['dm']['actions'].first['rolls'].find { |r| r['task_id'] == attack }
    expect(roll).to include('locked' => false, 'fudge' => nil, 'circumstance' => nil)
    expect(post_json("/api/prompts/#{f.id}/#{attack}", { roll: { dice: dice, final: dice } }, phone)[0]).to eq(200)
  end

  it "tells the DM's page an action was cancelled, so it starts no new one from the old builder" do
    f, = wolf_bites_lira
    post_json("/api/dm/flows/#{f.id}/cancel", {}, tab)
    count = ActionFlows.instance.active.size
    _, view = laptop_sync(f, 'target_id' => lira[:id])
    expect(view).to include('cancelled' => true, 'flow_id' => nil)
    expect(ActionFlows.instance.active.size).to eq(count)
  end

  def wolf_bites_lira(extra = {})
    f = ActionFlow.new(kind: 'attack', actor_id: wolf[:id], actor_name: 'Wolf', blob: nil, dm_started: true,
                       turn_key: PlayerRequests.turn_key(es, wolf[:id]), names: { wolf[:id] => 'Wolf', lira[:id] => 'Lira Duskmoor' })
    ActionFlows.instance.add(f)
    [f, laptop_sync(f, { 'target_id' => lira[:id] }.merge(extra))[1]]
  end

  # docs/project/action_flow.md → Fudging: the DM sets a Roll's Circumstance.
  def bite_with_circumstance(amount)
    { 'target_id' => lira[:id],
      'rolls' => [{ 'id' => 'attacker', 'dice_count' => 3, 'tn' => 5, 'roll_name' => 'Attack', 'circumstance' => amount },
                  { 'id' => 'defender', 'dice_count' => 2, 'tn' => 5, 'roll_name' => 'Dodge' }] }
  end

  it "sets the Circumstance of any Roll, until it is rolled" do
    f, view = wolf_bites_lira(bite_with_circumstance(1))
    bite = view['rolls']['attacker']['task_id']
    dodge = view['rolls']['defender']['task_id']
    # The box starts at what the Roll's Circumstance amounts to.
    expect(view['rolls']['attacker']).to include('circumstance' => 1, 'circumstance_set' => nil)
    expect(post_json("/api/dm/flows/#{f.id}/rolls/#{bite}/circumstance", { circumstance: -2 }, tab)[0]).to eq(200)
    _, init = get_json('/api/initiative', tab)
    rolls = init['dm']['actions'].first['rolls']
    expect(rolls.find { |r| r['task_id'] == bite }['circumstance']).to eq(-2)
    expect(rolls.find { |r| r['task_id'] == dodge }['circumstance']).to eq(0)
    expect(laptop_sync(f, bite_with_circumstance(1))[1]['rolls']['attacker']).to include('circumstance' => -2, 'circumstance_set' => -2)
    # Put back to what it was, or cleared: the Roll keeps its own.
    post_json("/api/dm/flows/#{f.id}/rolls/#{bite}/circumstance", { circumstance: 1 }, tab)
    expect(f.task(bite)['circumstance']).to be_nil
    post_json("/api/dm/flows/#{f.id}/rolls/#{bite}/circumstance", { circumstance: 0 }, tab)
    expect(f.task(bite)['circumstance']).to eq(0)
    post_json("/api/dm/flows/#{f.id}/rolls/#{bite}/circumstance", { circumstance: '' }, tab)
    expect(f.task(bite)['circumstance']).to be_nil
    # Approving the player's Roll may set it too; once rolled it is fixed.
    post_json("/api/dm/flows/#{f.id}/rolls/#{dodge}/release", { fudge: 'none', circumstance: 3 }, tab)
    expect(f.task(dodge)['circumstance']).to eq(3)
    post_json("/api/prompts/#{f.id}/#{dodge}", { roll: { dice: [5, 5], final: [5, 5] } }, phone)
    expect(post_json("/api/dm/flows/#{f.id}/rolls/#{dodge}/circumstance", { circumstance: 1 }, tab)[0]).to eq(422)
  end

  it 'takes an amount to add from an app from before v0.156' do
    f, view = wolf_bites_lira(bite_with_circumstance(1))
    bite = view['rolls']['attacker']['task_id']
    expect(post_json("/api/dm/flows/#{f.id}/rolls/#{bite}/modifier", { modifier: -2 }, tab)[0]).to eq(200)
    expect(f.task(bite)['circumstance']).to eq(-1)
    _, init = get_json('/api/initiative', tab)
    expect(init['dm']['actions'].first['rolls'].find { |r| r['task_id'] == bite }).to include('modifier' => -2, 'circumstance' => -1)
  end

  it "puts the Circumstance set with a request on the requester's own Roll" do
    f = ActionFlow.new(kind: 'attack', actor_id: lira[:id], actor_name: 'Lira', blob: nil,
                       turn_key: PlayerRequests.turn_key(es, lira[:id]), names: {})
    ActionFlows.instance.add(f)
    f.request_circumstance = '2'
    laptop_sync(f, 'target_id' => wolf[:id])
    expect(f.roll_tasks.find { |t| t['roll']['roll_id'] == 'attacker' }['circumstance']).to eq(2)
    expect(f.roll_tasks.find { |t| t['roll']['roll_id'] == 'defender' }['circumstance']).to be_nil
    f.request_circumstance = ''
    expect(f.instance_variable_get(:@request_circumstance)).to be_nil
  end

  it "changes a number on the damage screen on the DM's page" do
    result = [{ 'label' => 'Damage', 'value' => '7', 'key' => 'damage', 'editable' => true },
              { 'label' => 'Bleed', 'value' => '2', 'key' => 'bleed', 'editable' => true },
              { 'label' => 'Effect', 'value' => 'Prone', 'key' => nil, 'editable' => false }]
    f, = wolf_bites_lira('ui' => { 'commit' => true, 'result' => result })
    _, init = get_json('/api/initiative', tab)
    lines = init['dm']['actions'].first['result']
    expect(lines.map { |l| l['key'] }).to eq(['damage', 'bleed', nil])
    expect(post_json("/api/dm/flows/#{f.id}/field", { key: 'bleed', value: 4 }, tab)[0]).to eq(200)
    expect(post_json("/api/dm/flows/#{f.id}/field", { key: 'nope', value: 4 }, tab)[0]).to eq(422)
    edits = laptop_sync(f, 'target_id' => lira[:id], 'ui' => { 'commit' => true, 'result' => result })[1]['edits']
    expect(edits).to contain_exactly(include('key' => 'bleed', 'value' => 4))
  end

  # action_flow.md → Damage card.
  it "shows the attack's damage as a small card: each line's reckoning, its split, the Threshold" do
    card = { 'hit' => true, 'net_dos' => 13, 'damage' => 30, 'damage_type' => 'physical', 'threshold' => 12,
             'threshold_math' => { 'weapon' => 8, 'resilience' => 2 },
             'math' => { 'base' => 8, 'base_label' => 'Strength', 'bonus' => 0, 'successes' => 9, 'passive_dr' => 0, 'computed' => 17 },
             'severity' => { 'minor' => 12, 'moderate' => 12, 'major' => 6 },
             'enchantment' => { 'label' => 'Emotional', 'damage_type' => 'emotional', 'damage' => 12,
                                'math' => { 'bonus' => 5, 'successes' => 1, 'aces' => 6 }, 'severity' => { 'minor' => 12 } } }
    result = [{ 'label' => 'Damage', 'value' => '30', 'key' => 'damage', 'editable' => true },
              { 'label' => 'Bleed', 'value' => '3', 'key' => 'bleed', 'editable' => true },
              { 'label' => 'Poison', 'value' => '0', 'key' => 'poison', 'editable' => true }]
    wolf_bites_lira('ui' => { 'commit' => true, 'result' => result, 'card' => card })
    _, init = get_json('/api/initiative', tab)
    c = init['dm']['actions'].first['card']
    expect(c['title']).to start_with('Wolf Hits ')
    expect(c['detail']).to eq('13 successes')
    expect(c['lines'].first).to include('amount' => 30, 'key' => 'damage', 'label' => 'Physical Damage',
                                        'math' => 'set; was 17: 8 Strength + 9 successes', 'severity' => '12 Minor, 12 Moderate, 6 Major')
    expect(c['lines'].last).to include('amount' => 12, 'key' => 'enchant_damage', 'label' => 'Emotional Damage',
                                       'math' => '5 Bonus + 1 success + 6 Ace')
    expect(c['threshold']).to eq(12)
    expect(c['threshold_math']).to eq('set; was 10: 8 weapon + 2 Damage Resilience')
    expect(c['extras']).to eq([{ 'label' => 'Bleed', 'value' => '3', 'key' => 'bleed' }])
    wolf_bites_lira('ui' => { 'commit' => true, 'result' => [], 'card' => card.merge('hit' => false, 'net_dos' => -1) })
    _, init = get_json('/api/initiative', tab)
    expect(init['dm']['actions'].last['card']).to include('title' => start_with('Wolf Misses '), 'lines' => [])
  end

  # action_flow.md → Waiting roll card.
  it "puts the player's roll card up at once, its TN unknown, saying what it waits on" do
    f = ActionFlow.new(kind: 'attack', actor_id: lira[:id], actor_name: 'Lira', blob: nil, action_value: 'rapier|4',
                       target_id: wolf[:id], turn_key: PlayerRequests.turn_key(es, lira[:id]), names: { wolf[:id] => 'Wolf' })
    ActionFlows.instance.add(f)
    laptop_sync(f, 'target_id' => wolf[:id], 'rolls' => nil, 'step' => { 'key' => 'defense', 'options' => [] })
    _, body = get_json('/api/prompts', phone)
    early = body['prompts'].find { |p| p['step'] == 'roll:early' }
    expect(early['roll']).to include('dice_count' => 4, 'locked' => true, 'tn_unknown' => true)
    expect(early['waiting_for']).to eq('Wolf deciding on defence')
    laptop_sync(f, 'target_id' => wolf[:id])
    _, body = get_json('/api/prompts', phone)
    expect(body['prompts'].map { |p| p['step'] }).not_to include('roll:early')
  end

  it 'tells a defender with nothing to defend with that it cannot dodge' do
    none = { 'value' => 'none', 'group' => 'none', 'label' => 'No defense (no reactions)' }
    f = ActionFlow.new(kind: 'attack', actor_id: wolf[:id], actor_name: 'Wolf', blob: nil, dm_started: true,
                       turn_key: PlayerRequests.turn_key(es, wolf[:id]), names: {})
    ActionFlows.instance.add(f)
    laptop_sync(f, 'target_id' => lira[:id], 'rolls' => nil, 'step' => { 'key' => 'defense', 'options' => [none] })
    _, body = get_json('/api/prompts', phone)
    expect(body['prompts'].find { |p| p['step'] == 'defense' }['cannot']).to eq('Cannot dodge (flatfooted)')
    dodge = { 'value' => 'dodge|2', 'group' => 'dodge', 'label' => 'Dodge — 2 dice', 'disabled' => true }
    laptop_sync(f, 'target_id' => lira[:id], 'rolls' => nil, 'step' => { 'key' => 'defense', 'options' => [none, dodge] })
    _, body = get_json('/api/prompts', phone)
    expect(body['prompts'].find { |p| p['step'] == 'defense' }['cannot']).to eq('Cannot dodge (no dice)')
  end

  it 'refuses the DM routes to a player' do
    f = ask_bite
    expect(post_json("/api/dm/flows/#{f.id}/command", { action: 'confirm' }, phone)[0]).to eq(403)
  end

  it 'leaves the rolls to the DM page once the tablet has not been seen for a while' do
    rec = DeviceRegistry.instance.find(TAB_ID)
    rec['last_seen'] = (Time.now - 600).iso8601
    f = ActionFlow.new(kind: 'attack', actor_id: wolf[:id], actor_name: 'Wolf', blob: nil, dm_started: true,
                       turn_key: PlayerRequests.turn_key(es, wolf[:id]), names: {})
    ActionFlows.instance.add(f)
    _, view = laptop_sync(f, 'target_id' => lira[:id])
    expect(view['rolls']['attacker']['claimed']).to be(false)
    expect(view['rolls']['defender']['claimed']).to be(true)
  end

  it "sets the DM's dice colour, not a Character's" do
    status, body = get_json('/api/dice_colors', tab)
    expect(status).to eq(200)
    expect(body['color']).to eq('silver')
    free = body['options'].find { |o| o['taken_by'].nil? && o['key'] != 'silver' }
    expect(post_json('/api/dice_color', { color: free['key'] }, tab)[1]['color']).to eq(free['key'])
    expect(DiceColors.instance.key_for(DiceColors::DM)).to eq(free['key'])
    expect(get_json('/api/hello', tab)[1]['dice_color']).to eq(free['hex'])
  end

  describe 'the Sheet tab' do
    it "follows the acting creature's sheet" do
      status, body = get_json('/api/sheet', tab)
      expect(status).to eq(200)
      expect(body).to include('id' => 2003, 'dm_view' => true, 'following_turn' => true, 'levels_to_take' => 0)
    end

    it 'opens any sheet by creature_id' do
      _, body = get_json('/api/sheet?creature_id=3', tab)
      expect(body).to include('id' => 3, 'following_turn' => false)
    end

    it "rolls in the player's dice colour on a player's sheet, else the DM's (rolling.md ③)" do
      _, body = get_json('/api/sheet?creature_id=3', tab)
      expect(body['dice_color']).to eq(DiceColors.instance.hex_for(3))
      _, body = get_json('/api/sheet', tab)
      expect(body['dice_color']).to eq(DiceColors.instance.hex_for(DiceColors::DM))
    end

    it "keeps a player's device on its own Character" do
      _, body = get_json('/api/sheet?creature_id=2003', phone)
      expect(body['id']).to eq(3)
      expect(body).not_to have_key('dm_view')
    end

    it 'lists the encounter first, then the Player Characters, then everyone else' do
      status, body = get_json('/api/dm/sheets', tab)
      expect(status).to eq(200)
      labels = body['groups'].map { |g| g['label'] }
      expect(labels.first).to eq('In this encounter')
      ids = body['groups'].flat_map { |g| g['sheets'].map { |c| c['id'] } }
      expect(ids).to include('2003', '3')
      expect(ids.uniq.size).to eq(ids.size)
    end

    it 'is not for players' do
      expect(get_json('/api/dm/sheets', phone).first).to eq(403)
    end
  end

  describe "a public check from a player's sheet" do
    let(:roll) { { name: 'Arcana', dice_count: 4, tn: 6, starting_value: -1 } }

    def ask = post_json('/api/checks', { roll: roll }, phone)[1]['id']

    it 'waits for the tablet, then gives the phone the fudge' do
      id = ask
      expect(get_json("/api/checks/#{id}", phone)[1]).to include('status' => 'waiting', 'fudge' => nil)
      _, init = get_json('/api/initiative', tab)
      req = init['dm']['requests'].find { |r| r['kind'] == 'check' }
      expect(req).to include('id' => id, 'fudge' => true, 'text' => 'Arcana (4 dice @ TN 6)')
      expect(get_json('/api/prompts', tab)[1]['dm_waiting']).to eq(1)
      expect(post_json("/api/dm/checks/#{id}/approve", { fudge: 'crit' }, tab)[0]).to eq(200)
      expect(get_json("/api/checks/#{id}", phone)[1]).to include('status' => 'approved', 'fudge' => 'crit')
      post_json('/dm/roll', { creature_id: 3, roll_name: 'Arcana', dice: [10, 10, 9, 1], check_id: id }, phone)
      expect(CheckRequests.instance.find(id)).to be_nil
    end

    it 'can be denied on the tablet or cancelled on the phone' do
      id = ask
      expect(post_json("/api/dm/checks/#{id}/deny", {}, tab)[0]).to eq(200)
      expect(get_json("/api/checks/#{id}", phone)[1]['status']).to eq('denied')
      id = ask
      post_json("/api/checks/#{id}/cancel", {}, phone)
      expect(CheckRequests.instance.waiting).to be_empty
    end

    it "replaces the roll's Circumstance with the one the DM sets" do
      list = [['Competency', 2], ['Circumstance', 1], ['Circumstance', -2]]
      id = post_json('/api/checks', { roll: roll.merge(bonus_penalty_list: list) }, phone)[1]['id']
      _, init = get_json('/api/initiative', tab)
      # The box starts at what it amounts to: +1 and -2.
      expect(init['dm']['requests'].find { |r| r['kind'] == 'check' }['circumstance']).to eq(-1)
      post_json("/api/dm/checks/#{id}/approve", { circumstance: 2 }, tab)
      # Base 8, Competency +2, Circumstance +2: TN 4.
      expect(get_json("/api/checks/#{id}", phone)[1])
        .to include('status' => 'approved', 'tn' => 4, 'bonus_penalty_list' => [['Competency', 2], ['Circumstance', 2]])
    end

    it 'leaves the roll as it is when the DM does not change the box' do
      list = [['Competency', 2], ['Circumstance', 1], ['Circumstance', -2]]
      id = post_json('/api/checks', { roll: roll.merge(bonus_penalty_list: list, tn: 7) }, phone)[1]['id']
      post_json("/api/dm/checks/#{id}/approve", { circumstance: -1 }, tab)
      expect(get_json("/api/checks/#{id}", phone)[1]).to include('modifier' => 0, 'tn' => 7, 'bonus_penalty_list' => list)
    end

    it "has the DM pick the Lore of a Lore (any) check, from the ones the player knows" do
      id = post_json('/api/checks', { roll: { name: 'Lore check', lore_any: true, dice_count: 0, tn: 0, starting_value: 0 } }, phone)[1]['id']
      req = get_json('/api/initiative', tab)[1]['dm']['requests'].find { |r| r['kind'] == 'check' }
      expect(req['text']).to eq('Lore (any) check')
      keys = req['lore_options'].map { |o| o['key'] }
      known = Array(Creatures.lookup(3).trained_skills).map(&:to_s).grep(/\Alore_./)
      expect(keys).to match_array(known + ['lore_untrained'])
      expect(post_json("/api/dm/checks/#{id}/approve", {}, tab)[0]).to eq(422)
      expect(post_json("/api/dm/checks/#{id}/approve", { lore: 'lore_untrained' }, tab)[0]).to eq(200)
      r = CreatureSheet.skill_roll(Creatures.lookup(3), 'lore_untrained')
      expect(get_json("/api/checks/#{id}", phone)[1])
        .to include('status' => 'approved', 'dice_count' => r[:dice_count], 'tn' => r[:tn], 'starting_value' => r[:starting_value])
    end

    it 'takes an amount to add from an app from before v0.156' do
      id = post_json('/api/checks', { roll: roll.merge(bonus_penalty_list: [['Competency', 2]]) }, phone)[1]['id']
      post_json("/api/dm/checks/#{id}/approve", { modifier: -3 }, tab)
      # Base 8, Competency +2, Circumstance -3: TN 9.
      expect(get_json("/api/checks/#{id}", phone)[1]).to include('status' => 'approved', 'modifier' => -3, 'tn' => 9)
    end

    it "is approved on the DM's page too" do
      id = ask
      header 'Host', 'localhost'
      get '/dm/notices', {}, host
      expect(last_response.body).to include("/dm/checks/#{id}/approve", 'Arcana (4 dice @ TN 6)')
      post "/dm/checks/#{id}/approve", { fudge: 'fumble' }, host
      header 'Host', '192.168.1.10:4567'
      expect(CheckRequests.instance.find(id)).to include('status' => 'approved', 'fudge' => 'fumble')
    end

    it "keeps one player's check from another and the DM routes from players" do
      id = ask
      expect(post_json("/api/dm/checks/#{id}/approve", {}, phone)[0]).to eq(403)
      expect(get_json("/api/checks/#{id}", tab)[0]).not_to eq(200)
    end
  end
end
