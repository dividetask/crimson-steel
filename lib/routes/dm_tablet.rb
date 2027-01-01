# The DM tablet (docs/project/device_assignment.md → DM devices): the Android
# app on a device the DM made a DM device. It shows the player's Initiative
# screen, as the DM:
#
# * It plays every Combatant no player's phone plays (NPCs, enemies, players
#   without the app): their steps and Rolls in an action are asked on it, the
#   way a phone is asked for its player's (lib/action_flow.rb). While it is on,
#   the builder on the DM's page leaves those Rolls to it.
# * On such a Combatant's turn it offers that Combatant's actions; what it
#   asks for is approved at once.
# * It approves or denies the players' requests (with a fudge). What it
#   approves runs on the server (lib/routes/server_flows.rb), which takes its
#   Confirm and Commit; for an action approved on the DM's page, the same
#   buttons press that page's builder.
#
# Same JSON as the player's GET /api/initiative and /api/prompts (lib/routes/api.rb),
# plus `dm: { requests, actions }`.

# The DM tablet's new public rolls: the Roll Log after `since` (its newest
# when the server started), the `shown` newest, less those closed.
DM_ROLLS = { since: (RollLog.store.recent(1).first || {})['id'].to_i, shown: 5, closed: Set.new }

helpers do
  # Seen this recently, the DM tablet counts as on: the app fetches at least
  # every 30 seconds while it is on screen.
  DM_TABLET_SEEN_SECONDS = 90

  def dm_tablet_present?
    return @dm_tablet_present unless @dm_tablet_present.nil?
    cutoff = Time.now - DM_TABLET_SEEN_SECONDS
    @dm_tablet_present = DeviceRegistry.instance.list.any? do |d|
      d['dm'] == true && DeviceRegistry::APP_ID.match?(d['device_id'].to_s) &&
        ((Time.iso8601(d['last_seen'].to_s) rescue Time.at(0)) > cutoff)
    end
  end

  # A step or Roll of +cid+ is asked on a device: their player's phone, or
  # the DM tablet for everyone else. nil is the DM's own Luck.
  def prompt_claimed?(cid)
    return dm_tablet_present? if cid.nil?
    claimed_combatant?(cid) || dm_tablet_present?
  end

  # The Combatants the DM plays: every one no player's phone plays.
  def dm_combatant_ids
    encounter_state.combatants.reject { |c| claimed_combatant?(c[:id]) }.map { |c| c[:id] }
  end

  # The Acting Combatant: the DM plays it, or steps in on a player's turn
  # (the player's tablet may act too; author, 2026-12-16).
  def dm_actor
    es = encounter_state
    # Out of combat the DM tablet acts for whichever creature it picked
    # (`actor_id` in the query), a player's or an NPC (T-08).
    return (params[:actor_id].to_s.empty? ? nil : es.combatant(params[:actor_id].to_i)) unless api_in_combat?
    es.combatant(es.acting_combatant_id)
  end

  # Whose steps the DM tablet answers: every creature no phone plays, and the
  # player whose turn it is.
  def dm_prompt_ids
    acting = api_in_combat? && encounter_state.acting_combatant_id
    (dm_combatant_ids + [acting]).compact.uniq
  end

  def api_dm!
    api_error(403, 'DM only') unless dm_device?
  end

  # Steps and Rolls waiting on the DM tablet, each headed by whose it is.
  def dm_prompts
    ids = dm_prompt_ids
    action_flows.active.select { |f| f.stage == 'builder' }.flat_map do |f|
      f.tasks.select do |t|
        next false unless t['owner_id'].nil? || ids.include?(t['owner_id'])
        next false if t['step'].start_with?('reaction:', 'damage:', 'karthak:') && t['status'] == 'approved'
        t['kind'] == 'choice' || (t['kind'] == 'roll' && t['claimed'])
      end.map do |t|
        view = flow_prompt_view(f, t, ids)
        # Told from no one's side: the DM is not the creature.
        view.merge(title: "#{t['owner_name']}: #{view[:title]}", action_line: f.title_line([]),
                   headline: view[:headline] && f.headline([]))
      end
    end
  end

  # The DM tablet's Sheet tab: +creature_id+'s sheet, or (none given) the
  # acting creature's, else the first Player Character's.
  def dm_sheet_view(creature_id)
    es = encounter_state
    cid = creature_id.to_s
    cid = es.combatant(es.acting_combatant_id)&.dig(:creature_id).to_s if cid.empty? && es.combat_active?
    cid = Creatures.player_controlled.first&.dig(:id).to_s if cid.empty?
    acc = (Creatures.lookup(cid) rescue nil) or api_error(404, 'no such creature')
    # A Roll the DM rolls for a player is in that player's colour; any other in the DM's.
    pc = Creatures.player_controlled.any? { |c| c[:id].to_s == acc.id.to_s }
    api_sheet(acc).merge(levels_to_take: 0, dm_view: true, following_turn: creature_id.to_s.empty?,
                         dice_color: DiceColors.instance.hex_for(pc ? acc.id : DiceColors::DM))
  end

  SAVE_ATTRIBUTES = { 'str' => 'Strength', 'dex' => 'Dexterity', 'con' => 'Constitution', 'int' => 'Intelligence',
                      'wis' => 'Wisdom', 'cha' => 'Charisma' }.freeze

  # The players' requests waiting on the DM: actions (with the fudge for
  # their roll) and plain requests (a Move, a Retarget).
  # The players' public rolls since the server started, until the DM closes
  # them (author, 2026-12-16): the newest few, a group check's left to its card.
  def dm_new_rolls_view
    RollLog.store.recent.take_while { |e| e['id'] > DM_ROLLS[:since] }
           .reject { |e| DM_ROLLS[:closed].include?(e['id']) || GROUP_CHECK_LOG_IDS.include?(e['id']) }
           .first(DM_ROLLS[:shown]).map { |e| history_check_view(e, false, dm: true).merge(id: e['id']) }
  end

  def dm_requests_view
    es = encounter_state
    flows = action_flows.active.select { |f| f.stage == 'declare' }.map do |f|
      decl = f.stage_tasks('declare').first
      { kind: 'action', id: f.id, task_id: decl && decl['id'], actor: f.actor_name, text: f.summary,
        fudge: !plain_cast_flow?(f) && (!f.blob.nil? || %w[attack cast item break_free].include?(f.kind)) }
    end
    acting = es.acting_combatant_id
    plain = if acting
              PlayerRequests.instance.for_turn(acting, PlayerRequests.turn_key(es, acting)).map do |r|
                { kind: 'request', id: r['id'], actor: flow_names[acting], text: r['label'].to_s, fudge: false }
              end
            else
              []
            end
    flows + plain + CheckRequests.instance.waiting.map { |e| check_request_view(e) } + area_save_views +
      GIVE_REQUESTS.map { |g| give_request_view(g) }
  end

  # The actions open in a builder: every Roll as the DM sees it, what the
  # builder can do now, and the damage screen's lines.
  def dm_actions_view
    action_flows.active.select { |f| f.stage == 'builder' }.map do |f|
      bv = f.builder_view
      rolls = f.roll_overview.map do |r|
        phone = r[:owner_id] && claimed_combatant?(r[:owner_id])
        { task_id: r[:task_id], owner: r[:owner], name: r[:name], status: r[:status], by: r[:by],
          successes: r[:successes], final: r[:final], tn: r[:tn], starting_value: r[:starting_value],
          # A player's Roll waiting for the DM's Approve: fudged there, once
          # (one approved already, or rolled with the attack, is not asked again).
          fudge: phone && r[:locked] ? (f.task(r[:task_id])['fudge'] || 'none') : nil,
          # The Roll's Circumstance, which the DM may set until the Roll is in
          # (`modifier`: for an app from before v0.156); a player's only while it waits.
          **(if r[:by] != 'player' && r[:status] != 'approved' && !r[:rider] && !r[:extra] && (!phone || r[:locked])
               { circumstance: r[:circumstance], modifier: r[:modifier] }
             else
               { circumstance: nil, modifier: nil }
             end),
          locked: r[:locked] }
      end
      ui = (f.live? && f.ui) || {}
      { flow_id: f.id, action_line: f.title_line([]), live: f.live?, waiting_on: bv[:waiting_on], rolls: rolls,
        # Open, but the page never says what it can do: its scripts are from before the DM tablet.
        page_outdated: f.live? && f.ui.nil?,
        confirm: !!ui['confirm'], rider_confirm: !!ui['rider_confirm'], commit: !!ui['commit'],
        # The damage screen's lines; an editable one (its key) the tablet may change.
        result: Array(ui['result']).map do |l|
          { label: l['label'].to_s, value: l['value'].to_s, key: (l['key'].to_s if l['editable']) }
        end,
        card: (damage_card_view(f, ui['card'], ui['result']) if ui['card'].is_a?(Hash)) }
    end
  end

  # The attack's damage card on the DM tablet: who hit whom, each damage
  # line with how it was reached, its Minor / Moderate / Major split, and
  # the numbers the DM may change (each line's total and the Threshold).
  CARD_KEYS = %w[damage enchant_damage threshold].freeze
  def damage_card_view(flow, card, result)
    net = card['net_dos'].to_i
    # A missed second claw still lands the held first one (Rend).
    hit = card['hit'] && (DiceResolution.success?(net) || !card.dig('math', 'rend_first').nil?)
    weapon = flow.action_name.to_s
    title = "#{flow.actor_name} #{hit ? 'Hits' : 'Misses'} #{flow.name_of(flow.target_id)}#{" with #{weapon}" unless weapon.empty?}"
    out = { title: title, detail: successes_text(net), lines: [], threshold: nil, extras: [] }
    return out unless hit

    m = card['math'] || {}
    ench = card['enchantment']
    terms = [[m['base'], m['base_label'] || 'Base'], *bonus_terms(m), [m['successes'], nil]]
    terms << [m['rend_first'], 'first claw (Rend)'] if m['rend_first']
    reduce = [[m['inherent_dr'], 'tier mismatch'], [m['passive_dr'], 'armor'], [m['reaction_dr'], 'reaction']]
    out[:lines] << damage_line(card['damage'], ench ? card['damage_type'] : nil, 'damage', terms, reduce,
                               m['computed'], card['severity'])
    if ench.is_a?(Hash)
      em = ench['math'] || {}
      out[:lines] << damage_line(ench['damage'], ench['damage_type'], 'enchant_damage',
                                 [*bonus_terms(em), [em['successes'], nil], [em['aces'], 'Ace']],
                                 [[em['reduced'], 'reduction left over']],
                                 [em['bonus'].to_i + em['successes'].to_i + em['aces'].to_i - em['reduced'].to_i, 0].max,
                                 ench['severity'])
    end
    out[:threshold] = card['threshold'].to_i
    out[:threshold_math] = threshold_math(card['threshold_math'], out[:threshold])
    out[:extras] = Array(result).reject { |l| CARD_KEYS.include?(l['key'].to_s) || l['value'].to_s.to_i.zero? }.map do |l|
      { label: l['label'].to_s, value: l['value'].to_s, key: (l['key'].to_s if l['editable']) }
    end
    out
  end

  # The weapon's bonus damage by Bonus Type: "2 Competency + 1 Inherent"; a
  # payload from before the split reads "3 Bonus".
  def bonus_terms(m)
    parts = m['bonus_parts']
    return [[m['bonus'], 'Bonus']] unless parts.is_a?(Hash) && !parts.empty?
    parts.map { |type, n| [n, type.to_s.capitalize] }
  end

  # "30 Damage (8 Strength + 4 Bonus + 13 successes)"; a DM-set total keeps the
  # reckoning it replaced: "25 Damage (set; was 30: …)".
  def damage_line(amount, type, key, terms, reduce, computed, severity)
    parts = terms.reject { |v, _| v.to_i.zero? }.map { |v, l| l ? "#{v.to_i} #{l}" : successes_text(v.to_i) }
    parts = ['0'] if parts.empty?
    text = parts.join(' + ').gsub(' + -', " \u2212 ") + reduce.reject { |v, _| v.to_i.zero? }.map { |v, l| " \u2212 #{v.to_i} #{l}" }.join
    text = "set; was #{computed.to_i}: #{text}" if computed && amount.to_i != computed.to_i
    label = [type.to_s.empty? ? nil : type.to_s.capitalize, 'Damage'].compact.join(' ')
    { amount: amount.to_i, key: key, label: label, math: text,
      severity: %w[minor moderate major].filter_map { |k| (n = severity.to_h[k].to_i).positive? ? "#{n} #{k.capitalize}" : nil }.join(', ') }
  end

  # "3 weapon + 2 Damage Resilience"; a DM-set Threshold: "set; was 5: …".
  def threshold_math(tm, shown)
    return nil unless tm.is_a?(Hash)
    weapon, resil = tm['weapon'].to_i, tm['resilience'].to_i
    text = "#{weapon} weapon + #{resil} Damage Resilience"
    shown == weapon + resil ? text : "set; was #{weapon + resil}: #{text}"
  end

  def successes_text(n) = "#{n} #{n.abs == 1 ? 'success' : 'successes'}"

  # GET /api/initiative for the DM tablet.
  def dm_initiative_view
    es = encounter_state
    reconcile_player_combatants!
    acting = es.acting_combatant_id
    actor = dm_actor
    rows = es.combatants.map { |c| build_tracker_row(c, acting) }
    rows = rows.sort_by { |r| [r[:initiative].to_s.empty? ? 1 : 0, invert_init(r[:initiative].to_s), r[:combatant_id]] }
    me = nil
    if actor
      acc = (Creatures.lookup(actor[:creature_id]) rescue nil)
      pool_max = (es.get_combat_pool(actor[:id]) rescue nil)
      v = acc && (CreatureSheet.vitals(acc, acc.tier) rescue nil)
      me = { combatant_id: actor[:id],
             pool: pool_max && { remaining: (es.combat_pool_remaining(actor[:id]) rescue 0), max: pool_max },
             main_actions_remaining: (es.main_actions_remaining(actor[:id]) rescue nil),
             mana: v && v[:mana], toxicity: v && v[:toxicity],
             weapon_attacks_only: es.weapon_attacks_only?(actor[:id]), creatures_before: 0 }
    end
    ids = dm_combatant_ids
    offered = actor ? api_available_options(actor, true) : []
    key = actor && PlayerRequests.turn_key(es, actor[:id])
    {
      ok: true, dm: { requests: dm_requests_view, actions: dm_actions_view,
                      # Out of combat: the group checks panel (group_checks.rb).
                      # Never in the combat phase, Start Combat or not (author, 2026-12-26).
                      group_panel: (es.phase == :combat ? nil : group_check_panel),
                      group_checks: GROUP_CHECKS.map { |gc| group_check_dm_view(gc) },
                      rolls: dm_new_rolls_view,
                      # The turn Back a Turn would return to (lib/routes/dm_adjust.rb).
                      back_turn: back_turn_view },
      phase: es.phase.to_s, tab_title: phase_tab_title(es.phase),
      phases: encounter_phases.map { |k, label| { key: k.to_s, label: label } },
      # The Scenes a Social Encounter can be in, and the one it is in.
      scenes: scene_choices.map { |s| { id: s['id'], title: scene_label(s) } },
      scene_id: encounter_state.current_scene_id,
      scene: api_scene_view(dm: true),
      clock: api_clock_view,
      # Start Combat waits on the players' tablets; the DM may roll the rest (Roll All).
      initiative_pending: es.initiative_pending?,
      # Every roll is up: Start Combat hands the first turn over.
      initiative_ready: es.initiative_ready?,
      initiative_waiting: initiative_waiting_names,
      initiative_board: initiative_board_view,
      # Start Combat's Map choice.
      maps: atlas_state.list_maps.map { |m| { id: m[:id], name: m[:name].to_s } },
      active_map_id: atlas_state.active_map_id,
      combat_active: api_in_combat?, round_label: es.round_label,
      acting_combatant_id: acting, my_turn: !actor.nil?, me: me, map: (api_target_map if api_in_combat?),
      # Any Combatant's turn, a player's too: the DM starts it.
      awaiting_start: !!(api_in_combat? && acting && !es.turn_under_way?(acting)),
      # It waits to end, not to start.
      turn_ending: !!(api_in_combat? && acting && es.turn_ending?(acting)),
      # The saves due before that turn starts (encounter_turn_saves.rb).
      turn_saves: turn_saves_view(turn_save_combatant, dm: true),
      order: rows.map do |r|
        { combatant_id: r[:combatant_id], name: (r[:hidden] ? "#{r[:name]} (hidden)" : r[:name]), is_pc: r[:is_pc], acting: r[:acting],
          # The bar at the bottom follows the Acting Combatant.
          is_you: r[:combatant_id] == acting, initiative: r[:initiative],
          initiative_dice: Encounter::Initiative.decode(r[:initiative].to_s) }.merge(api_status_view(r, es, dm: true))
      end,
      options: offered,
      # Out of combat: the creature the DM acts for (T-08), and whom it may pick.
      downtime: (actor && !api_in_combat? ? downtime_view(actor, Creatures.lookup(actor[:creature_id])) : nil),
      dm_actors: (api_in_combat? ? [] : dm_actor_options.map do |a|
        { combatant_id: a[:combatant_id], name: hidden_combatant_ids.include?(a[:combatant_id]) ? "#{a[:name]} (hidden)" : a[:name] }
      end),
      loot: tablet_loot_view(actor && actor[:creature_id]),
      busy: !!(actor && blocking_flow(actor)),
      targets: offered.empty? ? [] : api_targets(actor),
      prompts: dm_prompts,
      flows: actor ? action_flows.active.select { |f| f.attacker_id == actor[:id] }.map { |f| flow_status_view(f) } : [],
      shared: [],
      news: api_in_combat? ? news_view(ids) : [],
      actions: [],
      latest: latest_view(ids, dm: true),
      table_clears: action_flows.clears,
      requests: actor ? PlayerRequests.instance.for_turn(actor[:id], key).map { |r| api_request_view(r) } : []
    }
  end

  # What the DM tablet asks for an NPC is approved at once: an action opens
  # in its builder on the DM's page; a plain request is applied.
  # Every action is approved as it is asked for and runs on the server
  # (author, 2026-12-18). +hold+: a player's own Roll still waits for the DM
  # tablet's Approve, with its fudge and Circumstance (action_flow.md → Fudging).
  def dm_auto_approve!(flow, hold: false)
    decl = flow.stage_tasks('declare').first
    action_flows.synchronize { flow.hold_request_rolls = true } if hold
    err = decl && approve_flow!(flow, decl['id'], server: true)
    api_error(422, err) if err
  end
