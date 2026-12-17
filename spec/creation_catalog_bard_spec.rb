require 'spec_helper'
require_relative '../app'

# docs/project/player_creation.md → Skills: a Bard's advice and each Perform type's details.
RSpec.describe 'Creation catalog for a Bard picking Skills' do
  let(:catalog) { PlayerCreation.catalog }

  it 'gives the Bard its Skill advice' do
    expect(catalog[:skill_advice]['bard']).to start_with('Choosing the right performance types')
  end

  it 'lists each Perform type with its own spells and its Versatile Performance Skills' do
    sing = catalog[:perform_details]['perform_sing']
    expect(sing[:versatile]).to eq(['Deception', 'Sense Motive'])
    expect(sing[:spells].map { |s| s[:name] }).to include('Mockery')
    expect(sing[:spells].find { |s| s[:name] == 'Mockery' }[:description]).to eq('Words that wound.')
    expect(catalog[:perform_details].keys).to include('perform_oratory', 'perform_ventriloquism')
  end
end
