require 'spec_helper'
require 'rack/test'
require 'json'
require 'cgi'
require 'tmpdir'
require_relative '../../app'

# abilities_design.md → Slay Block (Death Knell).
RSpec.describe 'A Spell that slays', type: :request do
  include Rack::Test::Methods
  def app = Sinatra::Application

  let(:tmp) { Dir.mktmpdir('slay') }
  after { FileUtils.remove_entry(tmp) if File.exist?(tmp) }

  SLAYERS = ['Death Rattle', 'Death Knell', 'Death Toll', 'Death Harvest'].freeze
  TIERS = { 'pc1' => 5, 'low' => 1, 'mid' => 2, 'high' => 3, 'well' => 3 }.freeze

  def creature(id)
    id = id.to_s
    obj = Object.new
    { id: id, tier: TIERS[id], total_level: 20, trained_skills: [], max_mana: 200, max_hit_points: 60,
      tags: (id == 'pc1' ? ['player_character'] : []), name: "Creature #{id}",
      granted_abilities: (id == 'pc1' ? SLAYERS.map { |n| { name: n, source: 'class:sorcerer' } } : []) }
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
    Encounter.state = Encounter::State.new({}, data_path: File.join(tmp, 'e.json'), creature_lookup: ->(id) { creature(id) })
    @caster, @low, @mid, @high, @well = %w[pc1 low mid high well].map { |id| Encounter.state.add_combatant(id) }
    [@low, @mid, @high].each { |c| held(c).apply_named_effect('paralyzed', source_id: 'test') }
    held(@caster).apply_hit_point_damage(minor: 20, moderate: 10)
    header 'Host', 'localhost'
  end

  def held(who) = Conditions.store.instance_for(who[:creature_id])
  def dead?(who) = Encounter.state.creature_dead?(who[:id])
  def dying!(who) = held(who).apply_hit_point_damage(major: 60)
  def hurt = held(@caster).state.hp_damage.transform_keys(&:to_s).slice('minor', 'moderate')
  def morale = held(@caster).get_modifiers('attack_checks')

  def resolve(spell, targets, placement: nil)
    post '/encounter/resolve_cast', JSON.generate({
      commit: true, spell_name: spell, spell: { name: spell, cast_competency: 0 },
      caster: { id: @caster[:id], dice: 4, speed: 0, successes: 3 }, targets: targets, placement: placement
    }.compact), 'CONTENT_TYPE' => 'application/json'
    expect(last_response.status).to eq(200), last_response.body
    JSON.parse(last_response.body)
  end

  def fails(who) = { id: who[:id], save: { successes: 0 } }
  def saves(who) = { id: who[:id], save: { successes: 6 } }

  def steps
    get "/encounter/cast_builder?caster_id=#{@caster[:id]}"
    JSON.parse(CGI.unescapeHTML(last_response.body.match(/data-builder="([^"]*)"/)[1]))['steps']
  end

  it 'kills a helpless creature that fails its Save, and heals its caster as Heal does, with no toxicity' do
    held(@low).apply_temporary_hit_points(amount: 50, source_id: 'ward')
    resolve('Death Knell', [fails(@low)])
    expect(dead?(@low)).to be(true)
    expect(hurt).to eq('minor' => 16, 'moderate' => 8)
    expect(held(@caster).state.magic_toxicity.to_i).to eq(0)
  end

  it 'does nothing on a made Save' do
    resolve('Death Knell', [saves(@low)])
    expect(dead?(@low)).to be(false)
    expect(hurt).to eq('minor' => 20, 'moderate' => 10)
  end

  it 'gives a dying creature no Save' do
    dying!(@low)
    resolve('Death Knell', [saves(@low)])
    expect(dead?(@low)).to be(true)
    option = steps.find { |s| s['key'] == 'defense' }['options_map']
    expect(option["#{@mid[:id]}|Death Knell"].map { |o| o['value'] }).to all(start_with('save:cha'))
  end

  it 'offers only the creatures it works on' do
    dying!(@low)
    targets = steps.find { |s| s['key'] == 'target' }['options_map']
    expect(targets['Death Knell'].map { |o| o['value'].to_i }).to contain_exactly(@low[:id], @mid[:id], @high[:id])
    expect(targets['Death Rattle'].map { |o| o['value'].to_i }).to contain_exactly(@low[:id])
    defense = steps.find { |s| s['key'] == 'defense' }['options_map']["#{@low[:id]}|Death Knell"]
    expect(defense.map { |o| o['label'] }).to eq(['No save (dying)'])
    resolve('Death Knell', [fails(@well)])
    expect(dead?(@well)).to be(false)
  end

  it 'Death Rattle kills the dying and heals 2 minor damage' do
    dying!(@low)
    resolve('Death Rattle', [{ id: @low[:id] }])
    expect(dead?(@low)).to be(true)
    expect(hurt).to eq('minor' => 18, 'moderate' => 10)
  end

  it 'Death Toll gives its caster nothing for a creature under its Tier' do
    resolve('Death Toll', [fails(@low)])
    expect(dead?(@low)).to be(true)
    expect([hurt, morale]).to eq([{ 'minor' => 20, 'moderate' => 10 }, []])
    resolve('Death Toll', [fails(@mid)])
    expect([hurt, morale]).to eq([{ 'minor' => 12, 'moderate' => 6 }, [['Morale', 2]]])
  end

  it 'Death Harvest kills the dying in its Area too, heals once and leaves no Zone' do
    { @caster => 1, @low => 10, @mid => 11, @high => 12, @well => 9 }.each do |c, x|
      Atlas.state.place_token(map_id: @map_id, creature_id: c[:creature_id], x: x, y: 10)
    end
    dying!(@mid)
    get "/encounter/cast_area_rolls?caster_id=#{@caster[:id]}&spell=Death+Harvest&" +
        [@low, @mid, @high, @well].map { |c| "affected[]=#{c[:id]}" }.join('&')
    expect(last_response.body.scan(/save-(\d+)/).flatten.map(&:to_i).uniq).to contain_exactly(@low[:id], @high[:id])

    resolve('Death Harvest', [saves(@low), fails(@high)], placement: { x: 11, y: 10 })
    expect([@low, @mid, @high, @well].map { |c| dead?(c) }).to eq([false, true, true, false])
    expect(hurt).to eq('minor' => 4, 'moderate' => 2)
    expect(morale).to eq([['Morale', 3]])
    expect(Atlas.state.list_zones(map_id: @map_id)).to be_empty
  end
end
