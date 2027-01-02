require 'spec_helper'
require 'tmpdir'
require_relative '../../app'

# abilities_design.md → Mending.
RSpec.describe 'A Spell that heals each turn (Regrowth)' do
  let(:tmp) { Dir.mktmpdir('mending') }
  let(:helpers) { Sinatra::Application.new! }
  let(:es) { Encounter.state }
  let(:caster_id) { Creatures::Dataset.all.values.find { |r| r[:name] == 'Lira Duskmoor' }[:id] }
  let(:target_id) { Creatures::Dataset.all.values.find { |r| r[:name] == 'Garroth Vask' }[:id] }
  let(:target) { Conditions.store.instance_for(target_id.to_s) }

  before do
    Conditions.store = Conditions::Store.new({}, data_path: File.join(tmp, 'conditions.json'))
    Encounter.state = Encounter::State.new(
      {}, data_path: File.join(tmp, 'encounter.json'), creature_lookup: ->(id) { Creatures.lookup(id) },
          current_timestamp_fn: -> { { day_index: 0, round_of_day: 100 } }, rounds_per_day: 14_400
    )
    @caster = es.add_combatant(caster_id)
    @target = es.add_combatant(target_id)
    target.state.hp_damage = { minor: 12, moderate: 4 }
  end

  after { FileUtils.remove_entry(tmp) }

  def cast(spell)
    payload = { 'commit' => true, 'spell_name' => spell, 'spell' => { 'name' => spell, 'cast_skill' => 'druidic' },
                'caster' => { 'id' => @caster[:id], 'dice' => 0, 'speed' => 0, 'successes' => 0 },
                'targets' => [{ 'id' => @target[:id] }] }
    helpers.send(:enrich_cast_payload!, payload)
    es.resolve_cast_payload(payload)
  end

  # The turn starts, and ends.
  def take_turn
    es.send(:turn_start_upkeep, es.combatant(@target[:id]))
    target.end_turn
  end

  def healed(spell, turns)
    cast(spell)
    turns.times { take_turn }
    [12 - target.state.hp_damage[:minor].to_i, 4 - target.state.hp_damage[:moderate].to_i]
  end

  def save_bonus(category) = CreatureModifiers.save_modifiers(Creatures.lookup(target_id), 'con', descriptors: [category])

  { 'Knit Skin' => [1, 0], 'Knit Flesh' => [2, 1], 'Renew Flesh' => [5, 1], 'Regrowth' => [10, 2] }.each do |spell, total|
    it "heals #{total.join(' minor and ')} moderate over ten turns with #{spell}, and no more" do
      expect(healed(spell, 12)).to eq(total)
      expect(target.active_effect_names).not_to include('regrowth')
    end
  end

  it 'heals nothing before the turn it is due' do
    expect(healed('Knit Skin', 9)).to eq([0, 0])
  end

  it 'lasts ten more turns when cast on one\'s own turn' do
    es.instance_variable_set(:@acting_combatant_id, @target[:id])
    cast('Regrowth')
    target.end_turn
    10.times { take_turn }
    expect(target.state.hp_damage).to eq(minor: 2, moderate: 2)
  end

  it 'starts over when cast again' do
    healed('Knit Skin', 9)
    expect(healed('Knit Skin', 9)).to eq([0, 0])
    take_turn
    expect(target.state.hp_damage[:minor]).to eq(11)
  end

  it 'adds to saves against bleeding and poison alone, for as long' do
    cast('Regrowth')
    expect(save_bonus('bleed')).to include(['Guidance', 6])
    expect(save_bonus('poison')).to include(['Guidance', 6])
    expect(save_bonus('disease')).not_to include(['Guidance', 6])
    10.times { take_turn }
    expect(save_bonus('bleed')).not_to include(['Guidance', 6])
  end

  it 'ends, bonus and all, when its Condition is taken off' do
    cast('Regrowth')
    es.remove_condition(@target[:id], 'regrowth')
    expect(save_bonus('bleed')).not_to include(['Guidance', 6])
  end

  it 'cures blindness on the last turn of Tier 3, and never below it' do
    target.apply_named_effect('blind', source_id: 'x')
    healed('Regrowth', 9)
    expect(target.active_effect_names).to include('blind')
    take_turn
    expect(target.active_effect_names).not_to include('blind')
    target.apply_named_effect('blind', source_id: 'x')
    healed('Renew Flesh', 10)
    expect(target.active_effect_names).to include('blind')
  end

  it 'does an Oversaturated creature no good, and adds its toxicity' do
    target.state.magic_toxicity = 500
    out = cast('Regrowth')
    expect(out[:targets].first[:oversaturated]).to be(true)
    expect(target.active_effect_names).not_to include('regrowth')
  end

  it 'causes 4 magic toxicity at Tier 3' do
    cast('Regrowth')
    expect(target.state.magic_toxicity).to eq(4)
  end

  describe 'outside a fight' do
    def wait(rounds)
      helpers.send(:mend_by_clock, rounds)
      Conditions.store.pass_time(current_round: 100 + rounds, rounds: rounds)
    end

    it 'takes each Round as a turn, in one wait or several' do
      cast('Regrowth')
      wait(4)
      expect(target.state.hp_damage).to eq(minor: 8, moderate: 4)
      wait(600)
      expect(target.state.hp_damage).to eq(minor: 2, moderate: 2)
      expect(target.active_effect_names).not_to include('regrowth')
    end

    it 'mends a turn once when the fight ends in the middle of it' do
      cast('Regrowth')
      es.send(:turn_start_upkeep, es.combatant(@target[:id]))
      wait(1)
      expect(target.state.hp_damage[:minor]).to eq(11)
    end

    it 'mends nothing in the dead' do
      cast('Regrowth')
      target.state.hp_damage = { major: 900 }
      wait(10)
      expect(target.state.hp_damage).to eq(major: 900)
    end
  end
end
