require 'spec_helper'
require 'abilities'
require 'creatures'

# The author's text of 2026-12-30 (thread log of session_013XLu2bWop2LSEvnczHFjdj).
RSpec.describe 'Trailsense and Trackless Step' do
  def version(tier) = Abilities.lookup('Trailsense', axis_index: tier)

  it 'has four Tiers that reach further, last longer and take less time to cast' do
    expect((0..3).map { |t| version(t)['name'] }).to eq(['Faint Trailsense', 'Keen Trailsense', 'Greater Trailsense', 'True Trailsense'])
    expect((0..3).map { |t| version(t)['duration'] }).to eq(['rank minutes', 'rank*10 minutes', 'rank hours', 'rank hours'])
    expect((0..3).map { |t| version(t)['activation_time'] }).to eq(['10 minutes', '5 minutes', '2 turns', '1 turn'])
    expect((0..3).map { |t| version(t)['area']['size'] }).to eq(['rank', '2*rank', '8*rank', '16*rank'])
  end

  it 'belongs to Arcana, Druidic and the Nature domain' do
    series = Abilities.catalog.ability('Trailsense')
    expect(series['skills']).to eq(%w[arcana druidic])
    expect(series['domains']).to eq(['Nature'])
  end

  it 'gives every Druid Trackless Step at Class Level 2, a Ranger too' do
    granted = lambda do |key, level|
      rec = Creatures::Record.normalize({ 'id' => 1, 'name' => 'D', 'race' => 'human', 'attributes' => %w[str dex con int wis cha].to_h { |a| [a, 10] },
                                        'advancement' => { 'classes' => { key => { 'level' => level } } } })
      Creatures::Accessor.new(rec).granted_abilities.map { |g| g[:name].to_s }
    end
    expect(granted.('druid', 1)).not_to include('trackless_step')
    expect(granted.('druid', 2)).to include('trackless_step')
    expect(granted.('ranger', 3)).to include('trackless_step')
  end
end
