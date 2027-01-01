require 'spec_helper'
require 'action_flow'
require 'encounter'
require 'abilities'

# encounter_design.md → Critical Modifier For → Emotional effects.
RSpec.describe 'Emotional effects count an Ace as 3' do
  it 'scores a Roll by what its Aces count for' do
    expect(ActionFlow.dois([10, 7, 1], 7, 0)).to eq(2)
    expect(ActionFlow.dois([10, 7, 1], 7, 0, -1, 3)).to eq(3)
  end

  it 'has the descriptor on every version that deals emotional damage' do
    missing = Abilities.list(type: 'spell').flat_map do |sp|
      Array(sp['tier']).each_index.filter_map do |i|
        v = Abilities.lookup(sp['name'], axis_index: i) or next
        types = [v['damage_type'], v.dig('turn_save', 'damage_type'), (v['area']['damage_type'] if v['area'].is_a?(Hash))].flatten
        "#{sp['name']} #{i}" if types.include?('emotional') && !Array(v['descriptors']).include?('emotional')
      end
    end
    expect(missing).to eq([])
  end

  it 'keeps the darkness descriptor of Pitch Darkness beside it, at Tier 3 alone' do
    expect(Abilities.lookup('Darkness', axis_index: 3)['descriptors']).to eq(%w[darkness emotional])
    expect(Abilities.lookup('Darkness', axis_index: 2)['descriptors']).to eq(%w[darkness])
  end
end