end

post '/api/dm/start_turn' do
  api_dm!
  api_error(409, 'no turn to start') unless start_turn!
  api_json(ok: true)
end

post '/api/dm/automate_turn' do
  api_dm!
  api_error(409, 'no turn to automate') unless automate_turn!
  api_json(ok: true)
end

# Approve a player's request. Body: { fudge } for an action's own roll, or
# { hold: true } to leave that roll locked until its own Approve.
post '/api/dm/flows/:id/approve' do
  api_dm!
  body = (JSON.parse(request.body.read) rescue nil) || {}
  f = action_flows.find(params[:id])
  api_error(404, 'unknown action') unless f && f.active?
  decl = f.stage == 'declare' && f.stage_tasks('declare').first
  api_error(409, 'already approved') unless decl
  # `hold`: the tablet asks fudge and Circumstance on the Roll itself, once.
  action_flows.synchronize { f.hold_request_rolls = true } if body['hold']
  err = approve_flow!(f, decl['id'], body['fudge'], circumstance: body['circumstance'], modifier: body['modifier'], server: true)
  api_error(422, err) if err
  api_json(ok: true)
end

# Open an approved action in its builder on the DM's page again (it did not open).
post '/api/dm/flows/:id/open' do
  api_dm!
  f = action_flows.find(params[:id])
  api_error(404, 'unknown action') unless f && f.active? && f.stage == 'builder'
  action_flows.synchronize { f.reopen! }
  api_json(ok: true)
