require 'spec_helper'
require 'proficiencies'

RSpec.describe 'Proficiencies.look_up (Prefix Match)', type: :model do
  it 'exact match wins' do
    expect(Proficiencies.look_up('athletics')['attribute']).to eq('str')
  end

  it 'Set Instance resolves to the family entry' do
    expect(Proficiencies.look_up('perform_dance')['attribute']).to eq('cha')
  end

  it 'a Defined Skill has its own description; any other instance has the family\'s' do
    family = Proficiencies.look_up('lore_')
    expect(Proficiencies.look_up('lore_history')).to include('attribute' => 'int', 'description' => a_string_starting_with('Knowledge of past events'))
    expect(Proficiencies.look_up('lore_cheese')['description']).to eq(family['description'])
  end

  it 'lists the Defined Skills among the Skills that can be rolled, never a bare Set Skill' do
    keys = Proficiencies.concrete_keys
    expect(keys).to include('athletics', 'lore_history', 'lore_local', 'perform_sing')
    expect(keys).not_to include('lore_', 'perform_', 'craft_')
    expect(Proficiencies.defined_keys('craft_')).to include('craft_alchemy', 'craft_carpentry')
    expect(Proficiencies.defined_keys('profession_')).to include('profession_merchant')
  end

  it 'no Spell or Class casts with a Lore skill; every Perform skill a Spell names is defined' do
    spells  = YAML.safe_load_file(File.expand_path('../../docs/common/abilities/spells.yaml', __dir__))
    casting = spells.values.grep(Hash).flat_map { |sp| Array(sp['skills']) }.uniq
    classes = YAML.safe_load_file(File.expand_path('../../docs/common/creatures/creatures_advancement.yaml', __dir__))
    casting += classes.to_s.scan(/"casting_skill"\s*=>\s*"([^"]+)"/).flatten
    expect(casting.grep(/\Alore_/)).to eq([])
    expect(casting.grep(/\Aperform_./) - Proficiencies.defined_keys('perform_')).to eq([])
    expect(Proficiencies.look_up('lore_nature')['description']).to include('no survival skills')
  end

  it 'reads a merged Skill as the Skill it was merged into' do
    expect(Proficiencies.current_keys(%w[survival nature ride religion stealth]))
      .to eq(%w[survival handle_animal lore_religion stealth])
    Proficiencies.merged.each do |old, now|
      expect(Proficiencies.skills).not_to have_key(old)
      expect(Proficiencies.look_up(now)).not_to be_nil
    end
  end

  it 'unknown key returns nil' do
    expect(Proficiencies.look_up('homebrew_skill')).to be_nil
  end

  it 'attribute_for returns the driving attribute symbol' do
    expect(Proficiencies.attribute_for('martial')).to eq(:dex)
    expect(Proficiencies.attribute_for('craft_alchemy')).to eq(:int)
  end
end
