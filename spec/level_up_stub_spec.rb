require 'spec_helper'
require 'rack/test'
require 'tmpdir'
require_relative '../app'

# docs/common/ui/creatures_level_up_stub.md: the DM's Level Up stub below the
# Character Sheet, and the route its forms post to.
RSpec.describe 'Level Up stub', type: :request do
  include Rack::Test::Methods
  def app = Sinatra::Application

  # Example Player Characters.
  let(:ash)   { 1 }  # Bard 3, Tier 1: 8 of 8 Spell Points spent
  let(:lira)  { 3 }  # Wizard 3, Tier 1
  let(:thora) { 7 }  # Cleric 4, Tier 2 (set by hand)

  around(:each) do |ex|
    Dir.mktmpdir('level-up-stub') do |dir|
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
    last_response.body.force_encoding('UTF-8')
  end

  def stub_html(id) = sheet(id)[%r{<details class="inv level-up".*?</details>}m]

  def level(id, class_key) = Creatures.lookup(id).level_for_class(class_key)

  describe 'on the sheet' do
    it 'sits closed below the sheet, one block per Class, with the level it would reach' do
      as_dm
      html = stub_html(ash)
      expect(html).to start_with('<details class="inv level-up" id="level-up">')
      expect(html).to include('<h2 class="inv-title">Level up</h2>', 'Bard 3 → 4')
      expect(html.scan('<form').length).to eq(1)
      expect(html).to include('Raise Ash Windmere to Bard 4? A level cannot be taken back here.')
    end

    it 'says what the level brings: the Tier it reaches and the abilities it grants' do
      as_dm
      expect(stub_html(ash)).to include('<p class="level-up-brings">Tier 1 → 2 · Gains Versatile Performance</p>')
      expect(stub_html(thora)).to include('<p class="level-up-brings">Gains Destroy Undead</p>')
    end

    it 'names a Spell the level brings as the sheet does' do
      as_dm
      # Thora follows her level once the Tier set by hand is gone: Cleric 3 is Tier 1, Cleric 4 Tier 2.
      rec = Creatures::Dataset.get(thora)
      rec[:tier] = nil
      rec[:classes]['cleric'][:level] = 3
      expect(stub_html(thora)).to match(/Tier 1 → 2 · Gains [^<]*Standard Spiritual Shield/)
    end

    it 'says when a Tier set by hand holds the Creature below its level' do
      as_dm
      expect(stub_html(thora)).not_to include('set by hand') # Cleric 5 is Tier 2 either way
      Creatures::Dataset.get(thora)[:classes]['cleric'][:level] = 7
      expect(stub_html(thora)).to include('<p class="level-up-brings">Tier 2 set by hand, 3 by level</p>')
    end

    it 'asks for the attributes the new Tier raises' do
      as_dm
      html = stub_html(ash)
      amount = Creatures::Config.per_tier_inherent_chosen_bonus_amount
      expect(html.scan('<select name="tier_picks[]" required').length).to eq(2)
      expect(html).to include(%(<option value="">Attribute +#{amount}</option>), '<option value="cha">Charisma</option>')
      expect(stub_html(thora)).not_to include('tier_picks')
    end

    it 'offers a Spontaneous Caster its purchases with the points of the new level' do
      as_dm
      html = stub_html(ash)
      expect(html).to include('data-free="4"', '<span class="level-up-left">4</span> Spell Points left', 'Buy nothing',
                              '<optgroup label="Tier 1">')
      expect(html).to include('<option value="Bright Light" data-name="Bright Light" data-cost="2">Bright Light (2)</option>')
      expect(html).to include('<option value="Lesser Illusion|Faint Illusion" data-name="Lesser Illusion" data-cost="1" ' \
                              'data-replaces="Faint Illusion">Lesser Illusion, in place of Faint Illusion (1)</option>')
    end

    it 'offers no purchases to a Prepared Caster or a Class with none to make' do
      as_dm
      expect(stub_html(lira)).to include('Wizard 3 → 4', 'tier_picks')
      expect(stub_html(lira)).not_to include('level-up-buys')
      expect(stub_html(thora)).not_to include('level-up-buys')
    end

    it 'is not shown to a player, nor for a template' do
      as_player
      expect(sheet(ash)).not_to include('level-up')
      as_dm
      template = Creatures::Dataset.all.values.find { |r| r[:tags].include?('enemy_template') && !r[:classes].empty? }
      expect(sheet(template[:id])).not_to include('level-up')
    end
  end

  describe 'POST /character-sheets/level-up' do
    def level_up(id, class_key, **picks)
      post '/character-sheets/level-up', { creature_id: id, class_key: class_key }.merge(picks)
      last_response
    end

    it 'raises the level with its picks, saves it, and returns to the stub' do
      as_dm
      res = level_up(ash, 'bard', tier_picks: %w[cha dex], buy: ['Lesser Illusion|Faint Illusion', 'Bright Light', ''])
      expect(res.status).to eq(302)
      expect(res.headers['Location']).to end_with("/character-sheets?creature_id=#{ash}#level-up")
      a = Creatures.lookup(ash)
      expect([a.level_for_class('bard'), a.tier, a.tier_attribute_advancement]).to eq([4, 2, %i[cha dex]])
      picks = a.record[:classes]['bard'][:choices]['spellcasting']
      expect(picks).to include('lesser_illusion', 'bright_light')
      expect(picks).not_to include('faint_illusion')
      expect(File.exist?(File.join(@dir, 'creatures_data_pcs.yaml'))).to be(true)
      # 11 of the 12 points are spent; the next level would bring 16.
      follow_redirect!
      expect(last_response.body.force_encoding('UTF-8')).to include('Bard 4 → 5', '<span class="level-up-left">5</span>')
    end

    it 'shows why a level-up was refused, once and open, and changes nothing' do
      as_dm
      level_up(ash, 'bard', tier_picks: %w[cha dex], buy: ['Bright Light', 'Hideous Laughter', 'Grease'])
      expect(level(ash, 'bard')).to eq(3)
      expect(Dir.children(@dir)).to eq([])
      follow_redirect!
      body = last_response.body.force_encoding('UTF-8')
      expect(body).to include('<details class="inv level-up" id="level-up" open>', 'Grease costs 2 more than there is left.')
      get last_request.url # the same host, so the same session cookie
      expect(last_response.body).to include('<details class="inv level-up" id="level-up">')
      expect(last_response.body).not_to include('more than there is left')
    end

    it 'needs the attributes the Tier raises' do
      as_dm
      level_up(ash, 'bard')
      expect(level(ash, 'bard')).to eq(3)
      follow_redirect!
      expect(last_response.body).to include('Choose 2 attributes to raise.')
    end

    it 'gives a Prepared Caster its new points to study with' do
      as_dm
      before = sheet(lira)[/Wizard · (\d+) AP left/, 1].to_i
      level_up(lira, 'wizard', tier_picks: %w[int int])
      expect(level(lira, 'wizard')).to eq(4)
      expect(sheet(lira)[/Wizard · (\d+) AP left/, 1].to_i).to be > before
    end

    it 'refuses a player, and a Creature that is not a real one' do
      as_player
      expect(level_up(thora, 'cleric').status).to eq(403)
      expect(level(thora, 'cleric')).to eq(4)
      as_dm
      template = Creatures::Dataset.all.values.find { |r| r[:tags].include?('enemy_template') && !r[:classes].empty? }
      expect(level_up(template[:id], template[:classes].keys.first).status).to eq(404)
    end
  end
end
