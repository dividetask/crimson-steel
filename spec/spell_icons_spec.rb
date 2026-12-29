require 'spec_helper'
require 'spell_icons'
require 'spell_list'

RSpec.describe SpellIcons do
  it 'points every Spell at a file that exists' do
    dir = File.expand_path('../public/spell_images', __dir__)
    spells = YAML.safe_load_file(File.expand_path('../docs/common/abilities/spells.yaml', __dir__)).keys
    missing = SpellIcons.map.select { |name, f| spells.include?(name) && !File.exist?(File.join(dir, f)) }
    expect(missing).to eq({})
  end

  it 'gives no icon for an entry whose file is not made yet' do
    allow(SpellIcons).to receive(:map).and_return('Rage' => 'not_made_yet.png')
    expect(SpellIcons.web_path('Rage')).to be_nil
  end

  it 'prefers the Variant name over the catalog Spell name' do
    expect(SpellIcons.web_path('Cold Dart', 'Cold Dart')).to eq('/spell_images/ice_crystal.png')
    expect(SpellIcons.web_path('Fireball', 'Fire')).to eq('/spell_images/fireball_comet.png')
    expect(SpellIcons.web_path('Rain of Fire', 'Fire')).to eq('/spell_images/flame.png')
    expect(SpellIcons.web_path('Nope', 'Nope')).to be_nil
  end

  it 'falls back to the default icon' do
    expect(SpellIcons.web_path_or_default('Nope', 'Nope')).to eq('/spell_images/default.png')
    expect(SpellIcons.web_path_or_default('Cold Dart')).to eq('/spell_images/ice_crystal.png')
  end

  it 'gives every Spell version an icon' do
    expect(SpellList.rows.reject { |r| r[:icon] }.map { |r| r[:name] }).to eq([])
  end

  it 'adds the icon to Spell List rows' do
    row = SpellList.rows.find { |r| r[:name] == 'Acid Dart' }
    expect(row[:icon]).to eq('/spell_images/acid_splash.png')
  end
end
