# Atlas map endpoints (atlas_stub.md). The map canvas is embedded on the
# Encounter page; these endpoints feed the canvas its render snapshot and
# back the DM toolbar — Map picker / Add / Edit / Archive / Unarchive /
# Delete Map, Place Token (drop a Combatant's icon on the Active Map),
# Move Token (drag), and Clear Tokens.
#
# Reads (DM + Player when Combat is active):
#   GET  /atlas/map[?map_id=]  — JSON snapshot of a Map (Active when omitted)
#
# Mutations (DM only; JSON-out, each returning a fresh snapshot):
#   POST /atlas/place_token / move_token / remove_token / clear_tokens
#   POST /atlas/set_active_map
#   POST /atlas/add_map / edit_map / archive_map / unarchive_map / delete_map

helpers do
  def atlas_state
    Atlas.state
  end

  def atlas_response(payload)
    [200, { 'Content-Type' => 'application/json' }, JSON.generate(payload)]
  end

  def atlas_error(status, msg)
    [status, { 'Content-Type' => 'application/json' }, JSON.generate(ok: false, error: msg)]
  end

  # One Token rendered for the canvas: resolves display name + Tier through
  # Creatures, and links the Token back to a live Combatant (matched by
  # creature_id) so a click on the map can target it in the Attack builder.
  # `acting_id` is the Acting Combatant (for the Acting ring + tooltip badge);
  # `viewer` gates the tooltip subtitle per atlas_token_tooltip.md.
  def atlas_token_view(token, acting_id, viewer, assigned = [])
    creature = Creatures.lookup(token[:creature_id]) rescue nil
    name = if token[:label] && !token[:label].to_s.empty?
             token[:label]
           elsif creature
             creature.name
           else
             "Creature ##{token[:creature_id]}"
           end
    combatant = encounter_state.combatants.find { |c| c[:creature_id].to_s == token[:creature_id].to_s }
    # Subtitle (race + class summary + Tier label) is DM-only, or shown to a
    # player when the Creature is a player_character.
    show_sub = viewer == :dm || (creature && Array(creature.tags).include?('player_character'))
    # Icon precedence (atlas_stub.md): the Token's own image override, then the
    # Creature's token image; absent both, the canvas draws a `?` marker.
    image = token[:image] && !token[:image].to_s.empty? ? token[:image] : (creature && (creature.creature_token rescue nil))
    {
      id:           token[:id],
      creature_id:  token[:creature_id].to_s,
      x:            token[:x],
      y:            token[:y],
      size:         token[:size],
      label:        name,
      subtitle:     show_sub ? atlas_subtitle(creature) : nil,
      image:        image,
      hidden:       token[:hidden],
      tier:         creature ? (creature.tier rescue nil) : nil,
      combatant_id: combatant && combatant[:id],
      initiative:   combatant ? combatant[:initiative_string].to_s : nil,
      acting:       !!(combatant && combatant[:id] == acting_id),
      # Taken out by damage: the Map crosses it out.
      down:         !!(combatant && encounter_state.down_from_damage?(combatant[:id])),
      # The ring: its player's dice colour, or the DM's (token_color, api.rb).
      ring:         token_color(token[:creature_id], assigned),
      unknown:      creature.nil?
    }
  end

  # Race + class summary and Tier label, e.g. "Human Bard 3 · Tier 2"
  # (atlas_token_tooltip.md → Subtitle). Omitted rows collapse out.
  def atlas_subtitle(creature)
    return nil unless creature
    parts = []
    rc = atlas_race_class(creature)
    parts << rc unless rc.empty?
    tier = (creature.tier rescue nil)
    parts << "Tier #{tier}" unless tier.nil?
    parts.empty? ? nil : parts.join(' · ')
  end

  def atlas_race_class(creature)
    titleize = ->(s) { s.to_s.split(/[_\s]+/).reject(&:empty?).map(&:capitalize).join(' ') }
    race = titleize.call((creature.race rescue nil))
    classes = (creature.class_summary rescue []).map { |k, lvl| "#{titleize.call(k)} #{lvl}".strip }
    [race, *classes].reject { |s| s.nil? || s.empty? }.join(' ')
  end

  # The render snapshot the canvas consumes. Players never see hidden Tokens
  # and may only view the Active Map; the DM may view any Map (including an
  # archived one, view-only). Returns map: nil when no Map is resolved.
  def atlas_map_snapshot(viewer, map_id: nil)
    map = map_id ? atlas_state.get_map(map_id) : atlas_state.get_active_map
    return { ok: true, viewer: viewer.to_s, map: nil, tokens: [] } unless map
    acting_id = encounter_state.acting_combatant_id
    fog = atlas_state.list_fog(map_id: map[:id])
    tokens = atlas_state.list_tokens(map_id: map[:id], include_hidden: viewer == :dm)
    # Fog of war restricts a player's sight: a Token whose center sits under a
    # Fog region is dropped from the player snapshot entirely, so its position
    # never reaches the browser (defense in depth beyond the opaque overlay the
    # client paints). The DM sees through the fog, so their Tokens are untouched.
    tokens = tokens.reject { |t| atlas_token_under_fog?(t, fog) } if viewer != :dm
    assigned = DeviceRegistry.instance.list.map { |d| d['character_id'].to_s }.reject(&:empty?)
    {
      ok:          true,
      viewer:      viewer.to_s,
      active:      map[:id] == atlas_state.active_map_id,
      map:         { id: map[:id], name: map[:name], image: map[:image],
                     width: map[:width], height: map[:height],
                     grid: map[:grid], archived: map[:archived] },
      tokens:      tokens.map { |t| atlas_token_view(t, acting_id, viewer, assigned) },
      # Annotations (drawings) are shared — but a dm_only drawing (a secret
      # text note) is stripped from a player's snapshot, like a hidden Token.
      annotations: atlas_state.list_annotations(map_id: map[:id])
                              .reject { |a| a[:dm_only] && viewer != :dm },
      # Terrain (painted walls / dirt / stone floor). Map structure — every
      # viewer sees it; only the DM may edit it.
      terrain:     atlas_state.list_terrain(map_id: map[:id]),
      # Zones (spell areas / hazards). Anchor x/y are resolved Map Units.
      zones:       atlas_state.list_zones(map_id: map[:id]),
      # Fog of war regions. Shared to both viewers (the client masks the view
      # with them) — opaque black for a player, translucent for the DM.
      fog:         fog
    }
  end

  # Whether a Token's center sits inside any Fog region's bounding box — the
  # test used to hide fogged Tokens from players. Ellipse fog is treated by its
  # bounding box here (the fog brush paints rectangles), which errs toward
  # hiding rather than leaking a Token's position.
  def atlas_token_under_fog?(token, fog)
    cx = token[:x].to_f + token[:size].to_f / 2.0
    cy = token[:y].to_f + token[:size].to_f / 2.0
    fog.any? do |f|
      xs = f[:points].map { |p| p[0].to_f }
      ys = f[:points].map { |p| p[1].to_f }
      cx >= xs.min && cx <= xs.max && cy >= ys.min && cy <= ys.max
    end
  end

  # Terrain palette for the DM toolbar: the texture files present in
  # public/images/terrain paired with a display label. A file with no entry
  # in the label map still appears (titleized from its name), so dropping a
  # new texture into the folder surfaces a brush with no code change.
  TERRAIN_LABELS = {
    'wall.png'       => 'Wall',
    'dirt.png'       => 'Dirt',
    'dirt_dark.png'  => 'Dark Dirt',
    'dirt_rocky.png' => 'Rocky Dirt',
    'stone.png'      => 'Stone',
    'grass.png'      => 'Grass',
    'grass_dry.png'  => 'Dry Grass',
    'grass_lush.png' => 'Lush Grass',
    'thatch.png'     => 'Thatch Roof',
    'tileroof.png'   => 'Tile Roof',
    'building.png'   => 'Buildings'
  }.freeze
  TERRAIN_DIR = File.expand_path('../../public/images/terrain', __dir__)

  def atlas_terrain_textures
    Dir.glob(File.join(TERRAIN_DIR, '*.{png,webp,jpg,jpeg,gif}')).map { |f| File.basename(f) }.sort
  end

  def atlas_terrain_palette
    atlas_terrain_textures.map do |file|
      label = TERRAIN_LABELS[file] || File.basename(file, '.*').split(/[_\-\s]+/).map(&:capitalize).join(' ')
      { texture: file, label: label }
    end
  end

  # Drawing is allowed for the DM always, and for a player while Combat is
  # active (the same gate that lets a player see the map at all). A player
  # may draw arrows only; the DM may draw any kind.
  def atlas_can_draw?(viewer)
    viewer == :dm || encounter_state.combat_active?
  end

  # Player arrows are transient suggestions: any change the DM makes to the
  # map wipes every player-drawn Annotation on the Active Map. DM drawings
  # persist until the DM clears them. Called from every DM mutation.
  def clear_player_drawings!
    map = atlas_state.get_active_map
    atlas_state.clear_annotations_on_map(map[:id], author: 'player') if map
  end

  # Combatants the *Place Token* control can drop on the Active Map — every
  # Combatant in the Encounter roster, by display name.
  def atlas_placeable_combatants
    encounter_state.combatants.map do |c|
      creature = Creatures.lookup(c[:creature_id]) rescue nil
      name = if !c[:name].to_s.empty? then c[:name]
             elsif creature then creature.name
             else "Creature ##{c[:creature_id]}" end
      { creature_id: c[:creature_id].to_s, name: name }
    end
  end

  # A sensible drop position for a freshly-placed Token: the Map's center
  # (or a small default for an unbounded Map), cascaded by how many Tokens
  # already sit on the Map so repeated placements don't perfectly stack.
  def atlas_default_position(map)
    base_x = map[:width]  ? (map[:width].to_f  / 2).floor : 5
    base_y = map[:height] ? (map[:height].to_f / 2).floor : 5
    n = atlas_state.list_tokens(map_id: map[:id]).length
    [base_x + (n % 8), base_y + (n / 8)]
  end
