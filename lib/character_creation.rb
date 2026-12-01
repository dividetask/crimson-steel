require 'yaml'
require 'creatures'
require 'abilities'
require 'proficiencies'

# Character Creation domain — backs the DM's "New Character" wizard
# (the Character Creation Stub) reached from the Character Sheets
# roster. A freshly created Creature is a level-1 (Tier 0) Player
# Character.
#
# This module is the single source of truth for the wizard:
#   - `blob` assembles every catalog the browser needs (attribute
#     allocation rules, races, classes, per-class skill groupings and
#     spell-selection rules) so the client-side flow runs without
#     further round-trips.
#   - `create!` validates an assembled character and persists it through
#     the Creatures domain.
#
# Attribute Allocation rules come from
# `docs/common/creatures/character_creation.yaml`; per-Class Spell
# Selection rules live on each Class in `creatures_advancement.yaml`.
module CharacterCreation
  CONFIG_PATH = File.expand_path(
    '../docs/common/creatures/character_creation.yaml', __dir__
  )
  # A new Player Character starts at level 1 / Tier 0.
  CREATION_LEVEL = 1
  CREATION_TIER  = 0
  # New PCs persist to the Player Character data file (data/ overlay).
  PC_SOURCE = 'creatures_data_pcs.yaml'.freeze
  # A Cleric chooses this many of their deity's favored domains.
  CLERIC_DOMAIN_PICKS = 2

  module_function

  def config
    @config ||= YAML.safe_load_file(CONFIG_PATH) || {}
  end

  def reset!
    @config = nil
  end

  # Attribute Allocation (Point Buy) rules, normalized to integers.
  def attribute_allocation
    a = config['Attribute Allocation'] || {}
    {
      starting: Integer(a['starting_value'] || 10),
      pool:     Integer(a['point_buy'] || 0),
      min:      Integer(a['minimum'] || 7),
      max:      Integer(a['maximum'] || 18),
      cost:     (a['cost'] || {}).each_with_object({}) { |(k, v), h| h[Integer(k)] = Integer(v) }
    }
  end

  def attribute_keys
    Creatures::Config.attribute_keys.map(&:to_s)
  end

  # The full data blob handed to the Character Creation page.
  def blob
    {
      create_url:           '/character-creation',
      level:                CREATION_LEVEL,
      attributes:           attribute_keys,
      attribute_allocation: attribute_allocation,
      # Every attribute gains this inherent bonus at the creation Tier;
      # the browser folds it into Effective Attributes (so the Skill Pick
      # count, floor(int / 4) + bonus_skills, matches the saved Creature).
      inherent_bonus:       inherent_bonus,
      races:                races,
      classes:              classes,
      skill_catalog:        skill_catalog
    }
  end

  # The Tier a fresh level-1 Player Character resolves to (Get Tier on
  # the player_character breakpoints), and the inherent attribute bonus
  # granted at that Tier.
  def creation_tier
    bps = Creatures::Advancement.breakpoints['player_character'] || [0]
    (0...bps.length).select { |i| Integer(bps[i]) <= CREATION_LEVEL }.max || 0
  end

  def inherent_bonus
    Integer(Creatures::Config.tier_minimum_inherent_bonus[creation_tier] || 0)
  end

  # ---- Races ----------------------------------------------------------

  # The playable races offered at creation (config order). Abstract
  # parent/root races are never selectable — they only carry shared
  # attributes down their chains.
  def playable_race_keys
    Array(config['Playable Races']).map(&:to_s).select { |k| Creatures::Races.known?(k) }
  end

  def playable_race?(key)
    playable_race_keys.include?(key.to_s)
  end

  def races
    playable_race_keys.map { |key| race_entry(key) }
  end

  def race_entry(key)
    resolved = Creatures::Races.look_up(key) || {}
    {
      key:         key,
      label:       humanize(key),
      chain:       Creatures::Races.chain_summary(key),
      size:        resolved[:size],
      speed:       resolved[:speed],
      adjustments: (resolved[:attribute_adjustments] || {}).transform_keys(&:to_s),
      abilities:   Array(resolved[:abilities]).map { |a| humanize(a[:name]) }
    }
  end

  # ---- Classes --------------------------------------------------------

  # Base playable Classes offered at character creation: every player Class
  # (npc_class excluded) that is not an archetype. Archetypes are chosen at
  # level 3, not at creation, so they never appear in the class picker.
  def classes
    Creatures::Advancement.pc_class_keys
                          .reject { |key| Creatures::Advancement.classes[key]['parent_class'] }
                          .map { |key| class_entry(key) }
  end

  def class_entry(key)
    cls = Creatures::Advancement.look_up_class(key) || {}
    {
      key:            key,
      label:          humanize(key),
      bonus_skills:   Integer(cls['bonus_skills'] || 0),
      mana_per_level: Integer(cls['mana_per_level'] || 0),
      martial:        cls['martial_advancement'],
      saves: {
        aligned: Array(cls.dig('saves', 'aligned')).map(&:to_s),
        opposed: Array(cls.dig('saves', 'opposed')).map(&:to_s)
      },
      abilities:       level_one_abilities(cls).map { |a| humanize(a) },
      skill_groups:    skill_groups(key),
      spell_selection: spell_selection_blob(cls)
    }
  end

  # Abilities a Class grants by its creation level.
  def level_one_abilities(cls)
    prog = cls['ability_progression'] || {}
    prog.select { |lvl, _| lvl.to_i <= CREATION_LEVEL }.values.flatten
  end

  # Categorize every Skill in the catalog into the Class's Aligned /
  # Unaligned / Opposed groups (Proficiencies' Skill Rate Resolution).
  def skill_groups(class_key)
    groups = { aligned: [], unaligned: [], opposed: [] }
    Proficiencies.skills.each_key do |skill_key|
      cat = Proficiencies::Ranks.skill_rate(class_key, skill_key, trained: true)
      groups[cat] << skill_key if cat && groups.key?(cat)
    end
    groups
  end

  # Display metadata for every Skill key, keyed by the catalog key.
  def skill_catalog
    Proficiencies.skills.each_with_object({}) do |(key, entry), h|
      h[key] = {
        label:       humanize(key.to_s.chomp('_')),
        attribute:   entry['attribute'],
        set:         key.to_s.end_with?('_'),
        description: entry['description']
      }
    end
  end

  # ---- Spell Selection ------------------------------------------------

  # Resolve a Class's spell_selection block into the client view. Returns
  # nil for non-casters and for `auto` casters (no pick → step skipped).
  def spell_selection_blob(cls)
    sel = cls['spell_selection']
    return nil unless sel

    case sel['mode']
    when 'domain'
      { mode: 'domain', max_domains: (sel['domains'] || CLERIC_DOMAIN_PICKS).to_i,
        series_count: sel['series'].to_i, common: Array(sel['common']),
        domains: domains_blob, deities: deities_blob }
    when 'count'
      { mode: 'count', budget: eval_budget(sel['budget']),
        spells: spell_pool(sel['filter']) }
    when 'tiered_count'
      # The Creature picks a number of spells of each Tier (the creation-level
      # row of the Class's per-Tier progression), from the filtered pool. When
      # every Tier's cap is 0 at the creation level (e.g. the Bloodrager, whose
      # spellcasting only begins at level 3), there is nothing to pick — skip
      # the step.
      caps = tier_caps(sel)
      if caps.values.all?(&:zero?)
        nil
      else
        { mode: 'tiered_count', tier_caps: caps, spells: spell_pool(sel['filter']) }
      end
    when 'points'
      { mode: 'points', budget: eval_budget(sel['budget']),
        spells: spell_pool(sel['filter'], cost_expr: sel['cost']) }
    else
      # `auto` (and any unknown mode): nothing to pick.
      nil
    end
  end

  # Catalog spells matching `filter`, sorted by Tier then name. When a
  # `cost_expr` is given (points mode) each entry carries its cost.
  def spell_pool(filter, cost_expr: nil)
    pool = []
    Abilities.catalog.catalog.each do |name, entry|
      next unless entry['type'] == 'spell'
      skills = Array(entry['skills'])
      skills = ['arcana'] if skills.empty? # catalog default per spells.yaml
      next unless spell_matches?(skills, filter)

      tier = base_tier(entry['tier'])
      item = { key: name, label: name, tier: tier }
      # Cost is floored to an integer: a Tier 0 spell costs 1, not 1.5.
      item[:cost] = Creatures::Formula.eval(cost_expr, tier: formula_tier(tier)).floor if cost_expr
      pool << item
    end
    pool.sort_by { |s| [s[:tier], s[:label]] }
  end

  def spell_matches?(skills, filter)
    return true if filter.nil? || filter.to_s == 'any'
    skills.any? { |s| s.to_s.start_with?(filter.to_s) }
  end

  # Lowest Tier a spell can be learned at (scalar tier, or the minimum of
  # a Tier-axis array).
  def base_tier(tier)
    return 0 if tier.nil?
    tier.is_a?(Array) ? tier.map(&:to_i).min : tier.to_i
  end

  # Tier 0 is treated as 0.5 in all formulas (project convention).
  def formula_tier(tier)
    tier.zero? ? 0.5 : tier
  end

  def eval_budget(expr)
    Creatures::Formula.eval(expr, level: CREATION_LEVEL)
  end

  # Per-Tier spell caps for a `tiered_count` Class at the creation level:
  # { tier => number of that Tier's spells the Creature may pick }. Reads the
  # `by_level` row for CREATION_LEVEL, paired positionally with `tiers`.
  def tier_caps(sel)
    tiers  = Array(sel['tiers'])
    by_lv  = sel['by_level'] || {}
    counts = Array(by_lv[CREATION_LEVEL.to_s] || by_lv[CREATION_LEVEL])
    tiers.each_with_index.each_with_object({}) do |(tier, i), caps|
      caps[tier.to_i] = counts[i].to_i
    end
  end

  # The global Domain catalog: every domain a Cleric may pick (subject to
  # the chosen deity's anathema), with its bonus spells and whether it
  # carries a Channel Divinity ability (granted only for favored domains).
  def domains_blob
    Creatures::Deities.domains.keys.map do |dom|
      {
        name:    dom,
        spells:  Creatures::SpellSeries.domain_series(dom),
        channel: Creatures::Deities.domain_channel_divinity(dom)
      }
    end
  end

  # Each deity with its favored domains (which additionally grant the
  # domain's Channel Divinity) and its anathema domains (which its Clerics
  # may NOT choose).
  def deities_blob
    Creatures::Deities.deities.map do |dname, d|
      {
        name:     dname,
        favored:  Array(d['domains']),
        anathema: Array(d['anathema'])
      }
    end
  end

  # ---- Persistence ----------------------------------------------------

  # Build and persist a new Creature from an assembled-character payload
  # (string-keyed). Returns the new Creature's integer id. Raises
  # ArgumentError on invalid input.
  #
  # Expected keys:
  #   'name'       — required display name.
  #   'player'     — optional player name.
  #   'race'       — race key.
  #   'class'      — class key.
  #   'attributes' — { attr_key => integer } base scores.
  #   'skills'     — [concrete skill key, …] trained Skills.
  #   'spells'     — [catalog spell name, …] for count/points casters.
  #   'deity' / 'domain' — for the Cleric's domain mode.
  def create!(params)
    name = params['name'].to_s.strip
    raise ArgumentError, 'a character name is required' if name.empty?

    race = params['race'].to_s
    unless playable_race?(race)
      raise ArgumentError, "#{race.inspect} is not a playable race"
    end

    class_key = params['class'].to_s
    unless Creatures::Advancement.classes.key?(class_key)
      raise ArgumentError, "unknown class #{class_key.inspect}"
    end

    skills = Array(params['skills']).map(&:to_s).reject(&:empty?)
    skills.each do |s|
      raise ArgumentError, "incomplete Set Skill #{s.inspect}" if s.end_with?('_')
    end

    loose = {
      'id'         => Creatures::Dataset.next_id,
      'name'       => name,
      'race'       => race,
      'attributes' => build_attributes(params['attributes']),
      'tags'       => ['player_character'],
      'advancement' => {
        'classes' => {
          class_key => {
            'level'   => CREATION_LEVEL,
            'skills'  => skills,
            'choices' => build_choices(class_key, params)
          }
        }
      }
    }
    player = params['player'].to_s.strip
    loose['player'] = player unless player.empty?

    record = Creatures::Record.normalize(loose, source: PC_SOURCE)
    record[:source] = PC_SOURCE
    Creatures::Dataset.insert!(record)
    record[:id]
  end

  def build_attributes(raw)
    raw = raw.is_a?(Hash) ? raw : {}
    starting = attribute_allocation[:starting]
    attribute_keys.each_with_object({}) do |k, h|
      v = raw[k] || raw[k.to_sym] || starting
      h[k] = Integer(v)
    end
  end

  # Translate the wizard's spell / deity picks into the Class's
  # `choices` map. Non-casters (and `auto` casters) contribute nothing.
  def build_choices(class_key, params)
    sel = (Creatures::Advancement.look_up_class(class_key) || {})['spell_selection']
    return {} unless sel

    case sel['mode']
    when 'domain'
      choices = {}
      deity = params['deity'].to_s
      domains = Array(params['domains']).map(&:to_s).reject(&:empty?)
      spells  = Array(params['spells']).map(&:to_s).reject(&:empty?)
      validate_cleric_picks!(sel, deity, domains, spells)
      choices['deity']        = deity   unless deity.empty?
      choices['domains']      = domains unless domains.empty?
      choices['spellcasting'] = spells  unless spells.empty?
      choices
    when 'count', 'points', 'tiered_count'
      spells = Array(params['spells']).map(&:to_s).reject(&:empty?)
      spells.empty? ? {} : { 'spellcasting' => spells }
    else
      {}
    end
  end

  # ---- helpers --------------------------------------------------------

  # The Cleric rule (creatures_advancement.yaml → cleric spell_selection):
  # at most `domains` domains, none anathema to the deity, and at most
  # `series` spell series, each common or listed by a chosen domain.
  def validate_cleric_picks!(sel, deity, domains, spells)
    max_dom = (sel['domains'] || CLERIC_DOMAIN_PICKS).to_i
    raise ArgumentError, "a Cleric picks at most #{max_dom} domains" if domains.size > max_dom
    anathema = Array((Creatures::Deities.deities[deity] || {})['anathema'])
    bad = domains & anathema
    raise ArgumentError, "#{bad.join(', ')} is anathema to #{deity}" unless bad.empty?
    max_sp = sel['series'].to_i
    raise ArgumentError, "a Cleric picks at most #{max_sp} spells" if max_sp.positive? && spells.size > max_sp
    allowed = Array(sel['common']) + domains.flat_map { |d| Creatures::SpellSeries.domain_series(d) }
    off = spells.reject { |sp| allowed.include?(Creatures::SpellSeries.series_of(sp) || sp) }
    raise ArgumentError, "not a common or chosen-domain spell: #{off.join(', ')}" unless off.empty?
  end

  def humanize(key)
    key.to_s.split(/[_\s]+/).reject(&:empty?).map { |w| w[0].upcase + w[1..].to_s }.join(' ')
  end
end
