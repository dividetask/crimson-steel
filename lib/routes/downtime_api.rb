# The tablet's out-of-combat view (troubleshooting T-08; docs/project/android_app.md
# → Out of combat): "combat without initiative". Everyone acts at once, paying
# from the Combat Pool, which comes back whenever the DM passes time
# (State#reset_all_combat_pools). What rolls goes to the DM, as in combat.
#
#   GET  /api/initiative               — gains `downtime` out of combat (below)
#   POST /api/downtime/use_item        — use a Consumable: at once, or as an
#                                        action for the DM when it rolls
#   POST /api/downtime/ritual          — draw a Ritual: gold now, a Long Cast
#                                        on the clock, finished like any cast
#
# The DM tablet passes `actor_id` to act for any creature.
helpers do
  # The creature a downtime request is for: the player's own Character, or
  # the DM tablet's pick.
  def downtime_actor!
    if dm_device?
      mine = dm_actor or api_error(422, 'pick a creature first')
      acc = (Creatures.lookup(mine[:creature_id]) rescue nil) or api_error(404, 'unknown creature')
    else
      acc = api_character!
      mine = api_my_combatant(acc) or api_error(409, 'not in the encounter')
    end
    api_error(409, 'in combat') if api_in_combat?
    [mine, acc]
  end

  # Everything the out-of-combat view shows for +mine+.
  # The drawn weapons to ask about as the phase left combat, or nil
  # (encounter_design.md → Sheathed and drawn weapons).
  def sheathe_prompt(creature_id)
    return nil unless encounter_state.sheathe_asked?(creature_id)
    drawn = equipped_weapons(creature_id).select { |w| w[:sheathed] == false && !w[:ammo_name] }.map { |w| w[:display_name] }.uniq
    drawn.empty? ? nil : drawn
  end

  def downtime_view(mine, acc)
    { vitals: downtime_vitals(mine[:creature_id], acc),
      items: downtime_items(mine, acc),
      rituals: (rituals = downtime_rituals(acc)),
      # The same by Spell group, for the Ritual pop-up's grid (author, 2026-12-15).
      ritual_families: api_spell_families(rituals.map { |r| r[:spell] }) do |n, _t|
        r = rituals.find { |x| x[:spell] == n } || {}
        { time: r[:time], gold: r[:gold].to_i, mana: r[:mana].to_i, allowed: !!r[:allowed] }
      end,
      casting: casting_lines(mine[:id]).map { |cl| { spell: cl[:spell], text: cl[:text], ready: !!cl[:ready] } },
      ritual_gold: (Equipment.instance.get_total_wealth("creature:#{acc.id}") rescue 0).to_i +
                   (Equipment.instance.get_total_wealth('party') rescue 0).to_i,
      sheathe_prompt: sheathe_prompt(acc.id) }
  rescue StandardError => e
    warn "downtime_view: #{e.class}: #{e.message}"
    nil
  end

  # The downtime card's full set (conditions_downtime_pc_card_stub.md), as numbers.
  def downtime_vitals(creature_id, acc)
    d    = downtime_card_data(creature_id, acc)
    st   = d[:state]
    inst = Conditions::Instance.new(state: st, catalog: Conditions::Catalog.load)
    damage = %i[minor moderate major].to_h { |k| [k, st.hp_damage_at(k).to_i] }
    ability = Conditions::SEVERITIES.flat_map do |sev|
      (st.ability_damage[sev] || {}).filter_map do |attr, n|
        "#{sev.to_s.capitalize} #{attr.to_s.upcase} Damage #{n}" if n.positive?
      end
    end
    { hp: [d[:max_hp] - st.hp_damage.values.sum, 0].max, hp_max: d[:max_hp],
      minor: damage[:minor], moderate: damage[:moderate], major: damage[:major],
      temp_hp: (st.temporary_hit_points ? st.temporary_hit_points[:amount] : 0).to_i,
      mana: d[:mana_max] - st.mana_spent, mana_max: d[:mana_max],
      toxicity: st.magic_toxicity, toxicity_threshold: inst.toxicity_threshold(d[:charisma], d[:tier]),
      ability_damage: ability,
      effects: inst.active_named_effect_mechanics.map { |m| m[:effect_name].to_s }.uniq,
      afflictions: st.afflictions.map { |name, a| { name: name.to_s, potency: a[:potency].to_i, tier: a[:inflicting_tier] } } }
  end

  ITEM_VERBS = { 'potion' => ['Quaff'], 'scroll' => ['Read'], 'oil' => %w[Throw Apply] }.freeze

  # Every Consumable carried, with the buttons its form gives (T-08: Potion →
  # Quaff, self only; Scroll → Read, any target; Oil → Throw / Apply; anything
  # else → Use).
  def downtime_items(mine, acc)
    cat   = Equipment.catalog
    owner = "creature:#{acc.id}"
    spelled = (consumable_spell_items(acc.id) rescue []).to_h { |it| [it[:ref], it] }
    throws = attack_weapons(mine, acc).select { |w| w[:consumable] }.to_h { |w| [w[:item_type], w] }
    pool = encounter_state.combat_pool_remaining(mine[:id]).to_i
    Equipment.instance.get_inventory(owner).each_with_index.filter_map do |s, i|
      next unless cat.category_of(s.item_type) == 'Consumable' && s.quantity.to_i.positive?
      defn = cat.definition_of(s.item_type) || {}
      form = item_form_of(s.item_type, defn).to_s
      sp   = spelled[i]
      { ref: i, name: (CreatureSheet.item_display_name(s, cat) rescue s.item_type), tier: s.tier, quantity: s.quantity,
        icon: (stack_icon_web_path(s) rescue nil),
        description: (Equipment::Details.item_details(s, cat)[:description] rescue '').to_s,
        # A thrown one (Alchemist's fire, Acid jar) goes at another creature or
        # an object, never its thrower (author, 2026-12-16).
        form: form, verbs: defn['thrown'] ? ['Throw'] : ITEM_VERBS.fetch(form, ['Use']), thrown: !!defn['thrown'],
        item_type: s.item_type,
        # A throw's dice, as a thrown weapon's attack (Speed and Draw on top).
        throw_dice: ((w = throws[s.item_type]) ? api_dice_choices(Encounter::Config.main_action_minimum..[w[:dice_cap].to_i, Encounter::Config.main_action_minimum].max, pool,
                                                                  speed: w[:speed].to_i + encounter_state.draw_cost_for(mine[:id], w[:draw])) : []),
        self_only: form == 'potion', spell: sp && sp[:spell],
        # A Potion's or Scroll's Spell, as its tier reads, for the item's pop-up.
        spell_description: sp && api_spell_text(sp[:spell], sp[:tier]),
        # Whether using it on its user goes to the DM for a roll.
        rolls: !!(sp && downtime_item_rolls?(sp, mine[:creature_id])),
        # Magic toxicity a Potion or Oil adds to its user (action_panel.md ⑩).
        toxicity: (item_toxicity_on(form, s.tier, sp && sp[:spell], acc) rescue 0) }
    end
  end

  # A thrown Consumable is a thrown weapon (author, 2026-12-16): at a creature
  # it is an attack for the DM to approve, Dodge-able like any; at an object
  # the thrower rolls Martial as against a flat-footed creature, and the
  # damage is only shown to the DM (nothing to apply it to).
  def downtime_throw!(mine, acc, item, target, dice)
    w = equipped_weapons(mine[:creature_id]).find { |x| x[:item_type] == item[:item_type] } or api_error(422, 'cannot throw that')
    if target[:id]
      flow, err = start_attack_flow(mine, item[:item_type], dice, target[:id])
      api_error(422, err) if err
      dm_auto_approve!(flow) if dm_device?
      api_json(ok: true, flow: flow_status_view(flow))
    end
    roll = object_throw_roll(mine, acc, w, dice)
    # Acting for a creature, the DM tablet rolls it here: nobody else is asked.
    if dm_device?
      roll['dice'] = Array.new(roll['dice_count']) { TestDice.rng('object throw').rand(1..ActionFlow.die_size) }
      dois = ActionFlow.dois(roll['dice'], roll['tn'], roll['starting_value'])
      text = object_throw_result!(roll, dois)
      RollLog.store.add('scene_id' => encounter_state.current_scene_id, 'creature_id' => acc.id, 'creature_name' => acc.name, 'roll_name' => text, 'tn' => roll['tn'],
                        'bonus_penalty_list' => roll['bonus_penalty_list'], 'dice_count' => roll['dice_count'],
                        'starting_value' => roll['starting_value'], 'dice' => roll['dice'], 'dois' => dois, 'at' => Time.now.to_i)
      api_json(ok: true, used: text)
    end
    e = check_requests.add(creature_id: acc.id, creature_name: acc.name, roll: roll)
    api_json(ok: true, check_id: e['id'], roll: roll)
  end

  # The Martial roll of a throw at an object, as an attack with that weapon
  # rolls it; refused when the dice or the Combat Pool will not do.
  def object_throw_roll(mine, acc, w, dice)
    ri  = weapon_roll_inputs(acc, w)
    min = Encounter::Config.main_action_minimum
    n   = dice.to_i
    api_error(422, "choose #{min} to #{ri[:dice_cap]} dice") unless n.between?(min, [ri[:dice_cap].to_i, min].max)
    cost = n + w[:speed].to_i + encounter_state.draw_cost_for(mine[:id], w[:draw])
    api_error(409, "needs #{cost} Combat Pool dice") if encounter_state.combat_pool_remaining(mine[:id]).to_i < cost
    bpl = [ri[:competency_modifier], *Array(ri[:skill_modifiers])].compact.map { |t, v| [t.to_s, v.to_i] }
    guidance = imbue_weapon(mine[:creature_id], w)[:enhancement].to_i
    bpl << ['Guidance', guidance] if guidance.positive?
    tn = DiceResolution.compute_target_number(bpl)
    { 'name' => "#{w[:display_name]} at an object", 'dice_count' => n, 'tn' => tn[:tn], 'starting_value' => tn[:starting_value],
      'base_tn' => DiceResolution.config.base_target_number,
      'bonus_penalty_list' => bpl,
      'throw' => { 'combatant_id' => mine[:id], 'creature_id' => mine[:creature_id], 'item_type' => w[:item_type], 'cost' => cost } }
  end

  # Rolled: the item and the dice are spent, and the line the DM sees says
  # what the throw did — its Roll's bonuses count in the damage.
  def object_throw_result!(roll, dois)
    th  = roll['throw']
    cid = th['creature_id']
    w   = equipped_weapons(cid).find { |x| x[:item_type] == th['item_type'] }
    acc = (Creatures.lookup(cid) rescue nil)
    encounter_state.spend_combat_pool(th['combatant_id'].to_i, th['cost'].to_i)
    use_up_thrown!(cid, th['item_type'])
    name = w ? w[:display_name] : th['item_type']
    return "#{name} at an object: miss" unless w && DiceResolution.success?(dois)
    bonus = DiceResolution.net_modifier(roll['bonus_penalty_list']) + (acc ? Feats.competency(acc, 'weapon_damage', weapon_groups: w[:groups]) : 0)
    dmg = [evaluate_weapon_damage(w[:damage_formula], acc) + bonus + dois, 0].max
    type = Array(w[:damage_types]).first || 'physical'
    "#{name} at an object: #{dmg + Encounter::Severity.damage_bonus(type)} #{type} damage"
  end

  # A Healing Potion asks for a roll only to stop bleeding (T-08: the drinker
  # rolls their best Skill to reduce it), so it needs none for someone who is
  # not bleeding; any other Spell that rolls always does.
  def downtime_item_rolls?(item, target_creature_id)
    return false unless item_cast_requires_roll?(item[:spell], item[:tier])
    return true unless bleed_only_roll?(item[:spell], item[:tier])
    downtime_bleeding?(target_creature_id)
  end

  def bleed_only_roll?(spell, tier)
    v = spell_variant_definition(spell, tier)
    raw = (Abilities.catalog.ability(spell) rescue nil) || {}
    bleed = v.dig('channel', 'effect_hash', 'bleed_reduction') || raw.dig('channel', 'effect_hash', 'bleed_reduction')
    saves = Array(v['save']).reject { |sv| (sv.is_a?(Hash) ? sv['save_target'] : nil).to_s == 'observers' }
    !!bleed && !v['attack_roll'] && saves.empty? && Array(v['damage_type']).compact.empty?
  end

  def downtime_bleeding?(creature_id)
    Conditions.store.instance_for(creature_id).state.afflictions.key?('bleeding')
  rescue StandardError
    false
  end

  # The Rituals the creature may draw: each Spell of a Ritual book it carries
  # (or of Sacred Rites) at or below its Tier, with its time and gold.
  def downtime_rituals(acc)
    cap = (acc.tier rescue 0).to_i
    CreatureSheet.rituals(acc).flat_map do |g|
      cost = (Abilities.catalog.config.ritual(g[:tier]) rescue {}) || {}
      g[:names].map do |name|
        { spell: name, tier: g[:tier].to_i, minutes: cost[:minutes].to_i, gold: cost[:gold].to_i,
          mana: mana_cost_for_tier(g[:tier].to_i),
          time: (CreatureSheet.send(:ritual_time_label, cost[:minutes].to_i) rescue "#{cost[:minutes]} minutes"),
          allowed: g[:tier].to_i <= cap }
      end
    end
  end

  # The Skill a Ritual is cast with: the creature's best of the Spell's Skills.
  def ritual_cast_skill(acc, name)
    skills = Array(resolve_named_spell(name)['skills']).map(&:to_s).flat_map do |s|
      s.end_with?('_') ? family_cast_skills(acc, s, name) : [s]
    end
    best_skill_of(acc, skills.uniq) || skills.first
  end

  # Use a no-roll Consumable on +target+ at once: its Spell's Effects through
  # the same cast resolution the Item action uses, then one fewer. A
  # Consumable with no Spell is just used up.
  def downtime_apply_item(mine, item, target_id)
    unless item[:spell]
      Equipment.instance.remove_item("creature:#{mine[:creature_id]}", item[:ref], quantity: 1)
      Equipment.instance.cleanup("creature:#{mine[:creature_id]}")
      return true
    end
    payload = {
      'commit' => true, 'spell_name' => item[:spell],
      'caster' => { 'id' => mine[:id], 'dice' => 0, 'speed' => 0, 'successes' => 0 },
      'targets' => [{ 'id' => target_id }],
      'item' => { 'ref' => item[:ref], 'owner_id' => item[:owner_id], 'form' => item[:form], 'tier' => item[:tier] }
    }
    enrich_cast_payload!(payload)
    buff = self_buff_effects(item[:spell], item[:tier])
    Array(payload['targets']).each { |t| t['effects'] = Array(t['effects']) + buff } unless buff.empty?
    result = encounter_state.resolve_cast_payload(payload)
    consume_cast_item!(payload) if result[:committed]
    !!result[:committed]
  end
