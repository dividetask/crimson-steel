# Device tracking + Character assignment
# (docs/project/device_assignment.md).
#
# Every (non-static) request runs through the before filter. A tablet's app
# is recorded in the DeviceRegistry the first time it is seen; a browser is
# not a device. The DM is the server's own machine or the DM device (see
# lib/helpers.rb).

# What a player's device may ask for: the app's routes, the two website routes
# the app still posts to, and the Status page a new phone downloads the app
# from (docs/project/menu_layout.md → Players).
PLAYER_PATHS = %r{\A/(?:api/|status\z|inventory/(?:equip|unequip|discard|claim|claim_equip)\z|dm/roll\z)}.freeze

before do
  current_device
  next if dm? || request.path_info.match?(PLAYER_PATHS)
  redirect '/status' if request.path_info == '/'
  # A page answers with the Status page, so a browser still finds the app.
  halt 403, (request.get? ? player_status_page : '')
end

helpers do
  # +choice+: a Character's id, "dm", "new", "shared", or "" to unassign.
  def apply_device_assignment(device_id, choice)
    registry = DeviceRegistry.instance
    case choice
    when 'dm'     then registry.assign_dm(device_id)
    when 'new'    then registry.assign_new_character(device_id)
    when 'shared' then registry.assign_shared(device_id)
    when ''       then registry.unassign_character(device_id)
    else
      halt 422 unless Creatures.player_controlled.any? { |c| c[:id].to_s == choice }
      registry.assign_character(device_id, choice.to_i)
    end
  end

  # What a device's row starts at in the Status page's table.
  def device_assignment_value(d)
    return 'dm' if d['dm'] == true
    return 'new' if d['new_character'] == true
    return 'shared' if d['shared'] == true
    d['character_id'].to_s
  end

  # What a device's row reads, for the DM tablet's list.
  def device_assignment_label(d)
    case device_assignment_value(d)
    when 'dm'     then 'DM'
    when 'new'    then 'New Character'
    when 'shared' then 'Shared'
    when ''       then 'Unassigned'
    else ((Creatures.get(d['character_id']) || {})[:name] rescue nil) || 'Unassigned'
    end
  end

  # Heard from lately: the app fetches at least every 30 seconds on screen.
  def device_on?(d)
    (Time.iso8601(d['last_seen'].to_s) rescue Time.at(0)) > Time.now - DM_TABLET_SEEN_SECONDS
  end

  # What the DM may set a device to, on the Status page and the DM tablet.
  def dm_device_options
    [{ key: '', label: '(unassign)' }, { key: 'dm', label: 'DM' },
     { key: 'new', label: 'New Character' }, { key: 'shared', label: 'Shared' }] +
      Creatures.player_controlled.map { |c| { key: c[:id].to_s, label: c[:name] } }
  end

  # What a tablet that plays nobody may pick for itself; nil once it plays
  # someone, when only the DM changes it
  # (docs/project/device_assignment.md → Picking on the tablet).
  def device_choices
    d = current_device
    return nil if d['device_id'].nil? || device_assignment_value(d).match?(/\A(dm|new|shared)\z/)
    return nil if d['character_id'] && (Creatures.get(d['character_id']) rescue nil)
    # A Character on a tablet that is on is marked: picking it takes it away.
    on = DeviceRegistry.instance.list.select { |o| device_on?(o) }.filter_map { |o| o['character_id']&.to_s }
    list = Creatures.player_controlled.map { |c| { key: c[:id].to_s, label: c[:name], taken: on.include?(c[:id].to_s) } }
    list << { key: 'dm', label: 'DM' } unless DeviceRegistry.instance.dm_assigned?
    list << { key: 'new', label: 'New Character' } << { key: 'shared', label: 'Shared' }
  end
end

# A tablet that plays nobody picks for itself: no approval, DM included.
# Body: { "choice": "<a key of /api/hello's choices>" }.
post '/api/assignment' do
  choices = device_choices or api_error(409, 'assigned')
  body = (JSON.parse(request.body.read) rescue nil)
  choice = body.is_a?(Hash) ? body['choice'].to_s : ''
  api_error(422, 'not offered') unless choices.any? { |c| c[:key] == choice }
  if choice == 'dm'
    api_error(409, 'taken') unless DeviceRegistry.instance.claim_dm(current_device_id)
  else
    apply_device_assignment(current_device_id, choice)
  end
  api_json(ok: true)
