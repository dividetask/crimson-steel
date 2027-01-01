require 'spec_helper'
require 'rack/test'
require 'json'
require 'tmpdir'
require_relative '../../app'

# abilities_design.md → Channel Block: `linger` (Terrifying Phantasm) and an
# attack the cast itself does not make (Greater Illusion).
RSpec.describe 'Damage a channel deals', type: :request do
  include Rack::Test::Methods
  def app = Sinatra::Application

  let(:tmp) { Dir.mktmpdir('channel-damage') }
  after { FileUtils.remove_entry(tmp) if File.exist?(tmp) }

  def creature(id)
    obj = Object.new
    obj.define_singleton_method(:id) { id.to_s }
    obj.define_singleton_method(:tier) { 3 }
    obj.define_singleton_method(:total_level) { 12 }
    obj.define_singleton_method(:attribute_value) { |_a| 24 }
    obj.define_singleton_method(:ranks_for) { |_k| 14 }
    obj.define_singleton_method(:trained_skills) { [] }
    obj.define_singleton_method(:max_mana) { 90 }
    obj.define_singleton_method(:max_hit_points) { 200 }
    obj.define_singleton_method(:tags) { id.to_s == 'c1' ? ['player_character'] : [] }
    obj.define_singleton_method(:name) { "Creature #{id}" }
    obj.define_singleton_method(:granted_abilities) { [] }
    obj
  end

  before do
    allow_any_instance_of(Sinatra::Application).to receive(:dm_host?).and_return(true)
    allow_any_instance_of(Sinatra::Application).to receive(:roll_inputs_for)
      .and_return(dice_cap: 10, competency_modifier: ['Competency', 3])
    allow(Creatures).to receive(:lookup) { |cid| creature(cid) }
    Conditions.store = Conditions::Store.new({}, data_path: File.join(tmp, 'c.json'))
    Atlas.state = Atlas::State.new({}, data_path: File.join(tmp, 'atlas.json'))
    ActionFlows.instance = ActionFlows.new
    Encounter.state = Encounter::State.new({}, data_path: File.join(tmp, 'e.json'), creature_lookup: ->(id) { creature(id) })
    @mage, @orc, @wolf = %w[c1 c2 c3].map { |id| es.add_combatant(id) }
    es.start_combat
    es.set_phase('combat')
    header 'Host', 'localhost'
    my_turn
  end

  let(:es) { Encounter.state }

  def my_turn
    es.set_acting_combatant(@mage[:id])
    es.begin_turn_for(@mage[:id])
  end

  def cast(name, targets)
    post '/encounter/resolve_cast', JSON.generate(
      commit: true, spell_name: name, spell: { name: name, cast_skill: 'arcana' },
      caster: { id: @mage[:id], dice: 4, speed: 0, successes: 4 }, targets: targets
    ), 'CONTENT_TYPE' => 'application/json'
    expect(last_response.status).to eq(200), last_response.body
    JSON.parse(last_response.body)
  end

  def channel = "channel:#{es.combatant(@mage[:id])[:concentration].first[:id]}"
  def damage(out) = out['targets'].to_h { |t| [t['id'], t['applied'].select { |e| e['kind'] == 'damage' }.map { |e| [e['amount'], e['damage_type']] }] }

  it 'Terrifying Phantasm: Quarter on a failed Save, then Lingering to those who still believe it' do
    out = cast('Terrifying Phantasm', [{ id: @orc[:id], save: { successes: 0 } }, { id: @wolf[:id], save: { successes: 9 } }])
    expect(damage(out)).to eq(@orc[:id] => [[16, 'emotional']], @wolf[:id] => []) # 6 + 3 + 3 + 4
    my_turn
    expect(damage(cast(channel, []))).to eq(@orc[:id] => [[12, 'emotional']])
    Conditions.store.instance_for('c2').remove_effects_named('believes_illusion')
    my_turn
    expect(damage(cast(channel, []))).to eq({})
  end

  it 'Terrifying Phantasm: stuns nobody, and a save at the end of the turn ends the belief and its damage' do
    cast('Terrifying Phantasm', [{ id: @orc[:id], save: { successes: -3 } }])
    orc = Conditions.store.instance_for('c2')
    expect(orc.active_effect_names).to eq(['believes_illusion'])
    save = orc.free_saves(at: 'end of turn')
    expect(save.map { |s| s[:attribute] }).to eq(['wis'])
    orc.end_free_save(save.first[:key])
    my_turn
    expect(damage(cast(channel, []))).to eq({})
  end

  it 'Phantasm: its channel hurts nobody' do
    cast('Phantasm', [{ id: @orc[:id], save: { successes: 0 } }])
    my_turn
    expect(damage(cast(channel, []))).to eq({})
  end

  it 'Greater Illusion: the cast hurts nobody, its channel attacks one creature for Quarter force damage' do
    expect(damage(cast('Greater Illusion', []))).to eq({})
    my_turn
    helper = app.new!
    desc = helper.send(:castable_descriptor, creature('c1'), 'Greater Illusion', 3, 20, nil, skill: 'arcana', mana_cost: 0,
                       channel: es.combatant(@mage[:id])[:concentration].first)
    expect(desc).to include(attack_roll: true, area: nil, self_only: false, requires_roll: true)
    out = cast(channel, [{ id: @orc[:id], defense: { choice: 'none' } }])
    expect(damage(out)).to eq(@orc[:id] => [[17, 'force']]) # Flatfooted 1
    expect(es.combatant(@mage[:id])[:concentration].size).to eq(1)
  end
end
