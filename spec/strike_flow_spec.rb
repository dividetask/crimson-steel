require 'spec_helper'
require 'rack/test'
require 'tmpdir'
require_relative '../app'

# docs/project/action_flow.md → An active Spell's strike is an Attack: asked on
# a tablet it runs on the server like a weapon attack. The target chooses a
# defense, the Rolls are made, and the free attack spends neither a Main Action
# nor its free dice (encounter_design.md → Free attacks and blocks are used first).
RSpec.describe "A Spell's strike run on the server", type: :request do
  include Rack::Test::Methods
  def app = Sinatra::Application

  STRIKE_TAB = '1123456789abcdef'.freeze
  STRIKE_PHONE = 'eedcba9876543210'.freeze
  STRIKE_FOE_PHONE = 'bbbbbbbbbbbbbbbb'.freeze
  let(:tmp) { Dir.mktmpdir('strike-flow') }
  let(:tab) { { 'REMOTE_ADDR' => '192.168.1.60', 'HTTP_COOKIE' => "crimson_device_id=#{STRIKE_TAB}" } }
  let(:phone) { { 'REMOTE_ADDR' => '192.168.1.50', 'HTTP_COOKIE' => "crimson_device_id=#{STRIKE_PHONE}" } }
  let(:lira_phone) { { 'REMOTE_ADDR' => '192.168.1.51', 'HTTP_COOKIE' => "crimson_device_id=#{STRIKE_FOE_PHONE}" } }
  let(:es) { Encounter.state }
  let(:weapon) { 'Standard Spiritual Weapon' }
  let(:minimum) { Encounter::Config.main_action_minimum }
  # Thora Stoneveil, the example Cleric; the Raider Shaman casts with Invocation too.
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
    es.add_combatant('714')
    es.reconcile_pcs(Creatures.player_controlled.map { |c| c[:id] })
    es.start_combat
    es.set_phase('combat')
    DeviceRegistry.instance.touch(STRIKE_TAB)
    DeviceRegistry.instance.assign_dm(STRIKE_TAB)
    DeviceRegistry.instance.touch(STRIKE_PHONE)
    DeviceRegistry.instance.assign_character(STRIKE_PHONE, cleric_id)
    DeviceRegistry.instance.touch(STRIKE_FOE_PHONE)
    DeviceRegistry.instance.assign_character(STRIKE_FOE_PHONE, 3)
  end

  after do
    DeviceRegistry.reset!
    DiceColors.reset!
    FileUtils.remove_entry(tmp) if File.exist?(tmp)
  end

  def by(creature_id) = es.combatants.find { |c| c[:creature_id].to_s == creature_id.to_s }
  def wolf = by(2003)
  def shaman = by(714)
  def cleric = by(cleric_id)
  def lira = by(3)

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

  # Mirrors a committed cast: the weapon is conjured and concentrated on.
  def conjure!(caster)
    es.send(:begin_concentration, caster[:id], spell_name: weapon, source: 'x', spell_tier: 2,
            cast_skill: 'invocation', mode: 'auto', reservoir_reset: 'persistent', initial_reservoir: 0)
  end

  def strike(env) = get_json('/api/initiative', env)[1]['options'].find { |o| o['key'] == "strike:#{weapon}" }
  def prompt(env, f, step) = get_json('/api/initiative', env)[1]['prompts'].find { |p| p['flow_id'] == f.id && p['status'] == 'waiting' && p['step'] == step }
  def dm_action(f) = get_json('/api/initiative', tab)[1]['dm']['actions'].find { |a| a['flow_id'] == f.id }

  def ask(env, target, dice: minimum)
    status, body = post_json('/api/turn/requests', { key: "strike:#{weapon}", dice: dice, target_id: target[:id] }, env)
    expect(status).to eq(200), body.inspect
    ActionFlows.instance.active.last
  end

  def defend(env, f, &pick)
    pr = prompt(env, f, 'defense')
    expect(pr).not_to be_nil, "no defense prompt; tasks: #{f.tasks.map { |t| [t['step'], t['status']] }.inspect}"
    value = pick ? pr['options'].reject { |o| o['disabled'] }.find(&pick)['value'] : 'none'
    expect(post_json("/api/prompts/#{f.id}/#{pr['task_id']}", { value: value }, env)[0]).to eq(200)
    pr
  end

  # A player's Roll waits for the DM's Approve on the tablet.
  def roll(env, f, roll_id, die)
    t = f.roll_tasks.find { |x| x['roll']['roll_id'] == roll_id }
    expect(t).not_to be_nil, "no #{roll_id} roll; rolls: #{f.roll_tasks.map { |x| x['roll']['roll_id'] }.inspect}"
    post_json("/api/dm/flows/#{f.id}/rolls/#{t['id']}/release", {}, tab) if f.locked?(t)
    dice = [die] * t['roll']['dice_count']
    status, body = post_json("/api/prompts/#{f.id}/#{t['id']}", { roll: { dice: dice, rerolled: [nil] * dice.size, final: dice } }, env)
    expect(status).to eq(200), body.inspect
  end

  def commit(f) = expect(post_json("/api/dm/flows/#{f.id}/command", { action: 'commit' }, tab)[0]).to eq(200)
  def spent(combatant) = [es.combat_pool_remaining(combatant[:id]), es.main_actions_remaining(combatant[:id])]

  describe "a player's weapon" do
    before do
      # The Wolf's Combat Pool fills on its own turn.
      turn_of(wolf)
      turn_of(cleric)
      conjure!(cleric)
    end

    it 'makes its free attack as a Free action the target may Dodge, at no Combat Pool and no Main Action' do
      before = spent(cleric)
      expect(strike(phone)).to include('category' => 'free', 'disabled' => false)
      f = ask(phone, wolf)
      expect(f).to have_attributes(kind: 'attack', category: 'free', declared_pool_cost: 0)
      expect(post_json("/api/dm/flows/#{f.id}/approve", {}, tab)[0]).to eq(200)
      expect(f).to be_server_run

      defense = defend(tab, f) { |o| o['value'].start_with?('dodge') }
      expect(defense['options'].map { |o| o['value'] }).to include('none', a_string_starting_with('dodge|'))
      expect(f.roll_tasks.map { |t| t['roll']['roll_id'] }).to contain_exactly('attacker', 'defender')
      roll(phone, f, 'attacker', 10)
      roll(tab, f, 'defender', 1)
      commit(f)

      expect(f.status).to eq('done')
      expect(f.outcome).to include("with #{weapon}")
      expect(spent(cleric)).to eq(before)
      expect(cleric[:concentration].first).to include(free_used: 1, target_id: wolf[:id])
    end

    it 'makes each further attack as a Main Action, at a Combat Pool die per die' do
      es.send(:record_free_use!, cleric[:id], weapon, :attack)
      pool, main = spent(cleric)
      expect(strike(phone)).to include('category' => 'main', 'disabled' => false)
      f = ask(phone, wolf)
      expect(f).to have_attributes(category: 'main', declared_pool_cost: minimum)
      post_json("/api/dm/flows/#{f.id}/approve", {}, tab)
      defend(tab, f)
      roll(phone, f, 'attacker', 10)
      commit(f)

      expect(spent(cleric)).to eq([pool - minimum, main - 1])
      (main - 1).times { es.spend_main_action(cleric[:id]) }
      expect(strike(phone)).to include('disabled' => true, 'disabled_reason' => 'No Main Actions left')
    end

    it 'charges the second of two strikes asked together as the Main Action it was offered as' do
      pool, main = spent(cleric)
      first = ask(phone, wolf)
      second = ask(phone, wolf)
      [first, second].each do |f|
        post_json("/api/dm/flows/#{f.id}/approve", {}, tab)
        defend(tab, f)
        roll(phone, f, 'attacker', 10)
        commit(f)
      end
      expect([first, second].map(&:category)).to eq(%w[free main])
      expect(spent(cleric)).to eq([pool - second.declared_pool_cost, main - 1])
    end
  end

  describe "an NPC's weapon, struck with from the DM tablet" do
    before do
      turn_of(lira)
      turn_of(shaman)
      conjure!(shaman)
    end

    it 'asks the player it strikes for a defense on their own tablet' do
      before = spent(shaman)
      expect(strike(tab)).to include('category' => 'free', 'label' => "#{weapon} (channel)")
      f = ask(tab, lira)
      expect(f).to be_server_run
      expect(prompt(tab, f, 'defense')).to be_nil
      defense = defend(lira_phone, f) { |o| o['value'].start_with?('dodge') }
      expect(defense['title']).to eq('Choose your defense')
      roll(tab, f, 'attacker', 1)
      roll(lira_phone, f, 'defender', 10)
      commit(f)

      expect(f.outcome).to include('missed Lira Duskmoor')
      expect(spent(shaman)).to eq(before)
      expect(strike(tab)).to include('category' => 'main', 'detail' => 'Main Action: 1 Combat Pool die per die · aimed at Lira Duskmoor')
    end
  end
end
