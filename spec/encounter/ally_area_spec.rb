require 'spec_helper'
require 'rack/test'
require 'json'
require 'cgi'
require 'tmpdir'
require_relative '../../app'

# encounter_design.md → A blessing around its caster.
RSpec.describe 'Spells on an area instead of 2 or 4 targets', type: :request do
  include Rack::Test::Methods
  def app = Sinatra::Application

  let(:tmp) { Dir.mktmpdir('ally-area') }
  after { FileUtils.remove_entry(tmp) if File.exist?(tmp) }

  SPELLS_ON_AREAS = ['Proper Might', 'Greater Might', 'Simple Resistance', 'Improved Resistance', 'Magic Vestments',
                     'Standard Divine Favor', 'Standard Command', 'Wrath of Kali Ma', 'Grand Rending Chord', 'Steady Rending Chord', 'Lesser Rending Chord',
                     'Mass Guarded Sight', 'Mass Paralyze', 'Rapid Escape', 'Wind Runners', 'Mass Climb', 'Enhance Arsenal'].freeze

  def creature(id)
    id = id.to_s
    obj = Object.new
    { id: id, tier: 5, total_level: 20, trained_skills: [], max_mana: 200, max_hit_points: 60,
      tags: (id.start_with?('pc') ? ['player_character'] : []), name: "Creature #{id}",
      granted_abilities: (id == 'pc1' ? SPELLS_ON_AREAS.map { |n| { name: n, source: 'class:sorcerer' } } : []) }
      .each { |k, v| obj.define_singleton_method(k) { v } }
    obj.define_singleton_method(:attribute_value) { |_a| 18 }
    obj.define_singleton_method(:ranks_for) { |_k| 6 }
    obj
  end

  before do
    allow_any_instance_of(Sinatra::Application).to receive(:dm_host?).and_return(true)
    allow(Creatures).to receive(:lookup) { |cid| creature(cid) }
    Atlas.state = Atlas::State.new({}, data_path: File.join(tmp, 'atlas.json'))
    @map_id = Atlas.state.add_map(name: 'Field', width: 40, height: 40)
    Atlas.state.set_active_map(@map_id)
    Conditions.store = Conditions::Store.new({}, data_path: File.join(tmp, 'c.json'))
    Encounter.state = Encounter::State.new({}, data_path: File.join(tmp, 'e.json'),
                                               creature_lookup: ->(id) { creature(id) })
    # The caster, an ally 10 feet off, one 20 feet off, one 30 feet off, and a foe beside it.
    @caster, @near, @far, @out, @foe = %w[pc1 pc2 pc3 pc4 orc].map { |id| Encounter.state.add_combatant(id) }
    header 'Host', 'localhost'
  end

  def place_tokens
    { @caster => 10, @near => 12, @far => 14, @out => 16, @foe => 9 }.each do |c, x|
      Atlas.state.place_token(map_id: @map_id, creature_id: c[:creature_id], x: x, y: 10)
    end
  end

  def resolve(spell, targets: [{ id: @caster[:id] }], placement: nil, item: nil, commit: true)
    post '/encounter/resolve_cast', JSON.generate({
      commit: commit, spell_name: spell, spell: { name: spell, cast_competency: 0 }, item: item,
      caster: { id: @caster[:id], dice: 4, speed: 0, successes: 3 }, targets: targets, placement: placement
    }.compact), 'CONTENT_TYPE' => 'application/json'
    expect(last_response.status).to eq(200), last_response.body
    JSON.parse(last_response.body)
  end

  def ids(body) = body['targets'].map { |t| t['id'] }
  def modifiers(who, key) = Conditions.store.instance_for(who[:creature_id]).get_modifiers(key, current_round: 0)

  def blob
    get "/encounter/cast_builder?caster_id=#{@caster[:id]}"
    JSON.parse(CGI.unescapeHTML(last_response.body.match(/data-builder="([^"]*)"/)[1]))
  end

  def targets_offered(spell) = blob['steps'].find { |s| s['key'] == 'target' }['options_map'][spell]

  describe 'a blessing around its caster' do
    it 'is on the caster and every ally within 10 feet at Tier 2, never a foe' do
      place_tokens
      expect(ids(resolve('Proper Might'))).to contain_exactly(@caster[:id], @near[:id])
      expect(modifiers(@near, 'str')).to eq([['Guidance', 4]])
      expect(modifiers(@foe, 'str')).to eq([])
    end

    it 'reaches 20 feet at Tier 3' do
      place_tokens
      expect(ids(resolve('Greater Might'))).to contain_exactly(@caster[:id], @near[:id], @far[:id])
      expect(ids(resolve('Improved Resistance'))).to contain_exactly(@caster[:id], @near[:id], @far[:id])
    end

    it 'holds for Resistance, Magic Vestments and Divine Favor alike, and leaves no Zone' do
      place_tokens
      ['Simple Resistance', 'Magic Vestments', 'Standard Divine Favor'].each do |spell|
        expect(ids(resolve(spell))).to contain_exactly(@caster[:id], @near[:id]), spell
      end
      expect(Atlas.state.list_zones(map_id: @map_id)).to be_empty
    end

    it 'gives every ally\'s weapons +3 Guidance with Enhance Arsenal' do
      place_tokens
      expect(ids(resolve('Enhance Arsenal'))).to contain_exactly(@caster[:id], @near[:id])
      expect(modifiers(@near, 'weapon_guidance')).to eq([['Guidance', 3]])
      expect(modifiers(@foe, 'weapon_guidance')).to eq([])
    end

    it 'holds for Mass Guarded Sight' do
      place_tokens
      expect(ids(resolve('Mass Guarded Sight'))).to contain_exactly(@caster[:id], @near[:id])
      expect(Atlas.state.list_zones(map_id: @map_id)).to be_empty
    end

    it 'reaches every ally in Close range for Wind Runners, by its caster\'s ranks' do
      place_tokens
      ranks = 6
      allow(Proficiencies).to receive(:effective_ranks) { ranks }
      expect(ids(resolve('Rapid Escape'))).to contain_exactly(@caster[:id], @near[:id])
      expect(ids(resolve('Wind Runners'))).to contain_exactly(@caster[:id], @near[:id], @far[:id], @out[:id])
      expect(modifiers(@out, 'speed')).to eq([['Guidance', 40]])
      expect(modifiers(@foe, 'speed')).to eq([])
      ranks = 3 # Close is 20 feet
      expect(ids(resolve('Wind Runners'))).to contain_exactly(@caster[:id], @near[:id], @far[:id])
    end

    it 'gives Mass Climb\'s bonus to climbing alone, for its duration' do
      place_tokens
      expect(ids(resolve('Mass Climb'))).to contain_exactly(@caster[:id], @near[:id], @far[:id], @out[:id])
      expect(modifiers(@out, 'climbing')).to eq([['Guidance', 6]])
      expect(modifiers(@out, 'athletics')).to eq([])
    end

    it 'is offered on the caster, without asking' do
      expect(targets_offered('Proper Might')).to match([include('value' => @caster[:id], 'auto' => true)])
    end

    it 'is on the caster alone when it has no Token on the Map' do
      expect(ids(resolve('Proper Might'))).to eq([@caster[:id]])
    end

    it 'as an Oil is on the creature it is rubbed on' do
      place_tokens
      body = resolve('Magic Vestments', targets: [{ id: @far[:id] }], commit: false,
                                        item: { form: 'oil', tier: 2, item_type: 'Oil', ref: 0 })
      expect(ids(body)).to eq([@far[:id]])
    end
  end

  describe 'the Spells against foes' do
    it 'Grand Rending Chord asks no Save of an ally it catches; Mass Paralyze catches both' do
      get "/encounter/cast_area_rolls?caster_id=#{@caster[:id]}&spell=Grand+Rending+Chord&affected[]=#{@near[:id]}&affected[]=#{@foe[:id]}"
      expect(last_response.body).to include("save-#{@foe[:id]}")
      expect(last_response.body).not_to include("save-#{@near[:id]}")

      hit = [@near, @foe].map { |c| { id: c[:id], save: { successes: 0 } } }
      body = resolve('Mass Paralyze', targets: hit, placement: { x: 10, y: 10 })
      expect(ids(body)).to contain_exactly(@near[:id], @foe[:id])
      body['targets'].each { |x| expect(x['applied'].map { |e| e['name'] }).to include('paralyzed') }
    end

    it 'Mass Paralyze distracts a foe that makes its save' do
      body = resolve('Mass Paralyze', targets: [{ id: @foe[:id], save: { successes: 6 } }], placement: { x: 10, y: 10 })
      expect(body['targets'].first['applied'].map { |e| e['name'] }).to eq(['distracted'])
    end

    it 'are placed on the Map' do
      expect(targets_offered('Standard Command').first['place']).to eq('shape' => 'square', 'size' => 2, 'save' => true)
      ['Wrath of Kali Ma', 'Grand Rending Chord'].each do |spell|
        expect(targets_offered(spell).first['place']).to eq('shape' => 'circle', 'size' => 4, 'save' => true)
      end
    end

    it 'lay their Conditions on every creature that fails' do
      hit = [@near, @foe].map { |c| { id: c[:id], save: { successes: 0 } } }
      { 'Standard Command' => 'compelled', 'Wrath of Kali Ma' => 'paralyzed' }.each do |spell, condition|
        resolve(spell, targets: hit, placement: { x: 10, y: 10 })['targets'].each do |t|
          expect(t['applied'].map { |e| e['name'] }).to include(condition)
        end
      end
    end

    it 'Grand Rending Chord halves its slashing damage on a save, and leaves no Zone' do
      full, half = [0, 6].map do |successes|
        body = resolve('Grand Rending Chord', placement: { x: 10, y: 10 }, commit: false,
                                              targets: [{ id: @near[:id], save: { successes: 0 } }, { id: @foe[:id], save: { successes: successes } }])
        expect(body['targets'].map { |t| t['id'] }).to eq([@foe[:id]])
        body['targets'].first['applied'].find { |e| e['kind'] == 'damage' }['amount']
      end
      resolve('Grand Rending Chord', placement: { x: 10, y: 10 }, targets: [{ id: @foe[:id], save: { successes: 0 } }])
      expect(full).to be > 0
      expect(half).to eq(full / 2)
      expect(Atlas.state.list_zones(map_id: @map_id)).to be_empty
    end

    it "Rending Chord's slashing damage bleeds at the damage dealt + twice the Tier" do
      allow_any_instance_of(Encounter::State).to receive(:defender_reduction).and_return(2)
      hit = { targets: [{ id: @foe[:id], save: { successes: 0 } }], placement: { x: 10, y: 10 } }
      { 'Grand Rending Chord' => [6, 'deafened'], 'Steady Rending Chord' => [4, 'ringing_ears'] }.each do |spell, (twice, hearing)|
        [false, true].each do |commit|
          applied = resolve(spell, **hit, commit: commit)['targets'].first['applied']
          dealt = applied.find { |e| e['kind'] == 'damage' }['amount']
          expect(applied).to include(include('kind' => 'affliction', 'name' => 'bleeding', 'amount' => dealt + twice))
          expect(applied.map { |e| e['name'] }).to include(hearing)
          # Threshold 5 + Damage Resilience 5: the first 10 are minor.
          expect(applied.find { |e| e['kind'] == 'damage' }['severity_map']['minor']).to eq([dealt, 10].min)
        end
      end
      expect(Conditions.store.instance_for('orc').state.afflictions.keys.map(&:to_s)).to eq(['bleeding'])
    end

    it 'Rending Chord is over once cast, and bleeds nobody it does not hurt' do
      allow_any_instance_of(Encounter::State).to receive(:defender_reduction).and_return(99)
      body = resolve('Lesser Rending Chord', targets: [{ id: @foe[:id], defense: { choice: 'none' } }])
      expect(body['targets'].first['applied'].map { |e| e['kind'] }).not_to include('affliction')
      expect(body['sustain']).to be_nil
    end
  end
end
