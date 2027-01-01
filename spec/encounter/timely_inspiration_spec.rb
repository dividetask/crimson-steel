require 'spec_helper'
require 'rack/test'
require 'json'
require 'cgi'
require 'tmpdir'
require_relative '../../app'

# Timely Inspiration: a Bard answers an attack on an ally with their casting
# Roll, an extra Opposing Roll in the attack Check (spells.yaml → Timely Inspiration).
RSpec.describe 'Timely Inspiration on an attack', type: :request do
  include Rack::Test::Methods
  def app = Sinatra::Application

  let(:tmp) { Dir.mktmpdir('timely') }
  after { FileUtils.remove_entry(tmp) if File.exist?(tmp) }

  NAMES_TI = { '1' => 'Ogre Brute', '2' => 'Fighter', '3' => 'Bard' }.freeze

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
    obj.define_singleton_method(:granted_abilities) do
      name == 'Bard' ? [{ name: 'timely_inspiration', source: 'class:bard' }] : []
    end
    obj
  end

  before do
    allow_any_instance_of(Sinatra::Application).to receive(:dm_host?).and_return(true)
    allow(Creatures).to receive(:lookup) { |cid| creature(NAMES_TI[cid.to_s]) }
    allow_any_instance_of(Sinatra::Application).to receive(:equipped_weapons)
      .and_return([{ item_type: 'slam', display_name: 'Slam', ranged: false, speed: 0,
                     damage_types: ['bludgeoning'], threshold: 0, bleed: 0, base_damage: 2 }])
    allow_any_instance_of(Sinatra::Application).to receive(:roll_inputs_for)
      .and_return(dice_cap: 5, competency_modifier: ['Competency', 2])
    Conditions.store = Conditions::Store.new({}, data_path: File.join(tmp, 'c.json'))
    cat = Conditions::Catalog.load
    @cond = Hash.new { |h, k| h[k] = Conditions::Instance.new(catalog: cat) }
    Encounter.state = Encounter::State.new(
      {}, data_path: File.join(tmp, 'e.json'),
      creature_lookup: ->(id) { creature(NAMES_TI[id.to_s]) },
      conditions_for: ->(cid) { @cond[cid] }
    )
    @attacker = Encounter.state.add_combatant('1')
    @target   = Encounter.state.add_combatant('2')
    @bard     = Encounter.state.add_combatant('3')
    Encounter.state.start_combat
    allow(Encounter.state).to receive(:combat_pool_remaining).and_return(6)
    header 'Host', 'localhost'
  end

  def blob
    get "/encounter/attack_builder?attacker_id=#{@attacker[:id]}"
    JSON.parse(CGI.unescapeHTML(last_response.body.match(/data-builder="([^"]*)"/)[1]))
  end

  it 'offers the Bard a step to inspire an ally, with its own Opposing Roll' do
    b = blob
    step = b['steps'].find { |s| s['key'] == "inspire:#{@bard[:id]}" }
    expect(step).not_to be_nil
    opts = step['options_map'][@target[:id].to_s]
    expect(opts.first['value']).to eq('none')
    expect(opts.map { |o| o['value'] }).to include("inspire:#{@bard[:id]}|2")
    expect(step['options_map']).not_to have_key(@bard[:id].to_s) # not for the Bard themself
    expect(b['rolls'].map { |r| r['id'] }).to include("inspire-#{@bard[:id]}")
  end

  it 'offers the highest version known, and Encouraging Word, which aids nothing, not at all' do
    known = %w[encouraging_word timely_inspiration rallying_cry]
    bard = creature('Bard')
    allow(Creatures).to receive(:lookup) { |cid| cid.to_s == '3' ? bard : creature(NAMES_TI[cid.to_s]) }
    bard.define_singleton_method(:granted_abilities) { known.map { |n| { name: n } } }
    expect(blob['rolls'].find { |r| r['id'] == "inspire-#{@bard[:id]}" }['roll_name']).to eq('Rallying Cry')
    known.replace(%w[encouraging_word])
    expect(blob['steps'].map { |s| s['key'] }.grep(/\Ainspire:/)).to be_empty
  end

  it 'is not offered when the Bard is the one attacking' do
    get "/encounter/attack_builder?attacker_id=#{@bard[:id]}"
    keys = JSON.parse(CGI.unescapeHTML(last_response.body.match(/data-builder="([^"]*)"/)[1]))['steps'].map { |s| s['key'] }
    expect(keys.grep(/\Ainspire:/)).to be_empty
  end

  it 'subtracts its Successes from the attack and spends the Bard\'s Combat Pool' do
    out = Encounter.state.resolve_attack_payload(
      commit: false, target_id: @target[:id],
      attacker: { id: @attacker[:id], dice: 3, speed: 0, successes: 3 },
      defense: { choice: 'none' },
      inspiration: [{ id: @bard[:id], dice: 3, successes: 2, mana_cost: 2 }],
      weapon: { damage_types: ['bludgeoning'], threshold: 0, base_damage: 2 }
    )
    expect(out[:net_dos]).to eq(1)
    expect(out[:pool_spends]).to include(id: @bard[:id], amount: 3)
  end
end
