require 'spec_helper'
require 'rack/test'
require 'json'
require 'cgi'
require 'tmpdir'
require_relative '../../app'

# abilities_design.md → Strike Block (Strangling Vines).
RSpec.describe 'A Spell that strikes by itself', type: :request do
  include Rack::Test::Methods
  def app = Sinatra::Application

  VINES = 'Strangling Vines'.freeze
  POISON = 'Poisonous Vines'.freeze

  let(:tmp) { Dir.mktmpdir('strike') }
  after { FileUtils.remove_entry(tmp) if File.exist?(tmp) }

  def creature(id)
    obj = Object.new
    { id: id.to_s, tier: 2, total_level: 6, trained_skills: [], max_mana: 200, max_hit_points: 80,
      tags: (id.to_s == 'pc1' ? ['player_character'] : []), name: "Creature #{id}",
      granted_abilities: (id.to_s == 'pc1' ? [VINES, POISON].map { |n| { name: n, source: 'class:druid' } } : []) }
      .each { |k, v| obj.define_singleton_method(k) { v } }
    obj.define_singleton_method(:attribute_value) { |_a| 16 }
    obj.define_singleton_method(:ranks_for) { |_k| 6 }
    obj
  end

  before do
    allow_any_instance_of(Sinatra::Application).to receive(:dm_host?).and_return(true)
    allow(Creatures).to receive(:lookup) { |cid| creature(cid) }
    allow_any_instance_of(Sinatra::Application).to receive(:roll_inputs_for)
      .and_return(dice_cap: 8, competency_modifier: ['Competency', 3], skill_modifiers: [])
    Atlas.state = Atlas::State.new({}, data_path: File.join(tmp, 'atlas.json'))
    map = Atlas.state.add_map(name: 'Field', width: 60, height: 60)
    Atlas.state.set_active_map(map)
    Conditions.store = Conditions::Store.new({}, data_path: File.join(tmp, 'c.json'))
    Encounter.state = Encounter::State.new({}, data_path: File.join(tmp, 'e.json'), creature_lookup: ->(id) { creature(id) })
    @caster, @failed, @fumbled, @saved, @far = %w[pc1 a b c far].map { |id| Encounter.state.add_combatant(id) }
    { 'pc1' => 1, 'a' => 30, 'b' => 31, 'c' => 32, 'far' => 55 }.each do |id, x|
      Atlas.state.place_token(map_id: map, creature_id: id, x: x, y: 30, size: 1, label: id)
    end
    held(@far).apply_named_effect('held', source_id: 'test')
    header 'Host', 'localhost'
  end

  def held(who) = Conditions.store.instance_for(who[:creature_id])
  def names(who) = held(who).active_conditions.map { |c| c[:name] }
  def hurt(who) = held(who).state.hp_damage.values.sum
  def entry = Encounter.state.combatant(@caster[:id])[:concentration].first
  def helper = Sinatra::Application.new!
  def spent = Encounter.state.combatant(@caster[:id])[:combat_pool_spent].to_i

  def cast!(spell = VINES)
    post '/encounter/resolve_cast', JSON.generate(
      commit: true, spell_name: spell, spell: { name: spell, cast_competency: 3 },
      caster: { id: @caster[:id], dice: 4, speed: 0, successes: 2 }, placement: { x: 31, y: 30 },
      targets: [[@failed, 0], [@fumbled, -2], [@saved, 6]].map { |c, n| { id: c[:id], save: { successes: n } } }
    ), 'CONTENT_TYPE' => 'application/json'
    expect(last_response.status).to eq(200), last_response.body
  end

  def strike!(who, spell: VINES, commit: true, override: nil)
    post '/encounter/resolve_attack', JSON.generate(
      weapon_type: 'spiritual_weapon', active_spell_name: spell, target_id: who[:id], commit: commit, override: override,
      attacker: { id: @caster[:id], dice: 4, speed: 0, successes: 2 }, defense: { choice: 'none' }
    ), 'CONTENT_TYPE' => 'application/json'
    last_response.status
  end

  def left = helper.send(:spell_strike_targets, @caster[:id], VINES)

  it 'hampers everyone, holds those who fail and pins those who fumble' do
    cast!
    expect(names(@failed)).to contain_exactly('hampered', 'held')
    expect(names(@fumbled)).to contain_exactly('hampered', 'pinned')
    expect(names(@saved)).to eq(['hampered'])
  end

  it 'strikes each held or pinned creature in its Area once a turn, for nothing' do
    cast!
    before = spent
    expect(left).to contain_exactly(@failed[:id], @fumbled[:id])
    expect(strike!(@failed)).to eq(200)
    expect(JSON.parse(last_response.body)['threshold']).to eq(3) # bludgeoning's own
    expect(hurt(@failed)).to be_positive
    expect(spent).to eq(before)
    expect(left).to eq([@fumbled[:id]])
    [@failed, @saved, @far].each { |c| expect(strike!(c)).to eq(422) }
    expect(strike!(@fumbled)).to eq(200)
    expect(left).to eq([])
    Encounter.state.instance_variable_set(:@time_tick, Encounter.state.time_tick.to_i + 1)
    expect(left).to contain_exactly(@failed[:id], @fumbled[:id])
  end

  it 'offers those creatures alone, as a light attack of bludgeoning damage' do
    cast!
    get "/encounter/active_spells_builder?attacker_id=#{@caster[:id]}&strike_spell=#{CGI.escape(VINES)}"
    steps = JSON.parse(CGI.unescapeHTML(last_response.body.match(/data-builder="([^"]*)"/)[1]))['steps']
    options = ->(key) { steps.find { |s| s['key'] == key }['options'].map { |o| o['value'] }.compact.uniq }
    expect(options.call('target')).to contain_exactly(@failed[:id], @fumbled[:id])
    expect(options.call('action').grep(/\d\z/)).to eq(['spiritual_weapon|4'])
    payload = { 'weapon_type' => 'spiritual_weapon', 'active_spell_name' => VINES, 'attacker' => { 'id' => @caster[:id], 'dice' => 4 } }
    helper.send(:enrich_attack_payload!, payload)
    expect(payload['weapon']['damage_types']).to eq(['bludgeoning'])
  end

  it 'causes bleeding at the damage dealt after reductions + twice its Tier' do
    allow_any_instance_of(Encounter::State).to receive(:defender_reduction).and_return(3)
    cast!
    strike!(@failed)
    out = JSON.parse(last_response.body)
    expect(out['damage_math']).to include('passive_dr' => 3)
    expect(out['bleed']).to eq(out['damage'] + (2 * 2))
    expect(held(@failed).state.afflictions.transform_keys(&:to_s)['bleeding'][:potency]).to eq(out['damage'] + 4)
    strike!(@fumbled, override: { damage: 0 })
    expect(held(@fumbled).state.afflictions).to be_empty
  end

  describe 'Poisonous Vines' do
    def venom(who) = held(who).state.afflictions.transform_keys(&:to_s)['sleep_venom']

    it 'inflicts sleep venom at its damage + twice its Tier, adding up' do
      cast!(POISON)
      strike!(@failed, spell: POISON, commit: false)
      damage = (16 / 4) + 3 + 2 + 2 + 2 # Quarter Mod, Competency, Inherent, a held and flat-footed target, net Successes
      expect(JSON.parse(last_response.body)).to include('damage' => damage, 'poison' => damage + (2 * 3))
      expect(venom(@failed)).to be_nil
      strike!(@failed, spell: POISON)
      expect(venom(@failed)[:potency]).to eq(19)
      Encounter.state.instance_variable_set(:@time_tick, Encounter.state.time_tick.to_i + 1)
      strike!(@failed, spell: POISON)
      expect(venom(@failed)[:potency]).to eq(38)
    end

    it 'inflicts less when armor lowers the damage' do
      allow_any_instance_of(Encounter::State).to receive(:defender_reduction).and_return(3)
      cast!(POISON)
      strike!(@failed, spell: POISON)
      expect(venom(@failed)[:potency]).to eq(19 - 3)
    end

    it 'inflicts none on a hit that deals no damage' do
      cast!(POISON)
      strike!(@failed, spell: POISON, override: { damage: 0 })
      expect(venom(@failed)).to be_nil
    end

    it 'deals Wisdom damage, and says so on the Spell' do
      expect(Conditions::Catalog.shared.affliction('sleep_venom')['effect']).to include('attribute' => 'wis', 'severity' => 'minor')
      row = SpellDetail.view(Abilities.lookup('Entangle', axis_index: 3))[:conditions].find { |c| c[:name] == 'Sleep Venom' }
      expect(row[:description]).to eq('Poison. Constitution save every round. Minor Wisdom damage.')
    end
  end

  it 'needs no Concentration: neither damage nor a caster who cannot act ends it' do
    cast!
    Encounter.state.apply_damage(@caster[:id], 10, 'fire', save_resolver: ->(**) { false })
    expect(entry).to include(spell_name: VINES, unbroken: true)
    held(@caster).apply_named_effect('unconscious', source_id: 'test')
    Encounter.state.end_channels_and_casts_of_those_who_cannot_act
    expect(entry).to include(spell_name: VINES)
  end

  it 'frees whom it holds, and leaves the Map, when it is ended' do
    cast!
    post '/encounter/end_active_spell', combatant_id: @caster[:id], spell_name: VINES
    expect([@failed, @fumbled, @saved].flat_map { |c| names(c) }).to eq([])
    expect(Conditions.store.list_zone_effects).to eq([])
  end

  it 'survives being saved and loaded' do
    cast!
    strike!(@failed)
    Encounter.state.persist!
    raw = JSON.parse(File.read(File.join(tmp, 'e.json')))
    Encounter.state = Encounter::State.new(raw, data_path: File.join(tmp, 'e.json'), creature_lookup: ->(id) { creature(id) })
    expect(left).to eq([@fumbled[:id]])
  end

  it 'lays Grasping Weeds for one turn' do
    v = Abilities.lookup('Entangle', axis_index: 0)
    expect(v).to include('name' => 'Grasping Weeds', 'range' => 'Close', 'duration' => '1 turn')
    expect(v['strike']).to be_nil
  end
end
