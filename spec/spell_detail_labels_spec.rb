require 'spec_helper'
require 'rack/test'
require_relative '../app'

# abilities_spell_detail_stub.md → Header and Stats table: what the popup
# shows that no description states.
RSpec.describe 'GET /spell-detail — school, advanced and damage', type: :request do
  include Rack::Test::Methods
  def app = Sinatra::Application

  before { header 'Host', 'localhost' }

  def detail(name)
    get "/spell-detail?name=#{Rack::Utils.escape(name)}"
    expect(last_response.status).to eq(200)
    last_response.body
  end

  it 'writes a subschool after its school' do
    expect(detail('Faint Illusion')).to include('Resonance (illusion)')
    expect(detail('Fire Dart')).to include('Resonance (elemental)')
    expect(detail('Spark Shower')).to include('Resonance (amplification)')
  end

  it 'marks an advanced spell or version' do
    expect(detail('Lesser Paralyze')).to include('>Advanced<')
    expect(detail('Stiffen')).to include('>Advanced<')
    expect(detail('Mage Hand')).not_to include('>Advanced<')
  end

  it 'marks a language-dependent spell after its school, and says what that means' do
    laugh = SpellDetail.view(Abilities.lookup('Hideous Laughter', axis_index: 0))
    expect(laugh[:school]).to eq('Enchantment (delusion) [language-dependent, mind-affecting]')
    expect(laugh[:conditions].find { |c| c[:name] == 'Language-Dependent' }[:description]).to include('share a language')
    expect(SpellDetail.view(Abilities.lookup('Paralysis', axis_index: 0))[:school]).to eq('Enchantment (compulsion) [mind-affecting]')
  end

  it 'writes the size of a spell\'s area after its range' do
    range = ->(name, tier) { SpellDetail.view(Abilities.lookup(name, axis_index: tier))[:range] }
    expect(range.call('Grudge', 3)).to eq("Medium · 30' radius")
    expect(range.call('Speak with Plants', 3)).to eq('Self · 1 mile radius')
    expect(range.call('Protection from Poison', 0)).to eq('Touch')
    expect((0..3).map { |t| range.call('Light', t) })
      .to eq(["Touch · 20' radius", "Close · 30' radius", "Close · 60' radius", "Close · 60' radius"])
    area = ->(a) { SpellDetail.range('range' => 'Self', 'area' => a) }
    expect(area.call('shape' => 'square', 'size' => 2)).to eq("Self · 10' square")
    expect(area.call('shape' => 'cone', 'size' => 6)).to eq("Self · 30' cone")
    expect(area.call('shape' => 'circle', 'size' => 'Long')).to eq('Self · Long radius')
    expect(area.call('shape' => 'circle', 'size' => '2*rank')).to eq("Self · rank*10' radius")
  end

  it 'says when a duration is Concentration, and its longest' do
    duration = ->(name, i) { SpellDetail.view(Abilities.lookup(name, axis_index: i))[:duration] }
    expect(duration.call('Illusion of Calm', 3)).to eq('Concentration (max rank minutes)')
    expect(duration.call('Call of Kali Ma', 1)).to eq('Concentration')
    expect(duration.call('Call of Kali Ma', 3)).to eq('rank turns') # not channeled at this Tier
    expect(duration.call('Light', 0)).not_to include('Concentration')
    expect(detail('Calm Draw')).to include('Concentration (max rank turns)')
    row = SpellList.rows.find { |r| r[:name] == 'Mage Hand' }
    expect(row[:duration]).to eq('Concentration (max rank turns)')
  end

  it 'names the mod a default-damage spell adds' do
    expect(detail('Fire Dart')).to include('Successes + Quarter Mod + casting roll bonuses')
    expect(detail('Fire Burst')).to include('Successes + Half Mod + casting roll bonuses')
    expect(detail('Acid Dart')).to include('Successes + Quarter Mod + casting roll bonuses')
    expect(detail('Light')).not_to include('<th>Damage</th>')
  end

  it 'leads Hearsay with its shared text' do
    expect(detail('Question Spirits')).to include('Only works in a town or larger settlement.')
  end

  it 'writes the Subschool under its School, as the spell line does' do
    expect(SpellDetail.schools(Abilities.lookup('Dazzle'))).to eq([
      { name: 'Resonance', description: 'Creating, altering or removing light, sound and energy.' },
      { name: 'Resonance (amplification)', description: 'Subschool of Resonance. Raw light and sound, turned up until they overwhelm.' }
    ])
  end

  it 'gives the spell screen what each School and Subschool covers, by its boxed name' do
    text = PlayerCreation.spell_school_text
    expect(text['Resonance']).to eq('Creating, altering or removing light, sound and energy.')
    expect(text['Illusion']).to eq('Fine control of light and sound to deceive the senses.')
  end

  it 'gives the spell screen each spell\'s School and Subschool' do
    map = PlayerCreation.spell_schools
    expect(map['Dazzle']).to eq(school: 'Resonance', subschool: 'Amplification')
    expect(map['Coalesce']).to eq(school: 'Convergence', subschool: 'Calling')
    expect(map['Murderous Command']).to eq(school: 'Enchantment', subschool: 'Compulsion')
    expect(map['Command']).to eq(school: 'Enchantment', subschool: 'Compulsion')
    expect(map['Recharge']).to eq(school: 'Transmutation', subschool: 'Imbuing')
    expect(map['Blindspot']).to eq(school: 'Enchantment', subschool: 'Delusion')
    expect(map.values.map { |v| v[:school] }.uniq).not_to include('Universal')
  end
end
