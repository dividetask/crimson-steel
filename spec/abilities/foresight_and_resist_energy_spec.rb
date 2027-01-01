require 'spec_helper'
require 'abilities'
require 'creatures'

# The author's rulings of 2026-12-30 (thread log of session_013XLu2bWop2LSEvnczHFjdj).
RSpec.describe 'Foresight, Resist Energy and Fear' do
  def version(name, tier) = Abilities.lookup(name, axis_index: tier)
  def text(name, tier) = version(name, tier)['description']

  it 'casts Foresight as a bonus action from Tier 1, without concentration' do
    expect((1..3).map { |t| version('Foresight', t)['activation_time'] }).to all(eq('bonus'))
    expect((0..3).map { |t| version('Foresight', t)['channel'] }).to all(be_nil)
  end

  it 'gives no bonus at Tier 0, then +1, +2 and +3, and asks 2 dice at Tier 3' do
    expect(text('Foresight', 0)).not_to include('Guidance')
    (1..3).each { |t| expect(text('Foresight', t)).to include("+#{t} Guidance bonus") }
    expect(text('Foresight', 3)).to include('at least 2 dice')
  end

  it 'takes 2, 5, 10 and 20 off the chosen energy, with +1, +2, +4 and +6 on saves' do
    [[2, 1], [5, 2], [10, 4], [20, 6]].each_with_index do |(less, bonus), t|
      expect(text('Resist Energy', t)).to start_with('Choose acid, cold, electricity or fire.')
      expect(text('Resist Energy', t)).to include("#{less} less damage", "+#{bonus} Guidance bonus on saves")
    end
  end

  it 'marks each energy spell with its descriptor' do
    { 'Acid' => 'acid', 'Cold' => 'cold', 'Electricity' => 'electricity', 'Fire' => 'fire' }.each do |name, energy|
      expect(version(name, 0)['descriptors']).to eq([energy])
    end
  end

  it 'gives Resist Energy to the Protection domain and Fear to Bards' do
    expect(Abilities.catalog.ability('Resist Energy')['domains']).to eq(%w[Protection Fire Tempest Water])
    (0..3).each { |t| expect(text('Resist Energy', t)).to include('through the Fire domain, it covers only fire; through Tempest, only electricity; through Water, only cold.') }
    expect(Creatures::SpellPoints.allowed_series(Creatures::Advancement.classes['bard']['spell_selection'])).to include('Fear')
    expect(Abilities.catalog.ability('Fear')['domains']).to eq(%w[Death Madness Darkness])
  end
end
