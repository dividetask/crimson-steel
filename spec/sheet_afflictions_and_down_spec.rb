require 'spec_helper'
require 'encounter'
require 'creature_sheet'
require 'class_list'
require 'tmpdir'

RSpec.describe 'Afflictions on the sheet, and the Map X' do
  let(:cat)   { Conditions::Catalog.load }
  let(:conds) { Hash.new { |h, k| h[k] = Conditions::Instance.new(catalog: cat) } }

  it 'lists each Affliction with its Tier, Potency, save and what a failed save does' do
    inst = conds['7']
    inst.inflict_affliction('bleeding', inflicter_tier: 2, delta: 12, current_round: 3)
    acc = Struct.new(:id).new('7')
    allow(CreatureSheet).to receive(:conditions_for).and_return(inst)
    a = CreatureSheet.afflictions(acc)
    expect(a.size).to eq(1)
    expect(a[0]).to include(name: 'Bleeding', category: 'bleed', tier: 2, potency: 12)
    expect(a[0][:save]).to eq('Constitution save each round (−1)')
    expect(a[0][:effect]).to eq('up to 2 minor damage')
  end

  describe 'down_from_damage?' do
    let(:tmp) { Dir.mktmpdir('down') }
    after { FileUtils.remove_entry(tmp) }

    def creature
      obj = Object.new
      { tier: 1, max_hit_points: 10, max_mana: 0, name: 't' }.each { |k, v| obj.define_singleton_method(k) { v } }
      obj.define_singleton_method(:tags) { [] }
      obj.define_singleton_method(:attribute_value) { |_a| 10 }
      obj.define_singleton_method(:scored_attributes) { {} }
      obj.define_singleton_method(:ranks_for) { |_k| 0 }
      obj
    end

    it 'is true once the damage reaches max HP, false before' do
      s = Encounter::State.new({}, data_path: File.join(tmp, 'e.json'), creature_lookup: ->(_id) { creature },
                               conditions_for: ->(id) { conds[id.to_s] },
                               current_timestamp_fn: -> { { day_index: 0, round_of_day: 0 } }, rounds_per_day: 10_000)
      c = s.add_combatant('9')
      conds['9'].apply_hit_point_damage(minor: 9)
      expect(s.down_from_damage?(c[:id])).to be(false)
      conds['9'].apply_hit_point_damage(minor: 1)
      expect(s.down_from_damage?(c[:id])).to be(true)
    end
  end
end
