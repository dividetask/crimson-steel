require 'spec_helper'
require 'rack/test'
require 'tmpdir'
require_relative '../app'

# equipment_design.md → Named Items, and Ring of Parry, through the tablets' routes.
RSpec.describe 'Named Items', type: :request do
  include Rack::Test::Methods
  def app = Sinatra::Application

  NI_TAB = '0123456789abcdef'.freeze
  NI_PHONE = 'fedcba9876543210'.freeze
  let(:tmp) { Dir.mktmpdir('named-items') }
  let(:tab) { { 'REMOTE_ADDR' => '192.168.1.60', 'HTTP_COOKIE' => "crimson_device_id=#{NI_TAB}" } }
  let(:phone) { { 'REMOTE_ADDR' => '192.168.1.50', 'HTTP_COOKIE' => "crimson_device_id=#{NI_PHONE}" } }
  def es = Encounter.state
  let(:gear) { {} }

  # Creature 3 (Lira, on the phone) carries only what the example +gear+ says.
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
    @kept = Equipment.instance.get_inventory('creature:3').map(&:to_h)
    Equipment.instance.get_inventory('creature:3').size.times { Equipment.instance.remove_item('creature:3', 0) and Equipment.instance.cleanup('creature:3') }
    gear.each { |g| Equipment.instance.add_item('creature:3', g) }
    es.add_combatant('2003')
    es.reconcile_pcs(Creatures.player_controlled.map { |c| c[:id] })
    es.start_combat
    es.set_phase('combat')
    DeviceRegistry.instance.touch(NI_TAB)
    DeviceRegistry.instance.assign_dm(NI_TAB)
    DeviceRegistry.instance.touch(NI_PHONE)
    DeviceRegistry.instance.assign_character(NI_PHONE, 3)
    turn_of(lira)
  end

  after do
    Equipment.instance.get_inventory('creature:3').size.times { Equipment.instance.remove_item('creature:3', 0) and Equipment.instance.cleanup('creature:3') }
    @kept.each { |g| Equipment.instance.add_item('creature:3', g) }
    DeviceRegistry.reset!
    DiceColors.reset!
    FileUtils.remove_entry(tmp) if File.exist?(tmp)
  end

  def wolf = es.combatants.find { |c| c[:creature_id].to_s == '2003' }
  def lira = es.combatants.find { |c| c[:creature_id].to_s == '3' }
  def carried(name) = Equipment.instance.get_inventory('creature:3').select { |s| s.name_override == name }.sum(&:quantity)

  def turn_of(combatant)
    es.set_acting_combatant(combatant[:id])
    es.begin_turn_for(combatant[:id])
  end

  def initiative(env)
    get '/api/initiative', {}, env
    JSON.parse(last_response.body)
  end

  def post_json(path, body, env)
    post path, JSON.generate(body), env.merge('CONTENT_TYPE' => 'application/json')
    expect(last_response.status).to eq(200), last_response.body
    JSON.parse(last_response.body)
  end

  def option(env, label) = initiative(env)['options'].find { |o| o['label'].include?(label) }

  def ask(env, label, target)
    o = option(env, label)
    post_json('/api/turn/requests', { key: o['key'], dice: o['dice'].first['dice'], target_id: target[:id] }, env)
    ActionFlows.instance.active.last
  end

  def prompt(env, step) = initiative(env)['prompts'].find { |p| p['step'].start_with?(step) && p['status'] == 'waiting' }

  def answer(env, flow, step, value)
    pr = prompt(env, step)
    expect(pr).not_to be_nil, "no #{step}; #{flow.tasks.map { |t| [t['step'], t['status']] }}"
    post_json("/api/prompts/#{flow.id}/#{pr['task_id']}", { value: value }, env)
  end

  def roll(env, flow, id, die)
    t = flow.roll_tasks.find { |x| x['roll']['roll_id'] == id }
    flow.release(t['id']) if t['needs_release']
    dice = [die] * t['roll']['dice_count']
    post_json("/api/prompts/#{flow.id}/#{t['id']}", { roll: { dice: dice, rerolled: [nil] * dice.size, final: dice } }, env)
  end

  def bite
    turn_of(wolf)
    ask(tab, 'Bite', lira)
  end

  describe 'Ring of Parry' do
    let(:gear) { [{ item: 'Rapier', equipped: true, drawn: true }, { item: 'Ring of Parry', equipped: true }] }

    it 'is one free button on the phone, offered with an empty Combat Pool, once a day' do
      es.spend_combat_pool(lira[:id], es.combat_pool_remaining(lira[:id]))
      f = bite
      ring = prompt(phone, 'defense')['options'].find { |o| o['value'].start_with?('ringparry') }
      expect(ring).to include('dice' => nil, 'disabled' => false)
      expect(ring['summary']).to match(/\ARing of Parry \(Rapier\) .+ dice, free\z/)
      answer(phone, f, 'defense', ring['value'])
      roll(tab, f, 'attacker', 2)
      roll(phone, f, 'defender', 10)
      # A stopped attack has nothing to approve: it commits by itself.
      expect(f.status).to eq('done')
      expect(app.new!.ring_parry_available?('3')).to be(false)
    end
  end

  describe 'Martha' do
    let(:gear) { [{ item: 'Rapier', equipped: true, drawn: true }, { item: 'Boots', name: 'Martha (Footwraps)', equipped: true }] }

    it 'gives one Luck on every attack of the wearer\'s next turn after it is damaged' do
      turn_of(wolf)
      es.apply_damage(lira[:id], 3, 'slashing')
      es.apply_damage(lira[:id], 3, 'slashing')
      expect(es.item_luck(lira)).to eq(0)
      turn_of(lira)
      expect(es.item_luck(lira)).to eq(1)
      f = ask(phone, 'Rapier', wolf)
      post_json("/api/dm/flows/#{f.id}/command", { action: 'approve' }, tab) unless f.server_run?
      answer(tab, f, 'defense', 'none') if prompt(tab, 'defense')
      luck = prompt(phone, 'luck:item')
      expect(luck['luck_remaining']).to eq(1)
      expect(luck['options'].map { |o| o['value'] }).to eq(["item:#{lira[:id]}|none", "item:#{lira[:id]}|pos|1|attacker"])
      answer(phone, f, 'luck:item', "item:#{lira[:id]}|pos|1|attacker")
      expect(f.roll_tasks.find { |t| t['roll']['roll_id'] == 'attacker' }['roll']['positive_reroll']).to eq(1)
      f.roll_tasks.map { |t| t['roll']['roll_id'] }.each { |id| roll(phone, f, id, 10) }
      post_json("/api/dm/flows/#{f.id}/command", { action: 'confirm' }, tab) unless f.runner[:commit]
      post_json("/api/dm/flows/#{f.id}/command", { action: 'commit' }, tab)
      expect(f.status).to eq('done')
      expect(es.item_luck(lira)).to eq(1)
      turn_of(wolf)
      expect(es.item_luck(lira)).to eq(0)
      turn_of(lira)
      expect(es.item_luck(lira)).to eq(0)
    end

    it 'waits for the next turn when the wearer is damaged in its own, and is saved with the fight' do
      es.apply_damage(lira[:id], 3, 'slashing')
      expect(es.item_luck(lira)).to eq(0)
      Encounter.state = Encounter::State.load(data_path: File.join(tmp, 'encounter.json'), creature_lookup: ->(id) { Creatures.lookup(id) })
      turn_of(wolf)
      turn_of(lira)
      expect(es.item_luck(lira)).to eq(1)
    end

    it 'gives nothing for a hit that does no damage, or once the wraps are off' do
      es.apply_damage(lira[:id], 0, 'slashing')
      Equipment.instance.unequip_stack('creature:3', 1)
      es.apply_damage(lira[:id], 3, 'slashing')
      turn_of(lira)
      expect(es.item_luck(lira)).to eq(0)
    end
  end

  describe 'Mirror Shield' do
    let(:gear) { [{ item: 'Light wooden shield', tier: 1, name: 'Mirror Shield', equipped: true }] }

    it 'is a +1 shield: Guidance on its bearer\'s Block, no other defense' do
      map = app.new!.attack_builder_blob(wolf)[:steps].find { |x| x[:key] == 'defense' }[:options_map]
      opts = map.find { |k, _| k.start_with?("#{lira[:id]}|") }.last
      bpl = ->(key) { opts.find { |o| o[:value].to_s.start_with?(key) }.dig(:patch, :set_bpl).find { |x| x[:id] == 'defender' }[:bonus_penalty_list] }
      expect(bpl['block']).to include(['Guidance', 1, 'Mirror Shield'])
      expect(bpl['dodge'].flatten).not_to include('Mirror Shield')
    end

    def damage(id) = Conditions.store.instance_for(id).state.hp_damage.values.sum
    def cast(target, spell: {}, caster_successes: 2)
      es.resolve_cast_payload(
        'commit' => true, 'caster' => { 'id' => wolf[:id], 'dice' => 2, 'successes' => caster_successes },
        'spell' => { 'name' => 'Fire Dart', 'tier' => 1, 'attack_roll' => true, 'damage_type' => 'fire', 'casting_attribute' => 'wis' }.merge(spell),
        'targets' => [{ 'id' => lira[:id], 'reflects' => 'Mirror Shield', 'effects' => [] }.merge(target)]
      )[:targets]
    end
    def defense(choice, successes, aces) = { 'defense' => { 'choice' => choice, 'dice' => 2, 'successes' => successes, 'aces' => aces } }

    it 'turns a Spell on its caster with a critical Block' do
      out = cast(defense('block', 30, 3))
      expect(out.map { |t| [t[:id], t[:outcome]] }).to eq([[lira[:id], 'reflected'], [wolf[:id], 'hit']])
      expect(damage('2003')).to be_positive
      expect(damage(3)).to eq(0)
    end

    it 'turns nothing on a Block that is no Critical, a Dodge, or with another shield' do
      expect(cast(defense('block', 30, 2)).size).to eq(1)
      expect(cast(defense('block', 5, 3)).size).to eq(1)
      expect(cast(defense('dodge', 30, 3)).size).to eq(1)
      expect(cast(defense('block', 30, 3).merge('reflects' => nil)).size).to eq(1)
    end

    it 'turns a saved Spell on its caster in full with a critical save' do
      spell = { 'attack_roll' => false, 'default_damage' => true }
      out = cast({ 'save' => { 'successes' => 30, 'aces' => 3, 'on_success' => 'halved' } }, spell: spell)
      expect(out.map { |t| [t[:id], t[:outcome]] }).to eq([[lira[:id], 'reflected'], [wolf[:id], 'hit']])
      expect(damage(3)).to eq(0)
      expect(cast({ 'save' => { 'successes' => 30, 'aces' => 1, 'on_success' => 'halved' } }, spell: spell).size).to eq(1)
    end

    describe 'which Spells' do
      let(:ui) { app.new! }
      def marked(target, spell: {}, save: nil, area: nil, placement: nil)
        payload = { 'targets' => [{ 'id' => lira[:id] }.merge(target)], 'placement' => placement }
        ui.mark_reflecting_targets!(payload, spell, save, area)
        payload['targets'][0].key?('reflects')
      end

      it 'any with an attack roll; a save only by Dexterity' do
        expect(marked({}, spell: { 'attack_roll' => true })).to be(true)
        expect(marked({ 'save' => {} }, save: { 'attribute' => 'dex' })).to be(true)
        expect(marked({ 'save' => {} }, save: { 'attribute' => 'con' })).to be(false)
      end

      it 'an Area only when aimed at the bearer\'s space or a square beside it' do
        allow(ui).to receive(:active_token).and_return({ x: 10, y: 10, size: 1 })
        area = { 'shape' => 'circle', 'size' => 4 }
        at = ->(x, y, a = area) { marked({ 'save' => {} }, save: { 'attribute' => 'dex' }, area: a, placement: { 'x' => x, 'y' => y }) }
        expect([at[10, 10], at[12, 11], at[9, 9]]).to all(be(true))
        expect([at[13, 10], at[8, 10]]).to all(be(false))
        expect(at[10, 10, area.merge('shape' => 'cone')]).to be(false)
        expect(at[10, 10, area.merge('anchor' => 'caster')]).to be(false)
      end
    end

    it 'is read from the shield worn, through a whole cast' do
      out = app.new!.resolve_cast_request(
        'commit' => false, 'caster' => { 'id' => wolf[:id], 'dice' => 2, 'successes' => 2 },
        'spell' => { 'name' => 'Fire Dart', 'tier' => 1, 'cast_skill' => 'arcana' },
        'targets' => [{ 'id' => lira[:id] }.merge(defense('block', 30, 3))]
      )[1]
      expect(out[:targets].map { |t| t[:outcome] }).to eq(%w[reflected hit])
    end
  end

  describe 'named arrows' do
    let(:gear) do
      [{ item: 'Longbow', tier: 1, equipped: true, drawn: true },
       { item: 'Arrow', tier: 2, quantity: 5, name: 'Poison Arrows' }, { item: 'Arrow', tier: 3, name: '+3 Heart Seeker Arrows' }]
    end

    before { allow(Equipment).to receive(:owner_tier).and_return(3) }

    it 'above the archer\'s Tier are not offered' do
      allow(Equipment).to receive(:owner_tier).and_return(2)
      expect(option(phone, 'with Poison Arrows')).not_to be_nil
      expect(option(phone, 'Heart Seeker')).to be_nil
    end

    def shoot(weapon, die: 10)
      f = ask(phone, weapon, wolf)
      post_json("/api/dm/flows/#{f.id}/command", { action: 'approve' }, tab) unless f.server_run?
      answer(tab, f, 'defense', 'none') if prompt(tab, 'defense')
      f.roll_tasks.map { |t| t['roll']['roll_id'] }.each { |id| roll(id == 'defender' ? tab : phone, f, id, die) }
      post_json("/api/dm/flows/#{f.id}/command", { action: 'confirm' }, tab) unless f.runner[:commit]
      f
    end

    it 'are attacks of their own, with the better of the two enhancements' do
      labels = initiative(phone)['options'].select { |o| o['kind'] == 'attack' }.map { |o| o['label'] }
      expect(labels).to include(a_string_including('with Poison Arrows'), a_string_including('with +3 Heart Seeker Arrows'))
      w = app.new!.attack_weapons(lira).to_h { |x| [x[:ammo_name], x[:enhancement]] }
      expect(w).to include('Poison Arrows' => 2, '+3 Heart Seeker Arrows' => 3)
    end

    it 'poison the target for moderate Constitution damage, and are used up' do
      f = shoot('with Poison Arrows')
      expect(f.runner[:fields].find { |x| x[:key] == 'poison' }).to include(suffix: 'Arrow Poison')
      post_json("/api/dm/flows/#{f.id}/command", { action: 'commit' }, tab)
      expect(Conditions.store.instance_for('2003').state.afflictions.keys.map(&:to_s)).to include('arrow_poison')
      expect(carried('Poison Arrows')).to eq(4)
    end

    it 'deal 4 a Critical and ignore the target\'s Tier (Heart Seeker)' do
      hit = { target_id: wolf[:id], commit: false, attack_kind: 'ranged', defense: { choice: 'none' },
              attacker: { id: lira[:id], dice: 3, speed: 0, successes: 4, faces: [10, 10, 2] } }
      weapon = { base_damage: 1, bonus_damage: 0, damage_types: ['piercing'], threshold: 5, bleed: 0 }
      allow(es).to receive(:combatant_tier) { |id| id == wolf[:id] ? 3 : 1 }
      plain  = es.resolve_attack_payload(hit.merge(weapon: weapon))
      seeker = es.resolve_attack_payload(hit.merge(weapon: weapon.merge(ignores_tier: true, critical_modifier: 4)))
      expect(plain[:inherent_dr]).to eq(10)
      expect(seeker[:inherent_dr]).to eq(0)
      expect(seeker[:damage_math][:successes]).to eq(plain[:damage_math][:successes] + 4)
    end

    it 'the last one shot leaves the list' do
      f = shoot('with +3 Heart Seeker')
      post_json("/api/dm/flows/#{f.id}/command", { action: 'commit' }, tab)
      expect(option(phone, 'Heart Seeker')).to be_nil
    end
  end

  describe 'Narn' do
    let(:gear) { [{ item: 'Bracer', name: 'Narn (Armband)', equipped: true }] }
    let(:acc) { Creatures.lookup('3') }
    let(:bonus) { 2 * acc.tier }

    def ask(skill)
      roll = CreatureSheet.skill_roll(acc, skill)
      post_json('/api/checks', { roll: roll.slice(:dice_count, :tn, :starting_value, :bonus_penalty_list).merge(name: roll[:roll_name]) }, phone)
      [JSON.parse(last_response.body)['id'], roll]
    end

    def approved(id, body)
      post_json("/api/dm/checks/#{id}/approve", body, tab)
      expect(last_response.status).to eq(200), last_response.body
      get "/api/checks/#{id}", {}, phone
      JSON.parse(last_response.body)
    end

    def dm_request
      get '/api/initiative', {}, tab
      JSON.parse(last_response.body)['dm']['requests'].find { |r| r['kind'] == 'check' }
    end

    %w[intimidate deception].each do |skill|
      it "adds twice the Tier to a boast's #{skill}, and lists it nowhere for the player" do
        id, roll = ask(skill)
        expect(dm_request['lore_options'].map { |o| o['name'] }).to eq(['Not boasting', "Boasting (+#{bonus})"])
        get '/dm/notices', {}, { 'REMOTE_ADDR' => '127.0.0.1' }
        expect(last_response.body).to include('Boasting?')
        got = approved(id, lore: 'boast')
        want = DiceResolution.compute_target_number(roll[:bonus_penalty_list] + [['x', bonus]])
        expect(got.values_at('tn', 'starting_value')).to eq([want[:tn], want[:starting_value]])
        expect(got['bonus_penalty_list'].map { |t, v| [t, v] }).to eq(roll[:bonus_penalty_list].map { |t, v| [t.to_s, v] })
        expect(last_response.body).not_to include('Narn')
      end
    end

    it 'adds nothing when it is no boast, and asks nothing on another Skill' do
      id, roll = ask('deception')
      expect(approved(id, lore: 'plain')['tn']).to eq(roll[:tn])
      ask('perception')
      expect(dm_request).not_to have_key('lore_options')
    end

    it 'keeps the DM\'s Circumstance apart' do
      id, roll = ask('deception')
      got = approved(id, lore: 'boast', circumstance: -1)
      want = DiceResolution.compute_target_number(roll[:bonus_penalty_list] + [['Circumstance', -1], ['x', bonus]])
      expect(got['tn']).to eq(want[:tn])
    end

    it 'is not on the sheet: neither the Skills nor the Item say so' do
      with = CreatureSheet.skill_roll(acc, 'intimidate')
      expect(with[:bonus_penalty_list].flatten.map(&:to_s)).not_to include(match(/Narn/))
      stack = Equipment.instance.get_inventory('creature:3').find { |s| s.name_override == 'Narn (Armband)' }
      expect(ItemMechanics.for(stack, Equipment.catalog)&.dig(:lines).to_a.join).not_to match(/boast|intimidate|deception/i)
      get '/api/sheet', {}, phone
      expect(last_response.body).not_to match(/boast/i)
    end

    it 'is a pair of its own in the group checks' do
      es.end_combat
      es.set_phase('social')
      get '/api/initiative', {}, tab
      pairs = JSON.parse(last_response.body).dig('dm', 'group_panel', 'pairs')
      roll = lambda do |name|
        i = pairs.find { |p| p['name'] == name }['key'].to_i
        post_json('/api/dm/group_check', { public: true, first_mode: 'pick', first: [lira[:id]], second: [wolf[:id]], pair: i }, tab)
        JSON.parse(last_response.body)['check']['rolls'].find { |r| r['row'] == 'first' }
      end
      expect(roll['Deception (boasting) / Sense Motive']['bonus'] - roll['Deception / Sense Motive']['bonus']).to eq(bonus)
      get '/api/initiative', {}, phone
      expect(last_response.body).not_to match(/boast|Narn \(/i)
      GROUP_CHECKS.clear
    end

    it 'is offered on the DM Page\'s Skill action' do
      local = { 'REMOTE_ADDR' => '127.0.0.1' }
      get '/dm/skill_panel', { actor_id: lira[:id] }, local
      expect(last_response.body).to include('Intimidate (boasting)')
      get '/dm/skill_check', { 'actors[]' => lira[:id], skill: 'intimidate:boast' }, local
      expect(last_response.status).to eq(200)
      expect(last_response.body).to include('Narn')
    end
  end
end
