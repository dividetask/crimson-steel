require 'abilities'
require 'spell_icons'
require 'spell_detail'

# Rows for the Compendium's Spell List page (docs/common/ui/abilities_spell_list_stub.md).
# Every Spell is expanded into its individual Variants — a Tier-axis Spell
# yields one row per Tier (Heal → Heal Petty Wounds, Heal Lesser Wounds, …); an
# aspect-axis Spell one row per differently named aspect.
# Rows are sorted by Tier (lowest first), then name.
# Casting Skills exclude the Universal Spell Casting Skills (Evocation).
module SpellList
  module_function

  LEAD = 'Every spell in the catalog. Click a spell to see its full description. Use the filters to narrow the list.'.freeze

  def rows
    universal = Array((Abilities.catalog.config.universal_casting_skills rescue [])).map(&:to_s)
    (Abilities.list(type: 'spell') rescue []).flat_map do |e|
      base = e['name'].to_s
      next [] if base.empty?
      variant_indices(e).filter_map do |i|
        v = (Abilities.lookup(base, axis_index: i) rescue nil) or next nil
        row_for(v, universal, base)
      end
    end.uniq { |r| r[:name] }.sort_by { |r| [r[:tier], r[:name]] }
  end

  # ---- The spell screen (docs/project/compendium.md → The Spells view) ----
  # The tablet's spell screen (android/…/ui/SpellPicker.kt), laid out here.

  COLUMNS = 6
  POPUP_COLUMNS = 3
  MIN_BOX = 2
  EVEN_BOX = 3

  # One group per catalog Spell: its versions as the spell popup describes them.
  def groups
    (Abilities.list(type: 'spell') rescue []).filter_map do |e|
      name = e['name'].to_s
      next if name.empty?

      versions = variant_indices(e).filter_map { |i| (v = Abilities.lookup(name, axis_index: i) rescue nil) && SpellDetail.view(v) }
      next if versions.empty?

      { key: name, label: name, school: cap(e['school']), subschool: cap(e['subschool']),
        tier: versions.filter_map { |v| v[:tier_min] }.min,
        icon: SpellIcons.web_path(name) || SpellIcons.web_path_or_default(versions.first[:name], name),
        versions: versions }
    end
  end

  # [[School, [[Subschool, groups]]]]: Schools A–Z, then no School; in each, the
  # groups with no Subschool first, then each Subschool A–Z; groups A–Z.
  def by_school(groups)
    groups.group_by { |g| g[:school] }.sort_by { |s, _| [s.nil? ? 1 : 0, s.to_s] }.map do |school, list|
      subs = list.group_by { |g| g[:subschool] }.sort_by { |s, _| [s.nil? ? 0 : 1, s.to_s] }
                 .map { |sub, gs| [sub, gs.sort_by { |g| g[:label].downcase }] }
      [school, subs]
    end
  end

  # A School's row in [cols] cells: its loose groups, then each Subschool box
  # with its span, whether it wraps (L-shaped) and, when it does, the cell it starts at.
  def row_layout(subs, cols)
    loose = subs.select { |s, _| s.nil? }.flat_map(&:last)
    boxed = subs.reject { |s, _| s.nil? }
    spans = box_spans(loose.size, boxed.map { |_, gs| gs.size }, cols)
    { loose: loose,
      boxes: boxed.each_with_index.map { |(sub, gs), i| { name: sub, groups: gs }.merge(spans[i]) } }
  end

  # SpellPicker.boxSpans: each box as wide as its groups, at least MIN_BOX cells.
  # One that doesn't fit, with MIN_BOX or more cells left, wraps; with fewer it
  # starts the next row, and the last box of a row stretches to fill it.
  def box_spans(loose, sizes, cols)
    spans = sizes.map { { span: 1, wrap: false } }
    col = loose % cols
    last = nil
    stretch = -> { spans[last][:span] += cols - col if last }
    sizes.each_with_index do |n, i|
      want = n.clamp(MIN_BOX, cols)
      free = cols - col
      if want > free
        if free >= MIN_BOX
          spans[i] = { span: free, wrap: true, start: col }
          col = 0
          last = nil
          next
        end
        stretch.call
        col = 0
        last = nil
      end
      nxt = sizes[i + 1]&.clamp(MIN_BOX, cols)
      spans[i] = { span: widened(want, col, nxt, !sizes[i + 2].nil?, cols), wrap: false }
      col += spans[i][:span]
      last = i
      if col == cols
        col = 0
        last = nil
      end
    end
    stretch.call
    spans
  end

  # A box under EVEN_BOX cells takes EVEN_BOX when the next box, of EVEN_BOX or
  # fewer, would otherwise end the row stretched and still fits beside it.
  def widened(want, col, nxt, more, cols)
    return want if want >= EVEN_BOX || nxt.nil? || nxt > EVEN_BOX

    rest = cols - col - want - nxt
    ends_row = rest.positive? && (!more || rest < MIN_BOX)
    ends_row && cols - col - EVEN_BOX - nxt >= 0 ? EVEN_BOX : want
  end

  def cap(s)
    s.to_s.empty? ? nil : s.to_s.capitalize
  end

  # What each School and Subschool covers, by the name its box shows.
  def school_texts
    cfg = Abilities.catalog.config
    cfg.spell_schools.merge(cfg.spell_subschools.transform_values { |d| d['description'] })
       .to_h { |k, d| [k.to_s.capitalize, d.to_s] }
  rescue StandardError
    {}
  end

  # School key → description (abilities_config.yaml → Spell Schools).
  def school_description(key)
    (Abilities.catalog.config.spell_schools[key.to_s] rescue nil)
  end

  # ---- internals -----------------------------------------------------

  # The Variant Axis indices to expand: one per Tier (Tier-axis), one per aspect
  # (aspect-axis), or a single Variant. Mirrors the Abilities resolver.
  def variant_indices(entry)
    n =
      if entry['tier'].is_a?(Array) && !entry['tier'].empty? then entry['tier'].length
      elsif entry['aspects'].is_a?(Array) && !entry['aspects'].empty? then entry['aspects'].length
      else 1
      end
    (0...n).to_a
  end

  def row_for(v, universal, spell = nil)
    tier   = v['tier'].is_a?(Integer) ? v['tier'] : Array(v['tier']).map(&:to_i).min
    skills = base_skills(v).reject { |s| universal.include?(s) }
    saves  = Array(v['save']).filter_map { |s| s.is_a?(Hash) && s['attribute'] ? s['attribute'].to_s : nil }.uniq
    {
      name:         v['name'].to_s.strip,
      school:       v['school'].to_s,
      tier:         tier.to_i,
      skills:       skills,
      skills_label: skills.map { |s| titleize(s) }.join(', '),
      save:         saves.empty? ? nil : saves.map(&:upcase).join(' / '),
      range:        range_label(v['range']),
      duration:     SpellDetail.duration(v),
      activation:   activation_label(v['activation_time']),
      icon:         SpellIcons.web_path_or_default(v['name'].to_s.strip, spell)
    }
  end

  def base_skills(entry)
    s = Array(entry['skills']).map(&:to_s)
    s.empty? ? ['arcana'] : s
  end

  def titleize(key)
    key.to_s.tr('_', ' ').split.map { |w| w.empty? ? w : (w[0].upcase + w[1..]) }.join(' ')
  end

  def range_label(range)
    return '—' if range.nil?
    range.is_a?(Integer) ? "#{range} ft" : range.to_s
  end

  def activation_label(at)
    case at.to_s
    when '', 'main' then 'Main Action'
    else titleize(at)
    end
  end
end
