require 'abilities'
require 'atlas'
require_relative 'conditions/catalog'
require_relative 'sheet_cards'

# What a Spell's detail popup says (docs/common/ui/abilities_spell_detail_stub.md),
# for both the web modal (views/_spell_detail.erb) and the app's Compendium
# (/api/compendium/spell). Read-only: it describes the Spell, it never rolls.
module SpellDetail
  module_function

  # `spell` is a resolved Variant Hash (Abilities.lookup).
  def view(spell)
    tiers = Array(spell['tier']).compact
    saves = (Array(spell['save']) + area_saves(spell)).filter_map do |s|
      next unless s.is_a?(Hash) && s['attribute']
      s['attribute'].to_s.upcase
    end
    # The Universal Spell Casting Skills (Evocation) are appended to every
    # Spell's `skills` at lookup time, but no Skill actually carries Evocation
    # as a Casting Skill — it is the innate / item-granted path (scrolls,
    # potions, wands, and some classes allow it) rather than a Skill on the
    # list. So it is dropped from the Casting Skills shown here.
    universal = Array((Abilities.catalog.config.universal_casting_skills rescue [])).map(&:to_s)
    school = spell['school'] && spell['school'].to_s.capitalize
    school += " (#{spell['subschool']})" if school && !spell['subschool'].to_s.empty?
    marks = Array(spell['descriptors']) + Array(spell['properties']).map { |p| p.tr('_', '-') }
    school += " [#{marks.join(', ')}]" if school && marks.any?
    # Default Spell damage (encounter_design.md): only Spells that state no
    # damage of their own, so the mod is not in any description.
    default_damage = spell['damage_mod'] || (spell['attack_roll'] && Array(spell['damage_type']).compact.any?)
    channel = spell['channel'].is_a?(Hash) ? spell['channel']['description'] : nil
    {
      name:        spell['name'].to_s,
      school:      school,
      tier:        if tiers.length > 1 then "#{tiers.min}–#{tiers.max}"
                   elsif tiers.length == 1 then tiers.first.to_s
                   end,
      tier_min:    tiers.map(&:to_i).min,
      advanced:    !!spell['advanced'],
      range:       range(spell),
      duration:    duration(spell).then { |d| d.empty? ? '—' : d },
      activation:  case spell['activation_time'].to_s
                   when '', 'main' then 'Main Action'
                   when 'bonus' then 'Bonus Action'
                   when 'free' then 'Free Action'
                   else titleize(spell['activation_time'])
                   end,
      save:        saves.empty? ? '—' : saves.uniq.join(' / '),
      damage:      spell['turn_save'] ? 'Casting roll bonuses' : !default_damage ? written_damage(spell) : default_damage_line(spell['damage_mod'].to_s),
      skills:      Array(spell['skills']).reject { |s| universal.include?(s.to_s) }.map { |s| titleize(s) },
      description: spell['description'].to_s.strip.empty? ? nil : spell['description'].to_s,
      channel:     channel.to_s.empty? ? nil : channel.to_s,
      items:       Array(spell['items']).map { |s| titleize(s) },
      schools:     schools(spell),
      conditions:  conditions(spell)
    }
  end

  def default_damage_line(mod)
    ['Successes', ({ 'half' => 'Half Mod', 'none' => nil }.fetch(mod, 'Quarter Mod')), 'casting roll bonuses'].compact.join(' + ')
  end

  def written_damage(spell)
    Abilities.written_damage(spell).map { |d| [d[:formula], d[:severity], d[:damage_type]].compact.join(' ') }.first
  end

  # The Range as every page and tablet shows it, with the size of its Area:
  # "Self · 30' radius".
  def range(spell)
    range = spell['range'].is_a?(Integer) ? "#{spell['range']} ft" : spell['range'].to_s
    [range, area_size(spell)].compact.reject(&:empty?).join(' · ').then { |t| t.empty? ? '—' : t }
  end

  AREA_MEASURES = { 'circle' => 'radius' }.freeze
  FEET_PER_MILE = 5280

  # "10' square", "Long radius" (a named Range), "rank*10' radius" (grows with rank).
  def area_size(spell)
    area = spell['area']
    unless area.is_a?(Hash) && area['size']
      # Light and Darkness fill a radius around their target, with no Area.
      lit = spell.dig('effect_hash', 'radius')
      return lit.is_a?(Integer) ? "#{distance(lit)} radius" : nil
    end

    feet = Atlas::Config.feet_per_square
    size = area['size'].to_s
    size = if size.match?(/\A\d+\z/) then distance(size.to_i * feet)
           elsif (m = size.match(/\A(?:(\d+)\*)?rank\z/)) then "rank*#{(m[1] || 1).to_i * feet}'"
           else size
           end
    "#{size} #{AREA_MEASURES.fetch(area['shape'], area['shape'])}"
  end

  def distance(feet) = (feet % FEET_PER_MILE).zero? ? "#{feet / FEET_PER_MILE} mile" : "#{feet}'"

  # The Duration as every page and tablet shows it: a Channeled Ability ends
  # with its caster's Concentration, so its `duration` is the longest it lasts.
  def duration(spell)
    text = spell['duration'].to_s
    return text unless spell['channel'].is_a?(Hash)
    ['', 'concentration'].include?(text) ? 'Concentration' : "Concentration (max #{text})"
  end

  # The School and Subschool, each with its config description
  # (abilities_config.yaml → Spell Schools / Spell Subschools).
  def schools(spell)
    config = Abilities.catalog.config
    school = spell['school'].to_s
    sub = spell['subschool'].to_s
    return [] if school.empty?

    out = [{ name: school.capitalize, description: config.spell_schools[school].to_s }]
    return out if sub.empty?

    # Written as the spell's own school line has it, so it doesn't read as a School of its own.
    out << { name: "#{school.capitalize} (#{sub})",
             description: "Subschool of #{school.capitalize}. #{config.spell_subschools.dig(sub, 'description')}".strip }
  end

  # The Saves its Area asks of whoever enters it or ends a turn in it (Slick
  # has no target and saves only these).
  def area_saves(spell)
    (spell['area'].is_a?(Hash) ? [spell['area']] : Array(spell['area'])).grep(Hash).flat_map { |a| a.select { |k, _| k.to_s.start_with?('on_') }.values.flat_map { |v| Array(v) } }
  end

  # Words a description uses as plain English, not as the condition:
  # "casting skill", "a held item", "not compelled", "even if blind".
  TEXT_ONLY_WORDS = %w[casting spiritual_weapon held compelled blind].freeze

  # The conditions the Spell inflicts, each with what it does: those its data
  # names (a Save's result, an Area's), then those its description names.
  def conditions(spell)
    names = Conditions::Catalog.shared.condition_names
    found = []
    walk = lambda do |o|
      case o
      when Hash then o.each { |k, v| walk.call(v) unless k == 'description' }
      when Array then o.each { |v| walk.call(v) }
      when String then found << o if names.key?(o)
      end
    end
    walk.call(spell)
    text = spell['description'].to_s.downcase
    found += (names.keys - TEXT_ONLY_WORDS).select { |n| text.match?(/\b#{Regexp.escape(n.tr('_', ' '))}\b/) }
    found.uniq.map { |n| { name: titleize(n), description: names.dig(n, 'description').to_s } }
         .concat(afflictions(spell)).concat(terms(text)).concat(properties(spell))
         .reject { |c| c[:description].empty? }
  rescue StandardError
    []
  end

  # The Affliction it or its attacks inflict (abilities_design.md → Affliction Spells, Strike Block), read from its rule.
  def afflictions(spell)
    name = spell['affliction'] || spell.dig('strike', 'affliction') or return []
    rule = Conditions::Catalog.shared.affliction(name) or return []
    fx = rule['effect'] || {}
    harm = case fx['kind']
           when 'ability_damage'   then "#{fx['severity']} #{ATTRIBUTE_NAMES[fx['attribute'].to_s]} damage"
           when 'hit_point_damage' then "#{fx['severity']} damage"
           else fx['name'].to_s.tr('_', ' ')
           end
    save = ATTRIBUTE_NAMES[(rule['save'] || 'con').to_s]
    [{ name: titleize(name), description: "#{titleize(rule['category'] || 'other')}. #{save} save every #{rule['save_frequency'] || 'round'}. #{harm.sub(/\A./, &:upcase)}." }]
  end

  ATTRIBUTE_NAMES = { 'str' => 'Strength', 'dex' => 'Dexterity', 'con' => 'Constitution',
                      'int' => 'Intelligence', 'wis' => 'Wisdom', 'cha' => 'Charisma' }.freeze

  # The glossary terms its description uses (abilities_config.yaml → Spell Screen Terms): Light Level.
  def terms(text)
    Abilities.catalog.config.spell_screen_terms.filter_map do |term, words|
      next unless Array(words).any? { |w| text.match?(/\b#{Regexp.escape(w.to_s.downcase)}\b/) }

      { name: term, description: SheetCards.glossary_entry('abilities', term).to_s }
    end
  end

  # What each of its properties means (abilities_glossary.md → Language-Dependent).
  def properties(spell)
    Array(spell['properties']).map do |p|
      term = p.split('_').map(&:capitalize).join('-')
      { name: term, description: SheetCards.glossary_entry('abilities', term).to_s }
    end
  end

  def titleize(key) = key.to_s.tr('_', ' ').split.map(&:capitalize).join(' ')
end
