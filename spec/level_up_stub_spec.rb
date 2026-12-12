require 'spec_helper'
require 'rack/test'
require 'tmpdir'
require 'json'
require_relative '../app'

# docs/common/ui/creatures_level_up_stub.md: the Level Up stub below the
# Character Sheet, and docs/project/level_up.md: who may use it.
RSpec.describe 'Level Up stub', type: :request do
  include Rack::Test::Methods
  def app = Sinatra::Application

  # Example Player Characters.
  let(:ash)     { 1 }  # Bard 3, Tier 1: 8 of 8 Spell Points spent
  let(:lira)    { 3 }  # Wizard 3, Tier 1
  let(:thora)   { 7 }  # Cleric 4, Tier 2 (set by hand)
  let(:garroth) { 8 }  # Barbarian 4, Tier 2
  let(:player_env) { { 'REMOTE_ADDR' => '192.168.1.50' } }

  around(:each) do |ex|
    Dir.mktmpdir('level-up-stub') do |dir|
      @dir = dir
      Creatures::Dataset.reset!
      Creatures::Dataset.data_dir = dir
      ex.run
    ensure
      Creatures::Dataset.reset!
      LevelGrants.reset!
      DeviceRegistry.reset!
    end
  end

  before do
    Creatures::Dataset.load!
    Conditions.store = Conditions::Store.new({}, data_path: File.join(@dir, 'c.json'))
    Encounter.state = Encounter::State.new({}, data_path: File.join(@dir, 'e.json'),
                                               creature_lookup: ->(id) { Creatures.lookup(id) })
    LevelGrants.instance = LevelGrants.new(File.join(@dir, 'level_grants.json'))
    DeviceRegistry.instance_variable_set(:@instance, DeviceRegistry.new(File.join(@dir, 'devices.json')))
    header 'Host', 'localhost'
  end

  def as_dm     = allow_any_instance_of(Sinatra::Application).to(receive(:dm_host?).and_return(true))
  def as_player = allow_any_instance_of(Sinatra::Application).to(receive(:dm_host?).and_return(false))

  # A player's device, holding the Character.
  def as_player_of(id)
    as_player
    get '/api/hello', {}, player_env
    DeviceRegistry.instance.assign_character(rack_mock_session.cookie_jar['crimson_device_id'], id)
  end

  def sheet(id, answers = [], **more)
    get '/character-sheets', { creature_id: id }.merge(answers.empty? ? {} : { lu: answers }).merge(more)
    expect(last_response.status).to eq(200)
    last_response.body.force_encoding('UTF-8')
  end

  def stub_html(id, *answers, **more) = sheet(id, answers, **more)[%r{<details class="inv level-up".*?</details>}m]

  def level(id, class_key) = Creatures.lookup(id).level_for_class(class_key)

  let(:ash_answers) { ['bard', 'cha', 'dex', 'stealth', 'Lesser Illusion|Faint Illusion', 'none'] }

  describe 'on the sheet' do
    it 'sits closed below the sheet and asks which Class gains the level' do
      as_dm
      html = stub_html(ash)
      expect(html).to start_with('<details class="inv level-up" id="level-up">')
      expect(html).to include('<h2 class="inv-title">Level up</h2>', '<h3 class="inv-section-title">Which Class gains the level?</h3>',
                              '<option value="bard">Bard 3 → 4</option>',
                              '<optgroup label="A new Class">', '<option value="fighter">Fighter 1</option>')
      expect(html).to include('<form method="get" action="/character-sheets#level-up" class="level-up-form">',
                              %(<input type="hidden" name="creature_id" value="#{ash}">))
      expect(html).not_to include('Back</a>')
    end

    it 'carries the answers so far, says what the level is so far, and goes back one answer' do
      as_dm
      html = stub_html(ash, 'bard', 'cha')
      expect(html).to start_with('<details class="inv level-up" id="level-up" open>')
      expect(html).to include('<input type="hidden" name="lu[]" value="bard"><input type="hidden" name="lu[]" value="cha">')
      expect(html).to include('<li>Bard 3 → 4</li><li>Tier 1 → 2</li><li>Gains Versatile Performance</li>')
      expect(html).to include('Attribute +2 (2 of 2)', '<option value="cha">Charisma +1</option>')
      expect(html).to include(%(<a href="/character-sheets?creature_id=#{ash}&amp;lu%5B%5D=bard#level-up">Back</a>))
    end

    it 'takes several picks as boxes to tick, by group, and a Set Skill\'s name as text' do
      as_dm
      html = stub_html(ash, 'bard', 'cha', 'cha')
      expect(html).to include('<input type="hidden" name="many" value="1">', '<div class="level-up-many" data-count="1">',
                              '<div class="level-up-group">Aligned</div>',
                              '<input type="checkbox" name="pick[]" value="stealth"> Stealth</label>',
                              '<span class="level-up-count"></span>')
      html = stub_html(ash, 'bard', 'cha', 'cha', many: 1, pick: ['perform_'])
      expect(html).to include('Which Perform?', '<input type="text" name="lu[]" required maxlength="40"')
      expect(html).to include('<input type="hidden" name="lu[]" value="perform_">')
    end

    it 'asks again, with the reason, when the picks are not the number asked for' do
      as_dm
      html = stub_html(ash, 'bard', 'cha', 'cha', many: 1, pick: %w[stealth arcana])
      expect(html).to include('<div class="store-flash store-flash-error">Choose 1.</div>', 'Bard: 1 new Skill')
      expect(stub_html(ash, 'bard', 'cha', 'cha', many: 1)).to include('Choose 1.')
    end

    it 'offers the level to take once nothing is left to ask' do
      as_dm
      html = stub_html(ash, *ash_answers)
      expect(html).to include('<form method="post" action="/character-sheets/level-up" class="level-up-form">',
                              '<li>Buys Lesser Illusion in place of Faint Illusion</li>',
                              'data-confirm="Take this level for Ash Windmere? A level cannot be taken back here.">Level up</button>')
      expect(html.scan('name="lu[]"').length).to eq(ash_answers.length)
      expect(html).not_to include('<form method="get"')
    end

    it 'is not shown to a player without a level to take, nor for a template' do
      as_player
      expect(sheet(ash)).not_to include('level-up')
      as_dm
      template = Creatures::Dataset.all.values.find { |r| r[:tags].include?('enemy_template') && !r[:classes].empty? }
      expect(sheet(template[:id])).not_to include('level-up')
    end
  end

  describe 'POST /character-sheets/level-up' do
    def level_up(id, answers)
      post '/character-sheets/level-up', creature_id: id, lu: answers
      last_response
    end

    it 'takes the level, saves it, and returns to the stub' do
      as_dm
      res = level_up(ash, ash_answers)
      expect(res.status).to eq(302)
      expect(res.headers['Location']).to end_with("/character-sheets?creature_id=#{ash}#level-up")
      a = Creatures.lookup(ash)
      expect([a.level_for_class('bard'), a.tier, a.tier_attribute_advancement]).to eq([4, 2, %i[cha dex]])
      expect(a.record[:classes]['bard'][:choices]['spellcasting']).to include('lesser_illusion')
      expect(File.exist?(File.join(@dir, 'creatures_data_pcs.yaml'))).to be(true)
      follow_redirect!
      expect(last_response.body.force_encoding('UTF-8')).to include('<option value="bard">Bard 4 → 5</option>')
    end

    it 'shows why a level was refused, keeps the answers, and changes nothing' do
      as_dm
      res = level_up(ash, %w[bard cha])
      expect(res.headers['Location']).to end_with("/character-sheets?creature_id=#{ash}&lu%5B%5D=bard&lu%5B%5D=cha#level-up")
      expect(level(ash, 'bard')).to eq(3)
      expect(Dir.children(@dir) - %w[c.json e.json devices.json]).to eq([])
      follow_redirect!
      body = last_response.body.force_encoding('UTF-8')
      expect(body).to include('<details class="inv level-up" id="level-up" open>', 'The level still has a question to answer.',
                              'Attribute +2 (2 of 2)')
      get last_request.url # the same host, so the same session cookie
      expect(last_response.body).not_to include('still has a question')
    end

    it 'takes an Archetype with the level' do
      as_dm
      level_up(garroth, %w[barbarian berserker])
      expect(Creatures.lookup(garroth).class_summary).to eq([['berserker', 5]])
      expect(sheet(garroth)).to include('<option value="berserker">Berserker 5 → 6</option>')
    end

    it 'gives a Prepared Caster its new points to study with' do
      as_dm
      before = sheet(lira)[/Wizard · (\d+) AP left/, 1].to_i
      answers = %w[wizard int int]
      2.times do # Intelligence 21 at Tier 1 is 26 at Tier 2 with both bonuses: one more Skill
        out = LevelUpWizard.walk(Creatures::Dataset.get(lira), answers)
        break unless out[:question]

        answers << out[:question][:options].reject { |o| o[:set] }.first(out[:question][:count]).map { |o| o[:value] }.join(';')
      end
      level_up(lira, answers)
      expect(level(lira, 'wizard')).to eq(4)
      expect(sheet(lira)[/Wizard · (\d+) AP left/, 1].to_i).to be > before
    end

    it 'refuses a player with no level to take, and a Creature that is not a real one' do
      as_player
      expect(level_up(thora, %w[cleric]).status).to eq(403)
      expect(level(thora, 'cleric')).to eq(4)
      as_dm
      template = Creatures::Dataset.all.values.find { |r| r[:tags].include?('enemy_template') && !r[:classes].empty? }
      expect(level_up(template[:id], [template[:classes].keys.first]).status).to eq(404)
    end
  end

  # docs/project/level_up.md
  describe 'a level granted to a player' do
    def grant(id, **more)
      post '/character-sheets/grant-level', { creature_id: id }.merge(more)
      last_response
    end

    it 'is granted and taken back by the DM, on a Player Character\'s sheet' do
      as_dm
      expect(stub_html(ash)).to include('<form method="post" action="/character-sheets/grant-level"', 'Grant a level',
                                        'Grant every Player Character a level')
      expect(stub_html(ash)).not_to include('Take one back', 'for its player to take')
      expect(grant(ash, amount: 1).headers['Location']).to end_with("/character-sheets?creature_id=#{ash}#level-up")
      grant(ash, amount: 1)
      expect(LevelGrants.instance.available(ash)).to eq(2)
      # Open once, so the DM sees what the button did.
      expect(stub_html(ash)).to start_with('<details class="inv level-up" id="level-up" open>')
        .and include('2 levels for its player to take', 'Take one back')
      expect(stub_html(ash)).to start_with('<details class="inv level-up" id="level-up">')
      grant(ash, amount: -1)
      expect(stub_html(ash)).to include('1 level for its player to take')
      grant(ash, amount: -1)
      grant(ash, amount: -1)
      expect(LevelGrants.instance.available(ash)).to eq(0)
    end

    it 'is granted to every Player Character at once, and to no one else' do
      as_dm
      grant(ash, everyone: 1)
      pcs = Creatures.player_controlled.map { |c| c[:id] }
      expect(pcs.map { |id| LevelGrants.instance.available(id) }.uniq).to eq([1])
      npc = Creatures::Dataset.all.values.find { |r| !r[:tags].include?('player_character') && !r[:tags].include?('enemy_template') }
      grant(npc[:id], amount: 1)
      expect(LevelGrants.instance.available(npc[:id])).to eq(0)
      expect(stub_html(npc[:id]).to_s).not_to include('Grant a level')
    end

    it 'is kept when the server restarts' do
      LevelGrants.instance.grant(ash)
      expect(LevelGrants.new(File.join(@dir, 'level_grants.json')).available(ash)).to eq(1)
      expect(JSON.parse(File.read(File.join(@dir, 'level_grants.json')))).to eq(ash.to_s => 1)
    end

    it 'is not the players\' to grant' do
      as_player_of(ash)
      expect(grant(ash, amount: 1).status).to eq(403)
      expect(LevelGrants.instance.available(ash)).to eq(0)
    end

    it 'opens the stub to the Character\'s own player, on its own sheet only' do
      LevelGrants.instance.grant(ash)
      LevelGrants.instance.grant(thora)
      as_player_of(ash)
      html = stub_html(ash)
      expect(html).to start_with('<details class="inv level-up" id="level-up" open>')
      expect(html).to include('Which Class gains the level?')
      expect(html).not_to include('grant-level', 'for its player to take')
      expect(sheet(thora)).not_to include('level-up')
    end

    it 'is taken by the player, and used up' do
      LevelGrants.instance.grant(ash)
      as_player_of(ash)
      post '/character-sheets/level-up', creature_id: ash, lu: ash_answers
      expect(last_response.status).to eq(302)
      expect(level(ash, 'bard')).to eq(4)
      expect(LevelGrants.instance.available(ash)).to eq(0)
      expect(sheet(ash)).not_to include('id="level-up"') # the Feats stub borrows its styles
      post '/character-sheets/level-up', creature_id: ash, lu: %w[bard]
      expect(last_response.status).to eq(403)
    end

    it 'is not used up by a level the rules refuse, nor taken for another Character' do
      LevelGrants.instance.grant(ash)
      LevelGrants.instance.grant(thora)
      as_player_of(ash)
      post '/character-sheets/level-up', creature_id: ash, lu: %w[bard cha]
      expect(LevelGrants.instance.available(ash)).to eq(1)
      post '/character-sheets/level-up', creature_id: thora, lu: %w[cleric]
      expect(last_response.status).to eq(403)
      expect(level(thora, 'cleric')).to eq(4)
    end

    it 'is used up when the DM takes the level in the player\'s place' do
      LevelGrants.instance.grant(ash)
      as_dm
      post '/character-sheets/level-up', creature_id: ash, lu: ash_answers
      expect(level(ash, 'bard')).to eq(4)
      expect(LevelGrants.instance.available(ash)).to eq(0)
    end

    it 'is taken one request at a time' do
      grants = LevelGrants.instance
      order  = []
      inside = Queue.new
      leave  = Queue.new
      first = Thread.new do
        grants.taking do
          inside << true
          leave.pop
          order << :first
        end
      end
      inside.pop
      second = Thread.new { grants.taking { order << :second } }
      sleep 0.05 # time for the second to run, were nothing holding it back
      leave << true
      [first, second].each(&:join)
      expect(order).to eq(%i[first second])
    end
  end

  # docs/project/android_app.md → Level up
  describe 'on the phone' do
    def ask(answers, commit: false)
      post '/api/level_up', JSON.generate(answers: answers, commit: commit), player_env.merge('CONTENT_TYPE' => 'application/json')
      JSON.parse(last_response.body)
    end

    before { header 'Host', '192.168.1.10:4567' }

    it 'is told on the sheet how many levels wait' do
      as_player_of(ash)
      get '/api/sheet', {}, player_env
      expect(JSON.parse(last_response.body)['levels_to_take']).to eq(0)
      LevelGrants.instance.grant(ash, 2)
      get '/api/sheet', {}, player_env
      expect(JSON.parse(last_response.body)['levels_to_take']).to eq(2)
    end

    it 'is asked the same questions, one at a time' do
      LevelGrants.instance.grant(ash)
      as_player_of(ash)
      out = ask([])
      expect(out).to include('ok' => true, 'answers' => [], 'summary' => [])
      expect(out['question']).to include('title' => 'Which Class gains the level?', 'kind' => 'one')
      expect(out['question']['options'].first).to eq('value' => 'bard', 'label' => 'Bard 3 → 4')
      out = ask(%w[bard cha luck])
      expect(out).to include('answers' => %w[bard cha], 'error' => 'Choose one of these.')
      expect(out['summary']).to include('Tier 1 → 2')
      out = ask(ash_answers)
      expect(out['question']).to be_nil
      expect(out['summary']).to include('Buys Lesser Illusion in place of Faint Illusion')
      expect(level(ash, 'bard')).to eq(3)
    end

    it 'takes the level when told to, and uses the granted one up' do
      LevelGrants.instance.grant(ash)
      as_player_of(ash)
      expect(ask(%w[bard cha], commit: true)).to include('ok' => false, 'error' => 'The level still has a question to answer.')
      expect(last_response.status).to eq(422)
      expect(ask(ash_answers, commit: true)).to eq('ok' => true, 'done' => true)
      expect(level(ash, 'bard')).to eq(4)
      expect(LevelGrants.instance.available(ash)).to eq(0)
      # The same request arriving again takes nothing more.
      expect(ask(ash_answers, commit: true)).to include('ok' => false, 'error' => 'no level to take')
      expect(level(ash, 'bard')).to eq(4)
    end

    it 'is refused with no level to take' do
      as_player_of(ash)
      expect(ask([])).to include('ok' => false, 'error' => 'no level to take')
      expect(last_response.status).to eq(403)
    end
  end
end
