require_relative 'config'
require_relative 'advancement'
require_relative 'spell_points'

module Creatures
  # One Class Level gained (creatures_design.md → Level Up): what the level
  # would bring, and the change itself.
  module LevelUp
    module_function

    # What a level in each of the Creature's leveling Classes would bring now:
    #   [{ class_key:, level:, tier:, new_tier:, tier_by_level:, gains: [ability names],
    #      tier_picks:, purchases: nil | { free:, learn: [...] } }]
    # `tier_by_level` is the Tier the level would reach were none set by hand
    # (nil without a Tier Override).
    def options(rec)
      now  = Accessor.new(rec)
      have = now.granted_abilities.map { |g| g[:name] }
      now.leveling_classes.keys.map do |key|
        up    = raised(rec, key)
        after = Accessor.new(up)
        { class_key: key.to_s, level: rec[:classes][key][:level], tier: now.tier, new_tier: after.tier,
          tier_by_level: (Accessor.new(up.merge(tier: nil)).tier if rec[:tier]),
          gains: after.granted_abilities.map { |g| g[:name] } - have,
          tier_picks: tier_picks_owed(rec, after.tier),
          purchases: purchases(after, key) }
      end
    end

    # Raise the Class by one level, with the picks the level asks for.
    # `purchases` is a list of { learn:, replace: } (Study Spells), bought in
    # order. Returns nil once applied, or the reason it was refused — the
    # record is then left as it was.
    def apply(rec, class_key, tier_picks: [], purchases: [])
      key   = class_key.to_s
      entry = rec[:classes][key]
      return "#{rec[:name]} has no levels in #{label(key)}." unless entry && !entry[:borrowed]

      after_rec = raised(rec, key)
      owed  = tier_picks_owed(rec, Accessor.new(after_rec).tier)
      picks = Array(tier_picks).map { |a| a.to_s.strip }.reject(&:empty?)
      unknown = picks.find { |a| !Config.attribute_keys.include?(a.to_sym) }
      return "Unknown attribute #{unknown}." if unknown
      unless picks.length == owed
        return owed.zero? ? 'No attribute bonus is owed.' : "Choose #{owed} attribute#{'s' unless owed == 1} to raise."
      end
      after_rec[:tier_attribute_advancement] += picks.map(&:to_sym)

      buys   = Array(purchases).reject { |p| p[:learn].to_s.strip.empty? }
      spells = entry[:choices]['spellcasting']
      unless buys.empty?
        sel = points_selection(key) or return "#{label(key)} buys no spell versions when it levels up."
        after = Accessor.new(after_rec)
        buys.each do |p|
          spells, reason = SpellPoints.study(sel, spells, level: entry[:level] + 1, tier: after.tier,
                                             int: after.attribute_value(:int), learn: p[:learn], replace: p[:replace])
          return reason if reason
        end
      end

      entry[:level] += 1
      rec[:tier_attribute_advancement] += picks.map(&:to_sym)
      entry[:choices] = entry[:choices].merge('spellcasting' => spells) unless buys.empty?
      nil
    end

    # Chosen bonuses the Tier grants that the Creature's list does not hold yet.
    def tier_picks_owed(rec, tier)
      counts = Config.tier_inherent_chosen_bonus_count
      [(2..tier).sum { |t| counts[t].to_i } - rec[:tier_attribute_advancement].length, 0].max
    end

    # A Spontaneous Caster's points at the new level and what they buy, or nil
    # for any other Class.
    def purchases(after, key)
      sel = points_selection(key) or return nil
      entry = after.record[:classes][key]
      SpellPoints.study_options(sel, entry[:choices]['spellcasting'], level: entry[:level], tier: after.tier,
                                int: after.attribute_value(:int)).slice(:free, :learn)
    end

    def points_selection(key)
      sel = (Advancement.look_up_class(key) || {})['spell_selection']
      sel if sel.is_a?(Hash) && sel['mode'].to_s == 'points'
    end

    # A copy of the record with one more level in the Class.
    def raised(rec, key)
      copy = Marshal.load(Marshal.dump(rec))
      copy[:classes][key][:level] += 1
      copy
    end

    def label(key)
      key.to_s.split('_').map(&:capitalize).join(' ')
    end
  end
end
