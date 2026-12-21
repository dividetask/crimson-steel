require 'spec_helper'
require 'rack/test'
require 'tmpdir'
require 'json'
require_relative '../app'

# encounter_design.md → Move: a Five-Foot Step is a Free Action of one square, once
# per turn, only on a turn with no Move.
RSpec.describe 'Five-Foot Step', type: :request do
  include Rack::Test::Methods
  def app = Sinatra::Application

  let(:tmp) { Dir.mktmpdir('five-foot-step') }
  let(:pc)  { Creatures.player_controlled.first }
  let(:player_env) { { 'REMOTE_ADDR' => '192.168.1.50' } }
  let(:es) { Encounter.state }

  before do
    header 'Host', '192.168.1.10:4567'
    DeviceRegistry.instance_variable_set(:@instance, DeviceRegistry.new(File.join(tmp, 'devices.json')))
    PlayerRequests.instance = PlayerRequests.new
    DiceColors.instance_variable_set(:@instance, DiceColors.new(File.join(tmp, 'dice_colors.json')))
    ActionFlows.instance = ActionFlows.new
    Conditions.store = Conditions::Store.new({}, data_path: File.join(tmp, 'conditions.json'))
    Atlas.state = Atlas::State.new({}, data_path: File.join(tmp, 'atlas.json'))
    Encounter.state = Encounter::State.new({}, data_path: File.join(tmp, 'encounter.json'),
                                               creature_lookup: ->(id) { Creatures.lookup(id) })
    get '/api/hello', {}, player_env
    DeviceRegistry.instance.assign_character(rack_mock_session.cookie_jar['crimson_device_id'], pc[:id])
    es.reconcile_pcs(Creatures.player_controlled.map { |c| c[:id] })
    es.start_combat
    es.set_phase('combat')
    @mine = es.combatants.find { |c| c[:creature_id].to_s == pc[:id].to_s }
    es.set_acting_combatant(@mine[:id])
    es.begin_turn_for(@mine[:id])
  end

  after do
    DeviceRegistry.reset!
    DiceColors.reset!
    FileUtils.remove_entry(tmp) if File.exist?(tmp)
  end

  def option(key)
    get '/api/initiative', {}, player_env
    JSON.parse(last_response.body)['options'].find { |o| o['key'] == key }
  end

  def step
    post '/api/turn/requests', JSON.generate(key: 'five_foot_step'), player_env.merge('CONTENT_TYPE' => 'application/json')
    [last_response.status, JSON.parse(last_response.body)]
  end

  it 'is a Free Action that costs nothing and spends no Main Action, then bars a Move this turn' do
    pool = es.combat_pool_remaining(@mine[:id])
    main = es.main_actions_remaining(@mine[:id])
    expect(option('five_foot_step')).to include('category' => 'free', 'pool_cost' => 0, 'disabled' => false)
    expect(step.first).to eq(200)
    expect([es.combat_pool_remaining(@mine[:id]), es.main_actions_remaining(@mine[:id])]).to eq([pool, main])
    expect(option('five_foot_step')).to include('disabled' => true, 'disabled_reason' => 'already taken this turn')
    expect(option('move')).to include('disabled' => true, 'disabled_reason' => 'you took a Five-Foot Step this turn')
    expect(es.apply_move(@mine[:id])).to include(ok: false)
  end

  it 'is not offered after a Move, and comes back the next turn' do
    es.apply_move(@mine[:id])
    expect(option('five_foot_step')).to include('disabled' => true, 'disabled_reason' => 'you moved this turn')
    expect(step.first).to eq(422)
    es.begin_turn_for(@mine[:id])
    expect(option('five_foot_step')['disabled']).to be(false)
  end

  it 'is closed while the Creature cannot move' do
    es.add_condition(@mine[:id], 'held')
    expect(option('five_foot_step')).to include('disabled' => true, 'disabled_reason' => 'you cannot move')
  end
end
