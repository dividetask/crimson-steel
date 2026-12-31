# Public checks from a player's sheet in the app wait for the DM's Approve,
# so the DM may fudge them first (docs/project/android_app.md → Rolling;
# lib/check_requests.rb). Test rolls never ask.

helpers do
  def check_requests = CheckRequests.instance

  def check_request_view(e)
    r = e['roll'] || {}
    lores = r['lore_any'] ? check_lore_options(e['creature_id']) : nil
    boast = check_boast(e)
    { kind: 'check', id: e['id'], actor: e['creature_name'], fudge: true,
      # What the roll's Circumstance amounts to: the DM's box starts there.
      circumstance: DiceResolution.circumstance_of(r['bonus_penalty_list']),
      # The app shows any options sent here and has the DM pick one.
      lore_options: lores || (boast && [{ key: 'plain', name: 'Not boasting' }, { key: 'boast', name: "Boasting (+#{boast[1]})" }]),
      text: lores ? 'Lore (any) check' : "#{r['name']} (#{r['dice_count']} dice @ TN #{r['tn']})" }.compact
  end

  # Lore (any): the DM picks which Lore the player rolls, from the ones they
  # know plus Untrained (author, 2026-12-16). The player never sees which.
  def check_lore_options(creature_id)
    acc = (Creatures.lookup(creature_id) rescue nil) or return []
    keys = Array((acc.trained_skills rescue [])).map(&:to_s).select { |k| k.start_with?('lore_') && k != 'lore_' }.sort
    (keys + [CreatureSheet::UNTRAINED_LORE]).uniq.filter_map do |k|
      r = CreatureSheet.skill_roll(acc, k) or next
      { key: k, name: "#{CreatureSheet.pretty_skill_name(k)} (#{r[:dice_count]} dice @ TN #{r[:tn]})" }
    end
  end

  # What boasting would add to this check (equipment_design.md → Named Items), or nil.
  def check_boast(e)
    acc = (Creatures.lookup(e['creature_id']) rescue nil) or return nil
    skill = Proficiencies.concrete_keys.find { |k| "#{Proficiencies.pretty_name(k)} check" == e.dig('roll', 'name') }
    skill && Equipment::NamedItems.boast(acc, skill)
  end

  # nil when the request needs no Lore; false when the DM picked none that fits.
  def check_lore_roll(e, key)
    return nil unless e && e.dig('roll', 'lore_any')
    return false unless check_lore_options(e['creature_id']).any? { |o| o[:key] == key.to_s }
    r = CreatureSheet.skill_roll(Creatures.lookup(e['creature_id']), key) or return false
    { 'dice_count' => r[:dice_count], 'tn' => r[:tn], 'starting_value' => r[:starting_value],
      'bonus_penalty_list' => r[:bonus_penalty_list].map { |t, v| [t.to_s, v.to_i] },
      'fumble_threshold' => r[:fumble_threshold] }
  end

  # +id+: a check's, or an area's Save's (encounter_area_saves.rb).
  def approve_check!(id, fudge, circumstance:, modifier: nil, lore: nil)
    return approve_area_save!(id, fudge, circumstance: circumstance) if area_save_id?(id)
    e = check_requests.find(id)
    roll = check_lore_roll(e, lore)
    return :lore if roll == false
    secret = e && lore == 'boast' ? check_boast(e) : nil
    check_requests.approve(id, fudge, circumstance: circumstance, modifier: modifier, roll: roll, secret: secret) ? :ok : :gone
  end

  def deny_check!(id)
    return encounter_state.drop_area_save(id.delete_prefix(AREA_SAVE_PREFIX)) if area_save_id?(id)
    check_requests.remove(id)
  end
end

# The phone asks to roll. Body: { roll: { name, dice_count, tn, starting_value } }.
post '/api/checks' do
  acc = api_character!
  body = (JSON.parse(request.body.read) rescue nil)
  roll = body.is_a?(Hash) && body['roll'].is_a?(Hash) ? body['roll'].slice('name', 'dice_count', 'tn', 'starting_value', 'bonus_penalty_list', 'lore_any') : nil
  api_error(400, 'invalid payload') unless roll && !roll['name'].to_s.empty?
  roll['name'] = InputCleaning.text(roll['name'], max: 120)
  %w[dice_count tn starting_value].each { |k| roll[k] = InputCleaning.int(roll[k]) if roll.key?(k) }
  roll['lore_any'] = roll['lore_any'] == true if roll.key?('lore_any')
  roll['bonus_penalty_list'] = Array(roll['bonus_penalty_list']).first(50).select { |x| x.is_a?(Array) && x.size >= 2 }
                                                                 .map { |type, v| [InputCleaning.text(type, max: 40), InputCleaning.int(v)] }
  e = check_requests.add(creature_id: acc.id, creature_name: acc.name, roll: roll)
  api_json(ok: true, id: e['id'])
end

# Where the phone's ask stands: waiting, approved (with the fudge, never
# shown), or denied (also once it is gone).
get '/api/checks/:id' do
  acc = api_character!
  e = check_requests.find(params[:id])
  e = nil unless e && e['creature_id'] == acc.id.to_s
  state = e ? e['status'] : 'denied'
  ok = state == 'approved'
  # Approved: what to roll at, with the Circumstance the DM set. `modifier`
  # (how far the DM moved it) is for apps from before v0.156.
  api_json({ ok: true, status: state, fudge: (e['fudge'] if ok), modifier: (e['modifier'].to_i if ok),
             dice_count: (e['roll']['dice_count'] if ok), tn: (e['roll']['tn'] if ok), starting_value: (e['roll']['starting_value'] if ok),
             bonus_penalty_list: (e['roll']['bonus_penalty_list'] if ok),
             fumble_threshold: (e['roll']['fumble_threshold'] if ok) })
end

post '/api/checks/:id/cancel' do
  acc = api_character!
  check_requests.remove(params[:id], creature_id: acc.id)
  api_json(ok: true)
end

# The DM's notice on every DM page.
post '/dm/checks/:id/approve' do
  halt 403 unless dm?
  approve_check!(params[:id], params[:fudge], circumstance: params[:circumstance], lore: params[:lore])
  redirect(request.referer || '/')
end

post '/dm/checks/:id/deny' do
  halt 403 unless dm?
  deny_check!(params[:id])
  redirect(request.referer || '/')
end

# The DM tablet. Body: { fudge }.
post '/api/dm/checks/:id/approve' do
  api_dm!
  body = (JSON.parse(request.body.read) rescue nil) || {}
  case approve_check!(params[:id], body['fudge'], circumstance: body['circumstance'], modifier: body['modifier'], lore: body['lore'])
  when :lore then api_error(422, 'choose the Lore')
  when :gone then api_error(404, 'that roll is gone')
  end
  api_json(ok: true)
end

post '/api/dm/checks/:id/deny' do
  api_dm!
  deny_check!(params[:id])
  api_json(ok: true)
end