end

# Deny a request, or cancel an action in progress.
post '/api/dm/flows/:id/cancel' do
  api_dm!
  f = action_flows.find(params[:id])
  api_error(404, 'unknown action') unless f && f.active?
  action_flows.synchronize { f.cancel! }
  api_json(ok: true)
end

post '/api/dm/requests/:id/approve' do
  api_dm!
  es = encounter_state
  acting = es.acting_combatant_id
  req = acting && PlayerRequests.instance.for_turn(acting, PlayerRequests.turn_key(es, acting)).find { |r| r['id'] == params[:id] }
  api_error(404, 'unknown request') unless req
  err = apply_player_request!(acting, req)
  api_error(422, err) if err
  api_json(ok: true)
end

post '/api/dm/requests/:id/deny' do
  api_dm!
  PlayerRequests.instance.remove(params[:id])
  api_json(ok: true)
end

# Press the builder's Confirm or Commit (the server's, or the DM's page's). Body: { action }.
post '/api/dm/flows/:id/command' do
  api_dm!
  body = (JSON.parse(request.body.read) rescue nil) || {}
  f = action_flows.find(params[:id])
  api_error(404, 'unknown action') unless f && f.active?
  api_error(409, "the DM's page does not have this action open") unless f.live?
  begin
    action_flows.synchronize { f.command!(body['action']) }
  rescue ArgumentError => e
    api_error(422, e.message)
  end
  api_json(ok: true)
