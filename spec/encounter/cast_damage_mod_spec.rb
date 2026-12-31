require 'spec_helper'
require 'rack/test'
require 'json'
require 'tmpdir'
require_relative '../../app'

# abilities_design.md → Elemental Ladder: a Spell's `damage_mod` picks the mod
# of the casting attribute its default damage adds. Goes through the real
# POST /encounter/resolve_cast route, which reads it off the resolved Variant.
RSpec.describe 'POST /encounter/resolve_cast — damage_mod', type: :request do
  include Rack::Test::Methods
  def app = Sinatra::Application

  let(:tmp) { Dir.mktmpdir('cast-mod') }
  after { FileUtils.remove_entry(tmp) if File.exist?(tmp) }

  def creature
    obj = Object.new
    obj.define_singleton_method(:tier) { 1 }
    obj.define_singleton_method(:attribute_value) { |_a| 18 }
    obj.define_singleton_method(:ranks_for) { |_k| 4 }
    obj.define_singleton_method(:max_mana) { 20 }
    obj.define_singleton_method(:max_hit_points) { 60 }
    obj.define_singleton_method(:tags) { [] }
    obj.define_singleton_method(:name) { 'Caster' }
    obj
  end

  before do
    allow_any_instance_of(Sinatra::Application).to receive(:dm_host?).and_return(true)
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

  def damage_of(spell_name)
    header 'Host', 'localhost'
    post '/encounter/resolve_cast', JSON.generate(
      commit: false, spell_name: spell_name, spell: { name: spell_name, cast_competency: 0 },
      caster: { id: @caster[:id], dice: 4, speed: 0, successes: 3 },
      targets: [{ id: @target[:id] }]
    ), 'CONTENT_TYPE' => 'application/json', 'REMOTE_ADDR' => '127.0.0.1'
    expect(last_response.status).to eq(200), last_response.body
    target = JSON.parse(last_response.body)['targets'].first
    target['applied'].find { |e| e['kind'] == 'damage' }['amount']
  end

  it 'adds Quarter Mod for Fire Dart and Half Mod for Fire Burst' do
    expect(damage_of('Fire Dart')).to eq(9) # 18 / 4 + Inherent + Flatfooted + 3
    expect(damage_of('Fire Burst')).to eq(14) # 18 / 2 + Inherent + Flatfooted + 3
  end
end
