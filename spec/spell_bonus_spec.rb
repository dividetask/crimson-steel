require 'spec_helper'
require 'tmpdir'
require 'yaml'
require_relative '../app'

# The bonus a Spell's own data lays as it is cast (abilities_design.md →
# Modifier Entry; encounter_design.md → Spell Tier in a Formula).
RSpec.describe 'A bonus a Spell lays as it is cast', type: :request do
  let(:tmp) { Dir.mktmpdir('spell-bonus') }
  let(:helpers) { Sinatra::Application.new! }
  let(:es) { Encounter.state }
  let(:caster_id) { Creatures::Dataset.all.values.find { |r| r[:name] == 'Lira Duskmoor' }[:id] }
  let(:target_id) { Creatures::Dataset.all.values.find { |r| r[:name] == 'Garroth Vask' }[:id] }
  let(:target) { Conditions.store.instance_for(target_id.to_s) }
  let(:rank) { Creatures.lookup(caster_id).ranks_for('arcana') }
  let(:now) { 100 }

  before do
    # Nobody carries anything: an Item's own Guidance bonus would hide a Spell's.
    File.write(File.join(tmp, 'equipment_data.yaml'), YAML.dump('characters' => {}))
    ds = Equipment::Dataset.load(data_path: File.join(tmp, 'equipment_data.yaml'))
    Equipment.instance_variable_set(:@instance, Equipment::Instance.new(
      catalog: Equipment.catalog, store: Equipment::Dataset::StoreAdapter.new(ds),
      creature_accessor: Equipment::Dataset::CreatureAdapter.new(ds), loot: Equipment::LootTables.load
    ))
    Conditions.store = Conditions::Store.new({}, data_path: File.join(tmp, 'conditions.json'))
    ActionFlows.instance = ActionFlows.new
    Encounter.state = Encounter::State.new(
      {}, data_path: File.join(tmp, 'encounter.json'), creature_lookup: ->(id) { Creatures.lookup(id) },
          current_timestamp_fn: -> { { day_index: 0, round_of_day: now } }, rounds_per_day: 14_400
    )
    @caster = es.add_combatant(caster_id)
    @target = es.add_combatant(target_id)
  end

  after do
    Equipment.reset!
    FileUtils.remove_entry(tmp) if File.exist?(tmp)
  end

  def cast(spell)
    payload = { 'commit' => true, 'spell_name' => spell, 'spell' => { 'name' => spell, 'cast_skill' => 'arcana' },
                'caster' => { 'id' => @caster[:id], 'dice' => 0, 'speed' => 0, 'successes' => 0 },
                'targets' => [{ 'id' => @target[:id] }] }
    helpers.send(:enrich_cast_payload!, payload)
    es.resolve_cast_payload(payload)
  end

  # The last Round a bonus still counts on.
  def lasts_through(key, bonus)
    (now..now + 20_000).find { |r| !target.get_modifiers(key, current_round: r + 1).include?(bonus) }
  end

  describe 'Resistance' do
    it 'is +1 at Tier 0 and lasts turns' do
      expect(rank).to be > 1
      cast('Trivial Resistance')
      expect(target.get_modifiers('save', current_round: now)).to eq([['Guidance', 1]])
      expect(lasts_through('save', ['Guidance', 1])).to eq(now + rank - 1)
    end

    it 'is +1 at Tier 1 too and lasts minutes: ten times as long' do
      cast('Lesser Resistance')
      expect(target.get_modifiers('save', current_round: now)).to eq([['Guidance', 1]])
      expect(lasts_through('save', ['Guidance', 1])).to eq(now + rank * 10 - 1)
    end
  end

  describe 'on the saves it is for' do
    def save_bonus(descriptors) = CreatureModifiers.save_modifiers(Creatures.lookup(target_id), 'dex', descriptors: descriptors)
    def area_save(spell)
      helpers.send(:cast_area_roll_specs, caster_id: @caster[:id], spell_key: spell, affected_ids: [@target[:id]]).first[:bonus_penalty_list]
    end

    it 'Resistance counts on every save, one in an Area too' do
      cast('Lesser Resistance')
      expect(save_bonus([])).to include(['Guidance', 1])
      expect(area_save('Mass Stun')).to include(['Guidance', 1])
    end

    it 'Protection from Poison counts only against poison' do
      before = save_bonus(%w[poison])
      cast('Protection from Poison')
      expect(save_bonus(%w[poison]) - before).to eq([['Guidance', 4]])
      expect(save_bonus([])).not_to include(['Guidance', 4])
    end

    it 'Protection from Poison counts on the save against a Spell that poisons' do
      cast('Ward Poison')
      specs = ['Poisonous Cloud', 'Mass Stun'].map { |s| area_save(s) }
      expect(specs[0]).to include(['Guidance', 2])
      expect(specs[1]).not_to include(['Guidance', 2])
    end

    it 'Purge Poison is +6, and takes 10 off each poison but nothing off other afflictions' do
      caster = Conditions.store.instance_for(caster_id.to_s)
      { 'spider_venom' => 15, 'choking_death' => 8, 'bleeding' => 12 }.each { |n, d| caster.inflict_affliction(n, inflicter_tier: 3, delta: d, current_round: now) }
      out = cast('Purge Poison')
      expect(caster.state.afflictions.transform_values { |a| a[:potency] }).to eq('spider_venom' => 5, 'bleeding' => 12)
      expect(CreatureModifiers.save_modifiers(Creatures.lookup(caster_id), 'con', descriptors: %w[poison])).to include(['Guidance', 6])
      expect(out[:targets].flat_map { |t| t[:applied] }).to include(kind: 'poison_relief', amount: 10, removed: { 'spider_venom' => 10, 'choking_death' => 8 })
    end

    it 'Guarded Sight counts only against the light descriptor' do
      cast('Guarded Sight')
      expect(save_bonus(%w[resonance light])).to include(['Circumstance', 2])
      expect(save_bonus(%w[enchantment])).not_to include(['Circumstance', 2])
      expect(area_save('Flash')).to include(['Circumstance', 2])
      expect(area_save('Mass Stun')).not_to include(['Circumstance', 2])
    end
  end

  it 'a Potion of Darkvision, by its old name, is one of Guarded Sight' do
    stack = Equipment::Stack.normalize('item' => 'Potion of Darkvision', 'tier' => 2)
    expect(CreatureSheet.item_display_name(stack, Equipment.catalog)).to eq('Potion of Guarded Sight')
  end

  { 'Might' => :str, 'Grace' => :dex, 'Vigor' => :con, 'Wit' => :int, 'Insight' => :wis, 'Presence' => :cha }.each do |spell, attr|
    describe spell do
      it "lays its Guidance bonus on #{attr}, Tier by Tier" do
        # Tier 2 is on its caster and the allies around it (spec/encounter/ally_area_spec.rb).
        { "Minor #{spell}" => [1, target_id], "Lesser #{spell}" => [2, target_id],
          "Proper #{spell}" => [4, caster_id] }.each do |version, (bonus, who)|
          held   = Conditions.store.instance_for(who.to_s)
          before = Creatures.lookup(who).attribute_value(attr) - held.get_modifiers(attr.to_s, current_round: now).sum(&:last)
          cast(version)
          expect(held.get_modifiers(attr.to_s, current_round: now)).to eq([['Guidance', bonus]])
          expect(Creatures.lookup(who).attribute_value(attr)).to eq(before + bonus)
        end
      end

      it 'names in its text the bonus it lays, at every Tier' do
        (0..3).each do |axis|
          version = Abilities.lookup(spell, axis_index: axis)
          amount = version['modifiers'].first['add']
          expect(version['modifiers']).to eq([{ 'target' => attr.to_s, 'type' => 'Guidance', 'add' => amount }])
          expect(version['description']).to include("+#{amount} Guidance bonus")
        end
      end
    end
  end
end
