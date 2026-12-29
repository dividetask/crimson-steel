require 'spec_helper'
require 'tmpdir'
require 'yaml'
require_relative 'fixtures'

# creatures_design.md → Study Spells (cases in creatures_tests.md → Study
# Spells): a Prepared Caster's day of study forgets one version and/or learns
# one; a Spontaneous Caster buys a version, outright or in place of a lower one.
RSpec.describe 'Study Spells', type: :model do
  include CreaturesFixtures

  let(:points) { Creatures::SpellPoints }

  def selection(class_key)
    Creatures::Advancement.look_up_class(class_key)['spell_selection']
  end

  describe 'a Prepared Caster (Wizard 3, Tier 1, Intelligence 12: 20 AP)' do
    let(:sel) { selection('wizard') }

    def study(picks, **change)
      points.study(sel, picks, level: 3, tier: 1, int: 12, **change)
    end

    def options(picks, int: 12)
      points.study_options(sel, picks, level: 3, tier: 1, int: int)
    end

    it 'learns a version whose lower versions it knows' do
      expect(study(['Fire Dart'], learn: 'Fire Burst')).to eq([['Fire Dart', 'fire_burst'], nil])
    end

    it 'cannot learn a version without every lower version' do
      expect(study([], learn: 'Fire Burst')).to eq([nil, 'Fire Burst needs Fire Dart.'])
    end

    it 'cannot forget a version another known version needs' do
      expect(study(['Fire Dart', 'Fire Burst'], forget: 'Fire Dart'))
        .to eq([nil, 'Fire Dart cannot be forgotten: Fire Burst needs it.'])
    end

    it 'forgets one version and learns another in the same day' do
      picks, reason = study(['fire_dart', 'fire_burst', 'light'], forget: 'Fire Burst', learn: 'Bright Light')
      expect(reason).to be_nil
      expect(picks).to eq(%w[fire_dart light bright_light])
    end

    it 'cannot learn a version that needs the one forgotten that day' do
      expect(study(['Fire Dart'], forget: 'Fire Dart', learn: 'Fire Burst')).to eq([nil, 'Fire Burst needs Fire Dart.'])
    end

    it 'stays within its points, counting those the forgotten version frees' do
      # Intelligence 0 leaves 14 AP: seven Tier 1 versions over their Tier 0s is 21.
      full = ['Fire Dart', 'Fire Burst', 'Giggles', 'Hideous Laughter', 'Light', 'Bright Light',
              'Trivial Charm', 'Lesser Charm', 'Message']
      spent = points.check(sel, full)[:spent]
      expect(spent).to eq(13)
      out = points.study(sel, full, level: 3, tier: 1, int: 0, learn: 'Telepathy')
      expect(out).to eq([nil, 'Telepathy costs 1 more than there is left.'])
      picks, reason = points.study(sel, full, level: 3, tier: 1, int: 0, forget: 'Bright Light', learn: 'Telepathy')
      expect(reason).to be_nil
      expect(picks).to include('telepathy')
      expect(picks).not_to include('Bright Light')
    end

    it 'learns nothing above its Spell Tier Limit' do
      expect(study(['Fire Dart', 'Fire Burst'], learn: 'Fireball')).to eq([nil, 'Fireball cannot be learned.'])
    end

    it 'refuses a version it already knows, a name it does not know, and an empty day' do
      expect(study(['Fire Dart'], learn: 'fire_dart')).to eq([nil, 'Fire Dart is already known.'])
      expect(study(['Fire Dart'], forget: 'Light')).to eq([nil, 'Light is not known.'])
      expect(study(['Fire Dart'], learn: 'No Such Spell')).to eq([nil, 'No Such Spell cannot be learned.'])
      expect(study(['Fire Dart'])).to eq([nil, 'Nothing was chosen.'])
    end

    it 'does not replace a version: it forgets one' do
      expect(study(['Fire Dart'], learn: 'Fire Burst', replace: 'Fire Dart'))
        .to eq([nil, 'Only a Spontaneous Caster replaces a version.'])
    end

    it 'keeps picks it does not recognise as they were written' do
      picks, = study(['Old Spell Name', 'Fire Dart'], learn: 'Light')
      expect(picks).to eq(['Old Spell Name', 'Fire Dart', 'light'])
    end

    it 'offers to forget only what nothing known needs' do
      names = options(['Fire Dart', 'Fire Burst', 'Light'])[:forget].map { |f| [f[:name], f[:cost]] }
      expect(names).to eq([['Light', 1], ['Fire Burst', 2]])
    end

    it 'offers to learn only versions whose lower versions are known' do
      learn = options(['Fire Dart', 'Light'])[:learn].map { |v| v[:name] }
      expect(learn).to include('Fire Burst', 'Bright Light', 'Giggles')
      expect(learn).not_to include('Fire Dart', 'Hideous Laughter', 'Fireball')
    end

    it 'leaves out what the points cannot cover even after forgetting a version' do
      # Intelligence 0: 14 AP, all spent on seven Tier 1 versions over their Tier 0s.
      full = ['Fire Dart', 'Fire Burst', 'Giggles', 'Hideous Laughter', 'Light', 'Bright Light',
              'Trivial Charm', 'Lesser Charm', 'Message', 'Mage Hand']
      out = options(full, int: 0)
      expect(out[:free]).to eq(0)
      costs = out[:learn].map { |v| v[:cost] }.uniq
      expect(costs).to contain_exactly(1, 2) # a forgotten Tier 1 version frees 2
      # Standard Charm is above the Tier limit; Telepathy needs Message, which is known.
      expect(out[:learn].map { |v| v[:name] }).to include('Telepathy')
    end
  end

  describe 'a Spontaneous Caster' do
    let(:bard)     { selection('bard') }
    let(:sorcerer) { selection('sorcerer') }
    let(:held)     { ['Petty Mockery', 'Trivial Charm', 'Light', 'Detect Overt Magic'] } # 4 points

    def study(picks, level: 2, tier: 1, sel: bard, **change)
      points.study(sel, picks, level: level, tier: tier, **change)
    end

    it 'swaps a version for a higher one of the same spell at the difference' do
      picks, reason = study(held, learn: 'Lesser Charm', replace: 'Trivial Charm')
      expect(reason).to be_nil
      expect(picks).to eq(['Petty Mockery', 'Light', 'Detect Overt Magic', 'lesser_charm'])
      expect(points.check(bard, picks)[:spent]).to eq(5)
    end

    it 'keeps both versions when it pays for both' do
      picks, reason = study(held, learn: 'Biting Words')
      expect(reason).to be_nil
      expect(picks).to include('Petty Mockery', 'biting_words')
      expect(points.check(bard, picks)[:spent]).to eq(6)
    end

    it 'stays within its points' do
      expect(study(held + ['Biting Words'], learn: 'Lesser Charm'))
        .to eq([nil, 'Lesser Charm costs 2 more than there is left.'])
      picks, reason = study(held + ['Biting Words'], learn: 'Lesser Charm', replace: 'Trivial Charm')
      expect([picks, reason]).to eq([nil, 'Lesser Charm costs 1 more than there is left.'])
    end

    it 'replaces only a lower version of the same spell' do
      expect(study(held, learn: 'Lesser Charm', replace: 'Light'))
        .to eq([nil, 'Lesser Charm is not a higher version of Light.'])
      expect(study(held, learn: 'Lesser Charm', replace: 'Biting Words')).to eq([nil, 'Biting Words is not known.'])
    end

    it 'forgets nothing' do
      expect(study(held, forget: 'Light')).to eq([nil, 'Only a Prepared Caster forgets a spell.'])
      expect(study(held, forget: 'Light', learn: 'Biting Words')).to eq([nil, 'Only a Prepared Caster forgets a spell.'])
    end

    it 'needs no lower version' do
      picks, reason = study([], level: 4, tier: 2, sel: sorcerer, learn: 'Fireball')
      expect([picks, reason]).to eq([['fireball'], nil])
    end

    it 'learns nothing above its Spell Tier Limit' do
      expect(study([], level: 5, tier: 2, learn: 'Cutting Words')).to eq([nil, 'Cutting Words cannot be learned.'])
      expect(study([], level: 6, tier: 2, learn: 'Cutting Words')).to eq([['cutting_words'], nil])
    end

    it 'is offered each version outright and in place of each lower version it knows' do
      out = points.study_options(bard, held, level: 2, tier: 1)
      expect(out).to include(free: 2, forget: [])
      charm = out[:learn].select { |v| v[:name] == 'Lesser Charm' }.map { |v| [v[:cost], v[:replaces]] }
      expect(charm).to eq([[2, nil], [1, 'Trivial Charm']])
    end

    it 'is offered nothing its points cannot cover' do
      out = points.study_options(bard, held + ['Biting Words'], level: 2, tier: 1)
      expect(out).to include(free: 0, learn: [])
      one = points.study_options(bard, held + ['Giggles'], level: 2, tier: 1)
      expect(one[:free]).to eq(1)
      expect(one[:learn].map { |v| v[:cost] }.uniq).to eq([1])
      expect(one[:learn].map { |v| [v[:name], v[:replaces]] }).to include(['Lesser Charm', 'Trivial Charm'])
    end
  end

  describe 'Creatures.study_spells' do
    around(:each) do |ex|
      Dir.mktmpdir('spell-study') do |dir|
        @dir = dir
        Creatures::Dataset.data_dir = dir
        ex.run
      ensure
        Creatures::Dataset.reset!
      end
    end
    before(:each) { Creatures::Dataset.load! }

    def picks(id, class_key)
      Creatures.lookup(id).record[:classes][class_key][:choices]['spellcasting']
    end

    # Lira Duskmoor (3) is the example Wizard: she knows Fire Dart, Fire Burst and Giggles.
    it 'changes the Class Entry\'s picks and the Granted Abilities with them' do
      expect(Creatures.study_spells(3, 'wizard', forget: 'Fire Burst', learn: 'Hideous Laughter')).to be_nil
      expect(picks(3, 'wizard')).to include('fire_dart', 'hideous_laughter')
      expect(picks(3, 'wizard')).not_to include('fire_burst')
      names = Creatures.lookup(3).granted_abilities.map { |g| g[:name] }
      expect(names).to include('hideous_laughter')
      expect(names).not_to include('fire_burst')
    end

    it 'keeps the Class Entry\'s other choices' do
      rec = Creatures::Dataset.get(3)
      rec[:classes]['wizard'][:choices]['familiar'] = 'owl'
      Creatures.study_spells(3, 'wizard', forget: 'Fire Burst')
      expect(rec[:classes]['wizard'][:choices]['familiar']).to eq('owl')
    end

    it 'writes the Creature\'s data file, so the change survives a reload' do
      Creatures.study_spells(3, 'wizard', forget: 'Fire Burst', learn: 'Hideous Laughter')
      expect(File.exist?(File.join(@dir, 'creatures_data_pcs.yaml'))).to be(true)
      Creatures::Dataset.load!
      expect(picks(3, 'wizard')).to include('hideous_laughter')
      expect(picks(3, 'wizard')).not_to include('fire_burst')
    end

    it 'returns why a change was refused and leaves the picks and the file alone' do
      before = picks(3, 'wizard').dup
      expect(Creatures.study_spells(3, 'wizard', forget: 'Fire Dart'))
        .to eq('Fire Dart cannot be forgotten: Fire Burst needs it.')
      expect(picks(3, 'wizard')).to eq(before)
      expect(Dir.children(@dir)).to eq([])
    end

    it 'raises for a Creature, or a Class, that buys no spell versions' do
      expect { Creatures.study_spells(10_999_999, 'wizard', learn: 'Light') }.to raise_error(ArgumentError, /no Creature/)
      expect { Creatures.study_spells(3, 'sorcerer', learn: 'Light') }.to raise_error(ArgumentError, /does not have class/)
      cleric = Creatures.list.map(&:first).find { |id| Creatures::Dataset.get(id)[:classes].key?('cleric') }
      expect { Creatures.study_spells(cleric, 'cleric', learn: 'Light') }
        .to raise_error(ArgumentError, /buys no spell versions/)
    end

    it 'lists, per Class, what the Creature could change' do
      study = Creatures.lookup(3).spell_study
      expect(study.map { |b| b.values_at(:class_key, :mode) }).to eq([%w[wizard prepared]])
      expect(study.first[:forget].map { |f| f[:name] }).to include('Fire Burst')
      expect(study.first[:forget].map { |f| f[:name] }).not_to include('Fire Dart')
    end
  end

  describe 'the versions learned later' do
    it 'offers them apart, each with the class level it opens at' do
      offer = points.study_offer(selection('arcane_trickster'), [], level: 4, tier: 2, int: 14, char_level: 4)
      expect(offer[:learn].map { |v| v[:tier] }.uniq.sort).to eq([0, 1])
      later = offer[:later].to_h { |v| [v[:tier], v[:unlock_level]] }
      expect(later).to eq(2 => 6, 3 => 8, 4 => 16, 5 => 30)
    end

    it 'shows them greyed on New Character, never as a pick' do
      blob = CharacterCreation.spell_selection_blob(Creatures::Advancement.look_up_class('wizard'))
      versions = blob[:series].flat_map { |s| s[:versions] }
      expect(versions.select { |v| v[:tier] >= 2 }).to all(include(locked: true))
      expect(versions.select { |v| v[:tier] <= 1 }).to all(satisfy { |v| !v[:locked] })
    end
  end
end
