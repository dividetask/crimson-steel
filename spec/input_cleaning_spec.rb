require 'spec_helper'
require 'rack/test'
require 'tmpdir'
require 'json'
require_relative '../app'

# docs/project/input_cleaning.md
RSpec.describe InputCleaning do
  it 'makes one bounded line of plain text' do
    expect(described_class.text("a<b>\u0000c\nd")).to eq('a b c d')
    expect(described_class.text('x' * 5000).length).to eq(2000)
    expect(described_class.text("ok \xFF".b)).to eq('ok')
    expect(described_class.text("D’Arcy & O'Neil")).to eq("D’Arcy & O'Neil")
  end

  it 'cleans every string of a tree and leaves the other values' do
    tree = { 'a<' => ['<i>x</i>', 3, nil, true, { 'k' => "l\tm" }] }
    expect(described_class.deep(tree)).to eq('a' => ['i x /i', 3, nil, true, { 'k' => 'l m' }])
  end

  it 'reads a number from any JSON value' do
    expect([5, '7', 2.9, nil, {}, [1], true].map { |v| described_class.int(v) }).to eq([5, 7, 2, 0, 0, 0, 0])
  end

  describe 'on a request', type: :request do
    include Rack::Test::Methods
    def app = Sinatra::Application

    let(:tmp) { Dir.mktmpdir('cleaning-spec') }
    let(:phone) { { 'REMOTE_ADDR' => '192.168.1.50', 'CONTENT_TYPE' => 'application/json' } }

    before do
      header 'Host', '192.168.1.10:4567'
      DeviceRegistry.instance_variable_set(:@instance, DeviceRegistry.new(File.join(tmp, 'devices.json')))
      RollLog.instance_variable_set(:@store, RollLog::Store.new({}, data_path: File.join(tmp, 'rolls.json')))
    end

    after do
      DeviceRegistry.reset!
      RollLog.reset!
      FileUtils.remove_entry(tmp)
    end

    it 'cleans a player’s JSON body before the route stores it' do
      post '/dm/roll', JSON.generate('creature_name' => '<b>Bob</b>', 'roll_name' => "Per\u0007ception " + ('x' * 500),
                                     'tn' => {}, 'dice' => [3, {}, '4'], 'bonus_penalty_list' => [['Luck', {}]]), phone
      expect(last_response.status).to eq(200)
      e = RollLog.store.recent.first
      expect(e['creature_name']).to eq('b Bob /b')
      expect(e['roll_name'].length).to be <= 200
      expect(e['roll_name']).not_to match(/[[:cntrl:]]/)
      expect(e['tn']).to eq(0)
      expect(e['dice']).to eq([3, 0, 4])
    end

    it 'refuses a player’s body that is not an object, or is too large' do
      post '/dm/roll', '[1, 2]', phone
      expect(last_response.status).to eq(400)
      post '/dm/roll', JSON.generate('roll_name' => 'x' * (InputCleaning::BODY_MAX + 10)), phone
      expect(last_response.status).to eq(413)
    end

    it 'cleans a player’s query' do
      get '/spell-detail', { name: '<script>alert(1)</script>' }, 'REMOTE_ADDR' => '192.168.1.50'
      expect(last_response.body).not_to include('<script>alert(1)')
    end
  end
end
