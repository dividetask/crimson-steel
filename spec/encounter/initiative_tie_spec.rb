require 'spec_helper'
require 'encounter/initiative'
require 'encounter/initiative_fudge'

# encounter_design.md → Initiative: with every die level, more dice act first.
RSpec.describe 'Initiative ties' do
  def order(*rows) = rows.sort_by { |r| Encounter::Initiative.sort_string(r) }

  it 'goes to the higher die, then to the one with more dice' do
    expect(order('86', '865', '8651', '87', 'X')).to eq(%w[X 87 8651 865 86])
    expect(order('9', '99')).to eq(%w[99 9])
  end

  it "is the same in the DM's turn-order fudge" do
    expect(Encounter::InitiativeFudge.target_order({ 1 => [8, 6], 2 => [8, 6, 5] }, {})).to eq([2, 1])
  end
end
