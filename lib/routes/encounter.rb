# Encounter page + mutation endpoints.
#
# Page (DM):
#   GET  /encounter — shows the active scene of play: timekeeping,
#                     the Combat Tracker, and Chronicle notes.
#
# Mutation endpoints (DM only; JSON-in, JSON-out):
#   POST /encounter/add                — Add Combatant by Creature ID
#   POST /encounter/spawn_and_add      — Spawn from template + Add Combatant
#   POST /encounter/remove_by_creature — Remove the most recently added
#                                        Combatant whose creature_id matches
#   POST /encounter/set_pc_active      — Toggle a PC's `excluded_pcs` membership
#   POST /encounter/set_npc_active     — Toggle an NPC's roster presence
#   POST /encounter/start_combat       — Enter Combat mode
#   POST /encounter/end_combat         — Leave Combat mode
#   POST /random_encounters/roll/:id   — Roll a Random Encounter and add the
#                                        spawned Creatures to the roster
#
# Mutation endpoints return `{ ok: true, ... }` on success,
# `{ ok: false, error: "..." }` on failure.

get '/encounter' do
  @store      = Chronicle.store
  @timestamp  = @store.timestamp
  @encounter_state = Encounter.state
  reconcile_player_combatants!
  @combat_active   = @encounter_state.combat_active?

  @active_entries = @store.list_entries(active_only: true).sort_by { |e| e['scene_position'] || 9999 }

  @interest_entries = @store.list_entries(entry_type: 'creature', active_only: true)
                            .sort_by { |e| [e['chapter'] || 0, e['notes_position'] || 9999] }

  @chapters       = @store.list_chapters
  @current_chapter = @store.current_chapter
  @player_creatures = player_creatures

  acting_id = @encounter_state.acting_combatant_id
  @round_label = @encounter_state.round_label
  rows = @encounter_state.combatants.map { |c| build_tracker_row(c, acting_id) }
  @tracker_rows = rows.sort_by do |r|
    [r[:initiative].to_s.empty? ? 1 : 0, invert_init(r[:initiative].to_s), r[:combatant_id]]
  end

  @acting_row  = @tracker_rows.find { |r| r[:acting] }

  @acting_dead = @acting_row ? @encounter_state.creature_dead?(@acting_row[:combatant_id]) : false
  acting_combatant = @acting_row ? @encounter_state.combatant(@acting_row[:combatant_id]) : nil
  @acting_saves = acting_combatant ? start_of_turn_saves(acting_combatant) : []
  @acting_main_actions = @acting_row ? @encounter_state.main_actions_remaining(@acting_row[:combatant_id]) : nil

  @acting_sheet = nil
  if @combat_active && @acting_row
    sheet_accessor = Creatures.lookup(@acting_row[:creature_id]) rescue nil
    @acting_sheet = sheet_accessor ? CreatureSheet.build(sheet_accessor) : nil
  end

  @acting_special = @acting_row ? (@encounter_state.special_options(@acting_row[:combatant_id]) rescue []) : []

  @acting_has_spells =
    if @acting_row
      aacc = Creatures.lookup(@acting_row[:creature_id]) rescue nil
      knows = aacc ? (CreatureSheet.spells(aacc) rescue []).any? { |g| Array(g[:names]).any? } : false
      # A cast it holds is channeled from the Cast list, whoever drank or read it.
      knows || (granted_spell_items(@acting_row[:creature_id]).any? rescue false) ||
        (aimed_casts(@acting_row[:combatant_id]).any? rescue false)
    else
      false
    end

  @acting_has_items =
    @acting_row ? ((consumable_spell_items(@acting_row[:creature_id]).any? ||
                    granted_spell_items(@acting_row[:creature_id]).any?) rescue false) : false

  # One entry per active concentration Spell the Acting Combatant is
  # channelling (an auto strike like Spiritual Weapon, or a Reservoir Spell
  # like Shield of Faith). Each becomes its own Main-Action button in the turn
  # panel (see _turn_action.erb → Active Spells): all can be ended, and the
  # auto strikes (can_strike) additionally open the Attack flow, keyed by
  # spell_name. `index` is just a stable per-button DOM key.
  @acting_active_spells =
    if @acting_row
      cid = @acting_row[:combatant_id]
      entries = (active_persistent_spells(@encounter_state.combatant(cid)) rescue [])
      redirects = retargetable_spells(@encounter_state.combatant(cid)).map { |r| r[:spell_name] }
      entries.each_with_index.map do |e, i|
        # Whom the Spell is aimed at: a strike's stored target, else a protective
        # Spell's defended ally.
        aim_id = e[:target_id] || e[:defends]
        aim = aim_id && @encounter_state.combatant(aim_id)
        ch  = e[:channel]
        { index: i, spell_name: e[:spell_name].to_s, reservoir: e[:reservoir].to_i,
          mode: e[:mode].to_s,
          # A cast kept up by hand (encounter_design.md → Channel a held
          # Spell): channeled from the Cast list, by its own key.
          channel: ch,
          # Auto strike (Spiritual Weapon) → Attack; reservoir channel (Shield of
          # Faith) → Refill; a Spell that retargets (channel.retarget) or defends
          # a target (Shield of Faith / Standard Spiritual Shield) → Retarget.
          can_strike: e[:mode].to_s == 'auto', unbroken: e[:unbroken],
          can_refill: (e[:mode].to_s == 'reservoir'),
          # A cone its caster aims is aimed again from its channel (encounter_design.md → An aimed cone).
          can_aim: (aimed = aimed_spell?(e[:spell_name].to_s, ch && ch[:tier])),
          saves_text: (aimed ? cast_saves_text(cid, ch ? ch[:id] : e[:spell_name].to_s) : nil),
          can_retarget: redirects.include?(e[:spell_name].to_s),
          current_target: aim && tracker_name(aim), free_note: e[:free_note].to_s }
      end
    else
      []
    end
  @acting_has_active_spells = @acting_active_spells.any?
  # Retarget target roster (everyone else): the Retarget option's picker.
  @acting_roster =
    if @acting_row
      @encounter_state.combatants.reject { |c| c[:id] == @acting_row[:combatant_id] }
                      .map { |c| { id: c[:id], name: tracker_name(c) } }
    else
      []
    end

  @inspirations = @encounter_state.combatants.flat_map do |c|
    Array(c[:concentration]).select { |e| e[:mode] == 'reservoir' && e[:reservoir].to_i.positive? }
                            .map { |e| { combatant_id: c[:id], name: tracker_name(c),
                                         spell_name: e[:spell_name], reservoir: e[:reservoir] } }
  end

  view_map_id = params[:map].to_s.empty? ? nil : params[:map].to_i
  @atlas_snapshot  = atlas_map_snapshot(:dm, map_id: view_map_id)
  @atlas_maps      = Atlas.state.list_maps(include_archived: true)
  @atlas_active_id = Atlas.state.active_map_id
  @atlas_placeable = atlas_placeable_combatants
  @atlas_terrain   = atlas_terrain_palette

  # The DM may privately override the Phase for their own view (see
  # effective_encounter_phase).
  @phase             = effective_encounter_phase
  @party_phase       = @encounter_state.phase
  @dm_phase_override = dm_phase_override

  @post_combat_rows = @phase == :looting ? post_combat_rows : []

  if @phase == :looting
    @loot_pile         = loot_pile_view(combat_pile_owner)
    @loot_give_options = combat_creature_options
  else
    @loot_pile = nil
  end

  if @phase != :combat
    @conditions_catalog = Conditions::Catalog.shared
    @downtime_cards     = downtime_cards
    @relief_groups      = affliction_relief_groups
  else
    @downtime_cards = []
    @relief_groups  = []
  end

  erb :encounter
end

