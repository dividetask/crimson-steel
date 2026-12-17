require 'spec_helper'
require_relative '../app'

# Troubleshooting issue 5: a check-based Special takes the Perform its user is best at.
RSpec.describe 'Encounter::Special.check_skills order' do
  let(:acc) do
    double('acc', record: {}, trained_skills: %w[perform_sing perform_percussion])
  end
  let(:raw) { { 'skills' => ['perform_'], 'luck_grant' => 'check_successes' } }

  it 'puts the Perform with an equipped bonus first' do
    allow(Proficiencies::Compute).to receive(:roll_inputs) do |key:, creature:|
      out = { dice_cap: 6, competency_modifier: ['Competency', 2] }
      out[:skill_modifiers] = [['Enhancement', 1]] if key == 'perform_percussion'
      out
    end
    expect(Encounter::Special.check_skills(acc, raw).map { |r| r[:key] }).to eq(%w[perform_percussion perform_sing])
  end

  it 'keeps the trained order on a tie' do
    allow(Proficiencies::Compute).to receive(:roll_inputs).and_return(dice_cap: 6, competency_modifier: nil)
    expect(Encounter::Special.check_skills(acc, raw).map { |r| r[:key] }).to eq(%w[perform_sing perform_percussion])
  end
end
