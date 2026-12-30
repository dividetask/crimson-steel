require 'spec_helper'
require_relative '../app'

# docs/project/android_app.md → Sheet
RSpec.describe SheetLayout do
  it 'writes the parts of an Attribute as a sum' do
    parts = [{ label: 'base', amount: 19 }, { label: 'inherent', amount: 2 },
             { label: 'Enhancement', amount: 1 }, { label: 'damage', amount: -4 }]
    expect(described_class.parts_text(parts)).to eq('19 base + 2 inherent + 1 Enhancement - 4 damage')
  end

  it 'counts only parts beyond the Attribute\'s own as changes' do
    own = [{ label: 'base', amount: 10 }, { label: 'racial', amount: -2 }, { label: 'feat', amount: 1 }]
    expect(described_class.attribute_change(own)).to eq(up: false, down: false)
    expect(described_class.attribute_change(own + [{ label: 'Enhancement', amount: 2 }])).to eq(up: true, down: false)
    expect(described_class.attribute_change(own + [{ label: 'damage', amount: -1 }])).to eq(up: false, down: true)
  end

  it "describes each Attribute as the player's manual does" do
    chapter = CommonDocs.render_design(CommonDocs.find('creatures'), audience: :player)
    ClassList::ATTR_NAMES.each_value do |name|
      text = described_class.attribute_description(name)
      expect(text).not_to be_nil, name
      expect(chapter).to include("<td>#{name}</td>"), name
      expect(chapter.gsub('’', "'")).to include(text.gsub('’', "'"))
    end
    expect(described_class.attribute_description('Luck')).to be_nil
  end

  it 'gives the best Category of the Classes that train a Skill' do
    acc = double(rank_sources: [{ rate: :unaligned }, { rate: :aligned }, { rate: nil }])
    expect(described_class.rate_letter(acc, 'stealth')).to eq('A')
    expect(described_class.rate_letter(double(rank_sources: [{ rate: nil }]), 'stealth')).to be_nil
  end

  it 'leaves the level off a single Class and lists each of several' do
    one = double(leveling_classes: { 'bard' => { level: 6 } }, total_level: 6, race: 'halfling')
    two = double(leveling_classes: { 'bard' => { level: 2 }, 'cleric' => { level: 4 } }, total_level: 6, race: 'halfling')
    expect(described_class.header(one, 2)).to eq('Tier 2, Level 6 Halfling Bard')
    expect(described_class.header(two, 2)).to eq('Tier 2, Level 6 Halfling Bard 2/Cleric 4')
    expect(described_class.header(one, nil)).to eq('Level 6 Halfling Bard')
  end

  it 'lists effects, Afflictions, Major / Moderate HP damage and all Ability Damage' do
    state = double(hp_damage: { minor: 3, moderate: 2, major: 1 })
    allow(state).to receive(:ability_damage_at) { |sev| sev == :major ? { str: 4 } : { dex: 1 } }
    allow(Conditions.store).to receive(:instance_for).and_return(double(state: state))
    out = described_class.conditions(double(id: 1), [{ name: 'Prone' }],
                                     [{ name: 'Poison', potency: 3, save: 'Constitution save each round' }])
    expect(out.map { |c| c[:name] }).to eq(['Prone', 'Poison', 'Major damage', 'Major Strength damage',
                                           'Moderate damage', 'Moderate Dexterity damage',
                                           'Minor Dexterity damage'])
    expect(out.find { |c| c[:name] == 'Major damage' }[:detail]).to eq('1')
  end
end
