require_relative 'support'

# Variant lookup and per-Ability resolution (range / activation / target),
# exercised against the shipped catalog plus a few inline edge cases.
RSpec.describe 'Abilities.lookup' do
  it 'picks the Tier-axis Variant, applies the suffix, and substitutes the Effect Hash' do
    heal = Abilities.lookup('Heal', axis_index: 2)
    expect(heal['name']).to eq('Heal Simple Wounds')
    expect(heal['tier']).to eq(2)
    expect(heal['effect_hash']['minor_damage']).to eq(8)
    expect(heal['description']).to eq('Heals up to 8 minor and 4 moderate damage.')
  end

  it 'applies a prefix on a Tier-axis Variant' do
    expect(Abilities.lookup('Ward', axis_index: 2)['name']).to eq('Standard Ward')
  end

  it 'scales the Spiritual Shield spell by Tier — range widens and its block bonus grows' do
    tier0 = Abilities.lookup('Spiritual Shield', axis_index: 0)
    tier1 = Abilities.lookup('Spiritual Shield', axis_index: 1)
    tier2 = Abilities.lookup('Spiritual Shield', axis_index: 2)
    expect([tier0['name'], tier1['name'], tier2['name']]).to eq(['Trivial Spiritual Shield', 'Lesser Spiritual Shield', 'Standard Spiritual Shield'])
    expect([tier0['range'], tier1['range'], tier2['range']]).to eq(%w[Self Close Medium])
    expect([tier0['shield_bonus'], tier1['shield_bonus'], tier2['shield_bonus']]).to eq([0, 1, 2])
    # The shield is a caster-controlled block fueled by the caster's Combat Pool
    # (no Reservoir), lasting rank minutes.
    expect(tier1['reservoir']).to be_nil
    expect(tier1.dig('defends', 'block_dice')).to eq('combat_pool')
    expect(tier1['duration']).to eq('rank minutes')
  end

  it 'uses the per-Variant name list and substitutes {aspect} on an Aspect-axis Spell' do
    r = build_ability_resolver('Elemental Dart' => {
      'type' => 'spell', 'tier' => 0, 'aspects' => %w[acid cold], 'name' => ['Acid Dart', 'Cold Dart'],
      'damage_type' => %w[acid cold], 'description' => 'A ranged dart of {aspect}.'
    })
    dart = r.resolve('Elemental Dart', axis_index: 1)
    expect(dart['name']).to eq('Cold Dart')
    expect(dart['damage_type']).to eq('cold')
    expect(dart['description']).to eq('A ranged dart of cold.')
  end

  it 'appends universal casting skills and item forms to a Spell' do
    heal = Abilities.lookup('Heal', axis_index: 0)
    expect(heal['skills']).to include('evocation')
    expect(heal['items']).to include('scroll', 'wand')
  end

  it 'raises on an out-of-range axis_index' do
    expect { Abilities.lookup('Heal', axis_index: 99) }.to raise_error(IndexError)
  end

  it 'returns nil for an unknown name' do
    expect(Abilities.lookup('No Such Ability')).to be_nil
  end

  it 'puts the shared description_prefix before, and description_end after, every Variant description' do
    raw    = Abilities.catalog.ability('Hearsay')
    prefix = raw['description_prefix']
    ending = raw['description_end']
    expect([prefix, ending]).to all(be_a(String))
    (0..2).each do |i|
      own = raw['variant_overrides'][i]['description']
      v = Abilities.lookup('Hearsay', axis_index: i)
      expect(v['description']).to eq("#{prefix} #{own} #{ending}")
      expect(v).not_to have_key('description_prefix')
      expect(v).not_to have_key('description_end')
    end
  end

  it 'takes a range and a duration given per Variant' do
    expect((0..2).map { |i| Abilities.lookup('Glamour', axis_index: i)['range'] }).to eq(%w[Close Close Long])
    expect((0..3).map { |i| Abilities.lookup('Locate', axis_index: i)['range'] }).to eq([100, 500, 5280, 52_800])
    expect((0..3).map { |i| Abilities.lookup('Locate', axis_index: i)['duration'] })
      .to eq(['rank minutes', 'rank minutes', 'rank*10 minutes', 'rank hours'])
    expect(Abilities.resolve_range(Abilities.lookup('Glamour', axis_index: 2), rank: 4)).to be > Abilities.resolve_range(Abilities.lookup('Glamour', axis_index: 0), rank: 4)
  end

  it 'names an inheriting Ability by its own key, not its parent\'s' do
    words = Abilities.lookup('Unsettling Words')
    expect(words['name']).to eq('Unsettling Words')
    expect(words['activation_time']).to eq(Abilities.lookup('Bardic Inspiration')['activation_time'])
  end

  describe 'Variant Overrides' do
    let(:resolver) do
      build_ability_resolver('Base' => {
                       'type' => 'spell', 'duration' => 'rank minutes',
                       'tier' => [0, 1, 2],
                       'variant_overrides' => [nil, { 'duration' => 'rank hours' }, { 'duration' => nil }]
                     })
    end

    it 'keeps the base value, replaces it, and removes it across Variants' do
      expect(resolver.resolve('Base', axis_index: 0)['duration']).to eq('rank minutes')
      expect(resolver.resolve('Base', axis_index: 1)['duration']).to eq('rank hours')
      expect(resolver.resolve('Base', axis_index: 2)).not_to have_key('duration')
    end
  end