end

get '/atlas/map' do
  viewer = viewer_role
  halt 404 unless viewer == :dm || encounter_state.combat_active?
  map_id = params[:map_id].to_s.empty? ? nil : params[:map_id].to_i
  # A player may only view the Active Map.
  halt 404 if map_id && viewer != :dm && map_id != atlas_state.active_map_id
  atlas_response(atlas_map_snapshot(viewer, map_id: map_id))
end

post '/atlas/place_token' do
  require_dm!
  creature_id = params[:creature_id]
  return atlas_error(400, 'creature_id is required') if creature_id.nil? || creature_id.to_s.empty?

  map = atlas_state.get_active_map
  return atlas_error(409, 'no active map') unless map

  x = params[:x] ? params[:x].to_f : nil
  y = params[:y] ? params[:y].to_f : nil
  x, y = atlas_default_position(map) if x.nil? || y.nil?

  token_id = atlas_state.place_token(map_id: map[:id], creature_id: creature_id.to_s, x: x, y: y,
                                     label: (params[:label].to_s.empty? ? nil : params[:label]))
  return atlas_error(409, 'could not place token') if token_id == Atlas::ERROR
  clear_player_drawings!
  atlas_response(ok: true, token_id: token_id, snapshot: atlas_map_snapshot(:dm))
