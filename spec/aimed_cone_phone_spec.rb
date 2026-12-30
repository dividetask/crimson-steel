require 'spec_helper'
require 'rack/test'
require 'tmpdir'
require 'json'
require_relative '../app'

# An aimed cone from the phone (docs/project/android_app.md → Actions;
# encounter_design.md → An aimed cone).
RSpec.describe 'An aimed cone on the phone', type: :request do
  include Rack::Test::Methods
  def app = Sinatra::Application

  THOUGHTS_KEY = 'cast:Trivial Surface Thoughts'.freeze

  let(:tmp) { Dir.mktmpdir('aimed-cone-phone') }
  # A caster trained in the Skill these Spells list (Arcana).
  let(:pc)  { Creatures.player_controlled.find { |c| c[:name] == 'Lira Duskmoor' } }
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
      original.call(*args) + [{ tier: 0, names: ['Trivial Surface Thoughts'] }]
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

  def option(key = THOUGHTS_KEY)
    get '/api/initiative', {}, player_env
    JSON.parse(last_response.body)['options'].find { |o| o['key'] == key }
  end

  def ask(key = THOUGHTS_KEY, **more)
    post '/api/turn/requests', JSON.generate({ key: key }.merge(more)),
         player_env.merge('CONTENT_TYPE' => 'application/json')
    JSON.parse(last_response.body)
  end

  # +spell+: the Spell, or the key of the held cast's channel to aim it again.
  def dm_commits(flow, spell = 'Trivial Surface Thoughts')
    post '/encounter/resolve_cast', JSON.generate(
      commit: true, flow_id: flow.id, spell_name: spell, spell: { name: spell },
      caster: { id: @mine[:id], dice: 4, speed: 0, successes: 2 }, targets: [{ id: @other[:id], save: { successes: 0 } }]
    ), { 'REMOTE_ADDR' => '127.0.0.1', 'CONTENT_TYPE' => 'application/json' }
    JSON.parse(last_response.body)
  end

  def flow_of(out)
    expect(out['ok']).to be(true), out.inspect
    ActionFlows.instance.find(out['flow']['flow_id'])
  end

  it 'is asked for with its dice, and aimed by the Game Master' do
    expect(option).to include('label' => 'Cast: Trivial Surface Thoughts', 'target' => 'area')
    flow = flow_of(ask(dice: 4))
    # No Token for the caster: the Game Master names the creatures in the cone.
    expect(flow.prefill[:choices].map(&:first)).to eq(%w[spell dice])
    expect(dm_commits(flow)).to include('sustain' => a_hash_including('kind' => 'concentration'))
    expect(flow.outcome).to end_with(' cast Trivial Surface Thoughts.')
  end

  it 'declares the cone the Game Master aims on the Map, when its caster has a Token' do
    map = Atlas.state.add_map(name: 'Hall', width: 20, height: 20)
    Atlas.state.set_active_map(map)
    Atlas.state.place_token(map_id: map, creature_id: pc[:id], x: 5, y: 5)
    flow = flow_of(ask(dice: 4))
    expect(flow.declared).to include('target' => 'place')
    # Run on the server at once: the DM tablet ticks the creatures the cone catches (action_flow.md → On the server).
    expect(flow.runner[:builder].active_step['key']).to eq('target')
  end

  describe 'held as Concentration' do
    before do
      dm_commits(flow_of(ask(dice: 4)))
      es.apply_per_turn_cleanup(@mine[:id])
      es.begin_turn_for(@mine[:id])
      @aim = "channel:#{es.combatant(@mine[:id])[:concentration].first[:id]}"
    end

    it 'is offered to aim again, for no Mana, beside the Spell' do
      aim = option("cast:#{@aim}")
      expect(aim).to include('name' => 'Trivial Surface Thoughts (aim again)', 'mana_cost' => 0, 'category' => 'main')
      expect(aim['detail']).not_to include('mana')
      keys = JSON.parse(last_response.body)['options'].map { |o| o['key'] }
      # Aim is its only action: it has no "(conc)" option of its own.
      expect(keys).to include(THOUGHTS_KEY)
      expect(keys).not_to include('active:Trivial Surface Thoughts')
    end

    it 'is aimed again as a cast the Game Master confirms' do
      flow = flow_of(ask("cast:#{@aim}", dice: 4))
      out = dm_commits(flow, @aim)
      expect(out).to include('channeled' => true, 'mana_spent' => 0)
      # The creature that rolled its Save before rolls no other.
      expect(out['targets']).to eq([])
      expect(flow.outcome).to end_with(' aims Trivial Surface Thoughts again.')
    end
  end
end
