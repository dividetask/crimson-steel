require 'creatures'
require 'proficiencies'
require 'proficiencies/compute'
require 'conditions'
require 'encounter'
require 'equipment'
require 'abilities'
require 'dice_resolution'
require_relative 'creature_modifiers'

# Builds the sheet hash the character-sheet partial
# (_creature_minimal) consumes, sourced exclusively
# from the live domains — Creatures (identity, attributes, classes,
# skills, abilities), Conditions (current HP / Mana / Toxicity), and
# Encounter / Equipment (Combat Pool, equipped weapon actions). This
# is the live replacement for Status::SampleCreatures' hand-curated
# demos; Status data is never used here.
module CreatureSheet
  module_function

  # accessor — a Creatures::Accessor. Returns the demo-shaped Hash.
  def build(accessor)
    rec     = accessor.record
    # Sheets display Effective Attributes (base + racial + inherent +
    # chosen) — the same values the HP / Mana / skill formulas use.
    attrs   = Creatures::Config.attribute_keys.each_with_object({}) { |k, h| h[k] = accessor.attribute_value(k) }
    classes = rec[:classes].map { |key, e| { key: key, level: e[:level], trained_skills: Array(e[:skills]) } }
    tier    = (accessor.tier rescue 0)

    {
      id:           accessor.id,
      label:        accessor.name,
      roster_group: roster_group(rec),
      header:       header(accessor, classes, tier),
      attributes:   attrs,
      attribute_bonuses: attribute_bonuses(accessor),
      attribute_damage: attribute_damage(accessor),
      classes:      classes,
      skills:       skills(accessor),
      vitals:       vitals(accessor, tier),
      initiative:   { dice_count: (Encounter::Initiative.dice_count_for(accessor) rescue 0) },
      perception:   perception(accessor),
      speed:        (accessor.speed rescue Creatures::Config.default_base_speed),
      actions:      actions(accessor),
      attributes_table: attributes_table(accessor, attrs),
      items:        items(accessor),
      item_descriptions: item_descriptions(accessor),
      abilities:    abilities(accessor),
      spells:       spells(accessor), rituals: rituals(accessor), item_spells: item_spells(accessor),
      spell_points: (accessor.spell_points rescue []),
      active_effects: active_effects(accessor), afflictions: afflictions(accessor), usable_spells: [], notes: []
    }
  end

  # The Afflictions on the Creature (conditions_afflictions.yaml), for the
  # sheet's Afflictions section: Tier and Potency, and what its save is.
  def afflictions(accessor)
    cond = conditions_for(accessor.id) or return []
    cat = cond.catalog
    cond.state.afflictions.map do |name, entry|
      rule = (cat.affliction(name) rescue nil) || {}
      potency = entry[:potency].to_i
      penalty = (potency / cat.potency_divisor.to_f).floor
      save = ClassList::ATTR_NAMES[(rule['save'] || 'con').to_s] || rule['save'].to_s
      { name: titleize_ability(name), category: (rule['category'] || 'other').to_s,
        tier: entry[:inflicting_tier], potency: potency,
        save: "#{save} save each #{rule['save_frequency'] || 'round'}#{" (−#{penalty})" if penalty.positive?}",
        effect: affliction_effect_text(rule['effect'], cat.base_affliction_magnitude + penalty),
        next_round: entry[:next_resolution_round] }
    end
  rescue StandardError
    []
  end

  # What a failed save does, at most (conditions_afflictions.yaml → effect):
  # each Success on the save takes 1 off.
  def affliction_effect_text(effect, magnitude)
    effect ||= {}
    case effect['kind'].to_s
    when 'hit_point_damage' then "up to #{magnitude} #{effect['severity']} damage"
    when 'ability_damage'
      attr = ClassList::ATTR_NAMES[effect['attribute'].to_s] || effect['attribute'].to_s
      "up to #{magnitude} #{effect['severity']} #{attr} damage"
    when 'named_effect'
      rounds = effect['duration_rounds'].to_i
      "#{titleize_ability(effect['name'].to_s)}#{" for #{rounds} #{rounds == 1 ? 'round' : 'rounds'}" if rounds.positive?}"
    else ''
    end
  end

  # Conditions (named Active Effects) currently on the Creature — e.g. Rage —
  # for the sheet's Active Effects section. Names are titleized for display.
  def active_effects(accessor)
    cond = conditions_for(accessor.id)
    return [] unless cond
    cond.active_effect_names.map { |name| { name: titleize_ability(name) } } +
      cond.zero_effects(accessor.scored_attributes).map { |z| { name: zero_effect_label(z) } }
  rescue StandardError
    []
  end

  # "Prone, Paralyzed: Strength 0" for an attribute at zero (conditions_design.md →
  # Attributes at zero).
  def zero_effect_label(zero)
    effects = zero[:effects].map { |e| titleize_ability(e) }.join(', ')
    "#{effects}: #{ClassList::ATTR_NAMES[zero[:attribute].to_s] || zero[:attribute]} 0"
  end

  def roster_group(rec)
    return :npcs     if rec[:group] == 'npc'
    return :template if rec[:tags].include?('enemy_template')
    :players
  end

  def header(accessor, classes, tier)
    race  = (accessor.race || '').to_s.split('_').map(&:capitalize).join(' ')
    cls   = classes.map { |c| "#{c[:key].split('_').map(&:capitalize).join(' ')} #{c[:level]}" }.join(' / ')
    { name: accessor.name, player: accessor.player,
      summary: [race, cls].reject(&:empty?).join(' '),
      tier: tier, hide_tier: !!(accessor.record[:hide_tier] rescue false),
      martial_ranks: (accessor.ranks_for('martial') rescue 0) }
  end

  # Trained skills across all the Creature's classes, with Dice Cap +
  # Bonus requested from Proficiencies (never recomputed here).
  def skills(accessor)
    trained = accessor.trained_skills
    trained.filter_map do |key|
      next unless Proficiencies.attribute_for(key)
      ri = Proficiencies::Compute.roll_inputs(key: key, creature: accessor)
      comp  = ri[:competency_modifier] ? ri[:competency_modifier][1] : 0
      guide = Array(ri[:skill_modifiers]).sum { |_type, amt| amt.to_i }
      { name: pretty_skill_name(key), ranks: (accessor.ranks_for(key) rescue 0),
        dice: ri[:dice_cap], bonus: comp + guide }
    end
  rescue StandardError
    []
  end

  # Every Skill the Creature could attempt — the plain Catalog Skills plus
  # the Creature's own trained Set-Skill instances (craft_blacksmith,
  # lore_history) —
  # each with its Dice Cap + Bonus from Proficiencies. Untrained Skills carry
  # the Non-Proficiency Penalty (Proficiencies owns that), so the panel shows
  # what an untrained attempt actually rolls. Bare Set-Skill families (keys
  # ending `_`) are dropped: they can't be rolled without a concrete instance.
  UNTRAINED_LORE = 'lore_untrained'.freeze

  # proficiencies_design.md → List Skill Categories
  def skill_categories(accessor)
    trained = Array((accessor.trained_skills rescue [])).map(&:to_s)
    Proficiencies::Config.skill_categories.filter_map do |name, keys|
      list = Array(keys).map(&:to_s).flat_map do |k|
        next [k] unless k.end_with?('_')
        own = trained.select { |t| t.start_with?(k) }.sort
        k == 'lore_' ? own + [UNTRAINED_LORE] : own
      end.uniq
      { name: name.to_s, keys: list } unless list.empty?
    end
  end

  def all_skills(accessor)
    # Every Lore without ranks rolls alike, so one row stands for them all.
    keys = Proficiencies.plain_keys | Array((accessor.trained_skills rescue [])) | [UNTRAINED_LORE]
    keys.filter_map do |key|
      next if key.end_with?('_')
      attr = Proficiencies.attribute_for(key)
      next unless attr
      ri    = Proficiencies::Compute.roll_inputs(key: key, creature: accessor)
      comp  = ri[:competency_modifier] ? ri[:competency_modifier][1] : 0
      guide = Array(ri[:skill_modifiers]).sum { |_type, amt| amt.to_i }
      ranks = (accessor.ranks_for(key) rescue 0).to_i
      { key: key, name: pretty_skill_name(key), attribute: attr.to_s,
        ranks: ranks, dice: ri[:dice_cap], bonus: comp + guide, trained: ranks.positive? }
    end.sort_by { |s| s[:name] }
  rescue StandardError
    []
  end

  def vitals(accessor, tier)
    max_hp   = (accessor.max_hit_points rescue 0)
    max_mana = (accessor.max_mana rescue 0)
    cond     = conditions_for(accessor.id)
    st       = cond&.state
    cha      = (accessor.attribute_value(Conditions::Catalog.shared.toxicity_threshold_attribute) rescue 0)
    hp_dmg   = st ? st.hp_damage.values.sum : 0
    defense  = defensive_totals(accessor)
    # Damage Reduction / Resilience = equipped Armor (the base) + active-
    # effect Modifiers (e.g. Rage's Circumstance bonus), each broken out so
    # a raging Creature reads "3+2" rather than a baked-in "5". Inherent
    # Modifiers stay folded into the base.
    pieces = equipment_defense_pieces(accessor) + ability_defense_pieces(accessor) +
             Feats.total_parts(accessor, 'damage_resilience').map { |p| { name: p[:name], damage_reduction: 0, resilience: p[:amount] } }
    direct = direct_defense_attributes(accessor)
    # Damage Resilience = Tier + Armor Resilience + Resilience Modifiers
    # (Tier 0 contributes 0). Combat mirrors this in
    # Encounter::State#equipped_defensive_totals, so the displayed and applied
    # values agree. Damage Reduction does not get the Tier.
    tier_resil = tier.to_i
    dr_break  = defense_breakdown(defense[:damage_reduction],  cond, 'damage_reduction')
                  .merge(components: defense_math(pieces, direct[:damage_reduction], cond, 'damage_reduction', :damage_reduction))
    res_break = defense_breakdown(defense[:damage_resilience], cond, 'damage_resilience', tier_bonus: tier_resil)
                  .merge(components: defense_math(pieces, direct[:damage_resilience], cond, 'damage_resilience', :damage_resilience, tier_bonus: tier_resil))
    {
      hp:   { current: [max_hp - hp_dmg, 0].max, max: max_hp },
      mana: { current: (st ? [max_mana - st.mana_spent, 0].max : max_mana), max: max_mana,
              regen: mana_regen_per_day(max_mana) },
      toxicity: { current: (st ? st.magic_toxicity : 0),
                  threshold: (cond ? (cond.toxicity_threshold(cha, tier) rescue 0) : 0) },
      temp_hp: (st&.temporary_hit_points ? st.temporary_hit_points[:amount] : 0),
      moderate_damage: (st ? st.hp_damage[:moderate] || 0 : 0),
      major_damage:    (st ? st.hp_damage[:major] || 0 : 0),
      combat_pool: [(Encounter::CombatPool.size_for(accessor) rescue 0) + Feats.total(accessor, 'combat_pool') - (cond&.combat_pool_loss || 0), 0].max,
      combat_pool_breakdown: combat_pool_breakdown(accessor, tier, loss: cond&.combat_pool_loss || 0),
      damage_reduction: dr_break[:total], damage_resilience: res_break[:total],
      defense_breakdown: { damage_reduction: dr_break, damage_resilience: res_break }
    }
  end

  # The two-stage math behind the Combat Pool, for the sheet's click-to-open
  # popup (encounter_design.md -> Operations -> "Combat Pool computation"):
  # Stage 1 derives a Budget from martial ranks + the Combat Pool Attribute,
  # divided by the Tier's Turns Per Round; Stage 2 spends that Budget on
  # points under the tiered Buy. Nothing here is recomputed locally —
  # Encounter::CombatPool owns every formula.
  # +loss+: the dice its Major damage takes off the total.
  def combat_pool_breakdown(accessor, tier, loss: 0)
    martial   = accessor.ranks_for('martial')
    attr_key  = Encounter::Config.combat_pool_attribute
    attribute = accessor.attribute_value(attr_key)
    turns     = Encounter::Config.turns_for_tier(tier)
    step      = Encounter::Config.combat_pool_step
    budget    = Encounter::CombatPool.budget(martial_ranks: martial, attribute: attribute, tier: tier)
    size      = Encounter::CombatPool.buy(budget, step: step)
    cost      = Encounter::CombatPool.cost_to_buy(size, step)
    feats = Feats.total_parts(accessor, 'combat_pool')
    { size: size, feats: feats, major_loss: loss, total: [size + feats.sum { |p| p[:amount] } - loss, 0].max, budget: budget, martial_ranks: martial,
      attribute_key: attr_key, attribute: attribute, turns: turns, step: step,
      # The sum before the Turns Per Round division, so the popup can split
      # the Budget across two short lines instead of one that wraps.
      before_turns: (martial * Encounter::Config.combat_pool_martial_multiplier) + attribute,
      cost: cost, blocks: combat_pool_blocks(size, step, budget),
      # What stopped the Buy where it did: the price of the next die, and the
      # Budget left over (too little to pay it).
      remaining: budget - cost, next_die_cost: size / step }
  rescue StandardError
    nil
  end

  # The Buy stage laid out one price block at a time, for the popup's table:
  # dice 1..Step are free, the next Step cost 1 each, the next 2 each, and so
  # on. The final block is partial when the Pool stops mid-block. Spent
  # amounts sum to Encounter::CombatPool.cost_to_buy(size, step), and `left`
  # runs the Budget down block by block — the last block's `left` is what the
  # Buy had in hand when it stopped.
  # Returns [{ from:, to:, count:, cost_each:, spent:, left: }].
  def combat_pool_blocks(size, step, budget)
    blocks = []
    block  = 0
    left   = budget
    while block * step < size
      from   = (block * step) + 1
      to     = [(block + 1) * step, size].min
      count  = to - from + 1
      spent  = count * block
      left  -= spent
      blocks << { from: from, to: to, count: count, cost_each: block, spent: spent, left: left }
      block += 1
    end
    blocks
  end

  # Split a defensive total into its base (equipped Armor + any Inherent
  # Modifiers, which stay baked in) and the broken-out active-effect tokens
  # (everything else). Returns { base:, total:, tokens: [{ amount:, conditional: }] }.
  def defense_breakdown(armor_base, cond, key, tier_bonus: 0)
    pairs    = cond ? (cond.get_modifiers(key) rescue []) : []
    inherent = pairs.select { |type, _| type == 'Inherent' }.sum { |_, a| a.to_i }
    tokens   = pairs.reject { |type, _| type == 'Inherent' }
                    .map { |_type, amount| { amount: amount.to_i, conditional: false } }
    base = armor_base.to_i + inherent + tier_bonus.to_i
    { base: base, tokens: tokens, total: base + tokens.sum { |t| t[:amount] } }
  end

  # Ordered per-source contributions summing to a Damage Reduction /
  # Resilience total, for the sheet's click-to-open math popup: each equipped
  # Armor piece, then a direct Creature stat, then each active-effect Modifier
  # labelled by the ability / spell that granted it (Rage, not "Circumstance").
  # Same-Bonus-Type Modifiers do not stack, so a loser is still listed but
  # flagged `applied: false` for a struck-out display. `which` is
  # :damage_reduction or :damage_resilience; `key` is the Modifier target key.
  # Returns [{ amount:, label:, applied: }].
  def defense_math(pieces, direct_amount, cond, key, which, tier_bonus: 0)
    # The Creature's Tier is a base Resilience component (labelled "tier"),
    # listed first so the popup math reads "tier + armor + modifiers".
    comps = []
    comps << { amount: tier_bonus.to_i, label: 'tier', applied: true }
    comps.concat(Array(pieces).map do |p|
      amount = (which == :damage_reduction ? p[:damage_reduction] : p[:resilience]).to_i
      { amount: amount, label: p[:name].to_s, applied: true }
    end)
    comps << { amount: direct_amount.to_i, label: 'innate', applied: true }
    mods = cond ? (cond.modifier_breakdown(key.to_s) rescue []) : []
    mods.each do |m|
      comps << { amount: m[:amount].to_i, label: humanize_source(m[:source]), applied: m[:applied] != false }
    end
    # A source that contributes nothing (a Shield's null Reduction/Resilience,
    # a mundane Tier-0 Armor's zero Resilience, an absent stat) is not shown.
    comps.reject { |c| c[:amount].to_i.zero? }
  end

  # A Modifier source token (snake_case Named-Effect keys, e.g. "magic_vestments")
  # rendered for display as spaced words ("magic vestments"). Rage stays "rage".
  def humanize_source(source)
    source.to_s.tr('_', ' ')
  end

  # Per-equipped-Armor Damage Reduction / Resilience contributions (with the
  # Resilience factors) for the math popup. Empty on any lookup failure.
  def equipment_defense_pieces(accessor)
    stacks = Equipment.instance.inventory_in_effect("creature:#{accessor.id}")
    Equipment::Details.defensive_components(stacks, Equipment.catalog)
  rescue StandardError
    []
  end

  # A Creature's own direct Damage Reduction / Resilience stat (monsters that
  # carry the values as attributes), combined with equipped Armor everywhere.
  def direct_defense_attributes(accessor)
    { damage_reduction:  (accessor.respond_to?(:damage_reduction)  ? accessor.damage_reduction.to_i  : 0),
      damage_resilience: (accessor.respond_to?(:damage_resilience) ? accessor.damage_resilience.to_i : 0) }
  rescue StandardError
    { damage_reduction: 0, damage_resilience: 0 }
  end

  # Sum of the active-effect Modifiers targeting a key (e.g. damage_reduction),
  # after Conditions' per-Bonus-Type stacking. Zero when no Conditions record.
  def condition_modifier_total(cond, key)
    return 0 unless cond
    cond.get_modifiers(key).sum { |_type, amount| amount.to_i }
  rescue StandardError
    0
  end

  # Mana regained per Day of Natural Recovery: floor(Max Mana / Mana
  # Per Recovery Tick Divisor), where one Recovery Tick is one Day (see
  # conditions_config.yaml → Natural Recovery).
  def mana_regen_per_day(max_mana)
    div = (Conditions.store.catalog.mana_per_recovery_tick_divisor rescue nil).to_i
    div = 4 if div.zero?
    max_mana / div
  rescue StandardError
    0
  end

  # Sum equipped Armor + Shield mitigation via Equipment, plus any direct
  # `damage_reduction` / `damage_resilience` the Creature exposes itself
  # (monsters that carry the values as attributes). Combat combines the same
  # two sources (Encounter::State#equipped_defensive_totals), so the sheet
  # and the applied mitigation stay in agreement.
  def defensive_totals(accessor)
    cat    = Equipment.catalog
    stacks = Equipment.instance.inventory_in_effect("creature:#{accessor.id}")
    totals = Equipment::Details.defensive_totals(stacks, cat)
    if accessor.respond_to?(:damage_reduction)
      totals[:damage_reduction] += accessor.damage_reduction.to_i
    end
    if accessor.respond_to?(:damage_resilience)
      totals[:damage_resilience] += accessor.damage_resilience.to_i
    end
    totals[:damage_resilience] += Feats.total(accessor, 'damage_resilience')
    ability_defense_totals(accessor).each { |k, v| totals[k] += v }
    totals
  rescue StandardError
    { damage_reduction: 0, damage_resilience: 0 }
  end

  # Always-on Ability Modifiers (natural_armor_2, ferocity), stacked per Bonus
  # Type. Combat applies the same (Encounter::State#equipped_defensive_totals).
  def ability_defense_totals(accessor)
    return { damage_reduction: 0, damage_resilience: 0 } unless accessor.respond_to?(:stacked_modifiers)
    { damage_reduction:  accessor.stacked_modifiers('damage_reduction').to_i,
      damage_resilience: accessor.stacked_modifiers('damage_resilience').to_i }
  end

  # The same Modifiers as popup pieces, one per Ability. Only the largest of a
  # Bonus Type counts, so the pieces sum to ability_defense_totals.
  def ability_defense_pieces(accessor)
    return [] unless accessor.respond_to?(:aggregated_modifiers)
    { 'damage_reduction' => :damage_reduction, 'damage_resilience' => :resilience }.flat_map do |target, field|
      accessor.aggregated_modifiers(target: target).select { |m| m[:descriptors].empty? }
              .group_by { |m| m[:type] }.values.map { |ms| ms.max_by { |m| m[:amount] } }
              .map { |m| { name: humanize_source(m[:source]), damage_reduction: 0, resilience: 0 }.merge(field => m[:amount]) }
    end
  rescue StandardError
    []
  end

  def perception(accessor)
    return { dice: 0, bonus: 0 } unless Proficiencies.attribute_for('perception')
    ri = Proficiencies::Compute.roll_inputs(key: 'perception', creature: accessor)
    { dice: ri[:dice_cap], bonus: (ri[:competency_modifier] ? ri[:competency_modifier][1] : 0) }
  rescue StandardError
    { dice: 0, bonus: 0 }
  end

  # Equipped weapons become the Combat action rows (Equipment is the
  # source). Each row carries the real attack Roll Dice Cap + Competency
  # (Proficiencies Martial, driven by Strength for melee / Dexterity for
  # ranged) and the damage bonus from the weapon's damage formula
  # evaluated against the wielder. Always offers Dodge (a Dexterity Save).
  def actions(accessor)
    # Active-effect attack Modifiers (e.g. Martial Devotion's Competency bonus)
    # add to the weapon attack rows' Bonus, so a buffed Creature's sheet shows
    # the higher to-hit. Dodge is not a weapon attack, so it is excluded.
    cond    = conditions_for(accessor.id)
    atk_mod = cond ? (condition_modifier_total(cond, 'attack') rescue 0) : 0
    imbued  = CreatureModifiers.imbued_guidance(accessor.id)
    rows = equipped_weapons(accessor).map do |w|
      ri, groups = weapon_roll_inputs(accessor, w)
      attack = competency_bonus(ri) + Feats.competency(accessor, 'weapon_attack', weapon_groups: groups)
      damage = weapon_damage(w, accessor)
      damage += Feats.competency(accessor, 'weapon_damage', weapon_groups: groups) if damage
      # What a Spell adds to the weapon, past the +X it already has.
      added  = w.dig(:definition, 'natural') ? 0 : [imbued - w[:enhancement].to_i, 0].max
      damage += added if damage
      { name: w[:display_name], speed: w[:speed], roll: "#{ri[:dice_cap]}d",
        attack_bonus: attack + atk_mod + added, dmg_bonus: damage,
        bleed: w[:bleed], mt: w[:threshold], notes: Array(w[:damage_types]).join('/') }
    end
    dodge = roll_inputs(accessor, Feats.dodge_proficiency(accessor), :dex)
    rows << { name: 'Dodge', speed: 0, roll: "#{dodge[:dice_cap]}d",
              attack_bonus: competency_bonus(dodge), dmg_bonus: nil, bleed: nil, mt: nil, notes: '' }
    rows
  end

  # As the Attack builder rolls it (Encounter#weapon_roll_inputs): Dexterity,
  # the weapon's proficiency penalty, and its weapon groups.
  def weapon_roll_inputs(accessor, weapon)
    penalty = (EquipmentTraining.weapon_penalty(accessor, weapon[:item_type]) rescue 0)
    ri = roll_inputs(accessor, 'martial', :dex,
                     penalty.zero? ? nil : [penalty, 'Weapon without proficiency'])
    groups = (EquipmentTraining.weapon_groups(weapon[:item_type], weapon[:definition] || {}) rescue [])
    [ri, groups]
  end

  # Proficiencies *Compute Roll inputs*, tolerant of a creature with no
  # resolvable record (mirrors the Encounter route helper).
  def roll_inputs(accessor, key, attribute_override = nil, extra_penalty = nil)
    Proficiencies::Compute.roll_inputs(key: key, creature: accessor, attribute_override: attribute_override,
                                       extra_penalty: extra_penalty)
  rescue StandardError
    { dice_cap: 0, competency_modifier: nil }
  end

  def competency_bonus(inputs)
    inputs[:competency_modifier] ? inputs[:competency_modifier][1] : 0
  end

  # Evaluate a weapon's damage formula against the wielder's Effective
  # Attributes (Combat owns this evaluation per equipment_design.md).
  # Clamped at zero; nil when the weapon carries no formula.
  def weapon_damage(weapon, accessor)
    formula = weapon[:damage_formula]
    return nil if formula.nil? || formula.to_s.strip.empty?
    binds = Creatures::Config.attribute_keys.each_with_object({}) { |a, h| h[a] = (accessor.attribute_value(a) rescue 0) }
    [(Abilities::Formula.evaluate(formula, binds).to_i rescue 0), 0].max
  rescue StandardError
    nil
  end

  def items(accessor)
    cat = (Equipment.catalog rescue nil)
    inv = (Equipment.instance.get_inventory("creature:#{accessor.id}") rescue [])
    grouped = { equipped: [], consumable: [], ammunition: [], other: [] }
    inv.each do |s|
      it = cat&.item_type(s.item_type)
      name = (item_display_name(s, cat) rescue (Equipment::Details.item_details(s, cat)[:display_name] rescue s.item_type))
      row = { name: name, quantity: s.quantity }
      if s.equipped
        grouped[:equipped] << row
      elsif it && it[:category] == 'Ammunition'
        grouped[:ammunition] << row
      elsif it && it[:category] == 'Consumable'
        grouped[:consumable] << row
      else
        grouped[:other] << row
      end
    end
    grouped
  rescue StandardError
    { equipped: [], consumable: [], ammunition: [], other: [] }
  end

  # Descriptions of the named magic items the Creature carries, for the
  # sheet's Item Descriptions section (creatures_minimal_stub.md). The text
  # is each Stack's resolved description — a unique-item override, or the
  # generic Item Type's catalog description — supplied by Equipment's
  # Get Item Details. Items with no description on file are skipped, and
  # identical rows are collapsed.
  def item_descriptions(accessor)
    cat = Equipment.catalog
    inventory(accessor).filter_map do |s|
      d = Equipment::Details.item_details(s, cat)
      desc = d[:description]
      next if desc.nil? || desc.to_s.strip.empty?
      { name: (item_display_name(s, cat) rescue d[:display_name]), description: desc }
    end.uniq
  rescue StandardError
    []
  end

  # Granted Abilities a Creature has, minus its known Spells — those are
  # listed separately (see #spells). A spell-typed Catalog entry resolves
  # through #spell_info, so anything it recognizes is dropped here.
  # A Feat Grant is shown as the Feats taken from it, not as an Ability.
  def abilities(accessor)
    granted = (accessor.granted_abilities rescue []).filter_map do |g|
      next if spell_info(g[:name]) || Feats.grant?(g[:name])
      { name: titleize_ability(g[:name]), description: ability_description(g[:name]) }
    end
    granted + feats(accessor)
  end

  # The Feats the Creature holds, as Abilities on its sheet, and — for a
  # Player Character — a line for the Slots it has still to spend.
  def feats(accessor)
    lines = Feats.held(accessor).map do |f|
      entry = Feats.feat(f[:name]) || {}
      need  = Feats.unmet(accessor, f[:name], f[:choice])
      text  = need ? "Inactive: requires #{need}. #{entry['description']}" : entry['description'].to_s
      skill = Feats.spell_skill(f)
      text  = "#{Feats.skill_label(skill)} #{entry['skill'] == 'ritual' ? 'rituals' : 'spells'} only. #{text}" if skill
      { name: "Feat: #{Feats.held_label(f)}", description: text }
    end
    return lines unless accessor.tags.include?('player_character')

    open = Feats.pickable_slots(accessor)
    return lines if open.empty?
    from = open.map { |s| "#{s[:open]} from #{s[:from]} (#{s[:list]})" }.join(', ')
    count = open.sum { |s| s[:open].to_i }
    lines + [{ name: "#{count} Remaining #{count == 1 ? 'Feat' : 'Feats'}", description: from, pending: true }]
  rescue StandardError
    []
  end

  # Resolve a granted Ability's description across the Ability catalogs.
  # Granted names arrive as snake_case keys; Catalog Abilities (talents)
  # are keyed by display name while Modifier / Stateful abilities are
  # keyed snake_case, so we try the key both verbatim and Title-Cased.
  # Returns '' (blank) when no description is on file — never a
  # placeholder string.
  def ability_description(key)
    [key.to_s, titleize_ability(key)].uniq.each do |name|
      entry = (Abilities.lookup(name)&.dig('description') rescue nil)
      return entry if entry && !entry.to_s.empty?
      mod = (Abilities.lookup_modifier_ability(name) rescue nil)
      return mod[:description] if mod && !mod[:description].to_s.empty?
      st = (Abilities.lookup_stateful(name) rescue nil)
      return st[:description] if st && !st[:description].to_s.empty?
    end
    ''
  rescue StandardError
    ''
  end

  def titleize_ability(key)
    key.to_s.split(/[_\s]+/).reject(&:empty?).map { |w| w[0].upcase + w[1..] }.join(' ')
  end

  # Spells the Creature knows from Class spellcasting — the spell-typed
  # entries among its Granted Abilities, grouped by Tier. A Creature's
  # deity/domains never grant spells above the Creature's own Tier (the
  # highest Tier it can cast), so Tiers beyond that are dropped.
  def spells(accessor)
    keys = (accessor.granted_abilities rescue []).map { |g| g[:name] }
    cap  = (accessor.tier rescue 0)
    spell_groups(keys).select { |g| g[:tier] <= cap }
  end

  # Rituals — the spells inscribed in the Creature's carried Ritual
  # books (Equipment Stacks whose Item Type is `inscribable`).
  def rituals(accessor)
    cat = Equipment.catalog
    inventory(accessor).select { |s| inscribable?(s, cat) }
                       .flat_map { |s| Array(s.inscribed_spells) }
                       .then { |keys| spell_groups(keys + sacred_rites_keys(accessor)) }
                       .map { |g| g.merge(cost: ritual_cost(g[:tier])) }
  rescue StandardError
    []
  end

  # A Cleric's Sacred Rites: every Spell version castable with Invocation at
  # or below its Tier, book or not (abilities_design.md → Rituals).
  def sacred_rites_keys(accessor)
    names = (accessor.granted_abilities rescue []).map { |g| g[:name].to_s }
    return [] unless names.include?('sacred_rites')
    cap = (accessor.tier rescue 0).to_i
    (Abilities.catalog.catalog rescue {}).flat_map do |ckey, e|
      next [] unless e.is_a?(Hash) && e['type'] == 'spell' && e['status'].to_s != 'draft'
      next [] unless Array(e['skills']).map(&:to_s).include?('invocation')
      # Without the bare catalog key spell_variants appends last.
      spell_variants(ckey, e)[0...-1].filter_map { |tier, vname, *| vname if tier.to_i <= cap }
    end
  end

  # What drawing a Ritual of a Tier takes, as the sheet words it:
  # "10 minutes, 50 gp" (abilities_design.md → Rituals).
  def ritual_cost(tier)
    r = Abilities.catalog.config.ritual(tier)
    [r[:minutes] && ritual_time_label(r[:minutes].to_i), r[:gold] && "#{r[:gold]} gp"].compact.join(', ')
  rescue StandardError
    ''
  end

  def ritual_time_label(minutes)
    n, unit = if (minutes % 1440).zero? then [minutes / 1440, 'day']
              elsif (minutes % 60).zero? then [minutes / 60, 'hour']
              else [minutes, 'minute']
              end
    "#{n} #{unit}#{'s' unless n == 1}"
  end

  # Item Spells — every Spell the Creature can cast from a carried item.
  # Two sources: a Stack's `stored_spell` (scrolls / wands), and an equipped
  # spell-granting item (`grants_spell`) that names its Spells on the catalog
  # definition — a single `spell` (e.g. a Circlet of Entangle) or a `spells`
  # list (e.g. a Ring of Shooting Stars). Each is grouped at the Spell's own
  # Tier.
  def item_spells(accessor)
    cat  = (Equipment.catalog rescue nil)
    keys = []
    inventory(accessor).each do |s|
      next if Equipment.instance.beyond_tier("creature:#{accessor.id}", s)
      keys << s.stored_spell unless s.stored_spell.to_s.empty?
      next unless s.equipped && cat
      defn = (cat.definition_of(s.item_type) rescue nil) || {}
      next unless defn['grants_spell']
      if defn['spells'].is_a?(Array)
        keys.concat(defn['spells'])
      elsif Wands.wand?(s, cat)
        keys << Wands.spell(s, cat)[:name]
      elsif defn['spell']
        keys << defn['spell']
      end
    end
    spell_groups(keys.compact)
  rescue StandardError
    []
  end

  # The Tier an Item casts the Spell it grants at.
  def granted_spell_tier(spell, stack_tier)
    entry = (Abilities.catalog.ability(spell) rescue nil)
    t = entry && entry['tier']
    return t if t.is_a?(Integer) # single-tier base key
    if entry && t.is_a?(Array)
      # Tier-axis base key. When the spell distinguishes its tiers by name
      # (a name/prefix/suffix axis, e.g. Spark Shower → Shooting Stars), the
      # granted name is a specific variant, so use that variant's tier.
      # When the tiers are nameless (e.g. Resistance), the item's stack tier
      # selects the variant.
      named = %w[name prefix suffix].any? { |k| entry[k].is_a?(Array) }
      if named
        info = (spell_info(spell) rescue nil)
        return info[:tier].to_i if info && info[:tier]
      end
      return stack_tier
    end
    # Not a base key — a specific variant name (e.g. "Shooting Stars").
    info = (spell_info(spell) rescue nil)
    (info && info[:tier]) ? info[:tier].to_i : stack_tier
  end

  # Group a list of spell keys into [{ tier:, names: }] ordered by Tier.
  # Non-spell keys (e.g. talents in the granted-abilities list) are
  # dropped. Tier-variant spells fall back to their lowest Tier.
  def spell_groups(keys)
    by_tier = Hash.new { |h, t| h[t] = [] }
    Array(keys).each do |key|
      info = spell_info(key)
      next unless info
      by_tier[info[:tier]] << info[:name] unless by_tier[info[:tier]].include?(info[:name])
    end
    by_tier.keys.sort.map { |t| { tier: t, names: by_tier[t] } }
  rescue StandardError
    []
  end

  # Resolve a granted ability key to { tier:, name: }, or nil when it is not a
  # Catalog spell. A Creature may name a spell in several forms — the catalog
  # key ("Ward"), a snake_case key, or a **per-Tier variant name**. A Tier-axis
  # spell's variant names come either from its `name` array ("Create Illusionary
  # Sound") or are **constructed from `prefix` / `suffix` arrays** the way the
  # Abilities resolver builds them ("Lesser Ward" = prefix "Lesser" + "Ward";
  # "Heal Petty Wounds" = "Heal" + suffix "Petty Wounds"). Matching is
  # case-insensitive and treats `_` as a space. A `passive` trait
  # (modifier_abilities.yaml) is not the spell of its name: a Dwarf's
  # low_light_vision is not Low Light Vision.
  def spell_info(key)
    return nil if (Abilities.catalog.modifier_ability(key) || {})['passive']

    norm = ->(s) { s.to_s.tr('_', ' ').downcase.strip }
    [key.to_s, titleize_ability(key)].each do |form|
      hit = spell_index[norm.call(form)]
      return hit.dup if hit
    end
    nil
  rescue StandardError
    nil
  end

  # Normalized-name → { tier:, name: } over every Catalog spell variant. Built
  # once; the spell Catalog is immutable at runtime.
  def spell_index
    @spell_index ||= begin
      norm = ->(s) { s.to_s.tr('_', ' ').downcase.strip }
      idx = {}
      (Abilities.catalog.catalog rescue {}).each do |ckey, e|
        next unless e.is_a?(Hash) && e['type'] == 'spell'
        spell_variants(ckey, e).each do |tier, vname, base, axis|
          idx[norm.call(vname)] ||= { tier: tier, name: vname, base: base, axis: axis }
        end
      end
      idx
    end
  end

  # [ [tier, display_name, base_key, axis_index], … ] for a spell: every
  # per-Tier variant from its `name` array or constructed from `prefix` /
  # `suffix` (mirroring Abilities' name construction: `[prefix, key, suffix]`),
  # then the catalog key (axis 0). `base`/`axis` let a constructed name be
  # resolved back to its catalog entry + Tier-axis index for Abilities.lookup.
  def spell_variants(key, entry)
    tiers   = Array(entry['tier'])
    aspects = entry['aspects']
    name    = entry['name']
    prefix  = entry['prefix']
    suffix  = entry['suffix']
    base_tier = tiers.empty? ? 0 : tiers.map(&:to_i).min
    # The Variant Axis is the Tier list, else the aspect list, else a single
    # Variant — mirroring the Abilities resolver. Aspect-axis Spells (e.g.
    # a spell cast on an object or as an area) all share the
    # Spell's one Tier; Tier-axis Spells step through their Tiers.
    axis_len =
      if entry['tier'].is_a?(Array) && !tiers.empty? then tiers.length
      elsif aspects.is_a?(Array) && !aspects.empty?  then aspects.length
      else 1
      end
    out = []
    (0...axis_len).each do |i|
      t = entry['tier'].is_a?(Array) ? tiers[i].to_i : base_tier
      vname =
        if name.is_a?(Array)                          then name[i]
        elsif name.is_a?(String) && !name.strip.empty? then name
        else
          [(prefix.is_a?(Array) ? prefix[i] : prefix), key, (suffix.is_a?(Array) ? suffix[i] : suffix)]
            .reject { |p| p.nil? || p.to_s.strip.empty? }.join(' ')
        end
      out << [t.to_i, vname.to_s, key.to_s, i] if vname && !vname.to_s.strip.empty?
    end
    # The bare catalog key goes last so a Tier variant of the same name
    # (Hideous Laughter is its series' Tier 2) keeps its own Tier.
    out << [base_tier, key.to_s, key.to_s, 0]
  end

  # The Tier-resolved name of a Spell-form Item's spell — "Heal" at Tier 0 is
  # "Heal Petty Wounds" — so a Potion / Scroll / Wand of a multi-Tier spell reads
  # as the specific variant. Falls back to the base name for a single-Tier spell.
  def spell_variant_name(spell, tier)
    entry = (Abilities.catalog.ability(spell) rescue nil) or return spell.to_s
    variants = (spell_variants(spell, entry) rescue [])
    # Prefer the Tier's constructed variant over the bare catalog-key entry that
    # also sits at the lowest Tier.
    hit = variants.find { |t, name, _b, _a| t.to_i == tier.to_i && name.to_s != spell.to_s }
    hit ||= variants.find { |t, _n, _b, _a| t.to_i == tier.to_i }
    (hit && hit[1]) || spell.to_s
  end

  # Display name for an inventory Stack with a spell-form Item's spell resolved to
  # the Stack's Tier ("Potion of Heal" at Tier 0 → "Potion of Heal Petty Wounds").
  # Substitutes the trailing base spell name in the generated Display Name; leaves
  # a non-spell item, or a handwritten / overridden name, untouched.
  def item_display_name(stack, catalog)
    base = Equipment::DisplayName.call(stack, catalog)
    defn = (catalog && catalog.definition_of(stack.item_type)) || {}
    spell = stack.stored_spell || defn['spell']
    return base unless spell
    vname = spell_variant_name(spell, stack.tier)
    return base if (vname.to_s == spell.to_s && !defn['former_name']) || vname.to_s.empty?
    base.sub(/#{Regexp.escape((defn['former_name'] || spell).to_s)}\s*\z/, vname)
  end

  def inventory(accessor)
    Equipment.instance.get_inventory("creature:#{accessor.id}")
  rescue StandardError
    []
  end

  def inscribable?(stack, catalog)
    it = catalog.item_type(stack.item_type)
    it && it[:definition].is_a?(Hash) && it[:definition]['inscribable']
  end

  # Always-On Attribute bonuses (equipped Guidance items + Attribute-
  # target Modifier abilities) per Attribute key, for the sheet's green
  # "+X" and for showing the intrinsic Attribute value (Effective minus
  # this bonus) in the grid.
  def attribute_bonuses(accessor)
    Creatures::Config.attribute_keys.each_with_object({}) do |k, h|
      h[k] = (CreatureModifiers.attribute_bonus(accessor, k) rescue 0)
    end
  end

  # Ability Damage per Attribute key, for the sheet's red "*" (the scores
  # already have it taken off).
  def attribute_damage(accessor)
    accessor.ability_damage.select { |_, n| n.positive? }
  rescue StandardError
    {}
  end

  def attributes_table(accessor, attrs)
    %i[Strength Dexterity Constitution Intelligence Wisdom Charisma]
      .zip(%i[str dex con int wis cha]).map do |label, k|
      save = (Proficiencies::Compute.roll_inputs(key: "#{k}_save", creature: accessor, attribute_override: k) rescue nil)
      # An Attribute Check's Prowess is the Effective Attribute's contribution
      # alone (Proficiencies: counted from the Attribute Baseline), translated
      # through Dice Resolution into a Dice Cap + bonus.
      contribution = Proficiencies::Compute.attribute_contribution(attrs[k])
      check_dice, check_bonus = DiceResolution.translate_prowess(contribution)
      # Save bonus tokens (Cloak of Resistance, racial resistances, ...)
      # broken out as signed amounts; conditional ones are flagged so the
      # sheet can mark them with a `*`.
      save_tokens = (CreatureModifiers.save_bonus_tokens(accessor, k) rescue [])
      # Always-On Attribute bonus (Belt / Headband Guidance) — already
      # folded into `score`; carried so the sheet can show the intrinsic
      # value plus a green "+X".
      attr_bonus = (CreatureModifiers.attribute_bonus(accessor, k) rescue 0)
      { attr: label.to_s, key: k, score: attrs[k], contribution: contribution,
        attr_bonus: attr_bonus,
        # Ordered components that sum to the Effective Attribute (base,
        # racial, inherent, then per-Bonus-Type Modifiers) — the popup's
        # breakdown line. Computed by the Creature, not here.
        breakdown: (accessor.attribute_breakdown(k) rescue []),
        # An Attribute Check is a pure Attribute roll — it uses no Skill
        # ranks, so its Ranks cell is always 0.
        check: { dice: check_dice, bonus: check_bonus, ranks: 0 },
        save:  { dice: (save ? save[:dice_cap] : 0),
                 bonus: (save && save[:competency_modifier] ? save[:competency_modifier][1] : 0),
                 ranks: save_ranks(accessor, k), tokens: save_tokens },
        # The Dice Cap + Bonus an untrained (zero-rank) Skill driven by
        # this Attribute would roll — the Non-Proficiency Penalty for a
        # normal Creature, or the Floor Ability (Jack of All Trades) lift
        # for one that carries it. Shown for every Creature.
        unskilled: unskilled_roll(accessor, k) }
    end
  end

  # Ranks the Creature has in an Attribute's Saving Throw proficiency
  # (e.g. `dex_save`), for the Attribute popup's Ranks column.
  def save_ranks(accessor, attr)
    accessor.ranks_for("#{attr}_save").to_i
  rescue StandardError
    0
  end

  # Dice Cap + Bonus (and any Floor-granted ranks) for an unskilled
  # (zero-rank) Skill driven by an Attribute, sourced from Proficiencies
  # (never recomputed here). For a normal Creature this carries the
  # Non-Proficiency Penalty; a Creature with the Floor Ability (Jack of
  # All Trades) gets its lift instead, so its ranks read floor(level/2).
  def unskilled_roll(accessor, attr)
    ri = Proficiencies::Compute.untrained_roll_inputs(attribute: attr, creature: accessor)
    { dice: ri[:dice_cap],
      bonus: (ri[:competency_modifier] ? ri[:competency_modifier][1] : 0),
      ranks: (Proficiencies::Compute.floor_ability_ranks(accessor) rescue 0) }
  rescue StandardError
    nil
  end

  def equipped_weapons(accessor)
    cat = Equipment.catalog
    carried = Equipment.instance.inventory_in_effect("creature:#{accessor.id}")
                       .select { |s| s.equipped && (it = cat.item_type(s.item_type)) && it[:category] == 'Weapon' }
                       .map { |s| Equipment::Details.weapon_details(s, cat).merge(item_type: s.item_type) }
    carried + natural_weapon_details(accessor, cat)
  rescue StandardError
    []
  end

  # Weapon Details for the natural weapons a Creature's Granted Abilities
  # confer (a Natural Attack Talent's grants_equipment, e.g. a canine's
  # Bite (Jaws)). These are built from a synthetic Stack — the bite is an
  # attack the Creature has, never an item carried in inventory.
  def natural_weapon_details(accessor, cat = Equipment.catalog)
    granted_natural_weapons(accessor).map do |name|
      Equipment::Details.weapon_details(Equipment::Stack.from_catalog(name, cat), cat).merge(item_type: name)
    end
  rescue StandardError
    []
  end

  # The natural-weapon item names a Creature is granted across its
  # Abilities (each Natural Attack Talent's grants_equipment).
  def granted_natural_weapons(accessor)
    (accessor.granted_abilities rescue []).flat_map { |g| Abilities.granted_equipment(g[:name]) }.uniq
  rescue StandardError
    []
  end

  # The Roll Resolution Stub hash for one Skill Roll — Dice Cap + the
  # Competency / Skill-Modifier Bonus/Penalty list run through Dice
  # Resolution's Target Number computation (the already-written TN handling).
  # Returns nil when the key doesn't resolve to a rollable Skill.
  def skill_roll(accessor, key)
    key = key.to_s
    return nil if key.empty? || key.end_with?('_')
    return nil unless Proficiencies.attribute_for(key)
    ri  = Proficiencies::Compute.roll_inputs(key: key, creature: accessor)
    bpl = []
    bpl << ri[:competency_modifier] if ri[:competency_modifier]
    bpl.concat(Array(ri[:skill_modifiers]))
    cfg     = DiceResolution.config
    base_tn = cfg.base_target_number
    tn_info = DiceResolution.compute_target_number(bpl)
    { creature_name: accessor.name, roll_name: "#{pretty_skill_name(key)} check",
      ranks: (accessor.ranks_for(key) rescue 0).to_i,
      prowess: (Proficiencies::Compute.breakdown(key: key, creature: accessor)[:prowess] rescue nil),
      dice_count: ri[:dice_cap].to_i, die_size: cfg.die_size,
      tn: tn_info[:tn], starting_value: tn_info[:starting_value],
      base_tn: base_tn, bonus_penalty_list: bpl,
      # Methodical (feats.yaml → Skill Feats).
      fumble_threshold: Feats.fumble_threshold(accessor, key) || cfg.default_fumble_threshold }
  rescue StandardError
    nil
  end

  def conditions_for(creature_id)
    Conditions.store.instance_for(creature_id)
  rescue StandardError
    nil
  end

  def pretty_skill_name(key)
    Proficiencies.pretty_name(key)
  end
end
