require 'spec_helper'
require 'tmpdir'
require_relative '../../app'

# A deleted spawn's id goes to the next spawn (Dataset.next_id), so nothing
# may stay behind under it: a Scene's fox once showed the damage of the tiger
# whose id it took.
RSpec.describe 'Creatures.delete forgets the Creature' do
  let(:tmp) { Dir.mktmpdir('delete-forgets') }

  before do
    Creatures::Dataset.data_dir = tmp
    Conditions.store = Conditions::Store.new({}, data_path: File.join(tmp, 'conditions.json'))
    Atlas.state = Atlas::State.new({}, data_path: File.join(tmp, 'atlas.json'))
  end

  after do
    Creatures::Dataset.reset!
    FileUtils.remove_entry(tmp)
  end

  let(:template_id) do
    Creatures::Dataset.ids_in_load_order.find { |id| Array(Creatures::Dataset.get(id)[:tags]).include?('enemy_template') }
  end

  it 'gives the next spawn on the same id no damage and no token' do
    first = Creatures.spawn_from_template(template_id)
    Conditions.store.instance_for(first).apply_hit_point_damage(major: 2)
    map = Atlas.state.add_map(name: 'Glade')
    Atlas.state.place_token(map_id: map, creature_id: first, x: 1, y: 1)

    Creatures.delete(first)
    second = Creatures.spawn_from_template(template_id)

    expect(second).to eq(first)
    expect(Conditions.store.state?(second)).to be(false)
    expect(Atlas.state.list_tokens(creature_id: second)).to be_empty
  end

  it 'the migration clears what earlier deletes left behind' do
    kept = Creatures.spawn_from_template(template_id)
    Conditions.store.instance_for(kept).apply_hit_point_damage(minor: 1)
    Conditions.store.instance_for(999_999).apply_hit_point_damage(major: 3)
    Conditions.store.persist!

    note = DataMigrations::MIGRATIONS.fetch('2026-12-19-forget-deleted-creatures').call

    expect(Conditions.store.state?('999999')).to be(false)
    expect(Conditions.store.state?(kept)).to be(true)
    expect(note).to include('Conditions of 1')
  end
end
