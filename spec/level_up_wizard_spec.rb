require 'spec_helper'
require_relative 'support/archetypes_before'
require 'tmpdir'
require_relative '../app'

# docs/common/ui/creatures_level_up_stub.md → The questions: what a level asks,
# one question at a time, for the page and the phone alike.
RSpec.describe LevelUpWizard do
  # Example Player Characters.
  let(:ash)     { 1 }  # Bard 3, Tier 1, Intelligence 15
  let(:thora)   { 7 }  # Cleric 4, Tier 2 (set by hand)
  let(:garroth) { 8 }  # Barbarian 4, Tier 2

  around(:each) do |ex|
    Dir.mktmpdir('level-up-wizard') do |dir|
      @dir = dir
      Creatures::Dataset.reset!
      Creatures::Dataset.data_dir = dir
      ex.run
    ensure
      Creatures::Dataset.reset!
    end
  end

  before { Creatures::Dataset.load! }
  include ArchetypesBefore
  before { keep_archetypes_as_before }

  def walk(id, *answers) = described_class.walk(Creatures::Dataset.get(id), answers)
  def values(out) = out[:question][:options].map { |o| o[:value] }
  # Versatile Performance: the Bard keeps the Skills it trains, Stealth included.
  def relearn = (Creatures::Dataset.get(ash)[:classes]['bard'][:skills] + ['stealth']).join(';')

  it 'asks first which Class gains the level: its own, then each it could add' do
    out = walk(ash)
    expect(out).to include(answers: [], summary: [])
    expect(out[:question]).to include(title: 'Which Class gains the level?', kind: 'one')
    expect(out[:question][:options].first).to eq(value: 'bard', label: 'Bard 3 → 4', held: 3)
    expect(out[:question][:options]).to include(value: 'fighter', label: 'Fighter 1', group: 'A new Class')
    expect(values(out)).not_to include('berserker', 'warrior')
  end

  it 'says what the level brings, then asks for every chosen bonus of the Tier-Up at once' do
    out = walk(ash, 'bard')
    expect(out[:summary]).to eq(['Bard 3 → 4', 'Tier 1 → 2', 'Gains Versatile Performance'])
    # creatures_design.md → Effective Attribute: a second pick on one Tier-Up gains half.
    expect(out[:question]).to include(title: '2 × Attribute +2', kind: 'attributes', count: 2, bonus: 2, again: 1)
    expect(values(out)).to eq(%w[str dex con int wis cha])
    expect(walk(ash, 'bard', 'cha')).to include(error: 'Choose 2.')
    expect(walk(ash, 'bard', 'cha;luck')).to include(error: 'Choose 2.')
  end

  it "sums up an Attuned Caster's new spells in one line" do
    gains = walk(ash, 'druid')[:summary].grep(/\AGains/)
    expect(gains).to contain_exactly(a_string_ending_with('every druidic spell of Tier 0 to 2'))
    expect(gains.first).to include('Druidic Spellcasting')
  end

  it 'asks for the Skills the level trains, a Set Skill by name' do
    out = walk(ash, 'bard', 'cha;cha')
    expect(out[:summary]).to include('Attributes: Charisma +3')
    expect(out[:question]).to include(title: 'Bard: 1 new Skill', kind: 'many', count: 1)
    perform = out[:question][:options].find { |o| o[:value] == 'perform_' }
    expect(perform).to include(label: 'Perform', group: 'Aligned', set: true)
    held = Creatures::Dataset.get(ash)[:classes]['bard'][:skills]
    expect(values(out)).not_to include(*held.reject { |s| s.start_with?('perform_', 'craft_', 'game_', 'profession_') })

    named = walk(ash, 'bard', 'cha;cha', 'perform_')
    expect(named[:question]).to include(title: 'Which Perform?', kind: 'text')
    done = walk(ash, 'bard', 'cha;cha', 'perform_', ' Sword-Dance ')
    expect(done[:summary]).to include('Bard trains Perform Sword Dance')
    expect(walk(ash, 'bard', 'cha;cha', 'perform_', 'x' * 41)).to include(error: 'Give it a name.')
    expect(walk(ash, 'bard', 'cha;cha', 'perform_', '!!')).to include(error: 'Give it a name.')
  end

  it 'sells a Spontaneous Caster every version it buys on one screen, lowest Tier first' do
    out = walk(ash, 'bard', 'cha;cha', 'stealth', 'perform_dance', relearn)
    expect(out[:question]).to include(title: '4 Spell Points', kind: 'buy', points: 4, spells: true, lower_first: false)
    expect(out[:question][:options]).to include(value: 'Lesser Illusion|Faint Illusion', label: 'Lesser Illusion', tier: 1,
                                                cost: 1, series: 'Illusion', replaces: 'Faint Illusion')
    out = walk(ash, 'bard', 'cha;cha', 'stealth', 'perform_dance', relearn, 'Lesser Illusion|Faint Illusion')
    expect(out[:question]).to be_nil
    expect(out[:summary].last).to eq('Buys Lesser Illusion in place of Faint Illusion')
    expect(walk(ash, 'bard', 'cha;cha', 'stealth', 'perform_dance', relearn, '')[:ready][:picks][:purchases]).to eq([])
    expect(walk(ash, 'bard', 'cha;cha', 'stealth', 'perform_dance', relearn, 'Nothing')).to include(error: 'Choose from these, each once.')
  end

  it 'is ready once nothing is left to ask, with the picks of the level' do
    out = walk(ash, 'bard', 'cha;dex', 'stealth', 'perform_dance', relearn, 'Lesser Illusion|Faint Illusion')
    expect(out[:question]).to be_nil
    expect(out[:summary].last).to eq('Buys Lesser Illusion in place of Faint Illusion')
    expect(out[:ready]).to eq(class_key: 'bard',
                              picks: { archetype: nil, tier_picks: %w[cha dex], skills: { 'bard' => %w[stealth] },
                                       performance: 'perform_dance', relearn: relearn.split(';'), deity: nil, domains: [], spells: [], extra_spells: {},
                                       purchases: [{ learn: 'Lesser Illusion', replace: 'Faint Illusion' }] })
  end

  it 'takes the level the answers add up to' do
    answers = ['bard', 'cha;dex', 'stealth', 'perform_dance', relearn, 'Lesser Illusion|Faint Illusion']
    expect(described_class.apply(ash, answers)).to be_nil
    a = Creatures.lookup(ash)
    expect([a.level_for_class('bard'), a.tier, a.tier_attribute_advancement]).to eq([4, 2, %i[cha dex]])
    expect(a.record[:classes]['bard'][:skills]).to include('stealth')
    expect(a.record[:classes]['bard'][:choices]['spellcasting']).to include('lesser_illusion')
  end

  it 'takes no level while a question is open' do
    expect(described_class.apply(ash, %w[bard])).to eq('The level still has a question to answer.')
    expect(Creatures.lookup(ash).level_for_class('bard')).to eq(3)
  end

  it 'asks again when an answer is not one of the choices, keeping those before it' do
    out = walk(ash, 'bard', 'cha;luck')
    expect(out).to include(answers: %w[bard], error: 'Choose 2.')
    expect(out[:question][:title]).to eq('2 × Attribute +2')
    out = walk(ash, 'bard', 'cha;cha', 'stealth;arcana')
    expect(out).to include(answers: %w[bard cha;cha], error: 'Choose 1.')
    expect(walk(ash, 'bard', 'cha;cha', 'perform_', ' - ')).to include(error: 'Give it a name.')
  end

  it 'asks a step again when the rules refuse it as a whole' do
    Creatures::Dataset.get(ash)[:classes]['bard'][:skills] << 'perform_dance'
    out = walk(ash, 'bard', 'cha;cha', 'perform_', 'dance')
    expect(out).to include(answers: %w[bard cha;cha], error: 'Bard trains Perform Dance already.')
    expect(out[:question][:title]).to eq('Bard: 1 new Skill')
  end

  it 'asks for the Archetype a Class has to take, before anything else' do
    out = walk(garroth, 'barbarian')
    expect(out[:summary]).to eq(['Barbarian 4 → 5'])
    expect(out[:question]).to include(title: 'Barbarian Archetype', kind: 'one')
    expect(values(out)).to eq(%w[berserker weretouched_barbarian bloodrager])
    out = walk(garroth, 'barbarian', 'berserker', 'athletics;survival;sense_motive;stealth')
    expect(out[:summary]).to include('Archetype: Berserker')
    expect(out[:ready]).to include(class_key: 'barbarian')
    expect(out[:ready][:picks]).to include(archetype: 'berserker')
    expect(described_class.apply(garroth, %w[barbarian berserker athletics;survival;sense_motive;stealth])).to be_nil
    expect(Creatures.lookup(garroth).class_summary).to eq([['berserker', 5]])
  end

  it 'makes a Class take an Archetype whenever one is open' do
    rec = Creatures::Dataset.get(thora)
    rec[:classes] = { 'rogue' => { level: 2, skills: [], choices: {}, borrowed: false } }
    out = walk(thora, 'rogue')
    expect(out[:question]).to include(title: 'Rogue Archetype', stage: 'Choose Archetype')
    expect(values(out)).not_to include('none')
    expect(walk(thora, 'rogue', 'none')).to include(error: 'Choose one of these.')
  end

  it 'takes a Set Skill by its subject in the same answer' do
    out = walk(ash, 'bard', 'cha;cha', 'lore_history')
    expect(out[:summary]).to include('Bard trains Lore History')
    expect(out[:question]).not_to include(kind: 'text')
    expect(walk(ash, 'bard', 'cha;cha', 'lore_')[:question]).to include(title: 'Which Lore?', kind: 'text')
    expect(walk(ash, 'bard', 'cha;cha', 'athletics_x')).to include(error: 'Choose 1.')
  end

  it 'asks a Bloodrager for its spells, a Tier at a time' do
    out = walk(garroth, 'barbarian', 'bloodrager')
    expect(out[:question]).to include(title: '5 Tier 0 spells', kind: 'many', count: 5)
    cheap = values(out).first(5)
    out = walk(garroth, 'barbarian', 'bloodrager', cheap.join(';'))
    expect(out[:question]).to include(title: '1 Tier 1 spell', count: 1)
    dear = values(out).first
    out = walk(garroth, 'barbarian', 'bloodrager', cheap.join(';'), dear)
    expect(out[:summary]).to include("Spells: #{(cheap + [dear]).join(', ')}")
    expect(out[:ready][:picks]).to include(archetype: 'bloodrager', spells: cheap + [dear])
  end

  it 'takes a new Class through its Skills and, for a Cleric, its deity, domains and spell series' do
    out = walk(garroth, 'cleric')
    expect(out[:summary].first).to eq('Cleric 1')
    count = out[:question][:count]
    expect(out[:question]).to include(title: "Cleric: #{count} new Skills", kind: 'many')
    skills = values(out).reject { |v| v.end_with?('_') }.first(count).join(';')

    out = walk(garroth, 'cleric', skills)
    expect(out[:question]).to include(title: 'Deity', kind: 'one')
    deity = values(out).first
    out = walk(garroth, 'cleric', skills, deity)
    expect(out[:question]).to include(title: '2 domains', kind: 'many', count: 2)
    expect(out[:question][:options].map { |o| o[:group] }.uniq).to eq(["Favored by #{deity}", 'Other domains'])
    domains = values(out).first(2)
    out = walk(garroth, 'cleric', skills, deity, domains.join(';'))
    expect(out[:question]).to include(title: '8 spell series', kind: 'many', count: 8)
    series = values(out).first(8)
    out = walk(garroth, 'cleric', skills, deity, domains.join(';'), series.join(';'))
    expect(out[:summary]).to include("Deity: #{deity} · Domains: #{domains.join(', ')}", "Spell series: #{series.join(', ')}")
    expect(out[:ready][:picks]).to include(deity: deity, domains: domains, spells: series)

    expect(described_class.apply(garroth, ['cleric', skills, deity, domains.join(';'), series.join(';')])).to be_nil
    a = Creatures.lookup(garroth)
    expect(a.class_summary).to eq([['barbarian', 4], ['cleric', 1]])
    expect(a.record[:classes]['cleric'][:choices]).to include('deity' => deity, 'domains' => domains)
  end

  it 'names the points a Prepared Caster buys its first spells with' do
    out = walk(garroth, 'wizard')
    skills = values(out).reject { |v| v.end_with?('_') }.first(out[:question][:count]).join(';')
    expect(walk(garroth, 'wizard', skills)[:question]).to include(kind: 'buy', lower_first: true,
                                                                  title: match(/\A\d+ Arcane Study Points\z/))
  end

  it 'says when a Tier set by hand holds the Creature below its level' do
    Creatures::Dataset.get(thora)[:classes]['cleric'][:level] = 7
    expect(walk(thora, 'cleric')[:summary]).to include('Tier 2 set by hand, 3 by level')
  end
end
