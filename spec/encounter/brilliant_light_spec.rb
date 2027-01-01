require 'spec_helper'
require 'rack/test'
require 'json'
require 'tmpdir'
require_relative '../../app'

# spells.yaml → Light and Darkness, Tier 3: an Area that hurts whoever starts a
# turn in it but its caster, for a quarter mod + Tier + Competency.
RSpec.describe 'Brilliant Light and Pitch Darkness', type: :request do
  include Rack::Test::Methods
  def app = Sinatra::Application

  let(:tmp) { Dir.mktmpdir('light') }
  after { FileUtils.remove_entry(tmp) if File.exist?(tmp) }

  def creature(id)
    race = id.to_s == 'b3' ? 'banshee' : 'human'
    Object.new.tap do |o|
      { id: id.to_s, race: race, tier: 3, total_level: 10, trained_skills: [], max_mana: 200, max_hit_points: 60,
        tags: [], name: "Creature #{id}", granted_abilities: [] }.each { |k, v| o.define_singleton_method(k) { v } }
      # Casting stat 20 for Arcana's attribute alone: a quarter is 5, not 2.
      o.define_singleton_method(:attribute_value) { |a| a.to_sym == Proficiencies.attribute_for('arcana') ? 20 : 8 }
      o.define_singleton_method(:ranks_for) { |_k| 3 }
    end
  end

  before do
    allow_any_instance_of(Sinatra::Application).to receive(:dm_host?).and_return(true)
    allow(Creatures).to receive(:lookup) { |cid| creature(cid) }
    Atlas.state = Atlas::State.new({}, data_path: File.join(tmp, 'atlas.json'))
    map = Atlas.state.add_map(name: 'Field', width: 60, height: 60)
    Atlas.state.set_active_map(map)
    Conditions.store = Conditions::Store.new({}, data_path: File.join(tmp, 'c.json'))
    Encounter.state = Encounter::State.new({}, data_path: File.join(tmp, 'e.json'), creature_lookup: ->(id) { creature(id) },
                                               current_timestamp_fn: -> { { day_index: 0, round_of_day: 10 } }, rounds_per_day: 10_000)
    @caster, @human, @banshee, @far = %w[b1 b2 b3 b4].map { |id| Encounter.state.add_combatant(id) }
    { 'b1' => 20, 'b2' => 22, 'b3' => 25, 'b4' => 40 }.each { |id, x| Atlas.state.place_token(map_id: map, creature_id: id, x: x, y: 20) }
    header 'Host', 'localhost'
  end

  def cast(spell)
    post '/encounter/resolve_cast', JSON.generate(
      commit: true, spell_name: spell, spell: { name: spell, cast_competency: 2, cast_skill: 'arcana' },
      caster: { id: @caster[:id], dice: 0, speed: 0, successes: 0 }, targets: [], placement: { x: 20, y: 20 }
    ), 'CONTENT_TYPE' => 'application/json'
    expect(last_response.status).to eq(200), last_response.body
  end

  def turn_damage(combatant)
    Encounter.state.begin_turn_for(combatant[:id])
    Encounter.state.turn_start(combatant[:id]).map { |t| t.values_at(:damage_type, :amount) }
  end

  it 'Brilliant Light burns all in it but its caster, the undead twice over' do
    cast('Brilliant Light')
    expect(Conditions.store.instance_for('b2').state.hp_damage.values.sum).to eq(0)
    expect(turn_damage(@human)).to eq([['radiant', 5 + 3 + 2]])
    expect(turn_damage(@banshee)).to eq([['radiant', 20]])
    expect(turn_damage(@caster)).to be_empty
    expect(turn_damage(@far)).to be_empty
  end

  it 'Pitch Darkness deals emotional damage, the same to the undead' do
    cast('Pitch Darkness')
    expect(turn_damage(@human)).to eq([['emotional', 10]])
    expect(turn_damage(@banshee)).to eq([['emotional', 10]])
    expect(turn_damage(@caster)).to be_empty
  end

  it 'lower Tiers leave no Area, and each series names the descriptor it dispels' do
    cast('Greater Light')
    expect(Conditions.store.list_zone_effects).to be_empty
    light, dark = %w[Light Darkness].map { |n| SpellDetail.view(Abilities.lookup(n, axis_index: 1)) }
    expect(light[:school]).to eq('Resonance (amplification) [light]')
    expect(dark[:school]).to eq('Resonance (dampening) [darkness]')
    expect(light[:conditions].map { |x| x[:name] }).to include('Light Level', 'Darkness Descriptor')
    expect(dark[:conditions].map { |x| x[:name] }).to include('Light Level', 'Light Descriptor')
  end
end
