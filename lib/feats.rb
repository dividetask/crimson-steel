require 'yaml'
require_relative 'abilities'
require_relative 'proficiencies'
require_relative 'proficiencies/skill_uses'

# Feats (docs/common/feats/feats_design.md): the Slots a Creature has earned,
# the Feats each Slot may choose from, and whether a Feat may be taken. The
# Feats a Creature holds are its Record's `feats` list:
# [{ name:, grant:, choice:, skill: }] (`skill` only where the Slot does not
# settle it: a Class Slot's).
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
    @lists_file ||= (YAML.safe_load_file(File.join(DIR, 'feat_lists.yaml')) || {}).tap do |file|
      all = file['Feat Grants'] || {}
      all.each { |key, g| all[key] = all.fetch(g['like']).slice('skill', 'list', 'except').merge(g) if g['like'] }
    end
  end

  def reset!
    @config = @catalog = @lists_file = @kept_lists = nil
  end

  def feat(name)  = catalog[name.to_s]

  # A Feat that is written but not yet in play: no Slot offers it, and one
  # held does nothing.
  def pending?(name) = (feat(name) || {})['status'].to_s == 'pending'
  def grant(key)  = grants[key.to_s]
  def grant?(key) = grants.key?(key.to_s)

  # ---- Feat Lists -----------------------------------------------------------

  # The Feats a Feat List offers: [{ name:, choice: }], `choice` set where the
  # list fixes it (School Specialization: enchantment).
  def offered(list_name) = live(kept_offered(list_name)).map(&:dup)

  # A list as the Feat files give it, before its pending Feats are left out
  # (`live`): worked out once and kept until the files are loaded again
  # (docs/project/server_performance.md → Rules files). The kept lists are
  # frozen: what leaves this module is a copy.
  def kept_offered(list_name)
    key = list_name.to_s
    return read_offered(key) unless lists.key?(key)
    kept_lists[[:list, key]] ||= read_offered(key)
  end

  def kept_lists
    kept = @kept_lists
    return kept[:lists] if kept && kept[:file].equal?(lists_file) && kept[:catalog].equal?(catalog)
    (@kept_lists = { file: lists_file, catalog: catalog, lists: {} })[:lists]
  end

  def read_offered(list_name)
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
    out.uniq.each(&:freeze).freeze
  end

  def live(list) = list.reject { |o| pending?(o[:name]) }

  # A Grant may name several lists (a Magical Skill: Magical Feats and Ritual
  # Magic Feats); its Slots choose from all of them.
  def grant_lists(grant_entry) = Array(grant_entry['list']).map(&:to_s)
  def grant_offered(grant_entry) = live(kept_grant_offered(grant_entry)).map(&:dup)

  # `except`: Feats of its lists the Grant leaves out (Skill Specialization on the martial skill).
  def kept_grant_offered(grant_entry)
    names = grant_lists(grant_entry)
    except = Array(grant_entry['except']).map(&:to_s)
    kept_lists[[:grant, names, except]] ||= names.flat_map { |l| kept_offered(l) }.uniq
                                                 .reject { |o| except.include?(o[:name]) }.freeze
  end

  # The Grant's lists in words, leaving out one that has no Feat yet.
  def list_label(grant_entry)
    names = grant_lists(grant_entry)
    live  = names.select { |l| kept_offered(l).any? { |o| !pending?(o[:name]) } }
    (live.empty? ? names : live).join(' and ')
  end

  # ---- Slots ----------------------------------------------------------------

  # The Feat Slots the Creature has earned, a row for each Feat Grant it has
  # (a Class Grant: for each Skill its Classes bind it to):
  # [{ key:, grant:, source: 'race' | 'class' | 'skill', from:, skill:, list:, count: }].
  # `skill` is the Skill a Feat taken from the Slot is bound to; `key` names
  # the row, the Grant alone unless two rows share it.
  def slots(accessor)
    rows = race_slots(accessor) + class_slots(accessor) + skill_slots(accessor)
    shared = rows.group_by { |r| r[:grant] }.select { |_, list| list.length > 1 }.keys
    rows.map { |r| r.merge(key: shared.include?(r[:grant]) ? "#{r[:grant]}@#{r[:skill]}" : r[:grant]) }
  end

  # The same rows with `open`: the Slots not spent yet.
  def open_slots(accessor)
    held = held(accessor)
    slots(accessor).filter_map do |s|
      open = s[:count] - held.count { |f| f[:grant] == s[:grant] && skill_match?(s[:skill], f[:skill]) }
      s.merge(open: open) if open.positive?
    end
  end

  # The open Slot a Feat would be taken from: by row key, or by Grant and the
  # Skill it binds to (the first open row of the Grant when no Skill is given).
  # A Slot of a Set Skill comes back bound to the instance named, or to the
  # only one there is; otherwise its `skill` stays the Set Skill.
  def open_slot(accessor, grant_key, skill = nil)
    grant, named = grant_key.to_s.split('@', 2)
    skill ||= named
    rows = open_slots(accessor)
    row = rows.find { |s| s[:key] == grant_key.to_s } ||
          rows.find { |s| s[:grant] == grant && (skill.nil? || skill_match?(s[:skill], skill)) }
    row && set_skill?(row[:skill]) ? bind_slot(accessor, row, skill) : row
  end

  def bind_slot(accessor, row, skill)
    trained = skill_instances(accessor, row[:skill])
    skill = trained.first if trained.one? && (skill.nil? || skill.to_s == row[:skill])
    trained.include?(skill.to_s) ? row.merge(skill: skill.to_s, key: "#{row[:grant]}@#{skill}") : row
  end

  def set_skill?(skill) = skill.to_s.end_with?('_')

  # The Feats the Creature holds, each with the Skill it is bound to (`skill`).
  def held(accessor)
    Array(accessor.record[:feats]).map { |f| f.merge(skill: bound_skill(f, accessor)) }
  end

  def grant_count(entry) = Integer(entry['count'] || config.fetch('Default Feat Grant Count', 1))

  def race_slots(accessor)
    race = Creatures::Races.look_up(accessor.race) || {}
    Array(race[:abilities]).filter_map do |ab|
      g = grant(ab[:name])
      next unless g && g['source'].to_s == 'race' && ab[:min_level].to_i <= accessor.tier
      { grant: ab[:name].to_s, source: 'race', from: label(accessor.race), skill: nil, list: list_label(g), count: grant_count(g) }
    end
  end

  # A Class Grant's Slot is one of the Skill the Grant names. Of a Set Skill
  # (a Bard's `perform_`) it is one row until its player picks the instance.
  def class_slots(accessor)
    rows = {}
    accessor.record[:classes].each do |key, entry|
      cls = Creatures::Advancement.look_up_class(key) || {}
      (cls['ability_progression'] || {}).each do |level, names|
        next if Integer(level) > entry[:level]
        Array(names).each do |name|
          g = grant(name)
          next unless g && g['source'].to_s == 'class'
          row = (rows[name.to_s] ||= { grant: name.to_s, source: 'class', from: label(key), skill: g['skill']&.to_s,
                                       list: list_label(g), count: 0 })
          row[:count] += grant_count(g)
        end
      end
    end
    rows.values
  end

  def skill_slots(accessor)
    per = Integer(config.fetch('Skill Ranks Per Feat', 5))
    grants.flat_map do |key, g|
      next [] unless g['source'].to_s == 'skill'
      skill_instances(accessor, g['skill']).filter_map do |skill|
        n = accessor.ranks_for(skill).to_i / per
        next unless n.positive?
        { grant: key, source: 'skill', from: skill_label(skill), skill: skill, list: list_label(g), count: n * grant_count(g) }
      end
    end
  end

  # The Creature's Skills a Skill Grant counts ranks in. A Set Skill
  # (`perform_`) is a category: each instance the Creature has trained is a
  # Skill of its own, earning its own Slots.
  # `any` is every trained Skill no other Skill Grant counts (the Skill Feats).
  def skill_instances(accessor, key)
    key = key.to_s
    return other_skills(accessor) if key == ANY_SKILL
    return [key] unless key.end_with?('_')
    accessor.trained_skills.select { |s| s.start_with?(key) }.sort
  end

  ANY_SKILL = 'any'

  def other_skills(accessor)
    own = grants.values.select { |g| g['source'].to_s == 'skill' && g['skill'].to_s != ANY_SKILL }.map { |g| g['skill'].to_s }
    accessor.trained_skills.reject { |s| own.any? { |o| s == o || (o.end_with?('_') && s.start_with?(o)) } }.sort
  end

  # The Skill a Slot's Feat is saved with: nil when the Grant alone says it.
  def recorded_skill(slot)
    slot[:skill] unless slot[:skill].nil? || slot[:skill] == (grant(slot[:grant]) || {})['skill'].to_s
  end

  # The instance of a Set Skill the Creature has the most ranks in.
  def trained_skill(accessor, key)
    key = key.to_s
    return key unless key.end_with?('_')
    accessor.trained_skills.select { |s| s.start_with?(key) }.max_by { |s| [accessor.ranks_for(s), s] }
  end

  # Total Competency in a Skill: Prowess + Training + Focus bonuses, no
  # penalties (feats_design.md → Prerequisites, Skill bonus).
  def skill_competency(accessor, name)
    skill = trained_skill(accessor, name) or return 0
    Proficiencies::Compute.breakdown(key: skill, creature: accessor)[:bonus].to_i + training_bonus(accessor, skill)
  rescue StandardError
    0
  end

  # The highest Training bonus the Creature's Abilities give to checks with the Skill.
  def training_bonus(accessor, skill)
    accessor.aggregated_modifiers(target: 'skill').filter_map do |m|
      next unless m[:type] == 'Training' && m[:amount].positive?
      m[:amount] if m[:descriptors].empty? || m[:descriptors].include?(skill.to_s)
    end.max.to_i
  rescue StandardError
    0
  end

  # Whether a roll made with `skill` is one made with the Skill `bound` names
  # (a Set Skill names every instance of it).
  def skill_match?(bound, skill)
    bound.to_s.end_with?('_') ? skill.to_s.start_with?(bound.to_s) : bound.to_s == skill.to_s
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
      elsif p['ability']
        return label(p['ability']) unless has_ability?(accessor, p['ability'], name)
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

  # An `ability` Prerequisite: from the Race, or from another held Feat's
  # `grants` (Drow Heritage's low light vision). Not via granted_abilities,
  # which asks every held Feat's Prerequisites in turn.
  def has_ability?(accessor, ability, asking)
    race = Creatures::Races.look_up(accessor.race)
    return true if Array(race && race[:abilities]).any? { |a| a[:name].to_s == ability.to_s }
    held(accessor).any? do |f|
      f[:name] != asking.to_s && Array((feat(f[:name]) || {})['grants']).map(&:to_s).include?(ability.to_s)
    end
  end

  # A held Feat whose Prerequisites are no longer met grants nothing.
  def active?(accessor, held_feat)
    !pending?(held_feat[:name]) && unmet(accessor, held_feat[:name], held_feat[:choice]).nil?
  end

  # ---- Choices --------------------------------------------------------------

  # What taking the Feat asks its player to choose: nil, or
  # { kind: 'one' | 'many' | 'text', count:, title:, options: [{ value:, label:, group: }] }.
  def choice_question(accessor, name, grant_key = nil)
    entry = feat(name) or return nil
    kind  = entry['choice'].to_s
    return nil if kind.empty?
    bound = slot_skill(grant_key, accessor)
    taken = held(accessor).select { |f| f[:name] == name.to_s && f[:skill] == bound }.map { |f| f[:choice] }
    taken = taken.tally.select { |_, n| n >= stack_max(accessor, entry) }.keys if entry['stacks']
    case kind
    when 'spell'
      one(name, 'Spell', spell_options(entry, accessor, grant_key).reject { |o| taken.include?(o[:value]) }).merge(spells: true)
    when 'school'
      # A Subschool is a choice too (feats_design.md → Feat Effects → `spell_check`).
      schools = Abilities.list(type: 'spell').flat_map { |sp| [sp['school'].to_s, sp['subschool'].to_s] }.reject(&:empty?).uniq.sort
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
    when 'weapon_group'
      one(name, 'Weapon group', weapon_group_options.reject { |o| taken.include?(o[:value]) })
    when 'weapon_group_or_weapon'
      one(name, 'Weapon group or weapon', (weapon_group_options + weapon_options).reject { |o| taken.include?(o[:value]) })
    when 'part'
      # One Use of the Slot's Skill (skill_uses.yaml); named by the player where
      # the Skill's Uses are open (one item, game, subject or act).
      uses = Proficiencies::SkillUses.options(bound).reject { |o| taken.include?(o[:value]) }
      if bound.nil? || Proficiencies::SkillUses.open?(bound)
        { kind: 'text', count: 1, title: "#{name}: Use", options: uses }
      else
        one(name, 'Use', uses)
      end
    else
      { kind: 'text', count: 1, title: "#{name}: #{label(kind).downcase}", options: [] }
    end
  end

  def one(name, what, options) = { kind: 'one', count: 1, title: "#{name}: #{what}", options: options }

  # Spell versions a `choice: spell` Feat picks from, narrowed by its
  # `choice_filter`: { tier:, skill:, names:, max_tier:, school: }.
  # `skill: grant` is the Skill whose Slot the Feat is taken from,
  # `max_tier: half_competency` half the Competency bonus of that Skill, and
  # `school: school_specialization` the Spells of a school the Creature holds
  # School Specialization for once per Tier of the Spell (at least once).
  def spell_options(entry, accessor = nil, grant_key = nil)
    filter = entry['choice_filter'] || {}
    names  = Array(filter['names']).map(&:to_s)
    bound  = slot_skill(grant_key, accessor)
    skill  = filter['skill'].to_s == 'grant' ? bound : filter['skill']
    max    = filter['max_tier'].to_s == 'half_competency' ? casting_competency(accessor, bound) / 2 : filter['max_tier']
    focus  = filter['school'].to_s == 'school_specialization' ? school_specializations(accessor) : nil
    Abilities.list(type: 'spell').flat_map do |sp|
      next [] if sp['status'].to_s == 'draft'
      skills = Array(sp['skills']).map(&:to_s)
      skills = ['arcana'] if skills.empty?
      next [] if skill && skills.none? { |s| skill_match?(s, skill) || skill_match?(skill, s) }
      held_for = focus && [sp['school'], sp['subschool']].map { |x| focus[normal(x)].to_i }.max
      next [] if held_for&.zero?
      Creatures::SpellPoints.versions(sp['name']).filter_map do |v|
        next if v[:advanced] # never from a feat (abilities_design.md)
        next if held_for && held_for < [v[:tier].to_i, 1].max
        next if filter.key?('tier') && v[:tier] != filter['tier'].to_i
        next if max && v[:tier] > max.to_i
        next unless names.empty? || names.include?(v[:name])
        { value: v[:name], label: v[:name], group: "Tier #{v[:tier]}", tier: v[:tier] }
      end
    end.uniq { |o| o[:value] }.sort_by { |o| [o[:tier], o[:label]] }
  end

  # The Skill a Slot binds its Feats to: `grant_key` is a Slot row's key or a
  # Grant. Nil for a Race Grant.
  def slot_skill(grant_key, accessor = nil)
    key, skill = grant_key.to_s.split('@', 2)
    skill || bound_skill({ grant: key }, accessor)
  end

  # The Skills that earn Magical Feats.
  def magical_skills
    grants.values.select { |g| g['source'].to_s == 'skill' && grant_lists(g).include?('Magical Feats') }.map { |g| g['skill'].to_s }
  end

  # The Competency bonus a Spell choice is measured against: the Slot's Skill,
  # or the best of the Creature's Magical Skills when the Slot has none.
  def casting_competency(accessor, skill)
    return 0 unless accessor
    (skill ? [skill] : magical_skills).map { |s| skill_competency(accessor, s) }.max.to_i
  end

  # { school => times School Specialization is held for it }, the most for
  # any one Bound Skill, as its bonus counts for that Skill's casting only.
  def school_specializations(accessor)
    return {} unless accessor
    held(accessor).select { |f| f[:name] == 'School Specialization' }
                  .flat_map { |f| Array(f[:choice]).map { |c| [normal(c), f[:skill]] } }
                  .tally.each_with_object(Hash.new(0)) { |((school, _), n), out| out[school] = [out[school], n].max }
  end

  def weapon_group_options
    EquipmentTraining.group_names.map { |g| { value: g, label: g, group: 'Weapon groups' } }
  end

  def weapon_options
    Equipment.catalog.weapons.reject { |_, e| e['natural'] }.keys.sort.map { |w| { value: w, label: w, group: 'Single weapons' } }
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

  # A Choice typed by hand is kept as typed, so it is held to plain text.
  TEXT_CHOICE = /\A[\p{L}\p{M}\p{N} .,'’()-]{1,60}\z/

  # Why the Choice does not stand for the Feat, or nil.
  def choice_refused(accessor, name, choice, grant_key = nil)
    q = choice_question(accessor, name, grant_key)
    values = Array(choice).map { |c| c.to_s.strip }.reject(&:empty?)
    return (values.empty? ? nil : "#{name} asks for no choice.") unless q
    return "#{q[:title]}: choose #{q[:count]}." unless values.length == q[:count] && values.uniq.length == q[:count]
    if q[:kind] == 'text'
      return values.all? { |v| v.match?(TEXT_CHOICE) } ? nil : "#{q[:title]}: at most 60 letters, numbers and plain punctuation."
    end
    bad = values.find { |v| q[:options].none? { |o| o[:value] == v } }
    bad ? "#{name} cannot take #{bad}." : nil
  end

  # How many times a `stacks: tier` Feat may be held for one Choice: the
  # Creature's Tier, at least once.
  def stack_max(accessor, entry)
    entry['stacks'].to_s == 'tier' ? [accessor.tier.to_i, 1].max : Float::INFINITY
  end

  def same_choice?(a, b)
    Array(a).map { |c| c.to_s.downcase }.sort == Array(b).map { |c| c.to_s.downcase }.sort
  end

  # ---- Taking a Feat --------------------------------------------------------

  # The Feats a Slot of the Grant may take now: on its list, their
  # Prerequisites met, not held already for its Skill unless Repeatable.
  def selectable(accessor, grant_key, skill = nil)
    g = grant(grant_key.to_s.split('@').first) or return []
    slot = nil # boxed, and looked up once: every Feat on the list is taken from the same Slot
    grant_offered(g).select do |o|
      slot ||= [open_slot(accessor, grant_key, skill)] if feat(o[:name])
      refused(accessor, grant_key, o[:name], o[:choice], skill: skill, check_choice: !o[:choice].nil?, slot: slot).nil?
    end
  end

  # The open Slots that have a Feat the Creature could take now, each with
  # those Feats: open_slots rows plus `feats: [{ name:, choice: }]`. A Slot of
  # a Set Skill has those of any instance.
  def pickable_slots(accessor)
    open_slots(accessor).filter_map do |s|
      feats = slot_skills(accessor, s).flat_map { |skill| selectable(accessor, s[:key], skill) }.uniq
      s.merge(feats: feats) unless feats.empty?
    end
  end

  # The Skills a Slot's Feat could be bound to: the trained instances of a Set
  # Skill, otherwise the Slot's own (nil for a Race's).
  def slot_skills(accessor, slot)
    set_skill?(slot[:skill]) ? skill_instances(accessor, slot[:skill]) : [slot[:skill]]
  end

  # Why the Creature cannot take the Feat from a Slot of the Grant, or nil.
  # `grant_key` is a Grant or a Slot row's key; `skill` is the Skill to bind
  # to, where the Grant leaves it open. `slot` is the open
  # Slot in a one-element Array, when the caller has looked it up already.
  def refused(accessor, grant_key, name, choice = nil, skill: nil, check_choice: true, slot: nil)
    g = grant(grant_key.to_s.split('@').first) or return "#{grant_key} is not a Feat Grant."
    entry = feat(name) or return "#{name} is not a Feat."
    slot = slot ? slot.first : open_slot(accessor, grant_key, skill)
    return "#{accessor.name} has no open Feat Slot from #{label(grant_key.to_s.split('@').first)}." unless slot
    return "Choose a trained #{label(slot[:skill])} skill." if set_skill?(slot[:skill])

    on_list = kept_grant_offered(g).select { |o| o[:name] == name.to_s && !pending?(o[:name]) }
    return "#{name} is not on the #{list_label(g)} list." if on_list.empty?
    fixed = on_list.map { |o| o[:choice] }
    if check_choice && !fixed.include?(nil) && fixed.none? { |c| same_choice?(c, choice) }
      return "#{list_label(g)} offers #{name} only for #{fixed.join(' or ')}."
    end

    # Held once for each Skill it can be bound to (feats_design.md → Repeatable
    # Feats and Choices).
    have = held(accessor).select { |f| f[:name] == name.to_s && f[:skill] == slot[:skill] }
    with = slot[:skill] && %w[magical ritual].include?(entry['skill'].to_s) ? " for #{skill_label(slot[:skill])}" : ''
    return "#{accessor.name} has #{name}#{with} already." if have.any? && !entry['repeatable']
    return "#{accessor.name} has #{name} already." if entry['once'] && held(accessor).any? { |f| f[:name] == name.to_s }
    if check_choice
      same = entry['choice'] ? have.count { |f| same_choice?(f[:choice], choice) } : 0
      if entry['stacks'] && same >= stack_max(accessor, entry)
        return "#{accessor.name} has #{name} (#{choice_label(choice)}) #{same} times already, the most at Tier #{accessor.tier}."
      end
      return "#{accessor.name} has #{name} (#{choice_label(choice)})#{with} already." if !entry['stacks'] && same.positive?
      reason = choice_refused(accessor, name, choice, slot[:key]) and return reason
    elsif (q = choice_question(accessor, name, slot[:key])) && q[:kind] != 'text' && q[:options].length < q[:count]
      # Asked before a Choice is made: a Feat with nothing to choose is not offered.
      return "#{name} has nothing to choose yet."
    end

    min = entry['minimum_skill_bonus']
    if min && slot[:skill] && skill_competency(accessor, slot[:skill]) < min.to_i
      return "#{name} requires a +#{min} total Competency bonus in #{skill_label(slot[:skill])}."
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

  # The Skill a held Feat works with, or nil when it is bound to none: the
  # Skill of the Slot it was taken from. The instance of a Set Skill is
  # recorded with the Feat; one saved without it works with every instance.
  def bound_skill(held_feat, accessor = nil)
    return held_feat[:skill] if held_feat[:skill]
    g = grant(held_feat[:grant]) or return nil
    g['skill']&.to_s
  end

  # The Skill whose Spells or Rituals alone a held Feat changes, or nil.
  def spell_skill(held_feat, accessor = nil)
    %w[magical ritual].include?((feat(held_feat[:name]) || {})['skill'].to_s) ? bound_skill(held_feat, accessor) : nil
  end

  # Whether the held Feat applies to a roll or Spell made with the Skill.
  def applies_with?(held_feat, skill, accessor = nil)
    bound = bound_skill(held_feat, accessor)
    bound.nil? || skill.nil? || skill_match?(bound, skill)
  end

  # ---- Words ----------------------------------------------------------------

  def label(key) = key.to_s.split(/[_\s]+/).reject(&:empty?).map(&:capitalize).join(' ')

  # "Perform (Sing)" for an instance of a Set Skill.
  def skill_label(key)
    family, rest = key.to_s.split('_', 2)
    Proficiencies.skills.key?("#{family}_") && !rest.to_s.empty? ? "#{label(family)} (#{label(rest)})" : label(key)
  end

  def choice_label(choice)
    Array(choice).map { |c| ATTRIBUTE_NAMES[c.to_s] || (c.to_s.match?(/\A[a-z0-9_]+\z/) ? label(c) : c.to_s) }.join(', ')
  end

  # "Weapon Focus (Sword)".
  def held_label(f)
    f[:choice].nil? || Array(f[:choice]).empty? ? f[:name].to_s : "#{f[:name]} (#{choice_label(f[:choice])})"
  end
end
require_relative 'feats_effects'
require_relative 'equipment_training'
