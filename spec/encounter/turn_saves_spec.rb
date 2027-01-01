require 'spec_helper'
require 'rack/test'
require 'tmpdir'
require_relative '../../app'

# encounter_design.md → Saves at the start of a turn; turn_action_stub.md → Start Turn.
RSpec.describe 'Saves at the start of a turn', type: :request do
  include Rack::Test::Methods
  def app = Sinatra::Application

  SAVES_TAB = '0123456789abcdef'.freeze
  SAVES_PHONE = 'fedcba9876543210'.freeze
  let(:tmp) { Dir.mktmpdir('turn-saves') }
  let(:tab) { { 'REMOTE_ADDR' => '192.168.1.60', 'HTTP_COOKIE' => "crimson_device_id=#{SAVES_TAB}" } }
  let(:phone) { { 'REMOTE_ADDR' => '192.168.1.50', 'HTTP_COOKIE' => "crimson_device_id=#{SAVES_PHONE}" } }
  let(:other) { { 'REMOTE_ADDR' => '192.168.1.51', 'HTTP_COOKIE' => 'crimson_device_id=aaaabbbbccccdddd' } }
  let(:host) { { 'REMOTE_ADDR' => '127.0.0.1', 'HTTP_HOST' => 'localhost' } }
  let(:es) { Encounter.state }

  before do
    header 'Host', '192.168.1.10:4567'
    DeviceRegistry.instance_variable_set(:@instance, DeviceRegistry.new(File.join(tmp, 'devices.json')))
    DiceColors.instance_variable_set(:@instance, DiceColors.new(File.join(tmp, 'dice_colors.json')))
    PlayerRequests.instance = PlayerRequests.new
    ActionFlows.instance = ActionFlows.new
    TurnSaveFeed.instance = TurnSaveFeed.new
    Conditions.store = Conditions::Store.new({}, data_path: File.join(tmp, 'conditions.json'))
    Atlas.state = Atlas::State.new({}, data_path: File.join(tmp, 'atlas.json'))
    Encounter.state = Encounter::State.new({}, data_path: File.join(tmp, 'encounter.json'),
                                               creature_lookup: ->(id) { Creatures.lookup(id) })
    es.add_combatant('2003')
    es.reconcile_pcs(Creatures.player_controlled.map { |c| c[:id] })
    es.start_combat
    es.set_phase('combat')
    DeviceRegistry.instance.touch(SAVES_TAB)
    DeviceRegistry.instance.assign_dm(SAVES_TAB)
    DeviceRegistry.instance.touch(SAVES_PHONE)
    DeviceRegistry.instance.assign_character(SAVES_PHONE, 3)
    second = Creatures.player_controlled.map { |c| c[:id] }.find { |id| id.to_s != '3' }
    DeviceRegistry.instance.touch('aaaabbbbccccdddd')
    DeviceRegistry.instance.assign_character('aaaabbbbccccdddd', second)
  end

  after do
    DeviceRegistry.reset!
    DiceColors.reset!
    FileUtils.remove_entry(tmp) if File.exist?(tmp)
  end

  def wolf = es.combatants.find { |c| c[:creature_id].to_s == '2003' }
  def lira = es.combatants.find { |c| c[:creature_id].to_s == '3' }
  def conditions(c) = Conditions.store.instance_for(c[:creature_id])
  def bleeding(c) = conditions(c).state.afflictions['bleeding']
  def minor(c) = conditions(c).state.hp_damage[:minor].to_i

  # Bleeding, due now, on the creature whose turn waits to be started.
  def bleed(c)
    es.set_acting_combatant(c[:id])
    conditions(c).inflict_affliction('bleeding', inflicter_tier: 1, delta: 3, current_round: es.current_abs_round - 1)
    @potency = bleeding(c)[:potency]
  end

  def dm_post(path, params = {})
    post path, params, host
    last_response
  end

  def panel
    get '/encounter', {}, host
    expect(last_response.status).to eq(200)
    last_response.body[%r{<section class="turn-action".*?</section>}m]
  end

  def get_json(path, env)
    get path, {}, env
    [last_response.status, JSON.parse(last_response.body)]
  end

  def post_json(path, body, env)
    post path, JSON.generate(body), env.merge('CONTENT_TYPE' => 'application/json')
    [last_response.status, JSON.parse(last_response.body)]
  end

  def record(c) = es.turn_saves(c[:id])['bleeding']

  describe "on the DM's page" do
    it 'offers Start Turn, and no Roll, when no save is due' do
      es.set_acting_combatant(wolf[:id])
      expect(panel).to include('>Start Turn<', '>Automate Turn<')
      expect(panel).not_to include('ta-roll-saves', 'Afflictions due')
    end

    it 'lists the saves due with a Roll each, then Roll in place of Start Turn' do
      bleed(wolf)
      html = panel
      expect(html).to include('Afflictions due', 'Bleeding', 'Constitution save', "Potency #{@potency}")
      expect(html).to include('name="affliction" value="bleeding"', 'ta-roll-saves', '>Automate Turn<')
      expect(html).not_to include('>Start Turn<', 'rolls-wrapper')
    end

    it 'rolls without applying: the damage and the Potency show, editable, with Start Turn' do
      bleed(wolf)
      dm_post('/encounter/turn_saves/roll')
      expect(record(wolf)).to include(:dois, :amount, :potency)
      expect(bleeding(wolf)[:potency]).to eq(@potency)
      expect(minor(wolf)).to eq(0)
      html = panel
      expect(html).to include(%(name="amount[bleeding]" value="#{record(wolf)[:amount]}"),
                              %(name="potency[bleeding]" value="#{record(wolf)[:potency]}"), '>Start Turn<')
      expect(html).not_to include('ta-roll-saves')
    end

    it 'rolls one save by its own button' do
      bleed(wolf)
      dm_post('/encounter/turn_saves/roll', affliction: 'bleeding')
      expect(record(wolf)[:dois]).not_to be_nil
    end

    it 'lands the numbers the DM left when the turn starts' do
      bleed(wolf)
      dm_post('/encounter/turn_saves/roll')
      dm_post('/encounter/start_turn', amount: { bleeding: 4 }, potency: { bleeding: 2 })
      expect(es.turn_started?(wolf[:id])).to be true
      expect(minor(wolf)).to eq(4)
      expect(bleeding(wolf)[:potency]).to eq(2)
      expect(es.turn_saves(wolf[:id])).to eq({})
    end

    it 'ends an Affliction whose Potency the DM sets to 0, and deals nothing at 0' do
      bleed(wolf)
      dm_post('/encounter/turn_saves/roll')
      dm_post('/encounter/turn_saves/set', amount: { bleeding: 0 }, potency: { bleeding: 0 })
      dm_post('/encounter/start_turn')
      expect(minor(wolf)).to eq(0)
      expect(bleeding(wolf)).to be_nil
    end

    it 'rolls what is left when Start Turn is pressed by some other way' do
      bleed(wolf)
      dm_post('/encounter/start_turn')
      expect(es.pending_afflictions(wolf[:id])).to eq([])
    end

    it 'automates the turn with the numbers the DM left' do
      bleed(wolf)
      dm_post('/encounter/turn_saves/roll')
      dm_post('/encounter/automate_turn', amount: { bleeding: 5 }, potency: { bleeding: 1 })
      expect(minor(wolf)).to eq(5)
      expect(bleeding(wolf)[:potency]).to eq(1)
      expect(es.acting_combatant_id).not_to eq(wolf[:id])
    end

    it 'forgets a roll when the turn is handed to someone else' do
      bleed(wolf)
      dm_post('/encounter/turn_saves/roll')
      dm_post('/encounter/set_acting', combatant_id: lira[:id])
      dm_post('/encounter/set_acting', combatant_id: wolf[:id])
      expect(es.turn_saves(wolf[:id])).to eq({})
    end

    it "is the DM's alone" do
      bleed(wolf)
      post '/encounter/turn_saves/roll', {}, phone
      expect(es.turn_saves(wolf[:id])).to eq({})
    end
  end

  describe 'on the DM tablet' do
    it 'lists the saves, rolls them without dice, and changes what they do' do
      bleed(wolf)
      _, init = get_json('/api/initiative', tab)
      expect(init['prompts']).to eq([])
      expect(init['turn_saves']).to match([a_hash_including('name' => 'bleeding', 'label' => 'Bleeding', 'rolled' => false,
                                                            'phone' => false)])
      expect(init['turn_saves'].first['text']).to include('Constitution save', "Potency #{@potency}")

      expect(post_json('/api/dm/turn_saves/roll', {}, phone)[0]).to eq(403)
      expect(post_json('/api/dm/turn_saves/roll', {}, tab)[0]).to eq(200)
      row = get_json('/api/initiative', tab)[1]['turn_saves'].first
      expect(row).to include('rolled' => true, 'amount' => record(wolf)[:amount], 'potency' => record(wolf)[:potency],
                             'amount_label' => 'minor damage')

      expect(post_json('/api/dm/turn_saves/set', { affliction: 'bleeding', amount: 6, potency: 3 }, tab)[0]).to eq(200)
      expect(post_json('/api/dm/start_turn', {}, tab)[0]).to eq(200)
      expect(minor(wolf)).to eq(6)
      expect(bleeding(wolf)[:potency]).to eq(3)
      expect(get_json('/api/initiative', tab)[1]['turn_saves']).to eq([])
    end

    it 'refuses a number for a save not rolled' do
      bleed(wolf)
      expect(post_json('/api/dm/turn_saves/set', { affliction: 'bleeding', amount: 6 }, tab)[0]).to eq(404)
    end
  end

  describe "a player's own saves" do
    def save_prompt(env = phone) = get_json('/api/initiative', env)[1]['prompts'].find { |p| p['step'] == 'roll:save' }

    def roll_on_phone(dice)
      p = save_prompt
      post_json("/api/prompts/#{p['flow_id']}/#{p['task_id']}", { roll: { dice: dice, final: dice } }, phone)
    end

    it 'wait on the phone for the DM to approve them' do
      bleed(lira)
      p = save_prompt
      expect(p).to include('kind' => 'roll', 'status' => 'waiting', 'headline' => 'Your saves')
      expect(p['roll']).to include('locked' => true, 'name' => 'Constitution save')
      expect(p['waiting_for']).to eq('Waiting on the DM')
      expect(p['all_rolls'].size).to eq(1)
      expect(roll_on_phone([5] * p['roll']['dice_count'])[0]).to eq(422)
      expect(save_prompt(other)).to be_nil
      expect(get_json('/api/initiative', tab)[1]['turn_saves'].first).to include('phone' => true, 'approved' => false)
      expect(panel).to include('Approve', 'name="fudge[bleeding]"', 'name="circumstance[bleeding]"', 'Roll for')
    end

    it 'are rolled on the phone once approved, with the fudge and the Circumstance the DM set' do
      bleed(lira)
      tn = save_prompt['roll']['tn']
      dm_post('/encounter/turn_saves/approve', affliction: 'bleeding', fudge: { bleeding: 'success' },
                                               circumstance: { bleeding: '2' })
      p = save_prompt
      expect(p['roll']).to include('fudge' => 'success')
      expect(p['roll']).not_to include('locked')
      expect(p['waiting_for']).to be_nil
      expect(p['roll']['tn']).to eq(tn - 2)
      expect(panel).to include('Waiting for')

      n = p['roll']['dice_count']
      status, = roll_on_phone([10] * n)
      expect(status).to eq(200)
      expect(record(lira)).to include(dois: 2 * n + p['roll']['starting_value'], by: 'player')
      expect(bleeding(lira)[:potency]).to eq(@potency)
      expect(roll_on_phone([10] * n)[0]).to eq(409)

      rolled = save_prompt
      expect(rolled).to include('status' => 'approved')
      expect(rolled['all_rolls'].first).to include('final' => [10] * n)
      expect(get_json('/api/initiative', phone)[1]['turn_saves'].first).to include('rolled' => true)
    end

    it 'are thrown on every phone, until the turn ends' do
      bleed(lira)
      post_json('/api/dm/turn_saves/approve', { affliction: 'bleeding' }, tab)
      n = save_prompt['roll']['dice_count']
      roll_on_phone([7] * n)
      _, seen = get_json('/api/initiative', other)
      expect(seen['shared'].first['action_line']).to end_with("'s saves")
      expect(seen['shared'].first['rolls'].first).to include('final' => [7] * n, 'successes' => record(lira)[:dois])
      expect(seen['actions'].map { |a| a['flow_id'] }).to include(seen['shared'].first['flow_id'])

      dm_post('/encounter/start_turn')
      dm_post('/encounter/advance_turn')
      expect(get_json('/api/initiative', other)[1]['shared']).to eq([])
    end

    it 'are rolled without dice by the player, for nobody to watch' do
      bleed(lira)
      expect(post_json('/api/turn/saves/automate', {}, other)[0]).to eq(409)
      expect(post_json('/api/turn/saves/automate', {}, phone)[0]).to eq(200)
      expect(record(lira)).to include(by: 'player')
      expect(record(lira)[:dice]).to be_nil
      expect(save_prompt).to be_nil
      expect(get_json('/api/initiative', other)[1]['shared']).to eq([])
      expect(get_json('/api/initiative', phone)[1]['turn_saves'].first).to include('rolled' => true)
    end

    it 'are rolled without dice by the DM' do
      bleed(lira)
      dm_post('/encounter/turn_saves/roll', affliction: 'bleeding')
      expect(record(lira)).to include(by: 'dm')
      expect(save_prompt).to be_nil
    end

    it 'are not asked once the turn has started' do
      bleed(lira)
      dm_post('/encounter/start_turn')
      expect(save_prompt).to be_nil
      expect(get_json('/api/initiative', phone)[1]['turn_saves']).to eq([])
    end
  end

  # encounter_design.md → Free Saves.
  describe 'a Free Save against a Spell' do
    KEY = 'free_save_encounter_cast_confusion'.freeze

    def lay(c, names = %w[confused], escape: {})
      es.set_acting_combatant(c[:id])
      esc = { 'action' => 'free', 'attribute' => 'wis', 'spell' => 'Confusion', 'descriptors' => %w[enchantment], 'caster_tier' => 1 }.merge(escape)
      names.each { |n| conditions(c).apply_named_effect(n, source_id: "encounter:cast:Confusion:#{n}", turns: 4, metadata: { 'escape' => esc }) }
    end

    def names(c) = conditions(c).active_conditions.map { |x| x[:name].to_s }

    def set_result(c, stays) = es.note_turn_save(c[:id], KEY, dois: 0, amount: stays ? 1 : 0)

    it 'waits with the Afflictions, on the page and the DM tablet' do
      lay(wolf)
      bleed(wolf)
      expect(panel).to include('Bleeding', 'Confused (Confusion)', 'Wisdom save', 'ta-roll-saves')
      rows = get_json('/api/initiative', tab)[1]['turn_saves']
      expect(rows.map { |r| r['name'] }).to eq(['bleeding', KEY])
      expect(rows.last['text']).not_to include('Potency')
      dm_post('/encounter/turn_saves/roll')
      expect(es.turn_saves(wolf[:id]).keys).to eq(['bleeding', KEY])
      expect(names(wolf)).to include('confused')
      expect(panel).to include(%(<select name="amount[#{KEY}]"), 'Confused ends', '>Start Turn<')
    end

    it 'takes the modifiers of an Affliction save, the caster\'s Tier against it' do
      lay(wolf, escape: { 'caster_tier' => 0 })
      easy = get_json('/api/initiative', tab)[1]['turn_saves'].last['text'][/TN (\d+)/, 1].to_i
      lay(wolf, escape: { 'caster_tier' => 2 })
      hard = get_json('/api/initiative', tab)[1]['turn_saves'].last['text'][/TN (\d+)/, 1].to_i
      expect(hard).to be > easy
    end

    it 'ends every Condition its Spell laid when made, another Spell\'s staying' do
      lay(wolf, %w[confused stunned])
      conditions(wolf).apply_named_effect('confused', source_id: 'encounter:cast:Other:confused')
      set_result(wolf, false)
      dm_post('/encounter/start_turn')
      expect(names(wolf)).to eq(['confused'])
      expect(conditions(wolf).free_saves).to eq([])
    end

    it 'ends only what its Spell names (`ends`), and leaves the rest' do
      lay(wolf, %w[stunned prone], escape: { 'ends' => %w[stunned] })
      expect(conditions(wolf).free_saves.first[:conditions].map { |c| c[:name] }).to eq(%w[stunned])
      set_result(wolf, false)
      dm_post('/encounter/start_turn')
      expect(names(wolf)).to eq(['prone'])
      expect(conditions(wolf).free_saves).to eq([])
      expect(es.main_actions_remaining(wolf[:id])).to eq(Encounter::Config.main_actions_per_turn)
    end

    it 'is owed by a Creature that cannot act (paralyzed), whose turn comes up all the same' do
      lay(wolf, %w[paralyzed])
      es.set_acting_combatant(lira[:id])
      guard = 0
      while es.acting_combatant_id != wolf[:id] && (guard += 1) < 20
        dm_post('/encounter/start_turn')
        dm_post('/encounter/advance_turn')
      end
      expect(es.acting_combatant_id).to eq(wolf[:id])
      expect(es.free_saves_due(wolf[:id]).size).to eq(1)
    end

    it 'stays when failed, and is due again on the next turn only' do
      lay(wolf)
      set_result(wolf, true)
      dm_post('/encounter/start_turn')
      expect(names(wolf)).to include('confused')
      expect(es.free_saves_due(wolf[:id])).to eq([])
      dm_post('/encounter/advance_turn')
      guard = 0
      dm_post('/encounter/advance_turn') while es.acting_combatant_id != wolf[:id] && (guard += 1) < 20
      expect(es.free_saves_due(wolf[:id]).size).to eq(1)
      expect(es.turn_started?(wolf[:id])).to be false
    end

    it 'steps the Condition down with on_success: step_down' do
      lay(wolf, %w[blind], escape: { 'on_success' => 'step_down' })
      set_result(wolf, false)
      dm_post('/encounter/start_turn')
      expect(names(wolf)).to eq(['clouded_vision'])
      expect(conditions(wolf).free_saves.size).to eq(1)
    end

    it 'ends the Condition with the turn, on_success: end_of_turn' do
      lay(wolf, %w[paralyzed], escape: { 'on_success' => 'end_of_turn' })
      set_result(wolf, false)
      expect(get_json('/api/initiative', tab)[1]['turn_saves'].last['text']).to eq('Paralyzed ends after this turn')
      dm_post('/encounter/start_turn')
      expect(names(wolf)).to include('paralyzed')
      expect(conditions(wolf).free_saves).to eq([])
      expect(es.acting_combatant_id).to eq(wolf[:id])
      dm_post('/encounter/advance_turn')
      expect(names(wolf)).not_to include('paralyzed')
    end

    it 'keeps an on_success: end_of_turn Condition past the turn when failed' do
      lay(wolf, %w[paralyzed], escape: { 'on_success' => 'end_of_turn' })
      set_result(wolf, true)
      dm_post('/encounter/start_turn')
      dm_post('/encounter/advance_turn')
      expect(names(wolf)).to include('paralyzed')
      expect(conditions(wolf).free_saves.size).to eq(1)
    end

    it 'gives both paralyzing Tiers of Call of Kali Ma a save at the end of the turn' do
      [2, 3].each do |tier|
        expect(Abilities.lookup('Call of Kali Ma', axis_index: tier)['target_escape_save']).to eq('action' => 'free', 'when' => 'end of turn', 'attribute' => 'con')
      end
    end

    it "is changed by the DM, on the page's dropdown and the tablet's number" do
      lay(wolf)
      dm_post('/encounter/turn_saves/roll')
      post_json('/api/dm/turn_saves/set', { affliction: KEY, amount: 5 }, tab)
      expect(es.turn_saves(wolf[:id])[KEY]).to include(amount: 1)
      dm_post('/encounter/start_turn', amount: { KEY => '0' })
      expect(names(wolf)).to eq([])
    end

    it "is rolled once by the peaceful Phases' End Turn" do
      lay(wolf)
      rolls = 0
      allow(es).to receive(:resolve_free_save).and_wrap_original { |m, *a| rolls += 1; m.call(*a) }
      dm_post('/encounter/end_turn')
      expect(rolls).to eq(1)
    end

    it "is thrown on the player's tablet once approved" do
      lay(lira)
      dm_post('/encounter/turn_saves/approve', affliction: KEY)
      p = get_json('/api/initiative', phone)[1]['prompts'].find { |x| x['step'] == 'roll:save' }
      expect(p['roll']).to include('name' => 'Wisdom save')
      dice = [10] * p['roll']['dice_count']
      expect(post_json("/api/prompts/#{p['flow_id']}/#{p['task_id']}", { roll: { dice: dice, final: dice } }, phone)[0]).to eq(200)
      expect(get_json('/api/initiative', phone)[1]['turn_saves'].first['text']).to eq('Confused ends')
      dm_post('/encounter/start_turn')
      expect(names(lira)).to eq([])
    end
  end

  # encounter_design.md → Saves at the end of a turn.
  describe 'a Save at the end of a turn (Fear)' do
    let(:key) { 'free_save_encounter_cast_fear' }

    def scare(c, name = 'panicked')
      es.set_acting_combatant(c[:id])
      dm_post('/encounter/start_turn') unless es.turn_started?(c[:id])
      esc = { 'action' => 'free', 'when' => 'end of turn', 'attribute' => 'wis', 'on_success' => 'step_down', 'spell' => 'Fear', 'caster_tier' => 1 }
      conditions(c).apply_named_effect(name, source_id: "encounter:cast:Fear:#{name}", turns: 4, metadata: { 'escape' => esc })
    end

    def fear(c) = conditions(c).active_conditions.map { |x| x[:name].to_s } & %w[shaken frightened panicked]

    it 'holds the turn until it is rolled, then steps the Condition down as the turn ends' do
      scare(wolf)
      expect(panel).not_to include('End of turn saves')
      dm_post('/encounter/advance_turn')
      expect(es.acting_combatant_id).to eq(wolf[:id])
      expect(panel).to include('End of turn saves', 'Panicked (Fear)', 'ta-roll-saves')
      expect(panel).not_to include('Automate Turn')
      dm_post('/encounter/advance_turn') # a second press does not skip the save
      expect(es.acting_combatant_id).to eq(wolf[:id])
      dm_post('/encounter/turn_saves/roll')
      expect(panel).to include('Panicked becomes Frightened', '>End Turn<')
      dm_post('/encounter/start_turn', amount: { key => '0' })
      expect(es.acting_combatant_id).not_to eq(wolf[:id])
      expect(fear(wolf)).to eq(['frightened'])
      expect(conditions(wolf).free_saves.first[:conditions].first[:turns_left]).to eq(3)
      expect(conditions(wolf).free_saves(at: 'start of turn')).to eq([])
    end

    it 'goes panicked, frightened, shaken, nothing' do
      scare(wolf)
      seen = 3.times.map do
        conditions(wolf).end_free_save(key)
        fear(wolf)
      end
      expect(seen).to eq([['frightened'], ['shaken'], []])
    end

    { 'stunned' => 'Despair', 'paralyzed' => 'Paralysis' }.each do |name, spell|
      it "is owed by a #{name} creature too, whose turn is lost (#{spell})" do
        esc = { 'action' => 'free', 'when' => 'end of turn', 'attribute' => 'wis', 'spell' => spell, 'caster_tier' => 3 }
        conditions(wolf).apply_named_effect(name, source_id: "encounter:cast:#{spell}:#{name}", turns: 4, metadata: { 'escape' => esc })
        es.set_acting_combatant(wolf[:id])
        dm_post('/encounter/start_turn') unless es.turn_started?(wolf[:id])
        expect(panel).to include('>End Turn<')
        expect(panel).not_to match(/>\s*(Attack|Move|Cast)\s*</) if name == 'paralyzed'
        expect(es.main_actions_remaining(wolf[:id])).to eq(0) if name == 'stunned'
        dm_post('/encounter/advance_turn')
        expect(es.acting_combatant_id).to eq(wolf[:id])
        expect(panel).to include("#{name.capitalize} (#{spell})", 'ta-roll-saves')
        es.note_turn_save(wolf[:id], "free_save_encounter_cast_#{spell.downcase}", dois: 3, amount: 0)
        dm_post('/encounter/start_turn')
        expect(conditions(wolf).active_conditions.map { |x| x[:name].to_s }).not_to include(name)
        expect(es.acting_combatant_id).not_to eq(wolf[:id])
      end
    end

    it 'leaves the Condition when failed' do
      scare(wolf)
      dm_post('/encounter/advance_turn')
      es.note_turn_save(wolf[:id], key, dois: 0, amount: 1)
      dm_post('/encounter/start_turn')
      expect(fear(wolf)).to eq(['panicked'])
      expect(es.acting_combatant_id).not_to eq(wolf[:id])
    end

    it 'holds nothing for a turn that owes none, and is not owed twice by a turn given back' do
      scare(wolf)
      dm_post('/encounter/advance_turn')
      es.note_turn_save(wolf[:id], key, dois: 0, amount: 1)
      dm_post('/encounter/start_turn')
      dm_post('/encounter/back_turn')
      expect(es.acting_combatant_id).to eq(wolf[:id])
      dm_post('/encounter/advance_turn')
      expect(es.turn_ending?(wolf[:id])).to be false
      expect(es.acting_combatant_id).not_to eq(wolf[:id])
    end

    it 'is rolled once by Automate Turn, which waits for nothing' do
      scare(wolf)
      es.await_turn_start(wolf[:id])
      rolls = 0
      allow(es).to receive(:resolve_free_save).and_wrap_original { |m, *a| rolls += 1; m.call(*a) }
      dm_post('/encounter/automate_turn')
      expect(rolls).to eq(1)
      expect(es.turn_ending?(wolf[:id])).to be false
    end

    it "is rolled on the player's tablet after their End Turn, and ended from the DM tablet" do
      scare(lira)
      expect(post_json('/api/turn/requests', { key: 'end_turn' }, phone)[0]).to eq(200)
      mine = get_json('/api/initiative', phone)[1]
      expect(mine).to include('my_turn' => true, 'awaiting_start' => true, 'options' => [])
      expect(get_json('/api/initiative', tab)[1]).to include('turn_ending' => true)
      post_json('/api/dm/turn_saves/approve', { affliction: key }, tab)
      p = get_json('/api/initiative', phone)[1]['prompts'].find { |x| x['step'] == 'roll:save' }
      dice = [10] * p['roll']['dice_count']
      expect(post_json("/api/prompts/#{p['flow_id']}/#{p['task_id']}", { roll: { dice: dice, final: dice } }, phone)[0]).to eq(200)
      expect(post_json('/api/dm/start_turn', {}, tab)[0]).to eq(200)
      expect(fear(lira)).to eq(['frightened'])
      expect(es.acting_combatant_id).not_to eq(lira[:id])
    end

    it 'is kept over a restart' do
      scare(wolf)
      dm_post('/encounter/advance_turn')
      data = JSON.parse(File.read(File.join(tmp, 'encounter.json')))
      expect(data['combatants'].find { |c| c['id'] == wolf[:id] }['turn_ending']).to be true
    end
  end
end
