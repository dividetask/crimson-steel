require_relative 'common_docs'

# The extra fields the app's character sheet lays out
# (docs/project/android_app.md → Sheet): the header line, which Attributes
# spells, items or damage have changed, each Skill's Proficiency Category
# letter and the math behind its dice, and the Conditions list.
module SheetLayout
  module_function

  # Breakdown labels that make up an Attribute's own value. Anything else
  # (a Bonus Type, Condition damage) changes it.
  OWN_PARTS = %w[base racial inherent feat].freeze
  RATE_LETTERS = { aligned: 'A', unaligned: 'U', opposed: 'O' }.freeze
  RATE_ORDER = %i[aligned unaligned opposed].freeze

  def titleize(key)
    key.to_s.split('_').map(&:capitalize).join(' ')
  end

  # "Tier 2, Level 6 Halfling Bard 2/Cleric 4"; one class shows no level.
  def header(acc, tier)
    classes = acc.leveling_classes.map { |k, e| { name: titleize(k), level: e[:level].to_i } }
    cls = classes.size == 1 ? classes.first[:name] : classes.map { |c| "#{c[:name]} #{c[:level]}" }.join('/')
    lead = [("Tier #{tier}" if tier), "Level #{acc.total_level}"].compact.join(', ')
    [lead, titleize(acc.race), cls].reject(&:empty?).join(' ')
  end

  # The Attribute's parts, with Condition damage as the gap between their
  # sum and the score (Conditions adjust the score after the parts add up).
  def attribute_parts(acc, key, score)
    parts = Array(acc.attribute_breakdown(key)).map { |p| { label: p[:label].to_s, amount: p[:amount].to_i } }
    gap = score.to_i - [parts.sum { |p| p[:amount] }, 1].max
    parts << { label: 'damage', amount: gap } unless gap.zero?
    parts
  rescue StandardError
    []
  end

  def attribute_change(parts)
    extra = parts.reject { |p| OWN_PARTS.include?(p[:label]) || p[:label].start_with?('base') }
    { up: extra.any? { |p| p[:amount].positive? }, down: extra.any? { |p| p[:amount].negative? } }
  end

  # "19 base + 2 inherent + 1 equipment - 4 damage"
  def parts_text(parts)
    parts.each_with_index.map do |p, i|
      n = p[:amount]
      if i.zero? then "#{n} #{p[:label]}"
      else "#{n.negative? ? '-' : '+'} #{n.abs} #{p[:label]}"
      end
    end.join(' ')
  end

  # The best Category among the Classes that give the key ranks.
  def rate_letter(acc, key)
    rates = Array(acc.rank_sources(key)).map { |s| s[:rate] }.compact
    best = RATE_ORDER.find { |r| rates.include?(r) }
    best && RATE_LETTERS[best]
  rescue StandardError
    nil
  end

  def rate_name(letter)
    { 'A' => 'Aligned', 'U' => 'Unaligned', 'O' => 'Opposed' }[letter]
  end

  # The Skill's Prowess and its dice bonus, each with its parts.
  def skill_detail(acc, key)
    b = Proficiencies::Compute.breakdown(key: key, creature: acc)
    attr = ClassList::ATTR_NAMES[b[:attribute].to_s] || b[:attribute].to_s
    prowess = "Prowess #{b[:prowess]} (#{b[:attribute_contribution]} #{attr} + #{b[:ranks]} ranks)"
    mods = []
    mods << [b[:bonus], 'Competency'] unless b[:bonus].to_i.zero?
    mods << [b[:penalty], b[:penalty_source] || 'penalty'] unless b[:penalty].to_i.zero?
    guidance = Array(acc.skill_modifiers(key)).map { |type, amt| [amt.to_i, titleize(type)] }
    mods.concat(guidance)
    { prowess: prowess, prowess_value: b[:prowess].to_i, bonus_parts: mods.map { |amt, what| "#{amt.negative? ? '-' : '+'}#{amt.abs} #{what}" }.join(' '),
      benefited: guidance.any? { |amt, _| amt.positive? } }
  rescue StandardError
    { prowess: nil, prowess_value: nil, bonus_parts: '', benefited: false }
  end

  # Each carried Ritual book on its own: its name and its spells by Tier.
  def spellbooks(acc)
    cat = Equipment.catalog
    CreatureSheet.inventory(acc).select { |st| CreatureSheet.inscribable?(st, cat) }.map do |st|
      { name: (CreatureSheet.item_display_name(st, cat) rescue st.item_type.to_s),
        groups: CreatureSheet.spell_groups(Array(st.inscribed_spells)).map { |g| { tier: g[:tier], names: Array(g[:names]) } } }
    end
  rescue StandardError
    []
  end

  # Active Effects, Afflictions, Major / Moderate HP damage and all Ability
  # Damage. Minor HP damage heals on its own, so it is left off.
  def conditions(acc, active_effects, afflictions)
    out = Array(active_effects).map { |e| { name: e[:name].to_s, detail: '' } }
    Array(afflictions).each do |a|
      out << { name: a[:name].to_s, detail: "Potency #{a[:potency]}; #{a[:save]}" }
    end
    st = (Conditions.store.instance_for(acc.id)&.state rescue nil)
    return out unless st
    %i[major moderate minor].each do |sev|
      n = (st.hp_damage[sev] || 0).to_i
      out << { name: "#{titleize(sev)} damage", detail: n.to_s } if n.positive? && sev != :minor
      (st.ability_damage_at(sev) || {}).each do |attr, amt|
        next unless amt.to_i.positive?
        name = ClassList::ATTR_NAMES[attr.to_s] || titleize(attr)
        out << { name: "#{titleize(sev)} #{name} damage", detail: amt.to_i.to_s }
      end
    end
    out
  end

  # What an Attribute is, from the player's manual (creatures_design.md,
  # Chapter "Attributes"): its row of the table, "| Strength | Raw physical power: … |".
  # nil when not found.
  def attribute_description(label)
    @attribute_descriptions ||= begin
      path  = CommonDocs.find('creatures')&.design_path
      lines = path ? File.readlines(path, chomp: true, encoding: 'UTF-8') : []
      start = lines.index { |l| l =~ /\A@chapter \d+ Attributes\s*\z/ }
      rows  = start ? lines[(start + 1)..].take_while { |l| l !~ /\A##\s/ } : []
      names = ClassList::ATTR_NAMES.values.join('|')
      rows.each_with_object({}) do |l, h|
        h[Regexp.last_match(1)] = Regexp.last_match(2).gsub(/\*\*|`/, '').strip if l =~ /\A\|\s*(#{names})\s*\|\s*(.+?)\s*\|\s*\z/
      end
    end
    @attribute_descriptions[label.to_s]
  rescue StandardError
    nil
  end
end
