require 'spec_helper'
require 'rack/test'
require 'tmpdir'
require_relative '../app'

# docs/project/action_flow.md → Damage reactions.
RSpec.describe 'Damage reactions', type: :request do
  include Rack::Test::Methods
  def app = Sinatra::Application

  PHONE_ID = 'fedcba9876543210'.freeze
  let(:tmp) { Dir.mktmpdir('dmg-react') }
  let(:phone) { { 'REMOTE_ADDR' => '192.168.1.50', 'HTTP_COOKIE' => "crimson_device_id=#{PHONE_ID}" } }
  let(:host) { { 'REMOTE_ADDR' => '127.0.0.1' } }
  let(:es) { Encounter.state }

  before do
    header 'Host', '192.168.1.10:4567'
    DeviceRegistry.instance_variable_set(:@instance, DeviceRegistry.new(File.join(tmp, 'devices.json')))
    DiceColors.instance_variable_set(:@instance, DiceColors.new(File.join(tmp, 'dice_colors.json')))
    PlayerRequests.instance = PlayerRequests.new
    ActionFlows.instance = ActionFlows.new
    Conditions.store = Conditions::Store.new({}, data_path: File.join(tmp, 'conditions.json'))
    Atlas.state = Atlas::State.new({}, data_path: File.join(tmp, 'atlas.json'))
    Encounter.state = Encounter::State.new({}, data_path: File.join(tmp, 'encounter.json'),
                                               creature_lookup: ->(id) { Creatures.lookup(id) })
    DeviceRegistry.instance.touch(PHONE_ID)
    DeviceRegistry.instance.assign_character(PHONE_ID, 7) # Thora: Standard Healing Word, Karthak's Resolve
  end

  after do
    DeviceRegistry.reset!
    DiceColors.reset!
    FileUtils.remove_entry(tmp) if File.exist?(tmp)
  end

  def combatant(creature_id) = es.combatants.find { |c| c[:creature_id].to_s == creature_id.to_s }

  def fight(attacker_creature)
    es.add_combatant(attacker_creature)
    es.reconcile_pcs(Creatures.player_controlled.map { |c| c[:id] })
    es.start_combat
    es.set_phase('combat')
    attacker = combatant(attacker_creature)
    es.set_acting_combatant(attacker[:id])
    es.reset_combat_pool(combatant(7)[:id]) # Thora has had her turn: her pool is full
    f = ActionFlow.new(kind: 'attack', actor_id: attacker[:id], actor_name: 'Foe', blob: nil, dm_started: true,
                       turn_key: PlayerRequests.turn_key(es, attacker[:id]),
                       names: es.combatants.to_h { |x| [x[:id], Creatures.lookup(x[:creature_id]).name] })
    [attacker, ActionFlows.instance.add(f)]
  end

  def resolve(attacker, target, flow, commit, extra = {})
    header 'Host', 'localhost'
    post '/encounter/resolve_attack', JSON.generate(
      { 'flow_id' => flow.id, 'target_id' => target[:id], 'damage_bonus' => 0, 'commit' => commit,
        'weapon' => { 'base_damage' => 9, 'damage_types' => ['slashing'], 'bleed' => 0 },
        'attacker' => { 'id' => attacker[:id], 'dice' => 4, 'speed' => 0, 'successes' => 4 },
        'defense' => { 'choice' => 'none' }, 'allies' => [] }.merge(extra)
    ), host.merge('CONTENT_TYPE' => 'application/json')
    header 'Host', '192.168.1.10:4567'
    JSON.parse(last_response.body)
  end

  def prompts
    get '/api/prompts', {}, phone
    JSON.parse(last_response.body)['prompts']
  end

  def answer(flow, task_id, body)
    post "/api/prompts/#{flow.id}/#{task_id}", JSON.generate(body), phone.merge('CONTENT_TYPE' => 'application/json')
    last_response.status
  end

  it "asks an ally's phone for Healing Word, rolled there; the Commit prevents the damage" do
    wolf, f = fight('2003')
    lira = combatant(3)
    preview = resolve(wolf, lira, f, false)
    expect(preview['damage']).to be_positive
    p = prompts.find { |x| x['step'].start_with?('damage:') }
    expect(p['title']).to eq('Reduce the damage? (your reaction)')
    expect(p['body']).to include('is about to hurt Lira Duskmoor')
    expect(answer(f, p['task_id'], value: p['options'].last['value'])).to eq(200)
    roll = prompts.find { |x| x['step'].start_with?('roll:hw') }
    n = roll['roll']['dice_count']
    expect(answer(f, roll['task_id'], roll: { dice: [10] * n, rerolled: [], final: [10] * n })).to eq(200)
    out = resolve(wolf, lira, f, true, 'override' => { 'damage' => preview['damage'] })
    expect(out['healing_words'].first).to include('spell_name' => 'Standard Healing Word', 'prevented' => preview['damage'])
    expect(out['damage']).to eq(0)
  end

  it "counts a Healing Word picked but not rolled as no answer" do
    wolf, f = fight('2003')
    lira = combatant(3)
    preview = resolve(wolf, lira, f, false)
    p = prompts.find { |x| x['step'].start_with?('damage:') }
    answer(f, p['task_id'], value: p['options'].last['value'])
    out = resolve(wolf, lira, f, true, 'override' => { 'damage' => preview['damage'] })
    expect(Array(out['healing_words'])).to be_empty
    expect(out['damage']).to eq(preview['damage'])
  end

  it "offers Karthak's Resolve after a Block against a higher Tier; its +5 lands before the damage" do
    gob, f = fight('2904')
    thora = combatant(7)
    resolve(gob, thora, f, false, 'defense' => { 'choice' => 'block' })
    asked = prompts.map { |x| x['step'] }
    expect(asked).to eq(["karthak:#{thora[:id]}"])
    expect(answer(f, prompts.first['task_id'], value: 'yes')).to eq(200)
    before = es.send(:defender_resilience, thora[:id])
    resolve(gob, thora, f, true, 'defense' => { 'choice' => 'block', 'id' => thora[:id], 'dice' => 0, 'successes' => 0 })
    expect(es.send(:defender_resilience, thora[:id])).to eq(before + 5)
  end

  # The Class grants these in snake_case (`primal_tenacity`).
  def options_offered(creature_id)
    ActionFlows.instance.active.last.damage_offers.to_a
                        .find { |o| o[:id] == combatant(creature_id)[:id] }.to_h[:options].to_a.map { |o| o[:label] }
  end

  it 'offers a raging Barbarian Primal Tenacity, on a phone too, and takes its 4 off the damage' do
    DeviceRegistry.instance.assign_character(PHONE_ID, 8) # Garroth
    wolf, f = fight('2003')
    garroth = combatant(8)
    resolve(wolf, garroth, f, false)
    expect(options_offered(8)).not_to include('Primal Tenacity')
    expect(es.use_special_payload('combatant_id' => garroth[:id], 'ability' => 'Rage')[:ok]).to be(true)
    spent = Conditions.store.instance_for(8).state.mana_spent
    hard = { 'attacker' => { 'id' => wolf[:id], 'dice' => 12, 'speed' => 0, 'successes' => 12 } }
    preview = resolve(wolf, garroth, f, false, hard)
    expect(preview['defender_reactions_available'].map { |r| r['name'] }).to eq(['Primal Tenacity'])
    p = prompts.find { |x| x['step'].start_with?('damage:') }
    pick = p['options'].find { |o| o['label'] == 'Primal Tenacity' }
    expect(answer(f, p['task_id'], value: pick['value'])).to eq(200)
    out = resolve(wolf, garroth, f, true, hard)
    expect(out['damage']).to eq(preview['damage'] - 4)
    expect(Conditions.store.instance_for(8).state.mana_spent).to eq(spent + 4)
  end

  it 'offers a Rogue Danger Sense' do
    captain, f = fight('405') # Bandit Captain
    wolf = combatant(es.add_combatant('2003')[:creature_id])
    preview = resolve(wolf, captain, f, false)
    expect(preview['defender_reactions_available'].map { |r| r['name'] }).to eq(['Danger Sense'])
    expect(options_offered(405)).to include('Danger Sense')
  end

  it 'offers a Bard Better Lucky Than Good as a defense' do
    wolf, = fight('2003')
    header 'Host', 'localhost'
    get '/encounter/attack_builder', { attacker_id: wolf[:id] }, host
    expect(last_response.body).to include('Better Lucky Than Good')
  end

  it 'asks no one who cannot act' do
    wolf, f = fight('2003')
    allow(es).to receive(:creature_can_act?).and_return(true)
    allow(es).to receive(:creature_can_act?).with(combatant(7)[:id]).and_return(false)
    resolve(wolf, combatant(3), f, false)
    expect(prompts).to be_empty
  end
end
