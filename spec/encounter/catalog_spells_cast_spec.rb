require 'spec_helper'
require 'rack/test'
require 'json'
require 'cgi'
require 'tmpdir'
require_relative '../../app'

# The catalog is written on another thread and merged in: every Spell it
# ships must reach the Cast builder and resolve, whatever shape its fields
# take (per-Variant ranges and durations, Roll Tables, Areas, Saves).
RSpec.describe 'Casting the shipped Spells', type: :request do
  include Rack::Test::Methods
  def app = Sinatra::Application

  let(:tmp) { Dir.mktmpdir('catalog-cast') }
  after { FileUtils.remove_entry(tmp) if File.exist?(tmp) }

  CATALOG_SPELL_VARIANTS = Abilities.catalog.catalog.select { |_k, a| a.is_a?(Hash) && a['type'].to_s == 'spell' }.keys.flat_map do |key|
    (0...Abilities.catalog.variant_count(key)).map { |i| Abilities.lookup(key, axis_index: i, rank: 4)['name'] }
  end.freeze

  def creature(id)
    id = id.to_s
    obj = Object.new
    obj.define_singleton_method(:id) { id }
    obj.define_singleton_method(:tier) { 5 }
    obj.define_singleton_method(:total_level) { 20 }
    obj.define_singleton_method(:attribute_value) { |_a| 14 }
    obj.define_singleton_method(:ranks_for) { |_k| 4 }
    obj.define_singleton_method(:trained_skills) { [] }
    obj.define_singleton_method(:max_mana) { 500 }
    obj.define_singleton_method(:max_hit_points) { 60 }
    obj.define_singleton_method(:tags) { [] }
    obj.define_singleton_method(:name) { "Creature #{id}" }
    obj.define_singleton_method(:granted_abilities) do
      id == 'c1' ? CATALOG_SPELL_VARIANTS.map { |n| { name: n, source: 'class:wizard' } } : []
    end
    obj
  end

  before do
    allow_any_instance_of(Sinatra::Application).to receive(:dm_host?).and_return(true)
    allow(Creatures).to receive(:lookup) { |cid| creature(cid) }
    Conditions.store = Conditions::Store.new({}, data_path: File.join(tmp, 'c.json'))
    Atlas.state = Atlas::State.new({}, data_path: File.join(tmp, 'atlas.json'))
    Encounter.state = Encounter::State.new({}, data_path: File.join(tmp, 'e.json'),
                                               creature_lookup: ->(id) { creature(id) })
    @caster, @other = %w[c1 c2].map { |id| Encounter.state.add_combatant(id) }
    header 'Host', 'localhost'
  end

  # Cast +spell+ at the other Combatant, whose Save rolled +save+ Successes
  # against the caster's 3: failed by two, the Default Success Threshold,
  # unless told otherwise.
  def cast(spell, commit: true, save: 1)
    post '/encounter/resolve_cast', JSON.generate(
      commit: commit, spell_name: spell, spell: { name: spell, cast_competency: 0 },
      caster: { id: @caster[:id], dice: 4, speed: 0, successes: 3 },
      targets: [{ id: @other[:id], save: { successes: save } }]
    ), 'CONTENT_TYPE' => 'application/json'
    last_response
  end

  def conditions = Conditions.store.instance_for('c2').active_conditions

  it 'offers every Variant to a caster who knows it' do
    get "/encounter/cast_builder?caster_id=#{@caster[:id]}"
    expect(last_response.status).to eq(200)
    blob = JSON.parse(CGI.unescapeHTML(last_response.body.match(/data-builder="([^"]*)"/)[1]))
    offered = blob['steps'].find { |s| s['key'] == 'spell' }['options'].map { |o| o['value'] }
    expect(CATALOG_SPELL_VARIANTS - offered).to eq([])
  end

  it 'resolves every Variant' do
    refused = CATALOG_SPELL_VARIANTS.reject { |n| cast(n, commit: false).status == 200 }
    expect(refused).to eq([])
  end

  describe 'the Spells of the enchantment and augury round' do
    it 'lays what a failed Save names: Daze by its Tier, Glamour for its minute' do
      # A plain failure needs a Fumble Threshold above the Success Threshold (see save_conditions_spec).
      allow(DiceResolution.config).to receive(:default_fumble_threshold).and_return(3)
      cast('Trivial Daze')
      expect(conditions).to eq([{ name: 'distracted', turns_left: 1 }])
      cast('Lesser Daze')
      expect(conditions).to include({ name: 'stunned', turns_left: 1 })
      cast('Lesser Daze', save: 0) # a fumble
      expect(conditions).to include({ name: 'paralyzed', turns_left: 1 })
      cast('Faint Glamour') # duration: 1 minute
      expect(conditions).to include({ name: 'believes_illusion', turns_left: 10 })
    end

    it 'lays Lulled for Lull, and nothing on a creature that saves' do
      cast('Trivial Lull', save: 3)
      expect(conditions).to eq([])
      cast('Trivial Lull')
      expect(conditions).to eq([{ name: 'lulled', turns_left: 1 }])
    end

    it 'holds Surface Thoughts as Concentration, to be aimed again each turn' do
      body = JSON.parse(cast('Trivial Surface Thoughts').body)
      expect(body['sustain']).to include('kind' => 'concentration', 'spell_name' => 'Trivial Surface Thoughts')
    end

    it 'casts Omen, Locate and Grasp with nothing to hold' do
      ['Trivial Omen', 'Improved Locate', 'Standard Grasp'].each do |spell|
        body = JSON.parse(cast(spell).body)
        expect(body['committed']).to be(true), spell
        expect(body['sustain']).to be_nil, spell
      end
      expect(conditions).to eq([])
    end

    it 'does not take Hearsay, whose Roll Tables its caster rolls, for a Roll Table Reaction' do
      helper = Sinatra::Application.new!
      allow(helper).to receive(:equipped_granted_abilities).and_return([])
      expect(helper.roll_table_reaction_for(creature('c1'), 'c1')).to be_nil
    end
  end
end
