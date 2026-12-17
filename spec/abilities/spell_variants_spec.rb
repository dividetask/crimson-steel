require_relative 'support'

# Every version of every shipped Spell, as it resolves: the catalog's own
# validation reads a series' base entry, not what a Variant Override changes.
RSpec.describe 'The shipped Spells, version by version' do
  variants = Abilities.list(type: 'spell').flat_map do |entry|
    parent = entry['inherits_from'] && Abilities.catalog.ability(entry['inherits_from'])
    axis   = Array(entry['tier'] || (parent && parent['tier']) || [0])
    axis.each_index.filter_map { |i| (Abilities.lookup(entry['name'], axis_index: i, rank: 3) rescue nil) }
  end
  subschools = Abilities.catalog.config.spell_subschools

  it 'keeps a subschool inside its own school (abilities_config.yaml → Spell Subschools)' do
    wrong = variants.select { |v| v['subschool'] && subschools.dig(v['subschool'], 'school') != v['school'] }
    expect(wrong.map { |v| "#{v['name']}: #{v['school']} (#{v['subschool']})" }).to be_empty
  end

  # abilities_design.md → Save Spec: `halved` is the only directive; `half` is not one.
  it 'halves on a save with the directive the cast reads' do
    words = variants.flat_map { |v| Array(v['save']).map { |s| s['success'].to_s } }
    expect(words).to include('halved')
    expect(words).not_to include('half')
  end
end
