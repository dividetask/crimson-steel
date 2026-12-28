require 'spec_helper'
require_relative '../app'

# docs/project/action_flow.md → the outcome line of a cast.
RSpec.describe 'The outcome line of a cast' do
  Flow = Struct.new(:actor_name, :action_name, :kind, :target_id) do
    def name_of(id) = { 2 => 'Olga', 3 => 'Lysander' }[id]
  end

  let(:helpers) { Sinatra::Application.new! }
  let(:flow) { Flow.new('Stumpy', 'Heal', 'cast', 2) }

  it 'names the Oversaturated targets a healing Spell did nothing for' do
    result = { spell: 'Heal', targets: [{ id: 2, oversaturated: true }, { id: 3 }] }
    expect(helpers.send(:cast_outcome, flow, result))
      .to eq('Stumpy cast Heal on Olga. It restored nothing to Olga: too much magic toxicity.')
  end

  it 'says nothing more when the Spell landed' do
    expect(helpers.send(:cast_outcome, flow, { spell: 'Heal', targets: [{ id: 2 }] })).to eq('Stumpy cast Heal on Olga.')
  end
end
