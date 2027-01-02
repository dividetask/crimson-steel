require_relative '../test_dice'
require_relative '../data_dir'
require 'fileutils'
require 'json'
require 'securerandom'
require_relative '../damage_feed'
require_relative '../proficiencies'

module Encounter
  # In-memory state for the active Encounter, persisted to
  # `data/encounter_data.json`. Combat is the implemented mode.
  #
  # Combatants can be added/removed even when Combat is not active
  # (Combat is a mode within an Encounter, not a prerequisite for
  # tracking who is present). Combat-mode fields (time ticks,
  # initiative ordering, turn pointer) come alive once *Start Combat*
  # runs. PC exclusions persist across lifecycles.
  class State
    DATA_PATH    = DataDir.path('encounter_data.json')
    EXAMPLE_PATH = File.expand_path('../../docs/common/encounter/encounter_data.example.json', __dir__)

    # The Encounter Phases the DM picks between from the menu dropdown.
    # Purely a view selector for the Encounter page (see encounter route /
    # encounter.erb) — it does not start or stop Combat mechanics.
    PHASES         = %i[combat looting traveling social downtime].freeze
    DEFAULT_PHASE  = :downtime

    # Main Actions a Combatant is granted at the start of each turn (Main
    # Actions Per Turn). We do not enforce the cap (the counter may go
    # negative); it is tracked so the DM can see how many a Combatant has used.
    def self.main_actions_per_turn = Config.main_actions_per_turn
    # The natural weapon Rend pairs (talents.yaml → Rend).
    RENDING_WEAPON = "Claw"

    # A casting time in minutes runs on the clock (Long Cast).
    MINUTES_PER_DAY = 1440

    # The Condition a Long Cast lays on its caster, and the Source ID it is
    # laid under (encounter_design.md → While casting).
    CASTING_CONDITION = 'casting'
    LONG_CAST_SOURCE  = 'long_cast'

    attr_reader :data_path

    def self.load(data_path: DATA_PATH, example_path: EXAMPLE_PATH, **opts)
      path = File.exist?(data_path) ? data_path : example_path
      raw = File.exist?(path) ? JSON.parse(File.read(path)) : {}
      new(raw, data_path: data_path, **opts)
    end

    # creature_lookup / conditions_for default to the live domains but
    # are injectable for tests. current_timestamp_fn returns Chronicle's
    # current Timestamp ({day_index:, round_of_day:}); rounds_per_day
    # and round_elapsed_fn likewise default to the live domains.
    def initialize(raw = {}, data_path: DATA_PATH,
                   creature_lookup: nil, conditions_for: nil,
                   current_timestamp_fn: nil, rounds_per_day: nil, round_elapsed_fn: nil,
                   lingering_areas: nil, rng: nil, spell_zones: nil)
      @data_path           = data_path
      # (caster id, Spell name) → removes the Zones that Spell placed.
      @spell_zones         = spell_zones
      @creature_lookup     = creature_lookup
      @conditions_for      = conditions_for
      # (creature id, Round) → the lingering Areas it stands in; the Map's by default.
      @lingering_areas     = lingering_areas
      # Rolls a random casting time (Long Cast).
      @rng                 = rng
      @current_timestamp_fn = current_timestamp_fn
      @rounds_per_day      = rounds_per_day
      @round_elapsed_fn    = round_elapsed_fn
      load_raw(raw)
    end

    # What a saved state holds (to_h), read into this one.
    def load_raw(raw)
      @combatants          = (raw['combatants'] || []).map { |c| normalize_combatant(c) }
      @next_combatant_id   = Integer(raw['next_combatant_id'] || ((@combatants.map { |c| c[:id] }.max || 0) + 1))
      # Each Concentration Entry has an id of its own (encounter_design.md →
      # Concentration Entry); one saved before they had is given its id here.
      held = @combatants.flat_map { |c| c[:concentration] }
      @next_cast_id        = Integer(raw['next_cast_id'] || ((held.map { |e| e[:id].to_i }.max || 0) + 1))
      held.each { |e| e[:id] ||= take_cast_id }
      @excluded_pcs        = (raw['excluded_pcs'] || []).map(&:to_s)
      @time_ticks_per_round = raw['time_ticks_per_round']
      @time_tick           = raw['time_tick']
      @combat_anchor       = raw['combat_anchor']
      @elapsed_time_ticks  = Integer(raw['elapsed_time_ticks'] || 0)
      @acting_combatant_id = raw['acting_combatant_id']
      # Initiative stays on every screen from Start Combat until the DM hands
      # the first turn over (encounter_design.md → Rolling Initiative).
      @initiative_open     = !!raw['initiative_open']
      # Back A Turn: the Combatants whose turns ended, oldest first, and who
      # waits while a turn given back goes on ({ id, started }).
      @ended_turns         = Array(raw['ended_turns']).map { |id| Integer(id) }
      @turn_returns        = Array(raw['turn_returns']).map { |r| symbolize(r) }
      @granted_actions     = (raw['granted_actions'] || []).map { |g| symbolize(g) }
      @dm_luck_points      = Integer(raw['dm_luck_points'] || 0)
      # The Encounter Phase: a pure DM-set view selector (it does not drive
      # Combat mechanics) that decides which stubs the Encounter page shows.
      # See PHASES. Defaults to :downtime.
      @phase               = normalize_phase(raw['phase'])
      # The Scene the DM brought the party to (docs/project/scenes.md); nil for none.
      @current_scene_id    = raw['current_scene_id'] && Integer(raw['current_scene_id'])
      # Creatures asked whether to sheathe their weapons as the phase left
      # combat, until they answer (encounter_design.md → Sheathed and drawn weapons).
      @sheathe_asked       = Array(raw['sheathe_asked']).map(&:to_s)
      # Saves that Spells' Zones ask (encounter_design.md → Area Saves).
      @area_saves          = Array(raw['area_saves']).map { |s| symbolize(s) }
    end

    private :load_raw

    # ---------- Snapshot / persistence ----------

    def to_h
      {
        'combatants'           => @combatants.map { |c| stringify_combatant(c) },
        'next_combatant_id'    => @next_combatant_id,
        'next_cast_id'         => @next_cast_id,
        'excluded_pcs'         => @excluded_pcs,
        'time_ticks_per_round' => @time_ticks_per_round,
        'time_tick'            => @time_tick,
        'combat_anchor'        => @combat_anchor,
        'elapsed_time_ticks'   => @elapsed_time_ticks,
        'acting_combatant_id'  => @acting_combatant_id,
        'initiative_open'      => @initiative_open,
        'ended_turns'          => @ended_turns.dup,
        'turn_returns'         => @turn_returns.map { |r| stringify(r) },
        'granted_actions'      => @granted_actions.map { |g| stringify(g) },
        'dm_luck_points'       => @dm_luck_points,
        'phase'                => @phase.to_s,
        'current_scene_id'     => @current_scene_id,
        'sheathe_asked'        => @sheathe_asked.dup,
        'area_saves'           => @area_saves.map { |s| stringify(s) }
      }
    end

    def persist!
      FileUtils.mkdir_p(File.dirname(@data_path))
      tmp = "#{@data_path}.tmp"
      File.write(tmp, pretty_json(to_h))
      File.rename(tmp, @data_path)
    end

    # Ruby's JSON.pretty_generate renders empty arrays/objects across
    # multiple blank lines (e.g. `[\n\n  ]`). Collapse those to `[]` / `{}`.
    # The newline requirement makes this safe against string values that
    # merely contain brackets, since newlines inside strings are escaped.
    def pretty_json(obj)
      JSON.pretty_generate(obj)
          .gsub(/\[\n\s*\]/, '[]')
          .gsub(/\{\n\s*\}/, '{}')
    end

    # ---------- Roster reads ----------

    def combatants               = @combatants.map(&:dup)
    def combatant(id)            = @combatants.find { |c| c[:id] == id }&.dup
    def excluded_pcs             = @excluded_pcs.dup
    def acting_combatant_id      = @acting_combatant_id
    def ended_turns              = @ended_turns.dup
    def turn_returns             = @turn_returns.map(&:dup)
    # Absolute Round number (day_index * rounds_per_day + round_of_day), or nil
    # outside any timeline. Public so the route can expire timed Zones.
    def current_round            = current_abs_round
    def time_ticks_per_round     = @time_ticks_per_round
    def time_tick                = @time_tick
    def elapsed_time_ticks       = @elapsed_time_ticks
    def dm_luck_points           = @dm_luck_points
    def granted_actions          = @granted_actions.map(&:dup)
    def phase                    = @phase
    def current_scene_id         = @current_scene_id

    def combatant_ids_for_creature(creature_id)
      cid = creature_id.to_s
      @combatants.select { |c| c[:creature_id] == cid }.map { |c| c[:id] }
    end

    def includes_creature?(creature_id) = !combatant_ids_for_creature(creature_id).empty?
    def copy_count(creature_id)         = combatant_ids_for_creature(creature_id).length
    def pc_excluded?(creature_id)       = @excluded_pcs.include?(creature_id.to_s)
    def combat_active?                  = !@time_ticks_per_round.nil?

    # ---------- Roster mutations ----------

    # +hidden+: kept from the players' tablets (docs/project/scenes.md → Hidden creatures).
    def add_combatant(creature_id, name_override: nil, hidden: false)
      cid = creature_id.to_s
      raise ArgumentError, 'creature_id is required' if cid.empty?

      entry = blank_combatant(@next_combatant_id, cid, (name_override || '').to_s)
      # A fight has nobody hidden (#start_combat).
      entry[:hidden] = hidden == true && !combat_active?
      # Joining a fight under way: no turn until the Round ends.
      entry[:joining] = true if combat_active?
      @next_combatant_id += 1
      @combatants << entry
      recompute_schedules! if combat_active?
      persist!
      entry.dup
    end

    def remove_combatant(combatant_id)
      idx = @combatants.index { |c| c[:id] == combatant_id }
      return nil unless idx
      removed = @combatants.delete_at(idx)
      # Its casts go with it, and so does the Condition they laid.
      sync_casting_condition(removed[:creature_id])
      clear_granted_for(combatant_id)
      @acting_combatant_id = nil if @acting_combatant_id == combatant_id
      @ended_turns.delete(combatant_id)
      recompute_schedules! if combat_active?
      persist!
      removed.dup
    end

    # Hide a Combatant from the players' tablets, or show it again. Only out
    # of a fight: Start Combat shows everyone. Returns the flag, or nil for an
    # unknown Combatant.
    def set_hidden(combatant_id, hidden)
      c = combatant_for(combatant_id) or return nil
      c[:hidden] = hidden == true && !combat_active?
      persist!
      c[:hidden]
    end

    def hidden_combatant_ids = @combatants.select { |c| c[:hidden] }.map { |c| c[:id] }

    def remove_last_combatant_by_creature_id(creature_id)
      cid = creature_id.to_s
      idx = nil
      @combatants.each_with_index { |c, i| idx = i if c[:creature_id] == cid }
      return nil unless idx
      removed = @combatants[idx]
      remove_combatant(removed[:id])
      removed.dup
    end

    def remove_all_combatants_by_creature_id(creature_id)
      cid = creature_id.to_s
      ids = combatant_ids_for_creature(cid)
      ids.each { |id| remove_combatant(id) }
      ids.length
    end

    # ---------- PC exclusions ----------

    # Replace the exclusion list wholesale. Every supplied ID must
    # resolve to a Player Character (tags include player_character) via
    # creature_lookup; the call is rejected (state unchanged) otherwise.
    def set_pc_exclusions(creature_ids)
      ids = Array(creature_ids).map(&:to_s)
      ids.each do |cid|
        creature = lookup!(cid)
        unless creature && Array(creature.tags).include?('player_character')
          raise ArgumentError, "creature #{cid.inspect} is not a Player Character"
        end
      end
      @excluded_pcs = ids
      ids.each { |cid| remove_all_combatants_by_creature_id(cid) }
      persist!
      @excluded_pcs.dup
    end

    def add_pc_exclusion(creature_id)
      cid = creature_id.to_s
      unless @excluded_pcs.include?(cid)
        @excluded_pcs << cid
        remove_all_combatants_by_creature_id(cid)
      end
      persist!
      @excluded_pcs.dup
    end

    def remove_pc_exclusion(creature_id)
      removed = @excluded_pcs.delete(creature_id.to_s)
      persist! if removed
      @excluded_pcs.dup
    end

    def reconcile_pcs(pc_creature_ids)
      added = []
      Array(pc_creature_ids).each do |id|
        cid = id.to_s
        next if cid.empty? || pc_excluded?(cid) || includes_creature?(cid)
        add_combatant(cid)
        added << cid
      end
      added
    end

    # ---------- Encounter Phase ----------

    # Set the Encounter Phase (the DM's menu dropdown). Ignores an
    # unrecognized value, leaving the current Phase in place. Returns the
    # Phase in effect after the call.
    def set_phase(value)
      p = value.to_s.to_sym
      if PHASES.include?(p)
        if @phase == :combat && p != :combat
          @sheathe_asked = @combatants.map { |c| c[:creature_id].to_s }.uniq
        elsif p == :combat
          @sheathe_asked = []
        end
        @phase = p
        persist!
      end
      @phase
    end

    # Whether this Creature is still to answer *Sheathe your weapons?*.
    def sheathe_asked?(creature_id) = @sheathe_asked.include?(creature_id.to_s)

    def answer_sheathe!(creature_id)
      return unless @sheathe_asked.delete(creature_id.to_s)
      persist!
    end

    def set_current_scene(id)
      @current_scene_id = id && Integer(id)
      persist!
      @current_scene_id
    end

    # ---------- Combat lifecycle ----------

    # Enter Combat mode. Computes Time Ticks Per Round from the
    # Combatants' Tiers and each Combatant's Time Tick Schedule, resets
    # per-Combatant turn state, and captures the Combat Anchor.
    def start_combat
      tiers = @combatants.map { |c| tier_of(c[:creature_id]) }
      @time_ticks_per_round = TimeTicks.ticks_per_round(tiers)
      @time_tick = 1
      @elapsed_time_ticks = 0
      @acting_combatant_id = nil
      @initiative_open = false
      @ended_turns = []
      @turn_returns = []
      ts = current_timestamp
      @combat_anchor = { 'day_index' => ts[:day_index], 'round_of_day' => ts[:round_of_day] }
      @dm_luck_points = 0
      @combatants.each do |c|
        # Whoever is in the fight is in the turn order: nobody stays hidden.
        c[:hidden]              = false
        c[:luck_points]         = 0
        c[:item_luck]           = 0
        c[:item_luck_next]      = 0
        c[:concentration]       = []
        # A Long Cast goes on into the fight: `casting` is left as it is.
        # Combat starts with an empty Combat Pool for everyone; each
        # Combatant refills at the start of their turn (Start of Turn).
        # Storing spent = full pool size makes derived remaining 0.
        c[:combat_pool_spent]   = combat_pool_size_for(c)
        # Nothing is held ready and every thrown weapon is back in hand.
        c[:ready_draw]          = nil
        c[:thrown]              = []
        c[:moved] = c[:stepped] = false
        c[:turn_start]          = []
        c[:started_tick] = c[:upkeep_tick] = c[:ended_tick] = nil
      end
      recompute_schedules!
      persist!
      self
    end

    # Leave Combat mode. Combat-mode fields clear; the roster and PC
    # exclusions persist (the roster survives End Combat by design).
    def end_combat
      @time_ticks_per_round = nil
      @time_tick = nil
      @combat_anchor = nil
      @elapsed_time_ticks = 0
      @acting_combatant_id = nil
      @initiative_open = false
      @ended_turns = []
      @turn_returns = []
      @granted_actions = []
      @area_saves = []
      @dm_luck_points = 0
      # Initiative is per-fight — clear every Combatant's roll so the
      # next combat starts fresh (and Roll Init rolls everyone).
      @combatants.each { |c| c[:initiative_string] = c[:initiative_preroll] = ''; c[:joining] = false }
      # No turns are left to count: a cast counted in turns is ready to finish.
      @combatants.each { |c| c[:casting].each { |e| e[:turns_remaining] = 0 unless e[:ends_on_round] } }
      # Out of a fight every Combat Pool is whole again (author, 2026-12-16).
      @combatants.each { |c| c[:combat_pool_spent] = 0 }
      @combatants.each { |c| c[:item_luck] = c[:item_luck_next] = 0 }
      persist!
      self
    end

    # ---------- Combat Pool ----------

    def get_combat_pool(combatant_id)
      c = find!(combatant_id)
      creature = lookup!(c[:creature_id])
      return 0 unless creature
      conditions_adjusted_pool(c[:creature_id], CombatPool.size_for(creature) + combat_pool_ability_bonus(creature, c[:creature_id]))
    end

    # The pool after the Creature's Conditions (fatigue, stunned, unconscious)
    # and its Major damage.
    def conditions_adjusted_pool(creature_id, size)
      inst = conditions_for(creature_id)
      inst.respond_to?(:adjusted_value) ? inst.adjusted_value(:combat_pool, size) : size
    rescue StandardError
      size
    end

    # Never below 0: Major damage can shrink the pool under what was spent.
    def combat_pool_remaining(combatant_id)
      [get_combat_pool(combatant_id) - find!(combatant_id)[:combat_pool_spent], 0].max
    end

    # Increment combat_pool_spent. Refuses negative amounts or amounts
    # that would overdraw the pool; returns nil on refusal, otherwise
    # the new remaining value.
    def spend_combat_pool(combatant_id, amount)
      return nil if amount.negative?
      c = find!(combatant_id)
      pool = get_combat_pool(combatant_id)
      return nil if amount.positive? && c[:combat_pool_spent] + amount > pool
      c[:combat_pool_spent] += amount
      persist!
      [pool - c[:combat_pool_spent], 0].max
    end

    # The DM sets what is left of a Combat Pool by hand. Returns what is left.
    def set_combat_pool_remaining(combatant_id, remaining)
      c = find!(combatant_id)
      pool = get_combat_pool(combatant_id)
      c[:combat_pool_spent] = pool - remaining.to_i.clamp(0, pool)
      persist!
      pool - c[:combat_pool_spent]
    end

    # Out of combat, any passing of time gives every Combatant its whole
    # Combat Pool back (troubleshooting T-08: "Everytime he passes a round the
    # action dice reset").
    def reset_all_combat_pools
      @combatants.each { |c| c[:combat_pool_spent] = 0 }
      persist!
    end

    def reset_combat_pool(combatant_id)
      find!(combatant_id)[:combat_pool_spent] = 0
      persist!
      get_combat_pool(combatant_id)
    end

    # The current in-world day (Chronicle Timestamp's day_index). Public surface
    # for once-per-day item charges (a Ring of Parry recharges when this passes
    # the day the charge was spent).
    def current_day_index
      current_timestamp[:day_index]
    end

    # Move (turn_action_stub.md → Move): spend a flat number of Combat Pool
    # dice (Config Move Cost) with no other mechanical effect. Returns
    # { ok:, pool_spent:, pool_remaining: }, or { ok: false, error: } when the
    # Combatant is unknown or cannot afford the cost.
    def apply_move(combatant_id, cost: nil)
      return { ok: false, error: 'unknown combatant' } unless combatant_for(combatant_id)
      return { ok: false, error: 'cannot move' } unless can_move?(combatant_id)
      return { ok: false, error: 'took a Five-Foot Step this turn' } if combatant_for(combatant_id)[:stepped]
      cost = cost.nil? ? Config.move_cost : [cost.to_i, 0].max
      remaining = spend_combat_pool(combatant_id, cost)
      return { ok: false, error: 'not enough Combat Pool' } if remaining.nil?
      spend_main_action(combatant_id) # Move is a Main Action
      end_weapon_attacks_only(combatant_id) unless pounces?(combatant_id)
      combatant_for(combatant_id)[:moved] = true
      persist!
      { ok: true, pool_spent: cost, pool_remaining: remaining }
    end

    # Why +combatant_id+ cannot take a Five-Foot Step now, or nil
    # (encounter_design.md → Move): one square, once per turn, never on a turn
    # with a Move.
    def five_foot_step_refusal(combatant_id)
      c = combatant_for(combatant_id) or return 'unknown combatant'
      return 'you cannot move' unless can_move?(combatant_id)
      return 'already taken this turn' if c[:stepped]
      return 'you moved this turn' if c[:moved]
      nil
    end

    # A Free Action: no Combat Pool, no Main Action. The token is moved on the Map.
    def five_foot_step(combatant_id)
      why = five_foot_step_refusal(combatant_id) and return { ok: false, error: why }
      combatant_for(combatant_id)[:stepped] = true
      persist!
      { ok: true }
    end

    # ---------- Rend (talents.yaml → Rend) ----------
    #
    # Once per round, a Claw hit may be held until a second Claw attack on the
    # same target resolves; the two then land as one wound (one Threshold, one
    # Bleed and poison, one Concentration save). A held hit lands alone when the
    # second claw misses, when the DM lands it, or when the turn ends.

    def rend_held(combatant_id)
      c = combatant_for(combatant_id)
      c && c[:rend_held]
    end

    # Rend can be offered on this Claw attack: the attacker has it, has not
    # used it this round and holds no claw already.
    def rend_ready?(combatant_id, weapon_type)
      return false unless weapon_type.to_s == RENDING_WEAPON
      c = combatant_for(combatant_id) or return false
      return false if c[:rend_held] || c[:rend_round] == current_round
      creature = lookup!(c[:creature_id])
      !!(creature.respond_to?(:has_ability) && creature.has_ability('Rend'))
    rescue StandardError
      false
    end

    # The held first claw this attack pairs with: same attacker, same target,
    # a Claw. nil otherwise.
    def rend_pair(combatant_id, payload)
      held = rend_held(combatant_id) or return nil
      return nil unless payload[:weapon_type].to_s == RENDING_WEAPON
      held[:target_id].to_i == payload[:target_id].to_i ? held : nil
    end

    def hold_rend!(combatant_id, **hit)
      c = combatant_for(combatant_id) or return nil
      c[:rend_held]  = hit.merge(target_id: hit[:target_id].to_i)
      c[:rend_round] = current_round
      persist!
      c[:rend_held]
    end

    def release_rend!(combatant_id)
      c = combatant_for(combatant_id) or return nil
      c[:rend_held] = nil
      persist!
    end

    # Land a held first claw by itself. Returns the Severity map, or nil when
    # nothing was held.
    def land_rend!(combatant_id)
      held = rend_held(combatant_id) or return nil
      release_rend!(combatant_id)
      return nil unless combatant_for(held[:target_id])
      out = apply_damage(held[:target_id], held[:damage].to_i, held[:dtype].to_s,
                         threshold: held[:threshold].to_i, extra_resilience: held[:extra_resilience].to_i)
      bleed = held[:bleed].to_i + held[:damage].to_i
      apply_weapon_bleed(held[:target_id], combatant_id, bleed) if held[:damage].to_i.positive?
      apply_weapon_poison(held[:target_id], combatant_id, held[:poison_name], bleed) if held[:damage].to_i.positive?
      persist!
      out[:severity_map]
    end

    # Pounce (modifier_abilities.yaml): a charge leaves the full round attack.
    def pounces?(combatant_id)
      c = combatant_for(combatant_id) or return false
      creature = lookup!(c[:creature_id])
      !!(creature.respond_to?(:has_ability) && creature.has_ability("pounce"))
    rescue StandardError
      false
    end

    # False while a Condition sets the Creature's movement to nothing (held,
    # frozen, pinned).
    def can_move?(combatant_id)
      c = combatant_for(combatant_id) or return false
      conditions_for(c[:creature_id]).adjusted_value('speed', 1).positive?
    end

    # ---------- Break Free (encounter_design.md → Break Free) ----------

    # The Condition a Break Free would end now — { name:, leaves:, turns_left: }
    # — or nil when the Creature carries none it can break free of.
    def break_free_condition(combatant_id)
      c = combatant_for(combatant_id) or return nil
      list = conditions_for(c[:creature_id]).break_free_conditions
      (c[:saved_again] && list.find { |h| !h[:save] }) || list.first
    end

    # True while a Condition leaves the Creature no action but Break Free
    # (frozen, pinned).
    def break_free_only?(combatant_id)
      c = combatant_for(combatant_id) or return false
      conditions_for(c[:creature_id]).flag?('break_free_only')
    end

    # True while a Condition leaves the Creature no action but a Move
    # (nauseated).
    def move_only?(combatant_id)
      c = combatant_for(combatant_id) or return false
      conditions_for(c[:creature_id]).flag?('move_only')
    end

    # ---------- No aggressive actions (encounter_design.md) ----------

    # The Condition that holds the Combatant to no aggressive action (lulled),
    # nil when none does.
    def aggression_barred_by(combatant_id)
      c = combatant_for(combatant_id) or return nil
      conditions_for(c[:creature_id]).effects_flagged('no_aggressive_actions').first
    end

    # The Conditions on the Combatant that end when a hostile action is aimed
    # at it or at one of its allies (lulled).
    def attacked_conditions(combatant_id, ally: false)
      c = combatant_for(combatant_id) or return []
      conditions_for(c[:creature_id]).effects_flagged('ends_when_attacked', ally: ally)
    end

    # Combat Pool a Break Free rolled with +dice+ dice spends: a die each, and
    # never less than the Main Action Minimum.
    def break_free_cost(dice)
      [dice.to_i, Config.main_action_minimum].max
    end

    # A Main Action: the Successes of an Athletics check of +dice+ dice
    # against Break Free Successes, the dice paid from the Combat Pool
    # (+pool+: the Game Master's own figure for them). +luck+: the Luck spent
    # on the check. Freed, the Condition goes and what it leaves takes its
    # place for the turns it had left.
    def break_free(combatant_id, successes:, dice: nil, pool: nil, luck: nil)
      c = combatant_for(combatant_id) or return { ok: false, error: 'unknown combatant' }
      held = break_free_condition(combatant_id) or return { ok: false, error: 'nothing to break free of' }
      return escape_save(c, held, successes: successes, luck: luck) if held[:save]
      cost = pool.nil? ? break_free_cost(dice) : [pool.to_i, 0].max
      remaining = spend_combat_pool(combatant_id, cost)
      return { ok: false, error: 'not enough Combat Pool' } if remaining.nil?
      apply_luck_spends(luck)
      spend_main_action(combatant_id)
      end_weapon_attacks_only(combatant_id)
      freed = successes.to_i >= Config.break_free_successes
      if freed
        inst = conditions_for(c[:creature_id])
        inst.remove_effects_named(held[:name])
        if held[:leaves]
          inst.apply_named_effect(held[:leaves], source_id: "break_free:#{held[:name]}", turns: held[:turns_left])
        end
      end
      { ok: true, freed: freed, condition: held[:name], leaves: (held[:leaves] if freed),
        pool_spent: cost, pool_remaining: remaining }
    end

# Why a Save Again is refused now, nil when it may be rolled: one a turn, and
# the action it costs.
def escape_save_refusal(combatant_id, held)
  c = combatant_for(combatant_id) or return 'unknown combatant'
  left = c[:main_actions_remaining].to_i
  return 'a full turn action needs every Main Action' if !held[:main_action] && left < Config.main_actions_per_turn
  return 'already saved again this turn' if c[:saved_again]
  'needs a Main Action' if left < 1
end

# Save Again (encounter_design.md → Break Free → Save Again): a Main Action
# or a full turn action, no Combat Pool. A made save ends the Condition or
# steps it down, the step keeping the Spell's escape save for the next turn.
def escape_save(c, held, successes:, luck: nil)
  refusal = escape_save_refusal(c[:id], held)
  return { ok: false, error: refusal } if refusal
  apply_luck_spends(luck)
  c[:main_actions_remaining] = held[:main_action] ? c[:main_actions_remaining].to_i - 1 : 0
  c[:saved_again] = true
  end_weapon_attacks_only(c[:id])
  freed = successes.to_i >= DiceResolution.config.default_success_threshold
  if freed
    inst = conditions_for(c[:creature_id])
    inst.remove_effects_named(held[:name])
    if held[:leaves]
      inst.apply_named_effect(held[:leaves], source_id: "escape:#{held[:leaves]}", turns: held[:turns_left],
                                             metadata: { 'escape' => held[:escape] })
    end
  end
  persist!
  { ok: true, freed: freed, saved: true, condition: held[:name], leaves: (held[:leaves] if freed),
    pool_spent: 0, pool_remaining: combat_pool_remaining(c[:id]) }
