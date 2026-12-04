require 'spec_helper'
require 'rack/test'
require 'tmpdir'
require 'json'
require_relative '../app'

# Break Free on the DM's turn panel and from the phone
# (docs/common/ui/turn_action_stub.md → Break Free, docs/project/action_flow.md).
RSpec.describe 'Break Free requests', type: :request do
  include Rack::Test::Methods
  def app = Sinatra::Application

  let(:tmp) { Dir.mktmpdir('break-free') }
  let(:pc)  { Creatures.player_controlled.first }
  let(:player_env) { { 'REMOTE_ADDR' => '192.168.1.50' } }
  let(:dm_env) { { 'REMOTE_ADDR' => '127.0.0.1' } }
  let(:es) { Encounter.state }
  let(:inst) { Conditions.store.instance_for(@mine[:creature_id]) }

  before do
    header 'Host', '192.168.1.10:4567'
    DeviceRegistry.instance_variable_set(:@instance, DeviceRegistry.new(File.join(tmp, 'devices.json')))
    PlayerRequests.instance = PlayerRequests.new
    DiceColors.instance_variable_set(:@instance, DiceColors.new(File.join(tmp, 'dice_colors.json')))
    ActionFlows.instance = ActionFlows.new
    Conditions.store = Conditions::Store.new({}, data_path: File.join(tmp, 'conditions.json'))
    Encounter.state = Encounter::State.new(
      {}, data_path: File.join(tmp, 'encounter.json'), creature_lookup: ->(id) { Creatures.lookup(id) }
    )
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

  def lay(name) = es.add_condition(@mine[:id], name)
  def names = inst.active_conditions.map { |c| c[:name] }

  def options
    get '/api/initiative', {}, player_env
    JSON.parse(last_response.body)['options']
  end

  def ask(key)
    post '/api/turn/requests', JSON.generate(key: key), player_env.merge('CONTENT_TYPE' => 'application/json')
    JSON.parse(last_response.body)
  end

  def panel
    get '/encounter', {}, dm_env
    last_response.body[%r{<section class="turn-action".*?</section>}m]
  end

  def break_free(successes, env = dm_env)
    post '/encounter/break_free', JSON.generate(combatant_id: @mine[:id], successes: successes),
         env.merge('CONTENT_TYPE' => 'application/json')
    last_response
  end

  describe 'on the DM’s turn panel' do
    it 'is not offered to a Combatant that carries no such Condition' do
      expect(panel).not_to include('data-ta-action="break_free"')
      expect(panel).to include('data-ta-action="move"')
    end

    it 'is a Main Action beside the others while held, with no Move' do
      lay('held')
      html = panel
      expect(html).to include('data-ta-action="break_free">Break Free (Held)</button>', 'data-ta-action="attack"')
      expect(html).not_to include('data-ta-action="move"')
      expect(html).to match(/class="ta-break-free" data-combatant-id="#{@mine[:id]}"\s+data-condition="Held"\s+data-needs="1">/)
    end

    it 'is the only action, with End Turn, while pinned' do
      lay('pinned')
      html = panel
      expect(html).to include('Break Free (Pinned)', 'data-ta-action="end_turn"', 'data-leaves="Held"')
      expect(html).not_to include('data-ta-action="attack"', 'data-ta-action="move"', 'data-ta-action="cast"', 'ta-special-opt')
    end

    it 'rolls Athletics with the Creature’s own penalties on that check' do
      lay('held')
      get '/encounter/break_free_check', { combatant_id: @mine[:id] }, dm_env
      expect(last_response.status).to eq(200)
      expect(last_response.body).to include('Athletics check', 'btn-roll-all')
      cfg = JSON.parse(last_response.body[/data-config='([^']*)'/, 1])
      expect(cfg['bonus_penalty_list']).to include(['Circumstance', -2])
      expect(last_response.body).to include(%(data-roll-id="break-free-#{@mine[:id]}"), 'data-side="supporting"')
    end

    it 'has no roll for a Combatant with nothing to break free of' do
      get '/encounter/break_free_check', { combatant_id: @mine[:id] }, dm_env
      expect(last_response.status).to eq(404)
    end

    it 'applies the Successes sent and saves the Conditions' do
      lay('pinned')
      expect(JSON.parse(break_free(0).body)).to include('ok' => true, 'freed' => false)
      expect(names).to eq(['pinned'])
      expect(JSON.parse(break_free(1).body)).to include('ok' => true, 'freed' => true, 'leaves' => 'held')
      expect(names).to eq(['held'])
      expect(es.main_actions_remaining(@mine[:id])).to eq(0)
      expect(File.exist?(File.join(tmp, 'conditions.json'))).to be(true)
    end

    it 'refuses a player' do
      lay('held')
      expect(break_free(1, player_env).status).to eq(403)
      get '/encounter/break_free_check', { combatant_id: @mine[:id] }, player_env
      expect(last_response.status).to eq(403)
      expect(names).to eq(['held'])
    end
  end

  describe 'on the phone' do
    it 'is not an option without such a Condition' do
      expect(options.map { |o| o['key'] }).not_to include('break_free')
    end

    it 'comes first while held, and Move is refused' do
      lay('held')
      opts = options
      expect(opts.first).to include('key' => 'break_free', 'label' => 'Break Free (Held)', 'category' => 'main',
                                    'disabled' => false,
                                    'detail' => 'Athletics check, rolled by the DM: 1 Success frees you.')
      expect(opts.find { |o| o['key'] == 'move' }).to include('disabled' => true, 'disabled_reason' => 'you cannot move')
      expect(opts.find { |o| o['kind'] == 'attack' }['disabled']).to be(false)
      expect(ask('move')['error']).to eq('you cannot move')
    end

    it 'is the only thing left besides End Turn while pinned' do
      lay('pinned')
      opts = options
      expect(opts.first['detail']).to eq('Athletics check, rolled by the DM: 1 Success leaves you held.')
      open = opts.reject { |o| o['disabled'] }.map { |o| o['key'] }
      expect(open).to eq(%w[break_free end_turn])
      expect(opts.find { |o| o['kind'] == 'attack' }['disabled_reason']).to eq('pinned: break free first')
    end

    it 'asks the DM, whose approval opens the roll' do
      lay('held')
      expect(ask('break_free')['requests'].map { |r| r['label'] }).to eq(['Break Free (Held)'])
      expect(panel).to include('Approve (roll Athletics)')
      id = PlayerRequests.instance.for_turn(@mine[:id], PlayerRequests.turn_key(es, @mine[:id])).first['id']
      header 'Host', 'localhost'
      post "/encounter/player_requests/#{id}/apply", {}, dm_env
      expect(last_response.status).to eq(302)
      expect(last_response.headers['Location']).to end_with('/encounter#break-free')
      expect(PlayerRequests.instance.for_turn(@mine[:id], PlayerRequests.turn_key(es, @mine[:id]))).to be_empty
      expect(names).to eq(['held']) # nothing is rolled until the DM rolls it
    end
  end
end
