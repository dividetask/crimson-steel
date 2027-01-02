require 'spec_helper'
require 'rack/test'
require 'json'
require 'tmpdir'
require_relative '../../app'

# Healing Word is a reaction once a hit's damage is rolled: the preview offers
# the target's allies who know it, and the commit prevents per-success damage
# up to the version's cap, paid with the caster's dice and Mana.
RSpec.describe 'Healing Word reaction step', type: :request do
  include Rack::Test::Methods
  def app = Sinatra::Application

  let(:tmp) { Dir.mktmpdir('hw-react') }
  after { FileUtils.remove_entry(tmp) if File.exist?(tmp) }

  def creature(spells:)
    obj = Object.new
    obj.define_singleton_method(:tier) { 2 }
    obj.define_singleton_method(:total_level) { 3 }
    obj.define_singleton_method(:attribute_value) { |_a| 14 }
    obj.define_singleton_method(:ranks_for) { |_k| 4 }
    obj.define_singleton_method(:trained_skills) { [] }
    obj.define_singleton_method(:max_mana) { 8 }
    obj.define_singleton_method(:max_hit_points) { 30 }
    obj.define_singleton_method(:tags) { ['player_character'] }
    obj.define_singleton_method(:name) { spells ? 'Cleric' : 'Goblin' }
    obj.define_singleton_method(:granted_abilities) do
      spells ? [{ name: 'Trivial Healing Word', source: 'class:cleric' }, { name: 'Lesser Healing Word', source: 'class:cleric' }] : []
    end
    obj
  end

  before do
    allow_any_instance_of(Sinatra::Application).to receive(:dm_host?).and_return(true)
    allow(Creatures).to receive(:lookup) { |cid| creature(spells: cid.to_s == '1') }
    Conditions.store = Conditions::Store.new({}, data_path: File.join(tmp, 'c.json'))
    cat = Conditions::Catalog.load
    @cond = Hash.new { |h, k| h[k] = Conditions::Instance.new(catalog: cat) }
    Encounter.state = Encounter::State.new(
      {}, data_path: File.join(tmp, 'e.json'),
      creature_lookup: ->(id) { creature(spells: id.to_s == '1') },
      conditions_for: ->(cid) { @cond[cid] }
    )
    @caster = Encounter.state.add_combatant('1')
    @target = Encounter.state.add_combatant('2')
    @attacker = Encounter.state.add_combatant('3')
    header 'Host', 'localhost'
  end

  def builder_blob(body)
    JSON.parse(CGI.unescapeHTML(body.match(/data-builder="([^"]*)"/)[1]))
  end

  # Conjure the weapon (mirrors a committed cast): fill the Reservoir + flag.
  def attack!(commit:, healing_word: nil)
    body = { target_id: @target[:id],
             weapon: { damage_types: ['physical'], threshold: 0, base_damage: 12 },
             attacker: { id: @attacker[:id], dice: 4, speed: 0, successes: 3 },
             defense: { choice: 'none' }, commit: commit }
    body[:healing_word] = healing_word if healing_word
    post '/encounter/resolve_attack', JSON.generate(body), 'CONTENT_TYPE' => 'application/json', 'REMOTE_ADDR' => '127.0.0.1'
    expect(last_response.status).to eq(200)
    JSON.parse(last_response.body)
  end

  # creatures_design.md → Casting Skill: the class's own Skill, whatever the
  # Spell lists. Healing Word is a domain's Spell and lists no Invocation; its
  # untrained Healing has the higher dice cap and is not taken for the better.
  it 'rolls a Cleric\'s Healing Word with Invocation, which the Spell does not list' do
    expect(Abilities.lookup('Healing Word')['skills']).not_to include('invocation')
    helpers = Sinatra::Application.new!
    allow(helpers).to receive(:roll_inputs_for) do |_acc, skill|
      skill == 'invocation' ? { dice_cap: 6, competency_modifier: ['Competency', 2] } : { dice_cap: 10, competency_modifier: ['Competency', -2] }
    end
    hw = helpers.send(:healing_word_version, @caster)
    roll = helpers.send(:healing_word_roll_spec, @caster, creature(spells: true), hw)
    expect(roll).to include('what' => 'Invocation (Lesser Healing Word)', 'dice_cap' => 6, 'bonus' => 2)
  end

  it 'offers the highest Healing Word an ally knows once the hit lands' do
    res = attack!(commit: false)
    expect(res['damage']).to be > 0
    offer = res['healing_word_available'].find { |c| c['caster_id'] == @caster[:id] }
    expect(offer).to include('spell_name' => 'Lesser Healing Word', 'per_success' => 2, 'cap' => 8)
  end

  it 'prevents 2 damage per success, up to 8, and the caster pays the dice' do
    before = attack!(commit: false)['damage']
    res = attack!(commit: true, healing_word: { caster_id: @caster[:id], dice: 3, successes: 5 })
    expect(res['healing_word']).to include('prevented' => [8, before].min)
    expect(res['damage']).to eq([before - 8, 0].max)
    expect(Encounter.state.combatant(@caster[:id])[:combat_pool_spent].to_i).to eq(3)
  end
end