end

    # ---------- Draw (encounter_design.md → Draw) ----------
    #
    # `piece` is what the weapon draws (Encounter::Draw.piece), nil for a
    # weapon that draws nothing.

    # An attack with this weapon needs nothing drawn first: its piece is held
    # ready, or it is a thrown weapon still in the hand it began the Combat in.
    def drawn?(combatant_id, piece)
      return true unless piece
      c = combatant_for(combatant_id) or return true
      key = piece[:key].to_s
      c[:ready_draw] == key || (!!piece[:thrown] && !Array(c[:thrown]).include?(key))
    end

    # Combat Pool dice the draw adds to an attack's Speed.
    def draw_cost_for(combatant_id, piece)
      drawn?(combatant_id, piece) ? 0 : draw_price(combatant_id, piece)
    end

    # The Draw Cost, less what a Feat takes off it (Rapid Shot).
    def draw_price(combatant_id, piece)
      c = combatant_for(combatant_id)
      Feats.draw_cost(c && (lookup!(c[:creature_id]) rescue nil), piece, Config.draw_cost)
    end

    # The key of the piece a Combatant holds ready, or nil.
    def ready_draw(combatant_id)
      c = combatant_for(combatant_id) or return nil
      c[:ready_draw]
    end

    # Draw in advance, a Free Action: spend the Draw Cost and hold the piece
    # ready until it is used. Only one piece is held, so it replaces any other.
    def draw(combatant_id, piece)
      c = combatant_for(combatant_id) or return { ok: false, error: 'unknown combatant' }
      return { ok: false, error: 'nothing to draw' } unless piece
      return { ok: false, error: "#{piece[:label]} is already in hand" } if drawn?(combatant_id, piece)
      cost = draw_price(combatant_id, piece)
      remaining = spend_combat_pool(combatant_id, cost)
      return { ok: false, error: 'not enough Combat Pool' } if remaining.nil?
      c[:ready_draw] = piece[:key].to_s
      persist!
      { ok: true, pool_spent: cost, pool_remaining: remaining }
    end

    # An attack was made with this weapon. The piece it used is gone: the one
    # held ready, or one drawn for the attack, which put any other piece away.
    # A thrown weapon thrown from the hand it began in leaves what is held
    # ready alone. Either way a thrown weapon is no longer in hand.
    def use_draw(combatant_id, piece)
      return unless piece
      c = combatant_for(combatant_id) or return
      key = piece[:key].to_s
      from_hand = !!piece[:thrown] && !Array(c[:thrown]).include?(key)
      c[:ready_draw] = nil if c[:ready_draw] == key || !from_hand
      c[:thrown] = Array(c[:thrown]) | [key] if piece[:thrown]
      persist!
    end

    # Debit a Combatant's per-turn Luck Points (clamped at zero). One Luck is
    # spent per reroll. Returns the remaining Luck.
    def spend_luck(combatant_id, amount)
      amt = amount.to_i
      c = combatant_for(combatant_id)
      return 0 unless c
      return c[:luck_points].to_i if amt <= 0
      c[:luck_points] = [c[:luck_points].to_i - amt, 0].max
      persist!
      c[:luck_points]
    end

    # Grant per-turn Luck Points to a Combatant (e.g. a Bardic Inspiration
    # discharge). Returns the new Luck total.
    def grant_luck(combatant_id, amount)
      c = combatant_for(combatant_id) or return nil
      c[:luck_points] = c[:luck_points].to_i + [amount.to_i, 0].max
      persist!
      c[:luck_points]
    end

    # Grant Luck Points to the DM's Combat-level pool (the DM is "player id
    # null"). Unlike a Combatant's per-turn Luck, DM Luck persists across turns
    # and rounds — it clears only at End Combat. Returns the new total.
    def grant_dm_luck(amount)
      @dm_luck_points += [amount.to_i, 0].max
      persist!
      @dm_luck_points
    end

    # Debit the DM's Luck pool (clamped at zero). Returns the remaining total.
    def spend_dm_luck(amount)
      amt = amount.to_i
      return @dm_luck_points if amt <= 0
      @dm_luck_points = [@dm_luck_points - amt, 0].max
      persist!
      @dm_luck_points
    end

    # Spend the Luck source chosen for an attack (commit only). `luck` is
    # `{ source_id, amount }` from the attack payload: `source_id == 'self'`
    # debits the attacker's own Luck Points; any other id is an ally Bard
    # whose Bardic Inspiration Reservoir is discharged by `amount` (the
    # Reaction). The reroll itself was applied client-side, so no Luck Points
    # are granted here — only the source is debited.
    def apply_attack_luck(attacker_id, luck)
      return unless luck.is_a?(Hash)
      amt = luck[:amount].to_i
      return unless amt.positive?
      if luck[:source_id].to_s == 'self'
        spend_luck(attacker_id, amt)
      else
        c = combatant_for(luck[:source_id].to_i) or return
        entry = c[:concentration].find { |e| e[:mode] == 'reservoir' && e[:reservoir].to_i.positive? } or return
        discharge_reservoir(c[:id], entry[:spell_name], amt)
      end
    end

    # Spend the Luck sources chosen during a Check's Luck steps (commit only).
    # `spends` is a list of `{ source_id, amount }`: a null/"dm" source_id
    # debits the DM's Luck pool (player id null); any other id is a Combatant
    # whose Bardic Inspiration Reservoir is discharged by `amount` (a Reaction).
    # The reroll itself is applied client-side as the DM rolls; here we only
    # debit each source by the amount it committed.
    def apply_luck_spends(spends)
      Array(spends).each do |raw|
        s   = deep_symbolize(raw)
        amt = s[:amount].to_i
        next unless amt.positive?
        sid = s[:source_id]
        if sid.nil? || sid.to_s.empty? || sid.to_s == 'dm'
          spend_dm_luck(amt)
        elsif sid.to_s.start_with?('item:')
          next # on every attack of the turn: nothing to debit
        else
          c = combatant_for(sid.to_i) or next
          if c[:luck_points].to_i.positive?
            spend_luck(c[:id], amt)
            next
          end
          entry = c[:concentration].find { |e| e[:mode] == 'reservoir' && e[:reservoir].to_i.positive? } or next
          discharge_reservoir(c[:id], entry[:spell_name], amt)
        end
      end
    end

    # Discharge `amount` dice from a Combatant's reservoir-mode Concentration
    # (Bardic Inspiration) and grant that many Luck Points to the target
    # Creature — self or any ally — per the Ability's Discharge effect
    # (abilities_design.md → Reservoir Discharge). The discharge is a Reaction,
    # so it can fire on any Creature's turn. Returns a result hash.
    def discharge_luck_reservoir(combatant_id, target_id, amount, spell_name: 'Bardic Inspiration')
      amt = amount.to_i
      return { ok: false, error: 'amount must be positive' } if amt <= 0
      return { ok: false, error: 'unknown target' } unless combatant_for(target_id)
      entry = discharge_reservoir(combatant_id, spell_name, amt)
      return { ok: false, error: 'not enough Reservoir to discharge' } unless entry
      luck = grant_luck(target_id, amt)
      { ok: true, granted: amt, target_id: target_id, target_luck: luck,
        reservoir: entry[:reservoir], spell_name: spell_name }
    end

    # ---------- Initiative ----------

    # Roll (or set) Initiative Strings. See encounter_design.md → Reroll
    # Initiative. `luck_insight` maps Combat ID → [luck, insight];
    # `prerolled_initiatives` maps Combat ID → string (skips the roll);
    # `missing_only` restricts random rolls to Combatants with an empty
    # Initiative String. `roller` is injectable for tests.
    def reroll_initiative(luck_insight: {}, prerolled_initiatives: {}, missing_only: false,
                          roller: Initiative.method(:default_roll))
      @combatants.each do |c|
        if prerolled_initiatives.key?(c[:id])
          c[:initiative_string] = prerolled_initiatives[c[:id]].to_s
          next
        end
        next if missing_only && !c[:initiative_string].to_s.empty?

        creature = lookup!(c[:creature_id])
        next unless creature
        count = Initiative.dice_count_for(creature)
        luck, insight = luck_insight[c[:id]] || [0, 0]
        # Improved Initiative raises a die of the roll as Luck left it.
        c[:initiative_string] = Initiative.resolve(roller.call(count), luck: luck, insight: insight, roller: roller) do |dice|
          Feats.raise_initiative(creature, dice, Initiative.die_size)
        end
      end
      persist!
      self
    end

    # Roll every Combatant's Initiative at Start Combat, held back until shown
    # (encounter_design.md → Rolling Initiative). +places+ maps Combat ID → the
    # place in the order the DM fudged it to (InitiativeFudge).
    def seed_initiative(places = {}, roller: Initiative.method(:default_roll))
      rolls = @combatants.each_with_object({}) do |c, h|
        creature = lookup!(c[:creature_id]) or next
        h[c[:id]] = Feats.raise_initiative(creature, roller.call(Initiative.dice_count_for(creature)), Initiative.die_size)
      end
      rolls = InitiativeFudge.apply(rolls, places.transform_keys(&:to_i))
      @combatants.each do |c|
        c[:initiative_string]  = ''
        c[:initiative_preroll] = rolls[c[:id]] ? DiceResolution.dice_result_string(rolls[c[:id]]) : ''
      end
      @initiative_open = true
      persist!
      self
    end

    # Combat has started and someone's rolled Initiative is still held back.
    def initiative_pending?
      combat_active? && @combatants.any? { |c| c[:initiative_string].to_s.empty? && !c[:initiative_preroll].to_s.empty? }
    end

    # From Start Combat until the DM starts the first turn: the rolls stay on screen.
    def initiative_open? = combat_active? && @initiative_open

    # Every roll is shown and the first turn waits on the DM's Start Combat.
    def initiative_ready? = initiative_open? && !initiative_pending?

    def close_initiative!
      @initiative_open = false
      persist!
    end

    def initiative_pending_for?(combatant_id)
      c = combatant_for(combatant_id)
      !!(c && combat_active? && c[:initiative_string].to_s.empty? && !c[:initiative_preroll].to_s.empty?)
    end

    # Show the held-back rolls of +ids+ (every one still held: nil). Returns
    # { Combat ID => [die values] } for the dice the tablet throws.
    def reveal_initiative(ids = nil)
      shown = {}
      @combatants.each do |c|
        next unless ids.nil? || ids.include?(c[:id])
        next unless c[:initiative_string].to_s.empty? && !c[:initiative_preroll].to_s.empty?
        c[:initiative_string] = c[:initiative_preroll]
        shown[c[:id]] = Initiative.decode(c[:initiative_string])
      end
      persist!
      shown
    end

    # ---------- Turn order ----------

    # Combatants acting at a given Time Tick, sorted by Initiative String
    # descending (ASCII), ties broken by Combat ID ascending. Combatants
    # who have not rolled Initiative (empty string) sort last, matching the
    # Combat Tracker's display order so "the bottom of the tracker" is also
    # the last to act.
    def acting_combatants(tick = @time_tick)
      @combatants
        .select { |c| Array(c[:time_tick_schedule]).include?(tick) }
        # Who joins a fight under way waits for the Round to end (encounter_design.md → Add Combatant).
        .reject { |c| c[:joining] }
        .sort_by { |c| turn_sort_key(c) }
    end

    # Set one Combatant's Initiative String from a raw value (parsed to
    # valid die-result characters, sorted descending). Returns the
    # normalized string, or nil if the Combatant doesn't exist.
    def set_initiative(combatant_id, raw)
      c = combatant_for(combatant_id) or return nil
      c[:initiative_string] = Initiative.normalize_string(raw)
      persist!
      c[:initiative_string]
    end

    def set_acting_combatant(combatant_id)
      return nil unless @combatants.any? { |c| c[:id] == combatant_id }
      # Naming who acts starts the fight: Initiative comes off the screens.
      @initiative_open = false
      unless @acting_combatant_id == combatant_id
        hand_turn_to(combatant_id)
        # The DM names who acts: nobody waits for a turn given back any more.
        @turn_returns = []
      end
      @acting_combatant_id = combatant_id
      persist!
      combatant_id
    end

    # A turn does not begin by itself: the DM starts it (start_turn), and
    # until then its Combatant acts on nothing (encounter_design.md →
    # Start Turn).
    def await_turn_start(combatant_id, upkeep_done: false)
      c = combatant_for(combatant_id) or return
      c[:turn_started] = false
      c[:turn_ending]  = false
      c[:upkeep_done]  = upkeep_done
      c[:turn_saves]   = {}
    end

    # The turn passes to a Combatant. What the start and the end of a turn
    # do happens once a Time Tick: a turn already started in this one — the
    # DM stepping back to a Combatant that has acted — goes on as it was
    # left, and asks for no Start Turn.
    def hand_turn_to(combatant_id)
      c = combatant_for(combatant_id) or return
      if c[:started_tick] == @elapsed_time_ticks
        c[:turn_started] = true
        c[:turn_ending]  = false
      else
        await_turn_start(combatant_id, upkeep_done: c[:upkeep_tick] == @elapsed_time_ticks)
      end
    end

    def turn_started?(combatant_id)
      c = combatant_for(combatant_id)
      c ? c[:turn_started] != false : true
    end

    # True while a turn that is over waits on its end of turn saves
    # (encounter_design.md → Saves at the end of a turn).
    def turn_ending?(combatant_id)
      c = combatant_for(combatant_id)
      !!(c && c[:turn_ending] && combat_active? && combatant_id == @acting_combatant_id && turn_started?(combatant_id))
    end

    # The Combatant may act: its turn has started, and is not waiting to end.
    def turn_under_way?(combatant_id) = turn_started?(combatant_id) && !turn_ending?(combatant_id)

    # The Acting Combatant's turn is over but for the saves it owes at its
    # end. False when it owes none, and the turn can simply end.
    def hold_turn_end(combatant_id)
      return false unless turn_under_way?(combatant_id) && end_of_turn_saves?(combatant_id)
      c = combatant_for(combatant_id)
      c[:turn_ending] = true
      c[:turn_saves]  = {}
      persist!
      true
    end

    # A turn given back, or stepped back to, has had its end already.
    def end_of_turn_saves?(combatant_id)
      return false unless combat_active? && combatant_id == @acting_combatant_id && @turn_returns.empty?
      c = combatant_for(combatant_id) or return false
      return false if c[:ended_tick] == @elapsed_time_ticks || creature_dead?(combatant_id)
      conditions_for(c[:creature_id]).free_saves(current_round: current_abs_round, at: 'end of turn').any?
    end

    # The DM starts the Acting Combatant's turn. Returns the upkeep, nil
    # when it is not that Combatant's turn or the turn has begun already.
    def start_turn(combatant_id)
      return nil unless @acting_combatant_id == combatant_id && !turn_started?(combatant_id)
      c = combatant_for(combatant_id)
      upkeep = begin_turn_for(combatant_id, upkeep: c[:upkeep_done] ? {} : nil)
      # The upkeep can drop the Combatant whose turn it is (Burning).
      end_channels_and_casts_of_those_who_cannot_act
      persist!
      upkeep
    end

    # Advance to the next Combatant, applying Per-Turn Cleanup to the
    # outgoing one and crossing Time Ticks / Rounds as needed. Only the Dead
    # are passed over: a Creature that cannot act still has its turn, which
    # the DM starts or automates (encounter_design.md → Automate Turn).
    def advance_turn
      # Turns only advance once Combat has started (initiative rolled, Time
      # Ticks seeded). Before that @time_tick is nil, so advancing a turn — e.g.
      # the End Turn button showing in the Combat phase before Start Combat —
      # must no-op rather than crash on nil Time-Tick arithmetic.
      return nil unless combat_active?
      # A turn ended before it was started still happens to its Creature.
      start_turn(@acting_combatant_id) if @acting_combatant_id
      end_channels_and_casts_of_those_who_cannot_act
      out = @acting_combatant_id && combatant_for(@acting_combatant_id)
      if out && !@turn_returns.empty?
        end_turn_given_back(out)
      # A turn the DM stepped back to has been ended once already.
      elsif out && out[:ended_tick] != @elapsed_time_ticks
        apply_per_turn_cleanup(out[:id])
        out[:ended_tick] = @elapsed_time_ticks
      end
      out[:turn_ending] = false if out
      note_ended_turn(out[:id]) if out
      # What a Save did is shown until the turn it was rolled in ends.
      @area_saves.reject! { |s| s[:result] }
      unless resume_waiting_turn
        guard = 0
        loop do
          guard += 1
          break if guard > (@combatants.length + 1) * (@time_ticks_per_round || 1) + 2
          order = acting_combatants
          idx = order.index { |c| c[:id] == @acting_combatant_id }
          nxt = idx ? order[idx + 1] : order.first
          if nxt.nil?
            advance_time_tick
            nxt = acting_combatants.first
          end
          if nxt.nil?
            @acting_combatant_id = nil
            break
          end
          @acting_combatant_id = nxt[:id]
          break unless creature_dead?(nxt[:id])
          # Its turn has come round all the same: what lasts until the start
          # of its next turn (its Luck) ends here.
          apply_per_turn_setup(nxt[:id])
        end
        hand_turn_to(@acting_combatant_id) if @acting_combatant_id
      end
      persist!
      @acting_combatant_id
    end

    # ---------- Back A Turn ----------

    # The Combatant Back A Turn gives the turn back to: the one whose turn
    # ended last. Nil when none has ended, when it is dead, or when its next
    # turn is under way already (it is acting as it is).
    def back_turn_to
      return nil unless combat_active?
      id = @ended_turns.last
      return nil unless id && combatant_for(id)
      return nil if id == @acting_combatant_id && turn_started?(id)
      return nil if @turn_returns.any? { |r| r[:id] == id && r[:started] }
      (creature_dead?(id) rescue false) ? nil : id
    end

    # The turn goes back to that Combatant with its Main Actions granted anew:
    # nothing else is refilled, started or undone. Who was up waits, and has
    # the turn again when this one ends (advance_turn). Returns the Combat ID,
    # or nil.
    def back_turn
      id = back_turn_to or return nil
      @ended_turns.pop
      up = @acting_combatant_id && combatant_for(@acting_combatant_id)
      # Pushed with nobody up too: it is what marks the turn as given back.
      @turn_returns << { id: up && up[:id], started: !up.nil? && up[:turn_started] != false }
      @acting_combatant_id = id
      c = combatant_for(id)
      c[:turn_started] = true
      c[:turn_ending]  = false
      c[:main_actions_remaining] = main_actions_for(c[:creature_id])
      c[:saved_again] = false
      persist!
      id
    end

    # The Combatants whose turns come before this Combatant's next one, in
    # order, starting with the Acting Combatant (encounter_design.md → Turns
    # Before). Walks the order advance_turn steps through — the rest of this
    # Time Tick, then each Tick after it — leaving out the Dead, which
    # advance_turn passes over. One entry per turn. Empty on the
    # Combatant's own turn; nil when nobody is acting or it has no turn coming.
    def turns_before(combatant_id)
      return nil unless combat_active? && @acting_combatant_id
      return [] if @acting_combatant_id == combatant_id
      ahead = [@acting_combatant_id]
      from  = @acting_combatant_id
      # While a turn given back goes on (back_turn), who waits acts next and
      # the order carries on from them.
      @turn_returns.reverse_each do |waiting|
        next unless combatant_for(waiting[:id])
        return ahead if waiting[:id] == combatant_id
        from = waiting[:id]
        ahead << from unless (creature_dead?(from) rescue false)
      end
      order = acting_combatants(@time_tick)
      at    = order.index { |c| c[:id] == from }
      queue = at ? order[(at + 1)..] : order
      tick  = @time_tick
      (@time_ticks_per_round + 1).times do
        queue.each do |c|
          return ahead if c[:id] == combatant_id
          ahead << c[:id] unless (creature_dead?(c[:id]) rescue false)
        end
        tick  = tick >= @time_ticks_per_round ? 1 : tick + 1
        queue = acting_combatants(tick)
      end
      nil
    end

    # Apply Per-Turn Setup to the incoming Combatant: reset per-turn
    # Concentration Reservoirs to 0 (persistent reservoirs untouched).
    def apply_per_turn_setup(combatant_id)
      c = combatant_for(combatant_id)
      return unless c
      c[:concentration].each do |e|
        e[:reservoir] = 0 if e[:reservoir_reset] == 'per_turn'
      end
      # A Luck pool lasts until the start of its holder's next turn: it is
      # spent as Reactions on other creatures' turns (talents.yaml → Bardic Inspiration).
      c[:luck_points] = 0
      c[:item_luck] = c[:item_luck_next].to_i
      c[:item_luck_next] = 0
    end

    def advance_time_tick
      @time_tick += 1
      @elapsed_time_ticks += 1
      if @time_tick > @time_ticks_per_round
        @time_tick = 1
        notify_round_elapsed
        # Those who joined during the Round roll now, unseen, and take their places.
        joined = @combatants.select { |c| c[:joining] }
        joined.each { |c| c[:joining] = false }
        reroll_initiative(prerolled_initiatives: {}, missing_only: true) unless joined.empty?
      end
      @acting_combatant_id = acting_combatants.first&.dig(:id)
      persist!
      @time_tick
    end

    # ---------- Drift / Round label ----------

    # True iff the elapsed-Time-Tick-implied Round disagrees with
    # Chronicle's current Round. Compared as absolute rounds
    # (day_index × Rounds Per Day + round_of_day) so a Day rollover
    # between Combat ticks does not spuriously read as stale.
    def stale?
      return false if @combat_anchor.nil?
      rpd = rounds_per_day
      anchor_day = Integer(@combat_anchor['day_index'] || @combat_anchor[:day_index] || 0)
      anchor_rod = Integer(@combat_anchor['round_of_day'] || @combat_anchor[:round_of_day] || 0)
      expected_abs = (anchor_day * rpd) + anchor_rod + (@elapsed_time_ticks / (@time_ticks_per_round || 1))
      ts = current_timestamp
      current_abs = (ts[:day_index] * rpd) + ts[:round_of_day]
      expected_abs != current_abs
    end

    # 1-based cumulative tick = elapsed + 1. Round / sub-tick per
    # encounter_tests.md "Round label" formula.
    def round_label
      return nil unless combat_active?
      tpr = @time_ticks_per_round
      cumulative = @elapsed_time_ticks + 1
      round = ((cumulative - 1) / tpr) + 1
      sub   = (cumulative - 1) % tpr
      tpr == 1 ? "Round #{round}" : "Round #{round} #{sub}/#{tpr}"
    end

    # Current Round number (1-based), inferred from elapsed Time Ticks.
    def round_number
      return 0 unless combat_active?
      (@elapsed_time_ticks / (@time_ticks_per_round || 1)) + 1
    end

    # The Round's turn order: every Combatant once, by their first scheduled
    # Time Tick, then un-rolled last, then Initiative String (descending),
    # then Combat ID — matching the Combat Tracker's display order.
    def round_turn_order
      @combatants.sort_by do |c|
        first_tick = Array(c[:time_tick_schedule]).min || 9_999
        [first_tick, *turn_sort_key(c)]
      end
    end

    # Does this Combatant still have a turn coming this Round — i.e. it has
    # not yet acted? True when it sits later in the Round's turn order than
    # the Acting Combatant. Before Initiative is seated (no Acting
    # Combatant) nobody has acted, so every Combatant's turn is still
    # pending. The Acting Combatant itself counts as already-acting (its
    # next turn is next Round).
    def turn_pending_this_round?(combatant_id)
      return false unless combat_active?
      return true if @acting_combatant_id.nil?
      order = round_turn_order.map { |c| c[:id] }
      ai = order.index(@acting_combatant_id)
      ti = order.index(combatant_id)
      return false if ai.nil? || ti.nil?
      ti > ai
    end

    # Is this Combatant Unaware (has not yet acted in the Combat)? Inferred,
    # not stored: a Combatant is Unaware only in Round 1, before its first
    # turn comes up — i.e. its turn is still pending this Round. From Round
    # 2 on everyone has acted at least once.
    def unaware?(combatant_id)
      round_number == 1 && turn_pending_this_round?(combatant_id)
    end

    # ---------- Damage ----------

    # Apply Damage → Severity Calculation → Conditions, then trigger one
    # Concentration Save per held Concentration / Casting entry.
    #
    # `save_resolver` is a proc called once per entry with
    # { spell_name:, cast_skill:, penalty:, kind: } and returning a
    # truthy value when the save passes. The default passes every save
    # (no breakage) until a Check Resolution engine is wired in. On a
    # failed save the matching Concentration ends / Long Cast cancels
    # with reason: damage; those notifications are returned for dispatch.
    def apply_damage(combatant_id, raw, type, threshold: nil, save_resolver: ->(_) { true }, extra_resilience: 0, split: nil)
      c = find!(combatant_id)
      creature = lookup!(c[:creature_id])
      # `extra_resilience` is a one-shot Damage Resilience for this hit only
      # (Danger Sense), on top of the defender's armor + active Conditions.
      resilience = defender_damage_resilience(creature) + condition_resilience(c[:creature_id]) + extra_resilience.to_i

      result = Severity.compute(raw: raw, type: type, threshold: threshold,
                                damage_resilience: resilience, target_tags: damage_tags(creature), split: split)
      inst = conditions_for(c[:creature_id])
      inst.apply_hit_point_damage(result[:severity_map]) unless result[:severity_map].empty?
      result[:side_effects].each do |fx|
        case fx[:kind]
        when 'acid' then inst.apply_acid_damage(fx[:amount])
        when 'inflict' then inflict_by_type(combatant_id, inst, fx, type)
        when 'corrode_armor' then corrode_armor(combatant_id, fx[:amount])
        when 'heal'
          healed = inst.apply_heal(major: fx[:amount]).values.sum
          DamageFeed.affliction(combatant_id, "Healed #{healed}") if healed.positive?
        end
      end

      damage_dealt = result[:severity_map].values.sum
      DamageFeed.damage(combatant_id, damage_dealt, type)
      # Fire cauterizes: constant + the Fire damage dealt comes off Bleeding.
      bleed_reduced = 0
      result[:side_effects].each do |fx|
        next unless fx[:kind] == 'reduce_bleeding' && damage_dealt.positive?
        bleed_reduced += inst.reduce_affliction_potency('bleeding', fx[:constant].to_i + damage_dealt)
      end
      DamageFeed.affliction(combatant_id, "Bleeding \u2212#{bleed_reduced}") if bleed_reduced.positive?
      # Unhealed acid/fire *hit-point damage* suppresses Regeneration (see
      # Conditions). This is the damage actually dealt by the hit — distinct
      # from the acid_counter, which is a separate lingering-corrosion pool.
      if damage_dealt.positive? && regen_blocking_type?(type)
        inst.apply_elemental_wound(damage_dealt)
      end
      notifications = trigger_concentration_saves(c, damage_dealt, save_resolver)
      gain_item_luck(c) if damage_dealt.positive?

      { severity_map: result[:severity_map], side_effects: result[:side_effects],
        concentration_notifications: notifications, bleed_reduced: bleed_reduced }
    end

    # Luck an Item gives a wearer damaged in Combat, on each of its own attacks
    # in its next turn (equipment_design.md → Named Items).
    def gain_item_luck(c)
      return unless combat_active?
      _, amount = Equipment::NamedItems.equipped(c[:creature_id], 'luck_on_damage')
      return unless amount.to_i.positive?
      c[:item_luck_next] = amount.to_i
      persist!
    end

    def item_luck(c)
      combat_active? && c[:id] == @acting_combatant_id && c[:turn_started] ? c[:item_luck].to_i : 0
    end

    # What a Damage Type does besides its damage: shock, or a Condition for a
    # count of the target's own turns.
    def inflict_by_type(combatant_id, inst, fx, type)
      if fx[:effect] == 'shock'
        inst.state.shock += fx[:amount]
        DamageFeed.affliction(combatant_id, "Shock +#{fx[:amount]}")
      elsif inst.respond_to?(:apply_named_effect)
        inst.apply_named_effect(fx[:effect], source_id: "damage:#{type}", turns: own_turns(combatant_id, fx[:turns]))
        DamageFeed.affliction(combatant_id, fx[:effect].split('_').map(&:capitalize).join(' '))
      end
    end

    # Acid on the armor its target wears (equipment_design.md → Hardness and
    # durability): the hit less its hardness, the acid counter's rounds whole.
    def corrode_armor(combatant_id, amount, ignore_hardness: false)
      c = combatant_for(combatant_id) or return nil
      out = Equipment.instance.damage_armor("creature:#{c[:creature_id]}", amount.to_i, ignore_hardness: ignore_hardness)
      return nil unless out
      note = out[:state] ? " (#{out[:state]})" : ''
      DamageFeed.affliction(combatant_id, "#{out[:name]} \u2212#{out[:lost]} durability#{note}")
      out
    end

    # Whether a Damage Type is one whose unhealed damage shuts down
    # Regeneration: fire or acid.
    def regen_blocking_type?(type)
      t = type.to_s.downcase
      t.include?('fire') || t.include?('acid')
    end

    # Set-Value Spend translation (encounter_design.md → Operations).
    # Prerolling N dice on a Roll with Dice Cap D spends N × Set Value
    # Spend Ratio extra dice from the pool and builds a Roll with
    # dice_count = D - N and preroll = +N. Refuses N > Dice Cap or an
    # overdraw. Returns { dice_count:, preroll: } or nil on refusal.
    def set_value_spend(combatant_id, dice_cap:, preroll_count:)
      return nil if preroll_count.negative? || preroll_count > dice_cap
      cost = preroll_count * Config.set_value_spend_ratio
      return nil if spend_combat_pool(combatant_id, cost).nil?
      { dice_count: dice_cap - preroll_count, preroll: preroll_count }
    end

    # Apply Falling Damage per encounter_design.md.
    def apply_falling_damage(combatant_id, fall_distance, modifier: 0, acrobatics_successes: 0)
      per10 = [Config.falling_damage_per_10_feet + modifier, 0].max
      raw = (fall_distance / Config.falling_damage_distance_step) * per10
      raw = [raw - acrobatics_successes, 0].max
      DamageFeed.from(label: 'Falling') do
        apply_damage(combatant_id, raw, 'physical', threshold: Config.falling_damage_threshold)
      end
    end

    # ---------- Resolve Attack payload ----------

    # Consume the turn-flow payload (turn_action_stub.md → Confirm
    # payload): spend Combat Pool for every participant — the weapon's flat
    # Speed cost plus one per die rolled (Speed + dice, not Speed × dice) —
    # sum Supporting DoIS minus Opposing DoIS, and apply damage when the
    # net DoS reaches the Default Success Threshold (a hit). Successes are pre-rolled by the client and
    # carried in the payload. Returns { hit:, damage:, severity_map:, net_dos: }.
    #
    # Payload (symbol or string keys):
    #   target_id, attack_kind ('melee'|'ranged'|'spell', default melee),
    #   weapon:   { damage_types:, threshold:, base_damage: } (optional;
    #             falls back to damage_bonus + 'physical'),
    #   damage_bonus,
    #   attacker: { id, dice, speed, successes },
    #   defense:  { choice, id, dice, speed, successes },  # "none" skips;
    #             Dodge costs no Combat Pool; ineligible defenses reject,
    #   allies:   [ { id, dice, speed, successes }, ... ]
    def resolve_attack_payload(payload)
      p = deep_symbolize(payload)
      attacker = p[:attacker] || {}
      defense  = p[:defense]  || {}
      allies   = Array(p[:allies])
      attack_kind = (p[:attack_kind] || 'melee').to_s
      weapon = p[:weapon] || {}
      # commit:false runs a non-mutating preview — same numbers, but no Combat
      # Pool spent and no damage / bleed applied. The turn-action panel uses it
      # to show the result before the DM commits (a second Confirm).
      commit = p.fetch(:commit, true) != false

      # Reject an ineligible Defensive Action before spending anything.
      choice = defense[:choice].to_s
      # Better Lucky Than Good is a Reaction, not a Defensive Action: it spends
      # Mana and halves the attacker's dice (already done client-side) but rolls
      # no defense and costs no Combat Pool — so it nets no Successes and is not
      # in the eligibility table.
      better_lucky = (choice == 'better_lucky')
      declared = !(choice.empty? || choice == 'none' || defense.empty? || better_lucky)
      if declared && !Attack.defense_eligible?(choice, attack_kind)
        return { ok: false, error: "#{choice} is not eligible against a #{attack_kind} attack",
                 damage: 0, severity_map: {}, net_dos: 0, bleed: 0, pool_spends: [] }
      end

      # Post-roll defender Reactions (Danger Sense / Primal Tenacity), each a
      # one-shot Modifier on this single attack: Danger Sense adds Damage
      # Resilience (a wider Severity bucket), Primal Tenacity adds Damage
      # Reduction (subtracted from the damage). Specs are enriched route-side.
      reactions    = Array(p[:defender_reactions])
      extra_resil  = reactions.select { |r| r[:target].to_s == 'damage_resilience' }.sum { |r| r[:amount].to_i }
      extra_reduce = reactions.select { |r| r[:target].to_s == 'damage_reduction' }.sum { |r| r[:amount].to_i }

      # Combat Pool each participant spends (Speed + dice). Dodge (a Saving
      # Throw) spends none. Reported either way; only applied on commit.
      # DM overrides from the result panel's editable fields (commit only).
      over = p[:override] || {}

      pool_spends = []
      # A spell's free attack (Spiritual Weapon) covers its dice; only the
      # dice the caster adds on top come from the Combat Pool.
      free_atk = (p[:free_attack] || {})[:dice].to_i
      if attacker[:id] && !p[:free_attacker_pool]
        pool_spends << { id: attacker[:id], amount: [pool_cost(attacker) - free_atk, 0].max }
      end
      allies.each { |a| pool_spends << { id: a[:id], amount: pool_cost(a) } if a[:id] }
      opposing = 0
      if declared
        if Attack.defense_spec(choice)[:pool_cost] && defense[:id]
          pool_spends << { id: defense[:id], amount: pool_cost(defense) }
        end
        opposing = defense[:successes].to_i
      end
      # A shielding caster (Shield of Faith / the Shield spell) defends the target
      # as an extra Opposing Roll. Its Successes subtract from the attack like any
      # defense. The block dice come from the shield's source: a Combat-Pool block
      # (Shield) folds into pool_spends; a Reservoir block (Shield of Faith) is
      # discharged on commit.
      shield = p[:shield] || {}
      opposing += shield[:successes].to_i if shield[:id]
      shield_pool = shield[:id] && shield[:dice_source].to_s == 'combat_pool' && shield[:dice].to_i.positive?
      pool_spends << { id: shield[:id], amount: [shield[:dice].to_i - shield[:free_dice].to_i, 0].max } if shield_pool
      # Timely Inspiration: each Bard's casting Roll is one more Opposing Roll,
      # paid from their Combat Pool and Mana (abilities_design.md → Timely Inspiration).
      inspiration = Array(p[:inspiration]).select { |x| x[:id] && x[:dice].to_i.positive? }
      inspiration.each do |x|
        opposing += x[:successes].to_i
        pool_spends << { id: x[:id], amount: x[:dice].to_i }
      end
      inspiration.each { |x| spend_reaction_mana(x[:id], x[:mana_cost].to_i) } if commit
      if commit
        record_free_use!(attacker[:id], p[:active_spell_name], :attack, target_id: p[:target_id]) if free_atk.positive?
        record_free_use!(shield[:id], shield[:spell_name], :block) if shield[:id] && shield[:free_dice].to_i.positive?
      end
      pool_spends = apply_pool_override(pool_spends, over[:pool_spends])
      pool_spends.each { |s| spend_combat_pool(s[:id], s[:amount].to_i) } if commit
      use_draw(attacker[:id], attacker[:draw]) if commit && attacker[:id]
      if commit && shield[:id] && shield[:dice].to_i.positive? && shield[:dice_source].to_s != 'combat_pool'
        discharge_reservoir(shield[:id], (shield[:spell_name] || 'Shield of Faith').to_s, shield[:dice].to_i)
      end
      # Debit the Luck applied to this attack. Each Luck is one reroll (applied
      # client-side already); here we only spend the source: an ally Bard's
      # Reservoir (a Reaction discharge) or the attacker's own Luck Points.
      apply_attack_luck(attacker[:id], attacker[:luck]) if commit
      apply_luck_spends(p[:luck]) if commit

      # Debit the defender's Mana for the Reactions it used: Better Lucky Than
      # Good (a Defense-step Reaction) and any post-roll Danger Sense / Primal
      # Tenacity. Reported numbers are unchanged on preview; only spent on commit.
      if commit
        if better_lucky && defense[:id] && defense[:mana_cost].to_i.positive?
          spend_reaction_mana(defense[:id], defense[:mana_cost].to_i)
        end
        reactions.each do |r|
          spend_reaction_mana(p[:target_id], r[:mana_cost].to_i) if r[:mana_cost].to_i.positive?
        end
      end

      # The weapon's +X extra dice (plain or flavored) were rolled with the
      # attack and count toward its Successes.
      ench_roll = p[:enchant] || {}
      ench_succ = ench_roll[:dice].to_i.positive? ? ench_roll[:successes].to_i : 0
      supporting = attacker[:successes].to_i + ench_succ + allies.sum { |a| a[:successes].to_i }
      net = supporting - opposing
      enchantment = weapon[:enchantment]
      # Danger Sense's one-shot Damage Resilience adds to the bucketing for this
      # attack only (it is not a lingering Condition).
      # Shield Focus: Damage Resilience against a hit the Block did not stop.
      extra_resil += failed_block_resilience(p[:target_id]) if declared && choice == 'block'
      resil = defender_resilience(p[:target_id]) + extra_resil
      dtype = (Array(weapon[:damage_types]).first || weapon[:damage_type] || 'physical').to_s
      threshold = Severity.threshold_for(dtype, weapon[:threshold])
      # The DM may set the whole bucket (Threshold + Damage Resilience) on the
      # damage screen; one-shot Reaction Resilience still adds to it.
      threshold = over[:threshold].to_i - defender_resilience(p[:target_id]) if over.key?(:threshold)
      # Affliction the weapon injects on a hit (e.g. a spider's venom). Drives
      # the poison input the attack resolution shows beside damage / bleed.
      poison_name = weapon[:affliction].to_s
      has_poison  = !poison_name.empty?
      poison_label = has_poison ? poison_name.split('_').map(&:capitalize).join(' ') : nil

      # Tier Mismatch Inherent damage reduction: a higher-Tier defender shrugs
      # off 5 damage per Tier it stands above the attacker (Tier 0 counts as
      # 0.5) — the same rule that reduces spell / ability damage. The attacker's
      # effective Tier may be raised by Glorious Charge (the payload's
      # `attacker.tier_bonus`) and, for a weapon, by the weapon's Glory Property
      # (`tier_advantage`), which treats the wielder as that many Tiers higher
      # when fighting up and so shrinks the gap before the reduction. Glory is
      # weapon-only; spells fold in nothing here.
      atk_tier = combatant_tier(attacker[:id]) + attacker[:tier_bonus].to_i
      atk_eff_tier = Encounter::Attack.effective_attacker_tier(
        atk_tier, combatant_tier(p[:target_id]), weapon[:tier_advantage].to_i)
      atk_eff_tier = [atk_eff_tier, combatant_tier(p[:target_id])].max if weapon[:ignores_tier]
      inherent_dr = TierMismatch.inherent_damage_reduction(combatant_tier(p[:target_id]), atk_eff_tier)
      # Passive Damage Reduction: the defender's equipped Armor + direct
      # attribute + active-effect DR Modifiers (e.g. Rage). Subtracted from
      # the base weapon damage before the Severity split, alongside the Tier-
      # Mismatch Inherent DR and any one-shot Primal Tenacity Reaction.
      passive_dr = defender_reduction(p[:target_id])

      # Rend (talents.yaml → Rend): a first Claw hit may wait for the second,
      # and the two land as one wound. `rend_held` is that waiting first hit.
      rend_held  = rend_pair(attacker[:id], p)
      rend_offer = !rend_held && p[:rend].to_s != 'decline' && rend_ready?(attacker[:id], p[:weapon_type])
      hit = DiceResolution.success?(net)

      if hit || rend_held
        base = weapon[:base_damage] ? weapon[:base_damage].to_i : p[:damage_bonus].to_i
        # The skill bonus damage (Competency + the weapon's +X). On a typed
        # weapon it converts to the enchantment's damage, and flavored
        # Successes add none of the physical damage.
        bonus_dmg = weapon[:bonus_damage].to_i
        if enchantment
          phys_net = [net - [ench_succ, 0].max, 0].max
        else
          base += bonus_dmg
          phys_net = net
        end
        # Heart Seeker Arrows: what each Critical deals beyond the Successes it
        # already counts for. A typed weapon's extra dice have their own.
        if hit && weapon[:critical_modifier]
          faces = Array(attacker[:faces]) + (enchantment ? [] : Array(ench_roll[:faces]))
          extra = [weapon[:critical_modifier].to_i - DiceResolution.config.critical_modifier, 0].max
          phys_net += faces.count { |v| v.to_i == DiceResolution.config.die_size } * extra
        end
        # Computed damage / bleed, each replaceable by a DM override. Bleed is
        # the weapon's Bleed plus the damage dealt (encounter_design.md →
        # "actual bleed = Bleed Constant + damage dealt"), so a 0-Bleed weapon
        # still bleeds for its damage. Inherent DR is subtracted before the
        # severity split (floored at 0).
        # Primal Tenacity's one-shot Damage Reduction is subtracted here, like
        # the Tier-Mismatch Inherent DR, before the Severity split (floored at 0).
        # Passive Damage Reduction (Armor / attribute / Rage) is subtracted too.
        reductions = inherent_dr + passive_dr + extra_reduce
        computed = hit ? [base + phys_net - reductions, 0].max : 0
        # Reductions take the physical damage first; what is left of them
        # comes off the enchantment's damage (author, 2026-12-18).
        ench_reduce = hit && enchantment ? [reductions - (base + phys_net), 0].max : 0
        # Each claw's own reductions are taken before the two are added.
        computed += rend_held[:damage].to_i if rend_held
        # The DM's damage box shows the hit before Primal Tenacity, which is
        # answered afterwards (action_flow.md → Damage reactions).
        damage = over.key?(:damage) ? [over[:damage].to_i - extra_reduce, 0].max : computed
        # The DM's damage screen shows how `computed` was reached.
        parts = (weapon[:bonus_parts] || {}).to_h { |k, v| [k.to_s, v.to_i] }
        math = { base: enchantment ? base : base - bonus_dmg, bonus: enchantment ? 0 : bonus_dmg,
                 bonus_parts: enchantment ? {} : parts,
                 base_label: weapon[:base_label], successes: phys_net, inherent_dr: inherent_dr, passive_dr: passive_dr,
                 reaction_dr: extra_reduce, computed: computed }
        math[:rend_first] = rend_held[:damage].to_i if rend_held
        if commit && hit && rend_offer && p[:rend].to_s == 'hold'
          hold_rend!(attacker[:id], target_id: p[:target_id], damage: damage, threshold: threshold, dtype: dtype,
                     bleed: weapon[:bleed].to_i, poison_name: poison_name, extra_resilience: extra_resil)
          ench_out = enchantment && apply_enchantment_damage(
            p[:target_id], attacker, enchantment, bonus_dmg, ench_roll, over, commit, reduce: ench_reduce)
          return { ok: true, hit: true, rend_held: true, damage: damage, severity_map: {}, net_dos: net,
                   damage_type: dtype, threshold: threshold, damage_resilience: resil, bleed: 0, poison: 0,
                   enchantment: ench_out, damage_math: math, pool_spends: pool_spends, committed: true }
        end
        # Healing Word: an ally's reaction after the damage is rolled.
        damage, hw_out = apply_healing_word(p[:healing_word], p[:target_id], damage, commit)
        # Every Healing Word answered on a phone stacks, each up to its own cap.
        hw_list = []
        Array(p[:healing_words]).each do |hw|
          damage, out = apply_healing_word(hw, p[:target_id], damage, commit)
          hw_list << out if out
        end
        # No physical damage, no wound: nothing bleeds (author, 2026-12-18).
        bleed_immune = bleed_immunity(p[:target_id])
        # A Fire weapon and a Force strike (Spiritual Weapon) inflict no Bleeding
        # (encounter_config.yaml → no_weapon_bleed).
        no_bleed = [enchantment && enchantment[:damage_type], dtype].compact.map(&:to_s)
                                                                    .find { |t| Severity.mechanic(t, :no_weapon_bleed) }
        bleed  = if bleed_immune || no_bleed then 0
                 elsif over.key?(:bleed) then over[:bleed].to_i
                 elsif damage.positive? then weapon[:bleed].to_i + damage
                 else 0
                 end
        math[:bleed] = { weapon: weapon[:bleed].to_i, damage: damage }
        math[:bleed][:spell] = true if weapon[:spell]
        math[:bleed][:immune] = bleed_immune if bleed_immune
        math[:bleed][:no_bleed] = no_bleed if no_bleed
        # A weapon's poison equals the Bleed of the wound, even where the target
        # cannot bleed or fire closes it (encounter_design.md → damage).
        poison = if over.key?(:poison)
                   over[:poison].to_i
                 elsif has_poison && damage.positive?
                   weapon[:bleed].to_i + damage
                 else
                   0
                 end
        if commit
          out = apply_damage(p[:target_id], damage, dtype, threshold: threshold, extra_resilience: extra_resil)
          apply_weapon_bleed(p[:target_id], attacker[:id], bleed) if bleed.positive?
          apply_weapon_poison(p[:target_id], attacker[:id], poison_name, poison) if has_poison && poison.positive?
          sev = out[:severity_map]
          release_rend!(attacker[:id]) if rend_held
        else
          sev = preview_severity(p[:target_id], damage, dtype, threshold, extra_resilience: extra_resil)
        end
        ench_out = hit && enchantment && apply_enchantment_damage(
          p[:target_id], attacker, enchantment, bonus_dmg, ench_roll, over, commit, reduce: ench_reduce)
        ench_out[:math][:bonus_parts] = parts if ench_out
        { ok: true, hit: true, damage: damage, severity_map: sev, net_dos: net, damage_type: dtype,
          threshold: threshold, damage_resilience: resil, inherent_dr: inherent_dr,
          passive_dr: passive_dr, bleed: bleed,
          poison: poison, poison_name: poison_label,
          enchantment: ench_out, healing_word: hw_out || hw_list.first, healing_words: ([hw_out].compact + hw_list),
          damage_math: math, rend_available: !commit && hit && rend_offer,
          rend_first: rend_held && rend_held[:damage].to_i, rend_second_missed: !!rend_held && !hit,
          pool_spends: pool_spends, committed: commit }
      else
        { ok: true, hit: false, damage: 0, severity_map: {}, net_dos: net, damage_type: dtype,
          threshold: threshold, damage_resilience: resil, inherent_dr: inherent_dr,
          passive_dr: passive_dr, bleed: 0,
          poison: 0, poison_name: poison_label,
          pool_spends: pool_spends, committed: commit }
      end
    end

    # ---------- Resolve Cast payload ----------

    # Consume the turn-flow Cast payload (turn_action_stub.md → Cast): spend
    # the caster's Combat Pool (casting-time Speed + dice rolled), debit Mana,
    # apply Magic Toxicity (positive contributions are gated by Conditions when
    # the caster is already over the Toxicity Threshold), then route each
    # target's resolved Effects to the owning domains — Combat's Apply Damage
    # for damage, Conditions for heal / mana / Temporary HP / Active Effects.
    # A Save block per target nets the caster's Successes against the target's
    # Save Successes (Encounter::Cast.resolve_save); finally register a
    # Concentration / Long Cast Entry for a sustained spell.
    #
    # commit:false runs a non-mutating preview — same numbers, but no Combat
    # Pool / Mana / Toxicity spent and no Effects applied. Saving Throws (the
    # target Saves) never cost Combat Pool; only the caster spends.
    #
    # Payload (symbol or string keys):
    #   caster:  { id, dice, speed, successes, aces } — speed is the casting
    #            time's flat Combat-Pool cost; successes the casting-check
    #            net; aces its Ace Count (→ A Critical).
    #   spell:   { name, tier, cast_skill, polarity, mana_cost, toxicity,
    #            source } — interpreted by Abilities; Combat just routes it.
    #   targets: [ { id, save: { successes, aces, on_success, success_effects } | nil,
    #            effects: [ <resolved effect>, ... ],
    #            fail_conditions: [ <effect>, ... ],     # land on a failed Save, or none rolled
    #            fumble_conditions: [ <effect>, ... ],   # land on a fumbled Save, in place of the
    #            fumble_replaces: [ <Effect Name>, ... ] #   fail ones and of these named Effects
    #            success_conditions: [ <effect>, ... ] }, ... ]  # land on a Save that succeeded
    #   sustain: nil | { kind: 'concentration'|'long_cast', mode:,
    #            reservoir_reset:, initial_reservoir:, turns_required: }
    #   begin:   true — a Long Cast is begun: its costs, and its `long_cast`
    #            sustain; no check and no targets yet (→ Long Cast)
    #   finishing: true — a Long Cast whose time is up is resolved: its
    #            Casting Entry goes as the cast is committed
    #   spell.roll_tables: [ <Table Name>, ... ] — rolled by the caster, once
    #            per Success of the casting check (→ Roll Tables of a Spell)
    #   override (commit only): { mana:, toxicity:, pool_spends: [{id, amount}] }
    #
    # Resolved Effect kinds (the seam with Abilities.resolve_spell):
    #   { kind: 'damage',  amount:, damage_type:, threshold: }
    #   { kind: 'heal',    severity_map: { minor:, moderate:, major: } }
    #   { kind: 'mana',    amount: }
    #   { kind: 'temp_hp', amount:, ends_on_round: }
    #   { kind: 'effect',  name:, ends_on_round:, duration: }  # a `duration` in
    #            turns becomes that many of the target's own turns
    #   { kind: 'modifiers', modifiers: [{ target:, type:, add:, descriptors? }],
    #            duration: }  # buff Spells; amounts evaluated against the caster
    #            and applied as timed Active Effects (Magic Weapon, Magic
    #            Vestments, Expeditious Retreat, Resistance, Protection from Poison).
    def resolve_cast_payload(payload)
      p = deep_symbolize(payload)
      caster  = p[:caster] || {}
      spell   = p[:spell]  || {}
      targets = Array(p[:targets])
      commit  = p.fetch(:commit, true) != false
      over    = p[:override] || {}

      return cast_error('caster id is required') unless caster[:id]
      cc = combatant_for(caster[:id])
      return cast_error("no Combatant with id #{caster[:id]}") unless cc

      caster_creature = lookup!(cc[:creature_id])
      caster_inst     = conditions_for(cc[:creature_id])
      # A channel is one held cast's own (encounter_design.md → Channel a held
      # Spell): it goes on under that cast's source, and begins no other.
      held = nil
      if p[:channel_id]
        held = held_entry(cc, p[:channel_id].to_i) or return cast_error('that Spell is no longer held')
        spell = spell.merge(source: held[:source])
      end
      # Each cast has its own source, so ending it clears only its Effects. A
      # Spell channeled by hand may be held more than once: its source carries
      # the id of the Entry the cast is about to begin.
      cast_id = take_cast_id if commit && held.nil? && own_channel?(p[:sustain])
      unless spell[:source]
        spell = spell.merge(source: ["encounter:cast:#{spell[:name]}@#{caster[:id]}", cast_id].compact.join('#'))
      end

      # A Spell aimed again (encounter_design.md → An aimed cone): a creature
      # that rolled its Save against this cast rolls no other.
      rolled_before = held ? Array(held[:saves]).map(&:dup) : []
      targets = targets.reject { |t| rolled_before.any? { |s| s[:id].to_i == t[:id].to_i } }

      mana_cost = over.key?(:mana) ? over[:mana].to_i : spell[:mana_cost].to_i
      mana_max  = (caster_creature&.max_mana rescue 0).to_i
      toxicity  = over.key?(:toxicity) ? over[:toxicity].to_i : spell[:toxicity].to_i
      tox_floor = over.key?(:toxicity) ? toxicity : spell[:toxicity_minimum].to_i
      cha       = (caster_creature&.attribute_value(:cha) rescue 0).to_i
      tier      = (caster_creature&.tier rescue 0)

      attack_roll  = spell[:attack_roll] ? true : false
      casting_stat = if spell[:default_damage] || attack_roll
                       (caster_creature&.attribute_value((spell[:casting_attribute] || :cha).to_sym) rescue 0).to_i
                     else
                       0
                     end

      # Default Spell damage (Cast.default_spell_damage) for a
      # Save-based damage Spell that declares no explicit damage Effect. Injected
      # per target before Save resolution, so the target's Save still halves /
      # negates it. Attack-roll Spells instead compute damage from the *net*
      # Successes per target (cast_attack_target).
      if spell[:default_damage] && !attack_roll
        default_fx = { kind: 'damage', damage_type: (spell[:damage_type] || 'force').to_s,
                       threshold: spell[:threshold],
                       amount: Cast.default_spell_damage(casting_stat: casting_stat,
                                                         bonus: spell[:cast_bonus], successes: caster[:successes],
                                                         damage_mod: spell[:damage_mod]) }
        targets = targets.map do |t|
          next t if Array(t[:effects]).any? { |e| e[:kind].to_s == 'damage' }
          # A bonus against this target alone (metal armor) counts in its damage.
          own = t[:cast_bonus] ? t[:cast_bonus].to_i - spell[:cast_bonus].to_i : 0
          t.merge(effects: [default_fx.merge(amount: [default_fx[:amount] + own, 0].max)] + Array(t[:effects]))
        end
      end

      # Resolve every target before mutating anything. An attack-roll Spell nets
      # the casting check against the target's Defensive Action (Block / Dodge,
      # per Encounter::Attack); every other Spell nets against the target's Save.
      # A burst does both: the creature it is aimed at defends and takes at
      # least half damage; each other creature it catches (a target that
      # carries a `save`) rolls that Save for half.
      # A splash (Area `splash: bonus`) instead hits the aimed-at creature as
      # a plain attack, and deals the others Bonus Damage alone, saved for half.
      burst  = attack_roll && spell[:burst] ? true : false
      splash = burst && spell[:splash].to_s == 'bonus'
      resolved = targets.map do |t|
        if burst && t[:save]
          fx = if splash then cast_attack_effects(t, spell.merge(damage_mod: 'none'), 0, casting_stat)
               else cast_attack_effects(t, spell, caster[:successes], casting_stat) end
          t = t.merge(effects: fx)
          hit = cast_save_target(t, caster)
          reflected_spell(hit, t, spell, caster, casting_stat) || hit
        elsif attack_roll
          hit = cast_attack_target(t, spell, caster, casting_stat)
          back = reflected_spell(hit, t, spell, caster, casting_stat)
          next back if back
          burst && !splash ? at_least_half_damage(hit, t, spell, caster, casting_stat) : hit
        else
          hit = cast_save_target(t, caster)
          reflected_spell(hit, t, spell, caster, casting_stat) || hit
        end
      end

      resolved.flatten!(1)

      # No Save stops or lowers what an Affliction Spell inflicts.
      if (af = spell[:affliction])
        potency = af[:potency].to_i + Cast.affliction_successes(caster[:successes])
        resolved = resolved.map do |t|
          next t if t[:outcome] == 'reflected'
          fx = { kind: 'affliction', name: af[:name].to_s, amount: potency, tier: tier, on_turn: (true if af[:on_turn]) }.compact
          t.merge(outcome: 'afflicted', effects: Array(t[:effects]) + [fx])
        end
      end

      # Damage reduction before the Severity split, subtracted from each
      # resolved damage Effect (after Save halving) so preview and commit agree:
      #   - Tier Mismatch Inherent DR: a higher-Tier target shrugs off 5 damage
      #     per Tier it stands above the caster (caster tier may be raised via
      #     caster.tier_bonus).
      #   - Passive DR: the target's equipped Armor + direct attribute +
      #     active-effect DR Modifiers (Rage) — spells are reduced by it too.
      caster_eff_tier = combatant_tier(caster[:id]) + caster[:tier_bonus].to_i
      resolved = resolved.map do |t|
        dr = TierMismatch.inherent_damage_reduction(combatant_tier(t[:id]), caster_eff_tier)
        passive = defender_reduction(t[:id])
        total_reduce = dr + passive
        next t if total_reduce.zero? || Array(t[:effects]).empty?
        reduced = Array(t[:effects]).map do |e|
          e[:kind].to_s == 'damage' ? e.merge(amount: [e[:amount].to_i - total_reduce, 0].max, inherent_dr: dr, passive_dr: passive) : e
        end
        t.merge(effects: reduced)
      end

      resolved += slayer_gains(resolved, caster[:id], spell)

      # Buff modifiers: evaluate each spell modifier's amount against the caster
      # (so a `caster_tier` etc. becomes concrete) and compute its
      # expiry, once, so both preview and commit apply the same Active Effects.
      caster_level = (caster_creature.total_level rescue nil) || tier
      mod_binds = { 'caster_tier' => tier, 'tier' => formula_tier(spell[:tier]),
                    'level' => caster_level, 'rank' => cast_rank(caster_creature, spell) }
      resolved = resolved.map do |t|
        next t if Array(t[:effects]).none? { |e| e[:kind].to_s == 'modifiers' }
        fx = Array(t[:effects]).map do |e|
          e[:kind].to_s == 'modifiers' ? resolve_modifier_effect(e, mod_binds) : e
        end
        t.merge(effects: fx)
      end

      # Burning N: a share of the damage that sets the target alight, never
      # below the Spell's Tier (conditions_design.md → Burning).
      resolved = resolved.map do |t|
        next t if Array(t[:effects]).none? { |e| e[:name].to_s == 'burning' }
        hurt = Array(t[:effects]).select { |e| e[:kind].to_s == 'damage' }
        n = hurt.sum { |e| e[:amount].to_i + Severity.damage_bonus(e[:damage_type]) } / Config.burning_damage_divisor
        n = [n, spell[:tier].to_i].max
        t.merge(effects: t[:effects].map { |e| e[:name].to_s == 'burning' ? { amount: n }.merge(e) : e })
      end

      # A Condition a Spell lays lasts the Spell's `duration` when that is in
      # turns: so many of the target's own turns (Conditions#end_turn).
      resolved = resolved.map do |t|
        next t if Array(t[:effects]).none? { |e| e[:kind].to_s == 'effect' && e[:duration] }
        fx = Array(t[:effects]).map do |e|
          next e unless e[:kind].to_s == 'effect' && e[:duration] && e[:turns].nil?
          e.merge(turns: duration_turns(e[:duration], mod_binds))
        end
        t.merge(effects: fx)
      end

      # A mending lasts so many of the target's own turns (abilities_design.md → Mending).
      resolved = resolved.map do |t|
        next t if Array(t[:effects]).none? { |e| e[:kind].to_s == 'mending' }
        t.merge(effects: t[:effects].map { |e| e[:kind].to_s == 'mending' ? e.merge(turns: duration_turns(e[:duration], mod_binds).to_i) : e })
      end

      # Temporary-HP buffs (Ward) carry a turns-based `duration`; compute the
      # expiry Round once so the temp HP — and the Ward condition that mirrors
      # it — fade together when the Spell ends.
      resolved = resolved.map do |t|
        next t if Array(t[:effects]).none? { |e| e[:kind].to_s == 'temp_hp' && e[:duration] }
        fx = Array(t[:effects]).map do |e|
          next e unless e[:kind].to_s == 'temp_hp' && e[:duration] && e[:ends_on_round].nil?
          e.merge(ends_on_round: modifier_ends_on_round(e[:duration], mod_binds))
        end
        t.merge(effects: fx)
      end

      # Combat Pool: the caster's casting-time Speed + dice, plus any pool-costed
      # Defensive Action (Dodge / Block) the defender spent. A Save spell's
      # Saving Throw costs none. DM may override the spends.
      pool_spends = apply_pool_override(
        [{ id: caster[:id], amount: pool_cost(caster) }] + resolved.filter_map { |r| r[:defender_pool] },
        over[:pool_spends]
      )

      base = { ok: true, committed: commit, spell: spell[:name],
               cast_skill: (spell[:cast_skill] || Cast::DEFAULT_CAST_SKILL).to_s,
               pool_spends: pool_spends, mana_cost: mana_cost, mana_max: mana_max }
      base[:begun]    = true if p[:begin]
      base[:finished] = true if p[:finishing]
      base[:channeled] = true if held
      base[:aimed] = true if held && spell[:aimed]
      base[:rolled_before] = rolled_before unless rolled_before.empty?
      base[:critical] = true if casting_critical?(p, caster, targets)
      # Roll Tables the caster rolls, once per Success: named by a preview,
      # rolled as the cast is committed.
      tables = p[:begin] ? [] : Array(spell[:roll_tables]).map(&:to_s)
      draws  = [caster[:successes].to_i, 0].max
      base[:roll_tables] = { tables: tables, times: draws } unless tables.empty?

      if commit
        # DM heal override: the confirm page exposes an editable box per Severity
        # of a heal Effect; fold those amounts onto the resolved targets before
        # they are applied so the cure heals exactly what the DM entered.
        apply_heal_override!(resolved, over[:heals]) if over[:heals]
        # DM damage override: the confirm page exposes an editable box per
        # damaged target; fold the entered amount onto its damage Effect so the
        # Severity split is recomputed from exactly what the DM committed.
        apply_damage_override!(resolved, over[:damages]) if over[:damages]
        resolved = apply_cast_damage_reactions(resolved, p[:damage_reactions], commit: true)
        resolved = resolved.map { |t| wound_bleeding(t, spell, tier) }
        pool_spends.each { |s| spend_combat_pool(s[:id], s[:amount].to_i) }
        apply_luck_spends(p[:luck])
        mana_spent = mana_cost.positive? ? caster_inst.apply_mana_cost(amount: mana_cost, mana_max: mana_max) : 0
        saturated = oversaturated_targets(resolved, held)
        tox = cast_toxicity(resolved, toxicity, tox_floor, commit: true)
        applied = withhold_healing(resolved, saturated, spell).map { |t| apply_cast_target(t, spell) }
        apply_bleed_reduction!(applied, spell[:bleed_reduction].to_i, commit: true)
        finish_long_cast(caster[:id], spell[:name]) if p[:finishing]
        unless tables.empty?
          base[:draws] = draw_spell_tables(caster[:id], spell[:name], tables, draws, critical: base[:critical])
        end
        # A channel keeps the cast it belongs to going; a cast begins its own.
        sustain = if held
                    channel_again(held)
                  elsif p[:sustain]
                    register_cast_sustain(caster[:id], spell, p[:sustain], channel_dice: caster[:dice].to_i,
                                          id: cast_id, targets: targets.map { |t| t[:id] }, oversaturated: saturated)
                  end
        entry_id = held ? held[:id] : cast_id
        record_cast_saves(caster[:id], entry_id, resolved, targets, caster) if spell[:aimed] && entry_id
        base.merge(mana_spent: mana_spent, toxicity: tox, targets: applied, sustain: sustain)
      else
        available  = [mana_max - (caster_inst.state.mana_spent rescue 0), 0].max
        mana_spent = mana_cost.positive? ? [mana_cost, available].min : 0
        saturated = oversaturated_targets(resolved, held)
        tox = cast_toxicity(resolved, toxicity, tox_floor, commit: false)
        resolved = apply_cast_damage_reactions(resolved, p[:damage_reactions], commit: false)
        resolved = resolved.map { |t| wound_bleeding(t, spell, tier) }
        previews = withhold_healing(resolved, saturated, spell).map { |t| preview_cast_target(t) }
        apply_bleed_reduction!(previews, spell[:bleed_reduction].to_i, commit: false)
        sus      = p[:sustain] && deep_symbolize(p[:sustain])
        sustain  = sus ? { kind: sus[:kind].to_s, spell_name: spell[:name], time: sus[:time] }.compact : nil
        base.merge(mana_spent: mana_spent, toxicity: tox, targets: previews, sustain: sustain)
      end
    end

    # The target's Damage Resilience (so the panel can re-bucket a DM-adjusted
    # damage into Minor/Moderate/Major exactly as Apply Damage would).
    def defender_resilience(combatant_id)
      c = combatant_for(combatant_id) or return 0
      defender_damage_resilience(lookup!(c[:creature_id])) + condition_resilience(c[:creature_id])
    rescue StandardError
      0
    end

    # Damage Resilience a Feat gives against a hit the Creature's Block did not
    # stop (Shield Focus). A Circumstance bonus: it adds only what it exceeds
    # the Circumstance Resilience the Creature's Conditions already give.
    def failed_block_resilience(combatant_id)
      c = combatant_for(combatant_id) or return 0
      feat = Feats.effects((lookup!(c[:creature_id]) rescue nil), 'failed_block_resilience').map { |_, e| e['add'].to_i }.max.to_i
      return 0 unless feat.positive?
      have = conditions_for(c[:creature_id]).get_modifiers('damage_resilience')
                                          .select { |type, amount| type.to_s == 'Circumstance' && amount.to_i.positive? }
                                          .map { |_, amount| amount.to_i }.max.to_i
      [feat - have, 0].max
    rescue StandardError
      0
    end

    # The target's passive Damage Reduction — equipped Armor + direct
    # attribute + active-effect DR Modifiers (Rage) — subtracted from an
    # incoming hit before the Severity split. Mirrors defender_resilience;
    # excludes the one-shot Primal Tenacity Reaction (carried separately).
    def defender_reduction(combatant_id)
      c = combatant_for(combatant_id) or return 0
      defender_damage_reduction(lookup!(c[:creature_id])) + condition_reduction(c[:creature_id])
    rescue StandardError
      0
    end

    # Merge DM pool-spend overrides ([{id, amount}]) onto the computed spends,
    # matching by Combatant id.
    def apply_pool_override(spends, overrides)
      return spends unless overrides
      by_id = Array(overrides).each_with_object({}) { |o, h| h[o[:id]] = o[:amount].to_i }
      spends.map { |s| by_id.key?(s[:id]) ? s.merge(amount: by_id[s[:id]]) : s }
    end

    # What a Damage Type may ask of its target (`target_has_subtype:`): the
    # Creature's tags, and the Races its own descends from.
    def damage_tags(creature)
      return [] unless creature
      Array(creature.tags) + (creature.respond_to?(:race) ? Creatures::Races.lineage(creature.race) : [])
    end

    # Severity bucketing for a hypothetical hit, without applying it — mirrors
    # the front of apply_damage so the preview shows the same Minor/Moderate/
    # Major split the commit will produce.
    def preview_severity(combatant_id, raw, type, threshold, extra_resilience: 0, split: nil)
      c = combatant_for(combatant_id) or return {}
      creature = lookup!(c[:creature_id])
      Severity.compute(raw: raw, type: type, threshold: threshold,
                       damage_resilience: defender_damage_resilience(creature) + condition_resilience(c[:creature_id]) + extra_resilience.to_i,
                       target_tags: damage_tags(creature), split: split)[:severity_map]
    rescue StandardError
      {}
    end

    # ---------- Weapon enchantments ----------

    # A typed weapon's enchantment damage on a hit (equipment_design.md →
    # Enhancement and Enchantment), landing as its own Severity Calculation:
    #   * the converted bonus damage, plus 1 per flavored die that rolled a
    #     Success (a Critical counts the Damage Type's critical value, 2 by
    #     default) — doubled for Glorious, forced to a Severity for Vicious;
    #   * Merciful: 2 Shock per point of that damage instead;
    #   * Vicious: each 1 rolled on any attack die deals 1 minor to the wielder.
    # The DM may override `enchant_damage`, `shock` and `self_damage`.

    def apply_enchantment_damage(target_id, attacker, ench, bonus_dmg, roll, over, commit, reduce: 0)
      dtype = ench[:damage_type].to_s
      tn    = roll[:tn].to_i
      faces = Array(roll[:faces]).map(&:to_i)
      size  = DiceResolution.config.die_size
      crit  = Severity.critical_modifier_for(dtype.empty? ? 'physical' : dtype)
      flavored = if roll[:dice].to_i.zero? then 0
                 elsif faces.any? && tn.positive?
                   faces.sum { |v| v == size ? crit : (v >= tn ? 1 : 0) }
                 else [roll[:successes].to_i, 0].max
                 end
      mult = [ench[:multiplier].to_i, 1].max
      flavored *= mult
      amount = [bonus_dmg.to_i + flavored - reduce.to_i, 0].max
      # The DM tablet's damage card: what the Damage Type adds for an Ace over
      # an ordinary Ace (Critical Modifier, dice_resolution_design.md) apart.
      aces = faces.any? && tn.positive? ? faces.count(size) * [crit - DiceResolution.config.critical_modifier, 0].max * mult : 0
      out = { label: ench[:label], math: { bonus: bonus_dmg.to_i, successes: flavored - aces, aces: aces,
                                           reduced: reduce.to_i } }

      if ench[:effect].to_s == 'shock'
        shock = over.key?(:shock) ? over[:shock].to_i : amount * ench[:amount].to_i
        out[:shock] = shock
        apply_rider_named_effect(target_id, 'shock', shock) if commit && shock.positive?
      else
        amount = over[:enchant_damage].to_i if over.key?(:enchant_damage)
        out[:damage] = amount
        out[:damage_type] = dtype
        # A 0 the DM typed means none; one the reductions left still gets the Type's bonus.
        none = amount.zero? && (over.key?(:enchant_damage) || Severity.damage_bonus(dtype).zero?)
        out[:severity_map] = none ? {} : rider_target_severity(target_id, amount, ench, commit)
        dealt = out[:severity_map].values.sum
        if dealt.positive? && (rb = Severity.mechanic(dtype, :reduce_bleeding))
          out[:bleed_reduction] = rb['constant'].to_i + dealt
        end
      end

      if (sd = ench[:self_damage_per_one])
        ones = (Array(attacker[:faces]) + faces).count { |v| v.to_i == 1 }
        self_amt = over.key?(:self_damage) ? over[:self_damage].to_i : ones * sd[:amount].to_i
        out[:self_damage] = { severity: sd[:severity].to_s, amount: self_amt }
        apply_hp_severity(attacker[:id], sd[:severity], self_amt) if commit && self_amt.positive?
      end
      out
    end

    # A Combatant's Creature Tier (0 when unknown). Tier 0 is the floor; the
    # 0.5 convention is applied where the Tier Mismatch formulas need it.
    def combatant_tier(combatant_id)
      c = combatant_for(combatant_id) or return 0
      (lookup!(c[:creature_id])&.tier rescue 0) || 0
    end

    # Bucket (and, on commit, apply) a rider's target damage. A rider with
    # an explicit `severity` lands wholly in that Severity bucket; otherwise
    # the rider's Damage Type drives a normal Severity Calculation —
    # separate from the weapon's base-damage calculation either way.
    def rider_target_severity(target_id, amount, rider, commit)
      if rider[:severity]
        return {} unless amount.positive?
        map = { rider[:severity].to_s.to_sym => amount }
        apply_hp_severity(target_id, rider[:severity], amount) if commit
        map
      elsif commit
        apply_damage(target_id, amount, rider[:damage_type].to_s)[:severity_map]
      else
        preview_severity(target_id, amount, rider[:damage_type].to_s, nil)
      end
    end

    # Apply a flat Severity-keyed Hit Point Damage amount to a Combatant
    # (rider self-damage, or a rider's forced-Severity target damage).
    def apply_hp_severity(combatant_id, severity, amount)
      c = combatant_for(combatant_id) or return
      conditions_for(c[:creature_id]).apply_hit_point_damage(severity.to_s.to_sym => amount)
    rescue StandardError
      nil
    end

    # Apply a rider's named Effect (e.g. Subdual's Shock) to the target,
    # mirroring the Damage-Type `inflict` side-effect routing in apply_damage.
    def apply_rider_named_effect(target_id, effect, amount)
      c = combatant_for(target_id) or return
      inst = conditions_for(c[:creature_id])
      inst.state.shock += amount if effect.to_s == 'shock'
    rescue StandardError
      nil
    end

    # Active-effect Damage Resilience Modifiers (e.g. Rage) for a Creature,
    # added to equipped-Armor Resilience in the bucketing pipeline.
    def condition_resilience(creature_id)
      conditions_for(creature_id).get_modifiers('damage_resilience').sum { |_type, amount| amount.to_i }
    rescue StandardError
      0
    end

    # Active-effect Damage Reduction Modifiers (e.g. Rage's Morale DR)
    # for a Creature, added to equipped-Armor Reduction when reducing an
    # incoming hit. Excludes the one-shot Primal Tenacity Reaction, which
    # rides the attack payload separately (`extra_reduce`).
    def condition_reduction(creature_id)
      conditions_for(creature_id).get_modifiers('damage_reduction').sum { |_type, amount| amount.to_i }
    rescue StandardError
      0
    end

    # Inflict the weapon's Bleed on the target as the Bleeding Affliction,
    # scaled to the attacker's Tier (mirrors the Falling-Damage bleed channel).
    # The first tick is scheduled to the victim's *next turn* — this Round if
    # the victim still has a turn coming, next Round if it has already acted.
    def apply_weapon_bleed(target_id, attacker_id, amount)
      return nil if bleed_immunity(target_id)
      tc = combatant_creature(attacker_id)
      tier = (tc&.tier rescue 0) || 0
      conditions_for(combatant_for(target_id)[:creature_id])
        .inflict_affliction('bleeding', inflicter_tier: tier, delta: amount,
                            current_round: bleed_first_resolution_round(target_id))
      DamageFeed.affliction(target_id, "Bleed #{amount}")
    rescue StandardError
      nil
    end

    # A Spell's physical damage causes bleeding (abilities_design.md → Affliction
    # Spells): the damage dealt, after reductions, + twice the Spell's Tier.
    def wound_bleeding(target, spell, inflicter_tier)
      dealt = Array(target[:effects]).sum do |e|
        e[:kind].to_s == 'damage' && Severity.physical?(e[:damage_type] || 'physical') ? e[:amount].to_i : 0
      end
      return target unless dealt.positive? && !bleed_immunity(target[:id])
      potency = dealt + (Creatures::Config.tier_multiplier(spell[:tier].to_i) * 2).floor
      target.merge(effects: target[:effects] + [{ kind: 'affliction', name: 'bleeding', amount: potency, tier: inflicter_tier }])
    end

    # Undead never bleed: the Ability that makes the target immune, or nil
    # (stateful_abilities.yaml → undead_traits).
    def bleed_immunity(target_id)
      acc = combatant_creature(target_id)
      acc && defined?(Abilities) ? Abilities.immunity_source(acc, 'bleeding')&.to_s : nil
    rescue StandardError
      nil
    end

    # Inflict the weapon's on-hit Affliction (e.g. a spider's venom) on the
    # target, scaled to the attacker's Tier — the same channel as weapon
    # Bleed, scheduled to the victim's next turn.
    def apply_weapon_poison(target_id, attacker_id, affliction_name, amount)
      return nil if affliction_name.to_s.empty? || amount.to_i <= 0
      tier = (combatant_creature(attacker_id)&.tier rescue 0) || 0
      inflict_affliction_on(target_id, affliction_name, amount, tier)
    rescue StandardError
      nil
    end

    # +amount+ potency of an Affliction, whose first save falls on the
    # Combatant's next turn. +round+: given in the turn it takes in that Round.
    def inflict_affliction_on(target_id, name, amount, inflicter_tier, round: nil)
      conditions_for(combatant_for(target_id)[:creature_id])
        .inflict_affliction(name.to_s, inflicter_tier: inflicter_tier, delta: amount.to_i,
                            current_round: round || bleed_first_resolution_round(target_id))
      DamageFeed.affliction(target_id, "#{name.to_s.split('_').map(&:capitalize).join(' ')} #{amount.to_i}")
    end

    # The `current_round` to hand inflict_affliction for a weapon Bleed so
    # the first tick lands on the victim's next turn. Bleeding is a
    # Round-frequency Affliction (inflict schedules first resolution at
    # `current_round + 1`), so we pass the victim's next-turn Round minus
    # one: the next-turn Round is this Round when the victim still has a turn
    # coming (has not acted), otherwise next Round.
    def bleed_first_resolution_round(target_id)
      r = current_abs_round
      return r unless r
      next_turn_round = turn_pending_this_round?(target_id) ? r : r + 1
      next_turn_round - 1
    end

    def current_abs_round
      ts = current_timestamp
      (ts[:day_index] * rounds_per_day) + ts[:round_of_day]
    rescue StandardError
      nil
    end

    # Combat Pool a Roll spends: the action's flat Speed cost plus one per
    # die rolled (Speed + dice). Speed is a flat surcharge, not a per-die
    # multiplier.
    # Free attacks / blocks a spell has used this round (spells.yaml
    # free_attacks / free_blocks): counted on the Spiritual Weapon's
    # concentration entry or the Spiritual Shield's defend-action, and reset
    # when the caster's turn (attacks) or the round (blocks) changes.
    def free_used(combatant_id, spell_name, kind)
      e = free_use_holder(combatant_id, spell_name, kind)
      e && e[:free_round] == free_use_stamp(kind) ? e[:free_used].to_i : 0
    end

    # Whom a Spell's free attacks have struck this turn (Strike Block: each once).
    def free_struck(combatant_id, spell_name)
      e = free_use_holder(combatant_id, spell_name, :attack)
      e && e[:free_round] == free_use_stamp(:attack) ? Array(e[:free_struck]) : []
    end

    def record_free_use!(combatant_id, spell_name, kind, target_id: nil)
      e = free_use_holder(combatant_id, spell_name, kind) or return
      stamp = free_use_stamp(kind)
      e[:free_struck] = (e[:free_round] == stamp ? Array(e[:free_struck]) : []) | [target_id.to_i] if target_id
      e[:free_used] = (e[:free_round] == stamp ? e[:free_used].to_i : 0) + 1
      e[:free_round] = stamp
    end

    # A free attack is made on its caster's own turn and counted per turn
    # (a turn: its Round and Time Tick); a free block per Round.
    def free_use_stamp(kind)
      kind == :attack ? "#{current_abs_round}|#{@time_tick}" : current_abs_round
    end

    def free_use_holder(combatant_id, spell_name, kind)
      if kind == :block
        @granted_actions.find { |g| g[:combatant_id] == combatant_id && g[:defends] && g[:spell_name].to_s == spell_name.to_s }
      else
        c = @combatants.find { |x| x[:id] == combatant_id } or return nil
        Array(c[:concentration]).find { |e| e[:mode].to_s == 'auto' && e[:spell_name].to_s == spell_name.to_s }
      end
    end

    # Healing Word cast as a reaction to a hit (payload `healing_word`:
    # { caster_id, spell_name, dice, successes, per_success, cap, temp_hp,
    # mana_cost }). Each success prevents `per_success` damage, up to `cap`
    # (0 = none); a temp-HP version turns what the hit did not use into
    # temporary hit points. Returns [damage left, outcome or nil]. On commit the
    # caster pays the dice and Mana.
    def apply_healing_word(hw, target_id, damage, commit)
      return [damage, nil] unless hw.is_a?(Hash) && hw[:caster_id] && hw[:successes].to_i.positive?
      raw = hw[:per_success].to_i * hw[:successes].to_i
      raw = [raw, hw[:cap].to_i].min if hw[:cap].to_i.positive?
      prevented = [raw, damage].min
      temp = hw[:temp_hp] ? raw - prevented : 0
      if commit
        caster = hw[:caster_id].to_i
        spend_combat_pool(caster, hw[:dice].to_i) if hw[:dice].to_i.positive?
        spend_reaction_mana(caster, hw[:mana_cost].to_i)
        if temp.positive? && (t = combatant_for(target_id))
          conditions_for(t[:creature_id]).apply_temporary_hit_points(amount: temp, source_id: "healing_word:#{caster}")
        end
      end
      [damage - prevented, { caster_id: hw[:caster_id].to_i, spell_name: hw[:spell_name].to_s,
                             prevented: prevented, temp_hp: temp }]
    end

    def pool_cost(part)
      part[:speed].to_i + part[:dice].to_i
    end

    # The damage Reactions answered for a Spell's targets (action_flow.md →
    # Damage reactions), keyed by target id: { reduce:, resilience:,
    # mana: [{ id, amount }], healing_words: [...] }. Primal Tenacity's
    # reduction is subtracted, Danger Sense's resilience rides the damage, then
    # each Healing Word prevents what it can. Mana is spent on commit.
    def apply_cast_damage_reactions(resolved, reactions, commit:)
      return resolved unless reactions.is_a?(Hash) && !reactions.empty?
      by_id = reactions.to_h { |k, v| [k.to_s.to_i, v] }
      resolved.map do |t|
        r = by_id[t[:id].to_i] or next t
        Array(r[:mana]).each { |m| spend_reaction_mana(m[:id], m[:amount].to_i) } if commit
        fx = Array(t[:effects]).map do |e|
          next e unless e[:kind].to_s == 'damage'
          amount = [e[:amount].to_i - r[:reduce].to_i, 0].max
          prevented = []
          Array(r[:healing_words]).each do |hw|
            amount, out = apply_healing_word(hw, t[:id], amount, commit)
            prevented << out if out
          end
          e.merge(amount: amount, extra_resilience: e[:extra_resilience].to_i + r[:resilience].to_i,
                  reaction_dr: r[:reduce].to_i, healing_words: prevented)
        end
        t.merge(effects: fx)
      end
    end

    # ---------- Start of Turn ----------

    # Afflictions due this Round for a Combatant — the input list for the
    # turn-action panel's Start of Turn pane (turn_action_stub.md). An
    # Affliction is due when its Next Resolution Round has arrived
    # (`<= current Round`) OR when it is active but has no schedule yet
    # (`next_resolution_round` nil — e.g. seeded data or an Affliction
    # inflicted without a clock). Resolving a due Affliction stamps a real
    # schedule on it, so an unscheduled bleed shows on every subsequent
    # turn. Returns affliction names, or [] when the Combatant is unknown
    # or the Round can't be determined.
    def pending_afflictions(combatant_id)
      c = combatant_for(combatant_id) or return []
      round = current_abs_round or return []
      due_affliction_names(conditions_for(c[:creature_id]), round)
    end

    # Resolve a single due Affliction's Save with the DM-supplied net DoIS,
    # via Conditions' *Resolve Affliction* (which applies the consequence
    # and decays / reschedules the survivor against the current Round).
    # Driven by the per-Affliction Conditions Save Resolution Stub's Confirm
    # in the Start of Turn pane. Returns the *Resolve Affliction* result, or
    # nil when the Combatant or Affliction is unknown.
    def resolve_affliction_save(combatant_id, affliction_name, dois, amount: nil, potency: nil)
      c = combatant_for(combatant_id) or return nil
      inst = conditions_for(c[:creature_id])
      return nil unless inst.state.afflictions.key?(affliction_name.to_s)
      creature = lookup!(c[:creature_id])
      tier = (creature&.tier rescue 0) || 0
      inst.resolve_affliction(affliction_name.to_s, {}, dois: dois.to_i, amount: amount, potency: potency,
                              current_round: current_abs_round, creature_tier: tier)
    end

    # The Free Saves the Combatant owes (Conditions::Instance#free_saves): only
    # while its own turn waits to be started, or to end, so each is made once a turn.
    def free_saves_due(combatant_id)
      return [] unless combat_active? && combatant_id == @acting_combatant_id && !turn_under_way?(combatant_id)
      c = combatant_for(combatant_id) or return []
      conditions_for(c[:creature_id]).free_saves(current_round: current_abs_round,
                                                 at: turn_ending?(combatant_id) ? 'end of turn' : 'start of turn')
    end

    def resolve_free_save(combatant_id, key, made)
      c = combatant_for(combatant_id) or return nil
      inst = conditions_for(c[:creature_id])
      save = inst.free_saves.find { |s| s[:key] == key.to_s }
      return deal_turn_save(c, save, made) if save && save[:damage]
      inst.end_free_save(key) if made
    end

    # A Turn Save (abilities_design.md → Turn Save) ends nothing: failed, it
    # costs the damage, reduced as a lingering Area's is.
    def deal_turn_save(c, save, made)
      return if made
      amount = [save[:damage].to_i - TierMismatch.inherent_damage_reduction(combatant_tier(c[:id]), save[:caster_tier].to_i) -
                defender_reduction(c[:id]), 0].max
      type = save[:damage_type].to_s
      return unless amount.positive? || Severity.damage_bonus(type).positive?
      DamageFeed.from(label: save[:spell].to_s) { apply_damage(c[:id], amount, type) }
    end

    # What a save of +dois+ would do to a Combatant's Affliction, nothing
    # applied (Conditions::Instance#affliction_outcome). Nil when unknown.
    def affliction_save_outcome(combatant_id, affliction_name, dois)
      c = combatant_for(combatant_id) or return nil
      inst = conditions_for(c[:creature_id])
      return nil unless inst.state.afflictions.key?(affliction_name.to_s)
      tier = (lookup!(c[:creature_id])&.tier rescue 0) || 0
      inst.affliction_outcome(affliction_name.to_s, dois: dois.to_i, creature_tier: tier)
    end

    # The saves rolled, and the player's Rolls the DM approved, for a turn
    # not started yet (encounter_design.md → Saves at the start of a turn):
    # { Affliction name => { approved, fudge, circumstance, dois, amount,
    # potency, by, dice } }. They land when the turn starts. A Free Save is
    # under its key: amount 1 (the Spell stays) or 0 (it ends), no potency.
    def turn_saves(combatant_id)
      c = combatant_for(combatant_id) or return {}
      c[:turn_saves] ||= {}
    end

    def note_turn_save(combatant_id, affliction_name, **attrs)
      c = combatant_for(combatant_id) or return nil
      rec = ((c[:turn_saves] ||= {})[affliction_name.to_s] ||= {})
      rec.merge!(attrs)
      persist!
      rec
    end

    def clear_turn_saves(combatant_id)
      c = combatant_for(combatant_id) or return
      c[:turn_saves] = {}
    end

    # Begin a Combatant's turn (turn_action_stub.md): refill the Combat Pool,
    # apply Per-Turn Setup, run the start-of-turn upkeep (unless advance_turn
    # ran it for a Combatant it expected to pass over) and grant the turn's
    # Main Actions. The DM's Start Turn calls it (start_turn). Returns the
    # upkeep.
    def begin_turn_for(combatant_id, upkeep: nil)
      c = combatant_for(combatant_id) or return nil
      c[:turn_started] = true
      c[:turn_ending]  = false
      c[:upkeep_done]  = false
      c[:turn_saves]   = {}
      c[:started_tick] = c[:upkeep_tick] = @elapsed_time_ticks
      c[:combat_pool_spent] = 0
      c[:moved] = c[:stepped] = false
      apply_per_turn_setup(combatant_id)
      # A Long Cast is not kept up by itself: its caster gives it this turn
      # (maintain_long_cast), or it ends with the turn.
      c[:casting].each { |e| e[:committed_this_turn] = false }
      upkeep ||= turn_start_upkeep(c)
      upkeep = upkeep.merge(shock: consume_shock_into_pool(c))
      # Granted after the upkeep: an Effect that has just run out limits nothing.
      c[:main_actions_remaining] = main_actions_for(c[:creature_id])
      c[:saved_again] = false
      # A Condition that limits the Main Actions leaves no full round attack.
      c[:weapon_attacks_only] = c[:main_actions_remaining] >= State.main_actions_per_turn
      persist!
      upkeep
    end

    # Shock takes its dice from the pool just refilled; what the pool cannot
    # cover waits for the next turn (conditions_design.md → Consume Shock).
    # Returns the dice taken.
    def consume_shock_into_pool(c)
      inst = conditions_for(c[:creature_id])
      return 0 unless inst.respond_to?(:consume_shock)
      taken = inst.consume_shock([get_combat_pool(c[:id]), 0].max)
      c[:combat_pool_spent] += taken
      taken
    rescue StandardError
      0
    end

    # What the start of its turn does to a Combatant's Creature, whether or
    # not it can act (encounter_design.md → Conditions on a turn): Effects
    # that expire this Round end, Burning burns, the Acid Counter bites,
    # Regeneration mends, then a Spell that heals each turn.
    def turn_start_upkeep(c)
      round = current_abs_round
      cleared = round ? conditions_for(c[:creature_id]).clear_expired_effects(round) : []
      burning = apply_burning(c)
      acid = apply_acid_counter(c)
      lingering = apply_lingering_areas(c, round)
      afflicting = apply_afflicting_areas(c, round)
      { cleared: cleared, burning: burning, acid: acid, lingering: lingering, afflicting: afflicting,
        regeneration: apply_round_regeneration(c[:creature_id], round),
        mending: conditions_for(c[:creature_id]).then { |i| i.mend_turns(1) if i.respond_to?(:mend_turns) } }
    end

    # The Acid Counter halves, and what is left of it is dealt as Minor
    # damage (conditions_design.md → Resolve Acid Turn Start). No hit and no
    # Severity split: nothing is added to the counter. Like any acid damage
    # it leaves an elemental wound. Returns the damage, nil without a counter.
    def apply_acid_counter(c)
      inst = conditions_for(c[:creature_id])
      return nil unless inst.respond_to?(:resolve_acid_turn_start) && inst.state.acid_counter.to_i.positive?
      DamageFeed.from(label: 'Acid') do
        dealt = inst.resolve_acid_turn_start
        DamageFeed.damage(c[:id], dealt, 'acid')
        inst.apply_elemental_wound(dealt) if dealt.positive?
        corrode_armor(c[:id], dealt, ignore_hardness: true)
        dealt
      end
    rescue StandardError
      nil
    end

    # A Creature that starts its turn inside an Area that lingers takes its
    # damage, with no roll and no save (encounter_design.md → Lingering
    # Areas). Tier Mismatch and the Creature's damage reduction apply as to
    # any Spell damage. Kept on the Combatant as what the start of this turn
    # did (#turn_start). Returns it, nil when it stands in none.
    def apply_lingering_areas(c, round)
      c[:turn_start] = []
      find = @lingering_areas || ->(id, r) { Lingering.areas_for(id, r) }
      areas = Array(find.call(c[:creature_id], round))
      return nil if areas.empty?
      c[:turn_start] = areas.map do |a|
        reduce = TierMismatch.inherent_damage_reduction(combatant_tier(c[:id]), a[:caster_tier].to_i) +
                 defender_reduction(c[:id])
        dealt  = a[:amount].to_i * (doubled_by?(c, a[:double]) ? 2 : 1)
        amount = [dealt - reduce, 0].max
        type   = a[:damage_type].to_s
        out    = if amount.positive? || Severity.damage_bonus(type).positive?
                   DamageFeed.from(label: a[:spell].to_s) { apply_damage(c[:id], amount, type) }
                 else
                   { severity_map: {} }
                 end
        { spell: a[:spell].to_s, amount: out[:severity_map].values.sum, damage_type: type, severity_map: out[:severity_map] }
      end
    rescue StandardError
      nil
    end

    def doubled_by?(c, races)
      return false if Array(races).empty?
      (Array(races) & damage_tags(lookup!(c[:creature_id]))).any?
    end

    # A Creature that starts its turn inside an Area that afflicts takes a
    # dose, after the saves of this turn (encounter_design.md → Afflicting
    # Areas). The first adds the cast's net Successes against it.
    def apply_afflicting_areas(c, round)
      areas = Lingering.afflictions_for(c[:creature_id], round)
      return nil if areas.empty?
      doses = areas.map do |a|
        amount = a[:potency].to_i + a[:nets].delete(c[:id].to_s).to_i
        DamageFeed.from(label: a[:spell].to_s) { inflict_affliction_on(c[:id], a[:name], amount, a[:caster_tier].to_i, round: round) }
        { spell: a[:spell].to_s, amount: amount, affliction: a[:name].to_s }
      end
      c[:turn_start] = Array(c[:turn_start]) + doses
      doses
    rescue StandardError
      nil
    end

    # What the start of its current turn did to a Combatant by itself: the
    # damage and Afflictions of the Areas it stood in.
    def turn_start(combatant_id)
      c = combatant_for(combatant_id)
      c ? Array(c[:turn_start]).map(&:dup) : []
    end

    # Burning N deals N fire damage at the start of each of the Creature's
    # turns (conditions_effect_names.yaml → burning), and what fire always
    # adds. Returns the damage dealt, nil when the Creature is not burning.
    def apply_burning(c)
      inst = conditions_for(c[:creature_id])
      n = inst.respond_to?(:burning_amount) ? inst.burning_amount.to_i : 0
      return nil unless n.positive?
      DamageFeed.from(label: 'Burning') { apply_damage(c[:id], n, 'fire') }[:severity_map].values.sum
    rescue StandardError
      nil
    end

    # The Main Actions a turn grants: two; one while a Condition allows a
    # single Main Action (distracted); none while one takes the turn away
    # (stunned).
    def main_actions_for(creature_id)
      inst = conditions_for(creature_id)
      return State.main_actions_per_turn unless inst.respond_to?(:flag?)
      return 0 if inst.flag?('no_main_actions')
      inst.flag?('single_main_action') ? 1 : State.main_actions_per_turn
    rescue StandardError
      State.main_actions_per_turn
    end

    # The Creature's turn is over, taken or passed over: its Effects timed in
    # turns count one off.
    def end_turn_for_conditions(c)
      inst = conditions_for(c[:creature_id])
      inst.respond_to?(:end_turn) ? inst.end_turn : []
    rescue StandardError
      []
    end

    # If the Combatant's Creature has the Regeneration ability, mend damage
    # at the start of its turn: Tier + Regeneration Minor Per Turn Bonus Minor
    # (Tier 0 counts as Tier Zero Value, rounded down), 1 Moderate every
    # Regeneration Moderate Interval Turns turns (so faster, higher-Tier creatures
    # with multiple turns per round heal more), plus 1 Major for every whole
    # hour of game time that has elapsed. All are suppressed while the
    # Creature carries unhealed acid/fire damage. Also stamps the visible
    # `regenerating` Condition. Returns the summary, or nil when the Creature
    # does not regenerate.
    def apply_round_regeneration(creature_id, round)
      creature = lookup!(creature_id)
      return nil unless creature.respond_to?(:has_ability) && creature.has_ability('regeneration')
      inst = conditions_for(creature_id)
      stamp_regenerating_condition(inst)
      tier = (creature.tier rescue 0).to_i
      turn = inst.regenerate_turn((Creatures::Config.tier_multiplier(tier) + inst.catalog.regeneration_minor_per_turn_bonus).floor)
      major = round ? inst.regenerate_hourly_majors(round, rounds_per_day / 24) : { healed_major: 0 }
      { turn: turn, major: major }
    rescue StandardError
      nil
    end

    # Idempotently apply the marker `regenerating` Condition so it surfaces
    # as a badge (stable source_id → re-applying replaces, never stacks).
    def stamp_regenerating_condition(inst)
      return unless inst.respond_to?(:apply_named_effect)
      inst.apply_named_effect('regenerating', source_id: 'regeneration')
    rescue StandardError
      nil
    end

    # Main Actions a Combatant has left this turn (nil for an unknown
    # Combatant). -1 until the Combatant has begun a turn.
    def main_actions_remaining(combatant_id)
      c = combatant_for(combatant_id) or return nil
      c[:main_actions_remaining].to_i
    end

    # Record that a Combatant spent a Main Action (Attack / Move / Cast /
    # Item). Decrements the counter — not enforced, so it may go negative —
    # and returns the new value.
    def spend_main_action(combatant_id)
      c = combatant_for(combatant_id) or return nil
      c[:main_actions_remaining] = c[:main_actions_remaining].to_i - 1
      persist!
      c[:main_actions_remaining]
    end

    # The DM sets the Main Actions left by hand: as written, never below 0.
    # The full round attack is left as it stands. Returns what is left.
    def set_main_actions_remaining(combatant_id, remaining)
      c = combatant_for(combatant_id) or return nil
      c[:main_actions_remaining] = [remaining.to_i, 0].max
      persist!
      c[:main_actions_remaining]
    end

    # ---------- Full round attack ----------
    #
    # weapon_attacks_only (encounter_design.md → Full round attack): true at
    # the start of a turn; any Main Action other than a weapon attack (a Move,
    # a Main-action Cast, an Item, a Special, a spell strike) ends it. While it
    # holds, weapon attacks are limited only by the Combat Pool, not by the
    # Main Actions left. Bonus, Reaction and Free actions leave it alone.
    def weapon_attacks_only?(combatant_id)
      c = combatant_for(combatant_id) or return false
      !!c[:weapon_attacks_only]
    end

    def end_weapon_attacks_only(combatant_id)
      c = combatant_for(combatant_id) or return nil
      return false unless c[:weapon_attacks_only]
      c[:weapon_attacks_only] = false
      persist!
      true
    end

    # Combat Pool dice that only a full round attack grants (Reckless Attacks)
    # are already spent: only weapon attacks are left this turn.
    def full_round_dice_spent?(combatant_id)
      c = combatant_for(combatant_id) or return false
      creature = lookup!(c[:creature_id]) or return false
      base = CombatPool.size_for(creature) + combat_pool_ability_bonus(creature, c[:creature_id], full_round: false)
      base = conditions_adjusted_pool(c[:creature_id], base)
      # A pool with no such dice can still be overspent: Major damage shrank it.
      base < get_combat_pool(combatant_id) && c[:combat_pool_spent].to_i > base
    rescue StandardError
      false
    end

    # ---------- Special Actions ----------

    # Usable Special-action Abilities for a Combatant (turn_action_stub.md →
    # Special): the non-Spell, non-Reaction Talents among the Creature's
    # Granted Abilities (a Bard's Bardic Performance and the like), each
    # with its action-economy costs and a disabled flag computed against
    # current Mana and Combat Pool. Already-running Bardic Performances are
    # marked `active`. Returns [] for an unknown Combatant or a Creature
    # that exposes no Granted Abilities.
    # Exhausted (conditions_effect_names.yaml → fatigue track) lasts Rage
    # Exhaustion Minutes after a rage ends.
    def exhausted_rounds
      Config.rage_exhaustion_minutes * Conditions::Catalog.shared.frequency_rounds('minute')
    end

    def raging?(creature_id) = active_condition_names(creature_id).include?('rage')

    # End Rage (docs/common/abilities/talents.yaml → Rage): the rage's Effects
    # end and the Creature is exhausted for Rage Exhaustion Minutes.
    def end_rage(combatant_id)
      c = combatant_for(combatant_id) or return { ok: false, error: 'unknown combatant' }
      cid = c[:creature_id]
      return { ok: false, error: 'not raging' } unless raging?(cid)
      end_weapon_attacks_only(combatant_id) # takes a minute: not a weapon attack
      finish_rage(cid)
      { ok: true }
    end

    def finish_rage(creature_id)
      inst = conditions_for(creature_id)
      inst.remove_effects_by_prefix("special:#{creature_id}:Rage:")
      base = current_abs_round
      inst.apply_named_effect('exhausted', source_id: "special:#{creature_id}:End Rage:exhausted",
                              ends_on_round: base && base + exhausted_rounds)
    end

    # An Effect that ends a rage (`ends_rage`: dispassionate) was laid.
    def rage_ended_by(combatant_id, effect_name)
      return unless ends_rage?(effect_name)
      cid = (combatant_for(combatant_id) || {})[:creature_id] or return
      finish_rage(cid) if raging?(cid)
    end

    def ends_rage?(effect_name) = !!Conditions::Catalog.shared.effect_names.dig(effect_name.to_s, 'ends_rage')

    def special_options(combatant_id)
      c = combatant_for(combatant_id) or return []
      creature = lookup!(c[:creature_id]) or return []
      return [] unless creature.respond_to?(:granted_abilities)

      pool_rem = combat_pool_remaining(combatant_id)
      mana_rem = special_mana_remaining(c[:creature_id], creature)
      active   = c[:concentration].map { |e| e[:spell_name] }

      creature.granted_abilities.filter_map do |g|
        desc = special_descriptor(g[:name], g[:source], creature) or next
        desc[:active]   = active.include?(desc[:name])
        afford_mana     = mana_rem.nil? || mana_rem >= desc[:mana_cost]
        afford_pool     = pool_rem >= desc[:action_cost]
        tired           = desc[:name].to_s == 'Rage' &&
                          active_condition_names(c[:creature_id])
                          .find { |n| Conditions::Instance::FATIGUE_TRACK.include?(n) || ends_rage?(n) }
        nulled          = desc[:mana_cost].to_i.positive? && MagicSuppression.mana_barred(c[:creature_id])
        desc[:disabled] = !(afford_mana && afford_pool) || !!tired || !!nulled
        desc[:disabled_reason] =
          if nulled then nulled
          elsif tired then tired
          elsif !afford_pool then 'not enough Combat Pool'
          elsif !afford_mana then 'not enough Mana'
          end
        desc[:summary] = special_summary(desc)
        desc
      end
    end

    # Resolve a Special-action use (turn_action_stub.md → Special). Validates
    # the Ability is a usable non-Reaction Talent, spends its action-economy
    # Combat Pool cost and Mana cost, then:
    #   - Channeled Abilities (a Bard's Bardic Performance): begin a Bardic
    #     Performance (Begin Concentration) or continue a running one
    #     (Channel), filling a check_successes Reservoir by the `successes`
    #     the DM enters for the Performance check.
    #   - Self-target Abilities with named Effects (e.g. Rage): apply each
    #     Effect to the actor through Conditions, with a duration computed
    #     from the Ability's `duration` when expressed in turns.
    #   - Anything else (e.g. Turn Undead): spend the cost and report it; the
    #     DM resolves targets / saves manually (those flows are deferred).
    #
    # Payload (symbol or string keys): combatant_id, ability (display name),
    # successes (Performance-check Successes, optional, default 0).
    def use_special_payload(payload)
      p = deep_symbolize(payload)
      combatant_id = p[:combatant_id].to_i
      c = combatant_for(combatant_id) or return { ok: false, error: 'unknown combatant' }
      creature = lookup!(c[:creature_id]) or return { ok: false, error: 'unknown creature' }

      name = p[:ability].to_s
      raw  = Abilities.catalog.ability(name)
      return { ok: false, error: 'unknown ability' } unless raw
      activation = (Abilities.resolve_activation(raw) rescue nil)
      return { ok: false, error: "#{name} is not a usable special action" } unless Special.usable?(raw, activation)

      inspires  = Special.luck_grant?(raw)
      channeled = raw.key?('channel') || inspires
      # Resolve the Mana cost so inherited costs are charged — a Channel
      # Divinity action inherits `mana_cost` from the base Channel Divinity
      # Talent, which the raw catalog entry omits.
      resolved_mana = (Abilities.lookup(name)&.dig('mana_cost') rescue nil)
      mana_cost = Integer((resolved_mana || raw['mana_cost']) || 0)
      if mana_cost.positive? && (held = MagicSuppression.mana_barred(c[:creature_id]))
        return { ok: false, error: held }
      end
      # Net Successes may be negative (a failed Performance check) — that is how
      # Bardic Inspiration grants Luck to the DM instead of the Reservoir, so do
      # not clamp here; use_channeled_special handles the sign.
      successes = p[:successes].to_i
      pool_rem  = combat_pool_remaining(combatant_id)

      # Channeled Abilities (Bardic Performance) spend the DM-chosen channel
      # dice — Main Action Minimum up to Combat Pool Remaining. For a
      # `channel_dice` / fire channel the Dice Cap does not apply
      # (abilities_design.md); a **check-based** channel (fill from
      # check_successes, e.g. Bardic Inspiration) rolls a real Check and IS
      # bounded by the Performance skill's Dice Cap — enforced by the
      # use_special route's `channel_dice_cap_error` before we get here. The
      # chosen dice are the Performance check the DM just rolled. Other actions
      # spend the flat Action Minimum for their category.
      if channeled
        pool_cost = p.key?(:dice) ? p[:dice].to_i : Config.main_action_minimum
        return { ok: false, error: "must channel at least #{Config.main_action_minimum} dice" } if pool_cost < Config.main_action_minimum
      else
        pool_cost = Special.action_cost(activation[:alias])
      end
      return { ok: false, error: 'not enough Combat Pool' } if pool_cost > pool_rem

      inst     = conditions_for(c[:creature_id])
      mana_rem = special_mana_remaining(c[:creature_id], creature)
      return { ok: false, error: 'not enough Mana' } if mana_cost.positive? && mana_rem && mana_rem < mana_cost

      spend_combat_pool(combatant_id, pool_cost)
      # A Main-action Special (Bardic Inspiration) spends a Main Action and ends
      # a full round attack; Bonus / Free / Reaction ones do neither.
      unless activation && %w[bonus free reaction].include?(activation[:alias].to_s)
        spend_main_action(combatant_id)
        end_weapon_attacks_only(combatant_id)
      end
      if mana_cost.positive? && creature.respond_to?(:max_mana) && creature.max_mana
        inst.apply_mana_cost(amount: mana_cost, mana_max: creature.max_mana)
      end
      # Luck an ally Bard / the DM spent (as a Reaction) on this Performance.
      apply_luck_spends(p[:luck])

      actor  = special_actor_name(c, creature)
      result = { ok: true, ability: name, pool_spent: pool_cost, mana_spent: mana_cost,
                 applied_effects: [], log: "#{actor} uses #{name}" }

      if inspires
        result.merge!(fill_luck_pool(c, successes))
      elsif channeled
        result.merge!(use_channeled_special(combatant_id, actor, creature, name, raw, pool_cost, successes))
      elsif raw['target'] == 'self'
        level = special_level(creature, name)
        result[:applied_effects] = apply_self_special_effects(c[:creature_id], inst, creature, level, name, raw)
      end

      result
    end

    # Resolve a Roll Table reaction (encounter_roll_table_stub.md) — a
    # Reaction Ability that fires on a provided table (talents.yaml
    # `roll_table:`, e.g. Kesser's Gambit → the Kesser Reversal Table).
    # Unlike a Special action this is a Reaction, so it does not pass
    # through #use_special_payload; the host (the attack flow) offers it
    # to a Combatant other than the attacker.
    #
    # The channeler spends `dice` from its Combat Pool (Reaction Action
    # Minimum up to the pool) — the dice the DM rolled for the channel
    # check — plus the Ability's Mana Cost, then a die is rolled on the
    # table and the matched entry reported with the Channel Successes the
    # check produced. Combat does not apply the entry; the DM adjudicates.
    #
    # Payload (symbol or string keys): combatant_id, ability (display
    # name), dice (Combat Pool spent on the channel check), successes
    # (Channel Successes rolled), face (optional — a die the DM rolled
    # client-side; omitted rolls server-side via `rng`).
    def use_roll_table_payload(payload, rng: TestDice.rng)
      p = deep_symbolize(payload)
      # A preview (commit:false) rolls the table to show the entry and lets the
      # DM reroll, spending nothing; the Confirm (commit:true, default) commits
      # the shown face and spends the Combat Pool dice + Mana.
      commit = p.fetch(:commit, true) != false
      combatant_id = p[:combatant_id].to_i
      c = combatant_for(combatant_id) or return { ok: false, error: 'unknown combatant' }
      creature = lookup!(c[:creature_id]) or return { ok: false, error: 'unknown creature' }

      name  = p[:ability].to_s
      table_name = Abilities.roll_table_for(name)
      return { ok: false, error: "#{name} has no roll table" } unless table_name
      table = Abilities.roll_table(table_name)
      return { ok: false, error: "unknown roll table #{table_name}" } unless table

      reaction_min = Config.reaction_action_minimum
      dice = p.key?(:dice) ? p[:dice].to_i : reaction_min
      return { ok: false, error: "must spend at least #{reaction_min} dice" } if dice < reaction_min
      pool_rem = combat_pool_remaining(combatant_id)
      return { ok: false, error: 'not enough Combat Pool' } if dice > pool_rem

      # Kesser's Gambit inherits its Mana Cost from the base Channel
      # Divinity Talent — resolve the inherited value, falling back to the
      # raw catalog entry.
      raw       = Abilities.catalog.ability(name)
      mana_cost = Integer((Abilities.lookup(name)&.dig('mana_cost') rescue nil) || (raw && raw['mana_cost']) || 0)
      inst      = conditions_for(c[:creature_id])
      mana_rem  = special_mana_remaining(c[:creature_id], creature)
      return { ok: false, error: 'not enough Mana' } if mana_cost.positive? && mana_rem && mana_rem < mana_cost

      if commit
        spend_combat_pool(combatant_id, dice)
        if mana_cost.positive? && creature.respond_to?(:max_mana) && creature.max_mana
          inst.apply_mana_cost(amount: mana_cost, mana_max: creature.max_mana)
        end
      end

      successes = p[:successes].to_i
      result    = RollTable.roll(table, face: p[:face], successes: successes, rng: rng)
      return { ok: false, error: 'roll table produced no entry' } unless result

      actor = special_actor_name(c, creature)
      { ok: true, committed: commit, ability: name, table: table_name, pool_spent: dice, mana_spent: mana_cost,
        successes: successes, face: result[:face], die: result[:die],
        entry: { name: result[:name], effect: result[:effect] },
        log: "#{actor} channels #{name}: rolled #{result[:face]} (#{result[:name]})" }
    end

    # ---------- Granted Actions ----------

    def grant_action(action)
      @granted_actions << symbolize(action)
      persist!
      @granted_actions.last.dup
    end

    def revoke_action(&predicate)
      @granted_actions.reject!(&predicate)
      persist!
    end

    def list_granted_actions(combatant_id)
      @granted_actions.select { |g| g[:combatant_id] == combatant_id }.map(&:dup)
    end

    # ---------- Creature predicates (delegate to Conditions) ----------

    def creature_can_act?(combatant_id)
      creature = combatant_creature(combatant_id)
      return true unless creature
      inst = conditions_for(combatant_for(combatant_id)[:creature_id])
      max_hp = (creature.max_hit_points rescue 0)
      inst.can_act?(max_hit_points: max_hp,
                    attribute_scores: attr_scores(creature),
                    toxicity_threshold: tox_threshold(inst, creature))
    end

    # Helpless (encounter_design.md → Helpless): cannot act, or carries an
    # Effect flagged `helpless`.
    def creature_helpless?(combatant_id)
      creature = combatant_creature(combatant_id)
      return false unless creature
      inst = conditions_for(combatant_for(combatant_id)[:creature_id])
      inst.helpless?(max_hit_points: (creature.max_hit_points rescue 0),
                     attribute_scores: attr_scores(creature),
                     toxicity_threshold: tox_threshold(inst, creature))
    end

    # What the Combatant's Conditions do to an attack roll made against it
    # (+kind+: melee or ranged): [[bonus_type, amount, effect_name], …].
    def modifiers_against(combatant_id, kind)
      creature = combatant_creature(combatant_id)
      c = combatant_for(combatant_id) or return []
      conditions_for(c[:creature_id]).modifiers_against(kind, attribute_scores: creature ? attr_scores(creature) : {})
    end

    # Reactions — the Defensive Actions among them — are closed to a
    # Combatant that cannot act, and to one whose Condition takes them away
    # (distracted: the `cannot_react` flag).
    def creature_can_react?(combatant_id)
      c = combatant_for(combatant_id) or return true
      return false unless creature_can_act?(combatant_id)
      return false if casting?(combatant_id)
      inst = conditions_for(c[:creature_id])
      !(inst.respond_to?(:flag?) && inst.flag?('cannot_react'))
    end

    # The DM lays a Condition on a Combatant by hand (encounter_design.md →
    # Conditions on a turn). +turns+ counts the Combatant's own turns; nil
    # leaves the Condition until the DM removes it. +amount+ is Burning's N.
    def add_condition(combatant_id, name, turns: nil, amount: nil)
      c = combatant_for(combatant_id) or return false
      name = name.to_s
      metadata = name == 'burning' && amount.to_i.positive? ? { 'burning' => amount.to_i } : {}
      conditions_for(c[:creature_id]).apply_named_effect(
        name, source_id: "dm:#{name}", turns: own_turns(c[:id], turns), metadata: metadata
      )
      rage_ended_by(c[:id], name)
      true
    rescue ArgumentError
      # A name the Effect Names catalog does not hold.
      false
    end

    # The DM takes a Condition off a Combatant, whatever laid it.
    def remove_condition(combatant_id, name)
      c = combatant_for(combatant_id) or return false
      # Taking `casting` off stops the casts it stands for.
      if name.to_s == CASTING_CONDITION
        c[:casting].map { |e| e[:spell_name] }.each { |spell| cancel_long_cast(c[:id], spell, reason: 'caller') }
      end
      conditions_for(c[:creature_id]).remove_effects_named(name.to_s)
      true
    end

    # The DM clears a counter from its tracker badge: all of the Shock, the
    # Acid Counter (Pain), one Affliction, or the Major damage.
    def clear_counter(combatant_id, kind, name: nil)
      c = combatant_for(combatant_id) or return false
      inst = conditions_for(c[:creature_id])
      case kind.to_s
      when 'shock' then inst.consume_shock(inst.state.shock)
      when 'pain'  then inst.clear_acid_counter
      when 'affliction'
        entry = inst.state.afflictions[name.to_s] or return false
        inst.reduce_affliction_potency(name, entry[:potency])
      when 'major' then inst.apply_heal(major: inst.state.hp_damage[:major] || 0)
      when 'casting' then return !!cancel_long_cast(combatant_id, name.to_s, reason: 'caller')
      when 'drawn'   then return clear_spell_draws(combatant_id, name.to_s)
      else return false
      end
      true
    end

    # The Combatant's attributes at zero and the Effects each brings
    # (conditions_design.md → Attributes at zero): [] when none is.
    def creature_zero_effects(combatant_id)
      creature = combatant_creature(combatant_id) or return []
      conditions_for(combatant_for(combatant_id)[:creature_id]).zero_effects(attr_scores(creature))
    rescue StandardError
      []
    end

    def creature_dying?(combatant_id)
      creature = combatant_creature(combatant_id)
      return false unless creature
      conditions_for(combatant_for(combatant_id)[:creature_id])
        .dying?(max_hit_points: (creature.max_hit_points rescue 0))
    end

    # Taken out by damage: Dying, Dead, or an attribute damaged to 0 that
    # leaves it unable to act. The Map marks it with an X (atlas_stub.md).
    def down_from_damage?(combatant_id)
      creature = combatant_creature(combatant_id) or return false
      inst = conditions_for(combatant_for(combatant_id)[:creature_id])
      return true if creature_dying?(combatant_id) || creature_dead?(combatant_id)
      inst.zero_effect_names(attr_scores(creature)).any? { |n| inst.catalog.effect_flags(n).include?('cannot_act') }
    rescue StandardError
      false
    end

    # The names of the Conditions a Combatant's Creature carries.
    def condition_names(combatant_id)
      c = combatant_for(combatant_id) or return []
      conditions_for(c[:creature_id]).active_conditions.map { |x| x[:name].to_s }
    end

    def creature_dead?(combatant_id)
      creature = combatant_creature(combatant_id)
      return false unless creature
      creature_dead_of?(creature, conditions_for(combatant_for(combatant_id)[:creature_id]))
    end

    def creature_dead_of?(creature, inst)
      inst.dead?(max_hit_points: (creature.max_hit_points rescue 0),
                 attribute_scores: attr_scores(creature),
                 toxicity_threshold: tox_threshold(inst, creature))
    end

    # ---------- Concentration ----------

    # +id+: the Entry's own, when its cast took one beforehand (its `source`
    # carries it). +targets+: the Combatants the cast acted on — whom its
    # channel acts on again. +zones+: the Zones it placed, kept as they are
    # placed (note_cast_zone); nil for an Entry whose Zones are found by name.
    # The Item a held cast came from (a Potion, a Scroll): its channel is
    # shown by the Item's name. The newest matching Entry without one takes it.
    def label_held_cast(combatant_id, spell_name, item_name)
      c = combatant_for(combatant_id) or return nil
      e = Array(c[:concentration]).reverse.find { |x| x[:spell_name].to_s == spell_name.to_s && x[:item_name].nil? } or return nil
      e[:item_name] = item_name.to_s
      persist!
      e
    end

    def begin_concentration(combatant_id, spell_name:, source:, spell_tier:, cast_skill:,
                            mode:, reservoir_reset:, initial_reservoir: 0, expires_on_round: nil,
                            id: nil, targets: nil, zones: nil, oversaturated: nil, unbroken: false)
      c = find!(combatant_id)
      entry = {
        id: id || take_cast_id,
        spell_name: spell_name, source: source, spell_tier: Integer(spell_tier),
        cast_skill: cast_skill, mode: mode.to_s, reservoir: Integer(initial_reservoir),
        reservoir_reset: reservoir_reset.to_s, channeled_this_turn: true,
        expires_on_round: expires_on_round
      }
      entry[:targets] = Array(targets).map(&:to_i).uniq unless targets.nil?
      entry[:zones]   = Array(zones).map(&:to_s) unless zones.nil?
      entry[:oversaturated] = oversaturated.map(&:to_i) if oversaturated&.any?
      entry[:unbroken] = true if unbroken
      c[:concentration] << entry
      persist!
      entry.dup
    end

    # Every Concentration lookup below takes the Entry's id (an Integer: one
    # cast's own) or its Spell's name (the first the Combatant holds — a
    # Reservoir, a strike and a Special are held one at a time).

    def channel(combatant_id, spell_name, dice_spent:, reservoir_delta: 0)
      c = find!(combatant_id)
      entry = held_entry(c, spell_name) or return nil
      return nil if dice_spent < Config.main_action_minimum
      return nil if entry[:mode] == 'maintain' && dice_spent != Config.main_action_minimum
      return nil if %w[auto maintain].include?(entry[:mode]) && reservoir_delta != 0
      entry[:reservoir] += reservoir_delta if entry[:mode] == 'reservoir'
      entry[:channeled_this_turn] = true
      persist!
      entry.dup
    end

    def discharge_reservoir(combatant_id, spell_name, amount)
      c = find!(combatant_id)
      entry = held_entry(c, spell_name) or return nil
      return nil unless entry[:mode] == 'reservoir' && entry[:reservoir_reset] == 'per_turn'
      return nil if amount > entry[:reservoir]
      entry[:reservoir] -= amount
      persist!
      entry.dup
    end

    # Channel more dice into a Reservoir Spell (Shield of Faith), topping up the
    # block dice available. Only reservoir-mode entries refill: an auto strike
    # (Spiritual Weapon) refuses — its Reservoir is fixed at cast and never
    # changes. Returns the updated entry, or nil when there is no such entry or
    # the Spell is not a reservoir channel.
    def refill_reservoir(combatant_id, spell_name, amount)
      c = find!(combatant_id)
      entry = held_entry(c, spell_name) or return nil
      return nil unless entry[:mode] == 'reservoir'
      entry[:reservoir] = [entry[:reservoir].to_i + amount.to_i, 0].max
      persist!
      entry.dup
    end

    # The Saves rolled against a Spell that is aimed again each turn
    # (encounter_design.md → An aimed cone): one per creature per cast.
    #   [{ id:, outcome:, margin:, critical: }] — margin: the Save's Successes
    #   less the cast's (it saved at the Default Success Threshold or more);
    #   critical: true on a Save that was a Critical.
    def cast_saves(combatant_id, spell_name)
      c = combatant_for(combatant_id) or return []
      entry = held_entry(c, spell_name) or return []
      Array(entry[:saves]).map(&:dup)
    end

    def concentrating_on?(combatant_id, spell_name)
      c = combatant_for(combatant_id) or return false
      !held_entry(c, spell_name).nil?
    end

    # The Concentration Entry with this id, or nil.
    def concentration_entry(combatant_id, entry_id)
      c = combatant_for(combatant_id) or return nil
      held_entry(c, entry_id.to_i)&.dup
    end

    # A Zone a held cast placed, kept on its Entry: the Spell's end removes
    # that Zone and no other (encounter_design.md → End Concentration).
    def note_cast_zone(combatant_id, entry_id, zone_source)
      c = combatant_for(combatant_id) or return nil
      entry = held_entry(c, entry_id.to_i) or return nil
      entry[:zones] = Array(entry[:zones]) | [zone_source.to_s]
      persist!
      entry.dup
    end

    # Record which Combatant an active persistent Spell is aimed at (Spiritual
    # Weapon's current strike target). Retargeting sets this; the strike reads
    # it so it never re-asks for a target.
    def set_concentration_target(combatant_id, spell_name, target_id)
      c = find!(combatant_id)
      entry = held_entry(c, spell_name) or return nil
      entry[:target_id] = target_id
      persist!
      entry.dup
    end

    def end_concentration(combatant_id, spell_name)
      c = find!(combatant_id)
      entry = held_entry(c, spell_name)
      return nil unless entry
      c[:concentration].delete(entry)
      clear_spell_traces(combatant_id, entry)
      persist!
      { source: entry[:source], spell_name: entry[:spell_name], id: entry[:id] }
    end

    # Nullify Magic (encounter_design.md → Suppressed magic) on a creature
    # inside it: every Spell it holds or is casting ends, and every spell
    # Effect on it and every Effect of an Ability that cost Mana, but those
    # whose source starts with one of +keep+ (Nullify Magic's own). Returns
    # the names of what ended.
    def nullify_magic_on(combatant_id, keep: [])
      c = combatant_for(combatant_id) or return []
      kept = ->(src) { keep.any? { |k| src.to_s == k || src.to_s.start_with?("#{k}#", "#{k}:") } }
      ended = []
      c[:concentration].reject! do |e|
        next false if kept.call(e[:source])
        clear_spell_traces(c[:id], e)
        ended << e[:spell_name].to_s
        true
      end
      ended.concat(stop_all_casts(c).map { |e| e[:spell_name].to_s })
      inst = conditions_for(c[:creature_id])
      sources = inst.state.effects.map { |e| e[:source_id].to_s } +
                inst.state.named_effect_mechanics.map { |m| m[:source_id].to_s }
      sources.uniq.each do |src|
        next if kept.call(src) || !magical_source?(src)
        inst.remove_effects_by_prefix(src)
        ended << src.split(':')[2].to_s.split('@').first.to_s
      end
      persist!
      ended.reject(&:empty?).uniq
    end

    # End the Spell that keeps this Zone (encounter_design.md → Suppressed
    # magic): the cast holding it ends with all it laid, or, held by none,
    # the Zone goes alone.
    def end_zone_spell(zone_source)
      @combatants.each do |c|
        e = c[:concentration].find { |x| Array(x[:zones]).include?(zone_source.to_s) } or next
        c[:concentration].delete(e)
        clear_spell_traces(c[:id], e)
        persist!
        return e[:spell_name].to_s
      end
      z = Conditions.store.zone_effect(source_id: zone_source) or return nil
      Conditions.store.remove_zone_effect(source_id: zone_source)
      Atlas.state.remove_zone(z[:atlas_zone_id]) if z[:atlas_zone_id]
      Conditions.store.persist!
      nil
    rescue StandardError
      nil
    end

    # A timed channel the clock has passed ends, with what its cast laid.
    # Outside a fight no turn ends it (in one, apply_per_turn_cleanup does).
    # Returns the ended Entries.
    def end_expired_channels
      round = current_abs_round or return []
      ended = []
      @combatants.each do |c|
        c[:concentration].reject! do |e|
          next false unless e[:expires_on_round] && round >= e[:expires_on_round]
          clear_spell_traces(c[:id], e)
          ended << { combatant_id: c[:id], spell_name: e[:spell_name], source: e[:source], id: e[:id] }
          true
        end
      end
      persist! unless ended.empty?
      ended
    end

    # A Combatant that cannot act channels nothing and casts nothing (author,
    # 2026-12-08; encounter_design.md → Concentration enforcement → Cannot
    # act): every Concentration Entry it holds ends at once, whatever its
    # mode, and every Long Cast it is in the middle of. A Spell that strikes
    # by itself (abilities_design.md → Strike Block) goes on. Returns what ended.
    def end_channels_and_casts_of_those_who_cannot_act
      ended = @combatants.flat_map do |c|
        next [] if (c[:concentration].empty? && c[:casting].empty?) || (creature_can_act?(c[:id]) rescue true)
        end_all_channels(c) + stop_all_casts(c)
      end
      persist! unless ended.empty?
      ended
    end

    # A Spell that ends takes what it laid with it: the Effects its cast put on
    # any Combatant, and its Zones (encounter_design.md → End Concentration).
    def clear_spell_traces(caster_id, entry)
      src = entry[:source].to_s
      unless src.empty?
        @combatants.each do |c|
          (conditions_for(c[:creature_id]).remove_effects_by_prefix("#{src}:") rescue nil)
        end
        (Conditions.store.persist! rescue nil) unless @conditions_for
      end
      # The Zones the Entry kept are its own; one that keeps none (a Special, a
      # cast saved before they were kept) takes every Zone of its Spell by its caster.
      zones = @spell_zones || ->(id, name, own) { SpellZones.remove(id, name, only: own) }
      zones.call(caster_id, entry[:spell_name], entry[:zones])
    rescue StandardError
      nil
    end

    # ---------- Long Cast ----------

    # A cast counted in the caster's own turns (+turns_required+), or one on
    # the clock whose time is up in +ends_on_round+. +time+ is its casting
    # time as it was rolled, kept for the panels.
    def begin_long_cast(combatant_id, spell_name:, source:, spell_tier:, cast_skill:,
                        turns_required: nil, ends_on_round: nil, time: nil)
      c = find!(combatant_id)
      # A recast takes the place of the cast before it.
      c[:casting].reject! { |e| e[:spell_name] == spell_name }
      c[:casting] << {
        spell_name: spell_name, source: source, spell_tier: Integer(spell_tier),
        cast_skill: cast_skill,
        turns_remaining: (ends_on_round ? nil : Integer(turns_required) - 1),
        ends_on_round: ends_on_round, time: time,
        committed_this_turn: true
      }.compact
      sync_casting_condition(c[:creature_id])
      persist!
      c[:casting].last.dup
    end

    # The Long Casts a Combatant is in the middle of (encounter_design.md →
    # While casting), each with what is left of it: `left` in `left_unit`s.
    # `ready`: its time is up, and it waits for its caster to finish it.
    def casting(combatant_id)
      c = combatant_for(combatant_id) or return []
      round = current_abs_round
      c[:casting].map do |e|
        ready = cast_ready?(e, round)
        if e[:ends_on_round]
          rounds = round ? [e[:ends_on_round] - round, 0].max : nil
          e.merge(ready: ready, left: rounds, left_unit: 'rounds')
        else
          # The turn it is casting in, and the turns after it.
          e.merge(ready: ready, left: [e[:turns_remaining].to_i, 0].max + 1, left_unit: 'turns')
        end
      end
    end

    def casting?(combatant_id) = casting(combatant_id).any?

    # Nothing is open to the Combatant but its cast (While casting): it holds
    # a Casting Entry, or carries a Condition flagged `cast_only` — `casting`,
    # which the Game Master may also lay by hand.
    def cast_only?(combatant_id)
      c = combatant_for(combatant_id) or return false
      return true if c[:casting].any?
      inst = conditions_for(c[:creature_id])
      inst.respond_to?(:flag?) && inst.flag?('cast_only')
    rescue StandardError
      false
    end

    # The Conditions holding the Combatant to a cast it has no Casting Entry
    # for — `casting` laid by hand: [{ name:, turns_left: }].
    def cast_only_conditions(combatant_id)
      c = combatant_for(combatant_id) or return []
      return [] if c[:casting].any?
      inst = conditions_for(c[:creature_id])
      return [] unless inst.respond_to?(:effects_flagged)
      names = inst.effects_flagged('cast_only')
      inst.active_conditions.select { |cond| names.include?(cond[:name]) }
    rescue StandardError
      []
    end

    # Conditions are stored apart from the Combat State, so the two are
    # brought back in step when the state is loaded.
    def sync_casting_conditions
      @combatants.map { |c| c[:creature_id] }.uniq.each { |id| sync_casting_condition(id) }
      self
    end

    # ---------- Roll Tables of a Spell ----------

    # What a Combatant's Spells drew on their Roll Tables, kept until the
    # Game Master clears it: [{ spell_name:, lines: [<a draw, as it reads>] }].
    def spell_draws(combatant_id)
      c = combatant_for(combatant_id) or return []
      Array(c[:drawn]).map(&:dup)
    end

    def clear_spell_draws(combatant_id, spell_name)
      c = combatant_for(combatant_id) or return false
      before = Array(c[:drawn]).size
      c[:drawn] = Array(c[:drawn]).reject { |d| d[:spell_name].to_s == spell_name.to_s }
      persist!
      c[:drawn].size < before
    end

    # A casting time holds its caster only where it can be counted: minutes
    # on the clock, turns in Combat. Anywhere else the Spell is cast at once.
    def long_cast_held?(time)
      (time || {}).transform_keys(&:to_sym)[:unit].to_s == 'minutes' ? !current_abs_round.nil? : combat_active?
    end

    def long_cast_ready?(combatant_id, spell_name)
      casting(combatant_id).any? { |e| e[:ready] && e[:spell_name].to_s == spell_name.to_s }
    end

    # The caster finishes a Long Cast whose time is up: the entry goes, and
    # the Spell is resolved as any cast is (encounter_design.md → Long Cast).
    def finish_long_cast(combatant_id, spell_name)
      return nil unless long_cast_ready?(combatant_id, spell_name)
      c = find!(combatant_id)
      entry = c[:casting].find { |e| e[:spell_name].to_s == spell_name.to_s }
      c[:casting].delete(entry)
      sync_casting_condition(c[:creature_id])
      persist!
      entry.dup
    end

    # Why the Combatant cannot give this turn to its Long Cast, nil when it
    # can (encounter_design.md → Long Cast → Maintaining).
    def maintain_refusal(combatant_id, spell_name)
      c = combatant_for(combatant_id) or return 'unknown combatant'
      entry = c[:casting].find { |e| e[:spell_name].to_s == spell_name.to_s } or return "not casting #{spell_name}"
      return 'not its turn' unless combat_active? && @acting_combatant_id == c[:id]
      return 'maintained this turn' if entry[:committed_this_turn]
      return 'needs both Main Actions' if c[:main_actions_remaining].to_i < State.main_actions_per_turn
      nil
    end

    # The caster gives its turn to a Long Cast (author, 2026-12-08): every
    # Main Action of a full turn. Returns the entry, nil when it is refused.
    def maintain_long_cast(combatant_id, spell_name)
      return nil if maintain_refusal(combatant_id, spell_name)
      c = find!(combatant_id)
      entry = c[:casting].find { |e| e[:spell_name].to_s == spell_name.to_s }
      c[:main_actions_remaining] = 0
      c[:weapon_attacks_only] = false
      entry[:committed_this_turn] = true
      persist!
      entry.dup
    end

    def cancel_long_cast(combatant_id, spell_name, reason:)
      c = find!(combatant_id)
      entry = c[:casting].find { |e| e[:spell_name] == spell_name }
      return nil unless entry
      c[:casting].reject! { |e| e[:spell_name] == spell_name }
      sync_casting_condition(c[:creature_id])
      persist!
      { source: entry[:source], spell_name: spell_name, reason: reason.to_s }
    end

    # ---------- Per-turn cleanup ----------

    # Returns a list of source-domain notifications the caller should
    # dispatch ({ kind:, source:, spell_name:, ... }).
    def apply_per_turn_cleanup(combatant_id)
      c = combatant_for(combatant_id)
      return [] unless c
      land_rend!(combatant_id)
      notes = []

      # The Combat Pool is NOT refilled here — it refills at the start of
      # the Combatant's turn (Start of Turn), so a spent pool stays spent
      # until then. Luck points clear at the start of the holder's next turn.

      # End-of-turn channel check. A timed channel (Spiritual Weapon) ends when
      # its expiry Round arrives; a true Concentration ends if it was not
      # channeled this turn (auto channels never need the channel action).
      c[:concentration].reject! do |e|
        if e[:expires_on_round] && current_abs_round >= e[:expires_on_round]
          notes << { kind: :concentration_ended, source: e[:source], spell_name: e[:spell_name], reason: 'expired' }
          clear_spell_traces(c[:id], e)
          true
        elsif !e[:channeled_this_turn] && e[:mode] != 'auto'
          notes << { kind: :concentration_ended, source: e[:source], spell_name: e[:spell_name] }
          clear_spell_traces(c[:id], e)
          true
        else
          false
        end
      end

      # End-of-turn cast check. A cast its caster did not give this turn to
      # ends, on the clock or ready as any other; one counted in turns comes
      # a turn closer.
      round = current_abs_round
      c[:casting].reject! do |e|
        unless e[:committed_this_turn]
          notes << { kind: :cast_cancelled, source: e[:source], spell_name: e[:spell_name], reason: 'incomplete_commit' }
          next true
        end
        next false if e[:ends_on_round] || cast_ready?(e, round)
        e[:turns_remaining] -= 1
        notes << { kind: :cast_ready, source: e[:source], spell_name: e[:spell_name] } if e[:turns_remaining] <= 0
        false
      end
      sync_casting_condition(c[:creature_id])

      c[:concentration].each { |e| e[:channeled_this_turn] = false }
      c[:casting].each { |e| e[:committed_this_turn] = false }
      end_turn_for_conditions(c)
      AreaSaves.standing_in(c[:creature_id], round).each { |z| ask_area_save(c[:id], z, 'on_end_of_turn') }
      notes
    end

    # ---------- Area Saves (encounter_design.md → Area Saves) ----------

    # The Saves asked and not landed, less those that no longer matter: the
    # Zone or the Combatant is gone or dead, or nothing it could do is new.
    def area_saves_due
      @area_saves.select do |s|
        next false if s[:result]
        c = combatant_for(s[:combatant_id])
        rule = c && AreaSaves.rule(s[:zone], s[:trigger])
        rule && !creature_dead?(c[:id]) && area_save_matters?(c, rule)
      end.map(&:dup)
    end

    # The ones landed in this turn, with what they did.
    def area_saves_landed = @area_saves.select { |s| s[:result] }.map(&:dup)

    # One waits at a time for each Combatant, Zone and trigger. Nil when
    # nothing is asked.
    def ask_area_save(combatant_id, zone_source, trigger)
      c = combatant_for(combatant_id) or return nil
      rule = AreaSaves.rule(zone_source, trigger) or return nil
      return nil if creature_dead?(c[:id]) || !area_save_matters?(c, rule)
      asked = { combatant_id: c[:id], zone: zone_source.to_s, trigger: trigger.to_s }
      return nil if @area_saves.any? { |s| s[:result].nil? && s.slice(*asked.keys) == asked }
      @area_saves << asked.merge(id: SecureRandom.hex(4))
      persist!
      @area_saves.last.dup
    end

    def note_area_save(id, **attrs)
      s = @area_saves.find { |x| x[:id] == id.to_s } or return nil
      s.merge!(attrs)
      persist!
      s.dup
    end

    def drop_area_save(id)
      gone = @area_saves.reject! { |s| s[:id] == id.to_s }
      persist! if gone
      !gone.nil?
    end

    # Land a Save: +result+ is fail, fumble or success, +rounds+ how long what
    # it lays lasts (nil: until removed). Returns the names it comes to, a step
    # the catalog has no Condition for among them (buried): that one is the
    # Game Master's.
    def land_area_save(id, result, rounds: nil)
      s = @area_saves.find { |x| x[:id] == id.to_s } or return nil
      rule = AreaSaves.rule(s[:zone], s[:trigger]) or return nil
      c = combatant_for(s[:combatant_id]) or return nil
      inst = conditions_for(c[:creature_id])
      active = active_condition_names(c[:creature_id])
      names = AreaSaves.outcome(rule[:spec], result, active)
      lesser = AreaSaves.with_lesser(active, inst.catalog) - active
      (names - lesser).select { |n| inst.catalog.effect_name?(n) }.each do |n|
        route_cast_effect(c[:id], { kind: 'effect', name: n, turns: rounds }, { source: rule[:source] })
      end
      names
    end

    # Debit a Combatant's Mana for a Reaction Ability it used during another
    # Combatant's action (Better Lucky Than Good / Danger Sense / Primal
    # Tenacity), or a Ritual as it is drawn. Returns the Mana actually
    # spent (clamped to what remains).
    def spend_reaction_mana(combatant_id, amount)
      return 0 unless amount.to_i.positive?
      c = combatant_for(combatant_id) or return 0
      creature = lookup!(c[:creature_id])
      mana_max = (creature.respond_to?(:max_mana) ? creature.max_mana : nil)
      return 0 unless mana_max
      conditions_for(c[:creature_id]).apply_mana_cost(amount: amount.to_i, mana_max: mana_max)
    rescue StandardError
      0
    end

    # ---------- Internal ----------

    private

    def area_save_matters?(c, rule)
      inst = conditions_for(c[:creature_id])
      laid = inst.effect_names_from("#{rule[:source]}:")
      AreaSaves.matters?(rule[:spec], AreaSaves.with_lesser(laid, inst.catalog), active_condition_names(c[:creature_id]))
    end

    def note_ended_turn(combatant_id)
      @ended_turns << combatant_id
      @ended_turns.shift while @ended_turns.size > Config.turns_kept
    end

    # A turn given back (back_turn) was ended once already: nothing ends or
    # counts down again. A Rend held since then still lands.
    def end_turn_given_back(c)
      land_rend!(c[:id])
      c[:concentration].each { |e| e[:channeled_this_turn] = false }
      c[:casting].each { |e| e[:committed_this_turn] = false }
    end

    # The turn returns to who was up when it was given back, their own turn
    # as they left it. The Dead are passed over. False when nobody waits.
    def resume_waiting_turn
      while (waiting = @turn_returns.pop)
        c = combatant_for(waiting[:id]) or next
        @acting_combatant_id = c[:id]
        unless creature_dead?(c[:id])
          c[:turn_started] = waiting[:started]
          return true
        end
        apply_per_turn_setup(c[:id]) unless waiting[:started]
      end
      false
    end

    # End Concentration for every Entry +c+ holds. Does not persist.
    # A Spell's Effect, or one of an Ability that cost Mana.
    def magical_source?(src)
      return true if src.start_with?('encounter:cast:')
      return false unless src.start_with?('special:')
      name = src.split(':')[2].to_s
      Integer((Abilities.lookup(name)&.dig('mana_cost') rescue nil) || 0).positive?
    rescue StandardError
      false
    end

    def end_all_channels(c)
      stays, ends = c[:concentration].partition { |e| e[:unbroken] }
      ended = ends.map do |e|
        clear_spell_traces(c[:id], e)
        { combatant_id: c[:id], spell_name: e[:spell_name], source: e[:source], id: e[:id] }
      end
      c[:concentration].replace(stays)
      ended
    end

    # Stop every Long Cast +c+ is in the middle of. Does not persist the
    # Combat State.
    def stop_all_casts(c)
      stopped = c[:casting].map do |e|
        { combatant_id: c[:id], spell_name: e[:spell_name], source: e[:source], kind: :casting }
      end
      return stopped if stopped.empty?
      c[:casting].clear
      sync_casting_condition(c[:creature_id])
      (Conditions.store.persist! rescue nil) unless @conditions_for
      stopped
    end

    # One Concentration Save per Concentration + Casting entry. Penalty
    # magnitude = spell_tier + damage_dealt (Circumstance). On failure
    # the entry is torn down (End Concentration / Cancel Long Cast,
    # reason: damage). Returns the source-domain notifications.
    def trigger_concentration_saves(combatant, damage_dealt, save_resolver)
      notes = []
      combatant[:concentration].dup.each do |e|
        # Timed channels are not true Concentration — taking damage never breaks
        # them. Spiritual Weapon (auto mode) is the exception: it needs
        # Concentration as well as running out after its duration.
        next if e[:unbroken] || (e[:expires_on_round] && e[:mode].to_s != 'auto')
        penalty = e[:spell_tier] + damage_dealt
        passed = save_resolver.call(spell_name: e[:spell_name], cast_skill: e[:cast_skill],
                                    penalty: penalty, kind: :concentration)
        unless passed
          ended = end_concentration(combatant[:id], e[:id] || e[:spell_name])
          notes << ended.merge(kind: :concentration_ended) if ended
        end
      end
      combatant[:casting].dup.each do |e|
        penalty = e[:spell_tier] + damage_dealt
        passed = save_resolver.call(spell_name: e[:spell_name], cast_skill: e[:cast_skill],
                                    penalty: penalty, kind: :casting)
        unless passed
          cancelled = cancel_long_cast(combatant[:id], e[:spell_name], reason: 'damage')
          notes << cancelled.merge(kind: :cast_cancelled) if cancelled
        end
      end
      notes
    end

    # ---------- Cast helpers ----------

    # A Creature with a Casting Entry carries the `casting` Condition: laid
    # with its first entry, lifted with its last. A `casting` laid by hand
    # has another Source ID and is left alone.
    def sync_casting_condition(creature_id)
      inst = conditions_for(creature_id)
      return unless inst.respond_to?(:apply_named_effect)
      if @combatants.any? { |c| c[:creature_id] == creature_id && c[:casting].any? }
        inst.apply_named_effect(CASTING_CONDITION, source_id: LONG_CAST_SOURCE)
      else
        inst.remove_effects_by_prefix("#{LONG_CAST_SOURCE}:")
      end
    rescue StandardError
      # A catalog without the Condition: the Casting Entry holds its caster alone.
      nil
    end

    def cast_error(msg)
      { ok: false, error: msg, committed: false, pool_spends: [], targets: [], sustain: nil }
    end

    # The targets magic restores nothing to (conditions_design.md → Magic
    # toxicity), read before the cast's own toxicity lands. A channel goes by
    # what they were when its Spell was cast.
    def oversaturated_targets(targets, held)
      return Array(held[:oversaturated]).map(&:to_i) if held
      targets.filter_map do |t|
        inst, creature = target_conditions(t[:id]), combatant_creature(t[:id])
        next unless inst && creature
        t[:id] if inst.oversaturated?(**toxicity_scores(inst, creature))
      end
    end

    # A Spell that heals or restores mana does an Oversaturated target no good
    # at all; its damage, and any other Spell, lands as usual.
    def withhold_healing(targets, saturated, spell)
      targets.map do |t|
        heals = spell[:bleed_reduction].to_i.positive? || Array(t[:effects]).any? { |e| %w[heal mana mending].include?(e[:kind].to_s) }
        next t unless heals && saturated.include?(t[:id])
        t.merge(oversaturated: true, effects: Array(t[:effects]).select { |e| e[:kind].to_s == 'damage' })
      end
    end

    # The cast's Magic Toxicity lands on each target, never the caster
    # (conditions_design.md → Magic Toxicity), less the target's own reducer
    # (Saturation Resistance) but not below `floor`. Returns the totals and
    # each target's own (`targets`). A Save that halves the Spell (Harm) halves
    # none of it; any other made Save lets none land, and neither does a Spell
    # the target reflected.
    def cast_toxicity(targets, amount, floor, commit:)
      landing = targets.reject do |t|
        outcome = t[:outcome].to_s
        outcome.start_with?('reflected') || (outcome.start_with?('saved') && outcome != 'saved_halved')
      end
      rows = amount.to_i.positive? ? landing.map { |t| target_toxicity(t[:id], amount.to_i, floor.to_i, commit) } : []
      { requested: rows.sum { |r| r[:requested].to_i },
        charisma_damage: rows.sum { |r| r[:charisma_damage].to_i },
        targets: rows }
    end

    def target_toxicity(id, amount, floor, commit)
      creature = combatant_creature(id)
      inst = target_conditions(id)
      return { id: id, requested: amount, charisma_damage: 0 } unless inst
      reducer = creature ? Feats.toxicity_reduction(creature).to_i : 0
      amount = [amount - reducer, [floor, amount].min].max if reducer.positive?
      scores = toxicity_scores(inst, creature)
      damage = commit ? inst.apply_magic_toxicity(amount: amount, **scores) : inst.toxicity_damage(amount: amount, **scores)
      { id: id, requested: amount, charisma_damage: damage }
    end

    def toxicity_scores(inst, creature)
      { charisma: (creature&.attribute_value(inst.catalog.toxicity_threshold_attribute) rescue 0).to_i,
        tier: (creature&.tier rescue 0) || 0 }
    end

    # A Save-based target: net the caster's Successes against the target's Save
    # (Encounter::Cast.resolve_save). No defender Combat-Pool cost.
    def cast_save_target(t, caster)
      outcome, effects = Cast.resolve_save(effects: t[:effects], caster_successes: caster[:successes],
                                           save: t[:save])
      # The Save's own named outcomes (abilities_design.md → Save Spec): its
      # `fail` Effects land on a failed Save, or when none was rolled; its
      # `success` Effects on a Save that succeeded.
      if outcome == 'failed_save' && t.key?(:fumble_conditions) &&
         Cast.save_fumbled?(save: t[:save])
        dropped = Array(t[:fumble_replaces]).map(&:to_s)
        effects = effects.reject { |e| e[:kind].to_s == 'effect' && dropped.include?(e[:name].to_s) }
        return { id: t[:id], outcome: 'fumbled_save', effects: effects + Array(t[:fumble_conditions]), defender_pool: nil }
      end
      effects += Array(t[:fail_conditions]) if %w[hit failed_save].include?(outcome)
      effects += Array(t[:success_conditions]) if outcome.start_with?('saved')
      out = { id: t[:id], outcome: outcome, effects: effects, defender_pool: nil }
      out[:critical] = true if outcome.start_with?('saved') && save_critical?(t[:save], caster)
      out
    end

    # A Save is the saver's Check, the casting check its Opposing Roll: its
    # Degree of Success is what it was made by (encounter_design.md → A Critical).
    def save_critical?(save, caster)
      DiceResolution.critical?(ace_count: save[:aces],
                               degree_of_success: save[:successes].to_i - caster[:successes].to_i)
    end

    # The casting check with nothing rolled against it: its Successes are its
    # Degree of Success.
    def casting_critical?(payload, caster, targets)
      return false if payload[:begin]
      return false if targets.any? { |t| t[:save] || t[:defense] }
      DiceResolution.critical?(ace_count: caster[:aces], degree_of_success: caster[:successes])
    end

    # An attack-roll Spell target: net the casting check against the target's
    # Defensive Action (Block / Dodge, eligibility + Pool cost from
    # Encounter::Attack). At the Default Success Threshold the Spell hits — damage is the
    # Spell's own Effects when it states them, else the default Spell damage
    # computed with the *net* Successes; otherwise it misses for no Effect.
    def cast_attack_target(t, spell, caster, casting_stat)
      defense  = t[:defense] || {}
      choice   = defense[:choice].to_s
      declared = !(choice.empty? || choice == 'none')
      if declared && !Attack.defense_eligible?(choice, 'spell')
        return { id: t[:id], outcome: 'ineligible_defense', effects: [], defender_pool: nil,
                 error: "#{choice} is not eligible against a spell attack" }
      end

      opposing = declared ? defense[:successes].to_i : 0
      net = caster[:successes].to_i - opposing
      defender_pool = nil
      if declared && Attack.defense_spec(choice)[:pool_cost] && t[:id]
        defender_pool = { id: t[:id], amount: pool_cost(defense) }
      end

      unless DiceResolution.success?(net)
        return { id: t[:id], outcome: declared ? 'defended' : 'missed', effects: [],
                 defender_pool: defender_pool, net_dos: net }
      end

      effects = cast_attack_effects(t, spell, net, casting_stat)
      if declared && choice == 'block' && (extra = failed_block_resilience(t[:id])).positive?
        effects = effects.map { |e| e[:kind].to_s == 'damage' ? e.merge(extra_resilience: e[:extra_resilience].to_i + extra) : e }
      end
      { id: t[:id], outcome: 'hit', effects: effects, defender_pool: defender_pool, net_dos: net }
    end

    # A Spell turned on its caster by a Mirror Shield's Critical: a Block, with
    # the Successes it won by behind the Spell, or a Dexterity save, as if the
    # caster had failed it. [the bearer's own result, the caster's], or nil.
    def reflected_spell(result, t, spell, caster, casting_stat)
      return nil unless t[:reflects] && t[:id].to_i != caster[:id].to_i
      effects =
        if result[:critical]
          Array(t[:effects]) + Array(t[:fail_conditions])
        elsif result[:outcome] == 'defended' && t.dig(:defense, :choice).to_s == 'block' &&
              DiceResolution.critical?(ace_count: t.dig(:defense, :aces), degree_of_success: -result[:net_dos].to_i)
          cast_attack_effects(t, spell, -result[:net_dos].to_i, casting_stat)
        end
      return nil unless effects
      [result.merge(outcome: 'reflected', critical: true, effects: []),
       { id: caster[:id], outcome: 'hit', effects: effects, defender_pool: nil }]
    end

    # What an attack-roll Spell does to a target with that many Successes
    # behind it: its own damage Effects when it states them, else the default
    # Spell damage, ahead of its other Effects.
    def cast_attack_effects(t, spell, successes, casting_stat)
      base_effects = Array(t[:effects])
      return base_effects if base_effects.any? { |e| e[:kind].to_s == 'damage' }
      dmg = Cast.default_spell_damage(casting_stat: casting_stat, bonus: t[:cast_bonus] || spell[:cast_bonus],
                                      successes: successes, damage_mod: spell[:damage_mod])
      [{ kind: 'damage', damage_type: (spell[:damage_type] || 'force').to_s,
         threshold: spell[:threshold], amount: dmg }] + base_effects
    end

    # The creature a burst is aimed at takes at least half damage whatever its
    # defense rolls (abilities_design.md → Elemental Ladder): half of what
    # the Spell deals undefended. A defense that stops the attack outright
    # leaves that half and nothing else the Spell does on a hit.
    def at_least_half_damage(result, t, spell, caster, casting_stat)
      floors = cast_attack_effects(t, spell, caster[:successes].to_i, casting_stat)
               .select { |e| e[:kind].to_s == 'damage' }.map { |e| Cast.halve_effect(e) }
      case result[:outcome]
      when 'hit'
        left = floors.dup
        effects = result[:effects].map do |e|
          next e unless e[:kind].to_s == 'damage' && (floor = left.shift)
          e.merge(amount: [e[:amount].to_i, floor[:amount].to_i].max)
        end
        result.merge(effects: effects)
      when 'defended', 'missed'
        result.merge(outcome: 'half_damage', effects: floors)
      else
        result
      end
    end

    # Apply one target's resolved Effects, routing each to its owning domain.
    def apply_cast_target(t, spell)
      applied = Array(t[:effects]).map { |e| route_cast_effect(t[:id], e, spell) }.compact
      cast_target_result(t, applied)
    end

    def cast_target_result(t, applied)
      out = { id: t[:id], outcome: t[:outcome], applied: applied }
      out[:critical] = true if t[:critical]
      out[:oversaturated] = true if t[:oversaturated]
      out
    end

    # A Heal-style channel reduces each target's bleeding by `amount` (the spell
    # already resolved `spell_tier*2*success` to a number). On commit it drains
    # the target's `bleeding` Affliction Potency (Conditions' Reduce Affliction
    # Potency); a preview just reports the amount. Appended to the target's
    # applied Effects so the result shows it.
    def apply_bleed_reduction!(targets, amount, commit:)
      return if amount.to_i <= 0
      targets.each do |t|
        next if t[:oversaturated]
        if commit
          inst = target_conditions(t[:id])
          removed = inst ? inst.reduce_affliction_potency('bleeding', amount) : 0
          t[:applied] = Array(t[:applied]) + [{ kind: 'bleed_reduction', requested: amount, removed: removed }]
        else
          t[:applied] = Array(t[:applied]) + [{ kind: 'bleed_reduction', requested: amount }]
        end
      end
    end

    # Replace each heal Effect's Severity map with the DM-entered amounts (one
    # editable box per Severity on the confirm page). Keyed by target id; a
    # Severity left blank or non-positive is dropped, so the heal cures exactly
    # what was entered. Non-heal Effects and untouched targets are unchanged.
    def apply_heal_override!(resolved, heals)
      by_id = {}
      Array(heals).each { |h| by_id[h[:target_id].to_i] = (h[:severity_map] || {}) }
      resolved.each do |t|
        ov = by_id[t[:id].to_i] or next
        t[:effects] = Array(t[:effects]).map do |e|
          next e unless e[:kind].to_s == 'heal'
          sev = %i[minor moderate major].each_with_object({}) do |k, h|
            v = (ov[k] || ov[k.to_s]).to_i
            h[k] = v if v.positive?
          end
          e.merge(severity_map: sev)
        end
      end
    end

    # Replace each damage Effect's amount with the DM-entered value (one editable
    # box per damaged target on the confirm page). Keyed by target id; the new
    # amount (floored at 0) routes through Apply Damage exactly as the computed
    # amount would, so the Severity split is recomputed from what the DM entered.
    # Non-damage Effects and untouched targets are unchanged.
    def apply_damage_override!(resolved, damages)
      by_id = {}
      Array(damages).each { |d| by_id[d[:target_id].to_i] = d[:amount].to_i }
      resolved.each do |t|
        next unless by_id.key?(t[:id].to_i)
        amt = [by_id[t[:id].to_i], 0].max
        t[:effects] = Array(t[:effects]).map do |e|
          e[:kind].to_s == 'damage' ? e.merge(amount: amt) : e
        end
      end
    end

    # What the caster gains by a Spell that slew a creature of its Tier or
    # higher (abilities_design.md → Slay Block): a target of its own, or none.
    def slayer_gains(resolved, caster_id, spell)
      gain = spell[:slay] or return []
      slain = resolved.select { |t| Array(t[:effects]).any? { |e| e[:kind].to_s == 'slay' } }
      return [] unless slain.any? { |t| combatant_tier(t[:id]) >= spell[:tier].to_i }
      fx = [{ kind: 'heal', severity_map: gain[:heal] }]
      fx << { kind: 'modifiers', modifiers: gain[:modifiers], duration: gain[:duration] } if Array(gain[:modifiers]).any?
      [{ id: caster_id, outcome: 'hit', effects: fx, defender_pool: nil }]
    end

    # Major damage enough to be dead of it, past any Temporary Hit Points.
    def slay!(combatant_id, inst)
      max = (combatant_creature(combatant_id).max_hit_points rescue 0).to_i
      inst.state.temporary_hit_points = nil
      inst.apply_hit_point_damage(major: (inst.catalog.death_multiplier * max).ceil)
      DamageFeed.affliction(combatant_id, 'Slain')
    end

    # Purge Poison: +amount+ off each poison the Creature carries. Returns what each lost.
    def relieve_poisons(target_id, inst, amount)
      poisons = inst.state.afflictions.keys.select { |n| inst.catalog.affliction(n)['category'] == 'poison' }
      poisons.to_h do |name|
        removed = inst.reduce_affliction_potency(name, amount)
        DamageFeed.affliction(target_id, "#{name.to_s.split('_').map(&:capitalize).join(' ')} \u2212#{removed}")
        [name.to_s, removed]
      end
    end

    def route_cast_effect(target_id, eff, spell)
      inst = target_conditions(target_id) or return nil
      case eff[:kind].to_s
      when 'damage'
        type = (eff[:damage_type] || 'physical').to_s
        raw  = eff[:amount].to_i
        out  = apply_damage(target_id, raw, type, threshold: Severity.threshold_for(type, eff[:threshold]), split: eff[:split],
                            extra_resilience: eff[:extra_resilience].to_i)
        { kind: 'damage', amount: raw, damage_type: type, severity_map: out[:severity_map] }
      when 'affliction'
        inflict_affliction_on(target_id, eff[:name], eff[:amount], eff[:tier].to_i) unless eff[:on_turn]
        eff.slice(:kind, :name, :amount, :on_turn)
      when 'poison_relief'
        eff.slice(:kind, :amount).merge(removed: relieve_poisons(target_id, inst, eff[:amount].to_i))
      when 'mending'
        inst.apply_named_effect('regrowth', source_id: 'mending', turns: own_turns(target_id, eff[:turns]),
                                metadata: { 'mending' => JSON.parse(eff[:mending].to_json), 'turns' => eff[:turns] })
        eff.slice(:kind, :turns)
      when 'slay'
        slay!(target_id, inst)
        { kind: 'slay' }
      when 'heal'
        healed = inst.apply_heal(eff[:severity_map] || {})
        { kind: 'heal', healed: healed }
      when 'mana'
        restored = inst.restore_mana(eff[:amount].to_i)
        { kind: 'mana', restored: restored }
      when 'temp_hp'
        eff = eff.merge(ends_on_round: temp_hp_ends_on_round(target_id, eff[:ends_on_round]))
        inst.apply_temporary_hit_points(amount: eff[:amount].to_i, source_id: cast_source_id(spell),
                                        ends_on_round: eff[:ends_on_round])
        # Ward (and any temp-HP Spell that marks one) shows a matching condition
        # that expires together with its temp HP.
        if (cond = spell[:temp_hp_condition]) && inst.respond_to?(:apply_named_effect)
          inst.apply_named_effect(cond.to_s, source_id: "#{cast_source_id(spell)}:cond",
                                  ends_on_round: eff[:ends_on_round])
        end
        { kind: 'temp_hp', amount: eff[:amount].to_i }
      when 'effect'
        name = eff[:name].to_s
        DamageFeed.affliction(target_id, name.split('_').map(&:capitalize).join(' '))
        # One source per name, so a Save that lays two (a laughing fit is
        # stunned and prone) keeps both.
        escape = spell[:escape] || spell['escape']
        alone  = spell[:attacked_alone] || spell['attacked_alone']
        turn_save = spell[:turn_save] || spell['turn_save']
        inst.apply_named_effect(name, source_id: "#{cast_source_id(spell)}:#{name}",
                                      ends_on_round: eff[:ends_on_round],
                                      turns: own_turns(target_id, eff[:turns]),
                                      metadata: { 'escape' => escape&.transform_keys(&:to_s), 'attacked_alone' => alone,
                                                  'turn_save' => turn_save&.transform_keys(&:to_s),
                                                  'emotion' => (true if spell[:emotion] || spell['emotion']),
                                                  'penalty' => (eff[:amount] if name == 'jingled'),
                                                  'burning' => (eff[:amount] if name == 'burning') }.compact)
        rage_ended_by(target_id, name)
        inst.end_suppressed_effects if spell[:ends_suppressed] || spell['ends_suppressed']
        { kind: 'effect', name: name, turns: eff[:turns], amount: eff[:amount] }.compact
      when 'modifiers'
        Array(eff[:modifiers]).each do |m|
          inst.apply_effect('target_key' => m[:target_key], 'bonus_type' => m[:bonus_type],
                            'amount' => m[:amount], 'ends_on_round' => m[:ends_on_round],
                            'turns_left' => own_turns(target_id, m[:turns]),
                            'metadata' => (m[:turns] ? { 'effect_name' => 'regrowth' } : {}),
                            'source_id' => "#{cast_source_id(spell)}:#{Array(m[:target_key]).join('+')}")
        end
        { kind: 'modifiers', modifiers: eff[:modifiers] }
      end
    rescue StandardError => e
      { kind: eff[:kind].to_s, error: e.message }
    end

    # Turn one spell `modifiers` Effect into concrete Active-Effect data: each
    # modifier's `add` is evaluated against the caster bindings (literals pass
    # through; formulas like `caster_tier` resolve), a non-`all`
    # descriptor narrows the target_key, and a turns-based duration sets expiry.
    # `own_turns`: it lasts that many of the target's turns, not Rounds.
    def resolve_modifier_effect(eff, binds)
      turns = duration_turns(eff[:duration], binds) if eff[:own_turns]
      ends  = modifier_ends_on_round(eff[:duration], binds) unless turns
      mods = Array(eff[:modifiers]).filter_map do |raw|
        m = (raw.transform_keys(&:to_s) rescue raw)
        target = m['target'] or next
        btype  = m['type'] or next
        amount = eval_modifier_amount(m['add'], binds)
        next if amount.nil?
        descriptors = Array(m['descriptors']).map(&:to_s).reject { |d| d == 'all' }
        tkey = descriptors.empty? ? target.to_s : descriptors
        { target_key: tkey, bonus_type: btype.to_s, amount: amount, ends_on_round: ends, turns: turns }.compact
      end
      { kind: 'modifiers', modifiers: mods }
    end

    # A modifier `add` resolved to an integer: a literal as-is, a Formula
    # evaluated against the caster bindings, nil when it cannot resolve.
    def eval_modifier_amount(add, binds)
      return add if add.is_a?(Integer)
      return nil if add.nil?
      return add.to_i if add.to_s.match?(/\A-?\d+\z/)
      return nil unless defined?(Abilities::Formula)
      Abilities::Formula.evaluate(add.to_s, binds).to_i
    rescue StandardError
      nil
    end

    # When temporary hit points end on this Creature: a Feat may stretch the
    # time they last (Extended Health).
    def temp_hp_ends_on_round(target_id, ends_on_round)
      now = current_abs_round
      return ends_on_round unless ends_on_round && now
      c = combatant_for(target_id)
      factor = Feats.temp_hp_duration_factor(c && (lookup!(c[:creature_id]) rescue nil))
      now + ((ends_on_round - now) * factor)
    end

    # The absolute Round a buff expires on; nil for an instant or open-ended
    # duration, which the DM clears.
    def modifier_ends_on_round(duration, binds)
      turns = duration_turns(duration, binds)
      turns ? current_abs_round + turns : nil
    end

    # A `duration` ("rank turns", "rank minutes", "1 hour") as a count of
    # Rounds; nil for any other duration.
    def duration_turns(duration, binds)
      Duration.rounds(duration, binds)
    end

    # A Spell's Tier as its Formulas read it: Tier 0 counts as 0.5, so a
    # Trivial Spell's `tier * 2` bonus is +1 and not +0.
    def formula_tier(tier)
      TierMismatch.effective_tier(tier.to_i)
    end

    # abilities_glossary.md → Ability Rank; `min_rank` is a Potion's
    # (equipment_design.md → Item Forms → Rank).
    def cast_rank(caster_creature, spell)
      skill = (spell[:cast_skill] || Cast::DEFAULT_CAST_SKILL).to_s
      [(Proficiencies.effective_ranks(skill, caster_creature) rescue 0).to_i, spell[:min_rank].to_i].max
    end

    # +turns+ of the target's own turns, counted from now: a turn it is in the
    # middle of is not one of them.
    def own_turns(target_id, turns)
      return nil if turns.nil?
      [turns.to_i, 1].max + (target_id == @acting_combatant_id ? 1 : 0)
    end

    # Preview a target's resolved Effects without mutating (damage is bucketed
    # by the Severity pipeline, exactly as the commit would).
    def preview_cast_target(t)
      applied = Array(t[:effects]).map do |eff|
        case eff[:kind].to_s
        when 'damage'
          type = (eff[:damage_type] || 'physical').to_s
          { kind: 'damage', amount: eff[:amount].to_i, damage_type: type,
            severity_map: preview_severity(t[:id], eff[:amount].to_i, type, Severity.threshold_for(type, eff[:threshold]), split: eff[:split],
                                            extra_resilience: eff[:extra_resilience].to_i) }
        when 'heal'    then { kind: 'heal', severity_map: eff[:severity_map] || {} }
        when 'mana'    then { kind: 'mana', amount: eff[:amount].to_i }
        when 'temp_hp' then { kind: 'temp_hp', amount: eff[:amount].to_i }
        when 'effect'  then { kind: 'effect', name: eff[:name].to_s, turns: eff[:turns] }.compact
        when 'modifiers' then { kind: 'modifiers', modifiers: eff[:modifiers] }
        when 'slay' then { kind: 'slay' }
        when 'affliction' then eff.slice(:kind, :name, :amount, :on_turn)
        when 'poison_relief' then eff.slice(:kind, :amount)
        when 'mending' then eff.slice(:kind, :turns)
        end
      end.compact
      cast_target_result(t, applied)
    end

    # Register the sustain bookkeeping a Channeled / multi-turn cast needs.
    # +id+ / +targets+: the Concentration Entry's own id and the Combatants
    # the cast acted on (begin_concentration).
    def register_cast_sustain(caster_id, spell, sustain, channel_dice: 0, id: nil, targets: nil, oversaturated: nil)
      s = deep_symbolize(sustain)
      common = { spell_name: spell[:name].to_s, source: cast_source_id(spell),
                 spell_tier: (spell[:tier] || 0).to_i,
                 cast_skill: (spell[:cast_skill] || Cast::DEFAULT_CAST_SKILL).to_s }
      case s[:kind].to_s
      when 'concentration'
        # A reservoir-channel Spell pours the dice it was cast with straight
        # into the Reservoir (they are not rolled). An auto strike (Spiritual
        # Weapon) keeps none: it strikes from the caster's Combat Pool.
        initial = s[:mode].to_s == 'reservoir' ? channel_dice.to_i : (s[:initial_reservoir] || 0).to_i
        # A timed channel (Spiritual Weapon, "rank turns") carries an expiry
        # Round; it is not true Concentration (immune to the damage-break Save)
        # and is dropped by per-turn cleanup when its time runs out.
        exp = concentration_expiry(caster_id, spell)
        entry = begin_concentration(caster_id, **common, mode: (s[:mode] || 'maintain').to_s,
                                    reservoir_reset: (s[:reservoir_reset] || 'per_turn').to_s,
                                    initial_reservoir: initial, expires_on_round: exp,
                                    id: id, targets: targets, zones: [], oversaturated: oversaturated,
                                    unbroken: s[:unbroken])
        # Spiritual Weapon shows a condition on the caster that fades when the
        # weapon's time runs out.
        if exp && spell[:name].to_s.match?(/Spiritual Weapon\z/)
          ci = conditions_for(find!(caster_id)[:creature_id])
          if ci.respond_to?(:apply_named_effect)
            ci.apply_named_effect('spiritual_weapon', source_id: "#{cast_source_id(spell)}:active",
                                  ends_on_round: exp)
          end
        end
        { kind: 'concentration', spell_name: common[:spell_name], reservoir: initial, id: entry[:id] }
      when 'long_cast'
        return register_long_cast(caster_id, common, s[:time]) if s[:time]
        turns = (s[:turns_required] || 1).to_i
        begin_long_cast(caster_id, **common, turns_required: turns)
        { kind: 'long_cast', spell_name: common[:spell_name], turns_required: turns }
      end
    end

    # A held cast channeled on its caster's turn goes on (encounter_design.md
    # → Channel a held Spell).
    def channel_again(entry)
      entry[:channeled_this_turn] = true
      persist!
      { kind: 'concentration', spell_name: entry[:spell_name], reservoir: entry[:reservoir].to_i, id: entry[:id] }
    end

    # A Concentration Entry by its id (an Integer) or by its Spell's name
    # (the first one held).
    def held_entry(combatant, key)
      list = Array(combatant && combatant[:concentration])
      return list.find { |e| e[:id] == key } if key.is_a?(Integer)
      list.find { |e| e[:spell_name].to_s == key.to_s }
    end

    def take_cast_id
      id = @next_cast_id
      @next_cast_id += 1
      id
    end

    # A sustain its caster channels by hand: each cast of it is held on its own.
    def own_channel?(sustain)
      s = sustain && deep_symbolize(sustain)
      !!s && s[:kind].to_s == 'concentration' && Cast::CHANNELED_MODES.include?((s[:mode] || 'maintain').to_s)
    end

    # Keep each Save a cast's targets rolled on the cast's Concentration
    # Entry: a creature rolls one Save per cast, however often it is caught.
    def record_cast_saves(caster_id, entry_id, resolved, targets, caster)
      entry = held_entry(find!(caster_id), entry_id) or return
      kept = Array(entry[:saves])
      resolved.each do |r|
        t = targets.find { |x| x[:id].to_i == r[:id].to_i }
        next unless t && t[:save] && kept.none? { |s| s[:id].to_i == r[:id].to_i }
        failed = !r[:outcome].to_s.start_with?('saved')
        kept << { id: r[:id].to_i, outcome: r[:outcome].to_s,
                  margin: Cast.save_margin(caster[:successes], t[:save]),
                  fumbled: (true if failed && Cast.save_fumbled?(save: t[:save])),
                  critical: r[:critical] }.compact
      end
      entry[:saves] = kept
      persist!
    end

    # A Spell's caster rolls its Roll Tables once per Success of the casting
    # check (encounter_design.md → Roll Tables of a Spell). The draws are
    # kept on the caster, in place of the same Spell's draws before them.
    def draw_spell_tables(caster_id, spell_name, tables, times, critical: nil)
      draws = Array.new(times) { RollTable.draw_each(tables, rng: @rng || Random) }
      c = find!(caster_id)
      c[:drawn] = Array(c[:drawn]).reject { |d| d[:spell_name].to_s == spell_name.to_s }
      unless draws.empty?
        c[:drawn] << { spell_name: spell_name.to_s, lines: draws.map { |d| d[:text] }, critical: critical }.compact
      end
      persist!
      draws
    end

    # A Long Cast's casting time is rolled as the cast is begun
    # (encounter_design.md → Long Cast). Minutes run on the clock; turns are
    # the caster's own.
    def register_long_cast(caster_id, common, time)
      time = Cast.roll_casting_time(time.merge(unit: time[:unit].to_s), rng: @rng || Random)
      if time[:unit] == 'minutes'
        round = current_abs_round
        ends  = round && round + (time[:amount].to_i * rounds_per_day) / MINUTES_PER_DAY
        begin_long_cast(caster_id, **common, ends_on_round: ends, time: time) if ends
      elsif combat_active?
        # Out of Combat there are no turns to hold the caster for.
        begin_long_cast(caster_id, **common, turns_required: [time[:amount].to_i, 1].max, time: time)
      end
      { kind: 'long_cast', spell_name: common[:spell_name], time: time }
    end

    # Is a cast on the clock past its end? (One counted in turns never is.)
    def cast_time_up?(entry, round)
      !!(entry[:ends_on_round] && round && round >= entry[:ends_on_round])
    end

    # Is a Long Cast's time up? On the clock, once its Round has come;
    # counted in turns, once the turns before its last are behind it.
    def cast_ready?(entry, round)
      entry[:ends_on_round] ? cast_time_up?(entry, round) : entry[:turns_remaining].to_i <= 0
    end

    def target_conditions(target_id)
      c = combatant_for(target_id) or return nil
      conditions_for(c[:creature_id])
    end

    # The absolute Round a timed channel expires on (Spiritual Weapon's
    # "rank turns"), or nil for an open-ended channel.
    def concentration_expiry(caster_id, spell)
      dur = spell[:duration]
      return nil if dur.nil?
      cc = combatant_for(caster_id) or return nil
      acc = (lookup!(cc[:creature_id]) rescue nil)
      lvl = (acc&.total_level rescue nil) || (acc&.tier rescue 0) || 0
      modifier_ends_on_round(dur, { 'rank' => cast_rank(acc, spell), 'level' => lvl, 'tier' => formula_tier(spell[:tier]) })
    end

    def cast_source_id(spell)
      (spell[:source] || "encounter:cast:#{spell[:name]}").to_s
    end

    # Names of the Afflictions to resolve at the Start of Turn: those due
    # this Round (Next Resolution Round arrived) plus any active Affliction
    # with no schedule yet (nil). Returns [] when the Round is unknown.
    def due_affliction_names(inst, round)
      return [] unless round
      inst.state.afflictions.each_with_object([]) do |(name, entry), out|
        nr = entry[:next_resolution_round]
        out << name if nr.nil? || nr <= round
      end
    end

    # A Combatant's full Combat Pool size (0 when the Creature can't be
    # resolved or computed). Used to seed an empty pool at Start Combat.
    def combat_pool_size_for(combatant)
      creature = lookup!(combatant[:creature_id])
      return 0 unless creature
      conditions_adjusted_pool(combatant[:creature_id],
                            CombatPool.size_for(creature) + combat_pool_ability_bonus(creature, combatant[:creature_id]))
    rescue StandardError
      0
    end

    # Conditional Combat Pool bonus from the Creature's Granted Abilities. An
    # ability that carries a `combat_pool` Modifier adds it to the max pool;
    # if the ability declares a `required_condition` (e.g. Reckless Attacks
    # needs `rage`), the bonus applies only while that Effect is active on the
    # Creature. So a raging barbarian's pool grows by her class level, and
    # shrinks back when the rage ends.
    # +full_round+: whether a full round attack is under way (an ability with
    # `requires_weapon_attacks_only`, Reckless Attacks, adds its dice only then).
    def combat_pool_ability_bonus(creature, creature_id, full_round: nil)
      feats = Feats.total(creature, 'combat_pool')
      abilities = (creature.granted_abilities rescue [])
      return feats if abilities.empty?
      active = active_condition_names(creature_id)
      if full_round.nil?
        c = @combatants.find { |x| x[:creature_id].to_s == creature_id.to_s }
        full_round = !!(c && c[:weapon_attacks_only])
      end
      abilities.sum do |g|
        name = g[:name].to_s
        defn = ability_def(name) or next 0
        req = defn['required_condition']
        next 0 if req && !active.include?(req.to_s)
        next 0 if defn['requires_weapon_attacks_only'] && !full_round
        modifiers = Array(defn['modifiers']).select { |m| m['target'].to_s == 'combat_pool' }
        next 0 if modifiers.empty? # most abilities: skip resolving their level
        binds = { 'level' => (creature.level_for_ability(name) rescue 0),
                  'tier'  => (creature.tier rescue 0) }
        modifiers.sum { |m| eval_modifier_amount(m['add'], binds) || 0 }
      end + feats
    rescue StandardError
      0
    end

    # The Effect Names currently active on a Creature (e.g. `rage`), or [] when
    # Conditions can't be resolved.
    def active_condition_names(creature_id)
      inst = conditions_for(creature_id)
      Array(inst.active_effect_names(current_round: (current_round rescue nil)))
    rescue StandardError
      []
    end

    # Resolve a Granted Ability's catalog definition. Granted names may be
    # snake_case (from class ability_progression, e.g. `reckless_attacks`)
    # while talent entries are Title Case (`Reckless Attacks`), so fall back to
    # a humanized form, then to the snake-keyed Modifier-ability catalog.
    def ability_def(name)
      return nil unless defined?(Abilities)
      cat = Abilities.catalog
      cat.ability(name) ||
        cat.ability(name.to_s.split('_').map(&:capitalize).join(' ')) ||
        cat.modifier_ability(name)
    rescue StandardError
      nil
    end

    def blank_combatant(id, creature_id, name)
      { id: id, creature_id: creature_id, name: name,
        initiative_string: '', initiative_preroll: '', combat_pool_spent: 0, time_tick_schedule: [],
        luck_points: 0, item_luck: 0, item_luck_next: 0, concentration: [], casting: [], drawn: [], main_actions_remaining: -1,
        saved_again: false,
        weapon_attacks_only: false, ready_draw: nil, thrown: [], rend_held: nil, rend_round: nil, moved: false, stepped: false }
    end

    def recompute_schedules!
      tiers = @combatants.map { |c| tier_of(c[:creature_id]) }
      new_tpr = TimeTicks.ticks_per_round(tiers)
      @time_ticks_per_round = new_tpr
      @time_tick = [@time_tick || 1, new_tpr].min
      @combatants.each do |c|
        c[:time_tick_schedule] = TimeTicks.schedule(tier_of(c[:creature_id]), new_tpr)
      end
    end

    def clear_granted_for(combatant_id)
      @granted_actions.reject! do |g|
        g[:combatant_id] == combatant_id || Array(g[:eligible_targets]).include?(combatant_id)
      end
    end

    def find!(combatant_id)
      @combatants.find { |c| c[:id] == combatant_id } or
        raise ArgumentError, "no Combatant with id #{combatant_id}"
    end

    def combatant_for(combatant_id) = @combatants.find { |c| c[:id] == combatant_id }

    def lookup!(creature_id)
      lk = @creature_lookup || Encounter.creature_lookup
      lk.call(creature_id)
    end
    alias_method :lookup_creature, :lookup!

    def combatant_creature(combatant_id)
      c = combatant_for(combatant_id)
      c && lookup!(c[:creature_id])
    end

    def conditions_for(creature_id)
      cf = @conditions_for || ->(id) { Conditions.store.instance_for(id) }
      cf.call(creature_id)
    end

    # ---- Special Action helpers (see #special_options / #use_special_payload) ----

    # A descriptor for one Granted Ability, or nil when it is not a usable
    # Special action. `name` is the snake_case Granted name; `source` is the
    # Granted Ability's source ("class:<key>" / "race") for the level used in
    # Effect-Hash / duration Formulas.
    def special_descriptor(name, source, creature)
      display = titleize_special(name)
      raw = Abilities.catalog.ability(display) || Abilities.catalog.ability(name.to_s)
      return nil unless raw
      activation = (Abilities.resolve_activation(raw) rescue nil)
      return nil unless Special.usable?(raw, activation)

      level    = special_level_from_source(creature, source)
      resolved = (Abilities.lookup(display, level: level, rank: level) rescue nil) || raw
      {
        name:        display,
        # The granted Ability's own name — NOT `resolved['name']`, which
        # inheritance resolution sets to the base template (so a specific
        # Channel Divinity action like Turn Undead would mislabel as the
        # "Channel Divinity" category).
        label:       display,
        activation:  activation[:alias].to_s,
        action_cost: Special.action_cost(activation[:alias]),
        # Mana from the resolved entry so inherited costs surface — a Channel
        # Divinity action (Turn Undead) inherits `mana_cost: 1` from the base
        # Channel Divinity Talent, which the raw catalog entry omits.
        mana_cost:   Integer((resolved['mana_cost'] || raw['mana_cost']) || 0),
        channeled:   raw.key?('channel') || Special.luck_grant?(raw),
        performance: Special.check_channel?(raw),
        inspires:    Special.luck_grant?(raw),
        self_target: raw['target'] == 'self',
        effects:     (raw['target'] == 'self' ? Special.named_effects(raw['effects']) : []),
        description: (resolved['description'] || raw['description']).to_s
      }
    end

    # A terse summary of what using the Ability changes — shown next to the
    # Confirm button when the DM picks it (e.g. "Spend 4 mana, gain the rage
    # condition."). Free actions cost no Combat Pool, so that clause is
    # omitted when the cost is zero.
    def special_summary(desc)
      clauses = []
      if desc[:channeled]
        # Channeled Abilities choose their channel dice in the roll builder,
        # so don't quote a fixed Combat-Pool number here.
        clauses << "spend #{desc[:mana_cost]} mana" if desc[:mana_cost].to_i.positive?
        clauses << (desc[:inspires] ? 'gain Luck' : "#{desc[:active] ? 'continue' : 'begin'} #{desc[:label]}")
      else
        # Non-channeled (e.g. a Channel Divinity action like Turn Undead): show
        # the Mana cost AND the Combat-Pool dice count together before Confirm.
        cost = []
        cost << "#{desc[:mana_cost]} mana" if desc[:mana_cost].to_i.positive?
        if desc[:action_cost].to_i.positive?
          n = desc[:action_cost].to_i
          cost << "#{n} Combat Pool #{n == 1 ? 'die' : 'dice'}"
        end
        clauses << "spend #{cost.join(' and ')}" unless cost.empty?
        Array(desc[:effects]).each { |fx| clauses << "gain the #{fx} condition" }
      end
      return 'No Mana or Combat-Pool cost.' if clauses.empty?
      summary = clauses.join(', ')
      summary[0] = summary[0].upcase
      "#{summary}."
    end

    # Bardic Inspiration (talents.yaml): 1 Luck per Success into the Bard's own
    # Luck pool, spent as Reactions on other creatures' rolls. A failed check
    # (negative net Successes) gives the DM that much Luck instead.
    def fill_luck_pool(c, successes)
      if successes.negative?
        grant_dm_luck(-successes)
        return { luck_gained: 0, dm_luck_gained: -successes, dm_luck_points: @dm_luck_points }
      end
      { luck_gained: successes, luck_points: grant_luck(c[:id], successes) }
    end

    # Begin (or continue) a Bardic Performance for a channeled Special
    # Ability. `dice` is the DM-chosen channel dice the Performance check was
    # rolled with; a check_successes Reservoir gains `successes × fill ratio`.
    # The cast/channel itself counts as this turn's channel.
    def use_channeled_special(combatant_id, actor, creature, name, raw, dice, successes)
      mode  = raw.dig('channel', 'mode').to_s
      reset = (mode == 'auto') ? 'persistent' : 'per_turn'
      skill = (Array(raw['skills']).first || 'arcana').to_s
      tier  = (creature.tier rescue 0).to_i
      ratio = Integer(raw.dig('reservoir', 'fill', 'ratio') || 1)
      fill  = (raw.dig('reservoir', 'fill', 'source') == 'check_successes' ? successes * ratio : 0)
      fill  = 0 unless mode == 'reservoir'
      # A Bardic Inspiration check with NEGATIVE net Successes does not drain
      # the Reservoir; instead the inverse (a positive amount) is granted to
      # the DM's Luck pool (player id null), which the DM may later spend as
      # Luck. DM Luck does not expire at end of turn/round.
      dm_gain = fill.negative? ? -fill : 0
      delta   = [fill, 0].max
      grant_dm_luck(dm_gain) if dm_gain.positive?

      existing = combatant_for(combatant_id)[:concentration].find { |e| e[:spell_name] == name }
      if existing
        channel(combatant_id, name, dice_spent: dice, reservoir_delta: delta)
      else
        begin_concentration(combatant_id, spell_name: name, source: "special:#{combatant_id}:#{name}",
                            spell_tier: tier, cast_skill: skill, mode: mode,
                            reservoir_reset: reset, initial_reservoir: delta)
      end

      entry = combatant_for(combatant_id)[:concentration].find { |e| e[:spell_name] == name }
      verb  = existing ? 'continues' : 'begins'
      dm_note = dm_gain.positive? ? "; #{dm_gain} Luck to the DM" : ''
      { performance: (existing ? 'continued' : 'started'), reservoir: (entry && entry[:reservoir]),
        dm_luck_gained: dm_gain, dm_luck_points: @dm_luck_points,
        log: "#{actor} #{verb} #{name} (reservoir #{entry && entry[:reservoir]}#{dm_note})" }
    end

    # Apply a self-target Ability's unconditional named Effects to the actor
    # through Conditions. Effects absent from the Conditions catalog are
    # skipped. Returns the names actually applied.
    def apply_self_special_effects(creature_id, inst, creature, level, name, raw)
      effects = Special.named_effects(raw['effects'])
      mods = Array(raw['modifiers']).reject { |m| m['target'].to_s == 'combat_pool' }
      return [] if effects.empty? && mods.empty?
      ends   = special_ends_on_round(raw['duration'], creature, level)
      binds  = special_formula_binds(creature, level)
      applied = []
      # The Ability's own Modifiers (Karthak's Resolve's +5 Morale resilience)
      # last its Duration; Combat Pool ones are passive (combat_pool_ability_bonus).
      mods.each_with_index do |m, i|
        inst.apply_effect(target_key: [m['target'].to_s], bonus_type: m['type'].to_s,
                          amount: eval_modifier_amount(m['add'], binds).to_i,
                          source_id: "special:#{creature_id}:#{name}:mod#{i}", ends_on_round: ends,
                          metadata: { 'effect_name' => name })
      end
      applied << name unless mods.empty?
      effects.each do |fx|
        begin
          # Pass bindings so the Effect's Modifier Formulas (e.g. rage's
          # "1 + level / 3") resolve to concrete amounts the actor actually
          # gains — not just the raging flag.
          inst.apply_named_effect(fx, source_id: "special:#{creature_id}:#{name}:#{fx}",
                                  ends_on_round: ends, metadata: { 'level' => level }, bindings: binds)
          applied << fx
        rescue ArgumentError
          # Effect name not in the Conditions catalog — skip it.
        end
      end
      applied
    end

    # The absolute Round an Ability's Effect expires on ("1 turn", "con/2 +
    # level turns", "1 minute"); nil for "concentration", "1 attack" and other
    # open-ended durations, which the DM clears.
    def special_ends_on_round(duration, creature, level)
      turns = Duration.rounds(duration, special_formula_binds(creature, level))
      base  = current_abs_round
      (base && turns) ? base + turns : nil
    end

    def special_formula_binds(creature, level)
      binds = { 'level' => level, 'rank' => level, 'tier' => (creature.tier rescue 0) }
      %i[str dex con int wis cha].each { |a| binds[a.to_s] = (creature.attribute_value(a) rescue 0) }
      binds
    end

    # Class level granting an Ability (for Effect formulas), found by display
    # name across the Creature's Granted Abilities; falls back to Tier.
    def special_level(creature, display_name)
      source = nil
      if creature.respond_to?(:granted_abilities)
        g = creature.granted_abilities.find { |x| titleize_special(x[:name]) == display_name }
        source = g && g[:source]
      end
      special_level_from_source(creature, source)
    end

    def special_level_from_source(creature, source)
      if source.to_s.start_with?('class:')
        key = Creatures::Advancement.class_of(source.to_s.split(':', 2)[1])
        lvl = (creature.record[:classes][key][:level] rescue nil)
        return Integer(lvl) if lvl
      end
      (creature.tier rescue 0).to_i
    end

    def special_mana_remaining(creature_id, creature)
      return nil unless creature.respond_to?(:max_mana) && creature.max_mana
      [creature.max_mana - conditions_for(creature_id).state.mana_spent, 0].max
    end

    def special_actor_name(c, creature)
      return c[:name] unless c[:name].to_s.empty?
      (creature.respond_to?(:name) && creature.name) || "Creature ##{c[:creature_id]}"
    end

    def titleize_special(key)
      key.to_s.split(/[_\s]+/).reject(&:empty?).map { |w| w[0].upcase + w[1..] }.join(' ')
    end

    # The defender's Damage Resilience for Runtime Bucketing: its Tier, plus a
    # creature's own `damage_resilience` (when it exposes one directly —
    # monsters, test doubles), plus the Resilience of its equipped Armor via
    # Equipment. The sheet combines the same sources
    # (CreatureSheet#defensive_totals), so the displayed and applied values
    # agree. Defaults to 0.
    def defender_damage_resilience(creature)
      equipped_defensive_totals(creature)[:damage_resilience]
    rescue StandardError
      0
    end

    # The defender's passive Damage Reduction — the mirror of
    # defender_damage_resilience: the creature's own `damage_reduction`
    # (direct attribute) plus its equipped Armor's Reduction. Subtracted
    # from incoming damage before the Severity split (weapon and spell
    # paths), alongside the Tier-Mismatch Inherent DR.
    def defender_damage_reduction(creature)
      equipped_defensive_totals(creature)[:damage_reduction]
    rescue StandardError
      0
    end

    # { damage_reduction:, damage_resilience: } for a Creature: its direct
    # attributes (when exposed) added to its equipped-Armor totals.
    def equipped_defensive_totals(creature)
      totals = { damage_reduction: 0, damage_resilience: 0 }
      return totals unless creature
      # A Creature's Tier is flat Damage Resilience (Tier + Armor Resilience
      # + Resilience Modifiers), Tier 0 contributing 0. Damage Reduction does
      # not get the Tier.
      totals[:damage_resilience] += creature.tier.to_i if creature.respond_to?(:tier)
      if creature.respond_to?(:damage_reduction)
        totals[:damage_reduction] += creature.damage_reduction.to_i
      end
      if creature.respond_to?(:damage_resilience)
        totals[:damage_resilience] += creature.damage_resilience.to_i
      end
      totals[:damage_resilience] += Feats.total(creature, 'damage_resilience')
      if creature.respond_to?(:stacked_modifiers)
        totals[:damage_reduction]  += creature.stacked_modifiers('damage_reduction').to_i
        totals[:damage_resilience] += creature.stacked_modifiers('damage_resilience').to_i
      end
      if creature.respond_to?(:id)
        stacks = Equipment.instance.inventory_in_effect("creature:#{creature.id}")
        armor  = Equipment::Details.defensive_totals(stacks, Equipment.catalog)
        totals[:damage_reduction]  += armor[:damage_reduction].to_i
        totals[:damage_resilience] += armor[:damage_resilience].to_i
      end
      totals
    rescue StandardError
      { damage_reduction: 0, damage_resilience: 0 }
    end

    def tier_of(creature_id)
      creature = lookup!(creature_id)
      creature ? (creature.tier rescue 0) : 0
    end

    # Tier of the Creature behind a Combatant ID (0 when unknown). Used by
    # the Tier Mismatch damage-reduction path in resolve_attack_payload.
    def combatant_tier(combatant_id)
      return 0 unless combatant_id
      c = @combatants.find { |x| x[:id] == combatant_id }
      c ? tier_of(c[:creature_id]) : 0
    end

    def current_timestamp
      fn = @current_timestamp_fn || -> { Encounter.current_timestamp }
      ts = fn.call || {}
      ts = ts.transform_keys(&:to_sym) if ts.respond_to?(:transform_keys)
      { day_index: Integer(ts[:day_index] || 0), round_of_day: Integer(ts[:round_of_day] || 0) }
    end

    def rounds_per_day
      @rounds_per_day || Encounter.rounds_per_day
    end

    def notify_round_elapsed
      return @round_elapsed_fn.call if @round_elapsed_fn
      Chronicle.store.advance_time(rounds: 1) if defined?(Chronicle) && Chronicle.respond_to?(:store)
    rescue StandardError
      nil
    end

    def deep_symbolize(obj)
      case obj
      when Hash  then obj.each_with_object({}) { |(k, v), h| h[k.to_sym] = deep_symbolize(v) }
      when Array then obj.map { |v| deep_symbolize(v) }
      else obj
      end
    end

    def attr_scores(creature)
      return creature.scored_attributes if creature.respond_to?(:scored_attributes)
      %i[str dex con int wis cha].each_with_object({}) { |a, h| h[a] = (creature.attribute_value(a) rescue 0) }
    end

    def tox_threshold(inst, creature)
      cha = (creature.attribute_value(inst.catalog.toxicity_threshold_attribute) rescue 0)
      tier = (creature.tier rescue 0)
      inst.toxicity_threshold(cha, tier)
    rescue StandardError
      0
    end

    # Sort key for turn order, matching the Combat Tracker display: rolled
    # Combatants first (by Initiative String descending), un-rolled (empty
    # Initiative String) last, Combat ID breaking ties.
    def turn_sort_key(combatant)
      init = combatant[:initiative_string].to_s
      [init.empty? ? 1 : 0, Initiative.sort_string(init), combatant[:id]]
    end

    def normalize_combatant(c)
      c = c.transform_keys(&:to_s) if c.respond_to?(:transform_keys)
      {
        id:                  Integer(c['id']),
        creature_id:         c['creature_id'].to_s,
        name:                (c['name'] || '').to_s,
        initiative_string:   (c['initiative_string'] || '').to_s,
        # Rolled at Start Combat, shown when its player rolls (encounter_design.md → Rolling Initiative).
        initiative_preroll:  (c['initiative_preroll'] || '').to_s,
        joining:             c['joining'] == true,
        hidden:              c['hidden'] == true,
        combat_pool_spent:   Integer(c['combat_pool_spent'] || 0),
        time_tick_schedule:  Array(c['time_tick_schedule']).map { |n| Integer(n) },
        luck_points:         Integer(c['luck_points'] || 0),
        # Luck from an Item (Martha): this turn's, and what its next turn gets.
        item_luck:           Integer(c['item_luck'] || 0),
        item_luck_next:      Integer(c['item_luck_next'] || 0),
        concentration:       (c['concentration'] || []).map { |e| deep_symbolize(e) },
        casting:             (c['casting'] || []).map { |e| deep_symbolize(e) },
        drawn:               Array(c['drawn']).map { |e| deep_symbolize(e) },
        # Main Actions left this turn. -1 = the Combatant has not begun a turn
        # yet (pre-combat / not their turn); a turn-start sets it to 2.
        main_actions_remaining: Integer(c['main_actions_remaining'] || -1),
        saved_again: c['saved_again'] == true,
        weapon_attacks_only: c['weapon_attacks_only'] == true,
        rend_held:           (c['rend_held'].is_a?(Hash) ? deep_symbolize(c['rend_held']) : nil),
        rend_round:          c['rend_round'],
        # Draw: the piece held ready, and the thrown weapons out of hand.
        ready_draw:          (c['ready_draw'].to_s.empty? ? nil : c['ready_draw'].to_s),
        thrown:              Array(c['thrown']).map(&:to_s),
        moved:               c['moved'] == true,
        stepped:             c['stepped'] == true,
        turn_start:          Array(c['turn_start']).map { |e| symbolize(e) },
        # Absent in data saved before Start Turn: that turn had begun.
        turn_started:        c['turn_started'] != false,
        turn_ending:         c['turn_ending'] == true,
        upkeep_done:         c['upkeep_done'] == true,
        started_tick:        c['started_tick'], upkeep_tick: c['upkeep_tick'], ended_tick: c['ended_tick'],
        turn_saves:          (c['turn_saves'] || {}).to_h { |name, rec| [name.to_s, deep_symbolize(rec)] }
      }
    end

    def stringify_combatant(c)
      {
        'id' => c[:id], 'creature_id' => c[:creature_id], 'name' => c[:name],
        'initiative_string' => c[:initiative_string], 'initiative_preroll' => c[:initiative_preroll].to_s,
        'joining' => c[:joining] == true,
        'hidden' => c[:hidden] == true,
        'combat_pool_spent' => c[:combat_pool_spent],
        'time_tick_schedule' => c[:time_tick_schedule], 'luck_points' => c[:luck_points],
        'item_luck' => c[:item_luck].to_i, 'item_luck_next' => c[:item_luck_next].to_i,
        'concentration' => c[:concentration].map { |e| stringify(e) },
        'casting' => c[:casting].map { |e| stringify(e) },
        'drawn' => Array(c[:drawn]).map { |e| stringify(e) },
        'main_actions_remaining' => c[:main_actions_remaining],
        'weapon_attacks_only' => !!c[:weapon_attacks_only],
        'rend_held' => (c[:rend_held] ? stringify(c[:rend_held]) : nil), 'rend_round' => c[:rend_round],
        'ready_draw' => c[:ready_draw], 'thrown' => Array(c[:thrown]), 'moved' => !!c[:moved], 'stepped' => !!c[:stepped],
        'turn_start' => Array(c[:turn_start]).map { |e| stringify(e) },
        'turn_started' => c[:turn_started] != false, 'turn_ending' => c[:turn_ending] == true, 'upkeep_done' => c[:upkeep_done] == true,
        'started_tick' => c[:started_tick], 'upkeep_tick' => c[:upkeep_tick], 'ended_tick' => c[:ended_tick],
        'turn_saves' => (c[:turn_saves] || {}).transform_values { |rec| stringify(rec) }
      }
    end

    def symbolize(h)
      h.respond_to?(:transform_keys) ? h.transform_keys(&:to_sym) : h
    end

    # Coerce a persisted / supplied Phase to a known symbol, falling back
    # to the default when absent or unrecognized.
    def normalize_phase(value)
      p = value.to_s.to_sym
      PHASES.include?(p) ? p : DEFAULT_PHASE
    end

    def stringify(h)
      h.respond_to?(:transform_keys) ? h.transform_keys(&:to_s) : h
    end
  end

  # Damage cards: whatever an attack or a cast hurts is dealt by its actor.
  module FeedsDamageCards
    def resolve_attack_payload(payload)
      DamageFeed.from(combatant_id: DamageFeed.actor_id(payload, :attacker)) { super }
    end

    def resolve_cast_payload(payload)
      DamageFeed.from(combatant_id: DamageFeed.actor_id(payload, :caster)) { super }
    end
  end
  State.prepend(FeedsDamageCards)
end
