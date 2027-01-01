# Combat Maneuvers on the tablets (combat_maneuvers_design.md): Bull Rush,
# Steal and Disarm as a Main Action against an adjacent creature. The
# attacker's Roll and the target's Athletics defense are both leads, so each
# keeps its Starting Value; the Maneuver is the attacker's Check.
MANEUVER_NAMES = { 'bull_rush' => 'Bull Rush', 'steal' => 'Steal', 'disarm' => 'Disarm' }.freeze
MANEUVER_CHARGE_FEET = [0, 10, 20, 30, 40, 50, 60].freeze

helpers do
  # Feet between two Combatants' tokens on the active Map, edge to edge (a
  # square beside, diagonals included, is 5 ft); nil with no Map or token.
  def combatant_feet(a, b)
    map_id = (Atlas.state.active_map_id rescue nil) or return nil
    tok = ->(c) { (Atlas.state.list_tokens(map_id: map_id, creature_id: c[:creature_id]).first rescue nil) }
    ta = tok.call(a) or return nil
    tb = tok.call(b) or return nil
    gap = lambda do |pa, sa, pb, sb|
      [pb.to_f - (pa.to_f + sa.to_f), pa.to_f - (pb.to_f + sb.to_f), 0].max
    end
    squares = [gap.call(ta[:x], ta[:size] || 1, tb[:x], tb[:size] || 1),
               gap.call(ta[:y], ta[:size] || 1, tb[:y], tb[:size] || 1)].max
    ((squares.ceil + 1) * Atlas::Config.feet_per_square)
  end

  def maneuver_inventory(combatant) = Equipment.instance.get_inventory("creature:#{combatant[:creature_id]}") || []

  # Why +actor+ cannot make +kind+ against +target+, or nil. An unknown
  # distance (no Map) is the DM's to judge.
  def maneuver_blocked(actor, kind, target)
    CombatManeuvers.blocked_reason(kind, feet: (combatant_feet(actor, target) || CombatManeuvers.reach),
                                         attacker_inventory: maneuver_inventory(actor), catalog: Equipment.catalog,
                                         target_inventory: maneuver_inventory(target))
  end

  # A Skill Roll of +combatant+ for a Maneuver: its Bonus list with the
  # Attribute's check Modifiers. nil when it has no such Skill.
  def maneuver_roll(combatant, skill, id:, side:, extra: [])
    acc = (Creatures.lookup(combatant[:creature_id]) rescue nil) or return nil
    roll = CreatureSheet.skill_roll(acc, skill) or return nil
    attr = Proficiencies.attribute_for(skill).to_s
    mods = %W[ability_checks #{attr}_checks #{attr}_skill_checks].flat_map { |key| CreatureModifiers.check_modifiers(acc, key) }
    bpl = roll[:bonus_penalty_list] + mods + extra
    tn = DiceResolution.compute_target_number(bpl)
    roll.merge(id: id, side: side, creature_name: tracker_name(combatant), roll_name: CreatureSheet.pretty_skill_name(skill),
               bonus_penalty_list: bpl, tn: tn[:tn], starting_value: tn[:starting_value], speed: 0, excluded: false,
               skill: skill, primary: true)
  end

  def maneuver_circumstance(amount) = amount.to_i.zero? ? [] : [[DiceResolution::CIRCUMSTANCE, amount.to_i, 'Maneuver']]

  # [{ dice:, pool_cost:, affordable: }] from +min+ up to +cap+.
  def maneuver_dice(cap, pool, min)
    counts = cap >= min ? (min..cap).to_a : (cap.positive? ? [cap] : [])
    counts.map { |n| { dice: n, pool_cost: n, affordable: n <= pool } }
  end

  # The phone's three Maneuver options (Main Actions, a creature target).
  def maneuver_turn_options(combatant)
    pool = (encounter_state.combat_pool_remaining(combatant[:id]) rescue 0).to_i
    MANEUVER_NAMES.map do |kind, name|
      skill = CombatManeuvers.skill(kind)
      roll = maneuver_roll(combatant, skill, id: 'maneuver', side: 'supporting') || {}
      comp = Array(roll[:bonus_penalty_list]).find { |type, _| type.to_s == 'Competency' }
      detail = { 'bull_rush' => "Push the target #{CombatManeuvers.push_distance} ft, more per Ace.",
                 'steal' => 'Make it drop an item. On a Critical, catch it in a free hand.',
                 'disarm' => 'Knock an item out of its hand.' }[kind]
      opt = { key: "maneuver:#{kind}", label: name, name: name, kind: 'maneuver', category: 'main', target: 'creature',
              icon: SpellIcons.web_path(name),
              skill: api_skill_view(CreatureSheet.pretty_skill_name(skill), roll[:dice_count], comp), speed: 0,
              detail: detail, dice: maneuver_dice(roll[:dice_count].to_i, pool, Encounter::Config.main_action_minimum),
              pool_cost: nil, mana_cost: 0, not_targets: [combatant[:id]] }
      opt
    end
  end

  # The Maneuver's builder: what is taken (Steal, Disarm) or how far you
  # charged (Bull Rush), the target's defense, Luck, then the two Rolls.
  def maneuver_builder_blob(actor, kind, target)
    return nil unless target && MANEUVER_NAMES.key?(kind)
    skill = CombatManeuvers.skill(kind)
    own = maneuver_circumstance(CombatManeuvers.circumstance(kind))
    atk = maneuver_roll(actor, skill, id: 'maneuver', side: 'supporting', extra: own) or return nil
    defense = maneuver_roll(target, CombatManeuvers::DEFENSE_SKILL, id: 'maneuver_defense', side: 'opposing') ||
              { id: 'maneuver_defense', side: 'opposing', creature_name: tracker_name(target), roll_name: 'Athletics',
                skill: 'athletics', bonus_penalty_list: [], dice_count: 0, primary: true }
    defense_cap = defense[:dice_count].to_i
    defense = defense.merge(dice_count: 0, excluded: true)
    steps = []
    pool = (encounter_state.combat_pool_remaining(actor[:id]) rescue 0).to_i
    steps << { key: 'dice', label: 'Dice',
               options: maneuver_dice(atk[:dice_count].to_i, pool, Encounter::Config.main_action_minimum).map do |c|
                 { value: c[:dice], label: c[:dice].to_s, summary: "#{c[:dice]} dice", disabled: !c[:affordable],
                   patch: { set_dice: [{ id: 'maneuver', count: c[:dice] }] } }
               end }
    if kind == 'bull_rush'
      steps << { key: 'charge', label: "Feet you charged straight at #{tracker_name(target)}",
                 options: MANEUVER_CHARGE_FEET.map do |ft|
                   bonus = CombatManeuvers.charge_bonus(ft)
                   { value: ft, label: ft.zero? ? 'No charge' : "#{ft} ft (+#{bonus})", summary: ft.zero? ? 'No charge' : "Charged #{ft} ft",
                     patch: { set_bpl: [{ id: 'maneuver', bonus_penalty_list: atk[:bonus_penalty_list] + maneuver_circumstance(bonus) }] } }
                 end }
    else
      held = CombatManeuvers.held_items(maneuver_inventory(target), Equipment.catalog)
      steps << { key: 'maneuver_item', label: kind == 'steal' ? 'Item to steal' : 'Item to knock away',
                 options: held.map do |s, i|
                   name = CreatureSheet.item_display_name(s, Equipment.catalog)
                   { value: i, label: name, summary: name, auto: held.length == 1 }
                 end }
    end
    tpool = (encounter_state.combat_pool_remaining(target[:id]) rescue 0).to_i
    can_react = (encounter_state.creature_can_react?(target[:id]) rescue true)
    counts = can_react ? maneuver_dice(defense_cap, tpool, Encounter::Config.reaction_action_minimum) : []
    steps << { key: 'defense', label: 'Athletics defense',
               options: counts.map do |c|
                 { value: "athletics|#{c[:dice]}", group: 'athletics', label: "Athletics #{c[:dice]}", summary: "Athletics, #{c[:dice]} dice",
                   disabled: !c[:affordable],
                   patch: { set_dice: [{ id: 'maneuver_defense', count: c[:dice] }], set_excluded: [{ id: 'maneuver_defense', excluded: false }] } }
               end + [{ value: 'none', group: 'none', label: 'No defense', summary: 'No defense',
                        patch: { set_excluded: [{ id: 'maneuver_defense', excluded: true }] } }] }
    steps.concat(luck_steps(actor_id: actor[:id],
                            targets: [{ roll_id: 'maneuver', label: tracker_name(actor) },
                                      { roll_id: 'maneuver_defense', label: tracker_name(target) }]))
    { title: "#{tracker_name(actor)}: #{MANEUVER_NAMES[kind]}", stub_id: "maneuver-#{actor[:id]}",
      rolls: [atk.merge(dice_count: 0), defense], steps: steps,
      maneuver: { kind: kind, target_id: target[:id] } }
  end

  # A player's request. Returns [flow, error].
  def start_maneuver_flow(combatant, opt, dice, target_id)
    kind = opt[:key].to_s.delete_prefix('maneuver:')
    target = encounter_state.combatant(target_id.to_i) or return [nil, 'choose a target']
    return [nil, 'not yourself'] if target[:id] == combatant[:id]
    if (why = maneuver_blocked(combatant, kind, target)) then return [nil, why] end
    blob = maneuver_builder_blob(combatant, kind, target) or return [nil, 'cannot be attempted']
    choice = opt[:dice].find { |d| d[:dice] == dice.to_i } or return [nil, 'choose a dice count']
    return [nil, 'not enough Combat Pool'] unless choice[:affordable]
    flow = ActionFlow.new(kind: 'maneuver', category: 'main', actor_id: combatant[:id], actor_name: tracker_name(combatant),
                          turn_key: PlayerRequests.turn_key(encounter_state, combatant[:id]), blob: blob,
                          declare: [['target', target[:id]], ['dice', choice[:dice]]],
                          summary: "#{opt[:name]} #{tracker_name(target)} — #{choice[:dice]} dice",
                          pool_cost: choice[:pool_cost], ability: opt[:name], names: flow_names)
    [action_flows.add(flow.note_hidden!(hidden_combatant_ids)), nil]
  end

  def server_maneuver_preview!(f)
    r = f.runner
    rules = r[:builder].extras['maneuver'] || {}
    atk = server_pending(f, 'maneuver')
    dfn = server_pending(f, 'maneuver_defense')
    roll = Array(r[:detail]['rolls']).find { |x| x['id'] == 'maneuver' } || {}
    success = CombatManeuvers.success?(atk['successes'], dfn['successes'])
    actor = encounter_state.combatant(f.actor_id)
    catchable = success && rules['kind'] == 'steal' && actor &&
                CombatManeuvers.can_catch?(roll['crits'], atk['successes'], dfn['successes'], maneuver_inventory(actor), Equipment.catalog)
    if catchable && r[:catch].nil?
      r[:notes] = [{ label: 'Steal', value: 'A Critical: the item can be caught in a free hand.' }]
      r[:ask] = { 'key' => 'catch', 'label' => 'Catch it?',
                  'options' => [{ 'value' => 'catch', 'label' => 'Catch it', 'group' => 'catch' },
                                { 'value' => 'drop', 'label' => 'Let it fall', 'group' => 'drop' }] }
      return
    end
    caught = catchable && r[:catch] == 'catch'
    r[:pending] = { 'kind' => rules['kind'], 'target_id' => rules['target_id'], 'success' => success,
                    'aces' => roll['crits'].to_i, 'item' => f.runner[:detail]['choices']['maneuver_item'],
                    'caught' => caught, 'luck' => atk['luck'] }
    tname = f.name_of(rules['target_id'])
    outcome =
      if !success then 'Fails'
      elsif rules['kind'] == 'bull_rush' then "#{tname} is pushed #{CombatManeuvers.bull_rush_feet(true, roll['crits'])} ft"
      elsif caught then "#{f.actor_name} catches it"
      else "#{tname} drops it"
      end
    r[:fields] = [{ key: 'pool', label: "Combat Pool — #{f.actor_name}", value: atk['dice'] },
                  { key: 'defense_pool', label: "Combat Pool — #{tname}", value: dfn['dice'] },
                  { key: 'degree', label: 'Degree of Success', value: CombatManeuvers.degree(atk['successes'], dfn['successes']), editable: false }]
    r[:notes] = [{ label: 'Result', value: outcome }]
    r[:commit] = true
  end

  # Spend both Combat Pools and the Main Action, then do what the Maneuver does.
  def maneuver_request(body)
    es = encounter_state
    actor = es.combatant(body['combatant_id'].to_i) or return [404, { ok: false, error: 'unknown combatant' }]
    target = es.combatant(body['target_id'].to_i) or return [404, { ok: false, error: 'unknown target' }]
    return [400, { ok: false, error: 'not enough Combat Pool' }] if es.spend_combat_pool(actor[:id], body['pool'].to_i).nil?
    es.spend_combat_pool(target[:id], [body['defense_pool'].to_i, (es.combat_pool_remaining(target[:id]) rescue 0).to_i].min)
    es.apply_luck_spends(body['luck'])
    es.spend_main_action(actor[:id])
    es.end_weapon_attacks_only(actor[:id])
    result = { ok: true, kind: body['kind'], success: !!body['success'] }
    result.merge!(maneuver_effect!(actor, target, body)) if body['success']
    if body['flow_id'] && (f = ActionFlows.instance.find(body['flow_id']))
      f.done!(maneuver_outcome(f, actor, target, result), round: es.round_label)
    end
    [200, result]
  end

  def maneuver_effect!(actor, target, body)
    case body['kind']
    when 'bull_rush'
      feet = CombatManeuvers.bull_rush_feet(true, body['aces'])
      { feet: feet, moved: maneuver_push!(actor, target, feet) }
    when 'steal', 'disarm'
      inst = Equipment.instance
      from = "creature:#{target[:creature_id]}"
      idx = body['item'].to_s.match?(/\A\d+\z/) ? body['item'].to_i : nil
      stack = idx && (inst.get_inventory(from) || [])[idx]
      return { item: nil } unless stack&.equipped
      name = CreatureSheet.item_display_name(stack, Equipment.catalog)
      caught = body['kind'] == 'steal' && body['caught']
      to = caught ? "creature:#{actor[:creature_id]}" : combat_pile_owner
      inst.unequip_stack(from, idx)
      inst.transfer_stack(from, to, idx, quantity: 1)
      inst.cleanup(from)
      if caught
        got = inst.get_inventory(to).rindex { |s| s.item_type == stack.item_type && !s.equipped }
        inst.equip_stack(to, got) if got
      end
      { item: name, caught: !!caught }
    else {}
    end
  end

  # The target's token moved +feet+ directly away from the attacker; false
  # with no Map or tokens (the DM moves it).
  def maneuver_push!(actor, target, feet)
    map_id = (Atlas.state.active_map_id rescue nil) or return false
    ta = Atlas.state.list_tokens(map_id: map_id, creature_id: actor[:creature_id]).first
    tt = Atlas.state.list_tokens(map_id: map_id, creature_id: target[:creature_id]).first
    return false unless ta && tt
    to = CombatManeuvers.push_position([ta[:x], ta[:y]], [tt[:x], tt[:y]], feet, feet_per_unit: Atlas::Config.feet_per_square.to_f)
    move_token_through_areas!(tt[:id], to[0].round, to[1].round)
    true
  end

  def maneuver_outcome(flow, actor, target, result)
    a = tracker_name(actor)
    t = tracker_name(target)
    name = MANEUVER_NAMES[result[:kind].to_s]
    return "#{a}'s #{name} against #{t} fails." unless result[:success]
    case result[:kind]
    when 'bull_rush' then "#{a} pushes #{t} #{result[:feet]} ft#{' (move the token)' unless result[:moved]}."
    when 'steal'
      if !result[:item] then "#{a}'s Steal succeeds, but #{t} holds nothing."
      elsif result[:caught] then "#{a} steals #{result[:item]} from #{t}."
      else "#{t} drops #{result[:item]}."
      end
    else result[:item] ? "#{a} knocks #{result[:item]} out of #{t}'s hand." : "#{a}'s Disarm succeeds, but #{t} holds nothing."
    end
  end
end
