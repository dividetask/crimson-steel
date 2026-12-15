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
      LevelTargets.reset!
      DeviceRegistry.reset!
    end
  end

  before do
    Creatures::Dataset.load!
    Conditions.store = Conditions::Store.new({}, data_path: File.join(@dir, 'c.json'))
    Encounter.state = Encounter::State.new({}, data_path: File.join(@dir, 'e.json'),
                                               creature_lookup: ->(id) { Creatures.lookup(id) })
    LevelTargets.instance = LevelTargets.new(File.join(@dir, 'level_targets.json'))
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

  let(:ash_answers) { ['bard', 'cha', 'dex', 'stealth', 'perform_dance', 'Lesser Illusion|Faint Illusion', 'none'] }
  # A player fills the open Feat Slots too.
  let(:ash_feats) { %w[bonus_feat] }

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
      level_up(garroth, %w[barbarian berserker athletics;nature;sense_motive;stealth])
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

  let(:ash_all) do
    ash_answers + ['bonus_feat', 'Armor Training', 'performance_feat', 'Familiar', 'Familiar']
  end

  # docs/project/level_up.md → The level the DM sets
  describe 'the level the DM sets' do
    let(:targets) { LevelTargets.instance }

    it 'owes a Player Character the levels it is below, its own level over the party\'s' do
      acc = Creatures.lookup(ash) # level 3
      expect(targets.owed(acc)).to eq(0)
      targets.set_party(5)
      expect(targets.owed(acc)).to eq(2)
      targets.set_player(ash, 4)
      expect(targets.owed(acc)).to eq(1)
      targets.set_player(ash, 2)
      expect(targets.owed(acc)).to eq(0) # never a level taken back
      targets.set_player(ash, '')
      expect(targets.owed(acc)).to eq(2)
      targets.set_party(21)
      expect(targets.party).to be_nil
    end

    it 'owes nothing to anyone but a Player Character' do
      targets.set_party(20)
      npc = Creatures::Dataset.all.values.find { |r| !r[:tags].include?('player_character') && !r[:tags].include?('enemy_template') }
      expect(targets.owed(Creatures.lookup(npc[:id]))).to eq(0)
    end

    it 'is kept when the server restarts' do
      targets.set_party(6)
      targets.set_player(ash, 8)
      again = LevelTargets.new(File.join(@dir, 'level_targets.json'))
      expect([again.party, again.player(ash)]).to eq([6, 8])
    end

    it 'is set by the DM in Player options on the Status page, and by no player' do
      as_dm
      get '/status'
      html = last_response.body.force_encoding('UTF-8')
      expect(html).to include('<h2 id="player-options">Player options</h2>', 'action="/player_levels"', '<option value="">Party level</option>')
      expect(html).not_to include('Dice colours</h2>')
      post '/player_levels', party: '4'
      post '/player_levels', who: ash.to_s, level: '6'
      expect([targets.party, targets.player(ash)]).to eq([4, 6])
      get '/status'
      expect(last_response.body).to include('Owes 3 levels')
      as_player_of(ash)
      post '/player_levels', { party: '9' }, player_env
      expect(last_response.status).to eq(403)
      expect(targets.party).to eq(4)
    end

    it 'has no grant buttons left' do
      as_dm
      expect(stub_html(ash)).not_to include('grant-level', 'Grant a level')
    end
  end

  describe 'a player below their level' do
    before { LevelTargets.instance.set_player(ash, 4) }

    it 'has the stub opened on their own sheet only, and every level owed asked in turn, then the Feat Slots' do
      LevelTargets.instance.set_player(thora, 9)
      as_player_of(ash)
      html = stub_html(ash)
      expect(html).to start_with('<details class="inv level-up" id="level-up" open>')
      expect(html).to include('Level 4', 'Which Class gains the level?')
      expect(sheet(thora)).not_to include('level-up')
      expect(stub_html(ash, *ash_answers)).to include('Which Feat Slot?')
    end

    it 'takes every level together, and nothing before then' do
      LevelTargets.instance.set_player(ash, 5)
      out = LevelUpSeries.walk(Creatures::Dataset.get(ash), 2, ash_all)
      expect(out[:summary]).to include('Level 4', 'Level 5')
      expect(out[:question][:title]).to eq('Which Class gains the level?')
      as_player_of(ash)
      post '/character-sheets/level-up', creature_id: ash, lu: ash_all
      expect(level(ash, 'bard')).to eq(3)
      expect(last_response.headers['Location']).to include('lu')
    end

    it 'takes the level, with its Feats, and is then not asked again' do
      as_player_of(ash)
      post '/character-sheets/level-up', creature_id: ash, lu: ash_all
      expect(level(ash, 'bard')).to eq(4)
      expect(Creatures::Dataset.get(ash)[:feats].map { |f| f[:name] }).to include('Armor Training', 'Familiar')
      expect(sheet(ash)).not_to include('id="level-up"')
      post '/character-sheets/level-up', creature_id: ash, lu: %w[bard]
      expect(last_response.status).to eq(403)
    end

    it 'is taken one request at a time' do
      order  = []
      inside = Queue.new
      leave  = Queue.new
      first = Thread.new do
        LevelTargets.instance.taking do
          inside << true
          leave.pop
          order << :first
        end
      end
      inside.pop
      second = Thread.new { LevelTargets.instance.taking { order << :second } }
      sleep 0.05
      leave << true
      [first, second].each(&:join)
      expect(order).to eq(%i[first second])
    end
  end

  # creatures_design.md → Level Up (author, 2026-12-14)
  describe 'skills picked anew' do
    it 'lets a Class Entry that takes an Archetype pick its Skills again, its own checked' do
      rec = Marshal.load(Marshal.dump(Creatures::Dataset.get(garroth)))
      rec[:classes]['barbarian'][:level] = 2
      out = LevelUpWizard.walk(rec, %w[barbarian berserker])
      q = out[:question]
      expect(q[:title]).to eq('Berserker: 4 Skills')
      expect(q[:options].select { |o| o[:selected] }.map { |o| o[:value] }).to eq(%w[athletics nature sense_motive stealth])
      out = LevelUpWizard.walk(rec, ['barbarian', 'berserker', 'athletics;nature;stealth;perception'])
      expect(out[:ready][:picks][:skills]).to eq('berserker' => %w[athletics nature stealth perception])
      Creatures::LevelUp.apply(rec, 'barbarian', **out[:ready][:picks])
      expect(rec[:classes]['berserker'][:skills]).to eq(%w[athletics nature stealth perception])
    end

    it 'lets a Bard gaining Versatile Performance swap a Skill its Perform covers' do
      rec = Marshal.load(Marshal.dump(Creatures::Dataset.get(ash)))
      rec[:classes]['bard'][:skills] += ['acrobatics']
      base = %w[bard cha dex stealth perform_dance]
      out = LevelUpWizard.walk(rec, base)
      expect(out[:question][:title]).to eq('Swap Acrobatics?')
      expect(out[:question][:options].first).to eq(value: 'keep', label: 'Keep Acrobatics')
      out = LevelUpWizard.walk(rec, base + ['larceny', 'Lesser Illusion|Faint Illusion', 'none'])
      expect(out[:summary]).to include('Versatile Performance: Dance', 'Acrobatics swapped for Larceny')
      Creatures::LevelUp.apply(rec, 'bard', **out[:ready][:picks])
      expect(rec[:classes]['bard'][:skills]).to include('larceny')
      expect(rec[:classes]['bard'][:skills]).not_to include('acrobatics')
      expect(rec[:classes]['bard'][:choices]['versatile_performance']).to eq(['dance'])
    end
  end

  # docs/project/android_app.md → Level up
  describe 'on the phone' do
    def ask(answers, commit: false)
      post '/api/level_up', JSON.generate(answers: answers, commit: commit), player_env.merge('CONTENT_TYPE' => 'application/json')
      JSON.parse(last_response.body)
    end

    before { header 'Host', '192.168.1.10:4567' }

    it 'is told on the sheet how many levels are owed' do
      as_player_of(ash)
      get '/api/sheet', {}, player_env
      expect(JSON.parse(last_response.body)['levels_to_take']).to eq(0)
      LevelTargets.instance.set_party(5)
      get '/api/sheet', {}, player_env
      expect(JSON.parse(last_response.body)['levels_to_take']).to eq(2)
    end

    it 'is asked the questions one at a time, with the sheet as the answers leave it' do
      LevelTargets.instance.set_party(4)
      as_player_of(ash)
      out = ask([])
      expect(out).to include('ok' => true, 'owed' => 1, 'answers' => [], 'summary' => ['Level 4'])
      expect(out['question']['options'].first).to eq('value' => 'bard', 'label' => 'Bard 3 → 4', 'held' => 3)
      expect(out['sheet']['title']).to include('Level 3')
      out = ask(%w[bard cha dex])
      expect(out['sheet']['title']).to include('Level 4')
      expect(level(ash, 'bard')).to eq(3)
    end

    it 'takes the levels when told to' do
      LevelTargets.instance.set_party(4)
      as_player_of(ash)
      expect(ask(%w[bard cha], commit: true)).to include('ok' => false, 'error' => 'The level still has a question to answer.')
      expect(ask(ash_all, commit: true)).to eq('ok' => true, 'done' => true)
      expect(level(ash, 'bard')).to eq(4)
      expect(ask(ash_all, commit: true)).to include('ok' => false, 'error' => 'no level to take')
    end

    it 'is refused with no level owed' do
      as_player_of(ash)
      expect(ask([])).to include('ok' => false, 'error' => 'no level to take')
      expect(last_response.status).to eq(403)
    end
  end
end
