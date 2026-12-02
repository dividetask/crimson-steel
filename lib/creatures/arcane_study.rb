require_relative '../abilities'
require_relative 'formula'

module Creatures
  # Arcane Study: the `arcane_study` spell_selection mode (Arcane Trickster,
  # Wizard). The Creature spends Arcane Study points (AP) on individual spell
  # versions; a version costs `costs[tier]` and can only be learned once every
  # lower version of its series is learned too. See creatures_advancement.yaml.
  module ArcaneStudy
    module_function

    def mode?(sel)
      sel.is_a?(Hash) && sel['mode'].to_s == 'arcane_study'
    end

    def cost(sel, tier)
      Array(sel['costs'])[tier.to_i].to_i
    end

    # AP available at `level` with this Intelligence; 0 before `starts_at_level`.
    def budget(sel, level:, int:)
      return 0 if level.to_i < sel.fetch('starts_at_level', 1).to_i
      [Creatures::Formula.eval(sel['budget'].to_s, level: level.to_i, int: int.to_i), 0].max
    end

    # Series (catalog keys) the Class may study: spells cast with `skill` in
    # one of `schools` / `subschools`, plus the Class's `extra_spells`.
    def allowed_series(sel)
      skill = (sel['skill'] || 'arcana').to_s
      schools = Array(sel['schools']).map(&:to_s)
      subs = Array(sel['subschools']).map(&:to_s)
      by_rule = Abilities.list(type: 'spell').filter_map do |sp|
        next if sp['status'].to_s == 'draft'
        next unless Array(sp['skills'] || ['arcana']).map(&:to_s).include?(skill)
        next unless schools.include?('any') || schools.include?(sp['school'].to_s) || subs.include?(sp['subschool'].to_s)
        sp['name']
      end
      (by_rule + Array(sel['extra_spells']).map(&:to_s) - Array(sel['excluded_spells']).map(&:to_s))
        .uniq.select { |n| Abilities.catalog.ability?(n) }
    end

    # Every version of a series in Tier order: [{ name:, tier:, axis: }].
    def versions(series)
      entry = Abilities.catalog.ability(series) or return []
      count = entry['tier'].is_a?(Array) ? entry['tier'].size : 1
      Array.new(count) do |i|
        v = Abilities.lookup(series, axis_index: i) or next
        { name: v['name'].to_s, tier: v['tier'].to_i, axis: i }
      end.compact
    end

    # Map a picked name (display name or snake_case key) to
    # { series:, name:, tier:, axis: }, or nil for an unknown spell.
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

    # Spent AP and rule breaks for a list of picks:
    #   { spent:, picks: [...], not_allowed: [names], missing: [names] }
    # `missing` lists lower versions a pick needs but the Creature lacks.
    def check(sel, picks)
      allowed = allowed_series(sel)
      found = []
      not_allowed = []
      Array(picks).each do |p|
        loc = locate(p, allowed)
        loc ? found << loc : not_allowed << p.to_s
      end
      have = found.map { |f| norm(f[:name]) }
      missing = found.flat_map do |f|
        versions(f[:series]).select { |v| v[:axis] < f[:axis] && !have.include?(norm(v[:name])) }.map { |v| v[:name] }
      end.uniq
      { spent: found.sum { |f| cost(sel, f[:tier]) }, picks: found, not_allowed: not_allowed, missing: missing }
    end

    def norm(name)
      name.to_s.strip.downcase.tr(' ', '_')
    end
  end
end
