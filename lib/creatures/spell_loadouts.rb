require 'yaml'
require_relative '../abilities'
require_relative 'advancement'
require_relative 'deities'
require_relative 'spell_points'

module Creatures
  # Spell Loadouts (spell_loadouts.yaml): named, weighted spell pools a
  # template names in `spell_loadout`. Rolled once at spawn into the caster
  # Class Entry's choices, under the same rules a player picks by — Study
  # Spells for a Class that buys versions with points, the deity / domain /
  # series picks for a Cleric. See creatures_design.md → Roll Spell Loadout.
  module SpellLoadouts
    PATH = File.expand_path('../../docs/common/creatures/spell_loadouts.yaml', __dir__)

    module_function

    def all
      @all ||= (File.exist?(PATH) && YAML.safe_load_file(PATH)) || {}
    end

    def reset!
      @all = nil
    end

    def known?(id) = all.key?(id.to_s)

    # The record's first Class Entry a loadout can fill, as
    # [class_key, entry, spell_selection].
    def caster_class(classes)
      (classes || {}).each do |key, entry|
        sel = (Advancement.look_up_class(key) || {})['spell_selection']
        return [key, entry, sel] if SpellPoints.mode?(sel) || (sel && sel['mode'].to_s == 'domain')
      end
      nil
    end

    # Fill the caster Class Entry's choices from the loadout. `int` is the
    # spawn's Effective Intelligence (an Arcane Study budget reads it).
    # Returns the new choices map.
    def roll(loadout_id, choices:, sel:, level:, tier:, int: 0, rng: Random.new)
      spec = all[loadout_id.to_s] or raise ArgumentError, "unknown spell_loadout #{loadout_id.inspect}"
      choices = (choices || {}).dup
      return roll_cleric(spec, choices, sel, rng) if sel['mode'].to_s == 'domain'

      choices.merge('spellcasting' => roll_points(spec, choices['spellcasting'], sel, level: level, tier: tier, int: int, rng: rng))
    end

    # { series:, top:, only:, weight: } per loadout entry. A series (a bare
    # name, or `series:`) stands for every version of it; `spell:` names one
    # version, and stands for it and the lower versions under it.
    def entries(list, allowed)
      Array(list).filter_map do |e|
        e = { (allowed.any? { |s| SpellPoints.norm(s) == SpellPoints.norm(e) } ? 'series' : 'spell') => e } if e.is_a?(String)
        weight = (e['weight'] || 1).to_f
        if e['series']
          series = allowed.find { |s| SpellPoints.norm(s) == SpellPoints.norm(e['series']) }
          next series && { series: series, top: nil, only: nil, weight: weight }
        end
        v = SpellPoints.locate(e['spell'], allowed) or next
        { series: v[:series], top: v[:tier], only: v[:name], weight: weight }
      end
    end

    # Buys for one Class Entry. The picks it starts from are read once
    # (SpellPoints.check); each purchase after that is worked out here, by
    # the rules of Study Spells, so a long pool does not re-read the catalog
    # for every draw.
    class Purse
      attr_reader :picks

      def initialize(sel, picks, level:, tier:, int:)
        @sel   = sel
        @picks = Array(picks).map(&:to_s)
        chk    = SpellPoints.check(sel, @picks)
        @held  = chk[:picks].map { |f| f.slice(:series, :name, :tier) }
        @free  = SpellPoints.budget(sel, level: level, int: int) - chk[:spent]
        @buyable = Hash.new { |h, series| h[series] = SpellPoints.buyable_versions(sel, series, level: level, tier: tier) }
        @all     = Hash.new { |h, series| h[series] = SpellPoints.versions(series) }
      end

      # The highest version the entry covers, above any version of the
      # series already held, that the points left can pay for — with the
      # lower versions a Prepared Caster needs, or in place of a Spontaneous
      # Caster's lower version. { learn: [lowest first], replace:, cost: } or nil.
      def plan(entry, rng: nil)
        held  = @held.select { |f| f[:series] == entry[:series] }
        have  = held.map { |f| f[:name] }
        above = held.map { |f| f[:tier] }.max || -1
        versions = @buyable[entry[:series]].select do |v|
          v[:tier] > above && (entry[:top].nil? || v[:tier] < entry[:top] || v[:name] == entry[:only])
        end
        # An aspect series holds several versions at one Tier: any one of them.
        versions = versions.shuffle(random: rng) if rng
        versions.sort_by { |v| -v[:tier] }.each do |v|
          if SpellPoints.lower_versions_needed?(@sel)
            lower = @all[entry[:series]].select { |x| x[:tier] < v[:tier] && !have.include?(x[:name]) }
            next unless lower.all? { |x| @buyable[entry[:series]].any? { |b| b[:name] == x[:name] } }
            learn = lower.sort_by { |x| x[:tier] } + [v]
            cost  = learn.sum { |x| SpellPoints.cost(@sel, x[:tier]) }
            return { learn: learn, replace: nil, cost: cost } if cost <= @free
          else
            old  = held.max_by { |f| f[:tier] }
            cost = SpellPoints.cost(@sel, v[:tier]) - (old ? SpellPoints.cost(@sel, old[:tier]) : 0)
            return { learn: [v], replace: old, cost: cost } if cost <= @free
          end
        end
        nil
      end

      def buy(entry, rng)
        p = plan(entry, rng: rng) or return false
        if (old = p[:replace])
          @held.delete(old)
          @picks.reject! { |k| SpellPoints.norm(k) == SpellPoints.norm(old[:name]) }
        end
        p[:learn].each do |v|
          @held << { series: entry[:series], name: v[:name], tier: v[:tier] }
          @picks << SpellPoints.norm(v[:name])
        end
        @free -= p[:cost]
        true
      end
    end

    def roll_points(spec, picks, sel, level:, tier:, int:, rng:)
      allowed = SpellPoints.allowed_series(sel)
      purse   = Purse.new(sel, picks, level: level, tier: tier, int: int)
      entries(spec['always'], allowed).each { |e| purse.buy(e, rng) }
      pool = entries(spec['from'], allowed)
      loop do
        pool = pool.select { |e| purse.plan(e) }
        break if pool.empty?
        purse.buy(weighted(pool, rng), rng)
      end
      purse.picks
    end

    # A Cleric keeps the deity and domains it already has (a class_table row
    # may give them), else rolls the loadout's `deity` list, then its
    # `domains`, then any domain open to the deity. Series: `always`, the
    # weighted `from`, then any other candidate, up to the Class's picks.
    def roll_cleric(spec, choices, sel, rng)
      deities = Array(spec['deity']).select { |d| Deities.deities.key?(d) }
      deities = Deities.deities.keys if deities.empty?
      deity = choices['deity'].to_s.empty? ? deities[rng.rand(deities.size)] : choices['deity']
      open  = Deities.domains.keys - Array((Deities.deities[deity.to_s] || {})['anathema'])
      want  = [(sel['domains'] || 2).to_i, open.size].min
      doms  = (Array(choices['domains']) & open).first(want)
      [Array(spec['domains']) & open, open].each do |from|
        from = from - doms
        doms << from.delete_at(rng.rand(from.size)) while doms.size < want && !from.empty?
      end

      allowed = Deities.candidate_series(nil, doms)
      count   = [(sel['series_picks'] || 8).to_i, allowed.size].min
      series  = Array(choices['spellcasting']).map(&:to_s).select { |s| allowed.include?(s) }.uniq.first(count)
      named   = lambda do |list|
        Array(list).filter_map do |e|
          e = { 'series' => e } if e.is_a?(String)
          name = allowed.find { |s| SpellPoints.norm(s) == SpellPoints.norm(e['series'] || e['spell']) }
          name && { series: name, weight: (e['weight'] || 1).to_f }
        end
      end
      named.call(spec['always']).each { |e| series << e[:series] if series.size < count && !series.include?(e[:series]) }
      [named.call(spec['from']), allowed.map { |s| { series: s, weight: 1.0 } }].each do |pool|
        pool = pool.reject { |e| series.include?(e[:series]) }
        while series.size < count && !pool.empty?
          pick = weighted(pool, rng)
          pool.delete(pick)
          series << pick[:series] unless series.include?(pick[:series])
        end
      end
      choices.merge('deity' => deity, 'domains' => doms, 'spellcasting' => series)
    end

    # Every spell a record's Class Entries picked, as names a Loot Table row
    # can gate on (`when: { spell: Fireball }`): each version's name and its
    # series.
    def known_names(record)
      picks = (record[:classes] || {}).values.flat_map { |e| Array((e[:choices] || {})['spellcasting']) }
      return [] if picks.empty?
      all_series = Abilities.list(type: 'spell').map { |sp| sp['name'] }
      picks.flat_map do |p|
        v = SpellPoints.locate(p, all_series)
        series_pick = all_series.find { |s| SpellPoints.norm(s) == SpellPoints.norm(p) }
        series_pick ? [series_pick] : (v ? [v[:name], v[:series]] : [])
      end.uniq
    end

    # What a template's loadout may give, by name: { always: [...], pool: [...] }.
    def summary(loadout_id)
      spec = all[loadout_id.to_s] or return { always: [], pool: [] }
      names = ->(list) { Array(list).map { |e| e.is_a?(Hash) ? (e['series'] || e['spell']).to_s : e.to_s } }
      { always: names.call(spec['always']), pool: names.call(spec['from']) }
    end

    def weighted(list, rng)
      r = rng.rand * list.sum { |s| s[:weight] }
      list.each { |s| return s if (r -= s[:weight]) <= 0 }
      list.last
    end
  end
end
