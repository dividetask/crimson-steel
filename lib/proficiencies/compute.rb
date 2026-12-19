require 'dice_resolution'
require_relative 'config'

module Proficiencies
  module Compute
    module_function

    def roll_inputs(key:, creature:, attribute_override: nil, extra_penalty: nil)
      b = breakdown(key: key, creature: creature, attribute_override: attribute_override, extra_penalty: extra_penalty)
      bonus_penalty = b[:bonus] + b[:penalty]
      modifier = bonus_penalty.zero? ? nil : ['Competency', bonus_penalty]
      out = { dice_cap: b[:dice_cap], competency_modifier: modifier }
      out[:focus] = b[:focus] if b[:focus].positive?
      skill_mods = skill_modifiers_for(creature, b[:key])
      out[:skill_modifiers] = skill_mods unless skill_mods.empty?
      out
    end

    # Every step behind roll_inputs, for showing the math: the winning Prowess
    # source's ranks and attribute, then the translation into dice and bonus.
    # `source_key` differs from `key` when the Substitution Ability's source
    # won. `penalty` (the Non-Proficiency Penalty, or 0) is kept apart from
    # `bonus` (the Prowess bonus plus Skill Focus); roll_inputs' Competency
    # Modifier is their sum. `penalty` is the worst Focus penalty (untrained,
    # or `extra_penalty`: [amount, source], a weapon wielded without
    # proficiency) plus the Circumstance penalty of Armor worn without
    # proficiency (Saving Throws too), named by `penalty_source`.
    def breakdown(key:, creature:, attribute_override: nil, extra_penalty: nil)
      key = key.to_s
      raise ArgumentError, "bare Set Skill key #{key.inspect}" if key.end_with?('_')

      entry = Proficiencies.look_up(key)
      if entry.nil? && attribute_override.nil?
        raise ArgumentError, "unknown key #{key.inspect} requires attribute_override"
      end

      driving_attr = (attribute_override || entry['attribute']).to_sym
      direct = direct_prowess(key, entry, driving_attr, creature)
      substituted = substituted_prowess(key, creature)
      used = substituted && substituted[:prowess] > direct[:prowess] ? substituted : direct

      dice_cap, bonus = DiceResolution.translate_prowess(used[:prowess])
      # Untrained and a weapon without proficiency are Focus penalties: only
      # the worst counts. Armor without proficiency is Circumstance and adds.
      focus_penalties = []
      focus_penalties << [Config.non_proficiency_penalty, 'Untrained'] if !used[:trained] && !key.end_with?('_save')
      focus_penalties << extra_penalty if extra_penalty
      worst = focus_penalties.select { |amount, _| amount.to_i.negative? }.min_by { |amount, _| amount.to_i }
      armor = armor_penalty(creature)
      parts = [worst, (armor.negative? ? [armor, 'Armor without proficiency'] : nil)].compact
      penalty = parts.sum { |amount, _| amount.to_i }
      source  = parts.empty? ? nil : parts.map(&:last).join(' + ')
      used.merge(key: key, dice_cap: dice_cap, bonus: bonus + skill_focus(creature, key),
                 prowess_bonus: bonus, focus: skill_focus(creature, key), penalty: penalty, penalty_source: source)
    end

    # Skill Focus (feats.yaml): +1 Focus for each time it is held for the Skill.
    def skill_focus(creature, key)
      return 0 unless defined?(::Feats) && creature.respond_to?(:record)
      ::Feats.skill_focus(creature, key)
    rescue StandardError
      0
    end

    def armor_penalty(creature)
      creature.respond_to?(:armor_penalty) ? creature.armor_penalty.to_i : 0
    rescue StandardError
      0
    end

    def skill_modifiers_for(creature, key)
      return [] unless creature.respond_to?(:skill_modifiers)
      Array(creature.skill_modifiers(key))
    rescue StandardError
      []
    end

    # What an attribute adds to Prowess. It is counted from the Attribute
    # Baseline, so an attribute at the Baseline adds nothing and a lower one
    # takes away: with the defaults, 10 gives 0, 15 gives +2 and 6 gives -2.
    def attribute_contribution(value)
      ((value - Config.attribute_baseline).to_f / Config.attribute_contribution_divisor).floor
    end

    def untrained_roll_inputs(attribute:, creature:)
      effective_ranks = floor_ability_ranks(creature)
      prowess = effective_ranks + attribute_contribution(creature.attribute_value(attribute))

      dice_cap, bonus_penalty = DiceResolution.translate_prowess(prowess)
      bonus_penalty += (effective_ranks.zero? ? Config.non_proficiency_penalty : 0) + armor_penalty(creature)
      modifier = bonus_penalty.zero? ? nil : ['Competency', bonus_penalty]
      { dice_cap: dice_cap, competency_modifier: modifier }
    end

    def direct_prowess(key, entry, driving_attr, creature)
      base_ranks  = creature.ranks_for(key)
      floor_ranks = floor_lift(key, entry, creature)
      prowess_parts(key, driving_attr, creature, ranks: [base_ranks, floor_ranks].max,
                                                 base_ranks: base_ranks, floor_ranks: floor_ranks)
    end

    # One Prowess source: its ranks plus the attribute's contribution.
    def prowess_parts(source_key, attr, creature, ranks:, base_ranks:, floor_ranks:)
      value   = creature.attribute_value(attr)
      contrib = attribute_contribution(value)
      { source_key: source_key, attribute: attr, attribute_value: value, attribute_contribution: contrib,
        base_ranks: base_ranks, floor_ranks: floor_ranks, ranks: ranks,
        prowess: ranks + contrib, trained: ranks.positive? }
    end

    def floor_lift(key, entry, creature)
      return 0 if entry.nil?
      return 0 if Config.restricted_skills.include?(key)
      floor_ability_ranks(creature)
    end

    def floor_ability_ranks(creature)
      ability = Config.floor_ability
      return 0 unless ability
      return 0 unless creature.has_ability(ability)
      (creature.level_for_ability(ability).to_f / Config.floor_ability_level_divisor).floor
    end

    def substituted_prowess(key, creature)
      ability = Config.substitution_ability
      return nil unless ability
      return nil unless creature.has_ability(ability)

      sources = substitution_sources(ability, creature).select do |src|
        Array(Config.substitution_map[src]).include?(key)
      end
      return nil if sources.empty?

      sources.map do |source_key|
        source_entry = Proficiencies.look_up(source_key)
        raise ArgumentError, "Substitution source #{source_key.inspect} has no catalog entry" \
          unless source_entry

        source_ranks = creature.ranks_for(source_key)
        prowess_parts(source_key, source_entry['attribute'].to_sym, creature,
                      ranks: source_ranks, base_ranks: source_ranks, floor_ranks: 0)
      end.max_by { |p| p[:prowess] }
    end

    # proficiencies_design.md → Substituted Prowess
    def substitution_sources(ability, creature)
      map = Config.substitution_map
      picks = creature.respond_to?(:ability_choices) ? Array(creature.ability_choices(ability)).map(&:to_s) : []
      chosen = picks.filter_map { |p| map.key?(p) ? p : map.keys.find { |k| k.end_with?("_#{p}") } }
      return chosen.uniq unless chosen.empty?

      best = map.keys.each_with_index
                .map { |src, i| [creature.ranks_for(src).to_i, -i, src] }
                .select { |ranks, _, _| ranks.positive? }.max
      best ? [best.last] : []
    end
  end

  module_function

  def compute(key:, creature:, attribute_override: nil)
    Compute.roll_inputs(key: key, creature: creature, attribute_override: attribute_override)
  end

  def list_skills
    Proficiencies.skills.dup
  end
end
