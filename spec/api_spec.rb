require 'spec_helper'
require 'rack/test'
require 'tmpdir'
require 'json'
require_relative '../app'

# JSON API for the Android app (lib/routes/api.rb, docs/project/android_app.md).
# The app is a player device identified by the crimson_device_id cookie; every
# endpoint answers for the Character the DM assigned to that device.
RSpec.describe 'Android app JSON API', type: :request do
  include Rack::Test::Methods
  def app = Sinatra::Application

  let(:tmp) { Dir.mktmpdir('api-spec') }
  let(:pc)  { Creatures.player_controlled.first }
  let(:player_env) { { 'REMOTE_ADDR' => '192.168.1.50' } }

  before do
    header 'Host', '192.168.1.10:4567'
    DeviceRegistry.instance_variable_set(:@instance, DeviceRegistry.new(File.join(tmp, 'devices.json')))
    PlayerRequests.instance = PlayerRequests.new
    # Another spec file's waiting checks would count in the DM's notices here.
    CheckRequests.instance = CheckRequests.new
    DiceColors.instance_variable_set(:@instance, DiceColors.new(File.join(tmp, 'dice_colors.json')))
    ActionFlows.instance = ActionFlows.new
    cond = Hash.new { |h, id| h[id] = Conditions::Instance.new }
    Encounter.state = Encounter::State.new(
      {}, data_path: File.join(tmp, 'encounter.json'),
      creature_lookup: ->(id) { Creatures.lookup(id) }, conditions_for: ->(id) { cond[id] }
    )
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

  # First request mints the device cookie; then the DM assigns the PC to it.
  def assign_device!
    api_get('/api/hello')
    device = rack_mock_session.cookie_jar['crimson_device_id']
    DeviceRegistry.instance.assign_character(device, pc[:id])
  end

  def start_combat_on_my_turn!
    es = Encounter.state
    es.reconcile_pcs(Creatures.player_controlled.map { |c| c[:id] })
    es.start_combat
    es.set_phase('combat')
    mine = es.combatants.find { |c| c[:creature_id].to_s == pc[:id].to_s }
    es.set_acting_combatant(mine[:id])
    es.begin_turn_for(mine[:id])
    mine
  end

  describe 'GET /api/hello' do
    it 'identifies the server and hands the device a cookie' do
      j = api_get('/api/hello')
      expect(last_response.status).to eq(200)
      expect(j).to include('ok' => true, 'service' => 'crimson-steel', 'character' => nil)
      expect(rack_mock_session.cookie_jar['crimson_device_id']).not_to be_nil
    end

    it 'reports the assigned Character once the DM assigns one' do
      assign_device!
      expect(api_get('/api/hello')['character']).to include('id' => pc[:id])
    end

    # docs/project/hotspot.md, "When a phone drops off it"
    it 'tells a phone that came in over the hotspot what rejoins it, and other devices nothing' do
      expect(api_get('/api/hello')).to include('hotspot' => nil, 'hotspot_password' => nil, 'hotspot_bssid' => nil)
      allow(Hotspot.instance).to receive(:join_for)
        .and_return(ssid: 'Crimson Steel', password: 'roll-for-initiative', bssid: 'a6:b1:c2:0d:ee:fe')
      expect(api_get('/api/hello')).to include('hotspot' => 'Crimson Steel', 'hotspot_password' => 'roll-for-initiative',
                                               'hotspot_bssid' => 'a6:b1:c2:0d:ee:fe')
    end
  end

  it 'answers 409 unassigned for Character endpoints until the device is assigned' do
    %w[/api/sheet /api/inventory /api/initiative /api/notes /api/scene].each do |path|
      j = api_get(path)
      expect(last_response.status).to eq(409), path
      expect(j['error']).to eq('unassigned')
    end
  end

  describe 'GET /api/sheet' do
    before { assign_device! }

    it 'returns the assigned Character with server-computed Rolls' do
      j = api_get('/api/sheet')
      expect(j['name']).to eq(pc[:name])
      expect(j['attributes'].map { |a| a['key'] }).to eq(%w[str dex con int wis cha])
      check = j['attributes'].first['check']
      expect(check).to include('name' => 'Strength check')
      expect(check['dice_count']).to be_a(Integer)
      expect(check['tn']).to be_between(DiceResolution.config.minimum_target_number,
                                        DiceResolution.config.maximum_target_number)
      skill = j['skills'].find { |s| s['roll'] }
      expect(skill['roll']['dice_count']).to eq(skill['dice'])
    end

    # docs/project/android_app.md → Sheet
    it 'sends the header line, Attribute changes, Skill letters, Conditions and Items' do
      acc = Creatures.lookup(pc[:id])
      j = api_get('/api/sheet')
      expect(j['title']).to eq(SheetLayout.header(acc, acc.tier))
      expect(j['title']).to start_with("Tier #{acc.tier}, Level #{acc.total_level} ")
      expect(j).to include('icon' => acc.creature_token, 'portrait' => acc.portrait)
      strength = j['attributes'].first
      expect(strength['parts']).to start_with("#{acc.base_attribute_value(:str)} base")
      expect(strength.keys).to include('up', 'down', 'save_rate', 'save_ranks')
      trained = j['skills'].find { |s| s['trained'] }
      expect(%w[A U O]).to include(trained['rate'])
      expect(trained['prowess']).to match(/\AProwess -?\d+ \(/)
      expect(j['skills'].reject { |s| s['trained'] }.map { |s| s['rate'] }.uniq).to eq([nil])
      expect(j['conditions']).to be_an(Array)
      expect(j['inventory']).to include('creature_id' => pc[:id], 'manageable' => true)
      expect(j['inventory'].keys).to include('equipped', 'inventory', 'sell')
    end

    # Ability Damage lowers the shown score (red "*"); Minor Ability Damage
    # is listed, Minor HP damage is not.
    it 'shows an Attribute less its Ability Damage, and lists Minor Ability Damage' do
      inst = Conditions::Instance.new
      inst.apply_ability_damage(:str, { minor: 2, moderate: 3 })
      inst.apply_hit_point_damage({ minor: 4 })
      allow(Conditions.store).to receive(:instance_for).and_call_original
      allow(Conditions.store).to receive(:instance_for).with(pc[:id]).and_return(inst)
      acc = Creatures.lookup(pc[:id])
      j = api_get('/api/sheet')
      strength = j['attributes'].first
      expect(strength['score']).to eq(acc.undamaged_attributes[:str] - 5)
      expect(strength['score']).to eq(acc.attribute_value(:str))
      expect(strength['down']).to be(true)
      expect(strength['parts']).to end_with('- 5 damage')
      names = j['conditions'].map { |c| c['name'] }
      expect(names).to include('Moderate Strength damage', 'Minor Strength damage')
      expect(names).not_to include('Minor damage')
    end

    it 'sends each Skill\'s Prowess, Perception\'s as one number, and each Ritual book on its own' do
      owner = "creature:#{pc[:id]}"
      Equipment.instance.add_item(owner, Equipment::Stack.normalize(item: 'Ritual book', name: 'Healing Manual',
                                                                     inscribed_spells: %w[ward]))
      j = api_get('/api/sheet')
      acc = Creatures.lookup(pc[:id])
      perception = Proficiencies::Compute.breakdown(key: 'perception', creature: acc)[:prowess]
      expect(j['perception_prowess']).to eq(perception)
      j['skills'].each { |sk| expect(sk['prowess_value']).to be_a(Integer), sk['key'] }
      book = j['spellbooks'].find { |b| b['name'].include?('Healing Manual') }
      expect(book['groups']).to be_an(Array)
    ensure
      idx = Equipment.instance.get_inventory(owner).find_index { |st| st.item_type == 'Ritual book' }
      Equipment.instance.remove_item(owner, idx) if idx
    end

    it 'sends a Cleric\'s Prayers: the Invocation rituals of their Sacred Rites' do
      acc = Creatures.lookup(pc[:id])
      allow(CreatureSheet).to receive(:sacred_rites_keys).and_call_original
      allow(CreatureSheet).to receive(:sacred_rites_keys).with(satisfy { |a| a.id == acc.id }).and_return(['Ward'])
      j = api_get('/api/sheet')
      expect(j['prayers'].first['names']).to eq(['Ward'])
      expect(j['prayers'].first['details'].first['name']).to eq('Ward')
    end

    it 'gives a named Stack its own icon ahead of its Type\'s' do
      app = Sinatra::Application.new!
      key = Equipment::Stack.normalize(item: 'Trinket', name: 'Orin (Key)')
      expect(app.send(:stack_icon_web_path, key)).to eq('/item_images/key.svg')
      expect(app.send(:item_icon_web_path, 'Ring of Shooting Stars')).to eq('/item_images/ring.svg')
    end

    it 'describes a known Spell for the Spells pop-up' do
      card = Sinatra::Application.new!.send(:api_spell_card, 'Ward')
      expect(card[:name]).to eq('Ward')
      expect(card[:meta]).to include('Range')
      expect(card[:description]).not_to be_empty
    end

    it 'never discards a Tattoo, which is part of its bearer' do
      owner = "creature:#{pc[:id]}"
      Equipment.instance.add_item(owner, Equipment::Stack.normalize(item: 'Tattoo of the Fox', tier: 1, guidance_bonus: 1))
      idx = Equipment.instance.get_inventory(owner).find_index { |st| st.item_type == 'Tattoo of the Fox' }
      post '/inventory/discard', { creature_id: pc[:id], index: idx }, player_env
      expect(Equipment.instance.get_inventory(owner).map(&:item_type)).to include('Tattoo of the Fox')
      row = api_get('/api/sheet')['inventory'].values_at('equipped', 'inventory').flatten.find { |r| r['name'].include?('Fox') }
      expect(row['category']).to eq('Tattoo')
      expect(row['magic']).to be(true)
    ensure
      Equipment.instance.remove_item(owner, idx) if idx
    end

    it 'sends the math behind each number, for the "?" on the sheet' do
      j = api_get('/api/sheet')
      vitals = j['vitals']
      expect(vitals['combat_pool']).to be_a(Integer)
      expect(vitals['math'].keys).to eq(%w[hp mana toxicity damage_reduction damage_resilience combat_pool])
      expect(vitals['math']['hp']).to include('title' => 'Hit Points')
      expect(vitals['math']['hp']['lines']).to all(be_a(String))
      expect(vitals['math']['combat_pool']['table']['head']).to eq(%w[Dice Each Cost Left])
      strength = j['attributes'].first
      expect(strength['math']['title']).to eq('Strength')
      expect(strength['check_math']['title']).to eq('Strength check')
      expect(strength['save_math']['title']).to eq('Strength save')
      j['skills'].each { |s| expect(s['math']['lines']).not_to be_empty, s['key'] }
    end

    it 'ends the math of every Check, Save and Skill on the dice and TN its Roll uses' do
      j = api_get('/api/sheet')
      pairs = j['attributes'].flat_map { |a| [[a['check'], a['check_math']], [a['save'], a['save_math']]] }
      pairs += j['skills'].select { |s| s['roll'] }.map { |s| [s['roll'], s['math']] }
      pairs.each do |roll, math|
        lines = math['lines']
        expect(lines.grep(/\ADice: /).first).to end_with("= #{roll['dice_count']}"), roll['name']
        expect(lines.grep(/\ATN: /).first[/\d+\z/].to_i).to eq(roll['tn']), roll['name']
      end
    end

    it 'sends no math for a Creature whose Tier is hidden: the math names the Tier' do
      record = Creatures.lookup(pc[:id]).record
      record[:hide_tier] = true
      j = api_get('/api/sheet')
      expect(j['tier']).to be_nil
      expect(j['vitals']['math']).to eq({})
      expect(j['attributes'].first.keys).not_to include('math', 'check_math', 'save_math')
      expect(j['skills'].first.keys).not_to include('math')
    ensure
      record[:hide_tier] = false
    end
  end

  describe 'GET /api/inventory' do
    before { assign_device! }

    it 'returns the same sections as the web inventory stub' do
      j = api_get('/api/inventory')
      expect(j.keys).to include('equipped', 'inventory', 'sell')
      expect(j['creature_id']).to eq(pc[:id])
    end
  end

  describe 'GET /api/initiative' do
    before { assign_device! }

    it 'redacts enemy vitals and marks the viewer' do
      start_combat_on_my_turn!
      j = api_get('/api/initiative')
      expect(j['combat_active']).to be true
      expect(j['order'].count { |r| r['is_you'] }).to eq(1)
      expect(j['order'].first.keys).not_to include('toxicity')
      # Status rows: a Player Character's vitals; an enemy's are hidden ("?" on the phone).
      pc_row = j['order'].find { |r| r['is_pc'] }
      expect(pc_row['hp']).to include('current', 'max')
      expect(pc_row['tier']).to be_a(Integer)
      enemy = j['order'].find { |r| !r['is_pc'] }
      if enemy
        expect(enemy).to include('hp' => { 'hidden' => true }, 'mana' => { 'hidden' => true }, 'conditions' => nil, 'tier' => nil)
      end
      expect(j['order'].map { |r| r['acted'] }).to all(be(true).or(be(false)))
    end

    it 'offers the Skills by category outside combat, and none of that in combat' do
      j = api_get('/api/initiative')
      expect(j['combat_active']).to be false
      expect(j['character_name']).to eq(pc[:name])
      cats = j['skill_categories'].to_h { |c| [c['name'], c['skills']] }
      expect(cats.keys).to include('Observation', 'Social', 'Physical', 'Knowledge')
      # Knowledge checks: one Lore (any) in place of every Lore; the DM picks which.
      expect(cats['Knowledge'].map { |sk| sk['key'] }.grep(/\Alore_/)).to eq(['lore_any'])
      perception = cats['Observation'].find { |sk| sk['key'] == 'perception' }
      expect(perception['roll']).to include('name' => 'Perception check', 'dice_count' => a_value > 0)
      cats.each_value { |skills| expect(skills.map { |sk| sk['key'] }).not_to include(a_string_ending_with('_')) }
      start_combat_on_my_turn!
      expect(api_get('/api/initiative')['skill_categories']).to eq([])
    end

    it "lists the player's turn options from the DM's turn-menu code on their turn" do
      start_combat_on_my_turn!
      j = api_get('/api/initiative')
      expect(j['my_turn']).to be true
      keys = j['options'].map { |o| o['key'] }
      expect(keys).to include('move', 'end_turn', 'attack:Unarmed')
      attack = j['options'].find { |o| o['key'] == 'attack:Unarmed' }
      expect(attack['dice'].first['dice']).to eq(Encounter::Config.main_action_minimum)
      # The skill it rolls, with its Dice Cap and bonus, for the dice picker.
      expect(attack['skill']).to include('name' => 'Martial')
      expect(attack['skill']['dice']).to eq(attack['dice'].last['dice'])
      expect(attack['name']).to eq('Unarmed')
      expect(j['me']['pool']['remaining']).to eq(j['me']['pool']['max'])
    end

    it 'sends a cast option its Tier (for the name colour) instead of writing it' do
      start_combat_on_my_turn!
      cast = api_get('/api/initiative')['options'].find { |o| o['kind'] == 'cast' }
      skip 'the assigned PC knows no spells' unless cast
      expect(cast['tier']).to be_a(Integer)
      expect(cast['detail']).not_to include('Tier')
      expect(cast['name']).not_to start_with('Cast')
    end

    it 'ties a sound to an action listed in config/action_sounds.yml, and serves it' do
      start_combat_on_my_turn!
      garroth = Creatures.player_controlled.find { |c| c[:name].start_with?('Garroth') }
      skip 'no Garroth in this campaign' unless garroth
      c = Encounter.state.combatants.find { |x| x[:creature_id].to_s == garroth[:id].to_s }
      opts = Sinatra::Application.new!.send(:api_turn_options, c)
      expect(opts.find { |o| o[:name] == 'Rage' }[:sound]).to eq('/sounds/RAGE_AGAIN.mp3')
      expect(opts.find { |o| o[:kind] == 'attack' }).not_to have_key(:sound)
      get '/sounds/RAGE_AGAIN.mp3', {}, player_env
      expect(last_response.status).to eq(200)
      expect(last_response.content_type).to include('audio/mpeg')
    end

    it 'shows an action ending an Ability with the Ability\'s icon, greyed' do
      app = Sinatra::Application.new!
      allow(SpellIcons).to receive(:web_path) { |n, *| n == 'Rage' ? '/spell_images/rage.png' : nil }
      expect(app.send(:api_ability_icon, 'Rage')).to eq(icon: '/spell_images/rage.png')
      expect(app.send(:api_ability_icon, 'End Rage')).to eq(icon: '/spell_images/rage.png', icon_ended: true)
    end

    it 'says how many creatures act before the player' do
      mine = start_combat_on_my_turn!
      expect(api_get('/api/initiative')['me']['creatures_before']).to eq(0)
      es = Encounter.state
      # Whoever acts right after the player: everyone else is ahead of them again.
      es.advance_turn
      ahead = es.turns_before(mine[:id])
      expect(ahead.length).to eq(es.combatants.length - 1)
      expect(api_get('/api/initiative')['me']['creatures_before']).to eq(ahead.uniq.length)
      # Each turn that ends leaves one fewer.
      es.advance_turn
      expect(api_get('/api/initiative')['me']['creatures_before']).to eq(ahead.uniq.length - 1)
    end

    it 'offers everything but moving and the turn out of combat (T-08; author, 2026-12-21)' do
      j = api_get('/api/initiative')
      expect(j['my_turn']).to be false
      kinds = j['options'].map { |o| o['kind'] }.uniq
      expect(kinds).to include('attack', 'maneuver')
      expect(kinds & %w[move five_foot_step end_turn]).to eq([])
    end

    it 'resolves an attack out of combat like one in combat, without starting a Combat' do
      j = api_get('/api/initiative')
      atk = j['options'].find { |o| o['kind'] == 'attack' && Array(o['dice']).any? { |d| d['affordable'] } }
      target = j['targets'].find { |t| !t['self'] }
      dice = atk['dice'].find { |d| d['affordable'] }['dice']
      res = api_post('/api/turn/requests', key: atk['key'], dice: dice, target_id: target['combatant_id'])
      expect(last_response.status).to eq(200), res.inspect
      expect(ActionFlows.instance.active.last.kind).to eq('attack')
      expect(Encounter.state.phase).not_to eq(:combat)
    end

    it 'resolves a maneuver out of combat' do
      # Reach is the map's business (maneuver_flow_spec); here only the phase matters.
      allow_any_instance_of(Sinatra::Application).to receive(:maneuver_blocked).and_return(nil)
      j = api_get('/api/initiative')
      opt = j['options'].find { |o| o['key'] == 'maneuver:bull_rush' }
      target = j['targets'].find { |t| !t['self'] }
      dice = opt['dice'].find { |d| d['affordable'] }['dice']
      res = api_post('/api/turn/requests', key: opt['key'], dice: dice, target_id: target['combatant_id'])
      expect(last_response.status).to eq(200), res.inspect
      expect(ActionFlows.instance.active.last.kind).to eq('maneuver')
    end

    it 'sends the out-of-combat view: vitals, items with their buttons, rituals (T-08)' do
      assign_device!
      d = api_get('/api/initiative')['downtime']
      expect(d['vitals']).to include('hp', 'hp_max', 'mana', 'toxicity', 'toxicity_threshold', 'afflictions', 'effects')
      d['items'].each do |it|
        expect(it['verbs']).to eq(it['thrown'] ? ['Throw'] : { 'potion' => ['Quaff'], 'scroll' => ['Read'], 'oil' => %w[Throw Apply] }.fetch(it['form'], ['Use']))
      end
      expect(d['rituals']).to be_an(Array)
      expect(api_get('/api/initiative').keys).to include('downtime')
    end

    it 'refuses a ritual above the Tier, or one not known (T-08)' do
      api_get('/api/initiative')
      api_post('/api/downtime/ritual', spell: 'No Such Ritual')
      expect(last_response.status).to eq(404)
    end

    it 'draws a ritual: gold and Mana paid once, and its cast begun' do
      Encounter.state = Encounter::State.new({}, data_path: File.join(tmp, 'encounter.json'),
                                                 creature_lookup: ->(id) { Creatures.lookup(id) })
      assign_device!
      owner = "creature:#{pc[:id]}"
      Equipment.instance.add_item(owner, Equipment::Stack.normalize(item: 'Gold', quantity: 100))
      allow(CreatureSheet).to receive(:rituals).and_return([{ tier: 0, names: ['Light'] }])
      Conditions.store.instance_for(pc[:id].to_s).set_mana_spent(amount: 0, mana_max: 100)
      before = api_get('/api/initiative')['downtime']
      gold = Equipment.instance.get_total_wealth(owner)
      api_post('/api/downtime/ritual', spell: 'Light')
      expect(last_response.status).to eq(200), last_response.body[0, 300]
      after = api_get('/api/initiative')['downtime']
      ritual = before['rituals'].first
      expect(gold - Equipment.instance.get_total_wealth(owner)).to eq(ritual['gold'])
      expect(before['vitals']['mana'] - after['vitals']['mana']).to eq(ritual['mana'])
      expect(after['casting'].size).to eq(before['casting'].size + 1)
    end

    it 'lets the DM tablet pass time, which gives the Combat Pools back (T-08)' do
      tablet = 'abcdef0123456789'
      DeviceRegistry.instance.create(tablet)
      DeviceRegistry.instance.assign_dm(tablet)
      dm_env = { 'REMOTE_ADDR' => '192.168.1.60', 'HTTP_COOKIE' => "crimson_device_id=#{tablet}", 'CONTENT_TYPE' => 'application/json' }
      before_ts = Chronicle.store.timestamp.dup
      post '/api/dm/time', JSON.generate(unit: 'hour', amount: 1), dm_env
      expect(last_response.status).to eq(200)
      expect(Chronicle.store.timestamp).not_to eq(before_ts)
      post '/api/dm/time', JSON.generate(unit: 'hour', amount: 1), player_env.merge('CONTENT_TYPE' => 'application/json')
      expect(last_response.status).to eq(403)
    end

    it 'runs the DM tablet group checks: public asks the player, Lore hides its type (T-08)' do
      tablet = 'abcdef0123456789'
      DeviceRegistry.instance.create(tablet)
      DeviceRegistry.instance.assign_dm(tablet)
      dm_env = { 'REMOTE_ADDR' => '192.168.1.60', 'HTTP_COOKIE' => "crimson_device_id=#{tablet}", 'CONTENT_TYPE' => 'application/json' }
      api_get('/api/initiative')
      GROUP_CHECKS.clear
      post '/api/dm/group_check', JSON.generate(public: false, skill: 'perception'), dm_env
      expect(last_response.status).to eq(200)
      silent = JSON.parse(last_response.body)['check']
      expect(silent['rolls']).to all(include('dice' => be_an(Array)))
      expect(api_get('/api/initiative')['group_checks']).to eq([])

      post '/api/dm/group_check', JSON.generate(public: true, skill: 'lore', lore: 'history', circumstance: 2), dm_env
      mine = api_get('/api/initiative')['group_checks']
      expect(mine.size).to eq(1)
      expect(mine.first).to include('title' => 'Lore check', 'params' => nil, 'dice' => nil)
      expect(mine.first.to_s).not_to include('History')
      api_post("/api/group_checks/#{mine.first['id']}/roll")
      rolled = api_get('/api/initiative')['group_checks'].first
      expect(rolled['dice'].size).to eq(rolled['dice_count'])
      expect(%w[Success Failure Fumble]).to include(rolled['outcome'])
      # The roll is in the History, its Lore TN kept to the DM.
      past = api_get('/api/history')['actions'].find { |h| h['flow_id'] == "roll-#{RollLog.store.recent(1).first['id']}" }
      expect(past['text']).to include('Lore check')
      expect(past['rolls'].first).to include('tn' => 0, 'dice' => rolled['dice'])

      pcs = Creatures.player_controlled.map { |x| x[:id].to_s }
      other = Creatures.list.find { |id, _| !pcs.include?(id.to_s) }
      npc = Encounter.state.add_combatant(other.first)
      if npc
        post '/api/dm/group_check', JSON.generate(public: true, npcs: [npc[:id]], pair: 1, circumstance: 1), dm_env
        opposed = JSON.parse(last_response.body)['check']
        expect(opposed['matches']).not_to be_empty
        # The finished silent check closed itself when this one started; the player's rolled part goes from their tablet.
        expect(GROUP_CHECKS.map { |g| g['id'] }).not_to include(silent['id'])
        checks = api_get('/api/initiative')['group_checks']
        expect(checks.size).to eq(1)
        mine = checks.first
        expect(mine['title']).to eq("Sense Motive check against #{opposed['rolls'].find { |r| r['side'] == 'npcs' }['name']}")
        expect(mine['params']).to match(/\ATN \d+(, Bonus [+−]\d+)?\z/)
      end
      GROUP_CHECKS.clear
    end

    it 'shows a player\'s public roll on the DM tablet until the DM closes it' do
      tablet = 'abcdef0123456789'
      DeviceRegistry.instance.create(tablet)
      DeviceRegistry.instance.assign_dm(tablet)
      dm_env = { 'REMOTE_ADDR' => '192.168.1.60', 'HTTP_COOKIE' => "crimson_device_id=#{tablet}", 'CONTENT_TYPE' => 'application/json' }
      post '/dm/roll', JSON.generate(creature_id: 'x', creature_name: 'Olga', roll_name: 'Survival', tn: 7, dice_count: 3,
                                     dice: [8, 2, 10], dois: 2), 'CONTENT_TYPE' => 'application/json'
      id = JSON.parse(last_response.body)['id']
      get '/api/initiative', {}, dm_env
      rolls = JSON.parse(last_response.body).dig('dm', 'rolls')
      expect(rolls.first).to include('flow_id' => "roll-#{id}")
      expect(rolls.first['text']).to include('Olga: Survival')
      post "/api/dm/rolls/#{id}/close", '', dm_env
      get '/api/initiative', {}, dm_env
      expect(JSON.parse(last_response.body).dig('dm', 'rolls').map { |r| r['flow_id'] }).not_to include("roll-#{id}")
    end

    it 'groups spells and rituals by Spell group for the tablet' do
      Creatures.player_controlled.each do |c|
        DeviceRegistry.instance.assign_character(rack_mock_session.cookie_jar['crimson_device_id'] || api_get('/api/hello') && rack_mock_session.cookie_jar['crimson_device_id'], c[:id])
        j = api_get('/api/initiative')
        j['options'].select { |o| o['kind'] == 'cast' && !o['label'].to_s.include?('channel') }.each do |o|
          expect(o['group']).to be_a(String), o['label']
        end
        (j.dig('downtime', 'ritual_families') || []).each do |f|
          expect(f).to include('key', 'name', 'description', 'versions', 'icon')
          expect(f['versions']).to all(include('name', 'tier', 'gold', 'allowed'))
        end
        api_get('/api/sheet')['spellbooks'].each { |b| expect(b['families']).to be_an(Array) }
      end
    end

    it 'gives an item at once, with no approval (out of combat)' do
      api_get('/api/initiative')
      GIVE_REQUESTS.clear
      owner = "creature:#{pc[:id]}"
      stacks = Equipment.instance.get_inventory(owner)
      ref = stacks.index { |st| st.quantity.to_i.positive? }
      skip 'the Character carries nothing' unless ref
      type = stacks[ref].item_type
      other = Encounter.state.combatants.find { |c| c[:creature_id].to_s != pc[:id].to_s }
      before = Equipment.instance.get_inventory("creature:#{other[:creature_id]}").select { |st| st.item_type == type }.sum { |st| st.quantity.to_i }
      api_post('/api/downtime/give', ref: ref, combatant_id: other[:id], quantity: 1)
      expect(last_response.status).to eq(200)
      after = Equipment.instance.get_inventory("creature:#{other[:creature_id]}").select { |st| st.item_type == type }.sum { |st| st.quantity.to_i }
      expect(after).to eq(before + 1)
      expect(GIVE_REQUESTS).to be_empty
    end

    it 'names a channel cast from an Item by the Item' do
      api_get('/api/initiative')
      es = Encounter.state
      c = es.combatants.first
      es.begin_concentration(c[:id], spell_name: 'Heal', source: 'x', spell_tier: 1, cast_skill: 'healing',
                                     mode: 'maintain', reservoir_reset: 'per_turn')
      es.label_held_cast(c[:id], 'Heal', 'Potion of Petty Healing')
      app = Sinatra::Application.new!
      expect(app.send(:held_cast_name, es.combatant(c[:id])[:concentration].last)).to eq('Potion of Petty Healing')
    end

    it 'gives every Combat Pool back when time passes out of combat (T-08)' do
      es = Encounter.state
      es.reconcile_pcs(Creatures.player_controlled.map { |c| c[:id] })
      c = es.combatants.first
      es.spend_combat_pool(c[:id], 2)
      expect(es.combat_pool_remaining(c[:id])).to be < es.get_combat_pool(c[:id])
      es.reset_all_combat_pools
      expect(es.combat_pool_remaining(c[:id])).to eq(es.get_combat_pool(c[:id]))
    end
  end

  describe 'turn requests' do
    before { assign_device! }

    it 'applies a Move at once, with no approval, spending its cost' do
      mine = start_combat_on_my_turn!
      pool_before = Encounter.state.combat_pool_remaining(mine[:id])
      j = api_post('/api/turn/requests', key: 'move')
      expect(last_response.status).to eq(200)
      expect(j['requests']).to eq([])
      expect(Encounter.state.combat_pool_remaining(mine[:id])).to eq(pool_before - Encounter::Config.move_cost)
    end

    it 'rejects a dice count outside the choices' do
      start_combat_on_my_turn!
      target = api_get('/api/initiative')['targets'].first
      api_post('/api/turn/requests', key: 'attack:Unarmed', dice: 99, target_id: target['combatant_id'])
      expect(last_response.status).to eq(422)
    end

    it "rejects a request when it is not the player's turn" do
      api_post('/api/turn/requests', key: 'move')
      expect(last_response.status).to eq(409)
    end

    it "drops the turn's requests once the turn moves on" do
      mine = start_combat_on_my_turn!
      api_post('/api/turn/requests', key: 'move')
      Encounter.state.advance_turn
      key = PlayerRequests.turn_key(Encounter.state, mine[:id])
      expect(PlayerRequests.instance.for_turn(mine[:id], key)).to eq([])
    end
  end

  describe 'player-driven attack flow' do
    let(:other_pc) { Creatures.player_controlled[1] }
    let(:dm_env) { { 'REMOTE_ADDR' => '127.0.0.1' } }

    def dm_post(path, params = {})
      header 'Host', 'localhost'
      post path, params, dm_env
      header 'Host', '192.168.1.10:4567'
    end

    # A second phone, assigned to another Player Character.
    def as_other_phone
      with_session(:other) do
        header 'Host', '192.168.1.10:4567'
        get '/api/hello', {}, 'REMOTE_ADDR' => '192.168.1.51'
        # Issued on the first request only.
        @other_device ||= last_response.headers['set-cookie'].to_s[/crimson_device_id=([^;]+)/, 1]
        DeviceRegistry.instance.assign_character(@other_device, other_pc[:id])
        yield
      end
    end

    def other_get(path)
      get path, {}, 'REMOTE_ADDR' => '192.168.1.51'
      JSON.parse(last_response.body)
    end

    def other_post(path, body)
      post path, JSON.generate(body), 'REMOTE_ADDR' => '192.168.1.51', 'CONTENT_TYPE' => 'application/json'
      JSON.parse(last_response.body)
    end

    before { assign_device! }

    # The DM tablet: a device the DM made a DM device (device_assignment.md).
    let(:tablet_env) do
      tab = '0123456789abcdef'
      DeviceRegistry.instance.touch(tab)
      DeviceRegistry.instance.assign_dm(tab)
      { 'REMOTE_ADDR' => '192.168.1.60', 'HTTP_COOKIE' => "crimson_device_id=#{tab}" }
    end

    def tablet_get(path)
      get path, {}, tablet_env
      JSON.parse(last_response.body)
    end

    def tablet_post(path, body = {})
      post path, JSON.generate(body), tablet_env.merge('CONTENT_TYPE' => 'application/json')
      JSON.parse(last_response.body)
    end

    # +defend+: give the target a turn first, so it has Combat Pool to defend with.
    def attack_other_pc!(defend: false)
      mine = start_combat_on_my_turn!
      if defend
        es = Encounter.state
        theirs = es.combatants.find { |c| c[:creature_id].to_s == other_pc[:id].to_s }
        es.begin_turn_for(theirs[:id])
        es.set_acting_combatant(mine[:id])
        es.begin_turn_for(mine[:id])
      end
      ini = api_get('/api/initiative')
      target = ini['targets'].find { |t| t['name'] == other_pc[:name] }
      expect(ini['targets'].last['self']).to be true
      # An ally's magic toxicity is on its target row (action_panel.md ⑩).
      expect(target['toxicity']).to include('current', 'threshold')
      atk = ini['options'].find { |o| o['kind'] == 'attack' && o['dice'].any? { |d| d['affordable'] } }
      dice = atk['dice'].find { |d| d['affordable'] }['dice']
      j = api_post('/api/turn/requests', key: atk['key'], dice: dice, target_id: target['combatant_id'])
      expect(last_response.status).to eq(200), j.inspect
      ActionFlows.instance.active.last
    end

    it 'lists targets for the attacker, enemies first' do
      start_combat_on_my_turn!
      targets = api_get('/api/initiative')['targets']
      expect(targets).not_to be_empty
      expect(targets.map { |t| t['enemy'] }).to eq(targets.map { |t| t['enemy'] }.sort_by { |e| e ? 0 : 1 })
    end

    it 'needs a target to attack' do
      start_combat_on_my_turn!
      atk = api_get('/api/initiative')['options'].find { |o| o['kind'] == 'attack' }
      api_post('/api/turn/requests', key: atk['key'], dice: 2)
      expect(last_response.status).to eq(422)
    end

    # The DM's builder reporting its state (public/js/ui/liveSync.js).
    def dm_sync(body)
      header 'Host', 'localhost'
      post '/encounter/live/sync', JSON.generate(body), dm_env.merge('CONTENT_TYPE' => 'application/json')
      header 'Host', '192.168.1.10:4567'
      JSON.parse(last_response.body)
    end

    def dm_json(path, body = {})
      header 'Host', 'localhost'
      post path, JSON.generate(body), dm_env.merge('CONTENT_TYPE' => 'application/json')
      header 'Host', '192.168.1.10:4567'
      JSON.parse(last_response.body)
    end

    def defense_step = { key: 'defense', options: [{ value: 'none', label: 'No defense' }, { value: 'dodge|2', group: 'dodge', label: '2', summary: 'Dodge — 2 dice' }] }

    def builder_rolls(n)
      [{ id: 'attacker', side: 'supporting', creature_name: 'me', roll_name: 'Attack', dice_count: n, tn: 7, starting_value: 0,
         bonus_penalty_list: [['Competency', 1]] },
       { id: 'defender', side: 'opposing', creature_name: 'them', roll_name: 'Dodge', dice_count: 2, tn: 7, starting_value: 0,
         bonus_penalty_list: [] }]
    end

    def target_defends!(flow, value)
      as_other_phone do
        d = other_get('/api/prompts')['prompts'].find { |p| p['step'] == 'defense' }
        other_post("/api/prompts/#{flow.id}/#{d['task_id']}", value: value)
      end
    end

    def roll_task(flow, id) = flow.roll_tasks.find { |t| t['roll']['roll_id'] == id }
    def release!(flow, id, body = {}) = tablet_post("/api/dm/flows/#{flow.id}/rolls/#{roll_task(flow, id)['id']}/release", body)

    def faces(flow, id, die)
      n = roll_task(flow, id)['roll']['dice_count']
      { roll: { dice: [die] * n, final: [die] * n } }
    end

    it 'runs a request on the server at once, the target and the attacker answering on their phones' do
      flow = attack_other_pc!(defend: true)
      expect(flow.stage).to eq('builder')
      expect(flow.server_run?).to be true
      # The target is asked for a Defense; the attacker cannot answer it.
      defense = as_other_phone { other_get('/api/prompts')['prompts'].find { |p| p['step'] == 'defense' } }
      expect(defense['options'].map { |o| o['value'] }).to include('none', 'dodge|2')
      api_post("/api/prompts/#{flow.id}/#{defense['task_id']}", value: 'none')
      expect(last_response.status).to eq(403)
      target_defends!(flow, 'dodge|2')

      # Both Rolls wait for the DM tablet's Approve.
      roll = api_get('/api/prompts')['prompts'].find { |p| p['step'] == 'roll:attacker' }
      expect(roll['roll']['locked']).to be true
      expect(roll['headline']).to start_with('Attacking with')
      release!(flow, 'attacker')
      release!(flow, 'defender')
      api_post("/api/prompts/#{flow.id}/#{roll['task_id']}", faces(flow, 'attacker', 10))
      expect(last_response.status).to eq(200)
      as_other_phone { other_post("/api/prompts/#{flow.id}/#{roll_task(flow, 'defender')['id']}", faces(flow, 'defender', 1)) }
      enchant = roll_task(flow, 'enchant')
      api_post("/api/prompts/#{flow.id}/#{enchant['id']}", faces(flow, 'enchant', 10)) if enchant

      # A hit waits for the DM tablet to apply it.
      expect(flow.status).to eq('active')
      expect(tablet_get('/api/initiative')['dm']['actions'].find { |a| a['flow_id'] == flow.id }).to include('commit' => true)
      tablet_post("/api/dm/flows/#{flow.id}/command", action: 'commit')
      expect(flow.status).to eq('done')
      # Everyone hears what happened.
      news = as_other_phone { other_get('/api/prompts')['news'] }
      expect(news.map { |n| n['text'] }.first).to match(/\A#{flow.actor_name} (critically )?hit #{other_pc[:name]}/)
      expect(api_get('/api/initiative')['news'].first['yours']).to be true
      # And it is in the History, under its Round, with the attacker's dice.
      past = api_get('/api/history')['actions'].first
      expect(past).to include('flow_id' => flow.id, 'text' => news.first['text'], 'round' => Encounter.state.round_label, 'yours' => true)
      expect(past['rolls'].map { |r| r['final'] }).to all(be_an(Array))
    end

    it "asks a player on their phone during an attack the DM started, until the DM chooses for them" do
      mine = start_combat_on_my_turn!
      enemy = Encounter.state.combatants.find { |c| c[:id] != mine[:id] }
      res = dm_sync(kind: 'attack', actor_id: enemy[:id], choices: { target: mine[:id].to_s }, target_id: mine[:id],
                    action_label: 'Claws', step: defense_step)
      flow = ActionFlows.instance.find(res['flow_id'])
      expect(flow.dm_started?).to be true
      prompt = api_get('/api/prompts')['prompts'].first
      expect(prompt).to include('step' => 'defense', 'title' => 'Choose your defense')
      expect(api_get('/api/initiative')['busy']).to be false # someone else's action
      # The DM picks in the builder, which moves on: the prompt goes away.
      dm_sync(flow_id: flow.id, kind: 'attack', actor_id: enemy[:id], choices: { target: mine[:id].to_s, defense: 'none' }, step: nil)
      expect(api_get('/api/prompts')['prompts']).to eq([])
      # The builder is closed without committing: the flow is dropped.
      expect(dm_sync(flow_id: flow.id, idle: true)['status']).to eq('cancelled')
    end

    it 'keeps an action going while the DM is on another page, and reopens it where it was' do
      mine = start_combat_on_my_turn!
      enemy = Encounter.state.combatants.find { |c| c[:id] != mine[:id] }
      res = dm_sync(kind: 'attack', actor_id: enemy[:id], choices: { target: mine[:id].to_s, action: 'Claws|2' },
                    target_id: mine[:id], step: defense_step)
      # The DM goes to another page: the prompt stays, and the player can answer.
      prompt = api_get('/api/prompts')['prompts'].first
      api_post("/api/prompts/#{res['flow_id']}/#{prompt['task_id']}", value: 'none')
      expect(last_response.status).to eq(200)
      # Back on the Encounter page: the action is listed to reopen, with its choices in order.
      header 'Host', 'localhost'
      get '/encounter/live/open', {}, dm_env
      expect(JSON.parse(last_response.body)['flows'].map { |f| f['flow_id'] }).to include(res['flow_id'])
      get "/encounter/flows/#{res['flow_id']}/prefill", {}, dm_env
      pre = JSON.parse(last_response.body)
      expect(pre['resumed']).to be true
      expect(pre['choices']).to eq([['target', mine[:id].to_s], ['action', 'Claws|2']])
      # The reopened builder reaches the step again and gets the answer.
      res2 = dm_sync(flow_id: res['flow_id'], kind: 'attack', actor_id: enemy[:id], choices: pre['choices'].to_h,
                     target_id: mine[:id], step: defense_step)
      expect(res2['answer']).to eq('step' => 'defense', 'value' => 'none')
    end

    it 'leaves a request run on the DM tablet out of the notices on every DM page' do
      attack_other_pc!
      header 'Host', 'localhost'
      get '/status', {}, dm_env
      expect(last_response.body).to include('id="dm-notices"')
      expect(last_response.body).not_to include('Player actions <b>', '/approve?go=encounter')
    end

    it 'lets a player ask for a Free action on someone else’s turn, but nothing else' do
      mine = start_combat_on_my_turn!
      other = Encounter.state.combatants.find { |c| c[:id] != mine[:id] }
      Encounter.state.set_acting_combatant(other[:id])
      ini = api_get('/api/initiative')
      expect(ini['my_turn']).to be false
      expect(ini['options'].map { |o| o['category'] }.uniq - ['free']).to eq([])
      expect(ini['options'].map { |o| o['kind'] }).not_to include('end_turn')
      api_post('/api/turn/requests', key: 'move')
      expect(last_response.status).to eq(409)
    end

    it 'shows every phone in combat the rolls the DM shared' do
      mine = start_combat_on_my_turn!
      enemy = Encounter.state.combatants.find { |c| c[:id] != mine[:id] }
      rolls = [{ id: 'attacker', side: 'supporting', creature_name: 'x', roll_name: 'Attack', dice_count: 2, tn: 7 }]
      res = dm_sync(kind: 'attack', actor_id: enemy[:id], choices: { target: mine[:id].to_s, action: 'Claws|2' },
                    target_id: mine[:id], rolls: rolls)
      expect(api_get('/api/initiative')['shared']).to eq([])
      # Every phone sees the action in play, rolling in it or not (its dice once shared).
      watching = api_get('/api/initiative')['actions'].find { |a| a['flow_id'] == res['flow_id'] }
      expect(watching['action_line']).to end_with('Attacks You with Claws')
      expect(watching['rolls'].first['final']).to be_nil
      dm_json("/encounter/live/#{res['flow_id']}/share", rolls: { attacker: { dice: [3, 9], final: [3, 9] } })
      shared = api_get('/api/initiative')['shared']
      expect(shared.first["action_line"]).to eq("#{ActionFlows.instance.find(res["flow_id"]).actor_name} Attacks You with Claws")
      expect(shared.first['rolls'].first).to include('final' => [3, 9], 'successes' => 1)
    end

    it "takes the dice off every phone when the turn ends" do
      mine = start_combat_on_my_turn!
      enemy = Encounter.state.combatants.find { |c| c[:id] != mine[:id] }
      Encounter.state.set_acting_combatant(enemy[:id])
      Encounter.state.start_turn(enemy[:id])
      rolls = [{ id: 'attacker', side: 'supporting', creature_name: 'x', roll_name: 'Attack', dice_count: 2, tn: 7 }]
      res = dm_sync(kind: 'attack', actor_id: enemy[:id], choices: { target: mine[:id].to_s, action: 'Claws|2' },
                    target_id: mine[:id], rolls: rolls)
      dm_json("/encounter/live/#{res['flow_id']}/share", rolls: { attacker: { dice: [3, 9], final: [3, 9] } })
      ActionFlows.instance.find(res['flow_id']).done!('x hit you.')
      before = api_get('/api/initiative')
      expect(before['shared']).not_to be_empty
      expect(before['actions']).not_to be_empty
      expect(api_get('/api/prompts')['table_clears']).to eq(before['table_clears'])

      dm_post('/encounter/advance_turn')
      after = api_get('/api/initiative')
      expect(after['shared']).to eq([])
      expect(after['actions']).to eq([])
      expect(after['table_clears']).to eq(before['table_clears'] + 1)
      # What happened is still said, as before.
      expect(after['news'].map { |n| n['text'] }).to include('x hit you.')
    end

    it 'keeps what happened for the History: the outcome, the Round, and the Rolls that were shared' do
      RollLog.store.clear!
      expect(api_get('/api/history')['actions']).to eq([])
      mine = start_combat_on_my_turn!
      enemy = Encounter.state.combatants.find { |c| c[:id] != mine[:id] }
      rolls = [{ id: 'attacker', side: 'supporting', creature_name: 'x', roll_name: 'Attack', dice_count: 2, tn: 7 },
               { id: 'defender', side: 'opposing', creature_name: 'y', roll_name: 'Dodge', dice_count: 2, tn: 7 }]
      res = dm_sync(kind: 'attack', actor_id: enemy[:id], choices: { target: mine[:id].to_s, action: 'Claws|2' },
                    target_id: mine[:id], rolls: rolls)
      # Only the attack roll is shared; the Dodge was never rolled.
      dm_json("/encounter/live/#{res['flow_id']}/share", rolls: { attacker: { dice: [3, 9], final: [3, 9] } })
      flow = ActionFlows.instance.find(res['flow_id'])
      expect(api_get('/api/history')['actions']).to eq([]) # not committed yet
      flow.done!('x hit you.', round: Encounter.state.round_label)

      # Still there once the turn has ended and the dice have left the screen.
      dm_post('/encounter/advance_turn')
      expect(api_get('/api/initiative')['actions']).to eq([])
      past = api_get('/api/history')['actions']
      expect(past.length).to eq(1)
      expect(past.first).to include('flow_id' => flow.id, 'text' => 'x hit you.', 'round' => 'Round 1', 'yours' => false)
      expect(past.first['action_line']).to end_with('Attacks You with Claws')
      expect(past.first['rolls'].map { |r| r['final'] }).to eq([[3, 9]])
      expect(past.first['rolls'].first).to include('successes' => 1, 'tn' => 7)
    end

    it 'fudges a player’s roll on their phone only, set when the DM tablet approves it' do
      flow = attack_other_pc!(defend: true)
      target_defends!(flow, 'dodge|2')
      # Each Roll waits for the DM tablet's Approve, the target's too.
      dfn = roll_task(flow, 'defender')
      early = as_other_phone { other_post("/api/prompts/#{flow.id}/#{dfn['id']}", faces(flow, 'defender', 1)) }
      expect(early['error']).to eq('wait for the DM to approve your roll')
      release!(flow, 'attacker', fudge: 'crit')
      mine = api_get('/api/prompts')['prompts'].find { |p| p['step'] == 'roll:attacker' }
      expect(mine['roll']['fudge']).to eq('crit')
      expect(mine['roll']['locked']).to be_falsey
      # Nobody else learns of it: not in anyone's list of rolls, nor the target's own prompt.
      expect(mine['all_rolls'].map(&:keys).flatten).not_to include('fudge')
      theirs = as_other_phone { other_get('/api/prompts')['prompts'].find { |p| p['step'] == 'roll:defender' } }
      expect(theirs['roll']).not_to have_key('fudge')
      expect(theirs['roll']['locked']).to be(true)
      release!(flow, 'defender', fudge: 'fumble')
      theirs = as_other_phone { other_get('/api/prompts')['prompts'].find { |p| p['step'] == 'roll:defender' } }
      expect(theirs['roll']['fudge']).to eq('fumble')
      expect(theirs['roll']['locked']).to be_falsey
      rolled = as_other_phone { other_post("/api/prompts/#{flow.id}/#{dfn['id']}", faces(flow, 'defender', 1)) }
      expect(rolled['ok']).to be(true)
      release!(flow, 'defender', fudge: 'success')
      expect(last_response.status).to eq(422) # already rolled
    end

    it 'keeps the live builder DM-only' do
      post '/encounter/live/sync', JSON.generate(kind: 'attack', actor_id: 1), player_env.merge('CONTENT_TYPE' => 'application/json')
      expect(last_response.status).to eq(403)
    end

    def request_option(match, body = {})
      ini = api_get('/api/initiative')
      opt = ini['options'].find { |o| match.call(o) }
      skip 'no such option for this character' unless opt
      body = body.dup
      body[:dice] ||= opt['dice'].find { |d| d['affordable'] }&.dig('dice')
      j = api_post('/api/turn/requests', { key: opt['key'] }.merge(body.compact))
      expect(last_response.status).to eq(200), j.inspect
      [opt, ActionFlows.instance.active.last]
    end

    it 'runs a spell or ability request on the server at once, listed on the DM’s page as on the DM tablet' do
      start_combat_on_my_turn!
      target = api_get('/api/initiative')['targets'].find { |t| t['name'] == other_pc[:name] }
      opt, flow = request_option(->(o) { o['kind'] == 'cast' && o['name'] == 'Biting Words' && !o['disabled'] },
                                 dice: nil, target_id: target['combatant_id'])
      expect(opt['target']).to eq('creature')
      expect(flow).to have_attributes(stage: 'builder', server_run?: true)
      expect(flow.prefill[:choices].map(&:first).first(3)).to eq(%w[spell dice target])
      header 'Host', 'localhost'
      get '/encounter/flows_panel', {}, dm_env
      expect(last_response.body.force_encoding('UTF-8')).to include('On the DM tablet')
      expect(last_response.body).not_to include('Open in Cast builder')
    end

    it 'applies a Move and End Turn at once, with no approval' do
      mine = start_combat_on_my_turn!
      pool = Encounter.state.combat_pool_remaining(mine[:id])
      api_post('/api/turn/requests', key: 'move')
      expect(last_response.status).to eq(200)
      expect(Encounter.state.combat_pool_remaining(mine[:id])).to eq(pool - Encounter::Config.move_cost)
      expect(api_get('/api/initiative')['requests']).to eq([])
      header 'Host', 'localhost'
      get '/encounter/live/turn', {}, dm_env
      before = JSON.parse(last_response.body)['turn']
      expect(before).not_to be_nil
      header 'Host', '192.168.1.10:4567'
      expect(api_post('/api/turn/requests', key: 'end_turn')).to include('ok' => true, 'ended' => true)
      expect(Encounter.state.acting_combatant_id).not_to eq(mine[:id])
      # The DM's page hears of it: the turn it shows is no longer the one in play.
      header 'Host', 'localhost'
      get '/encounter/live/turn', {}, dm_env
      expect(JSON.parse(last_response.body)['turn']).not_to eq(before)
      header 'Host', '192.168.1.10:4567'
      # No longer theirs to end.
      api_post('/api/turn/requests', key: 'end_turn')
      expect(last_response.status).to eq(409)
    end

    it 'does not end the turn while one of the player’s own actions is under way' do
      flow = attack_other_pc!
      api_post('/api/turn/requests', key: 'end_turn')
      expect(last_response.status).to eq(409)
      expect(JSON.parse(last_response.body)['error']).to start_with('roll your dice first')
      expect(Encounter.state.acting_combatant_id).to eq(flow.actor_id)
    end

    it 'holds up new requests only while a die roll waits on the player' do
      flow = attack_other_pc!(defend: true)
      expect(api_get('/api/initiative')['busy']).to be false # the target is choosing its Defense
      target_defends!(flow, 'none')
      expect(api_get('/api/initiative')['busy']).to be true # the attack waits on the DM's Approve, then the player
      api_post('/api/turn/requests', key: 'move')
      expect(last_response.status).to eq(409)
      expect(JSON.parse(last_response.body)['error']).to include('roll your dice first')
      release!(flow, 'attacker')
      api_post("/api/prompts/#{flow.id}/#{roll_task(flow, 'attacker')['id']}", faces(flow, 'attacker', 5))
      enchant = roll_task(flow, 'enchant')
      api_post("/api/prompts/#{flow.id}/#{enchant['id']}", faces(flow, 'enchant', 5)) if enchant
      expect(api_get('/api/initiative')['busy']).to be false
    end

    it 'does not hold up actions for a spell that rolls nothing: it is cast at once' do
      start_combat_on_my_turn!
      me_id = api_get('/api/initiative')['me']['combatant_id']
      light = api_get('/api/initiative')['options'].find { |o| o['kind'] == 'cast' && o['name'] == 'Light' && !o['disabled'] }
      skip 'no Light for this character' unless light
      j = api_post('/api/turn/requests', key: light['key'], target_id: me_id)
      expect(last_response.status).to eq(200), j.inspect
      expect(ActionFlows.instance.find(j.dig('flow', 'flow_id')).status).to eq('done')
      expect(api_get('/api/initiative')['busy']).to be false
    end

    it 'keeps the DM tablet’s actions DM-only' do
      flow = attack_other_pc!
      post "/api/dm/flows/#{flow.id}/rolls/#{roll_task(flow, 'attacker')['id']}/release", '{}',
           player_env.merge('CONTENT_TYPE' => 'application/json')
      expect(last_response.status).to eq(403)
      expect(api_get('/api/prompts')['prompts'].find { |p| p['step'] == 'roll:attacker' }['roll']['locked']).to be true
    end
  end

  # encounter_design.md → Sheathed and drawn weapons (author, 2026-12-21).
  describe 'sheathed and drawn weapons' do
    let(:owner) { "creature:#{pc[:id]}" }
    before do
      assign_device!
      Encounter.state.reconcile_pcs(Creatures.player_controlled.map { |c| c[:id] })
    end
    after { Equipment.instance.sheathe_all(owner) }

    def options = api_get('/api/initiative')['options']
    def crossbow_stack = Equipment.instance.get_inventory(owner).find { |st| st.item_type == 'Hand crossbow' && st.equipped }

    it 'starts a carried weapon sheathed: no attack with it, only Draw' do
      expect(crossbow_stack.drawn).to be false
      expect(options.map { |o| o['key'] }).not_to include('attack:Hand crossbow')
      draw = options.find { |o| o['key'] == 'draw_weapon:Hand crossbow' }
      expect(draw).to include('kind' => 'draw_weapon', 'category' => 'main')
      # Unarmed is never sheathed.
      expect(options.map { |o| o['key'] }).to include('attack:Unarmed')
    end

    it 'draws a weapon at once out of combat, then Sheathe weapons puts them all away' do
      api_post('/api/turn/requests', key: 'draw_weapon:Hand crossbow')
      expect(last_response.status).to eq(200), last_response.body
      expect(crossbow_stack.drawn).to be true
      expect(options.map { |o| o['key'] }).to include('attack:Hand crossbow', 'sheathe')
      api_post('/api/turn/requests', key: 'sheathe')
      expect(crossbow_stack.drawn).to be false
    end

    it 'spends a Main Action to draw in combat' do
      mine = start_combat_on_my_turn!
      before = Encounter.state.main_actions_remaining(mine[:id])
      api_post('/api/turn/requests', key: 'draw_weapon:Hand crossbow')
      expect(last_response.status).to eq(200)
      expect(Encounter.state.main_actions_remaining(mine[:id])).to eq(before - 1)
    end

    it 'unequipping a weapon sheathes it' do
      Equipment.instance.set_drawn(owner, crossbow_stack.to_h, true)
      st = Equipment.instance.unequip_stack(owner, crossbow_stack.to_h)
      expect(st.drawn).to be false
      Equipment.instance.equip_stack(owner, st.to_h)
    end

    it 'asks whether to sheathe as the phase leaves combat, until answered' do
      start_combat_on_my_turn!
      api_post('/api/turn/requests', key: 'draw_weapon:Hand crossbow')
      Encounter.state.set_phase(:social)
      expect(api_get('/api/initiative')['downtime']['sheathe_prompt']).to eq(['Hand crossbow'])
      api_post('/api/downtime/sheathe', sheathe: false)
      expect(last_response.status).to eq(200)
      expect(api_get('/api/initiative')['downtime']['sheathe_prompt']).to be_nil
      expect(crossbow_stack.drawn).to be true
    end

    it 'lets the DM draw for the acting Combatant from the turn menu' do
      mine = start_combat_on_my_turn!
      dm_env = { 'REMOTE_ADDR' => '127.0.0.1' }
      header 'Host', 'localhost'
      get '/encounter', {}, dm_env
      expect(last_response.body).to include('action="/encounter/draw_weapon"').and include('Draw Hand crossbow')
      post '/encounter/draw_weapon', { combatant_id: mine[:id], key: 'draw_weapon:Hand crossbow' }, dm_env
      expect(crossbow_stack.drawn).to be true
      expect(Encounter.state.main_actions_remaining(mine[:id])).to eq(Encounter::Config.main_actions_per_turn - 1)
    ensure
      header 'Host', '192.168.1.10:4567'
    end

    it 'sheathes them all when the answer is Sheathe' do
      start_combat_on_my_turn!
      api_post('/api/turn/requests', key: 'draw_weapon:Hand crossbow')
      Encounter.state.set_phase(:social)
      api_post('/api/downtime/sheathe', sheathe: true)
      expect(crossbow_stack.drawn).to be false
    end
  end

  # encounter_design.md → Draw. The first example Character carries a Hand crossbow.
  describe 'drawing ammunition' do
    let(:dm_env) { { 'REMOTE_ADDR' => '127.0.0.1' } }
    let(:cost)   { Encounter::Config.draw_cost }
    let(:bolt) do
      Encounter::Draw.piece(ranged: true, natural: false, tags: ['light'], ammo_type: 'Bolt',
                            item_type: 'Hand crossbow', display_name: 'Hand crossbow')
    end

    # A sheathed crossbow cannot attack: it is drawn first (Sheathed and drawn weapons).
    before do
      assign_device!
      owner = "creature:#{pc[:id]}"
      ref = Equipment.instance.get_inventory(owner).find { |st| st.item_type == 'Hand crossbow' && st.equipped }
      Equipment.instance.set_drawn(owner, ref.to_h, true)
    end
    after { Equipment.instance.sheathe_all("creature:#{pc[:id]}") }

    def crossbow = api_get('/api/initiative')['options'].find { |o| o['key'] == 'attack:Hand crossbow' }
    def draw_option = api_get('/api/initiative')['options'].find { |o| o['kind'] == 'draw' }

    def as_dm
      header 'Host', 'localhost'
      yield
    ensure
      header 'Host', '192.168.1.10:4567'
    end

    it 'adds the Draw Cost to the Speed of a ranged attack and offers Draw as a Free action' do
      start_combat_on_my_turn!
      atk = crossbow
      base = atk['speed'] - cost
      expect(atk['detail']).to eq("Speed #{base} + #{cost} to draw + 1 per die")
      expect(atk['dice'].first['pool_cost']).to eq(atk['dice'].first['dice'] + base + cost)
      expect(draw_option).to include('key' => 'draw:ammo:Bolt', 'name' => 'Draw Bolt', 'category' => 'free',
                                     'pool_cost' => cost, 'dice' => [])
      melee = api_get('/api/initiative')['options'].find { |o| o['key'] == 'attack:Unarmed' }
      expect(melee['detail']).not_to include('draw')
    end

    it 'draws at once on the player’s own turn: the attack then costs its Speed alone' do
      mine = start_combat_on_my_turn!
      pool = Encounter.state.combat_pool_remaining(mine[:id])
      with_draw = crossbow['speed']
      j = api_post('/api/turn/requests', key: 'draw:ammo:Bolt')
      expect(last_response.status).to eq(200), j.inspect
      expect(j).to include('ok' => true, 'drawn' => 'Bolt')
      expect(Encounter.state.combat_pool_remaining(mine[:id])).to eq(pool - cost)
      ini = api_get('/api/initiative')
      expect(ini['requests']).to eq([]) # nothing waits on the DM
      expect(draw_option).to be_nil
      expect(crossbow['speed']).to eq(with_draw - cost)
      expect(crossbow['detail']).to end_with('Bolt ready')
      me = ini['order'].find { |r| r['is_you'] }
      expect(me['conditions']).to include('Bolt ready')
    end

    it 'is refused off the player’s turn' do
      mine = start_combat_on_my_turn!
      other = Encounter.state.combatants.find { |c| c[:id] != mine[:id] }
      Encounter.state.set_acting_combatant(other[:id])
      expect(api_get('/api/initiative')['options'].map { |o| o['kind'] }).not_to include('draw')
      api_post('/api/turn/requests', key: 'draw:ammo:Bolt')
      expect(last_response.status).to eq(409)
      expect(Encounter.state.ready_draw(mine[:id])).to be_nil
    end

    it 'lets the DM draw for the acting Combatant from the turn menu, and only for it' do
      mine = start_combat_on_my_turn!
      as_dm { get '/encounter', {}, dm_env }
      expect(last_response.body).to include('action="/encounter/draw"').and include('Draw Bolt')
      post '/encounter/draw', { combatant_id: mine[:id], piece: 'ammo:Bolt' }, player_env
      expect(Encounter.state.ready_draw(mine[:id])).to be_nil # a player is not the DM
      other = Encounter.state.combatants.find { |c| c[:id] != mine[:id] }
      as_dm { post '/encounter/draw', { combatant_id: other[:id], piece: 'ammo:Bolt' }, dm_env }
      expect(Encounter.state.ready_draw(other[:id])).to be_nil
      as_dm { post '/encounter/draw', { combatant_id: mine[:id], piece: 'ammo:Bolt' }, dm_env }
      expect(Encounter.state.ready_draw(mine[:id])).to eq('ammo:Bolt')
      as_dm { get '/encounter', {}, dm_env }
      expect(last_response.body).to include('Bolt ready')
      expect(last_response.body).not_to include('action="/encounter/draw"')
    end

    it 'spends the draw with the attack, and uses up a piece held ready' do
      mine = start_combat_on_my_turn!
      es = Encounter.state
      target = es.combatants.find { |c| c[:id] != mine[:id] }
      base = crossbow['speed'] - cost
      payload = lambda do |commit|
        JSON.generate(target_id: target[:id], weapon_type: 'Hand crossbow', commit: commit, luck: [],
                      defense: { choice: 'none' }, attacker: { id: mine[:id], dice: 4, speed: 0, successes: 0 })
      end
      resolve = lambda do |commit|
        as_dm { post '/encounter/resolve_attack', payload.call(commit), dm_env.merge('CONTENT_TYPE' => 'application/json') }
        expect(last_response.status).to eq(200), last_response.body[0, 300]
        JSON.parse(last_response.body)['pool_spends'].find { |sp| sp['id'] == mine[:id] }['amount']
      end
      expect(resolve.call(false)).to eq(base + cost + 4)
      es.draw(mine[:id], bolt)
      expect(resolve.call(false)).to eq(base + 4)
      expect(es.ready_draw(mine[:id])).to eq('ammo:Bolt') # a preview uses nothing
      expect(resolve.call(true)).to eq(base + 4)
      expect(es.ready_draw(mine[:id])).to be_nil
      expect(resolve.call(false)).to eq(base + cost + 4)
    end
  end

  describe 'dice colours' do
    before { assign_device! }

    it 'gives each player their own colour and lets them change it to a free one' do
      j = api_get('/api/dice_colors')
      expect(j['color']).not_to eq('silver')
      expect(j['options'].length).to be >= 12
      expect(api_get('/api/hello')['dice_color']).to eq(j['hex'])

      DiceColors.instance.key_for(DiceColors::DM) # the DM holds light grey
      taken = api_post('/api/dice_color', color: 'silver')
      expect(last_response.status).to eq(409)
      expect(taken['error']).to match(/already/)

      free = api_get('/api/dice_colors')['options'].find { |o| o['taken_by'].nil? && o['key'] != j['color'] }
      expect(api_post('/api/dice_color', color: free['key'])['color']).to eq(free['key'])
      grey = api_get('/api/dice_colors')['options'].find { |o| o['key'] == 'silver' }
      expect(grey['taken_by']).to eq('the DM')
    end

    it 'lets only the DM change colours on the web' do
      post '/dice_colors', { who: 'dm', color: 'sky' }, player_env
      expect(last_response.status).to eq(403)
      post '/dice_colors', { who: 'dm', color: 'peach' }, 'REMOTE_ADDR' => '127.0.0.1'
      expect(DiceColors.instance.key_for('dm')).to eq('peach')
    end
  end

  describe 'GET /api/notes and /api/scene' do
    before { assign_device! }

    it 'never sends DM descriptions' do
      notes = api_get('/api/notes')
      expect(notes['notes']).not_to be_empty
      expect(JSON.generate(notes)).not_to include('dm_description', 'dm_body')
      scene = api_get('/api/scene')
      expect(scene).to include('ok' => true)
      expect(JSON.generate(scene)).not_to include('dm_description')
    end
  end
end
