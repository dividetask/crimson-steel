require 'spec_helper'
require 'rack/test'
require 'tmpdir'
require_relative '../app'

# docs/common/ui/creatures_spell_study_stub.md: the DM's Spell Study stub
# below the Character Sheet, and the route its forms post to.
RSpec.describe 'Spell Study stub', type: :request do
  include Rack::Test::Methods
  def app = Sinatra::Application

  LIRA  = 3  # example Wizard 3: 1 AP left
  VESSA = 11 # example Sorcerer 4: every Spell Point spent
  GARROTH = 8 # example Fighter

  around(:each) do |ex|
    Dir.mktmpdir('spell-study-stub') do |dir|
      @dir = dir
      Creatures::Dataset.reset!
      Creatures::Dataset.data_dir = dir
      ex.run
    ensure
      Creatures::Dataset.reset!
    end
  end

  before do
    Creatures::Dataset.load!
    Conditions.store = Conditions::Store.new({}, data_path: File.join(@dir, 'c.json'))
    Encounter.state = Encounter::State.new({}, data_path: File.join(@dir, 'e.json'),
                                               creature_lookup: ->(id) { Creatures.lookup(id) })
    header 'Host', 'localhost'
  end

  def as_dm     = allow_any_instance_of(Sinatra::Application).to(receive(:dm_host?).and_return(true))
  def as_player = allow_any_instance_of(Sinatra::Application).to(receive(:dm_host?).and_return(false))

  def sheet(id)
    get '/character-sheets', creature_id: id
    expect(last_response.status).to eq(200)
    last_response.body
  end

  def stub_html(id) = sheet(id)[%r{<section class="inv spell-study".*?</section>}m]

  def picks(id, class_key)
    Creatures.lookup(id).record[:classes][class_key][:choices]['spellcasting']
  end

  describe 'on the sheet' do
    it 'shows the DM a Prepared Caster\'s points left, what it may forget and what it may learn' do
      as_dm
      html = stub_html(LIRA)
      expect(html).to include('Wizard ·', '1 AP left')
      forget = html[%r{<select name="forget".*?</select>}m]
      expect(forget).to include('Forget nothing', '>Fire Bolt (2 AP)<', '<optgroup label="Tier 1">')
      expect(forget).not_to include('>Fire Dart (') # Fire Bolt needs it
      learn = html[%r{<select name="learn".*?</select>}m]
      expect(learn).to include('Learn nothing', '>Hideous Laughter (2 AP)<', '>Acid Dart (1 AP)<')
      expect(learn).not_to include('Fire Burst') # above the Wizard's Tier
    end

    it 'gives each option its cost, series and Tier for the form to work with' do
      as_dm
      expect(stub_html(LIRA)).to include(
        '<option value="Fire Bolt" data-cost="2" data-series="Fire" data-tier="1">'
      )
      expect(stub_html(LIRA)).to match(/<form[^>]*class="spell-study-form"[^>]*data-free="1"/)
    end

    it 'hides a Class that can change nothing: a Spontaneous Caster with every point spent' do
      as_dm
      expect(stub_html(VESSA)).to be_nil
    end

    it 'offers a Spontaneous Caster with points left each version outright or in place of a lower one' do
      as_dm
      Creatures::Dataset.get(VESSA)[:classes]['sorcerer'][:choices]['spellcasting'] = %w[fire_dart light]
      html = stub_html(VESSA)
      expect(html).to include('Sorcerer ·', '19 Spell Points left')
      expect(html).not_to include('name="forget"')
      expect(html).to include('<option value="Fire Burst" data-cost="4"', '>Fire Burst (4)<',
                              '<option value="Fire Burst|Fire Dart" data-cost="3"',
                              '>Fire Burst in place of Fire Dart (3)<')
    end

    it 'is not shown for a Creature whose Classes buy no spell versions' do
      as_dm
      expect(stub_html(GARROTH)).to be_nil
    end

    it 'is not shown to a player' do
      as_player
      expect(sheet(LIRA)).not_to include('spell-study')
    end
  end

  describe 'POST /character-sheets/study' do
    def study(id, class_key, **change)
      post '/character-sheets/study', { creature_id: id, class_key: class_key }.merge(change)
      last_response
    end

    it 'applies a day of study and returns to the stub' do
      as_dm
      res = study(LIRA, 'wizard', forget: 'Fire Bolt', learn: 'Hideous Laughter')
      expect(res.status).to eq(302)
      expect(res.headers['Location']).to end_with("/character-sheets?creature_id=#{LIRA}#spell-study")
      expect(picks(LIRA, 'wizard')).to include('hideous_laughter')
      expect(picks(LIRA, 'wizard')).not_to include('fire_bolt')
      expect(File.exist?(File.join(@dir, 'creatures_data_pcs.yaml'))).to be(true)
    end

    it 'buys a Spontaneous Caster\'s version in place of the one named after the bar' do
      as_dm
      Creatures::Dataset.get(VESSA)[:classes]['sorcerer'][:choices]['spellcasting'] = %w[fire_dart light]
      study(VESSA, 'sorcerer', learn: 'Fire Burst|Fire Dart')
      expect(picks(VESSA, 'sorcerer')).to eq(%w[light fire_burst])
    end

    it 'shows why a change was refused, once, and changes nothing' do
      as_dm
      before = picks(LIRA, 'wizard').dup
      study(LIRA, 'wizard', forget: 'Fire Dart')
      expect(picks(LIRA, 'wizard')).to eq(before)
      follow_redirect!
      expect(last_response.body).to include('Fire Dart cannot be forgotten: Fire Bolt needs it.')
      get last_request.url # the same host, so the same session cookie
      expect(last_response.body).to include('spell-study')
      expect(last_response.body).not_to include('cannot be forgotten')
    end

    it 'reports a Class that buys no spell versions rather than failing' do
      as_dm
      expect(study(LIRA, 'fighter', learn: 'Light').status).to eq(302)
      follow_redirect!
      expect(last_response.body).to include('Creature does not have class')
    end

    it 'refuses a player' do
      as_player
      before = picks(LIRA, 'wizard').dup
      expect(study(LIRA, 'wizard', forget: 'Fire Bolt').status).to eq(403)
      expect(picks(LIRA, 'wizard')).to eq(before)
    end

    it 'answers 404 for a Creature that is not a real one' do
      as_dm
      expect(study(10_999_999, 'wizard', learn: 'Light').status).to eq(404)
    end
  end
end
