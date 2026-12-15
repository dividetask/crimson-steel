require 'spec_helper'
require 'rack/test'
require 'tmpdir'
require_relative '../app'

# docs/project/device_assignment.md → DM devices: the DM makes a device a DM
# device on the Status page, and its browser then gets the DM's controls.
RSpec.describe 'DM devices', type: :request do
  include Rack::Test::Methods
  def app = Sinatra::Application

  TABLET = '41d5075b-aaaa-bbbb-cccc-000000000001'.freeze
  PHONE  = '41d5075b-aaaa-bbbb-cccc-000000000002'.freeze
  APP    = '0123456789abcdef'.freeze

  let(:tmp)    { Dir.mktmpdir('dm-device') }
  let(:host)   { { 'REMOTE_ADDR' => '127.0.0.1' } }
  let(:tablet) { { 'REMOTE_ADDR' => '192.168.1.60', 'HTTP_COOKIE' => "crimson_device_id=#{TABLET}" } }
  let(:phone)  { { 'REMOTE_ADDR' => '192.168.1.50', 'HTTP_COOKIE' => "crimson_device_id=#{PHONE}" } }
  let(:registry) { DeviceRegistry.instance }
  let(:combatant) { Encounter.state.combatants.first }

  before do
    header 'Host', '192.168.1.10:4567'
    DeviceRegistry.instance_variable_set(:@instance, DeviceRegistry.new(File.join(tmp, 'devices.json')))
    Conditions.store = Conditions::Store.new({}, data_path: File.join(tmp, 'conditions.json'))
    Encounter.state = Encounter::State.new(
      {}, data_path: File.join(tmp, 'encounter.json'), creature_lookup: ->(id) { Creatures.lookup(id) }
    )
    Encounter.state.reconcile_pcs(Creatures.player_controlled.map { |c| c[:id] })
    [TABLET, PHONE, APP].each { |id| registry.create(id) }
  end

  after do
    DeviceRegistry.reset!
    FileUtils.remove_entry(tmp) if File.exist?(tmp)
  end

  def assign(device_id, to, env = host)
    post '/devices/assign', { device_id: device_id, character_id: to }, env
    last_response.status
  end

  def make_tablet_dm = assign(TABLET, 'dm')

  describe 'the Status page’s one Save' do
    it 'assigns every changed row and removes the ticked ones at once' do
      pc = Creatures.player_controlled.first[:id]
      post '/devices/save', { assign: { PHONE => pc.to_s, APP => '' }, remove: { TABLET => '1' } }, host
      expect(last_response.status).to eq(302)
      expect(registry.find(PHONE)['character_id']).to eq(pc)
      expect(registry.find(TABLET)).to be_nil
      expect(registry.find(APP)).not_to be_nil
      get '/status', {}, host
      expect(last_response.body).to include('name="remove[', 'action="/devices/save"')
    end

    it 'leaves a DM device alone when saved from a DM tablet' do
      make_tablet_dm
      post '/devices/save', { assign: { TABLET => '' }, remove: { TABLET => '1' } }, phone
      expect(registry.find(TABLET)).to include('dm' => true)
    end
  end

  describe 'made on the server’s own machine' do
    it 'marks the device, which then plays no Character' do
      registry.assign_character(TABLET, Creatures.player_controlled.first[:id])
      expect(make_tablet_dm).to eq(302)
      expect(registry.find(TABLET)).to include('dm' => true, 'character_id' => nil)
      expect(JSON.parse(File.read(File.join(tmp, 'devices.json'))).find { |d| d['device_id'] == TABLET }['dm']).to be(true)
    end

    it 'offers DM on a browser’s row and the app’s, not on its own' do
      get '/status', {}, host
      rows = last_response.body.scan(%r{<tr class="[^"]*">.*?</tr>}m)
      row = ->(id) { rows.find { |r| r.include?(%(title="#{id}")) } }
      expect(row.call(TABLET)).to include('<option value="dm">DM</option>')
      expect(row.call(APP)).to include('<option value="dm">DM</option>')
      expect(rows.find { |r| r.include?('this device') }).not_to include('<option value="dm"')
    end

    it 'shows a DM device as DM, with DM selected' do
      make_tablet_dm
      get '/status', {}, host
      row = last_response.body.scan(%r{<tr class="[^"]*">.*?</tr>}m).find { |r| r.include?(%(title="#{TABLET}")) }
      expect(row).to include('<strong>DM</strong>', '<option value="dm" selected>DM</option>')
    end

    it 'makes the app a DM device, which /api/hello reports so it opens the DM pages' do
      app_env = { 'REMOTE_ADDR' => '192.168.1.70', 'HTTP_COOKIE' => "crimson_device_id=#{APP}" }
      get '/api/hello', {}, app_env
      expect(JSON.parse(last_response.body)['dm']).to be(false)
      expect(assign(APP, 'dm')).to eq(302)
      expect(registry.dm?(APP)).to be(true)
      get '/api/hello', {}, app_env
      expect(JSON.parse(last_response.body)['dm']).to be(true)
    end

    it 'takes the role away again with a Character or (unassign)' do
      make_tablet_dm
      expect(assign(TABLET, '')).to eq(302)
      expect(registry.dm?(TABLET)).to be(false)
      get '/dm', {}, tablet
      expect(last_response.status).not_to eq(200)
    end
  end

  describe 'a DM device' do
    before { make_tablet_dm }

    it 'gets the DM’s pages and menu' do
      get '/character-sheets', {}, tablet
      expect(last_response.body).to include('View As Player', 'phase-select')
      get '/dm', {}, tablet
      expect(last_response.status).to eq(200)
      get '/status', {}, tablet
      expect(last_response.body).to include('Character Assignment')
    end

    it 'uses the DM’s controls' do
      post '/encounter/conditions/add', { combatant_id: combatant[:id], name: 'prone' }, tablet
      expect(last_response.status).to eq(302)
      expect(Conditions.store.instance_for(combatant[:creature_id]).active_conditions.map { |c| c[:name] }).to eq(['prone'])
    end

    it 'assigns Characters and removes devices' do
      pc = Creatures.player_controlled.first[:id]
      expect(assign(PHONE, pc, tablet)).to eq(302)
      expect(registry.character_id_for(PHONE)).to eq(pc)
      post '/devices/remove', { device_id: APP }, tablet
      expect(registry.find(APP)).to be_nil
    end

    it 'views as a player and back' do
      post '/view-as/toggle', {}, tablet
      expect(last_response.status).to eq(302)
    end

    it 'cannot make a DM device, nor change or remove one' do
      expect(assign(PHONE, 'dm', tablet)).to eq(403)
      expect(registry.dm?(PHONE)).to be(false)
      expect(assign(TABLET, '', tablet)).to eq(403)
      post '/devices/remove', { device_id: TABLET }, tablet
      expect(last_response.status).to eq(403)
      expect(registry.dm?(TABLET)).to be(true)
    end

    it 'is offered no DM choice and no controls on a DM device’s row' do
      get '/status', {}, tablet
      expect(last_response.body).not_to include('<option value="dm"')
      row = last_response.body.scan(%r{<tr class="[^"]*">.*?</tr>}m).find { |r| r.include?(%(title="#{TABLET}")) }
      expect(row).to include('<strong>DM</strong>')
      expect(row).not_to include('<form')
    end

    it 'does not get the hotspot switch, which changes the server computer’s Wi-Fi' do
      get '/status', {}, tablet
      expect(last_response.body).not_to include('id="hotspot"')
      post '/hotspot/enabled', { enabled: '1' }, tablet
      expect(last_response.status).to eq(403)
    end

    it 'is kept when the unassigned devices are removed' do
      post '/devices/remove_unassigned', {}, host
      ids = registry.list.map { |d| d['device_id'] }
      expect(ids).to include(TABLET)
      expect(ids).not_to include(PHONE, APP)
    end
  end

  it 'leaves every other device a player' do
    make_tablet_dm
    get '/dm', {}, phone
    expect(last_response.status).not_to eq(200)
    post '/encounter/conditions/add', { combatant_id: combatant[:id], name: 'prone' }, phone
    expect(last_response.status).to eq(403)
    expect(assign(TABLET, '', phone)).to eq(403)
    expect(assign(PHONE, 'dm', phone)).to eq(403)
  end

  it 'keeps the role when the app adopts the device’s record' do
    make_tablet_dm
    get '/api/hello', {}, { 'REMOTE_ADDR' => '192.168.1.70', 'HTTP_COOKIE' => 'crimson_device_id=fedcba9876543210',
                            'HTTP_X_CRIMSON_PREVIOUS_DEVICE' => TABLET }
    expect(registry.dm?('fedcba9876543210')).to be(true)
  end
end
