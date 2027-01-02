require_relative '../abilities'
require_relative 'formula'

module Creatures
  # Spell versions bought with points: the `spontaneous` spell_selection mode
  # (Sorcerer, Bard) and `prepared` (Wizard, Arcane Trickster). A version
  # costs `costs[tier]`. Arcane Study also needs every lower version of the
  # series learned; `spontaneous` does not, so swapping a version for a higher one
  # costs the difference. See creatures_advancement.yaml.
  module SpellPoints
    module_function

    MODES = %w[spontaneous prepared].freeze

    def mode?(sel)
      sel.is_a?(Hash) && MODES.include?(sel['mode'].to_s)
    end

    def lower_versions_needed?(sel)
      sel['mode'].to_s == 'prepared'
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
    # when the Class learns no advanced spells. `spells_of` takes another
    # Class's series in place of a rule of its own.
    def allowed_series(sel)
      by_rule = if sel['spells_of']
        allowed_series(Creatures::Advancement.look_up_class(sel['spells_of'])['spell_selection'])
      else
        Abilities.list(type: 'spell').filter_map do |sp|
          next if sp['status'].to_s == 'draft'
          sp['name'] if in_pool?(sel, sp)
        end
      end
      (by_rule + Array(sel['extra_spells']).map(&:to_s) - Array(sel['excluded_spells']).map(&:to_s))
        .uniq.select { |n| Abilities.catalog.ability?(n) }
        .select { |n| sel['advanced'] || version_entry(n)[:list].any? { |v| !v[:advanced] } }
    end

    # Series an Attuned Caster's Class knows without a pick. `advanced` is not
    # read: the Class knows every spell of its Skill (creatures_advancement.yaml).
    def attuned_series(sel)
      Abilities.list(type: 'spell').filter_map do |sp|
        sp['name'] if sp['status'].to_s != 'draft' && in_pool?(sel, sp)
      end
    end

    # The Skills whose spells a Prepared Caster studies: `skill`, one key or
    # a list. A bare Set Skill key (`craft_`) is every Skill of its set.
    def study_skills(sel) = Array(sel['skill'] || 'arcana').map(&:to_s)

    def in_pool?(sel, spell)
      skills = Array(spell['skills']).map(&:to_s)
      if lower_versions_needed?(sel)
        return false unless study_skills(sel).any? { |k| skills.any? { |s| k.end_with?('_') ? s.start_with?(k) : s == k } }
        schools = Array(sel['schools']).map(&:to_s)
        schools.include?('any') || schools.include?(spell['school'].to_s) ||
          Array(sel['subschools']).map(&:to_s).include?(spell['subschool'].to_s)
      else
        filters = Array(sel['filter']).map(&:to_s)
        filters.empty? || filters.include?('any') || skills.any? { |s| filters.any? { |f| s.start_with?(f) } }
      end
    end

    # Every version of a series in Tier order: [{ name:, tier:, axis:, advanced: }].
    # An aspect series lists each differently named aspect at its one Tier;
    # aspects sharing a name (on an object, or as an area) are one version.
    def versions(series)
      version_entry(series)[:list].map { |v| own_copy(v) }
    end

    # A series' versions are read from the Abilities catalog once and kept
    # until it is loaded again (docs/project/server_performance.md → Rules
    # files): { list: versions, norms: their names as `norm` writes them }.
    # Both are frozen; what leaves this module is a copy (`own_copy`).
    def version_entry(series)
      catalog = Abilities.catalog
      kept = @version_entries
      kept = @version_entries = { catalog: catalog, series: {} } unless kept && kept[:catalog].equal?(catalog)
      kept[:series][series] || begin
        list  = read_versions(series)
        entry = { list: list, norms: list.map { |v| norm(v[:name]).freeze }.freeze }.freeze
        kept[:series][series] = entry if catalog.ability?(series) # an unknown name is not worth keeping
        entry
      end
    end

    def read_versions(series)
      Array.new(Abilities.catalog.variant_count(series)) do |i|
        v = Abilities.lookup(series, axis_index: i) or next
        { name: v['name'].to_s.dup.freeze, tier: v['tier'].to_i, axis: i, advanced: v['advanced'] == true }.freeze
      end.compact.uniq { |v| v[:name] }.freeze
    end

    def own_copy(version)
      version.merge(name: version[:name].dup)
    end

    # The versions the Class can buy at this level and Tier: no advanced
    # version unless the Class learns them, none above its Tier limit.
    def buyable_versions(sel, series, level:, tier:)
      cap = max_tier(sel, level: level, tier: tier)
      version_entry(series)[:list].select { |v| v[:tier] <= cap && (sel['advanced'] || !v[:advanced]) }
                                  .map { |v| own_copy(v) }
    end

    # The versions of the series the Class will learn later: above the Tier
    # it may buy now, and of a kind it learns (no advanced version when it
    # learns none). Each with the class level it opens at.
    def later_versions(sel, series, level:, tier:, char_level: level)
      cap = max_tier(sel, level: level, tier: tier)
      version_entry(series)[:list].select { |v| v[:tier] > cap && (sel['advanced'] || !v[:advanced]) }.map do |v|
        own_copy(v).merge(unlock_level: unlock_level(sel, v[:tier], level: level, char_level: char_level))
      end
    end

    # The first class level at which a version of `version_tier` can be
    # bought, taking every further level in this Class. nil past level 60.
    def unlock_level(sel, version_tier, level:, char_level: level)
      breakpoints = Array(Creatures::Advancement.breakpoints['player_character'])
      ((level.to_i + 1)..(level.to_i + 60)).find do |l|
        at = char_level.to_i + l - level.to_i
        t = breakpoints.each_with_index.select { |bp, _| bp <= at }.map(&:last).max.to_i
        max_tier(sel, level: l, tier: t) >= version_tier
      end
    end

    # Every later version of every series the Class may buy, priced.
    def later_offer(sel, level:, tier:, char_level: level)
      allowed_series(sel).flat_map do |series|
        later_versions(sel, series, level: level, tier: tier, char_level: char_level)
          .map { |v| v.merge(series: series, cost: cost(sel, v[:tier])) }
      end.sort_by { |v| [v[:tier], v[:name]] }
    end

    # Map a picked name (display name or snake_case key) to
    # { series:, name:, tier:, axis:, advanced: }, or nil for an unknown spell.
    def locate(pick, allowed)
      key = norm(pick)
      allowed.each do |series|
        entry = version_entry(series)
        at = entry[:norms].index(key)
        return own_copy(entry[:list][at]).merge(series: series) if at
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

    # What a Class may change about its picks now (creatures_design.md → Study
    # Spells): { free:, forget: [...], learn: [...] }, each entry
    # { name:, tier:, series:, cost: } and, in `learn`, `replaces:`; both
    # lists run by Tier, then name.
    # A Prepared Caster (Arcane Study) may forget a version no other held
    # version needs, and learn one whose lower versions are all held. A
    # Spontaneous Caster (points) forgets nothing: it buys a version outright,
    # or in place of a lower version of the same spell at the difference.
    # `learn` leaves out what the points cannot cover.
    def study_options(sel, picks, level:, tier:, int: 0)
      chk  = check(sel, picks, level: level, tier: tier)
      held = chk[:picks]
      have = held.map { |f| norm(f[:name]) }
      free = budget(sel, level: level, int: int) - chk[:spent]
      buyable = allowed_series(sel).flat_map do |series|
        buyable_versions(sel, series, level: level, tier: tier).map { |v| v.merge(series: series) }
      end.reject { |v| have.include?(norm(v[:name])) }
      if lower_versions_needed?(sel)
        forget = held.reject { |f| held.any? { |o| o[:series] == f[:series] && o[:tier] > f[:tier] } }
        learn  = buyable.select { |v| lower_versions(v).all? { |l| have.include?(norm(l[:name])) } }
                        .map { |v| priced(sel, v) }
        # The day's forgotten version frees its points first, unless the new
        # version needs it.
        learn.select! do |v|
          freed = forget.reject { |f| f[:series] == v[:series] && f[:tier] < v[:tier] }
                        .map { |f| cost(sel, f[:tier]) }.max.to_i
          v[:cost] <= free + freed
        end
      else
        forget = []
        learn  = buyable.flat_map do |v|
          lower = held.select { |f| f[:series] == v[:series] && f[:tier] < v[:tier] }
          [priced(sel, v)] + lower.map { |f| priced(sel, v, f) }
        end.select { |v| v[:cost] <= free }
      end
      { free: free,
        forget: forget.map { |f| priced(sel, f) }.sort_by { |f| [f[:tier], f[:name]] },
        learn: learn.sort_by { |v| [v[:tier], v[:name], v[:replaces].to_s] } }
    end

    # Every version the level could buy, on one screen (docs/project/level_up.md):
    # what study_options offers, not yet narrowed to what is affordable or to
    # versions whose lower ones are held — buying them lowest Tier first checks
    # that. { free:, learn: [{ name:, tier:, series:, cost:, replaces: }] }.
    def study_offer(sel, picks, level:, tier:, int: 0, char_level: nil)
      chk  = check(sel, picks, level: level, tier: tier)
      held = chk[:picks]
      have = held.map { |f| norm(f[:name]) }
      buyable = allowed_series(sel).flat_map do |series|
        buyable_versions(sel, series, level: level, tier: tier).map { |v| v.merge(series: series) }
      end.reject { |v| have.include?(norm(v[:name])) }
      needed = required(sel).map { |n| norm(n) }
      learn = buyable.flat_map do |v|
        v = v.merge(required: true) if needed.include?(norm(v[:name]))
        next [priced(sel, v)] if lower_versions_needed?(sel)

        lower = held.select { |f| f[:series] == v[:series] && f[:tier] < v[:tier] }
        [priced(sel, v)] + lower.map { |f| priced(sel, v, f) }
      end
      { free: budget(sel, level: level, int: int) - chk[:spent],
        learn: learn.sort_by { |v| [v[:tier], v[:name], v[:replaces].to_s] },
        later: later_offer(sel, level: level, tier: tier, char_level: char_level || level) }
    end

    # The versions the Class must buy (`required_spells`: an Arcane Trickster's Mage Hand).
    def required(sel) = Array(sel['required_spells']).map(&:to_s)

    # A version with what it costs: outright, or in place of `replaces`.
    def priced(sel, version, replaces = nil)
      version.merge(cost: cost(sel, version[:tier]) - (replaces ? cost(sel, replaces[:tier]) : 0),
                    replaces: replaces && replaces[:name])
    end

    def lower_versions(version)
      versions(version[:series]).select { |v| v[:tier] < version[:tier] }
    end

    # One change to a list of picks: a Prepared Caster's day of study (forget
    # one version and/or learn one), or a Spontaneous Caster's purchase (learn
    # one version, optionally in place of a lower one — `replace`). Returns
    # [new_picks, nil], or [nil, reason] with the picks left alone.
    def study(sel, picks, level:, tier:, int: 0, forget: nil, learn: nil, replace: nil)
      forget, learn, replace = [forget, learn, replace].map { |n| n.to_s.strip.empty? ? nil : norm(n) }
      prepared = lower_versions_needed?(sel)
      return [nil, 'Only a Prepared Caster forgets a spell.'] if forget && !prepared
      return [nil, 'Only a Spontaneous Caster replaces a version.'] if replace && prepared
      return [nil, 'Nothing was chosen.'] unless learn || forget

      allowed = allowed_series(sel)
      held    = check(sel, picks)[:picks].to_h { |f| [norm(f[:name]), f] }
      drop    = forget || replace
      gone    = drop && held[drop]
      return [nil, "#{display(drop, allowed)} is not known."] if drop && !gone
      if forget
        needs = held.values.select { |o| o[:series] == gone[:series] && o[:tier] > gone[:tier] }.map { |o| o[:name] }
        return [nil, "#{gone[:name]} cannot be forgotten: #{needs.join(', ')} needs it."] unless needs.empty?
      end

      new = nil
      if learn
        new = locate(learn, allowed)
        return [nil, "#{display(learn, allowed)} is already known."] if new && held.key?(norm(new[:name]))
        unless new && new[:tier] <= max_tier(sel, level: level, tier: tier) && (sel['advanced'] || !new[:advanced])
          return [nil, "#{display(learn, allowed)} cannot be learned."]
        end
        if replace && !(gone[:series] == new[:series] && gone[:tier] < new[:tier])
          return [nil, "#{new[:name]} is not a higher version of #{gone[:name]}."]
        end
        if prepared
          missing = lower_versions(new).map { |l| l[:name] }.reject { |n| norm(n) != forget && held.key?(norm(n)) }
          return [nil, "#{new[:name]} needs #{missing.join(', ')}."] unless missing.empty?
        end
        spent = held.values.sum { |f| cost(sel, f[:tier]) } - (gone ? cost(sel, gone[:tier]) : 0) + cost(sel, new[:tier])
        over  = spent - budget(sel, level: level, int: int)
        return [nil, "#{new[:name]} costs #{over} more than there is left."] if over.positive?
      end

      kept = Array(picks).map(&:to_s).reject { |p| drop && (l = locate(p, allowed)) && norm(l[:name]) == drop }
      [kept + (new ? [norm(new[:name])] : []), nil]
    end

    def display(key, allowed)
      (locate(key, allowed) || {})[:name] || key.to_s.split('_').map(&:capitalize).join(' ')
    end

    def norm(name)
      name.to_s.strip.downcase.tr(' ', '_')
    end
  end
end
