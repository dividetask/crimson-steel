# conditions_tests.md → End Turn; Has Flag? / Adjust Value / Burning Amount.
RSpec.describe 'Conditions a turn reads' do
  describe 'turns and metadata on Apply Named Effect' do
    it 'stores the turn count on every Mechanic' do
      inst = build_instance
      inst.apply_named_effect('stunned', source_id: 'spell:x:stunned', turns: 2)
      expect(inst.state.named_effect_mechanics.map { |m| m[:turns_left] }).to eq([2, 2, 2])
    end

    it 'stores the turn count on a Modifier Mechanic too' do
      inst = build_instance
      inst.apply_named_effect('dazzled', source_id: 'spell:x:dazzled', turns: 3)
      expect(inst.state.effects.first[:turns_left]).to eq(3)
    end

    it 'stores the metadata the Effect was applied with' do
      inst = build_instance
      inst.apply_named_effect('burning', source_id: 'dm:burning', metadata: { 'burning' => 3 })
      expect(inst.state.named_effect_mechanics.first[:metadata]).to eq('burning' => 3)
    end

    it 'leaves both off an Effect applied without them' do
      inst = build_instance
      inst.apply_named_effect('prone', source_id: 'x')
      inst.apply_named_effect('stunned', source_id: 'y')
      expect(inst.state.effects.first).not_to have_key(:turns_left)
      expect(inst.state.named_effect_mechanics.first.keys).not_to include(:turns_left, :metadata)
    end
  end

  describe '#end_turn' do
    it 'ends a Condition after that many of the Creature\'s turns' do
      inst = build_instance
      inst.apply_named_effect('stunned', source_id: 's', turns: 2)
      expect(inst.end_turn).to eq([])
      expect(inst.flag?('no_main_actions')).to be(true)
      expect(inst.end_turn.map { |e| e[:effect_name] }).to eq(%w[stunned stunned stunned])
      expect(inst.flag?('no_main_actions')).to be(false)
      expect(inst.active_effect_names).to eq([])
    end

    it 'counts a Modifier Mechanic down as well' do
      inst = build_instance
      inst.apply_named_effect('dazzled', source_id: 'd', turns: 1)
      inst.end_turn
      expect(inst.state.effects).to be_empty
    end

    it 'leaves untimed entries alone' do
      inst = build_instance
      inst.apply_named_effect('prone', source_id: 'p')
      inst.apply_named_effect('dazzled', source_id: 'd', ends_on_round: 9)
      3.times { inst.end_turn }
      expect(inst.active_effect_names).to contain_exactly('prone', 'dazzled')
    end
  end

  describe '#flag?' do
    it 'reads the flags the catalog gives each Condition' do
      flags = lambda do |name|
        inst = build_instance
        inst.apply_named_effect(name, source_id: 'x')
        %w[cannot_act cannot_react cast_only helpless no_main_actions single_main_action].select { |f| inst.flag?(f) }
      end
      expect(flags.call('distracted')).to eq(%w[cannot_react single_main_action])
      expect(flags.call('casting')).to eq(%w[cannot_react cast_only])
      expect(flags.call('stunned')).to eq(%w[cannot_react no_main_actions])
      expect(flags.call('paralyzed')).to eq(%w[cannot_act helpless])
      expect(build_instance.flag?('cannot_act')).to be(false)
    end
  end

  describe '#adjusted_value' do
    it 'reads combat_dice as the Combat Pool' do
      inst = build_instance
      inst.apply_named_effect('stunned', source_id: 'x')
      expect(inst.adjusted_value(:combat_pool, 6)).to eq(0)
    end

    it 'takes 2 Combat Pool dice for each point of Major damage, after fatigue, down to 0' do
      inst = build_instance
      inst.apply_hit_point_damage(minor: 4, moderate: 4, major: 3)
      expect(inst.adjusted_value(:combat_pool, 16)).to eq(10)
      expect(inst.adjusted_value(:speed, 30)).to eq(30)
      inst.apply_named_effect('winded', source_id: 'x')
      expect(inst.adjusted_value(:combat_pool, 16)).to eq(6)
      inst.apply_hit_point_damage(major: 6)
      expect(inst.adjusted_value(:combat_pool, 16)).to eq(0)
    end

    it 'reads movement as speed' do
      inst = build_instance
      inst.apply_named_effect('hampered', source_id: 'x')
      expect(inst.adjusted_value(:speed, 30)).to eq(15)
      inst.apply_named_effect('held', source_id: 'y')
      expect(inst.adjusted_value(:speed, 30)).to eq(0)
    end
  end

  describe '#burning_amount' do
    it 'is the highest N among several fires' do
      inst = build_instance
      expect(inst.burning_amount).to eq(0)
      inst.apply_named_effect('burning', source_id: 'a', metadata: { 'burning' => 2 })
      inst.apply_named_effect('burning', source_id: 'b', metadata: { 'burning' => 3 })
      expect(inst.burning_amount).to eq(3)
    end
  end

  describe '#active_conditions' do
    it 'lists each Condition with its turns and Burning\'s N' do
      inst = build_instance
      inst.apply_named_effect('stunned', source_id: 's', turns: 2)
      inst.apply_named_effect('burning', source_id: 'b', metadata: { 'burning' => 3 })
      expect(inst.active_conditions).to eq(
        [{ name: 'stunned', turns_left: 2 }, { name: 'burning', turns_left: nil, burning: 3 }]
      )
    end
  end

  describe 'serialization' do
    it 'round-trips turn counts and metadata' do
      inst = build_instance
      inst.apply_named_effect('stunned', source_id: 's', turns: 2)
      inst.apply_named_effect('dazzled', source_id: 'd', turns: 4)
      inst.apply_named_effect('burning', source_id: 'b', metadata: { 'burning' => 3 })
      saved = JSON.parse(JSON.generate(inst.state.to_h))
      back = build_instance(state: Conditions::State.load(saved))
      expect(back.active_conditions).to eq(inst.active_conditions)
      expect(back.burning_amount).to eq(3)
      back.end_turn
      expect(back.active_conditions.find { |c| c[:name] == 'stunned' }[:turns_left]).to eq(1)
    end
  end
end
