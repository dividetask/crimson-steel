# Encounter attack UI: the Attack Action-Builder blob, Luck steps, and the
# attack-payload enrichment / defender-reaction helpers. Extracted from
# routes/encounter.rb (a separate, accumulating helpers block).
helpers do
  # Auto-channel strike Spells (Spiritual Weapon) — the ones whose Active
  # Spells button opens a strike (Attack) flow.
  def active_spell_strikes(combatant)
    Array(combatant[:concentration]).select { |e| e[:mode] == 'auto' }
  end

  # Every active concentration Spell the Combatant is channelling — an auto
  # strike (Spiritual Weapon), any Spell holding a live Reservoir (Shield of
  # Faith), or a cast it keeps up by hand: a cone aimed again (Surface
  # Thoughts), a `fire` / `maintain` channel (Heal, Mage Hand). Each gets its
  # own Active Spells button and a Conditions-column badge; all can be ended,
  # and the auto strikes additionally Attack.
  def active_concentration_spells(combatant)
    Array(combatant[:concentration]).select do |e|
      e[:mode] == 'auto' || e[:reservoir].to_i.positive? || hand_channeled?(e)
    end
  end

  # Every active persistent Spell a Combatant is sustaining, normalized to one
  # descriptor each: concentration Spells (auto strike / live Reservoir) plus
  # any granted defend-action with no matching concentration entry — a Standard
  # Shield conjures no Reservoir, so it lives only as a defend-action. Each
  # descriptor is joined to whom it is aimed at (a strike's stored `target_id`,
  # or a protective Spell's defended ally). Deduped by Spell name so Shield of
  # Faith (concentration + defend-action) lists once.
  #   { spell_name:, reservoir: (int|nil), mode: 'auto'|'reservoir'|'defend',
  #     target_id: (int|nil), defends: (int|nil) }
  # A cast kept up by hand (encounter_design.md → Channel a held Spell) adds
  # `channel`: its own key, its Tier, how it reads and whom its channel is on.
  def active_persistent_spells(combatant)
    grants = encounter_state.granted_actions.select { |g| g[:combatant_id] == combatant[:id] && g[:defends] }
    out  = []
    seen = {}
    held = aimed_casts(combatant[:id])
    active_concentration_spells(combatant).each do |e|
      name = e[:spell_name].to_s
      guard = grants.find { |g| g[:spell_name].to_s == name }
      row = { spell_name: name, reservoir: e[:reservoir], mode: e[:mode].to_s,
              target_id: e[:target_id], defends: guard && guard[:defends], unbroken: !!e[:unbroken],
              free_note: free_uses_note(combatant[:id], name, guard ? :block : :attack) }
      if hand_channeled?(e)
        row[:channel] = { id: e[:id], key: "channel:#{e[:id]}", tier: e[:spell_tier], name: held_cast_name(e),
                          label: held_cast_label(e, held, combatant[:id]),
                          on: held_cast_targets(e, combatant[:id]) }
      end
      out << row
      seen[name] = true
    end
    grants.each do |g|
      name = g[:spell_name].to_s
      next if seen[name]
      seen[name] = true
      out << { spell_name: name, reservoir: nil, mode: 'defend', target_id: nil, defends: g[:defends],
               free_note: free_uses_note(combatant[:id], name, :block) }
    end
    out
  end

  # The active Spells a Combatant may redirect (turn_action_stub.md → Active
  # Spells → Retarget): a strike whose `channel.retarget` is set, or a Spell
  # that defends a target — never a cone, which is aimed again instead.
  #   [{ spell_name:, aim_id: (whom it is aimed at, or nil), protects:, range: }]
  def retargetable_spells(combatant)
    Array((active_persistent_spells(combatant) rescue [])).filter_map do |e|
      name = e[:spell_name].to_s
      # A cast kept up by hand is pointed by its own channel.
      next if e[:channel] || aimed_spell?(name)
      variant = (resolve_named_spell(name) rescue nil) or next
      protects = !!spell_defends_spec(variant)
      next unless variant.dig('channel', 'retarget') || protects
      { spell_name: name, aim_id: e[:target_id] || e[:defends], protects: protects, range: variant['range'].to_s }
    end
  end

  # Why a player may not point +spell_name+ at +target+, or nil. A protective
  # Spell may guard its own caster, as at its cast; a strike is never turned
  # on them.
  def retarget_refusal(caster, spell_name, target)
    spell = retargetable_spells(caster).find { |r| r[:spell_name] == spell_name.to_s }
    return "#{spell_name} is not active any more" unless spell
    return "#{spell_name} is already #{spell[:protects] ? 'protecting' : 'aimed at'} #{tracker_name(target)}" if spell[:aim_id] == target[:id]
    return "#{spell_name} cannot be turned on its own caster" if !spell[:protects] && target[:id] == caster[:id]
    nil
  end

  # Redirect an active Spell to another Combatant: a Main Action costing the
  # Retarget Cost. A strike stores the target on its concentration entry; a
  # protective Spell rebuilds its defend-action around the new ally.
  # +strict+ (a player's request): refused for what a player may not ask
  # (retarget_refusal) and when the Combat Pool cannot pay. The DM's own
  # button points it at any Combatant, and spends what is left of a short pool.
  def retarget_active_spell!(combatant_id, spell_name, target_id, strict: false)
    caster = encounter_state.combatant(combatant_id) or return { ok: false, error: 'unknown combatant' }
    target = encounter_state.combatant(target_id) or return { ok: false, error: 'unknown target' }
    spell = retargetable_spells(caster).find { |r| r[:spell_name] == spell_name.to_s }
    return { ok: false, error: "#{spell_name} is not active any more" } unless spell
    refusal = strict && retarget_refusal(caster, spell_name, target)
    return { ok: false, error: refusal } if refusal
    cost      = Encounter::Config.retarget_cost
    remaining = (encounter_state.combat_pool_remaining(caster[:id]) rescue 0).to_i
    return { ok: false, error: 'not enough Combat Pool' } if strict && remaining < cost
    spent = [cost, remaining].min
    encounter_state.spend_combat_pool(caster[:id], spent) if spent.positive?
    encounter_state.spend_main_action(caster[:id])
    encounter_state.end_weapon_attacks_only(caster[:id])
    encounter_state.set_concentration_target(caster[:id], spell[:spell_name], target[:id])
    retarget_defend_action!(caster[:id], spell[:spell_name], target[:id]) if spell[:protects]
    { ok: true, spell: spell[:spell_name], target: tracker_name(target), pool_spent: spent }
  end

  FREE_USE_KEYS = { attack: 'free_attacks', block: 'free_blocks' }.freeze

  # A spell version's free attacks or blocks per round (spells.yaml
  # free_attacks: { per_turn:, kind: light|heavy } / free_blocks: { per_round:, … }), or nil.
  def spell_free_spec(spell_name, kind)
    info = CreatureSheet.spell_info(spell_name.to_s) or return nil
    v = Abilities.lookup(info[:base] || info[:name], axis_index: info[:axis].to_i) or return nil
    v[FREE_USE_KEYS[kind]]
  rescue StandardError
    nil
  end

  # What a Spell strikes with by itself (abilities_design.md → Strike Block), or nil.
  def spell_strike_spec(spell_name)
    info = CreatureSheet.spell_info(spell_name.to_s) or return nil
    (Abilities.lookup(info[:base] || info[:name], axis_index: info[:axis].to_i) || {})['strike']
  rescue StandardError
    nil
  end

  # Whom it may still strike this turn: each creature under one of its
  # Conditions, inside its Zone when it has one on the active Map, once.
  def spell_strike_targets(combatant_id, spell_name)
    spec  = spell_strike_spec(spell_name) or return []
    entry = active_spell_strikes(encounter_state.combatant(combatant_id) || {}).find { |e| e[:spell_name].to_s == spell_name.to_s } or return []
    zones = Array(entry[:zones]).filter_map do |src|
      ze = Conditions.store.zone_effect(source_id: src)
      ze && ze[:atlas_zone_id] && Atlas.state.get_zone(ze[:atlas_zone_id])
    end
    inside = zones.flat_map { |z| combatants_in(z) } if zones.any? && zones.all? { |z| z[:map_id] == Atlas.state.active_map_id }
    struck = encounter_state.free_struck(combatant_id, spell_name)
    encounter_state.combatants.map { |c| c[:id] }.select do |id|
      next false if struck.include?(id) || encounter_state.creature_dead?(id) || (inside && !inside.include?(id))
      (encounter_state.condition_names(id) & Array(spec['against'])).any?
    end
  end

  # Free attacks / blocks still available this round (Float::INFINITY for
  # "every attack"), 0 when the spell grants none.
  def free_uses_left(combatant_id, spell_name, kind)
    return spell_strike_targets(combatant_id, spell_name).length if kind == :attack && spell_strike_spec(spell_name)
    spec = spell_free_spec(spell_name, kind) or return 0
    # Attacks are counted per the caster's turn, blocks per round (author, 2026-12-17).
    per = spec['per_turn'] || spec['per_round']
    return Float::INFINITY if per.to_s == 'all'
    [per.to_i - encounter_state.free_used(combatant_id, spell_name, kind), 0].max
  end

  # The dice a free attack or block rolls at no cost: a light one the Main
  # Action Minimum, a heavy one the caster's Dice Cap.
  def free_use_dice(spell_name, kind, dice_cap)
    return Encounter::Config.main_action_minimum if kind == :attack && spell_strike_spec(spell_name)
    spec = spell_free_spec(spell_name, kind) or return 0
    spec['kind'].to_s == 'heavy' ? dice_cap.to_i : Encounter::Config.main_action_minimum
  end

  # Free attacks a player has asked for and the DM has not resolved yet: they
  # are spoken for, so the next strike is offered as what it will be when it
  # is made (a Main Action once none is left).
  def free_attacks_asked(combatant_id, spell_name)
    action_flows.active.count { |f| f.actor_id == combatant_id && f.strike_spell == spell_name.to_s && f.category == 'free' }
  end

  # " · 1 free" (or " · free" when unlimited) for a label, or "".
  def free_uses_note(combatant_id, spell_name, kind)
    left = free_uses_left(combatant_id, spell_name, kind)
    return '' unless left.positive?
    left.infinite? ? ' · free' : " · #{left} free"
  end

  # The attacker's equipped weapons (plus natural attacks and Unarmed), each
  # with its Martial Dice Cap and Competency (Dexterity). Shared by the DM's Attack builder
  # and the Android app's turn options (lib/routes/api.rb).
  # Roll inputs with their Competency raised by a Feat's (Feat Competency).
  def feat_competency_inputs(inputs, bonus)
    return inputs if bonus.to_i.zero?
    inputs.merge(competency_modifier: Feats.raise_competency(inputs[:competency_modifier], bonus))
  end

  # The attacker's equipped weapons (plus natural attacks and Unarmed), each
  # with its Martial Dice Cap and Competency — Dexterity drives a ranged
  # weapon's Martial, Strength a melee one. Shared by the DM's Attack builder
  # and the Android app's turn options (lib/routes/api.rb).
  def attack_weapons(attacker, acc = (Creatures.lookup(attacker[:creature_id]) rescue nil))
    favor = weapon_blessing(attacker[:creature_id])
    # A sheathed weapon cannot attack: it is drawn first.
    equipped_weapons(attacker[:creature_id]).reject { |w| w[:sheathed] }.map do |w|
      w = imbue_weapon(attacker[:creature_id], w)
      w = bless_weapon(w, favor) if favor && !w[:natural]
      ri = weapon_check_inputs(acc, w)
      w.merge(dice_cap: ri[:dice_cap].to_i, guidance: w[:enhancement].to_i, competency: ri[:competency_modifier])
    end
  end

  # Every check made with a weapon (its attacks and parries): Weapon
  # Specialization for its groups, the penalty when wielded without proficiency.
  def weapon_check_inputs(acc, w)
    feat_competency_inputs(weapon_roll_inputs(acc, w), Feats.competency(acc, 'weapon_attack', weapon_groups: w[:groups]))
  end

  # A Block: Martial with Dexterity. A shield is treated as a weapon: one
  # held without proficiency takes the weapon penalty on its Blocks.
  # A damaged shield gives its own on top (equipment_design.md → Hardness and durability).
  def block_inputs(acc, creature_id)
    name, plus = Equipment::NamedItems.equipped(creature_id, 'enhancement')
    why = acc ? { 'Shield without proficiency' => EquipmentTraining.shield_penalty(acc),
                  'Damaged shield' => Equipment.instance.shield_wear_penalty("creature:#{creature_id}") }.reject { |_, n| n.zero? } : {}
    roll_inputs_for(acc, 'martial', attribute_override: :dex,
                                    extra_penalty: why.empty? ? nil : [why.values.sum, why.keys.join(', ')])
      .merge(shield_bonus: plus ? [['Guidance', plus.to_i, name]] : [])
  end

  # Martial with this weapon: Dexterity, as for every Martial Roll (author,
  # 2026-12-18); one wielded without proficiency takes its penalty.
  def weapon_roll_inputs(acc, w)
    penalty = acc ? EquipmentTraining.weapon_penalty(acc, w[:base_type] || w[:item_type]) : 0
    roll_inputs_for(acc, 'martial', attribute_override: :dex,
                                    extra_penalty: penalty.zero? ? nil : [penalty, 'Weapon without proficiency'])
  end

  # Weapon blessings a spell puts on the wielder (spells.yaml): Divine Favor's
  # `radiant_weapon`, Glorious Weapon's `glorious_weapon`.
  WEAPON_BLESSINGS = %w[radiant_weapon glorious_weapon].freeze

  # The wielder's strongest active weapon blessing as [key, Tier], or nil.
  # Read from the raw effects because a Trivial blessing's +0 is real.
  def weapon_blessing(creature_id)
    inst  = Conditions.store.instance_for(creature_id)
    round = (encounter_state.current_abs_round rescue nil)
    live  = inst.state.effects.filter_map do |e|
      key = (Array(e[:target_key]) & WEAPON_BLESSINGS).first or next
      next if round && e[:ends_on_round] && e[:ends_on_round] <= round
      [key, e[:amount].to_i]
    end
    live.max_by { |_k, tier| tier }
  rescue StandardError
    nil
  end

  # A weapon a Spell imbued (Magic Weapon) is a +N weapon in every way, its
  # extra dice included, unless its own +X is higher.
  def imbue_weapon(creature_id, w)
    return w if w[:natural]
    n = CreatureModifiers.imbued_guidance(creature_id, encounter_state.current_abs_round)
    n > w[:enhancement].to_i ? w.merge(enhancement: n) : w
  end

  # A blessing makes the weapon a +N Radiant or Glorious weapon (N = the
  # spell's Tier or the weapon's own +X, whichever is higher), superseding
  # its enchantment.
  def bless_weapon(w, blessing)
    key, tier = blessing
    ench = if key == 'glorious_weapon'
             glory = Equipment.catalog.weapon_properties.dig('Glory', 'flavor') || {}
             { property: 'Glory', label: 'Glorious', multiplier: glory['multiplier'].to_i,
               only_vs_higher_tier: glory['only_vs_higher_tier'] ? true : false,
               damage_type: (Array(w[:damage_types]).first || 'physical').to_s.downcase }
           else
             { property: 'Radiant', label: 'Radiant', damage_type: 'radiant', multiplier: 1 }
           end
    w.merge(enhancement: [w[:enhancement].to_i, tier].max, enchantment: ench)
  end

  # Bonus Types that never cross from the enchantment-dice Roll to the
  # defender: the attacker's own Roll already carries the same list.
  ENCHANT_NO_CROSS = %w[Competency Prowess Training Focus Guidance Inherent Ascendancy Circumstance Morale Racial Luck].freeze

  # The weapon's +X extra dice against this target, rolled with the attack
  # at the attacker's TN (equipment_design.md → Enhancement and Enchantment):
  # flavored when the weapon is enchanted, plain otherwise. A Glorious
  # weapon rolls them only against a higher-Tier target.
  def enchant_dice(w, attacker_tier, target_tier)
    n = w[:enhancement].to_i
    ench = w[:enchantment]
    return 0 if ench && ench[:only_vs_higher_tier] && target_tier.to_i <= attacker_tier.to_i
    n
  end

  def enchant_roll_name(w)
    ench = w[:enchantment]
    ench ? "#{ench[:label]} dice" : "+#{w[:enhancement].to_i} dice"
  end

  # Patch entries putting the enchantment Roll in step with the attacker's.
  def enchant_patch(w, attacker_tier, target_tier, attacker_bpl)
    n = enchant_dice(w, attacker_tier, target_tier)
    { set_dice: [{ id: 'enchant', count: n }],
      set_bpl: [{ id: 'enchant', bonus_penalty_list: attacker_bpl }],
      set_no_propagate: [{ id: 'enchant', types: ENCHANT_NO_CROSS }],
      set_name: [{ id: 'enchant', roll_name: enchant_roll_name(w) }],
      set_critical: [{ id: 'enchant', value: Encounter::Severity.ace_value((w[:enchantment] || {})[:damage_type]) }],
      set_excluded: [{ id: 'enchant', excluded: n.zero? }] }
  end

  # Merge patch hashes, concatenating their per-Roll entry lists.
  def merge_patch(a, b)
    a.merge(b) { |_k, x, y| Array(x) + Array(y) }
  end

  # +free_asked+: free attacks already asked for (a new request's builder).
  def attack_builder_blob(attacker, active_spells: false, strike_spell: nil, free_asked: 0)
    acc      = Creatures.lookup(attacker[:creature_id]) rescue nil
    die      = DiceResolution.config.die_size
    base_tn  = DiceResolution.config.base_target_number
    atk_pool = (encounter_state.combat_pool_remaining(attacker[:id]) rescue 0) || 0
    atk_tier = (acc&.tier rescue 0) || 0
    # Inherent / Ascendancy Tier modifiers on the attack check read the
    # Creatures Tier Minimum Inherent Bonus table.
    inh_table = (Creatures::Config.tier_minimum_inherent_bonus rescue [])

    # Display the character's own Bonus/Penalty list (natural signs). TNs are
    # NOT computed here — the builder hands raw Bonus lists to Check Resolution,
    # which applies cross-side propagation and computes every TN itself.
    fmt_mods = ->(list) { list.map { |type, amt| "#{amt >= 0 ? '+' : ''}#{amt} #{type}" }.join(' ') }

    # Active-Condition Modifiers the attacker carries against its attack
    # Rolls — the fear ladder's Morale penalties (frightened/shaken/panicked)
    # land under `attack_checks` and are consumed here.
    atk_check_mods = acc ? (CreatureModifiers.check_modifiers(acc, 'attack_checks') rescue []) : []

    # The weapon's own Bonus list on the attacker's Roll: its Competency
    # (martial for a weapon, the casting Skill for a Spell strike) plus its
    # Guidance (a Spiritual Weapon's +N), plus a Spell strike's Item bonuses,
    # plus any active-Condition attack Modifiers.
    weapon_bpl = lambda do |w|
      list = []
      list << w[:competency] if w[:competency]
      list << ['Guidance', w[:guidance].to_i] if w[:guidance].to_i.positive?
      list + Array(w[:skill_modifiers]) + atk_check_mods
    end

    weapons = active_spells ? [] : attack_weapons(attacker, acc)

    strike_target_id = nil
    # Rend: a held first claw is followed by the second, at the same target.
    if !active_spells && (rend = encounter_state.rend_held(attacker[:id]))
      weapons = weapons.select { |w| w[:item_type] == Encounter::State::RENDING_WEAPON }
      strike_target_id = rend[:target_id]
    end
    if active_spells
      # Each active persistent Spell has its own turn-panel button; the pane
      # names the specific strike to build via strike_spell. With no name
      # (a direct builder call) every strike is offered, as before.
      strikes = active_spell_strikes(attacker)
      strikes = strikes.select { |sw| sw[:spell_name].to_s == strike_spell.to_s } unless strike_spell.nil?
      # A weapon already aimed at a target strikes it without re-asking (below).
      strike_target_id = strikes.first[:target_id] if strikes.length == 1 && strikes.first[:target_id]
      strikes.each do |sw|
        # The strike rolls the Spell's casting Check: the caster's Competency
        # from their casting Skill (a Cleric's Invocation) rides the roll, plus
        # a Guidance Bonus equal to the Spell's Tier — the same bonuses a
        # normal cast of the Spell carries (see encounter_cast_ui.rb).
        # The strike spends the caster's own Combat Pool dice, up to the
        # casting Skill's Dice Cap.
        strike_skill = sw[:cast_skill].to_s
        strike_in    = strike_skill.empty? ? {} : roll_inputs_for(acc, strike_skill)
        free = (free_uses_left(attacker[:id], sw[:spell_name], :attack) - free_asked).positive? ?
                 free_use_dice(sw[:spell_name], :attack, strike_in[:dice_cap]) : 0
        own = spell_strike_spec(sw[:spell_name])
        # It makes light attacks alone.
        strike_in = strike_in.merge(dice_cap: [strike_in[:dice_cap].to_i, Encounter::Config.main_action_minimum].min) if own
        weapons << { item_type: 'spiritual_weapon', display_name: sw[:spell_name].to_s, ranged: false,
                     speed: 0, damage_types: [own ? own['damage_type'] : 'force'], threshold: 0, bleed: 0, base_damage: 0,
                     dice_cap: strike_in[:dice_cap].to_i, competency: strike_in[:competency_modifier],
                     guidance: own ? 0 : sw[:spell_tier].to_i, free_dice: free,
                     skill_modifiers: strike_in[:skill_modifiers] }
      end
    end

    atk_tier = (acc&.tier rescue nil)

    targets = encounter_state.combatants.reject { |c| c[:id] == attacker[:id] }.map do |c|
      tacc = Creatures.lookup(c[:creature_id]) rescue nil
      tname = tracker_name(c)
      { id: c[:id], creature_id: c[:creature_id], name: tname,
        display_name: tname + target_status_suffix(c[:id], c[:creature_id]),
        unaware: encounter_state.unaware?(c[:id]),
        flatfooted_immune: flatfooted_immune?(tacc),
        helpless: (encounter_state.creature_helpless?(c[:id]) rescue false),
        against: %w[melee ranged].to_h { |kind| [kind, attacks_against_modifiers(c[:id], kind)] },
        # No Reaction — so no Defensive Action — while helpless or distracted.
        no_reactions: !(encounter_state.creature_can_react?(c[:id]) rescue true),
        dying: (encounter_state.creature_dying?(c[:id]) rescue false),
        is_pc: creature_is_pc?(c[:creature_id]),
        category: (creature_is_pc?(c[:creature_id]) ? 'pc' : (((tacc&.group rescue nil) == 'npc') ? 'npc' : 'enemy')),
        tier: (tacc&.tier rescue 0) || 0,
        pool: (encounter_state.combat_pool_remaining(c[:id]) rescue 0) || 0,
        martial: (tmartial = roll_inputs_for(tacc, 'martial', attribute_override: :dex)),
        block:   feat_competency_inputs(block_inputs(tacc, c[:creature_id]), Feats.competency(tacc, 'block')),
        dodge:   roll_inputs_for(tacc, Feats.dodge_proficiency(tacc), attribute_override: :dex),
        parry_weapons: equipped_melee_weapons(c[:creature_id]).map { |w| w.merge(inputs: weapon_check_inputs(tacc, w)) },
        has_shield:    equipped_shield?(c[:creature_id]),
        ring_parry:    ring_parry_available?(c[:creature_id]),
        abilities: granted_ability_names(tacc),
        mana_left: combatant_mana_left(c[:creature_id], tacc),
        raging:    creature_raging?(c[:creature_id]) }
    end

    if active_spells && strikes.length == 1 && spell_strike_spec(strikes.first[:spell_name])
      strikable = spell_strike_targets(attacker[:id], strikes.first[:spell_name])
      targets = targets.select { |t| strikable.include?(t[:id]) }
    end

    # A blind attacker's reroll, whoever the target (the Target step adds the
    # target's own): on the attack and on the extra dice thrown with it.
    own_reroll = attack_condition_reroll(attacker[:creature_id])
    rolls = [
      { id: 'attacker', side: 'supporting', creature_name: tracker_name(attacker),
        roll_name: 'Attack', die_size: die, tn: base_tn, starting_value: 0,
        base_tn: base_tn, bonus_penalty_list: [], dice_count: 2, speed: 0, excluded: false,
        condition_reroll: own_reroll },
      { id: 'defender', side: 'opposing', creature_name: '—',
        roll_name: 'Defense', die_size: die, tn: base_tn, starting_value: 0,
        base_tn: base_tn, bonus_penalty_list: [], dice_count: 0, speed: 0, excluded: true },
      { id: 'enchant', side: 'supporting', creature_name: tracker_name(attacker),
        roll_name: 'Extra dice', die_size: die, tn: base_tn, starting_value: 0,
        base_tn: base_tn, bonus_penalty_list: [], dice_count: 0, speed: 0, excluded: true,
        extra_dice: true, condition_reroll: own_reroll },
      { id: 'shield', side: 'opposing', creature_name: '—',
        roll_name: 'Shield of Faith', die_size: die, tn: base_tn, starting_value: 0,
        base_tn: base_tn, bonus_penalty_list: [], dice_count: 0, speed: 0, excluded: true }
    ]

    shields = {}
    encounter_state.granted_actions.select { |g| g[:defends] }.each do |g|
      cc = encounter_state.combatant(g[:combatant_id]) or next
      # Blocking for an ally is the caster's Reaction.
      next unless (encounter_state.creature_can_react?(g[:combatant_id]) rescue true)
      source = (g[:dice_source] || 'reservoir').to_s
      available =
        if source == 'combat_pool'
          (encounter_state.combat_pool_remaining(g[:combatant_id]) rescue 0).to_i
        else
          res = Array(cc[:concentration]).find { |e| e[:mode] == 'reservoir' && e[:spell_name].to_s == g[:spell_name].to_s }
          res ? res[:reservoir].to_i : 0
        end
      free_left = free_uses_left(g[:combatant_id], g[:spell_name], :block)
      next unless available >= Encounter::Config.reaction_action_minimum || free_left.positive?
      cacc = Creatures.lookup(cc[:creature_id]) rescue nil
      # The Skill the shield was cast with; an older grant kept none.
      shield_skill = g[:cast_skill].to_s
      shield_skill = (cacc ? (cast_skill_for(cacc, nil, g[:spell_name]) rescue nil) : nil) if shield_skill.empty?
      shield_comp  = shield_skill ? roll_inputs_for(cacc, shield_skill)[:competency_modifier] : nil
      shields[g[:defends]] = { caster_id: g[:combatant_id], caster_name: tracker_name(cc),
                               available: available, dice_source: source, dice_cap: g[:dice_cap].to_i,
                               tier: (cacc&.tier rescue nil), spell_name: g[:spell_name].to_s,
                               bonus: g[:shield_bonus].to_i, competency: shield_comp,
                               free_dice: free_left.positive? ? free_use_dice(g[:spell_name], :block, g[:dice_cap]) : 0 }
    end

    attacker_pc   = creature_is_pc?(attacker[:creature_id])
    enemy_targets = targets.select { |t| t[:is_pc] != attacker_pc }
    enemy_targets = enemy_targets.reject { |t| encounter_state.creature_dying?(t[:id]) rescue false }
    enemy_targets = order_targets_by_distance(attacker, enemy_targets)
    header_targets = enemy_targets.first(5)
    all_target_opts = target_options(encounter_state.combatants.reject { |c| c[:id] == attacker[:id] || (strikable && !strikable.include?(c[:id])) },
                                     roll_id: 'defender',
                                     attack: { roll_ids: %w[attacker enchant], creature_id: attacker[:creature_id] })
    aimed = strike_target_id && all_target_opts.find { |o| o[:value] == strike_target_id }
    target_step =
      if aimed
        # A Spiritual Weapon already aimed at a target strikes it without asking:
        # a single forced (auto) option the builder applies with no button.
        { key: 'target', label: 'Target', options: [aimed.merge(auto: true)] }
      else
        { key: 'target', label: 'Target',
          header_options: header_targets.map { |t| { value: t[:id], label: t[:display_name] } },
          options: all_target_opts }
      end

    action_opts = []
    action_quick = []
    power_map = {}
    power_per_die = acc && !active_spells ? Feats.power_attack_damage(acc) : 0
    weapons.each do |w|
      cap   = w[:dice_cap]
      # A weapon whose ammunition (or itself, thrown) is not in hand draws it
      # as part of the attack: the Draw Cost on top of its Speed.
      draw  = encounter_state.draw_cost_for(attacker[:id], w[:draw])
      base  = [w[:speed].to_i, 0].max
      speed = base + draw
      disp  = w[:display_name]
      grp   = w[:item_type]
      bpl   = weapon_bpl.call(w)
      set_atk = lambda do |dice|
        { set_dice: [{ id: 'attacker', count: dice }], set_speed: [{ id: 'attacker', speed: speed }],
          set_bpl: [{ id: 'attacker', bonus_penalty_list: bpl }] }
      end
      # Every attack is a Main Action: never fewer than Main Action Minimum dice.
      min_dice = Encounter::Config.main_action_minimum
      # A free attack (Spiritual Weapon) is used first: its dice cost nothing.
      free = w[:free_dice].to_i
      paid = ->(n) { [n - free, 0].max }
      free_note = free.positive? ? " (#{free} free)" : ''
      g = dice_count_group(prefix: w[:item_type], key: w[:item_type], group: grp, min: min_dice, max: cap,
                           aff: ->(n) { speed + paid.call(n) <= atk_pool }, patch: set_atk,
                           summary: ->(n) { "#{disp} — #{n} dice#{free_note}" },
                           lead_label: if free.positive? then "#{disp} — free attack"
                                       else "#{disp} (speed #{base}#{" + #{draw} to draw" if draw.positive?})"
                                       end,
                           header_label: disp + free_note, info: (bpl.empty? ? 'no bonuses' : fmt_mods.call(bpl)),
                           names: light_heavy_names(min_dice, cap))
      action_opts.concat(g[:body])
      action_quick << g[:header]
      # Power Attack: dice paid for and not rolled. They ride the Roll's Speed,
      # so the attack costs what it would have (feats_design.md → Effects).
      next unless power_per_die.positive? && !w[:ranged]
      ([min_dice, 2].max..cap).each do |n|
        power_map["#{w[:item_type]}|#{n}"] = (0...n).map do |k|
          { value: "power|#{k}", group: 'power',
            label: k.zero? ? "Roll all #{n} dice" : "Hold back #{k}: roll #{n - k}, +#{k * power_per_die} damage",
            summary: k.zero? ? 'No Power Attack' : "Power Attack — #{k} dice held back, +#{k * power_per_die} damage",
            patch: { set_dice: [{ id: 'attacker', count: n - k }], set_speed: [{ id: 'attacker', speed: speed + k }] } }
        end
      end
    end
    action_step = { key: 'action', label: 'Weapon & dice', options: action_opts, header_options: action_quick }
    power_step  = { key: 'power', label: 'Power Attack', options_by: %w[action], options_by_value: true,
                    options_map: power_map }

    defense_map = {}
    defense_header_map = {}
    targets.each do |t|
      weapons.each do |w|
        comp = weapon_bpl.call(w)
        # Heart Seeker Arrows: a higher-Tier target gains nothing from its Tier.
        shot_tier = w[:ignores_tier] ? [atk_tier.to_i, t[:tier].to_i].max : atk_tier
        atk_tier_none = Encounter::Attack.attacker_tier_bonuses(
          attacker_tier: shot_tier, defender_tier: t[:tier], tier_advantage: 0,
          inherent_table: inh_table, no_defense: true
        )
        def_tier = Encounter::Attack.defender_tier_bonuses(defender_tier: t[:tier], inherent_table: inh_table)
        atk_tier_def = Encounter::Attack.attacker_tier_bonuses(
          attacker_tier: shot_tier, defender_tier: t[:tier], tier_advantage: 0,
          inherent_table: inh_table, no_defense: false
        )
        # What the target's Conditions do to an attack of this kind (prone,
        # held, frozen, pinned): encounter_design.md → Attacks against a Condition.
        against = t[:against][w[:ranged] ? 'ranged' : 'melee'] + metal_armor_bonuses(t[:id], weapon_damage_types(w))
        atk_none_bpl     = comp + atk_tier_none + against + Encounter::Attack.attacker_bonuses(
          flatfooted: !t[:flatfooted_immune], unaware: t[:unaware] && !t[:flatfooted_immune], helpless: t[:helpless])
        # A target that could act but may not react (distracted) is told why it has no defense.
        none_label = t[:no_reactions] && !t[:helpless] ? 'No defense (no reactions)' : 'No defense'
        opts = [{ value: 'none', group: 'none', label: none_label, summary: 'No defense',
                  patch: merge_patch({ set_bpl: [{ id: 'attacker', bonus_penalty_list: atk_none_bpl }],
                                       restore_dice: [{ id: 'attacker' }],
                                       set_excluded: [{ id: 'defender', excluded: true }] },
                                     enchant_patch(w, atk_tier, t[:tier], atk_none_bpl)) }]
        headers = [{ value: 'none', label: none_label }]
        branches = []
        unless t[:no_reactions]
          branches << { key: 'dodge', group: 'dodge', name: 'Dodge', inputs: t[:dodge], speed: 0 }
          if t[:has_shield]
            branches << { key: 'block', group: 'block', name: 'Block', inputs: t[:block], speed: 0 }
          end
          unless w[:ranged]
            t[:parry_weapons].each do |pw|
              branches << { key: "parry:#{pw[:item_type]}", group: "parry:#{pw[:item_type]}",
                            name: "Parry with #{pw[:display_name]}", inputs: pw[:inputs],
                            speed: [pw[:speed].to_i, 0].max }
            end
            if t[:ring_parry]
              t[:parry_weapons].each do |pw|
                branches << { key: "ringparry:#{pw[:item_type]}", group: "ringparry:#{pw[:item_type]}",
                              name: "Ring of Parry (#{pw[:display_name]})", inputs: pw[:inputs],
                              speed: 0, free: true }
              end
            end
          end
        end

        branches.each do |b|
          di    = b[:inputs]
          dcmp  = (di[:competency_modifier] ? [di[:competency_modifier]] : []) + Array(di[:shield_bonus]) + def_tier
          cap   = di[:dice_cap].to_i
          dspd  = b[:speed]
          # Declaring any Defensive Action (Dodge / Block / Parry / Ring of
          # Parry) removes Flatfooted (encounter_design.md → Flatfooted
          # interaction), so no branch carries the Flatfooted advantage — it
          # applies only to the No-defense option (atk_none_bpl above).
          atk_branch_bpl = comp + atk_tier_def + against + Encounter::Attack.attacker_bonuses(
            flatfooted: false, unaware: false, helpless: t[:helpless])
          def_no_prop = b[:key] == 'dodge' ? %w[Competency Prowess Training Focus] : []
          mk = lambda do |dice, label, disabled|
            { value: "#{b[:key]}|#{dice}", group: b[:group], label: label,
              summary: "#{b[:name]} — #{dice} dice#{', free' if b[:free]}", disabled: disabled,
              # Its dice are not a choice: one button (action_flow.md → Ring of Parry).
              fixed: b[:free],
              # A parrying weapon's Speed, spent on top of the dice: the phone shows it on its dice picker.
              speed: dspd,
              patch: merge_patch({ set_bpl: [{ id: 'attacker', bonus_penalty_list: atk_branch_bpl },
                                             { id: 'defender', bonus_penalty_list: dcmp }],
                                   set_no_propagate: [{ id: 'defender', types: def_no_prop }],
                                   restore_dice: [{ id: 'attacker' }],
                                   set_dice:  [{ id: 'defender', count: dice }],
                                   set_speed: [{ id: 'defender', speed: dspd }],
                                   set_name:  [{ id: 'defender', roll_name: b[:name] }],
                                   set_excluded: [{ id: 'defender', excluded: false }] },
                                 enchant_patch(w, atk_tier, t[:tier], atk_branch_bpl)) }
          end
          if b[:free]
            opts << mk.call(cap, "#{b[:name]} — #{cap} dice, free", cap < 1)
            headers << { value: "#{b[:key]}|#{cap}", label: b[:name], disabled: cap < 1 }
            opts << { kind: 'info', group: b[:group], value: "#{b[:group]}|info",
                      label: (dcmp.empty? ? 'no Combat Pool' : "#{fmt_mods.call(dcmp)} · no Combat Pool") }
            next
          end
          name_label = "#{b[:name]} (speed #{dspd})"
          aff_max = (Encounter::Config.reaction_action_minimum..cap).select { |n| dspd + n <= t[:pool] }.max
          opts << mk.call(aff_max || cap, name_label, aff_max.nil?)
          names = b[:key] == 'block' ? light_heavy_names(Encounter::Config.reaction_action_minimum, cap) : nil
          (Encounter::Config.reaction_action_minimum..cap).each { |n| opts << mk.call(n, dice_count_label(n, names), dspd + n > t[:pool]) }
          hmin = Encounter::Config.reaction_action_minimum
          headers << { value: "#{b[:key]}|#{hmin}", label: b[:name],
                       disabled: (hmin > cap || dspd + hmin > t[:pool]) }
          opts << { kind: 'info', group: b[:group], value: "#{b[:group]}|info",
                    label: (dcmp.empty? ? 'no bonuses' : fmt_mods.call(dcmp)) }
        end
        if t[:abilities].include?('Better Lucky Than Good') && !t[:no_reactions]
          bl_cost = reaction_mana_cost('Better Lucky Than Good')
          bl_scale = (Abilities.catalog.ability('Better Lucky Than Good')&.dig('scale_dice') rescue nil) || {}
          bl_afford = t[:mana_left].nil? || t[:mana_left] >= bl_cost
          opts << { value: 'better_lucky', group: 'better_lucky',
                    label: "Better Lucky Than Good (#{bl_cost} mana)",
                    summary: 'Better Lucky Than Good', disabled: !bl_afford,
                    patch: merge_patch({ set_bpl: [{ id: 'attacker', bonus_penalty_list: atk_none_bpl }],
                                         scale_dice: [{ id: 'attacker', num: bl_scale['numerator'].to_i, den: bl_scale['denominator'].to_i,
                                                       min: bl_scale['minimum'].to_i }],
                                         set_excluded: [{ id: 'defender', excluded: true }] },
                                       enchant_patch(w, atk_tier, t[:tier], atk_none_bpl)) }
          headers << { value: 'better_lucky', label: 'Better Lucky', disabled: !bl_afford }
        end
        defense_map["#{t[:id]}|#{w[:item_type]}"] = opts
        defense_header_map["#{t[:id]}|#{w[:item_type]}"] = headers
      end
    end
    defense_step = { key: 'defense', label: 'Target&rsquo;s defense',
                     options_by: %w[target action], options_map: defense_map,
                     header_options_by: %w[target action], header_options_map: defense_header_map }

    ally_defense_map = {}
    ally_defense_header_map = {}
    shields.each do |target_id, sh|
      free = sh[:free_dice].to_i
      dcap = sh[:dice_cap].to_i.positive? ? sh[:dice_cap].to_i : sh[:available] + free
      # A free block's dice cost nothing; the caster may add pool dice to it.
      cap  = [sh[:available] + free, dcap].min
      dice_word = sh[:dice_source] == 'combat_pool' ? 'Combat Pool' : 'Reservoir'
      sh_bpl = []
      sh_bpl << sh[:competency] if sh[:competency]
      sh_bpl << ['Inherent', Encounter::Attack.inherent_amount(inh_table, sh[:tier].to_i)]
      sh_bpl << ['Guidance', sh[:bonus].to_i] if sh[:bonus].to_i.positive?
      shield_patch = lambda do |dice|
        { set_dice: [{ id: 'shield', count: dice }],
          set_bpl:  [{ id: 'shield', bonus_penalty_list: sh_bpl }],
          set_name: [{ id: 'shield', creature_name: sh[:caster_name], roll_name: sh[:spell_name] }],
          set_excluded: [{ id: 'shield', excluded: false }] }
      end
      bonus_note = sh[:bonus].to_i.positive? ? " (+#{sh[:bonus].to_i})" : ''
      free_note = free.positive? ? " (#{free} free)" : ''
      g = dice_count_group(prefix: "shield:#{sh[:caster_id]}", group: 'shield', min: [Encounter::Config.reaction_action_minimum, free].max, max: cap,
                           aff: ->(_n) { true }, patch: shield_patch, header_label: sh[:spell_name] + free_note,
                           summary: ->(n) { "#{sh[:spell_name]} (#{sh[:caster_name]}) — #{n} dice#{free_note}" },
                           lead_label: "#{sh[:spell_name]} (#{sh[:caster_name]})#{free.positive? ? ' — free block' : ''}",
                           info: "#{sh[:spell_name]}#{bonus_note} by #{sh[:caster_name]} — up to #{cap} #{dice_word} dice",
                           names: light_heavy_names(Encounter::Config.reaction_action_minimum, dcap))
      ally_defense_map["#{target_id}"] =
        [{ value: 'none', group: 'none', label: 'No defense', summary: 'No defense',
           patch: { set_excluded: [{ id: 'shield', excluded: true }] } }] + g[:body]
      ally_defense_header_map["#{target_id}"] = [{ value: 'none', label: 'No defense' }, g[:header]]
    end
    ally_defense_step = { key: 'ally_defense', label: 'Ally Defense',
                          options_by: %w[target], options_map: ally_defense_map,
                          header_options_by: %w[target], header_options_map: ally_defense_header_map }

    steps = [target_step, action_step, (power_step unless power_map.empty?), defense_step, ally_defense_step].compact

    # Timely Inspiration: a Bard's casting Roll joins the defense of an ally
    # under attack, one step and one Opposing Roll per Bard.
    min_react = Encounter::Config.reaction_action_minimum
    timely_inspirers(attacker).each do |bard|
      rid = "inspire-#{bard[:id]}"
      rolls << { id: rid, side: 'opposing', creature_name: bard[:name], roll_name: bard[:spell_name],
                 die_size: die, tn: base_tn, starting_value: 0, base_tn: base_tn,
                 bonus_penalty_list: [], dice_count: 0, speed: 0, excluded: true }
      bpl = [bard[:competency], *bard[:skill_mods],
             ['Inherent', Encounter::Attack.inherent_amount(inh_table, bard[:tier].to_i)]].compact
      patch = lambda do |dice|
        { set_dice: [{ id: rid, count: dice }], set_bpl: [{ id: rid, bonus_penalty_list: bpl }],
          set_excluded: [{ id: rid, excluded: false }] }
      end
      map = {}
      hmap = {}
      targets.each do |t|
        next if t[:id] == bard[:id] || t[:is_pc] != bard[:is_pc]
        g = dice_count_group(prefix: "inspire:#{bard[:id]}", group: 'inspire', min: min_react, max: bard[:cap],
                             aff: ->(_n) { true }, patch: patch, header_label: bard[:spell_name],
                             summary: ->(n) { "#{bard[:spell_name]} (#{bard[:name]}) — #{n} dice" },
                             lead_label: "#{bard[:spell_name]} (#{bard[:name]}, #{bard[:mana_cost]} mana)",
                             names: light_heavy_names(min_react, bard[:cap]))
        map[t[:id].to_s] = [{ value: 'none', group: 'none', label: 'No inspiration', summary: 'No inspiration',
                              patch: { set_excluded: [{ id: rid, excluded: true }] } }] + g[:body]
        hmap[t[:id].to_s] = [{ value: 'none', label: 'No inspiration' }, g[:header]]
      end
      next if map.empty?
      steps << { key: "inspire:#{bard[:id]}", label: "#{bard[:spell_name]} — #{bard[:name]}",
                 options_by: %w[target], options_map: map, header_options_by: %w[target], header_options_map: hmap }
    end

    steps.concat(luck_steps(actor_id: attacker[:id],
                            targets: [{ roll_id: 'attacker', label: tracker_name(attacker) },
                                      { roll_id: 'defender', label: 'Defender' },
                                      { roll_id: 'shield', label: 'Ally shield' }]))
    # Last: only the largest good Luck on a Roll counts, and an ally's comes first.
    steps.concat(item_luck_steps(attacker))

    { title: "#{tracker_name(attacker)} attacks", stub_id: "attack-#{attacker[:id]}",
      rolls: rolls, steps: steps }
  end

  def luck_steps(actor_id:, targets:)
    steps = []
    encounter_state.combatants.each do |c|
      next if c[:id] == actor_id # a Reaction can't fire on your own action
      next unless (encounter_state.creature_can_react?(c[:id]) rescue true)
      entry = Array(c[:concentration]).find do |e|
        e[:mode] == 'reservoir' && e[:reservoir].to_i.positive? && luck_reservoir?(e)
      end
      next unless entry
      steps << luck_step("#{c[:id]}", c[:id], tracker_name(c), entry[:reservoir].to_i,
                         bard_has_unsettling_words?(c[:creature_id]), targets)
    end
    # A Luck pool filled by Magical Performance (talents.yaml), spent as a
    # Reaction on someone else's roll: Bardic Inspiration to aid, Unsettling
    # Words to hamper.
    encounter_state.combatants.each do |c|
      next if c[:id] == actor_id || c[:luck_points].to_i <= 0
      next unless (encounter_state.creature_can_react?(c[:id]) rescue true)
      unsettles = bard_has_unsettling_words?(c[:creature_id])
      steps << luck_step("#{c[:id]}", c[:id], tracker_name(c), c[:luck_points].to_i, unsettles, targets,
                         title: unsettles ? 'Bardic Inspiration / Unsettling Words' : 'Bardic Inspiration', bard: true)
    end
    if encounter_state.dm_luck_points.to_i.positive?
      steps << luck_step('dm', nil, 'DM', encounter_state.dm_luck_points.to_i, true, targets)
    end
    steps
  end

  # Luck an Item gives its wearer (Martha) on each of the wearer's own attacks —
  # unlike any other Luck, which is a Reaction (equipment_design.md → Named Items).
  def item_luck_steps(attacker)
    left = encounter_state.item_luck(attacker)
    return [] unless left.positive?
    name = Equipment::NamedItems.equipped(attacker[:creature_id], 'luck_on_damage')&.first or return []
    step = luck_step("item:#{attacker[:id]}", attacker[:id], name, left, false,
                     [{ roll_id: 'attacker', label: tracker_name(attacker) }])
    [step]
  end

  def luck_reservoir?(entry)
    v = resolve_named_spell(entry[:spell_name])
    v.dig('reservoir', 'discharge', 'defends').to_s.empty?
  rescue StandardError
    true
  end

  # +title+: the step's name ("Luck"; a Bard's "Bardic Inspiration"); +name+:
  # whose Luck it is.
  def luck_step(sid, source_id, name, amount, penalty, targets, title: 'Luck', bard: false)
    { key: "luck:#{sid}", label: title, dynamic: 'luck', heading: name,
      header_options: [{ value: "#{sid}|none", label: 'No luck' }],
      luck: { source: { id: source_id, sid: sid, label: name, amount: amount, penalty: penalty, bard: bard, title: title },
              targets: targets } }
  end

  def creature_is_pc?(creature_id)
    acc = Creatures.lookup(creature_id) rescue nil
    !!(acc && Array(acc.tags).include?('player_character'))
  rescue StandardError
    false
  end

  def bard_has_unsettling_words?(creature_id)
    acc = Creatures.lookup(creature_id) rescue nil
    return false unless acc.respond_to?(:granted_abilities)
    acc.granted_abilities.any? { |g| g[:name].to_s == 'unsettling_words' }
  rescue StandardError
    false
  end

  def enrich_attack_payload!(payload)
    enrich_attack_reactions!(payload)

    sh = payload['shield']
    if sh.is_a?(Hash) && sh['id']
      g = encounter_state.granted_actions.find { |x| x[:combatant_id] == sh['id'] && x[:defends] }
      if g
        sh['spell_name']  = g[:spell_name].to_s
        sh['dice_source'] = (g[:dice_source] || 'reservoir').to_s
        sh['free_dice']   = free_uses_left(sh['id'], g[:spell_name], :block).positive? ?
                            [free_use_dice(g[:spell_name], :block, g[:dice_cap]), sh['dice'].to_i].min : 0
      end
    end

    wt  = payload['weapon_type']
    atk = payload['attacker'] || {}
    return unless wt && atk['id']
    if wt == 'spiritual_weapon'
      # A conjured weapon strikes as a melee weapon does: it can be parried
      # (encounter_design.md → Spiritual Weapon strikes with the caster's own dice).
      payload['attack_kind'] = 'melee'
      atk['speed'] = 0
      spell = payload['active_spell_name'].to_s
      if free_uses_left(atk['id'].to_i, spell, :attack).positive?
        c = encounter_state.combatant(atk['id'].to_i)
        e = c && Array(c[:concentration]).find { |x| x[:spell_name].to_s == spell }
        acc = c && (Creatures.lookup(c[:creature_id]) rescue nil)
        cap = (acc && e && !e[:cast_skill].to_s.empty?) ? roll_inputs_for(acc, e[:cast_skill].to_s)[:dice_cap].to_i : 0
        payload['free_attack'] = { 'dice' => [free_use_dice(spell, :attack, cap), atk['dice'].to_i].min }
      end
      payload['attacker'] = atk
      payload['weapon'] = { 'damage_types' => [spell_strike_spec(spell)&.fetch('damage_type') || 'force'], 'threshold' => 0,
                            'spell' => true, 'bleed' => spell_affliction_base(0, strike_cast(atk['id'].to_i, spell)&.fetch(:tier)),
                            'base_damage' => spell_strike_damage(payload, atk['id'].to_i, spell) }
      if (affliction = spell_strike_spec(spell)&.dig('affliction'))
        payload['weapon']['affliction'] = affliction
      end
      return
    end
    combatant = encounter_state.combatant(atk['id'].to_i) or return
    w = equipped_weapons(combatant[:creature_id]).find { |x| x[:item_type] == wt } or return
    favor = weapon_blessing(combatant[:creature_id])
    w = imbue_weapon(combatant[:creature_id], w)
    w = bless_weapon(w, favor) if favor && !w[:natural]
    acc = Creatures.lookup(combatant[:creature_id]) rescue nil
    payload['attack_kind'] ||= w[:ranged] ? 'ranged' : 'melee'
    held, power = power_attack(acc, w, payload['power_attack'], atk['dice'])
    atk['speed'] = w[:speed].to_i + encounter_state.draw_cost_for(combatant[:id], w[:draw]) + held
    # The commit uses the piece up (Encounter::State#use_draw).
    w[:draw] ? atk['draw'] = w[:draw].transform_keys(&:to_s) : atk.delete('draw')
    payload['attacker'] = atk
    # The attack Roll's bonuses count in the damage too (encounter_design.md →
    # Damage). They are kept apart from the base damage because a typed weapon
    # converts them to its enchantment's damage (equipment_design.md →
    # Enhancement and Enchantment).
    parts = weapon_damage_parts(acc, w, payload)
    payload['weapon'] = { 'damage_types' => w[:damage_types], 'threshold' => w[:threshold],
                          'bleed' => w[:bleed], 'affliction' => w[:affliction],
                          'base_damage' => evaluate_weapon_damage(w[:damage_formula], acc) + power,
                          'base_label' => damage_formula_label(w[:damage_formula]),
                          'bonus_damage' => parts.values.sum,
                          # Named on the DM's damage card.
                          'bonus_parts' => parts,
                          'ignores_tier' => w[:ignores_tier], 'critical_modifier' => w[:critical_modifier],
                          'enchantment' => w[:enchantment] }
  end

  # The bonuses and penalties of a weapon's attack Roll, as the attack builder
  # puts them on it.
  def weapon_attack_bonuses(acc, w, payload)
    target = payload['target_id'].to_i
    [(weapon_check_inputs(acc, w)[:competency_modifier] if acc), ['Guidance', w[:enhancement].to_i],
     ['Inherent', inherent_bonus_of_creature(acc)]].compact +
      (acc ? CreatureModifiers.check_modifiers(acc, 'attack_checks') : []) +
      attack_target_bonuses(target, payload['attack_kind'], payload['defense'], unaware: encounter_state.unaware?(target), types: weapon_damage_types(w))
  end

  def weapon_damage_types(w) = [*w[:damage_types], w.dig(:enchantment, :damage_type)].compact

  # What they add to its damage, by Bonus Type: { 'competency' => 2, … }. A
  # damage Feat's and Sneak Attack's raise is Competency too. A Circumstance
  # the DM set on the Roll replaces the Roll's own.
  def weapon_damage_parts(acc, w, payload)
    parts = weapon_attack_bonuses(acc, w, payload).group_by { |type, _| type.to_s.downcase }
                                                  .transform_values { |list| DiceResolution.net_modifier(list) }
    set = payload.dig('attacker', 'circumstance')
    parts['circumstance'] = set.to_i unless set.nil?
    raise_by = (acc ? Feats.competency(acc, 'weapon_damage', weapon_groups: w[:groups]) : 0) + sneak_attack_raise(acc, payload)
    parts['competency'] = parts['competency'].to_i + raise_by
    parts.reject { |_, n| n.zero? }
  end

  # Sneak Attack (talents.yaml): a Training Bonus to weapon damage against a
  # flat-footed target — one that declares no defense and has no Uncanny Dodge.
  # Training stacks with the Martial Prowess and Focus bonuses. The 30-foot
  # limit is the DM's call.
  def sneak_attack_raise(acc, payload)
    sneak = sneak_attack_bonus(acc)
    sneak.positive? && flatfooted_target?(payload) ? sneak : 0
  rescue StandardError
    0
  end

  def sneak_attack_bonus(acc)
    g = acc && acc.granted_abilities.find { |x| x[:name].to_s == 'sneak_attack' } or return 0
    cls   = g[:source].to_s[/\Aclass:(.+)\z/, 1]
    level = cls ? acc.level_for_class(cls) : acc.total_level
    formula = (Abilities.catalog.ability('Sneak Attack') || {}).dig('trigger', 'effect', 'damage') || '1'
    Abilities::Formula.evaluate(formula.to_s, 'level' => level).to_i
  rescue StandardError
    0
  end

  def flatfooted_target?(payload)
    choice = (payload['defense'] || {})['choice'].to_s
    return false unless choice.empty? || choice == 'none'
    target = encounter_state.combatant(payload['target_id'].to_i) or return false
    !flatfooted_immune?(Creatures.lookup(target[:creature_id]))
  rescue StandardError
    false
  end

  # "Strength" for a formula such as "str / 4": the DM tablet's damage card
  # names the base damage by the attribute it comes from.
  def damage_formula_label(formula)
    key = formula.to_s[/\b(str|dex|con|int|wis|cha)\b/]
    key ? SAVE_ATTRIBUTES[key] : 'Base'
  end

  # Power Attack on a melee attack: [dice held back, damage they add]. Dice
  # held back and dice rolled together stay within the weapon's Dice Cap.
  def power_attack(acc, w, asked, rolled)
    per = acc ? Feats.power_attack_damage(acc) : 0
    return [0, 0] if per.zero? || w[:ranged]
    held = [[asked.to_i, weapon_roll_inputs(acc, w)[:dice_cap].to_i - rolled.to_i].min, 0].max
    [held, held * per]
  end

  # What a Spell's strike deals before its net Successes
  # (abilities_design.md → Spell damage): the version's Quarter or Half Mod +
  # every bonus on the strike's roll. 0 when the entry is gone.
  def spell_strike_damage(payload, combatant_id, spell_name)
    cast = strike_cast(combatant_id, spell_name) or return 0
    variant = (spell_variant_definition(spell_name, cast[:tier]) rescue nil) || {}
    Encounter::Cast.default_spell_damage(casting_stat: cast[:stat], damage_mod: variant['damage_mod'],
                                         bonus: roll_bonus_total(strike_bonuses(payload, cast, spell_name),
                                                                 payload.dig('attacker', 'circumstance')))
  end

  # The bonuses and penalties of a Spell's strike, as the attack builder puts
  # them on its roll: its +N (a Spiritual Weapon's; a Strike Block has none),
  # the casting Skill's, Inherent, and the target's state.
  def strike_bonuses(payload, cast, spell_name)
    own    = spell_strike_spec(spell_name) ? [] : [['Guidance', cast[:tier].to_i]]
    checks = CreatureModifiers.check_modifiers(cast[:caster], 'attack_checks')
    target = payload['target_id'].to_i
    [['Competency', cast[:competency]], ['Inherent', inherent_bonus_of_creature(cast[:caster])]] + own +
      Array(cast[:skill_modifiers]) + checks +
      attack_target_bonuses(target, 'melee', payload['defense'], unaware: encounter_state.unaware?(target))
  end

  # The cast behind a Spell's strikes: its Tier, and its caster's casting stat
  # and Competency. nil when the entry is gone.
  def strike_cast(combatant_id, spell_name)
    combatant = encounter_state.combatant(combatant_id) or return nil
    entry = Array(combatant[:concentration]).find do |e|
      e[:mode].to_s == 'auto' && e[:spell_name].to_s == spell_name.to_s
    end
    return nil unless entry
    acc   = Creatures.lookup(combatant[:creature_id]) rescue nil
    skill = entry[:cast_skill].to_s
    attr  = (Proficiencies.attribute_for(skill) || :cha)
    cstat = (acc&.attribute_value(attr) rescue 0).to_i
    inputs = skill.empty? ? {} : roll_inputs_for(acc, skill)
    comp  = inputs[:competency_modifier]
    { tier: entry[:spell_tier], stat: cstat, competency: comp ? comp[1].to_i : 0, caster: acc, skill: skill,
      skill_modifiers: inputs[:skill_modifiers] }
  end

  # An Affliction's potency before the net Successes (conditions_design.md →
  # Afflictions): the damage the Spell deals, or would, + twice its Tier.
  def spell_affliction_base(damage, tier)
    damage + (Creatures::Config.tier_multiplier(tier) * 2).floor
  end

  def inherent_bonus_of_creature(acc)
    Encounter::Attack.inherent_amount(Creatures::Config.tier_minimum_inherent_bonus, (acc&.tier rescue 0).to_i)
  end

  POST_ROLL_REACTIONS = {
    'danger_sense'    => 'Danger Sense',
    'primal_tenacity' => 'Primal Tenacity'
  }.freeze

  # The talents catalog's names of what a Creature is granted: a Class grants
  # `primal_tenacity`, the catalog lists it as Primal Tenacity.
  def granted_ability_names(acc)
    (acc&.granted_abilities || []).map { |g| CreatureSheet.titleize_ability(g[:name]) }
  rescue StandardError
    []
  end

  def attach_defender_reactions(result, payload)
    return result if result[:ok] == false
    return result unless result[:damage].to_i.positive?
    choice = (payload['defense'] || {})['choice'].to_s
    return result unless choice.empty? || choice == 'none'
    c   = encounter_state.combatant(payload['target_id'].to_i) or return result
    return result unless (encounter_state.creature_can_react?(c[:id]) rescue true)
    acc = Creatures.lookup(c[:creature_id]) rescue nil
    abilities = granted_ability_names(acc)
    mana_left = combatant_mana_left(c[:creature_id], acc)
    raging    = creature_raging?(c[:creature_id])
    avail = POST_ROLL_REACTIONS.filter_map do |key, name|
      next unless abilities.include?(name)
      next if name == 'Primal Tenacity' && !raging
      cost = reaction_mana_cost(name)
      next unless mana_left.nil? || mana_left >= cost
      mod = Array((Abilities.catalog.ability(name) rescue nil)&.dig('modifiers')).first || {}
      { key: key, name: name, mana_cost: cost, label: "#{name} (#{cost} mana)",
        target: mod['target'].to_s, type: mod['type'].to_s, amount: mod['add'].to_i }
    end
    result.merge(defender_reactions_available: avail)
  end

  TIMELY_INSPIRATION = 'Timely Inspiration'.freeze

  # Who may answer an attack on an ally with Timely Inspiration: a Combatant
  # that knows it, can react, and can pay its Mana and the Reaction minimum.
  def timely_inspirers(attacker)
    encounter_state.combatants.filter_map do |c|
      next if c[:id] == attacker[:id]
      next unless (encounter_state.creature_can_react?(c[:id]) rescue true)
      acc = Creatures.lookup(c[:creature_id]) rescue nil
      version = acc && inspiration_version(acc) or next
      cost = mana_cost_for_tier(version[:tier])
      left = combatant_mana_left(c[:creature_id], acc)
      next if left && left < cost
      skill = (cast_skill_choices(acc, TIMELY_INSPIRATION).max_by { |k| roll_inputs_for(acc, k)[:dice_cap].to_i } ||
               cast_skill_for(acc, nil, TIMELY_INSPIRATION))
      ri  = roll_inputs_for(acc, skill)
      cap = [ri[:dice_cap].to_i, (encounter_state.combat_pool_remaining(c[:id]) rescue 0).to_i].min
      next if cap < Encounter::Config.reaction_action_minimum
      { id: c[:id], name: tracker_name(c), is_pc: creature_is_pc?(c[:creature_id]), tier: (acc.tier rescue 0).to_i,
        cap: cap, competency: ri[:competency_modifier], skill_mods: Array(ri[:skill_modifiers]), mana_cost: cost,
        spell_name: version[:name] }
    end
  rescue StandardError
    []
  end

  # The highest version a Creature knows that aids the check: Tier 0 only
  # gives a bonus, so it rolls nothing.
  def inspiration_version(acc)
    known = (acc.granted_abilities rescue []).map { |g| g[:name].to_s }
    Creatures::SpellPoints.versions(TIMELY_INSPIRATION).select do |v|
      v[:tier].positive? && (known.include?(v[:name]) || known.include?(v[:name].downcase.tr(' ', '_')))
    end.last
  end

  # The highest Healing Word version a Combatant knows, with what it does:
  # { spell_name:, tier:, per_success:, cap:, temp_hp:, mana_cost: }, or nil.
  def healing_word_version(combatant)
    acc = Creatures.lookup(combatant[:creature_id]) rescue nil
    return nil unless acc
    known = (acc.granted_abilities rescue []).map { |g| g[:name].to_s }
    best = Creatures::SpellPoints.versions('Healing Word').select { |v| known.include?(v[:name]) }.last or return nil
    l = Abilities.lookup('Healing Word', axis_index: best[:axis]) || {}
    eh = l['effect_hash'] || {}
    { spell_name: best[:name], tier: best[:tier], per_success: eh['prevented_per_success'].to_i,
      cap: eh['prevention_cap'].to_i, temp_hp: eh['temp_hp'] ? true : false, mana_cost: mana_cost_for_tier(best[:tier]) }
  rescue StandardError
    nil
  end

  # Allies of a hit target (its own side, the target included) who can answer
  # with Healing Word and can pay its Mana.
  def healing_word_casters(target_id)
    t = encounter_state.combatant(target_id.to_i) or return []
    side = creature_is_pc?(t[:creature_id])
    encounter_state.combatants.filter_map do |c|
      next unless creature_is_pc?(c[:creature_id]) == side
      next unless (encounter_state.creature_can_react?(c[:id]) rescue true)
      hw = healing_word_version(c) or next
      acc = Creatures.lookup(c[:creature_id]) rescue nil
      left = combatant_mana_left(c[:creature_id], acc)
      next if left && left < hw[:mana_cost]
      cap = hw[:cap].positive? ? ", up to #{hw[:cap]}" : ''
      what = hw[:temp_hp] ? "#{hw[:per_success]} temporary HP" : "prevents #{hw[:per_success]}"
      hw.merge(caster_id: c[:id], caster_name: tracker_name(c),
               label: "#{tracker_name(c)} — #{hw[:spell_name]} (#{what} per success#{cap}; #{hw[:mana_cost]} mana)")
    end
  end

  # On a preview whose hit lands, offer the Healing Word step.
  def attach_healing_word(result, payload)
    return result if result[:ok] == false || result[:damage].to_i <= 0
    casters = healing_word_casters(payload['target_id'])
    casters.empty? ? result : result.merge(healing_word_available: casters)
  end

  # Fill a chosen Healing Word reaction from the caster's highest version.
  def enrich_healing_word!(payload)
    hw = payload['healing_word']
    return payload.delete('healing_word') unless hw.is_a?(Hash) && hw['caster_id'].to_i.positive?
    c = encounter_state.combatant(hw['caster_id'].to_i)
    v = c && healing_word_version(c)
    return payload.delete('healing_word') unless v
    payload['healing_word'] = hw.merge(v.transform_keys(&:to_s))
  end

  def enrich_attack_reactions!(payload)
    enrich_healing_word!(payload)
    if payload['inspiration'].is_a?(Array)
      payload['inspiration'] = payload['inspiration'].select { |x| x.is_a?(Hash) && x['id'] }.map do |x|
        c = encounter_state.combatant(x['id'].to_i)
        acc = c && (Creatures.lookup(c[:creature_id]) rescue nil)
        version = acc && inspiration_version(acc)
        x.merge('mana_cost' => version ? mana_cost_for_tier(version[:tier]) : 0)
      end
    end
    dfn = payload['defense']
    if dfn.is_a?(Hash) && dfn['choice'].to_s == 'better_lucky'
      cost = reaction_mana_cost('Better Lucky Than Good')
      dfn['mana_cost'] = cost
    end
    keys = Array(payload['defender_reactions'])
    return if keys.empty?
    payload['defender_reactions'] = keys.filter_map do |key|
      name = POST_ROLL_REACTIONS[key.to_s] or next
      mod  = Array((Abilities.catalog.ability(name) rescue nil)&.dig('modifiers')).first || {}
      cost = reaction_mana_cost(name)
      { 'key' => key.to_s, 'name' => name, 'mana_cost' => cost,
        'target' => mod['target'].to_s, 'type' => mod['type'].to_s, 'amount' => mod['add'].to_i }
    end
  end

end
