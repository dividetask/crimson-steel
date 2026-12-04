require 'spec_helper'
require 'rack/test'
require 'tmpdir'
require 'json'
require_relative '../app'

# A Long Cast from the phone (docs/project/android_app.md → Actions;
# encounter_design.md → While casting).
RSpec.describe 'A Long Cast on the phone', type: :request do
  include Rack::Test::Methods
  def app = Sinatra::Application

  let(:tmp) { Dir.mktmpdir('long-cast-phone') }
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
    @round = 100
    Encounter.state = Encounter::State.new(
      {}, data_path: File.join(tmp, 'encounter.json'), creature_lookup: ->(id) { Creatures.lookup(id) },
          current_timestamp_fn: -> { { day_index: 0, round_of_day: @round } }, rounds_per_day: 14_400
    )
    get '/api/hello', {}, player_env
    DeviceRegistry.instance.assign_character(rack_mock_session.cookie_jar['crimson_device_id'], pc[:id])
    es.reconcile_pcs(Creatures.player_controlled.map { |c| c[:id] })
    es.start_combat
    es.set_phase('combat')
    @mine = es.combatants.find { |c| c[:creature_id].to_s == pc[:id].to_s }
    es.set_acting_combatant(@mine[:id])
    es.begin_turn_for(@mine[:id])
    es.begin_long_cast(@mine[:id], spell_name: 'Faint Hearsay', source: 'spell:Faint Hearsay', spell_tier: 0,
                                   cast_skill: 'perform_oratory', ends_on_round: 270,
                                   time: { unit: 'minutes', amount: 17, dice: '3d10', rolled: [4, 6, 7] })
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

  def ask(key, **more)
    post '/api/turn/requests', JSON.generate({ key: key }.merge(more)),
         player_env.merge('CONTENT_TYPE' => 'application/json')
    JSON.parse(last_response.body)
  end

  # The Game Master commits the cast a flow asked for.
  def dm_commits(flow, spell, dice:)
    post '/encounter/resolve_cast', JSON.generate(
      commit: true, flow_id: flow.id, spell_name: spell, spell: { name: spell },
      caster: { id: @mine[:id], dice: dice, speed: 0, successes: 0 }, targets: []
    ), { 'REMOTE_ADDR' => '127.0.0.1', 'CONTENT_TYPE' => 'application/json' }
    JSON.parse(last_response.body)
  end

  it 'leaves nothing to do but stop the cast or end the turn' do
    opts = options
    expect(opts.reject { |o| o['disabled'] }.map { |o| o['key'] }).to contain_exactly('stop_cast:Faint Hearsay', 'end_turn')
    expect(opts.find { |o| o['key'].start_with?('attack:') }['disabled_reason']).to eq('casting Faint Hearsay')
    stop = opts.find { |o| o['key'] == 'stop_cast:Faint Hearsay' }
    expect(stop).to include('label' => 'Stop casting: Faint Hearsay', 'category' => 'free',
                            'detail' => 'Casting Faint Hearsay: 17 minutes (3d10: 4 + 6 + 7), until 00:27')
  end

  it 'refuses any other action' do
    attack = options.find { |o| o['key'].start_with?('attack:') }
    post '/api/turn/requests', JSON.generate(key: attack['key'], dice: 4, target_id: es.combatants.last[:id]),
         player_env.merge('CONTENT_TYPE' => 'application/json')
    expect(last_response.status).to eq(422)
    expect(JSON.parse(last_response.body)['error']).to eq('casting Faint Hearsay')
  end

  it 'stops the cast at once, with no approval from the Game Master' do
    expect(ask('stop_cast:Faint Hearsay')['ok']).to be true
    expect(es.casting?(@mine[:id])).to be false
    expect(PlayerRequests.instance.for_turn(@mine[:id], PlayerRequests.turn_key(es, @mine[:id]))).to eq([])
    keys = options.reject { |o| o['disabled'] }.map { |o| o['key'] }
    expect(keys).to include(a_string_starting_with('attack:'))
    expect(keys).not_to include('stop_cast:Faint Hearsay')
  end

  it 'is stopped on the caster\'s own turn only' do
    other = es.combatants.find { |c| c[:id] != @mine[:id] }
    es.set_acting_combatant(other[:id])
    expect(options.map { |o| o['key'] }).not_to include('stop_cast:Faint Hearsay')
    expect(options.reject { |o| o['disabled'] }).to eq([])
  end

  describe 'when the time is up' do
    before do
      @round = 270
      allow_any_instance_of(Sinatra::Application).to receive(:roll_inputs_for).and_return(dice_cap: 6, competency_modifier: nil)
    end

    it 'offers to finish the cast, or to stop it' do
      opts = options
      expect(opts.reject { |o| o['disabled'] }.map { |o| o['key'] })
        .to contain_exactly('cast:Faint Hearsay', 'stop_cast:Faint Hearsay', 'end_turn')
      finish = opts.find { |o| o['key'] == 'cast:Faint Hearsay' }
      expect(finish).to include('label' => 'Finish: Faint Hearsay', 'kind' => 'cast', 'mana_cost' => 0, 'target' => 'none')
      expect(finish['dice'].map { |d| d['dice'] }).to eq([4, 5, 6])
      expect(finish['detail']).not_to include('takes')
      expect(opts.find { |o| o['key'].start_with?('attack:') }['disabled_reason']).to eq('casting Faint Hearsay')
    end

    it 'finishes it as a cast the Game Master confirms' do
      out = ask('cast:Faint Hearsay', dice: 4)
      expect(out['ok']).to be(true), out.inspect
      flow = ActionFlows.instance.find(out['flow']['flow_id'])
      expect(flow.target_id).to be_nil
      expect(dm_commits(flow, 'Faint Hearsay', dice: 4)).to include('finished' => true, 'mana_spent' => 0)
      expect(es.casting?(@mine[:id])).to be false
      # What the spirit tables drew is the Game Master's to tell.
      expect(flow.outcome).to end_with(' cast Faint Hearsay.')
    end
  end

  describe 'beginning one' do
    before do
      es.cancel_long_cast(@mine[:id], 'Faint Hearsay', reason: 'caller')
      allow(CreatureSheet).to receive(:spells).and_wrap_original do |original, *args|
        original.call(*args) + [{ tier: 0, names: ['Faint Hearsay'] }]
      end
    end

    it 'asks for the Spell alone, as a Main Action' do
      opt = options.find { |o| o['key'] == 'cast:Faint Hearsay' }
      expect(opt).to include('label' => 'Cast: Faint Hearsay', 'category' => 'main', 'dice' => [],
                             'pool_cost' => 0, 'target' => 'self')
      expect(opt['detail']).to include('takes 3d10 minutes: no actions or reactions while casting, then you finish it')
    end

    it 'tells every phone the casting time, as it was rolled' do
      out = ask('cast:Faint Hearsay')
      expect(out['ok']).to be(true), out.inspect
      flow = ActionFlows.instance.find(out['flow']['flow_id'])
      expect(dm_commits(flow, 'Faint Hearsay', dice: 0)).to include('begun' => true)
      expect(flow.outcome).to match(/ begins casting Faint Hearsay: \d+ minutes \(3d10: /)
      expect(es.casting(@mine[:id]).first).to include(spell_name: 'Faint Hearsay', ready: false)
    end
  end
end
