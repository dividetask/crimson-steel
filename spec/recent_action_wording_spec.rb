require 'spec_helper'
require_relative '../app'

# docs/tablet_design/cards.md → Recent Action: the short form of an attack's line.
RSpec.describe 'Recent Action wording' do
  let(:flow) do
    ActionFlow.new(kind: 'attack', category: 'main', actor_id: 1, actor_name: 'Banshee', turn_key: 't', blob: nil,
                   declare: [['target', 2]], summary: 'x', names: { 1 => 'Banshee', 2 => 'Lysander' })
  end
  let(:helpers) { Sinatra::Application.new! }

  before { allow(flow).to receive(:action_name).and_return('Claw') }

  it 'says critically hit, with the major damage, when the hit did major damage' do
    line = helpers.attack_outcome(flow, { hit: true, damage: 8, damage_type: 'slashing', severity_map: { major: 2, minor: 6 } })
    expect(line).to eq('Banshee critically hit Lysander with Claw for 8 slashing damage (2 major damage).')
  end

  it 'says hit otherwise' do
    line = helpers.attack_outcome(flow, { hit: true, damage: 8, damage_type: 'slashing', severity_map: { minor: 8 } })
    expect(line).to eq('Banshee hit Lysander with Claw for 8 slashing damage.')
  end

  it 'tells the target it cannot dodge, and why' do
    flow.runner = { cannot_why: 'flatfooted' }
    expect(helpers.recent_cannot_line(flow, [2])).to eq('Banshee is attacking you, you cannot dodge (Flatfooted)')
    expect(helpers.recent_cannot_line(flow, [9])).to eq('Banshee is attacking Lysander, Lysander cannot dodge (Flatfooted)')
  end
end
