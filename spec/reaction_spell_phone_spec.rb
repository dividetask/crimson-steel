require 'spec_helper'
require 'rack/test'
require 'tmpdir'
require 'json'
require_relative '../app'

# A Reaction Spell from the phone (docs/project/android_app.md → Actions;
# encounter_design.md → A Reaction Spell).
RSpec.describe 'A Reaction Spell on the phone', type: :request do
  include Rack::Test::Methods
  def app = Sinatra::Application

  GLAMOUR_KEY = 'cast:Faint Glamour'.freeze

  let(:tmp) { Dir.mktmpdir('reaction-spell-phone') }
  # A caster trained in the Skill these Spells list (Arcana).
  let(:pc)  { Creatures.player_controlled.find { |c| c[:name] == 'Lira Duskmoor' } }
  let(:player_env) { { 'REMOTE_ADDR' => '192.168.1.50' } }
  let(:dm_env) { { 'REMOTE_ADDR' => '127.0.0.1' } }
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
    # Only this player's Character knows the Spell.
    mine_id = pc[:id].to_s
    allow(CreatureSheet).to receive(:spells).and_wrap_original do |original, acc, *rest|
      known = original.call(acc, *rest)
      acc.respond_to?(:id) && acc.id.to_s == mine_id ? known + [{ tier: 0, names: ['Faint Glamour'] }] : known
    end
    allow_any_instance_of(Sinatra::Application).to receive(:roll_inputs_for).and_return(dice_cap: 6, competency_modifier: nil)
    get '/api/hello', {}, player_env
    DeviceRegistry.instance.assign_character(rack_mock_session.cookie_jar['crimson_device_id'], pc[:id])
    es.reconcile_pcs(Creatures.player_controlled.map { |c| c[:id] })
    es.start_combat
    es.set_phase('combat')
    @mine = es.combatants.find { |c| c[:creature_id].to_s == pc[:id].to_s }
    @other = es.combatants.find { |c| c[:id] != @mine[:id] }
    acts(@mine) # fills its Combat Pool
  end

  after do
    DeviceRegistry.reset!
    DiceColors.reset!
    FileUtils.remove_entry(tmp) if File.exist?(tmp)
  end

  def acts(combatant)
    es.set_acting_combatant(combatant[:id])
    es.begin_turn_for(combatant[:id])
  end

  def initiative
    get '/api/initiative', {}, player_env
    JSON.parse(last_response.body)
  end

  def option = initiative['options'].find { |o| o['key'] == GLAMOUR_KEY }

  def ask(**more)
    post '/api/turn/requests', JSON.generate({ key: GLAMOUR_KEY, dice: 2, target_id: @other[:id] }.merge(more)),
         player_env.merge('CONTENT_TYPE' => 'application/json')
    JSON.parse(last_response.body)
  end

  def flow_of(out)
    expect(out['ok']).to be(true), out.inspect
    ActionFlows.instance.find(out['flow']['flow_id'])
  end

  it 'is a Reaction on its caster\'s own turn, asked for from the Cast list' do
    expect(option).to include('label' => 'Cast: Faint Glamour', 'category' => 'reaction', 'target' => 'creature')
    expect(option['dice'].first).to include('dice' => Encounter::Config.reaction_action_minimum)
    flow = flow_of(ask)
    expect(flow.blob[:title]).not_to end_with(' reacts')
  end

  describe 'on another Combatant\'s turn' do
    before { acts(@other) }

    it 'is offered beside the Free actions, and nothing else is' do
      view = initiative
      expect(view['my_turn']).to be(false)
      expect(option).to include('category' => 'reaction')
      expect(view['options'].map { |o| o['category'] }.uniq - %w[free reaction]).to eq([])
    end

    it 'is asked for, and runs in its caster\'s own Reaction builder' do
      flow = flow_of(ask)
      expect(flow.category).to eq('reaction')
      expect(flow.blob[:title]).to end_with(' reacts')
      expect(flow.prefill).to include(reaction: true, actor_id: @mine[:id])
      expect(flow.prefill[:choices]).to eq([['spell', 'Faint Glamour'], ['dice', 'Faint Glamour|arcana|2'], ['target', @other[:id].to_s]])
    end

    it 'opens from the Player actions panel on the acting Combatant\'s turn' do
      flow = flow_of(ask)
      get '/encounter/flows_panel', {}, dm_env
      expect(last_response.body).to include('Approve')
      flow.approve(flow.tasks.first['id'])
      get '/encounter/flows_panel', {}, dm_env
      body = last_response.body.force_encoding('UTF-8')
      expect(body).to include('data-open-now="1"', 'Open in Cast builder')
      expect(body).not_to include('Open the turn of')
    end

    it 'is committed by the Game Master on nobody\'s Main Action' do
      flow = flow_of(ask)
      left = es.main_actions_remaining(@mine[:id])
      theirs = es.main_actions_remaining(@other[:id])
      post '/encounter/resolve_cast', JSON.generate(
        commit: true, flow_id: flow.id, spell_name: 'Faint Glamour', spell: { name: 'Faint Glamour' },
        caster: { id: @mine[:id], dice: 2, speed: 0, successes: 1 }, targets: [{ id: @other[:id], save: { successes: 0 } }]
      ), dm_env.merge('CONTENT_TYPE' => 'application/json')
      expect(JSON.parse(last_response.body)['ok']).not_to be(false), last_response.body
      expect(flow.outcome).to end_with(' cast Faint Glamour on ' + flow.name_of(@other[:id]) + '.')
      expect(es.main_actions_remaining(@mine[:id])).to eq(left)
      expect(es.main_actions_remaining(@other[:id])).to eq(theirs)
    end

    it 'is not offered to a caster who cannot react' do
      es.add_condition(@mine[:id], 'distracted')
      expect(option).to be_nil
      post '/api/turn/requests', JSON.generate(key: GLAMOUR_KEY, dice: 2, target_id: @other[:id]),
           player_env.merge('CONTENT_TYPE' => 'application/json')
      expect(last_response.status).to eq(409)
    end
  end
end
