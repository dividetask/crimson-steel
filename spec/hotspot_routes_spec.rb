require 'spec_helper'
require 'rack/test'
require_relative '../app'

# The DM's hotspot switch on the Status page (lib/routes/hotspot.rb,
# views/_hotspot.erb, docs/project/hotspot.md).
RSpec.describe 'Hotspot switch', type: :request do
  include Rack::Test::Methods
  def app = Sinatra::Application

  PLAYER_PHONE = { 'REMOTE_ADDR' => '192.168.1.50' }.freeze

  let(:hotspot) { instance_double(Hotspot, status: { state: :off, enabled: false, error: nil, movable: false }, enable: nil, disable: nil, heard: nil) }
  before do
    header 'Host', 'localhost'
    allow(Hotspot).to receive(:instance).and_return(hotspot)
  end

  def status_page(state)
    allow(hotspot).to receive(:status).and_return(state)
    get '/status'
    expect(last_response.status).to eq(200)
    last_response.body
  end

  it 'offers the checkbox, unchecked, when the hotspot is off' do
    body = status_page(state: :off, enabled: false, error: nil, movable: false)
    expect(body).to include('<h2 id="hotspot">Hotspot</h2>', 'action="/hotspot/enabled"', 'Hotspot enabled')
    expect(body).to match(/<input type="checkbox" name="enabled" value="1"\s+onchange/)
    expect(body).not_to include('name="move"', 'The server is starting it')
  end

  it 'says the server is on it when the hotspot is enabled but not up yet' do
    body = status_page(state: :off, enabled: true, error: nil, movable: false)
    expect(body).to match(/name="enabled" value="1" checked/)
    expect(body).to include('The server is starting it.')
  end

  it 'shows why the last start failed, and the move when that can get around it' do
    body = status_page(state: :off, enabled: true, error: 'Channel 52 is <not> allowed.', movable: true)
    expect(body).to include('Channel 52 is &lt;not&gt; allowed.', 'The server tries again every minute.', 'name="move" value="1"', 'then start')
  end

  it 'shows the network, its password and what it hears from the phones while it runs' do
    body = status_page(state: :on, enabled: true, ssid: 'Crimson Steel', password: 'abcde-fghjk', address: '10.42.0.1', phones: 3,
                       heard: { searches: 4, requests: 120, last: Time.new(2026, 12, 2, 12, 41, 9) })
    expect(body).to include('Crimson Steel', 'abcde-fghjk', 'http://10.42.0.1:', '4 searches, 120 requests (last 12:41:09)')
    expect(body).to match(%r{Phones on it</th><td>3</td>})
    expect(body).to match(/name="enabled" value="1" checked/)
  end

  it 'says what a hotspot without internet means for phones with mobile data, only when it has none' do
    running = { state: :on, enabled: true, ssid: 'Crimson Steel', password: 'abcde-fghjk', address: '10.42.0.1', phones: 1, heard: {} }
    expect(status_page(running.merge(internet: false))).to include('so the hotspot has none', 'turn its mobile data off',
                                                                    'choose to stay connected')
    [true, nil].each { |internet| expect(status_page(running.merge(internet: internet))).not_to include('so the hotspot has none') }
  end

  it 'tells the DM to run the setup once' do
    body = status_page(state: :needs_setup)
    expect(body).to include('sudo bin/hotspot-setup')
    expect(body).not_to include('action="/hotspot/start"')
  end

  it 'asks for the setup again when it has changed' do
    expect(status_page(state: :needs_setup, outdated: true)).to include("The hotspot's setup has changed. Run it again", 'sudo bin/hotspot-setup')
  end

  it 'names the networks in range that the computer could join instead' do
    body = status_page(state: :off, error: 'Channel 48 is not allowed.', movable: true, nearby: ['Library', 'Cafe <Legacy>'])
    expect(body).to include('In range on channels this card can host on: Library, Cafe &lt;Legacy&gt;.')
  end

  it 'says when the computer cannot do it' do
    body = status_page(state: :unsupported)
    expect(body).to include('needs Linux with NetworkManager')
    expect(body).not_to include('action="/hotspot/start"')
  end

  it 'enables and disables for the DM' do
    post '/hotspot/enabled', enabled: '1'
    expect(hotspot).to have_received(:enable).with(move: false)
    expect(last_response).to be_redirect
    expect(last_response.location).to end_with('/status#hotspot')

    post '/hotspot/enabled', enabled: '1', move: '1'
    expect(hotspot).to have_received(:enable).with(move: true)

    post '/hotspot/enabled', enabled: '0'
    expect(hotspot).to have_received(:disable)
  end

  it 'counts every request for the card' do
    get '/status', {}, PLAYER_PHONE
    expect(hotspot).to have_received(:heard).with(:requests, '192.168.1.50')
  end

  it 'refuses a player, and shows a player no switch' do
    post '/hotspot/enabled', { enabled: '1' }, PLAYER_PHONE
    expect(last_response.status).to eq(403)
    post '/hotspot/enabled', { enabled: '0' }, PLAYER_PHONE
    expect(last_response.status).to eq(403)
    expect(hotspot).not_to have_received(:enable)
    expect(hotspot).not_to have_received(:disable)

    get '/status', {}, PLAYER_PHONE
    expect(last_response.body).not_to include('hotspot')
  end
end
