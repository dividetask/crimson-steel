require 'spec_helper'
require 'rack/test'
require 'tmpdir'
require 'json'
require 'cgi'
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

  def ask(key, dice: nil)
    post '/api/turn/requests', JSON.generate({ key: key, dice: dice }.compact),
         player_env.merge('CONTENT_TYPE' => 'application/json')
    JSON.parse(last_response.body)
  end

  let(:minimum) { Encounter::Config.main_action_minimum }
  def pool = es.combat_pool_remaining(@mine[:id])

  def builder
    get '/encounter/break_free_builder', { combatant_id: @mine[:id] }, dm_env
    return nil unless last_response.status == 200
    JSON.parse(CGI.unescapeHTML(last_response.body.match(/data-builder="([^"]*)"/)[1]))
  end

  def dice_options(blob) = blob['steps'].find { |st| st['key'] == 'dice' }['options']

  def panel
    get '/encounter', {}, dm_env
    last_response.body[%r{<section class="turn-action".*?</section>}m]
  end

  def break_free(successes, env = dm_env, dice: minimum, **more)
    post '/encounter/break_free', JSON.generate({ combatant_id: @mine[:id], successes: successes, dice: dice }.merge(more)),
         env.merge('CONTENT_TYPE' => 'application/json')
    last_response
  end

  def dm_post(path, body = nil)
    header 'Host', 'localhost'
    if body
      post path, JSON.generate(body), dm_env.merge('CONTENT_TYPE' => 'application/json')
    else
      post path, {}, dm_env
    end
    header 'Host', '192.168.1.10:4567'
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
      expect(html).to match(/class="ta-break-free" data-combatant-id="#{@mine[:id]}"\s+data-condition="Held"\s+data-label="Break Free \(Held\)"\s+data-needs="2">/)
    end

    it 'is the only action, with End Turn, while pinned' do
      lay('pinned')
      html = panel
      expect(html).to include('Break Free (Pinned)', 'data-ta-action="end_turn"', 'data-leaves="Held"')
      expect(html).not_to include('data-ta-action="attack"', 'data-ta-action="move"', 'data-ta-action="cast"', 'ta-special-opt')
    end

    it 'rolls the better of Athletics and Acrobatics, each with the Creature’s own penalties but held’s' do
      lay('held')
      expect(app.new!.break_free_roll(@mine)[:bonus_penalty_list]).not_to include(['Circumstance', -2])
      lay('partially_frozen')
      allow(Encounter.state).to receive(:break_free_condition).and_return({ name: 'held' })
      expect(app.new!.break_free_roll(@mine)[:skill]).to eq('acrobatics')
      blob = builder
      expect(last_response.body).to include('Acrobatics check', 'btn-roll-all')
      roll = blob['rolls'].first
      expect(roll).to include('id' => 'break_free', 'side' => 'supporting', 'roll_name' => 'Acrobatics check')
      expect(roll['bonus_penalty_list']).to include(['Circumstance', -2])
    end

    it 'rolls a plain Strength check for a Condition that names one (partially_frozen)' do
      lay('partially_frozen')
      roll = app.new!.break_free_roll(@mine)
      expect(roll).to include(id: 'break_free', skill: 'str', roll_name: 'Str check', ranks: 0)
      expect(builder['steps'].first['header_options'].first['label']).to eq('Str check')
    end

    it 'asks how many dice: the Main Action Minimum up to the Athletics Dice Cap' do
      lay('held')
      blob = builder
      cap = blob['break_free']['dice_cap']
      expect(cap).to be >= minimum
      expect(dice_options(blob).map { |o| o['value'] }).to eq((minimum..cap).to_a)
      expect(dice_options(blob).map { |o| o['disabled'] }.uniq).to eq([false])
      # The quick pick rolls the most dice the Combat Pool pays for.
      expect(blob['steps'].first['header_options'].first).to include('label' => 'Athletics', 'value' => [cap, pool].min)
    end

    it 'closes the counts the Combat Pool cannot pay' do
      lay('held')
      es.spend_combat_pool(@mine[:id], pool - minimum)
      open = dice_options(builder).reject { |o| o['disabled'] }.map { |o| o['value'] }
      expect(open).to eq([minimum])
    end

    it 'has no roll for a Combatant with nothing to break free of' do
      expect(builder).to be_nil
      expect(last_response.status).to eq(404)
    end

    it 'applies the Successes sent, spends the dice and saves the Conditions' do
      lay('pinned')
      before = pool
      expect(JSON.parse(break_free(1).body)).to include('ok' => true, 'freed' => false, 'pool_spent' => minimum)
      expect(names).to eq(['pinned'])
      expect(JSON.parse(break_free(2, dice: minimum + 1).body))
        .to include('ok' => true, 'freed' => true, 'leaves' => 'held', 'pool_spent' => minimum + 1)
      expect(names).to eq(['held'])
      expect(pool).to eq(before - minimum - (minimum + 1))
      expect(es.main_actions_remaining(@mine[:id])).to eq(0)
      expect(File.exist?(File.join(tmp, 'conditions.json'))).to be(true)
    end

    it 'spends the Combat Pool figure the DM entered' do
      lay('held')
      before = pool
      expect(JSON.parse(break_free(1, pool: 1).body)).to include('ok' => true, 'pool_spent' => 1)
      expect(pool).to eq(before - 1)
    end

    it 'refuses more dice than the Dice Cap, and dice the Combat Pool cannot pay' do
      lay('held')
      cap = builder['break_free']['dice_cap']
      res = break_free(3, dice: cap + 1)
      expect(res.status).to eq(400)
      expect(JSON.parse(res.body)['error']).to eq("Break Free cannot roll more than the Dice Cap (#{cap})")
      es.spend_combat_pool(@mine[:id], pool - 1)
      expect(JSON.parse(break_free(3).body)).to include('ok' => false, 'error' => 'not enough Combat Pool')
      expect(names).to eq(['held'])
      expect(es.main_actions_remaining(@mine[:id])).to eq(2)
    end

    it 'refuses a player' do
      lay('held')
      expect(break_free(1, player_env).status).to eq(403)
      get '/encounter/break_free_builder', { combatant_id: @mine[:id] }, player_env
      expect(last_response.status).to eq(403)
      expect(names).to eq(['held'])
    end
  end

  # A Spell's `target_escape_save` with a full turn action (Blinding Flash).
  describe 'Save Again' do
    let(:escape) { { 'action' => 'full turn', 'attribute' => 'dex', 'on_success' => 'step_down' } }
    def lay_escape(name) = inst.apply_named_effect(name, source_id: "encounter:cast:Blinding Flash:#{name}", metadata: { 'escape' => escape })

    it 'is offered as a save, rolled at the Dice Cap with no Combat Pool' do
      lay_escape('blind')
      expect(panel).to include('data-ta-action="break_free">Save Again (Blind)</button>', 'data-save="1"')
      blob = builder
      expect(blob['rolls'].first).to include('roll_name' => 'Dexterity save')
      expect(blob['break_free']).to include('save' => true, 'minimum' => 0, 'leaves' => 'clouded_vision')
      expect(dice_options(blob).map { |o| o['value'] }).to eq([blob['break_free']['dice_cap']])
    end

    it 'steps the Condition down on a made save, takes the whole turn and spends no Combat Pool' do
      lay_escape('blind')
      before = pool
      expect(JSON.parse(break_free(2).body)).to include('ok' => true, 'freed' => true, 'leaves' => 'clouded_vision', 'pool_spent' => 0)
      expect(names).to eq(['clouded_vision'])
      expect(pool).to eq(before)
      expect(es.main_actions_remaining(@mine[:id])).to eq(0)
      # The step keeps the escape save: the next turn saves against it again.
      expect(es.break_free_condition(@mine[:id])).to include(name: 'clouded_vision', save: 'dex', leaves: 'dazzled')
    end

    it 'leaves the Condition on a failed save, and needs every Main Action' do
      lay_escape('blind')
      expect(JSON.parse(break_free(1).body)).to include('ok' => true, 'freed' => false)
      expect(names).to eq(['blind'])
      expect(JSON.parse(break_free(2).body)).to include('ok' => false, 'error' => 'a full turn action needs every Main Action')
    end

    it 'ends a Condition with no step below it' do
      lay_escape('dazzled')
      expect(JSON.parse(break_free(2).body)).to include('freed' => true, 'leaves' => nil)
      expect(names).to eq([])
    end

    it 'costs one Main Action when the Spell says so (Gag), once a turn' do
      gag = { 'action' => 'main', 'attribute' => 'wis' }
      inst.apply_named_effect('silenced', source_id: 'encounter:cast:Gag:silenced', metadata: { 'escape' => gag })
      opt = -> { options.find { |o| o['key'] == 'break_free' } }
      expect(opt.call).to include('label' => 'Save Again (Silenced)', 'detail' => '1 Main Action · a made save ends it.', 'disabled' => false)
      before = pool
      expect(JSON.parse(break_free(1).body)).to include('ok' => true, 'freed' => false)
      expect([es.main_actions_remaining(@mine[:id]), pool]).to eq([1, before])
      expect(opt.call['disabled_reason']).to eq('already saved again this turn')
      expect(JSON.parse(break_free(2).body)).to include('ok' => false, 'error' => 'already saved again this turn')
      lay('held')
      expect(es.break_free_condition(@mine[:id])).to include(name: 'held')
      es.remove_condition(@mine[:id], 'held')
      es.begin_turn_for(@mine[:id])
      es.spend_main_action(@mine[:id])
      expect(JSON.parse(break_free(2).body)).to include('ok' => true, 'freed' => true)
      expect(names).to eq([])
    end

    it 'is offered on the phone, closed once a Main Action is spent' do
      lay_escape('blind')
      opt = options.find { |o| o['key'] == 'break_free' }
      expect(opt).to include('label' => 'Save Again (Blind)')
      expect(opt['detail']).to eq('Your whole turn · a made save leaves you clouded vision.')
      es.spend_main_action(@mine[:id])
      expect(options.find { |o| o['key'] == 'break_free' }['disabled_reason']).to eq('needs your whole turn')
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
                                    'disabled' => false, 'pool_cost' => nil,
                                    'detail' => "1 Combat Pool die per die rolled · 2 Successes free you.")
      cap = opts.first['skill']['dice']
      expect(opts.first['skill']).to include('name' => 'Acrobatics')
      expect(opts.first['dice']).to eq((minimum..cap).map { |n| { 'dice' => n, 'pool_cost' => n, 'affordable' => n <= pool } })
      expect(opts.find { |o| o['key'] == 'move' }).to include('disabled' => true, 'disabled_reason' => 'you cannot move')
      expect(opts.find { |o| o['kind'] == 'attack' }['disabled']).to be(false)
      expect(ask('move')['error']).to eq('you cannot move')
    end

    it 'is the only thing left besides End Turn while pinned' do
      lay('pinned')
      opts = options
      expect(opts.first['detail']).to eq("1 Combat Pool die per die rolled · 2 Successes leave you held.")
      open = opts.reject { |o| o['disabled'] }.map { |o| o['key'] }
      expect(open).to eq(%w[break_free end_turn])
      expect(opts.find { |o| o['kind'] == 'attack' }['disabled_reason']).to eq('pinned: break free first')
    end

    it 'needs a dice count the Combat Pool pays for' do
      lay('held')
      expect(ask('break_free')['error']).to eq('choose a dice count')
      es.spend_combat_pool(@mine[:id], pool - minimum)
      expect(ask('break_free', dice: minimum + 1)['error']).to eq('not enough Combat Pool')
      expect(ActionFlows.instance.active).to be_empty
    end

    def player_roll_prompt
      get '/api/prompts', {}, player_env
      JSON.parse(last_response.body)['prompts'].find { |p| p['kind'] == 'roll' }
    end

    def roll_on_phone(flow, prompt, faces)
      post "/api/prompts/#{flow.id}/#{prompt['task_id']}", JSON.generate(roll: { dice: faces, final: faces }),
           player_env.merge('CONTENT_TYPE' => 'application/json')
      expect(last_response.status).to eq(200), last_response.body
      get '/api/prompts', {}, player_env
    end

    # The DM tablet approves the Roll (action_flow.md → Fudging).
    def release(flow, prompt)
      tab = '0123456789abcdef'
      DeviceRegistry.instance.touch(tab)
      DeviceRegistry.instance.assign_dm(tab)
      post "/api/dm/flows/#{flow.id}/rolls/#{prompt['task_id']}/release", '{}',
           { 'REMOTE_ADDR' => '192.168.1.60', 'HTTP_COOKIE' => "crimson_device_id=#{tab}", 'CONTENT_TYPE' => 'application/json' }
      expect(last_response.status).to eq(200), last_response.body
    end

    it 'runs on the server at once: the DM approves the Roll, the phone rolls it, and it applies by itself' do
      lay('held')
      before = pool
      asked = ask('break_free', dice: minimum + 1)
      expect(asked['flow']).to include('kind' => 'break_free', 'category' => 'main', 'stage' => 'builder',
                                       'summary' => "Break Free (Held) — #{minimum + 1} dice",
                                       'pool_cost' => minimum + 1, 'blocking' => true)
      flow = ActionFlows.instance.active.last
      expect(flow.server_run?).to be(true)
      # Nothing is spent until it applies.
      expect([pool, names, es.main_actions_remaining(@mine[:id])]).to eq([before, ['held'], 2])

      prompt = player_roll_prompt
      expect(prompt).to include('headline' => 'Break Free (Held)', 'action_line' => 'You Break Free (Held)',
                                'waiting_for' => 'Waiting on the DM')
      expect(prompt['roll']).to include('name' => 'Acrobatics check', 'dice_count' => minimum + 1, 'locked' => true)
      release(flow, prompt)
      expect(player_roll_prompt['roll']).not_to have_key('locked')
      roll_on_phone(flow, prompt, Array.new(minimum + 1, DiceResolution.config.die_size))

      expect([pool, names]).to eq([before - (minimum + 1), []])
      expect(flow.status).to eq('done')
      expect(flow.outcome).to eq("#{flow.actor_name} broke free: no longer held.")
    end

    it 'tells every phone what a failed check left' do
      lay('pinned')
      ask('break_free', dice: minimum)
      flow = ActionFlows.instance.active.last
      prompt = player_roll_prompt
      release(flow, prompt)
      roll_on_phone(flow, prompt, Array.new(minimum, 1))
      expect(flow.outcome).to eq("#{flow.actor_name} did not break free: still pinned.")
    end

    it 'is no longer a plain request' do
      lay('held')
      ask('break_free', dice: minimum)
      expect(PlayerRequests.instance.for_turn(@mine[:id], PlayerRequests.turn_key(es, @mine[:id]))).to be_empty
      expect(panel).not_to include('Approve (roll Athletics)')
    end
  end

  describe 'started by the DM' do
    it 'is an action of its own for the phones: the player rolls it' do
      lay('held')
      roll = builder['rolls'].first
      dm_post('/encounter/live/sync', kind: 'break_free', actor_id: @mine[:id], action_label: 'Break Free (Held)',
                                      choices: { dice: roll['dice_count'].to_s }, rolls: [roll])
      flow = ActionFlows.instance.active.last
      expect(flow).to have_attributes(kind: 'break_free', actor_id: @mine[:id])
      expect(flow.action_name).to eq('Break Free (Held)')
      expect(flow.roll_tasks.first).to include('owner_id' => @mine[:id], 'claimed' => true)
      expect(flow.title_line([])).to eq("#{flow.actor_name} Breaks Free (Held)")
    end
  end
end
