get '/character-sheets' do
  # There is a single sheet layout (the minimal sheet). `@detail` is kept as a
  # constant so links that still carry a `detail` query param stay harmless.
  @detail = 'minimal'

  # The sheet is rendered exclusively from the live Creatures domain
  # (docs/common/creatures + data/) via the CreatureSheet bridge —
  # never from Status sample data. Players only see Player Character
  # sheets (and page through them with arrows); the DM sees every
  # creature and navigates via the roster sidebar.
  @player_view = !dm_view?
  ids = @player_view ? LiveRoster.creatures_with_tag('player_character').map { |r| r[:id] }
                     : LiveRoster.ordered_ids
  @total = ids.length
  requested = params[:creature_id] && (Creatures.lookup(params[:creature_id]) rescue nil)

  # A player device assigned a Character (Status -> Devices) opens on
  # that sheet by default. The default only applies to a bare visit —
  # once the player pages with the arrows (?creature_id=) or jumps to an
  # index (?i=), that choice wins so they can browse the other PCs.
  assigned = (@player_view && !params[:creature_id] && !params[:i]) ? assigned_character_id : nil

  @creature_id =
    if requested && ids.include?(requested.id)
      requested.id
    elsif assigned && ids.include?(assigned)
      assigned
    elsif !ids.empty?
      i = params[:i].to_i
      i = 0 if i < 0
      i = ids.length - 1 if i >= ids.length
      ids[i]
    end
  @i = @creature_id ? (ids.index(@creature_id) || 0) : -1
  accessor = @creature_id && (Creatures.lookup(@creature_id) rescue nil)
  @demo = accessor ? CreatureSheet.build(accessor) : nil

  # Spawn Roll Tables (equipment loadout + race/class/skill/tier tables)
  # shown in a stub above the sheet for a template that declares them.
  @roll_tables = @creature_id ? roll_tables_data(@creature_id) : nil

  # Inventory-management stub — shown below the sheet for a real Creature
  # (never an enemy_template). Keyed to the Creature shown above.
  @inventory_stub =
    (@creature_id && manageable_creature?(@creature_id)) ? inventory_stub_data(@creature_id) : nil

  # Level Up stub (docs/common/ui/creatures_level_up_stub.md) — the DM only,
  # for a real Creature with a Class to gain a level in.
  @level_up = nil
  if dm_view? && accessor && manageable_creature?(@creature_id)
    blocks = accessor.level_up_options
    @level_up = { creature_id: @creature_id, name: accessor.name, blocks: blocks,
                  bonus: Creatures::Config.per_tier_inherent_chosen_bonus_amount,
                  error: session.delete(:level_up_error) } unless blocks.empty?
  end

  # Spell Study stub (docs/common/ui/creatures_spell_study_stub.md) — the DM
  # only, for a real Creature with a Prepared Caster Class that has a change
  # it could make. A Spontaneous Caster buys only when it levels up.
  @spell_study = nil
  if dm_view? && accessor && manageable_creature?(@creature_id)
    blocks = accessor.spell_study.select { |b| b[:mode] == 'arcane_study' }
                     .reject { |b| b[:forget].empty? && b[:learn].empty? }
    @spell_study = { creature_id: @creature_id, blocks: blocks,
                     error: session.delete(:spell_study_error) } unless blocks.empty?
  end

  # Paging arrows — players only (the DM navigates via the sidebar).
  if @player_view && @i >= 0 && ids.length > 1
    @prev_creature_id = ids[(@i - 1) % ids.length]
    @next_creature_id = ids[(@i + 1) % ids.length]
  end

  # Random Encounter Template viewer (DM only) — replaces the sheet in
  # the main panel when ?random_encounter_template=<table_id> is set.
  @random_encounter_template_id = params[:random_encounter_template] if dm_view?
  if @random_encounter_template_id && Creatures::RandomEncounter.tables.key?(@random_encounter_template_id)
    @random_encounter_template = Creatures::RandomEncounter.tables[@random_encounter_template_id]
    @random_encounter_name_for = ->(template_id) do
      a = Creatures.lookup(template_id)
      a ? a.name : "Creature ##{template_id}"
    end
  else
    @random_encounter_template_id = nil
  end

  # Roster Sidebar (DM only). Reconcile PCs first so they always show.
  if dm_view?
    reconcile_player_combatants!
    @roster = LiveRoster.build
  end

  erb :character_sheets