end

# Fudge a player's Roll before it is rolled. Body: { fudge }.
post '/api/dm/flows/:id/rolls/:task_id/fudge' do
  api_dm!
  body = (JSON.parse(request.body.read) rescue nil) || {}
  f = action_flows.find(params[:id])
  api_error(404, 'unknown action') unless f && f.active?
  begin
    action_flows.synchronize { f.set_fudge(params[:task_id], body['fudge']) }
  rescue ArgumentError => e
    api_error(422, e.message)
  end
  api_json(ok: true)
end

# The DM sets the Circumstance of any Roll not rolled yet. Body:
# { circumstance }. `/modifier` with { modifier } is an app from before
# v0.156: an amount to add.
%w[circumstance modifier].each do |what|
  post "/api/dm/flows/:id/rolls/:task_id/#{what}" do
    api_dm!
    body = (JSON.parse(request.body.read) rescue nil) || {}
    f = action_flows.find(params[:id])
    api_error(404, 'unknown action') unless f && f.active?
    begin
      action_flows.synchronize do
        what == 'modifier' ? f.set_modifier(params[:task_id], body['modifier']) : f.set_circumstance(params[:task_id], body['circumstance'])
      end
    rescue ArgumentError => e
      api_error(422, e.message)
    end
    api_json(ok: true)
  end
