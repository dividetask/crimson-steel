require_relative 'creatures/formula'

# Tables worked out from the rule data, for the {{chart: …}} directive in
# the design docs (docs/common/file_conventions.md → Charts). A chart
# reads the live config values, so a retuned value changes the table
# without anyone editing the prose.
#
#   {{chart: advancement | levels: 1-5}}           ranks by Class Level, per Proficiency Category
#   {{chart: attribute prowess | from: 1 | to: 20 | columns: 4}}
#                                                  what an Attribute score adds to Prowess
#   {{chart: prowess dice}}                        Prowess → Competency and Dice Cap
#   {{chart: skills by attribute}}                 the Skill catalog, a table per driving Attribute
module RuleCharts
  ATTRIBUTE_NAMES = {
    'str' => 'Strength', 'dex' => 'Dexterity', 'con' => 'Constitution',
    'int' => 'Intelligence', 'wis' => 'Wisdom', 'cha' => 'Charisma'
  }.freeze

  module_function

  # nil when the chart is unknown or its data is missing.
  def render(spec, values, skills)
    name, *rest = spec.split('|').map(&:strip)
    options = rest.to_h { |option| option.split(':', 2).map { |part| part.to_s.strip } }
    case name
    when 'advancement' then advancement(values, options)
    when 'attribute prowess' then attribute_prowess(values, options)
    when 'prowess dice' then prowess_dice(values)
    when 'skills by attribute' then skills_by_attribute(values, skills)
    end
  end

  # The ranks a Skill has at each Class Level, from the Proficiency
  # Advancement Rates formulas.
  def advancement(values, options)
    rates = values['Proficiency Advancement Rates']
    return nil unless rates.is_a?(Hash) && rates.any?

    first, last = (options['levels'] || '1-5').split('-').map(&:to_i)
    rows = (first..(last || first)).map do |level|
      [level.to_s] + rates.values.map { |formula| Creatures::Formula.eval(formula.to_s, level: level).to_s }
    end
    table([['Level'] + rates.keys], rows)
  end

  # Attribute score → its share of Prowess, in `columns` side-by-side
  # pairs so twenty scores fit in five rows.
  def attribute_prowess(values, options)
    baseline = values['Attribute Baseline']
    divisor  = values['Attribute Contribution Divisor']
    return nil unless baseline.is_a?(Integer) && divisor.is_a?(Integer) && divisor.positive?

    scores  = ((options['from'] || 1).to_i..(options['to'] || 20).to_i).to_a
    columns = [(options['columns'] || 4).to_i, 1].max
    height  = (scores.length / columns.to_f).ceil
    rows = (0...height).map do |r|
      (0...columns).flat_map do |c|
        score = scores[c * height + r]
        score ? [score.to_s, signed(((score - baseline).to_f / divisor).floor)] : ['', '']
      end
    end
    table([%w[Attribute Prowess] * columns], rows, 'pairs-table')
  end

  # Prowess → Competency and Dice Cap through one full block and into the
  # next (dice_resolution_design.md → Translate Skill Prowess).
  def prowess_dice(values)
    range = values['Dice Count Range']
    min   = values['Minimum Dice Count']
    return nil unless range.is_a?(Integer) && min.is_a?(Integer) && range.positive?

    rows = (0..range + 1).map do |prowess|
      competency = (prowess.to_f / range).floor
      [prowess.to_s, signed(competency), (min + prowess - competency * range).to_s]
    end
    table([['Prowess', 'Competency', 'Dice Cap']], rows)
  end

  # Every Skill, under a heading for its driving Attribute, in the
  # Attributes' own order.
  def skills_by_attribute(values, skills)
    return nil unless skills.is_a?(Hash) && skills.any?

    order = Array(values['Attributes']).map(&:to_s)
    order += skills.values.map { |s| s['attribute'].to_s }.uniq - order
    order.filter_map do |attr|
      rows = skills.select { |_, s| s.is_a?(Hash) && s['attribute'].to_s == attr }
      next if rows.empty?

      body = rows.map do |key, s|
        %(<tr><th scope="row"><strong>#{escape(CatalogTables.humanize(key))}</strong></th><td>#{escape(s['description'])}</td></tr>)
      end
      %(<h3>#{escape(ATTRIBUTE_NAMES.fetch(attr, attr.upcase))}</h3>) +
        %(<table class="catalog-table skill-list"><tbody>#{body.join}</tbody></table>)
    end.join
  end

  def signed(n) = n.positive? ? "+#{n}" : n.to_s

  def table(head_rows, rows, extra_class = nil)
    out = +%(<table class="catalog-table#{" #{extra_class}" if extra_class}"><thead>)
    head_rows.each { |r| out << '<tr>' << r.map { |h| "<th>#{escape(h)}</th>" }.join << '</tr>' }
    out << '</thead><tbody>'
    rows.each { |r| out << '<tr>' << r.map { |c| "<td>#{escape(c)}</td>" }.join << '</tr>' }
    out << '</tbody></table>'
  end

  def escape(text) = CatalogTables.escape(text)
end
