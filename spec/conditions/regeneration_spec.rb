RSpec.describe 'Regeneration' do
  describe '#regenerate_turn' do
    it 'mends the given Minor each turn and 1 Moderate on every fifth turn' do
      inst = build_instance(state: build_state(hp_damage: { minor: 20, moderate: 3 }))
      healed = (1..10).map { inst.regenerate_turn(3)[:healed] } # Tier 2 → 3 Minor
      expect(healed.map { |h| h[:moderate] }).to eq([0, 0, 0, 0, 1, 0, 0, 0, 0, 1])
      expect(healed.first).to eq(minor: 3, moderate: 0)
      expect(inst.state.hp_damage).to eq(moderate: 1)
    end

    it 'does not convert Moderate into Minor, and never over-heals past a counter' do
      inst = build_instance(state: build_state(hp_damage: { minor: 1, moderate: 1 }))
      expect(inst.regenerate_turn(3)).to eq(regenerated: true, healed: { minor: 1, moderate: 0 })
      expect(inst.state.hp_damage).to eq(moderate: 1)
    end

    it 'keeps counting turns while suppressed, banking nothing' do
      inst = build_instance(state: build_state(hp_damage: { moderate: 2 }, elemental_wound: 1))
      5.times { expect(inst.regenerate_turn(1)).to eq(regenerated: false, blocked: true) }
      inst.state.elemental_wound = 0
      expect(inst.regenerate_turn(1)[:healed]).to eq(minor: 0, moderate: 0) # turn 1 of the next five
      expect(inst.state.hp_damage[:moderate]).to eq(2)
    end

    it 'leaves Major damage to the hourly Regeneration' do
      inst = build_instance(state: build_state(hp_damage: { major: 2 }))
      expect(inst.regenerate_turn(3)).to eq(regenerated: false, healed: { minor: 0, moderate: 0 })
      expect(inst.state.hp_damage[:major]).to eq(2)
    end

    it 'is suppressed while unhealed acid/fire damage remains' do
      inst = build_instance(state: build_state(hp_damage: { minor: 3, moderate: 2 }, elemental_wound: 4))
      expect(inst.regenerate_turn(2)).to eq(regenerated: false, blocked: true)
      expect(inst.state.hp_damage[:minor]).to eq(3)
      expect(inst.state.hp_damage[:moderate]).to eq(2)
    end
  end

  describe '#regenerate_hourly_majors' do
    let(:per_hour) { 600 } # 3600s / 6s-per-round

    it 'seeds the next-due round on first call and heals nothing yet' do
      inst = build_instance(state: build_state(hp_damage: { major: 3 }))
      expect(inst.regenerate_hourly_majors(1000, per_hour)).to eq(healed_major: 0, blocked: false)
      expect(inst.state.regen_major_round).to eq(1600)
      expect(inst.state.hp_damage[:major]).to eq(3)
    end

    it 'counts a new schedule\'s first hour from where the clock stood before it moved' do
      inst = build_instance(state: build_state(hp_damage: { major: 3 }))
      expect(inst.regenerate_hourly_majors(1000 + (2 * per_hour), per_hour, since: 1000)).to include(healed_major: 2)
      expect(inst.state.regen_major_round).to eq(1000 + (3 * per_hour))
    end

    it 'is never due more than an hour off once the clock is set back' do
      inst = build_instance(state: build_state(hp_damage: { major: 3 }, regen_major_round: 90_000))
      expect(inst.regenerate_hourly_majors(1000, per_hour)).to include(healed_major: 0)
      expect(inst.state.regen_major_round).to eq(1000 + per_hour)
    end

    it 'mends 1 Major once a whole hour has elapsed' do
      inst = build_instance(state: build_state(hp_damage: { major: 3 }, regen_major_round: 1600))
      expect(inst.regenerate_hourly_majors(1600, per_hour)).to eq(healed_major: 1, blocked: false)
      expect(inst.state.hp_damage[:major]).to eq(2)
      expect(inst.state.regen_major_round).to eq(2200)
    end

    it 'catches up multiple Majors across several elapsed hours' do
      # due at 600, now two hours later → crossings at 600, 1200, 1800 = 3 Majors
      inst = build_instance(state: build_state(hp_damage: { major: 5 }, regen_major_round: 600))
      expect(inst.regenerate_hourly_majors(600 + (2 * per_hour), per_hour)).to include(healed_major: 3)
      expect(inst.state.hp_damage[:major]).to eq(2)
    end

    it 'cures blindness on the hour, and not while suppressed' do
      inst = build_instance(state: build_state(regen_major_round: 1600))
      inst.apply_named_effect('blind', source_id: 'x')
      inst.regenerate_hourly_majors(1599, per_hour)
      expect(inst.active_effect_names).to include('blind')
      inst.state.elemental_wound = 2
      inst.regenerate_hourly_majors(1600, per_hour)
      expect(inst.active_effect_names).to include('blind')
      inst.state.elemental_wound = 0
      inst.regenerate_hourly_majors(2200, per_hour)
      expect(inst.active_effect_names).not_to include('blind')
    end

    it 'advances the schedule but heals nothing while suppressed' do
      inst = build_instance(state: build_state(hp_damage: { major: 3 }, regen_major_round: 100, elemental_wound: 2))
      expect(inst.regenerate_hourly_majors(100 + per_hour, per_hour)).to eq(healed_major: 0, blocked: true)
      expect(inst.state.hp_damage[:major]).to eq(3)      # nothing banked
      expect(inst.state.regen_major_round).to eq(100 + (2 * per_hour))
    end
  end

  describe 'elemental (acid/fire) wound gating' do
    it 'accumulates on Apply Elemental Wound and ignores non-positive amounts' do
      inst = build_instance
      expect(inst.apply_elemental_wound(5)).to eq(5)
      expect(inst.apply_elemental_wound(0)).to eq(5)
      expect(inst.apply_elemental_wound(-2)).to eq(5)
      expect(inst.regeneration_blocked?).to be(true)
    end

    it 'is chipped down by natural healing without preventing it, then Regeneration resumes' do
      inst = build_instance(state: build_state(hp_damage: { minor: 3 }, elemental_wound: 2))
      inst.apply_heal(minor: 2) # ordinary healing still works and chips 2 off the wound
      expect(inst.state.elemental_wound).to eq(0)
      expect(inst.regeneration_blocked?).to be(false)
      expect(inst.regenerate_turn(1)).to include(regenerated: true)
    end

    it 'tracks the elemental wound independently of the acid_counter' do
      # The acid_counter is a separate lingering-corrosion pool; only the
      # elemental_wound (actual acid/fire hit-point damage) gates Regeneration.
      inst = build_instance(state: build_state(acid_counter: 5, hp_damage: { minor: 2 }))
      expect(inst.regeneration_blocked?).to be(false)
      expect(inst.regenerate_turn(1)).to include(regenerated: true)
    end
  end

  describe 'State serialization' do
    it 'round-trips the elemental_wound counter and omits it when zero' do
      loaded = Conditions::State.load(Conditions::State.new(elemental_wound: 7).to_h)
      expect(loaded.elemental_wound).to eq(7)
      expect(Conditions::State.new(elemental_wound: 0).to_h).not_to have_key('elemental_wound')
    end

    it 'round-trips the regeneration turn count and omits it at zero' do
      expect(Conditions::State.load(Conditions::State.new(regen_turns: 3).to_h).regen_turns).to eq(3)
      expect(Conditions::State.new.to_h).not_to have_key('regen_turns')
    end

    it 'round-trips the regen_major_round (last-fired) timer and omits it when unset' do
      loaded = Conditions::State.load(Conditions::State.new(regen_major_round: 4200).to_h)
      expect(loaded.regen_major_round).to eq(4200)
      expect(Conditions::State.new.to_h).not_to have_key('regen_major_round')
    end
  end

  it 'gives a Morale bonus of twice the Tier to saves against bleeding and poison alone, +1 at Tier 0' do
    { 0 => 1, 2 => 4, 3 => 6 }.each do |tier, bonus|
      troll = double('troll', id: 999_999, tier: tier, granted_abilities: [{ name: 'regeneration' }], level_for_ability: 0)
      on = ->(category) { CreatureModifiers.save_modifiers(troll, 'con', descriptors: [category]) }
      expect(on['bleed']).to include(['Morale', bonus])
      expect(on['poison']).to include(['Morale', bonus])
      expect(on['disease']).to be_empty
    end
  end
end
