require 'spec_helper'
require 'tmpdir'
require_relative '../../app'

# A Spell cast from an item (a consumable, or a Wand / Ring grant) is rolled
# with the one its user is best at of the skills the Spell lists and Evocation
# (the universal item-form skill): equipment_design.md → Item Forms → Casting
# skill. And every Spell castable from an item is offered under the Item pane —
# the Wand / Ring grants additionally still appear under Cast.
RSpec.describe 'Item-cast skills and pane listing', type: :request do
  let(:helpers) { Sinatra::Application.new! }

  describe '#item_skill_options' do
    it 'offers every listed skill plus Evocation' do
      v = Abilities.lookup('Spark Shower')
      expect(helpers.send(:item_skill_options, v)).to eq(%w[druidic arcana evocation])
    end

    it 'resolves a Set-Skill family to the actor’s trained instance, else drops it' do
      v = Abilities.lookup('Heal') # skills: healing, druidic, perform_ (+ evocation)
      bard = double(trained_skills: ['perform_dance'])
      plain = double(trained_skills: [])
      expect(helpers.send(:item_skill_options, v, bard)).to eq(%w[healing druidic perform_dance evocation])
      expect(helpers.send(:item_skill_options, v, plain)).to eq(%w[healing druidic evocation])
    end

    it 'casts a Spell only a domain grants with Invocation, or Evocation' do
      v = Abilities.lookup('Spiritual Weapon', axis_index: 2)
      expect(helpers.send(:item_skill_options, v)).to eq(%w[invocation evocation])
      untrained = Abilities.lookup('Silence') # a family alone, with none of it trained
      expect(helpers.send(:item_skill_options, untrained, double(trained_skills: []))).to eq(%w[evocation])
    end
  end

  describe 'Wand / Ring grants under both Item and Cast' do
    let(:tmp) { Dir.mktmpdir('item-cast') }
    let(:acc) do
      a = Object.new
      { max_mana: 12, tier: 2, id: 'r1', name: 'Wielder', tags: [], granted_abilities: [],
        trained_skills: [], record: {} }.each { |m, val| a.define_singleton_method(m) { val } }
      table = skill_ranks
      a.define_singleton_method(:ranks_for) { |k| table.fetch(k.to_s, 0) }
      a.define_singleton_method(:attribute_value) { |_x| 12 }
      a.define_singleton_method(:has_ability) { |_x| false }
      a
    end
    let(:skill_ranks) { {} }

    before do
      File.write(File.join(tmp, 'equipment_data.yaml'), <<~YAML)
        characters:
          r1:
            inventory:
            - item: Ring of Shooting Stars
              tier: 2
              equipped: true
      YAML
      ds = Equipment::Dataset.load(data_path: File.join(tmp, 'equipment_data.yaml'))
      Equipment.instance_variable_set(:@instance, Equipment::Instance.new(
        catalog: Equipment.catalog,
        store: Equipment::Dataset::StoreAdapter.new(ds),
        creature_accessor: Equipment::Dataset::CreatureAdapter.new(ds),
        loot: Equipment::LootTables.load))
      allow(Creatures).to receive(:lookup) { |id| id.to_s == 'r1' ? acc : nil }
      Encounter.state = Encounter::State.new(
        {}, data_path: File.join(tmp, 'enc.json'),
        creature_lookup: ->(id) { id.to_s == 'r1' ? acc : nil },
        conditions_for: ->(_id) { nil },
        current_timestamp_fn: -> { { day_index: 0, round_of_day: 0 } },
        rounds_per_day: 1000)
      @cid = Encounter.state.add_combatant('r1')
    end
    after do
      Equipment.reset!
      FileUtils.remove_entry(tmp) if File.exist?(tmp)
    end

    def spell_names(blob)
      blob[:steps].find { |s| s[:key] == 'spell' }[:options]
                  .select { |o| o[:value] }.map { |o| o[:summary] || o[:label] }
    end

    it 'lists the Ring’s Spells in the Item pane' do
      expect(spell_names(helpers.send(:item_builder_blob, @cid)))
        .to include('Spark Shower', 'Shooting Stars')
    end

    it 'still lists the Ring’s Spells in the Cast pane' do
      expect(spell_names(helpers.send(:cast_builder_blob, @cid)))
        .to include('Spark Shower', 'Shooting Stars')
    end

    # The page sets a header button's label as text (ActionBuilder), so markup
    # in it would be shown as typed.
    it 'labels the Cast pane\'s header buttons with the Skill and its bonus, as plain text' do
      dice = helpers.send(:cast_builder_blob, @cid)[:steps].find { |st| st[:key] == 'dice' }
      labels = dice[:header_options_map].values.flatten.map { |o| o[:label].to_s }
      expect(labels).to include(a_string_matching(/\A\w[\w ]* [+-]\d+\z/))
      expect(labels.grep(/[<>]/)).to eq([])
    end

    def spark
      helpers.send(:granted_item_castables, @cid, acc, 10, 12).find { |g| g[:name] == 'Spark Shower' }
    end

    it 'casts a granted Spell with the first Skill it lists when its wearer is as good at each' do
      expect(spark).to include(skill: 'druidic')
      expect(spark[:skill_options].map { |s| s[:skill] }).to eq(%w[druidic])
    end

    context 'worn by someone with ranks in Arcana' do
      let(:skill_ranks) { { 'arcana' => 6 } }

      it 'casts it with Arcana, and asks nobody' do
        expect(spark).to include(skill: 'arcana')
        expect(spark[:skill_options].map { |s| s[:skill] }).to eq(%w[arcana])
        %i[item_builder_blob cast_builder_blob].each do |pane|
          dice = helpers.send(pane, @cid)[:steps].find { |st| st[:key] == 'dice' }[:options_map]
          expect(dice.fetch('Spark Shower').map { |o| o[:value].to_s.split('|')[1] }.uniq).to eq(%w[arcana])
        end
      end

      it 'is the server\'s pick, whatever the page sends' do
        expect(helpers.send(:cast_skill_for, acc, Abilities.lookup('Spark Shower'), 'Spark Shower')).to eq('arcana')
        payload = { 'spell' => { 'name' => 'Spark Shower', 'cast_skill' => 'druidic' }, 'caster' => { 'id' => @cid[:id] },
                    'targets' => [] }
        helpers.send(:enrich_cast_payload!, payload)
        expect(payload['spell']['cast_skill']).to eq('arcana')
      end
    end

    context 'worn by someone with ranks in Evocation' do
      let(:skill_ranks) { { 'evocation' => 6 } }

      it('casts it with Evocation') { expect(spark).to include(skill: 'evocation') }
    end

    it 'grants each named Tier-axis variant at its own tier, not the item tier' do
      # The Ring is tier 2, but it names the Spark Shower (Tier 0) and
      # Shooting Stars (Tier 1) variants explicitly, so each must be offered
      # at its own tier rather than the item's stack tier.
      granted = helpers.send(:granted_item_castables, @cid, acc, 10, 12)
      expect(granted.find { |g| g[:name] == 'Spark Shower' }[:tier]).to eq(0)
      expect(granted.find { |g| g[:name] == 'Shooting Stars' }[:tier]).to eq(1)
    end
  end
end
