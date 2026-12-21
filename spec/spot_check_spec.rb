require 'spec_helper'
require 'rack/test'
require 'tmpdir'
require 'json'
require_relative '../app'

# docs/project/spot_check.md
RSpec.describe 'Spot Check', type: :request do
  include Rack::Test::Methods
  def app = Sinatra::Application

  let(:ash) { 1 }     # Bard 3
  let(:thora) { 7 }   # Cleric 4
  let(:garroth) { 8 } # Barbarian 4
  let(:phone_id) { '0123456789abcdef' }
  let(:phone) { { 'REMOTE_ADDR' => '192.168.1.50', 'HTTP_COOKIE' => "crimson_device_id=#{phone_id}" } }

  around(:each) do |ex|
    Dir.mktmpdir('spot_check') do |dir|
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
    DeviceRegistry.instance_variable_set(:@instance, DeviceRegistry.new(File.join(@dir, 'devices.json')))
    DeviceRegistry.instance.create(phone_id)
    header 'Host', '192.168.1.10:4567'
  end

  def start
    allow_any_instance_of(Sinatra::Application).to receive(:dm_host?).and_return(true)
    post '/player_spot_check'
    allow_any_instance_of(Sinatra::Application).to receive(:dm_host?).and_call_original
  end

  def post_json(path, body)
    post path, JSON.generate(body), phone.merge('CONTENT_TYPE' => 'application/json')
    JSON.parse(last_response.body)
  end

  # Thora trained exactly as many Skills as the rules give her Cleric.
  def thora_at_budget!
    rec = Creatures::Dataset.get(thora)
    budget = Creatures::LevelUp.skill_budget(Creatures::Accessor.new(rec), 'cleric')
    rec[:classes]['cleric'][:skills] = rec[:classes]['cleric'][:skills].first(budget)
    budget
  end

  def sheet = (get('/api/sheet', {}, phone) && JSON.parse(last_response.body))

  # Every question answered with the pick held now, else the first on offer.
  def kept(aspect)
    answers = []
    questions = []
    20.times do
      j = post_json('/api/spot_check', 'aspect' => aspect, 'answers' => answers)
      raise j['error'].to_s if j['error']
      break unless j['question']

      questions << j['question']
      q = j['question']
      answers = j['answers'] + [q['suggested'] || (q['kind'] == 'text' ? 'hiding' : q['options'].first['value'])]
    end
    [answers, questions]
  end

  it 'is asked for every Player Character by the DM, Spells only where a Class picks them' do
    allow_any_instance_of(Sinatra::Application).to receive(:dm_host?).and_return(true)
    get '/status'
    expect(last_response.body).to include('action="/player_spot_check"',
                                          'data-confirm="Ask each player to confirm their Skills, Feats and Spells?"')
    post '/player_spot_check'
    expect(SpotChecks.pending(ash)).to eq(%w[skills feats spells])
    expect(SpotChecks.pending(thora)).to eq(%w[skills feats spells])
    expect(SpotChecks.pending(garroth)).to eq(%w[skills feats])
    saved = YAML.safe_load_file(File.join(@dir, 'creatures_data_pcs.yaml'))['characters']
    expect(saved.find { |c| c['id'] == garroth }.dig('metadata', 'spot_check')).to eq(%w[skills feats])
  end

  it 'refuses a player' do
    post '/player_spot_check', {}, phone
    expect(last_response.status).to eq(403)
  end

  it 'sets every flag again when pressed again' do
    start
    SpotChecks.finish(garroth, 'skills')
    expect(SpotChecks.pending(garroth)).to eq(%w[feats])
    start
    expect(SpotChecks.pending(garroth)).to eq(%w[skills feats])
  end

  context 'on the character\'s own phone' do
    before do
      DeviceRegistry.instance.assign_character(phone_id, thora)
      start
    end

    it 'shows the aspects still to confirm' do
      expect(sheet['spot_checks']).to eq(%w[skills feats spells archetype])
    end

    it 'serves the creation catalog the screens draw their text from, until the last is confirmed' do
      get '/api/creation', {}, phone
      expect(last_response.status).to eq(200)
      expect(JSON.parse(last_response.body)['skills']).to include('healing')
      %w[skills feats spells].each { |a| SpotChecks.finish(thora, a) }
      get '/api/creation', {}, phone
      expect(last_response.status).to eq(200)
      post_json('/api/spot_check', 'aspect' => 'archetype', 'answers' => kept('archetype').first, 'commit' => true)
      get '/api/creation', {}, phone
      expect(last_response.status).to eq(409)
    end

    it 'asks the Skills again, the held ones suggested, and clears the flag once confirmed' do
      thora_at_budget!
      before = Creatures::Dataset.get(thora)[:classes].transform_values { |e| e[:skills] }
      answers, questions = kept('skills')
      expect(questions.map { |q| q['stage'] }.uniq).to eq(['Confirm Skills'])
      expect(questions.first).to include('skills' => true)
      post_json('/api/spot_check', 'aspect' => 'skills', 'answers' => answers, 'commit' => true)
      expect(last_response.status).to eq(200)
      expect(Creatures::Dataset.get(thora)[:classes].transform_values { |e| e[:skills] }).to eq(before)
      expect(sheet['spot_checks']).to eq(%w[feats spells archetype])
    end

    it 'names the Skills screen\'s Class, and its Archetype only once it has one' do
      q = post_json('/api/spot_check', 'aspect' => 'skills', 'answers' => [])['question']
      expect(q['class_key']).to eq('cleric')
      expect(q).not_to have_key('archetype')
      walk = LevelUpWizard::Walk.allocate
      expect(walk.send(:skill_class, 'arcane_trickster')).to eq(class_key: 'rogue', archetype: 'arcane_trickster')
    end

    it 'suggests the lower versions of a held Arcane Study spell, even past the points' do
      opts = [{ value: 'Calm Draw', label: 'Calm Draw', tier: 0, series: 'Calm' },
              { value: 'Illusion of Calm', label: 'Illusion of Calm', tier: 1, series: 'Calm' },
              { value: 'Dazzle', label: 'Dazzle', tier: 0, series: 'Dazzle' }]
      walk = LevelUpWizard::Walk.allocate
      expect(walk.send(:with_lower_versions, 'Illusion of Calm', opts, true)).to eq('Calm Draw;Illusion of Calm')
      expect(walk.send(:with_lower_versions, 'Illusion of Calm', opts, false)).to eq('Illusion of Calm')
    end

    it 'asks for as many Skills as the rules give, not as many as are held' do
      budget = thora_at_budget!
      rec = Creatures::Dataset.get(thora)
      extra = (%w[stealth survival athletics] - rec[:classes]['cleric'][:skills]).first
      rec[:classes]['cleric'][:skills] += [extra]
      q = post_json('/api/spot_check', 'aspect' => 'skills', 'answers' => [])['question']
      expect(q['title']).to include("#{budget} Skill")
      expect(q['suggested'].split(';').length).to eq(budget)
      post_json('/api/spot_check', 'aspect' => 'skills', 'answers' => [q['suggested']], 'commit' => true)
      expect(Creatures::Dataset.get(thora)[:classes]['cleric'][:skills].length).to eq(budget)
    end

    it 'keeps the free Optional Skill on top of the budget, and no more' do
      budget = thora_at_budget!
      rec = Creatures::Dataset.get(thora)
      rec[:classes]['cleric'][:skills] += ['game_board']
      q = post_json('/api/spot_check', 'aspect' => 'skills', 'answers' => [])['question']
      expect(q['title']).to include("#{budget + 1} Skills")
      held = q['suggested'].split(';')
      expect(held).to include('game_board')
      other = q['options'].map { |o| o['value'] }.find { |v| !held.include?(v) && !v.end_with?('_') && !v.start_with?('craft_', 'game_', 'profession_') }
      j = post_json('/api/spot_check', 'aspect' => 'skills', 'answers' => [(held - ['game_board'] + [other]).join(';')])
      expect(j['error']).to include('plus one Craft, Game or Profession')
    end

    it 'marks the last question, and lists the changes once nothing is left to ask' do
      thora_at_budget!
      q = post_json('/api/spot_check', 'aspect' => 'skills', 'answers' => [])['question']
      expect(q['last']).to be(true)
      held = q['suggested'].split(';')
      unheld = q['options'].map { |o| o['value'] }.find { |v| !held.include?(v) && !v.end_with?('_') }
      j = post_json('/api/spot_check', 'aspect' => 'skills', 'answers' => [held.join(';')])
      expect(j['question']).to be_nil
      expect(j['changes']).to eq([])
      swapped = held.drop(1) + [unheld]
      j = post_json('/api/spot_check', 'aspect' => 'skills', 'answers' => [swapped.join(';')])
      label = ->(k) { Creatures::LevelUp.label(k) }
      expect(j['changes']).to eq(["Cleric — Added: #{label[unheld]}; Removed: #{label[held.first]}"])
    end

    it 'does not mark a question last while more follow' do
      first = post_json('/api/spot_check', 'aspect' => 'spells', 'answers' => [])['question']
      expect(first).to include('kind' => 'deity', 'last' => false)
    end

    it 'asks each Feat Slot in turn, one Feat at a time' do
      expect(Creatures::Dataset.get(thora)[:feats]).to eq([])
      answers, questions = kept('feats')
      expect(questions.first['title']).to eq('Dwarven Feat · 5 Feats left')
      post_json('/api/spot_check', 'aspect' => 'feats', 'answers' => answers, 'commit' => true)
      expect(last_response.status).to eq(200)
      held = Creatures::Dataset.get(thora)[:feats].map { |f| f[:name] }
      expect(held.length).to be >= 4
      expect(SpotChecks.pending(thora)).to eq(%w[skills spells])

      start
      again, questions = kept('feats')
      expect(questions.map { |q| q['suggested'] }).to include(*held)
      expect(again).to eq(answers)
    end

    it 'asks a Cleric for the deity and domains on one question, then the spell series' do
      answers, questions = kept('spells')
      deity = questions.first
      expect(deity).to include('kind' => 'deity', 'stage' => 'Confirm Spells')
      expect(deity['deity_sel']).to include('deities', 'domains', 'max_domains')
      expect(questions.last).to include('kind' => 'many', 'spells' => true)
      post_json('/api/spot_check', 'aspect' => 'spells', 'answers' => answers, 'commit' => true)
      expect(last_response.status).to eq(200)
      choices = Creatures::Dataset.get(thora)[:classes].values.first[:choices]
      expect(answers.first.split(';')).to eq([choices['deity'], *choices['domains']])
      expect(SpotChecks.pending(thora)).to eq(%w[skills feats])
    end

    it 'refuses a deity with the wrong number of domains' do
      d = kept('spells').first.first.split(';').first
      j = post_json('/api/spot_check', 'aspect' => 'spells', 'answers' => [d])
      expect(j['answers']).to eq([])
      expect(j['error']).to include('domains')
    end

    it 'refuses an aspect that is not asked for' do
      SpotChecks.finish(thora, 'skills')
      post_json('/api/spot_check', 'aspect' => 'skills', 'answers' => [])
      expect(last_response.status).to eq(403)
    end
  end

  describe 'Choose Archetype' do
    before { DeviceRegistry.instance.assign_character(phone_id, thora) }

    it 'is open, with no flag, to a Player Character whose Class is past the Archetype Level without one' do
      expect(SpotChecks.pending(thora)).to eq([])
      expect(SpotChecks.open(thora)).to eq(%w[archetype])
      expect(SpotChecks.open(ash)).to eq(%w[archetype])
      expect(SpotChecks.open(garroth)).to eq(%w[archetype])
      expect(sheet['spot_checks']).to eq(%w[archetype])
    end

    it 'asks the Archetype the way a level up does, then buys a Mystic Theurge its arcane spells' do
      first = post_json('/api/spot_check', 'aspect' => 'archetype', 'answers' => [])['question']
      expect(first).to include('title' => 'Cleric Archetype', 'stage' => 'Choose Archetype', 'last' => false)
      expect(first['options'].map { |o| o['value'] }).to eq(%w[mystic_theurge paladin prophet inquisitor gravewarden])
      buy = post_json('/api/spot_check', 'aspect' => 'archetype', 'answers' => ['mystic_theurge'])['question']
      expect(buy).to include('kind' => 'buy', 'spells' => true, 'last' => true)
      expect(buy['title']).to include('Arcane Study Points')
    end

    it 'renames the Class, keeps its level, Skills and spells, and closes once taken' do
      held = Creatures::Dataset.get(thora)[:classes]['cleric']
      j = post_json('/api/spot_check', 'aspect' => 'archetype', 'answers' => ['paladin'])
      expect(j['question']).to be_nil
      expect(j['changes']).to eq(['Cleric → Paladin'])
      post_json('/api/spot_check', 'aspect' => 'archetype', 'answers' => ['paladin'], 'commit' => true)
      expect(last_response.status).to eq(200)
      classes = Creatures::Dataset.get(thora)[:classes]
      expect(classes.keys).to eq(%w[paladin])
      expect(classes['paladin']).to include(level: held[:level], skills: held[:skills], choices: held[:choices])
      expect(sheet['spot_checks']).to eq([])
    end

    it 'gives a Mystic Theurge a second, arcane spell list cast with Arcana, counting every Cleric level' do
      answers = kept('archetype').first
      expect(answers.first).to eq('mystic_theurge')
      post_json('/api/spot_check', 'aspect' => 'archetype', 'answers' => answers, 'commit' => true)
      expect(last_response.status).to eq(200)
      rec = Creatures::Dataset.get(thora)
      bought = rec[:classes]['mystic_theurge'][:choices]['arcane_spellcasting']
      expect(bought).not_to be_empty
      acc = Creatures::Accessor.new(rec)
      expect(acc.granted_abilities.select { |g| g[:source] == 'class:mystic_theurge@arcane' }.length).to eq(bought.length)
      expect(Creatures::Advancement.casting_skill('mystic_theurge@arcane')).to eq('arcana')
      arcane = acc.spell_points.find { |p| p[:class_key] == 'mystic_theurge@arcane' }
      expect(arcane).to include(mode: 'prepared', missing: [], not_allowed: [])
      expect(arcane[:budget]).to eq(14)
    end

    it 'is not offered to a Class with no Archetype' do
      rec = { classes: { 'wizard' => { level: 5 } } }
      expect(SpotChecks.archetypes_owed(rec)).to eq([])
    end
  end

  it 'asks a Bard to buy the whole list with its points' do
    DeviceRegistry.instance.assign_character(phone_id, ash)
    start
    q = post_json('/api/spot_check', 'aspect' => 'spells', 'answers' => [])['question']
    expect(q).to include('kind' => 'buy', 'spells' => true)
    expect(q['points']).to be_positive
  end
end
