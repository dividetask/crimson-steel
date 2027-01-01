require 'spec_helper'
require 'abilities'
require 'creatures'

# The author's rulings of 2026-12-30 (thread log of session_013XLu2bWop2LSEvnczHFjdj).
RSpec.describe 'Web' do
  def version(tier) = Abilities.lookup('Web', axis_index: tier)

  it 'hampers, then holds, then pins' do
    outcome = ->(s) { Array(s).first.values_at('fail', 'fumble') }
    expected = [['hampered', nil], %w[hampered held], ['held', nil], %w[held pinned]]
    expect((0..3).map { |t| outcome.(version(t)['save']) }).to eq(expected)
    (1..3).each do |t|
      %w[on_enter on_end_of_turn].each { |k| expect(outcome.(version(t)['area'][k])).to eq(expected[t]) }
    end
  end

  it 'poisons at Tier 3 alone, with spider venom' do
    expect((0..3).map { |t| version(t)['affliction'] }).to eq([nil, nil, nil, 'spider_venom'])
  end

  it 'is conjuration for Arcana, Druidic and the Cunning and Trickery domains' do
    series = Abilities.catalog.ability('Web')
    expect(series.values_at('school', 'subschool')).to eq(%w[convergence conjuration])
    expect(series['skills']).to eq(%w[arcana druidic])
    expect(series['domains']).to eq(%w[Cunning Trickery])
  end
end

RSpec.describe 'Mind-affecting' do
  it 'marks every Enchantment Spell, and the two that touch a mind by telepathy' do
    spells = Abilities.catalog.catalog.select { |_, e| e['type'] == 'spell' }.keys
    versions = spells.flat_map { |n| Array.new(Abilities.catalog.variant_count(n)) { |i| Abilities.lookup(n, axis_index: i) } }
    marked, rest = versions.partition { |v| Array(v['properties']).include?('mind_affecting') }
    others = marked.reject { |v| v['school'] == 'enchantment' }.map { |v| v['name'] }
    expect(others).to contain_exactly('Message', 'Telepathy', 'Linked Minds', 'Shared Mind', 'Trivial Surface Thoughts',
                                      'Lesser Surface Thoughts', 'Standard Surface Thoughts', 'Improved Surface Thoughts')
    expect(rest.map { |v| v['school'] }).not_to include('enchantment')
  end
end
