require 'spec_helper'
require 'rack/test'
require 'json'
require 'cgi'
require 'tmpdir'
require_relative '../../app'

# encounter_design.md → No aggressive actions: cases in encounter_tests.md → No aggressive actions.
RSpec.describe 'Calm: no aggressive actions', type: :request do
  include Rack::Test::Methods
  def app = Sinatra::Application

  let(:tmp) { Dir.mktmpdir('lull') }
  after { FileUtils.remove_entry(tmp) if File.exist?(tmp) }

  LULL_KNOWN = ['Fleeting Calm', 'Calm Creature', 'Fire Dart', 'Divine Favor', 'Daze'].freeze
  LULL_REASON = 'lulled: no aggressive actions'.freeze

  # c1 is a Player Character; c2 and c3 are the other side.
  def creature(id)
    id = id.to_s
    obj = Object.new
    obj.define_singleton_method(:id) { id }
    obj.define_singleton_method(:tier) { 1 }
    obj.define_singleton_method(:total_level) { 4 }
    obj.define_singleton_method(:attribute_value) { |_a| 14 }
    obj.define_singleton_method(:ranks_for) { |_k| 3 }
    obj.define_singleton_method(:trained_skills) { [] }
    obj.define_singleton_method(:max_mana) { 50 }
    obj.define_singleton_method(:max_hit_points) { 30 }
    obj.define_singleton_method(:tags) { id == 'c1' ? ['player_character'] : [] }
    obj.define_singleton_method(:name) { "Creature #{id}" }
    obj.define_singleton_method(:granted_abilities) { LULL_KNOWN.map { |n| { name: n, source: 'class:bard' } } }
    obj
  end

  before do
    allow_any_instance_of(Sinatra::Application).to receive(:dm_host?).and_return(true)
    allow_any_instance_of(Sinatra::Application).to receive(:roll_inputs_for).and_return(dice_cap: 6, competency_modifier: nil)
    allow(Creatures).to receive(:lookup) { |cid| creature(cid) }
    Conditions.store = Conditions::Store.new({}, data_path: File.join(tmp, 'c.json'))
    Atlas.state = Atlas::State.new({}, data_path: File.join(tmp, 'atlas.json'))
    ActionFlows.instance = ActionFlows.new
    Encounter.state = Encounter::State.new({}, data_path: File.join(tmp, 'e.json'),
                                               creature_lookup: ->(id) { creature(id) })
    @bard, @orc, @wolf = %w[c1 c2 c3].map { |id| Encounter.state.add_combatant(id) }
    es.start_combat
    es.set_phase('combat')
    header 'Host', 'localhost'
    acts(@orc)
    acts(@wolf)
    acts(@bard)
  end

  let(:es) { Encounter.state }

  def acts(combatant)
    es.set_acting_combatant(combatant[:id])
    es.begin_turn_for(combatant[:id])
  end

  def cast(name, by: @bard, at: @orc, saved: false, commit: true)
    post '/encounter/resolve_cast', JSON.generate(
      commit: commit, spell_name: name, spell: { name: name },
      caster: { id: by[:id], dice: 4, speed: 0, successes: 2 },
      targets: [{ id: at[:id], save: { successes: saved ? 5 : 0 } }]
    ), 'CONTENT_TYPE' => 'application/json'
    JSON.parse(last_response.body)
  end

  def attack(by:, at:, commit: true)
    post '/encounter/resolve_attack', JSON.generate(
      target_id: at[:id], commit: commit,
      weapon: { damage_types: ['physical'], threshold: 0, base_damage: 4 },
      attacker: { id: by[:id], dice: 4, speed: 0, successes: 0 }, defense: { choice: 'none' }
    ), 'CONTENT_TYPE' => 'application/json'
    JSON.parse(last_response.body)
  end

  def lulled?(combatant) = es.aggression_barred_by(combatant[:id]) == 'lulled'

  def spell_options(caster)
    get "/encounter/cast_builder?caster_id=#{caster[:id]}"
    blob = JSON.parse(CGI.unescapeHTML(last_response.body.match(/data-builder="([^"]*)"/)[1]))
    blob['steps'].find { |st| st['key'] == 'spell' }['options'].reject { |o| o['value'].to_s.end_with?('|label') }
  end

  describe 'the Save' do
    it 'failed, lays Lulled for the Spell\'s turns' do
      out = cast('Fleeting Calm')
      expect(out['ok']).not_to be(false), out.inspect
      expect(lulled?(@orc)).to be(true)
      held = Conditions.store.instance_for('c2').active_conditions.find { |c| c[:name].to_s == 'lulled' }
      expect(held[:turns_left]).to eq(1)
    end

    it 'lasts "rank turns" from the Lesser Spell, as any Spell\'s Condition does' do
      cast('Calm Creature')
      held = Conditions.store.instance_for('c2').active_conditions.find { |c| c[:name].to_s == 'lulled' }
      expect(held[:turns_left]).to eq(creature('c1').ranks_for('arcana'))
    end

    it 'may give one Condition a duration of its own: a fumble stuns for 1 turn beside the Spell\'s hampering' do
      post '/encounter/resolve_cast', JSON.generate(
        commit: true, spell_name: 'Stiffen', spell: { name: 'Stiffen' },
        caster: { id: @bard[:id], dice: 4, speed: 0, successes: 2 },
        targets: [{ id: @orc[:id], save: { successes: -5 } }]
      ), 'CONTENT_TYPE' => 'application/json'
      left = Conditions.store.instance_for('c2').active_conditions.to_h { |c| [c[:name].to_s, c[:turns_left]] }
      expect(left).to include('stunned' => 1, 'hampered' => creature('c1').ranks_for('arcana'))
    end

    it 'keeps that duration for a target above the Save\'s score too: Seize Up stuns for 1 turn, then hampers' do
      cast('Seize Up') # Wisdom 14
      left = Conditions.store.instance_for('c2').active_conditions.to_h { |c| [c[:name].to_s, c[:turns_left]] }
      expect(left).to eq('stunned' => 1, 'hampered' => creature('c1').ranks_for('arcana'))
    end

    it 'made, lays nothing' do
      cast('Fleeting Calm', saved: true)
      expect(lulled?(@orc)).to be(false)
    end
  end

  describe 'a lulled Combatant' do
    before do
      es.add_condition(@orc[:id], 'lulled', turns: 2)
      acts(@orc)
    end

    it 'does not attack' do
      out = attack(by: @orc, at: @bard, commit: false)
      expect(last_response.status).to eq(422)
      expect(out['error']).to eq("Creature c2 is #{LULL_REASON}")
    end

    it 'casts no aggressive Spell' do
      out = cast('Fire Dart', by: @orc, at: @bard)
      expect(last_response.status).to eq(422)
      expect(out['error']).to eq("Creature c2 is #{LULL_REASON}")
      # A Save its target rolls is aggressive too.
      cast('Daze', by: @orc, at: @bard, commit: false)
      expect(last_response.status).to eq(422)
    end

    it 'still casts a Spell that harms nobody, and one that calms' do
      expect(cast('Divine Favor', by: @orc, at: @orc)['ok']).not_to be(false)
      expect(cast('Fleeting Calm', by: @orc, at: @bard)['ok']).not_to be(false)
      expect(lulled?(@orc)).to be(true)
    end

    it 'sees its aggressive Spells held back in its Cast list, with the reason' do
      opts = spell_options(@orc)
      dart = opts.find { |o| o['value'] == 'Fire Dart' }
      expect(dart).to include('disabled' => true, 'title' => LULL_REASON)
      calm = opts.find { |o| o['value'] == 'Fleeting Calm' }
      expect(calm['disabled']).to be(false)
      expect(calm).not_to have_key('title')
      expect(last_response.body).to include(%(title="#{LULL_REASON}" disabled>Fire Dart</button>))
    end

    it 'has Attack held back on its turn panel' do
      allow(CreatureSheet).to receive(:build).and_return(nil)
      get '/encounter'
      expect(last_response.status).to eq(200)
      body = last_response.body.force_encoding('UTF-8')
      expect(body).to include(%(data-ta-action="attack" title="#{LULL_REASON}" disabled>Attack</button>))
    end

    it 'is free again once the Game Master takes the Condition off' do
      es.remove_condition(@orc[:id], 'lulled')
      expect(attack(by: @orc, at: @bard, commit: false)['ok']).not_to be(false)
    end
  end

  describe 'a hostile action' do
    before do
      es.add_condition(@orc[:id], 'lulled', turns: 2)
      es.add_condition(@wolf[:id], 'lulled', turns: 2)
    end

    it 'aimed at a lulled creature ends the Calm of its whole side, hit or miss' do
      seen = attack(by: @bard, at: @wolf, commit: false)
      expect(seen['ends_conditions']).to eq([{ 'condition' => 'lulled', 'label' => 'Lulled',
                                               'ids' => [@orc[:id], @wolf[:id]],
                                               'names' => ['Creature c2', 'Creature c3'] }])
      # A preview ends nothing.
      expect([lulled?(@orc), lulled?(@wolf)]).to eq([true, true])
      attack(by: @bard, at: @wolf)
      expect([lulled?(@orc), lulled?(@wolf)]).to eq([false, false])
    end

    it 'is an aggressive Spell too' do
      out = cast('Fire Dart', at: @orc)
      expect(out['ends_conditions'].first['names']).to eq(['Creature c2', 'Creature c3'])
      expect([lulled?(@orc), lulled?(@wolf)]).to eq([false, false])
    end

    it 'aimed at the other side ends nothing' do
      es.remove_condition(@orc[:id], 'lulled')
      acts(@orc)
      out = attack(by: @orc, at: @bard)
      expect(out).not_to have_key('ends_conditions')
      expect(lulled?(@wolf)).to be(true)
    end

    it 'aimed at an ally leaves what Calm Crowd laid; aimed at the creature, it ends' do
      [@orc, @wolf].each { |c| es.remove_condition(c[:id], 'lulled') }
      [@orc, @wolf].each { |c| cast('Calm Crowd', at: c) }
      expect([lulled?(@orc), lulled?(@wolf)]).to eq([true, true])
      expect(attack(by: @bard, at: @wolf)['ends_conditions'].first['names']).to eq(['Creature c3'])
      expect([lulled?(@orc), lulled?(@wolf)]).to eq([true, false])
    end

    it 'is not another Calm, nor a Spell that harms nobody' do
      es.remove_condition(@orc[:id], 'lulled')
      out = cast('Fleeting Calm', at: @orc)
      expect(out).not_to have_key('ends_conditions')
      expect([lulled?(@orc), lulled?(@wolf)]).to eq([true, true])
      cast('Divine Favor', at: @wolf)
      expect(lulled?(@wolf)).to be(true)
    end
  end
end
