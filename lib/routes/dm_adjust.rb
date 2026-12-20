# The DM's own corrections (docs/project/device_assignment.md → The DM tablet →
# DM tools): a Combatant's numbers set by hand, and Back a Turn.

helpers do
  ADJUST_DAMAGE = { 'minor' => 'Minor damage', 'moderate' => 'Moderate damage', 'major' => 'Major damage' }.freeze

  # What the DM may set on +c+ right now (encounter_initiative_stub.md →
  # Editing): { key, label, value, max } each; max nil where there is none.
  def adjust_fields(c)
    es   = encounter_state
    acc  = (Creatures.lookup(c[:creature_id]) rescue nil)
    st   = Conditions.store.instance_for(c[:creature_id]).state
    out  = ADJUST_DAMAGE.map { |sev, label| { key: sev, label: label, value: st.hp_damage[sev.to_sym].to_i, max: nil } }
    mana = (acc&.max_mana rescue nil).to_i
    out << { key: 'mana', label: 'Mana', value: [mana - st.mana_spent, 0].max, max: mana } if mana.positive?
    pool = (es.get_combat_pool(c[:id]) rescue nil).to_i
    out << { key: 'pool', label: 'Combat Pool', value: [pool - c[:combat_pool_spent].to_i, 0].max, max: pool } if pool.positive?
    # A turn's own: only the creature whose turn is under way has any to set.
    if adjust_main_actions?(c)
      out << { key: 'main_actions', label: 'Main Actions', value: [es.main_actions_remaining(c[:id]).to_i, 0].max, max: nil }
    end
    out << { key: 'bleeding', label: 'Bleeding', value: (st.afflictions['bleeding'] || {})[:potency].to_i, max: nil }
    out << { key: 'toxicity', label: 'Magic toxicity', value: st.magic_toxicity.to_i, max: nil }
    # Hide it from the players or show it again (docs/project/scenes.md → Hidden
    # creatures): a number like the rest, so the tablet needs no field of its own.
    out << { key: 'hidden', label: 'Hidden from players (0 no, 1 yes)', value: c[:hidden] ? 1 : 0, max: nil } if adjust_hidden?(c)
    out
  end

  def adjust_hidden?(c) = !encounter_state.combat_active? && !creature_is_pc?(c[:creature_id])

  def adjust_main_actions?(c)
    es = encounter_state
    es.combat_active? && es.acting_combatant_id == c[:id] && es.turn_started?(c[:id])
  end

  # Set one of them to +value+, a whole number of 0 or more. Returns why not, or nil.
  def adjust!(c, key, value)
    es   = encounter_state
    inst = Conditions.store.instance_for(c[:creature_id])
    case key.to_s
    when *ADJUST_DAMAGE.keys then inst.set_hit_point_damage(key, value)
    when 'mana'
      max = Creatures.lookup(c[:creature_id]).max_mana.to_i
      inst.set_mana_spent(amount: max - value, mana_max: max)
    when 'pool' then es.set_combat_pool_remaining(c[:id], value)
    when 'main_actions'
      return 'not on its turn' unless adjust_main_actions?(c)
      es.set_main_actions_remaining(c[:id], value)
    when 'bleeding'
      tier = (Creatures.lookup(c[:creature_id]).tier rescue 0).to_i
      inst.set_affliction_potency('bleeding', value, inflicter_tier: tier,
                                                     current_round: es.bleed_first_resolution_round(c[:id]))
    when 'toxicity' then inst.set_magic_toxicity(value)
    when 'hidden'
      return 'not during a fight' unless adjust_hidden?(c)
      es.set_hidden(c[:id], value.positive?)
    else return 'unknown field'
    end
    nil
  end

  # Typed values land as written; the one thing they do by themselves is
  # drop the channels and casts of a Creature they leave unable to act.
  def adjusted!
    Conditions.store.persist!
    encounter_state.end_channels_and_casts_of_those_who_cannot_act
  end

  # The turn Back a Turn gives back: { combatant_id, name }, or nil. An End
  # Turn nothing has followed can be taken back even when it left its creature
  # with no turn to be given (dead by its own End Turn).
  def back_turn_view
    es = encounter_state
    return nil unless es.combat_active?
    last = es.ended_turns.last or return nil
    id = es.back_turn_to || (TurnUndo.untouched? ? last : nil)
    c = id && es.combatant(id) or return nil
    { combatant_id: id, name: tracker_name(c) }
  end

  # Back a Turn (encounter_design.md → Back A Turn). Returns why not, or nil.
  def back_turn!
    es = encounter_state
    unless TurnUndo.take_back!
      up = es.acting_combatant_id
      es.back_turn or return 'no turn to go back to'
      # A request belongs to the turn it was asked in (lib/player_requests.rb).
      PlayerRequests.instance.for_turn(up, nil) if up
    end
    action_flows.clear_table!
    nil
  end
end

get '/api/dm/adjust/:combatant_id' do
  api_dm!
  c = encounter_state.combatant(params[:combatant_id].to_i) or api_error(404, 'unknown creature')
  api_json(ok: true, combatant_id: c[:id], name: tracker_name(c), fields: adjust_fields(c))
end

# Body: { values: { <key>: <whole number> } }, only the ones to change. A
# value that cannot be set changes none of them.
post '/api/dm/adjust/:combatant_id' do
  api_dm!
  body = (JSON.parse(request.body.read) rescue nil)
  values = body.is_a?(Hash) ? body['values'] : nil
  api_error(400, 'invalid payload') unless values.is_a?(Hash) && !values.empty?
  c = encounter_state.combatant(params[:combatant_id].to_i) or api_error(404, 'unknown creature')
  offered = adjust_fields(c).map { |f| f[:key] }
  parsed = values.to_h { |k, v| [k.to_s, v.is_a?(Integer) ? v : Integer(v.to_s.strip, 10, exception: false)] }
  bad = parsed.find { |k, v| v.nil? || v.negative? || !offered.include?(k) }
  api_error(422, "#{bad[0]}: cannot be set to that") if bad
  parsed.each { |k, v| adjust!(c, k, v) }
  adjusted!
  api_json(ok: true)
end

post '/api/dm/back_turn' do
  api_dm!
  err = back_turn!
  api_error(409, err) if err
  api_json(ok: true)
end

# The same, from the Encounter page's turn panel.
post '/encounter/back_turn' do
  require_dm!
  back_turn!
  redirect back || '/encounter'
end
