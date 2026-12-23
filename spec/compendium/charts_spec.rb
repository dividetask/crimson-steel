require 'spec_helper'
require_relative '../../app'

# {{chart: …}} tables are worked out from config (lib/rule_charts.rb). Each
# must agree with the code that plays the rule.
RSpec.describe RuleCharts do
  let(:concept) { CommonDocs.find('proficiencies') }
  let(:values)  { CommonDocs.substitution_values(concept) }

  def rows(spec)
    html = CommonDocs.chart(spec, values, concept)
    html.scan(%r{<tbody>(.*?)</tbody>}m).flatten.join.scan(%r{<tr>(.*?)</tr>}m).flatten
        .map { |r| r.scan(%r{<t[dh][^>]*>(.*?)</t[dh]>}).flatten.map { |c| c.gsub(/<[^>]+>/, '') } }
  end

  it 'turns Prowess into the Competency and Dice Cap the dice code uses' do
    rows('prowess dice').each do |prowess, competency, dice|
      cap, bonus = DiceResolution.translate_prowess(prowess.to_i)
      expect([competency.to_i, dice.to_i]).to eq([bonus, cap])
    end
  end

  it 'gives each Attribute score the Prowess share the code gives it' do
    rows('attribute prowess | from: 1 | to: 20 | columns: 4').map { |r| r.reject(&:empty?) }.flatten.each_slice(2) do |score, share|
      expect(share.to_i).to eq(Proficiencies::Compute.attribute_contribution(score.to_i))
    end
  end

  it "prints the ranks a Class's level table shows" do
    wizard = ClassList.detail('wizard')[:progression]
    rows('advancement | levels: 1-5').each do |level, aligned, unaligned, opposed|
      r = wizard.find { |p| p[:level] == level.to_i }
      expect([aligned, unaligned, opposed].map(&:to_i)).to eq([r[:aligned], r[:unaligned], r[:opposed]])
    end
  end

  it 'shows each advancement formula without floor()' do
    html = CommonDocs.chart('advancement | levels: 1-5', values, concept)
    expect(html).to include('<tfoot><tr><td>Formula</td>')
    expect(html).not_to include('floor')
    expect(RuleCharts.plain_formula('floor(5 * level / 3)')).to eq('5 × level ÷ 3')
  end

  it 'parts the Attribute pairs with an empty gap column' do
    html = CommonDocs.chart('attribute prowess | from: 1 | to: 20 | columns: 4', values, concept)
    expect(html.scan('<th class="pair-gap"></th>').length).to eq(3)
  end

  it "stars Prowess 0's Competency and notes the untrained penalty from config" do
    html = CommonDocs.chart('prowess dice', values, concept)
    expect(rows('prowess dice').first[1]).to eq('0*')
    expect(html).to include("impose a #{values['Non-Proficiency Penalty Value']} Circumstance penalty")
  end

  it 'lists every Skill once with its Attribute, read down each column' do
    skills = YAML.safe_load_file(File.join(concept.dir, 'skills.yaml'))['Skills']
    cells  = rows('skill list | columns: 4')
    expect(cells.map(&:length)).to all(eq(4))
    named = cells.transpose.flatten.reject(&:empty?)
    expect(named).to eq(named.sort)
    expect(named.length).to eq(skills.length)
    expect(named).to include('Larceny (Dex)', 'Lore (Int)')
  end

  it 'gives a Magical Skill a Use for each spell school and subschool' do
    named = rows('magical uses').map(&:first)
    expect(named).to include('Spellcasting', 'Concentration', 'Enchantment', 'Resonance', 'Resonance (illusion)')
    expect(named).not_to include('Universal')
  end

  it "lists every Attribute's Saving Throw from skills.yaml" do
    html = CommonDocs.chart('saving throws', values, concept)
    saves = YAML.safe_load_file(File.join(concept.dir, 'skills.yaml'))['Saves']
    expect(saves.keys).to match_array(%w[str dex con int wis cha])
    saves.each_value { |d| expect(html).to include(CatalogTables.escape(d)) }
  end

  it 'gives every Class two aligned saves and the other four opposed' do
    YAML.safe_load_file('docs/common/creatures/creatures_advancement.yaml')['Classes'].each do |key, c|
      next unless c['saves']

      expect([c['saves']['aligned'].length, c['saves']['opposed'].length]).to eq([2, 4]), key
      expect(c['saves']['aligned'] + c['saves']['opposed']).to match_array(%w[str dex con int wis cha]), key
    end
  end

  describe 'class table' do
    let(:classes) { YAML.safe_load_file('docs/common/creatures/creatures_advancement.yaml')['Classes'] }

    def table(key) = CommonDocs.chart("class table | class: #{key} | levels: 1-5", values, concept)
    def head(key)  = table(key)[%r{<thead>(.*?)</thead>}m, 1].scan(%r{<th>(.*?)</th>}).flatten

    it "prints the ranks a Class's levels give in Martial and in its saves" do
      ClassList.base_class_keys.each do |key|
        speed = classes[key]['martial_advancement'].to_sym
        ClassList.detail(key)[:progression].first(5).zip(rows("class table | class: #{key} | levels: 1-5")) do |level, row|
          expect(row.first(4).map(&:to_i)).to eq([level[:level], level[speed], level[:aligned], level[:opposed]]), key
        end
      end
    end

    it 'gives Spell Points only to a Class whose points depend on level alone' do
      expect(head('wizard')).to eq(['Level', 'Martial ranks', 'Good save ranks', 'Poor save ranks', 'Features'])
      expect(head('bard')).to include('Spell points')
      points = ClassList.detail('sorcerer')[:progression].first(5).map { |level| level[:spell_points].to_s }
      expect(rows('class table | class: sorcerer | levels: 1-5').map { |row| row[4] }).to eq(points)
    end

    it "names each level's features, the Archetype choice and a deity's Channel Divinity" do
      features = ->(key) { rows("class table | class: #{key} | levels: 1-5").map(&:last) }
      expect(features.call('bard')[1]).to eq('Jack of All Trades, Better Lucky Than Good, Performance Feat')
      expect(features.call('bard')[values['Archetype Level'] - 1]).to end_with(', Archetype')
      expect(features.call('fighter')).to eq(['Weapon Training, Armor Training, Pending Abilities'] + [CatalogTables::BLANK] * 4)
      expect(features.call('cleric')[values['Deity Channel Divinity Level'] - 1]).to eq("Deity's Channel Divinity")
    end

    it "gives an Archetype its parent's table with its own changes" do
      martial = ->(key) { rows("class table | class: #{key} | levels: 1-5").map { |row| row[1] } }
      expect(martial.call('ranger')).to eq(martial.call('fighter'))
      expect(martial.call('ranger')).not_to eq(martial.call('druid'))
    end

    it 'marks an unknown Class loudly' do
      expect(table('nope')).to include('doc-missing-key')
    end
  end

  it 'names the largest Dice Cap without arithmetic in the prose' do
    expect(values['Maximum Dice Count']).to eq(values['Minimum Dice Count'] + values['Dice Count Range'] - 1)
  end

  it 'marks an unknown chart loudly' do
    expect(CommonDocs.chart('nope', values, concept)).to include('doc-missing-key')
  end
end
