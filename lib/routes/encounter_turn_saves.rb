# Saves at the start of a turn (encounter_design.md → Saves at the start of a
# turn): the Afflictions and Free Saves due for the Acting Combatant are rolled before its
# turn starts and land when it does. The DM's own are rolled without dice; a
# player with a phone rolls theirs on it, once the DM approves the Roll.
# The saves at the end of a turn are rolled the same way, before it ends.

# The players' own save Rolls, for every phone's dice table: kept while the
# turn they were rolled in lasts (in memory, like the actions in progress).
class TurnSaveFeed
  SECONDS = 3600

  def self.instance = (@instance ||= new)
  def self.instance=(feed)
    @instance = feed
  end

  def initialize
    @entries = {}
    @mutex = Mutex.new
  end

  # +line+: the Roll as a phone draws it (a flow's roll overview line).
  def add(flow_id:, action_line:, clears:, line:)
    @mutex.synchronize do
      e = (@entries[flow_id] ||= { flow_id: flow_id, action_line: action_line, clears: clears, version: 0, lines: {} })
      e[:lines][line[:task_id]] = line
      e[:version] += 1
      e[:at] = Time.now.to_f
      @entries.delete_if { |_, x| Time.now.to_f - x[:at] > SECONDS }
    end
  end

  # +clears+: ActionFlows#clears now — a turn that ended took its dice off the table.
  def recent(clears)
    @mutex.synchronize do
      @entries.values.select { |e| e[:clears] == clears && Time.now.to_f - e[:at] <= SECONDS }
              .map { |e| e.merge(rolls: e[:lines].values) }
    end
  end
end

