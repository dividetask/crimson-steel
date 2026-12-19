# Scenes (docs/project/scenes.md): a Chronicle Entry of type `scene` the DM
# brings the party to from the Social Encounter Phase, on the web menu bar or
# the DM tablet.

helpers do
  # The active Scenes the DM can pick, in Notes order.
  def active_scenes
    Chronicle.store.list_entries(entry_type: 'scene', active_only: true)
             .sort_by { |e| [e['chapter'] || 0, e['notes_position'] || 9999] }
  end

  # The pickers' list: the active Scenes, and the current one even if it has
  # since been made inactive, so the picker never shows a Scene that is not.
  def scene_choices
    list = active_scenes
    cur = current_scene
    cur && list.none? { |s| s['id'] == cur['id'] } ? [cur] + list : list
  end

  def scene_label(s) = s['title'].to_s.empty? ? "Scene #{s['id']}" : s['title'].to_s

  # The Scene the party is in, or nil (none chosen, or since deleted).
  def current_scene
    id = encounter_state.current_scene_id or return nil
    e = Chronicle.store.get_entry(id)
    e && e['entry_type'] == 'scene' ? e : nil
  end

  # Social Encounter with +scene_id+ (nil: no Scene — the Phase then acts as
  # Downtime). A Scene is made public, replaces every Combatant but the Player
  # Characters with its own Creatures, and makes its Map the Active Map. Any
  # fight under way ends first. Returns false for an unknown or inactive Scene (the current
  # one may be picked again).
  def enter_scene!(scene_id)
    es = encounter_state
    scene = nil
    if scene_id
      scene = Chronicle.store.get_entry(Integer(scene_id))
      return false unless scene && scene['entry_type'] == 'scene' &&
                          (scene['active'] || scene['id'] == es.current_scene_id)
    end
    # Ending a fight, or a new Scene, starts with no Recent Action.
    action_flows.clear_table! if es.combat_active? || scene_id.to_i != es.current_scene_id.to_i
    es.end_combat if es.combat_active?
    es.set_phase(:social)
    es.set_current_scene(scene && scene['id'])
    return true unless scene

    Chronicle.store.edit_entry(scene['id'], 'shared' => true) unless scene['shared']
    replace_roster_with_scene!(scene)
    Atlas.state.set_active_map(scene['map_id']) if scene['map_id']
    true
  end

  # Everyone but the Player Characters leaves; a monster cloned from a
  # template is deleted with its Combatant (as the roster's − does). Then each
  # of the Scene's Creatures joins, +count+ times: a template spawns that many.
  # A row marked hidden joins hidden from the players (scenes.md → Hidden creatures).
  def replace_roster_with_scene!(scene)
    es = encounter_state
    pcs = Creatures.player_controlled.map { |c| c[:id].to_s }
    es.combatants.map { |c| c[:creature_id].to_s }.uniq.each do |cid|
      next if pcs.include?(cid)
      es.remove_all_combatants_by_creature_id(cid)
      rec = (Creatures::Dataset.get(cid) rescue nil)
      (Creatures.delete(Integer(cid)) rescue nil) if rec && rec[:spawned_from]
    end
    Array(scene['scene_creatures']).each do |row|
      cid = row['creature_id']
      rec = (Creatures::Dataset.get(cid) rescue nil) or next
      next if pcs.include?(cid.to_s)
      hidden = row['hidden'] == true
      row['count'].to_i.times do
        if Array(rec[:tags]).include?('enemy_template')
          spawned = (Creatures.spawn_from_template(Integer(cid)) rescue nil) or next
          equip_spawned_creature(spawned)
          es.add_combatant(spawned, hidden: hidden)
        else
          es.add_combatant(cid, hidden: hidden)
        end
      end
    end
  end

  # What a Scene can hold: NPCs, then the monster templates grouped by their
  # category (as on the roster sidebar), each by name.
  def scene_creature_options
    recs = Creatures::Dataset.ids_in_load_order.filter_map { |id| Creatures::Dataset.get(id) }
    npcs = recs.select { |r| r[:group] == 'npc' }
    by_cat = recs.select { |r| Array(r[:tags]).include?('enemy_template') }
                 .group_by { |r| LiveRoster.category_of(r) || 'other' }
    groups = [['NPCs', npcs]] + by_cat.keys.sort.map { |k| [LiveRoster.humanize(k), by_cat[k]] }
    groups.map do |label, list|
      [label, list.sort_by { |r| r[:name].to_s }.map { |r| { id: r[:id].to_i, name: r[:name].to_s } }]
    end
  end

  def scene_creature_name(creature_id)
    ((Creatures.get(creature_id) || {})[:name] rescue nil) || "Creature ##{creature_id}"
  end

  # The Scene's rows from the form's parallel scene_creature_id[] /
  # scene_creature_count[] / scene_creature_hidden[] fields.
  def scene_creatures_from_params(params)
    ids    = Array(params[:scene_creature_id])
    counts = Array(params[:scene_creature_count])
    hidden = Array(params[:scene_creature_hidden])
    ids.each_with_index.map { |id, i| { 'creature_id' => id, 'count' => counts[i], 'hidden' => hidden[i].to_s == '1' } }
  end

  # ---- Hidden creatures (docs/project/scenes.md → Hidden creatures) ---------

  def hidden_combatant_ids = encounter_state.hidden_combatant_ids

  # The Combatants this viewer is told of: a player's tablet gets none of the
  # hidden ones (+keep+: its own, should that be one).
  def seen_combatants(keep: nil)
    list = encounter_state.combatants
    return list if request.nil? || dm?
    list.reject { |c| c[:hidden] && c[:id] != keep }
  end

  # A Combatant's name where only the DM reads it.
  def dm_name(c) = c[:hidden] ? "#{tracker_name(c)} (hidden)" : tracker_name(c)

  # A player's tablet may not aim at a creature it was never told of.
  def refuse_hidden_target!(target_id)
    return if dm? || target_id.to_s.empty?
    api_error(422, 'choose a target') if hidden_combatant_ids.include?(target_id.to_i)
  end

  # The Initiative tab's Scene card (docs/project/android_app.md → Scene card):
  # only in a Social Encounter with a Scene chosen. DM text for the DM tablet.
  def api_scene_view(dm:)
    return nil unless encounter_state.phase == :social
    s = current_scene or return nil
    { id: s['id'], title: s['title'].to_s, image: s['image'], body: s['public_description'].to_s,
      dm_body: (dm ? s['dm_description'].to_s : nil),
      map: (s['map_id'] ? api_target_map : nil) }
  end
end

# The Combat Tracker's Hide / Show beside a creature's name.
post '/encounter/set_hidden' do
  require_dm!
  encounter_state.set_hidden(params[:combatant_id].to_i, params[:hidden].to_s == '1')
  redirect back || '/encounter'
end

# The web menu bar's Scene picker: Social Encounter with this Scene, or none.
post '/encounter/set_scene' do
  require_dm!
  v = params[:scene_id].to_s
  enter_scene!(v.empty? || v == 'none' ? nil : v.to_i)
  session.delete(:dm_phase_override)
  redirect back || '/encounter'
end
