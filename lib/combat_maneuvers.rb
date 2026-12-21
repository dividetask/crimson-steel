require 'yaml'
require_relative 'dice_resolution'
require_relative 'equipment/equip_rules'

# Bull Rush, Steal and Disarm (docs/common/combat_maneuvers/combat_maneuvers_design.md):
# an Opposed Skill Check against an adjacent target, the attacker's Roll first.
module CombatManeuvers
  PATH = File.expand_path('../docs/common/combat_maneuvers/combat_maneuvers_config.yaml', __dir__)

  KINDS = %w[bull_rush steal disarm].freeze
  DEFENSE_SKILL = 'athletics'.freeze
  HANDS = 2

  module_function

  def config = (@config ||= YAML.safe_load_file(PATH) || {})
  def reset! = (@config = nil)

  def reach               = Integer(config['Maneuver Reach'] || 5)
  def push_distance       = Integer(config['Bull Rush Push Distance'] || 5)
  def charge_distance     = Integer(config['Bull Rush Charge Distance'] || 10)
  def charge_bonus_step   = Integer(config['Bull Rush Charge Bonus'] || 1)

  def skill(kind) = kind.to_s == 'steal' ? 'larceny' : 'athletics'

  def adjacent?(feet) = feet.to_f <= reach

  def charge_bonus(feet_charged) = (feet_charged.to_i / charge_distance) * charge_bonus_step

  # The Maneuver's own Circumstance modifier on the attacker's check: only a
  # Bull Rush's charge has one.
  def circumstance(kind, feet_charged: 0) = kind.to_s == 'bull_rush' ? charge_bonus(feet_charged) : 0

  # Degree of Success: the attacker's DoIS less the target's; the Maneuver is
  # the attacker's Check.
  def degree(attacker_dois, target_dois) = attacker_dois.to_i - target_dois.to_i
  def success?(attacker_dois, target_dois) = DiceResolution.success?(degree(attacker_dois, target_dois))

  # A Steal's Critical lets the attacker catch the item in a free hand.
  def critical?(aces, attacker_dois, target_dois)
    DiceResolution.critical?(ace_count: aces, degree_of_success: degree(attacker_dois, target_dois))
  end

  def can_catch?(aces, attacker_dois, target_dois, attacker_inventory, catalog)
    critical?(aces, attacker_dois, target_dois) && free_hand?(attacker_inventory, catalog)
  end

  def bull_rush_feet(success, aces) = success ? push_distance * (1 + aces.to_i) : 0

  # Hands the equipped Stacks fill: a two-handed weapon both, a held weapon or
  # Shield one, a `hands` Item one. Natural weapons none.
  def hands_used(inventory, catalog)
    inventory.select(&:equipped).sum do |s|
      case EquipRules.kind_of(s.item_type, catalog)
      when :two_handed then 2
      when :held then 1
      when :slot then %w[shield hands].include?(EquipRules.slot_of(s.item_type, catalog)) ? 1 : 0
      else 0
      end
    end
  end

  def free_hand?(inventory, catalog) = hands_used(inventory, catalog) < HANDS

  # What the target holds and a Disarm or Steal can take: equipped weapons,
  # Shields and `hands` Items, never worn ones. [index, stack] pairs.
  def held_items(inventory, catalog)
    inventory.each_with_index.select do |s, _|
      next false unless s.equipped
      case EquipRules.kind_of(s.item_type, catalog)
      when :two_handed, :held then true
      when :slot then %w[shield hands].include?(EquipRules.slot_of(s.item_type, catalog))
      else false
      end
    end
  end

  # Why the Maneuver cannot be attempted, or nil.
  def blocked_reason(kind, feet:, attacker_inventory: nil, catalog: nil, target_inventory: nil)
    return "unknown maneuver #{kind}" unless KINDS.include?(kind.to_s)
    return "target is #{feet.to_i} ft away (reach #{reach} ft)" unless adjacent?(feet)
    if %w[steal disarm].include?(kind.to_s) && target_inventory && catalog && held_items(target_inventory, catalog).empty?
      return 'target holds nothing'
    end
    nil
  end

  # The square +feet+ further from +from+ along the line through +to+, in the
  # map's own units (+feet_per_unit+). The target moves directly away.
  def push_position(from, to, feet, feet_per_unit: 1.0)
    dx = to[0].to_f - from[0].to_f
    dy = to[1].to_f - from[1].to_f
    len = Math.hypot(dx, dy)
    return to if feet.to_i <= 0 || len.zero?
    step = feet.to_f / feet_per_unit
    [to[0] + dx / len * step, to[1] + dy / len * step]
  end
end