end

post '/atlas/move_token' do
  require_dm!
  result = atlas_state.move_token(params[:token_id].to_i, params[:x].to_f, params[:y].to_f)
  return atlas_error(404, 'unknown token') if result == Atlas::ERROR || result.nil?
  Encounter::MagicSuppression.nullify_sweep!(encounter_state)
  clear_player_drawings!
  atlas_response(ok: true, snapshot: atlas_map_snapshot(:dm))
end

# Move a Spell's Area placed on a point or an object, to follow the object
# (encounter_design.md → Aimed at a creature or a point). DM only. Body:
# { zone_id, x, y }.
post '/atlas/move_zone' do
  require_dm!
  result = atlas_state.move_zone(params[:zone_id].to_i, params[:x].to_f, params[:y].to_f)
  return atlas_error(404, 'unknown zone') if result == Atlas::ERROR || result.nil?
  Encounter::MagicSuppression.nullify_sweep!(encounter_state)
  clear_player_drawings!
  atlas_response(ok: true, snapshot: atlas_map_snapshot(:dm))
end

post '/atlas/remove_token' do
  require_dm!
  atlas_state.remove_token(params[:token_id].to_i)
  clear_player_drawings!
  atlas_response(ok: true, snapshot: atlas_map_snapshot(:dm))