end

# --- Giving an item (author, 2026-12-15) --------------------------------------
# Out of combat a Character may give a carried item to anyone in the encounter
# (a player's Character or an NPC); the DM approves it on the tablet first.
GIVE_REQUESTS = []

helpers do
  def give_request_view(g)
    { kind: 'give', id: g['id'], actor: g['from_name'],
      text: "Give #{g['quantity'] > 1 ? "#{g['quantity']} × " : ''}#{g['item']} to #{g['to_name']}", fudge: false }
  end

  # The Stack the request named, found again if the inventory moved since.
  def give_stack_ref(g)
    inv = Equipment.instance.get_inventory("creature:#{g['from_id']}") || []
    s = inv[g['ref']]
    return g['ref'] if s && s.item_type == g['item_type'] && s.tier == g['tier']
    inv.index { |x| x.item_type == g['item_type'] && x.tier == g['tier'] }
  end
end

# Body: { ref, combatant_id (or creature_id), quantity }.
post '/api/downtime/give' do
  mine, acc = downtime_actor!
  b = (JSON.parse(request.body.read) rescue {}) || {}
  if b['combatant_id'] && (c = seen_combatants.find { |x| x[:id] == b['combatant_id'].to_i })
    b['creature_id'] = c[:creature_id]
  end
  ref = b['ref'].to_i
  stack = (Equipment.instance.get_inventory("creature:#{acc.id}") || [])[ref] or api_error(404, 'no such item')
  to = combat_creature_options.find { |c| c[:id].to_s == b['creature_id'].to_s } or api_error(422, 'not in the encounter')
  api_error(422, 'that is you') if to[:id].to_s == acc.id.to_s
  qty = b['quantity'].to_i.clamp(1, stack.quantity.to_i)
  item = (downtime_items(mine, acc).find { |it| it[:ref] == ref } || {})[:name] || stack.item_type
  # Given at once: nothing to roll, so nothing for the DM to approve (author, 2026-12-18).
  from = "creature:#{acc.id}"
  Equipment.instance.transfer_stack(from, "creature:#{to[:id]}", ref, quantity: qty)
  Equipment.instance.cleanup(from)
  api_json(ok: true, item: item)
end

post '/api/dm/gives/:id/approve' do
  api_dm!
  g = GIVE_REQUESTS.find { |x| x['id'] == params[:id] } or api_error(404, 'that request is gone')
  GIVE_REQUESTS.delete(g)
  ref = give_stack_ref(g) or api_error(409, "#{g['from_name']} no longer has #{g['item']}")
  from = "creature:#{g['from_id']}"
  Equipment.instance.transfer_stack(from, "creature:#{g['to_id']}", ref, quantity: g['quantity'])
  Equipment.instance.cleanup(from)
  api_json(ok: true)
end

post '/api/dm/gives/:id/deny' do
  api_dm!
  GIVE_REQUESTS.reject! { |x| x['id'] == params[:id] }
  api_json(ok: true)
end

post '/api/downtime/use_item' do
  mine, acc = downtime_actor!
  body = (JSON.parse(request.body.read) rescue {}) || {}
  ref = body['ref'].to_i
  refuse_hidden_target!(body['target_id'])
  item = downtime_items(mine, acc).find { |it| it[:ref] == ref } or api_error(404, 'no such item')
  target = if item[:thrown] && body['target_id'].to_s == 'object' then { id: nil, creature_id: nil }
           elsif body['target_id'].to_s.empty? || item[:self_only] then mine
           else encounter_state.combatant(body['target_id'].to_i)
           end
  api_error(422, 'choose a target') unless target
  if (why = Equipment.instance.beyond_tier("creature:#{acc.id}", Equipment.instance.get_inventory("creature:#{acc.id}")[ref]))
    api_error(422, "#{item[:name]} does not work for #{acc.name}: #{why}")
  end
  api_error(422, 'throw it at someone else or an object') if item[:thrown] && target[:id] == mine[:id]
  downtime_throw!(mine, acc, item, target, body['dice']) if item[:thrown]
  es = encounter_state
  cost = Encounter::Config.main_action_minimum
  api_error(409, "needs #{cost} Combat Pool dice") if es.combat_pool_remaining(mine[:id]).to_i < cost

  spelled = (consumable_spell_items(acc.id) rescue []).find { |it| it[:ref] == ref }
  if spelled && downtime_item_rolls?(spelled, target[:creature_id])
    # It rolls: the same action as in combat, for the DM to approve.
    # Keyed as the turn menu keys it: "item:" before the Item's own "item:<ref>".
    opt = api_turn_options(mine).find { |o| o[:key] == "item:item:#{ref}" } or api_error(422, 'this item cannot be used now')
    api_error(422, opt[:disabled_reason]) if opt[:disabled]
    flow, err = start_cast_flow(mine, opt, body['dice'], target[:id] == mine[:id] ? nil : target[:id])
    api_error(422, err) if err
    dm_auto_approve!(flow) if dm_device?
    api_json(ok: true, flow: flow_status_view(flow))
  end
  done = spelled ? downtime_apply_item(mine, spelled.merge(form: item[:form]), target[:id]) : downtime_apply_item(mine, item, target[:id])
  api_error(422, 'could not use it') unless done
  es.spend_combat_pool(mine[:id], cost)
  api_json(ok: true, used: item[:name])
end

# The answer to *Sheathe your weapons?* as the phase left combat: sheathe them
# all, or keep them drawn.
post '/api/downtime/sheathe' do
  _mine, acc = downtime_actor!
  body = (JSON.parse(request.body.read) rescue {}) || {}
  Equipment.instance.sheathe_all("creature:#{acc.id}") if body['sheathe'] == true
  encounter_state.answer_sheathe!(acc.id)
  api_json(ok: true)
end

# Draw a Ritual (abilities_design.md → Rituals): its gold is paid at the start
# and never refunded (author, 2026-12-15); its time runs on the clock as a
# Long Cast, which is finished like any other cast once the time is up.
post '/api/downtime/ritual' do
  mine, acc = downtime_actor!
  body = (JSON.parse(request.body.read) rescue {}) || {}
  r = downtime_rituals(acc).find { |x| x[:spell] == body['spell'].to_s } or api_error(404, 'no such ritual')
  api_error(422, "#{r[:spell]} is above your Tier") unless r[:allowed]
  es = encounter_state
  round = es.current_abs_round or api_error(409, 'the clock is not set')
  # The Spell's own Mana, paid as the circle is drawn, as any Long Cast pays
  # when begun; its finishing cast then costs none (abilities_design.md → Rituals).
  mana_left = (downtime_vitals(mine[:creature_id], acc)[:mana] rescue 0).to_i
  api_error(409, "not enough Mana (#{r[:mana]})") if r[:mana] > mana_left
  inst = Equipment.instance
  owner = "creature:#{acc.id}"
  paid = if r[:gold] <= 0 then true
         else
           from_pc = [r[:gold], inst.get_total_wealth(owner)].min
           rest = r[:gold] - from_pc
           if rest.positive? && rest > inst.get_total_wealth('party') then false
           else
             inst.debit_wealth(owner, from_pc) if from_pc.positive?
             inst.debit_wealth('party', rest) if rest.positive?
             true
           end
         end
  api_error(409, "not enough gold (#{r[:gold]} gp)") unless paid
  es.spend_reaction_mana(mine[:id], r[:mana])
  Conditions.store.persist!
  ends = round + (r[:minutes] * es.send(:rounds_per_day)) / Encounter::State::MINUTES_PER_DAY
  es.begin_long_cast(mine[:id], spell_name: r[:spell], source: "ritual:#{acc.id}", spell_tier: r[:tier],
                                cast_skill: ritual_cast_skill(acc, r[:spell]), ends_on_round: ends,
                                time: { unit: 'minutes', amount: r[:minutes] })
  api_json(ok: true, ritual: r[:spell])
end

# --- Looting on the tablet (T-08) -------------------------------------------
# The pile with Claim and Give, as on the web page. Loot sweeps what is left
# into the Party's Sell Pile only once every player has pressed it, or the DM
# has (author, 2026-12-15).
LOOT_VOTES = Hash.new { |h, k| h[k] = Set.new }

helpers do
  def loot_voters
    pcs = Creatures.player_controlled.map { |c| c[:id].to_s }
    encounter_state.combatants.map { |c| c[:creature_id].to_s }.select { |id| pcs.include?(id) }.uniq
  end

  def tablet_loot_view(viewer_creature_id)
    return nil unless encounter_state.phase == :looting
    pile = combat_pile_owner
    cat  = Equipment.catalog
    items = (Equipment.instance.get_inventory(pile) || []).each_with_index.filter_map do |s, i|
      next unless s.quantity.to_i.positive?
      { index: i, name: (CreatureSheet.item_display_name(s, cat) rescue s.item_type), quantity: s.quantity.to_i, tier: s.tier }
    end
    voters = loot_voters
    votes  = LOOT_VOTES[pile] & voters
    { items: items, votes: votes.size, voters: voters.size,
      voted: !!(viewer_creature_id && votes.include?(viewer_creature_id.to_s)),
      give_to: combat_creature_options.map { |c| { creature_id: c[:id], name: c[:name] } } }
  end

  def sweep_loot!(pile)
    stacks = Equipment.instance.get_inventory(pile) || []
    Equipment.instance.distribute_loot_pile(pile, stacks.each_index.map { |i| { stack_ref: i, target_owner_id: 'party' } }) unless stacks.empty?
    LOOT_VOTES.delete(pile)
  end

  # Who a loot button acts for: the player's Character, or the DM tablet's pick.
  def loot_creature_id
    return assigned_character_id unless dm_device?
    dm_actor&.dig(:creature_id)
  end

  def loot_body
    (JSON.parse(request.body.read) rescue {}) || {}
  end
end

post '/api/loot/claim' do
  api_error(409, 'not looting') unless encounter_state.phase == :looting
  cid = loot_creature_id or api_error(422, 'pick a creature first')
  b = loot_body
  pile = combat_pile_owner
  idx = b['index'].to_i
  stack = Equipment.instance.get_inventory(pile)[idx] or api_error(404, 'no such item')
  qty = b['quantity'].to_i.clamp(1, stack.quantity.to_i)
  Equipment.instance.transfer_stack(pile, "creature:#{cid}", idx, quantity: qty)
  Equipment.instance.cleanup(pile)
  api_json(ok: true)
end

post '/api/loot/give' do
  api_error(409, 'not looting') unless encounter_state.phase == :looting
  b = loot_body
  pile = combat_pile_owner
  idx = b['index'].to_i
  target = b['creature_id'].to_s
  stack = Equipment.instance.get_inventory(pile)[idx] or api_error(404, 'no such item')
  api_error(422, 'not in the encounter') unless combat_creature?(target)
  qty = b['quantity'].to_i.clamp(1, stack.quantity.to_i)
  Equipment.instance.transfer_stack(pile, "creature:#{target}", idx, quantity: qty)
  Equipment.instance.cleanup(pile)
  api_json(ok: true)
end

post '/api/loot/sweep' do
  api_error(409, 'not looting') unless encounter_state.phase == :looting
  pile = combat_pile_owner
  if dm_device?
    sweep_loot!(pile)
    api_json(ok: true, swept: true)
  end
  cid = assigned_character_id or api_error(422, 'no character')
  LOOT_VOTES[pile] << cid.to_s
  voters = loot_voters
  if voters.any? && (voters - LOOT_VOTES[pile].to_a).empty?
    sweep_loot!(pile)
    api_json(ok: true, swept: true)
  end
  api_json(ok: true, swept: false)
end

# --- Passing time from the DM tablet (T-08) -----------------------------------
# Every way of passing time gives the Combat Pools back (time_passed!, run by
# chronicle.rb's after filter whenever the clock moves).
post '/api/dm/time' do
  api_dm!
  api_error(409, 'in combat') if api_in_combat?
  b = (JSON.parse(request.body.read) rescue {}) || {}
  n = [b['amount'].to_i, 1].max
  per_minute = Timekeeping.rounds_per_day / 1440.0
  case b['unit'].to_s
  when 'round'  then chronicle_store.advance_time(rounds: n)
  when 'minute' then chronicle_store.advance_time(rounds: (n * per_minute).round)
  when 'hour'   then chronicle_store.advance_time(rounds: (n * 60 * per_minute).round)
  when 'night'  then rest_night!
  else api_error(422, 'unknown unit')
  end
  api_json(ok: true)
end
