# conditions_design.md → Attributes at zero; Toxicity Threshold's Minimum.
RSpec.describe 'Attributes at zero' do
  def can_act?(inst, scores)
    inst.can_act?(max_hit_points: 20, attribute_scores: scores, toxicity_threshold: 100)
  end

  it 'leaves a Creature unconscious once the damage to its Charisma reaches the score' do
    inst = build_instance(state: build_state(ability_damage: { minor: { cha: 2 }, major: { cha: 1 } }))
    expect(inst.attributes_at_zero(cha: 3, str: 5)).to eq([:cha])
    expect(inst.zero_effects(cha: 3, str: 5)).to eq([{ attribute: :cha, effects: ['unconscious'] }])
    expect(can_act?(inst, cha: 3)).to be(false)
    expect(inst.dead?(max_hit_points: 20, attribute_scores: { cha: 3 }, toxicity_threshold: 100)).to be(false)

    hurt = build_instance(state: build_state(ability_damage: { minor: { cha: 2 } }))
    expect(hurt.attributes_at_zero(cha: 3)).to eq([])
    expect(can_act?(hurt, cha: 3)).to be(true)
  end

  it 'leaves a Creature unconscious at any mental attribute at zero' do
    %i[int wis].each do |attr|
      inst = build_instance(state: build_state(ability_damage: { moderate: { attr => 4 } }))
      expect(inst.zero_effects(attr => 4)).to eq([{ attribute: attr, effects: ['unconscious'] }])
      expect(can_act?(inst, attr => 4)).to be(false)
    end
  end

  it 'leaves a Creature prone and paralyzed with its Strength or Dexterity at zero' do
    %i[str dex].each do |attr|
      inst = build_instance(state: build_state(ability_damage: { moderate: { attr => 4 } }))
      expect(inst.zero_effects(attr => 4)).to eq([{ attribute: attr, effects: %w[prone paralyzed] }])
      expect(inst.zero_effect_names(attr => 4, cha: 9)).to eq(%w[prone paralyzed])
      expect(can_act?(inst, attr => 4)).to be(false)
    end
  end

  it 'kills a Creature with its Constitution at zero' do
    inst = build_instance(state: build_state(ability_damage: { minor: { con: 1 }, moderate: { con: 3 } }))
    dead = ->(scores) { inst.dead?(max_hit_points: 20, attribute_scores: scores, toxicity_threshold: 100) }
    expect(inst.zero_effects(con: 4)).to eq([{ attribute: :con, effects: ['dead'] }])
    expect(dead.call(con: 4)).to be(true)
    expect(can_act?(inst, con: 4)).to be(false)
    expect(dead.call(con: 5)).to be(false)
    expect(dead.call({})).to be(false) # no score in it: an Undead
  end

  it 'brings only the Effects Attributes At Zero names' do
    state = build_state(ability_damage: { moderate: { str: 4 } })
    config = build_catalog.config.merge('Attributes At Zero' => { 'str' => ['prone'] })
    inst = build_instance(state: state, catalog: build_catalog(config: config))
    expect(inst.zero_effects(str: 4)).to eq([{ attribute: :str, effects: ['prone'] }])
    expect(can_act?(inst, str: 4)).to be(true)
  end

  it 'is reached by toxicity past the Threshold, short of death' do
    inst = build_instance(state: build_state(magic_toxicity: 4))
    expect(inst.toxicity_threshold(2, 1)).to eq(4)
    expect(inst.apply_magic_toxicity(amount: 2, charisma: 2, tier: 1)).to eq(2)
    expect(inst.can_act?(max_hit_points: 20, attribute_scores: { cha: 2 }, toxicity_threshold: 4)).to be(false)
    expect(inst.dead?(max_hit_points: 20, attribute_scores: { cha: 2 }, toxicity_threshold: 4)).to be(false)

    less = build_instance(state: build_state(magic_toxicity: 4))
    less.apply_magic_toxicity(amount: 1, charisma: 2, tier: 1)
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
    expect(build_instance.toxicity_threshold(0, 0)).to eq(1)
    catalog = build_catalog
    catalog.config['Toxicity Threshold'] = { 'Attribute' => 'cha', 'Tier Scaled' => true, 'Minimum' => 0 }
    expect(build_instance(catalog: catalog).toxicity_threshold(0, 0)).to eq(0)
  end

  it 'kills nobody through a cap of zero' do
    inst = build_instance
    expect(inst.dead?(max_hit_points: 20, attribute_scores: { str: 0 }, toxicity_threshold: 0)).to be(false)
    expect(inst.can_act?(max_hit_points: 20, attribute_scores: { str: 0 }, toxicity_threshold: 0)).to be(true)
  end
end
