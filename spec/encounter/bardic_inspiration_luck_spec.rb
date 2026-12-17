require 'spec_helper'
require 'rack/test'
require 'json'
require 'cgi'
require 'tmpdir'
require_relative '../../app'

# Magical Performance fills the Bard's own Luck pool (talents.yaml); the Bard
# spends it as a Reaction on another creature's roll: Bardic Inspiration.
RSpec.describe 'Bardic Inspiration Luck', type: :request do
  include Rack::Test::Methods
  def app = Sinatra::Application

  let(:tmp) { Dir.mktmpdir('bi-luck') }
  after { FileUtils.remove_entry(tmp) if File.exist?(tmp) }

  NAMES_BI = { '1' => 'Ogre Brute', '2' => 'Fighter', '3' => 'Bard' }.freeze

  def creature(name)
    obj = Object.new
    obj.define_singleton_method(:tier) { 2 }
    obj.define_singleton_method(:total_level) { 3 }
    obj.define_singleton_method(:attribute_value) { |_a| 14 }
    obj.define_singleton_method(:ranks_for) { |_k| 4 }
    obj.define_singleton_method(:trained_skills) { [] }
    obj.define_singleton_method(:max_mana) { 8 }
    obj.define_singleton_method(:max_hit_points) { 30 }
    obj.define_singleton_method(:tags) { name == 'Ogre Brute' ? [] : ['player_character'] }
    obj.define_singleton_method(:name) { name }
    obj.define_singleton_method(:granted_abilities) { [] }
    obj
  end

  before do
    allow_any_instance_of(Sinatra::Application).to receive(:dm_host?).and_return(true)
    allow(Creatures).to receive(:lookup) { |cid| creature(NAMES_BI[cid.to_s]) }
    allow_any_instance_of(Sinatra::Application).to receive(:equipped_weapons)
      .and_return([{ item_type: 'slam', display_name: 'Slam', ranged: false, speed: 0,
                     damage_types: ['bludgeoning'], threshold: 0, bleed: 0, base_damage: 2 }])
    Conditions.store = Conditions::Store.new({}, data_path: File.join(tmp, 'c.json'))
    Encounter.state = Encounter::State.new({}, data_path: File.join(tmp, 'e.json'),
                                               creature_lookup: ->(id) { creature(NAMES_BI[id.to_s]) })
    @ogre, @fighter, @bard = %w[1 2 3].map { |id| Encounter.state.add_combatant(id) }
    header 'Host', 'localhost'
  end

  def blob(path)
    get path
    JSON.parse(CGI.unescapeHTML(last_response.body.match(/data-builder="([^"]*)"/)[1]))
  end

  it 'asks for no ally: the Luck goes to the Bard' do
    b = blob("/encounter/special_builder?combatant_id=#{@bard[:id]}&ability=Magical%20Performance")
    expect(b['steps'].map { |st| st['key'] }).not_to include('target')
  end

  it "offers the Bard's Luck on another creature's attack" do
    Encounter.state.grant_luck(@bard[:id], 2)
    b = blob("/encounter/attack_builder?attacker_id=#{@ogre[:id]}")
    step = b['steps'].find { |st| st['key'] == "luck:#{@bard[:id]}" }
    expect(step.dig('luck', 'source')).to include('amount' => 2)
    expect(step['label']).to eq('Bardic Inspiration')
  end

  it 'names the Bard\'s choices Inspire' do
    step = { 'key' => "luck:#{@bard[:id]}", 'label' => 'Bardic Inspiration',
             'luck' => { 'source' => { 'id' => @bard[:id], 'sid' => @bard[:id].to_s, 'label' => 'Bard', 'amount' => 2,
                                       'penalty' => false, 'bard' => true, 'title' => 'Bardic Inspiration' },
                         'targets' => [{ 'roll_id' => 'attacker', 'label' => 'Ogre Brute', 'cap' => 2 }] } }
    opts = ActionFlow.allocate.send(:luck_options, step['luck'])
    expect(opts.map { |o| o[:group_label] }.uniq).to eq(['No luck', 'Inspire Ogre Brute'])
  end

  it "never offers the Bard's Luck on the Bard's own roll" do
    Encounter.state.grant_luck(@bard[:id], 2)
    b = blob("/encounter/attack_builder?attacker_id=#{@bard[:id]}")
    expect(b['steps'].map { |st| st['key'] }).not_to include("luck:#{@bard[:id]}")
  end
end
