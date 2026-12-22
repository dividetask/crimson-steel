require_relative 'creatures/formula'
require_relative 'creatures/advancement'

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
#   {{chart: saving throws}}                       each Attribute's Saving Throw and what it resists
#   {{chart: class table | class: druid | levels: 1-5}}
#                                                  a Class's ranks and features, level by level
module RuleCharts
  ATTRIBUTE_NAMES = {
    'str' => 'Strength', 'dex' => 'Dexterity', 'con' => 'Constitution',
    'int' => 'Intelligence', 'wis' => 'Wisdom', 'cha' => 'Charisma'
  }.freeze

  module_function

  # nil when the chart is unknown or its data is missing.
  # `catalog` is skills.yaml; `classes` is creatures_advancement.yaml → Classes.
  def render(spec, values, catalog, classes: {})
    name, *rest = spec.split('|').map(&:strip)
    options = rest.to_h { |option| option.split(':', 2).map { |part| part.to_s.strip } }
    case name
    when 'advancement' then advancement(values, options)
    when 'attribute prowess' then attribute_prowess(values, options)
    when 'prowess dice' then prowess_dice(values)
    when 'skills by attribute' then skills_by_attribute(values, catalog['Skills'])
    when 'saving throws' then saving_throws(values, catalog['Saves'])
    when 'class table' then class_table(values, classes, options)
    end
  end

  # What each level of a Class gives (creatures_design.md → Classes): its
  # ranks in Martial and in its good and poor saves, the Spell Points of a
  # Class whose points depend on level alone, and its features.
  def class_table(values, classes, options)
    key   = options['class'].to_s
    cls   = resolved_class(classes, key)
    rates = values['Proficiency Advancement Rates']
    return nil unless cls && rates.is_a?(Hash)

    ranks = lambda do |speed, level|
      formula = rates.find { |name, _| name.to_s.casecmp?(speed.to_s) }&.last
      formula ? Creatures::Formula.eval(formula.to_s, level: level).to_s : CatalogTables::BLANK
    end
    points   = spell_points(cls)
    features = class_features(values, classes, key, cls)

    first, last = (options['levels'] || '1-5').split('-').map(&:to_i)
    rows = (first..(last || first)).map do |level|
      row = [level.to_s, ranks.call(cls['martial_advancement'], level), ranks.call('aligned', level),
             ranks.call('opposed', level)]
      row << points.call(level).to_s if points
      row << (features[level].empty? ? CatalogTables::BLANK : features[level].join(', '))
    end
    head = ['Level', 'Martial ranks', 'Good save ranks', 'Poor save ranks']
    head << 'Spell points' if points
    table([head + ['Features']], rows)
  end

  # A Class entry, with its parent's values under it when it is an Archetype.
  def resolved_class(classes, key)
    entry = classes[key]
    return nil unless entry.is_a?(Hash)
    return entry unless entry['parent_class']

    parent = classes[entry['parent_class']]
    parent.is_a?(Hash) ? Creatures::Advancement.merge_archetype(entry, parent) : nil
  end

  # Points by level, for a Class that buys spells with points set by level
  # alone (`spontaneous`). Arcane Study points also read Intelligence, so
  # no level has one number.
  def spell_points(cls)
    sel = cls['spell_selection']
    return nil unless sel.is_a?(Hash) && sel['mode'].to_s == 'spontaneous'

    lambda do |level|
      next 0 if level < sel.fetch('starts_at_level', 1).to_i
      [Creatures::Formula.eval(sel['budget'].to_s, level: level, int: 0), 0].max
    end
  end

  # Level => the names of what it brings: the Class's own features, the
  # Archetype choice, and a deity's Channel Divinity for a Class with a deity.
  def class_features(values, classes, key, cls)
    features = Hash.new { |h, level| h[level] = [] }
    (cls['ability_progression'] || {}).each do |level, names|
      features[level.to_i].concat(Array(names).map { |name| feature_name(name) })
    end
    archetype = values['Archetype Level']
    has_archetypes = classes.any? { |_, c| c.is_a?(Hash) && c['parent_class'].to_s == key && !c['npc_class'] }
    features[archetype] << 'Archetype' if archetype.is_a?(Integer) && has_archetypes
    deity = values['Deity Channel Divinity Level']
    divine = cls['spell_selection'].is_a?(Hash) && cls['spell_selection']['mode'].to_s == 'divine'
    features[deity] << "Deity's Channel Divinity" if deity.is_a?(Integer) && divine
    features
  end

  SMALL_WORDS = %w[a an and for in of the to].freeze

  def feature_name(key)
    key.to_s.split('_').each_with_index.map do |word, i|
      i.positive? && SMALL_WORDS.include?(word) ? word : word.capitalize
    end.join(' ')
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
    foot = ['Formula'] + rates.values.map { |formula| plain_formula(formula.to_s) }
    table([['Level'] + rates.keys], rows, nil, foot)
  end

  # A formula as a player reads it: no floor(), × and ÷ for * and /.
  def plain_formula(formula)
    out = formula.dup
    while (start = out.index('floor('))
      depth = 0
      close = (start + 5...out.length).find do |i|
        depth += 1 if out[i] == '('
        depth -= 1 if out[i] == ')'
        depth.zero?
      end
      break unless close

      out = out[0...start] + out[start + 6...close] + out[close + 1..]
    end
    out.gsub('*', '×').gsub('/', '÷').squeeze(' ').strip
  end

  # Attribute score → its share of Prowess, in `columns` side-by-side
  # pairs so twenty scores fit in five rows. An empty .pair-gap column
  # parts the pairs, so each reads as a table of its own.
  def attribute_prowess(values, options)
    baseline = values['Attribute Baseline']
    divisor  = values['Attribute Contribution Divisor']
    return nil unless baseline.is_a?(Integer) && divisor.is_a?(Integer) && divisor.positive?

    scores  = ((options['from'] || 1).to_i..(options['to'] || 20).to_i).to_a
    columns = [(options['columns'] || 4).to_i, 1].max
    height  = (scores.length / columns.to_f).ceil
    rows = (0...height).map do |r|
      (0...columns).map do |c|
        score = scores[c * height + r]
        score ? [score.to_s, signed(((score - baseline).to_f / divisor).floor)] : ['', '']
      end
    end
    pairs_table(Array.new(columns) { %w[Attribute Prowess] }, rows)
  end

  def pairs_table(head, rows)
    line = lambda do |pairs, tag|
      '<tr>' + pairs.map { |pair| pair.map { |c| "<#{tag}>#{escape(c)}</#{tag}>" }.join }
                    .join(%(<#{tag} class="pair-gap"></#{tag}>)) + '</tr>'
    end
    %(<table class="catalog-table pairs-table"><thead>#{line.call(head, 'th')}</thead>) +
      "<tbody>#{rows.map { |r| line.call(r, 'td') }.join}</tbody></table>"
  end

  # Prowess → Competency and Dice Cap through one full block and into the
  # next (dice_resolution_design.md → Translate Skill Prowess). Prowess 0's
  # Competency is starred: untrained, it also takes the Non-Proficiency
  # Penalty.
  def prowess_dice(values)
    range = values['Dice Count Range']
    min   = values['Minimum Dice Count']
    return nil unless range.is_a?(Integer) && min.is_a?(Integer) && range.positive?

    rows = (0..range + 1).map do |prowess|
      competency = (prowess.to_f / range).floor
      mark = prowess.zero? ? '*' : ''
      [prowess.to_s, signed(competency) + mark, (min + prowess - competency * range).to_s]
    end
    note = %(<p class="chart-note">* Untrained checks impose a #{escape(values['Non-Proficiency Penalty Value'].to_s)} Circumstance penalty; see below.</p>)
    table([['Prowess', 'Competency', 'Dice Cap']], rows) + note
  end

  def saving_throws(values, saves)
    return nil unless saves.is_a?(Hash) && saves.any?

    order = Array(values['Attributes']).map(&:to_s)
    keys = order.select { |a| saves.key?(a) } + (saves.keys - order)
    rows = keys.map { |a| %(<tr><th scope="row"><strong>#{escape(ATTRIBUTE_NAMES.fetch(a, a.upcase))}</strong></th><td>#{escape(saves[a])}</td></tr>) }
    %(<table class="catalog-table skill-list"><thead><tr><th>Attribute</th><th>Resists</th></tr></thead><tbody>#{rows.join}</tbody></table>)
  end

  # Every Skill, under a heading for its driving Attribute, in the
  # Attributes' own order. A Skill every character must take (required:
  # true) says so beside its name.
  def skills_by_attribute(values, skills)
    return nil unless skills.is_a?(Hash) && skills.any?

    order = Array(values['Attributes']).map(&:to_s)
    order += skills.values.map { |s| s['attribute'].to_s }.uniq - order
    order.filter_map do |attr|
      rows = skills.select { |_, s| s.is_a?(Hash) && s['attribute'].to_s == attr }
      next if rows.empty?

      body = rows.map do |key, s|
        required = s['required'] ? ' (required)' : ''
        %(<tr><th scope="row"><strong>#{escape(CatalogTables.humanize(key))}</strong>#{required}</th><td>#{escape(s['description'])}</td></tr>)
      end
      %(<h3>#{escape(ATTRIBUTE_NAMES.fetch(attr, attr.upcase))}</h3>) +
        %(<table class="catalog-table skill-list"><tbody>#{body.join}</tbody></table>)
    end.join
  end

  def signed(n) = n.positive? ? "+#{n}" : n.to_s

  def table(head_rows, rows, extra_class = nil, foot = nil)
    out = +%(<table class="catalog-table#{" #{extra_class}" if extra_class}"><thead>)
    head_rows.each { |r| out << '<tr>' << r.map { |h| "<th>#{escape(h)}</th>" }.join << '</tr>' }
    out << '</thead><tbody>'
    rows.each { |r| out << '<tr>' << r.map { |c| "<td>#{escape(c)}</td>" }.join << '</tr>' }
    out << '</tbody>'
    out << '<tfoot><tr>' << foot.map { |c| "<td>#{escape(c)}</td>" }.join << '</tr></tfoot>' if foot
    out << '</table>'
  end

  def escape(text) = CatalogTables.escape(text)
end
