require 'spec_helper'
require 'rack/test'
require_relative '../app'

# The DM's hotspot switch on the Status page (lib/routes/hotspot.rb,
# views/_hotspot.erb, docs/project/hotspot.md).
RSpec.describe 'Hotspot switch', type: :request do
  include Rack::Test::Methods
  def app = Sinatra::Application

  PLAYER_PHONE = { 'REMOTE_ADDR' => '192.168.1.50' }.freeze

  let(:hotspot) { instance_double(Hotspot, status: { state: :off, error: nil, movable: false }, start: nil, stop: nil) }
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

  it 'offers Start when the hotspot is off' do
    body = status_page(state: :off, error: nil, movable: false)
    expect(body).to include('<h2 id="hotspot">Hotspot</h2>', 'action="/hotspot/start"', 'Start hotspot')
    expect(body).not_to include('name="move"', 'Stop hotspot')
  end

  it 'shows why the last start failed, and the move when that can get around it' do
    body = status_page(state: :off, error: 'Channel 52 is <not> allowed.', movable: true)
    expect(body).to include('Channel 52 is &lt;not&gt; allowed.', 'name="move" value="1"', 'then start')
  end

  it 'shows the network, its password and who is on it while it runs' do
    body = status_page(state: :on, ssid: 'Crimson Steel', password: 'abcde-fghjk', address: '10.42.0.1', phones: 3)
    expect(body).to include('Crimson Steel', 'abcde-fghjk', 'http://10.42.0.1:', 'action="/hotspot/stop"')
    expect(body).to match(%r{Phones on it</th><td>3</td>})
    expect(body).not_to include('Start hotspot')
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

  it 'starts and stops for the DM only' do
    post '/hotspot/start'
    expect(hotspot).to have_received(:start).with(move: false)
    expect(last_response).to be_redirect
    expect(last_response.location).to end_with('/status#hotspot')

    post '/hotspot/start', move: '1'
    expect(hotspot).to have_received(:start).with(move: true)

    post '/hotspot/stop'
    expect(hotspot).to have_received(:stop)
  end

  it 'refuses a player, and shows a player no switch' do
    post '/hotspot/start', {}, PLAYER_PHONE
    expect(last_response.status).to eq(403)
    post '/hotspot/stop', {}, PLAYER_PHONE
    expect(last_response.status).to eq(403)
    expect(hotspot).not_to have_received(:start)
    expect(hotspot).not_to have_received(:stop)

    get '/status', {}, PLAYER_PHONE
    expect(last_response.body).not_to include('hotspot')
  end
end
