require 'spec_helper'
require 'rack/test'
require 'tmpdir'
require_relative '../../app'

# The DM lays and removes Conditions from the Combat Tracker
# (docs/common/ui/encounter_initiative_stub.md → Conditions).
RSpec.describe 'Conditions on the Combat Tracker', type: :request do
  include Rack::Test::Methods
  def app = Sinatra::Application

  let(:tmp) { Dir.mktmpdir('tracker-cond') }
  let(:dm) { { 'REMOTE_ADDR' => '127.0.0.1' } }
  let(:player) { { 'REMOTE_ADDR' => '192.168.1.50' } }
  let(:combatant) { Encounter.state.combatants.first }
  let(:inst) { Conditions.store.instance_for(combatant[:creature_id]) }

  before do
    header 'Host', 'localhost'
    DeviceRegistry.instance_variable_set(:@instance, DeviceRegistry.new(File.join(tmp, 'devices.json')))
    Conditions.store = Conditions::Store.new({}, data_path: File.join(tmp, 'conditions.json'))
    Encounter.state = Encounter::State.new(
      {}, data_path: File.join(tmp, 'encounter.json'), creature_lookup: ->(id) { Creatures.lookup(id) }
    )
    Encounter.state.reconcile_pcs(Creatures.player_controlled.map { |c| c[:id] })
    Encounter.state.start_combat
    Encounter.state.set_phase('combat')
  end

  after do
    DeviceRegistry.reset!
    FileUtils.remove_entry(tmp) if File.exist?(tmp)
  end

  def add(params, env = dm)
    post '/encounter/conditions/add', { combatant_id: combatant[:id] }.merge(params), env
  end

  it 'lays a Condition for a number of turns and shows them on its badge' do
    add(name: 'stunned', turns: '2')
    expect(last_response.status).to eq(302)
    expect(inst.active_conditions).to eq([{ name: 'stunned', turns_left: 2 }])
    get '/encounter', {}, dm
    expect(last_response.body).to include('Stunned (2 turns)')
  end

  it 'lays a Condition without a turn count when the turns are left blank' do
    add(name: 'prone', turns: '')
    expect(inst.active_conditions).to eq([{ name: 'prone', turns_left: nil }])
    get '/encounter', {}, dm
    expect(last_response.body).to match(%r{<span class="cond-badge cond-effect">Prone<form})
  end

  it 'lays Burning with its N' do
    add(name: 'burning', amount: '4', turns: '')
    expect(inst.burning_amount).to eq(4)
    get '/encounter', {}, dm
    expect(last_response.body).to include('Burning 4<form')
  end

  it 'ignores a name the catalog does not hold' do
    add(name: 'not_a_condition')
    expect(last_response.status).to eq(302)
    expect(inst.active_conditions).to eq([])
  end

  it 'removes a Condition from its ×' do
    add(name: 'stunned', turns: '2')
    get '/encounter', {}, dm
    expect(last_response.body).to include(
      %(action="/encounter/conditions/remove" class="cond-x-form"><input type="hidden" name="combatant_id" value="#{combatant[:id]}"><input type="hidden" name="name" value="stunned">)
    )
    post '/encounter/conditions/remove', { combatant_id: combatant[:id], name: 'stunned' }, dm
    expect(last_response.status).to eq(302)
    expect(inst.active_conditions).to eq([])
  end

  it 'offers the DM every catalog Condition but the ones the engine lays itself' do
    get '/encounter', {}, dm
    body = last_response.body
    expect(body).to include('action="/encounter/conditions/add"', '<option value="distracted">Distracted</option>',
                            '<option value="full_concealment">Full Concealment</option>')
    expect(body).not_to include('<option value="regenerating">')
  end

  it 'shows a player the badge without either control' do
    add(name: 'stunned', turns: '2')
    get '/encounter', {}, player
    body = last_response.body
    expect(body).to include('Stunned (2 turns)')
    expect(body).not_to include('cond-x', 'cond-add', '/encounter/conditions/')
  end

  it 'refuses a player' do
    add({ name: 'stunned' }, player)
    expect(last_response.status).to eq(403)
    post '/encounter/conditions/remove', { combatant_id: combatant[:id], name: 'stunned' }, player
    expect(last_response.status).to eq(403)
    expect(inst.active_conditions).to eq([])
  end

  it 'leaves both controls off the Status page demos' do
    get '/status?view=encounter', {}, dm
    expect(last_response.body).not_to include('cond-x', 'cond-add')
  end
end
