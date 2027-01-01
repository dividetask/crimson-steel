# The Saves a Spell's area asks of a creature that enters it or ends a turn in
# it (encounter_design.md → Area Saves). Each waits beside the players' checks,
# in the DM's notice and on the DM tablet. Approve lets a player with a phone
# roll it there, and rolls anyone else's here.

helpers do
  AREA_SAVE_PREFIX = 'area-'.freeze
  AREA_SAVE_WHEN = { 'on_enter' => 'entered', 'on_end_of_turn' => 'ended its turn in' }.freeze
  # Landed Saves the DM's notice keeps, for a DM who never dismisses them.
  AREA_SAVE_RESULTS_SHOWN = 5
  # Throws tried for the outcome the DM fudged a Save to.
  AREA_SAVE_FUDGE_THROWS = 2000

  def area_save_id?(id) = id.to_s.start_with?(AREA_SAVE_PREFIX)

  # Moves a Token and asks the Saves of the Zones it is in now and was not before.
  def move_token_through_areas!(token_id, x, y)
    es = encounter_state
    creature_id = atlas_state.get_token(token_id)&.dig(:creature_id)
    round  = es.current_abs_round
    before = Encounter::AreaSaves.standing_in(creature_id, round)
    moved  = atlas_state.move_token(token_id, x, y)
    entered = Encounter::AreaSaves.standing_in(creature_id, round) - before
    es.combatant_ids_for_creature(creature_id).each do |cid|
      entered.each { |zone| es.ask_area_save(cid, zone, 'on_enter') }
    end
    moved
  end

  # A cast whose failed Save counts as entering its Zone (Quicksand).
  def ask_saves_of_the_caught!(result, zone_source)
    Array(result[:targets]).each do |t|
      next unless %w[failed_save fumbled_save].include?(t[:outcome].to_s)
      encounter_state.ask_area_save(t[:id], zone_source, 'on_enter')
    end
  end

  # The Saves waiting, each with its Roll.
  def area_save_rows = encounter_state.area_saves_due.filter_map { |s| area_save_row(s) }

  def area_save_row(asked)
    c = encounter_state.combatant(asked[:combatant_id]) or return nil
    rule = Encounter::AreaSaves.rule(asked[:zone], asked[:trigger]) or return nil
    acc  = Creatures.lookup(c[:creature_id]) rescue nil
    tier = (acc&.tier rescue 0) || 0
    attr = rule[:spec]['attribute'].to_s
    ri   = roll_inputs_for(acc, "#{attr}_save", attribute_override: attr.to_sym)
    mods = [ri[:competency_modifier]].compact
    mods += CreatureModifiers.save_modifiers(acc, attr, descriptors: Array(rule[:descriptors])) if acc
    # Shaped as an Affliction's Save with no Potency, as a Free Save is.
    save = { creature: { tier: tier }, affliction: { potency: 0, inflicter_tier: rule[:caster_tier].to_i },
             save_modifiers: mods, potency_divisor: 0 }
    list = affliction_save_modifiers(save)
    calc = affliction_save_roll(save, circumstance: asked[:circumstance])
    list = DiceResolution.with_circumstance(list, asked[:circumstance]) unless asked[:circumstance].nil?
    name = "#{SAVE_ATTRIBUTES[attr]} save"
    { asked: asked, rule: rule, combatant: c, owner: tracker_name(c), roll_name: name, label: rule[:spell],
      flow_id: "area~#{asked[:id]}", task_id: asked[:id].to_s, dice: ri[:dice_cap].to_i,
      tn: calc[:tn], starting_value: calc[:starting_value], modifiers: list, bonus: DiceResolution.net_modifier(list),
      circumstance: asked[:circumstance] || DiceResolution.circumstance_of(list),
      phone: claimed_combatant?(c[:id]), approved: !!asked[:approved], fudge: asked[:fudge] || 'none',
      # encounter_design.md → No Strength or Dexterity save without Reactions.
      fails: %w[str dex].include?(attr) && !encounter_state.creature_can_react?(c[:id]),
      what: "#{name}, #{AREA_SAVE_WHEN[asked[:trigger]]} #{rule[:spell]}" }
  end

  # The ones waiting on the DM, shaped as #check_request_view shapes a check.
  def area_save_views
    area_save_rows.reject { |r| r[:approved] }.map do |r|
      { kind: 'check', id: AREA_SAVE_PREFIX + r[:task_id], actor: r[:owner], fudge: !r[:fails], circumstance: r[:circumstance],
        text: "#{r[:what]} (#{r[:fails] ? 'cannot react: it fails' : "#{r[:dice]} dice @ TN #{r[:tn]}"})" }
    end
  end

  def area_save_results
    encounter_state.area_saves_landed.last(AREA_SAVE_RESULTS_SHOWN).filter_map do |s|
      c = encounter_state.combatant(s[:combatant_id]) or next
      { id: AREA_SAVE_PREFIX + s[:id], actor: tracker_name(c), text: s[:result] }
    end
  end

  # The DM's Approve. Returns :ok, or :gone when it is no longer asked.
  def approve_area_save!(id, fudge, circumstance: nil)
    row = area_save_rows.find { |r| AREA_SAVE_PREFIX + r[:task_id] == id.to_s && !r[:approved] } or return :gone
    n = Integer(circumstance.to_s, exception: false)
    encounter_state.note_area_save(row[:task_id], approved: true, fudge: ActionFlow::FUDGES.include?(fudge.to_s) ? fudge.to_s : 'none',
                                                  circumstance: (n unless n == row[:circumstance]))
    row = area_save_row(encounter_state.area_saves_due.find { |s| s[:id] == row[:task_id] })
    if row[:fails] then land_area_save!(row, 'fail')
    elsif !row[:phone]
      dice, dois = area_save_throw(row)
      land_area_save!(row, area_save_result(dois), dice: dice, dois: dois)
    end
    :ok
  end

  def area_save_result(dois)
    return 'success' if dois >= DiceResolution.config.default_success_threshold
    dois <= -DiceResolution.config.default_fumble_threshold ? 'fumble' : 'fail'
  end

  # A Save thrown here: [dice, dois], thrown again until it is what the DM fudged it to.
  def area_save_throw(row)
    wanted = { 'success' => 'success', 'crit' => 'success', 'failure' => 'fail', 'fumble' => 'fumble' }[row[:fudge]]
    dice = dois = nil
    AREA_SAVE_FUDGE_THROWS.times do
      dice = Array.new(row[:dice]) { TestDice.rng('area save').rand(1..ActionFlow.die_size) }
      dois = ActionFlow.dois(dice, row[:tn], row[:starting_value])
      break if wanted.nil? || area_save_result(dois) == wanted
    end
    [dice, dois]
  end

  # What a Save lays never outlasts the Zone that asked for it.
  def area_save_rounds(rule)
    now = encounter_state.current_abs_round
    left = rule[:ends_on_round] - now if rule[:ends_on_round] && now
    own = duration_in_rounds(rule[:spec]['duration'] || rule[:duration], rule[:rank])
    [own, left].compact.min&.clamp(1, nil)
  end

  def land_area_save!(row, result, dice: nil, dois: nil)
    names = encounter_state.land_area_save(row[:task_id], result, rounds: area_save_rounds(row[:rule])) or return
    Conditions.store.persist!
    did = names.empty? ? 'no effect' : names.map { |n| condition_label(n) }.join(' and ')
    encounter_state.note_area_save(row[:task_id], result: "#{row[:what]}: #{{ 'success' => 'made', 'fail' => 'failed', 'fumble' => 'fumbled' }[result]}, #{did}")
    return unless dice
    RollLog.store.add('scene_id' => encounter_state.current_scene_id, 'creature_id' => row[:combatant][:creature_id],
                      'creature_name' => row[:owner], 'roll_name' => "#{row[:what]}: #{did}", 'tn' => row[:tn],
                      'dice_count' => row[:dice], 'starting_value' => row[:starting_value], 'dice' => dice, 'dois' => dois,
                      'bonus_penalty_list' => row[:modifiers], 'dm_only' => !row[:phone], 'at' => Time.now.to_i)
  end

  # The Saves a player rolls on their phone, as roll prompts (#turn_save_prompts).
  def area_save_prompts(acc)
    area_save_rows.select { |r| r[:phone] && !r[:fails] && r[:combatant][:creature_id].to_s == acc.id.to_s }.map do |r|
      { flow_id: r[:flow_id], task_id: r[:task_id], kind: 'roll', step: 'roll:area_save', title: "Roll #{r[:roll_name]}",
        body: '', status: 'waiting', summary: nil, action_line: "#{r[:owner]}: #{r[:what]}", headline: r[:label],
        roll: save_prompt_roll(r), result: nil, all_rolls: [turn_save_line(r[:combatant], r)],
        waiting_for: ('Waiting on the DM' unless r[:approved]) }
    end
  rescue StandardError => e
    warn "area_save_prompts: #{e.class}: #{e.message}"
    []
  end
end

# A player rolls one of them on the phone. Body: { roll: { dice, rerolled, final } }.
post '/api/prompts/:flow_id/:task_id' do
  pass unless params[:flow_id].start_with?('area~')
  acc = api_character!
  body = (JSON.parse(request.body.read) rescue nil) || {}
  row = area_save_rows.find { |r| r[:task_id] == params[:task_id] && r[:phone] && r[:combatant][:creature_id].to_s == acc.id.to_s }
  api_error(404, 'that save is not due') unless row
  api_error(422, 'wait for the DM to approve your roll') unless row[:approved]
  rolled = phone_save_roll!(row, body)
  land_area_save!(row, area_save_result(rolled[:successes]), dice: rolled[:final], dois: rolled[:successes])
  turn_save_feed.add(flow_id: row[:flow_id], action_line: "#{row[:owner]}: #{row[:what]}", clears: action_flows.clears,
                     line: turn_save_line(row[:combatant], row.merge(dice_rolled: rolled)))
  api_json(ok: true, prompts: my_prompts(acc))
end
