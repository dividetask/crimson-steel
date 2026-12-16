require 'spec_helper'
require 'spell_icons'
require 'spell_list'

RSpec.describe SpellIcons do
  it 'points every entry at a file that exists' do
    dir = File.expand_path('../public/spell_images', __dir__)
    missing = SpellIcons.map.values.uniq.reject { |f| File.exist?(File.join(dir, f)) }
    expect(missing).to eq([])
  end

  it 'prefers the Variant name over the catalog Spell name' do
    expect(SpellIcons.web_path('Cold Dart', 'Elemental Dart')).to eq('/spell_images/ice_crystal.png')
    expect(SpellIcons.web_path('Fireball', 'Fire')).to eq('/spell_images/flame.png')
    expect(SpellIcons.web_path('Nope', 'Nope')).to be_nil
  end

  it 'adds the icon to Spell List rows' do
    row = SpellList.rows.find { |r| r[:name] == 'Acid Dart' }
    expect(row[:icon]).to eq('/spell_images/acid_splash.png')
  end
end
