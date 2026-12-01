require 'yaml'
require_relative 'formula'
require_relative 'advancement'

module Creatures
  # Spell Loadouts (spell_loadouts.yaml): named, weighted spell pools a
  # template names in `spell_loadout`. Rolled once at spawn into the caster
  # Class's `choices.spellcasting`, within that Class's spell_selection
  # budget (see creatures_design.md → Spell Loadout).
  module SpellLoadouts
    PATH = File.expand_path('../../docs/common/creatures/spell_loadouts.yaml', __dir__)
    PICK_MODES = %w[points count tiered_count].freeze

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
