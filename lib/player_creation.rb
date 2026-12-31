require 'yaml'
require 'character_creation'
require 'class_list'
require 'creature_sheet'
require 'equipment'
require 'device_registry'
require 'feats'
require 'rebuilds'
require 'level_targets'
require 'level_up_series'
require 'spell_detail'
require 'creation_tutorial'

# The app's New Character flow (docs/project/player_creation.md): a device the
# DM marked "New character" builds a level-1, Tier 1 Player Character on the
# tablet. The app holds every choice; the server serves the catalogs, scores a
# draft (`preview`) and creates the Creature (`create!`).
module PlayerCreation
  RACE_TEXT_PATH = File.expand_path('../docs/common/creatures/race_descriptions.yaml', __dir__)
  DRAFT_ID = -1
  UNNAMED = 'Unnamed'
  NAME_MAX = 40
  NAME_OK = /\A[\p{L}\p{M}\p{N} .'’-]+\z/
  TEXT_MAX = 80
  LIST_MAX = 100
  # The sheet's top numbers, each the lowest a race or class not chosen yet can give.
  TOP_FIELDS = %i[hp mana toxicity damage_reduction damage_resilience combat_pool speed initiative_dice perception].freeze
  module_function

  def config = CharacterCreation.config

  def reset!
    @race_text = nil
  end

  def allocation
    a = config['Player Attribute Allocation'] || {}
    {
      starting: Integer(a['starting_value'] || 9),
      pool:     Integer(a['point_buy'] || 0),
      min:      Integer(a['minimum'] || 7),
      max:      Integer(a['maximum'] || 16),
      cost:     extend_costs((a['cost'] || {}).to_h { |k, v| [Integer(k), Integer(v)] })
    }
  end

  # A rebuilt character's attribute may lie outside the range (author,
  # 2026-12-15): it costs on at the table's last step past either end, so the
  # points remaining can go below zero.
  def extend_costs(cost)
    return cost if cost.size < 2
    lo, hi = cost.keys.minmax
    down = cost[lo + 1] - cost[lo]
    up = cost[hi] - cost[hi - 1]
    (1..30).each { |v| cost[v] ||= v < lo ? cost[lo] - (lo - v) * down : cost[hi] + (v - hi) * up }
    cost.sort.to_h
  end

  def inherent_bonus = CharacterCreation.inherent_bonus
  def tier = CharacterCreation.creation_tier

  # ---- Catalog ----------------------------------------------------------

  def catalog
    {
      ok: true,
      tier: tier,
      inherent_bonus: inherent_bonus,
      allocation: allocation.merge(cost: allocation[:cost].transform_keys(&:to_s)),
      attributes: CharacterCreation.attribute_keys.map { |k| { key: k, label: attribute_label(k) } },
      races: CharacterCreation.playable_race_keys.map { |k| race_view(k) },
      classes: CharacterCreation.classes.map { |c| class_view(c) },
      skills: skill_view,
      skill_category_text: config['Skill Category Descriptions'] || {},
      optional_skill: optional_skill,
      # The level each Tier opens at: a spell of a higher Tier says when it unlocks.
      tier_levels: Array(Creatures::Advancement.breakpoints['player_character']),
      prowess: prowess_text,
      spell_icons: spell_icons,
      spell_schools: spell_schools,
      spell_school_text: spell_school_text,
      # A spell cast with another Skill says which (docs/project/player_creation.md → Spells).
      spell_talents: spell_talents,
      casting_skills: Creatures::Advancement.classes.filter_map { |k, c| [k.to_s, SpellDetail.titleize(c['casting_skill'])] if c['casting_skill'] }.to_h,
      skill_advice: config['Skill Choice Advice'] || {},
      perform_details: perform_details,
      # The rules introduction between the steps (player_creation.md, The tutorial).
      tutorial: CreationTutorial.catalog
    }
  end

  # Each Class's talents that change a spell (`spells:` in talents.yaml), by
  # spell series: the spell screen shows them above that series' versions.
  def spell_talents
    Creatures::Advancement.classes.each_with_object({}) do |(key, cls), out|
      names = (cls['ability_progression'] || {}).values.flatten.map { |a| SpellDetail.titleize(a) }
      notes = names.filter_map { |n| (t = Abilities.lookup(n)) && t['spells'] && [n, t] }
      next if notes.empty?
      out[key.to_s] = notes.each_with_object(Hash.new { |h, k| h[k] = [] }) do |(n, t), by|
        Array(t['spells']).each { |sp| by[sp] << { name: n, description: t['description'].to_s } }
      end
    end
  rescue StandardError
    {}
  end

  # Each Perform type's own spells (general description only) and the Skills
  # it stands in for with Versatile Performance, for a Bard picking Skills.
  def perform_details
    spells = Abilities.list(type: 'spell')
    names = CharacterCreation.skill_catalog
    keys = (skill_view['perform_'] || {})[:subjects].to_a.map { |s| s[:key] }
    keys.to_h do |key|
      own = spells.select { |sp| Array(sp['skills']).map(&:to_s).include?(key) }
                  .map { |sp| { name: sp['name'].to_s, description: sp['description'].to_s } }
                  .sort_by { |sp| sp[:name] }
      versatile = Array(Proficiencies::Config.substitution_map[key]).map { |k| (names[k.to_s] || names[k.to_sym] || {})[:label] || k.to_s }.sort
      [key, { spells: own, versatile: versatile }]
    end
  end

  # Every spell's icon by any name it is listed under: the catalog Spell and each version.
  def spell_icons
    Abilities.list(type: 'spell').each_with_object({}) do |sp, out|
      name = sp['name'].to_s
      names = [name] + (Creatures::SpellPoints.versions(name).map { |v| v[:name].to_s } rescue [])
      names.each { |n| (path = SpellIcons.web_path_or_default(n, name)) && out[n] = path }
    end
  end

  # Each spell's School and Subschool, by its catalog name: the spell screen
  # boxes its tiles by them (tablet_design/new_character.md → Spells).
  def spell_schools
    Abilities.list(type: 'spell').each_with_object({}) do |sp, out|
      school = sp['school'].to_s
      next if school.empty?

      out[sp['name'].to_s] = { school: school.capitalize, subschool: sp['subschool'].to_s.capitalize.then { |x| x.empty? ? nil : x } }.compact
    end
  end

  # What each School and Subschool covers, by the name the spell screen boxes
  # it under ("Resonance", "Illusion").
  def spell_school_text
    cfg = Abilities::Config.load
    cfg.spell_schools.merge(cfg.spell_subschools.transform_values { |d| d['description'] })
       .to_h { |k, d| [k.to_s.capitalize, d.to_s] }
  end

  # How a Skill's Prowess is worked out, in words, read from the formulas:
  # each category's ranks per Class level, and the Attribute's part with
  # `{attribute}` for its name.
  def prowess_text
    rates = Creatures::Config.proficiency_advancement_rates.to_h { |cat, f| [cat.to_s.downcase, readable(f.to_s)] }
    cfg = Proficiencies::Config
    rates.merge('attribute' => "(({attribute} − #{cfg.attribute_baseline}) / #{cfg.attribute_contribution_divisor}, rounded down)")
  end

  # "floor(5 * level / 3)" → "(5 × level / 3, rounded down)".
  def readable(formula)
    out = +''
    i = 0
    while i < formula.length
      if formula[i, 6] == 'floor('
        depth = 1
        j = i + 6
        while j < formula.length && depth.positive?
          depth += 1 if formula[j] == '('
          depth -= 1 if formula[j] == ')'
          j += 1
        end
        out << "(#{readable(formula[(i + 6)...(j - 1)])}, rounded down)"
        i = j
      else
        out << formula[i]
        i += 1
      end
    end
    out.gsub('*', '×').gsub(/\s+/, ' ').strip
  end

  def attribute_label(key)
    { 'str' => 'Strength', 'dex' => 'Dexterity', 'con' => 'Constitution',
      'int' => 'Intelligence', 'wis' => 'Wisdom', 'cha' => 'Charisma' }[key] || key.upcase
  end

  def race_text
    @race_text ||= (YAML.safe_load_file(RACE_TEXT_PATH) || {})
  rescue StandardError
    {}
  end

  def race_view(key)
    r = CharacterCreation.race_entry(key)
    abilities = Array((Creatures::Races.look_up(key) || {})[:abilities]).map do |a|
      { name: ClassList.feature_name(a[:name]), description: ClassList.ability_description(a[:name]),
        feats: granted_feats(a[:name]) }.compact
    end
    {
      key: key, label: r[:label], size: r[:size], speed: r[:speed],
      description: race_text.dig(key, 'description').to_s.strip,
      adjustments: r[:adjustments].reject { |_, v| v.to_i.zero? },
      abilities: abilities
    }
  end

  def class_view(c)
    cls = Creatures::Advancement.look_up_class(c[:key]) || {}
    text = ClassList.content[c[:key]] || {}
    {
      key: c[:key], label: c[:label],
      summary: text['summary'].to_s, armor: text['armor'].to_s, weapons: text['weapons'].to_s,
      required_skills: required_skills(c[:key]),
      recommended_skills: recommended_skills(c[:key]),
      bonus_skills: c[:bonus_skills],
      skill_picks_by_int: (0..Creatures::Config.maximum_attribute_score).to_h { |i| [i.to_s, skill_picks(i, c[:bonus_skills])] },
      saves: c[:saves],
      features: features(cls),
      archetypes: archetypes(c[:key]),
      skill_groups: family_groups(c[:skill_groups]),
      skill_rates: subject_rates(c[:skill_groups]),
      spell_selection: c[:spell_selection],
      equipment: equipment_options(c[:key]),
      starting_gear: starting_gear(c[:key], nil)
    }
  end

# Class Features by level; an Ability that gives Feat Slots names the Feats.
def features(cls)
  ClassList.features(cls).map do |lvl|
    lvl.merge(abilities: lvl[:abilities].map { |a| a.merge(feats: granted_feats(a[:key])).compact })
  end
end

# The Feats a Feat Grant's Slots choose from, by name; nil for any other Ability.
def granted_feats(key)
  g = Feats.grant(key.to_s)
  return nil unless g
  Feats.grant_offered(g).map { |o| o[:choice] ? "#{o[:name]} (#{Feats.label(o[:choice])})" : o[:name] }.uniq
end

# A Class's Archetypes, shown but not chosen at level 1: each with only the
# Abilities it adds.
def archetypes(class_key)
  ClassList.archetypes_of(class_key).map do |a|
    raw = Creatures::Advancement.classes[a[:key]] || {}
    { key: a[:key], label: a[:name], summary: ClassList.content[a[:key]].to_h['summary'].to_s,
      recommended_skills: recommended_skills(a[:key]), features: features(raw) }
  end
end

  # One row per Set Skill: its Defined Skills (Lore (History)…) are picked
  # from the Set Skill's own row, in the group it first appears in.
  def family_groups(groups)
    seen = ['martial']
    groups.to_h do |g, keys|
      fams = keys.map { |k| skill_family(k.to_s) || k.to_s }.uniq - seen
      seen += fams
      [g, fams]
    end
  end

  # The rate of each Set Skill subject, which its Set Skill's one row cannot
  # show: a Class may have Lore (Religion) Aligned and the other Lores not.
  def subject_rates(groups)
    groups.each_with_object({}) do |(g, keys), h|
      keys.each { |k| h[k.to_s] = g.to_s unless Proficiencies.skills.key?(k.to_s) }
    end
  end

  def skill_picks(int, bonus)
    Integer(Creatures::Formula.eval(Creatures::Config.data['Skill Pick Formula'], int: int, bonus_skills: bonus))
  end

  # Every Skill but Martial (it comes from the Class). A Set Skill with
  # `defined` subjects offers those; the others take any subject.
  def skill_view
    CharacterCreation.skill_catalog.reject { |k, _| k.to_s == 'martial' }.to_h do |key, view|
      defined = (Proficiencies.skills[key] || {})['defined'] || {}
      subjects = defined.map do |sub, d|
        text = d.is_a?(Hash) ? d['description'] : d
        label = (d.is_a?(Hash) && d['label']) || CharacterCreation.humanize(sub)
        { key: "#{key}#{sub}", label: "#{view[:label]} (#{label})", description: text.to_s }
      end
      [key.to_s, view.merge(subjects: subjects)]
    end
  end

  # ---- Equipment --------------------------------------------------------

  def equipment_catalog = Equipment.catalog

  def class_text(class_key) = ClassList.content[class_key.to_s] || {}

  # What a Class may pick on the Equipment screen: non-magical items it is
  # proficient with. Clothing is open to everyone.
  def equipment_options(class_key)
    text = class_text(class_key)
    armor_rules = Array(text['armor_proficiencies']).map do |r|
      r.is_a?(Hash) ? { category: r['category'].to_s, metal: r['metal'] } : { category: r.to_s, metal: nil }
    end
    weapon_rules = Array(text['weapon_proficiencies']).map(&:to_s)
    armor_ok = lambda do |entry|
      cat = entry['category'].to_s
      next true if cat == 'Clothing'
      armor_rules.any? { |r| r[:category] == cat && (r[:metal].nil? || r[:metal] == !!entry['metal']) }
    end
    armor = equipment_catalog.armor.select { |_, e| armor_ok.(e) }
    weapons = equipment_catalog.weapons.reject { |_, e| e['natural'] }
                                       .select { |n, e| weapon_rules.include?(e['proficiency'].to_s) || weapon_rules.include?(n) }
    instruments = config.dig('Instruments', 'classes').to_a.include?(class_key.to_s) ? Array(config.dig('Instruments', 'items')) : []
    {
      armor:      armor.reject { |_, e| e['category'] == 'Shield' }.map { |n, e| armor_option(n, e) },
      shield:     armor.select { |_, e| e['category'] == 'Shield' }.map { |n, e| armor_option(n, e) },
      melee:      weapons.reject { |_, e| e['category'] == 'Ranged' }.map { |n, e| weapon_option(n, e) },
      ranged:     weapons.select { |_, e| e['category'] == 'Ranged' }.map { |n, e| weapon_option(n, e) },
      instrument: instruments.map { |n| { name: n, detail: '' } }
    }
  end

  def armor_option(name, e)
    dr = equipment_catalog.armor_category_defaults.dig(e['category'], 'damage_reduction')
    detail = [e['category'], e['material'], (dr ? "DR #{dr}" : nil)].compact.join(' · ')
    { name: name, detail: detail }
  end

  def weapon_option(name, e)
    tags = Array(e['tags']).map { |t| t.tr('_', ' ') }
    detail = [e['category'], *Array(e['damage_type']), *tags].compact.join(' · ')
    ammo = e['ammo_type'] && (config.dig('Starting Gear', 'ammunition').to_i.positive? ? e['ammo_type'] : nil)
    { name: name, detail: detail, ammo: ammo, ammo_quantity: ammo && config.dig('Starting Gear', 'ammunition').to_i }
  end

  # Starting Gear for a level-1 Player Character, with ammunition for the
  # chosen ranged weapon.
  def starting_gear(class_key, ranged)
    gear = config['Starting Gear'] || {}
    stacks = Array(gear['everyone']) + Array(gear.dig('by_class', class_key.to_s))
    ammo = ranged && equipment_catalog.weapons.dig(ranged, 'ammo_type')
    stacks += [{ 'item' => ammo, 'quantity' => Integer(gear['ammunition'] || 0) }] if ammo && gear['ammunition'].to_i.positive?
    stacks.map { |s| { 'item' => s['item'].to_s, 'quantity' => Integer(s['quantity'] || 1) } }
  end

  # ---- Choices ------------------------------------------------------------
  #
  # The app sends every choice so far as one object:
  #   name, race, class, attributes {key => base}, and (older apps) player,
  #   skills [key], spells [name], deity, domains [name],
  #   equipment {armor, shield, melee, ranged, instrument}

  # Whatever a device sends is cut down before it is used: one line, no
  # control characters, a bounded length and count.
  def clean(v) = v.to_s.scrub('').gsub(/[[:cntrl:]]+/, ' ').strip[0, TEXT_MAX]
  def str(c, k) = clean(c[k])
  def list(c, k) = Array(c[k]).first(LIST_MAX).map { |v| clean(v) }.reject(&:empty?)

  def name_errors(name)
    out = []
    out << "The name is at most #{NAME_MAX} characters." if name.length > NAME_MAX
    out << 'The name takes letters, numbers, spaces, apostrophes, hyphens and periods only.' unless name.empty? || name.match?(NAME_OK)
    out
  end

  # A Skill a new character can train: a catalog Skill, or a subject of a Set
  # Skill — one of its defined subjects when it has any.
  def trainable?(key)
    return false unless Creatures::LevelUp.skill?(key)
    fam = skill_family(key) or return false
    defined = fam.end_with?('_') ? Proficiencies.defined_keys(fam) : []
    defined.empty? || defined.include?(key)
  end

  def base_attributes(c)
    raw = c['attributes'].is_a?(Hash) ? c['attributes'] : {}
    start = allocation[:starting]
    CharacterCreation.attribute_keys.to_h { |k| [k, Integer(raw[k] || start, exception: false) || start] }
  end

  def points_spent(attrs)
    cost = allocation[:cost]
    attrs.values.sum { |v| cost.fetch(v, 0) }
  end

  def effective(c, attr)
    race = CharacterCreation.playable_race?(str(c, 'race')) ? CharacterCreation.race_entry(str(c, 'race')) : nil
    base_attributes(c)[attr] + (race ? race[:adjustments][attr].to_i : 0) + inherent_bonus
  end

  def class_entry(c) = CharacterCreation.classes.find { |x| x[:key] == str(c, 'class') }

  def skill_budget(c)
    cls = class_entry(c)
    cls ? skill_picks(effective(c, 'int'), cls[:bonus_skills]) + optional_used(c) : 0
  end

  # Character creation config → Required Skills.
  def required_skills(class_key)
    Array((config['Required Skills'] || {})[class_key.to_s]).map(&:to_s)
  end

# Character creation config → Recommended Skills.
def recommended_skills(class_key)
  Array((config['Recommended Skills'] || {})[class_key.to_s]).map(&:to_s)
end

  # Character creation config → Optional Skill.
  def optional_skill
    o = config['Optional Skill'] || {}
    { families: Array(o['families']).map(&:to_s), count: o['count'].to_i }
  end

  # The free Skills taken: trained Craft / Game / Profession, up to the count.
  def optional_used(c)
    o = optional_skill
    [list(c, 'skills').uniq.count { |s| o[:families].include?(skill_family(s)) }, o[:count]].min
  end

  # The catalog key a picked Skill stands for: itself, or the Set Skill
  # family (`craft_`) of an instance (`craft_pottery`).
  def skill_family(key)
    catalog = Proficiencies.skills
    return key if catalog.key?(key)
    catalog.keys.map(&:to_s).find { |k| k.end_with?('_') && key.start_with?(k) && key.length > k.length }
  end

  # Errors by step, in flow order. A step with none is complete.
  def errors(c)
    e = Hash.new { |h, k| h[k] = [] }
    e['race'] << 'Choose a race.' unless CharacterCreation.playable_race?(str(c, 'race'))
    cls = class_entry(c)
    e['class'] << 'Choose a class.' unless cls

    a = allocation
    attrs = base_attributes(c)
    if attrs.values.any? { |v| v < a[:min] || v > a[:max] }
      e['skills'] << "Attributes must be between #{a[:min]} and #{a[:max]}."
    end
    left = a[:pool] - points_spent(attrs)
    e['skills'] << "Spend every attribute point (#{left} left)." unless left.zero?
    skills = list(c, 'skills')
    unknown = skills.reject { |s| trainable?(s) && s != 'martial' }
    e['skills'] << "Unknown skills: #{unknown.join(', ')}." if unknown.any?
    if cls
      budget = skill_budget(c)
      e['skills'] << "Train exactly #{budget} skills (#{skills.uniq.size} trained)." unless skills.uniq.size == budget
      required_skills(str(c, 'class')).each do |req|
        met = req.end_with?('_') ? skills.any? { |s| skill_family(s) == req } : skills.include?(req)
        e['skills'] << "#{Proficiencies.pretty_name(req.chomp('_'))} is required." unless met
      end
    end

    e['feats'].concat(feat_errors(c)) if cls && e['race'].empty?
    e['spells'].concat(spell_errors(c, cls)) if cls
    e['equipment'].concat(equipment_errors(c, cls)) if cls
    e['name'] << 'Enter the character’s name.' if str(c, 'name').empty?
    e['name'].concat(name_errors(str(c, 'name')))
    e.reject { |_, v| v.empty? }
  end

  def spell_errors(c, cls)
    sel = cls[:spell_selection]
    return [] unless sel
    spells = list(c, 'spells')
    case sel[:mode]
    when 'spontaneous', 'prepared'
      costs = sel[:series].flat_map { |s| s[:versions] }.reject { |v| v[:locked] }.to_h { |v| [v[:name], v[:cost]] }
      bad = spells.reject { |s| costs.key?(s) }
      return ["Not on offer: #{bad.join(', ')}."] if bad.any?
      budget = sel[:budget_by_int][[[effective(c, 'int'), 0].max, Creatures::Config.maximum_attribute_score].min]
      spent = spells.uniq.sum { |s| costs[s] }
      spent == budget ? [] : ["Spend every spell point (#{budget - spent} left)."]
    when 'divine'
      out = []
      deity = sel[:deities].find { |d| d[:name] == str(c, 'deity') }
      out << 'Choose a deity.' unless deity
      out << "#{deity[:name]} cannot be chosen yet." if deity && !deity[:selectable]
      domains = list(c, 'domains').uniq
      unknown = domains - sel[:domains].map { |d| d[:name] }
      out << "Not a domain: #{unknown.join(', ')}." if unknown.any?
      out << "Choose #{sel[:max_domains]} domains." unless domains.size == sel[:max_domains]
      if deity && (domains & deity[:anathema]).any?
        out << "#{deity[:name]} forbids #{(domains & deity[:anathema]).join(', ')}."
      end
      offered = sel[:class_candidates] + sel[:domains].select { |d| domains.include?(d[:name]) }.flat_map { |d| d[:spells] }
      bad = spells - offered
      out << "Not on offer: #{bad.join(', ')}." if bad.any?
      out << "Choose #{sel[:series_picks]} spells." unless spells.uniq.size == [sel[:series_picks], offered.uniq.size].min
      out
    when 'count'
      pool = sel[:spells].map { |s| s[:key] }
      spells.uniq.size == sel[:budget] && (spells - pool).empty? ? [] : ["Choose #{sel[:budget]} spells."]
    else
      []
    end
  end

  def equipment_errors(c, cls)
    eq = c['equipment'].is_a?(Hash) ? c['equipment'] : {}
    opts = cls[:equipment] || equipment_options(cls[:key])
    opts.filter_map do |slot, choices|
      pick = eq[slot.to_s].to_s
      next if pick.empty? || choices.any? { |o| o[:name] == pick }
      "#{pick} is not on offer."
    end
  end

  # ---- Draft and creation -----------------------------------------------

  def payload(c)
    {
      'name' => str(c, 'name').empty? || name_errors(str(c, 'name')).any? ? UNNAMED : str(c, 'name'),
      'player' => name_errors(str(c, 'player')).any? ? '' : str(c, 'player'),
      'race' => str(c, 'race'),
      'class' => str(c, 'class'),
      'attributes' => base_attributes(c),
      'skills' => list(c, 'skills').uniq.select { |s| trainable?(s) },
      'spells' => list(c, 'spells').uniq,
      'deity' => str(c, 'deity'),
      'domains' => list(c, 'domains').uniq,
      'feats' => feat_picks(c)
    }
  end

  # ---- Feats (docs/common/feats/feats_design.md) ----------------------------

  # [{ 'feat', 'grant', 'choice' }]; a choice of several is a list.
  def feat_picks(c)
    Array(c['feats']).filter_map do |f|
      next unless f.is_a?(Hash) && !f['feat'].to_s.empty? && !f['grant'].to_s.empty?
      choice = f['choice'].is_a?(Array) ? f['choice'].map(&:to_s).reject(&:empty?) : f['choice'].to_s.strip
      choice = nil if choice.empty?
      { 'feat' => f['feat'].to_s, 'grant' => f['grant'].to_s, 'choice' => choice }.compact
    end
  end

  # The Feat Slots a level-1 character with these choices has, each with the
  # Feats on its list: whether it can take each (and why not) and the Choice
  # it would ask for. Prerequisites are checked against the other Slots' picks.
  def feat_slots(c)
    acc = draft(c)
    return [] unless acc
    open_slots(acc).map do |slot|
      other = draft(c, except_grant: slot[:grant])
      options = Feats.grant_offered(Feats.grant(slot[:grant])).map do |o|
        entry = Feats.feat(o[:name]) || {}
        refused = Feats.refused(other, slot[:grant], o[:name], o[:choice], check_choice: false)
        question = o[:choice] ? nil : Feats.choice_question(other, o[:name], slot[:grant])
        question = question.merge(spells: true) if question && entry['choice'].to_s == 'spell'
        { name: o[:name], choice: o[:choice], description: entry['description'].to_s,
          refused: refused, question: question }
      end
      slot.merge(title: slot_title(slot), options: options)
    end
  end

  # What gave the Slot, then "Bonus Feat": Halfling Bonus Feat, Fighter Bonus Feat.
  def slot_title(slot) = "#{slot[:from]} Bonus Feat"

  # A Slot whose list is empty (Halfling, for now) has nothing to choose.
  def open_slots(acc) = Feats.slots(acc).reject { |s| Feats.grant_offered(Feats.grant(s[:grant])).empty? }

  def feat_errors(c)
    acc = draft(c)
    return [] unless acc
    picks = feat_picks(c)
    out = []
    open_slots(acc).each do |slot|
      mine = picks.select { |f| f['grant'] == slot[:grant] }
      out << "Choose #{slot[:count]} #{slot_title(slot)}." unless mine.size == slot[:count]
      other = draft(c, except_grant: slot[:grant])
      mine.each do |f|
        reason = Feats.refused(other, slot[:grant], f['feat'], f['choice'])
        out << reason if reason
      end
    end
    stray = picks.map { |f| f['grant'] } - open_slots(acc).map { |s| s[:grant] }
    out << "No Feat Slot from #{stray.map { |g| Feats.label(g) }.uniq.join(', ')}." if stray.any?
    out
  end

  # An unsaved Creature built from the choices so far (race and class
  # required), for the live numbers and the finished sheet.
  def draft(c, except_grant: nil)
    p = payload(c)
    return nil unless CharacterCreation.playable_race?(p['race']) && class_entry(c)
    feats = p['feats'].reject { |f| f['grant'] == except_grant }
    loose = {
      'id' => DRAFT_ID, 'name' => p['name'], 'race' => p['race'],
      'attributes' => p['attributes'], 'tags' => ['player_character'],
      'advancement' => { 'classes' => { p['class'] => {
        'level' => CharacterCreation.creation_level, 'skills' => p['skills'],
        'choices' => CharacterCreation.build_choices(p['class'], p)
      } } }
    }
    loose['player'] = p['player'] unless p['player'].empty?
    loose['feats'] = feats unless feats.empty?
    Creatures::Accessor.new(Creatures::Record.normalize(loose, source: CharacterCreation::PC_SOURCE))
  end

# The numbers at the top of the sheet.
def top_numbers(acc)
  v = CreatureSheet.vitals(acc, acc.tier)
  { hp: v.dig(:hp, :max).to_i, mana: v.dig(:mana, :max).to_i, toxicity: v.dig(:toxicity, :threshold).to_i,
    damage_reduction: v[:damage_reduction].to_i, damage_resilience: v[:damage_resilience].to_i,
    combat_pool: v[:combat_pool].to_i, speed: (acc.speed rescue 0).to_i,
    initiative_dice: (Encounter::Initiative.dice_count_for(acc) rescue 0).to_i,
    perception: (Proficiencies::Compute.breakdown(key: 'perception', creature: acc)[:prowess] rescue 0).to_i }
end

# With a race or class not chosen yet: each top number at the lowest any of
# them gives (player_creation.md → Race). A race and a class move each number
# on their own, so the worst race (with one class) and the worst class (with
# one race) are found per number, and only those pairs are scored together.
# Returns [an Accessor to draw the rest of the sheet from, the numbers].
def lowest(c)
  races = CharacterCreation.playable_race?(str(c, 'race')) ? [str(c, 'race')] : CharacterCreation.playable_race_keys
  classes = class_entry(c) ? [str(c, 'class')] : CharacterCreation.classes.map { |x| x[:key] }
  base = c.merge('feats' => [])
  score = ->(r, k) { top_numbers(draft(base.merge('race' => r, 'class' => k))) }
  by_race = races.to_h { |r| [r, score.(r, classes.first)] }
  by_class = classes.to_h { |k| [k, k == classes.first ? by_race[races.first] : score.(races.first, k)] }
  pairs = TOP_FIELDS.map { |f| [by_race.min_by { |_, n| n[f] }[0], by_class.min_by { |_, n| n[f] }[0]] }.uniq
  scored = pairs.map { |r, k| (r == races.first && by_class[k]) || (k == classes.first && by_race[r]) || score.(r, k) }
  [draft(base.merge('race' => races.first, 'class' => classes.first)),
   TOP_FIELDS.to_h { |f| [f, scored.map { |n| n[f] }.min] }]
end

  # The items the character is created with: its picks, then Starting Gear.
  def items(c)
    eq = c['equipment'].is_a?(Hash) ? c['equipment'] : {}
    picks = %w[armor shield melee ranged].filter_map do |slot|
      name = eq[slot].to_s
      { 'item' => name, 'quantity' => 1, 'equipped' => true } unless name.empty?
    end
    instrument = eq['instrument'].to_s
    picks << { 'item' => instrument, 'quantity' => 1 } unless instrument.empty?
    picks + starting_gear(str(c, 'class'), eq['ranged'].to_s.empty? ? nil : eq['ranged'].to_s)
  end

  # ---- Rebuilding (docs/project/rebuild_characters.md) ---------------------

  # The New Character choices a rebuilt character's old record fills in, and
  # what it had that no longer exists: { choices:, dropped: [labels] }.
  def rebuild_prefill(old)
    dropped = []
    race = old[:race].to_s
    unless CharacterCreation.playable_race?(race)
      dropped << CharacterCreation.humanize(race)
      race = ''
    end
    entries = old[:classes].reject { |_, e| e[:borrowed] }
    key, entry = entries.first
    cls = key && ((Creatures::Advancement.classes[key.to_s] || {})['parent_class'] || key.to_s)
    unless cls && CharacterCreation.classes.any? { |x| x[:key] == cls }
      dropped << CharacterCreation.humanize(cls) if cls
      cls = ''
    end
    attrs = old[:attributes].to_h { |k, v| [k.to_s, v.to_i] }
    c = { 'race' => race, 'class' => cls, 'attributes' => attrs, 'name' => old[:name].to_s }

    pickable = CharacterCreation.pickable_skill_keys
    entries.values.flat_map { |e| Array(e[:skills]) }.uniq.reject { |k| pickable.include?(k) }
           .each { |k| dropped << Proficiencies.pretty_name(k) }
    skills = Array(entry && entry[:skills]).select { |k| pickable.include?(k) }
    c['skills'] = class_entry(c) && CharacterCreation.playable_race?(race) ? skills.first(skill_budget(c)) : skills

    choices = (entry && entry[:choices]) || {}
    Array(choices['spellcasting']).each { |n| dropped << n.to_s unless CreatureSheet.spell_info(n.to_s) }
    c['spells'] = prefill_spells(class_entry(c), Array(choices['spellcasting']))
    c['deity'] = choices['deity'].to_s if Creatures::Deities.selectable?(choices['deity'])
    c['domains'] = Array(choices['domains']) + Array(choices['domain'])

    Array(old[:feats]).each { |f| dropped << f[:name] unless Feats.feat(f[:name]) }
    acc = draft(c)
    grants = acc ? open_slots(acc).map { |slot| slot[:grant] } : []
    c['feats'] = Array(old[:feats]).select { |f| grants.include?(f[:grant]) && Feats.feat(f[:name]) }
                                   .map { |f| { 'feat' => f[:name], 'grant' => f[:grant], 'choice' => f[:choice] }.compact }
    { choices: c, dropped: dropped.uniq }
  end

  # The old spells the Class offers at creation, as its picker names them.
  def prefill_spells(cls, had)
    sel = cls && cls[:spell_selection] or return []
    offered = case sel[:mode]
              when 'spontaneous', 'prepared' then sel[:series].flat_map { |x| x[:versions].reject { |v| v[:locked] }.map { |v| v[:name] } }
              when 'divine' then sel[:class_candidates] + sel[:domains].flat_map { |d| d[:spells] }
              when 'count' then sel[:spells].map { |x| x[:key] }
              else []
              end
    norm = ->(n) { n.to_s.downcase.gsub(/[^a-z0-9]+/, '_') }
    had.filter_map { |n| offered.find { |o| norm.(o) == norm.(n) } }.uniq
  end

  # The rebuilt character takes the new choices, at level 1; it keeps
  # everything else (items, HP, notes, portrait). Raises ArgumentError as create! does.
  # ---- Levels (docs/project/player_creation.md → Levels) -------------------

  # The levels a new character is built up to past level 1: the party's
  # level, or a rebuilt character's own (or the level it had, if higher).
  def levels_owed(rebuild_id = nil)
    t = LevelTargets.instance
    target = [rebuild_id ? t.target(rebuild_id) : t.party, rebuild_id && Rebuilds.old_level(rebuild_id)].compact.max
    target ? [[target, LevelTargets.max].min - CharacterCreation.creation_level, 0].max : 0
  end

  # The levels' questions, on the level-1 draft: LevelUpSeries.walk, or nil
  # before a race and class are chosen.
  def level_walk(c, answers, rebuild_id = nil)
    acc = draft(c) or return nil
    LevelUpSeries.walk(acc.record, levels_owed(rebuild_id), answers, old: rebuild_id && Rebuilds.old_record(rebuild_id))
  end

  def levels_ready!(c, answers, rebuild_id)
    return if levels_owed(rebuild_id).zero?
    walk = level_walk(c, answers, rebuild_id)
    raise ArgumentError, (walk && walk[:error]) || 'A level still has a question to answer.' unless walk && walk[:ready]
  end

  def take_levels(id, answers, rebuild_id = nil)
    owed = levels_owed(rebuild_id)
    return if owed.zero?
    reason = LevelUpSeries.apply(id, owed, answers, old: rebuild_id && Rebuilds.old_record(rebuild_id))
    raise ArgumentError, reason if reason
  end

  # The same character remade, levels and all. Its items and the rest stay.
  def rebuild!(id, c, answers = [])
    errs = errors(c).except('equipment')
    raise ArgumentError, errs.values.flatten.first if errs.any?
    levels_ready!(c, answers, id)
    rec = Creatures::Dataset.get(id) or raise ArgumentError, "no Creature with id #{id}"
    fresh = draft(c).record
    %i[name race attributes classes feats].each { |k| rec[k] = Marshal.load(Marshal.dump(fresh[k])) }
    rec[:tier_attribute_advancement] = []
    rec[:tier] = nil
    Creatures::Dataset.persist_source!(rec[:source]) if rec[:source]
    take_levels(id, answers, id)
    Rebuilds.finish(id)
    id
  end

  # Create the Player Character, built up to the party's level, and give
  # [device_id] to it. Raises ArgumentError with the first error when a step
  # is incomplete.
  def create!(c, device_id, answers = [])
    errs = errors(c)
    raise ArgumentError, errs.values.flatten.first if errs.any?
    levels_ready!(c, answers, nil)
    id = CharacterCreation.create!(payload(c))
    items(c).each { |s| Equipment.instance.add_item("character:#{id}", s) }
    take_levels(id, answers)
    DeviceRegistry.instance.assign_character(device_id, id)
    id
  end
end
