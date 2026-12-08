require 'spec_helper'
require 'rack/test'
require 'json'
require 'cgi'
require 'tmpdir'
require_relative '../../app'

# Bardic Inspiration gives an ally the Luck (talents.yaml): the Special builder
# asks which ally, and the ally's Luck is offered on its own action or an
# attack aimed at it.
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

  it 'asks the Bard which ally to inspire' do
    b = blob("/encounter/special_builder?combatant_id=#{@bard[:id]}&ability=Bardic%20Inspiration")
    step = b['steps'].first
    expect(step['key']).to eq('target')
    expect(step['options'].map { |o| o['value'] }).to eq([@fighter[:id]])
  end

  it "offers the ally's Luck on an attack, only when the attack is aimed at them" do
    Encounter.state.grant_luck(@fighter[:id], 2)
    Encounter.state.send(:combatant_for, @fighter[:id])[:luck_from] = @bard[:id]
    b = blob("/encounter/attack_builder?attacker_id=#{@ogre[:id]}")
    step = b['steps'].find { |s| s['key'] == "luck:#{@fighter[:id]}" }
    expect(step.dig('luck', 'source')).to include('amount' => 2, 'only_target' => @fighter[:id])
  end

  it "offers it on the ally's own attack, for any of its Rolls" do
    Encounter.state.grant_luck(@fighter[:id], 2)
    Encounter.state.send(:combatant_for, @fighter[:id])[:luck_from] = @bard[:id]
    b = blob("/encounter/attack_builder?attacker_id=#{@fighter[:id]}")
    step = b['steps'].find { |s| s['key'] == "luck:#{@fighter[:id]}" }
    expect(step.dig('luck', 'source')).not_to have_key('only_target')
  end
end