end

# Edit a Token's geometry from the Elements panel: reposition (via Move Token,
# so anchor-following Zones keep up) and/or resize. Body: { token_id, x?, y?,
# size? }.
post '/atlas/edit_token' do
  require_dm!
  token = atlas_state.get_token(params[:token_id].to_i)
  return atlas_error(404, 'unknown token') unless token
  x = params[:x].to_s.empty? ? token[:x] : params[:x].to_f
  y = params[:y].to_s.empty? ? token[:y] : params[:y].to_f
  atlas_state.move_token(token[:id], x, y)
  atlas_state.edit_token(token[:id], size: params[:size].to_f) unless params[:size].to_s.empty?
  Encounter::MagicSuppression.nullify_sweep!(encounter_state)
  clear_player_drawings!
  atlas_response(ok: true, snapshot: atlas_map_snapshot(:dm))
end

post '/atlas/clear_tokens' do
  require_dm!
  map = atlas_state.get_active_map
  return atlas_error(409, 'no active map') unless map
  removed = atlas_state.clear_tokens_on_map(map[:id])
  clear_player_drawings!
  atlas_response(ok: true, removed: removed, snapshot: atlas_map_snapshot(:dm))
end

post '/atlas/set_active_map' do
  require_dm!
  raw = params[:map_id].to_s
  result = atlas_state.set_active_map(raw.empty? ? nil : raw.to_i)
  return atlas_error(409, 'could not set active map') if result == Atlas::ERROR
  clear_player_drawings!
  atlas_response(ok: true, snapshot: atlas_map_snapshot(:dm))
end

post '/atlas/add_map' do
  require_dm!
  name = params[:name].to_s.strip
  return atlas_error(400, 'name is required') if name.empty?
  width  = params[:width].to_s.empty?  ? nil : params[:width].to_i
  height = params[:height].to_s.empty? ? nil : params[:height].to_i
  id = atlas_state.add_map(name: name, width: width, height: height)
  atlas_state.set_active_map(id)
  clear_player_drawings!
  atlas_response(ok: true, map_id: id, snapshot: atlas_map_snapshot(:dm))
end

post '/atlas/edit_map' do
  require_dm!
  id = params[:map_id].to_i
  fields = {}
  fields[:name]   = params[:name].to_s unless params[:name].nil?
  fields[:width]  = (params[:width].to_s.empty?  ? nil : params[:width].to_i)  if params.key?('width')
  fields[:height] = (params[:height].to_s.empty? ? nil : params[:height].to_i) if params.key?('height')
  result = atlas_state.edit_map(id, **fields)
  return atlas_error(404, 'unknown map') if result == Atlas::ERROR
  clear_player_drawings!
  atlas_response(ok: true, snapshot: atlas_map_snapshot(:dm, map_id: id))
end

post '/atlas/archive_map' do
  require_dm!
  result = atlas_state.archive_map(params[:map_id].to_i)
  return atlas_error(404, 'unknown map') if result == Atlas::ERROR
  clear_player_drawings!
  atlas_response(ok: true, snapshot: atlas_map_snapshot(:dm))
end

