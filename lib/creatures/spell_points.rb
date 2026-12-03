require_relative '../abilities'
require_relative 'formula'

module Creatures
  # Spell versions bought with points: the `points` spell_selection mode
  # (Sorcerer, Bard) and `arcane_study` (Wizard, Arcane Trickster). A version
  # costs `costs[tier]`. Arcane Study also needs every lower version of the
  # series learned; `points` does not, so swapping a version for a higher one
  # costs the difference. See creatures_advancement.yaml.
  module SpellPoints
    module_function

    MODES = %w[points arcane_study].freeze

    def mode?(sel)
      sel.is_a?(Hash) && MODES.include?(sel['mode'].to_s)
    end

    def lower_versions_needed?(sel)
      sel['mode'].to_s == 'arcane_study'
    end

    def cost(sel, tier)
      Array(sel['costs'])[tier.to_i].to_i
    end

    # Points available at `level`; 0 before `starts_at_level`. Only Arcane
    # Study budgets read `int`.
    def budget(sel, level:, int: 0)
      return 0 if level.to_i < sel.fetch('starts_at_level', 1).to_i
      [Creatures::Formula.eval(sel['budget'].to_s, level: level.to_i, int: int.to_i), 0].max
    end

    # Highest spell Tier the Class learns: the Creature's Tier, held to
    # `tier_limit.max_tier` while its level is below `tier_limit.below_level`.
    def max_tier(sel, level:, tier:)
      limit = sel['tier_limit']
      return tier.to_i unless limit.is_a?(Hash) && level.to_i < limit['below_level'].to_i
      [tier.to_i, limit['max_tier'].to_i].min
    end

    # Series (catalog keys) the Class may buy. Arcane Study: spells cast with
    # `skill` in one of `schools` / `subschools`. Points: spells with a casting
    # skill matching `filter`. Both add `extra_spells` and drop
    # `excluded_spells`, drafts, and series whose every version is advanced
    # when the Class learns no advanced spells.
    def allowed_series(sel)
      by_rule = Abilities.list(type: 'spell').filter_map do |sp|
        next if sp['status'].to_s == 'draft'
        sp['name'] if in_pool?(sel, sp)
      end
      (by_rule + Array(sel['extra_spells']).map(&:to_s) - Array(sel['excluded_spells']).map(&:to_s))
        .uniq.select { |n| Abilities.catalog.ability?(n) }
        .select { |n| sel['advanced'] || versions(n).any? { |v| !v[:advanced] } }
    end

    def in_pool?(sel, spell)
      skills = Array(spell['skills']).map(&:to_s)
      skills = ['arcana'] if skills.empty? # catalog default per spells.yaml
      if lower_versions_needed?(sel)
        return false unless skills.include?((sel['skill'] || 'arcana').to_s)
        schools = Array(sel['schools']).map(&:to_s)
        schools.include?('any') || schools.include?(spell['school'].to_s) ||
          Array(sel['subschools']).map(&:to_s).include?(spell['subschool'].to_s)
      else
        filter = sel['filter'].to_s
        filter.empty? || filter == 'any' || skills.any? { |s| s.start_with?(filter) }
      end
    end

    # Every version of a series in Tier order: [{ name:, tier:, axis:, advanced: }].
    # An aspect series lists each differently named aspect (Acid Dart,
    # Electricity Dart, Cold Dart) at its one Tier; aspects sharing a name
    # (Grease on an object or an area) are one version.
    def versions(series)
      Array.new(Abilities.catalog.variant_count(series)) do |i|
        v = Abilities.lookup(series, axis_index: i) or next
        { name: v['name'].to_s, tier: v['tier'].to_i, axis: i, advanced: v['advanced'] == true }
      end.compact.uniq { |v| v[:name] }
    end

    # The versions the Class can buy at this level and Tier: no advanced
    # version unless the Class learns them, none above its Tier limit.
    def buyable_versions(sel, series, level:, tier:)
      cap = max_tier(sel, level: level, tier: tier)
      versions(series).select { |v| v[:tier] <= cap && (sel['advanced'] || !v[:advanced]) }
    end

    # Map a picked name (display name or snake_case key) to
    # { series:, name:, tier:, axis:, advanced: }, or nil for an unknown spell.
    def locate(pick, allowed)
      key = norm(pick)
      allowed.each do |series|
        versions(series).each do |v|
          return v.merge(series: series) if norm(v[:name]) == key
        end
      end
      # A bare series key (detect_magic) means its lowest version.
      series = allowed.find { |s| norm(s) == key }
      series && versions(series).first&.merge(series: series)
    end

    # Points spent and rule breaks for a list of picks:
    #   { spent:, picks: [...], not_allowed: [names], missing: [names], over_tier: [names] }
    # `missing` lists lower versions a pick needs but the Creature lacks
    # (Arcane Study only); `over_tier` the picks above the Tier limit, which
    # is checked only when `level` and `tier` are given.
    def check(sel, picks, level: nil, tier: nil)
      allowed = allowed_series(sel)
      found = []
      not_allowed = []
      Array(picks).each do |p|
        loc = locate(p, allowed)
        loc && (sel['advanced'] || !loc[:advanced]) ? found << loc : not_allowed << p.to_s
      end
      found.uniq! { |f| norm(f[:name]) }
      have = found.map { |f| norm(f[:name]) }
      missing = []
      if lower_versions_needed?(sel)
        missing = found.flat_map do |f|
          versions(f[:series]).select { |v| v[:tier] < f[:tier] && !have.include?(norm(v[:name])) }.map { |v| v[:name] }
        end.uniq
      end
      cap = level && tier && max_tier(sel, level: level, tier: tier)
      { spent: found.sum { |f| cost(sel, f[:tier]) }, picks: found, not_allowed: not_allowed, missing: missing,
        over_tier: cap ? found.select { |f| f[:tier] > cap }.map { |f| f[:name] } : [] }
    end

    def norm(name)
      name.to_s.strip.downcase.tr(' ', '_')
    end
  end
end