helpers do
  def turn_save_feed = TurnSaveFeed.instance

  # The Acting Combatant while its turn waits for Start Turn, or on its end of turn saves; or nil.
  def turn_save_combatant
    es = encounter_state
    return nil unless es.combat_active?
    c = es.combatant(es.acting_combatant_id) or return nil
    es.turn_under_way?(c[:id]) ? nil : c
  end

  # One row per save due before +combatant+'s turn starts: what is rolled,
  # where it stands and, once rolled, what it will do.
  def turn_save_rows(combatant)
    return [] unless combatant
    recs  = encounter_state.turn_saves(combatant[:id])
    phone = claimed_combatant?(combatant[:id])
    # Apart from the ones its start owed in the same Round.
    round = "#{encounter_state.current_abs_round}#{'~end' if encounter_state.turn_ending?(combatant[:id])}"
    turn_saves_due(combatant).map do |save|
      name = save[:affliction][:name].to_s
      rec  = recs[name] || {}
      mods = affliction_save_modifiers(save)
      calc = affliction_save_roll(save, circumstance: rec[:circumstance])
      free = save[:free]
      attr = free ? free[:attribute] : (save[:affliction][:rule]['save'] || 'con').to_s
      { name: name, label: free ? free_save_label(free) : condition_label(name), free: free, owner: save[:creature][:name],
        flow_id: "saves~#{combatant[:id]}~#{round}", task_id: "#{combatant[:id]}~#{name}~#{round}",
        roll_name: "#{SAVE_ATTRIBUTES[attr]} save", dice: save[:save_dice].to_i,
        tn: calc[:tn], starting_value: calc[:starting_value], bonus: DiceResolution.net_modifier(mods),
        potency: save[:affliction][:potency].to_i,
        phone: phone, approved: !!rec[:approved], fudge: rec[:fudge] || 'none',
        circumstance: rec[:circumstance] || DiceResolution.circumstance_of(mods),
        rolled: !rec[:dois].nil?, amount: rec[:amount], new_potency: rec[:potency],
        amount_label: free ? free_save_amount_label(free) : turn_save_amount_label(save[:affliction][:rule]['effect']),
        dice_rolled: rec[:dice], save: save }
    end
  end

  # What the number beside a rolled save counts: "minor damage",
  # "minor Dexterity damage", "Paralyzed (0: none)".
  def turn_save_amount_label(effect)
    case effect['kind']
    when 'hit_point_damage' then "#{effect['severity']} damage"
    when 'ability_damage'   then "#{effect['severity']} #{SAVE_ATTRIBUTES[effect['attribute'].to_s]} damage"
    else "#{condition_label(effect['name'])} (0: none)"
    end
  end

  # "Stunned and Prone"
  def free_save_conditions(free) = free[:conditions].map { |c| condition_label(c[:name]) }.join(' and ')

  def free_save_amount_label(free)
    return "#{free[:damage]} #{free[:damage_type]} damage (1: taken, 0: not)" if free[:damage]
    "#{free_save_conditions(free)} (1: stays, 0: #{free_save_ends(free)})"
  end

  def free_save_ends(free) = free.dig(:escape, 'on_success').to_s == 'end_of_turn' ? 'ends after this turn' : 'ends'

  # "Confused (Lingering Confusion)"
  def free_save_label(free)
    [free_save_conditions(free), ("(#{free[:spell]})" unless free[:spell].to_s.empty?)].compact.join(' ')
  end

  # What a Free Save does: +stays+, or what a made one leaves.
  def free_save_result_text(free, stays:)
    return stays ? "#{free[:damage]} #{free[:damage_type]} damage" : 'no damage' if free[:damage]
    return "#{free_save_conditions(free)} stays" if stays
    free[:conditions].map do |c|
      c[:leaves] ? "#{condition_label(c[:name])} becomes #{condition_label(c[:leaves])}" : "#{condition_label(c[:name])} #{free_save_ends(free)}"
    end.join(', ')
  end

  # "3 minor damage · Potency 9 → 7" for a rolled row.
  def turn_save_result_text(row)
    return free_save_result_text(row[:free], stays: !row[:amount].to_i.zero?) if row[:free]
    left = row[:new_potency].to_i.zero? ? 'ends' : "Potency #{row[:potency]} → #{row[:new_potency]}"
    "#{row[:amount]} #{row[:amount_label]} · #{left}"
  end

  # "Constitution save · 5 dice @ TN 7 · Potency 9" for a row not rolled yet.
  def turn_save_roll_text(row)
    text = "#{row[:roll_name]} · #{row[:dice]} dice @ TN #{row[:tn]}"
    row[:free] ? text : "#{text} · Potency #{row[:potency]}"
  end

  # A save's result, kept until the turn starts: what it works out to, which
  # the DM may still change.
  def record_turn_save!(combatant, name, dois, by:, dice: nil)
    if free_save_key?(name)
      return encounter_state.note_turn_save(combatant[:id], name, dois: dois, amount: free_save_made?(dois) ? 0 : 1,
                                                                  by: by, dice: dice)
    end
    out = encounter_state.affliction_save_outcome(combatant[:id], name, dois) or return nil
    encounter_state.note_turn_save(combatant[:id], name, dois: dois, amount: out[:net_magnitude],
                                                         potency: out[:new_potency], by: by, dice: dice)
  end

  def free_save_key?(name) = name.to_s.start_with?(Conditions::Instance::FREE_SAVE_PREFIX)

  # Roll, without dice, the saves of +combatant+ nobody has rolled yet: the
  # one named, or all of them.
  def roll_turn_saves!(combatant, only: nil, by: 'dm')
    turn_save_rows(combatant).each do |row|
      next if row[:rolled] || (only && row[:name] != only.to_s)
      dois = roll_affliction_save_dois(row[:save], circumstance: encounter_state.turn_saves(combatant[:id]).dig(row[:name], :circumstance))
      record_turn_save!(combatant, row[:name], dois, by: by)
    end
  end

  # The DM's numbers for the rolled saves: +amounts+ and +potencies+ by
  # Affliction name (blank or missing: left as they are).
  def edit_turn_saves!(combatant, amounts, potencies)
    recs = encounter_state.turn_saves(combatant[:id])
    recs.each do |name, rec|
      next if rec[:dois].nil?
      amount  = Integer(amounts.to_h[name].to_s.strip, exception: false)
      potency = Integer(potencies.to_h[name].to_s.strip, exception: false)
      amount, potency = amount&.clamp(0, 1), nil if free_save_key?(name)
      changes = {}
      changes[:amount]  = [0, amount].max  if amount
      changes[:potency] = [0, potency].max if potency
      encounter_state.note_turn_save(combatant[:id], name, **changes) unless changes.empty?
    end
  end

  # The DM's Approve of a player's save Roll, with its fudge and the
  # Circumstance the DM set (docs/project/action_flow.md → Fudging).
  # Returns the refusal, or nil.
  def approve_turn_save!(combatant, name, fudge, circumstance)
    row = turn_save_rows(combatant).find { |r| r[:name] == name.to_s }
    return 'that save is not due' unless row
    return 'already rolled' if row[:rolled]
    fudge = ActionFlow::FUDGES.include?(fudge.to_s) ? fudge.to_s : 'none'
    natural = DiceResolution.circumstance_of(affliction_save_modifiers(row[:save]))
    n = circumstance.to_s.strip.empty? ? nil : Integer(circumstance.to_s.strip, exception: false)
    return 'not a number' if n.nil? && !circumstance.to_s.strip.empty?
    encounter_state.note_turn_save(combatant[:id], name.to_s, approved: true, fudge: fudge,
                                                                circumstance: (n == natural ? nil : n))
    nil
  end

  # A row as a phone draws a Roll (ActionFlow#roll_overview's line).
  def turn_save_line(combatant, row)
    v = row[:dice_rolled] || {}
    { task_id: row[:task_id], owner: row[:owner], owner_id: combatant[:id], name: row[:roll_name],
      what: "#{row[:label]}: #{row[:roll_name]}", bonus: row[:bonus], dice_count: row[:dice], tn: row[:tn],
      starting_value: row[:starting_value], positive_reroll: 0, negative_reroll: 0,
      failure_modifier: DiceResolution.config.failure_modifier, rider: false, extra: false,
      status: v[:final] ? 'approved' : 'waiting', summary: nil,
      dice: v[:dice], rerolled: v[:rerolled], final: v[:final], successes: v[:successes],
      color: roll_color(combatant[:id]) }
  end

  # The saves a player rolls on their phone before their turn starts, as roll
  # prompts: one card, a line per save. A save rolled without dice has none.
  def turn_save_prompts(acc)
    c = turn_save_combatant or return []
    return [] unless c[:creature_id].to_s == acc.id.to_s
    rows = turn_save_rows(c).select { |r| !r[:rolled] || r[:dice_rolled] }
    lines = rows.map { |r| turn_save_line(c, r) }
    heading = "#{tracker_name(c)}'s saves"
    rows.map do |r|
      { flow_id: r[:flow_id], task_id: r[:task_id], kind: 'roll', step: 'roll:save', title: "Roll #{r[:roll_name]}",
        body: '', status: r[:rolled] ? 'approved' : 'waiting', summary: nil, action_line: heading,
        headline: 'Your saves', roll: save_prompt_roll(r), result: r[:dice_rolled], all_rolls: lines,
        waiting_for: ('Waiting on the DM' unless r[:approved]) }
    end
  rescue StandardError => e
    warn "turn_save_prompts: #{e.class}: #{e.message}"
    []
  end

  # What a phone rolls for a save's row.
  def save_prompt_roll(r)
    roll = { 'name' => r[:roll_name], 'dice_count' => r[:dice], 'tn' => r[:tn], 'starting_value' => r[:starting_value],
             'positive_reroll' => 0, 'negative_reroll' => 0, 'failure_modifier' => DiceResolution.config.failure_modifier }
    roll['fudge'] = r[:fudge] if r[:approved] && r[:fudge] != 'none'
    roll['locked'] = true unless r[:approved]
    roll
  end

  # The dice a phone threw for a save's row, checked and scored.
  def phone_save_roll!(row, body)
    v = body['roll'].is_a?(Hash) ? body['roll'] : {}
    dice = Array(v['dice']).map(&:to_i)
    final = Array(v['final'] || dice).map(&:to_i)
    rerolled = Array(v['rerolled'] || Array.new(dice.length)).map { |x| x.nil? ? nil : x.to_i }
    api_error(422, "expected #{row[:dice]} dice") unless dice.length == row[:dice] && final.length == dice.length
    api_error(422, 'dice out of range') unless (dice + final).all? { |d| d.between?(1, ActionFlow.die_size) }
    dois = ActionFlow.dois(final, row[:tn], row[:starting_value], DiceResolution.config.failure_modifier)
    { dice: dice, rerolled: rerolled, final: final, successes: dois, crits: final.count(ActionFlow.die_size) }
  end

  # The save Rolls players threw, for every phone (`shared` and `actions` of
  # GET /api/initiative).
  def shared_turn_saves
    turn_save_feed.recent(action_flows.clears).map do |e|
      { flow_id: e[:flow_id], version: e[:version], action_line: e[:action_line], headline: e[:action_line],
        rolls: e[:rolls], done: true }
    end
  end

  # GET /api/initiative → turn_saves, for the DM tablet (every field) and for
  # the player whose turn it is (what their saves did).
  def turn_saves_view(combatant, dm:)
    turn_save_rows(combatant).map do |r|
      view = { name: r[:name], label: r[:label], rolled: r[:rolled],
               text: r[:rolled] ? turn_save_result_text(r) : turn_save_roll_text(r) }
      next view unless dm
      view.merge(owner: r[:owner], phone: r[:phone], approved: r[:approved], fudge: r[:fudge],
                 circumstance: r[:circumstance], amount: r[:amount], amount_label: r[:amount_label],
                 potency: r[:new_potency])
    end
  end

  # What moves when a save is approved, rolled or changed: part of the turn
  # stamp, so the DM's page follows a player's roll.
  def turn_save_stamp
    c = turn_save_combatant or return ''
    encounter_state.turn_saves(c[:id]).map { |name, r| [name, r[:approved] ? 1 : 0, r[:dois], r[:amount], r[:potency]].join(':') }.join(',')
  end

  # Start Turn and Automate Turn carry the numbers typed beside the rolled saves.
  def take_turn_save_edits!
    c = turn_save_combatant or return
    edit_turn_saves!(c, params[:amount], params[:potency])
  end
