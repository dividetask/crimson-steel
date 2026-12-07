require 'spec_helper'
require 'rack/test'
require 'tmpdir'
require 'json'
require_relative '../app'

# A held Spell channeled from the phone (encounter_design.md → Channel a held Spell).
RSpec.describe 'Channeling a held Spell on the phone', type: :request do
  include Rack::Test::Methods
  def app = Sinatra::Application

  HAND_KEY = 'cast:Mage Hand'.freeze

  let(:tmp) { Dir.mktmpdir('channel-phone') }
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
    allow(CreatureSheet).to receive(:spells).and_wrap_original do |original, *args|
      original.call(*args) + [{ tier: 0, names: ['Mage Hand', 'Heal Petty Wounds'] }]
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

  def option
    get '/api/initiative', {}, player_env
    JSON.parse(last_response.body)['options'].find { |o| o['key'] == HAND_KEY }
  end

  def ask(**more)
    post '/api/turn/requests', JSON.generate({ key: HAND_KEY }.merge(more)),
         player_env.merge('CONTENT_TYPE' => 'application/json')
    JSON.parse(last_response.body)
  end

  def dm_commits(flow)
    post '/encounter/resolve_cast', JSON.generate(
      commit: true, flow_id: flow.id, spell_name: 'Mage Hand', spell: { name: 'Mage Hand' },
      caster: { id: @mine[:id], dice: 4, speed: 0, successes: 0 }, targets: [{ id: @other[:id] }]
    ), { 'REMOTE_ADDR' => '127.0.0.1', 'CONTENT_TYPE' => 'application/json' }
    JSON.parse(last_response.body)
  end

  def flow_of(out)
    expect(out['ok']).to be(true), out.inspect
    ActionFlows.instance.find(out['flow']['flow_id'])
  end

  def next_turn
    es.apply_per_turn_cleanup(@mine[:id])
    es.begin_turn_for(@mine[:id])
  end

  def held? = es.concentrating_on?(@mine[:id], 'Mage Hand')

  describe 'held as Concentration' do
    before do
      expect(dm_commits(flow_of(ask(dice: 4)))).to include('sustain' => a_hash_including('kind' => 'concentration'))
      next_turn
    end

    it 'is offered as Channel, a Main Action for no Mana' do
      expect(option).to include('label' => 'Channel: Mage Hand', 'mana_cost' => 0, 'category' => 'main')
    end

    it 'goes on when channeled, touching nobody' do
      flow = flow_of(ask(dice: 4))
      out = dm_commits(flow)
      expect(out).to include('channeled' => true, 'mana_spent' => 0, 'targets' => [])
      expect(flow.outcome).to end_with(' channels Mage Hand.')
      next_turn
      expect(held?).to be(true)
    end

    it 'ends at the end of a turn it was not channeled' do
      next_turn
      expect(held?).to be(false)
    end
  end

  describe 'a channel whose effect scales with the check (Heal)' do
    def heal(successes)
      post '/encounter/resolve_cast', JSON.generate(
        commit: true, spell_name: 'Heal Petty Wounds', spell: { name: 'Heal Petty Wounds' },
        caster: { id: @mine[:id], dice: 4, speed: 0, successes: successes }, targets: [{ id: @other[:id] }]
      ), { 'REMOTE_ADDR' => '127.0.0.1', 'CONTENT_TYPE' => 'application/json' }
      JSON.parse(last_response.body)
    end

    it 'only reduces bleeding when channeled: it heals nothing again' do
      allow_any_instance_of(Creatures::Accessor).to receive(:ranks_for).and_return(4) # its "rank turns" outlast a turn
      first = heal(2)
      expect(first['targets'].first['applied'].map { |a| a['kind'] }).to include('heal')
      next_turn
      again = heal(2)
      expect(again).to include('channeled' => true, 'mana_spent' => 0)
      expect(again['targets'].first['applied'].map { |a| a['kind'] }).to eq(['bleed_reduction'])
    end
  end
end
