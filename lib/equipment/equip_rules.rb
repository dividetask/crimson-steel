# Equip rules (troubleshooting T-07; equipment_design.md → One Item per Slot):
# what an equip would break, and which equipped Stacks stand in its way.
#
#   * A two-handed weapon is equipped alone: no other weapon beside it.
#   * At most two other weapons (one-handed or ranged).
#   * One Item per Slot: one body Armor, one Shield, one Item per worn Slot,
#     one Tattoo per Tattoo Slot. Two rings (`finger`); the `bag` Slot holds
#     any number (carried tools and instruments).
#
# Natural weapons (a bite) are never counted.
module EquipRules
  MAX_HELD_WEAPONS = 2
  UNLIMITED_SLOTS = %w[bag].freeze
  # A Slot that holds more than one: a ring on each hand.
  SLOT_CAPACITY = { 'finger' => 2 }.freeze

  module_function

  # What equipping +stack+ beside +inventory+'s equipped Stacks needs:
  # nil when nothing is in the way, else
  #   { message:, unequip: [indexes], choose: Boolean }
  # `choose` true: unequipping any one of `unequip` is enough (the third
  # one-handed weapon); false: all of them must go. +skip+ is the candidate's
  # own index, left out of the equipped set.
  def blockers(inventory, stack, catalog, skip: nil)
    item_type = stack.item_type
    equipped = inventory.each_with_index.select { |s, i| s.equipped && i != skip }
    kind = kind_of(item_type, catalog)
    return nil unless kind

    if kind == :two_handed
      others = equipped.select { |s, _| weapon_kind?(kind_of(s.item_type, catalog)) }
      return nil if others.empty?
      return { message: "#{name(stack, catalog)} is two-handed: unequip #{list(others, catalog)} first.",
               unequip: others.map(&:last), choose: false }
    end
    if kind == :held
      two = equipped.select { |s, _| kind_of(s.item_type, catalog) == :two_handed }
      unless two.empty?
        return { message: "#{list(two, catalog)} is two-handed: unequip it first.", unequip: two.map(&:last), choose: false }
      end
      held = equipped.select { |s, _| kind_of(s.item_type, catalog) == :held }
      return nil if held.size < MAX_HELD_WEAPONS
      return { message: "No more than #{MAX_HELD_WEAPONS} weapons: unequip #{list(held, catalog, 'or')}.",
               unequip: held.map(&:last), choose: held.size > 1 }
    end
    slot = slot_of(item_type, catalog)
    return nil if slot.nil? || UNLIMITED_SLOTS.include?(slot.split(':').last)
    same = equipped.select { |s, _| slot_of(s.item_type, catalog) == slot }
    room = SLOT_CAPACITY.fetch(slot, 1)
    return nil if same.size < room
    if room > 1
      return { message: "Only #{room} items fit there: unequip #{list(same, catalog, 'or')}.", unequip: same.map(&:last), choose: true }
    end
    { message: "#{list(same, catalog)} is already worn there: unequip it first.", unequip: same.map(&:last), choose: false }
  end

  # :two_handed, :held (another weapon), :slot (Armor / Item / Tattoo), or nil.
  def kind_of(item_type, catalog)
    defn = catalog.definition_of(item_type) || {}
    case catalog.category_of(item_type)
    when 'Weapon'
      return nil if defn['natural']
      defn['category'].to_s == 'Two Handed' ? :two_handed : :held
    when 'Armor', 'Item', 'Tattoo' then :slot
    end
  end

  def weapon_kind?(kind) = %i[two_handed held].include?(kind)

  # The Slot an Armor / Item / Tattoo fills: `body`, `shield`, the Item's
  # `slot`, or `tattoo:<slot>` (a Tattoo never collides with a worn Item).
  def slot_of(item_type, catalog)
    defn = catalog.definition_of(item_type) || {}
    case catalog.category_of(item_type)
    when 'Armor' then defn['category'].to_s == 'Shield' ? 'shield' : (defn['slot'] || 'body').to_s
    when 'Item' then defn['slot'].to_s.empty? ? nil : defn['slot'].to_s
    when 'Tattoo' then "tattoo:#{defn['slot'] || 'body'}"
    end
  end

  def name(stack, catalog)
    stack.name_override.to_s.empty? ? Equipment::DisplayName.call(stack, catalog).to_s : stack.name_override.to_s
  rescue StandardError
    stack.item_type.to_s
  end

  def list(pairs, catalog, word = 'and') = pairs.map { |s, _| name(s, catalog) }.uniq.join(" #{word} ")
end
