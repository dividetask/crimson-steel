require 'spec_helper'
require_relative '../app'

# docs/project/action_flow.md → the outcome line names a creature the action took out.
RSpec.describe 'down_line' do
  let(:h) { Sinatra::Application.new! }
  let(:es) { double('state', combatants: [{ id: 1 }, { id: 2 }, { id: 3 }]) }
  let(:down) { [] }
  let(:dead) { [] }

  before do
    allow(h).to receive(:encounter_state).and_return(es)
    allow(es).to receive(:down_from_damage?) { |id| down.include?(id) }
    allow(es).to receive(:creature_dead?) { |id| dead.include?(id) }
    allow(es).to receive(:combatant) { |id| { id: id } }
    allow(h).to receive(:tracker_name) { |c| { 1 => 'Olga', 2 => 'Half-Orc Soldier', 3 => 'Orc Captain' }[c[:id]] }
  end

  it 'names each creature taken out since, and only those' do
    before = h.downed_ids
    down.push(2)
    expect(h.down_line(before)).to eq('Half-Orc Soldier collapses from their wounds.')
    before = h.downed_ids
    down.push(3); dead.push(3)
    expect(h.down_line(before)).to eq('Orc Captain is killed.')
    expect(h.down_line(h.downed_ids)).to be_nil
  end
end
