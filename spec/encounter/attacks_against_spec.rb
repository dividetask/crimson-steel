require 'spec_helper'
require 'rack/test'
require 'json'
require 'cgi'
require 'tmpdir'
require_relative '../../app'

# encounter_design.md → Helpless, Attacks against a Condition.
RSpec.describe 'Conditions on attacks made against a Creature', type: :request do
  include Rack::Test::Methods
  def app = Sinatra::Application

  let(:tmp) { Dir.mktmpdir('against') }
  after { FileUtils.remove_entry(tmp) if File.exist?(tmp) }

  def creature(id)
    id = id.to_s
    obj = Object.new
    obj.define_singleton_method(:id) { id }
    obj.define_singleton_method(:tier) { 3 }
    obj.define_singleton_method(:total_level) { 9 }
    obj.define_singleton_method(:attribute_value) { |_a| 14 }
    obj.define_singleton_method(:ranks_for) { |_k| 4 }
    obj.define_singleton_method(:trained_skills) { [] }
    obj.define_singleton_method(:max_mana) { 8 }
    obj.define_singleton_method(:max_hit_points) { 30 }
    obj.define_singleton_method(:tags) { [] }
    obj.define_singleton_method(:name) { "Creature #{id}" }
    obj.define_singleton_method(:granted_abilities) do
      id == '1' ? ['Fire Burst', 'Rain of Fire', 'Mockery'].map { |n| { name: n, source: 'class:wizard' } } : []
    end
    obj
  end

  before do
    allow_any_instance_of(Sinatra::Application).to receive(:dm_host?).and_return(true)
    allow(Creatures).to receive(:lookup) { |cid| creature(cid) }
    allow_any_instance_of(Sinatra::Application).to receive(:equipped_weapons)
      .and_return([{ item_type: 'slam', display_name: 'Slam', ranged: false, speed: 0,
                     damage_types: ['bludgeoning'], threshold: 0, bleed: 0, base_damage: 2 },
                   { item_type: 'bow', display_name: 'Bow', ranged: true, speed: 0,
                     damage_types: ['piercing'], threshold: 0, bleed: 0, base_damage: 2 }])
    Conditions.store = Conditions::Store.new({}, data_path: File.join(tmp, 'c.json'))
    Encounter.state = Encounter::State.new({}, data_path: File.join(tmp, 'e.json'),
                                               creature_lookup: ->(id) { creature(id) })
    @attacker = Encounter.state.add_combatant('1')
    @target   = Encounter.state.add_combatant('2')
    # Both have acted: no Unaware bonus in the lists below.
    Encounter.state.combatants.each { |c| c[:has_acted] = true }
    header 'Host', 'localhost'
  end

  def lay(name) = Conditions.store.instance_for('2').apply_named_effect(name, source_id: "spec:#{name}")

  def blob(path)
    get path
    JSON.parse(CGI.unescapeHTML(last_response.body.match(/data-builder="([^"]*)"/)[1]))
  end

  # The Circumstance entries on the attacker's Roll for each defense offered.
  def circumstance(options)
    options.filter_map { |o| o.dig('patch', 'set_bpl')&.find { |e| e['id'] == 'attacker' || e['id'] == 'caster' } }
           .map { |e| e['bonus_penalty_list'].select { |type, _| type == 'Circumstance' } }
  end

  def weapon(type)
    defense = blob("/encounter/attack_builder?attacker_id=#{@attacker[:id]}")['steps'].find { |s| s['key'] == 'defense' }
    circumstance(defense['options_map']["#{@target[:id]}|#{type}"])
  end

  def spell(name)
    defense = blob("/encounter/cast_builder?caster_id=#{@attacker[:id]}")['steps'].find { |s| s['key'] == 'defense' }
    circumstance(defense['options_map']["#{@target[:id]}|#{name}"])
  end

  it 'adds nothing for a target with no Condition' do
    expect(weapon('slam').flatten(1).map(&:last)).to all(eq('flatfooted'))
  end

  it 'gives melee +2 and ranged -2 against a prone target, whatever its defense' do
    lay('prone')
    expect(weapon('slam')).to all(include(['Circumstance', 2, 'prone']))
    expect(weapon('bow')).to all(include(['Circumstance', -2, 'prone']))
    expect(weapon('slam').length).to be > 1
  end

  it 'gives +2 against a held target' do
    lay('held')
    expect(weapon('slam')).to all(include(['Circumstance', 2, 'held']))
    expect(weapon('bow')).to all(include(['Circumstance', 2, 'held']))
  end

  # Helpless is the most an attacker gains from its target's state.
  %w[frozen pinned unconscious].each do |effect|
    it "treats a #{effect} target as Helpless, with no bonus of its own" do
      lay(effect)
      expect(weapon('slam')).to eq([[['Circumstance', 3, 'helpless']]])
      expect(weapon('bow')).to eq([[['Circumstance', 3, 'helpless']]])
    end
  end

  it 'treats a paralyzed target as Helpless: +3, and no defense' do
    lay('paralyzed')
    expect(weapon('slam')).to eq([[['Circumstance', 3, 'helpless']]])
    expect(weapon('bow')).to eq([[['Circumstance', 3, 'helpless']]])
  end

  it 'reads a physical attribute at zero as prone and Helpless: melee +3, ranged +3 and -2' do
    Conditions.store.instance_for('2').apply_ability_damage(:str, { moderate: 14 })
    expect(weapon('slam')).to eq([[['Circumstance', 2, 'prone'], ['Circumstance', 3, 'helpless']]])
    expect(weapon('bow')).to eq([[['Circumstance', -2, 'prone'], ['Circumstance', 3, 'helpless']]])
  end

  it 'lays them on an attack-roll Spell: ranged unless its range is Touch' do
    lay('prone')
    expect(spell('Fire Burst')).to all(include(['Circumstance', -2, 'prone']))
    lay('paralyzed')
    expect(spell('Fire Burst')).to eq([[['Circumstance', -2, 'prone'], ['Circumstance', 3, 'helpless']]])
  end

  # A Spell that grants a Saving Throw is not an attack: neither prone nor
  # Helpless changes it.
  it 'leaves a save Spell alone' do
    lay('prone')
    lay('paralyzed')
    expect(spell('Mockery').flatten(1)).to eq([])
    expect(spell('Mockery')).not_to be_empty
    steps = blob("/encounter/cast_builder?caster_id=#{@attacker[:id]}")['steps']
    rain_of_fire = steps.flat_map { |s| (s['options_map'] || {}).select { |k, _| k.include?('Rain of Fire') }.values }
    expect(rain_of_fire).not_to be_empty
    expect(rain_of_fire.to_json).not_to match(/prone|helpless/)
  end
end
