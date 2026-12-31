require_relative 'equipment'
require_relative 'creature_sheet'

# A Wand's charges (docs/common/equipment/equipment_design.md → Wand charges):
# the Mana it stores, counted in casts of its Spell.
module Wands
  module_function

  def wand?(stack, catalog = Equipment.catalog)
    defn = catalog.definition_of(stack.item_type) || {}
    return false unless defn['grants_spell']
    (defn['form'] || stack.item_type).to_s.downcase.include?('wand')
  end

  # The Spell's name at the Wand's Tier, and that Tier: a Wand of Recharge of
  # Tier 2 holds Basic Recharge. A Spell with no version there keeps its own.
  def spell(stack, catalog = Equipment.catalog)
    key  = (stack.stored_spell || (catalog.definition_of(stack.item_type) || {})['spell']).to_s
    tiers = (Abilities.catalog.ability(key) || {})['tier']
    own  = tiers.is_a?(Array) && tiers.include?(stack.tier)
    tier = own ? stack.tier : CreatureSheet.granted_spell_tier(key, stack.tier)
    { name: CreatureSheet.spell_variant_name(key, tier), tier: tier }
  end

  def charge_cost(stack, catalog = Equipment.catalog)
    table = Abilities.catalog.config.mana_cost_per_tier
    [table[spell(stack, catalog)[:tier]].to_i, 1].max
  end

  def max_charges(stack, catalog = Equipment.catalog)
    (stack.max_charges || catalog.default_wand_charges).to_i.clamp(0, catalog.maximum_wand_charges)
  end

  # A Wand nobody has recorded Mana for is full.
  def mana(stack, catalog = Equipment.catalog)
    full = max_charges(stack, catalog) * charge_cost(stack, catalog)
    stack.stored_mana.nil? ? full : stack.stored_mana.clamp(0, full)
  end

  def charges(stack, catalog = Equipment.catalog)
    mana(stack, catalog) / charge_cost(stack, catalog)
  end

  def view(stack, catalog = Equipment.catalog)
    cost = charge_cost(stack, catalog)
    held = mana(stack, catalog)
    { charges: held / cost, max: max_charges(stack, catalog), cost: cost, spare: held % cost,
      full: held >= max_charges(stack, catalog) * cost }
  end

  def text(stack, catalog = Equipment.catalog)
    v = view(stack, catalog)
    "#{v[:charges]} of #{v[:max]} charges, #{v[:cost]} mana each#{" (#{v[:spare]} mana toward the next)" if v[:spare].positive?}"
  end

  # Take one charge. False when it has none.
  def spend!(owner, ref)
    spent = false
    change(owner, ref) do |s|
      next unless charges(s).positive?
      s.stored_mana = mana(s) - charge_cost(s)
      spent = true
    end
    spent
  end

  # Store +amount+ more Mana, up to its maximum. Returns the Mana it took.
  def recharge!(owner, ref, amount)
    took = 0
    change(owner, ref) do |s|
      before = mana(s)
      s.stored_mana = [before + amount.to_i, max_charges(s) * charge_cost(s)].min
      took = s.stored_mana - before
    end
    took
  end

  # The maximum charges a crafter's net successes give a Wand of its Tier.
  def crafted_charges(stack, net_successes, catalog = Equipment.catalog)
    (net_successes.to_i - catalog.wand_check_overhead(stack.tier))
      .clamp(catalog.minimum_wand_charges, catalog.maximum_wand_charges)
  end

  # The DM's own numbers; +charges+ nil fills it.
  def set!(owner, ref, max:, charges: nil)
    change(owner, ref) do |s|
      s.max_charges = max.to_i.clamp(Equipment.catalog.minimum_wand_charges, Equipment.catalog.maximum_wand_charges)
      n = charges.nil? ? s.max_charges : charges.to_i.clamp(0, s.max_charges)
      s.stored_mana = n * charge_cost(s)
    end
  end

  def change(owner, ref)
    Equipment.instance.change_one(owner, ref) { |s| yield s if wand?(s) }
  end
end
