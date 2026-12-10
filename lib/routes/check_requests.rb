# Public checks from a player's sheet in the app wait for the DM's Approve,
# so the DM may fudge them first (docs/project/android_app.md → Rolling;
# lib/check_requests.rb). Test rolls never ask.

helpers do
  def check_requests = CheckRequests.instance

  def check_request_view(e)
    r = e['roll'] || {}
    { kind: 'check', id: e['id'], actor: e['creature_name'], fudge: true,
      # What the roll's Circumstance amounts to: the DM's box starts there.
      circumstance: DiceResolution.circumstance_of(r['bonus_penalty_list']),
      text: "#{r['name']} (#{r['dice_count']} dice @ TN #{r['tn']})" }
  end
end

# The phone asks to roll. Body: { roll: { name, dice_count, tn, starting_value } }.
post '/api/checks' do
  acc = api_character!
  body = (JSON.parse(request.body.read) rescue nil)
  roll = body.is_a?(Hash) && body['roll'].is_a?(Hash) ? body['roll'].slice('name', 'dice_count', 'tn', 'starting_value', 'bonus_penalty_list') : nil
  api_error(400, 'invalid payload') unless roll && !roll['name'].to_s.empty?
  roll['bonus_penalty_list'] = Array(roll['bonus_penalty_list']).select { |x| x.is_a?(Array) && x.size >= 2 }
                                                                 .map { |type, v| [type.to_s, v.to_i] }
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
             tn: (e['roll']['tn'] if ok), starting_value: (e['roll']['starting_value'] if ok),
             bonus_penalty_list: (e['roll']['bonus_penalty_list'] if ok) })
end

post '/api/checks/:id/cancel' do
  acc = api_character!
  check_requests.remove(params[:id], creature_id: acc.id)
  api_json(ok: true)
end

# The DM's notice on every DM page.
post '/dm/checks/:id/approve' do
  halt 403 unless dm_view?
  check_requests.approve(params[:id], params[:fudge], circumstance: params[:circumstance])
  redirect(request.referer || '/')
end

post '/dm/checks/:id/deny' do
  halt 403 unless dm_view?
  check_requests.remove(params[:id])
  redirect(request.referer || '/')
end

# The DM tablet. Body: { fudge }.
post '/api/dm/checks/:id/approve' do
  api_dm!
  body = (JSON.parse(request.body.read) rescue nil) || {}
  api_error(404, 'that roll is gone') unless check_requests.approve(params[:id], body['fudge'], circumstance: body['circumstance'],
                                                                               modifier: body['modifier'])
  api_json(ok: true)
end

post '/api/dm/checks/:id/deny' do
  api_dm!
  check_requests.remove(params[:id])
  api_json(ok: true)
end
