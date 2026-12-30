require 'spec_helper'
require 'rack/test'
require 'json'
require 'cgi'
require 'tmpdir'
require_relative '../../app'

# abilities_design.md → `alt_target`: Silence is aimed at a creature (which
# saves, and the Area follows it) or at a point (no Save, no roll).
RSpec.describe 'A Spell aimed at a creature or a point', type: :request do
  include Rack::Test::Methods
  def app = Sinatra::Application

  let(:tmp) { Dir.mktmpdir('alt-target') }
  after { FileUtils.remove_entry(tmp) if File.exist?(tmp) }

  def creature(id)
    id = id.to_s
    obj = Object.new
    obj.define_singleton_method(:id) { id }
    obj.define_singleton_method(:tier) { 5 }
    obj.define_singleton_method(:total_level) { 20 }
    obj.define_singleton_method(:attribute_value) { |_a| 18 }
    obj.define_singleton_method(:ranks_for) { |_k| 6 }
    obj.define_singleton_method(:trained_skills) { [] }
    obj.define_singleton_method(:max_mana) { 200 }
    obj.define_singleton_method(:max_hit_points) { 60 }
    obj.define_singleton_method(:tags) { [] }
    obj.define_singleton_method(:name) { "Creature #{id}" }
    obj.define_singleton_method(:granted_abilities) { id == 't1' ? [{ name: 'Silence', source: 'class:cleric' }, { name: 'Snatch', source: 'class:wizard' }] : [] }
    obj
  end

  before do
    allow_any_instance_of(Sinatra::Application).to receive(:dm_host?).and_return(true)
    allow(Creatures).to receive(:lookup) { |cid| creature(cid) }
    Atlas.state = Atlas::State.new({}, data_path: File.join(tmp, 'atlas.json'))
    @map_id = Atlas.state.add_map(name: 'Field', width: 30, height: 30)
    Atlas.state.set_active_map(@map_id)
    Conditions.store = Conditions::Store.new({}, data_path: File.join(tmp, 'c.json'))
    Encounter.state = Encounter::State.new({}, data_path: File.join(tmp, 'e.json'),
                                               creature_lookup: ->(id) { creature(id) })
    @caster, @one = %w[t1 t2].map { |id| Encounter.state.add_combatant(id) }
    header 'Host', 'localhost'
  end

  let(:blob) do
    get "/encounter/cast_builder?caster_id=#{@caster[:id]}"
    JSON.parse(CGI.unescapeHTML(last_response.body.match(/data-builder="([^"]*)"/)[1]))
  end

  def step(key) = blob['steps'].find { |s| s['key'] == key }
  def spell_keys = step('spell')['options'].reject { |o| o['kind'] == 'info' }.map { |o| o['value'] }
  def silence = spell_keys.find { |k| k.include?('Silence') && !k.include?('@') }

  it 'lists Silence twice: at a creature (a Wisdom save) and at a point (no roll)' do
    expect(spell_keys).to include(silence, "#{silence}@point")
    point = step('spell')['options'].find { |o| o['value'] == "#{silence}@point" }
    expect(point['label']).to include('(at a point)')
    expect(point.dig('cast', 'roll')).to be(false)
    expect(step('target')['options_map'][silence].map { |o| o['value'] }).to include(@one[:id])
    expect(step('defense')['options_map']["#{@one[:id]}|#{silence}"].map { |o| o['label'] }).to include('Wisdom save')
    place = step('target')['options_map']["#{silence}@point"]
    expect(place.map { |o| o['value'] }).to eq(['place'])
    expect(place.first['place']['save']).to be(false)
  end

  it 'lists Snatch at an owner (a Charisma save) and on an unattended object (no roll)' do
    snatch = spell_keys.find { |k| k.include?('Snatch') && !k.include?('@') }
    expect(step('defense')['options_map']["#{@one[:id]}|#{snatch}"].map { |o| o['label'] }).to include('Charisma save')
    object = step('spell')['options'].find { |o| o['value'] == "#{snatch}@object" }
    expect(object['label']).to include('(on an object)')
    expect(object.dig('cast', 'roll')).to be(false)
    expect(step('target')['options_map']["#{snatch}@object"].map { |o| o['value'] }).to eq(['object'])
  end

  def resolve(spell, targets:, placement: nil, successes: 3)
    post '/encounter/resolve_cast', JSON.generate({
      commit: true, spell_name: spell, spell: { name: spell, cast_competency: 0 },
      caster: { id: @caster[:id], dice: 1, speed: 0, successes: successes }, targets: targets, placement: placement
    }.compact), 'CONTENT_TYPE' => 'application/json'
    expect(last_response.status).to eq(200), last_response.body
    JSON.parse(last_response.body)
  end

  it 'at a point: places the Area with no Save and nobody targeted' do
    body = resolve("#{silence}@point", targets: [{ id: @one[:id], save: { successes: 0 } }], placement: { x: 5, y: 5 })
    expect(body['targets']).to eq([])
    expect(Atlas.state.list_zones(map_id: @map_id).first[:anchor]).to include(x: 5, y: 5)
  end

  it 'at a creature that fails its save: silenced, and the Area follows it' do
    Atlas.state.place_token(map_id: @map_id, creature_id: @one[:creature_id], x: 8, y: 9)
    body = resolve(silence, targets: [{ id: @one[:id], save: { successes: 0 } }])
    expect(body['targets'].first['outcome']).to eq('failed_save')
    expect(Atlas.state.list_zones(map_id: @map_id).first[:anchor]).to include(type: 'target', x: 8, y: 9)
    expect(body['targets'].first['applied'].map { |e| e['name'] }).to include('silenced')
  end

  it 'at a creature that saves: negated, no Area' do
    Atlas.state.place_token(map_id: @map_id, creature_id: @one[:creature_id], x: 8, y: 9)
    body = resolve(silence, targets: [{ id: @one[:id], save: { successes: 6 } }], successes: 1)
    expect(body['targets'].first['outcome']).to start_with('saved')
    expect(Atlas.state.list_zones(map_id: @map_id)).to be_empty
  end

  it 'offers the phone both, and starts a flow for the point with the Action Minimum' do
    helpers = Sinatra::Application.new!
    allow(helpers).to receive(:request).and_return(Rack::Request.new(Rack::MockRequest.env_for('/', 'HTTP_HOST' => 'localhost')))
    opts = helpers.api_turn_options(@caster).select { |o| o[:kind] == 'cast' && o[:name].include?('Silence') }
    creature, point = opts.partition { |o| !o[:name].include?('(at a point)') }.map(&:first)
    expect(creature[:target]).to eq('creature')
    expect(point).to include(target: 'point', dice: [])
    expect(point[:pool_cost]).to be_positive
    flow, err = helpers.start_cast_flow(@caster, point, nil, nil)
    expect(err).to be_nil
    expect(flow.summary).to include('(at a point)', 'the DM places it on the map')
  end

  it 'coats a creature with Grease (Tier 1): it saves or falls prone, and no square goes down' do
    Atlas.state.place_token(map_id: @map_id, creature_id: @one[:creature_id], x: 8, y: 9)
    body = resolve('Grease', targets: [{ id: @one[:id], save: { successes: 0 } }])
    expect(body['targets'].first['applied'].map { |e| e['name'] }).to include('prone')
    expect(Atlas.state.list_zones(map_id: @map_id)).to be_empty
  end

  it 'greases a square with Grease at a point, and Slick (Tier 0) only on a square' do
    resolve('Grease@point', targets: [], placement: { x: 4, y: 4 })
    expect(Atlas.state.list_zones(map_id: @map_id).first[:shape]).to eq('square')
    post '/encounter/resolve_cast', JSON.generate(spell_name: 'Slick@point', spell: { name: 'Slick@point' },
                                                  caster: { id: @caster[:id] }, targets: []), 'CONTENT_TYPE' => 'application/json'
    expect(last_response.status).to eq(422)
  end

  it 'asks whoever is in Grease placed at a point for a Save, and greases none of them' do
    allow(Creatures).to receive(:lookup) do |cid|
      creature(cid).tap { |c| c.define_singleton_method(:granted_abilities) { [{ name: 'Grease', source: 'class:cleric' }] } }
    end
    point = step('spell')['options'].find { |o| o['value'] == 'Grease@point' }
    expect(point.dig('cast', 'roll')).to be(true)
    get '/encounter/cast_area_rolls', caster_id: @caster[:id], spell: 'Grease@point', affected: [@one[:id]]
    expect(last_response.body).to include("save-#{@one[:id]}")
    body = resolve('Grease@point', targets: [{ id: @one[:id], save: { successes: 0 } }], placement: { x: 4, y: 4 })
    laid = body['targets'].first['applied'].map { |e| e['name'] }
    expect(laid).to include('prone')
    expect(laid).not_to include('greased')
  end

  it 'greases everyone in Oil Spill, saved or not' do
    body = resolve('Oil Spill', targets: [{ id: @one[:id], save: { successes: 9 } }], placement: { x: 4, y: 4 })
    expect(body['targets'].first['applied'].map { |e| e['name'] }).to eq(['greased'])
    expect(Atlas.state.list_zones(map_id: @map_id).first[:shape]).to eq('circle')
  end

  it 'sets everyone in Grease Fire burning for its Bonus Damage, saved or not, until it is put out' do
    resolve('Grease Fire', targets: [{ id: @one[:id], save: { successes: 9 } }], placement: { x: 4, y: 4 })
    inst = Conditions.store.instance_for('t2')
    expect(inst.burning_amount).to be >= 3
    expect(inst.active_conditions.find { |c| c[:name].to_s == 'burning' }[:turns_left]).to be_nil
  end

  it 'refuses a point for a Spell without alt_target' do
    post '/encounter/resolve_cast', JSON.generate(spell_name: 'Fire Dart@point', spell: { name: 'Fire Dart@point' },
                                                  caster: { id: @caster[:id] }, targets: []), 'CONTENT_TYPE' => 'application/json'
    expect(last_response.status).to eq(422)
  end
end
