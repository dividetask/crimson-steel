require 'spec_helper'
require 'rack/test'
require 'json'
require 'tmpdir'
require_relative '../../app'

# abilities_design.md → Turn Save, Target Escape Save, Save Spec (`success_duration`).
RSpec.describe 'Jingle', type: :request do
  include Rack::Test::Methods
  def app = Sinatra::Application

  let(:tmp) { Dir.mktmpdir('jingle') }
  after { FileUtils.remove_entry(tmp) if File.exist?(tmp) }

  before do
    allow_any_instance_of(Sinatra::Application).to receive(:dm_host?).and_return(true)
    Conditions.store = Conditions::Store.new({}, data_path: File.join(tmp, 'c.json'))
    Atlas.state = Atlas::State.new({}, data_path: File.join(tmp, 'atlas.json'))
    ActionFlows.instance = ActionFlows.new
    Encounter.state = Encounter::State.new({}, data_path: File.join(tmp, 'e.json'),
                                               creature_lookup: ->(id) { Creatures.lookup(id) })
    @bard = es.add_combatant('3')
    @wolf = es.add_combatant('2003')
    es.start_combat
    es.set_phase('combat')
    header 'Host', 'localhost'
    es.set_acting_combatant(@bard[:id])
    es.begin_turn_for(@bard[:id])
  end

  let(:es) { Encounter.state }
  let(:wolf) { Conditions.store.instance_for('2003') }
  let(:helper) { app.new! }

  def cast(name, save: { successes: 0 }, at: @wolf)
    post '/encounter/resolve_cast', JSON.generate(
      commit: true, spell_name: name, spell: { name: name, cast_skill: 'perform_sing', cast_competency: 3 },
      caster: { id: @bard[:id], dice: 4, speed: 0, successes: 2 },
      targets: [{ id: at[:id], save: save }.compact]
    ), 'CONTENT_TYPE' => 'application/json'
    expect(last_response.status).to eq(200), last_response.body
  end

  def jingled = wolf.active_conditions.find { |c| c[:name] == 'jingled' }
  def save_penalty = wolf.get_modifiers('save').to_h['Circumstance']

  it 'Tier 0 lays its penalty for 1 turn with no save' do
    cast('Faint Jingle', save: nil)
    expect(jingled).to include(turns_left: 1, penalty: 1)
    expect(save_penalty).to eq(-1)
    expect(helper.send(:hostile_spell?, 'Faint Jingle')).to be(true)
  end

  it 'Tier 1 lasts 1 turn on a made save, and longer on a failed one' do
    cast('Lesser Jingle', save: { successes: 9 })
    expect(jingled).to include(turns_left: 1, penalty: 1)
    wolf.remove_effects_named('jingled')
    allow(Proficiencies).to receive(:effective_ranks).and_return(5)
    cast('Lesser Jingle')
    expect(jingled).to include(turns_left: 5)
  end

  it 'is shaken off with a Full Turn save free of its penalty from Tier 1, not at Tier 0' do
    es.set_acting_combatant(@wolf[:id])
    cast('Faint Jingle', save: nil)
    expect(es.break_free_condition(@wolf[:id])).to be_nil
    { 'Lesser Jingle' => -1, 'Steady Jingle' => -2 }.each do |name, penalty|
      wolf.remove_effects_named('jingled')
      cast(name)
      expect(save_penalty).to eq(penalty)
      expect(helper.send(:break_free_roll, es.combatant(@wolf[:id]))[:bonus_penalty_list]).not_to include(['Circumstance', penalty])
      es.begin_turn_for(@wolf[:id])
      expect(es.break_free(@wolf[:id], successes: 2)).to include(freed: true)
      expect(jingled).to be_nil
    end
  end

  # conditions_design.md → Conditions.
  it 'never counts against a save that could lay it again, and counts against every other' do
    cast('Steady Jingle')
    roll = lambda do |spell, tier|
      helper.send(:cast_area_roll_specs, caster_id: @bard[:id], spell_key: spell, tier_param: tier,
                                         affected_ids: [@wolf[:id]]).first[:bonus_penalty_list]
    end
    expect(roll.call('Jingle', 2)).not_to include(['Circumstance', -2])
    expect(roll.call('Fear', 2)).to include(['Circumstance', -2])
  end

  it 'never counts against a free save that ends it' do
    esc = { 'action' => 'free', 'attribute' => 'wis', 'spell' => 'Jingle' }
    wolf.apply_named_effect('jingled', source_id: 'encounter:cast:Jingle:jingled', turns: 3, metadata: { 'penalty' => 2, 'escape' => esc })
    es.set_acting_combatant(@wolf[:id])
    mods = -> { helper.send(:turn_saves_due, es.combatant(@wolf[:id])).first[:save_modifiers] }
    expect(mods.call).not_to include(['Circumstance', -2])
    wolf.apply_named_effect('confused', source_id: 'encounter:cast:Confusion:confused', turns: 3, metadata: { 'escape' => esc })
    wolf.remove_effects_named('jingled')
    wolf.apply_named_effect('jingled', source_id: 'other', turns: 3, metadata: { 'penalty' => 2 })
    expect(mods.call).to include(['Circumstance', -2])
  end

  it 'Tier 2 is -2, on enemies only' do
    cast('Steady Jingle')
    expect(save_penalty).to eq(-2)
    cast('Steady Jingle', at: @bard)
    expect(Conditions.store.instance_for('3').active_conditions).to eq([])
  end

  describe 'Tier 3' do
    before do
      allow(Proficiencies).to receive(:effective_ranks).and_return(5)
      cast('Grand Jingle')
      es.set_acting_combatant(@wolf[:id])
      allow(es).to receive(:defender_reduction).and_return(0)
      allow(es).to receive(:combatant_tier).and_return(1)
    end

    let(:key) { es.free_saves_due(@wolf[:id]).first[:key] }

    it 'costs its Bonus Damage in emotional damage on a failed save each turn, and a made one ends nothing' do
      due = es.free_saves_due(@wolf[:id])
      expect(due.size).to eq(1)
      expect(due.first).to include(damage: 4, damage_type: 'emotional', attribute: 'wis')
      expect(es).to receive(:apply_damage).with(@wolf[:id], 4, 'emotional').once.and_call_original
      es.resolve_free_save(@wolf[:id], key, true)
      es.resolve_free_save(@wolf[:id], key, false)
      expect(jingled).to include(penalty: 3)
    end

    it 'is shown as damage taken or not' do
      row = helper.send(:turn_save_rows, es.combatant(@wolf[:id])).first
      expect(row[:amount_label]).to include('4 emotional damage')
      expect(helper.send(:free_save_result_text, row[:free], stays: false)).to eq('no damage')
    end

    it 'takes -3 on the save against the damage, not on the one that ends it' do
      damage = helper.send(:turn_saves_due, es.combatant(@wolf[:id])).first
      expect(damage[:save_modifiers]).to include(['Circumstance', -3])
      expect(helper.send(:break_free_roll, es.combatant(@wolf[:id]))[:bonus_penalty_list]).not_to include(['Circumstance', -3])
    end

    it 'ends for good on a made Full Turn save' do
      es.begin_turn_for(@wolf[:id])
      expect(es.break_free(@wolf[:id], successes: 2)).to include(freed: true)
      expect(jingled).to be_nil
      expect(save_penalty).to be_nil
      expect(wolf.free_saves).to eq([])
    end
  end
end
