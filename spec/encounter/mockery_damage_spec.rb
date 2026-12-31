require 'spec_helper'
require 'rack/test'
require 'json'
require 'tmpdir'
require_relative '../../app'

# Mockery deals damage as every Spell does (abilities_design.md → Spell damage):
# Quarter or Half Charisma + every bonus of the casting roll + Successes.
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
      .and_return(dice_cap: 6, competency_modifier: ['Competency', 3], skill_modifiers: [['Guidance', 2]])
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

  def damage_of(spell_name, aces: 0, save: 0, circumstance: nil)
    header 'Host', 'localhost'
    post '/encounter/resolve_cast', JSON.generate(
      commit: false, spell_name: spell_name, spell: { name: spell_name, cast_skill: 'perform_percussion' },
      caster: { id: @caster[:id], dice: 4, speed: 0, successes: 3, aces: aces, circumstance: circumstance }.compact,
      targets: [{ id: @target[:id], save: { successes: save } }]
    ), 'CONTENT_TYPE' => 'application/json', 'REMOTE_ADDR' => '127.0.0.1'
    expect(last_response.status).to eq(200), last_response.body
    target = JSON.parse(last_response.body)['targets'].first
    (target['applied'].find { |e| e['kind'] == 'damage' } || {})['amount']
  end

  it 'deals Quarter Charisma + Competency, item and Inherent + Successes for Petty Mockery' do
    expect(damage_of('Petty Mockery')).to eq(12)         # 3 + 3 + 2 + 1 + 3
    expect(damage_of('Petty Mockery', aces: 1)).to eq(12)
  end

  it 'deals Half Charisma for Biting Words' do
    expect(damage_of('Biting Words')).to eq(16)          # 7 + 3 + 2 + 1 + 3
  end

  it 'takes a penalty on the casting roll off the damage, and counts what the Game Master sets' do
    allow(CreatureModifiers).to receive(:check_modifiers).and_return([['Morale', -2]])
    expect(damage_of('Biting Words')).to eq(14)
    expect(damage_of('Biting Words', circumstance: 3)).to eq(17)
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
    expect(['Petty Mockery', 'Biting Words', 'Ridicule', 'Scathing Satire'].map { |s| laid.(s, 0) })
      .to eq([['flustered'], ['flustered'], ['rattled'], ['humiliated']])
    expect(laid.('Scathing Satire', 9)).to eq(['flustered'])
    expect(laid.('Ridicule', 9)).to eq([])
  end

  it 'counts the very bonuses the builder puts on the casting roll, the Spell\'s Tier not among them' do
    allow_any_instance_of(Sinatra::Application).to receive(:known_spell_castables).and_wrap_original do |m, acc, pool, mana, **kw|
      [m.receiver.castable_descriptor(acc, 'Ridicule', 2, pool, mana, skill: 'perform_percussion', mana_cost: 0)]
    end
    blob = Sinatra::Application.new!.cast_builder_blob(Encounter.state.combatant(@caster[:id]))
    spell = blob[:steps].first[:options].find { |o| o[:spell_name] == 'Ridicule' }
    list = spell[:patch][:set_bpl].first[:bonus_penalty_list]
    expect(list).to contain_exactly(['Competency', 3], ['Inherent', 1], ['Guidance', 2])
  end

  it 'halves on a made Save' do
    expect(damage_of('Biting Words', save: 5)).to eq(8)
  end
end
