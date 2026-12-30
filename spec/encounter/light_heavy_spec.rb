require 'spec_helper'
require 'rack/test'
require 'json'
require 'cgi'
require 'tmpdir'
require_relative '../../app'

# encounter_glossary.md → Light Attack / Heavy Attack / Light Block / Heavy
# Block: the builders name the two ends of a dice choice (encounter_design.md
# → Attack / Cast / Use Item → Light and Heavy; cases in encounter_tests.md →
# Light and Heavy).
RSpec.describe 'Light and Heavy dice choices', type: :request do
  include Rack::Test::Methods
  def app = Sinatra::Application

  let(:tmp) { Dir.mktmpdir('light-heavy') }
  after { FileUtils.remove_entry(tmp) if File.exist?(tmp) }

  def creature(id)
    id = id.to_s
    obj = Object.new
    obj.define_singleton_method(:id) { id }
    obj.define_singleton_method(:tier) { 2 }
    obj.define_singleton_method(:total_level) { 3 }
    obj.define_singleton_method(:attribute_value) { |_a| 14 }
    obj.define_singleton_method(:ranks_for) { |_k| 4 }
    obj.define_singleton_method(:trained_skills) { [] }
    obj.define_singleton_method(:max_mana) { 8 }
    obj.define_singleton_method(:max_hit_points) { 30 }
    obj.define_singleton_method(:tags) { [] }
    obj.define_singleton_method(:name) { "Creature #{id}" }
    obj.define_singleton_method(:granted_abilities) do
      id == 'l1' ? [{ name: 'Fire Burst', source: 'class:wizard' }, { name: 'Giggles', source: 'class:wizard' }] : []
    end
    obj
  end

  before do
    allow_any_instance_of(Sinatra::Application).to receive(:dm_host?).and_return(true)
    allow(Creatures).to receive(:lookup) { |cid| creature(cid) }
    allow_any_instance_of(Sinatra::Application).to receive(:equipped_shield?).and_return(true)
    # Everyone rolls every Skill with a Dice Cap of 7.
    allow_any_instance_of(Sinatra::Application).to receive(:roll_inputs_for)
      .and_return({ dice_cap: 7, competency_modifier: ['Competency', 2] })
    allow_any_instance_of(Sinatra::Application).to receive(:equipped_weapons)
      .and_return([{ item_type: 'slam', display_name: 'Slam', ranged: false, speed: 0,
                     damage_types: ['bludgeoning'], threshold: 0, bleed: 0, base_damage: 2 }])
    Conditions.store = Conditions::Store.new({}, data_path: File.join(tmp, 'c.json'))
    Encounter.state = Encounter::State.new({}, data_path: File.join(tmp, 'e.json'),
                                               creature_lookup: ->(id) { creature(id) })
    @actor  = Encounter.state.add_combatant('l1')
    @target = Encounter.state.add_combatant('l2')
    header 'Host', 'localhost'
  end

  def blob(path)
    get path
    JSON.parse(CGI.unescapeHTML(last_response.body.match(/data-builder="([^"]*)"/)[1]))
  end

  def step(blob, key) = blob['steps'].find { |s| s['key'] == key }

  # The count buttons of a group: [label, dice] without its lead button and note.
  def counts(options, group)
    Array(options).select { |o| o['group'] == group && o['kind'] != 'info' }.drop(1)
                  .map { |o| [o['label'], o['value'].split('|').last.to_i] }
  end

  let(:attack) { blob("/encounter/attack_builder?attacker_id=#{@actor[:id]}") }
  let(:cast)   { blob("/encounter/cast_builder?caster_id=#{@actor[:id]}") }
  let(:minimum) { Encounter::Config.main_action_minimum }

  it 'names a weapon attack\'s fewest dice Light and its Dice Cap Heavy' do
    list = counts(step(attack, 'action')['options'], 'slam')
    cap  = list.last.last
    expect(cap).to be > minimum + 1
    expect(list.first).to eq(["Light #{minimum}", minimum])
    expect(list.last).to eq(["Heavy #{cap}", cap])
    expect(list[1...-1].map(&:first)).to eq((minimum + 1...cap).map(&:to_s))
  end

  it 'names a Spell that rolls an attack the same way, and no other Spell' do
    bolt = counts(step(cast, 'dice')['options_map']['Fire Burst'], 'dice-arcana')
    expect(bolt.first.first).to eq("Light #{minimum}")
    expect(bolt.last.first).to eq("Heavy #{bolt.last.last}")
    giggles = counts(step(cast, 'dice')['options_map']['Giggles'], 'dice-arcana')
    expect(giggles.map(&:first)).to eq(giggles.map { |_l, n| n.to_s })
  end

  it 'names a Block\'s Main Action Minimum Light and its Dice Cap Heavy, and leaves a Dodge unnamed' do
    defense = step(attack, 'defense')['options_map']["#{@target[:id]}|slam"]
    block = counts(defense, 'block')
    expect(block.find { |_l, n| n == minimum }.first).to eq("Light #{minimum}")
    expect(block.last.first).to eq("Heavy #{block.last.last}")
    expect(block.first).to eq(['2', 2]) # a Block may still roll fewer than a Light Block
    dodge = counts(defense, 'dodge')
    expect(dodge.map(&:first)).to eq(dodge.map { |_l, n| n.to_s })
  end

  it 'names a Block against a Spell too' do
    block = counts(step(cast, 'defense')['options_map']["#{@target[:id]}|Fire Burst"], 'block')
    expect(block.map(&:first)).to include("Light #{minimum}", "Heavy #{block.last.last}")
  end

  it 'gives no names when the fewest dice are also the most' do
    helper = Sinatra::Application.new!
    expect(helper.send(:light_heavy_names, minimum, minimum)).to eq({})
    expect(helper.send(:light_heavy_names, 2, minimum + 2)).to eq(minimum => 'Light', minimum + 2 => 'Heavy')
  end
end
