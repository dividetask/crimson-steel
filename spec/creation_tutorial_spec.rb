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

  it 'gives every page a title and text, with every config value found' do
    all_pages.each do |page|
      expect(page[:title]).not_to be_empty
      expect(page[:blocks]).not_to be_empty, page[:title]
      expect(text_of(page[:blocks])).not_to match(/\[unknown|is not a (number|table)\]|\{\{/), page[:title]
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

  it 'builds the Bard’s charts from the Perform skills' do
    bard = text_of(catalog[:classes]['bard'].first(2).map { |p| p[:blocks] })
    expect(bard).to include('Sing', 'Instrument', 'Oratory', 'Performance', 'Hearsay', 'Sense Motive')
  end

  it 'lists only the magical Items as Items of note' do
    stacks = [{ 'item' => 'Long sword', 'quantity' => 1 }, { 'item' => 'Long sword', 'quantity' => 1, 'tier' => 1 }]
             .map { |h| Equipment::Stack.normalize(h) }
    expect(described_class.notable_items(stacks).size).to eq(1)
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
      expect(tutorial['classes']['bard'].map { |p| p['title'] }).to include('Wands', 'Archetypes')
    end

    it 'names the Items of note with the preview' do
      body = { 'choices' => { 'race' => 'human', 'class' => 'fighter', 'equipment' => { 'melee' => 'Long sword' } } }
      post '/api/creation/preview', JSON.generate(body), phone.merge('CONTENT_TYPE' => 'application/json')
      expect(JSON.parse(last_response.body)['notable_items']).to eq([])
    end
  end
end
