module Equipment
  # What a named Item does beyond its Type: equipment_config.yaml → Named Items,
  # by the Stack's own name (equipment_design.md → Named Items).
  module NamedItems
    module_function

    def effects_of(stack)
      Equipment.catalog.named_items[stack.name_override.to_s] || {}
    end

    # [stack, effects] of each named Item +creature_id+ carries and can use:
    # none while its magic is suppressed, or above its bearer's Tier.
    def carried(creature_id)
      owner = "creature:#{creature_id}"
      return [] if Equipment.magic_suppressed?(owner)
      Equipment.instance.inventory_in_effect(owner).reject(&:inert)
               .map { |s| [s, effects_of(s)] }
               .select { |s, e| e.any? && s.quantity.to_i.positive? }
    end

    # The first equipped Item with the effect +key+, as [name, value], or nil.
    def equipped(creature_id, key)
      found = carried(creature_id).find { |s, e| s.equipped && e[key] } or return nil
      [found[0].name_override.to_s, found[1][key]]
    end

    # The Bonus/Penalty entry a boast adds to +creature+'s check of +skill+, or
    # nil. Only the DM may see it.
    def boast(creature, skill)
      name, fx = equipped(creature.id, 'boast')
      return nil unless fx && fx['skills'].include?(skill.to_s)
      [name, ((creature.tier.to_i.zero? ? Creatures::Config.tier_zero_value : creature.tier) * fx['per_tier'].to_i).floor]
    end
  end
end
