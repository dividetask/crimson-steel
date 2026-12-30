require 'spec_helper'
require_relative '../app'

# The sheet's `ritual_skills`: the spell screen warns that a long spell can
# already be cast as a Ritual only with one of them (docs/project/player_creation.md → Spells).
RSpec.describe 'ritual_skills on the sheet' do
  def ritual_skills(id) = Sinatra::Application.new!.api_ritual_skills(Creatures.lookup(id))

  it 'gives a Wizard Arcana' do
    expect(ritual_skills(3)).to eq(['Arcana'])          # Lira, Wizard 3
  end

  it "gives a Cleric Invocation, through Sacred Rites" do
    expect(ritual_skills(7)).to eq(['Invocation'])      # Thora, Cleric 4
  end

  it 'gives a Barbarian none' do
    expect(ritual_skills(8)).to eq([])                  # Garroth, Barbarian 4
  end
end
