require 'spec_helper'
require 'rack/test'
require 'tmpdir'
require 'json'
require 'cgi'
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
    es.begin_long_cast(@mine[:id], spell_name: 'Whisper to Spirits', source: 'spell:Whisper to Spirits', spell_tier: 0,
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
  def dm_commits(flow, spell, dice:, successes: 0)
    post '/encounter/resolve_cast', JSON.generate(
      commit: true, flow_id: flow.id, spell_name: spell, spell: { name: spell },
      caster: { id: @mine[:id], dice: dice, speed: 0, successes: successes }, targets: []
    ), { 'REMOTE_ADDR' => '127.0.0.1', 'CONTENT_TYPE' => 'application/json' }
    JSON.parse(last_response.body)
  end

  it 'leaves nothing to do but stop the cast or end the turn' do
    opts = options
    expect(opts.reject { |o| o['disabled'] }.map { |o| o['key'] }).to contain_exactly('stop_cast:Whisper to Spirits', 'end_turn')
    expect(opts.find { |o| o['key'].start_with?('attack:') }['disabled_reason']).to eq('casting Whisper to Spirits')
    stop = opts.find { |o| o['key'] == 'stop_cast:Whisper to Spirits' }
    expect(stop).to include('label' => 'Stop casting: Whisper to Spirits', 'category' => 'free',
                            'detail' => 'Casting Whisper to Spirits: 17 minutes (3d10: 4 + 6 + 7), until 00:27')
  end

  it 'refuses any other action' do
    attack = options.find { |o| o['key'].start_with?('attack:') }
    post '/api/turn/requests', JSON.generate(key: attack['key'], dice: 4, target_id: es.combatants.last[:id]),
         player_env.merge('CONTENT_TYPE' => 'application/json')
    expect(last_response.status).to eq(422)
    expect(JSON.parse(last_response.body)['error']).to eq('casting Whisper to Spirits')
  end

  it 'stops the cast at once, with no approval from the Game Master' do
    expect(ask('stop_cast:Whisper to Spirits')['ok']).to be true
    expect(es.casting?(@mine[:id])).to be false
    expect(PlayerRequests.instance.for_turn(@mine[:id], PlayerRequests.turn_key(es, @mine[:id]))).to eq([])
    keys = options.reject { |o| o['disabled'] }.map { |o| o['key'] }
    expect(keys).to include(a_string_starting_with('attack:'))
    expect(keys).not_to include('stop_cast:Whisper to Spirits')
  end

  it 'lifts the casting Condition as it stops the cast' do
    mine = Conditions.store.instance_for(@mine[:creature_id])
    expect(mine.active_effect_names).to include('casting')
    ask('stop_cast:Whisper to Spirits')
    expect(mine.active_effect_names).not_to include('casting')
  end

  # encounter_design.md → Long Cast → Maintaining (author, 2026-12-08).
  describe 'on the turns after the one it was begun in' do
    before do
      es.advance_turn
      es.advance_turn until es.acting_combatant_id == @mine[:id]
      es.start_turn(@mine[:id])
    end

    it 'offers to maintain the cast, and says what ending the turn would cost' do
      opts = options
      expect(opts.reject { |o| o['disabled'] }.map { |o| o['key'] })
        .to contain_exactly('maintain_cast:Whisper to Spirits', 'stop_cast:Whisper to Spirits', 'end_turn')
      expect(opts.find { |o| o['key'] == 'maintain_cast:Whisper to Spirits' })
        .to include('label' => 'Maintain: Whisper to Spirits', 'name' => 'Maintain Whisper to Spirits', 'kind' => 'maintain_cast',
                    'category' => 'main', 'detail' => 'Takes both Main Actions.')
      expect(opts.find { |o| o['key'] == 'end_turn' }['detail'])
        .to eq('Whisper to Spirits is not maintained: it ends with your turn.')
    end

    it 'maintains it at once for both Main Actions, with no approval from the Game Master' do
      expect(ask('maintain_cast:Whisper to Spirits')['ok']).to be true
      expect(es.main_actions_remaining(@mine[:id])).to eq(0)
      expect(PlayerRequests.instance.for_turn(@mine[:id], PlayerRequests.turn_key(es, @mine[:id]))).to eq([])
      opts = options
      expect(opts.map { |o| o['key'] }).not_to include('maintain_cast:Whisper to Spirits')
      expect(opts.find { |o| o['key'] == 'end_turn' }['detail']).to eq('Finish your turn.')
      expect(ask('end_turn')['ok']).to be true
      expect(es.casting?(@mine[:id])).to be true
    end

    it 'ends the cast with a turn that was not given to it' do
      expect(ask('end_turn')['ok']).to be true
      expect(es.casting?(@mine[:id])).to be false
    end

    it 'cannot maintain it once a Main Action is spent' do
      es.spend_main_action(@mine[:id])
      expect(options.find { |o| o['key'] == 'maintain_cast:Whisper to Spirits' })
        .to include('disabled' => true, 'disabled_reason' => 'needs both Main Actions')
      post '/api/turn/requests', JSON.generate(key: 'maintain_cast:Whisper to Spirits'),
           player_env.merge('CONTENT_TYPE' => 'application/json')
      expect(last_response.status).to eq(422)
      expect(JSON.parse(last_response.body)['error']).to eq('needs both Main Actions')
    end
  end

  describe 'a casting Condition laid by hand' do
    # Laid on its own turn for three turns: the turn it is in is not one of them.
    before do
      es.cancel_long_cast(@mine[:id], 'Whisper to Spirits', reason: 'caller')
      es.add_condition(@mine[:id], 'casting', turns: 3)
    end

    it 'leaves nothing to do but stop casting or end the turn' do
      opts = options
      expect(opts.reject { |o| o['disabled'] }.map { |o| o['key'] }).to contain_exactly('stop_cast:casting', 'end_turn')
      expect(opts.find { |o| o['key'].start_with?('attack:') }['disabled_reason']).to eq('casting')
      expect(opts.find { |o| o['key'] == 'stop_cast:casting' })
        .to include('label' => 'Stop casting', 'category' => 'free', 'detail' => 'Casting: 4 turns left')
    end

    it 'is taken off by Stop casting' do
      expect(ask('stop_cast:casting')['ok']).to be true
      expect(es.cast_only?(@mine[:id])).to be false
      expect(options.reject { |o| o['disabled'] }.map { |o| o['key'] }).to include(a_string_starting_with('attack:'))
    end
  end

  it 'is stopped on the caster\'s own turn only' do
    other = es.combatants.find { |c| c[:id] != @mine[:id] }
    es.set_acting_combatant(other[:id])
    expect(options.map { |o| o['key'] }).not_to include('stop_cast:Whisper to Spirits')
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
        .to contain_exactly('cast:Whisper to Spirits', 'stop_cast:Whisper to Spirits', 'end_turn')
      finish = opts.find { |o| o['key'] == 'cast:Whisper to Spirits' }
      expect(finish).to include('label' => 'Finish: Whisper to Spirits', 'kind' => 'cast', 'mana_cost' => 0, 'target' => 'none')
      expect(finish['dice'].map { |d| d['dice'] }).to eq([4, 5, 6])
      expect(finish['detail']).not_to include('takes')
      expect(opts.find { |o| o['key'].start_with?('attack:') }['disabled_reason']).to eq('casting Whisper to Spirits')
    end

    it 'finishes it as a cast the Game Master confirms' do
      out = ask('cast:Whisper to Spirits', dice: 4)
      expect(out['ok']).to be(true), out.inspect
      flow = ActionFlows.instance.find(out['flow']['flow_id'])
      expect(flow.target_id).to be_nil
      expect(dm_commits(flow, 'Whisper to Spirits', dice: 4)).to include('finished' => true, 'mana_spent' => 0)
      expect(es.casting?(@mine[:id])).to be false
      expect(flow.outcome).to end_with(' cast Whisper to Spirits: no spirits.')
    end

    it 'tells the phones how many spirits came, and nothing of what they are' do
      flow = ActionFlows.instance.find(ask('cast:Whisper to Spirits', dice: 4)['flow']['flow_id'])
      dm_commits(flow, 'Whisper to Spirits', dice: 4, successes: 2)
      expect(flow.outcome).to end_with(' cast Whisper to Spirits: 2 spirits.')
      drawn = es.spell_draws(@mine[:id]).first[:lines]
      expect(drawn.size).to eq(2)
      %w[/api/prompts /api/history /api/initiative].each do |path|
        get path, {}, player_env
        body = last_response.body.force_encoding('UTF-8')
        expect(body).not_to include('Town Spirits', 'Spirit Interests', *drawn), path
      end
      get '/api/prompts', {}, player_env
      expect(JSON.parse(last_response.body)['news'].map { |n| n['text'] }).to eq([flow.outcome])
    end

    it 'shows what they are to the DM alone, on a DM device as on the server' do
      flow = ActionFlows.instance.find(ask('cast:Whisper to Spirits', dice: 4)['flow']['flow_id'])
      dm_commits(flow, 'Whisper to Spirits', dice: 4, successes: 2)
      drawn = es.spell_draws(@mine[:id]).first[:lines].map { |line| CGI.escapeHTML(line) }
      tablet = '41d5075b-aaaa-bbbb-cccc-000000000001'
      DeviceRegistry.instance.create(tablet)
      DeviceRegistry.instance.assign_dm(tablet)
      dm_device = { 'REMOTE_ADDR' => '192.168.1.60', 'HTTP_COOKIE' => "crimson_device_id=#{tablet}" }
      page = lambda do |path, env|
        get path, {}, env
        last_response.body.force_encoding('UTF-8')
      end
      expect(page.call('/encounter', player_env)).not_to include('Town Spirits')
      ['/encounter', '/dm'].each do |path|
        expect(page.call(path, dm_device)).to include(*drawn), path
        expect(page.call(path, { 'REMOTE_ADDR' => '127.0.0.1' })).to include(*drawn), path
      end
    end
  end

  describe 'beginning one' do
    before do
      es.cancel_long_cast(@mine[:id], 'Whisper to Spirits', reason: 'caller')
      allow(CreatureSheet).to receive(:spells).and_wrap_original do |original, *args|
        original.call(*args) + [{ tier: 0, names: ['Whisper to Spirits'] }]
      end
    end

    it 'asks for the Spell alone, as a Main Action' do
      opt = options.find { |o| o['key'] == 'cast:Whisper to Spirits' }
      expect(opt).to include('label' => 'Cast: Whisper to Spirits', 'category' => 'main', 'dice' => [],
                             'pool_cost' => 0, 'target' => 'self')
      expect(opt['detail']).to include('takes 3d10 minutes: no actions or reactions while casting, then you finish it')
    end

    it 'tells every phone the casting time, as it was rolled' do
      out = ask('cast:Whisper to Spirits')
      expect(out['ok']).to be(true), out.inspect
      flow = ActionFlows.instance.find(out['flow']['flow_id'])
      expect(dm_commits(flow, 'Whisper to Spirits', dice: 0)).to include('begun' => true)
      expect(flow.outcome).to match(/ begins casting Whisper to Spirits: \d+ minutes \(3d10: /)
      expect(es.casting(@mine[:id]).first).to include(spell_name: 'Whisper to Spirits', ready: false)
    end
  end
end
