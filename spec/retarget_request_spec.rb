require 'spec_helper'
require 'rack/test'
require 'tmpdir'
require 'json'
require_relative '../app'

# docs/project/action_flow.md → Retarget: a player asks from the phone to
# point an active Spell at someone else; it is applied at once, with no
# approval (author, 2026-12-18; turn_action_stub.md → Active Spells → Retarget).
RSpec.describe 'Retargeting an active Spell from the phone', type: :request do
  include Rack::Test::Methods
  def app = Sinatra::Application

  let(:tmp) { Dir.mktmpdir('retarget') }
  # Thora Stoneveil: the example Cleric, who casts with Invocation.
  let(:pc)  { Creatures.player_controlled.find { |c| Creatures.lookup(c[:id]).record[:classes].key?('cleric') } }
  let(:player_env) { { 'REMOTE_ADDR' => '192.168.1.50' } }
  let(:dm_env) { { 'REMOTE_ADDR' => '127.0.0.1' } }
  let(:weapon) { 'Standard Spiritual Weapon' }
  let(:shield) { 'Lesser Spiritual Shield' }
  let(:es) { Encounter.state }
  let(:cost) { Encounter::Config.retarget_cost }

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
    @foe, @other = es.combatants.reject { |c| c[:id] == @mine[:id] }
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

  def dm_post(path)
    header 'Host', 'localhost'
    post path, {}, dm_env
    header 'Host', '192.168.1.10:4567'
    last_response
  end

  def name_of(combatant) = Sinatra::Application.new!.send(:tracker_name, combatant)

  # Mirrors a committed cast: the weapon is conjured and concentrated on.
  def conjure!(target: nil)
    es.send(:begin_concentration, @mine[:id], spell_name: weapon, source: 'x', spell_tier: 2,
            cast_skill: 'invocation', mode: 'auto', reservoir_reset: 'persistent', initial_reservoir: 4)
    es.set_concentration_target(@mine[:id], weapon, target) if target
  end

  # Mirrors a committed cast of a shield: the caster's block over an ally.
  def shield!(name, ally)
    es.grant_action({ combatant_id: @mine[:id], name: name, source: name, spell_name: name, defends: ally[:id],
                      cast_skill: 'invocation', dice_cap: 6, dice_source: 'combat_pool', shield_bonus: 1 })
  end

  def options = api_get('/api/initiative')['options']
  def retarget(spell = weapon) = options.find { |o| o['key'] == "retarget:#{spell}" }
  def aim = es.combatant(@mine[:id])[:concentration].find { |e| e[:spell_name] == weapon }[:target_id]
  def guarded = es.granted_actions.find { |g| g[:combatant_id] == @mine[:id] && g[:defends] }[:defends]
  def pool = es.combat_pool_remaining(@mine[:id])
  def requests = PlayerRequests.instance.for_turn(@mine[:id], PlayerRequests.turn_key(es, @mine[:id]))

  def ask(target, spell = weapon)
    api_post('/api/turn/requests', { key: "retarget:#{spell}", target_id: target && target[:id] }.compact)
  end

  describe 'the option' do
    it 'is not there without an active Spell, nor for a weapon not aimed yet' do
      expect(options.map { |o| o['key'] }.grep(/\Aretarget:/)).to eq([])
      conjure!
      # Its first strike points it, for nothing.
      expect(retarget).to be_nil
    end

    it 'is a Main Action at the Retarget Cost, asking for a creature' do
      conjure!(target: @foe[:id])
      expect(retarget).to include('label' => "Retarget: #{weapon}", 'name' => "Retarget #{weapon}", 'kind' => 'retarget',
                                  'category' => 'main', 'target' => 'creature', 'dice' => [], 'pool_cost' => cost,
                                  'disabled' => false,
                                  'detail' => "Now striking #{name_of(@foe)} · costs #{cost} Combat Pool dice")
      # The picker leaves out whom it strikes now, and its caster.
      expect(retarget['not_targets']).to eq([@foe[:id], @mine[:id]])
    end

    it 'is offered for a shield over an ally, not for one that stays on its caster' do
      shield!(shield, @other)
      expect(retarget(shield)['detail']).to start_with("Now protecting #{name_of(@other)}")
      # A shield may come back to its caster.
      expect(retarget(shield)['not_targets']).to eq([@other[:id]])
      es.revoke_action { |g| g[:combatant_id] == @mine[:id] }
      shield!('Trivial Spiritual Shield', @mine) # range Self
      expect(retarget('Trivial Spiritual Shield')).to be_nil
    end

    it 'leaves ending the Spell to an option of its own, which ends it at once' do
      conjure!(target: @foe[:id])
      expect(options.find { |o| o['key'] == "active:#{weapon}" }).to include('detail' => 'Ends this Spell.', 'category' => 'free')
      out = api_post('/api/turn/requests', key: "active:#{weapon}")
      expect(last_response.status).to eq(200), out.inspect
      expect(es.combatant(@mine[:id])[:concentration].map { |e| e[:spell_name] }).not_to include(weapon)
    end
  end

  describe 'the request' do
    before { conjure!(target: @foe[:id]) }

    it 'needs someone else to aim at, and never its own caster' do
      expect(ask(nil)['error']).to eq('choose a target')
      expect(ask(@mine)['error']).to eq("#{weapon} cannot be turned on its own caster")
      expect(ask(@foe)['error']).to eq("#{weapon} is already aimed at #{name_of(@foe)}")
      expect(requests).to be_empty
    end

    it 'is applied at once: the Retarget Cost and a Main Action' do
      before = pool
      out = ask(@other)
      expect(last_response.status).to eq(200), out.inspect
      expect([aim, pool, es.main_actions_remaining(@mine[:id])]).to eq([@other[:id], before - cost, 1])
      expect(requests).to be_empty
      # The weapon now strikes its new target, and nobody else.
      strike = options.find { |o| o['key'] == "strike:#{weapon}" }
      expect(strike['detail']).to end_with("aimed at #{name_of(@other)}")
      api_post('/api/turn/requests', key: strike['key'], dice: strike['dice'].first['dice'], target_id: @foe[:id])
      expect(JSON.parse(last_response.body)['error']).to eq("#{weapon} is aimed at #{name_of(@other)}: retarget it first")
    end

    it 'is refused when the Combat Pool cannot pay, and says so' do
      es.spend_combat_pool(@mine[:id], pool - (cost - 1))
      out = ask(@other)
      expect(out['error'].to_s).to include('not enough Combat Pool')
      expect([aim, pool, es.main_actions_remaining(@mine[:id])]).to eq([@foe[:id], cost - 1, 2])
      expect(requests).to be_empty
    end
  end

  describe 'a shield' do
    it 'guards the new ally at once' do
      shield!(shield, @other)
      expect(ask(@other, shield)['error']).to eq("#{shield} is already protecting #{name_of(@other)}")
      ask(@foe, shield)
      expect(guarded).to eq(@foe[:id])
      expect(retarget(shield)['detail']).to start_with("Now protecting #{name_of(@foe)}")
    end

    it 'may come back to its own caster' do
      shield!(shield, @other)
      out = ask(@mine, shield)
      expect(last_response.status).to eq(200), out.inspect
      expect(guarded).to eq(@mine[:id])
      expect(retarget(shield)).to include('detail' => a_string_starting_with("Now protecting #{name_of(@mine)}"),
                                          'not_targets' => [@mine[:id]])
    end
  end

  describe 'the DM\'s own Retarget' do
    it 'still spends what is left of a short Combat Pool' do
      conjure!(target: @foe[:id])
      es.spend_combat_pool(@mine[:id], pool - 1)
      header 'Host', 'localhost'
      post '/encounter/retarget_active_spell', { combatant_id: @mine[:id], spell_name: weapon, target_id: @other[:id] }, dm_env
      expect([aim, pool, es.main_actions_remaining(@mine[:id])]).to eq([@other[:id], 0, 1])
    end

    it 'points it at any Combatant' do
      conjure!(target: @foe[:id])
      header 'Host', 'localhost'
      post '/encounter/retarget_active_spell', { combatant_id: @mine[:id], spell_name: weapon, target_id: @mine[:id] }, dm_env
      expect([aim, es.main_actions_remaining(@mine[:id])]).to eq([@mine[:id], 1])
    end

    it 'does nothing for a Spell that is not active' do
      before = pool
      header 'Host', 'localhost'
      post '/encounter/retarget_active_spell', { combatant_id: @mine[:id], spell_name: weapon, target_id: @other[:id] }, dm_env
      expect([pool, es.main_actions_remaining(@mine[:id])]).to eq([before, 2])
    end
  end
end
