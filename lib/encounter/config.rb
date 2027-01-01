require 'yaml'

module Encounter
  # Loads the Encounter tunables from encounter_config.yaml. Title Case
  # keys are preserved verbatim (per project convention); typed
  # accessors wrap the raw values. Loaded once at boot.
  module Config
    PATH = File.expand_path(
      '../../docs/common/encounter/encounter_config.yaml', __dir__
    )

    module_function

    def data
      @data ||= (YAML.safe_load_file(PATH) || {})
    end

    def reset!
      @data = nil
    end

    # ---- Initiative ----
    def initiative_attribute = (data['Initiative Attribute'] || 'wis').to_sym
    def initiative_divisor   = Integer(data['Initiative Divisor'] || 2)

    # ---- Combat Pool ----
    def combat_pool_attribute = (data['Combat Pool Attribute'] || 'wis').to_sym
    def combat_pool_step      = Integer(data['Combat Pool Step'] || 5)
    def combat_pool_martial_multiplier = Integer(data['Combat Pool Martial Multiplier'] || 4)

    # Granted-Ability names that suppress Flatfooted (and Unaware).
    def flatfooted_suppressors = Array(data['Flatfooted Suppressors']).map(&:to_s)

    # Turns Per Round indexed by Tier. A Tier beyond the array is an
    # error (the caller must extend the config), not a clamp.
    def turns_per_round = (data['Turns Per Round'] || [1])

    def turns_for_tier(tier)
      arr = turns_per_round
      raise ArgumentError, "Tier #{tier} beyond Turns Per Round array (length #{arr.length})" if tier >= arr.length
      Integer(arr[tier])
    end

    # ---- Action economy ----
    def main_action_minimum     = Integer(data['Main Action Minimum'] || 4)
    def bonus_action_minimum    = Integer(data['Bonus Action Minimum'] || 2)
    def reaction_action_minimum = Integer(data['Reaction Action Minimum'] || 2)
    def free_action_minimum     = Integer(data['Free Action Minimum'] || 0)
    def main_actions_per_turn   = Integer(data['Main Actions Per Turn'] || 2)

    # Move (turn_action_stub.md → Move): a flat Combat Pool cost, no other effect.
    def move_cost               = Integer(data['Move Cost'] || 4)

    # Retarget (turn_action_stub.md → Active Spells → Retarget): a Main Action
    # that redirects an active persistent Spell (Spiritual Weapon / Shield of
    # Faith) to a new target for a flat Combat Pool cost.
    def retarget_cost           = Integer(data['Retarget Cost'] || 4)

    # Back A Turn (encounter_design.md): ended turns the DM can go back to.
    def turns_kept              = Integer(data['Turns Kept'] || 10)

    # Draw (encounter_design.md → Draw): Combat Pool dice to draw a ranged
    # weapon's ammunition, or a thrown weapon that is not in hand.
    def draw_cost               = Integer(data['Draw Cost'] || 1)
    def draw_weapon_action      = (data['Draw Weapon Action'] || 'main').to_s
    def sheathe_weapons_action  = (data['Sheathe Weapons Action'] || 'main').to_s

    # Break Free (encounter_design.md → Break Free): Successes its Athletics
    # check needs.
    def break_free_successes    = Integer(data['Break Free Successes'] || 2)

    # ---- Set-Value Spend ----
    def set_value_spend_ratio = Integer(data['Set Value Spend Ratio'] || 1)

    # ---- Falling damage ----
    def burning_damage_divisor      = Integer(data['Burning Damage Divisor'] || 10)
    def falling_damage_per_10_feet  = Integer(data['Falling Damage Per 10 Feet'] || 2)
    def falling_damage_threshold    = Integer(data['Falling Damage Threshold'] || 5)
    def falling_damage_bleed_constant = Integer(data['Falling Damage Bleed Constant'] || 0)
    def falling_damage_distance_step  = Integer(data['Falling Damage Distance Step'] || 10)

    # ---- Tier Mismatch ----
    # Inherent damage reduction a higher-Tier defender gets per Tier of the
    # gap (Tier 0 counts as 0.5; the product is floored). Applies to every
    # damaging effect — weapon attacks, spells, and abilities.
    def inherent_damage_reduction_per_tier = Integer(data['Inherent Damage Reduction Per Tier'] || 5)

    def burst_radius_feet        = Integer(data['Burst Radius Feet'] || 5)
    def sneak_attack_range_feet  = Integer(data['Sneak Attack Range Feet'] || 30)
    def rage_exhaustion_minutes  = Integer(data['Rage Exhaustion Minutes'] || 10)

    # ---- Damage Types ----
    def damage_types = (data['damage_types'] || {})
  end
end
