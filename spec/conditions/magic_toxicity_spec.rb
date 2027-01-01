# conditions_design.md → Magic toxicity.
RSpec.describe 'Apply Magic Toxicity' do
  def apply(from, amount)
    inst = build_instance(state: build_state(magic_toxicity: from))
    [inst.apply_magic_toxicity(amount: amount, charisma: 5, tier: 1), inst.state.magic_toxicity, inst.state.ability_damage.dig(:major, :cha)]
  end

  it 'deals nothing below the threshold' do
    expect(apply(4, 3)).to eq([0, 7, nil])
  end

  it 'deals nothing as it takes the Creature past the threshold' do
    expect(apply(8, 5)).to eq([0, 13, nil])
    expect(apply(9, 1)).to eq([0, 10, nil])
  end

  it 'deals 1 Charisma damage a point to a Creature at or over the threshold' do
    expect(apply(10, 1)).to eq([1, 11, 1])
    expect(apply(11, 4)).to eq([4, 15, 4])
  end

  it "follows the manual's example" do
    inst = build_instance(state: build_state(magic_toxicity: 34))
    expect(inst.oversaturated?(charisma: 12, tier: 2)).to be(false)
    expect(inst.apply_magic_toxicity(amount: 4, charisma: 12, tier: 2)).to eq(0)
    expect(inst.oversaturated?(charisma: 12, tier: 2)).to be(true)
    expect(inst.apply_magic_toxicity(amount: 4, charisma: 12, tier: 2)).to eq(4)
    expect(inst.state.magic_toxicity).to eq(42)
    expect(inst.toxicity_threshold(12 - inst.ability_damage_to(:cha), 2)).to eq(24)
  end

  it 'honors Tier Scaled false' do
    catalog = build_catalog
    catalog.config['Toxicity Threshold'] = { 'Attribute' => 'cha', 'Tier Scaled' => false }
    inst = build_instance(catalog: catalog)
    expect(inst.toxicity_threshold(9, 3)).to eq(9)
  end

  it 'adds the Charisma once more at each Tier' do
    inst = build_instance
    expect((0..3).map { |tier| inst.toxicity_threshold(8, tier) }).to eq([8, 16, 24, 32])
  end

  it 'is structurally a no-op for amount = 0' do
    inst = build_instance(state: build_state(magic_toxicity: 2))
    r = inst.apply_magic_toxicity(amount: 0, charisma: 10, tier: 1)
    expect(r).to eq(0)
    expect(inst.state.magic_toxicity).to eq(2)
  end
end