end

# Roll (turn_action_stub.md → Start Turn): every save not rolled yet, or the
# one named, without dice.
post '/encounter/turn_saves/roll' do
  require_dm!
  if (c = turn_save_combatant)
    take_turn_save_edits!
    roll_turn_saves!(c, only: params[:affliction].to_s.empty? ? nil : params[:affliction])
  end
  redirect back || '/encounter'
end

# The numbers typed beside the rolled saves, kept (amount[<name>], potency[<name>]).
post '/encounter/turn_saves/set' do
  require_dm!
  take_turn_save_edits!
  redirect back || '/encounter'
end

# Approve a player's save Roll: fudge[<name>] and circumstance[<name>] beside it.
post '/encounter/turn_saves/approve' do
  require_dm!
  if (c = turn_save_combatant)
    take_turn_save_edits!
    name = params[:affliction].to_s
    approve_turn_save!(c, name, params[:fudge].to_h[name], params[:circumstance].to_h[name])
  end
  redirect back || '/encounter'
end

# The DM tablet. Body: { affliction } (none: all of them).
post '/api/dm/turn_saves/roll' do
  api_dm!
  body = (JSON.parse(request.body.read) rescue nil) || {}
  c = turn_save_combatant or api_error(409, 'no turn waiting to start')
  roll_turn_saves!(c, only: body['affliction'].to_s.empty? ? nil : body['affliction'])
  api_json(ok: true)
