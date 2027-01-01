require 'spec_helper'
require 'rack/test'
require 'tmpdir'
require 'json'
require_relative '../app'

# The rules introduction between the New Character steps
# (docs/project/player_creation.md → The tutorial).
RSpec.describe CreationTutorial do
  let(:source) { described_class.source }
  let(:catalog) { described_class.catalog }
  let(:classes) { PlayerCreation.catalog[:classes].map { |c| c[:key].to_s } }

  def all_pages = catalog.values_at(:fundamentals, :combat, :gear).flatten + catalog[:classes].values.flatten

  def source_pages
    (source.values_at('Fundamentals', 'Combat', 'Gear') + source['Class Guide'].values + [source['Shared'].values]).flatten
  end

  def text_of(value)
    case value
    when Hash then value.map { |k, v| k == :k ? '' : text_of(v) }.join(' ')
    when Array then value.map { |v| text_of(v) }.join(' ')
    else value.to_s
    end
  end

  # The series a Class or Archetype may learn, whatever level it starts at.
  def offered(class_key)
    cls = Creatures::Advancement.look_up_class(class_key)
    sel = CharacterCreation.send(:spell_selection_blob, cls.merge('spell_selection' => cls['spell_selection'].merge('starts_at_level' => 1)))
    return sel[:class_candidates] + sel[:domains].flat_map { |d| d[:spells] } if sel[:mode] == 'divine'
    sel[:series].map { |s| s[:series] }
  end

  it 'has pages before Race, before Equipment and before Review' do
    expect(catalog[:fundamentals].map { |p| p[:title] }).to eq(['Tier', 'Magic toxicity', 'Dice', 'Attributes, ranks and dice'])
    expect(catalog[:combat]).not_to be_empty
    expect(catalog[:gear].first[:items]).to be(true)
  end

  it 'explains magic toxicity on one page only' do
    titled = all_pages.select { |p| p[:title] =~ /toxicity/i }
    expect(titled.size).to eq(1)
  end

  it 'gives every page a title and text, with every config value found' do
    all_pages.each do |page|
      expect(page[:title]).not_to be_empty
      expect(page[:blocks]).not_to be_empty, page[:title]
      expect(text_of([page[:blocks], page[:groups]])).not_to match(/\[unknown|is not a (number|table)\]|\{\{/), page[:title]
    end
  end

  it 'guides only Classes a player can pick' do
    expect(catalog[:classes].keys - classes).to be_empty
    expect(catalog[:classes].keys).to include('barbarian', 'bard', 'cleric', 'rogue')
  end

  it 'names only shared pages that exist' do
    named = source['Class Guide'].values.flatten.filter_map { |p| p['shared'] }
    expect(named - source['Shared'].keys).to be_empty
  end

  it 'names only spells the Class is offered' do
    lists = source['Class Guide'].values.flatten.filter_map { |p| p['spells'] }
    expect(lists.map { |l| l['class'] }).to contain_exactly('bard', 'cleric', 'arcane_trickster')
    lists.each do |list|
      named = %w[familiar iconic different].flat_map { |k| Array(list[k]).map { |row| row['spell'] } }
      expect(named - offered(list['class'])).to be_empty, list['class']
    end
  end

  describe 'pictures' do
    it 'draws every diagram a page names' do
      named = source_pages.filter_map { |p| p.is_a?(Hash) && p.dig('figure', 'diagram') }
      expect(named).not_to be_empty
      named.each do |name|
        svg = TutorialDiagrams.render(name)
        expect(svg).to start_with('<svg'), name
        expect(TutorialDiagrams.figure(name)).to include(w: 760)
      end
    end

    it 'leaves out a picture that is not made yet, and keeps its note' do
      pending = source_pages.select { |p| p.is_a?(Hash) && p.dig('figure', 'file') && !described_class.icon(p['figure']) }
      pending.each do |p|
        expect(p['figure']['note'].to_s).not_to be_empty, p['title']
        expect(described_class.page(p)).not_to have_key(:figure)
      end
    end

    it 'sends no row a key without a value' do
      rows = all_pages.flat_map { |p| p[:groups].flat_map { |g| g[:rows] } }
      expect(rows).not_to be_empty
      expect(rows.flat_map(&:values)).to all(satisfy { |v| !v.to_s.empty? })
    end

    it 'has a picture on file for every Archetype' do
      archetypes = catalog[:classes].values.flatten.select { |p| p[:title] == 'Archetypes' }.flat_map { |p| p[:groups].flat_map { |g| g[:rows] } }
      expect(archetypes.size).to be >= 12
      archetypes.each { |r| expect(File.file?(File.join(described_class::PUBLIC, r[:icon].to_s))).to be(true), r[:title] }
    end
  end

  it 'lists the Perform skills from the skill catalog' do
    rows = catalog[:classes]['bard'].first[:groups].first[:rows]
    expect(rows.map { |r| r[:title] }).to include('Sing', 'Oratory')
    expect(rows.find { |r| r[:title] == 'Sing' }[:sub]).to eq('Instrument')
    expect(text_of(catalog[:classes]['bard'][1][:blocks])).to include('Hearsay', 'Sense Motive')
  end

  describe 'the character’s Items' do
    def stacks(*list) = list.map { |h| Equipment::Stack.normalize(h) }

    it 'leaves out weapons, armor and mundane Items, and gives one row to all the potions' do
      groups = described_class.gear(stacks(
        { 'item' => 'Long sword', 'quantity' => 1, 'tier' => 1, 'equipped' => true }, { 'item' => 'Kerosene', 'quantity' => 2 },
        { 'item' => 'Pouch', 'name' => 'Trailmix Bag', 'equipped' => true, 'description' => 'Endless food.' },
        { 'item' => 'Potion of Heal', 'quantity' => 2, 'tier' => 1 }, { 'item' => 'Potion of Recharge', 'quantity' => 1, 'tier' => 1 }
      ))
      expect(groups.map { |g| g[:heading] }).to eq(%w[Worn Carried])
      expect(groups.first[:rows].map { |r| r[:title] }).to eq(['Trailmix Bag'])
      expect(groups.first[:rows].first[:text]).to eq('Endless food.')
      potions = groups.last[:rows]
      expect(potions.size).to eq(1)
      expect(potions.first).to include(title: 'Potions', sub: '3')
      expect(potions.first[:text]).to include('magic toxicity', 'Yours:')
    end

    it 'says what a unique item grants in its own words' do
      row = described_class.gear(stacks({ 'item' => "Kesser's Ring", 'quantity' => 1, 'equipped' => true })).first[:rows].first
      expect(row[:text]).to include('random effect', "Kesser's Gambit: reaction, 4 mana.")
      expect(row[:text]).not_to include('creatures_design')
    end

    it 'names a wand’s spell' do
      row = described_class.gear(stacks({ 'item' => 'Wand of Blur', 'quantity' => 1, 'tier' => 1, 'equipped' => true })).first[:rows].first
      expect(row[:text]).to include('your own mana', 'Blur')
    end
  end

  it 'writes out what the tablet shows, naming each picture' do
    text = described_class.walkthrough('bard')
    expect(text).to include('THE BASICS — 1 OF 4', '[Diagram, drawn by the server: dice]', 'YOUR GEAR')
  end

  describe 'over the API', type: :request do
    include Rack::Test::Methods
    def app = Sinatra::Application

    let(:tmp) { Dir.mktmpdir('tutorial-spec') }
    let(:phone_id) { '0123456789abcdef' }
    let(:phone) { { 'REMOTE_ADDR' => '192.168.1.50', 'HTTP_COOKIE' => "crimson_device_id=#{phone_id}" } }

    before do
      header 'Host', '192.168.1.10:4567'
      DeviceRegistry.instance_variable_set(:@instance, DeviceRegistry.new(File.join(tmp, 'devices.json')))
      DeviceRegistry.instance.create(phone_id)
      DeviceRegistry.instance.assign_new_character(phone_id)
    end

    after do
      DeviceRegistry.reset!
      FileUtils.remove_entry(tmp)
    end

    it 'comes with the creation catalog' do
      get '/api/creation', {}, phone
      tutorial = JSON.parse(last_response.body)['tutorial']
      expect(tutorial['fundamentals'].first['title']).to eq('Tier')
      expect(tutorial['fundamentals'].first['blocks'].first['t']).to eq('p')
      expect(tutorial['fundamentals'].first['figure']['src']).to match(%r{\A/api/tutorial/diagram/tier-\h+\.svg\z})
      expect(tutorial['classes']['bard'].map { |p| p['title'] }).to include('Wands', 'Archetypes')
    end

    it 'serves a diagram to a player’s tablet' do
      get TutorialDiagrams.figure('dice')[:src], {}, phone
      expect(last_response.status).to eq(200)
      expect(last_response.content_type).to include('image/svg+xml')
      get '/api/tutorial/diagram/nothing-00.svg', {}, phone
      expect(last_response.status).to eq(404)
    end

    it 'lists the Items worth a word with the preview' do
      body = { 'choices' => { 'race' => 'human', 'class' => 'fighter', 'equipment' => { 'melee' => 'Long sword' } } }
      post '/api/creation/preview', JSON.generate(body), phone.merge('CONTENT_TYPE' => 'application/json')
      gear = JSON.parse(last_response.body)['gear']
      expect(gear.flat_map { |g| g['rows'] }.map { |r| r['title'] }).not_to include('Long sword')
    end
  end
end
