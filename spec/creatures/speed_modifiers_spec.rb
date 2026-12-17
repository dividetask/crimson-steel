require 'spec_helper'
require 'creatures'
require 'creatures/advancement'
require 'creature_modifiers'
require 'abilities'
require 'tmpdir'
require_relative 'fixtures'

# creatures_design.md → Get Aggregated Modifiers, Get Speed.
RSpec.describe 'Aggregated Modifiers and Speed', type: :model do
  include CreaturesFixtures

  let(:tens) { { str: 10, dex: 10, con: 10, int: 10, wis: 10, cha: 10 } }

  def human(classes = {})
    Creatures::Accessor.new(record(id: 77, name: 'Runner', race: 'human', tier: 1, attributes: tens,
                                   tags: ['player_character'], classes: classes))
  end

  it 'lists what an always-on Granted Ability adds' do
    expect(human(barbarian: { level: 1 }).aggregated_modifiers(target: 'speed'))
      .to eq([{ target: 'speed', type: 'Morale', descriptors: [], amount: 10, source: 'fast_movement' }])
    expect(human(fighter: { level: 1 }).aggregated_modifiers(target: 'speed')).to eq([])
  end

  it 'adds Fast Movement to a Barbarian\'s Speed' do
    expect(human(fighter: { level: 1 }).speed).to eq(30)
    expect(human(barbarian: { level: 1 }).speed).to eq(40)
  end

  it 'adds a Race\'s Fast Movement the same way (a goblin: 25 + 10)' do
    expect(accessor(race: 'goblin', tier: 0, attributes: tens).speed).to eq(35)
  end

  it 'counts one Bonus Type once: Fast Movement from a Race and from a Class do not add up' do
    goblin = Creatures::Accessor.new(record(id: 78, name: 'Gob', race: 'goblin', tier: 1, attributes: tens,
                                            classes: { barbarian: { level: 1 } }))
    expect(goblin.speed).to eq(35)
  end

  it 'adds the Speed an Active Effect gives, stacked with the rest by Bonus Type' do
    require 'conditions'
    dir = Dir.mktmpdir('speed')
    was = Conditions.store
    Conditions.store = Conditions::Store.new({}, data_path: File.join(dir, 'c.json'))
    cast = { 'target_key' => 'speed', 'bonus_type' => 'Guidance', 'amount' => 30, 'source_id' => 'spell:expeditious_retreat' }
    Conditions.store.instance_for('77').apply_effect(cast)
    expect(human(fighter: { level: 1 }).speed).to eq(60)
    expect(human(barbarian: { level: 1 }).speed).to eq(70) # Morale 10 + Guidance 30
    Conditions.store.instance_for('77').apply_effect(cast.merge('bonus_type' => 'Morale', 'amount' => 5, 'source_id' => 'x'))
    expect(human(barbarian: { level: 1 }).speed).to eq(70) # the Morale 5 is under Fast Movement's 10
  ensure
    Conditions.store = was
    FileUtils.remove_entry(dir) if dir
  end

  it 'adds nothing for a Spell the Creature merely knows (Expeditious Retreat)' do
    a = human(fighter: { level: 1 })
    allow(a).to receive(:granted_abilities).and_return([{ name: 'Expeditious Retreat', source: 'class:wizard' }])
    expect(a.aggregated_modifiers(target: 'speed')).to eq([])
    expect(a.speed).to eq(30)
  end
end
