require 'equipment'
require 'encounter/config'
require_relative 'wands'

# What an equipped-type Item does, worded for its card on the sheet
# (docs/project/android_app.md → Items): a magic weapon's +X and enchantment
# (equipment_design.md → Enhancement and Enchantment), an Armor's Damage
# Reduction and Resilience, an Item's Guidance. Written from the rules, so an
# Item with no description of its own still says what it does.
module ItemMechanics
  module_function

  # { kind: "+1 Wrathful Longbow", lines: [String] }; nil when there is nothing to say.
  def for(stack, catalog)
    lines = case catalog.category_of(stack.item_type)
            when 'Weapon' then weapon(Equipment::Details.weapon_details(stack, catalog))
            when 'Armor'  then armor(Equipment::Details.armor_details(stack, catalog))
            else []
            end
    lines += guidance(stack, catalog)
    lines += named(stack)
    lines << "#{Wands.text(stack, catalog)}." if Wands.wand?(stack, catalog)
    kind = kind_name(stack, catalog)
    return nil if lines.empty? && kind.nil?
    { kind: kind, lines: lines }
  rescue StandardError
    nil
  end

  # What an Item listed under Named Items does (equipment_config.yaml).
  def named(stack)
    fx = Equipment::NamedItems.effects_of(stack)
    lines = []
    if (n = fx['luck_on_damage'])
      lines << "When you take damage in combat: #{n} Luck on each of your attacks in your next turn."
    end
    lines << "+#{fx['enhancement']} Guidance on your Blocks." if fx['enhancement']
    if fx['reflects_spells']
      lines << 'A critical Block against a spell, or a critical Dexterity save against one aimed beside you, reflects it at its caster.'
    end
    lines << "Ignores a higher-Tier target's advantages." if fx['ignores_tier']
    lines << "Each Critical on the attack deals #{fx['critical_modifier']} damage." if fx['critical_modifier']
    if fx['affliction']
      e = Conditions::Catalog.shared.affliction(fx['affliction'])['effect']
      lines << "Poison: #{e['severity']} #{e['attribute'].to_s.capitalize} damage, as strong as the wound's Bleeding."
    end
    lines
  end

  # Whether the sheet marks the Item as magic (its tile glows): an enhanced or
  # enchanted Stack, a Tattoo, a spell-form consumable, or a Type that grants
  # or casts something.
  MAGIC_KEYS = %w[grants grants_spell grants_parry spell spells guidance_attribute].freeze

  def magic?(stack, catalog)
    return true if stack.tier.to_i.positive? || Array(stack.properties).any?
    return true if catalog.category_of(stack.item_type) == 'Tattoo'
    return true if stack.item_type.to_s.match?(/\A(Wand|Scroll|Potion|Oil) of /)
    defn = (catalog.definition_of(stack.item_type) rescue nil) || {}
    stack.guidance_bonus.to_i.positive? || MAGIC_KEYS.any? { |k| defn[k] }
  rescue StandardError
    false
  end

  # The Item as the rules name it ("+1 Wrathful Longbow"), shown when the
  # Stack carries a name of its own; nil otherwise.
  def kind_name(stack, catalog)
    category = catalog.category_of(stack.item_type)
    return nil if stack.name_override.to_s.empty? || !%w[Weapon Armor].include?(category)
    word = category == 'Weapon' ? Equipment::Details.weapon_details(stack, catalog).dig(:enchantment, :label) : nil
    plus = stack.tier.to_i.positive? ? "+#{stack.tier} " : ''
    "#{plus}#{[word, stack.item_type].compact.join(' ')}"
  end

  def weapon(w)
    x = w[:enhancement].to_i
    lines = []
    if x.positive?
      lines << "+#{x}: +#{x} Guidance on the attack, +#{x} bonus damage, and #{x} extra #{x == 1 ? 'die' : 'dice'} " \
               'rolled free (no Combat Pool, beyond the Dice Cap).'
    end
    if (e = w[:enchantment])
      lines << enchantment_line(e, x)
    end
    lines
  end

  def enchantment_line(e, x)
    name = e[:label] || e[:property]
    if e[:effect]
      return "#{name}: the bonus damage becomes #{e[:amount]} #{e[:effect].to_s.tr('_', ' ').capitalize} per point."
    end
    type  = e[:damage_type].to_s.downcase
    info  = damage_type(type)
    crit  = info[:critical] || DiceResolution.config.critical_modifier
    each  = e[:multiplier].to_i > 1 ? "#{e[:multiplier]} #{type} damage" : "1 #{type} damage"
    text  = "#{name} (#{type}): the bonus damage becomes #{type}"
    if x.positive?
      text += "; on a hit, each extra die that rolls a Success deals #{each} (#{crit * [e[:multiplier].to_i, 1].max} on a Critical)"
      text += ', rolled only against a higher-Tier target' if e[:only_vs_higher_tier]
    end
    text += ". #{type.capitalize} damage is #{e[:severity] || info[:severity]} damage" if e[:severity] || info[:severity]
    text += info[:notes].map { |n| ", #{n}" }.join
    text += '.' unless text.end_with?('.')
    if (sd = e[:self_damage_per_one])
      text += " The wielder takes #{sd[:amount]} #{sd[:severity]} damage for every 1 rolled."
    end
    text
  end

  # A Damage Type's Severity, critical value and mechanics (encounter_config.yaml → Damage Types).
  def damage_type(type)
    d = (Encounter::Config.damage_types[type] || {})
    notes = []
    crit = nil
    Array(d['mechanics']).each do |m|
      case m['kind']
      when 'critical_value' then crit = m['amount'].to_i
      when 'damage_bonus' then notes << "+#{m['amount']} damage"
      when 'inflict' then notes << inflicts(m).sub('inflicts', 'inflicting')
      when 'corrode_armor' then notes << 'damaging the armor worn'
      when 'apply_acid_counter' then notes << 'leaving an Acid Counter'
      when 'circumstance_against' then notes << "with +#{m['amount']} Circumstance against #{m['armor']} armor"
      when 'upgrade_severity' then notes << upgrades(m)
      end
    end
    { severity: d['severity'], critical: crit, notes: notes }
  end

  # A Damage Type's `upgrade_severity` mechanic in words: "1 in every 4 damage
  # major against undead, shadow creatures and demons".
  def upgrades(m)
    kinds = Encounter::Severity.subtypes(m['when']).map { |k| k == 'undead' ? k : "#{k.tr('_', ' ')}s" }
    share = "1 in every #{m['divisor']} damage " if m['divisor'].to_i > 1
    "#{share}#{m['to']} against #{[kinds[0..-2].join(', '), kinds.last].reject(&:empty?).join(' and ')}"
  end

  # A Damage Type's `inflict` mechanic in words (encounter_config.yaml → Damage Types).
  def inflicts(m)
    effect = m['effect'].to_s.tr('_', ' ').capitalize
    share = m['divisor'] ? " equal to the damage divided by #{m['divisor']}" : ''
    "inflicts #{effect}#{share}#{" when it deals #{m['at_least']} or more damage" if m['at_least']}"
  end

  def armor(a)
    cat = a.dig(:definition, 'category').to_s
    lines = []
    dr = a[:damage_reduction]
    lines << "Damage Reduction #{dr}: every hit's damage is reduced by #{dr} (#{cat} armor)." unless dr.nil?
    inc = a[:resilience_increment]
    if inc && a[:resilience].to_i.positive?
      lines << "Damage Resilience #{a[:resilience]}: Tier #{a[:tier]} × #{inc} for #{cat} armor — more damage is needed to raise a wound's Severity."
    end
    if (d = a[:durability])
      state = d[:state] ? ", #{d[:state]}#{" (\u2212#{d[:penalty]})" if d[:penalty].positive?}" : ''
      lines << "Hardness #{d[:hardness]}. Durability #{d[:left]} of #{d[:max]}#{state}."
    end
    lines
  end

  def guidance(stack, catalog)
    bonus = stack.guidance_bonus.to_i
    return [] unless bonus.positive?
    what = (stack.guidance_attribute || (catalog.definition_of(stack.item_type) || {})['guidance_attribute']).to_s
    what = what.empty? ? '' : " to #{what.tr('_', ' ').split.map(&:capitalize).join(' ')}"
    ["+#{bonus} Guidance#{what}."]
  end
end
