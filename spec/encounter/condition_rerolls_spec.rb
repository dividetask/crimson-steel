require 'spec_helper'
require 'rack/test'
require 'json'
require 'cgi'
require 'tmpdir'
require_relative '../../app'

# encounter_design.md → Rerolls from Conditions (cases in encounter_tests.md):
# the dice of an attack roll reroll by themselves for the attacker's blindness
# and its target's concealment or blur.
RSpec.describe 'Rerolls from Conditions', type: :request do
  include Rack::Test::Methods
  def app = Sinatra::Application

  let(:tmp) { Dir.mktmpdir('condition-rerolls') }
  after { FileUtils.remove_entry(tmp) if File.exist?(tmp) }

  def creature(id)
    id = id.to_s
    obj = Object.new
    obj.define_singleton_method(:id) { id }
    obj.define_singleton_method(:tier) { 2 }
    obj.define_singleton_method(:total_level) { 3 }
    obj.define_singleton_method(:attribute_value) { |_a| 14 }
    obj.define_singleton_method(:ranks_for) { |_k| 4 }
    obj.define_singleton_method(:trained_skills) { [] }
    obj.define_singleton_method(:max_mana) { 8 }
    obj.define_singleton_method(:max_hit_points) { 30 }
    obj.define_singleton_method(:tags) { [] }
    obj.define_singleton_method(:name) { "Creature #{id}" }
    obj.define_singleton_method(:granted_abilities) do
      id == 'r1' ? [{ name: 'Fire Burst', source: 'class:wizard' }, { name: 'Giggles', source: 'class:wizard' }] : []
    end
    obj
  end

  before do
    allow_any_instance_of(Sinatra::Application).to receive(:dm_host?).and_return(true)
    allow(Creatures).to receive(:lookup) { |cid| creature(cid) }
    allow_any_instance_of(Sinatra::Application).to receive(:roll_inputs_for)
      .and_return({ dice_cap: 7, competency_modifier: ['Competency', 2] })
    allow_any_instance_of(Sinatra::Application).to receive(:equipped_weapons)
      .and_return([{ item_type: 'slam', display_name: 'Slam', ranged: false, speed: 0,
                     damage_types: ['bludgeoning'], threshold: 0, bleed: 0, base_damage: 2 }])
    Conditions.store = Conditions::Store.new({}, data_path: File.join(tmp, 'c.json'))
    Encounter.state = Encounter::State.new({}, data_path: File.join(tmp, 'e.json'),
                                               creature_lookup: ->(id) { creature(id) })
    @actor  = Encounter.state.add_combatant('r1')
    @target = Encounter.state.add_combatant('r2')
    @other  = Encounter.state.add_combatant('r3')
    header 'Host', 'localhost'
  end

  def lay(creature_id, *names)
    names.each { |n| Conditions.store.instance_for(creature_id).apply_named_effect(n, source_id: "test:#{n}") }
  end

  def page(path)
    get path
    last_response.body
  end

  def blob(path) = JSON.parse(CGI.unescapeHTML(page(path).match(/data-builder="([^"]*)"/)[1]))
  def step(blob, key) = blob['steps'].find { |s| s['key'] == key }
  def reroll_of(options, combatant) = options.find { |o| o['value'] == combatant[:id] }['patch']['set_condition_reroll']

  let(:attack_path) { "/encounter/attack_builder?attacker_id=#{@actor[:id]}" }
  let(:cast)        { blob("/encounter/cast_builder?caster_id=#{@actor[:id]}") }

  describe 'Conditions::Instance#rerolls' do
    it 'lists the rerolls for a scope: every Success, or every Ace' do
      lay('r2', 'full_concealment', 'partial_concealment')
      inst = Conditions.store.instance_for('r2')
      expect(inst.rerolls('attacks_against'))
        .to contain_exactly({ name: 'full_concealment', scope: 'successes' }, { name: 'partial_concealment', scope: 'criticals' })
      expect(inst.rerolls('attack_checks')).to eq([])
      lay('r1', 'blind')
      expect(Conditions.store.instance_for('r1').rerolls('attack_checks')).to eq([{ name: 'blind', scope: 'successes' }])
    end
  end

  describe 'a weapon attack' do
    let(:targets) { step(blob(attack_path), 'target')['options'] }

    it 'rerolls every Success against a fully concealed target' do
      lay('r2', 'full_concealment')
      # The attack, and the weapon's extra dice thrown with it.
      expect(reroll_of(targets, @target)).to eq(%w[attacker enchant].map do |id|
        { 'id' => id, 'scope' => 'successes', 'label' => 'Full Concealment' }
      end)
    end

    it 'rerolls every Ace against a partly concealed target' do
      lay('r2', 'partial_concealment')
      expect(reroll_of(targets, @target).first)
        .to eq({ 'id' => 'attacker', 'scope' => 'criticals', 'label' => 'Partial Concealment' })
    end

    it 'lets every Success outrank every Ace' do
      lay('r2', 'full_concealment', 'partial_concealment')
      expect(reroll_of(targets, @target).first).to include('scope' => 'successes', 'label' => 'Full Concealment')
    end

    it 'sheds the reroll when the target has none' do
      lay('r2', 'full_concealment')
      expect(reroll_of(targets, @other)).to eq([{ 'id' => 'attacker', 'clear' => true }, { 'id' => 'enchant', 'clear' => true }])
    end

    it 'rerolls every Success of a blind attacker, whoever the target' do
      lay('r1', 'blind')
      body = page(attack_path)
      config = JSON.parse(CGI.unescapeHTML(body.match(/data-roll-id="attacker"[^>]*data-config='([^']*)'/)[1]))
      expect(config['condition_reroll']).to eq('scope' => 'successes', 'label' => 'Blind')
      enchant = JSON.parse(CGI.unescapeHTML(body.match(/data-roll-id="enchant"[^>]*data-config='([^']*)'/)[1]))
      expect(enchant['condition_reroll']).to eq(config['condition_reroll'])
      expect(reroll_of(targets, @other).first).to eq({ 'id' => 'attacker', 'scope' => 'successes', 'label' => 'Blind' })
    end
  end

  describe 'a Spell' do
    it 'rerolls the cast of a Spell that rolls an attack at one target' do
      lay('r2', 'partial_concealment')
      opts = step(cast, 'target')['options_map']['Fire Burst']
      expect(reroll_of(opts, @target)).to eq([{ 'id' => 'caster', 'scope' => 'criticals', 'label' => 'Partial Concealment' }])
      expect(reroll_of(opts, @other)).to eq([{ 'id' => 'caster', 'clear' => true }])
    end

    it 'leaves a Spell with no attack roll alone, and sheds a reroll an earlier Spell left' do
      lay('r2', 'full_concealment')
      lay('r1', 'blind')
      opts = step(cast, 'target')['options_map']['Giggles']
      expect(opts.find { |o| o['value'] == @target[:id] }['patch']).not_to have_key('set_condition_reroll')
      dice = step(cast, 'dice')['options_map']
      expect(dice['Giggles'].reject { |o| o['kind'] == 'info' }.map { |o| o['patch']['set_condition_reroll'] }.uniq)
        .to eq([[{ 'id' => 'caster', 'clear' => true }]])
      expect(dice['Fire Burst'].reject { |o| o['kind'] == 'info' }.map { |o| o['patch']['set_condition_reroll'] }.uniq)
        .to eq([[{ 'id' => 'caster', 'scope' => 'successes', 'label' => 'Blind' }]])
    end
  end
end