end

# Change a number on the damage screen. Body: { key, value }.
post '/api/dm/flows/:id/field' do
  api_dm!
  body = (JSON.parse(request.body.read) rescue nil) || {}
  f = action_flows.find(params[:id])
  api_error(404, 'unknown action') unless f && f.active?
  api_error(409, "the DM's page does not have this action open") unless f.live?
  api_error(422, 'no such field') unless Array(f.ui && f.ui['result']).any? { |l| l['editable'] && l['key'].to_s == body['key'].to_s }
  begin
    action_flows.synchronize { f.edit_field!(body['key'], body['value']) }
  rescue ArgumentError => e
    api_error(422, e.message)
  end
  api_json(ok: true)
end

# Approve a player's Roll (with its fudge): their phone may roll it. Body: { fudge }.
post '/api/dm/flows/:id/rolls/:task_id/release' do
  api_dm!
  body = (JSON.parse(request.body.read) rescue nil) || {}
  f = action_flows.find(params[:id])
  api_error(404, 'unknown action') unless f && f.active?
  begin
    action_flows.synchronize { f.release(params[:task_id], body['fudge'], circumstance: body['circumstance'], modifier: body['modifier']) }
  rescue ArgumentError => e
    api_error(422, e.message)
  end
  api_json(ok: true)
