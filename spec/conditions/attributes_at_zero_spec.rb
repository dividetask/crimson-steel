# conditions_design.md → Attributes at zero; Toxicity Threshold's Minimum.
RSpec.describe 'Attributes at zero' do
  def can_act?(inst, scores)
    inst.can_act?(max_hit_points: 20, attribute_scores: scores, toxicity_threshold: 100)
  end

  it 'leaves a Creature unconscious once the damage to its Charisma reaches the score' do
    inst = build_instance(state: build_state(ability_damage: { minor: { cha: 2 }, major: { cha: 1 } }))
    expect(inst.attributes_at_zero(cha: 3, str: 5)).to eq([:cha])
    expect(inst.unconscious_at_zero(cha: 3, str: 5)).to eq([:cha])
    expect(can_act?(inst, cha: 3)).to be(false)
    expect(inst.dead?(max_hit_points: 20, attribute_scores: { cha: 3 }, toxicity_threshold: 100)).to be(false)

    hurt = build_instance(state: build_state(ability_damage: { minor: { cha: 2 } }))
    expect(hurt.attributes_at_zero(cha: 3)).to eq([])
    expect(can_act?(hurt, cha: 3)).to be(true)
  end

  it 'takes only the attributes Unconscious At Zero names' do
    state = build_state(ability_damage: { moderate: { str: 4 } })
    inst  = build_instance(state: state)
    expect(inst.attributes_at_zero(str: 4)).to eq([:str])
    expect(inst.unconscious_at_zero(str: 4)).to eq([])
    expect(can_act?(inst, str: 4)).to be(true)

    catalog = build_catalog
    catalog.config['Unconscious At Zero'] = %w[cha str]
    expect(can_act?(build_instance(state: state, catalog: catalog), str: 4)).to be(false)
  end

  it 'is reached by toxicity past the Threshold, short of death' do
    inst = build_instance(state: build_state(magic_toxicity: 4))
    expect(inst.toxicity_threshold(2, 2)).to eq(4)
    out = inst.apply_magic_toxicity(amount: 2, kind: :forced, charisma: 2, tier: 2)
    expect(out).to eq(accepted: true, charisma_damage: 2)
    expect(inst.can_act?(max_hit_points: 20, attribute_scores: { cha: 2 }, toxicity_threshold: 4)).to be(false)
    expect(inst.dead?(max_hit_points: 20, attribute_scores: { cha: 2 }, toxicity_threshold: 4)).to be(false)

    less = build_instance(state: build_state(magic_toxicity: 4))
    less.apply_magic_toxicity(amount: 1, kind: :forced, charisma: 2, tier: 2)
    expect(less.can_act?(max_hit_points: 20, attribute_scores: { cha: 2 }, toxicity_threshold: 4)).to be(true)
  end

  it 'ignores a score it was not given' do
    inst = build_instance
    expect(inst.attributes_at_zero(cha: 0, str: 0)).to eq([])
    expect(can_act?(inst, {})).to be(true)
  end
end

RSpec.describe 'Toxicity Threshold minimum' do
  it 'is never less than the Minimum' do
    expect(build_instance.toxicity_threshold(1, 0)).to eq(1)
    catalog = build_catalog
    catalog.config['Toxicity Threshold'] = { 'Attribute' => 'cha', 'Tier Scaled' => true, 'Minimum' => 0 }
    expect(build_instance(catalog: catalog).toxicity_threshold(1, 0)).to eq(0)
  end

  it 'kills nobody through a cap of zero' do
    inst = build_instance
    expect(inst.dead?(max_hit_points: 20, attribute_scores: { str: 0 }, toxicity_threshold: 0)).to be(false)
    expect(inst.can_act?(max_hit_points: 20, attribute_scores: { str: 0 }, toxicity_threshold: 0)).to be(true)
  end
end
