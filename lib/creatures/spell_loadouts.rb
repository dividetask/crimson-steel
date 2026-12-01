require 'yaml'
require_relative 'formula'
require_relative 'advancement'
require_relative 'deities'
require_relative 'spell_series'

module Creatures
  # Spell Loadouts (spell_loadouts.yaml): named, weighted spell pools a
  # template names in `spell_loadout`. Rolled once at spawn into the caster
  # Class's `choices.spellcasting`, within that Class's spell_selection
  # budget (see creatures_design.md → Spell Loadout).
  module SpellLoadouts
    PATH = File.expand_path('../../docs/common/creatures/spell_loadouts.yaml', __dir__)
    PICK_MODES = %w[points count tiered_count domain].freeze

    module_function

    def all
      @all ||= (File.exist?(PATH) && YAML.safe_load_file(PATH)) || {}
    end

    def reset!
      @all = nil
    end

    def known?(id) = all.key?(id.to_s)

    # The record's first Class that picks spells, as [key, entry, spell_selection].
    def caster_class(classes)
      Array(classes).each do |key, entry|
        sel = (Advancement.look_up_class(key) || {})['spell_selection']
        return [key, entry, sel] if sel && PICK_MODES.include?(sel['mode'])
      end
      nil
    end

    # Concrete spell names ({name:, tier:}) an entry stands for at Creature
    # Tier `tier`: a `series:` expands to every one of its Tiers up to `tier`;
    # a `spell:` (or a bare string) is one spell, kept when its Tier fits.
    def expand(entry, tier)
      require 'creature_sheet'
      entry = { 'spell' => entry } if entry.is_a?(String)
      if entry['series']
        e = Abilities.catalog.catalog[entry['series'].to_s] or return []
        CreatureSheet.spell_variants(entry['series'], e)
                     .reject { |_t, v, base, _i| e['tier'].is_a?(Array) && v == base }
                     .select { |t, *| t <= tier }
                     .map { |t, v, *| { name: v, tier: t } }
      else
        info = CreatureSheet.spell_info(entry['spell']) or return []
        info[:tier] <= tier ? [{ name: info[:name], tier: info[:tier] }] : []
      end
    end

    # Roll `loadout_id` for a Creature of Tier `tier` whose caster Class is at
    # `level` with spell_selection `sel`. Returns the picked spell names.
    def roll(loadout_id, sel:, level:, tier:, rng: Random.new)
      spec = all[loadout_id.to_s] or raise ArgumentError, "unknown spell_loadout #{loadout_id.inspect}"
      budget = Budget.new(sel, level)
      picked = []
      take = lambda do |s|
        next if picked.include?(s[:name]) || !budget.fits?(s[:tier])
        budget.spend(s[:tier])
        picked << s[:name]
      end
      Array(spec['always']).each { |e| expand(e, tier).each(&take) }

      pool = Array(spec['from']).flat_map do |e|
        w = (e.is_a?(Hash) && e['weight']) || 1
        expand(e, tier).map { |s| s.merge(weight: w.to_f) }
      end
      loop do
        open = pool.reject { |s| picked.include?(s[:name]) || !budget.fits?(s[:tier]) }
        break if open.empty?
        take.call(weighted(open, rng))
      end
      picked
    end

    # Cleric (spell_selection mode `domain`): keep any deity / domains the
    # spawn already has (e.g. from class_table), else roll them — the
    # loadout's `deity` list, then its `domains` (none anathema), filled
    # with random legal domains up to the Class's `domains`. Then pick
    # `series` spell series from common + chosen-domain series: `always`,
    # weighted `from`, then any other allowed series. Returns the new choices.
    def roll_cleric(loadout_id, choices:, sel:, rng: Random.new)
      spec = all[loadout_id.to_s] or raise ArgumentError, "unknown spell_loadout #{loadout_id.inspect}"
      out = (choices || {}).dup
      deities = Array(spec['deity']).then { |l| l.empty? ? Deities.deities.keys : l }
      out['deity'] ||= deities[rng.rand(deities.size)]
      anathema = Array((Deities.deities[out['deity']] || {})['anathema'])
      want = (sel['domains'] || 2).to_i
      doms = Array(out['domains']).reject { |d| anathema.include?(d) }.first(want)
      pick_from = lambda do |pool|
        pool = (pool - doms - anathema)
        doms << pool.delete_at(rng.rand(pool.size)) while doms.size < want && !pool.empty?
      end
      pick_from.call(Array(spec['domains']))
      pick_from.call(Deities.domains.keys.select { |d| !SpellSeries.domain_series(d).empty? })
      out['domains'] = doms

      allowed = (Array(sel['common']) + doms.flat_map { |d| SpellSeries.domain_series(d) }).uniq
      series_of = ->(e) { e = e['series'] || e['spell'] if e.is_a?(Hash); SpellSeries.series_of(e) || e.to_s }
      budget = sel['series'].to_i
      picked = []
      Array(spec['always']).map(&series_of).each { |sr| picked << sr if allowed.include?(sr) && !picked.include?(sr) && picked.size < budget }
      pool = Array(spec['from']).map { |e| { name: series_of.call(e), weight: ((e.is_a?(Hash) && e['weight']) || 1).to_f } }
      pool += allowed.map { |sr| { name: sr, weight: 0.001 } }
      while picked.size < budget
        open = pool.select { |x| allowed.include?(x[:name]) && !picked.include?(x[:name]) }
        break if open.empty?
        picked << weighted(open, rng)[:name]
      end
      out['spellcasting'] = picked
      out
    end

    def weighted(list, rng)
      r = rng.rand * list.sum { |s| s[:weight] }
      list.each { |s| return s if (r -= s[:weight]) <= 0 }
      list.last
    end

    # The Class's spell_selection budget at a given Class Level.
    class Budget
      def initialize(sel, level)
        @mode = sel['mode']
        case @mode
        when 'points'
          @left = Formula.eval(sel['budget'], level: level).floor
          @cost = sel['cost']
        when 'count'
          @left = Formula.eval(sel['budget'], level: level).floor
        when 'tiered_count'
          by_lv = sel['by_level'] || {}
          row_key = by_lv.keys.map(&:to_i).select { |l| l <= level }.max
          counts = row_key ? Array(by_lv[row_key.to_s] || by_lv[row_key]) : []
          @caps = Array(sel['tiers']).each_with_index.to_h { |t, i| [t.to_i, counts[i].to_i] }
        end
      end

      def cost(tier)
        return 1 unless @mode == 'points'
        Formula.eval(@cost, tier: tier.zero? ? 0.5 : tier).floor
      end

      def fits?(tier)
        @mode == 'tiered_count' ? @caps.fetch(tier, 0) > 0 : cost(tier) <= @left
      end

      def spend(tier)
        @mode == 'tiered_count' ? @caps[tier] -= 1 : @left -= cost(tier)
      end
    end
  end
end
