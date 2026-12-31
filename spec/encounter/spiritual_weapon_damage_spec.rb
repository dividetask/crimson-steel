require 'spec_helper'
require 'rack/test'
require 'tmpdir'
require_relative '../../app'

# Spiritual Weapon's strike deals the default Spell damage: Quarter Mod of the
# casting stat at Tiers 0–1, Half Mod from Tier 2 (spells.yaml `damage_mod`),
# + every bonus of the strike's roll: its +N, Competency, Inherent and Items
# (author, 2026-12-31).
RSpec.describe 'Spiritual Weapon strike base damage' do
  let(:tmp) { Dir.mktmpdir('sw-damage') }
  let(:pc)  { Creatures.player_controlled.find { |c| Creatures.lookup(c[:id]).record[:classes].key?('cleric') } }
  let(:acc) { Creatures.lookup(pc[:id]) }
  let(:helpers) { Sinatra::Application.new! }

  before do
    cond = Hash.new { |h, id| h[id] = Conditions::Instance.new }
    Encounter.state = Encounter::State.new(
      {}, data_path: File.join(tmp, 'encounter.json'),
      creature_lookup: ->(id) { Creatures.lookup(id) }, conditions_for: ->(id) { cond[id] }
    )
    Encounter.state.reconcile_pcs([pc[:id]])
    @me = Encounter.state.combatants.first
  end

  after { FileUtils.remove_entry(tmp) if File.exist?(tmp) }

  def strike_base(name, tier)
    Encounter.state.send(:begin_concentration, @me[:id], spell_name: name, source: 'x', spell_tier: tier,
                         cast_skill: 'invocation', mode: 'auto', reservoir_reset: 'persistent', initial_reservoir: 0)
    helpers.spell_strike_damage({ 'defense' => { 'choice' => 'parry' } }, @me[:id], name)
  end

  let(:wis)  { acc.attribute_value(:wis).to_i }
  let(:comp) { (helpers.roll_inputs_for(acc, 'invocation')[:competency_modifier] || [nil, 0])[1].to_i }

  let(:inherent) { acc.tier }

  it 'adds Quarter Mod and no +N at Tier 0' do
    expect(strike_base('Trivial Spiritual Weapon', 0)).to eq(wis / 4 + comp + inherent)
  end

  it 'adds Quarter Mod at Tier 1' do
    expect(strike_base('Lesser Spiritual Weapon', 1)).to eq(wis / 4 + 1 + comp + inherent)
  end

  it 'adds Half Mod at Tier 2' do
    expect(strike_base('Standard Spiritual Weapon', 2)).to eq(wis / 2 + 2 + comp + inherent)
  end
end
