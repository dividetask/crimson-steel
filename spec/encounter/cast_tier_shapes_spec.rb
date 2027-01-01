require 'spec_helper'
require 'rack/test'
require 'json'
require 'cgi'
require 'tmpdir'
require_relative '../../app'

# encounter_design.md → Attack / Cast / Use Item → A cast uses its own Tier's
# Variant: a cast is built and resolved with its own Tier's target, Save,
# attack roll and Area — not those of the first Variant of its series (cases in
# encounter_tests.md → Resolve Cast payload).
RSpec.describe 'A cast uses its own Tier\'s Variant', type: :request do
  include Rack::Test::Methods
  def app = Sinatra::Application

  let(:tmp) { Dir.mktmpdir('tier-shape') }
  after { FileUtils.remove_entry(tmp) if File.exist?(tmp) }

  KNOWN = ['Fire Dart', 'Rain of Fire', 'Grease', 'Silent Entry', 'Fear'].freeze

  def creature(id)
    id = id.to_s
    obj = Object.new
    obj.define_singleton_method(:id) { id }
    obj.define_singleton_method(:tier) { 5 } # a caster knows no Spell above its Tier
    obj.define_singleton_method(:total_level) { 20 }
    obj.define_singleton_method(:attribute_value) { |_a| 18 }
    obj.define_singleton_method(:ranks_for) { |_k| 6 }
    obj.define_singleton_method(:trained_skills) { [] }
    obj.define_singleton_method(:max_mana) { 200 }
    obj.define_singleton_method(:max_hit_points) { 60 }
    obj.define_singleton_method(:tags) { [] }
    obj.define_singleton_method(:name) { "Creature #{id}" }
    obj.define_singleton_method(:granted_abilities) do
      id == 't1' ? KNOWN.map { |n| { name: n, source: 'class:sorcerer' } } : []
    end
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
    @caster, @one, @two = %w[t1 t2 t3].map { |id| Encounter.state.add_combatant(id) }
    header 'Host', 'localhost'
  end

  let(:blob) do
    get "/encounter/cast_builder?caster_id=#{@caster[:id]}"
    JSON.parse(CGI.unescapeHTML(last_response.body.match(/data-builder="([^"]*)"/)[1]))
  end

  def step(key) = blob['steps'].find { |s| s['key'] == key }
  def targets(spell) = step('target')['options_map'][spell]
  def defenses(spell, target = @one) = step('defense')['options_map']["#{target[:id]}|#{spell}"]
  def labels(options) = Array(options).reject { |o| o['kind'] == 'info' }.map { |o| o['label'] }

  describe 'in the Cast builder' do
    it 'aims Fire Dart (Tier 0) at one creature, which defends' do
      expect(targets('Fire Dart').map { |o| o['value'] }).to include(@one[:id], @two[:id])
      expect(labels(defenses('Fire Dart'))).to include('No defense', 'Dodge (speed 0)')
    end

    it 'places Rain of Fire (Tier 3) on the map with its own 20-foot radius, against a Dexterity save' do
      expect(targets('Rain of Fire').map { |o| o['value'] }).to eq(['place'])
      expect(targets('Rain of Fire').first['place']).to eq('shape' => 'circle', 'size' => 4, 'save' => true)
      expect(labels(step('defense')['options_map']['place|Rain of Fire'])).to eq(['Resolve in the area'])
    end

    it 'counts a Spell\'s targets by its Tier (Fear at Tier 0 has one)' do
      expect(step('target')['multi_map']).not_to have_key('Fear')
    end

    it 'places Grease (Tier 1) at a point as well as on a creature' do
      expect(targets('Grease').map { |o| o['value'] }).to eq(['place'])
    end

    it 'casts an Area anchored on its caster on the caster' do
      expect(targets('Silent Entry').map { |o| o['value'] }).to eq([@caster[:id]])
      expect(targets('Silent Entry').first['auto']).to be(true)
    end
  end

  # encounter_design.md → Critical Modifier For → Emotional effects.
  it 'counts an Ace as 3 on an emotional Spell, and as usual on the save against it' do
    picked = ->(name) { step('spell')['options'].find { |o| o['value'] == name }['patch']['set_critical'] }
    expect(picked.call('Fear')).to eq([{ 'id' => 'caster', 'value' => 3 }])
    expect(picked.call('Fire Dart')).to eq([{ 'id' => 'caster', 'value' => 2 }])
    expect(defenses('Fear').last['patch']).not_to have_key('set_critical')
  end

  describe 'GET /encounter/cast_area_rolls' do
    it 'takes the bonus against metal armor off that wearer\'s Save alone' do
      allow(Equipment.instance).to receive(:metal_armor?) { |o| o == "creature:#{Encounter.state.combatant(@one[:id])[:creature_id]}" }
      get '/encounter/cast_area_rolls', caster_id: @caster[:id], spell: 'Ball Lightning', affected: [@one[:id], @two[:id]]
      rolls = last_response.body.split(/(?=data-roll-id=)/).drop(1)
      expect(rolls.map { |r| r.include?('metal armor') }).to eq([true, false])
      expect(CGI.unescapeHTML(rolls.first)).to match(/-1[^"]*metal armor|metal armor[^>]*-1|"Circumstance",-1/)
    end

    it 'rolls the cast Tier\'s Save for each creature caught' do
      get '/encounter/cast_area_rolls', caster_id: @caster[:id], spell: 'Rain of Fire', affected: [@one[:id], @two[:id]]
      expect(last_response.body.scan(/data-roll-id="([^"]+)"/).flatten)
        .to eq(["save-#{@one[:id]}", "save-#{@two[:id]}"])
      expect(last_response.body.scan('Dexterity save').length).to eq(2)
    end

    it 'reads a series named by its key at the Tier sent with it (an Item\'s spell)' do
      get '/encounter/cast_area_rolls', caster_id: @caster[:id], spell: 'Fire', tier: 3, affected: [@one[:id]]
      expect(last_response.body).to include('Dexterity save')
    end
  end

  describe 'POST /encounter/resolve_cast' do
    def resolve(spell, targets:, commit: false, placement: nil, tier: nil)
      post '/encounter/resolve_cast', JSON.generate({
        commit: commit, spell_name: spell, spell: { name: spell, tier: tier, cast_competency: 0 }.compact,
        caster: { id: @caster[:id], dice: 4, speed: 0, successes: 3 }, targets: targets, placement: placement
      }.compact), 'CONTENT_TYPE' => 'application/json'
      expect(last_response.status).to eq(200), last_response.body
      JSON.parse(last_response.body)
    end

    def outcome(body, combatant)
      t = body['targets'].find { |x| x['id'] == combatant[:id] }
      [t['outcome'], t['applied'].find { |e| e['kind'] == 'damage' }&.dig('amount')]
    end

    it 'halves Rain of Fire on a Dexterity save, with no defense to subtract' do
      body = resolve('Rain of Fire', targets: [{ id: @one[:id], save: { successes: 1 } },
                                           { id: @two[:id], save: { successes: 5 } }])
      # Half Mod 9 (attribute 18) + Inherent + 3 Successes.
      expect(outcome(body, @one)).to eq(['failed_save', 17])
      expect(outcome(body, @two)).to eq(['saved_halved', 8])
    end

    it 'leaves Rain of Fire\'s own area on the Map for its duration' do
      body = resolve('Rain of Fire', targets: [], commit: true, placement: { x: 10, y: 10 })
      expect(body['zone']).to include('shape' => 'circle', 'size' => 4)
      zone = Atlas.state.list_zones(map_id: @map_id).first
      expect(zone).to include(shape: 'circle', size: 4)
      expect(zone[:anchor]).to include(x: 10, y: 10)
    end

    it 'resolves a series named by its key at the Tier sent with it (an Item\'s spell)' do
      body = resolve('Fire', tier: 3, targets: [{ id: @one[:id], save: { successes: 5 } }])
      expect(outcome(body, @one)).to eq(['saved_halved', 8])
    end
  end
end
