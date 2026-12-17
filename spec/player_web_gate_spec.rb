require 'spec_helper'
require 'rack/test'
require 'tmpdir'
require 'json'
require_relative '../app'

# docs/project/menu_layout.md → Players: the website is the DM's.
RSpec.describe 'A player on the website', type: :request do
  include Rack::Test::Methods
  def app = Sinatra::Application

  let(:tmp)    { Dir.mktmpdir('player-gate') }
  let(:player) { { 'REMOTE_ADDR' => '192.168.1.50' } }
  let(:dm)     { { 'REMOTE_ADDR' => '127.0.0.1' } }

  before do
    header 'Host', '192.168.1.10:4567'
    DeviceRegistry.instance_variable_set(:@instance, DeviceRegistry.new(File.join(tmp, 'devices.json')))
  end

  after do
    DeviceRegistry.reset!
    FileUtils.remove_entry(tmp) if File.exist?(tmp)
  end

  it 'is sent from the front page to Status, which says who the device is' do
    get '/', {}, player
    expect(last_response).to be_redirect
    expect(last_response.headers['Location']).to end_with('/status')
    get '/status', {}, player
    expect(last_response.status).to eq(200)
    expect(last_response.body).to include('Device id')
  end

  it 'gets the Status page, refused, for every other page' do
    %w[/character-sheets /encounter /store /notes /compendium /atlas/map /spell-detail /dm].each do |path|
      get path, {}, player
      expect(last_response.status).to eq(403), path
      expect(last_response.body).to include('Device id'), path
    end
  end

  it 'changes nothing through the website' do
    %w[/character-sheets/level-up /character-sheets/feat /store/checkout /atlas/add /encounter/loot_pile/claim
       /inventory/sell_delete /devices/assign].each do |path|
      post path, {}, player
      expect(last_response.status).to eq(403), path
      expect(last_response.body).to be_empty, path
    end
  end

  it 'still reaches what the app asks for' do
    get '/api/hello', {}, player
    expect(last_response.status).to eq(200)
    get '/api/app/latest', {}, player
    expect(last_response.status).to eq(200)
    # Past the gate, these answer for themselves: never its empty 403.
    %w[/inventory/equip /inventory/unequip /inventory/discard /inventory/claim /inventory/claim_equip /dm/roll].each do |path|
      post path, {}, player
      expect([last_response.status, last_response.body]).not_to eq([403, '']), path
    end
  end

  it 'leaves the DM every page' do
    get '/character-sheets', {}, dm
    expect(last_response.status).to eq(200)
  end

  # Rack's `request.ip` believes X-Forwarded-For from a LAN address.
  it 'is not made the DM by a forwarded address' do
    get '/character-sheets', {}, player.merge('HTTP_X_FORWARDED_FOR' => '127.0.0.1')
    expect(last_response.status).to eq(403)
    post '/devices/assign', {}, player.merge('HTTP_X_FORWARDED_FOR' => '127.0.0.1')
    expect(last_response.status).to eq(403)
    get '/api/hello', {}, player.merge('HTTP_X_FORWARDED_FOR' => '127.0.0.1')
    expect(JSON.parse(last_response.body)['dm']).to be(false)
  end
end