end

# Spell Study stub: a Prepared Caster's day of study, one change to a Class's
# spell picks. A Spontaneous Caster's purchases belong to its level-up.
post '/character-sheets/study' do
  require_dm!
  cid = params[:creature_id].to_s
  halt 404 unless manageable_creature?(cid)
  sel = (Creatures::Advancement.look_up_class(params[:class_key].to_s) || {})['spell_selection']
  reason = begin
    if sel.is_a?(Hash) && sel['mode'].to_s == 'points'
      'A Spontaneous Caster buys spells only when it levels up.'
    else
      Creatures.study_spells(cid, params[:class_key], forget: params[:forget], learn: params[:learn])
    end
  rescue ArgumentError => e
    e.message
  end
  session[:spell_study_error] = reason if reason
  redirect "/character-sheets?creature_id=#{cid}#spell-study"
end

# Level Up stub: one more level in a Class, with the picks the level asks for.
# A purchase arrives as "<version>" or "<version>|<replaced version>".
post '/character-sheets/level-up' do
  require_dm!
  cid = params[:creature_id].to_s
  halt 404 unless manageable_creature?(cid)
  buys = Array(params[:buy]).map do |b|
    learn, replace = b.to_s.split('|', 2)
    { learn: learn, replace: replace }
  end
  reason = begin
    Creatures.level_up(cid, params[:class_key], tier_picks: Array(params[:tier_picks]), purchases: buys)
  rescue ArgumentError => e
    e.message
  end
  session[:level_up_error] = reason if reason
  redirect "/character-sheets?creature_id=#{cid}#level-up"
end

# JS-driven encounter roll fetch (creatures_random_encounter_roll_result_stub.md).
# Returns an HTML fragment that the client inserts above the main panel.
# Each roll calls Creatures.roll_random_encounter to spawn fresh
# Creatures, then adds each as a Combatant to the active Encounter
# roster. Loot is not yet rolled — that lands when the Equipment
# domain ships.
get '/random_encounters/roll/:table_id' do
  halt 404 unless dm_view?
  table_id = params[:table_id]
  halt 404 unless Creatures::RandomEncounter.tables.key?(table_id)

  table = Creatures::RandomEncounter.tables[table_id]

  begin
    spawn_ids = Creatures.roll_random_encounter(table_id)
  rescue Creatures::RandomEncounter::MissingTemplates => e
    # The table references Creatures that aren't in this deployment's data
    # (tables ship in tracked config; the Creatures live in untracked data).
    # Report it instead of 500ing or spawning a partial encounter.
    result = {
      table_id:   table_id,
      table_name: table['name'] || table_id,
      subtitle:   "Can't roll — these template Creatures aren't in your data: " \
                  "#{e.missing.join(', ')}.",
      rolls:      []
    }
    halt erb(:_random_encounter_roll_result, layout: false, locals: { result: result })
  end

  spawn_ids.each { |id| equip_spawned_creature(id) }
  spawn_ids.each { |id| Encounter.state.add_combatant(id) }

  # Group spawns by name for a compact "3× Goblin" display.
  grouped = spawn_ids.each_with_object({}) do |id, acc|
    a = Creatures.lookup(id)
    name = a ? a.name : "Creature ##{id}"
    acc[name] ||= 0
    acc[name] += 1
  end

  result = {
    table_id:   table_id,
    table_name: table['name'] || table_id,
    subtitle:   nil,
    rolls:      grouped.map { |name, count| { count: count, name: name, gold: 0, items: [] } }
  }

  erb :_random_encounter_roll_result, layout: false, locals: { result: result }
end