end

# The DM tablet's Devices list: every tablet and what the DM may set it to.
# The DM tablet, even while it views as a Character (docs/tablet_design/settings.md ⑤).
get '/api/dm/devices' do
  api_error(403, 'DM only') unless dm_tablet?
  devices = DeviceRegistry.instance.list.map do |d|
    { id: d['device_id'], short: assignment_short_id(d['device_id']), label: device_assignment_label(d),
      value: device_assignment_value(d), on: device_on?(d), mine: d['device_id'] == current_device_id }
  end
  api_json(ok: true, devices: devices, options: dm_device_options)
end

# Body: { "choice": "<a key of the options>" }.
post '/api/dm/devices/:id' do
  api_error(403, 'DM only') unless dm_tablet?
  api_error(404, 'no such device') unless DeviceRegistry.instance.find(params[:id].to_s)
  body = (JSON.parse(request.body.read) rescue nil)
  choice = body.is_a?(Hash) ? body['choice'].to_s : nil
  api_error(422, 'not offered') unless dm_device_options.any? { |o| o[:key] == choice }
  apply_device_assignment(params[:id].to_s, choice)
  api_json(ok: true)
end

# DM assigns (or clears) what a device plays. Params: device_id, character_id
# (a Character's id, "dm", "new", "shared", or empty to unassign).
post '/devices/assign' do
  halt 403 unless dm?
  device_id = params[:device_id].to_s.strip
  halt 400 if device_id.empty?
  apply_device_assignment(device_id, params[:character_id].to_s.strip)
  redirect(request.referer || '/status?view=devices')
end

# The Status page's device table, saved at once (author, 2026-12-15): each
# row's Character (only rows that changed) and its Remove box.
# Params: assign[<device id>] = character_id; remove[<device id>] = 1.
post '/devices/save' do
  halt 403 unless dm?
  removed = (params[:remove] || {}).keys.map(&:to_s)
  removed.delete(current_device_id.to_s)
  rows = DeviceRegistry.instance.list.to_h { |d| [d['device_id'].to_s, d] }
  (params[:assign] || {}).each do |device_id, character_id|
    device_id = device_id.to_s
    next if removed.include?(device_id)
    d = rows[device_id] or next
    next if device_assignment_value(d) == character_id.to_s.strip
    apply_device_assignment(device_id, character_id.to_s.strip)
  end
  removed.each { |device_id| DeviceRegistry.instance.remove(device_id) }
  redirect(request.referer || '/status')
end

# DM changes a dice colour on the Status page: their own ("dm") or a player
# Character's (e.g. for a player without the app). A colour someone else
# already has is refused (docs/project/dice_colors.md).
post '/dice_colors' do
  halt 403 unless dm?
  begin
    DiceColors.instance.set(params[:who].to_s, params[:color].to_s)
  rescue ArgumentError => e
    session[:dice_color_error] = e.message
  end
  redirect(request.referer || '/status')
end

# DM sets the party's level, or one Player Character's (docs/project/level_up.md).
post '/player_levels' do
  halt 403 unless dm?
  if params.key?('party')
    LevelTargets.instance.set_party(params[:party])
  elsif creature_is_pc?(params[:who].to_s)
    LevelTargets.instance.set_player(params[:who].to_s, params[:level])
  end
  redirect(request.referer || '/status#player-options')
end

# DM asks every Player Character to be rebuilt (docs/project/rebuild_characters.md).
post '/player_rebuild' do
  halt 403 unless dm?
  Rebuilds.start!(Creatures.player_controlled.map { |c| c[:id] })
  redirect(request.referer || '/status#player-options')
end

# DM asks every Player Character to confirm its Skills, Feats and Spells (docs/project/spot_check.md).
post '/player_spot_check' do
  halt 403 unless dm?
  SpotChecks.start!(Creatures.player_controlled.map { |c| c[:id] })
  redirect(request.referer || '/status#player-options')
end

# DM forgets a device (Status page → Remove). A device that connects again
# simply appears again.
post '/devices/remove' do
  halt 403 unless dm?
  DeviceRegistry.instance.remove(params[:device_id].to_s)
  redirect(request.referer || '/status')
end

# DM forgets every device that plays nobody (not the DM device).
post '/devices/remove_unassigned' do
  halt 403 unless dm?
  DeviceRegistry.instance.remove_unassigned
  redirect(request.referer || '/status')
end
