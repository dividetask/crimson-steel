require 'spec_helper'
require 'tmpdir'
require 'creatures'
require 'data_migrations'

# lib/data_migrations.rb → 2026-12-08-vessa-evocation.
RSpec.describe 'DataMigrations: Vessa Thornbridge trains Evocation' do
  EXAMPLE_PCS = File.expand_path('../docs/common/creatures/creatures_data_pcs.example.yaml', __dir__)

  around(:each) do |ex|
    Dir.mktmpdir('vessa') do |dir|
      @dir = dir
      Creatures::Dataset.data_dir = dir
      ex.run
    ensure
      Creatures::Dataset.reset!
    end
  end

  let(:change) { DataMigrations::MIGRATIONS.fetch('2026-12-08-vessa-evocation') }

  def skills
    Creatures::Dataset.all.values.find { |r| r[:name] == 'Vessa Thornbridge' }[:classes]['sorcerer'][:skills]
  end

  # The campaign's own copy of the example characters, taken before the swap.
  def keep_an_older_copy
    older = File.read(EXAMPLE_PCS).sub("          skills:\n            - evocation\n            - deception",
                                       "          skills:\n            - arcana\n            - deception")
    File.write(File.join(@dir, 'creatures_data_pcs.yaml'), older)
  end

  it 'writes nothing for a campaign that reads her from the examples' do
    expect(change.call).to eq('Vessa Thornbridge already trains Evocation')
    expect(Dir.children(@dir)).to be_empty
  end

  it 'swaps it in the copy a campaign keeps, once, and saves the file' do
    keep_an_older_copy
    expect(skills).to eq(%w[arcana deception persuasion intimidate])
    expect(change.call).to eq('Vessa Thornbridge trains Evocation in place of Arcana')

    Creatures::Dataset.reset!
    Creatures::Dataset.data_dir = @dir
    expect(skills).to eq(%w[evocation deception persuasion intimidate])
    expect(change.call).to eq('Vessa Thornbridge already trains Evocation')
  end

  it 'leaves a Vessa who gave up Arcana for something else' do
    keep_an_older_copy
    skills[0] = 'planes'
    expect(change.call).to eq('Vessa Thornbridge has no Arcana to give up; left as she is')
    expect(skills).to eq(%w[planes deception persuasion intimidate])
  end
end
