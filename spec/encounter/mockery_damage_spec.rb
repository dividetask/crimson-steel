require 'spec_helper'
require 'rack/test'
require 'json'
require 'tmpdir'
require_relative '../../app'

# Mockery's damage: the casting Skill's total bonus (damage_bonus: skill_total).
# Petty Mockery adds Quarter Charisma and 2 per Ace; Biting Words adds Half Charisma, Tier and
# Successes (abilities_design.md → damage_bonus, damage_successes).
RSpec.describe 'Mockery damage', type: :request do
  include Rack::Test::Methods
  def app = Sinatra::Application

  let(:tmp) { Dir.mktmpdir('mockery') }
  after { FileUtils.remove_entry(tmp) if File.exist?(tmp) }

  def creature
    obj = Object.new
    obj.define_singleton_method(:tier) { 1 }
    obj.define_singleton_method(:attribute_value) { |_a| 14 }
    obj.define_singleton_method(:ranks_for) { |_k| 4 }
    obj.define_singleton_method(:trained_skills) { ['perform_percussion'] }
    obj.define_singleton_method(:max_mana) { 20 }
    obj.define_singleton_method(:max_hit_points) { 60 }
    obj.define_singleton_method(:tags) { [] }
    obj.define_singleton_method(:name) { 'Bard' }
    obj
  end

  before do
    allow_any_instance_of(Sinatra::Application).to receive(:dm_host?).and_return(true)
    allow(Creatures).to receive(:lookup) { |_id| creature }
    allow_any_instance_of(Sinatra::Application).to receive(:roll_inputs_for)
      .and_return(dice_cap: 6, competency_modifier: ['Competency', 3], skill_modifiers: [['Magic drums', 2]])
    Atlas.state = Atlas::State.new({}, data_path: File.join(tmp, 'atlas.json'))
    Conditions.store = Conditions::Store.new({}, data_path: File.join(tmp, 'conditions.json'))
    cond = Conditions::Instance.new
    Encounter.state = Encounter::State.new(
      {}, data_path: File.join(tmp, 'encounter.json'),
      creature_lookup: ->(_id) { creature }, conditions_for: ->(_id) { cond }
    )
    @caster = Encounter.state.add_combatant('1')
    @target = Encounter.state.add_combatant('2')
  end

  def damage_of(spell_name, aces: 0, save: 0)
    header 'Host', 'localhost'
    post '/encounter/resolve_cast', JSON.generate(
      commit: false, spell_name: spell_name, spell: { name: spell_name, cast_skill: 'perform_percussion' },
      caster: { id: @caster[:id], dice: 4, speed: 0, successes: 3, aces: aces },
      targets: [{ id: @target[:id], save: { successes: save } }]
    ), 'CONTENT_TYPE' => 'application/json', 'REMOTE_ADDR' => '127.0.0.1'
    expect(last_response.status).to eq(200), last_response.body
    target = JSON.parse(last_response.body)['targets'].first
    (target['applied'].find { |e| e['kind'] == 'damage' } || {})['amount']
  end

  it 'deals Quarter Charisma + the total bonus for Petty Mockery, plus 2 per Ace' do
    expect(damage_of('Petty Mockery')).to eq(8)          # 3 + 5, Successes add nothing
    expect(damage_of('Petty Mockery', aces: 1)).to eq(10)
  end

  it 'deals Half Charisma + total bonus + Tier + Successes for Biting Words' do
    expect(damage_of('Biting Words')).to eq(16)          # 7 + 5 + 1 + 3
  end

  it 'lays the next step of the ladder by Tier, and flustered on a made Save at Tier 3' do
    laid = lambda do |spell, save|
      post '/encounter/resolve_cast', JSON.generate(
        commit: false, spell_name: spell, spell: { name: spell, cast_skill: 'perform_percussion' },
        caster: { id: @caster[:id], dice: 4, speed: 0, successes: 3 }, targets: [{ id: @target[:id], save: { successes: save } }]
      ), 'CONTENT_TYPE' => 'application/json', 'REMOTE_ADDR' => '127.0.0.1'
      JSON.parse(last_response.body)['targets'].first['applied'].filter_map { |e| e['name'] }
    end
    allow_any_instance_of(Sinatra::Application).to receive(:foes_of) { |_app, _caster, ids| ids }
    header 'Host', 'localhost'
    expect(['Petty Mockery', 'Biting Words', 'Cutting Words', 'Scathing Satire'].map { |s| laid.(s, 0) })
      .to eq([['flustered'], ['flustered'], ['rattled'], ['humiliated']])
    expect(laid.('Scathing Satire', 9)).to eq(['flustered'])
    expect(laid.('Cutting Words', 9)).to eq([])
  end

  it 'halves on a made Save' do
    expect(damage_of('Biting Words', save: 5)).to eq(8)
  end
end
