require 'spec_helper'
require 'creatures'
require 'tmpdir'

# creatures_design.md → Roll Spell Loadout; creatures_tests.md → Roll Spell Loadout.
RSpec.describe 'Spell Loadouts' do
  around(:each) do |ex|
    Dir.mktmpdir('creatures-data') do |dir|
      Creatures::Dataset.data_dir = dir
      ex.run
    ensure
      Creatures::Dataset.reset!
      Creatures::SpellLoadouts.reset!
    end
  end

  SL = Creatures::SpellLoadouts
  ADV = Creatures::Advancement

  def loadout(spec)
    allow(SL).to receive(:all).and_return('test' => spec)
  end

  def roll(class_key, level:, tier:, int: 12, choices: {}, seed: 1)
    sel = ADV.look_up_class(class_key)['spell_selection']
    SL.roll('test', choices: choices, sel: sel, level: level, tier: tier, int: int, rng: Random.new(seed))
  end

  it "buys a Prepared Caster's whole ladder" do
    loadout('always' => ['Fire'])
    expect(roll('wizard', level: 7, tier: 2)['spellcasting']).to eq(%w[fire_dart fire_burst fireball])
  end

  it "buys a Spontaneous Caster's top version alone" do
    loadout('always' => ['Fire'])
    expect(roll('sorcerer', level: 10, tier: 3)['spellcasting']).to eq(%w[rain_of_fire])
  end

  it 'stops a `spell` entry at its version' do
    loadout('always' => [{ 'spell' => 'Fire Burst' }])
    expect(roll('sorcerer', level: 10, tier: 3)['spellcasting']).to eq(%w[fire_burst])
  end

  it 'buys a higher version in place of a held lower one, for the difference' do
    loadout('always' => ['Fire'])
    sel = ADV.look_up_class('sorcerer')['spell_selection']
    picks = roll('sorcerer', level: 10, tier: 3, choices: { 'spellcasting' => ['fire_dart'] })['spellcasting']
    expect(picks).to eq(%w[rain_of_fire])
    expect(Creatures::SpellPoints.check(sel, picks)[:spent]).to eq(Creatures::SpellPoints.cost(sel, 3))
  end

  it 'draws from the pool until nothing more can be bought, inside the budget' do
    loadout('from' => %w[Fire Light Darkness Charm Command Illusion])
    sel = ADV.look_up_class('sorcerer')['spell_selection']
    picks = roll('sorcerer', level: 4, tier: 1)['spellcasting']
    chk = Creatures::SpellPoints.check(sel, picks, level: 4, tier: 1)
    budget = Creatures::SpellPoints.budget(sel, level: 4)
    expect(chk[:spent]).to be <= budget
    expect(chk[:not_allowed] + chk[:over_tier]).to be_empty
    cheapest = Creatures::SpellPoints.cost(sel, 0)
    expect(budget - chk[:spent] < cheapest || chk[:picks].map { |p| p[:series] }.uniq.size == 6).to be(true)
  end

  it 'ignores an entry the Class cannot learn' do
    loadout('always' => ['Sacred Flame', 'No Such Spell'], 'from' => ['Heal'])
    expect(roll('wizard', level: 5, tier: 1)['spellcasting']).to eq([])
  end

  it "fills a Cleric's deity, domains and series" do
    loadout('deity' => ['Mortheth'], 'domains' => %w[Death Greed], 'always' => ['Harm'], 'from' => ['Fear'])
    ch = roll('cleric', level: 3, tier: 0)
    expect(ch['deity']).to eq('Mortheth')
    expect(ch['domains']).to match_array(%w[Death Greed])
    expect(ch['spellcasting'].first(2)).to eq(%w[Harm Fear])
    expect(ch['spellcasting'].size).to eq(8)
    expect(ch['spellcasting'] - Creatures::Deities.candidate_series(nil, ch['domains'])).to be_empty
  end

  it 'keeps the deity and domains a Cleric already has, and no anathema domain' do
    loadout('deity' => ['Karthak'], 'domains' => %w[War Humility])
    ch = roll('cleric', level: 3, tier: 0, choices: { 'deity' => 'Mortheth', 'domains' => ['Ruin'] })
    expect(ch['deity']).to eq('Mortheth')
    expect(ch['domains']).to eq(%w[Ruin War])
  end

  describe 'at spawn' do
    let(:templates) do
      Creatures::Dataset.load!
      Creatures::Dataset.all.values.select { |r| r[:tags].include?('enemy_template') && r[:spell_loadout] }
    end

    it 'every shipped template names a known loadout' do
      expect(templates).not_to be_empty
      expect(templates.reject { |t| SL.known?(t[:spell_loadout]) }.map { |t| t[:name] }).to be_empty
    end

    it 'gives every shipped caster template a legal spell list, and clears the field' do
      templates.each do |t|
        6.times do |seed|
          acc = Creatures.lookup(Creatures.spawn_from_template(t[:id], rng: Random.new(seed)))
          expect(acc.record[:spell_loadout]).to be_nil
          key, entry, sel = SL.caster_class(acc.record[:classes])
          expect(key).not_to be_nil, t[:name]
          picks = Array(entry[:choices]['spellcasting'])
          expect(picks).not_to be_empty, t[:name]
          if sel['mode'] == 'divine'
            expect(picks - Creatures::Deities.candidate_series(nil, entry[:choices]['domains'])).to be_empty, t[:name]
          else
            sp = acc.spell_points.find { |x| x[:class_key] == key }
            expect(sp[:spent]).to be <= sp[:budget]
            expect(sp[:missing] + sp[:not_allowed] + sp[:over_tier]).to be_empty, "#{t[:name]} seed #{seed}: #{sp.inspect}"
          end
        end
        expect(Creatures::Dataset.get(t[:id])[:spell_loadout]).to eq(t[:spell_loadout])
      end
    end

    it 'ignores the loadout on a spawn that rolled no caster Class' do
      Creatures::Dataset.load!
      rec = Creatures::Dataset.get(300).merge(id: 9_990, name: 'Loadout Test', spell_loadout: 'battle_wizard_spell_loadout',
                                              classes: { 'warrior' => { level: 1, skills: [], choices: {} } })
      Creatures::Dataset.insert!(rec)
      spawn = Creatures.lookup(Creatures.spawn_from_template(9_990)).record
      expect(spawn[:spell_loadout]).to be_nil
      expect(spawn[:classes]['warrior'][:choices]).to eq({})
    end
  end

  it 'names the spells a record knows, versions and series' do
    rec = { classes: { 'sorcerer' => { choices: { 'spellcasting' => %w[rain_of_fire lesser_charm] } },
                       'cleric' => { choices: { 'spellcasting' => ['Heal'] } } } }
    expect(SL.known_names(rec)).to match_array(['Rain of Fire', 'Fire', 'Lesser Charm', 'Charm', 'Heal'])
  end
end