end

# Every sheet the DM tablet can open, in groups: who is in the encounter, the
# Player Characters, everyone else.
get '/api/dm/sheets' do
  api_dm!
  es = encounter_state
  seen = []
  encounter = es.combatants.filter_map do |c|
    id = c[:creature_id].to_s
    next if id.empty? || seen.include?(id)
    seen << id
    { id: id, name: tracker_name(c) }
  end
  pcs = Creatures.player_controlled.map { |c| { id: c[:id].to_s, name: c[:name] } }.reject { |c| seen.include?(c[:id]) }
  seen += pcs.map { |c| c[:id] }
  rest = Creatures.list.map { |id, name| { id: id.to_s, name: name } }.reject { |c| seen.include?(c[:id]) }
                  .sort_by { |c| c[:name].to_s }
  groups = [['In this encounter', encounter], ['Player Characters', pcs], ['Everyone else', rest]]
  api_json(ok: true, groups: groups.reject { |_, l| l.empty? }.map { |g, l| { label: g, sheets: l } })
end

# The DM tablet sets the Phase (docs/project/android_app.md → Phase). Body:
# { phase, places: { combat_id => place }, scene_id }. Combat starts a fight,
# fudged to +places+; any other Phase ends the fight under way. Social with a
# scene_id key (null for none) enters that Scene (docs/project/scenes.md); an
# older app sends none, and the Scene is left as it is.
post '/api/dm/phase' do
  api_dm!
  body = (JSON.parse(request.body.read) rescue nil) || {}
  phase = body['phase'].to_s
  api_error(400, 'unknown phase') unless Encounter::State::PHASES.map(&:to_s).include?(phase)
  es = encounter_state
  if phase == 'social' && body.key?('scene_id')
    sid = body['scene_id']
    api_error(404, 'no such active scene') unless enter_scene!(sid.nil? ? nil : sid.to_i)
  elsif phase == 'combat'
    places = (body['places'] || {}).to_h.transform_keys(&:to_i).transform_values(&:to_i)
    # Start Combat on the tablet picks the fight's Map, or none (author, 2026-12-16).
    if body.key?('map_id') && !es.combat_active?
      map_id = body['map_id'].nil? ? nil : body['map_id'].to_i
      api_error(422, 'unknown map') if atlas_state.set_active_map(map_id) == Atlas::ERROR
      clear_player_drawings!
    end
    es.combat_active? ? es.set_phase(:combat) : begin_combat!(places.select { |_, v| v.positive? })
  else
    if es.combat_active?
      es.end_combat
      action_flows.clear_table!
    end
    es.set_phase(phase)
  end
  clear_group_checks!
  action_flows.clear_table!
  api_json(ok: true, phase: es.phase.to_s)
