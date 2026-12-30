require 'spec_helper'
require 'encounter'

# conditions_effect_names.yaml → the hearing ladder: initiative dice × 0.75 / 0.5 / 0.25.
RSpec.describe 'Initiative dice under the hearing ladder' do
  def creature(inst)
    obj = Object.new
    obj.define_singleton_method(:attribute_value) { |_a| 16 }
    obj.define_singleton_method(:condition_adjusted) { |t, v| inst.adjusted_value(t, v) }
    obj
  end

  it 'cuts the dice by 25%, 50% and 75%' do
    base = 16 / Encounter::Config.initiative_divisor
    expect(Encounter::Initiative.dice_count_for(creature(build_instance))).to eq(base)
    { 'ringing_ears' => 0.75, 'muffled_hearing' => 0.5, 'deafened' => 0.25 }.each do |name, factor|
      inst = build_instance
      inst.apply_named_effect(name, source_id: 'spec')
      expect(Encounter::Initiative.dice_count_for(creature(inst))).to eq(base - (base * (1 - factor)).floor)
    end
  end
end
