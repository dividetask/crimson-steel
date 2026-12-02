require 'spec_helper'
require 'rack/test'
require 'tmpdir'
require_relative '../../app'

# The DM reads each Combatant's Tier from the colour of its name on the Combat
# Tracker (views/_initiative_stub.erb, docs/common/ui/encounter_initiative_stub.md).
RSpec.describe 'Tier colour on the Combat Tracker', type: :request do
  include Rack::Test::Methods
  def app = Sinatra::Application

  let(:tmp) { Dir.mktmpdir('tier-colour') }
  let(:pc) { Creatures.player_controlled.first }
  let(:tier) { Creatures.lookup(pc[:id]).tier }
  let(:dm) { { 'REMOTE_ADDR' => '127.0.0.1' } }
  let(:player) { { 'REMOTE_ADDR' => '192.168.1.50' } }

  before do
    header 'Host', 'localhost'
    DeviceRegistry.instance_variable_set(:@instance, DeviceRegistry.new(File.join(tmp, 'devices.json')))
    conditions = Hash.new { |h, id| h[id] = Conditions::Instance.new }
    Encounter.state = Encounter::State.new(
      {}, data_path: File.join(tmp, 'encounter.json'),
      creature_lookup: ->(id) { Creatures.lookup(id) }, conditions_for: ->(id) { conditions[id] }
    )
    Encounter.state.reconcile_pcs(Creatures.player_controlled.map { |c| c[:id] })
    Encounter.state.start_combat
    Encounter.state.set_phase('combat')
  end

  after do
    DeviceRegistry.reset!
    FileUtils.remove_entry(tmp) if File.exist?(tmp)
  end

  it "colours a Combatant's name by its Tier for the DM" do
    get '/encounter', {}, dm
    expect(last_response.status).to eq(200)
    expect(last_response.body).to include(%(<span class="initiative-name tier-#{tier}" title="Tier #{tier}">#{pc[:name]}</span>))
  end

  it 'shows a player every name in the plain colour' do
    get '/encounter', {}, player
    expect(last_response.body).to include(%(<span class="initiative-name">#{pc[:name]}</span>))
    expect(last_response.body).not_to match(/initiative-name tier-|title="Tier/)
  end

  it 'colours the DM demos on the Status page and leaves the player demo plain' do
    get '/status?view=encounter', {}, dm
    body = last_response.body
    expect(body.scan('<span class="initiative-name tier-3" title="Tier 3">Ash Windmere</span>').length).to eq(2)
    expect(body.scan('<span class="initiative-name">Ash Windmere</span>').length).to eq(1)
    expect(body).to include('tier-0" title="Tier 0">Goblin Archer', 'tier-4" title="Tier 4">Bryn Ironvein')
  end
end
