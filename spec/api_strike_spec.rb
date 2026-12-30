require 'spec_helper'
require 'rack/test'
require 'tmpdir'
require 'json'
require_relative '../app'

# docs/project/action_flow.md → An active Spell's strike is an Attack: a player
# strikes with their Spiritual Weapon from the phone like any attack, its free
# attack first (encounter_design.md → Free attacks and blocks are used first).
RSpec.describe 'A Spell\'s strike from the phone', type: :request do
  include Rack::Test::Methods
  def app = Sinatra::Application

  let(:tmp) { Dir.mktmpdir('api-strike') }
  # Thora Stoneveil: the example Cleric, who casts with Invocation.
  let(:pc)  { Creatures.player_controlled.find { |c| Creatures.lookup(c[:id]).record[:classes].key?('cleric') } }
  let(:player_env) { { 'REMOTE_ADDR' => '192.168.1.50' } }
  let(:dm_env) { { 'REMOTE_ADDR' => '127.0.0.1' } }
  let(:weapon) { 'Standard Spiritual Weapon' }

  before do
    header 'Host', '192.168.1.10:4567'
    DeviceRegistry.instance_variable_set(:@instance, DeviceRegistry.new(File.join(tmp, 'devices.json')))
    PlayerRequests.instance = PlayerRequests.new
    DiceColors.instance_variable_set(:@instance, DiceColors.new(File.join(tmp, 'dice_colors.json')))
    ActionFlows.instance = ActionFlows.new
    cond = Hash.new { |h, id| h[id] = Conditions::Instance.new }
    Encounter.state = Encounter::State.new(
      {}, data_path: File.join(tmp, 'encounter.json'),
      creature_lookup: ->(id) { Creatures.lookup(id) }, conditions_for: ->(id) { cond[id] }
    )
    get '/api/hello', {}, player_env
    DeviceRegistry.instance.assign_character(rack_mock_session.cookie_jar['crimson_device_id'], pc[:id])
    es = Encounter.state
    es.reconcile_pcs(Creatures.player_controlled.map { |c| c[:id] })
    es.start_combat
    es.set_phase('combat')
    @mine = es.combatants.find { |c| c[:creature_id].to_s == pc[:id].to_s }
    # Not a Bard: Better Lucky Than Good is a defense that needs no Combat Pool.
    @foe  = es.combatants.find do |c|
      c[:id] != @mine[:id] && !Creatures.lookup(c[:creature_id]).has_ability('better_lucky_than_good')
    end
    es.set_acting_combatant(@mine[:id])
    es.begin_turn_for(@mine[:id])
  end

  after do
    DeviceRegistry.reset!
    DiceColors.reset!
    FileUtils.remove_entry(tmp) if File.exist?(tmp)
  end

  def api_get(path)
    get path, {}, player_env
    JSON.parse(last_response.body)
  end

  def api_post(path, body = {})
    post path, JSON.generate(body), player_env.merge('CONTENT_TYPE' => 'application/json')
    JSON.parse(last_response.body)
  end

  # Mirrors a committed cast: the weapon is conjured and concentrated on.
  def conjure!(name = weapon, target: nil, tier: 2)
    Encounter.state.send(:begin_concentration, @mine[:id], spell_name: name, source: 'x', spell_tier: tier,
                         cast_skill: 'invocation', mode: 'auto', reservoir_reset: 'persistent', initial_reservoir: 4)
    Encounter.state.set_concentration_target(@mine[:id], name, target) if target
  end

  def options = api_get('/api/initiative')['options']
  def strike  = options.find { |o| o['key'] == "strike:#{weapon}" }
  let(:minimum) { Encounter::Config.main_action_minimum }

  it 'is not offered without a conjured weapon' do
    expect(options.map { |o| o['key'] }.grep(/\Astrike:/)).to eq([])
  end

  it 'is offered as an attack: a target, then dice, the free attack\'s dice at no cost' do
    conjure!
    opt = strike
    # Activated like a channeled Spell and named so (author, 2026-12-17); +spell+ is the Spell it strikes with.
    expect(opt).to include('kind' => 'attack', 'name' => "#{weapon} (channel)", 'label' => "#{weapon} (channel)",
                           'spell' => weapon, 'tier' => 2, 'category' => 'free', 'speed' => 0, 'ranged' => false)
    base = CreatureSheet.spell_info(weapon)[:base]
    expect(opt).to include('group' => base.to_s, 'group_name' => 'Spiritual Weapon')
    expect(opt['skill']).to include('name' => 'Invocation')
    expect(opt['detail']).to start_with("Free attack: #{minimum} dice free")
    expect(opt['dice'].first).to eq('dice' => minimum, 'pool_cost' => 0, 'affordable' => true)
    expect(opt['dice'].map { |d| d['pool_cost'] }).to eq(opt['dice'].map { |d| d['dice'] - minimum })
    expect(opt['dice'].last['dice']).to eq(opt['skill']['dice'])
    # Under *Active* on its tile (action_panel.md → An active Spell's tile).
    expect(opt['strike_cost']).to eq('Free attack')
  end

  it 'ends the Spell at once, and leaves its Refill to the DM' do
    conjure!
    conc = options.find { |o| o['key'] == "active:#{weapon}" }
    # Ending takes no action, so it is never held back by the Main Actions.
    expect(conc).to include('kind' => 'active_spell', 'label' => "End: #{weapon}", 'category' => 'free')
    expect(conc['detail']).to eq('Ends this Spell.')
    2.times { Encounter.state.spend_main_action(@mine[:id]) }
    expect(options.find { |o| o['key'] == "active:#{weapon}" }).to include('disabled' => false)
  end

  it 'shares one tile with the Spell\'s other actions, under the Spell\'s icon' do
    conjure!(target: nil)
    mine = options.select { |o| o['tile_spell'] == weapon }
    expect(mine.map { |o| o['key'] }).to include("strike:#{weapon}", "active:#{weapon}")
    icon = SpellIcons.web_path(weapon, CreatureSheet.spell_info(weapon)[:base])
    expect(icon).not_to be_nil
    expect(mine.map { |o| o['icon'] }.uniq).to eq([icon])
  end

  it 'is a Main Action at one Combat Pool die per die once the round\'s free attack is used' do
    conjure!
    Encounter.state.send(:record_free_use!, @mine[:id], weapon, :attack)
    opt = strike
    expect(opt['category']).to eq('main')
    expect(opt['detail']).to eq('Main Action: 1 Combat Pool die per die')
    expect(opt['strike_cost']).to eq('Main Action')
    expect(opt['dice'].map { |d| d['pool_cost'] }).to eq(opt['dice'].map { |d| d['dice'] })
  end

  it 'is not carried past the Main Actions by a full round attack, though its free attack is' do
    conjure!
    2.times { Encounter.state.spend_main_action(@mine[:id]) }
    expect(Encounter.state.combatant(@mine[:id])).to include(main_actions_remaining: 0, weapon_attacks_only: true)
    expect(strike).to include('category' => 'free', 'disabled' => false)
    Encounter.state.send(:record_free_use!, @mine[:id], weapon, :attack)
    expect(strike).to include('category' => 'main', 'disabled' => true, 'disabled_reason' => 'No Main Actions left')
    api_post('/api/turn/requests', key: strike['key'], dice: minimum, target_id: @foe[:id])
    expect(last_response.status).to eq(422)
  end

  it 'says whom the weapon is aimed at, and strikes nobody else' do
    conjure!(target: @foe[:id])
    name = Sinatra::Application.new!.send(:tracker_name, @foe)
    expect(strike['detail']).to end_with("aimed at #{name}")
    # The phone's picker offers only the weapon's own target.
    expect(strike['not_targets']).to match_array(Encounter.state.combatants.map { |c| c[:id] } - [@foe[:id]])
    other = Encounter.state.combatants.find { |c| ![@mine[:id], @foe[:id]].include?(c[:id]) }
    j = api_post('/api/turn/requests', key: strike['key'], dice: minimum, target_id: other[:id])
    expect(last_response.status).to eq(422)
    expect(j['error']).to eq("#{weapon} is aimed at #{name}: retarget it first")
    api_post('/api/turn/requests', key: strike['key'], dice: minimum, target_id: @foe[:id])
    expect(last_response.status).to eq(200)
  end

  it 'becomes an attack in the Spell\'s own builder, costing only the dice above the free ones' do
    conjure!
    j = api_post('/api/turn/requests', key: strike['key'], dice: minimum + 1, target_id: @foe[:id])
    expect(last_response.status).to eq(200), j.inspect
    flow = ActionFlows.instance.active.last
    expect(flow).to have_attributes(kind: 'attack', category: 'free', strike_spell: weapon, target_id: @foe[:id])
    expect(flow.declared_pool_cost).to eq(1)
    expect(flow.action_name).to eq(weapon)
    expect(flow.title_line([])).to include("with #{weapon}")

    header 'Host', 'localhost'
    get "/encounter/flows/#{flow.id}/prefill", {}, dm_env
    prefill = JSON.parse(last_response.body)
    expect(prefill).to include('kind' => 'attack', 'strike_spell' => weapon)
    expect(prefill['choices'].first(2)).to eq([['target', @foe[:id].to_s], ['action', "spiritual_weapon|#{minimum + 1}"]])
    # The target has no Combat Pool to defend with: No defense is taken for it, and every screen says why.
    expect(prefill['choices']).to include(%w[defense none])
    expect(flow.runner[:cannot]).to end_with('cannot defend (no dice)')
  end

  it 'offers the next strike as a Main Action while its free attack is asked for and not resolved' do
    conjure!
    api_post('/api/turn/requests', key: strike['key'], dice: minimum, target_id: @foe[:id])
    expect(last_response.status).to eq(200)
    opt = strike
    expect(opt).to include('category' => 'main', 'detail' => start_with('Main Action: 1 Combat Pool die per die'))
    expect(opt['dice'].first).to include('dice' => minimum, 'pool_cost' => minimum)
    expect(ActionFlows.instance.active.last).to have_attributes(category: 'free', declared_pool_cost: 0)
    # Its Roll waits on the player now: nothing more is asked for until it is rolled.
    j = api_post('/api/turn/requests', key: opt['key'], dice: minimum, target_id: @foe[:id])
    expect(last_response.status).to eq(409)
    expect(j['error']).to start_with('roll your dice first')
  end

  it 'counts every free attack of a Tier that has two' do
    conjure!('Improved Spiritual Weapon', tier: 3)
    key = 'strike:Improved Spiritual Weapon'
    find = -> { options.find { |o| o['key'] == key } }
    expect(find.call).to include('category' => 'free', 'detail' => start_with("Free attack (2 left): #{minimum} dice free"))
    api_post('/api/turn/requests', key: key, dice: minimum, target_id: @foe[:id])
    expect(find.call).to include('category' => 'free', 'detail' => start_with("Free attack: #{minimum} dice free"))
    # The first strike is over (its Roll no longer waits on the player).
    ActionFlows.instance.active.last.cancel!
    Encounter.state.send(:record_free_use!, @mine[:id], 'Improved Spiritual Weapon', :attack)
    api_post('/api/turn/requests', key: key, dice: minimum, target_id: @foe[:id])
    expect(last_response.status).to eq(200), last_response.body
    expect(find.call).to include('category' => 'main')
  end

  it 'needs a target and a dice count the Spell offers' do
    conjure!
    api_post('/api/turn/requests', key: strike['key'], dice: minimum)
    expect(last_response.status).to eq(422)
    api_post('/api/turn/requests', key: strike['key'], dice: 99, target_id: @foe[:id])
    expect(last_response.status).to eq(422)
  end

  it 'is the caster\'s own turn\'s to make, free or not' do
    conjure!
    other = Encounter.state.combatants.find { |c| c[:id] != @mine[:id] }
    Encounter.state.set_acting_combatant(other[:id])
    expect(options.map { |o| o['key'] }).not_to include("strike:#{weapon}")
    api_post('/api/turn/requests', key: "strike:#{weapon}", dice: minimum, target_id: @foe[:id])
    expect(last_response.status).to eq(409)
  end

  it 'remembers its Spell when the DM starts the strike, so the page reopens the right builder' do
    conjure!
    header 'Host', 'localhost'
    post '/encounter/live/sync', JSON.generate(kind: 'attack', actor_id: @mine[:id], strike_spell: weapon,
                                               choices: { target: @foe[:id].to_s }, target_id: @foe[:id],
                                               action_label: weapon, step: nil, rolls: nil),
         dm_env.merge('CONTENT_TYPE' => 'application/json')
    flow_id = JSON.parse(last_response.body)['flow_id']
    get "/encounter/flows/#{flow_id}/prefill", {}, dm_env
    expect(JSON.parse(last_response.body)).to include('strike_spell' => weapon)
  end
end
