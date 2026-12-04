require 'spec_helper'
require 'rack/test'
require 'tmpdir'
require_relative '../../app'

# The Acting Combatant's Character Sheet on the Encounter page, beneath the
# map and above the notes (views/encounter.erb, docs/project/menu_layout.md).
# The DM sees it for whoever is acting; players only for a Player Character.
RSpec.describe "The Acting Combatant's sheet on the Encounter page", type: :request do
  include Rack::Test::Methods
  def app = Sinatra::Application

  let(:tmp) { Dir.mktmpdir('acting-sheet') }
  let(:pc) { Creatures.player_controlled.first }
  let(:enemy_id) { Creatures.list(group: 'enemy').first.first }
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
    Encounter.state.add_combatant(enemy_id.to_s)
    Encounter.state.start_combat
    Encounter.state.set_phase('combat')
  end

  after do
    DeviceRegistry.reset!
    FileUtils.remove_entry(tmp) if File.exist?(tmp)
  end

  def act!(creature_id)
    combatant = Encounter.state.combatants.find { |c| c[:creature_id].to_s == creature_id.to_s }
    Encounter.state.set_acting_combatant(combatant[:id])
  end

  # What follows the sheet section's opening tag, up to the notes.
  def sheet_for(viewer)
    get '/encounter', {}, viewer
    expect(last_response.status).to eq(200)
    last_response.body.split('<section class="encounter-acting-sheet">', 2)[1]
  end

  it "shows the DM an enemy's sheet on its turn, above the notes" do
    act!(enemy_id)
    sheet = sheet_for(dm)
    expect(sheet).to include(Creatures.lookup(enemy_id).name)
    expect(sheet).to include('class="scene-section"')
    expect(sheet.index(Creatures.lookup(enemy_id).name)).to be < sheet.index('class="scene-section"')
  end

  it "never shows a player an enemy's sheet" do
    act!(enemy_id)
    expect(sheet_for(player)).to be_nil
  end

  it "shows a Player Character's sheet to the DM and to players" do
    act!(pc[:id])
    expect(sheet_for(dm)).to include(pc[:name])
    expect(sheet_for(player)).to include(pc[:name])
  end
end
