require 'yaml'

module Creatures
  # Loads `creatures_config.yaml`. Project-wide knobs (Attributes
  # vocabulary, Tier list, per-Tier Inherent Bonuses, advancement
  # rates, etc.).
  module Config
    DEFAULT_PATH = File.expand_path(
      '../../docs/common/creatures/creatures_config.yaml', __dir__
    )

    module_function

    def data
      @data ||= YAML.safe_load_file(DEFAULT_PATH) || {}
    end

    def attributes
      data['Attributes'] || %w[str dex con int wis cha]
    end

    def attribute_keys
      attributes.map(&:to_sym)
    end

    def tiers
      data['Tiers'] || [0, 1, 2, 3, 4, 5]
    end

    def proficiency_advancement_rates
      data['Proficiency Advancement Rates'] || {}
    end

    def skill_pick_formula
      data['Skill Pick Formula']
    end

    # Skills the first level in a further Class trains (Level Up).
    def multiclass_skill_pick_formula
      data['Multiclass Skill Pick Formula'] || skill_pick_formula
    end

    # Tier 0 counts as this in every formula that multiplies by Tier.
    def tier_zero_value = Float(data['Tier Zero Value'] || 0.5)

    # The Tier as a formula multiplier: Tier 0 becomes Tier Zero Value.
    def tier_multiplier(tier)
      t = tier.to_i
      t.zero? ? tier_zero_value : t
    end

    def default_base_speed         = Integer(data['Default Base Speed'] || 30)
    def minimum_attribute_score    = Integer(data['Minimum Attribute Score'] || 1)
    def maximum_attribute_score    = Integer(data['Maximum Attribute Score'] || 40)
    def deity_channel_divinity_level = Integer(data['Deity Channel Divinity Level'] || 4)
    def creation_level             = Integer(data['Creation Level'] || 1)
    def maximum_level              = Integer(data['Maximum Level'] || 20)

    def archetype_level
      Integer(data['Archetype Level'] || 3)
    end

    def archetype_required_count
      Integer(data['Archetype Required Count'] || 1)
    end

    def tier_minimum_inherent_bonus
      data['Tier Minimum Inherent Bonus'] || [0, 1, 2, 3, 4, 5]
    end

    def tier_inherent_chosen_bonus_count
      data['Tier Inherent Chosen Bonus Count'] || [0, 0, 2, 2, 2, 2]
    end

    def per_tier_inherent_chosen_bonus_amount
      data['Per-Tier Inherent Chosen Bonus Amount'] || 2
    end
    
    # The Chosen Bonus each attribute has from a Tier Attribute Advancement
    # list at a Tier (creatures_design.md → Effective Attribute, step 4). The
    # list is cut into each Tier's picks; an attribute's first pick at a Tier
    # adds the full amount, each further pick at that Tier the amount divided
    # by the Repeated Chosen Bonus Divisor.
    def chosen_bonuses(list, tier)
      amount  = per_tier_inherent_chosen_bonus_amount
      again   = amount / Integer(data['Repeated Chosen Bonus Divisor'] || 2)
      chosen  = Hash.new(0)
      offset  = 0
      (0..tier.to_i).each do |t|
        take = tier_inherent_chosen_bonus_count[t] || 0
        (list[offset, take] || []).map(&:to_sym).tally.each { |attr, n| chosen[attr] += amount + (n - 1) * again }
        offset += take
      end
      chosen
    end

    def reset!
      @data = nil
    end
  end
end