end

post '/api/dm/roll_all_initiative' do
  api_dm!
  finish_initiative!
  api_json(ok: true)
end

post '/api/dm/start_first_turn' do
  api_dm!
  start_first_turn!
  api_json(ok: true)
end

# A tablet rolls its Initiative, held back since Start Combat: a player's own,
# or every Character a Shared tablet plays. Answers the dice to throw.
post '/api/initiative/roll' do
  ids = initiative_roll_ids
  api_error(409, 'nothing to roll') if ids.empty?
  shown = initiative_rolled!(ids)
  names = flow_names
  # Each in its roller's own dice colour, so a Shared tablet tells them apart (author, 2026-12-16).
  api_json(ok: true, rolls: shown.map { |id, dice| { combatant_id: id, name: names[id].to_s, dice: dice, color: roll_color(id) } })
end

helpers do
  # The Combatants this device rolls Initiative for.
  def initiative_device_combatants
    creatures = if shared_device? then shared_character_ids
                elsif (cid = assigned_character_id) then [cid.to_i]
                else []
                end
    encounter_state.combatants.select { |c| creatures.include?(c[:creature_id].to_i) }
  end

  # …and has not rolled yet.
  def initiative_roll_ids
    es = encounter_state
    initiative_device_combatants.select { |c| es.initiative_pending_for?(c[:id]) }.map { |c| c[:id] }
  end

  # This device's rolled Initiative, shown under "Waiting for:" while others still roll.
  def initiative_rolled_view
    es = encounter_state
    return [] unless es.initiative_pending?
    names = flow_names
    initiative_device_combatants.reject { |c| c[:initiative_string].to_s.empty? }
                                .map { |c| { name: names[c[:id]].to_s, string: c[:initiative_string].to_s, dice: Encounter::Initiative.decode(c[:initiative_string]),
                                             color: roll_color(c[:id]) } }
  end

  # From Start Combat until the first turn: every roll shown so far, in turn
  # order, then who still rolls on a tablet with one blank die per die. Each
  # with its HP bar (numbers on the DM tablet only). Public, so every tablet shows it.
  def initiative_board_view
    es = encounter_state
    return [] unless es.initiative_open?
    names = flow_names
    numbers = dm_device?
    bar = ->(c) { hp_bar_view(build_tracker_row(c, nil)[:hp], numbers: numbers) }
    rolled = es.combatants.reject { |c| c[:initiative_string].to_s.empty? }
    waiting = es.combatants.select { |c| es.initiative_pending_for?(c[:id]) && claimed_combatant?(c[:id]) }
    rolled.sort_by { |c| es.send(:turn_sort_key, c) }.map do |c|
      { name: names[c[:id]].to_s, string: c[:initiative_string].to_s, dice: Encounter::Initiative.decode(c[:initiative_string]),
        color: roll_color(c[:id]), rolled: true, hp_bar: bar.call(c) }
    end + waiting.map do |c|
      { name: names[c[:id]].to_s, string: '', dice: [], dice_count: c[:initiative_preroll].to_s.length, color: roll_color(c[:id]),
        rolled: false, hp_bar: bar.call(c) }
    end
  end

  # The Roll Initiative card, while this device has some to roll.
  def initiative_roll_view
    ids = initiative_roll_ids
    return nil if ids.empty?
    names = flow_names
    { names: ids.map { |id| names[id].to_s } }
  end
end

post '/api/dm/rolls/:id/close' do
  api_dm!
  DM_ROLLS[:closed] << params[:id].to_i
  api_json(ok: true)
end
