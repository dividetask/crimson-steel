require 'spec_helper'
require 'rack/test'
require 'tmpdir'
require 'json'
require_relative '../app'

# docs/project/rebuild_characters.md
RSpec.describe 'Rebuilding every Player Character', type: :request do
  include Rack::Test::Methods
  def app = Sinatra::Application

  let(:garroth) { 8 } # Barbarian 4, human
  let(:phone_id) { '0123456789abcdef' }
  let(:phone) { { 'REMOTE_ADDR' => '192.168.1.50', 'HTTP_COOKIE' => "crimson_device_id=#{phone_id}" } }
  # Garroth's own choices, made to fit the point buy and his Skill Picks.
  let(:choices) do
    pre = get_json('/api/creation/rebuild')['choices']
    pre.merge('attributes' => { 'str' => 14, 'dex' => 11, 'con' => 12, 'int' => 10, 'wis' => 10, 'cha' => 7 },
              'skills' => pre['skills'] + ['perception'],
              'feats' => [{ 'feat' => 'Armor Proficiency', 'grant' => 'bonus_feat' }])
  end

  around(:each) do |ex|
    Dir.mktmpdir('rebuild') do |dir|
      @dir = dir
      Creatures::Dataset.reset!
      Creatures::Dataset.data_dir = dir
      ex.run
    ensure
      Creatures::Dataset.reset!
      LevelTargets.reset!
      DeviceRegistry.reset!
    end
  end

  before do
    Creatures::Dataset.load!
    LevelTargets.instance = LevelTargets.new(File.join(@dir, 'level_targets.json'))
    DeviceRegistry.instance_variable_set(:@instance, DeviceRegistry.new(File.join(@dir, 'devices.json')))
    DeviceRegistry.instance.create(phone_id)
    header 'Host', '192.168.1.10:4567'
  end

  def as_dm = allow_any_instance_of(Sinatra::Application).to(receive(:dm_host?).and_return(true))

  def get_json(path)
    get path, {}, phone
    JSON.parse(last_response.body)
  end

  def post_json(path, body)
    post path, JSON.generate(body), phone.merge('CONTENT_TYPE' => 'application/json')
    JSON.parse(last_response.body)
  end

  def start
    as_dm
    post '/player_rebuild'
    allow_any_instance_of(Sinatra::Application).to receive(:dm_host?).and_call_original
  end

  it 'is asked for every Player Character by the DM, after a confirm, and by no player' do
    as_dm
    get '/status'
    expect(last_response.body).to include('action="/player_rebuild"',
                                          'data-confirm="Prompt each player to rebuild their characters?"')
    post '/player_rebuild'
    pcs = Creatures.player_controlled.map { |c| c[:id] }
    expect(pcs.map { |id| Rebuilds.creating?(id) }.uniq).to eq([true])
    saved = YAML.safe_load_file(File.join(@dir, 'creatures_data_pcs.yaml'))['characters']
    expect(saved.map { |c| c.dig('metadata', 'rebuild', 'stage') }.uniq).to eq(['create'])
    expect(File).not_to exist(File.join(@dir, 'rebuilds.json'))
    get '/status'
    expect(last_response.body).to include('Rebuilding')
  end

  it 'refuses a player' do
    post '/player_rebuild', {}, phone
    expect(last_response.status).to eq(403)
  end

  context 'on the character\'s tablet' do
    before do
      DeviceRegistry.instance.assign_character(phone_id, garroth)
      start
    end

    it 'says so in hello, and fills in the old choices' do
      expect(get_json('/api/hello')).to include('rebuild' => true, 'levels_owed' => 0)
      j = get_json('/api/creation/rebuild')
      expect(j['id']).to eq(garroth)
      expect(j['choices']).to include('name' => 'Garroth Vask', 'race' => 'human', 'class' => 'barbarian',
                                      'skills' => %w[athletics survival sense_motive stealth])
      expect(j['choices']['attributes']).to eq('str' => 14, 'dex' => 12, 'con' => 14, 'int' => 9, 'wis' => 10, 'cha' => 7)
      expect(j['dropped']).to eq([])
      expect(get_json('/api/creation')['classes']).not_to be_empty
    end

    it 'shows its own pictures and Items on the preview, not starting gear' do
      Creatures::Dataset.get(garroth)[:metadata].merge!('portrait' => '/images/garroth.png', 'creature_token' => '/images/g.png')
      Equipment.instance.add_item("character:#{garroth}", 'item' => 'Torch', 'quantity' => 1)
      sheet = post_json('/api/creation/preview', 'choices' => choices)['sheet']
      expect(sheet).to include('portrait' => '/images/garroth.png', 'icon' => '/images/g.png')
      items = (sheet['inventory']['equipped'] + sheet['inventory']['inventory']).map { |r| r['name'] }
      expect(items).to include('Torch')
      expect(items).to include('+2 Vicious Great sword')
      expect(sheet['inventory']['manageable']).to be(false)
    end

    it 'lets points remaining go below zero for attributes past the range' do
      cost = PlayerCreation.allocation[:cost]
      expect([cost[16], cost[17], cost[18], cost[6]]).to eq([16, 20, 24, -3])
      expect(PlayerCreation.errors(choices.merge('attributes' => choices['attributes'].merge('str' => 18)))['skills'])
        .to include('Spend every attribute point (-15 left).')
    end

    # Every level's questions answered with the old pick, else the first on offer.
    def level_answers
      answers = []
      30.times do
        q = post_json('/api/creation/levels', 'choices' => choices, 'answers' => answers)['question'] or break
        got = q['suggested'].to_s.split(';')
        got += (q['options'].map { |o| o['value'] } - got).first(q['count'] - got.size) if q['kind'] == 'many'
        got += [q['options'].first['value']] * (q['count'] - got.size) if q['kind'] == 'attributes'
        answers << case q['kind']
                   when 'many', 'buy', 'attributes' then got.join(';')
                   when 'text' then got.first || 'hiding'
                   else got.first || q['options'].first['value']
                   end
      end
      answers
    end

    it 'asks its levels back on the same steps, with its old picks, and takes nothing until Confirm' do
      expect(post_json('/api/creation/preview', 'choices' => choices)['levels_owed']).to eq(3)
      out = post_json('/api/creation/levels', 'choices' => choices, 'answers' => [])
      expect(out).to include('owed' => 3)
      expect(out['question']).to include('title' => 'Which Class gains the level?', 'suggested' => 'barbarian',
                                         'stage' => 'Choose Class')
      expect(Creatures.lookup(garroth).total_level).to eq(4)
      res = post_json('/api/creation', 'choices' => choices, 'answers' => ['barbarian'])
      expect(res['ok']).to be(false)
      expect(Rebuilds.creating?(garroth)).to be(true)
    end

    it 'remakes the same character with every level at Confirm, keeps the rest, and is over' do
      Equipment.instance.add_item("character:#{garroth}", 'item' => 'Torch', 'quantity' => 1)
      answers = level_answers
      sheet = post_json('/api/creation/preview', 'choices' => choices, 'answers' => answers)['sheet']
      expect(sheet['title']).to include('Level 4')
      expect(post_json('/api/creation', 'choices' => choices, 'answers' => answers)).to eq('ok' => true, 'id' => garroth)
      acc = Creatures.lookup(garroth)
      expect([acc.name, acc.total_level, acc.record[:tier]]).to eq(['Garroth Vask', 4, nil])
      expect(Equipment.instance.get_inventory("character:#{garroth}").map(&:item_type)).to include('Torch')
      expect(Rebuilds.stage(garroth)).to be_nil
      expect(get_json('/api/hello')).to include('rebuild' => false, 'levels_owed' => 0)
    end
  end

  it 'goes first on a Shared tablet, whatever is picked on it' do
    DeviceRegistry.instance.assign_shared(phone_id)
    as_dm
    Rebuilds.start!([garroth])
    allow_any_instance_of(Sinatra::Application).to receive(:dm_host?).and_call_original
    others = Creatures.player_controlled.map { |c| c[:id] } - [garroth]
    get '/api/hello', {}, phone.merge('HTTP_X_CRIMSON_AS' => others.first.to_s)
    j = JSON.parse(last_response.body)
    expect(j['character']['id']).to eq(garroth)
    expect(j['rebuild']).to be(true)
  end
end
