require 'spec_helper'
require 'rack/test'
require 'tmpdir'
require 'json'
require_relative '../app'

# docs/project/device_assignment.md → Picking on the tablet, Device identity.
RSpec.describe 'A tablet picks what it plays', type: :request do
  include Rack::Test::Methods
  def app = Sinatra::Application

  ONE = '1111111111111111'.freeze
  TWO = '2222222222222222'.freeze

  let(:tmp)      { Dir.mktmpdir('device-pick') }
  let(:registry) { DeviceRegistry.instance }
  let(:pcs)      { Creatures.player_controlled }
  let(:host)     { { 'REMOTE_ADDR' => '127.0.0.1' } }

  before do
    header 'Host', '192.168.1.10:4567'
    DeviceRegistry.instance_variable_set(:@instance, DeviceRegistry.new(File.join(tmp, 'devices.json')))
  end

  after do
    DeviceRegistry.reset!
    FileUtils.remove_entry(tmp) if File.exist?(tmp)
  end

  def env(id) = { 'REMOTE_ADDR' => '192.168.1.60', 'HTTP_COOKIE' => "crimson_device_id=#{id}" }

  def hello(id)
    get '/api/hello', {}, env(id)
    JSON.parse(last_response.body)
  end

  def pick(id, choice)
    post '/api/assignment', JSON.generate(choice: choice), env(id).merge('CONTENT_TYPE' => 'application/json')
    last_response.status
  end

  def keys(id) = hello(id)['choices'].map { |c| c['key'] }

  it 'is offered every Player Character, DM, New Character and Shared' do
    expect(keys(ONE)).to eq(pcs.map { |c| c[:id].to_s } + %w[dm new shared])
  end

  it 'plays the Character it picks at once, and is offered nothing more' do
    expect(pick(ONE, pcs.first[:id].to_s)).to eq(200)
    h = hello(ONE)
    expect(h['character']).to include('id' => pcs.first[:id])
    expect(h['choices']).to be_nil
    expect(pick(ONE, pcs[1][:id].to_s)).to eq(409)
    expect(registry.character_id_for(ONE)).to eq(pcs.first[:id])
  end

  it 'takes a Character from the tablet that had it, which picks again' do
    pick(ONE, pcs.first[:id].to_s)
    expect(hello(TWO)['choices'].first).to include('key' => pcs.first[:id].to_s, 'taken' => true)
    expect(pick(TWO, pcs.first[:id].to_s)).to eq(200)
    expect(registry.character_id_for(ONE)).to be_nil
    expect(keys(ONE)).to include(pcs.first[:id].to_s)
  end

  it 'makes itself the DM with no approval, and no other tablet is offered DM then' do
    expect(pick(ONE, 'dm')).to eq(200)
    expect(hello(ONE)).to include('dm' => true, 'choices' => nil)
    expect(keys(TWO)).not_to include('dm')
    expect(pick(TWO, 'dm')).to eq(422)
    expect(registry.dm?(TWO)).to be(false)
  end

  it 'picks New Character or Shared' do
    expect(pick(ONE, 'new')).to eq(200)
    expect(hello(ONE)).to include('new_character' => true, 'choices' => nil)
    expect(pick(TWO, 'shared')).to eq(200)
    expect(hello(TWO)['shared']).to be_an(Array)
    expect(hello(TWO)['choices']).to be_nil
  end

  it 'refuses what is not offered' do
    expect(pick(ONE, 'npcs')).to eq(422)
    expect(pick(ONE, '999999')).to eq(422)
    expect(pick(ONE, '')).to eq(422)
  end

  it 'picks again once the DM unassigns it' do
    pick(ONE, pcs.first[:id].to_s)
    post '/devices/assign', { device_id: ONE, character_id: '' }, host
    expect(keys(ONE)).to include('dm')
  end

  describe 'the DM tablet’s Devices' do
    before do
      pick(ONE, 'dm')
      hello(TWO)
    end

    def dm_post(id, choice)
      post "/api/dm/devices/#{id}", JSON.generate(choice: choice), env(ONE).merge('CONTENT_TYPE' => 'application/json')
      last_response.status
    end

    it 'lists every tablet and what it may be set to' do
      get '/api/dm/devices', {}, env(ONE)
      j = JSON.parse(last_response.body)
      expect(j['devices'].map { |d| [d['id'], d['label'], d['mine']] })
        .to contain_exactly([ONE, 'DM', true], [TWO, 'Unassigned', false])
      expect(j['options'].map { |o| o['key'] }).to eq(['', 'dm', 'new', 'shared'] + pcs.map { |c| c[:id].to_s })
    end

    it 'changes what a tablet plays, and unassigns it' do
      expect(dm_post(TWO, pcs.first[:id].to_s)).to eq(200)
      expect(registry.character_id_for(TWO)).to eq(pcs.first[:id])
      expect(dm_post(TWO, '')).to eq(200)
      expect(registry.character_id_for(TWO)).to be_nil
      expect(dm_post(TWO, 'npcs')).to eq(422)
      expect(dm_post('nobody', '')).to eq(404)
    end

    it 'answers the DM tablet while it views as a Character (settings.md ⑤)' do
      as = env(ONE).merge('HTTP_X_CRIMSON_AS' => pcs.first[:id].to_s)
      get '/api/dm/devices', {}, as
      expect(last_response.status).to eq(200)
      post "/api/dm/devices/#{TWO}", JSON.generate(choice: ''), as.merge('CONTENT_TYPE' => 'application/json')
      expect(last_response.status).to eq(200)
    end

    it 'answers the DM tablet only' do
      get '/api/dm/devices', {}, env(TWO)
      expect(last_response.status).to eq(403)
      post "/api/dm/devices/#{ONE}", JSON.generate(choice: ''), env(TWO).merge('CONTENT_TYPE' => 'application/json')
      expect(last_response.status).to eq(403)
      expect(registry.dm?(ONE)).to be(true)
    end
  end

  describe 'a browser' do
    let(:browser) { { 'REMOTE_ADDR' => '192.168.1.70', 'HTTP_USER_AGENT' => 'Mozilla/5.0' } }

    it 'is no device: the Status page and the APK make no record and set no cookie' do
      get '/status', {}, browser
      expect(last_response.status).to eq(200)
      expect(last_response.headers['set-cookie'].to_s).not_to include('crimson_device_id')
      get '/api/app/latest', {}, browser
      get '/status', {}, host
      expect(registry.list).to be_empty
    end

    it 'the app without an id of its own is issued one on its first request' do
      get '/api/hello', {}, 'REMOTE_ADDR' => '192.168.1.71', 'HTTP_USER_AGENT' => 'Dalvik/2.1.0'
      id = last_response.headers['set-cookie'].to_s[/crimson_device_id=([^;]+)/, 1]
      expect(registry.find(id)).to include('user_agent' => 'Dalvik/2.1.0')
    end
  end
end
