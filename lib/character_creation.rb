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
  def self.creation_level = Creatures::Config.creation_level
  CREATION_TIER  = 0
  # New PCs persist to the Player Character data file (data/ overlay).
  PC_SOURCE = 'creatures_data_pcs.yaml'.freeze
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
      level:                CharacterCreation.creation_level,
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
    (0...bps.length).select { |i| Integer(bps[i]) <= CharacterCreation.creation_level }.max || 0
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
    prog.select { |lvl, _| lvl.to_i <= CharacterCreation.creation_level }.values.flatten
  end

  # Categorize every Skill in the catalog into the Class's Aligned /
  # Unaligned / Opposed groups (Proficiencies' Skill Rate Resolution).
  def skill_groups(class_key)
    groups = { aligned: [], unaligned: [], opposed: [] }
    pickable_skill_keys.each do |skill_key|
      cat = Proficiencies::Ranks.skill_rate(class_key, skill_key, trained: true)
      groups[cat] << skill_key if cat && groups.key?(cat)
    end
    groups
  end

  # Every Skill a Class Entry can pick: each plain Skill, each Set Skill's
  # Defined Skills, and the Set Skill itself for an instance typed by hand.
  def pickable_skill_keys
    Proficiencies.skills.keys.flat_map { |k| Proficiencies.defined_keys(k) + [k] }
  end

  # Display metadata for every pickable Skill key.
  def skill_catalog
    pickable_skill_keys.each_with_object({}) do |key, h|
      entry  = Proficiencies.look_up(key)
      family = Proficiencies.skills.key?(key) ? nil : Proficiencies.skills.keys.find { |k| k.end_with?('_') && key.start_with?(k) }
      h[key] = {
        label:       family ? "#{humanize(family.chomp('_'))} (#{humanize(key.delete_prefix(family))})" : humanize(key.chomp('_')),
        attribute:   entry['attribute'],
        set:         key.end_with?('_'),
        description: entry['description']
      }
    end
  end

  # ---- Spell Selection ------------------------------------------------

  # Resolve a Class's spell_selection block into the client view. Returns
  # A spell series' lowest version's Tier, by name: the colour its name is drawn in.
  def series_tier(series)
    (Abilities.lookup(series, axis_index: 0) || {})['tier']&.to_i
  rescue StandardError
    nil
  end

  def series_tiers_for(names)
    names.uniq.to_h { |n| [n, series_tier(n)] }.compact
  end

  # nil for non-casters and for `attuned` casters (no pick → step skipped).
  def spell_selection_blob(cls)
    sel = cls['spell_selection']
    return nil unless sel

    case sel['mode']
    when 'divine'
      { mode: 'divine', max_domains: Integer(sel['domains'] || 2),
        series_picks: Integer(sel['series_picks'] || 8),
        class_candidates: Creatures::Deities.candidate_series(cls, []),
        domains: domains_blob, deities: deities_blob,
        series_tiers: series_tiers_for(Creatures::Deities.candidate_series(cls, []) + domains_blob.flat_map { |d| d[:spells] }) }
    when 'prepared', 'spontaneous'
      spell_points_blob(sel)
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
    else
      # `attuned` (and any unknown mode): nothing to pick.
      nil
    end
  end

  def spell_pool(filter) = Creatures::Advancement.spell_pool(filter)

  def eval_budget(expr)
    Creatures::Formula.eval(expr, level: CharacterCreation.creation_level)
  end

  # Per-Tier spell caps for a `tiered_count` Class at the creation level:
  # { tier => number of that Tier's spells the Creature may pick }. Reads the
  # `by_level` row for the Creation Level, paired positionally with `tiers`.
  def tier_caps(sel)
    tiers  = Array(sel['tiers'])
    by_lv  = sel['by_level'] || {}
    counts = Array(by_lv[CharacterCreation.creation_level.to_s] || by_lv[CharacterCreation.creation_level])
    tiers.each_with_index.each_with_object({}) do |(tier, i), caps|
      caps[tier.to_i] = counts[i].to_i
    end
  end

  # The global Domain catalog: every domain a Cleric may pick (subject to
  # the chosen deity's anathema), with its candidate Spell series and whether it
  # carries a Channel Divinity ability (granted only for favored domains).
  def domains_blob
    Creatures::Deities.domains.map do |dom, d|
      {
        name:    dom,
        description: (d || {})['description'].to_s.strip,
        spells:  Creatures::Deities.domain_candidates(dom),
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
        anathema: Array(d['anathema']),
        channel:  d['channel_divinity'],
        description: d['description'].to_s.strip,
        selectable: Creatures::Deities.selectable?(dname)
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
  #   'spells'     — [spell or spell version name, …] for casters who pick.
  #   'deity' / 'domain' — for the Cleric's `divine` mode.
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

    skills = Array(params['skills']).map(&:to_s).reject(&:empty?).uniq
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
            'level'   => CharacterCreation.creation_level,
            'skills'  => skills,
            'choices' => build_choices(class_key, params)
          }
        }
      }
    }
    player = params['player'].to_s.strip
    loose['player'] = player unless player.empty?
    feats = Array(params['feats'])
    loose['feats'] = feats unless feats.empty?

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
  # `choices` map. Non-casters (and `attuned` casters) contribute nothing.
  def build_choices(class_key, params)
    sel = (Creatures::Advancement.look_up_class(class_key) || {})['spell_selection']
    return {} unless sel

    case sel['mode']
    when 'divine'
      choices = {}
      deity = params['deity'].to_s
      domains = Array(params['domains']).map(&:to_s).reject(&:empty?)
      choices['deity']   = deity   unless deity.empty?
      choices['domains'] = domains unless domains.empty?
      series = Array(params['spells']).map(&:to_s).reject(&:empty?)
      choices['spellcasting'] = series unless series.empty?
      choices
    when 'count', 'spontaneous', 'tiered_count', 'prepared'
      spells = Array(params['spells']).map(&:to_s).reject(&:empty?)
      spells.empty? ? {} : { 'spellcasting' => spells }
    else
      {}
    end
  end

  # The picker for a Class that buys spell versions with points: every
  # version it can buy at creation, with its cost. Arcane Study budgets come
  # by Effective Intelligence (the client knows the Intelligence). nil when
  # the Class has no points at creation (Arcane Tricksters start at 3).
  def spell_points_blob(sel)
    points = Creatures::SpellPoints
    by_int = (0..Creatures::Config.maximum_attribute_score).to_h { |i| [i, points.budget(sel, level: CharacterCreation.creation_level, int: i)] }
    return nil if by_int.values.all?(&:zero?)
    level = CharacterCreation.creation_level
    series = points.allowed_series(sel).sort.filter_map do |name|
      vs = points.buyable_versions(sel, name, level: level, tier: creation_tier)
      # Versions it learns later show greyed, with the level they open at.
      later = points.later_versions(sel, name, level: level, tier: creation_tier)
      next if vs.empty? && later.empty?

      { series: name,
        versions: vs.map { |v| { name: v[:name], tier: v[:tier], cost: points.cost(sel, v[:tier]) } } +
                  later.map { |v| { name: v[:name], tier: v[:tier], cost: points.cost(sel, v[:tier]), locked: true, unlock_level: v[:unlock_level] }.compact } }
    end
    { mode: sel['mode'], budget_by_int: by_int, series: series }
  end

  # ---- helpers --------------------------------------------------------

  def humanize(key)
    key.to_s.split(/[_\s]+/).reject(&:empty?).map { |w| w[0].upcase + w[1..].to_s }.join(' ')
  end
end
