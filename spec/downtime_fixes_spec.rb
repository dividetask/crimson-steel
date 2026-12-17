require 'spec_helper'
require 'rack/test'
require 'tmpdir'
require 'json'
require_relative '../app'

# Out-of-combat fixes asked for on 2026-12-16 (docs/project/android_app.md):
# Spell texts per Tier, casts with no roll, Combat Pools after a fight,
# thrown Consumables and the Lore (any) button.
RSpec.describe 'Out-of-combat requests', type: :request do
  include Rack::Test::Methods

  def app = Sinatra::Application
  def helpers = Sinatra::Application.new!

  let(:tmp) { Dir.mktmpdir('downtime-fixes') }
  let(:pc)  { Creatures.player_controlled.first }
  let(:env) { { 'REMOTE_ADDR' => '192.168.1.50' } }
  let(:es)  { Encounter.state }

  before do
    header 'Host', '192.168.1.10:4567'
    DeviceRegistry.instance_variable_set(:@instance, DeviceRegistry.new(File.join(tmp, 'devices.json')))
    PlayerRequests.instance = PlayerRequests.new
    ActionFlows.instance = ActionFlows.new
    cond = Hash.new { |h, id| h[id] = Conditions::Instance.new }
    Encounter.state = Encounter::State.new(
      {}, data_path: File.join(tmp, 'encounter.json'),
      creature_lookup: ->(id) { Creatures.lookup(id) }, conditions_for: ->(id) { cond[id] }
    )
    get '/api/hello', {}, env
    DeviceRegistry.instance.assign_character(rack_mock_session.cookie_jar['crimson_device_id'], pc[:id])
  end

  after do
    DeviceRegistry.reset!
    FileUtils.remove_entry(tmp) if File.exist?(tmp)
  end

  def api_get(path)
    get path, {}, env
    JSON.parse(last_response.body)
  end

  def api_post(path, body = {})
    post path, JSON.generate(body), env.merge('CONTENT_TYPE' => 'application/json')
    JSON.parse(last_response.body)
  end

  def mine = es.combatants.find { |c| c[:creature_id].to_s == pc[:id].to_s }

  it "describes each Tier of a Spell by its own text" do
    texts = ['Trivial Ward', 'Lesser Ward', 'Standard Ward'].map { |n| helpers.send(:api_spell_description, n) }
    expect(texts.uniq.length).to eq(3)
    expect(helpers.send(:api_spell_description, 'Ward', 1)).to eq(texts[1])
  end

  it 'gives every Combat Pool back when combat ends' do
    es.reconcile_pcs(Creatures.player_controlled.map { |c| c[:id] })
    es.start_combat
    es.spend_combat_pool(mine[:id], 4)
    es.end_combat
    expect(mine[:combat_pool_spent].to_i).to eq(0)
  end

  it 'casts a Spell that rolls nothing as soon as the DM accepts it, with no fudge' do
    api_get('/api/initiative')
    opt = helpers.send(:api_turn_options, mine).find { |o| o[:kind] == 'cast' && o[:dice].empty? && %w[self creature].include?(o[:target].to_s) }
    skip 'the Character knows no Spell that rolls nothing' unless opt
    r = api_post('/api/turn/requests', key: opt[:key], target_id: mine[:id])
    flow = ActionFlows.instance.active.last
    expect(flow).not_to be_nil, [opt[:key], r].inspect
    expect(helpers.send(:plain_cast_flow?, flow)).to be(true)
    expect(helpers.send(:approve_flow!, flow, flow.stage_tasks('declare').first['id'])).to be_nil
    expect(flow.outcome.to_s).to start_with("#{pc[:name] || Creatures.lookup(pc[:id]).name} cast")
  end

  describe 'a thrown Consumable' do
    before do
      Equipment.instance.add_item("creature:#{pc[:id]}", Equipment::Stack.normalize(item: "Alchemist's fire", quantity: 2))
      es.reconcile_pcs(Creatures.player_controlled.map { |c| c[:id] })
    end

    def fire = api_get('/api/initiative')['downtime']['items'].find { |it| it['name'].include?("Alchemist's fire") }

    it 'is thrown, at an object or someone else, never at its thrower' do
      item = fire
      expect(item).to include('verbs' => ['Throw'], 'thrown' => true)
      expect(item['throw_dice'].first['dice']).to eq(Encounter::Config.main_action_minimum)
      api_post('/api/downtime/use_item', ref: item['ref'], target_id: mine[:id], dice: 4)
      expect(last_response.status).to eq(422)
      api_post('/api/downtime/use_item', ref: item['ref'], dice: 4)
      expect(last_response.status).to eq(422)
    end

    it 'at someone is an attack with it, for the DM to approve' do
      other = es.combatants.find { |c| c[:id] != mine[:id] }
      r = api_post('/api/downtime/use_item', ref: fire['ref'], target_id: other[:id], dice: 4)
      expect(last_response.status).to eq(200), r.inspect
      expect(r.dig('flow', 'kind')).to eq('attack')
      expect(ActionFlows.instance.active.last.blob).to be_a(Hash)
    end

    it 'at an object rolls Martial once approved; the DM sees the damage as on a flat-footed creature' do
      had = fire['quantity']
      r = api_post('/api/downtime/use_item', ref: fire['ref'], target_id: 'object', dice: 4)
      expect(r['roll']).to include('name' => "Alchemist's fire at an object", 'dice_count' => 4)
      CheckRequests.instance.approve(r['check_id'], nil)
      before = es.combat_pool_remaining(mine[:id])
      post '/dm/roll', JSON.generate(creature_id: pc[:id], roll_name: 'Martial', dice: [10, 10, 9, 8], dois: 4,
                                     check_id: r['check_id']), env.merge('CONTENT_TYPE' => 'application/json')
      expect(RollLog.store.recent(1).first['roll_name']).to match(/\AAlchemist's fire at an object: \d+ fire damage\z/)
      expect(es.combat_pool_remaining(mine[:id])).to eq(before - r.dig('roll', 'throw', 'cost'))
      expect(fire['quantity']).to eq(had - 1)
    end
  end

  describe 'a Potion that rolls' do
    before do
      Equipment.instance.add_item("creature:#{pc[:id]}", Equipment::Stack.normalize(item: 'Potion of Heal', quantity: 1, tier: 2))
      es.reconcile_pcs(Creatures.player_controlled.map { |c| c[:id] })
      allow_any_instance_of(Sinatra::Application).to receive(:downtime_bleeding?).and_return(true)
    end

    it "says what its channel does, and goes to the DM with the dice picked" do
      j = api_get('/api/initiative')
      item = j['downtime']['items'].find { |it| it['name'].include?('Heal') && it['spell'] == 'Heal' }
      expect(item['rolls']).to be(true)
      expect(item['spell_description']).to include('bleeding')
      opt = j['options'].find { |o| o['key'] == "item:item:#{item['ref']}" }
      r = api_post('/api/downtime/use_item', ref: item['ref'], dice: opt['dice'].first['dice'])
      expect(last_response.status).to eq(200), r.inspect
      expect(r.dig('flow', 'kind')).to eq('item')
    end
  end

  it 'offers one Lore (any) button in place of each Lore' do
    names = api_get('/api/initiative')['skill_categories'].flat_map { |c| c['skills'].map { |s| s['name'] } }
    expect(names).to include('Lore (any)')
    expect(names.grep(/\ALore \((?!any)/)).to be_empty
    lore = api_get('/api/initiative')['skill_categories'].flat_map { |c| c['skills'] }.find { |s| s['key'] == 'lore_any' }
    expect(lore['roll']).to include('lore_any' => true, 'name' => 'Lore check')
  end
end
