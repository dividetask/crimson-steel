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
    rows('attribute prowess | from: 1 | to: 20 | columns: 4').flatten.each_slice(2) do |score, share|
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

  it 'lists every Skill under its driving Attribute' do
    html = CommonDocs.chart('skills by attribute', values, concept)
    YAML.safe_load_file(File.join(concept.dir, 'skills.yaml'))['Skills'].each_value do |s|
      expect(html).to include(CatalogTables.escape(s['description']))
    end
    expect(html.index('<h3>Strength</h3>')).to be < html.index('<h3>Charisma</h3>')
  end

  it 'names the largest Dice Cap without arithmetic in the prose' do
    expect(values['Maximum Dice Count']).to eq(values['Minimum Dice Count'] + values['Dice Count Range'] - 1)
  end

  it 'marks an unknown chart loudly' do
    expect(CommonDocs.chart('nope', values, concept)).to include('doc-missing-key')
  end
end
