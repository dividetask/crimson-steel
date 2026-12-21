require 'spec_helper'
require 'tmpdir'
require_relative '../app'

# docs/common/creatures/creatures_design.md → Archetypes, with the Archetype
# Required Count of 1: every Class that has an Archetype takes one at level 3.
RSpec.describe 'Archetypes' do
  let(:ash)   { 1 } # Bard 3
  let(:thora) { 7 } # Cleric 4

  around(:each) do |ex|
    Dir.mktmpdir('archetypes') do |dir|
      Creatures::Dataset.reset!
      Creatures::Dataset.data_dir = dir
      ex.run
    ensure
      Creatures::Dataset.reset!
    end
  end

  before { Creatures::Dataset.load! }

  def rec(id) = Creatures::Dataset.get(id)

  it 'has to be taken by every Class that offers one, even a single option' do
    expect(Creatures::Config.archetype_required_count).to eq(1)
    expect(Creatures::LevelUp.archetypes(rec(ash), 'bard')).to eq(required: true, keys: %w[scoundrel mountebank loremaster])
    expect(Creatures::LevelUp.archetypes(rec(thora), 'cleric'))
      .to eq(required: true, keys: %w[mystic_theurge paladin prophet inquisitor gravewarden])
    expect(Creatures::LevelUp.apply(rec(ash), 'bard')).to eq('Choose an Archetype for Bard.')
  end

  it 'asks it first when a Bard levels up' do
    out = LevelUpWizard.walk(rec(ash), ['bard'])
    expect(out[:question]).to include(title: 'Bard Archetype', kind: 'one')
  end

  it 'never aligns a casting Skill the Archetype adds rather than inherits' do
    Creatures::Advancement.classes.each do |key, entry|
      parent = entry['parent_class'] or next
      inherited = Creatures::Advancement.casting_skill(parent)
      added = ([Creatures::Advancement.casting_skill(key)] +
               Creatures::Advancement.spell_lists(key).map { |_, sel, _| sel && sel['casting_skill'] }).compact.uniq - [inherited]
      added.each do |skill|
        probe = skill.end_with?('_') ? "#{skill}x" : skill
        expect(Proficiencies::Ranks.skill_rate(key, probe, trained: true).to_s).not_to eq('aligned'), "#{key}: #{skill}"
      end
    end
  end

  it 'changes only proficiencies and aligned Skills for a Paladin and a Scoundrel' do
    adv = ->(k) { Creatures::Advancement.look_up_class(k) }
    expect(adv['paladin']).to include('martial_advancement' => 'aligned')
    expect(adv['scoundrel']).to include('martial_advancement' => 'aligned')
    expect(adv['paladin']['abilities'].to_h.values.flatten).not_to include('mystic_theurgy')
  end

  it 'defines the abilities and the conditions they give' do
    effects = Conditions::Catalog.load.effect_names
    expect(effects.keys).to include('guileless', 'won_over')
    expect(effects['guileless'].to_s).to include('Circumstance')
  end
end
