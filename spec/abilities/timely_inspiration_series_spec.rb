require 'spec_helper'
require 'abilities'
require 'creatures'
require 'equipment'
require 'store_spell_items'
require 'dice_resolution'

# The author's rulings of 2026-12-30 (thread log of session_013XLu2bWop2LSEvnczHFjdj).
RSpec.describe 'Timely Inspiration, the series' do
  def version(tier) = Abilities.lookup('Timely Inspiration', axis_index: tier)

  it 'is a reaction for Bards, and Clerics of Glory and Hope' do
    expect((0..3).map { |t| version(t)['activation_time'] }.uniq).to eq(['reaction'])
    series = Abilities.catalog.ability('Timely Inspiration')
    expect(series['skills']).to eq(%w[perform_brass perform_dance perform_sing])
    expect(series['domains']).to eq(%w[Glory Hope])
    expect(Creatures::Advancement.spell_pool(%w[arcana craft_ druidic invocation]).map { |s| s[:series] })
      .not_to include('Timely Inspiration')
  end

  it 'is offered on any turn, but for Tier 1, which has its own step in an attack' do
    expect((0..3).map { |t| version(t)['reaction_trigger'].to_s.empty? }).to eq([true, false, true, true])
  end

  it 'has a Wand and no Scroll' do
    expect((0..3).map { |t| version(t)['items'] }).to all(include('wand').and(satisfy { |i| !i.include?('scroll') }))
    expect(Equipment.catalog.definition_of('Scroll of Timely Inspiration')).to be_nil
    expect(StoreSpellItems.builder(Equipment.catalog)[:spells].map { |s| s[:name] }).not_to include('Timely Inspiration')
  end

  # Rallying Cry gives an ally +2 and its foe -2. The +2 crosses to the foe as
  # another -2, of the same type: only one counts.
  it 'costs the foe of Rallying Cry 2, not 4' do
    tn = ->(*list) { DiceResolution.compute_target_number(list)[:tn] }
    expect(tn.(['Morale', -2], ['Morale', -2])).to eq(tn.(['Morale', -2]))
  end
end
