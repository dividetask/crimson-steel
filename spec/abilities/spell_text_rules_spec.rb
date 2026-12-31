require 'spec_helper'
require 'abilities'
require 'creatures'
require 'spell_detail'

# abilities_design.md → Catalog Ability: `skills` defaults to none.
RSpec.describe 'A Spell that names no casting Skill' do
  let(:spells) { Abilities.catalog.catalog.select { |_, e| e['type'] == 'spell' } }

  it 'has a domain, so a Cleric can learn it' do
    unnamed = spells.select { |_, e| Array(e['skills']).empty? }
    expect(unnamed.keys).to contain_exactly('Divine Favor', 'Spiritual Weapon')
    expect(unnamed.values).to all(include('domains' => be_any))
  end

  it 'has no Invocation beside a domain, so Sacred Rites draws none of them' do
    both = spells.select { |_, e| Array(e['domains']).any? && Array(e['skills']).include?('invocation') }
    expect(both).to be_empty
  end

  it 'is no Wizard or Sorcerer Spell' do
    %w[wizard sorcerer].each do |key|
      pool = Creatures::SpellPoints.allowed_series(Creatures::Advancement.look_up_class(key)['spell_selection'])
      expect(pool).to include('Scry', 'Message', 'Confusion')
      expect(pool).not_to include('Divine Favor')
    end
    expect(Creatures::Deities.candidate_series(nil, ['War'])).to include('Divine Favor')
  end
end

RSpec.describe 'Spell rules the text relies on' do
  it 'Standard Charm charms its target' do
    expect(Abilities.lookup('Charm', axis_index: 2)['save'].first).to include('fail' => 'charmed')
  end

  it 'Healing Word has no Scroll' do
    expect(Abilities.lookup('Healing Word', axis_index: 1)['items']).not_to include('scroll')
    expect(Equipment.catalog.generated_forms).not_to have_key('Scroll of Healing Word')
  end

  it 'explains a destroyed soul beside Death Knell' do
    names = SpellDetail.view(Abilities.lookup('Death Knell', axis_index: 1))[:conditions].map { |c| c[:name] }
    expect(names).to include('Destroyed Soul')
  end

  it 'an observer sees through a Disguise with an Intelligence save, and nothing is laid on its caster' do
    4.times do |i|
      save = Abilities.lookup('Disguise', axis_index: i)['save'].first
      expect(save).to include('attribute' => 'int', 'save_target' => 'observers', 'fail' => '0')
    end
  end
end
