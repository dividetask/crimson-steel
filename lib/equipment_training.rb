require_relative 'equipment'
require_relative 'class_list'
require_relative 'feats'
require_relative 'creatures/races'
require_relative 'creatures/deities'

# Proficiency with Armor and weapons, and the weapon groups
# (docs/common/equipment/equipment_design.md → Armor and Weapon Proficiency).
module EquipmentTraining
  ARMOR_STEPS = %w[Light Medium Heavy].freeze

  module_function

  # What the Creature's Classes list, or nil when it is proficient with
  # everything: it has no Class, or one that lists nothing (a monster's
  # Class, an NPC Class).
  def class_texts(accessor)
    return nil unless accessor.respond_to?(:record) && accessor.record.is_a?(Hash)
    keys  = (accessor.record[:classes] || {}).keys
    texts = keys.map { |k| ClassList.content_for(k) }
    return nil if keys.empty? || texts.any? { |t| !t.key?('armor_proficiencies') && !t.key?('weapon_proficiencies') }
    texts
  end

  # ---- Armor ------------------------------------------------------------------

  # [{ category:, metal: }] the Creature may wear; `metal: false` is non-metal
  # only. Each Armor Proficiency feat adds the next category it lacks.
  def armor_rules(accessor)
    texts = class_texts(accessor) or return nil
    rules = texts.flat_map { |t| Array(t['armor_proficiencies']) }.map do |r|
      r.is_a?(Hash) ? { category: r['category'].to_s, metal: r['metal'] } : { category: r.to_s, metal: nil }
    end
    have  = ARMOR_STEPS.take_while { |c| rules.any? { |r| r[:category] == c && r[:metal].nil? } }.length
    steps = Feats.effects(accessor, 'armor_proficiency').sum { |_, e| e['add'].to_i }
    rules + ARMOR_STEPS[have, steps].to_a.map { |c| { category: c, metal: nil } }
  end

  def armor_proficient?(accessor, definition)
    cat = definition['category'].to_s
    return true if cat.empty? || cat == 'Clothing'
    rules = armor_rules(accessor) or return true
    rules.any? { |r| r[:category] == cat && (r[:metal].nil? || r[:metal] == !!definition['metal']) }
  end

  # The Armor (+shields+: the shields) the Creature wears without being
  # proficient, as { item_type => Armor category }.
  def untrained_armor(accessor, shields: false)
    return {} unless accessor.respond_to?(:id) && class_texts(accessor)
    cat = Equipment.catalog
    Equipment.instance.get_inventory("creature:#{accessor.id}").select(&:equipped).each_with_object({}) do |s, out|
      type = cat.item_type(s.item_type)
      next unless type && type[:category] == 'Armor'
      category = type[:definition]['category'].to_s
      next unless (category == 'Shield') == shields
      out[s.item_type] = category unless armor_proficient?(accessor, type[:definition])
    end
  rescue StandardError
    {}
  end

  # 0, or the Circumstance penalty on every check and Saving Throw: the worst
  # of the untrained Armor's categories.
  def armor_penalty(accessor)
    untrained_armor(accessor).values.map { |c| Equipment.catalog.non_proficient_armor_penalty(c) }.min || 0
  end

  # 0, or the Focus penalty on a Block: a shield is treated as a weapon.
  def shield_penalty(accessor)
    untrained_armor(accessor, shields: true).empty? ? 0 : Equipment.catalog.non_proficient_weapon_penalty
  end

  # ---- Weapons ----------------------------------------------------------------

  def weapon_definition(item_type)
    type = Equipment.catalog.item_type(item_type.to_s)
    type && type[:category] == 'Weapon' ? type[:definition] : {}
  rescue StandardError
    {}
  end

  def group_names = Equipment.catalog.weapon_groups.keys

  # The weapon groups a weapon belongs to: named in the group, carrying its
  # `tag`, or natural for a `natural` group.
  def weapon_groups(item_type, definition = weapon_definition(item_type))
    Equipment.catalog.weapon_groups.select do |_, g|
      Array(g['weapons']).include?(item_type.to_s) ||
        (g['tag'] && Array(definition['tags']).map(&:to_s).include?(g['tag'].to_s)) ||
        (g['natural'] && definition['natural'])
    end.keys
  end

  def weapon_proficient?(accessor, item_type)
    definition = weapon_definition(item_type)
    return true if definition.empty? || definition['natural']
    texts = class_texts(accessor) or return true
    rules = texts.flat_map { |t| Array(t['weapon_proficiencies']).map(&:to_s) } + race_weapons(accessor) +
            deity_weapons(accessor)
    return true if rules.include?(definition['proficiency'].to_s) || rules.include?(item_type.to_s)
    trained = Feats.effects(accessor, 'weapon_proficiency').flat_map { |f, _| Array(f[:choice]) }.map { |c| Feats.normal(c) }
    ([item_type, *weapon_groups(item_type, definition)].map { |n| Feats.normal(n) } & trained).any?
  end

  def race_weapons(accessor)
    race = Creatures::Races.look_up(accessor.record[:race]) or return []
    Array(race[:weapon_proficiencies])
  end

  def deity_weapons(accessor)
    (accessor.record[:classes] || {}).values.flat_map do |c|
      Creatures::Deities.weapon_proficiencies((c[:choices] || {})['deity'])
    end
  end

  # 0, or the Competency penalty on attacks made with the weapon.
  def weapon_penalty(accessor, item_type)
    weapon_proficient?(accessor, item_type) ? 0 : Equipment.catalog.non_proficient_weapon_penalty
  rescue StandardError
    0
  end
end
