require 'spec_helper'
require 'abilities'
require 'equipment'
require 'store_spell_items'

# The author's rulings of 2026-12-30 (thread log of session_013XLu2bWop2LSEvnczHFjdj).
RSpec.describe 'Blink' do
  def version(tier) = Abilities.lookup('Blink', axis_index: tier)

  it 'is a reaction at Tier 1 alone' do
    expect((0..3).map { |t| version(t)['activation_time'] }).to eq(%w[main reaction main main])
  end

  it 'reaches willing creatures within 10 feet at Tier 3, with no Zone' do
    expect(version(3)['area']).to include('size' => 2, 'anchor' => 'caster', 'zone' => false)
    expect(version(3)['target']).to be_nil
  end

  it 'belongs to Arcana, Woodwind and the Travel domain' do
    series = Abilities.catalog.ability('Blink')
    expect(series['skills']).to include('arcana', 'perform_woodwind')
    expect(series['domains']).to eq(['Travel'])
  end

  it 'has no Scroll of Flicker, in the catalog or the store' do
    expect((0..3).map { |t| version(t)['items'].include?('scroll') }).to eq([true, false, true, true])
    expect(version(1)['items']).to include('wand')
    catalog = Equipment.catalog
    row = StoreSpellItems.builder(catalog)[:spells].find { |s| s[:name] == 'Blink' }
    expect(row[:tiers].map { |t| t[:scroll].nil? }).to eq([false, true, false, false])
    expect(StoreSpellItems.fields('Blink', 'scroll', 1, catalog)).to eq(error: 'invalid tier')
    expect(StoreSpellItems.fields('Blink', 'scroll', 2, catalog)).to have_key(:fields)
  end

  it 'defines ethereal on the spell screen' do
    expect(Abilities.catalog.config.instance_variable_get(:@data)['Spell Screen Terms']['Ethereal']).to eq(['ethereal'])
  end
end
