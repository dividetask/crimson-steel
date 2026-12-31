require 'spec_helper'
require 'abilities'

# The author's text of 2026-12-30 (thread log of session_013XLu2bWop2LSEvnczHFjdj).
RSpec.describe 'Summon Mount' do
  def version(tier) = Abilities.lookup('Summon Mount', axis_index: tier)

  it 'waits for a spirit at every Tier, as Coalesce does' do
    expect((0..3).map { |t| version(t)['activation_time'] }.uniq).to eq(['1d10 turns'])
  end

  it 'lasts 10 minutes per rank at Tier 0, then hours' do
    expect((0..3).map { |t| version(t)['duration'] }).to eq(['rank*10 minutes', *['rank hours'] * 3])
  end

  it 'belongs to Arcana, Druidic and the Travel and Nature domains' do
    series = Abilities.catalog.ability('Summon Mount')
    expect(series['skills']).to include('arcana', 'druidic')
    expect(series['domains']).to eq(%w[Travel Nature])
  end

  it 'calls a wild animal spirit' do
    expect((0..1).map { |t| version(t)['description'] }).to all(include('wild animal spirit'))
  end

  it 'never says the mount serves willingly' do
    expect((0..3).map { |t| version(t)['description'] }.join).not_to include('willingly')
  end
end
