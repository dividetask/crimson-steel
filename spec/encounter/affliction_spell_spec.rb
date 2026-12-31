require 'spec_helper'
require 'rack/test'
require 'json'
require 'cgi'
require 'tmpdir'
require_relative '../../app'

# abilities_design.md → Affliction Spells; encounter_design.md → Afflicting Areas.
RSpec.describe 'A Spell that inflicts an Affliction', type: :request do
  include Rack::Test::Methods
  def app = Sinatra::Application

  let(:tmp) { Dir.mktmpdir('linger') }
  after { FileUtils.remove_entry(tmp) if File.exist?(tmp) }

  def creature(id)
    id = id.to_s
    obj = Object.new
    obj.define_singleton_method(:id) { id }
    obj.define_singleton_method(:tier) { 3 }
    obj.define_singleton_method(:total_level) { 20 }
    obj.define_singleton_method(:attribute_value) { |_a| 18 }
    obj.define_singleton_method(:ranks_for) { |_k| 3 }
    obj.define_singleton_method(:trained_skills) { [] }
    obj.define_singleton_method(:max_mana) { 200 }
    obj.define_singleton_method(:max_hit_points) { 60 }
    obj.define_singleton_method(:tags) { [] }
    obj.define_singleton_method(:name) { "Creature #{id}" }
    obj.define_singleton_method(:granted_abilities) do
      id == 'l1' ? ['Poisonous Vapors', 'Poisonous Cloud', 'Deadly Cloud'].map { |n| { name: n, source: 'class:sorcerer' } } : []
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
    @round = 10
    Encounter.state = Encounter::State.new({}, data_path: File.join(tmp, 'e.json'),
                                               creature_lookup: ->(id) { creature(id) },
                                               current_timestamp_fn: -> { { day_index: 0, round_of_day: @round } },
                                               rounds_per_day: 10_000)
    @caster, @inside, @outside, @giant = %w[l1 l2 l3 l4].map { |id| Encounter.state.add_combatant(id) }
    # The area is cast on (10, 10): a 20-foot radius, 4 squares.
    Atlas.state.place_token(map_id: @map_id, creature_id: 'l1', x: 25, y: 25)
    Atlas.state.place_token(map_id: @map_id, creature_id: 'l2', x: 10, y: 10)
    Atlas.state.place_token(map_id: @map_id, creature_id: 'l3', x: 13, y: 13) # inside its square, outside its circle
    Atlas.state.place_token(map_id: @map_id, creature_id: 'l4', x: 9, y: 9)
    header 'Host', 'localhost'
  end

  def cast(spell, caught, at: nil, commit: true, successes: 5)
    post '/encounter/resolve_cast', JSON.generate({
      commit: commit, spell_name: spell, spell: { name: spell, cast_competency: 2, cast_skill: 'arcana' },
      caster: { id: @caster[:id], dice: 6, speed: 0, successes: successes },
      targets: caught.map { |c| { id: c[:id] } }, placement: at
    }.compact), 'CONTENT_TYPE' => 'application/json'
    expect(last_response.status).to eq(200), last_response.body
    JSON.parse(last_response.body)
  end

  def poison(c) = Conditions.store.instance_for(c[:creature_id]).state.afflictions.transform_keys(&:to_s)['choking_death']
  def potency(c) = poison(c)&.fetch(:potency)

  # Attribute 18: Quarter Mod 4. Inherent 3, Competency 2, and twice the Spell's Tier.
  describe 'Poisonous Vapors' do
    let(:base) { (2 * 1) + 2 + 3 + 4 }

    it 'gives every bonus, Quarter Mod and the Successes' do
      out = cast('Poisonous Vapors', [@inside])
      expect(out['targets'].first).to include('outcome' => 'afflicted')
      expect(potency(@inside)).to eq(base + 5)
      expect(poison(@inside)[:inflicting_tier]).to eq(3)
    end

    it 'gives no less than its bonuses on a cast below zero' do
      cast('Poisonous Vapors', [@inside], successes: -2)
      expect(potency(@inside)).to eq(base)
    end

    it 'previews the potency and inflicts nothing' do
      out = cast('Poisonous Vapors', [@inside], commit: false)
      expect(out['targets'].first['applied']).to eq([{ 'kind' => 'affliction', 'name' => 'choking_death', 'amount' => base + 5 }])
      expect(poison(@inside)).to be_nil
    end
  end

  describe 'Poisonous Cloud' do
    let(:base) { (2 * 2) + 2 + 3 + 4 }
    let(:at) { { x: 10, y: 10 } }

    before do
      Atlas.state.place_token(map_id: @map_id, creature_id: 'l2', x: 9, y: 9)
      cast('Poisonous Cloud', [@giant], at: at)
    end

    it 'gives nothing until the creature starts its turn in the cloud' do
      expect(poison(@giant)).to be_nil
      Encounter.state.begin_turn_for(@giant[:id])
      expect(potency(@giant)).to eq(base + 5)
      expect(Encounter.state.turn_start(@giant[:id])).to contain_exactly(include(spell: 'Poisonous Cloud', affliction: 'choking_death', amount: base + 5))
    end

    it 'adds a dose without Successes on each later turn' do
      2.times { Encounter.state.begin_turn_for(@giant[:id]) }
      expect(potency(@giant)).to eq((base + 5) + base)
    end

    it 'makes the first save of the poison on the turn after the first dose' do
      Encounter.state.start_combat
      Encounter.state.set_acting_combatant(@giant[:id])
      Encounter.state.begin_turn_for(@giant[:id])
      round = Encounter.state.current_round
      expect(poison(@giant)[:next_resolution_round]).to eq(round + 1)
    end

    it 'spares who is outside, and doses who walks in without the cast' do
      Encounter.state.begin_turn_for(@outside[:id])
      expect(poison(@outside)).to be_nil
      token = Atlas.state.list_tokens(map_id: @map_id).find { |t| t[:creature_id] == 'l3' }
      Atlas.state.move_token(token[:id], 9, 9)
      Encounter.state.begin_turn_for(@outside[:id])
      expect(potency(@outside)).to eq(base)
    end

    it 'is named on the turn panel' do
      Encounter.state.start_combat
      Encounter.state.set_phase('combat')
      Encounter.state.set_acting_combatant(@giant[:id])
      Encounter.state.begin_turn_for(@giant[:id])
      # These stand-in creatures have no sheet and no save rows for the page to draw.
      allow(CreatureSheet).to receive(:build).and_return(nil)
      Conditions.store.instance_for('l4').state.afflictions.clear
      get '/encounter'
      expect(last_response.body).to include("Started the turn in Poisonous Cloud: choking death #{base + 5}")
    end
  end

  # No Save is asked for, yet the cast is rolled and names whom it catches.
  describe 'in the builder' do
    before { allow_any_instance_of(Sinatra::Application).to receive(:roll_inputs_for).and_return(dice_cap: 6, competency_modifier: nil) }

    let(:blob) do
      get "/encounter/cast_builder?caster_id=#{@caster[:id]}"
      JSON.parse(CGI.unescapeHTML(last_response.body.match(/data-builder="([^"]*)"/)[1]))
    end
    let(:builder) { ServerBuilder.new(blob) }

    def cast_with(spell)
      expect(builder.pick('spell', spell)).to be(true)
      dice = builder.step('dice')['options_map'][spell].find { |o| o['kind'] != 'info' && !o['disabled'] }
      expect(builder.pick('dice', dice['value'])).to be(true)
      expect(builder.no_roll).to be(false)
    end
    def key_of(name) = blob['steps'].first['options'].map { |o| o['value'].to_s }.find { |v| v.include?(name) }

    it 'rolls Poisonous Vapors against its target alone' do
      cast_with(key_of('Poisonous Vapors'))
      expect(builder.pick('target', @inside[:id])).to be(true)
      expect(builder.active_step.to_h['key']).not_to eq('defense')
    end

    it 'catches creatures in the cloud without a Save' do
      cast_with(key_of('Poisonous Cloud'))
      builder.area_candidates = [@inside, @giant].map { |c| { 'value' => c[:id], 'label' => 'x' } }
      expect(builder.pick('target', @giant[:id])).to be(true)
      builder.pick('target', ServerBuilder::DONE)
      get '/encounter/cast_area_rolls', { caster_id: @caster[:id], spell: builder.fetch['spell'], tier: builder.fetch['tier'], affected: [@giant[:id]] }
      expect(last_response.body.strip).to eq('')
      builder.fulfil!([])
      expect(builder.detail({})).to include('caught' => [@giant[:id]])
      expect(builder.in_play.map { |r| r['id'] }).to eq(['caster'])
    end
  end

  it 'is learned by Clerics of Plague, not of other domains, and not by Druids' do
    v = Abilities.catalog.ability('Deadly Cloud')
    expect(v).to include('advanced' => true, 'domains' => ['Plague'], 'skills' => ['arcana'])
  end

  it 'shows what choking death does' do
    row = SpellDetail.view(Abilities.lookup('Deadly Cloud', axis_index: 3))[:conditions].find { |c| c[:name] == 'Choking Death' }
    expect(row[:description]).to eq('Poison. Constitution save every round. Minor Constitution damage.')
  end
end
