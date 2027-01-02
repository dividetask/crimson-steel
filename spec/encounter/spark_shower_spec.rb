require 'spec_helper'
require 'rack/test'
require 'json'
require 'tmpdir'
require_relative '../../app'

# spells.yaml → Spark Shower: a burst, and at Tier 3 motes that keep falling.
RSpec.describe 'Spark Shower', type: :request do
  include Rack::Test::Methods
  def app = Sinatra::Application

  let(:tmp) { Dir.mktmpdir('sparks') }
  after { FileUtils.remove_entry(tmp) if File.exist?(tmp) }

  def creature(id)
    Object.new.tap do |o|
      { id: id.to_s, tier: 3, total_level: 10, trained_skills: [], max_mana: 200, max_hit_points: 60,
        tags: [], name: "Creature #{id}", granted_abilities: [] }.each { |k, v| o.define_singleton_method(k) { v } }
      o.define_singleton_method(:attribute_value) { |_a| 18 }
      o.define_singleton_method(:ranks_for) { |_k| 3 }
    end
  end

  before do
    allow_any_instance_of(Sinatra::Application).to receive(:dm_host?).and_return(true)
    allow(Creatures).to receive(:lookup) { |cid| creature(cid) }
    Atlas.state = Atlas::State.new({}, data_path: File.join(tmp, 'atlas.json'))
    map = Atlas.state.add_map(name: 'Field', width: 40, height: 40)
    Atlas.state.set_active_map(map)
    Conditions.store = Conditions::Store.new({}, data_path: File.join(tmp, 'c.json'))
    Encounter.state = Encounter::State.new({}, data_path: File.join(tmp, 'e.json'), creature_lookup: ->(id) { creature(id) },
                                               current_timestamp_fn: -> { { day_index: 0, round_of_day: 10 } }, rounds_per_day: 10_000)
    @caster, @target = %w[s1 s2].map { |id| Encounter.state.add_combatant(id) }
    Atlas.state.place_token(map_id: map, creature_id: 's1', x: 35, y: 35)
    Atlas.state.place_token(map_id: map, creature_id: 's2', x: 10, y: 10)
    header 'Host', 'localhost'
  end

  def cast(spell, save)
    post '/encounter/resolve_cast', JSON.generate(
      commit: true, spell_name: spell, spell: { name: spell, cast_competency: 2, cast_skill: 'arcana' },
      caster: { id: @caster[:id], dice: 6, speed: 0, successes: 4 },
      targets: [{ id: @target[:id], save: { successes: save } }], placement: { x: 10, y: 10 }
    ), 'CONTENT_TYPE' => 'application/json'
    expect(last_response.status).to eq(200), last_response.body
    JSON.parse(last_response.body)['targets'].first['applied']
  end

  def damage(applied) = applied.find { |a| a['kind'] == 'damage' }
  def laid(applied) = applied.select { |a| a['kind'] == 'effect' }.map { |a| a.values_at('name', 'turns') }
  def target_damage = Conditions.store.instance_for('s2').state.hp_damage.values.sum

  # Quarter Mod 4 + Competency 2 + Inherent 3 + Successes.
  { 'Spark Shower' => [0, 'dazzled', 1], 'Shooting Stars' => [1, 'blind', 1],
    'Falling Stars' => [2, 'blind', 3], 'Starfall' => [3, 'blind', 3] }.each do |spell, (tier, condition, turns)|
    it "#{spell} deals radiant damage and leaves its target #{condition} on a failed save" do
      out = cast(spell, 0)
      expect(damage(out)).to include('damage_type' => 'radiant', 'amount' => 4 + 2 + 3 + 4)
      expect(laid(out)).to eq([[condition, turns]])
    end

    it "#{spell} deals half on a made save, and no condition" do
      out = cast(spell, 9)
      expect(damage(out)['amount']).to eq((4 + 2 + 3 + 4) / 2)
      expect(laid(out)).to be_empty
    end
  end

  it 'Falling Stars and Starfall: a save at the end of each turn steps the blindness down' do
    ['Falling Stars', 'Starfall'].each do |spell|
      Conditions.store = Conditions::Store.new({}, data_path: File.join(tmp, "#{spell}.json"))
      cast(spell, 0)
      held = Conditions.store.instance_for('s2')
      %w[blind clouded_vision dazzled].each do |name|
        expect(held.active_effect_names).to eq([name])
        save = held.free_saves(at: 'end of turn')
        expect(save.map { |f| f[:attribute] }).to eq(['dex'])
        held.end_free_save(save.first[:key])
      end
      expect(held.active_effect_names).to be_empty
    end
  end

  it "Starfall: a step the motes add is its own, left alone by the save against the blindness" do
    cast('Starfall', 0)
    held = Conditions.store.instance_for('s2')
    held.end_free_save(held.free_saves.first[:key])
    Encounter.state.add_condition(@target[:id], 'blind', turns: 1)
    held.end_free_save(held.free_saves.first[:key])
    expect(held.active_effect_names).to contain_exactly('blind', 'dazzled')
    held.end_turn
    expect(held.active_effect_names).to eq(['dazzled'])
  end

  it 'only Starfall stays, and hurts who starts its turn in it' do
    cast('Falling Stars', 0)
    expect(Conditions.store.list_zone_effects).to be_empty
    cast('Starfall', 0)
    before = target_damage
    Encounter.state.begin_turn_for(@target[:id])
    expect(target_damage - before).to eq(4 + 2 + 3)
  end
end
