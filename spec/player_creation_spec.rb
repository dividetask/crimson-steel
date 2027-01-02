require 'spec_helper'
require 'rack/test'
require 'tmpdir'
require 'json'
require_relative '../app'

# The app's New Character flow (docs/project/player_creation.md).
RSpec.describe 'Player Character creation from the app', type: :request do
  include Rack::Test::Methods
  def app = Sinatra::Application

  let(:tmp) { Dir.mktmpdir('creation-spec') }
  let(:phone_id) { '0123456789abcdef' }
  let(:phone) { { 'REMOTE_ADDR' => '192.168.1.50', 'HTTP_COOKIE' => "crimson_device_id=#{phone_id}" } }
  let(:choices) do
    {
      'player' => 'Sam', 'name' => 'Brenna', 'race' => 'human', 'class' => 'fighter',
      'attributes' => { 'str' => 14, 'dex' => 9, 'con' => 13, 'int' => 9, 'wis' => 9, 'cha' => 9 },
      'skills' => %w[athletics perception intimidate survival],
      'equipment' => { 'armor' => 'Chain mail', 'melee' => 'Long sword', 'ranged' => 'Longbow' },
      'feats' => [{ 'feat' => 'Armor Proficiency', 'grant' => 'bonus_feat' }]
    }
  end

  before do
    header 'Host', '192.168.1.10:4567'
    DeviceRegistry.instance_variable_set(:@instance, DeviceRegistry.new(File.join(tmp, 'devices.json')))
    DeviceRegistry.instance.create(phone_id)
  end

  after do
    DeviceRegistry.reset!
    FileUtils.remove_entry(tmp)
  end

  def post_json(path, body)
    post path, JSON.generate(body), phone.merge('CONTENT_TYPE' => 'application/json')
    JSON.parse(last_response.body)
  end

  it 'refuses a device the DM has not marked for a new character' do
    get '/api/creation', {}, phone
    expect(last_response.status).to eq(409)
  end

  context 'on a device marked New character' do
    before { DeviceRegistry.instance.assign_new_character(phone_id) }

    it 'says so in hello' do
      get '/api/hello', {}, phone
      expect(JSON.parse(last_response.body)['new_character']).to be(true)
    end

    it 'serves the point buy at 9 with a Tier 1 bonus, and each class’s equipment' do
      get '/api/creation', {}, phone
      j = JSON.parse(last_response.body)
      expect(j['allocation']['starting']).to eq(9)
      expect(j['allocation']['cost']['9']).to eq(0)
      expect(j['tier']).to eq(1)
      expect(j['inherent_bonus']).to eq(1)
      wizard = j['classes'].find { |c| c['key'] == 'wizard' }
      expect(wizard['equipment']['armor']).to eq([])
      bard = j['classes'].find { |c| c['key'] == 'bard' }
      expect(bard['equipment']['instrument'].map { |o| o['name'] }).to include('Lute')
      expect(bard['equipment']['melee'].map { |o| o['name'] }).not_to include('Great sword')
      expect(j['races'].first['description']).not_to be_empty
    end

    it 'previews the sheet and what is still missing' do
      j = post_json('/api/creation/preview', 'choices' => choices.merge('skills' => ['athletics'], 'name' => ''))
      expect(j['errors'].keys).to contain_exactly('skills', 'name')
      expect(j['sheet']['vitals']['hp']['max']).to be > 0
      inv = j['sheet']['inventory']
      expect(inv['manageable']).to be(false)
      expect(inv['equipped'].map { |r| r['name'] }).to include('Chain mail', 'Long sword')
      expect(inv['inventory'].map { |r| r['name'] }).to include('Backpack')
      expect(inv['equipped'].first['icon']).to be_a(String)
    end

    it 'requires a class’s skills: a Bard needs some Perform' do
      bard = choices.merge('class' => 'bard', 'equipment' => {})
      without = post_json('/api/creation/preview', 'choices' => bard)
      expect(without['errors']['skills']).to include('Perform is required.')
      with = post_json('/api/creation/preview', 'choices' => bard.merge('skills' => bard['skills'] + ['perform_sing']))
      expect(Array(with['errors']['skills'])).not_to include('Perform is required.')
      get '/api/creation', {}, phone
      expect(JSON.parse(last_response.body)['classes'].find { |c| c['key'] == 'wizard' }['required_skills']).to eq(['arcana'])
    end

    it 'gives a Cleric Sacred Rites: Rituals of every Invocation spell up to its Tier' do
      cleric = choices.merge('class' => 'cleric', 'skills' => %w[invocation], 'deity' => 'Thraxun',
                             'domains' => %w[Wisdom Protection], 'equipment' => {})
      rituals = CreatureSheet.rituals(PlayerCreation.draft(cleric)).flat_map { |g| g[:names] }
      expect(rituals).to include('Whispered Prayer', 'Humble Prayer', 'Lesser Spiritual Shield')
      # Healing Word is a domain's Spell: it lists no Invocation, so it is no Rite.
      expect(rituals).not_to include('Devout Prayer', 'Surgery', 'Lesser Healing Word')
    end

    it 'offers only the selectable deities to a new Cleric' do
      cleric = choices.merge('class' => 'cleric', 'skills' => %w[invocation], 'deity' => 'Thraxun',
                             'domains' => %w[Wisdom Protection], 'equipment' => {})
      expect(PlayerCreation.errors(cleric)['spells']).to include('Thraxun cannot be chosen yet.')
      expect(PlayerCreation.errors(cleric.merge('deity' => 'Karthak'))['spells'].to_a.grep(/cannot be chosen/)).to be_empty
      get '/api/creation', {}, phone
      deities = JSON.parse(last_response.body)['classes'].find { |c| c['key'] == 'cleric' }['spell_selection']['deities']
      expect(deities.select { |d| d['selectable'] }.map { |d| d['name'] }).to contain_exactly('Karthak', 'Kesser')
      expect(JSON.parse(last_response.body)['tier_levels']).to eq([0, 1, 4, 8, 16, 30])
    end

    it 'describes every version of a spell series' do
      get '/api/creation/spell_versions', { 'name' => 'Healing Word' }, phone
      v = JSON.parse(last_response.body)['versions']
      expect(v.map { |x| x['name'] }).to eq(['Trivial Healing Word', 'Lesser Healing Word', 'Standard Healing Word',
                                            'Improved Healing Word'])
      get '/api/creation/spell_versions', { 'name' => 'Lesser Healing Word' }, phone
      expect(JSON.parse(last_response.body)['versions'].map { |x| x['name'] }).to eq(v.map { |x| x['name'] })
    end

    it 'lets one Craft, Game or Profession skill be taken free' do
      free = post_json('/api/creation/preview', 'choices' => choices.merge('skills' => choices['skills'] + ['craft_smithing']))
      expect(free['errors']).not_to have_key('skills')
      two = post_json('/api/creation/preview', 'choices' => choices.merge('skills' => choices['skills'] + %w[craft_smithing game_dice]))
      expect(two['errors']).to have_key('skills')
    end

    it 'creates the character, gives it its gear and assigns the device' do
      j = post_json('/api/creation', 'choices' => choices)
      expect(j).to include('ok' => true)
      id = j['id']
      rec = DeviceRegistry.instance.find(phone_id)
      expect(rec['character_id']).to eq(id)
      expect(rec['new_character']).to be_nil
      items = Equipment.instance.get_inventory("character:#{id}").map(&:item_type)
      expect(items).to include('Chain mail', 'Long sword', 'Longbow', 'Arrow', 'Backpack')
      expect(Creatures.get(id)[:name]).to eq('Brenna')
      expect(Creatures.lookup(id).record[:feats].map { |f| f[:name] }).to eq(['Armor Proficiency'])
    end

    it 'builds a new character up to the party level, every level asked before Confirm' do
      LevelTargets.instance = LevelTargets.new(File.join(tmp, 'level_targets.json'))
      LevelTargets.instance.set_party(2)
      expect(post_json('/api/creation/preview', 'choices' => choices)['levels_owed']).to eq(1)
      expect(post_json('/api/creation', 'choices' => choices)).to include('ok' => false, 'error' => 'A level still has a question to answer.')
      answers = []
      20.times do
        q = post_json('/api/creation/levels', 'choices' => choices, 'answers' => answers)['question'] or break
        values = q['options'].map { |o| o['value'] }.reject { |v| v.end_with?('_') }
        answers << (%w[many buy].include?(q['kind']) ? values.first(q['count']).join(';') : values.first)
      end
      j = post_json('/api/creation', 'choices' => choices, 'answers' => answers)
      expect(j).to include('ok' => true)
      expect(Creatures.lookup(j['id']).total_level).to eq(2)
    ensure
      LevelTargets.reset!
    end

    it 'offers the race’s Feat Slot and requires it filled' do
      j = post_json('/api/creation/preview', 'choices' => choices.merge('feats' => []))
      slot = j['feat_slots'].find { |s| s['grant'] == 'bonus_feat' }
      expect(slot['options'].map { |o| o['name'] }).to include('Armor Proficiency')
      expect(slot['title']).to eq('Human Bonus Feat')
      expect(j['errors']['feats']).not_to be_empty
    end

    it 'refuses an unfinished character' do
      post_json('/api/creation', 'choices' => choices.merge('skills' => %w[athletics]))
      expect(last_response.status).to eq(422)
    end

    it 'refuses a name with markup or past 40 characters, and never shows it' do
      ['<img src=x onerror=alert(1)>', 'Bob" onfocus="x', 'B' * 41].each do |name|
        j = post_json('/api/creation/preview', 'choices' => choices.merge('name' => name))
        expect(j['errors']).to have_key('name'), name
        expect(j['sheet']['name']).to eq('Unnamed')
        post_json('/api/creation', 'choices' => choices.merge('name' => name))
        expect(last_response.status).to eq(422)
      end
      ok = post_json('/api/creation/preview', 'choices' => choices.merge('name' => "D’Arcy O'Neil-Smith Jr."))
      expect(ok['errors'] || {}).not_to have_key('name')
      expect(ok['sheet']['name']).to eq("D’Arcy O'Neil-Smith Jr.")
    end

    it 'answers a malformed Skill, domain or list with an error, not a failure' do
      bad = { 'skills' => ['craft_', 'craft_<b>', 'lore_nonsense', 'Athletics'], 'domains' => 'War', 'spells' => { 'a' => 1 },
              'feats' => 'x', 'equipment' => [], 'attributes' => [1, 2] }
      bad.each do |key, value|
        j = post_json('/api/creation/preview', 'choices' => choices.merge(key => value))
        expect(last_response.status).to eq(200), "#{key}: #{last_response.body[0, 200]}"
        expect(j['ok']).to be(true)
      end
      j = post_json('/api/creation/preview', 'choices' => choices.merge('skills' => %w[craft_ lore_nonsense athletics]))
      expect(j['errors']['skills'].join).to include('Unknown skills: craft_, lore_nonsense')
      cleric = choices.merge('class' => 'cleric', 'deity' => 'Karthak', 'domains' => %w[War Nonsense], 'equipment' => {})
      expect(post_json('/api/creation/preview', 'choices' => cleric)['errors']['spells'].join).to include('Not a domain: Nonsense')
    end
  end

  describe 'the sheet before a race and class are chosen' do
    before { DeviceRegistry.instance.assign_new_character(phone_id) }

    it 'shows each top number at the lowest a race or class could give' do
      j = post_json('/api/creation/preview', 'choices' => { 'attributes' => {} })
      sheet = j['sheet']
      expect(sheet['name']).to eq('Unnamed')
      expect(sheet['title']).to eq('Tier 1, Level 1')
      speeds = CharacterCreation.playable_race_keys.map { |r| CharacterCreation.race_entry(r)[:speed] }
      expect(sheet['speed']).to eq(speeds.min)
      fighter = post_json('/api/creation/preview', 'choices' => { 'attributes' => {}, 'race' => 'human', 'class' => 'fighter' })
      expect(sheet['vitals']['mana']['max']).to be <= fighter['sheet']['vitals']['mana']['max']
      expect(sheet['vitals']['cards']).to be_empty
    end

    it 'names the race once it is chosen' do
      j = post_json('/api/creation/preview', 'choices' => { 'attributes' => {}, 'race' => 'hill_dwarf' })
      expect(j['sheet']['title']).to eq('Tier 1, Level 1 Hill Dwarf')
    end
  end

  describe 'the catalog' do
    let(:cat) { PlayerCreation.catalog }
    let(:barbarian) { cat[:classes].find { |c| c[:key] == 'barbarian' } }

    it 'names the Feats a racial and a class Feat Slot offer' do
      elf = cat[:races].find { |r| r[:key] == 'wood_elf' }
      expect(elf[:abilities].flat_map { |a| a[:feats].to_a }).to include('Fey Magic', 'Envoy')
      combat = barbarian[:features].flat_map { |l| l[:abilities] }.find { |a| a[:key] == 'combat_feat' }
      expect(combat[:feats]).to include('Armor Proficiency')
    end

    it 'shows a Class’s Archetypes with their summaries and own abilities' do
      berserker = barbarian[:archetypes].find { |a| a[:key] == 'berserker' }
      expect(berserker[:summary]).not_to be_empty
      expect(berserker[:features].flat_map { |l| l[:abilities].map { |a| a[:key] } }).to eq(%w[reckless_attacks pending_abilities mindless_rage])
    end

    it 'gives each Set Skill subject its own rate for the Class' do
      cat[:classes].each do |c|
        rates = c[:skill_rates]
        expect(rates.keys).to all(satisfy { |k| !Proficiencies.skills.key?(k) })
        expect(rates.values - %w[aligned unaligned opposed]).to eq([])
      end
      cleric = cat[:classes].find { |c| c[:key] == 'cleric' }
      expect(cleric[:skill_rates]['lore_religion']).to eq('aligned')
      expect(cleric[:skill_rates].values.uniq.size).to be > 1
    end

    it 'gives each Class its recommended Skills, and the Rogue requires Perception' do
      expect(barbarian[:recommended_skills]).to include('handle_animal')
      expect(cat[:classes].find { |c| c[:key] == 'rogue' }[:required_skills]).to eq(['perception'])
    end

    it 'gives each Archetype its own recommended Skills' do
      rogue = cat[:classes].find { |c| c[:key] == 'rogue' }
      expect(rogue[:recommended_skills]).to include('investigation')
      expect(rogue[:recommended_skills]).not_to include('appraisal')
      trickster = rogue[:archetypes].find { |a| a[:key] == 'arcane_trickster' }
      expect(trickster[:recommended_skills]).to eq(['arcana'])
    end
  end
end
