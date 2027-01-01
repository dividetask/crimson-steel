require 'spec_helper'
require 'encounter'
require 'conditions'
require 'tmpdir'

# A channeled Spell that ends takes what it laid with it: the Conditions its
# cast put on its targets, and its Zones (encounter_design.md → End Concentration).
RSpec.describe 'Encounter — a Spell that ends clears its Effects' do
  let(:tmpdir) { Dir.mktmpdir('enc-end') }
  let(:data_path) { File.join(tmpdir, 'encounter_data.json') }
  after { FileUtils.remove_entry(tmpdir) if File.exist?(tmpdir) }

  def creature
    obj = Object.new
    obj.define_singleton_method(:tier) { 1 }
    obj.define_singleton_method(:attribute_value) { |_a| 14 }
    obj.define_singleton_method(:ranks_for) { |_k| 4 }
    obj.define_singleton_method(:total_level) { 3 }
    obj.define_singleton_method(:max_hit_points) { 40 }
    obj.define_singleton_method(:max_mana) { 20 }
    obj.define_singleton_method(:tags) { [] }
    obj.define_singleton_method(:name) { 'c' }
    obj
  end

  def conditions
    cat = (@catalog ||= Conditions::Catalog.load)
    @conditions ||= Hash.new { |h, k| h[k] = Conditions::Instance.new(catalog: cat) }
  end

  def state
    @zones_removed = []
    Encounter::State.new({}, data_path: data_path,
                         creature_lookup: ->(_id) { creature },
                         conditions_for: ->(id) { conditions[id] },
                         spell_zones: ->(id, name, own = nil) { (@zones_own ||= []) << own; @zones_removed << [id, name] },
                         current_timestamp_fn: -> { { day_index: 0, round_of_day: 0 } },
                         rounds_per_day: 10_000)
  end

  def cast_phantasm(s, caster, *targets)
    s.resolve_cast_payload(
      caster: { id: caster[:id], dice: 4, speed: 0, successes: 3 },
      spell:  { name: 'Phantasmal Speech', tier: 1, cast_skill: 'arcana', mana_cost: 0, duration: 'rank turns' },
      targets: targets.map do |t|
        { id: t[:id], save: { successes: 0, on_success: 'negated' },
          fail_conditions: [{ kind: 'effect', name: 'believes_illusion', duration: 'rank turns' }] }
      end,
      sustain: { kind: 'concentration', mode: 'maintain' }
    )
  end

  def names(c) = conditions[c[:creature_id]].active_effect_names

  it 'removes its Conditions from every target and its Zones when it lapses unchanneled' do
    s = state
    caster = s.add_combatant('1')
    a = s.add_combatant('2')
    b = s.add_combatant('3')
    cast_phantasm(s, caster, a, b)
    expect(names(a)).to include('believes_illusion')

    s.send(:apply_per_turn_cleanup, caster[:id]) # the cast's own turn: channeled
    expect(names(a)).to include('believes_illusion')
    s.send(:apply_per_turn_cleanup, caster[:id]) # not channeled: it ends
    expect(names(a)).not_to include('believes_illusion')
    expect(names(b)).not_to include('believes_illusion')
    expect(@zones_removed).to eq([[caster[:id], 'Phantasmal Speech']])
  end

  it 'leaves the same Spell cast by someone else' do
    s = state
    one = s.add_combatant('1')
    two = s.add_combatant('2')
    target = s.add_combatant('3')
    cast_phantasm(s, one, target)
    cast_phantasm(s, two, target)
    s.end_concentration(one[:id], 'Phantasmal Speech')
    expect(names(target)).to include('believes_illusion')
    s.end_concentration(two[:id], 'Phantasmal Speech')
    expect(names(target)).not_to include('believes_illusion')
  end

  # encounter_design.md → Channel a held Spell: each cast is held on its own.
  it 'leaves the same Spell cast again by the same caster' do
    s = state
    caster = s.add_combatant('1')
    a = s.add_combatant('2')
    b = s.add_combatant('3')
    first  = cast_phantasm(s, caster, a)[:sustain][:id]
    second = cast_phantasm(s, caster, b)[:sustain][:id]
    expect(second).not_to eq(first)
    s.note_cast_zone(caster[:id], first, 'encounter:zone:Phantasmal Speech:1')

    expect(s.end_concentration(caster[:id], first)).to include(id: first, spell_name: 'Phantasmal Speech')
    expect(names(a)).not_to include('believes_illusion')
    expect(names(b)).to include('believes_illusion')
    expect(@zones_own.last).to eq(['encounter:zone:Phantasmal Speech:1']) # its own Zone, not the other cast's
    expect(s.concentration_entry(caster[:id], second)).to include(targets: [b[:id]], zones: [])
  end

  it 'keeps a cast\'s id across a reload' do
    s = state
    caster = s.add_combatant('1')
    target = s.add_combatant('2')
    id = cast_phantasm(s, caster, target)[:sustain][:id]
    again = Encounter::State.new(JSON.parse(File.read(data_path)), data_path: data_path,
                                 creature_lookup: ->(_id) { creature }, conditions_for: ->(cid) { conditions[cid] })
    expect(again.concentration_entry(caster[:id], id)).to include(spell_name: 'Phantasmal Speech')
    expect(again.to_h['next_cast_id']).to be > id
  end
end
