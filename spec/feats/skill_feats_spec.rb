require 'spec_helper'
require 'creatures'
require 'feats'
require_relative '../creatures/fixtures'

# docs/common/feats/feats.yaml → Skill Feats; feat_lists.yaml → skill_feat.
RSpec.describe 'Skill Feats' do
  fx = CreaturesFixtures

  def acc(record) = Creatures::Accessor.new(record)
  def comp(a, key) = Proficiencies::Compute.roll_inputs(key: key, creature: a)[:competency_modifier][1]

  let(:vex) { fx.vex } # Arcane Trickster 4: Stealth 6 ranks, Arcana 4

  it 'every trained Skill no other Grant names earns Skill Feat Slots' do
    rows = Feats.slots(acc(vex)).select { |s| s[:grant] == 'skill_feat' }
    expect(rows.map { |s| s[:skill] }).to include('stealth', 'game_board')
    expect(rows.map { |s| s[:skill] }).not_to include('arcana')
    expect(Feats.grant_offered(Feats.grant('skill_feat')).map { |o| o[:name] })
      .to contain_exactly('Skill Specialization', 'Methodical', 'Multidisciplinary')
    expect(Feats.grant_offered(Feats.grant('arcana_feat')).map { |o| o[:name] }).to include('Skill Specialization')
  end

  it 'a Skill with Feats of its own offers them with the Skill Feats' do
    names = ->(grant) { Feats.grant_offered(Feats.grant(grant)).map { |o| o[:name] } }
    expect(names.call('athletics_feat')).to include('Trip', 'Knock Back', 'Grab', 'Swift Climber', 'Skill Specialization')
    expect(names.call('martial_feat')).not_to include('Trip', 'Knock Back', 'Grab', 'Saturation Resistance')
    expect(names.call('acrobatics_feat')).to include('Sure-Footed')
    expect(names.call('appraisal_feat')).to include('Arcane Touch')
    expect(names.call('craft_feat')).to include('Thrifty', "Tinker's Touch")
    expect(names.call('disguise_feat')).to include('Quick Change', 'Mimic')
    offered = Feats.grants.keys.flat_map { |g| names.call(g) }
    expect(offered).not_to include('Saturation Resistance')
  end

  it 'Skill Specialization is held for a part and changes no roll' do
    base = comp(acc(vex), 'stealth')
    held = vex.merge(feats: [{ name: 'Skill Specialization', grant: 'skill_feat', skill: 'stealth', choice: 'hiding' }])
    expect(comp(acc(held), 'stealth')).to eq(base)
    expect(Feats.choice_question(acc(vex), 'Skill Specialization')[:kind]).to eq('text')
  end

  it 'Multidisciplinary advances the Skill at the fastest rate among the Classes' do
    rec = fx.record(classes: { fighter: { level: 3, skills: %w[arcana] }, wizard: { level: 3, skills: %w[arcana] } })
    expect(acc(rec).ranks_for('arcana')).to eq(3 + 5) # fighter unaligned, wizard aligned
    md = rec.merge(feats: [{ name: 'Multidisciplinary', grant: 'arcana_feat' }])
    expect(acc(md).ranks_for('arcana')).to eq(5 + 5)
  end

  it 'total Competency counts Training from Abilities' do
    a = acc(vex)
    allow(a).to receive(:aggregated_modifiers).with(target: 'skill')
      .and_return([{ type: 'Training', amount: 1, descriptors: ['stealth'] }])
    expect(Feats.skill_competency(a, 'stealth')).to eq(comp(acc(vex), 'stealth') + 1)
  end
end
