require 'spec_helper'
require_relative '../app'

# The conditions a spell's description area defines above its versions
# (docs/project/player_creation.md → Spells).
RSpec.describe 'SpellDetail conditions' do
  def conditions(series, axis) = SpellDetail.view(Abilities.lookup(series, axis_index: axis))[:conditions].map { |c| c[:name] }

  it 'names the condition a Save inflicts, with what it does' do
    c = SpellDetail.view(Abilities.lookup('Confusion', axis_index: 0))[:conditions]
    expect(c.map { |x| x[:name] }).to eq(['Confused', 'Mind-Affecting'])
    expect(c.first[:description]).not_to be_empty
  end

  it 'adds the conditions a higher version names in its text' do
    expect(conditions('Fear', 0)).to eq(['Shaken', 'Mind-Affecting'])
    expect(conditions('Fear', 1)).to include('Frightened', 'Panicked')
  end

  it 'reads an Area Save too' do
    expect(conditions('Grease', 0)).to eq(['Prone'])
  end
end

RSpec.describe 'SpellDetail glossary terms' do
  it 'defines low-light vision and the light descriptor above Guarded Sight, and marks a light Spell' do
    view = SpellDetail.view(Abilities.lookup('Low Light Vision', axis_index: 2))
    expect(view[:conditions].map { |x| x[:name] }).to include('Low-Light Vision', 'Light Descriptor')
    expect(SpellDetail.view(Abilities.lookup('Dazzle'))[:school]).to eq('Resonance (amplification) [light]')
  end

  it 'defines Light Level for a spell that changes it, from the glossary' do
    c = SpellDetail.view(Abilities.lookup('Darkness', axis_index: 1))[:conditions]
    light = c.find { |x| x[:name] == 'Light Level' }
    expect(light[:description]).to include('Magical Darkness, Darkness, Dim, Normal, Bright, Magically Illuminated')
    expect(light[:description]).to include('Only an effect of Tier 3 or higher can create, lighten or darken Magical Darkness or Magical Illumination.')
    expect(light[:description].lines.drop(1).map { |l| l[/\A[^:]+/] }).to eq(GlossaryDocs::LIGHT_LEVELS)
  end

  it 'names each Light Level in its own color on the Spells view and in the glossary' do
    text = SheetCards.glossary_entry('abilities', 'Light Level')
    expect(GlossaryDocs.plain_to_html(text)).to include(%(\n<b class="light-level light-dim">Dim:</b> every creature))
    expect(GlossaryDocs.render).to include(%(<br><b class="light-level light-magically-illuminated">Magically Illuminated:</b> completely))
  end

  it 'leaves it off a spell that never names light' do
    expect(SpellDetail.view(Abilities.lookup('Confusion'))[:conditions].map { |x| x[:name] }).not_to include('Light Level')
  end
end