end

RSpec.describe 'Abilities.resolve_range' do
  it 'returns a bare integer range as-is' do
    r = build_ability_resolver('R' => { 'type' => 'spell', 'range' => 1000 })
    expect(r.resolve_range(r.resolve('R'))).to eq(1000)
  end

  it 'evaluates a named range formula against rank' do
    expect(Abilities.resolve_range('Electricity', axis_index: 0, rank: 0)).to eq(5)
    expect(Abilities.resolve_range('Electricity', axis_index: 0, rank: 3)).to eq(20)
  end

  it 'evaluates an inline per-rank range formula declared on the Spell' do
    r = build_ability_resolver('F' => { 'type' => 'spell', 'range' => '50*rank' })
    expect(r.resolve_range(r.resolve('F'), rank: 3)).to eq(150)
  end

  it 'uses Default Reach Feet for Touch when no reach is supplied' do
    expect(Abilities.resolve_range('Heal', axis_index: 0)).to eq(5)
    expect(Abilities.resolve_range('Heal', axis_index: 0, reach: 10)).to eq(10)
  end
end

RSpec.describe 'Abilities.resolve_activation' do
  it 'resolves an Action Alias to an action result' do
    expect(Abilities.resolve_activation('Heal')).to eq(kind: :action, alias: 'main', value: 0.5)
  end

  it 'resolves a reaction activation' do
    expect(Abilities.resolve_activation('Healing Word')).to eq(kind: :action, alias: 'reaction', value: 0.1)
  end

  it 'parses an explicit "<N> turns" string' do
    r = build_ability_resolver('T' => { 'type' => 'spell', 'activation_time' => '3 turns' })
    expect(r.resolve_activation(r.resolve('T'))).to eq(kind: :turns, turns: 3)
  end

  it 'gives a random time its dice, and the most it can be as its length' do
    r = build_ability_resolver('M' => { 'type' => 'spell', 'activation_time' => '3d10 minutes' },
                               'T' => { 'type' => 'spell', 'activation_time' => '1d10 turns' })
    expect(r.resolve_activation(r.resolve('M'))).to eq(kind: :real_time, minutes: 30, dice: '3d10')
    expect(r.resolve_activation(r.resolve('T'))).to eq(kind: :turns, turns: 10, dice: '1d10')
  end

  it 'loads a shipped Spell with a random time (Hearsay)' do
    expect(Abilities.resolve_activation('Hearsay')).to include(kind: :real_time, minutes: 30, dice: '3d10')
  end
end

RSpec.describe 'Abilities.resolve_target' do
  it 'returns an integer string target as an integer' do
    expect(Abilities.resolve_target('Heal', axis_index: 0)).to eq(1)
  end

  it 'evaluates a formula target against rank' do
    r = build_ability_resolver('F' => { 'type' => 'spell', 'target' => '1+rank' })
    expect(r.resolve_target(r.resolve('F'), rank: 3)).to eq(4)
  end

  it 'returns self verbatim' do
    r = build_ability_resolver('S' => { 'type' => 'spell', 'target' => 'self' })
    expect(r.resolve_target(r.resolve('S'))).to eq('self')
  end
end

RSpec.describe 'Abilities.resolve_area_size' do
  it 'returns a bare integer size as-is' do
    expect(Abilities.resolve_area_size(4)).to eq(4)
  end

  it 'parses a numeric string' do
    expect(Abilities.resolve_area_size('6')).to eq(6)
  end

  it 'evaluates a per-rank formula against rank and floors it' do
    expect(Abilities.resolve_area_size('rank', rank: 3)).to eq(3)
    expect(Abilities.resolve_area_size('2*rank', rank: 3)).to eq(6)
    expect(Abilities.resolve_area_size('8*rank', rank: 5)).to eq(40)
  end

  it 'reads a named Range as its distance in squares' do
    expect(Abilities.resolve_area_size('Long', rank: 2)).to eq(24)  # 80 + 20*2 = 120 ft
    expect(Abilities.resolve_area_size('Medium', rank: 0)).to eq(6) # 30 ft
  end

  it 'never returns a negative size' do
    expect(Abilities.resolve_area_size(-2)).to eq(0)
  end

  it 'returns nil for a missing size' do
    expect(Abilities.resolve_area_size(nil)).to be_nil
  end

  it 'resolves the per-rank radius declared on a shipped scry Spell' do
    petty = Abilities.lookup('Scry', axis_index: 0) # Petty Scry
    expect(Abilities.resolve_area_size(petty['area']['size'], rank: 4)).to eq(4)
  end

  it 'resolves the per-tier, per-rank radius on the shipped Trailsense variants' do
    keen = Abilities.lookup('Trailsense', axis_index: 1) # Tier 1 → 2*rank
    expect(Abilities.resolve_area_size(keen['area']['size'], rank: 4)).to eq(8)
  end
end
