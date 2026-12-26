require 'socket'
require 'securerandom'
require 'time'

LOOPBACK_ADDRS = %w[127.0.0.1 ::1 ::ffff:127.0.0.1].freeze

# A per-process id, regenerated on each server start. Used to scope
# client-side UI state (the Roster Sidebar's collapsed/expanded groups)
# so it persists across navigation within one server run but resets to
# the default — all groups collapsed — whenever the server restarts.
SERVER_BOOT_ID = SecureRandom.hex(8)

helpers do
  def h(text)
    Rack::Utils.escape_html(text.to_s)
  end

  # The versioned URL of a file under public/ ("/style.css" ->
  # "/assets/<version>/style.css", lib/static_assets.rb), which a browser keeps
  # instead of asking again. For display only: store and post the plain path.
  def asset_path(path)
    StaticAssets.url(path, asset_bundle)
  end

  # One bundle version for the whole page, even if a file changes mid-render.
  def asset_bundle
    @asset_bundle ||= StaticAssets.bundle
  end

  # For an image URL path that points at a WebP file, return the URL of a
  # sibling JPG/PNG fallback if one exists on disk (same basename), else
  # nil. Older browsers (Safari 12 / iOS 12) cannot decode WebP, so the
  # chronicle image markup serves the fallback to them via <picture>.
  # Returns nil for non-WebP images (a plain <img> already works there).
  def image_fallback_src(url_path)
    s = url_path.to_s
    return nil unless s.downcase.end_with?('.webp')
    base = s.sub(/\.webp\z/i, '')
    %w[.jpg .jpeg .png].each do |ext|
      candidate = base + ext
      disk = File.join(settings.public_folder, candidate)
      return candidate if File.file?(disk)
    end
    nil
  end

  # The server's own machine: always the DM, and the only place a device is
  # made a DM device or stops being one.
  def dm_host?
    LOOPBACK_ADDRS.include?(remote_addr)
  end

  # The address the connection came from. Never `request.ip`: that believes
  # an `X-Forwarded-For` header from a LAN address, so any phone could say it
  # was the server's own machine.
  def remote_addr
    request.env['REMOTE_ADDR'].to_s
  end

  # All a player's browser is shown: the Android app's download
  # (docs/project/menu_layout.md → Players).
  def player_status_page
    @app_release = AppRelease.latest
    erb :status_player
  end

  # A device the DM made a DM device on the Status page
  # (docs/project/device_assignment.md → DM devices).
  def dm_device?
    dm_tablet? && dm_viewing_as.nil?
  end

  # The device is the DM tablet, whether or not it is viewing as a Character.
  def dm_tablet?
    current_device['dm'] == true
  end

  # The NPCs in the encounter, once each, for the DM tablet's Character bar
  # (author, 2026-12-26): { id, name, npc: true }, a hidden one named so.
  def dm_tab_npcs
    pcs = Creatures.player_controlled.map { |c| c[:id].to_i }
    encounter_state.combatants.reject { |c| pcs.include?(c[:creature_id].to_i) }.uniq { |c| c[:creature_id].to_s }.map do |c|
      { id: c[:creature_id].to_i, name: c[:hidden] ? "#{tracker_name(c)} (hidden)" : tracker_name(c), npc: true }
    end
  rescue StandardError
    []
  end

  # The creature the DM tablet is viewing as (X-Crimson-As) — a Player
  # Character or an NPC in the encounter — or nil:
  # it then behaves exactly as that Character's own tablet
  # (docs/project/device_assignment.md → DM devices → Character bar).
  def dm_viewing_as
    return @dm_viewing_as if defined?(@dm_viewing_as)
    picked = request.env['HTTP_X_CRIMSON_AS'].to_i
    @dm_viewing_as = if dm_tablet? && picked.positive? &&
                        (Creatures.player_controlled.any? { |c| c[:id].to_i == picked } ||
                         dm_tab_npcs.any? { |n| n[:id] == picked })
                       picked
                     end
  rescue StandardError
    @dm_viewing_as = nil
  end

  def dm?
    dm_host? || dm_device?
  end

  # The record for the tablet making this request, by the id in its cookie.
  # Only the app is a device: a record is made on its first `/api` request.
  # A browser gets none, and an unsaved blank one here
  # (docs/project/device_assignment.md → Device identity). Memoized per request.
  def current_device
    @current_device ||= begin
      registry = DeviceRegistry.instance
      device_id = request.cookies[DeviceRegistry::COOKIE].to_s
      known = !registry.find(device_id).nil?
      if !known && app_request?
        if device_id.match?(DeviceRegistry::APP_ID)
          # The Android app's own per-phone id: never replaced by a random one,
          # so a phone stays one device. Its old id, if any, carries over.
          registry.adopt(device_id, from: request.env['HTTP_X_CRIMSON_PREVIOUS_DEVICE'])
        else
          device_id = SecureRandom.uuid
          response.set_cookie(DeviceRegistry::COOKIE,
                              value:    device_id,
                              path:     '/',
                              httponly: true,
                              expires:  Time.now + (60 * 60 * 24 * 365 * 5))
        end
        known = true
      end
      known ? registry.touch(device_id, request.user_agent) : DeviceRegistry.blank
    end
  end

  # The app's own routes; the APK's download is the browser's too.
  def app_request?
    path = request.path_info
    path.start_with?('/api/') && !path.start_with?('/api/app/')
  end

  def current_device_id
    current_device['device_id']
  end

  # The Character id this device plays, or nil when the device has no
  # assignment.
  def assigned_character_id
    return shared_perspective_id if shared_device?
    return dm_viewing_as if dm_tablet?
    current_device['character_id']
  end

  # A Shared tablet (docs/project/device_assignment.md → Shared tablets).
  def shared_device?
    current_device['shared'] == true
  end

  # The Player Characters no device is assigned to: a Shared tablet plays them.
  def shared_character_ids
    assigned = DeviceRegistry.instance.list.filter_map { |d| d['character_id']&.to_i }
    Creatures.player_controlled.map { |c| c[:id].to_i }.reject { |id| assigned.include?(id) }
  rescue StandardError
    []
  end

  # Whom the Shared tablet shows: the one picked on it (X-Crimson-As), else
  # whichever of its Characters is acting, else one a step waits on, else the
  # one it showed last.
  def shared_perspective_id
    return @shared_perspective_id if defined?(@shared_perspective_id)
    ids = shared_character_ids
    # One that must be rebuilt or level up goes first: the tablet does nothing else until it has.
    due = ids.find do |id|
      acc = (Creatures.lookup(id) rescue nil)
      acc && (Rebuilds.creating?(id) || owed_levels(acc).positive?)
    end
    return @shared_perspective_id = due if due
    picked = request.env['HTTP_X_CRIMSON_AS'].to_i
    return @shared_perspective_id = picked if ids.include?(picked)
    es = encounter_state
    acting = es.combat_active? && es.combatant(es.acting_combatant_id)
    auto = acting && ids.find { |id| id.to_s == acting[:creature_id].to_s }
    auto ||= ids.find do |id|
      acc = (Creatures.lookup(id) rescue nil)
      acc && my_prompts(acc).any? { |p| p[:status] == 'waiting' }
    end
    last = current_device['shared_last']
    auto ||= (ids.include?(last) ? last : ids.first)
    DeviceRegistry.instance.remember_shared(current_device_id, auto) if auto
    @shared_perspective_id = auto
  end

  # Eight-character preview of a device id for the assignment stub —
  # enough to tell devices apart without showing a full UUID.
  def assignment_short_id(device_id)
    s = device_id.to_s
    s.length > 8 ? s[0, 8] : s
  end

  # The browser User-Agent recorded for a device, or a dash when none has
  # been captured yet. Shown in the device table so the DM can see exactly
  # what each connecting device is running.
  def assignment_user_agent(ua)
    s = ua.to_s.strip
    s.empty? ? '—' : s
  end

  # Human-friendly "last seen" timestamp for the assignment stub.
  def assignment_format_seen(iso)
    return '—' if iso.to_s.empty?
    Time.parse(iso.to_s).strftime('%Y-%m-%d %H:%M')
  rescue ArgumentError
    iso.to_s
  end

  def server_address
    Socket.ip_address_list
          .find { |a| a.ipv4? && !a.ipv4_loopback? }
          &.ip_address || '127.0.0.1'
  end

  # The Encounter Phase options for the DM's menu dropdown, as
  # [symbol, label] pairs in the order they appear.
  def encounter_phases
    [[:combat,    'Combat'],
     [:looting,   'Looting'],
     [:traveling, 'Traveling'],
     [:social,    'Social Encounter'],
     [:downtime,  'Downtime']]
  end

  # The Initiative tab's title in the app, after the Phase (docs/project/android_app.md → Layout).
  PHASE_TAB_TITLES = { combat: 'Initiative', social: 'Encounter', looting: 'Loot' }.freeze

  def phase_tab_title(phase = current_encounter_phase)
    PHASE_TAB_TITLES[phase] || encounter_phases.to_h[phase] || phase.to_s.capitalize
  end

  # The actual (party) Phase — what players see and what the menu dropdown
  # sets. The DM's own view may diverge via a private override (below).
  def current_encounter_phase
    Encounter.state.phase
  end

  # A DM-only, session-local Phase override. When set, the DM's Encounter
  # view renders this Phase instead of the party's, letting the DM prepare a
  # Phase without changing what players see. Cleared whenever the actual
  # (party) Phase changes. Returns the override symbol, or nil when the DM is
  # following the party.
  def dm_phase_override
    sym = session[:dm_phase_override].to_s
    sym = sym.empty? ? nil : sym.to_sym
    encounter_phases.any? { |val, _| val == sym } ? sym : nil
  end

  # The Phase the Encounter page renders: the DM's private override when one
  # is set, otherwise the shared party Phase.
  def effective_encounter_phase
    dm_phase_override || Encounter.state.phase
  end

  # The DM's menu. A player's browser gets none (docs/project/menu_layout.md → Players).
  def menu_items
    [
      { label: 'Home',           href: '/' },
      { label: 'Sheets',         href: '/character-sheets' },
      { label: 'Encounter',      href: '/encounter' },
      { label: 'Store',          href: '/store' },
      { label: 'Notes',          href: '/notes' },
      { label: 'Compendium',     href: '/compendium' },
      { label: 'DM',             href: '/dm' },
      { label: 'Pending Issues', href: '/pending-issues', dev_only: true },
      { label: 'Status',         href: '/status' }
    ]
  end

  # Roll a freshly-spawned Creature's `equipment_table` (if any) and place
  # the resulting Stacks — gear, ammunition, pocket change — onto the
  # Creature, then reconcile the loadout so equipped items post their
  # Effects. Called after Spawn Creature From Template so each spawn gets a
  # randomized kit. No-op when the Creature has no equipment_table.
  def equip_spawned_creature(creature_id)
    accessor = Creatures.lookup(creature_id)
    return unless accessor
    table = accessor.equipment_table
    return if table.nil? || table.to_s.empty?

    # Seed the roll with the spawn's resolved race and the spells it knows,
    # so a loadout can branch on `when: { race: orc }` or
    # `when: { spell: Fireball }`.
    vars = { 'race' => accessor.race, 'spell' => Creatures::SpellLoadouts.known_names(accessor.record) }
    rolled = Equipment.instance.roll_loot_table(table.to_s, vars: vars)
    return if rolled.equal?(Equipment::ERROR)

    owner = "creature:#{creature_id}"
    Array(rolled).each { |stack| Equipment.instance.add_item(owner, stack) }
    Equipment.instance.reconcile_loadout(owner)
  end
end
