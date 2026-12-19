require 'spec_helper'
require 'rack/test'
require 'tmpdir'
require_relative '../app'

# docs/project/device_assignment.md → The DM tablet → DM tools: a creature's
# numbers set by hand, and Back a Turn (encounter_design.md → Back A Turn).
RSpec.describe 'The DM tablet\'s tools', type: :request do
  include Rack::Test::Methods
  def app = Sinatra::Application

  TOOLS_TAB = '3123456789abcdef'.freeze
  TOOLS_PHONE = 'cedcba9876543210'.freeze
  let(:tmp) { Dir.mktmpdir('dm-tools') }
  let(:tab) { { 'REMOTE_ADDR' => '192.168.1.60', 'HTTP_COOKIE' => "crimson_device_id=#{TOOLS_TAB}" } }
  let(:phone) { { 'REMOTE_ADDR' => '192.168.1.50', 'HTTP_COOKIE' => "crimson_device_id=#{TOOLS_PHONE}" } }
  let(:es) { Encounter.state }

  before do
    header 'Host', '192.168.1.10:4567'
    DeviceRegistry.instance_variable_set(:@instance, DeviceRegistry.new(File.join(tmp, 'devices.json')))
    DiceColors.instance_variable_set(:@instance, DiceColors.new(File.join(tmp, 'dice_colors.json')))
    PlayerRequests.instance = PlayerRequests.new
    CheckRequests.instance = CheckRequests.new
    ActionFlows.instance = ActionFlows.new
    TurnUndo.reset!
    Conditions.store = Conditions::Store.new({}, data_path: File.join(tmp, 'conditions.json'))
    Atlas.state = Atlas::State.new({}, data_path: File.join(tmp, 'atlas.json'))
    Encounter.state = Encounter::State.new({}, data_path: File.join(tmp, 'encounter.json'),
                                               creature_lookup: ->(id) { Creatures.lookup(id) })
    es.add_combatant('2003')
    es.reconcile_pcs(Creatures.player_controlled.map { |c| c[:id] })
    es.start_combat
    es.set_phase('combat')
    DeviceRegistry.instance.touch(TOOLS_TAB)
    DeviceRegistry.instance.assign_dm(TOOLS_TAB)
    DeviceRegistry.instance.touch(TOOLS_PHONE)
    DeviceRegistry.instance.assign_character(TOOLS_PHONE, 3)
  end

  after do
    DeviceRegistry.reset!
    DiceColors.reset!
    TurnUndo.reset!
    FileUtils.remove_entry(tmp) if File.exist?(tmp)
  end

  def wolf = es.combatants.find { |c| c[:creature_id].to_s == '2003' }
  def lira = es.combatants.find { |c| c[:creature_id].to_s == '3' }
  def conditions(c) = Conditions.store.instance_for(c[:creature_id])

  def get_json(path, env)
    get path, {}, env
    [last_response.status, JSON.parse(last_response.body)]
  end

  def post_json(path, body, env)
    post path, JSON.generate(body), env.merge('CONTENT_TYPE' => 'application/json')
    [last_response.status, JSON.parse(last_response.body)]
  end

  def turn_of(combatant)
    es.set_acting_combatant(combatant[:id])
    es.begin_turn_for(combatant[:id])
  end

  describe 'Adjust' do
    before { turn_of(lira) }

    def fields(c, env = tab) = get_json("/api/dm/adjust/#{c[:id]}", env)[1]['fields'].to_h { |f| [f['key'], f] }
    def set(c, values, env = tab) = post_json("/api/dm/adjust/#{c[:id]}", { values: values }, env)

    it 'offers what the creature has now: damage by Severity, Mana, Combat Pool, Main Actions, bleeding, magic toxicity' do
      f = fields(lira)
      expect(f.keys).to eq(%w[minor moderate major mana pool main_actions bleeding toxicity])
      max = Creatures.lookup(lira[:creature_id]).max_mana
      expect(f['mana']).to include('label' => 'Mana', 'value' => max, 'max' => max)
      expect(f['pool']).to include('value' => es.get_combat_pool(lira[:id]), 'max' => es.get_combat_pool(lira[:id]))
      expect(f['main_actions']).to include('value' => es.main_actions_remaining(lira[:id]), 'max' => nil)
      expect(f['minor']).to include('label' => 'Minor damage', 'value' => 0)
    end

    it 'offers the Main Actions only of the creature whose turn is under way' do
      expect(fields(wolf).keys).not_to include('main_actions')
      expect(set(wolf, { main_actions: 1 })[0]).to eq(422)
    end

    it 'sets each of them as written' do
      max = Creatures.lookup(lira[:creature_id]).max_mana
      expect(set(lira, { minor: 3, moderate: 2, major: 1, mana: 1, pool: 2, main_actions: 1, bleeding: 4, toxicity: 5 })[0]).to eq(200)
      state = conditions(lira).state
      expect(state.hp_damage).to eq(minor: 3, moderate: 2, major: 1)
      expect(state.mana_spent).to eq(max - 1)
      expect(state.magic_toxicity).to eq(5)
      expect(state.afflictions['bleeding']).to include(potency: 4)
      expect(es.combat_pool_remaining(lira[:id])).to eq(2)
      expect(es.main_actions_remaining(lira[:id])).to eq(1)
      row = get_json('/api/initiative', tab)[1]['order'].find { |r| r['combatant_id'] == lira[:id] }
      expect(row['hp']['current']).to eq(row['hp']['max'] - 6)
      expect(row['conditions']).to include('Bleeding: 4')
    end

    it 'holds Mana and the Combat Pool to what the creature has, and clears what is set to 0' do
      set(lira, { minor: 4, bleeding: 3 })
      set(lira, { mana: 9_999, pool: 9_999, minor: 0, bleeding: 0 })
      state = conditions(lira).state
      expect(state.mana_spent).to eq(0)
      expect(es.combat_pool_remaining(lira[:id])).to eq(es.get_combat_pool(lira[:id]))
      expect(state.hp_damage).to eq({})
      expect(state.afflictions).not_to have_key('bleeding')
    end

    it 'changes the Potency of bleeding the creature already has, keeping its save where it was due' do
      conditions(lira).inflict_affliction('bleeding', inflicter_tier: 3, delta: 2, current_round: 7)
      due = conditions(lira).state.afflictions['bleeding'][:next_resolution_round]
      set(lira, { bleeding: 6 })
      expect(conditions(lira).state.afflictions['bleeding']).to include(potency: 6, inflicting_tier: 3, next_resolution_round: due)
    end

    it 'changes nothing when one value cannot be set' do
      status, body = set(lira, { minor: 5, mana: -1 })
      expect(status).to eq(422)
      expect(body['error']).to eq('mana: cannot be set to that')
      expect(conditions(lira).state.hp_damage).to eq({})
      expect(set(lira, { minor: 'lots' })[0]).to eq(422)
      expect(set(lira, { hp: 3 })[0]).to eq(422)
      expect(set(lira, {})[0]).to eq(400)
    end

    it 'ends the channels of a creature it leaves dead' do
      es.send(:begin_concentration, lira[:id], spell_name: 'Standard Spiritual Weapon', source: 'x', spell_tier: 2,
              cast_skill: 'invocation', mode: 'auto', reservoir_reset: 'persistent', initial_reservoir: 0)
      set(lira, { major: 10_000 })
      expect(es.creature_dead?(lira[:id])).to be true
      expect(lira[:concentration]).to be_empty
    end

    it 'is saved' do
      set(lira, { minor: 3, pool: 2 })
      saved = JSON.parse(File.read(File.join(tmp, 'conditions.json')))
      expect(saved.dig('creatures', lira[:creature_id].to_s, 'hp_damage')).to eq('minor' => 3)
      expect(JSON.parse(File.read(File.join(tmp, 'encounter.json')))['combatants'].find { |c| c['id'] == lira[:id] })
        .to include('combat_pool_spent' => es.get_combat_pool(lira[:id]) - 2)
    end

    it 'is the DM\'s alone' do
      expect(get_json("/api/dm/adjust/#{lira[:id]}", phone)[0]).to eq(403)
      expect(set(lira, { minor: 3 }, phone)[0]).to eq(403)
      expect(conditions(lira).state.hp_damage).to eq({})
      expect(get_json('/api/dm/adjust/999', tab)[0]).to eq(404)
    end

    it 'sets the same from the DM\'s page' do
      header 'Host', 'localhost'
      post '/encounter/set_resource', { combatant_id: lira[:id], field: 'bleeding', value: 2 }, 'REMOTE_ADDR' => '127.0.0.1'
      post '/encounter/set_resource', { combatant_id: lira[:id], field: 'main_actions', value: 0 }, 'REMOTE_ADDR' => '127.0.0.1'
      expect(conditions(lira).state.afflictions['bleeding']).to include(potency: 2)
      expect(es.main_actions_remaining(lira[:id])).to eq(0)
    end
  end

  describe 'Back a Turn' do
    def back_turn = get_json('/api/initiative', tab)[1]['dm']['back_turn']
    def back!(env = tab) = post_json('/api/dm/back_turn', {}, env)

    # Ends the acting creature's turn the way its own device does.
    def end_turn!
      acting = es.acting_combatant_id
      env = acting == lira[:id] ? phone : tab
      key = get_json('/api/initiative', env)[1]['options'].find { |o| o['kind'] == 'end_turn' }['key']
      expect(post_json('/api/turn/requests', { key: key }, env)[0]).to eq(200)
    end

    # A turn with no save due starts by itself (server_flows.rb auto_start_turn!).
    def start!
      post_json('/api/dm/start_turn', {}, tab)
      expect(es.turn_started?(es.acting_combatant_id)).to be(true)
    end

    # What a turn leaves of its creature.
    def left(id) = [es.combat_pool_remaining(id), es.main_actions_remaining(id), es.turn_started?(id), es.round_label, es.time_tick]

    before do
      post_json('/api/dm/roll_all_initiative', {}, tab)
      post_json('/api/dm/start_first_turn', {}, tab)
      start!
    end

    it 'has nothing to go back to before a turn has ended' do
      expect(back_turn).to be_nil
      expect(back!).to eq([409, { 'ok' => false, 'error' => 'no turn to go back to' }])
    end

    def next_after(id)
      order = es.acting_combatants.map { |c| c[:id] }
      order[order.index(id) + 1]
    end

    def held(id) = es.combatant(id)[:concentration].map { |e| e[:spell_name] }
    def clock = [es.round_label, es.elapsed_time_ticks, Chronicle.store.timestamp]

    it 'takes the End Turn back whole while nothing has happened since' do
      first = es.acting_combatant_id
      es.spend_combat_pool(first, 5)
      es.spend_main_action(first)
      conditions(es.combatant(first)).set_hit_point_damage(:minor, 4)
      # Not channeled this turn: the End Turn ends it.
      es.begin_concentration(first, spell_name: 'Bless', source: 'x', spell_tier: 1, cast_skill: 'invocation',
                                    mode: 'reservoir', reservoir_reset: 'per_turn')
      es.send(:combatant_for, first)[:concentration].each { |e| e[:channeled_this_turn] = false }
      before = left(first)
      second = next_after(first)
      waiting = left(second)

      end_turn!
      expect(es.acting_combatant_id).to eq(second)
      expect(held(first)).to be_empty
      expect(back_turn).to eq('combatant_id' => first, 'name' => Sinatra::Application.new!.send(:tracker_name, es.combatant(first)))
      # Screens being read is not something happening.
      get_json('/api/initiative', phone)
      header 'Host', 'localhost'
      get '/encounter', {}, 'REMOTE_ADDR' => '127.0.0.1'
      expect(last_response.status).to eq(200)
      header 'Host', '192.168.1.10:4567'

      expect(back!).to eq([200, { 'ok' => true }])
      expect(es.acting_combatant_id).to eq(first)
      expect(left(first)).to eq(before)
      expect(held(first)).to eq(['Bless'])
      expect(conditions(es.combatant(first)).state.hp_damage).to eq(minor: 4)
      expect(left(second)).to eq(waiting)
      expect(es.turn_returns).to be_empty
      expect(back_turn).to be_nil
      # The turn goes on: its creature has its actions again.
      expect(get_json('/api/initiative', tab)[1]).to include('awaiting_start' => false, 'acting_combatant_id' => first)
    end

    it 'takes back the end of a Round: the clock and the Round are what they were' do
      order = es.acting_combatants.map { |c| c[:id] }
      (order.size - 1).times do
        end_turn!
        start!
      end
      expect(es.acting_combatant_id).to eq(order.last)
      was = clock
      end_turn!
      expect(clock).not_to eq(was)
      back!
      expect([es.acting_combatant_id, clock]).to eq([order.last, was])
    end

    it 'takes back an End Turn that left its creature dead' do
      first = es.acting_combatant_id
      dying = conditions(es.combatant(first))
      # What ending the turn does to it (a Zone it stands in, say).
      allow(es).to receive(:advance_turn).and_wrap_original do |ending|
        ending.call.tap { dying.set_hit_point_damage(:major, 10_000) }
      end
      end_turn!
      expect(es.creature_dead?(first)).to be true
      expect(back_turn['combatant_id']).to eq(first)
      expect(back!).to eq([200, { 'ok' => true }])
      expect([es.acting_combatant_id, es.creature_dead?(first)]).to eq([first, false])
      expect(conditions(es.combatant(first)).state.hp_damage).to eq({})

      # Dead by something else since: no turn to give it.
      allow(es).to receive(:advance_turn).and_call_original
      end_turn!
      start!
      conditions(es.combatant(first)).set_hit_point_damage(:major, 10_000)
      expect(back_turn).to be_nil
      expect(back!.first).to eq(409)
    end

    it 'gives the turn back and undoes nothing once something has happened since' do
      first = es.acting_combatant_id
      es.spend_combat_pool(first, 5)
      es.spend_main_action(first)
      stood = [es.combat_pool_remaining(first), es.main_actions_remaining(first)]
      second = next_after(first)
      end_turn!
      start!
      es.spend_combat_pool(second, 3)
      conditions(es.combatant(first)).set_hit_point_damage(:minor, 9)
      conditions(es.combatant(second)).inflict_affliction('bleeding', inflicter_tier: 1, delta: 2)
      under_way = left(second)
      time = clock

      expect(back!).to eq([200, { 'ok' => true }])
      expect(get_json('/api/initiative', tab)[1]).to include('awaiting_start' => false, 'acting_combatant_id' => first)
      # As it stands: nothing is refilled.
      expect([es.combat_pool_remaining(first), es.main_actions_remaining(first)]).to eq(stood)
      expect(conditions(es.combatant(first)).state.hp_damage).to eq(minor: 9)
      expect(conditions(es.combatant(second)).state.afflictions).to have_key('bleeding')
      expect(left(second)).to eq(under_way)
      expect(clock).to eq(time)

      # Ending it again returns to the turn that was under way, as it was left.
      end_turn!
      expect(get_json('/api/initiative', tab)[1]).to include('awaiting_start' => false, 'acting_combatant_id' => second)
      expect(left(second)).to eq(under_way)
      expect(clock).to eq(time)
      expect(back_turn['combatant_id']).to eq(first)
    end

    it 'goes back one End Turn a press, and End Turn comes forward again' do
      first = es.acting_combatant_id
      end_turn!
      start!
      second = es.acting_combatant_id
      end_turn!
      expect(back_turn['combatant_id']).to eq(second)
      back!
      expect(es.acting_combatant_id).to eq(second)
      expect(back_turn['combatant_id']).to eq(first)
      back!
      expect(es.acting_combatant_id).to eq(first)
      expect(back_turn).to be_nil
      end_turn!
      expect([es.acting_combatant_id, es.turn_started?(second)]).to eq([second, true])
    end

    it 'takes back an Automate Turn: the turn waits to be started again' do
      # Only a turn with a save due waits to be started, and so can be automated.
      nxt = es.combatant(next_after(es.acting_combatant_id))
      Conditions.store.instance_for(nxt[:creature_id])
                .inflict_affliction('bleeding', inflicter_tier: 1, delta: 3, current_round: es.current_abs_round - 1)
      end_turn!
      automated = es.acting_combatant_id
      expect(post_json('/api/dm/automate_turn', {}, tab)[0]).to eq(200)
      expect(es.acting_combatant_id).not_to eq(automated)
      back!
      expect(es.acting_combatant_id).to eq(automated)
      expect(get_json('/api/initiative', tab)[1]).to include('awaiting_start' => true)
    end

    it 'leaves the action in progress and the Tokens as they are; what who was up had asked is asked again' do
      map = Atlas.state.add_map(name: 'Field')
      token = Atlas.state.place_token(map_id: map, creature_id: wolf[:creature_id], x: 1, y: 1)
      turn_of(lira)
      end_turn!
      turn_of(wolf)
      Atlas.state.move_token(token, 5, 5)
      bite = get_json('/api/initiative', tab)[1]['options'].find { |o| o['kind'] == 'attack' && !o['disabled'] }
      post_json('/api/turn/requests', { key: bite['key'], dice: bite['dice'].first['dice'], target_id: lira[:id] }, tab)
      flow = ActionFlows.instance.active.last
      expect(flow).not_to be_nil
      key = PlayerRequests.turn_key(es, wolf[:id])
      PlayerRequests.instance.add(combatant_id: wolf[:id], turn_key: key, key: 'move', label: 'Move')

      expect(back!).to eq([200, { 'ok' => true }])
      expect(es.acting_combatant_id).to eq(lira[:id])
      expect(flow).to be_active
      expect(Atlas.state.get_token(token)).to include(x: 5, y: 5)
      expect(PlayerRequests.instance.for_turn(wolf[:id], key)).to be_empty
    end

    it 'keeps no more turns than Turns Kept' do
      allow(Encounter::Config).to receive(:turns_kept).and_return(2)
      3.times do
        end_turn!
        start!
      end
      expect([es.ended_turns.size, TurnUndo.stack.size]).to eq([2, 2])
    end

    it 'forgets the turns of a Combat that has ended' do
      end_turn!
      expect(back_turn).not_to be_nil
      es.end_combat
      expect(back_turn).to be_nil
      es.start_combat
      expect(back!.first).to eq(409)
    end

    it 'is the DM\'s alone, and on the DM\'s page too' do
      first = es.acting_combatant_id
      end_turn!
      expect(back!(phone)[0]).to eq(403)
      expect(es.acting_combatant_id).not_to eq(first)
      header 'Host', 'localhost'
      get '/encounter', {}, 'REMOTE_ADDR' => '127.0.0.1'
      # One press: it asks nothing first.
      expect(last_response.body).to include('<form method="post" action="/encounter/back_turn" class="encounter-next-turn">')
      post '/encounter/back_turn', {}, 'REMOTE_ADDR' => '127.0.0.1'
      expect(es.acting_combatant_id).to eq(first)
    end
  end
end
