require 'spec_helper'
require 'rack/test'
require 'tmpdir'
require 'json'
require_relative '../../app'

# docs/project/feats.md: the Feats stub below the Character Sheet, who may
# use it, and the Feats on the sheet itself.
RSpec.describe 'Feats stub', type: :request do
  include Rack::Test::Methods
  def app = Sinatra::Application

  # Example Player Characters.
  let(:ash)   { 1 }  # Human Bard 3: a race Slot and the Bard's performance Feat
  let(:lira)  { 3 }  # Elf Wizard 3
  let(:vessa) { 11 } # Human Sorcerer 4: the race Slot and one from Evocation
  let(:player_env) { { 'REMOTE_ADDR' => '192.168.1.50' } }

  around(:each) do |ex|
    Dir.mktmpdir('feats-stub') do |dir|
      @dir = dir
      Creatures::Dataset.reset!
      Creatures::Dataset.data_dir = dir
      ex.run
    ensure
      Creatures::Dataset.reset!
      DeviceRegistry.reset!
    end
  end

  before do
    Creatures::Dataset.load!
    Conditions.store = Conditions::Store.new({}, data_path: File.join(@dir, 'c.json'))
    Encounter.state = Encounter::State.new({}, data_path: File.join(@dir, 'e.json'),
                                               creature_lookup: ->(id) { Creatures.lookup(id) })
    DeviceRegistry.instance_variable_set(:@instance, DeviceRegistry.new(File.join(@dir, 'devices.json')))
    header 'Host', 'localhost'
  end

  def as_dm     = allow_any_instance_of(Sinatra::Application).to(receive(:dm_host?).and_return(true))
  def as_player = allow_any_instance_of(Sinatra::Application).to(receive(:dm_host?).and_return(false))

  def as_player_of(id)
    as_player
    get '/api/hello', {}, player_env
    DeviceRegistry.instance.assign_character(rack_mock_session.cookie_jar['crimson_device_id'], id)
  end

  def sheet(id, *answers, **more)
    get '/character-sheets', { creature_id: id }.merge(answers.empty? ? {} : { ft: answers }).merge(more)
    expect(last_response.status).to eq(200)
    last_response.body.force_encoding('UTF-8')
  end

  def stub_html(id, *answers, **more) = sheet(id, *answers, **more)[%r{<details class="inv level-up feats".*?</details>}m]

  def feats(id) = Creatures.lookup(id).feats

  describe 'on the sheet' do
    it 'sits closed below the DM\'s sheet, saying how many Feats are left to choose' do
      as_dm
      html = stub_html(ash)
      expect(html).to start_with('<details class="inv level-up feats" id="feats">')
      expect(html).to include('Feats — 3 to choose', 'Which Feat Slot?', 'Human — Human Bonus Feats',
                              'Bard — Bard Performance Feats (Perform)', 'Perform (Dance) — Magical Feats')
    end

    it 'asks for the Feat, with what each one does, then for its Choice' do
      as_dm
      html = stub_html(vessa, 'bonus_feat')
      expect(html).to include('<h3 class="inv-section-title">Feat</h3>', '<option value="Prodigy">Prodigy</option>',
                              '<dt>Prodigy</dt>', 'Choose any two attributes')
      html = stub_html(vessa, 'bonus_feat', 'Prodigy')
      expect(html).to include('Prodigy: 2 attributes', 'name="ftpick[]" value="str"', 'data-count="2"')
      html = stub_html(vessa, 'bonus_feat', 'Prodigy', ftmany: 1, ftpick: %w[str con])
      expect(html).to include('Prodigy (Strength, Constitution)', 'Take this Feat', 'name="ft[]" value="str;con"')
    end

    it 'lists the Feats held on the sheet and in the stub, with Remove for the DM' do
      as_dm
      post '/character-sheets/feat', { creature_id: lira, ft: ['bonus_racial_feat_elf', 'Envoy'] }
      body = sheet(lira)
      expect(body).to include('Feat: Envoy')
      expect(body).to match(/\d+ Remaining Feats?/)
      html = stub_html(lira)
      expect(html).to include('Envoy <span class="feat-from">(Elf)</span>', 'action="/character-sheets/feat/remove"')
    end

    it 'is not shown for a Creature with no Feat and no Slot' do
      as_dm
      goblin = 2004 # Goblin A: its Race grants no Feat, and it has no Class
      expect(Feats.slots(Creatures.lookup(goblin))).to eq([])
      expect(stub_html(goblin)).to be_nil
    end
  end

  describe 'taking a Feat' do
    it 'spends the Slot and saves the Feat with its Choice' do
      as_dm
      post '/character-sheets/feat', { creature_id: vessa, ft: ['bonus_feat', 'Magical Training', 'Light'] }
      expect(last_response.status).to eq(302)
      expect(feats(vessa)).to eq([{ name: 'Magical Training', grant: 'bonus_feat', choice: 'Light' }])
      expect(Creatures.lookup(vessa).granted_abilities).to include({ name: 'Light', source: 'feat:Magical Training' })
      Creatures::Dataset.reset!
      Creatures::Dataset.data_dir = @dir
      Creatures::Dataset.load!
      expect(feats(vessa)).to eq([{ name: 'Magical Training', grant: 'bonus_feat', choice: 'Light' }])
    end

    it 'refuses answers that do not add up to a Feat, and says why' do
      as_dm
      post '/character-sheets/feat', { creature_id: vessa, ft: ['bonus_feat', 'Magical Training'] }
      expect(feats(vessa)).to eq([])
      follow_redirect!
      expect(last_response.body).to include('The Feat still has a question to answer.')
    end

    it 'lets the DM take a Feat off again, opening its Slot' do
      as_dm
      post '/character-sheets/feat', { creature_id: vessa, ft: ['bonus_feat', 'Skilled', 'stealth'] }
      expect(feats(vessa).length).to eq(1)
      post '/character-sheets/feat/remove', { creature_id: vessa, index: 0 }
      expect(feats(vessa)).to eq([])
      expect(stub_html(vessa)).to include('Feats — 2 to choose')
    end
  end

  describe 'a player' do
    it 'fills the Slots of their own Character, open on their sheet' do
      as_player_of(vessa)
      get '/character-sheets', { creature_id: vessa }, player_env
      html = last_response.body.force_encoding('UTF-8')[%r{<details class="inv level-up feats".*?</details>}m]
      expect(html).to start_with('<details class="inv level-up feats" id="feats" open>')
      expect(html).not_to include('feat/remove')
      post '/character-sheets/feat', { creature_id: vessa, ft: ['bonus_feat', 'Fleet of Foot'] }, player_env
      expect(feats(vessa).map { |f| f[:name] }).to eq(['Fleet of Foot'])
    end

    it 'sees no stub once nothing is left to choose, and none on another Character' do
      as_player_of(vessa)
      post '/character-sheets/feat', { creature_id: vessa, ft: ['bonus_feat', 'Fleet of Foot'] }, player_env
      post '/character-sheets/feat', { creature_id: vessa, ft: ['Silent Spell'] }, player_env
      expect(feats(vessa).last).to eq(name: 'Silent Spell', grant: 'evocation_feat', choice: nil)
      get '/character-sheets', { creature_id: vessa }, player_env
      expect(last_response.body).not_to include('id="feats"')
      get '/character-sheets', { creature_id: ash }, player_env
      expect(last_response.body).not_to include('id="feats"')
    end

    it 'cannot take a Feat for another Character, nor remove one' do
      as_player_of(vessa)
      post '/character-sheets/feat', { creature_id: ash, ft: ['bonus_feat', 'Fleet of Foot'] }, player_env
      expect(last_response.status).to eq(403)
      expect(feats(ash)).to eq([])
      post '/character-sheets/feat/remove', { creature_id: vessa, index: 0 }, player_env
      expect(last_response.status).not_to eq(302)
    end
  end
end
