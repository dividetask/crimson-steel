require 'spec_helper'
require 'rack/test'
require 'tmpdir'
require 'json'
require_relative '../app'

# No aggressive actions on the phone (docs/project/android_app.md → Actions;
# encounter_design.md → No aggressive actions).
RSpec.describe 'A lulled Character on the phone', type: :request do
  include Rack::Test::Methods
  def app = Sinatra::Application

  LULLED_PHONE_REASON = 'lulled: no aggressive actions'.freeze

  let(:tmp) { Dir.mktmpdir('lull-phone') }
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
    mine_id = pc[:id].to_s
    allow(CreatureSheet).to receive(:spells).and_wrap_original do |original, acc, *rest|
      known = original.call(acc, *rest)
      acc.respond_to?(:id) && acc.id.to_s == mine_id ? known + [{ tier: 0, names: ['Fire Dart', 'Fleeting Calm'] }] : known
    end
    allow_any_instance_of(Sinatra::Application).to receive(:roll_inputs_for).and_return(dice_cap: 6, competency_modifier: nil)
    get '/api/hello', {}, player_env
    DeviceRegistry.instance.assign_character(rack_mock_session.cookie_jar['crimson_device_id'], pc[:id])
    es.reconcile_pcs(Creatures.player_controlled.map { |c| c[:id] })
    es.start_combat
    es.set_phase('combat')
    @mine = es.combatants.find { |c| c[:creature_id].to_s == pc[:id].to_s }
    @other = es.combatants.find { |c| c[:id] != @mine[:id] }
    es.set_acting_combatant(@mine[:id])
    es.begin_turn_for(@mine[:id])
  end

  after do
    DeviceRegistry.reset!
    DiceColors.reset!
    FileUtils.remove_entry(tmp) if File.exist?(tmp)
  end

  def options
    get '/api/initiative', {}, player_env
    JSON.parse(last_response.body)['options']
  end

  it 'has its attacks and aggressive Spells held back, with the reason' do
    free = options
    expect(free.select { |o| o['kind'] == 'attack' }).not_to be_empty
    expect(free.find { |o| o['key'] == 'cast:Fire Dart' }['disabled']).to be(false)

    es.add_condition(@mine[:id], 'lulled', turns: 2)
    held = options
    held.select { |o| o['kind'] == 'attack' }.each do |o|
      expect(o).to include('disabled' => true, 'disabled_reason' => LULLED_PHONE_REASON)
    end
    expect(held.find { |o| o['key'] == 'cast:Fire Dart' }).to include('disabled' => true, 'disabled_reason' => LULLED_PHONE_REASON)
    expect(held.find { |o| o['key'] == 'cast:Fleeting Calm' }['disabled']).to be(false)
    expect(held.find { |o| o['key'] == 'move' }['disabled']).to be(false)
  end

  it 'has nothing but a Move while nauseated, on the phone and the DM page' do
    es.add_condition(@mine[:id], 'nauseated')
    open_keys = options.reject { |o| o['disabled'] }.map { |o| o['key'] }
    expect(open_keys.grep_v(/\Aactive:/)).to contain_exactly('move', 'end_turn')
    get '/encounter', {}, { 'REMOTE_ADDR' => '127.0.0.1' }
    expect(last_response.status).to eq(200)
    panel = last_response.body[/<section class="turn-action".*?<\/section>/m]
    expect(panel).to include('>Move<')
    expect(panel).not_to match(/>\s*(Attack|Cast|Item|Draw [^<]*|Sheathe[^<]*)\s*</)
    expect(panel).not_to include('ta-special-opt')
  end

  it 'is refused when it asks for one anyway' do
    es.add_condition(@mine[:id], 'lulled', turns: 2)
    post '/api/turn/requests', JSON.generate(key: 'cast:Fire Dart', dice: 4, target_id: @other[:id]),
         player_env.merge('CONTENT_TYPE' => 'application/json')
    expect(last_response.status).to eq(422)
    expect(JSON.parse(last_response.body)['error']).to eq(LULLED_PHONE_REASON)
  end
end
