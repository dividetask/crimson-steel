require 'spec_helper'
require 'rack/test'
require 'tmpdir'
require 'json'
require_relative '../app'

# creatures_design.md → Casting Skill.
RSpec.describe 'The Skill a class casts with', type: :request do
  include Rack::Test::Methods
  def app = Sinatra::Application

  let(:tmp) { Dir.mktmpdir('class-cast') }
  let(:helpers) { Sinatra::Application.new! }
  let(:es) { Encounter.state }
  let(:dm_env) { { 'REMOTE_ADDR' => '127.0.0.1', 'CONTENT_TYPE' => 'application/json' } }

  def creature_id(name) = Creatures::Dataset.all.values.find { |r| r[:name] == name }[:id]
  def accessor(name) = Creatures.lookup(creature_id(name))
  def cast_list(name) = helpers.send(:known_spell_castables, accessor(name), 20, 99)

  describe 'in the class data' do
    { 'sorcerer' => 'evocation', 'bloodrager' => 'evocation', 'wizard' => 'arcana',
      'arcane_trickster' => 'arcana', 'cleric' => 'invocation', 'bard' => 'perform_',
      'druid' => 'druidic' }.each do |klass, skill|
      it("is #{skill} for a #{klass}") { expect(Creatures::Advancement.casting_skill(klass)).to eq(skill) }
    end

    it 'is its parent\'s for an Archetype that names none' do
      expect(Creatures::Advancement.casting_skill('ranger')).to eq('druidic')
    end

    it 'is none for a class that casts nothing' do
      expect(Creatures::Advancement.casting_skill('fighter')).to be_nil
      expect(Creatures::Advancement.casting_skill('rogue')).to be_nil
    end

    it 'is a Skill a Sorcerer trains at the Aligned rate' do
      expect(Creatures::Advancement.look_up_class('sorcerer')['aligned_proficiencies']).to include('evocation')
      expect(accessor('Vessa Thornbridge').ranks_for('evocation')).to eq(6) # Sorcerer 4: floor(5 × 4 / 3); Unaligned is 4
    end
  end

  describe 'on the Cast list' do
    { 'Vessa Thornbridge' => 'evocation', 'Lira Duskmoor' => 'arcana', 'Veyl Aetheris' => 'arcana',
      'Thora Stoneveil' => 'invocation' }.each do |name, skill|
      it "has #{name} cast every Spell with #{skill}, whatever Skills the Spell lists" do
        spells = cast_list(name)
        expect(spells).not_to be_empty
        expect(spells.map { |sp| sp[:skill] }.uniq).to eq([skill])
        expect(spells.map { |sp| sp[:skill_options].size }.uniq).to eq([1])
      end
    end

    it 'has a War Cleric cast the Spells only that domain grants with Invocation' do
      own = cast_list('Thora Stoneveil').select { |sp| sp[:name].match?(/Divine Favor|Spiritual Weapon/) }
      expect(own.map { |sp| sp[:name].split.last(2).join(' ') }.uniq).to contain_exactly('Divine Favor', 'Spiritual Weapon')
      expect(own.map { |sp| sp[:skill] }.uniq).to eq(%w[invocation])
    end

    it 'has a Sorcerer with no ranks in Evocation cast with it all the same' do
      rec = Marshal.load(Marshal.dump(accessor('Vessa Thornbridge').record))
      rec[:classes]['sorcerer'][:skills] = %w[arcana deception persuasion intimidate]
      untrained = Creatures::Accessor.new(rec)
      expect([untrained.ranks_for('evocation'), untrained.ranks_for('arcana')]).to eq([0, 6])
      expect(helpers.send(:known_spell_castables, untrained, 20, 99).map { |sp| sp[:skill] }.uniq).to eq(%w[evocation])
    end

    it 'has a Bard pick among the Perform Skills they have trained, the one they are best at first' do
      standing = { 'perform_sing' => [2, 10], 'perform_percussion' => [1, 9] }
      allow_any_instance_of(Sinatra::Application).to receive(:skill_standing) { |_app, _acc, skill| standing.fetch(skill.to_s, [0, 0]) }
      any = ->(sp) { Array(helpers.send(:resolve_named_spell, sp[:name])['skills']).then { |l| l.include?('perform_') || l.grep(/\Aperform_/).empty? } }
      list = -> { cast_list('Pippin Hoofstride').select(&any) }
      rolled = list.call.select { |sp| sp[:requires_roll] }
      expect(rolled.map { |sp| sp[:skill_options].map { |o| o[:skill] } }.uniq).to eq([%w[perform_sing perform_percussion]])
      expect(list.call.map { |sp| sp[:skill] }.uniq).to eq(%w[perform_sing])
      standing['perform_percussion'] = [2, 11]
      expect(list.call.map { |sp| sp[:skill] }.uniq).to eq(%w[perform_percussion])
    end

    it 'has a Bard cast a Spell that names its Perform Skills with one of those, trained or not' do
      acc = accessor('Pippin Hoofstride')
      expect(acc.trained_skills.grep(/\Aperform_/)).to match_array(%w[perform_sing perform_percussion])
      named = cast_list('Pippin Hoofstride').reject do |sp|
        l = Array(helpers.send(:resolve_named_spell, sp[:name])['skills'])
        l.include?('perform_') || l.grep(/\Aperform_/).empty?
      end
      expect(named).not_to be_empty
      named.each do |sp|
        listed = helpers.send(:resolve_named_spell, sp[:name])['skills'].grep(/\Aperform_/).sort
        expect(listed).to include(sp[:skill])
        expect(helpers.send(:cast_skill_choices, acc, sp[:name])).to eq(listed)
      end
    end
  end

  describe 'when the cast is resolved' do
    before do
      header 'Host', '127.0.0.1:4567'
      Conditions.store = Conditions::Store.new({}, data_path: File.join(tmp, 'conditions.json'))
      ActionFlows.instance = ActionFlows.new
      Encounter.state = Encounter::State.new(
        {}, data_path: File.join(tmp, 'encounter.json'), creature_lookup: ->(id) { Creatures.lookup(id) },
            current_timestamp_fn: -> { { day_index: 0, round_of_day: 100 } }, rounds_per_day: 14_400
      )
      es.reconcile_pcs(Creatures.player_controlled.map { |c| c[:id] })
      es.start_combat
      es.set_phase('combat')
    end

    after { FileUtils.remove_entry(tmp) if File.exist?(tmp) }

    # The Skill a cast is resolved with, for the first Spell of its caster's list.
    def resolved_skill(name, sent = nil)
      c = es.combatants.find { |x| x[:creature_id].to_s == creature_id(name).to_s } || es.add_combatant(creature_id(name))
      spell = cast_list(name).first[:name]
      payload = { 'spell' => { 'name' => spell, 'cast_skill' => sent }.compact, 'caster' => { 'id' => c[:id] }, 'targets' => [] }
      helpers.send(:enrich_cast_payload!, payload)
      payload['spell']['cast_skill']
    end

    it 'rolls a Sorcerer\'s Spell with Evocation' do
      expect(resolved_skill('Vessa Thornbridge')).to eq('evocation')
    end

    it 'rolls a Wizard\'s and an Arcane Trickster\'s with Arcana' do
      expect(resolved_skill('Lira Duskmoor')).to eq('arcana')
      expect(resolved_skill('Veyl Aetheris')).to eq('arcana')
    end

    it 'drops a Skill the page sends in its place' do
      expect(resolved_skill('Vessa Thornbridge', 'arcana')).to eq('evocation')
      expect(resolved_skill('Lira Duskmoor', 'evocation')).to eq('arcana')
      expect(resolved_skill('Thora Stoneveil', 'healing')).to eq('invocation')
    end

    it 'keeps the Perform Skill a Bard picked, and no other' do
      expect(resolved_skill('Pippin Hoofstride', 'perform_sing')).to eq('perform_sing')
      expect(resolved_skill('Pippin Hoofstride', 'perform_percussion')).to eq('perform_percussion')
      best = helpers.send(:class_casting_skill, accessor('Pippin Hoofstride'), 'bard')
      expect(%w[perform_sing perform_percussion]).to include(best)
      expect(resolved_skill('Pippin Hoofstride', 'arcana')).to eq(best)
      expect(resolved_skill('Pippin Hoofstride')).to eq(best)
    end

    it 'sends the Skill picked in the Cast pane with the cast' do
      js = File.read(File.expand_path('../public/js/ui/turnCast.js', __dir__))
      expect(js).to include("spell: { name: spellName, cast_skill: skill }")
    end
  end

  # abilities_design.md → Who casts a Spell.
  describe 'a Creature with no spellcasting ability from a class' do
    let(:barbarian) { accessor('Garroth Vask') }

    it 'knows no Spell, so has none to cast' do
      expect(barbarian.record[:classes].keys.map(&:to_s)).to eq(%w[barbarian])
      expect(CreatureSheet.spells(barbarian)).to be_empty
      expect(helpers.send(:known_spell_castables, barbarian, 20, 99)).to be_empty
    end

    it 'has no Spell from a race trait that is always on, but has the Spell a race casts' do
      expect(CreatureSheet.spell_info('low_light_vision')).to be_nil
      expect(CreatureSheet.spell_info('darkvision')).to be_nil
      expect(CreatureSheet.spell_info('Low Light Vision')).to include(tier: 1, base: 'Low Light Vision')
      expect(CreatureSheet.spell_info('surface_thoughts')).to include(base: 'Surface Thoughts')
    end

    it 'has none of the Spells its class picked until the class gives the ability' do
      rec = Marshal.load(Marshal.dump(accessor('Veyl Aetheris').record))
      expect(CreatureSheet.spells(Creatures::Accessor.new(rec))).not_to be_empty
      rec[:classes]['arcane_trickster'][:level] = 2 # Combat Trickery comes at level 3
      expect(CreatureSheet.spells(Creatures::Accessor.new(rec))).to be_empty
    end

    it 'does not cast the Spells of a Ritual book it carries: they are its rituals' do
      allow(CreatureSheet).to receive(:inventory).and_return(
        [Equipment::Stack.new(item_type: 'Ritual book', inscribed_spells: %w[light mage_hand])]
      )
      expect(CreatureSheet.rituals(barbarian).flat_map { |g| g[:names] }).to include('Light', 'Mage Hand')
      expect(CreatureSheet.spells(barbarian)).to be_empty
      expect(helpers.send(:known_spell_castables, barbarian, 20, 99)).to be_empty
    end

    it 'reads on its sheet what drawing each ritual takes: minutes and gold, by Tier' do
      allow(CreatureSheet).to receive(:inventory).and_return(
        [Equipment::Stack.new(item_type: 'Ritual book', inscribed_spells: %w[light lesser_disguise])]
      )
      expect(CreatureSheet.rituals(barbarian)).to eq(
        [{ tier: 0, names: ['Light'], cost: '1 minute, 25 gp' },
         { tier: 1, names: ['Lesser Disguise'], cost: '10 minutes, 50 gp' }]
      )
      expect((0..5).map { |t| CreatureSheet.ritual_cost(t) }).to eq(
        ['1 minute, 25 gp', '10 minutes, 50 gp', '1 hour, 200 gp', '6 hours, 800 gp', '1 day, 3000 gp', '7 days, 12000 gp']
      )
      # The shortest of them is ten Rounds.
      expect(Abilities.catalog.config.ritual(0)[:minutes] * 60 / Timekeeping.config.round_length).to be >= 10
    end
  end
end