post '/atlas/unarchive_map' do
  require_dm!
  id = params[:map_id].to_i
  result = atlas_state.unarchive_map(id)
  return atlas_error(404, 'unknown map') if result == Atlas::ERROR
  atlas_state.set_active_map(id) if params[:activate].to_s == 'true'
  clear_player_drawings!
  atlas_response(ok: true, snapshot: atlas_map_snapshot(:dm))
end

post '/atlas/delete_map' do
  require_dm!
  result = atlas_state.delete_map(params[:map_id].to_i)
  return atlas_error(404, 'unknown map') if result == Atlas::ERROR
  clear_player_drawings!
  atlas_response(ok: true, snapshot: atlas_map_snapshot(:dm))
end

# ---- Drawing (Annotations) -------------------------------------------
#
# A player may draw arrows only; the DM may draw any kind. The author is
# stamped from the viewer's role. JSON body: { type, points, color,
# shape_kind, text }.

post '/atlas/add_annotation' do
  viewer = viewer_role
  return atlas_error(403, 'cannot draw here') unless atlas_can_draw?(viewer)

  payload = JSON.parse(request.body.read) rescue nil
  return atlas_error(400, 'invalid JSON payload') unless payload.is_a?(Hash)
  type = payload['type'].to_s
  # Players are restricted to arrows; the DM may draw any supported kind.
  allowed = viewer == :dm ? %w[arrow shape text] : %w[arrow]
  return atlas_error(403, "players may only draw arrows") unless allowed.include?(type)

  map = atlas_state.get_active_map
  return atlas_error(409, 'no active map') unless map
  points = Array(payload['points']).map { |p| [p[0].to_f, p[1].to_f] }
  return atlas_error(400, 'points are required') if points.empty?

  # Only the DM may mark a drawing dm_only (a secret note); a player's
  # drawings are always shared.
  dm_only = viewer == :dm && !!payload['dm_only']
  id = atlas_state.add_annotation(
    map_id: map[:id], type: type, points: points,
    color: payload['color'], shape_kind: payload['shape_kind'],
    text: payload['text'], author: viewer.to_s, dm_only: dm_only
  )
  return atlas_error(409, 'could not add annotation') if id == Atlas::ERROR
  clear_player_drawings! if viewer == :dm
  atlas_response(ok: true, annotation_id: id, snapshot: atlas_map_snapshot(viewer))
end

post '/atlas/remove_annotation' do
  viewer = viewer_role
  return atlas_error(403, 'cannot draw here') unless atlas_can_draw?(viewer)
  ann = atlas_state.get_annotation(params[:annotation_id].to_i)
  return atlas_error(404, 'unknown annotation') unless ann
  # A player may remove only their own annotations.
  return atlas_error(403, 'not your annotation') if viewer != :dm && ann[:author] != 'player'
  atlas_state.remove_annotation(ann[:id])
  atlas_response(ok: true, snapshot: atlas_map_snapshot(viewer))
end

# Edit an Annotation in place — retext (the DM editing a note) and/or
# reposition (dragging it). Body: { annotation_id, text?, points? } where
# points is a JSON array of [x, y] pairs. Same authorship gate as removal.
post '/atlas/edit_annotation' do
  viewer = viewer_role
  return atlas_error(403, 'cannot draw here') unless atlas_can_draw?(viewer)
  ann = atlas_state.get_annotation(params[:annotation_id].to_i)
  return atlas_error(404, 'unknown annotation') unless ann
  return atlas_error(403, 'not your annotation') if viewer != :dm && ann[:author] != 'player'

  fields = {}
  fields[:text] = params[:text].to_s if params.key?('text')
  if params.key?('points')
    pts = JSON.parse(params[:points]) rescue nil
    return atlas_error(400, 'invalid points') unless pts.is_a?(Array) && !pts.empty?
    fields[:points] = pts.map { |p| [p[0].to_f, p[1].to_f] }
  end
  return atlas_error(400, 'nothing to edit') if fields.empty?
  atlas_state.edit_annotation(ann[:id], **fields)
  atlas_response(ok: true, snapshot: atlas_map_snapshot(viewer))