helpers do
  # Start Combat (encounter_design.md → Rolling Initiative): every Initiative
  # is rolled now, fudged to the DM's +places+, and held back. Players with a
  # tablet roll their own; the rest are shown once they all have.
  def begin_combat!(places = {})
    reconcile_player_combatants!
    es = encounter_state
    es.set_phase(:combat)
    es.start_combat
    es.seed_initiative(places)
    finish_initiative! if tablet_rollers.empty?
  end

  # { Combat ID => place } from the fudge form's place_<id> fields.
  def fudge_places(source)
    source.to_h.each_with_object({}) do |(k, v), h|
      m = k.to_s.match(/\Aplace_(\d+)\z/) or next
      h[m[1].to_i] = v.to_i if v.to_i.positive?
    end
  end

  # The Combatants whose Initiative a tablet rolls and has not yet.
  def tablet_rollers
    es = encounter_state
    es.combatants.select { |c| es.initiative_pending_for?(c[:id]) && claimed_combatant?(c[:id]) }
  end

  # Who the first turn waits on: the Characters still to roll on a tablet.
  def initiative_waiting_names
    names = flow_names
    tablet_rollers.map { |c| names[c[:id]].to_s }
  end

  # Show every held-back Initiative. The first turn waits for the DM's
  # Start Combat (start_first_turn!), so everyone sees the rolls first.
  def finish_initiative!
    encounter_state.reveal_initiative
  end

  # The DM's Start Combat once the rolls are up: hand the first turn over.
  def start_first_turn!
    es = encounter_state
    es.reveal_initiative
    es.close_initiative!
    return if es.acting_combatant_id
    first = es.acting_combatants.first
    es.set_acting_combatant(first[:id]) if first
    auto_start_turn!
  end

  # A tablet rolled: once no tablet is left to roll, the rest are shown.
  def initiative_rolled!(ids)
    shown = encounter_state.reveal_initiative(ids)
    finish_initiative! if tablet_rollers.empty?
    shown
  end

  # Whether casting +name+ takes a Main Action (not Bonus / Free / Reaction).
  # A per-Tier name ("Standard Spiritual Shield") falls back to its base Spell.
  def main_action_spell?(name)
    return true if name.to_s.empty?
    act = (Abilities.resolve_activation(name) rescue nil)
    act ||= (Abilities.resolve_activation(spell_base_axis(name).first) rescue nil)
    !(act && %w[bonus free reaction].include?(act[:alias].to_s))
  end

  def encounter_state
    Encounter.state
  end

  def target_status_suffix(combatant_id, creature_id)
    parts = []
    parts << 'dying' if (encounter_state.creature_dying?(combatant_id) rescue false)
    names = (Conditions.store.instance_for(creature_id).active_effect_names rescue [])
    parts << 'paralyzed' if names.include?('paralyzed')
    parts.empty? ? '' : " (#{parts.join(', ')})"
  end

  # +attack+: `{ roll_ids:, creature_id: }` when picking the target of an attack
  # roll — each option then sets those Rolls' reroll from Conditions.
  def target_options(combatants, roll_id:, self_id: nil, attack: nil)
    descs = combatants.map do |c|
      tacc = Creatures.lookup(c[:creature_id]) rescue nil
      base = tracker_name(c)
      self_tag = (c[:id] == self_id) ? ' (self)' : ''
      { id: c[:id],
        creature_id: c[:creature_id],
        name: base + self_tag,
        display_name: base + target_status_suffix(c[:id], c[:creature_id]) + self_tag,
        category: (creature_is_pc?(c[:creature_id]) ? 'pc' : (((tacc&.group rescue nil) == 'npc') ? 'npc' : 'enemy')),
        dying: (encounter_state.creature_dying?(c[:id]) rescue false) }
    end
    order_targets_by_category(descs).map do |t|
      patch = { set_name: [{ id: roll_id, creature_name: t[:name] }] }
      if attack
        patch[:set_condition_reroll] =
          attack[:roll_ids].map { |rid| condition_reroll_patch(rid, attack[:creature_id], t[:creature_id]) }
      end
      { value: t[:id], key: t[:id], label: t[:display_name], dying: t[:dying], group: t[:category], patch: patch }
    end
  end

  # The reroll Conditions lay on an attack roll (encounter_design.md → Rerolls
  # from Conditions): the attacker's own (blind) and its target's
  # (concealment). Every Success outranks every Ace.
  # → { scope: 'successes' | 'criticals', label: } or nil.
  def attack_condition_reroll(attacker_creature_id, target_creature_id = nil)
    found = (Conditions.store.instance_for(attacker_creature_id).rerolls('attack_checks') rescue [])
    found = Feats.ease_rerolls((Creatures.lookup(attacker_creature_id) rescue nil), found)
    if target_creature_id
      found += (Conditions.store.instance_for(target_creature_id).rerolls('attacks_against') rescue [])
    end
    return nil if found.empty?
    scope = found.any? { |r| r[:scope] == 'successes' } ? 'successes' : 'criticals'
    { scope: scope,
      label: found.select { |r| r[:scope] == scope }.map { |r| condition_label(r[:name]) }.uniq.join(', ') }
  end

  # The Bonuses and Penalties a target's Conditions lay on an attack roll made
  # against it (+kind+: melee or ranged), each named after its Condition.
  def attacks_against_modifiers(combatant_id, kind)
    (encounter_state.modifiers_against(combatant_id, kind) rescue []).map do |type, amount, name|
      [type, amount, condition_label(name).downcase]
    end + named_shield_modifiers(combatant_id)
  end

  # Mirror Shield: the penalty on attacks made against its bearer.
  def named_shield_modifiers(combatant_id)
    c = encounter_state.combatant(combatant_id) or return []
    name, amount = Equipment::NamedItems.equipped(c[:creature_id], 'attacked_penalty')
    amount ? [['Circumstance', amount.to_i, name]] : []
  end

  def condition_reroll_patch(roll_id, attacker_creature_id, target_creature_id = nil)
    rr = attack_condition_reroll(attacker_creature_id, target_creature_id)
    rr ? rr.merge(id: roll_id) : { id: roll_id, clear: true }
  end

  def order_targets_by_category(targets)
    cat = { 'pc' => 0, 'npc' => 1, 'enemy' => 2 }
    targets.each_with_index.sort_by { |t, i| [cat.fetch(t[:category], 3), i] }.map(&:first)
  end

  def order_targets_by_distance(attacker, enemy_targets)
    map_id = (Atlas.state.active_map_id rescue nil) or return enemy_targets
    pos = lambda do |creature_id|
      tok = (Atlas.state.list_tokens(map_id: map_id, creature_id: creature_id).first rescue nil)
      tok && [tok[:x].to_f, tok[:y].to_f]
    end
    apos = pos.call(attacker[:creature_id]) or return enemy_targets
    enemy_targets.each_with_index.sort_by do |t, i|
      tpos = pos.call(t[:creature_id])
      [tpos ? Math.hypot(tpos[0] - apos[0], tpos[1] - apos[1]) : Float::INFINITY, i]
    end.map(&:first)
  end

  def reconcile_player_combatants!
    pc_ids = Creatures.player_controlled.map { |pc| pc[:id] }
    encounter_state.reconcile_pcs(pc_ids)
  end

  def require_dm!
    halt 403, { 'Content-Type' => 'application/json' }, JSON.generate(ok: false, error: 'DM only') unless dm?
  end

  def encounter_response(payload)
    [200, { 'Content-Type' => 'application/json' }, JSON.generate(payload)]
  end

  def encounter_error(status, msg)
    [status, { 'Content-Type' => 'application/json' }, JSON.generate(ok: false, error: msg)]
  end

  # A [status, result] pair, as a response.
  def encounter_reply(pair)
    [pair[0], { 'Content-Type' => 'application/json' }, JSON.generate(pair[1])]
  end

  # True when the viewing device's assigned Character has the See Injury
  # ability — the cleric exception that lets a player see non-PC HP numbers
  # and Magic Toxicity on the app's Initiative tab. False for an unassigned
  # device or a Character without the ability.
  def viewer_sees_injury?
    cid = assigned_character_id
    return false unless cid
    acc = (Creatures.lookup(cid) rescue nil)
    !!(acc && acc.has_ability('see_injury'))
  end

  def build_tracker_row(combatant, acting_id)
    creature = Creatures.lookup(combatant[:creature_id]) rescue nil
    name = if !combatant[:name].to_s.empty?
             combatant[:name]
           elsif creature
             creature.name
           else
             "Creature ##{combatant[:creature_id]}"
           end

    init = combatant[:initiative_string].to_s
    row = {
      combatant_id: combatant[:id],
      creature_id:  combatant[:creature_id],
      name:         name,
      initiative:   init.empty? ? nil : init,
      combat_pool:  nil,
      acting:       (combatant[:id] == acting_id),
      can_act:      true,
      hp:           nil, mana: nil, toxicity: nil,
      badges:       [],
      is_pc:        false,
      tier:         nil,
      hidden:       combatant[:hidden] == true
    }
    return row unless creature

    # Only the party's own Player Characters show full vitals to players;
    # every other Combatant — enemy or NPC alike — has its vitals hidden from
    # them (see Encounter::Visibility). This mirrors the rest of the app,
    # where players only ever see Player Characters (e.g. downtime cards).
    row[:is_pc] = Array(creature.tags).include?('player_character')

    pool_max = (encounter_state.get_combat_pool(combatant[:id]) rescue nil)
    if pool_max
      row[:combat_pool] = { remaining: [pool_max - combatant[:combat_pool_spent], 0].max, max: pool_max }
    end

    inst  = Conditions.store.instance_for(combatant[:creature_id])
    state = inst.state

    max_hp = (creature.max_hit_points rescue nil)
    if max_hp
      dmg = state.hp_damage
      row[:hp] = {
        max:      max_hp,
        minor:    dmg[:minor] || 0,
        moderate: dmg[:moderate] || 0,
        major:    dmg[:major] || 0,
        current:  max_hp - dmg.values.sum
      }
    end

    max_mana = (creature.max_mana rescue nil)
    row[:mana] = { remaining: [max_mana - state.mana_spent, 0].max, max: max_mana } if max_mana

    cha = (creature.attribute_value(inst.catalog.toxicity_threshold_attribute) rescue nil)
    tier = (creature.tier rescue nil)
    row[:tier] = tier
    if cha && tier
      row[:toxicity] = { value: state.magic_toxicity, threshold: inst.toxicity_threshold(cha, tier) }
    end

    badges = []
    # `clear` is what the DM's × sends to *Clear Counter*.
    badges << { kind: 'shock', label: "#{state.shock} Shock", clear: { kind: 'shock' } } if state.shock.positive?
    if state.acid_counter.positive?
      badges << { kind: 'pain', label: "#{state.acid_counter} Pain", clear: { kind: 'pain' } }
    end
    inst.affliction_badges.each do |a|
      badges << { kind: a[:category], label: "#{a[:name].to_s.capitalize}: #{a[:potency]}",
                  clear: { kind: 'affliction', name: a[:name].to_s } }
    end
    # Active concentration Spells (Shield of Faith's Reservoir, an auto-channel
    # Spiritual Weapon, …) belong in the Conditions column. A Spell that also
    # flags a same-named Active Effect (Spiritual Weapon's `spiritual_weapon`
    # marker) would double up, so drop that Effect badge in favour of the
    # concentration badge below.
    conc_entries = active_persistent_spells(combatant)
    norm = ->(s) { s.to_s.downcase.gsub(/[^a-z0-9]+/, '') }
    conc_keys = conc_entries.map { |e| norm.call(e[:spell_name]) }
    casts = encounter_state.casting(combatant[:id])
    inst.active_conditions.each do |cond|
      next if conc_keys.include?(norm.call(cond[:name]))
      # A Long Cast's own badges, below, stand for the Condition it lays.
      next if casts.any? && cond[:name] == Encounter::State::CASTING_CONDITION
      badges << condition_badge(cond)
    end
    # An attribute at zero (conditions_design.md → Attributes at zero): it
    # lifts as the attribute mends, so it has no ×.
    inst.zero_effects(creature_attribute_scores(creature)).each do |z|
      badges << { kind: 'effect', label: CreatureSheet.zero_effect_label(z) }
    end
    conc_entries.each do |e|
      # A cast kept up by hand reads by its Tier's name, and whom its channel is on.
      if (ch = e[:channel])
        badges << { kind: 'conc', label: [ch[:name], ch[:on]].compact.join(' → ') }
        next
      end
      label = e[:spell_name].to_s
      # Show whom the Spell is aimed at: a strike Spell (Spiritual Weapon) at
      # its stored target; a protective Spell (Shield of Faith / Standard
      # Shield) at the defended ally (e.g. "Shield of Faith → Olga").
      aim_id = e[:target_id] || e[:defends]
      if aim_id && (aim = encounter_state.combatant(aim_id))
        label += " → #{tracker_name(aim)}"
      end
      # Reservoir Spells show their remaining dice; an auto strike / a Reservoir-
      # less shield just show the Spell (their block dice come from elsewhere).
      label += ": #{e[:reservoir]}" if e[:mode] == 'reservoir'
      label += e[:free_note].to_s
      badges << { kind: 'conc', label: label }
    end
    # A Long Cast in progress; its × stops it (encounter_design.md → While casting).
    casts.each do |e|
      badges << { kind: 'conc', label: (e[:ready] ? "#{e[:spell_name]}: ready" : "Casting #{e[:spell_name]}"),
                  clear: { kind: 'casting', name: e[:spell_name].to_s } }
    end
    badges << { kind: 'luck', label: "Luck: #{combatant[:luck_points]}" } if combatant[:luck_points].to_i.positive?
    badges << { kind: 'luck', label: "Luck on own attacks: #{combatant[:item_luck]}" } if combatant[:item_luck].to_i.positive?
    # Ammunition or a thrown weapon drawn and held ready (encounter_design.md → Draw).
    (held = ready_draw_label(combatant)) && badges << { kind: 'ready', label: "#{held} ready" }
    if (state.hp_damage[:major] || 0).positive?
      badges << { kind: 'major', label: "Major: #{state.hp_damage[:major]}", clear: { kind: 'major' } }
    end
    row[:badges] = badges

    if max_hp
      row[:can_act] = inst.can_act?(
        max_hit_points: max_hp,
        attribute_scores: creature_attribute_scores(creature),
        toxicity_threshold: (row.dig(:toxicity, :threshold) || 0)
      )
    end

    # Partial-round skip (encounter_initiative_stub.md): on a Time Tick, only
    # Combatants scheduled for that tick act (higher Tiers act on more ticks);
    # the rest sit this "half turn" out. Flag them so the Tracker greys them
    # and marks "(skip)". Only meaningful once Combat has started.
    tick = encounter_state.time_tick
    row[:skipped] = !!(encounter_state.combat_active? && tick &&
                       !Array(combatant[:time_tick_schedule]).include?(tick))

    row
  end

  BREAK_FREE_SKILLS = %w[athletics acrobatics].freeze

  # The check of a Break Free (encounter_design.md → Break Free): the better
  # of Athletics and Acrobatics, at its Dice Cap, with the Creature's own
  # Condition Modifiers on that check (held's penalty to Strength checks
  # among them). Better: the higher bonus, then Prowess, then Athletics.
  def break_free_roll(combatant)
    acc = (Creatures.lookup(combatant[:creature_id]) rescue nil) or return nil
    held = encounter_state.break_free_condition(combatant[:id]) || {}
    return escape_save_roll(combatant, acc, held[:save].to_s, held.dig(:escape, 'descriptors')) if held[:save]
    check = held[:check]
    return break_free_attribute_roll(combatant, acc, check.to_s) if check
    rolls = BREAK_FREE_SKILLS.filter_map.with_index do |skill, i|
      roll = CreatureSheet.skill_roll(acc, skill) or next
      attr = Proficiencies.attribute_for(skill).to_s
      mods = %W[ability_checks #{attr}_checks #{attr}_skill_checks].flat_map do |key|
        CreatureModifiers.check_modifiers(acc, key)
      end
      bpl = roll[:bonus_penalty_list] + mods
      tn  = DiceResolution.compute_target_number(bpl)
      [[tn[:starting_value].to_i - tn[:tn].to_i, roll[:prowess].to_i, -i],
       roll.merge(id: 'break_free', side: 'supporting', creature_name: tracker_name(combatant), bonus_penalty_list: bpl,
                  tn: tn[:tn], starting_value: tn[:starting_value], speed: 0, excluded: false, skill: skill)]
    end
    rolls.max_by(&:first)&.last
  end

  # A Condition broken by an attribute alone (partially_frozen: a pure
  # Strength check): that attribute, no skill ranks, with the Creature's own
  # Condition Modifiers on it.
  def break_free_attribute_roll(combatant, acc, attr)
    contrib = Proficiencies::Compute.attribute_contribution(acc.attribute_value(attr))
    dice, bonus = DiceResolution.translate_prowess(contrib)
    bpl = (bonus.zero? ? [] : [['Competency', bonus]]) +
          %W[ability_checks #{attr}_checks].flat_map { |key| CreatureModifiers.check_modifiers(acc, key) }
    tn  = DiceResolution.compute_target_number(bpl)
    cfg = DiceResolution.config
    { id: 'break_free', side: 'supporting', creature_name: tracker_name(combatant),
      roll_name: "#{attr.capitalize} check", ranks: 0, prowess: contrib,
      dice_count: dice, die_size: cfg.die_size, tn: tn[:tn], starting_value: tn[:starting_value],
      base_tn: cfg.base_target_number, bonus_penalty_list: bpl, speed: 0, excluded: false, skill: attr,
      fumble_threshold: cfg.default_fumble_threshold }
  rescue StandardError
    nil
  end

# Save Again (encounter_design.md → Break Free → Save Again): the Saving
# Throw at its Dice Cap, with the Creature's own save Modifiers.
def escape_save_roll(combatant, acc, attr, descriptors = nil)
  ri   = roll_inputs_for(acc, "#{attr}_save", attribute_override: attr.to_sym)
  bpl  = [ri[:competency_modifier]].compact + CreatureModifiers.save_modifiers(acc, attr, descriptors: descriptors)
  tn   = DiceResolution.compute_target_number(bpl)
  cfg  = DiceResolution.config
  { id: 'break_free', side: 'supporting', creature_name: tracker_name(combatant),
    roll_name: "#{SAVE_ATTRIBUTES[attr] || attr.capitalize} save", ranks: 0,
    dice_count: ri[:dice_cap].to_i, die_size: cfg.die_size, tn: tn[:tn], starting_value: tn[:starting_value],
    base_tn: cfg.base_target_number, bonus_penalty_list: bpl, speed: 0, excluded: false, skill: "#{attr}_save",
    fumble_threshold: cfg.default_fumble_threshold }
rescue StandardError
  nil
end

# What a Break Free needs, and what it is called: a Save Again is a save.
def break_free_needs(held)
  held[:save] ? DiceResolution.config.default_success_threshold : Encounter::Config.break_free_successes
end

def break_free_label(held)
  "#{held[:save] ? 'Save Again' : 'Break Free'} (#{condition_label(held[:name])})"
end

  # The dice a Break Free may be rolled with (encounter_design.md → Break
  # Free): the Main Action Minimum up to the Athletics Dice Cap.
  # [{ dice:, pool_cost:, affordable: }]
  def break_free_dice(cap, pool, save: false)
    return (cap.positive? ? [{ dice: cap, pool_cost: 0, affordable: true }] : []) if save
    min = Encounter::Config.main_action_minimum
    counts = cap >= min ? (min..cap).to_a : (cap.positive? ? [cap] : [])
    counts.map do |n|
      cost = encounter_state.break_free_cost(n)
      { dice: n, pool_cost: cost, affordable: cost <= pool }
    end
  end

  # The Break Free builder (turn_action_stub.md → Break Free): how many dice,
  # any Luck spent on the check, then the Athletics Roll. Nil for a Combatant
  # with nothing to break free of.
  def break_free_builder_blob(combatant)
    held = encounter_state.break_free_condition(combatant[:id]) or return nil
    roll = break_free_roll(combatant) or return nil
    pool = (encounter_state.combat_pool_remaining(combatant[:id]) rescue 0).to_i
    counts = break_free_dice(roll[:dice_count].to_i, pool, save: !!held[:save])
    opt = lambda do |c, label|
      { value: c[:dice], key: 'dice', group: 'dice', label: label, summary: "#{c[:dice]} dice",
        disabled: !c[:affordable], patch: { set_dice: [{ id: 'break_free', count: c[:dice] }] } }
    end
    best = counts.select { |c| c[:affordable] }.last || counts.last
    steps = [{ key: 'dice', label: 'Dice', options: counts.map { |c| opt.call(c, c[:dice].to_s) },
               header_options: (best ? [opt.call(best, held[:check] || held[:save] ? roll[:roll_name] : 'Athletics')] : []) }]
    steps.concat(luck_steps(actor_id: combatant[:id],
                            targets: [{ roll_id: 'break_free', label: tracker_name(combatant) }]))
    { title: "#{tracker_name(combatant)} #{held[:save] ? 'saves again' : 'breaks free'}", stub_id: "break-free-#{combatant[:id]}",
      rolls: [roll.merge(dice_count: (best || { dice: 0 })[:dice])], steps: steps,
      break_free: { condition: held[:name], leaves: held[:leaves], needs: break_free_needs(held), save: !!held[:save],
                    minimum: held[:save] ? 0 : Encounter::Config.main_action_minimum, dice_cap: roll[:dice_count].to_i } }
  end

  # Conditions the engine lays itself each turn from the Creature's own
  # Abilities: the DM neither adds nor removes them by hand.
  def engine_stamped_condition?(name)
    %w[regenerating].include?(name.to_s)
  end

  def condition_label(name)
    name.to_s.split(/[_\s]+/).map(&:capitalize).join(' ')
  end

  # A Condition's tracker badge: its name, Burning's N, and the turns left
  # when it is timed in turns. `condition` is what the DM's × removes.
  def condition_badge(cond)
    label = condition_label(cond[:name])
    label += " #{cond[:burning]}" if cond[:burning].to_i.positive?
    turns = cond[:turns_left]
    label += " (#{turns} #{turns == 1 ? 'turn' : 'turns'})" if turns
    badge = { kind: 'effect', label: label }
    badge[:condition] = cond[:name] unless engine_stamped_condition?(cond[:name])
    badge
  end

  # The Conditions the DM can lay from the Combat Tracker: [name, label].
  def condition_options
    Conditions.store.catalog.condition_names.keys
              .reject { |n| engine_stamped_condition?(n) }
              .sort.map { |n| [n, condition_label(n)] }
  rescue StandardError
    []
  end

  def creature_attribute_scores(creature)
    return creature.scored_attributes if creature.respond_to?(:scored_attributes)
    %i[str dex con int wis cha].each_with_object({}) do |a, h|
      h[a] = (creature.attribute_value(a) rescue 0)
    end
  end

  def invert_init(str)
    str.bytes.map { |b| (255 - b).chr }.join
  end

  def start_of_turn_saves(combatant)
    return [] unless combatant
    inst  = Conditions.store.instance_for(combatant[:creature_id])
    return [] unless encounter_state.current_abs_round

    acc     = Creatures.lookup(combatant[:creature_id]) rescue nil
    divisor = inst.catalog.potency_divisor
    die     = DiceResolution.config.die_size
    tier    = (acc&.tier rescue 0) || 0
    cname   = tracker_name(combatant)

    encounter_state.pending_afflictions(combatant[:id]).filter_map do |name|
      rule = (inst.catalog.affliction(name) rescue nil)
      next nil unless rule && rule['effect']
      entry   = inst.state.afflictions[name] || {}
      potency = entry[:potency].to_i
      attr    = (rule['save'] || 'con').to_s

      ri  = roll_inputs_for(acc, "#{attr}_save", attribute_override: attr.to_sym)
      save_mods = []
      save_mods << ri[:competency_modifier] if ri[:competency_modifier]
      if acc
        category = (rule['category'] || 'other').to_s
        CreatureModifiers.save_modifiers(acc, attr, descriptors: [category]).each { |pair| save_mods << pair }
      end

      {
        creature:   { id: combatant[:creature_id], name: cname, tier: tier },
        affliction: { name: name, rule: rule, potency: potency,
                      inflicter_tier: entry[:inflicting_tier].to_i },
        save_dice: ri[:dice_cap].to_i, save_modifiers: save_mods, die_size: die,
        potency_divisor: divisor,
        reroll_sources: nil, mass_reroll_sources: nil, nudge_sources: nil,
        stub_id: "sot-#{combatant[:id]}-#{name}",
        resolve: { url: '/encounter/resolve_affliction',
                   combatant_id: combatant[:id], affliction: name }
      }
    end
  end

  # The Free Saves due (encounter_design.md → Saves at the start of a turn),
  # shaped as #start_of_turn_saves shapes an Affliction's, with no Potency.
  def free_turn_saves(combatant)
    saves = encounter_state.free_saves_due(combatant[:id])
    return [] if saves.empty?
    acc  = Creatures.lookup(combatant[:creature_id]) rescue nil
    tier = (acc&.tier rescue 0) || 0
    saves.map do |f|
      ri   = roll_inputs_for(acc, "#{f[:attribute]}_save", attribute_override: f[:attribute].to_sym)
      mods = [ri[:competency_modifier]].compact
      mods += CreatureModifiers.save_modifiers(acc, f[:attribute], descriptors: f[:descriptors]) if acc
      { creature: { id: combatant[:creature_id], name: tracker_name(combatant), tier: tier },
        # A Condition laid before casts noted their caster's Tier saves as against an equal.
        affliction: { name: f[:key], potency: 0, inflicter_tier: (f[:caster_tier] || tier).to_i },
        free: f, save_dice: ri[:dice_cap].to_i, save_modifiers: mods, die_size: DiceResolution.config.die_size,
        potency_divisor: 0 }
    end
  end

  # Every save rolled before the Combatant's turn starts.
  def turn_saves_due(combatant)
    combatant ? start_of_turn_saves(combatant) + free_turn_saves(combatant) : []
  end

  def downtime_cards
    rows = encounter_state.combatants.filter_map do |c|
      acc = Creatures.lookup(c[:creature_id]) rescue nil
      next nil unless acc
      is_pc  = Array(acc.tags).include?('player_character')
      is_npc = !is_pc && ((acc.group rescue nil).to_s == 'npc')
      # Enemies get no card.
      next nil unless is_pc || is_npc
      { is_pc: is_pc, card: downtime_card_data(c[:creature_id], acc) }
    end
    # PCs first (in roster order), then the NPC allies.
    rows.partition { |r| r[:is_pc] }.flatten.map { |r| r[:card] }
  end

  # The `_conditions_pc_card` locals for one Creature, read from the live
  # Creatures / Conditions / Equipment domains.
  def downtime_card_data(creature_id, acc)
    inst  = Conditions.store.instance_for(creature_id)
    race  = (acc.race || '').to_s.split('_').map(&:capitalize).join(' ')
    klass = acc.class_summary
               .map { |k, lvl| "#{k.to_s.split('_').map(&:capitalize).join(' ')} #{lvl}" }
               .join(' / ')
    {
      id:          creature_id,
      name:        acc.name,
      race:        race,
      klass:       klass,
      tier:        acc.tier,
      max_hp:      (acc.max_hit_points rescue 0),
      mana_max:    (acc.max_mana rescue 0),
      charisma:    (acc.attribute_value(Conditions::Catalog.shared.toxicity_threshold_attribute) rescue 0),
      consumables: downtime_consumables(creature_id),
      state:       inst.state
    }
  end

  def downtime_consumables(creature_id)
    cat  = Equipment.catalog
    inst = Equipment.instance
    inst.get_inventory("creature:#{creature_id}").filter_map do |stack|
      next nil unless cat.category_of(stack.item_type) == 'Consumable'
      next nil unless healing_consumable?(stack, cat)
      { name:     (CreatureSheet.item_display_name(stack, cat) rescue Equipment::DisplayName.call(stack, cat)),
        tier:     stack.tier,
        quantity: stack.quantity }
    end
  rescue StandardError
    []
  end

  HEAL_DAMAGE_KEYS = %w[minor_damage moderate_damage major_damage].freeze
  def healing_consumable?(stack, cat)
    defn  = cat.definition_of(stack.item_type) || {}
    spell = (stack.respond_to?(:stored_spell) ? stack.stored_spell : nil) || defn['spell']
    return false unless spell
    resolved = Abilities.resolve_spell(spell, tier: stack.tier) rescue nil
    return false unless resolved
    effects = resolved[:effects] || resolved['effects'] || []
    effects.any? do |e|
      e = e.transform_keys(&:to_s)
      e.key?('temp_hp') || HEAL_DAMAGE_KEYS.any? { |k| (v = e[k]) && v.to_i < 0 }
    end
  rescue StandardError
    false
  end

  def expiring_effects_for(combatant)
    return [] unless combatant
    inst  = Conditions.store.instance_for(combatant[:creature_id])
    round = encounter_state.current_abs_round
    return [] unless round
    st  = inst.state
    out = []

    st.effects.each do |e|
      next unless e[:ends_on_round] && e[:ends_on_round] <= round
      out << { label: effect_label(e), ends_on_round: e[:ends_on_round] }
    end

    thp = st.temporary_hit_points
    if thp && thp[:ends_on_round] && thp[:ends_on_round] <= round
      out << { label: "Temporary HP (#{thp[:amount]})", ends_on_round: thp[:ends_on_round] }
    end

    st.named_effect_mechanics.each do |m|
      next unless m[:ends_on_round] && m[:ends_on_round] <= round
      name = (m[:effect_name] || m[:kind]).to_s
      out << { label: name.split(/[_:]/).map(&:capitalize).join(' '), ends_on_round: m[:ends_on_round] }
    end

    out
  end

  def effect_label(e)
    meta = e[:metadata] || {}
    name = meta['name'] || meta[:name]
    return name.to_s unless name.to_s.empty?
    base = e[:source_id].to_s.split(/[_:]/).first.to_s
    base = 'Effect' if base.empty?
    amt  = e[:amount]
    if amt.is_a?(Integer)
      "#{base.capitalize} (#{e[:bonus_type]} #{amt >= 0 ? '+' : ''}#{amt})"
    else
      "#{base.capitalize} (#{e[:bonus_type]})"
    end
  end

  def tracker_name(combatant)
    return combatant[:name] unless combatant[:name].to_s.empty?
    creature = Creatures.lookup(combatant[:creature_id]) rescue nil
    creature ? creature.name : "Creature ##{combatant[:creature_id]}"
  end

  def equipment_owner(creature_id) = "creature:#{creature_id}"

  def equipped_weapons(creature_id)
    cat = Equipment.catalog
    inv = (Equipment.instance.inventory_in_effect(equipment_owner(creature_id)) rescue [])
    # A carried weapon is sheathed until drawn; natural ones and Unarmed never are.
    rows = inv.select { |s| s.equipped && (it = cat.item_type(s.item_type)) && it[:category] == 'Weapon' }
              .map do |s|
                row = weapon_row(Equipment::Details.weapon_details(s, cat), s.item_type)
                row[:natural] ? row : row.merge(sheathed: !s.drawn, stack_ref: s.to_h)
              end
    # Race / Class Natural Attacks (e.g. a beast's Bite) — granted weapons
    acc = Creatures.lookup(creature_id) rescue nil
    natural = (acc ? CreatureSheet.granted_natural_weapons(acc) : []).map do |name|
      weapon_row(Equipment::Details.weapon_details(Equipment::Stack.from_catalog(name, cat), cat), name)
    end
    rows += named_ammunition_rows(rows, inv)
    rows += thrown_consumables(inv, cat)
    # Everyone can attack Unarmed (Speed 0) — always offered, never carried.
    rows + natural + [weapon_row(Equipment::Details.weapon_details(Equipment::Stack.normalize('item' => 'Unarmed'), cat), 'Unarmed')]
  end

  # Each carried stack of named ammunition is a choice of its own with every
  # weapon that fires it, used up by the attack (equipment_design.md → Named Items).
  def named_ammunition_rows(rows, inv)
    bows = rows.select { |w| w[:ammo_type] }
    return [] if bows.empty?
    inv.select { |s| s.quantity.to_i.positive? && !s.name_override.to_s.empty? }.flat_map do |s|
      fx = Equipment::NamedItems.effects_of(s)
      next [] if fx.empty? || s.tier.zero? # suppressed magic is a mundane Arrow
      bows.select { |w| w[:ammo_type] == s.item_type }.map do |w|
        name = s.name_override.to_s
        w.merge(item_type: "#{w[:item_type]} with #{name}", base_type: w[:item_type], ammo_name: name,
                display_name: "#{w[:display_name]} with #{name}", enhancement: [w[:enhancement].to_i, s.tier.to_i].max,
                affliction: fx['affliction'] || w[:affliction], ignores_tier: !!fx['ignores_tier'],
                critical_modifier: fx['critical_modifier'],
                draw: w[:draw] && { key: "ammo:#{name}", label: name, thrown: false })
      end
    end
  end

  # One piece of the named ammunition an attack was made with.
  def use_up_ammunition!(creature_id, weapon_type)
    w = equipped_weapons(creature_id).find { |x| x[:item_type] == weapon_type.to_s && x[:ammo_name] } or return
    owner = equipment_owner(creature_id)
    ref = Equipment.instance.get_inventory(owner).index { |s| s.name_override.to_s == w[:ammo_name] && s.quantity.to_i.positive? } or return
    Equipment.instance.remove_item(owner, ref, quantity: 1)
    Equipment.instance.cleanup(owner)
  end

  # Carried Consumables thrown as weapons (Alchemist's fire, Acid jar): one
  # row per kind, used up by the attack (equipment_config.yaml → `thrown`).
  def thrown_consumables(inv, cat)
    inv.select { |s| s.quantity.to_i.positive? && cat.category_of(s.item_type) == 'Consumable' && (cat.definition_of(s.item_type) || {})['thrown'] }
       .uniq(&:item_type)
       .map { |s| weapon_row(Equipment::Details.weapon_details(s, cat), s.item_type, ranged: true).merge(consumable: true) }
  end

  def thrown_consumable?(creature_id, item_type)
    cat = Equipment.catalog
    cat.category_of(item_type.to_s) == 'Consumable' && !!(cat.definition_of(item_type.to_s) || {})['thrown']
  rescue StandardError
    false
  end

  # One of a thrown Consumable used up by an attack or a throw at an object.
  def use_up_thrown!(creature_id, item_type)
    owner = equipment_owner(creature_id)
    ref = Equipment.instance.get_inventory(owner).index { |s| s.item_type == item_type.to_s && s.quantity.to_i.positive? }
    return unless ref
    Equipment.instance.remove_item(owner, ref, quantity: 1)
    Equipment.instance.cleanup(owner)
  end

  def weapon_row(wd, item_type, ranged: nil)
    ranged = (wd[:definition] && wd[:definition]['category'] == 'Ranged') if ranged.nil?
    natural = !!(wd[:definition] && wd[:definition]['natural'])
    { item_type: item_type, display_name: wd[:display_name], ranged: ranged, natural: natural,
      groups: EquipmentTraining.weapon_groups(item_type, wd[:definition] || {}),
      speed: wd[:speed], damage_types: wd[:damage_types], threshold: wd[:threshold],
      bleed: wd[:bleed], damage_formula: wd[:damage_formula], affliction: wd[:affliction],
      enhancement: wd[:enhancement].to_i, enchantment: wd[:enchantment], ammo_type: (wd[:ammo_type] if ranged),
      draw: Encounter::Draw.piece(ranged: ranged, natural: natural, tags: wd[:tags], ammo_type: wd[:ammo_type],
                                  item_type: item_type, display_name: wd[:display_name]) }
  end

  # What each of a Combatant's weapons draws, once per piece (two bows share
  # their Arrows), with whether it still has to be drawn.
  def draw_pieces(combatant)
    equipped_weapons(combatant[:creature_id]).reject { |w| w[:sheathed] }.filter_map { |w| w[:draw] }.uniq { |d| d[:key] }
      .map { |d| d.merge(drawn: encounter_state.drawn?(combatant[:id], d)) }
  end

  # Draw for each sheathed weapon, and Sheathe weapons while any is drawn
  # (encounter_design.md → Sheathed and drawn weapons). Their actions are
  # config (Draw Weapon Action, Sheathe Weapons Action).
  def weapon_draw_options(combatant)
    weapons = equipped_weapons(combatant[:creature_id]).reject { |w| w[:natural] || w[:consumable] || w[:ammo_name] || w[:item_type] == 'Unarmed' }
    draw = Encounter::Config.draw_weapon_action
    out = weapons.select { |w| w[:sheathed] }.uniq { |w| w[:item_type] }.map do |w|
      { key: "draw_weapon:#{w[:item_type]}", label: "Draw #{w[:display_name]}", name: "Draw #{w[:display_name]}",
        kind: 'draw_weapon', category: draw, tier: nil, ranged: !!w[:ranged],
        icon: SpellIcons.web_path('Draw weapon') || (item_icon_web_path(w[:item_type]) rescue nil),
        detail: 'A sheathed weapon cannot attack.', dice: [], pool_cost: 0, mana_cost: 0 }
    end
    held = weapons.reject { |w| w[:sheathed] }
    unless held.empty?
      out << { key: 'sheathe', label: 'Sheathe weapons', name: 'Sheathe weapons', kind: 'sheathe',
               icon: SpellIcons.web_path('Sheathe weapons'),
               category: Encounter::Config.sheathe_weapons_action, tier: nil,
               detail: "Puts away #{held.map { |w| w[:display_name] }.uniq.join(', ')}.",
               dice: [], pool_cost: 0, mana_cost: 0 }
    end
    out
  end

  # Draw the option's weapon, or sheathe them all. False when nothing changed.
  def apply_weapon_draw(combatant, opt)
    owner = equipment_owner(combatant[:creature_id])
    return Equipment.instance.sheathe_all(owner).positive? if opt[:kind] == 'sheathe'
    w = equipped_weapons(combatant[:creature_id]).find { |x| x[:sheathed] && "draw_weapon:#{x[:item_type]}" == opt[:key] }
    !!w && !Equipment.instance.set_drawn(owner, w[:stack_ref], true).equal?(Equipment::ERROR)
  end

  # Items used up by crushing them (Mirror Marble), a Main Action of
  # Main Action Minimum dice, as a Potion is (equipment_design.md → Named Items).
  def crush_options(combatant)
    cost = Encounter::Config.main_action_minimum
    pool = (encounter_state.combat_pool_remaining(combatant[:id]) rescue 0).to_i
    fighting = encounter_state.combat_active? && encounter_state.phase == :combat
    Equipment::NamedItems.carried(combatant[:creature_id]).select { |_, e| e['crush'] }.map do |s, _|
      name = s.name_override.to_s
      { key: "crush:#{name}", label: "Crush #{name}", name: "Crush #{name}", kind: 'crush', category: 'main', tier: s.tier.to_i,
        icon: (stack_icon_web_path(s) rescue nil), detail: "Costs #{cost} Combat Pool dice", description: s.description.to_s,
        dice: [], pool_cost: cost, mana_cost: 0 }.tap { |o| o[:disabled_reason] = 'not enough Combat Pool' if fighting && pool < cost }
    end
  end

  # Crush the option's Item. False when it is not carried, or cannot be paid for.
  def apply_crush(combatant, opt)
    es = encounter_state
    stack, fx = Equipment::NamedItems.carried(combatant[:creature_id]).find { |s, e| e['crush'] && "crush:#{s.name_override}" == opt[:key] }
    return false if stack.nil? || opt[:disabled_reason]
    owner = equipment_owner(combatant[:creature_id])
    ref = Equipment.instance.get_inventory(owner).index { |s| s.name_override == stack.name_override && s.quantity.to_i.positive? }
    return false if ref.nil?
    if es.combat_active? && es.phase == :combat
      return false if es.spend_combat_pool(combatant[:id], opt[:pool_cost]).nil?
      es.spend_main_action(combatant[:id])
      es.end_weapon_attacks_only(combatant[:id])
    end
    es.add_condition(combatant[:id], fx.dig('crush', 'condition'), turns: fx.dig('crush', 'turns'), source: "item:#{stack.name_override}")
    Conditions.store.persist!
    Equipment.instance.remove_item(owner, ref, quantity: 1)
    Equipment.instance.cleanup(owner)
    true
  end

  # "Arrow" for the piece a Combatant holds ready, or nil.
  def ready_draw_label(combatant)
    key = encounter_state.ready_draw(combatant[:id]) or return nil
    held = equipped_weapons(combatant[:creature_id]).filter_map { |w| w[:draw] }.find { |d| d[:key] == key }
    held ? held[:label] : Encounter::Draw.label_of(key)
  end

  def equipped_melee_weapons(creature_id)
    equipped_weapons(creature_id).reject { |w| w[:ranged] || w[:natural] || w[:sheathed] }
  end

  def flatfooted_immune?(accessor)
    return false unless accessor
    names = (accessor.granted_abilities.map { |g| g[:name].to_s } rescue [])
    (names & Encounter::Config.flatfooted_suppressors).any?
  rescue StandardError
    false
  end

  def equipped_shield?(creature_id)
    cat = Equipment.catalog
    inv = (Equipment.instance.get_inventory(equipment_owner(creature_id)) rescue [])
    inv.any? do |s|
      next false unless s.equipped
      it = cat.item_type(s.item_type)
      it && it[:category] == 'Armor' && (it[:definition] || {})['category'] == 'Shield'
    end
  rescue StandardError
    false
  end

  def evaluate_weapon_damage(formula, accessor)
    return 0 if formula.nil? || formula.to_s.strip.empty?
    binds = %i[str dex con int wis cha].each_with_object({}) { |a, h| h[a] = (accessor.attribute_value(a) rescue 0) }
    [(Abilities::Formula.evaluate(formula, binds).to_i rescue 0), 0].max
  end

  def roll_inputs_for(accessor, key, attribute_override: nil, extra_penalty: nil)
    return { dice_cap: 0, competency_modifier: nil } unless accessor
    Proficiencies::Compute.roll_inputs(key: key, creature: accessor, attribute_override: attribute_override,
                                       extra_penalty: extra_penalty)
  rescue StandardError
    { dice_cap: 0, competency_modifier: nil }
  end

end

# A Combatant that cannot act channels nothing and casts nothing
# (encounter_design.md → Concentration enforcement). Whatever a POST did to
# it — damage, a Condition, an attribute at zero — what it held ends with
# that POST.
after do
  next unless request.post? && response.status < 400
  begin
    encounter_state.end_channels_and_casts_of_those_who_cannot_act
  rescue StandardError => e
    warn "end_channels_and_casts_of_those_who_cannot_act: #{e.class}: #{e.message}"
  end
end

post '/encounter/add' do
  require_dm!
  creature_id = params[:creature_id]
  return encounter_error(400, 'creature_id is required') if creature_id.nil? || creature_id.to_s.empty?

  combatant = encounter_state.add_combatant(creature_id, name_override: params[:name])
  encounter_response(ok: true, combatant: combatant, row: encounter_row_snapshot(creature_id))
end

post '/encounter/spawn_and_add' do
  require_dm!
  template_id = params[:template_id]
  return encounter_error(400, 'template_id is required') if template_id.nil? || template_id.to_s.empty?

  begin
    new_creature_id = Creatures.spawn_from_template(Integer(template_id))
  rescue ArgumentError => e
    return encounter_error(404, e.message)
  end

  equip_spawned_creature(new_creature_id)
  combatant = encounter_state.add_combatant(new_creature_id)
  encounter_response(
    ok: true,
    combatant: combatant,
    spawned_creature_id: new_creature_id,
    row: encounter_row_snapshot(template_id)
  )
end

post '/encounter/remove_by_creature' do
  require_dm!
  creature_id = params[:creature_id]
  return encounter_error(400, 'creature_id is required') if creature_id.nil? || creature_id.to_s.empty?

  removed = encounter_state.remove_last_combatant_by_creature_id(creature_id)
  if removed
    encounter_response(ok: true, removed: removed, row: encounter_row_snapshot(creature_id))
  else
    encounter_response(ok: false, error: 'no matching combatant', row: encounter_row_snapshot(creature_id))
  end
end

post '/encounter/set_pc_active' do
  require_dm!
  creature_id = params[:creature_id]
  return encounter_error(400, 'creature_id is required') if creature_id.nil? || creature_id.to_s.empty?

  active = params[:active].to_s == 'true' || params[:active] == true || params[:active] == '1'
  if active
    encounter_state.remove_pc_exclusion(creature_id)
    # Auto-add the PC to the roster when activated, unless already present.
    encounter_state.add_combatant(creature_id) unless encounter_state.includes_creature?(creature_id)
  else
    encounter_state.add_pc_exclusion(creature_id) # also drops any matching Combatants
  end
  encounter_response(ok: true, active: active, row: encounter_row_snapshot(creature_id))
end

post '/encounter/set_npc_active' do
  require_dm!
  creature_id = params[:creature_id]
  return encounter_error(400, 'creature_id is required') if creature_id.nil? || creature_id.to_s.empty?

  active = params[:active].to_s == 'true' || params[:active] == true || params[:active] == '1'
  if active
    encounter_state.add_combatant(creature_id) unless encounter_state.includes_creature?(creature_id)
  else
    encounter_state.remove_all_combatants_by_creature_id(creature_id)
  end
  encounter_response(ok: true, active: active, row: encounter_row_snapshot(creature_id))
end

# Delete a spawned Creature: drop every Combatant referencing it and
# delete the underlying Creature record (the sidebar's spawned-row
# `−` button). Used for instances cloned from a template.
post '/encounter/delete_creature' do
  require_dm!
  creature_id = params[:creature_id]
  return encounter_error(400, 'creature_id is required') if creature_id.nil? || creature_id.to_s.empty?

  encounter_state.remove_all_combatants_by_creature_id(creature_id)
  deleted = (Creatures.delete(Integer(creature_id)) rescue false)
  encounter_response(ok: true, deleted: deleted, creature_id: creature_id.to_s)
end

# Re-rendered Roster Sidebar fragment. The client fetches this after a
# mutation so spawned-creature rows and counts update without a full
# page reload.
get '/encounter/roster_sidebar' do
  halt 404 unless dm?
  reconcile_player_combatants!
  detail = params[:detail] == 'full' ? 'full' : 'minimal'
  erb :_creatures_roster_sidebar, layout: false,
      locals: { roster: LiveRoster.build, current_creature_id: params[:creature_id], detail: detail }
end

post '/encounter/start_combat' do
  require_dm!
  begin_combat!(fudge_places(params))
  redirect back || '/encounter'
end

# The DM rolls every Initiative still held back (encounter_design.md →
# Rolling Initiative): the players who have not rolled, and everyone else.
post '/encounter/roll_all_initiative' do
  require_dm!
  finish_initiative!
  redirect back || '/encounter'
end

# Hand the first turn over once every Initiative is shown.
post '/encounter/start_first_turn' do
  require_dm!
  start_first_turn!
  redirect back || '/encounter'
end

post '/encounter/end_combat' do
  require_dm!
  encounter_state.end_combat
  action_flows.clear_table!
  redirect back || '/encounter'
end

# Set the Encounter Phase (the DM's menu dropdown). A pure view selector —
# it changes which stubs the Encounter page shows and nothing else (it does
# not start or stop Combat mechanics). DM-only.
post '/encounter/set_phase' do
  require_dm!
  encounter_state.set_phase(params[:phase])
  # The actual (party) Phase moved, so the DM moves with it: drop any private
  # override so the DM follows the new party Phase.
  session.delete(:dm_phase_override)
  redirect back || '/encounter'
end

# DM-only, session-local Phase override. Changes only the DM's own Encounter
# view — players keep seeing the party Phase. A blank or "party" value (or any
# unknown Phase) clears the override so the DM follows the party again.
post '/encounter/dm_phase' do
  require_dm!
  v = params[:phase].to_s
  if v.empty? || v == 'party' || encounter_phases.none? { |val, _| val.to_s == v }
    session.delete(:dm_phase_override)
  else
    session[:dm_phase_override] = v
  end
  redirect back || '/encounter'
end

post '/encounter/post_combat_cleanup' do
  require_dm!
  rows     = post_combat_rows
  location = loot_pile_location

  # "→ NPC" rows: promote the generated monster to a named NPC ally (rename +
  # group npc), then keep it — it is neither looted nor deleted below.
  promoted = rows.select { |row| !params["npc_#{row[:combatant_id]}"].to_s.empty? }
  promoted.each do |row|
    Creatures.promote_to_npc(row[:creature_id], params["npc_name_#{row[:combatant_id]}"]) rescue nil
    # A promoted NPC is active by default — give it an active Creature
    # Reference so it shows up (active) in Notes' Characters of Interest.
    Chronicle.store.activate_creature_reference(row[:creature_id]) rescue nil
  end
  promoted_ids = promoted.map { |r| r[:combatant_id] }

  loot_entries = rows.filter_map do |row|
    next if promoted_ids.include?(row[:combatant_id])
    next unless params["loot_#{row[:combatant_id]}"].to_s != 'ignore'
    entry = { combatant_id: row[:combatant_id], creature_id: row[:creature_id], ally: false }
    entry[:loot_table] = row[:loot_table] if row[:loot_table]
    entry
  end

  # Collect first (reads the Creatures' Inventories), then delete — so a
  # looted-and-deleted Creature still hands over its gear. Loot is gathered
  # into the active Map's Ground Pile; without an active Map there is
  # nowhere to pile it, so we only delete.
  Equipment.instance.collect_combat_loot(loot_entries, location: location) if location && !loot_entries.empty?

  rows.each do |row|
    next if promoted_ids.include?(row[:combatant_id])
    next if params["delete_#{row[:combatant_id]}"].to_s == 'keep'
    encounter_state.remove_combatant(row[:combatant_id])
    Creatures.delete(row[:creature_id]) rescue nil
  end

  redirect back || '/encounter'
end

helpers do
  # The pile a loot form names. A pile lies on the ground: no form may name a
  # Creature's own Inventory, the party's or a shop's as the pile to take from.
  def loot_pile_param!
    pile = params[:pile_owner_id].to_s
    halt 400, 'not a loot pile' unless pile.start_with?('ground:')
    pile
  end
end

# Loot (equipment_loot_pile_stub.md → the bottom "Loot" button). Each pile Stack carries a `flag_<ref>` checkbox: when set to
# "discard" the Stack stays on the pile; otherwise it goes to the Party's
# Sell Pile. Runs Equipment's *Distribute Loot Pile* (party / skip), which
# transfers the Sell-Pile Stacks and cleans the pile up if it empties.
post '/encounter/loot_pile/loot' do
  pile = loot_pile_param!
  inst = Equipment.instance
  stacks = inst.get_inventory(pile)
  unless pile.empty? || stacks.nil? || stacks.empty?
    assignments = stacks.each_index.map do |i|
      keep = params["flag_#{i}"].to_s == 'discard'
      { stack_ref: i, target_owner_id: keep ? 'skip' : 'party' }
    end
    inst.distribute_loot_pile(pile, assignments)
  end
  redirect back || '/encounter'
end

# Give (equipment_loot_pile_stub.md → per-item Give). Hand the quantity in
# that Stack's box — and only that one Stack — to the combat Creature chosen
# in its dropdown. The target must be a combat participant. The DM may give
# more than the pile holds (the Stack floors at 0); Give never deletes Stacks
# or cleans up the pile, so an emptied Stack stays on the pile. Only Loot
# distributes everything and removes Stacks.
post '/encounter/loot_pile/give' do
  pile   = loot_pile_param!
  idx    = params[:index].to_i
  target = params["give_#{idx}"].to_s
  inst   = Equipment.instance
  stack  = inst.get_inventory(pile)[idx]
  if stack && combat_creature?(target)
    # Only the DM hands out more than the pile holds.
    qty = dm_view? ? loot_give_quantity(params["qty_#{idx}"], stack.quantity) : inventory_quantity(params["qty_#{idx}"], stack.quantity)
    inst.transfer_stack(pile, "creature:#{target}", idx, quantity: qty, allow_overdraw: dm_view?)
  end
  redirect back || '/encounter'
end

# Delete Pile (equipment_loot_pile_stub.md → Delete Pile). DM-only.
# Discards the pile and any remaining (e.g. Skipped) Stacks wholesale.
post '/encounter/loot_pile/delete' do
  require_dm!
  Equipment.instance.delete_ground_pile(params[:pile_owner_id].to_s)
  redirect back || '/encounter'
end

post '/encounter/reroll_initiative' do
  require_dm!
  st = encounter_state
  # If anyone still lacks an Initiative String, this only rolls the
  # missing ones (leaving rolled Combatants untouched). Only once every
  # Combatant has rolled does Roll Init reroll the whole field.
  any_missing = st.combatants.any? { |c| c[:initiative_string].to_s.empty? }
  st.reroll_initiative(missing_only: any_missing)
  redirect back || '/encounter'
end

# Set one Combatant's Initiative String directly (DM double-click
# inline editor). The raw value is parsed down to valid die-result
# characters, sorted descending; re-sorting on render moves the
# Combatant to its new initiative slot.
post '/encounter/set_initiative' do
  require_dm!
  encounter_state.set_initiative(params[:combatant_id].to_i, params[:value].to_s)
  redirect back || '/encounter'
end

# The DM sets what a Combatant has left by hand (encounter_initiative_stub.md
# → Editing): field is pool, mana (what remains of each), toxicity, or any
# other the DM tablet sets (lib/routes/dm_adjust.rb).
post '/encounter/set_resource' do
  require_dm!
  c = encounter_state.combatant(params[:combatant_id].to_i)
  value = Integer(params[:value].to_s.strip, 10, exception: false)
  halt 422, 'unknown combatant or value' unless c && value
  err = adjust!(c, params[:field], [value, 0].max)
  halt 422, err if err
  adjusted!
  redirect back || '/encounter'
end

# Set the Acting Combatant directly (the per-row "Set" button — the
# GM override for whose turn it is).
post '/encounter/set_acting' do
  require_dm!
  encounter_state.set_acting_combatant(params[:combatant_id].to_i)
  auto_start_turn!
  action_flows.clear_table!
  redirect back || '/encounter'
end

# Start Turn (turn_action_stub.md → Start Turn): the Acting Combatant's turn
# begins — Combat Pool, Main Actions, Per-Turn Setup, upkeep, timed Zones.
post '/encounter/start_turn' do
  require_dm!
  take_turn_save_edits!
  start_turn!
  redirect back || '/encounter'
end

post '/encounter/automate_turn' do
  require_dm!
  take_turn_save_edits!
  automate_turn!
  redirect back || '/encounter'
end

# End Turn (turn_action_stub.md → End Turn): advance to the next Acting
# Combatant. Encounter's Advance Turn runs Per-Turn Cleanup on the
# outgoing Combatant, skips Combatants who cannot act, and advances the
# Time Tick / Round on wrap.
post '/encounter/advance_turn' do
  require_dm!
  # End Turn is not offered before Start Turn: a page from before then asks for nothing.
  acting = encounter_state.acting_combatant_id
  redirect(back || '/encounter') if acting && !encounter_state.turn_started?(acting)
  end_turn!
  # The turn is over: its dice leave every phone.
  action_flows.clear_table!
  redirect back || '/encounter'
end

# End Turn (conditions_bulk_affliction_stub.md): the Urgent Actions panel's
# bulk commit. Rolls every due Affliction save still on the roster that the
# DM did NOT resolve by hand (a hand-Confirmed save already resolved and
# rescheduled itself, so it is no longer due), applies each through
# *Resolve Affliction*, then advances Combat by one turn (when Combat is
# active — the peaceful Phases keep an active Combat running until every
# Affliction is treated). The player-driven cures (Use-Item, cast) apply the
# instant they are taken, so nothing extra is replayed here.
post '/encounter/end_turn' do
  require_dm!
  roll_due_saves!
  end_turn! if encounter_state.combat_active?
  action_flows.clear_table!
  redirect back || '/encounter'
end

# Move (turn_action_stub.md → Move): spend the Move Cost in Combat Pool dice.
post '/encounter/move' do
  require_dm!
  # JSON from the turn-action Move pane (combatant_id + the editable Combat-Pool
  # cost); falls back to a plain form post for non-JS callers.
  body = (JSON.parse(request.body.read) rescue nil)
  cid  = ((body && body['combatant_id']) || params[:combatant_id]).to_i
  cost = body && body.key?('cost') ? body['cost'] : nil
  result = encounter_state.apply_move(cid, cost: cost)
  if body
    encounter_response(result)
  else
    redirect back || '/encounter'
  end
end

# Break Free (encounter_design.md → Break Free): the better Skill's check as an
# Action Builder for the turn panel — its dice, then the Roll.
get '/encounter/break_free_builder' do
  require_dm!
  combatant = encounter_state.combatant(params[:combatant_id].to_i)
  blob = combatant && break_free_builder_blob(combatant)
  halt 404 unless blob
  erb :_action_builder, layout: false, locals: { builder: blob }
end

# The check's dice and Successes, from the turn panel: the dice are paid from
# the Combat Pool and the Main Action is spent, freed or not.
helpers do
  # A Break Free check as rolled. Returns [status, result].
  def break_free_request(body)
    combatant = encounter_state.combatant(body['combatant_id'].to_i)
    return [404, { ok: false, error: 'unknown combatant' }] unless combatant
    dice = body['dice'].to_i
    cap  = (break_free_roll(combatant) || {})[:dice_count].to_i
    return [400, { ok: false, error: "Break Free cannot roll more than the Dice Cap (#{cap})" }] if dice > cap
    result = encounter_state.break_free(combatant[:id], successes: body['successes'].to_i, dice: dice,
                                                        pool: body['pool'], luck: body['luck'])
    Conditions.store.persist!
    if result[:ok] && body['flow_id'] && (f = ActionFlows.instance.find(body['flow_id']))
      f.done!(break_free_outcome(f, result), round: encounter_state.round_label)
    end
    [200, result]
  end
end

post '/encounter/break_free' do
  require_dm!
  body = (JSON.parse(request.body.read) rescue nil) || {}
  encounter_reply(break_free_request(body))
end

# Draw (encounter_design.md → Draw): the acting Combatant draws ammunition, or
# a thrown weapon, ahead of the attack — a Free Action on its own turn.
post '/encounter/draw' do
  require_dm!
  combatant = encounter_state.combatant(params[:combatant_id].to_i)
  if combatant && combatant[:id] == encounter_state.acting_combatant_id
    piece = draw_pieces(combatant).find { |d| d[:key] == params[:piece].to_s }
    encounter_state.draw(combatant[:id], piece) if piece
  end
  redirect back || '/encounter'
end

# Draw a sheathed weapon, or sheathe them all, for the acting Combatant (or
# any Combatant out of combat); in combat a Main Action one spends it
# (encounter_design.md → Sheathed and drawn weapons).
post '/encounter/draw_weapon' do
  require_dm!
  es = encounter_state
  combatant = es.combatant(params[:combatant_id].to_i)
  in_combat = es.combat_active? && es.phase == :combat
  if combatant && (!in_combat || combatant[:id] == es.acting_combatant_id)
    if (crush = crush_options(combatant).find { |o| o[:key] == params[:key].to_s })
      apply_crush(combatant, crush)
    end
    opt = weapon_draw_options(combatant).find { |o| o[:key] == params[:key].to_s }
    if opt && apply_weapon_draw(combatant, opt) && in_combat && opt[:category] == 'main'
      es.spend_main_action(combatant[:id])
    end
  end
  redirect back || '/encounter'
end

# The DM lays a Condition on a Combatant, or takes one off, from the Combat
# Tracker (encounter_initiative_stub.md → Conditions).
post '/encounter/conditions/add' do
  require_dm!
  turns = params[:turns].to_s.strip
  encounter_state.add_condition(
    params[:combatant_id].to_i, params[:name].to_s,
    turns: (turns.empty? ? nil : [turns.to_i, 1].max),
    amount: [params[:amount].to_i, 1].max
  )
  Conditions.store.persist!
  redirect back || '/encounter'
end

# The caster gives its turn to a Long Cast (encounter_design.md → Long Cast →
# Maintaining): the Turn Action panel's Maintain.
post '/encounter/long_cast/maintain' do
  require_dm!
  encounter_state.maintain_long_cast(params[:combatant_id].to_i, params[:name].to_s)
  redirect back || '/encounter'
end

# The × on a tracker badge: a Condition by name, or — with `kind` — a counter.
post '/encounter/conditions/remove' do
  require_dm!
  cid = params[:combatant_id].to_i
  if params[:kind].to_s.empty?
    encounter_state.remove_condition(cid, params[:name].to_s)
  else
    encounter_state.clear_counter(cid, params[:kind], name: params[:name])
  end
  Conditions.store.persist!
  redirect back || '/encounter'
end

# Resolve one Affliction Save (the Conditions Save Resolution Stub's
# Confirm in the Start of Turn pane). Applies the rolled DoIS through
# Conditions' *Resolve Affliction* and persists the store. JSON-in via
# form fields, JSON-out.
post '/encounter/resolve_affliction' do
  require_dm!
  result = encounter_state.resolve_affliction_save(
    params[:combatant_id].to_i, params[:affliction].to_s, params[:dois].to_i
  )
  return encounter_error(404, 'unknown combatant or affliction') unless result
  Conditions.store.persist!
  encounter_response(ok: true, affliction: params[:affliction].to_s, result: result)
end

# Run the out-of-combat Affliction relief simulation for one Creature: roll the
# alternating Constitution save + Heal channels round by round until the
# Affliction clears (AfflictionRelief). A preview (commit=false) rolls on a
# throwaway copy and returns the log + totals plus the RNG seed; Confirm
# (commit=true) re-runs the SAME seed on the live state, then debits each
# aider's one-time Heal mana, advances time by the rounds elapsed, and persists.
post '/encounter/resolve_affliction_run' do
  require_dm!
  combatant_id = params[:combatant_id].to_i
  name   = params[:affliction].to_s
  commit = params[:commit].to_s == 'true'
  seed   = (params[:seed].to_s.empty? ? rand(1_000_000) : params[:seed].to_i)
  aiders_in = (JSON.parse(params[:aiders].to_s) rescue []) || []

  c = encounter_state.combatants.find { |x| x[:id] == combatant_id }
  return encounter_error(404, 'unknown combatant') unless c
  acc  = (Creatures.lookup(c[:creature_id]) rescue nil)
  live = Conditions.store.instance_for(c[:creature_id])
  rule = (live.catalog.affliction(name) rescue nil)
  return encounter_error(404, 'unknown affliction') unless rule && live.state.afflictions.key?(name)

  blob = relief_affliction_blob(acc, live, name, rule, live.state.afflictions[name])
  save = blob[:save]

  aiders = Array(aiders_in).filter_map do |a|
    cid  = (a['creature_id'] || a[:creature_id]).to_i
    tier = (a['tier'] || a[:tier]).to_i
    aacc = (Creatures.lookup(cid) rescue nil) or next nil
    ac   = encounter_state.combatants.find { |x| x[:creature_id].to_i == cid }
    ri   = roll_inputs_for(aacc, 'healing')
    reusing = ac ? aider_channeling_heal?(ac) : false
    { id: cid, name: ((aacc.name rescue nil) || (ac ? tracker_name(ac) : "##{cid}")),
      spell_tier: tier, heal_dice: ri[:dice_cap].to_i, die_size: save[:die_size],
      heal_modifiers: [ri[:competency_modifier]].compact,
      mana_cost: reusing ? 0 : mana_cost_for_tier(tier) }
  end

  inst = if commit
           live
         else
           Conditions::Instance.new(state: Conditions::State.load(live.state.to_h), catalog: live.catalog)
         end

  # Stop the bleed-out at death: the threshold is the afflicted Creature's total
  # HP damage at which Conditions calls it Dead (death_multiplier × Max HP).
  max_hp = (acc&.max_hit_points rescue 0).to_i
  death_threshold = max_hp.positive? ? (live.catalog.death_multiplier * max_hp).floor : nil

  result = Encounter::AfflictionRelief.run(
    instance: inst, affliction_name: name, creature_tier: save[:creature_tier],
    save: save, aiders: aiders, creature_name: tracker_name(c),
    death_threshold: death_threshold, rng: Random.new(seed)
  )

  if commit
    result[:aider_mana].each do |cid, amt|
      next unless amt.to_i.positive?
      mm = (Creatures.lookup(cid).max_mana rescue 0) || 0
      Conditions.store.instance_for(cid).apply_mana_cost(amount: amt.to_i, mana_max: mm)
    end
    Chronicle.store.advance_time(rounds: result[:rounds]) if result[:rounds].to_i.positive?
    Conditions.store.persist!
  end

  # The Creature's HP after the relief: Max HP minus all accumulated damage
  # (can go negative when the bleed killed it).
  total_dmg = inst.state.hp_damage.values.sum
  result = result.merge(max_hp: max_hp, final_hp: (max_hp.positive? ? max_hp - total_dmg : nil))

  encounter_response(ok: true, seed: seed, commit: commit, affliction: name,
                     combatant_id: combatant_id, result: result)
end

# Discharge a Bardic Inspiration Reservoir (turn_action_stub.md → Special):
# spend `amount` reservoir dice and grant that many Luck Points to the target
# Combatant. A Reaction, so it fires off-turn from the tracker.
post '/encounter/discharge_inspiration' do
  require_dm!
  encounter_state.discharge_luck_reservoir(
    params[:combatant_id].to_i, params[:target_id].to_i, params[:amount].to_i,
    spell_name: (params[:spell_name].to_s.empty? ? 'Bardic Inspiration' : params[:spell_name])
  )
  redirect back || '/encounter'
end

# ---- Attack pipeline endpoints (turn_action_stub.md) -----------------
#
# attack_builder precomputes the whole Action Builder blob for an
# attack (Target / Weapon+dice / Defense steps, each option carrying a patch);
# the Builder resolves it client-side and posts the picked choices + Successes
# to resolve_attack, which recomputes the weapon damage from the chosen weapon,
# spends Combat Pool, and applies damage.

# The Action Builder for the Acting Combatant's attack, rendered as
# an HTML fragment the turn-action panel injects.
get '/encounter/attack_builder' do
  require_dm!
  attacker = encounter_state.combatant(params[:attacker_id].to_i)
  return encounter_error(404, 'unknown attacker') unless attacker
  builder_html = erb :_action_builder, layout: false, locals: { builder: attack_builder_blob(attacker) }
  # A Roll Table Reaction (Kesser's Gambit) a bystander may answer this attack
  # with rides alongside the builder, in the same place as the Standard Spiritual Shield's
  # ally block. Rendered only when an eligible channeler exists.
  channelers = roll_table_reaction_channelers(attacker[:id])
  return builder_html if channelers.empty?
  builder_html + erb(:_encounter_roll_table_stub, layout: false,
                     locals: { channelers: channelers, attacker_id: attacker[:id] })
end

# The Action Builder for the Acting Combatant's Active Spells action — the
# strikes from its active persistent Spells (Spiritual Weapon). It is the same
# Attack flow (target / weapon+dice / full Defense incl. Parry / ally Defense /
# Luck), so it resolves through the very same /encounter/resolve_attack the
# Attack pane uses; only the weapon list (the conjured strikes) differs.
get '/encounter/active_spells_builder' do
  require_dm!
  attacker = encounter_state.combatant(params[:attacker_id].to_i)
  return encounter_error(404, 'unknown attacker') unless attacker
  builder_html = erb :_action_builder, layout: false,
                     locals: { builder: attack_builder_blob(attacker, active_spells: true,
                                                             strike_spell: params[:strike_spell]) }
  channelers = roll_table_reaction_channelers(attacker[:id])
  return builder_html if channelers.empty?
  builder_html + erb(:_encounter_roll_table_stub, layout: false,
                     locals: { channelers: channelers, attacker_id: attacker[:id] })
end

# End an active persistent Spell (turn_action_stub.md → Active Spells → End).
# Drops the Combatant's concentration entry for the Spell and clears the
# caster-side Active Effect it flagged (Spiritual Weapon's `spiritual_weapon`
# marker), keyed off the concentration's source so only that Spell's Effect
# goes. A no-expiry Spell otherwise lasts forever, so this is how the DM
# dismisses one.
post '/encounter/end_active_spell' do
  require_dm!
  end_active_spell!(params[:combatant_id].to_i, params[:spell_name].to_s, params[:entry_id].to_s)
  redirect back || '/encounter'
end

helpers do
  # End an active persistent Spell: its Effects come off, and a protective
  # Spell's granted defend-action and shielded marker on its ally go with it.
  # A cast held on its own (Active Spells → Channel) is ended by +entry_id+.
  def end_active_spell!(combatant_id, spell_name, entry_id = '')
    combatant = encounter_state.combatant(combatant_id)
    ended     = encounter_state.end_concentration(combatant_id, entry_id.to_s.empty? ? spell_name : entry_id.to_i)
    if ended && combatant && ended[:source]
      inst = (Conditions.store.instance_for(combatant[:creature_id]) rescue nil)
      if inst.respond_to?(:remove_effects_by_prefix)
        inst.remove_effects_by_prefix("#{ended[:source]}:")
        Conditions.store.persist!
      end
    end
    retarget_end_defend_action!(combatant_id, spell_name)
    ended
  end
end

# Redirect an active persistent Spell to a new target (turn_action_stub.md →
# Active Spells → Retarget). A Main Action costing a flat Combat Pool amount:
# a strike Spell (Spiritual Weapon) stores the target on its concentration
# entry so the strike stops re-asking; a protective Spell (Shield of Faith)
# rebuilds its granted defend-action so the block now guards the new ally.
post '/encounter/retarget_active_spell' do
  require_dm!
  retarget_active_spell!(params[:combatant_id].to_i, params[:spell_name].to_s, params[:target_id].to_i)
  redirect back || '/encounter'
end

# Refill a Reservoir Spell (turn_action_stub.md → Active Spells → Refill):
# channel `dice` Combat Pool dice into the Spell's Reservoir at 1:1 as a Main
# Action, topping up its block dice. Only reservoir-mode Spells refill (Shield
# of Faith); an auto strike (Spiritual Weapon) never changes its Reservoir, so
# refill_reservoir refuses it. Channels only what the pool can afford.
post '/encounter/refill_active_spell' do
  require_dm!
  combatant_id = params[:combatant_id].to_i
  spell_name   = params[:spell_name].to_s
  dice         = params[:dice].to_i
  caster = encounter_state.combatant(combatant_id)
  if caster && !spell_name.empty? && dice.positive?
    remaining = (encounter_state.combat_pool_remaining(combatant_id) rescue 0).to_i
    spend = [dice, remaining].min
    if spend.positive? && encounter_state.refill_reservoir(combatant_id, spell_name, spend)
      encounter_state.spend_combat_pool(combatant_id, spend)
      encounter_state.spend_main_action(combatant_id)
      encounter_state.end_weapon_attacks_only(combatant_id)
    end
  end
  redirect back || '/encounter'
end

# Rend: land a held first claw by itself (talents.yaml → Rend), when the
# second claw will not be made.
post '/encounter/rend/land' do
  require_dm!
  encounter_state.land_rend!(params[:combatant_id].to_i)
  Conditions.store.persist!
  redirect back || '/encounter'
end

helpers do
  # Resolve an attack as the builder confirmed it (public/js/ui/turnAttack.js;
  # `commit: false` previews it). Returns [status, result].
  def resolve_attack_request(payload)
    # No aggressive actions (encounter_design.md): a weapon attack and a Spell's
    # strike are both attacks.
    attacker_id = payload.dig('attacker', 'id').to_i
    if (calm = aggression_barred_reason(attacker_id))
      c = encounter_state.combatant(attacker_id)
      return [422, { ok: false, error: "#{c ? tracker_name(c) : 'That Combatant'} is #{calm}" }]
    end
    strike = payload['active_spell_name'].to_s
    if !strike.empty? && spell_strike_spec(strike) && !spell_strike_targets(attacker_id, strike).include?(payload['target_id'].to_i)
      return [422, { ok: false, error: "#{strike} cannot strike that target now" }]
    end
    apply_attack_damage_reactions!(payload) if payload['commit'] != false
    enrich_attack_payload!(payload)
    down_before = downed_ids
    result = encounter_state.resolve_attack_payload(payload)
    # Hit or miss, it is a hostile action aimed at its target.
    ended = result[:ok] == false ? [] : attacked_conditions([payload['target_id']])
    result = result.merge(ends_conditions: ended) unless ended.empty?
    # On a preview, surface the post-roll defender Reactions (Danger Sense /
    # Primal Tenacity) the target may use — but only when it declared no defense
    # and the hit actually landed.
    # While Rend is offered (a second claw, or stop at one), the damage is not
    # settled: its reactions wait for that choice.
    rend_choice = result[:rend_available]
    result = attach_defender_reactions(result, payload) unless result[:committed] || rend_choice
    result = attach_healing_word(result, payload) unless result[:committed] || rend_choice
    # Damage reactions: asked on the phones (and of the DM) once the damage shows.
    if !result[:committed] && !rend_choice && result[:ok] != false && (flow = payload['flow_id'] && action_flows.find(payload['flow_id']))
      tid = payload['target_id'].to_i
      defended = !%w[none].include?(payload.dig('defense', 'choice').to_s.then { |x| x.empty? ? 'none' : x })
      offer_damage_reactions!(flow, result[:damage].to_i.positive? && tid.positive? ? [{ id: tid, defended: defended }] : [],
                              payload.dig('attacker', 'id'))
      result = result.merge(damage_reactions: flow.damage_reactions_view)
    end
    # A committed attack mutated the target's Conditions (HP damage, bleed) —
    # persist the Conditions store so the damage survives a restart. A preview
    # (commit:false) mutates nothing, so there's nothing to write. A commit also
    # spends one of the attacker's Main Actions (Attack is a Main Action).
    if result[:committed]
      end_attacked_conditions!(ended)
      Conditions.store.persist!
      if (atk = encounter_state.combatant(attacker_id)) && thrown_consumable?(atk[:creature_id], payload['weapon_type'])
        use_up_thrown!(atk[:creature_id], payload['weapon_type'])
      end
      use_up_ammunition!(atk[:creature_id], payload['weapon_type']) if atk
      # A spell's free attack (Spiritual Weapon) takes no Main Action.
      encounter_state.spend_main_action(payload.dig('attacker', 'id').to_i) unless payload['free_attack']
      # A spell's strike (Spiritual Weapon) is not a weapon attack: made as a
      # Main Action it ends a full round attack. Its free attack is a Free
      # action, which leaves it (encounter_design.md → weapon_attacks_only).
      unless payload['active_spell_name'].to_s.empty? || payload['free_attack']
        encounter_state.end_weapon_attacks_only(payload.dig('attacker', 'id').to_i)
      end
      # A player-driven attack (lib/action_flow.rb) finished in the pre-filled
      # builder: it is done, so it leaves the Player actions panel and the phones.
      if payload['flow_id'] && (f = ActionFlows.instance.find(payload['flow_id']))
        f.done!(attack_outcome(f, result, downed: down_line(down_before)),
                round: encounter_state.round_label)
      end
      # An Active Spells strike remembers the target it just struck, so a weapon
      # that had no target set (a fresh / seeded one) stops re-asking on later
      # strikes; Retarget is how the DM changes it thereafter.
      if payload['active_spell_name'] && payload['target_id'] && !spell_strike_spec(payload['active_spell_name'])
        encounter_state.set_concentration_target(payload.dig('attacker', 'id').to_i,
                                                 payload['active_spell_name'].to_s, payload['target_id'].to_i)
      end
      # A Ring of Parry's free Parry spends its once-per-day charge on commit, so
      # the defender cannot use it again until dawn.
      if payload.dig('defense', 'choice').to_s == 'ringparry'
        def_comb = encounter_state.combatant(payload.dig('defense', 'id').to_i)
        consume_ring_parry!(def_comb[:creature_id]) if def_comb
      end
    end
    [200, result]
  end
end

post '/encounter/resolve_attack' do
  require_dm!
  payload = JSON.parse(request.body.read) rescue nil
  return encounter_error(400, 'invalid JSON payload') unless payload.is_a?(Hash)
  encounter_reply(resolve_attack_request(payload))
end

# ---- Cast pipeline endpoints (turn_action_stub.md → Cast) ------------
#
# cast_builder serves the spell-picker blob (known spells + per-Tier Mana
# Cost + targets); the Cast pane resolves the casting check + target Saves
# client-side and POSTs the choices + Successes to resolve_cast, which
# spends Combat Pool, debits Mana, applies Magic Toxicity, routes the spell's
# Effects, and registers any Concentration / Long Cast Entry.

get '/encounter/cast_builder' do
  require_dm!
  caster = encounter_state.combatant(params[:caster_id].to_i)
  return encounter_error(404, 'unknown caster') unless caster
  erb :_action_builder, layout: false, locals: { builder: cast_builder_blob(caster, reaction: params[:reaction] == '1') }
end

# item_builder serves the Item pane's builder blob (turn_action_stub.md → Item):
# the actor's carried Potions / Scrolls as castable options. The pane resolves
# the casting check + target Saves client-side and POSTs to resolve_cast with an
# `item` field, which costs no Mana, imposes Item-Form Toxicity for Potions, and
# decrements the Consumable on commit.
get '/encounter/item_builder' do
  require_dm!
  actor = encounter_state.combatant(params[:actor_id].to_i)
  return encounter_error(404, 'unknown combatant') unless actor
  erb :_action_builder, layout: false, locals: { builder: item_builder_blob(actor) }
end

helpers do
  # One opposing Save Roll per creature a cast catches: the creatures in an
  # area (+affected_ids+), or around a burst's target (+around+, with +near+
  # named by hand when it has no Token). nil when a held Spell is gone.
  def cast_area_roll_specs(caster_id:, spell_key:, tier_param: nil, affected_ids: nil, around: nil, near: nil)
    spell_key = spell_key.to_s
    # Resolve the (possibly variant / per-Tier) Spell name to its Variant — a
    # bare `Abilities.lookup` only knows base catalog keys, so a variant name
    # (e.g. "Create Illusionary Sound") would miss the `save` and leave every
    # caught creature at zero Save dice.
    # A channel's key ("channel:<id>") names the held cast it belongs to.
    channel = spell_key.match?(CHANNEL_KEY)
    held    = channel ? held_cast_for(caster_id, spell_key) : nil
    return nil if channel && !held
    placed = spell_key.match(ALT_AIM_KEY)
    spell = held ? held[:spell_name].to_s : (placed ? placed[1] : spell_key)
    tier  = held ? held[:spell_tier].to_s : tier_param.to_s.strip
    v    = spell_variant_definition(spell, (tier.empty? ? nil : tier.to_i))
    base, = spell_base_axis(spell)
    area = cast_area_of(v, (Abilities.catalog.ability(base) rescue nil))
    save = Array(v['save']).first || (area.is_a?(Hash) ? Array(area['on_enter']).first : nil)
    save = placed_save(area) if placed
    return [] if placed && !save
    attr = save && save['attribute'].to_s
    die     = DiceResolution.config.die_size
    base_tn = DiceResolution.config.base_target_number
    inh_table = (Creatures::Config.tier_minimum_inherent_bonus rescue [])
    # A burst names the creature it is aimed at (`around`): the Opposers are the
    # other creatures within 5 feet of it on the Map — or, when it has no Token
    # there, the ones the Game Master named (`near`).
    affected = around ? burst_neighbours(around.to_i, near) : Array(affected_ids)
    # An aimed cone (encounter_design.md → An aimed cone) leaves its caster
    # behind it, and asks no second Save of a creature that rolled one for this
    # cast. A cone cast anew is a cast nobody has rolled against yet.
    if aimed_cone?(v, area)
      rolled   = Array(held && held[:saves]).map { |s| s[:id].to_i }
      affected = affected.map(&:to_i) - rolled - [caster_id.to_i]
    end
    affected = affected.map(&:to_i) - [caster_id.to_i] if around_caster?(v, area)
    affected = affected.select { |id| slayable?(id.to_i, v['slay']) && !encounter_state.creature_dying?(id.to_i) } if v['slay']
    affected = foes_of(caster_id, affected) if area.is_a?(Hash) && area['foes']
    affected.filter_map do |cid|
      c   = encounter_state.combatant(cid.to_i) or next
      acc = Creatures.lookup(c[:creature_id]) rescue nil
      ri  = attr ? roll_inputs_for(acc, "#{attr}_save", attribute_override: attr.to_sym) : {}
      bpl = ri[:competency_modifier] ? [ri[:competency_modifier]] : []
      bpl += CreatureModifiers.save_modifiers(acc, attr, descriptors: save_descriptors(v)) if acc && attr
      # Each caught creature's Inherent Tier Bonus rides its Save Roll — the
      # Inherent crossing is what Check Resolution derives Ascendancy from.
      bpl += Encounter::Attack.defender_tier_bonuses(defender_tier: ((acc&.tier rescue nil) || 0), inherent_table: inh_table)
      { id: "save-#{c[:id]}", side: 'opposing', creature_name: tracker_name(c),
        roll_name: (attr ? "#{attr_label(attr)} save" : 'Save'),
        die_size: die, tn: base_tn, starting_value: 0, base_tn: base_tn,
        bonus_penalty_list: bpl, dice_count: ri[:dice_cap].to_i, speed: 0, excluded: false }
    end
  end
end

get '/encounter/cast_area_rolls' do
  require_dm!
  return encounter_error(404, 'unknown caster') unless encounter_state.combatant(params[:caster_id].to_i)
  rolls = cast_area_roll_specs(caster_id: params[:caster_id], spell_key: params[:spell], tier_param: params[:tier],
                               affected_ids: params[:affected], around: params[:around], near: params[:near])
  return encounter_error(404, 'that Spell is no longer held') if rolls.nil?
  erb :_roll_stub, layout: false, locals: { rolls: rolls, wrapper: false }
end

helpers do
  # Resolve a cast or an Item's Spell as the builder confirmed it
  # (`commit: false` previews it). Returns [status, result].
  def resolve_cast_request(payload)
    if (gone = claim_channel!(payload) || claim_alt_aim!(payload))
      return [422, { ok: false, error: gone }]
    end
    # A Spell cast as a Reaction, out of its caster's turn, needs a caster who
    # can react (encounter_design.md → A Reaction Spell).
    caster_id = payload.dig('caster', 'id').to_i
    spell_name = (payload.dig('spell', 'name') || payload['spell_name']).to_s
    reacting = !payload['item'] && encounter_state.combat_active? && encounter_state.acting_combatant_id != caster_id &&
               reaction_spell?(spell_name)
    if reacting && !(encounter_state.creature_can_react?(caster_id) rescue true)
      c = encounter_state.combatant(caster_id)
      return [422, { ok: false, error: "#{c ? tracker_name(c) : 'That Combatant'} cannot react" }]
    end
    # No aggressive actions (encounter_design.md). A Long Cast that is only
    # begun aims at nobody yet.
    hostile = !payload['begin'] && hostile_spell?(spell_name, payload.dig('spell', 'tier'))
    if hostile && (calm = aggression_barred_reason(caster_id))
      c = encounter_state.combatant(caster_id)
      return [422, { ok: false, error: "#{c ? tracker_name(c) : 'That Combatant'} is #{calm}" }]
    end
    if (held = cast_suppressed_reason(payload))
      c = encounter_state.combatant(caster_id)
      return [422, { ok: false, error: "#{c ? tracker_name(c) : 'That Combatant'}: #{held}" }]
    end
    apply_cast_damage_reactions!(payload) if payload['commit'] != false
    enrich_cast_payload!(payload)
    down_before = downed_ids
    result = encounter_state.resolve_cast_payload(payload)
    if !result[:committed] && result[:ok] != false && (flow = payload['flow_id'] && action_flows.find(payload['flow_id']))
      offer_damage_reactions!(flow, cast_damaged_targets(result, payload), caster_id)
      result = result.merge(damage_reactions: flow.damage_reactions_view)
    end
    ended = hostile && result[:ok] != false ? attacked_conditions(Array(payload['targets']).map { |t| t['id'] }) : []
    result = result.merge(ends_conditions: ended) unless ended.empty?
    # An Item cast (Potion / Scroll) costs no Mana — flag it so the result block
    # omits the (always-zero) Mana row on both preview and commit.
    result = result.merge(consumable: true) if payload['item']
    if result[:rolled_before]
      named = result[:rolled_before].map do |s|
        c = encounter_state.combatant(s[:id])
        s.merge(name: c ? tracker_name(c) : "##{s[:id]}")
      end
      result = result.merge(rolled_before: named)
    end
    # A committed cast mutated Conditions (HP / mana / toxicity / temp HP /
    # active effects) — persist so it survives a restart. A preview mutates
    # nothing. An area Spell also drops a Zone on the active Map.
    if result[:committed]
      # A Long Cast that is only begun places nothing yet; a channel places
      # nothing more.
      unless payload['begin'] || payload['channel_id']
        zone = (place_spell_area_zone!(payload) rescue nil) unless creature_saved_area?(payload, result)
        result = result.merge(zone: zone) if zone
        # Kept on the cast that placed it, so its end removes that Zone alone.
        if zone && (entry_id = result.dig(:sustain, :id))
          encounter_state.note_cast_zone(caster_id, entry_id, zone[:source_id])
        end
        grant_defend_reaction!(payload) rescue nil
      end
      # A committed Item cast (Potion / Scroll from the Item pane) decrements the
      # Consumable by one — the Cast pipeline applied its Effects / Toxicity; only
      # the Inventory side remains.
      consumed = (consume_cast_item!(payload) rescue nil)
      result = result.merge(item_consumed: consumed) if consumed
      end_attacked_conditions!(ended)
      nulled = Encounter::MagicSuppression.nullify_sweep!(encounter_state)
      result = result.merge(nullified: nulled) unless nulled.empty?
      Conditions.store.persist!
      # An Item, a channel, or a Spell that is not a Bonus / Free / Reaction one,
      # is a Main Action and ends a full round attack.
      if payload['item'] || payload['channel_id'] || main_action_spell?(payload.dig('spell', 'name'))
        encounter_state.spend_main_action(caster_id)
        encounter_state.end_weapon_attacks_only(caster_id)
      end
      if payload['flow_id'] && (f = ActionFlows.instance.find(payload['flow_id'])) # a cast / item in a flow
        f.done!([cast_outcome(f, result), down_line(down_before)].compact.join(' '), round: encounter_state.round_label)
      end
    end
    [200, result]
  end
end

post '/encounter/resolve_cast' do
  require_dm!
  payload = JSON.parse(request.body.read) rescue nil
  return encounter_error(400, 'invalid JSON payload') unless payload.is_a?(Hash)
  encounter_reply(resolve_cast_request(payload))
end

# The Performance-check builder for a channeled Special Ability (Bardic
# Performance), rendered as the Action Builder fragment the
# turn-action Special pane injects — the same flow as Attack.
get '/encounter/special_builder' do
  require_dm!
  combatant = encounter_state.combatant(params[:combatant_id].to_i)
  return encounter_error(404, 'unknown combatant') unless combatant
  ability = params[:ability].to_s
  erb :_action_builder, layout: false, locals: { builder: special_builder_blob(combatant, ability) }
end

# Use a Special action (turn_action_stub.md → Special): a non-Spell,
# non-Reaction Ability — a Bard's Bardic Performance and the like. Spends
# Mana / Combat Pool and begins-or-continues the Performance (or applies a
# self Active Effect). Mutates Conditions, so persist its store on success.
helpers do
  # Use a Special Ability. Returns [status, result].
  def use_special_request(payload)
    cap_err = channel_dice_cap_error(payload)
    return [400, { ok: false, error: cap_err }] if cap_err
    result = encounter_state.use_special_payload(payload)
    Conditions.store.persist! if result[:ok]
    if result[:ok] && payload['flow_id'] && (f = ActionFlows.instance.find(payload['flow_id'])) # an Ability in a flow
      f.done!("#{f.actor_name} used #{payload['ability'] || f.ability}.", round: encounter_state.round_label)
    end
    [200, result]
  end
end

post '/encounter/use_special' do
  require_dm!
  payload = JSON.parse(request.body.read) rescue nil
  return encounter_error(400, 'invalid JSON payload') unless payload.is_a?(Hash)
  encounter_reply(use_special_request(payload))
end

# The channel-check Action Builder for a Roll Table Reaction (Kesser's
# Gambit), rendered as an HTML fragment the attack panel injects when the
# DM picks a channeler. The DM rolls the Channel check; the Successes +
# chosen dice POST to /encounter/roll_table_reaction.
get '/encounter/roll_table_builder' do
  require_dm!
  combatant = encounter_state.combatant(params[:combatant_id].to_i)
  return encounter_error(404, 'unknown combatant') unless combatant
  ability = params[:ability].to_s
  erb :_action_builder, layout: false, locals: { builder: roll_table_builder_blob(combatant, ability) }
end

# Fire a Roll Table Reaction (encounter_roll_table_stub.md): spend the
# channeler's Combat Pool dice + Mana, roll the table, and report the entry
# with the Channel Successes the channel check produced. Mutates Conditions
# (Mana), so persist its store on success.
post '/encounter/roll_table_reaction' do
  require_dm!
  payload = JSON.parse(request.body.read) rescue nil
  return encounter_error(400, 'invalid JSON payload') unless payload.is_a?(Hash)
  result = encounter_state.use_roll_table_payload(payload)
  if result[:ok]
    # Surface the channel check's modifiers (Competency / Inherent) so the DM can
    # set save TNs against the rolled effect by hand.
    combatant = encounter_state.combatant(payload['combatant_id'].to_i)
    result = result.merge(roll_table_check_info(combatant)) if combatant
    # Only a committed reaction (the Confirm) mutates Mana — a preview / reroll
    # spends nothing.
    Conditions.store.persist! if result[:committed]
  end
  encounter_response(result)
end
