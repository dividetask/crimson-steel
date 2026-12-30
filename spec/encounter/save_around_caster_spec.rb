require 'spec_helper'
require 'rack/test'
require 'json'
require 'tmpdir'
require_relative '../../app'

# encounter_design.md → A Save around its caster.
RSpec.describe 'A Save around its caster', type: :request do
  include Rack::Test::Methods
  def app = Sinatra::Application

  AROUND_SPELLS = ['Targeted Glamour', 'Lesser Glamour', 'Glamour', 'Greater Glamour'].freeze

  let(:tmp) { Dir.mktmpdir('save-around') }
  after { FileUtils.remove_entry(tmp) if File.exist?(tmp) }

  def creature(id)
    id = id.to_s
    obj = Object.new
    { id: id, tier: 5, total_level: 20, trained_skills: [], max_mana: 200, max_hit_points: 60,
      tags: (id.start_with?('pc') ? ['player_character'] : []), name: "Creature #{id}",
      granted_abilities: (id == 'pc1' ? [*AROUND_SPELLS, 'Calm Crowd'].map { |n| { name: n, source: 'class:sorcerer' } } : []) }
      .each { |k, v| obj.define_singleton_method(k) { v } }
    obj.define_singleton_method(:attribute_value) { |_a| 18 }
    obj.define_singleton_method(:ranks_for) { |_k| 6 }
    obj
  end

  before do
    allow_any_instance_of(Sinatra::Application).to receive(:dm_host?).and_return(true)
    allow(Creatures).to receive(:lookup) { |cid| creature(cid) }
    Atlas.state = Atlas::State.new({}, data_path: File.join(tmp, 'atlas.json'))
    @map_id = Atlas.state.add_map(name: 'Field', width: 200, height: 40)
    Atlas.state.set_active_map(@map_id)
    Conditions.store = Conditions::Store.new({}, data_path: File.join(tmp, 'c.json'))
    Encounter.state = Encounter::State.new({}, data_path: File.join(tmp, 'e.json'), creature_lookup: ->(id) { creature(id) })
    @caster, @ally, @foe, @away = %w[pc1 pc2 orc troll].map { |id| Encounter.state.add_combatant(id) }
    header 'Host', 'localhost'
  end

  def place_tokens
    { @caster => 10, @ally => 12, @foe => 9, @away => 190 }.each do |c, x|
      Atlas.state.place_token(map_id: @map_id, creature_id: c[:creature_id], x: x, y: 10)
    end
  end

  def blob
    app.new!.cast_builder_blob(Encounter.state.combatant(@caster[:id]))
  end

  def target_step(blob) = blob[:steps].find { |s| s[:key] == 'target' }

  def zone = Atlas.state.list_zones(map_id: @map_id).first

  it 'offers whoever stands in the Area as one choice, and each rolls a Save' do
    allow_any_instance_of(Sinatra::Application).to receive(:roll_inputs_for).and_return(dice_cap: 6, competency_modifier: nil)
    place_tokens
    b = blob
    opts = target_step(b)[:options_map]['Lesser Glamour']
    expect(opts.size).to eq(1)
    expect(opts.first[:caught].map { |c| c[:combatant_id] }).to contain_exactly(@ally[:id], @foe[:id])

    builder = ServerBuilder.new(b)
    expect(builder.pick('spell', 'Lesser Glamour')).to be(true)
    dice = b[:steps].find { |s| s[:key] == 'dice' }[:options_map]['Lesser Glamour'].reject { |o| o[:kind] == 'info' || o[:disabled] }.first
    builder.pick('dice', dice[:value]) unless builder.choices['dice']
    expect(builder.pick('target', 'around')).to be(true)
    expect(builder.fetch).to include('affected' => contain_exactly(@ally[:id], @foe[:id]), 'spell' => 'Lesser Glamour')
  end

  it 'names only the foes for a Spell that works on them alone, and leaves no Zone when it says so' do
    allow_any_instance_of(Sinatra::Application).to receive(:roll_inputs_for).and_return(dice_cap: 6, competency_modifier: nil)
    place_tokens
    expect(target_step(blob)[:options_map]['Calm Crowd'].first[:caught].map { |c| c[:combatant_id] }).to eq([@foe[:id]])
    post '/encounter/resolve_cast', JSON.generate(
      commit: true, spell_name: 'Calm Crowd', spell: { name: 'Calm Crowd' },
      caster: { id: @caster[:id], dice: 4, speed: 0, successes: 2 },
      targets: [{ id: @ally[:id], save: { successes: 0 } }, { id: @foe[:id], save: { successes: 0 } }]
    ), 'CONTENT_TYPE' => 'application/json'
    expect(Encounter.state.aggression_barred_by(@foe[:id])).to eq('lulled')
    expect(Encounter.state.aggression_barred_by(@ally[:id])).to be_nil
    expect(zone).to be_nil
  end

  it 'asks the Game Master for them when the caster has no Token' do
    step = target_step(blob)
    expect(step[:multi_map]['Lesser Glamour']).to be > 1
    expect(step[:options_map]['Lesser Glamour'].map { |o| o[:value].to_i }).to contain_exactly(@ally[:id], @foe[:id], @away[:id])
  end

  it 'never asks its caster for a Save' do
    get '/encounter/cast_area_rolls', caster_id: @caster[:id], spell: 'Lesser Glamour', affected: [@caster[:id], @foe[:id]]
    expect(last_response.body).to include("save-#{@foe[:id]}")
    expect(last_response.body).not_to include("save-#{@caster[:id]}")
  end

  it 'reaches further by Tier, and its Zone follows the caster' do
    place_tokens
    sizes = AROUND_SPELLS.drop(1).map do |spell|
      post '/encounter/resolve_cast', JSON.generate(
        commit: true, spell_name: spell, spell: { name: spell, cast_competency: 0 },
        caster: { id: @caster[:id], dice: 4, speed: 0, successes: 3 }, targets: [{ id: @foe[:id], save: { successes: 0 } }]
      ), 'CONTENT_TYPE' => 'application/json'
      out = JSON.parse(last_response.body)
      expect(last_response.status).to eq(200), last_response.body
      out['zone']['size']
    end
    expect(sizes).to eq(sizes.sort.uniq)
    expect(Conditions.store.instance_for('orc').active_conditions.map { |e| e[:name].to_s }).to include('believes_illusion')

    expect(zone[:anchor][:creature_id]).to eq('pc1')
    token = Atlas.state.list_tokens(map_id: @map_id).find { |t| t[:creature_id] == 'pc1' }
    Atlas.state.move_token(token[:id], 30, 12)
    expect(zone[:anchor].values_at(:x, :y)).to eq([30, 12])
  end
end
