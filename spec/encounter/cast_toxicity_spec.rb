require 'spec_helper'
require_relative '../../app'

# conditions_design.md → Magic Toxicity: a Spell's own saturation, a Potion's
# on top, Improved Healing off a Spell its holder casts.
RSpec.describe 'Magic Toxicity of a cast' do
  let(:app) { Sinatra::Application.new! }

  def toxicity(spell, item: nil, improved: false)
    payload = { 'spell' => spell, 'caster' => { 'id' => 1 } }
    allow(app).to receive(:improved_healing?).and_return(improved)
    app.send(:set_cast_toxicity!, payload, item)
    payload['spell'].values_at('toxicity', 'toxicity_minimum')
  end

  it "is the Spell's own saturation, never below its minimum" do
    expect(toxicity({ 'name' => 'Heal', 'tier' => 2 })).to eq([10, 4])
    expect(toxicity({ 'name' => 'Heal', 'tier' => 0 })).to eq([2, 1])
  end

  it 'is nothing for a Spell with none' do
    expect(toxicity({ 'name' => 'Ward', 'tier' => 1 })).to eq([0, 0])
  end

  it "takes Improved Healing's Tier × 2 off, and not off a Potion" do
    expect(toxicity({ 'name' => 'Heal', 'tier' => 2, 'polarity' => 'positive' }, improved: true)).to eq([6, 4])
    expect(toxicity({ 'name' => 'Heal', 'tier' => 0, 'polarity' => 'positive' }, improved: true)).to eq([1, 1])
    expect(toxicity({ 'name' => 'Heal', 'tier' => 2 }, item: [4, 2], improved: true)).to eq([14, 6])
  end

  it "stops Improved Healing at the Spell's minimum, or at 1 when it has none" do
    spell = { 'name' => 'Mend', 'tier' => 2, 'polarity' => 'positive' }
    allow(app).to receive(:spell_variant_definition).and_return('effect_hash' => { 'saturation' => 5, 'minimum_saturation' => 3 })
    expect(toxicity(spell.dup, improved: true)).to eq([3, 3])
    allow(app).to receive(:spell_variant_definition).and_return('effect_hash' => { 'saturation' => 3 })
    expect(toxicity(spell.dup, improved: true).first).to eq(1)
  end
end
