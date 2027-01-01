# JSON API for the Android app (docs/project/android_app.md).
#
# The app is a player device: it is identified like any browser, by the
# `crimson_device_id` cookie (lib/routes/devices.rb), and shows the Character
# the DM assigned to that device on the Status page. Every endpoint answers
# for that Character only, with the same player visibility rules the web pages
# use (enemy vitals redacted, Chronicle entries filtered per Character, no DM
# descriptions).
#
# Inventory changes reuse the web routes unchanged (/inventory/equip,
# /inventory/unequip, /inventory/discard, /inventory/claim,
# /inventory/claim_equip), so the app can do exactly what the web sheet does.
# Public Skill Rolls go to the web's POST /dm/roll.
#
# A turn request (POST /api/turn/requests) spends nothing: it is listed on the
# DM's turn panel, and the DM resolves it through the normal flow.

helpers do
  # Halt with a JSON body. Accepts a Hash or bare keywords (`api_json(ok: true)`);
  # `status:` is the HTTP status, never a body field.
  def api_json(obj = {}, status: 200, **fields)
    content_type :json
    halt status, JSON.generate(obj.merge(fields))
  end

  def api_error(status, error, **extra)
    api_json({ ok: false, error: error }.merge(extra), status: status)
  end

  # The assigned Character's accessor, or halt with `unassigned`.
  def api_character!
    cid = assigned_character_id
    api_error(409, 'unassigned', device: assignment_short_id(current_device_id)) unless cid
    acc = (Creatures.lookup(cid) rescue nil)
    api_error(409, 'unassigned', device: assignment_short_id(current_device_id)) unless acc
    acc
  end

  # The Downtime bar's clock (docs/project/android_app.md → Social Encounter): the date, the
  # minute of the day for the sun or moon's place, and the bar's title — the Scene's name, else
  # the Phase's.
  def api_clock_view
    ts  = Chronicle.store.timestamp.transform_keys(&:to_sym)
    cal = Timekeeping.calendar_date(ts[:day_index])
    hh, mm, = Timekeeping.time_of_day(ts[:round_of_day]).split(':').map(&:to_i)
    scene = encounter_state.phase == :social && (current_scene rescue nil)
    { date: "#{cal[:day_of_week]}, #{cal[:day_of_month]} #{Timekeeping.month_name(cal[:month])} #{cal[:year]}",
      minute: hh * 60 + mm,
      title: scene ? scene['title'].to_s : encounter_phases.to_h[encounter_state.phase].to_s }
  rescue StandardError
    nil
  end

  def api_time_label(ts)
    ts  = ts.transform_keys(&:to_sym)
    cal = Timekeeping.calendar_date(ts[:day_index])
    hh, mm, = Timekeeping.time_of_day(ts[:round_of_day]).split(':')
    "#{cal[:day_of_week]}, #{cal[:day_of_month]} #{Timekeeping.month_name(cal[:month])} #{cal[:year]} · #{hh}:#{mm}"
  rescue StandardError
    nil
  end

  # A Roll the app can throw as-is: Dice Count, final TN and Starting Value
  # are computed here (Dice Resolution), so the app never re-derives them.
  def api_roll(name, dice_count, bpl, ranks: 0)
    tn = DiceResolution.compute_target_number(bpl)
    { name: name, dice_count: dice_count.to_i, tn: tn[:tn], starting_value: tn[:starting_value],
      base_tn: DiceResolution.config.base_target_number, bonus_penalty_list: bpl, ranks: ranks.to_i }
  end

  def api_competency(bonus)
    bonus.to_i.zero? ? [] : [['Competency', bonus.to_i]]
  end

  def api_skill_row(acc, s)
    r = CreatureSheet.skill_roll(acc, s[:key])
    s.merge(roll: r && { name: r[:roll_name], dice_count: r[:dice_count], tn: r[:tn], starting_value: r[:starting_value],
                         base_tn: r[:base_tn], bonus_penalty_list: r[:bonus_penalty_list], ranks: r[:ranks],
                         prowess: r[:prowess], fumble_threshold: r[:fumble_threshold] })
  end

  # docs/project/android_app.md → Initiative
  def api_skill_categories(acc)
    rows = CreatureSheet.all_skills(acc).to_h { |s| [s[:key], s] }
    CreatureSheet.skill_categories(acc).filter_map do |c|
      # Trained Skills first, then the rest (troubleshooting T-11).
      skills = c[:keys].filter_map { |k| rows[k] && api_skill_row(acc, rows[k]) }
                       .each_with_index.sort_by { |s, i| [s[:trained] ? 0 : 1, i] }.map(&:first)
      skills = api_lore_any(skills)
      { name: c[:name], skills: skills } unless skills.empty?
    end
  end

  # One Lore (any) button in place of each Lore: the DM picks which Lore when
  # approving (author, 2026-12-16; lib/routes/check_requests.rb).
  def api_lore_any(skills)
    lores, rest = skills.partition { |s| s[:key].to_s.start_with?('lore_') }
    return skills if lores.empty?
    at = skills.index(lores.first)
    any = { key: 'lore_any', name: 'Lore (any)', attribute: lores.first[:attribute], ranks: 0, trained: false,
            dice: 0, bonus: 0, roll: { name: 'Lore check', lore_any: true, dice_count: 0, tn: 0, starting_value: 0,
                                       bonus_penalty_list: [] } }
    rest.insert([at, rest.length].min, any)
  end

  # The Items section of the app's sheet: /api/inventory's shape, plus each
  # item's description for its card.
  def api_sheet_inventory(acc)
    data = inventory_stub_data(acc.id)
    cat = Equipment.catalog
    stacks = Equipment.instance.get_inventory("creature:#{acc.id}")
    party  = Equipment.instance.get_inventory('party')
    describe = lambda do |rows, list|
      rows.map do |r|
        s = list[r[:index]]
        desc = s && (Equipment::Details.item_details(s, cat)[:description] rescue nil)
        mech = s && ItemMechanics.for(s, cat)
        r.merge(description: desc.to_s, kind: mech && mech[:kind], mechanics: mech ? mech[:lines] : [],
                magic: !!(s && ItemMechanics.magic?(s, cat)))
      end
    end
    { creature_id: acc.id, manageable: manageable_creature?(acc.id.to_s),
      equipped: describe.call(data[:equipped], stacks), inventory: describe.call(data[:inventory], stacks),
      sell: describe.call(data[:sell], party) }
  rescue StandardError
    nil
  end

  # The Skills the Creature draws Rituals with, by label: Ritual Casting's;
  # Arcana for a Wizard and an Arcane Trickster, and any Craft for a Wizard;
  # Invocation with a Cleric's Sacred Rites (abilities_design.md → Rituals).
  def api_ritual_skills(acc)
    skills = Feats.held(acc).select { |f| f[:name].to_s == 'Ritual Casting' }.filter_map { |f| f[:skill] }
    classes = (acc.record[:classes] || {}).keys.map(&:to_s)
    skills << 'arcana' if classes.intersect?(%w[wizard arcane_trickster])
    skills << 'craft_' if classes.include?('wizard')
    skills << 'invocation' if Array(acc.granted_abilities).any? { |g| g[:name].to_s == 'sacred_rites' }
    skills.map(&:to_s).uniq.map { |s| Feats.skill_label(s) }
  rescue StandardError
    []
  end

  def api_sheet(acc)
    d = CreatureSheet.build(acc)
    h = d[:header]
    v = d[:vitals]
    # The math behind each number (SheetMath), for the app's "?". It names
    # the Tier, so a Creature whose Tier is hidden gets none.
    explain = !h[:hide_tier]
    attributes = Array(d[:attributes_table]).map do |a|
      score = a[:score]
      parts = SheetLayout.attribute_parts(acc, a[:key], score)
      save_rate = SheetLayout.rate_letter(acc, "#{a[:key]}_save")
      row = { key: a[:key].to_s, label: a[:attr], score: score, description: SheetLayout.attribute_description(a[:attr]),
              **SheetLayout.attribute_change(parts), parts: SheetLayout.parts_text(parts),
              save_rate: SheetLayout.rate_name(save_rate), save_ranks: a.dig(:save, :ranks).to_i,
              check: api_roll("#{a[:attr]} check", a.dig(:check, :dice), api_competency(a.dig(:check, :bonus))),
              save:  api_roll("#{a[:attr]} save", a.dig(:save, :dice),
                              api_competency(a.dig(:save, :bonus)) + SheetMath.save_modifiers(a),
                              ranks: a.dig(:save, :ranks)) }
      next row unless explain
      row.merge(math: SheetMath.attribute(a), check_math: SheetMath.check(a), save_math: SheetMath.save(acc, a))
    end
    skills = CreatureSheet.all_skills(acc).map do |s|
      row = api_skill_row(acc, s).merge(rate: SheetLayout.rate_letter(acc, s[:key]), **SheetLayout.skill_detail(acc, s[:key]))
      explain ? row.merge(math: SheetMath.skill(acc, s[:key])) : row
    end
    {
      ok: true,
      id: acc.id, name: h[:name], player: h[:player], summary: h[:summary],
      title: SheetLayout.header(acc, (h[:hide_tier] ? nil : h[:tier])),
      icon: acc.creature_token, portrait: acc.portrait,
      levels_to_take: owed_levels(acc),
      # The DM's Spot Check: what the player still confirms on their own sheet (docs/project/spot_check.md).
      spot_checks: (!dm_device? && assigned_character_id.to_s == acc.id.to_s ? SpotChecks.open(acc.id) : []),
      tier: (h[:hide_tier] ? nil : h[:tier]),
      vitals: {
        hp: v[:hp], temp_hp: v[:temp_hp].to_i, mana: v[:mana], toxicity: v[:toxicity],
        damage_reduction: v[:damage_reduction].to_i, damage_resilience: v[:damage_resilience].to_i,
        combat_pool: v[:combat_pool].to_i,
        math: (explain ? SheetMath.vitals(acc, v) : {}),
        cards: (explain ? SheetCards.build(acc, v) : {})
      },
      speed: d[:speed], initiative_dice: d.dig(:initiative, :dice_count), perception: d[:perception],
      attributes: attributes, skills: skills,
      abilities: Array(d[:abilities]).map { |a| { name: a[:name], description: a[:description].to_s, pending: !!a[:pending] } },
      ritual_skills: api_ritual_skills(acc),
      spells: Array(d[:spells]).map { |g| { tier: g[:tier], names: Array(g[:names]), details: Array(g[:names]).map { |n| api_spell_card(n) } } },
      active_effects: Array(d[:active_effects]),
      afflictions: Array(d[:afflictions]),
      conditions: SheetLayout.conditions(acc, d[:active_effects], d[:afflictions]),
      spellbooks: SheetLayout.spellbooks(acc).map do |b|
        b.merge(groups: b[:groups].map { |g| g.merge(details: Array(g[:names]).map { |n| api_spell_card(n) }) },
                # The same Spells by Spell group, for the tablet's grid (v0.242+).
                families: api_spell_families(b[:groups].flat_map { |g| Array(g[:names]) }))
      end,
      prayers: CreatureSheet.spell_groups(CreatureSheet.sacred_rites_keys(acc)).map do |g|
        { tier: g[:tier], names: Array(g[:names]), details: Array(g[:names]).map { |n| api_spell_card(n) } }
      end,
      prayer_families: api_spell_families(CreatureSheet.spell_groups(CreatureSheet.sacred_rites_keys(acc)).flat_map { |g| Array(g[:names]) }),
      perception_prowess: skills.find { |s| s[:key] == 'perception' }&.dig(:prowess_value),
      inventory: api_sheet_inventory(acc)
    }
  end

  # --- Turn options ----------------------------------------------------------

  def api_category_for_cost(cost)
    case cost.to_i
    when Encounter::Config.free_action_minimum  then 'free'
    when Encounter::Config.bonus_action_minimum then 'bonus'
    else 'main'
    end
  end

  # The skill a turn option rolls, for the app: its name, Dice Cap and bonus
  # (the Competency Modifier's value, 0 when there is none).
  def api_skill_view(name, dice_cap, competency)
    { name: name.to_s, dice: dice_cap.to_i, bonus: (competency ? competency[1].to_i : 0) }
  end

  # The dice counts the Special builder offers for a channeled Ability.
  def special_dice_counts(combatant, ability)
    blob = special_builder_blob(combatant, ability)
    step = blob[:steps].find { |st| st[:key] == 'dice' } or return []
    opts = step[:options] || Array((step[:options_map] || {}).values.first)
    opts.reject { |o| o[:kind] == 'info' }.map { |o| o[:value].to_i }.uniq.sort
  rescue StandardError
    []
  end

  def api_dice_choices(range, pool, speed: 0)
    range.map { |n| { dice: n, pool_cost: speed + n, affordable: speed + n <= pool } }
  end

  # The player's options for their turn, built from the same server code as
  # the DM's turn menu (turn_action_stub.md): equipped weapons with their
  # Martial Dice Cap, Move, known + Wand/Ring Spells, carried Potions/Scrolls,
  # usable Special Abilities, active persistent Spells, and End Turn.
  def api_turn_options(combatant)
    es   = encounter_state
    acc  = (Creatures.lookup(combatant[:creature_id]) rescue nil)
    pool = (es.combat_pool_remaining(combatant[:id]) rescue 0) || 0
    mana = combatant_mana_left(combatant[:creature_id], acc)
    can_act = (es.creature_can_act?(combatant[:id]) rescue true)
    out = []
    end_turn = { key: 'end_turn', label: 'End Turn', name: 'End Turn', kind: 'end_turn', category: 'free',
                 detail: 'Finish your turn.', dice: [], pool_cost: 0, mana_cost: 0, disabled: false }
    return [end_turn] unless can_act && acc

    weapons = attack_weapons(combatant, acc)
    # A held first claw leaves only the second, at the same target
    # (encounter_design.md → Rend → Hold), as in the Attack builder.
    rend = es.rend_held(combatant[:id])
    attacks = rend ? weapons.select { |w| w[:item_type] == Encounter::State::RENDING_WEAPON } : weapons
    attacks.each do |w|
      # Ammunition (or a thrown weapon) not in hand is drawn with the attack:
      # the Draw Cost on top of the Speed (encounter_design.md → Draw).
      draw  = es.draw_cost_for(combatant[:id], w[:draw])
      base  = [w[:speed].to_i, 0].max
      speed = base + draw
      cap   = w[:dice_cap].to_i
      held  = w[:draw] && draw.zero? ? " \u2014 #{w[:draw][:thrown] ? 'in hand' : "#{w[:draw][:label]} ready"}" : ''
      out << { key: "attack:#{w[:item_type]}", label: "Attack: #{w[:display_name]}", name: w[:display_name].to_s,
               kind: 'attack', category: 'main', tier: nil, ranged: !!w[:ranged],
               # The weapon's own icon, for its tile in the app's Mundane section.
               icon: (item_icon_web_path(w[:base_type] || w[:item_type]) rescue nil),
               skill: api_skill_view('Martial', cap, w[:competency]), speed: speed,
               detail: "Speed #{base}#{" + #{draw} to draw" if draw.positive?} + 1 per die#{held}",
               dice: api_dice_choices(Encounter::Config.main_action_minimum..cap, pool, speed: speed), pool_cost: nil, mana_cost: 0 }
      out.last[:not_targets] = seen_combatants(keep: combatant[:id]).map { |c| c[:id] } - [rend[:target_id].to_i] if rend
    end

    out.concat(weapon_draw_options(combatant))

    # Draw in advance: a Free Action on the player's own turn, one option per
    # piece that is not in hand. Only one is held ready.
    draw_cost = Encounter::Config.draw_cost
    ready_now = ready_draw_label(combatant)
    weapons.filter_map { |w| w[:draw] }.uniq { |d| d[:key] }.each do |d|
      next if es.drawn?(combatant[:id], d)
      out << { key: "draw:#{d[:key]}", label: "Draw #{d[:label]}", name: "Draw #{d[:label]}", kind: 'draw', category: 'free',
               tier: nil, ranged: true, icon: SpellIcons.web_path('Draw ammunition'),
               detail: "Stays ready until you use it.#{" Puts the #{ready_now} away." if ready_now}",
               dice: [], pool_cost: draw_cost, mana_cost: 0 }
    end

    # Combat Maneuvers (combat_maneuvers_design.md): Bull Rush, Steal, Disarm.
    out.concat(maneuver_turn_options(combatant))

    move = Encounter::Config.move_cost
    move_opt = { key: 'move', label: 'Move', name: 'Move', kind: 'move', category: 'main',
                 icon: SpellIcons.web_path('Move') || (item_icon_web_path('Boots') rescue nil),
                 detail: "Costs #{move} Combat Pool dice", dice: [], pool_cost: move, mana_cost: 0 }
    move_opt[:disabled_reason] = 'you cannot move' unless es.can_move?(combatant[:id])
    move_opt[:disabled_reason] ||= 'you took a Five-Foot Step this turn' if combatant[:stepped]
    out << move_opt
    step_opt = { key: 'five_foot_step', label: 'Five-Foot Step', name: 'Five-Foot Step', kind: 'five_foot_step', category: 'free',
                 icon: SpellIcons.web_path('Five-Foot Step') || (item_icon_web_path('Boots') rescue nil),
                 detail: "#{Atlas::Config.feet_per_square} ft. No Move this turn.", dice: [], pool_cost: 0, mana_cost: 0 }
    (why = es.five_foot_step_refusal(combatant[:id])) && step_opt[:disabled_reason] = why
    out << step_opt

    castable = lambda do |sp, kind, prefix|
      min    = sp[:action_min].to_i
      cap    = sp[:dice_cap].to_i
      rolled = sp[:requires_roll] || sp[:reservoir]
      skill  = Encounter::Special.pretty_skill(sp[:skill].to_s)
      # The Tier is not written out: the app colours the spell name by Tier
      # (ui_conventions.md → Tier Colors), so it is sent as `tier`.
      parts = []
      parts << "#{sp[:mana_cost]} mana" if sp[:mana_cost].to_i.positive?
      parts << "wand: #{sp[:wand][:charges]} of #{sp[:wand][:max]} charges" if sp[:wand]
      # A Long Cast is only begun: its dice are paid as its check is rolled.
      parts << (rolled ? '1 Combat Pool die per die rolled' : "costs #{min} Combat Pool dice") unless sp[:begins]
      if sp[:cast_time]
        parts << "takes #{sp[:cast_time]}: no actions or reactions while casting#{', then you finish it' if sp[:begins]}"
      end
      parts << "\u00d7#{sp[:quantity]} carried" if sp[:quantity].to_i > 1
      verb = if sp[:finishing] then 'Finish'
             else kind == 'item' ? 'Use' : 'Cast'
             end
      # A held cast's channel names itself: "Heal Petty Wounds (channel: Olga)".
      own = Array(sp[:held_targets])
      opt = { key: "#{prefix}:#{sp[:key]}", label: (sp[:channeling] ? sp[:display].to_s : "#{verb}: #{sp[:display]}"),
              name: sp[:display].to_s, kind: kind, tier: sp[:tier].to_i,
              skill: (rolled ? api_skill_view(skill, cap, sp[:competency]) : nil), speed: 0,
              # Beginning a Long Cast is a Main Action, though it spends no dice yet.
              category: (if sp[:begins] then 'main'
                         elsif sp[:reaction] then Encounter::Special::REACTION
                         else api_category_for_cost(min)
                         end), detail: parts.join(" \u00b7 "),
              description: (sp[:channel_text].to_s.empty? ? api_spell_description(sp[:name], (sp[:tier] if kind == 'item')) : sp[:channel_text]),
              dice: rolled ? api_dice_choices(min..[cap, min - 1].max, pool) : [],
              pool_cost: rolled ? nil : min, mana_cost: sp[:mana_cost].to_i,
              # What the player must point it at: a creature (target picker),
              # themselves, an object, an area the DM places on the map,
              # nothing at all — or, for a channel, the creatures its cast
              # acted on (`held`: nothing is asked).
              target: (if sp[:aimed_at] == 'point' || (sp[:aimed_at] == 'object' && sp[:area]) then 'point'
                       elsif sp[:self_only] || sp[:around] || own == [combatant[:id]] then 'self'
                       elsif !own.empty? then 'held'
                       elsif sp[:area] && !sp[:burst] && !sp[:creature_area] then 'area'
                       elsif sp[:no_target] then 'none'
                       elsif sp[:object_target] then 'object'
                       else 'creature'
                       end) }
      # Magic toxicity it adds to the user: a potion's (or oil's) own and its Spell's.
      if kind == 'item' && sp[:item]
        tox = item_toxicity_on(sp[:item][:form], sp[:item][:tier], sp[:name], acc)
        opt[:toxicity] = tox if tox.positive?
      end
      # A Consumable's tile on the tablet: its picture and how many are carried.
      opt.merge!(icon: sp[:item][:icon], quantity: sp[:quantity].to_i) if kind == 'item' && sp[:item]
      # A Potion's or Scroll's card: its Spell's Range, Duration and Save, and
      # the Spell with what its channel does (action_panel.md → Action card ③ ④).
      if kind == 'item'
        card = api_spell_card(sp[:name])
        opt[:meta] = card[:meta].to_s
        opt[:description] = card[:description] unless card[:description].to_s.empty?
      end
      # A Bard picks which Perform Skill casts it; the first is the default.
      if rolled && Array(sp[:skill_options]).size > 1
        opt[:skills] = sp[:skill_options].map do |so|
          api_skill_view(so[:label], so[:dice_cap], [nil, so[:bonus]]).merge(key: so[:skill].to_s)
        end
      end
      # Asked for on anyone's turn (encounter_design.md → A Reaction Spell).
      opt[:reacts] = true if sp[:reaction] && !sp[:own_trigger]
      opt[:hostile] = true if sp[:hostile]
      opt[:disabled_reason] = sp[:suppressed]
      opt[:disabled_reason] ||= 'not enough Mana' unless sp[:affordable]
      opt[:disabled_reason] ||= "Dice Cap #{cap} is below the #{min}-dice minimum" if rolled && cap < min
      opt.merge!(api_spell_tile_fields(sp[:name])) if kind == 'cast' && !sp[:channeling]
      opt[:tile_spell] = sp[:name].to_s if kind == 'cast' && sp[:channeling]
      opt
    end
    spells = spell_castables(combatant, acc, pool, mana)
    spells.each { |sp| out << castable.call(sp, 'cast', 'cast') }
    finish_keys = spells.select { |sp| sp[:finishing] }.map { |sp| "cast:#{sp[:key]}" }
    mark_suppressed(combatant, acc, consumable_castables(combatant, acc, pool)).each { |sp| out << castable.call(sp, 'item', 'item') }

    Array((es.special_options(combatant[:id]) rescue [])).each do |s|
      cost = s[:action_cost].to_i
      # A channeled Ability (Bardic Performance) offers the DM's Special
      # builder's dice counts (its Performance Dice Cap / Combat Pool bound).
      channel = s[:channeled] ? special_dice_counts(combatant, s[:name]) : []
      opt = { key: "special:#{s[:name]}", label: s[:label].to_s, name: s[:label].to_s, kind: 'special', category: s[:activation].to_s,
              detail: s[:summary].to_s, mana_cost: s[:mana_cost].to_i, **api_ability_icon(s[:name].to_s),
              dice: channel.map { |n| { dice: n, pool_cost: n, affordable: n <= pool } },
              pool_cost: s[:channeled] ? nil : cost }
      opt[:category] = 'main' unless %w[main bonus free minute].include?(opt[:category])
      opt[:disabled_reason] = s[:disabled_reason] if s[:disabled]
      out << opt
    end

    # End Rage: only while raging; takes 1 minute, approved by the DM.
    if (es.raging?(combatant[:creature_id]) rescue false)
      out << { key: 'special:End Rage', label: 'End Rage', name: 'End Rage', kind: 'special', category: 'minute',
               detail: "Ends your rage. You are exhausted for #{Encounter::Config.rage_exhaustion_minutes} minutes.", dice: [], pool_cost: 0, mana_cost: 0,
               **api_ability_icon('End Rage') }
    end

    # A conjured weapon's strike is an attack of its own (action_flow.md): a
    # free attack's dice cost nothing and it takes no Main Action
    # (encounter_design.md → Free attacks and blocks are used first).
    strikes = api_strike_options(combatant, acc, pool)
    out.concat(strikes)
    # Retarget (turn_action_stub.md → Active Spells → Retarget): asked of the
    # DM with the new target. Offered once the Spell is aimed at someone — a
    # weapon not yet aimed is pointed by its first strike, for nothing — and
    # never for a Spell of range Self, which stays on its caster.
    retargets = retargetable_spells(combatant).select { |r| r[:aim_id] && !r[:range].casecmp?('self') }
    retarget_cost = Encounter::Config.retarget_cost
    retargets.each do |r|
      aim = es.combatant(r[:aim_id])
      now = aim && "Now #{r[:protects] ? 'protecting' : 'striking'} #{tracker_name(aim)}"
      # Whom the picker leaves out (retarget_refusal).
      skip = [r[:aim_id], (combatant[:id] unless r[:protects])].compact.uniq
      out << { key: "retarget:#{r[:spell_name]}", label: "Retarget: #{r[:spell_name]}", name: "Retarget #{r[:spell_name]}",
               kind: 'retarget', category: 'main', target: 'creature', not_targets: skip, tile_spell: r[:spell_name].to_s,
               detail: [now, "costs #{retarget_cost} Combat Pool dice"].compact.join(" · "),
               dice: [], pool_cost: retarget_cost, mana_cost: 0 }
    end
    Array((active_persistent_spells(combatant) rescue [])).each do |e|
      # A cast kept up by hand has its own channel option, and ends when it is not channeled.
      next if e[:channel] || aimed_spell?(e[:spell_name].to_s)
      strike = strikes.any? { |o| o[:spell] == e[:spell_name].to_s }
      # What has no option of its own is asked of the DM, who does it by hand.
      # Ending a Spell takes no action; only a Refill does (turn_action_stub.md → Active Spells).
      # A strike Spell's attack is its "(channel)", so this one only ends it.
      refill = e[:mode].to_s == 'reservoir'
      name = strike ? "End: #{e[:spell_name]}" : "#{e[:spell_name]} (#{e[:unbroken] ? 'active' : 'conc'})"
      out << { key: "active:#{e[:spell_name]}", label: strike ? name : "#{name.delete_suffix(')')}#{e[:free_note]})", name: name,
               kind: 'active_spell', category: 'free', tile_spell: e[:spell_name].to_s,
               detail: "Ends this Spell.#{' The DM refills it.' if refill}",
               dice: [], pool_cost: 0, mana_cost: 0 }
    end

    # Break Free (encounter_design.md → Break Free): an Athletics or Acrobatics check the
    # player rolls, its dice paid from the Combat Pool. While the Condition
    # leaves no other action, nothing else is offered.
    if (held = es.break_free_condition(combatant[:id]))
      needs = break_free_needs(held)
      label = break_free_label(held)
      one   = needs == 1
      after = held[:leaves] ? "#{one ? 'leaves' : 'leave'} you #{condition_label(held[:leaves]).downcase}" : "#{one ? 'frees' : 'free'} you"
      roll  = break_free_roll(combatant) || {}
      comp  = Array(roll[:bonus_penalty_list]).find { |type, _| type.to_s == 'Competency' }
      out.unshift({ key: 'break_free', label: label, name: label, kind: 'break_free', category: 'main',
                    icon: SpellIcons.web_path('Break Free'),
                    skill: api_skill_view(held[:save] ? roll[:roll_name].to_s : CreatureSheet.pretty_skill_name(roll[:skill] || 'athletics'), roll[:dice_count], comp), speed: 0,
                    detail: "1 Combat Pool die per die rolled · #{needs} #{needs == 1 ? 'Success' : 'Successes'} #{after}.",
                    dice: break_free_dice(roll[:dice_count].to_i, pool, save: !!held[:save]), pool_cost: nil, mana_cost: 0 })
      if held[:save]
        out.first[:detail] = "#{held[:main_action] ? '1 Main Action' : 'Your whole turn'} · a made save #{held[:leaves] ? "leaves you #{condition_label(held[:leaves]).downcase}" : 'ends it'}."
        refusal = es.escape_save_refusal(combatant[:id], held)
        refusal = 'needs your whole turn' if refusal.to_s.start_with?('a full turn action')
        out.first[:disabled_reason] = refusal if refusal
      end
      if es.break_free_only?(combatant[:id])
        out.each { |o| o[:disabled_reason] ||= "#{condition_label(held[:name]).downcase}: break free first" unless o[:key] == 'break_free' }
      end
    end

    if es.move_only?(combatant[:id])
      # Ending a Spell takes no action (encounter_design.md → Move only).
      out.each { |o| o[:disabled_reason] ||= 'only a move' unless o[:key] == 'move' || o[:kind] == 'active_spell' }
    end

    # No aggressive actions (encounter_design.md): no attack, no Spell's
    # strike, no aggressive Spell.
    if (calm = aggression_barred_reason(combatant[:id]))
      out.each { |o| o[:disabled_reason] ||= calm if o[:kind] == 'attack' || o[:hostile] }
    end

    # A Long Cast holds its caster (encounter_design.md → While casting):
    # nothing is left but to maintain it or to stop it, which are the
    # player's own calls — or, once its time is up, to finish it.
    held = []
    casting_lines(combatant[:id]).each do |cl|
      out.each { |o| o[:disabled_reason] ||= ['casting', cl[:spell]].compact.join(' ') unless finish_keys.include?(o[:key]) }
      # Maintaining (encounter_design.md → Long Cast): not offered once the turn is given.
      if cl[:maintained] == false
        held << { key: "maintain_cast:#{cl[:spell]}", label: "Maintain: #{cl[:spell]}", name: "Maintain #{cl[:spell]}",
                  kind: 'maintain_cast', category: 'main', detail: 'Takes both Main Actions.', tile_spell: cl[:spell],
                  dice: [], pool_cost: 0, mana_cost: 0, disabled_reason: cl[:maintain_refusal] }.compact
        end_turn[:detail] = "#{cl[:spell]} is not maintained: it ends with your turn."
      end
      label = ['Stop casting', cl[:spell]].compact.join(': ')
      # `condition`: a `casting` laid by hand, which stopping takes off.
      held << { key: "stop_cast:#{cl[:spell] || cl[:condition]}", label: label, name: label, condition: cl[:condition],
                kind: 'stop_cast', category: 'free', detail: cl[:text], dice: [], pool_cost: 0, mana_cost: 0,
                tile_spell: cl[:spell] }.compact
    end
    out.concat(held)

    out << end_turn
    # Reckless Attacks dice already spent: only weapon attacks are left this turn.
    if (es.full_round_dice_spent?(combatant[:id]) rescue false)
      out.each do |o|
        # A Spell's strike is no weapon attack (encounter_design.md → Full round attack).
        next if (o[:kind] == 'attack' && !o[:key].start_with?('strike:')) || !%w[main minute].include?(o[:category].to_s)
        o[:disabled_reason] ||= 'only weapon attacks are left (Reckless Attacks dice spent)'
      end
    end
    out.each { |o| o[:disabled] = !o[:disabled_reason].nil? }
    # Everything one active Spell offers (its strike, Retarget, channel, End…)
    # is one tile on the tablets, under the Spell's icon (android_app.md → Spells).
    out.each { |o| o[:icon] ||= api_spell_icon(o[:tile_spell]) if o[:tile_spell] }
    # An Item keeps its own icon or none; End Turn is the bottom bar's button.
    out.each { |o| o[:icon] ||= SpellIcons.default_path unless %w[item end_turn].include?(o[:kind]) }
    # A sound tied to the action (config/action_sounds.yml): the app offers a
    # button to play it on the device.
    out.each do |o|
      next unless %w[special cast item].include?(o[:kind])
      (snd = ActionSounds.path_for(o[:name])) && o[:sound] = snd
    end
  end

  # One attack option per active Spell that strikes (Spiritual Weapon), with
  # the dice the Spell's own builder offers. While a free attack is left its
  # dice cost nothing and the strike is a Free action.
  def api_strike_options(combatant, acc, pool)
    es = encounter_state
    active_spell_strikes(combatant).uniq { |sw| sw[:spell_name].to_s }.map do |sw|
      name  = sw[:spell_name].to_s
      skill = sw[:cast_skill].to_s
      ri    = skill.empty? ? {} : roll_inputs_for(acc, skill)
      cap   = ri[:dice_cap].to_i
      min   = Encounter::Config.main_action_minimum
      own   = spell_strike_spec(name)
      cap   = [cap, min].min if own
      frees = free_uses_left(combatant[:id], name, :attack) - free_attacks_asked(combatant[:id], name)
      free  = frees.positive? ? free_use_dice(name, :attack, cap) : 0
      aim   = sw[:target_id] && es.combatant(sw[:target_id])
      parts = [if free.positive?
                 "Free attack#{" (#{frees} left)" if frees > 1 && !frees.infinite?}: #{free} dice free, 1 Combat Pool die per die above them"
               else
                 'Main Action: 1 Combat Pool die per die'
               end]
      parts = ["Free attack: #{min} dice"] if own
      parts << "aimed at #{tracker_name(aim)}" if aim
      # Activated like a channeled Spell (author, 2026-12-17) and named so; +spell+
      # is the Spell it strikes with. A tile of its own on the tablets (android_app.md → Spells).
      opt = { key: "strike:#{name}", label: "#{name} (channel)", name: "#{name} (channel)", spell: name, kind: 'attack',
              category: free.positive? ? 'free' : 'main', tier: sw[:spell_tier]&.to_i, ranged: false,
              skill: api_skill_view(Encounter::Special.pretty_skill(skill), cap, ri[:competency_modifier]), speed: 0,
              detail: parts.join(" \u00b7 "),
              dice: (min..cap).map { |n| { dice: n, pool_cost: [n - free, 0].max, affordable: [n - free, 0].max <= pool } },
              pool_cost: nil, mana_cost: 0, tile_spell: name,
              # Under *Active* on its tile (action_panel.md → An active Spell's tile).
              strike_cost: if !free.positive? then 'Main Action'
                           elsif frees > 1 && !frees.infinite? then "#{frees} left"
                           else 'Free attack'
                           end }.merge(api_spell_tile_fields(name))
      # A weapon already aimed strikes its target: the picker offers no one else,
      # and the app picks it by itself (android_app.md → Spells).
      opt[:not_targets] = seen_combatants(keep: combatant[:id]).map { |c| c[:id] } - [aim[:id]] if aim
      opt[:not_targets] = seen_combatants(keep: combatant[:id]).map { |c| c[:id] } - spell_strike_targets(combatant[:id], name) if own
      opt[:disabled_reason] = 'Nothing left to strike this turn' if own && !frees.positive?
      opt[:disabled_reason] = "Dice Cap #{cap} is below the #{min}-dice minimum" if cap < min
      # No weapon attack, so a full round attack does not carry it past the Main Actions.
      left = (es.main_actions_remaining(combatant[:id]) rescue nil)
      opt[:disabled_reason] ||= 'No Main Actions left' if free.zero? && left && left <= 0
      opt
    end
  rescue StandardError
    []
  end

  # The Active Map as a player sees it (fogged and hidden Tokens removed), for
  # picking targets on the phone (docs/project/android_app.md). nil when there
  # is no Active Map.
  def api_target_map
    snap = atlas_map_snapshot(:player)
    m = snap[:map] or return nil
    { width: m[:width], height: m[:height], image: m[:image],
      origin: (m[:grid] || {})[:origin] || [0, 0],
      tokens: snap[:tokens].map do |t|
        { x: t[:x], y: t[:y], size: t[:size] || 1, label: t[:label], image: t[:image], combatant_id: t[:combatant_id],
          color: t[:ring], tier: t[:tier], down: t[:down] }
      end,
      terrain: snap[:terrain].map { |t| { shape: t[:shape_kind], points: t[:points], texture: t[:texture] } },
      fog: snap[:fog].map { |f| { shape: f[:shape_kind], points: f[:points] } } }
  rescue StandardError
    nil
  end

  # A known Spell in the sheet's Spells pop-up: its name, a line of Range /
  # Duration / Activation / Save, and its description.
  # Spell names gathered by Spell group — the catalog Spell whose versions they
  # are (Lesser Ward, Ward → Ward) — each with its description and its versions'
  # cards, lowest Tier first (author, 2026-12-15). A group of one version goes
  # by that version's name.
  def api_spell_families(names, &extra)
    groups = Hash.new { |h, k| h[k] = [] }
    Array(names).uniq.each do |n|
      info = (CreatureSheet.spell_info(n) rescue nil)
      groups[(info && info[:base]) || n.to_s] << [n.to_s, (info && info[:tier]).to_i]
    end
    groups.map do |base, vs|
      vs = vs.sort_by { |_, t| t }
      group = api_spell_group(base)
      { key: group[:key], name: vs.size == 1 ? vs.first[0] : group[:name],
        tier: vs.first[1], icon: spell_group_icon(base, vs.map(&:first)) || SpellIcons.default_path, description: group[:description].then { |d| d.empty? ? api_spell_description(vs.first[0]).to_s : d },
        versions: vs.map { |n, t| api_spell_card(n).merge(tier: t).merge(extra ? extra.call(n, t) : {}) } }
    end.sort_by { |g| [g[:tier], g[:name]] }
  end

  # A Spell group as its tile names it: the catalog Spell its versions belong to.
  # What puts an option on its Spell's tile in the tablet's grid of Spell
  # groups (author, 2026-12-15): the group, the Spell's line and the icons.
  def api_spell_tile_fields(name)
    info = (CreatureSheet.spell_info(name) rescue nil) or return {}
    group = api_spell_group(info[:base])
    { group: group[:key], group_name: group[:name], group_description: group[:description],
      meta: api_spell_card(name)[:meta].to_s,
      icon: SpellIcons.web_path_or_default(name, info[:base]), group_icon: spell_group_icon(info[:base], []) }
  end

  # An Ability's icon; an action that ends one ("End Rage") shows the
  # Ability's icon greyed (`icon_ended`) unless it has its own (author, 2026-12-18).
  def api_ability_icon(name)
    own = SpellIcons.web_path(name)
    return { icon: own } if own || !name.start_with?('End ')
    { icon: SpellIcons.web_path(name.delete_prefix('End ')), icon_ended: true }
  end

  def api_spell_icon(name)
    SpellIcons.web_path(name, (CreatureSheet.spell_info(name) rescue nil)&.dig(:base))
  end

  def api_spell_group(base)
    entry = (Abilities.catalog.catalog[base] rescue nil) || {}
    { key: base.to_s, name: (CreatureSheet.send(:titleize_ability, base) rescue base.to_s), description: entry['description'].to_s.strip }
  end

  # A Spell group's icon (docs/common/abilities/spell_icons.yaml): a lone
  # version's own, else the catalog Spell's, else its first version's.
  def spell_group_icon(base, names)
    return SpellIcons.web_path(names.first, base) if names.size == 1
    SpellIcons.web_path(base) || names.lazy.filter_map { |n| SpellIcons.web_path(n) }.first
  end

  def api_spell_card(name)
    v = resolve_named_spell(name)
    return { name: name.to_s, meta: '', school: nil, skills: '', description: api_spell_description(name).to_s } if v.empty?
    sd = SpellDetail.view(v)
    meta = [["Range", sd[:range]], ["Duration", sd[:duration]], [nil, sd[:activation]], ["Save", sd[:save]]]
           .reject { |_, val| val.to_s.empty? || val == '—' }
           .map { |label, val| label ? "#{label} #{val}" : val }.join(' · ')
    desc = sd[:description] || api_spell_description(name).to_s
    { name: name.to_s, meta: meta, school: sd[:school], skills: Array(sd[:skills]).join(', '),
      description: [desc, sd[:channel]].compact.reject(&:empty?).join("\n\n") }
  rescue StandardError
    { name: name.to_s, meta: '', description: '' }
  end

  # A Spell's catalog description (a tiered variant such as "Standard Spiritual Shield"
  # falls back to its base Spell's).
  # The description and, for a Spell that is channeled, what the channel does
  # (Heal's bleeding), as the Spell's own card reads.
  def api_spell_text(name, tier = nil)
    v = (tier ? spell_variant_definition(name, tier) : resolve_named_spell(name)) rescue nil
    raw = (Abilities.lookup(spell_base_axis(name).first) rescue nil) || {}
    channel = (v.is_a?(Hash) && v.dig('channel', 'description')) || raw.dig('channel', 'description')
    [api_spell_description(name, tier), channel].map(&:to_s).map(&:strip).reject(&:empty?).uniq.join("\n\n")
  end

  def api_spell_description(name, tier = nil)
    # The tiered version's own text first: a bare lookup gives the Spell's
    # Tier-0 text to every Tier (Lesser Ward read "3 temporary hit points").
    # An Item names its Spell by catalog name, with its Tier apart.
    own = tier ? (spell_variant_definition(name, tier) rescue nil) : (resolve_named_spell(name) rescue nil)
    return own['description'].to_s.strip if own.is_a?(Hash) && !own['description'].to_s.strip.empty?
    v = (Abilities.lookup(name) rescue nil)
    v = (Abilities.lookup(spell_base_axis(name).first) rescue nil) if v.nil? || v['description'].to_s.empty?
    v && v['description'].to_s.strip
  rescue StandardError
    nil
  end

  # The newest app build on this server: phones older than it must update
  # before they can play (docs/project/app_updates.md).
  def api_app_release
    rel = AppRelease.latest
    rel && { version: rel[:version], commit: rel[:commit], build: rel[:build] }
  end

  # A token's ring: the dice colour of the player whose phone has that
  # Character; anyone without one (monsters, unassigned Characters) is the DM's.
  def token_color(creature_id, assigned)
    who = assigned.include?(creature_id.to_s) ? creature_id.to_s : DiceColors::DM
    DiceColors.instance.hex_for(who)
  end

  # In Combat as the players see it: combat running and the party's Phase is
  # Combat (the same condition the web Encounter page uses for the turn panel).
  def api_in_combat?
    encounter_state.combat_active? && encounter_state.phase == :combat
  end

  # Attack targets for the player's target picker: every other Combatant,
  # enemies (the other side of the PC / non-PC line) first.
  # The player's own entry (self: true) comes last; it is offered for Spells
  # and Items (e.g. a heal), never for an Attack. A player's tablet is offered
  # no hidden creature (scenes.md → Hidden creatures).
  def api_targets(mine)
    mine_pc = creature_is_pc?(mine[:creature_id])
    seen_combatants(keep: mine[:id]).map do |c|
      pc = creature_is_pc?(c[:creature_id])
      me = c[:id] == mine[:id]
      name = dm_device? ? dm_name(c) : tracker_name(c)
      enemy = !me && pc != mine_pc
      # What an action's magic toxicity lands on: the target's own meter (an ally's; an enemy's stays hidden).
      tox = !enemy && ((acc = Creatures.lookup(c[:creature_id])) && CreatureSheet.vitals(acc, acc.tier)[:toxicity] rescue nil)
      { combatant_id: c[:id], name: me ? "#{name} (you)" : name, enemy: enemy,
        self: me, dying: !!(encounter_state.creature_dying?(c[:id]) rescue false), toxicity: tox || nil }
    end.sort_by { |t| [t[:self] ? 2 : (t[:enemy] ? 0 : 1), t[:name]] }
  end

  # A note's pictures (T-02): its own, and for a creature's note the
  # creature's portrait or token.
  def api_note_images(e)
    own = e['image'].to_s
    creature = if e['entry_type'] == 'creature'
                 acc = (Creatures.lookup(e['creature_id']) rescue nil)
                 acc && ((acc.portrait rescue nil) || (acc.creature_token rescue nil))
               end
    [own, creature.to_s].reject(&:empty?).uniq
  end

  def api_my_combatant(acc)
    encounter_state.combatants.find { |c| c[:creature_id].to_s == acc.id.to_s }
  end

  # A Combatant's status for the Initiative screen's Status rows, from its
  # redacted tracker row (Encounter::Visibility): what a player may not see
  # is marked hidden, and the app shows a "?" for it. Tier (for the name's
  # colour) is sent for Player Characters only.
  def api_status_view(r, es, dm: false, raw: nil)
    hp = r[:hp]
    tier = r[:is_pc] || dm ? ((Creatures.lookup(r[:creature_id]).tier rescue nil)) : nil
    {
      tier: tier.nil? ? nil : tier.to_i,
      acted: !r[:acting] && !es.turn_pending_this_round?(r[:combatant_id]),
      pool: r[:combat_pool],
      hp: hp && (hp[:hide_numbers] ? { hidden: true } : { current: hp[:current], max: hp[:max] }),
      # The turn order's bar: players never see the numbers (author, 2026-12-18).
      hp_bar: hp_bar_view(hp, numbers: dm),
      mana: r[:is_pc] || dm ? r[:mana] : { hidden: true },
      conditions: r[:is_pc] || dm ? Array(r[:badges]).map { |b| b[:label].to_s } : nil,
      # The turn order's conditions, for everyone and for every creature (author, 2026-12-19):
      # Afflictions without their Potency, and the states an attacker gains from. Read from the
      # row before Encounter::Visibility hides an enemy's badges.
      states: api_turn_order_states(raw || r, es)
    }
  end

  # Badge kinds that are counts or resources, not conditions: left out of the turn order.
  TURN_ORDER_SKIPPED_BADGES = %w[major luck ready].freeze

  def api_turn_order_states(r, es)
    id = r[:combatant_id]
    out = []
    out << 'Unaware' if (es.unaware?(id) rescue false)
    out << 'Helpless' if (es.creature_helpless?(id) rescue false)
    pool = r[:combat_pool]
    out << 'Flatfooted' if pool && pool[:remaining].to_i <= 0 && !out.include?('Helpless')
    Array(r[:badges]).each do |b|
      next if TURN_ORDER_SKIPPED_BADGES.include?(b[:kind].to_s)
      clear = b[:clear] || {}
      label = case b[:kind].to_s
              when 'shock' then 'Shock'
              when 'pain' then 'Pain'
              else clear[:kind].to_s == 'affliction' ? clear[:name].to_s.tr('_', ' ').capitalize : b[:label].to_s
              end
      out << label unless label.empty? || out.include?(label)
    end
    out
  end

  # The HP bar as the Combat Tracker draws it: what is left, then Minor,
  # Moderate and Major damage, each a percent of max HP. +numbers+ adds HP.
  def hp_bar_view(hp, numbers:)
    max = hp && hp[:max].to_i
    return nil unless max&.positive?
    pct = ->(v) { (100.0 * v.to_i / max).clamp(0, 100).round(1) }
    bar = { current: pct.call(hp[:current]), minor: pct.call(hp[:minor]), moderate: pct.call(hp[:moderate]), major: pct.call(hp[:major]) }
    numbers ? bar.merge(hp: hp[:current].to_i, max: max) : bar
  end

  # Whose dice colour this device sets: the DM's on a DM tablet, else its Character's.
  def api_dice_roller! = dm_device? ? DiceColors::DM : api_character!.id

  def dice_colors_view(character_id)
    mine = DiceColors.instance.key_for(character_id)
    names = ->(who) { who == DiceColors::DM ? 'the DM' : ((Creatures.get(who) || {})[:name] rescue nil) || 'another player' }
    { ok: true, color: mine, hex: DiceColors.entry(mine)[:hex],
      options: DiceColors.instance.options(character_id).map do |o|
        { key: o[:key], name: o[:name], hex: o[:hex], taken_by: o[:taken_by] && names.call(o[:taken_by]) }
      end }
  end

  # DiceConfig.update in the app (android dice/DiceRules.kt).
  def api_dice_rules
    c = DiceResolution.config
    { die_size: c.die_size, base_target_number: c.base_target_number,
      minimum_target_number: c.minimum_target_number, maximum_target_number: c.maximum_target_number,
      default_success_threshold: c.default_success_threshold, default_fumble_threshold: c.default_fumble_threshold,
      critical_ace_threshold: c.critical_ace_threshold, critical_success_threshold: c.critical_success_threshold,
      failure_modifier: c.failure_modifier, critical_modifier: c.critical_modifier }
  end

  def api_request_view(r)
    r.slice('id', 'key', 'label', 'category', 'dice', 'pool_cost', 'mana_cost', 'at')
  end
end

# Who am I? Lets the app confirm it found a Crimson Steel server and whether
# the DM has assigned this device a Character yet.
get '/api/hello' do
  cid = assigned_character_id
  info = cid && (Creatures.get(cid) rescue nil)
  hotspot = Hotspot.instance.join_for(remote_addr) || {}
  api_json(ok: true, service: LanDiscovery::SERVICE, version: LanDiscovery::VERSION,
           campaign: (Chronicle.store.campaign_name rescue nil),
           device: assignment_short_id(current_device_id),
           character: info ? { id: cid, name: info[:name] } : nil,
           # A DM device: the app is the DM tablet (docs/project/device_assignment.md).
           dm: dm_device?,
           # The DM tablet, even while viewing as a Character: its Character bar lists every Player Character.
           dm_tablet: dm_tablet?,
           # Then the NPCs in the encounter, which it plays as their own tablet would (author, 2026-12-26).
           characters: (dm_tablet? ? Creatures.player_controlled.map { |c| { id: c[:id].to_i, name: c[:name] } } + dm_tab_npcs : nil),
           tab_title: phase_tab_title(encounter_state.phase),
           # A Shared tablet: the Characters it plays, for its picker (Current is the default).
           shared: (shared_device? ? Creatures.player_controlled.select { |c| shared_character_ids.include?(c[:id].to_i) }
                                                                 .map { |c| { id: c[:id].to_i, name: c[:name] } } : nil),
           # A tablet that plays nobody yet picks for itself (docs/project/device_assignment.md → Picking on the tablet).
           choices: device_choices,
           # Building a new Character in the app (docs/project/player_creation.md).
           new_character: DeviceRegistry.instance.new_character?(current_device_id),
           # Below the level the DM set: the app levels up before anything else (docs/project/level_up.md).
           levels_owed: (info && !dm_tablet? ? levels_owed(cid) : 0),
           # The DM asked for the character to be rebuilt (docs/project/rebuild_characters.md).
           rebuild: !rebuild_id.nil?,
           dice_color: (who = dm_device? ? DiceColors::DM : (info && cid)) && DiceColors.instance.hex_for(who),
           hotspot: hotspot[:ssid], hotspot_password: hotspot[:password], hotspot_bssid: hotspot[:bssid],
           app: api_app_release,
           dice_rules: api_dice_rules,
           rules: { main_actions_per_turn: Encounter::Config.main_actions_per_turn,
                    rest_wake_hour: Timekeeping.config.rest_wake_hour,
                    deity_channel_divinity_level: Creatures::Config.deity_channel_divinity_level })
end

# The player's dice colour and every colour on offer, with who has each
# (docs/project/dice_colors.md). Names only, never another device's id.
get '/api/dice_colors' do
  api_json(dice_colors_view(api_dice_roller!))
end

# Body: { "color": "<key>" }. Refused (409) when someone else has it.
post '/api/dice_color' do
  who = api_dice_roller!
  body = (JSON.parse(request.body.read) rescue nil)
  api_error(400, 'invalid payload') unless body.is_a?(Hash)
  begin
    DiceColors.instance.set(who, body['color'].to_s)
  rescue ArgumentError => e
    api_error(409, e.message)
  end
  api_json(dice_colors_view(who))
end

get '/api/sheet' do
  api_json(dm_sheet_view(params[:creature_id])) if dm_device?
  api_json(api_sheet(api_character!))
end

# Level up from the phone (docs/project/level_up.md): the question the
# answers so far lead to, or — with `commit` — the level itself.
post '/api/level_up' do
  acc = api_character!
  owed = owed_levels(acc)
  api_error(403, 'no level to take') unless owed.positive? && manageable_creature?(acc.id.to_s)
  body = (JSON.parse(request.body.read) rescue nil)
  api_error(400, 'invalid payload') unless body.is_a?(Hash)
  answers = Array(body['answers']).map(&:to_s)
  if body['commit']
    reason = take_level(acc.id.to_s, answers, series: true)
    api_error(403, 'no level to take') if reason == :closed
    api_error(422, reason) if reason
    api_json(ok: true, done: true)
  end
  walk = LevelUpSeries.walk(acc.record, owed, answers)
  api_json(ok: true, owed: owed, answers: walk[:answers], summary: walk[:summary], question: walk[:question],
           error: walk[:error], sheet: api_sheet(Creatures::Accessor.new(walk[:work])))
end

# A Spot Check from the player's own sheet (docs/project/spot_check.md): the
# question the answers so far lead to, or — with `commit` — the aspect kept.
post '/api/spot_check' do
  acc = api_character!
  body = (JSON.parse(request.body.read) rescue nil)
  api_error(400, 'invalid payload') unless body.is_a?(Hash)
  aspect = body['aspect'].to_s
  api_error(403, 'nothing to confirm') unless !dm_device? && SpotChecks.pending?(acc.id, aspect)
  answers = Array(body['answers']).map(&:to_s)
  if body['commit']
    reason = SpotCheckWizard.apply(acc.id, aspect, answers)
    api_error(422, reason) if reason
    api_json(ok: true, done: true)
  end
  walk = SpotCheckWizard.view(acc.record, aspect, answers)
  api_json(ok: true, owed: 0, answers: walk[:answers], summary: walk[:summary], question: walk[:question],
           error: walk[:error], changes: walk[:changes], sheet: api_sheet(Creatures::Accessor.new(walk[:work])))
end

get '/api/inventory' do
  acc  = api_character!
  data = inventory_stub_data(acc.id)
  api_json(ok: true, creature_id: acc.id, manageable: manageable_creature?(acc.id.to_s),
           equipped: data[:equipped], inventory: data[:inventory], sell: data[:sell])
end

get '/api/initiative' do
  api_json(dm_initiative_view) if dm_device?
  acc = api_character!
  es  = encounter_state
  reconcile_player_combatants!
  acting = es.acting_combatant_id
  mine   = api_my_combatant(acc)
  rows = seen_combatants(keep: mine && mine[:id]).map { |c| build_tracker_row(c, acting) }
  rows = rows.sort_by { |r| [r[:initiative].to_s.empty? ? 1 : 0, invert_init(r[:initiative].to_s), r[:combatant_id]] }
  # An NPC played on the NPCs tablet sees its own row in full, as a player sees theirs.
  injury = viewer_sees_injury?
  raw_rows = rows.to_h { |r| [r[:combatant_id], r] }
  rows = rows.map { |r| mine && r[:combatant_id] == mine[:id] ? r : Encounter::Visibility.redact_row(r, sees_injury: injury) }
  my_turn = !!(mine && api_in_combat? && acting == mine[:id])

  me = nil
  if mine
    pool_max = (es.get_combat_pool(mine[:id]) rescue nil)
    v = CreatureSheet.vitals(acc, acc.tier) rescue nil
    me = { combatant_id: mine[:id],
           pool: pool_max && { remaining: (es.combat_pool_remaining(mine[:id]) rescue 0), max: pool_max },
           main_actions_remaining: (es.main_actions_remaining(mine[:id]) rescue nil),
           mana: v && v[:mana], toxicity: v && v[:toxicity],
           # Full round attack (encounter_design.md): weapon attacks need no Main Action left.
           weapon_attacks_only: es.weapon_attacks_only?(mine[:id]),
           # How many creatures act before this one's next turn (0 on its own
           # turn; nil when nobody is acting): the app's "3 creatures before you".
           creatures_before: (es.turns_before(mine[:id]) rescue nil)&.uniq&.length }
  end
  key = mine && PlayerRequests.turn_key(es, mine[:id])
  map = api_target_map if api_in_combat?
  api_json(
    ok: true, combat_active: api_in_combat?, round_label: es.round_label,
    phase: es.phase.to_s, tab_title: phase_tab_title(es.phase),
    # Start Combat asks this tablet to roll Initiative (the Roll Initiative button).
    initiative_roll: initiative_roll_view,
    initiative_waiting: initiative_waiting_names,
    initiative_rolled: initiative_rolled_view,
    initiative_board: initiative_board_view,
    acting_combatant_id: acting, my_turn: my_turn, me: me, map: map,
    scene: api_scene_view(dm: false),
    clock: api_clock_view,
    awaiting_start: my_turn && !es.turn_under_way?(mine[:id]),
    # Their own saves due before the turn starts or ends: rolled on the phone
    # (prompts), or without dice (POST /api/turn/saves/automate).
    turn_saves: (my_turn ? turn_saves_view(turn_save_combatant, dm: false) : []),
    character_name: acc.name.to_s,
    skill_categories: (api_in_combat? ? [] : api_skill_categories(acc)),
    # Out of combat: vitals, items, rituals and casts (downtime_api.rb, T-08).
    downtime: (mine && !api_in_combat? ? downtime_view(mine, acc) : nil),
    loot: tablet_loot_view(acc.id),
    group_checks: group_checks_for_player(acc.id),
    order: rows.map do |r|
      { combatant_id: r[:combatant_id], name: r[:name], is_pc: r[:is_pc], acting: r[:acting],
        is_you: !!(mine && r[:combatant_id] == mine[:id]), initiative: r[:initiative],
          initiative_dice: Encounter::Initiative.decode(r[:initiative].to_s) }.merge(api_status_view(r, es, raw: raw_rows[r[:combatant_id]]))
    end,
    # On their turn everything; on anyone else's, Free actions only.
    options: (offered = api_available_options(mine, my_turn)),
    # True while a die roll waits on this player: the app hides the action
    # list until it is rolled.
    busy: !!(mine && blocking_flow(mine)),
    # Who an action can target (enemies first), whenever something is offered.
    targets: (offered.empty? ? [] : api_targets(mine)),
    # Steps waiting on this player in any attack (their turn or not).
    prompts: my_prompts(acc),
    # This player's own attacks in progress.
    flows: (mine ? action_flows.active.select { |f| f.attacker_id == mine[:id] }.map { |f| flow_status_view(f) } : []),
    shared: api_in_combat? ? shared_actions(acc) : [],
    # What the DM committed lately (shown once each on every phone).
    news: api_in_combat? ? news_view(acc) : [],
    # Every action with Rolls on the table, whether or not this player rolls in it.
    actions: api_in_combat? ? action_views(acc) : [],
    latest: latest_view(my_combatant_ids(acc)),
    # Moves on when a turn ends: the phone takes its thrown dice off the screen.
    table_clears: action_flows.clears,
    requests: mine ? PlayerRequests.instance.for_turn(mine[:id], key).map { |r| api_request_view(r) } : []
  )
end

# Ask the DM for an action this turn. Body (JSON): { key, dice }.
post '/api/turn/requests' do
  es  = encounter_state
  dm_tablet = dm_device?
  if dm_tablet
    # The DM tablet asks for the NPC whose turn it is; approved at once.
    mine = dm_actor
    acc = mine && (Creatures.lookup(mine[:creature_id]) rescue nil)
  else
    acc = api_character!
    mine = api_my_combatant(acc)
  end
  # Out of combat everyone may ask at once (T-08); api_available_options says what.
  api_error(409, 'not_your_turn') unless mine && acc
  my_turn = api_in_combat? && es.acting_combatant_id == mine[:id]
  body = (JSON.parse(request.body.read) rescue nil)
  api_error(400, 'invalid payload') unless body.is_a?(Hash)
  refuse_hidden_target!(body['target_id'])

  # A die roll waiting on this player comes first.
  if (busy = blocking_flow(mine))
    api_error(409, "roll your dice first (#{busy.summary})")
  end
  api_error(409, 'the DM has not started this turn') if my_turn && !es.turn_started?(mine[:id])
  api_error(409, 'your turn is ending') if my_turn && es.turn_ending?(mine[:id])
  opt = api_turn_options(mine).find { |o| o[:key] == body['key'].to_s }
  api_error(422, 'unknown option') unless opt
  # Off their turn, only a Free action (Rage…).
  api_error(409, 'not_your_turn') unless api_available_options(mine, my_turn).any? { |o| o[:key] == opt[:key] }
  api_error(422, opt[:disabled_reason]) if opt[:disabled]

  # An attack runs as a step-by-step flow: target's defense, ally shields,
  # Luck and the dice are asked of each player in turn (lib/routes/action_flows.rb).
  if opt[:kind] == 'attack'
    api_error(422, 'choose a target') if body['target_id'].to_s.empty?
    flow, err = if opt[:key].start_with?('strike:')
                  start_attack_flow(mine, 'spiritual_weapon', body['dice'], body['target_id'], strike: opt)
                else
                  start_attack_flow(mine, opt[:key].sub('attack:', ''), body['dice'], body['target_id'])
                end
    api_error(422, err) if err
    dm_auto_approve!(flow, hold: !dm_tablet)
    api_json(ok: true, flow: flow_status_view(flow))
  end
  # Spells, Potions / Scrolls and Special Abilities run the same way
  # (docs/project/action_flow.md).
  if %w[cast item].include?(opt[:kind])
    flow, err = start_cast_flow(mine, opt, body['dice'], body['target_id'], skill: body['skill'])
    api_error(422, err) if err
    dm_auto_approve!(flow, hold: !dm_tablet)
    api_json(ok: true, flow: flow_status_view(flow))
  end
  if opt[:kind] == 'special'
    flow, err = start_special_flow(mine, opt, body['dice'])
    api_error(422, err) if err
    dm_auto_approve!(flow, hold: !dm_tablet)
    api_json(ok: true, flow: flow_status_view(flow))
  end
  if opt[:kind] == 'maneuver'
    api_error(422, 'choose a target') if body['target_id'].to_s.empty?
    flow, err = start_maneuver_flow(mine, opt, body['dice'], body['target_id'])
    api_error(422, err) if err
    dm_auto_approve!(flow, hold: !dm_tablet)
    api_json(ok: true, flow: flow_status_view(flow))
  end
  if opt[:kind] == 'break_free'
    flow, err = start_break_free_flow(mine, opt, body['dice'])
    api_error(422, err) if err
    dm_auto_approve!(flow, hold: !dm_tablet)
    api_json(ok: true, flow: flow_status_view(flow))
  end
  # End Turn is the player's own call: it happens at once, with no DM approval
  # (docs/project/action_flow.md). An action of theirs still under way comes first.
  if opt[:kind] == 'end_turn'
    if (open = action_flows.active.find { |f| f.actor_id == mine[:id] })
      api_error(409, "your action is still in progress (#{open.summary}): the DM finishes or cancels it first")
    end
    request_end_turn!
    api_json(ok: true, ended: true, requests: [])
  end
  # So is maintaining a Long Cast: it spends the caster's own Main Actions and
  # nothing else (encounter_design.md → Long Cast → Maintaining).
  if opt[:kind] == 'maintain_cast'
    if (open = action_flows.active.find { |f| f.actor_id == mine[:id] })
      api_error(409, "your action is still in progress (#{open.summary}): the DM finishes or cancels it first")
    end
    spell = opt[:key].sub('maintain_cast:', '')
    es.maintain_long_cast(mine[:id], spell) or api_error(422, es.maintain_refusal(mine[:id], spell) || 'not maintained')
    api_json(ok: true, requests: PlayerRequests.instance.for_turn(mine[:id], PlayerRequests.turn_key(es, mine[:id]))
                                               .map { |r| api_request_view(r) })
  end
  # So is stopping a Long Cast (encounter_design.md → While casting).
  if opt[:kind] == 'stop_cast'
    if opt[:condition]
      es.remove_condition(mine[:id], opt[:condition])
    else
      es.cancel_long_cast(mine[:id], opt[:key].sub('stop_cast:', ''), reason: 'caller')
    end
    Conditions.store.persist!
    api_json(ok: true, requests: PlayerRequests.instance.for_turn(mine[:id], PlayerRequests.turn_key(es, mine[:id]))
                                               .map { |r| api_request_view(r) })
  end
  # Drawing is the player's own Free Action: it happens at once, with no DM
  # approval (encounter_design.md → Draw).
  if opt[:kind] == 'five_foot_step'
    out = es.five_foot_step(mine[:id])
    api_error(422, out[:error]) unless out[:ok]
    api_json(ok: true, stepped: true)
  end
  # Drawing or sheathing a weapon is done at once too; in combat it spends
  # its action (encounter_design.md → Sheathed and drawn weapons).
  if %w[draw_weapon sheathe].include?(opt[:kind])
    api_error(422, 'nothing to draw') unless apply_weapon_draw(mine, opt)
    es.spend_main_action(mine[:id]) if api_in_combat? && opt[:category] == 'main'
    api_json(ok: true, kind: opt[:kind])
  end
  if opt[:kind] == 'draw'
    piece = draw_pieces(mine).find { |d| "draw:#{d[:key]}" == opt[:key] }
    out = es.draw(mine[:id], piece)
    api_error(422, out[:error]) unless out[:ok]
    api_json(ok: true, drawn: piece[:label], pool_remaining: out[:pool_remaining])
  end
  # Retarget an active Spell: a plain request that carries its new target,
  # which the DM's Approve applies (docs/project/action_flow.md).
  retarget = nil
  if opt[:kind] == 'retarget'
    spell  = opt[:key].sub('retarget:', '')
    target = es.combatant(body['target_id'].to_i) or api_error(422, 'choose a target')
    refusal = retarget_refusal(mine, spell, target)
    api_error(422, refusal) if refusal
    retarget = { spell_name: spell, target_id: target[:id], label: "#{opt[:name]} → #{tracker_name(target)}" }
  end
  dice = nil
  cost = opt[:pool_cost].to_i
  unless opt[:dice].empty?
    choice = opt[:dice].find { |d| d[:dice] == body['dice'].to_i }
    api_error(422, 'choose a dice count') unless choice
    api_error(422, 'not enough Combat Pool') unless choice[:affordable]
    dice = choice[:dice]
    cost = choice[:pool_cost]
  end
  key = PlayerRequests.turn_key(es, mine[:id])
  PlayerRequests.instance.add({ combatant_id: mine[:id], creature_id: acc.id, turn_key: key,
                                key: opt[:key], label: opt[:label], category: opt[:category],
                                dice: dice, pool_cost: cost, mana_cost: opt[:mana_cost] }.merge(retarget || {}))
  # Nothing to roll: it happens at once, for a player as for the DM (author, 2026-12-18).
  req = PlayerRequests.instance.for_turn(mine[:id], key).last
  err = req && apply_player_request!(mine[:id], req)
  api_error(422, err) if err
  api_json(ok: true, requests: PlayerRequests.instance.for_turn(mine[:id], key).map { |r| api_request_view(r) })
end

# Withdraw one of this turn's requests (the app's Undo).
post '/api/turn/requests/:id/delete' do
  acc  = api_character!
  mine = api_my_combatant(acc)
  api_error(404, 'not in combat') unless mine
  PlayerRequests.instance.remove(params[:id], combatant_id: mine[:id])
  key = PlayerRequests.turn_key(encounter_state, mine[:id])
  api_json(ok: true, requests: PlayerRequests.instance.for_turn(mine[:id], key).map { |r| api_request_view(r) })
end

# Chronicle notes visible to this Character (public text only).
get '/api/notes' do
  dm = dm_device?
  acc = api_character! unless dm
  store = Chronicle.store
  # The DM tablet reads every note, its DM text too (docs/project/android_app.md → Notes).
  entries = (dm ? store.list_entries : store.list_entries(visible_to: acc.id))
                 # Most recent first: the latest chapter, and its last note, on top (author, 2026-12-15).
                 .sort_by { |e| [e['chapter'] || 0, e['notes_position'] || 9999] }.reverse
  chapters = store.list_chapters.to_h { |c| [c[:number], c[:name]] }
  api_json(
    ok: true, current_chapter: store.current_chapter,
    chapters: store.list_chapters,
    notes: entries.map do |e|
      title = e['entry_type'] == 'creature' ? resolve_creature_for(e)[:full_title] : e['title'].to_s
      { id: e['id'], type: e['entry_type'], chapter: e['chapter'], chapter_name: chapters[e['chapter']],
        title: title, body: e['public_description'].to_s, image: e['image'], active: !!e['active'],
        images: api_note_images(e) }.tap { |n| n[:dm_body] = e['dm_description'].to_s if dm }
    end
  )
end

# The current scene: what is active in the Chronicle right now, plus the
# in-game time.
get '/api/scene' do
  acc = api_character!
  store = Chronicle.store
  current = store.list_chapters.find { |c| c[:number] == store.current_chapter }
  active = store.list_entries(active_only: true, visible_to: acc.id)
                .reject { |e| e['entry_type'] == 'scene' }
                .sort_by { |e| e['scene_position'] || 9999 }
  api_json(
    ok: true, campaign: (store.campaign_name rescue nil),
    chapter: current && current[:name], time: api_time_label(store.timestamp),
    combat_active: api_in_combat?,
    entries: active.map do |e|
      creature = e['entry_type'] == 'creature'
      { id: e['id'], type: e['entry_type'],
        title: creature ? resolve_creature_for(e)[:full_title] : e['title'].to_s,
        body: e['public_description'].to_s, image: e['image'] }
    end
  )
end

# The DM dismisses a player request from the turn panel (it was handled, or
# refused). DM only.
post '/encounter/player_requests/:id/dismiss' do
  halt 403 unless dm?
  PlayerRequests.instance.remove(params[:id])
  redirect(request.referer || '/encounter')
end

# The app version this server offers (the newest APK in android/versions/;
# docs/project/app_updates.md). Any device: an unassigned phone may update too.
get '/api/app/latest' do
  rel = AppRelease.latest
  api_json(ok: true, version: rel && rel[:version], commit: rel && rel[:commit], build: rel && rel[:build],
           size: rel && rel[:size], url: rel && '/api/app/apk')
end

# The APK itself, for Settings → App updates on the phone.
get '/api/app/apk' do
  rel = AppRelease.latest
  halt 404, JSON.generate(ok: false, error: 'no app build on this server') unless rel
  send_file rel[:path], type: 'application/vnd.android.package-archive',
                        filename: "crimson-steel-#{rel[:version]}.apk", disposition: 'attachment'
end

# A phone's log, and optionally a screenshot, saved on the server in
# device-logs/ (docs/project/device_logs.md). Works for an unassigned device
# too — that is often when a log is wanted.
#   { "kind": "log" | "screenshot", "log": "...", "screenshot": "<base64 PNG>",
#     "app": { "version": "v0.038 a (e687)" },
#     "device": { "manufacturer", "model", "android", "sdk", "screen", ... } }
post '/api/logs' do
  request.body.rewind
  body = (JSON.parse(request.body.read) rescue nil)
  api_error(400, 'expected a JSON object') unless body.is_a?(Hash)
  png = nil
  if (b64 = body['screenshot']).is_a?(String) && !b64.empty?
    png = (Base64.strict_decode64(b64) rescue Base64.decode64(b64))
    api_error(400, 'screenshot is not a PNG') unless DeviceLogs.png?(png)
    api_error(413, 'screenshot too large') if png.bytesize > DeviceLogs::MAX_PNG_BYTES
  end
  cid = assigned_character_id
  who = cid && (Creatures.get(cid) rescue nil)
  name = who ? who[:name] : nil
  dev = body['device'].is_a?(Hash) ? body['device'] : {}
  app = body['app'].is_a?(Hash) ? body['app'] : {}
  info = {
    'Kind' => png ? 'screenshot' : 'log',
    'Received' => Time.now.strftime('%Y-%m-%d %H:%M:%S %z'),
    'Character' => name || '(not assigned)',
    'Device id' => current_device_id,
    'IP' => remote_addr,
    'User agent' => request.user_agent.to_s,
    'App version' => app['version'] || '?',
    'Server commit' => DeviceLogs.server_commit
  }
  dev.each { |k, v| info["Device #{k}"] = v.to_s[0, 200] }
  saved = DeviceLogs.save!(who: name || "device-#{assignment_short_id(current_device_id)}",
                           info: info, log: body['log'].to_s, png: png)
  api_json(ok: true, saved: saved)
end

# Screenshots picked from the phone's gallery (Settings → Send screenshots to
# server), for what the app can't capture itself. Saved in device-logs/ named
# after this device (docs/project/device_logs.md).
#   { "images": [{ "name": "Screenshot_1.png", "data": "<base64>" }],
#     "app": { "version": ... }, "device": { ... } }
post '/api/screenshots' do
  request.body.rewind
  body = (JSON.parse(request.body.read) rescue nil)
  api_error(400, 'expected a JSON object') unless body.is_a?(Hash)
  list = body['images'].is_a?(Array) ? body['images'].select { |i| i.is_a?(Hash) } : []
  api_error(400, 'no images') if list.empty?
  api_error(413, "at most #{DeviceLogs::MAX_IMAGES} images at once") if list.size > DeviceLogs::MAX_IMAGES
  images = list.map { |i| (Base64.strict_decode64(i['data'].to_s) rescue Base64.decode64(i['data'].to_s)) }
  api_error(400, 'only PNG, JPEG, GIF or WebP images') if images.any? { |b| DeviceLogs.image_ext(b).nil? }
  api_error(413, 'an image is over 12 MB') if images.any? { |b| b.bytesize > DeviceLogs::MAX_PNG_BYTES }
  record = DeviceRegistry.instance.find(current_device_id) || { 'device_id' => current_device_id }
  cid = record['character_id']
  name = cid && (Creatures.get(cid)[:name] rescue nil)
  dev = body['device'].is_a?(Hash) ? body['device'] : {}
  app = body['app'].is_a?(Hash) ? body['app'] : {}
  info = {
    'Kind' => 'uploaded screenshots',
    'Received' => Time.now.strftime('%Y-%m-%d %H:%M:%S %z'),
    'Character' => name || (record['dm'] == true ? 'DM' : '(not assigned)'),
    'Device id' => current_device_id,
    'IP' => remote_addr,
    'User agent' => request.user_agent.to_s,
    'App version' => app['version'] || '?',
    'Server commit' => DeviceLogs.server_commit,
    'Original names' => list.map { |i| i['name'].to_s }.join(', ')
  }
  dev.each { |k, v| info["Device #{k}"] = v.to_s[0, 200] }
  label = DeviceLogs.device_label(record.merge('user_agent' => record['user_agent'] || request.user_agent),
                                  character_name: name)
  api_json(ok: true, saved: DeviceLogs.save_uploads!(device: label, info: info, images: images))
end
