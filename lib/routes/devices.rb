# Device tracking + Character assignment.
#
# Every (non-static) request runs through the before filter so any
# device that connects is recorded in the DeviceRegistry the first time
# it is seen and has its last_seen stamped on return. Identity is purely
# the per-device cookie; the DM is the server's own machine or a device
# marked as a DM device here (see lib/helpers.rb).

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
  # Only the server's own machine makes a device a DM device, or changes or
  # removes one: a DM device cannot hand the role on, or take it away.
  def require_host_for_dm_device!(device_id)
    halt 403 if DeviceRegistry.instance.dm?(device_id) && !dm_host?
  end
end

# DM assigns (or clears) the player Character a device plays, or makes it
# a DM device (`character_id=dm`).
post '/devices/assign' do
  halt 403 unless dm?
  device_id = params[:device_id].to_s.strip
  halt 400 if device_id.empty?
  require_host_for_dm_device!(device_id)

  apply_device_assignment(device_id, params[:character_id].to_s.strip)
  redirect(request.referer || '/status?view=devices')
end

helpers do
  def apply_device_assignment(device_id, character_id)
    if character_id == 'dm'
      halt 403 unless dm_host?
      DeviceRegistry.instance.assign_dm(device_id)
    elsif character_id == 'new'
      DeviceRegistry.instance.assign_new_character(device_id)
    elsif character_id == 'shared'
      DeviceRegistry.instance.assign_shared(device_id)
    elsif character_id == 'npcs'
      DeviceRegistry.instance.assign_npcs(device_id)
    elsif character_id.empty?
      DeviceRegistry.instance.unassign_character(device_id)
    else
      DeviceRegistry.instance.assign_character(device_id, character_id.to_i)
    end
  end

  # What a device's row starts at in the Status page's table.
  def device_assignment_value(d)
    return 'dm' if d['dm'] == true
    return 'new' if d['new_character'] == true
    return 'shared' if d['shared'] == true
    return 'npcs' if d['npcs'] == true
    d['character_id'].to_s
  end
end

# The Status page's device table, saved at once (author, 2026-12-15): each
# row's Character (only rows that changed) and its Remove box.
# Params: assign[<device id>] = character_id; remove[<device id>] = 1.
post '/devices/save' do
  halt 403 unless dm?
  removed = (params[:remove] || {}).keys.map(&:to_s)
  removed.delete(current_device_id.to_s)
  rows = DeviceRegistry.instance.list.to_h { |d| [d['device_id'].to_s, d] }
  # A DM device, or making one, is the server's own machine's to change: skipped, not refused.
  locked = ->(id) { DeviceRegistry.instance.dm?(id) && !dm_host? }
  (params[:assign] || {}).each do |device_id, character_id|
    device_id = device_id.to_s
    next if removed.include?(device_id)
    d = rows[device_id] or next
    next if device_assignment_value(d) == character_id.to_s.strip || locked.call(device_id)
    next if character_id.to_s.strip == 'dm' && !dm_host?
    apply_device_assignment(device_id, character_id.to_s.strip)
  end
  removed.each { |device_id| DeviceRegistry.instance.remove(device_id) unless locked.call(device_id) }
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
  require_host_for_dm_device!(params[:device_id].to_s)
  DeviceRegistry.instance.remove(params[:device_id].to_s)
  redirect(request.referer || '/status')
end

# DM forgets every device with no Character (not the DM's own, nor a DM device).
post '/devices/remove_unassigned' do
  halt 403 unless dm?
  DeviceRegistry.instance.remove_unassigned(keep: current_device_id)
  redirect(request.referer || '/status')
end