end

# Body: { affliction, amount, potency }.
post '/api/dm/turn_saves/set' do
  api_dm!
  body = (JSON.parse(request.body.read) rescue nil) || {}
  c = turn_save_combatant or api_error(409, 'no turn waiting to start')
  name = body['affliction'].to_s
  api_error(404, 'that save is not rolled') if encounter_state.turn_saves(c[:id]).dig(name, :dois).nil?
  edit_turn_saves!(c, { name => body['amount'] }, { name => body['potency'] })
  api_json(ok: true)
end

# Body: { affliction, fudge, circumstance }.
post '/api/dm/turn_saves/approve' do
  api_dm!
  body = (JSON.parse(request.body.read) rescue nil) || {}
  c = turn_save_combatant or api_error(409, 'no turn waiting to start')
  err = approve_turn_save!(c, body['affliction'], body['fudge'], body['circumstance'])
  api_error(422, err) if err
  api_json(ok: true)
end

# A player rolls one of their saves on the phone (flow_id "saves~…", as
# #turn_save_prompts names it). Body: { roll: { dice, rerolled, final } }.
# Scored here, kept until the turn starts, and thrown on every phone.
post '/api/prompts/:flow_id/:task_id' do
  pass unless params[:flow_id].start_with?('saves~') # an action's prompt: lib/routes/action_flows.rb
  acc = api_character!
  body = (JSON.parse(request.body.read) rescue nil) || {}
  c = turn_save_combatant
  api_error(404, 'that save is not due') unless c && c[:creature_id].to_s == acc.id.to_s
  row = turn_save_rows(c).find { |r| r[:task_id] == params[:task_id] }
  api_error(404, 'that save is not due') unless row
  api_error(409, 'already rolled') if row[:rolled]
  api_error(422, 'wait for the DM to approve your roll') unless row[:approved]
  rolled = phone_save_roll!(row, body)
  record_turn_save!(c, row[:name], rolled[:successes], by: 'player', dice: rolled)
  turn_save_feed.add(flow_id: row[:flow_id], action_line: "#{tracker_name(c)}'s saves", clears: action_flows.clears,
                     line: turn_save_line(c, row.merge(dice_rolled: rolled)))
  api_json(ok: true, prompts: my_prompts(acc))
end

# A player has every save of theirs rolled without dice, for nobody to watch.
post '/api/turn/saves/automate' do
  acc = api_character!
  c = turn_save_combatant
  api_error(409, 'not your turn') unless c && c[:creature_id].to_s == acc.id.to_s
  roll_turn_saves!(c, by: 'player')
  api_json(ok: true)
end
