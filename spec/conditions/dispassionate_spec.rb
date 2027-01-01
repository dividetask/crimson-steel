require 'spec_helper'
require 'rack/test'
require 'json'
require 'tmpdir'
require_relative '../../app'

# conditions_design.md → Suppressed Effects; the author's rulings of 2027-01-01
# (thread log of session_013XLu2cWjd6ZadaqhCaXMcr, entries 145 and 148).
RSpec.describe 'Dispassion', type: :request do
  include Rack::Test::Methods
  def app = Sinatra::Application

  let(:tmp) { Dir.mktmpdir('dispassion') }
  let(:olga) { Creatures.player_controlled.map { |c| Creatures.lookup(c[:id]) }.find { |c| c.granted_abilities.any? { |g| g[:name].to_s.casecmp?('rage') } } }
  let(:held) { Conditions.store.instance_for(olga.id.to_s) }
  let(:es) { Encounter.state }
  def names = held.active_effect_names.map(&:to_s)
  def rage! = held.apply_named_effect('rage', source_id: "special:#{olga.id}:Rage:rage", bindings: { 'level' => 4 })

  before do
    allow_any_instance_of(Sinatra::Application).to receive(:dm_host?).and_return(true)
    Atlas.state = Atlas::State.new({}, data_path: File.join(tmp, 'atlas.json'))
    Conditions.store = Conditions::Store.new({}, data_path: File.join(tmp, 'conditions.json'))
    Encounter.state = Encounter::State.new({}, data_path: File.join(tmp, 'encounter.json'), creature_lookup: ->(id) { Creatures.lookup(id) })
    @caster = es.add_combatant('310') # a foe: Overwhelming Grief spares allies
    @target = es.add_combatant(olga.id.to_s)
  end

  after do
    Conditions.store = nil
    FileUtils.remove_entry(tmp) if File.exist?(tmp)
  end

  def cast(spell, save: 0)
    header 'Host', 'localhost'
    post '/encounter/resolve_cast', JSON.generate(
      commit: true, spell_name: spell, spell: { name: spell, cast_competency: 0 },
      caster: { id: @caster[:id], dice: 4, speed: 0, successes: 2 }, targets: [{ id: @target[:id], save: { successes: save } }]
    ), 'CONTENT_TYPE' => 'application/json', 'REMOTE_ADDR' => '127.0.0.1'
    expect(last_response.status).to eq(200), last_response.body
  end

  %w[Detachment Dispassion Cold\ Order Perfect\ Order].each do |spell|
    it "ends a rage with #{spell}, and leaves the barbarian exhausted" do
      rage!
      cast(spell)
      expect(names).to contain_exactly('dispassionate', 'exhausted')
    end
  end

  it 'leaves a rage alone on a made save' do
    rage!
    cast('Perfect Order', save: 6)
    expect(names).to eq(['rage'])
  end

  it 'ends a rage when the DM lays the condition by hand, and lets none begin' do
    rage!
    es.add_condition(@target[:id], 'dispassionate')
    held.remove_effects_named('exhausted')
    rage = es.special_options(@target[:id]).find { |o| o[:name] == 'Rage' }
    expect(rage).to include(disabled: true, disabled_reason: 'dispassionate')
  end

  it 'holds fear off until it ends' do
    held.apply_named_effect('frightened', source_id: 'spec:fear')
    cast('Dispassion')
    expect(held.get_modifiers('attack_checks')).to eq([])
    expect(names).to include('frightened')
    held.remove_effects_named('dispassionate')
    expect(held.get_modifiers('attack_checks')).to eq([['Morale', -2]])
  end

  it 'ends fear at Tier 3' do
    held.apply_named_effect('panicked', source_id: 'spec:fear')
    held.apply_named_effect('prone', source_id: 'spec:fall')
    cast('Perfect Order')
    expect(names).to contain_exactly('dispassionate', 'prone')
  end

  it 'holds off whatever an emotion Spell laid, and no other stun' do
    cast('Overwhelming Grief')
    expect(held.flag?('no_main_actions')).to be(true)
    cast('Dispassion')
    expect(held.flag?('no_main_actions')).to be(false)
    held.apply_named_effect('stunned', source_id: 'spec:blow')
    expect(held.flag?('no_main_actions')).to be(true)
  end

  it 'holds off Morale Modifiers, the Barbarian\'s own Fast Movement among them, and no other Type' do
    held.apply_named_effect('strength_devotion', source_id: 'spec:devotion')
    speed = olga.speed
    cast('Detachment')
    expect(held.get_modifiers('str')).to eq([])
    expect(held.modifier_breakdown('str')).to eq([])
    expect(olga.speed).to eq(speed - 10)
    held.apply_named_effect('sickened', source_id: 'spec:sick')
    expect(held.get_modifiers('attack_checks').map(&:first)).to eq(['Circumstance'])
  end

  it 'is a Spell of the Order domain and of Bards' do
    expect(Creatures::Deities.domain_candidates('Order')).to include('Dispassion')
    expect(Creatures::SpellPoints.allowed_series(Creatures::Advancement.classes['bard']['spell_selection'])).to include('Dispassion')
  end
end