end

post '/atlas/clear_annotations' do
  viewer = viewer_role
  return atlas_error(403, 'cannot draw here') unless atlas_can_draw?(viewer)
  map = atlas_state.get_active_map
  return atlas_error(409, 'no active map') unless map
  # The DM clears every drawing; a player clears only their own. Terrain is
  # never touched here — it is permanent map structure, not a drawing.
  author = viewer == :dm ? nil : 'player'
  removed = atlas_state.clear_annotations_on_map(map[:id], author: author)
  atlas_response(ok: true, removed: removed, snapshot: atlas_map_snapshot(viewer))
end

# ---- Terrain (painted map structure) ---------------------------------
#
# DM only. The DM drags a rectangle filled with a repeating texture (wall /
# dirt / stone floor) to build a scene. Terrain persists like Tokens — it is
# not swept by Clear Drawings. JSON body: { points, texture, shape_kind }.

post '/atlas/add_terrain' do
  require_dm!
  payload = JSON.parse(request.body.read) rescue nil
  return atlas_error(400, 'invalid JSON payload') unless payload.is_a?(Hash)

  texture = payload['texture'].to_s
  return atlas_error(400, 'unknown texture') unless atlas_terrain_textures.include?(texture)

  map = atlas_state.get_active_map
  return atlas_error(409, 'no active map') unless map
  points = Array(payload['points']).map { |p| [p[0].to_f, p[1].to_f] }
  return atlas_error(400, 'points are required') if points.length < 2

  shape_kind = %w[rect ellipse].include?(payload['shape_kind'].to_s) ? payload['shape_kind'].to_s : 'rect'
  id = atlas_state.add_terrain(map_id: map[:id], points: points, texture: texture, shape_kind: shape_kind)
  return atlas_error(409, 'could not add terrain') if id == Atlas::ERROR
  atlas_response(ok: true, terrain_id: id, snapshot: atlas_map_snapshot(:dm))
end

post '/atlas/remove_terrain' do
  require_dm!
  atlas_state.remove_terrain(params[:terrain_id].to_i)
  atlas_response(ok: true, snapshot: atlas_map_snapshot(:dm))
end

# Edit a Terrain fill's corners from the Elements panel. Body: { terrain_id,
# points } where points is a JSON array of two [x, y] corners (Map Units).
post '/atlas/edit_terrain' do
  require_dm!
  pts = JSON.parse(params[:points]) rescue nil
  return atlas_error(400, 'invalid points') unless pts.is_a?(Array) && pts.length >= 2
  points = pts.map { |p| [p[0].to_f, p[1].to_f] }
  result = atlas_state.edit_terrain(params[:terrain_id].to_i, points: points)
  return atlas_error(404, 'unknown terrain') if result == Atlas::ERROR
  atlas_response(ok: true, snapshot: atlas_map_snapshot(:dm))
end

post '/atlas/clear_terrain' do
  require_dm!
  map = atlas_state.get_active_map
  return atlas_error(409, 'no active map') unless map
  removed = atlas_state.clear_terrain_on_map(map[:id])
  atlas_response(ok: true, removed: removed, snapshot: atlas_map_snapshot(:dm))
end

# Eraser box tool: subtract a rectangular region from the Map's Terrain.
# JSON body: { points: [[x0, y0], [x1, y1]] } (opposite corners, Map Units).
post '/atlas/erase_terrain' do
  require_dm!
  payload = JSON.parse(request.body.read) rescue nil
  return atlas_error(400, 'invalid JSON payload') unless payload.is_a?(Hash)
  pts = Array(payload['points']).map { |p| [p[0].to_f, p[1].to_f] }
  return atlas_error(400, 'points are required') if pts.length < 2

  map = atlas_state.get_active_map
  return atlas_error(409, 'no active map') unless map
  erased = atlas_state.erase_terrain_box(map[:id], pts[0][0], pts[0][1], pts[1][0], pts[1][1])
  atlas_response(ok: true, erased: erased, snapshot: atlas_map_snapshot(:dm))
