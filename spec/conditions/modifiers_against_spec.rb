# conditions_design.md → Modifiers Against, Helpless?
RSpec.describe 'Modifiers on attacks against a Creature' do
  def with(*names)
    inst = build_instance
    names.each { |n| inst.apply_named_effect(n, source_id: "spec:#{n}") }
    inst
  end

  def helpless?(inst, scores = {})
    inst.helpless?(max_hit_points: 20, attribute_scores: scores, toxicity_threshold: 100)
  end

  it 'lists the modifiers for the kind of attack asked' do
    expect(with('prone').modifiers_against('melee')).to eq([['Circumstance', 2, 'prone']])
    expect(with('prone').modifiers_against('ranged')).to eq([['Circumstance', -2, 'prone']])
    expect(with('held').modifiers_against('ranged')).to eq([['Circumstance', 2, 'held']])
    expect(with('frozen').modifiers_against('melee')).to eq([['Circumstance', 4, 'frozen']])
    expect(with('paralyzed').modifiers_against('melee')).to eq([])
    expect(build_instance.modifiers_against('melee')).to eq([])
  end

  it 'reads the Effects an attribute at zero brings' do
    inst = build_instance(state: build_state(ability_damage: { moderate: { str: 4 } }))
    expect(inst.modifiers_against('melee', attribute_scores: { str: 4 })).to eq([['Circumstance', 2, 'prone']])
    expect(inst.modifiers_against('ranged', attribute_scores: { str: 4 })).to eq([['Circumstance', -2, 'prone']])
    expect(inst.modifiers_against('melee', attribute_scores: { str: 5 })).to eq([])
  end

  it 'is helpless when it cannot act or carries a helpless Effect' do
    expect(helpless?(build_instance)).to be(false)
    expect(helpless?(with('paralyzed'))).to be(true)
    expect(helpless?(with('unconscious'))).to be(true)
    %w[prone held stunned].each { |n| expect(helpless?(with(n))).to be(false) }
    zero = build_instance(state: build_state(ability_damage: { moderate: { dex: 4 } }))
    expect(helpless?(zero, dex: 4)).to be(true)
  end
end
