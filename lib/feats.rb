require 'yaml'
require_relative 'abilities'
require_relative 'proficiencies'

# Feats (docs/common/feats/feats_design.md): the Slots a Creature has earned,
# the Feats each Slot may choose from, and whether a Feat may be taken. The
# Feats a Creature holds are its Record's `feats` list:
# [{ name:, grant:, choice: }].
module Feats
  DIR = File.expand_path('../docs/common/feats', __dir__)
  ATTRIBUTE_NAMES = { 'str' => 'Strength', 'dex' => 'Dexterity', 'con' => 'Constitution',
                      'int' => 'Intelligence', 'wis' => 'Wisdom', 'cha' => 'Charisma' }.freeze

  module_function

  def config  = (@config  ||= YAML.safe_load_file(File.join(DIR, 'feats_config.yaml')) || {})
  def catalog = (@catalog ||= YAML.safe_load_file(File.join(DIR, 'feats.yaml')) || {})
  def lists   = (lists_file['Feat Lists'] || {})
  def grants  = (lists_file['Feat Grants'] || {})

  def lists_file
    @lists_file ||= YAML.safe_load_file(File.join(DIR, 'feat_lists.yaml')) || {}
  end

  def reset!
    @config = @catalog = @lists_file = nil
  end

  def feat(name)  = catalog[name.to_s]
  def grant(key)  = grants[key.to_s]
  def grant?(key) = grants.key?(key.to_s)

  # ---- Feat Lists -----------------------------------------------------------

  # The Feats a Feat List offers: [{ name:, choice: }], `choice` set where the
  # list fixes it (Spell Focus: enchantment).
  def offered(list_name)
    list = lists[list_name.to_s] || {}
    out = Array(list['feats']).map do |f|
      f.is_a?(Hash) ? { name: f['feat'].to_s, choice: f['choice']&.to_s } : { name: f.to_s, choice: nil }
    end
    if list['skill']
      cats = Array(list['categories']).map(&:to_s)
      catalog.each do |name, e|
        next unless e['skill'].to_s == list['skill'].to_s
        next unless cats.empty? || cats.include?(e['category'].to_s)
        out << { name: name, choice: nil }
      end
    end
    catalog.each { |name, e| out << { name: name, choice: nil } unless e['skill'] } if list['any_generic']
    out.uniq
  end

  # ---- Slots ----------------------------------------------------------------

  # The Feat Slots the Creature has earned, a row for each Feat Grant it has:
  # [{ grant:, source: 'race' | 'class' | 'skill', from:, list:, count: }].
  def slots(accessor)
    race_slots(accessor) + class_slots(accessor) + skill_slots(accessor)
  end

  # The same rows with `open`: the Slots not spent yet.
  def open_slots(accessor)
    held = held(accessor)
    slots(accessor).filter_map do |s|
      open = s[:count] - held.count { |f| f[:grant] == s[:grant] }
      s.merge(open: open) if open.positive?
    end
  end

  def held(accessor) = Array(accessor.record[:feats])

  def grant_count(entry) = Integer(entry['count'] || config.fetch('Default Feat Grant Count', 1))

  def race_slots(accessor)
    race = Creatures::Races.look_up(accessor.race) || {}
    Array(race[:abilities]).filter_map do |ab|
      g = grant(ab[:name])
      next unless g && g['source'].to_s == 'race' && ab[:min_level].to_i <= accessor.tier
      { grant: ab[:name].to_s, source: 'race', from: label(accessor.race), list: g['list'].to_s, count: grant_count(g) }
    end
  end

  def class_slots(accessor)
    counts = Hash.new(0)
    from   = {}
    accessor.record[:classes].each do |key, entry|
      progression = (Creatures::Advancement.look_up_class(key) || {})['ability_progression'] || {}
      progression.each do |level, names|
        next if Integer(level) > entry[:level]
        Array(names).each do |name|
          g = grant(name)
          next unless g && g['source'].to_s == 'class'
          counts[name.to_s] += grant_count(g)
          from[name.to_s] ||= label(key)
        end
      end
    end
    counts.map { |name, n| { grant: name, source: 'class', from: from[name], list: grant(name)['list'].to_s, count: n } }
  end

  def skill_slots(accessor)
    per = Integer(config.fetch('Skill Ranks Per Feat', 5))
    grants.filter_map do |key, g|
      next unless g['source'].to_s == 'skill'
      n = skill_ranks(accessor, g['skill']) / per
      { grant: key, source: 'skill', from: label(g['skill']), list: g['list'].to_s, count: n * grant_count(g) } if n.positive?
    end
  end

  def skill_ranks(accessor, key) = accessor.ranks_for(key.to_s).to_i

  def skill_competency(accessor, name)
    mod = Proficiencies::Compute.roll_inputs(key: name.to_s, creature: accessor)[:competency_modifier]
    mod ? mod[1].to_i : 0
  rescue StandardError
    0
  end

  # ---- Prerequisites --------------------------------------------------------

  # The first Prerequisite of the Feat the Creature does not meet, in words,
  # or nil. `choice` is the Choice the Feat is (or would be) held with.
  def unmet(accessor, name, choice = nil, seen = [])
    entry = feat(name) or return "#{name} is not a Feat."
    Array(entry['prerequisites']).each do |p|
      if p['attribute']
        min = Integer(p['minimum'] || config.fetch('Default Attribute Prerequisite', 14))
        attr = p['attribute'].to_s
        return "#{min}+ #{ATTRIBUTE_NAMES[attr] || attr}" if accessor.unmodified_attribute_value(attr.to_sym).to_i < min
      elsif p['race']
        unless Creatures::Races.walk_chain_keys(accessor.race).include?(p['race'].to_s)
          return "the #{label(p['race'])} race"
        end
      elsif p['feat']
        need = p['feat'].to_s
        have = held(accessor).select { |f| f[:name] == need }
        tied = p['same_choice'] && !choice.nil?
        have = have.select { |f| same_choice?(f[:choice], choice) } if tied
        wanted = tied ? "#{need} (#{choice_label(choice)})" : need
        return wanted if have.empty? || seen.include?(need)
        return wanted if have.all? { |f| unmet(accessor, need, f[:choice], seen + [name.to_s]) }
      end
    end
    nil
  end

  # A held Feat whose Prerequisites are no longer met grants nothing.
  def active?(accessor, held_feat)
    unmet(accessor, held_feat[:name], held_feat[:choice]).nil?
  end

  # ---- Choices --------------------------------------------------------------

  # What taking the Feat asks its player to choose: nil, or
  # { kind: 'one' | 'many' | 'text', count:, title:, options: [{ value:, label:, group: }] }.
  def choice_question(accessor, name, grant_key = nil)
    entry = feat(name) or return nil
    kind  = entry['choice'].to_s
    return nil if kind.empty?
    taken = held(accessor).select { |f| f[:name] == name.to_s }.map { |f| f[:choice] }
    case kind
    when 'spell'
      one(name, 'Spell', spell_options(entry, accessor, grant_key).reject { |o| taken.include?(o[:value]) })
    when 'school'
      schools = Abilities.list(type: 'spell').map { |sp| sp['school'].to_s }.reject(&:empty?).uniq.sort
      one(name, 'School', schools.map { |s| { value: s, label: label(s) } }.reject { |o| taken.include?(o[:value]) })
    when 'attributes'
      n = Integer(entry['choice_count'] || 1)
      { kind: n > 1 ? 'many' : 'one', count: n, title: "#{name}: #{n} attribute#{'s' unless n == 1}",
        options: ATTRIBUTE_NAMES.map { |k, v| { value: k, label: v } } }
    when 'skill'
      trained = accessor.trained_skills
      skills = Proficiencies.skills.keys.reject { |k| k.end_with?('_') || trained.include?(k) || taken.include?(k) }
      one(name, 'Skill', skills.map { |k| { value: k, label: label(k) } })
    when 'racial_trait'
      one(name, 'Racial trait', racial_trait_options(accessor).reject { |o| taken.include?(o[:value]) })
    else
      { kind: 'text', count: 1, title: "#{name}: #{label(kind).downcase}", options: [] }
    end
  end

  def one(name, what, options) = { kind: 'one', count: 1, title: "#{name}: #{what}", options: options }

  # Spell versions a `choice: spell` Feat picks from, narrowed by its
  # `choice_filter`: { tier:, skill:, names:, max_tier:, school: }.
  # `skill: grant` is the Skill whose Slot the Feat is taken from,
  # `max_tier: half_competency` half the Competency bonus of that Skill, and
  # `school: spell_focus` the schools the Creature holds Spell Focus for.
  def spell_options(entry, accessor = nil, grant_key = nil)
    filter = entry['choice_filter'] || {}
    names  = Array(filter['names']).map(&:to_s)
    skill  = filter['skill'].to_s == 'grant' ? slot_skill(grant_key) : filter['skill']
    max    = filter['max_tier'].to_s == 'half_competency' ? casting_competency(accessor, slot_skill(grant_key)) / 2 : filter['max_tier']
    focus  = filter['school'].to_s == 'spell_focus' ? focus_schools(accessor) : nil
    Abilities.list(type: 'spell').flat_map do |sp|
      next [] if sp['status'].to_s == 'draft'
      skills = Array(sp['skills']).map(&:to_s)
      skills = ['arcana'] if skills.empty?
      next [] if skill && skills.none? { |s| s.start_with?(skill.to_s) }
      next [] if focus && ([sp['school'], sp['subschool']].map { |x| normal(x) } & focus).empty?
      Creatures::SpellPoints.versions(sp['name']).filter_map do |v|
        next if filter.key?('tier') && v[:tier] != filter['tier'].to_i
        next if max && v[:tier] > max.to_i
        next unless names.empty? || names.include?(v[:name])
        { value: v[:name], label: v[:name], group: "Tier #{v[:tier]}", tier: v[:tier] }
      end
    end.uniq { |o| o[:value] }.sort_by { |o| [o[:tier], o[:label]] }.map { |o| o.except(:tier) }
  end

  # The Skill of a Skill Grant, nil for any other Grant.
  def slot_skill(grant_key)
    g = grant(grant_key)
    g && g['source'].to_s == 'skill' ? g['skill'].to_s : nil
  end

  # The Competency bonus a Spell choice is measured against: the Slot's Skill,
  # or the best of the Creature's Magical Skills when the Slot has none.
  def casting_competency(accessor, skill)
    return 0 unless accessor
    skills = skill ? [skill] : grants.values.select { |g| g['source'].to_s == 'skill' && g['list'].to_s == 'Magical Skill Feats' }.map { |g| g['skill'] }
    skills.map { |s| skill_competency(accessor, s) }.max.to_i
  end

  def focus_schools(accessor)
    return [] unless accessor
    held(accessor).select { |f| f[:name] == 'Spell Focus' }.flat_map { |f| Array(f[:choice]).map { |c| normal(c) } }
  end

  # The abilities of the other playable Races, for Quarter Blood.
  def racial_trait_options(accessor)
    own   = Creatures::Races.walk_chain_keys(accessor.race)
    have  = accessor.granted_abilities.map { |g| g[:name].to_s }
    races = defined?(CharacterCreation) ? CharacterCreation.playable_race_keys : []
    races.reject { |r| own.include?(r) }.flat_map do |r|
      Array((Creatures::Races.look_up(r) || {})[:abilities]).filter_map do |ab|
        n = ab[:name].to_s
        { value: n, label: label(n), group: label(r) } unless grant?(n) || have.include?(n)
      end
    end.uniq { |o| o[:value] }
  end

  # Why the Choice does not stand for the Feat, or nil.
  def choice_refused(accessor, name, choice, grant_key = nil)
    q = choice_question(accessor, name, grant_key)
    values = Array(choice).map { |c| c.to_s.strip }.reject(&:empty?)
    return (values.empty? ? nil : "#{name} asks for no choice.") unless q
    return "#{q[:title]}: choose #{q[:count]}." unless values.length == q[:count] && values.uniq.length == q[:count]
    return nil if q[:kind] == 'text'
    bad = values.find { |v| q[:options].none? { |o| o[:value] == v } }
    bad ? "#{name} cannot take #{bad}." : nil
  end

  def same_choice?(a, b)
    Array(a).map { |c| c.to_s.downcase }.sort == Array(b).map { |c| c.to_s.downcase }.sort
  end

  # ---- Taking a Feat --------------------------------------------------------

  # The Feats a Slot of the Grant may take now: on its list, their
  # Prerequisites met, not held already unless Repeatable.
  def selectable(accessor, grant_key)
    g = grant(grant_key) or return []
    offered(g['list']).select { |o| refused(accessor, grant_key, o[:name], o[:choice], check_choice: !o[:choice].nil?).nil? }
  end

  # The open Slots that have a Feat the Creature could take now, each with
  # those Feats: open_slots rows plus `feats: [{ name:, choice: }]`.
  def pickable_slots(accessor)
    open_slots(accessor).filter_map do |s|
      feats = selectable(accessor, s[:grant])
      s.merge(feats: feats) unless feats.empty?
    end
  end

  # Why the Creature cannot take the Feat from a Slot of the Grant, or nil.
  def refused(accessor, grant_key, name, choice = nil, check_choice: true)
    g = grant(grant_key) or return "#{grant_key} is not a Feat Grant."
    entry = feat(name) or return "#{name} is not a Feat."
    slot = open_slots(accessor).find { |s| s[:grant] == grant_key.to_s }
    return "#{accessor.name} has no open Feat Slot from #{label(grant_key)}." unless slot

    on_list = offered(g['list']).select { |o| o[:name] == name.to_s }
    return "#{name} is not on the #{g['list']} list." if on_list.empty?
    fixed = on_list.map { |o| o[:choice] }
    if check_choice && !fixed.include?(nil) && fixed.none? { |c| same_choice?(c, choice) }
      return "#{g['list']} offers #{name} only for #{fixed.join(' or ')}."
    end

    have = held(accessor).select { |f| f[:name] == name.to_s }
    return "#{accessor.name} has #{name} already." if have.any? && !entry['repeatable']
    if check_choice
      return "#{accessor.name} has #{name} (#{choice_label(choice)}) already." if entry['choice'] && have.any? { |f| same_choice?(f[:choice], choice) }
      reason = choice_refused(accessor, name, choice, grant_key) and return reason
    end

    min = entry['minimum_skill_bonus']
    if min && g['source'].to_s == 'skill' && skill_competency(accessor, g['skill']) < min.to_i
      return "#{name} requires a +#{min} Competency bonus in #{label(g['skill'])}."
    end
    need = unmet(accessor, name, check_choice ? choice : nil)
    need ? "#{name} requires #{need}." : nil
  end

  # ---- What a held Feat gives -----------------------------------------------

  # Abilities the Creature's active Feats grant (`grants`, and the Choice
  # itself with `grants_choice`): [{ name:, source: "feat:<Feat>" }].
  def granted_abilities(accessor)
    held(accessor).flat_map do |f|
      entry = feat(f[:name])
      next [] unless entry && active?(accessor, f)
      names = Array(entry['grants']).map(&:to_s)
      names += Array(f[:choice]).map(&:to_s) if entry['grants_choice']
      names.reject(&:empty?).map { |n| { name: n, source: "feat:#{f[:name]}" } }
    end
  end

  # The Skill a held Feat works with, or nil when it is not bound to one: a
  # Feat taken from a Skill's Slot is used only with that Skill.
  def bound_skill(held_feat) = slot_skill(held_feat[:grant])

  # The Magical Skill whose Spells alone a held Feat changes, or nil.
  def spell_skill(held_feat)
    (feat(held_feat[:name]) || {})['skill'].to_s == 'magical' ? bound_skill(held_feat) : nil
  end

  # Whether the held Feat applies to a roll or Spell made with the Skill.
  def applies_with?(held_feat, skill)
    bound = bound_skill(held_feat)
    bound.nil? || skill.nil? || bound == skill.to_s
  end

  # ---- Words ----------------------------------------------------------------

  def label(key) = key.to_s.split(/[_\s]+/).reject(&:empty?).map(&:capitalize).join(' ')

  def choice_label(choice)
    Array(choice).map { |c| ATTRIBUTE_NAMES[c.to_s] || (c.to_s.match?(/\A[a-z0-9_]+\z/) ? label(c) : c.to_s) }.join(', ')
  end

  # "Weapon Focus (Sword)".
  def held_label(f)
    f[:choice].nil? || Array(f[:choice]).empty? ? f[:name].to_s : "#{f[:name]} (#{choice_label(f[:choice])})"
  end
end
require_relative 'feats_effects'