end

# ---- Fog of war (hidden map structure) -------------------------------
#
# DM only. The DM drags a rectangle to conceal part of the Active Map from
# players (their snapshot loses any Token under the fog, and the client
# paints the region opaque). Fog persists like Terrain — it is not swept by
# Clear Drawings and dies only with the Map or an explicit clear. Disabled by
# default: a Map with no fog restricts nothing. JSON body: { points,
# shape_kind }.

post '/atlas/add_fog' do
  require_dm!
  payload = JSON.parse(request.body.read) rescue nil
  return atlas_error(400, 'invalid JSON payload') unless payload.is_a?(Hash)

  map = atlas_state.get_active_map
  return atlas_error(409, 'no active map') unless map
  points = Array(payload['points']).map { |p| [p[0].to_f, p[1].to_f] }
  return atlas_error(400, 'points are required') if points.length < 2

  shape_kind = %w[rect ellipse].include?(payload['shape_kind'].to_s) ? payload['shape_kind'].to_s : 'rect'
  id = atlas_state.add_fog(map_id: map[:id], points: points, shape_kind: shape_kind)
  return atlas_error(409, 'could not add fog') if id == Atlas::ERROR
  atlas_response(ok: true, fog_id: id, snapshot: atlas_map_snapshot(:dm))
end

post '/atlas/remove_fog' do
  require_dm!
  atlas_state.remove_fog(params[:fog_id].to_i)
  atlas_response(ok: true, snapshot: atlas_map_snapshot(:dm))
end

# Edit a Fog region's corners from the Elements panel. Body: { fog_id, points }
# where points is a JSON array of two [x, y] corners (Map Units).
post '/atlas/edit_fog' do
  require_dm!
  pts = JSON.parse(params[:points]) rescue nil
  return atlas_error(400, 'invalid points') unless pts.is_a?(Array) && pts.length >= 2
  points = pts.map { |p| [p[0].to_f, p[1].to_f] }
  result = atlas_state.edit_fog(params[:fog_id].to_i, points: points)
  return atlas_error(404, 'unknown fog') if result == Atlas::ERROR
  atlas_response(ok: true, snapshot: atlas_map_snapshot(:dm))
end

post '/atlas/clear_fog' do
  require_dm!
  map = atlas_state.get_active_map
  return atlas_error(409, 'no active map') unless map
  removed = atlas_state.clear_fog_on_map(map[:id])
  atlas_response(ok: true, removed: removed, snapshot: atlas_map_snapshot(:dm))
end

# Reveal tool: subtract a rectangular region from the Map's Fog (the mirror of
# the Terrain eraser). JSON body: { points: [[x0, y0], [x1, y1]] }.
#
# "Hide everything, reveal here": if the Map has no Fog yet, Reveal first fogs
# the whole Map, so the drag cuts a clear window into an otherwise concealed
# Map (fog over everything but the revealed area). Once a Map has Fog, Reveal
# only erases. The full-Map extent uses the Map's width/height, falling back to
# the same blank-canvas size the renderer uses (40x30, see atlasMap.js render).
post '/atlas/erase_fog' do
  require_dm!
  payload = JSON.parse(request.body.read) rescue nil
  return atlas_error(400, 'invalid JSON payload') unless payload.is_a?(Hash)
  pts = Array(payload['points']).map { |p| [p[0].to_f, p[1].to_f] }
  return atlas_error(400, 'points are required') if pts.length < 2

  map = atlas_state.get_active_map
  return atlas_error(409, 'no active map') unless map
  if atlas_state.list_fog(map_id: map[:id]).empty?
    w = map[:width]  || 40
    h = map[:height] || 30
    atlas_state.add_fog(map_id: map[:id], points: [[0, 0], [w, h]])
  end
  erased = atlas_state.erase_fog_box(map[:id], pts[0][0], pts[0][1], pts[1][0], pts[1][1])
  atlas_response(ok: true, erased: erased, snapshot: atlas_map_snapshot(:dm))
end
