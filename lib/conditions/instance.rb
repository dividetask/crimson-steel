require 'creatures/formula'

module Conditions
  # Pairs a Catalog and a State and exposes the public entry points
  # documented in conditions_design.md. Operations mutate the State
  # in place; reads do not.
  class Instance
    attr_reader :state, :catalog

    def initialize(state: State.new, catalog: Catalog.new)
      @state = state
      @catalog = catalog
    end

    # ===== Apply Hit Point Damage =====
    def apply_hit_point_damage(severity_map)
      sev_map = sym_severity_map(severity_map)
      absorbed_by_temp = sev_zero_map
      to_counters = sev_zero_map
      displaced_source_id = nil

      pool = @state.temporary_hit_points
      pool_remaining = pool ? pool[:amount] : 0

      REVERSE_SEVERITIES.each do |sev|
        amount = sev_map[sev]
        next if amount.zero?
        absorbed = [amount, pool_remaining].min
        pool_remaining -= absorbed
        absorbed_by_temp[sev] = absorbed
        landed = amount - absorbed
        next if landed.zero?
        @state.hp_damage[sev] = (@state.hp_damage[sev] || 0) + landed
        to_counters[sev] = landed
      end

      if pool && pool_remaining <= 0
        displaced_source_id = pool[:source_id]
        @state.temporary_hit_points = nil
      elsif pool
        pool[:amount] = pool_remaining
      end

      {
        absorbed_by_temp: absorbed_by_temp,
        to_counters: to_counters,
        displaced_source_id: displaced_source_id
      }
    end

    # ===== Apply Heal =====
    def apply_heal(severity_map)
      sev_map = sym_severity_map(severity_map)
      healed = sev_zero_map
      leftover = 0

      REVERSE_SEVERITIES.each do |sev|
        pool = sev_map[sev] + leftover
        counter = @state.hp_damage[sev] || 0
        h = [pool, counter].min
        healed[sev] = h
        new_counter = counter - h
        if new_counter.zero?
          @state.hp_damage.delete(sev)
        else
          @state.hp_damage[sev] = new_counter
        end
        leftover = pool - h
      end

      reduce_elemental_wound(healed.values.sum)
      healed
    end

    # ===== Apply Ability Damage =====
    def apply_ability_damage(attribute, severity_map)
      attribute = attribute.to_sym
      sev_map = sym_severity_map(severity_map)
      sev_map.each do |sev, amount|
        next if amount <= 0
        bucket = (@state.ability_damage[sev] ||= {})
        if bucket.key?(attribute)
          bucket[attribute] += amount
        else
          bucket[attribute] = amount
        end
      end
      nil
    end

    # ===== Apply Ability Heal =====
    def apply_ability_heal(severity_map)
      sev_map = sym_severity_map(severity_map)
      healed = sev_zero_map
      leftover = 0

      REVERSE_SEVERITIES.each do |sev|
        pool = sev_map[sev] + leftover
        h_at_sev = 0
        bucket = @state.ability_damage[sev]

        if bucket
          bucket.keys.each do |attr|
            break if pool.zero?
            n = bucket[attr]
            take = [pool, n].min
            bucket[attr] -= take
            pool -= take
            h_at_sev += take
          end
          bucket.reject! { |_, v| v.zero? }
          @state.ability_damage.delete(sev) if bucket.empty?
        end

        healed[sev] = h_at_sev
        leftover = pool
      end

      healed
    end

    # ===== Apply Temporary Hit Points =====
    def apply_temporary_hit_points(amount:, source_id:, ends_on_round: nil)
      current = @state.temporary_hit_points

      if amount <= 0
        if current
          displaced = current[:source_id]
          @state.temporary_hit_points = nil
          return { accepted: true, displaced_source_id: displaced }
        else
          return { accepted: true, displaced_source_id: nil }
        end
      end

      current_amount = current ? current[:amount] : 0
      if amount > current_amount
        displaced = current ? current[:source_id] : nil
        @state.temporary_hit_points = {
          amount: amount, source_id: source_id.to_s, ends_on_round: ends_on_round
        }
        { accepted: true, displaced_source_id: displaced }
      else
        { accepted: false, displaced_source_id: nil }
      end
    end

    # ===== Consume Shock =====
    def consume_shock(max_consume)
      consumed = [@state.shock, max_consume].min
      @state.shock -= consumed
      consumed
    end

    # ===== Apply Magic Toxicity =====
    # Never refused. A Creature already Oversaturated takes 1 Charisma damage
    # for each point; one it takes past its threshold takes none
    # (conditions_design.md → Magic toxicity).
    def apply_magic_toxicity(amount:, charisma:, tier:)
      damage = toxicity_damage(amount: amount, charisma: charisma, tier: tier)
      @state.magic_toxicity += amount
      if damage.positive?
        apply_ability_damage(@catalog.toxicity_threshold_attribute, @catalog.toxicity_damage_severity => damage)
      end
      damage
    end

    # The Charisma damage +amount+ more Magic Toxicity would deal.
    def toxicity_damage(amount:, charisma:, tier:)
      oversaturated?(charisma: charisma, tier: tier) ? amount : 0
    end

    # At or over the Toxicity Threshold: magic restores nothing to the Creature.
    def oversaturated?(charisma:, tier:)
      @state.magic_toxicity >= toxicity_threshold(charisma, tier)
    end

    def toxicity_threshold(charisma, tier)
      threshold = if @catalog.toxicity_threshold_tier_scaled?
                    (charisma * (tier + @catalog.toxicity_threshold_added_to_tier)).floor
                  else
                    charisma.floor
                  end
      [threshold, @catalog.toxicity_threshold_minimum].max
    end

    # ===== Inflict Affliction =====
    def inflict_affliction(name, inflicter_tier:, delta: 1, current_round: nil)
      name = name.to_s
      rule = @catalog.affliction(name)
      existing = @state.afflictions[name]

      if existing
        new_potency = [1, existing[:potency] + delta].max
        existing[:potency] = new_potency
        existing[:inflicting_tier] = [existing[:inflicting_tier], inflicter_tier].max
        # next_resolution_round untouched
        existing.dup
      else
        next_round = current_round ? current_round + @catalog.frequency_rounds(save_frequency(rule)) : nil
        entry = {
          potency: [1, delta].max,
          inflicting_tier: inflicter_tier,
          next_resolution_round: next_round
        }
        @state.afflictions[name] = entry
        entry.dup
      end
    end

    # ===== Reduce Affliction Potency =====
    #
    # A magical cure that drains an active Affliction's Potency by `amount`
    # (e.g. a Heal spell clears bleeding by spell_tier*2 per casting success).
    # Floors at zero, removing the Affliction when its Potency reaches zero.
    # Returns the Potency actually removed; a no-op (0) when the Affliction is
    # not active or `amount` is not positive.
    def reduce_affliction_potency(name, amount)
      name  = name.to_s
      entry = @state.afflictions[name]
      return 0 unless entry && amount.to_i.positive?
      before  = entry[:potency].to_i
      removed = [amount.to_i, before].min
      after   = before - removed
      if after <= 0
        @state.afflictions.delete(name)
      else
        entry[:potency] = after
      end
      removed
    end

    # ===== Resolve Affliction =====
    #
    # The save Roll happens in the caller (Dice Resolution). Pass the
    # rolled DoIS in via `dois:`. The Potency Save Penalty is appended
    # to `save_input[:modifiers]` and surfaced on the result as
    # `:modified_input` so callers can confirm the value used.
    # +amount+ and +potency+: the DM's own numbers for what the save does and
    # the Potency it leaves, in place of what the save works out to
    # (encounter_design.md → Saves at the start of a turn).
    def resolve_affliction(name, save_input, dois:, current_round: nil, creature_tier: 0, amount: nil, potency: nil)
      name = name.to_s
      rule = @catalog.affliction(name)
      entry = @state.afflictions[name] or raise ArgumentError, "no active affliction: #{name}"

      potency_before = entry[:potency]
      divisor = @catalog.potency_divisor

      # 1. Potency Save Penalty (appended, not merged).
      modifiers = (save_input[:modifiers] || save_input['modifiers'] || []).dup
      modifiers << ['Focus', -(potency_before / divisor)]
      modified_input = save_input.merge(modifiers: modifiers)

      outcome = affliction_outcome(name, dois: dois, creature_tier: creature_tier)
      successes = outcome[:successes]
      failures = outcome[:failures]

      # 3. Magnitude.
      magnitude = outcome[:magnitude]
      net_magnitude = amount.nil? ? outcome[:net_magnitude] : [0, amount.to_i].max

      # 4. Apply effect.
      applied = nil
      if net_magnitude > 0 && rule['effect']
        applied = dispatch_affliction_effect(rule['effect'], net_magnitude, name, current_round)
      end

      # 5. Evolve Potency.
      new_potency = potency.nil? ? outcome[:new_potency] : [0, potency.to_i].max

      next_round = nil
      if new_potency.zero?
        @state.afflictions.delete(name)
      else
        entry[:potency] = new_potency
        if current_round
          freq = @catalog.frequency_rounds(save_frequency(rule))
          # Advance from the PREVIOUS scheduled round, not the current
          # round — so when time jumps forward (e.g. +1 minute = 10 rounds)
          # the Affliction stays due and owes one save per missed interval
          # instead of skipping straight to "now". Falls back to the current
          # round only when there was no prior schedule.
          prev = entry[:next_resolution_round]
          next_round = (prev || current_round) + freq
          entry[:next_resolution_round] = next_round
        else
          next_round = entry[:next_resolution_round]
        end
      end

      {
        dois: dois,
        successes: successes,
        failures: failures,
        magnitude: magnitude,
        net_magnitude: net_magnitude,
        applied: applied,
        new_potency: new_potency,
        next_resolution_round: next_round,
        modified_input: modified_input
      }
    end

    # What a save of +dois+ would do to an Affliction, nothing applied: the
    # Magnitude its effect lands with and the Potency it is left at.
    def affliction_outcome(name, dois:, creature_tier: 0)
      name = name.to_s
      rule = @catalog.affliction(name)
      entry = @state.afflictions[name] or raise ArgumentError, "no active affliction: #{name}"
      potency_before = entry[:potency]
      successes = [0, dois].max
      failures = [0, -dois].max
      magnitude = @catalog.base_affliction_magnitude + (potency_before / @catalog.potency_divisor)

      per_success = tier_substitute(rule['potency_per_success'] || @catalog.default_potency_per_success, creature_tier)
      per_failure = tier_substitute(rule['potency_per_failure'] || @catalog.default_potency_per_failure, creature_tier)
      decay       = tier_substitute(rule['potency_decay']       || @catalog.default_potency_decay,       creature_tier)
      delta = -(decay.floor) - (successes * per_success).floor + (failures * per_failure).floor

      { successes: successes, failures: failures, magnitude: magnitude,
        net_magnitude: [0, magnitude - successes].max,
        new_potency: [0, potency_before + delta].max }
    end

    # ===== List Pending Afflictions =====
    def list_pending_afflictions(current_round)
      @state.afflictions.each_with_object([]) do |(name, entry), out|
        next_round = entry[:next_resolution_round]
        out << name if next_round && next_round <= current_round
      end
    end

    # ===== Resolve Due Afflictions =====
    #
    # The block is called with each pending Affliction name and must
    # return a hash with `:save_input` and `:dois` keys.
    def resolve_due_afflictions(current_round:, creature_tier: 0)
      raise ArgumentError, "block required" unless block_given?
      results = []
      loop do
        pending = list_pending_afflictions(current_round)
        break if pending.empty?
        name = pending.first
        provided = yield(name)
        results << resolve_affliction(
          name, provided.fetch(:save_input),
          dois: provided.fetch(:dois),
          current_round: current_round, creature_tier: creature_tier
        )
      end
      results
    end

    # Fatigue track, mildest first (conditions_effect_names.yaml).
    FATIGUE_TRACK = %w[winded tired exhausted].freeze

    # The fatigue stage the Creature is at, or nil.
    def fatigue_stage
      names = active_effect_names
      FATIGUE_TRACK.reverse.find { |n| names.include?(n) }
    end

    # Names the catalog also uses for a derived value adjusted_value reads.
    VALUE_SYNONYMS = { 'movement' => 'speed', 'combat_dice' => 'combat_pool' }.freeze

    # Dice its Major damage takes off the maximum Combat Pool
    # (conditions_design.md → Damage).
    def combat_pool_loss
      @state.hp_damage[:major].to_i * @catalog.combat_pool_loss_per_major_damage
    end

    # +value+ after this Creature's set_value / scale_value mechanics for
    # +target+; a Combat Pool then loses the dice its Major damage takes.
    def adjusted_value(target, value)
      adjusted = value_after_mechanics(target, value)
      return adjusted unless target.to_s == 'combat_pool' && combat_pool_loss.positive?
      [adjusted - combat_pool_loss, 0].max
    end

    def value_after_mechanics(target, value)
      t = target.to_s
      mechs = live_mechanics.select do |m|
        d = m[:data] || {}
        named = (d['target'] || d[:target]).to_s
        %w[set_value scale_value].include?(m[:kind].to_s) && (VALUE_SYNONYMS[named] || named) == t
      end
      return value if mechs.empty?
      sets = mechs.select { |m| m[:kind].to_s == 'set_value' }.map { |m| (m[:data]['value'] || m[:data][:value]).to_i }
      return sets.min unless sets.empty?
      factor = mechs.map { |m| Rational((m[:data]['factor'] || m[:data][:factor]).to_s) }.min
      value - (value * (1 - factor)).floor
    end

    # ===== Apply Effect =====
    def apply_effect(effect)
      e = State.normalize_effect(effect)
      existing_index = @state.effects.find_index { |x| x[:source_id] == e[:source_id] }
      if existing_index
        @state.effects[existing_index] = e
      else
        @state.effects << e
      end
      nil
    end

    # ===== Remove Effects by Prefix =====
    def remove_effects_by_prefix(prefix)
      kept = []
      removed = []
      @state.effects.each do |e|
        if e[:source_id].start_with?(prefix)
          removed << e
        else
          kept << e
        end
      end
      @state.effects = kept
      # Non-modifier Mechanics (flag / display / reroll, e.g. Spiritual Weapon's
      # `spiritual_weapon` marker) live on the sidecar list under the same
      # source_id contract, so purge them by the same prefix.
      kept_mechs = []
      @state.named_effect_mechanics.each do |m|
        if m[:source_id].to_s.start_with?(prefix)
          removed << m
        else
          kept_mechs << m
        end
      end
      @state.named_effect_mechanics = kept_mechs
      removed
    end

    # ===== Get Modifiers =====
    # +except+: an Effect Name whose own Modifiers are left out.
    def get_modifiers(target_key, current_round: nil, except: nil)
      relevant = live_effects.select do |e|
        next false if except && Array(except).map(&:to_s).include?((e[:metadata] || {}).then { |md| md['effect_name'] || md[:effect_name] }.to_s)
        next false unless effect_targets?(e[:target_key], target_key)
        next false if current_round && e[:ends_on_round] && e[:ends_on_round] <= current_round
        next false unless e[:amount].is_a?(Integer)
        true
      end

      by_type = relevant.group_by { |e| e[:bonus_type] }
      out = []
      by_type.each do |bonus_type, list|
        amounts = list.map { |e| e[:amount] }
        pos = amounts.select(&:positive?).max
        neg = amounts.select(&:negative?).min
        out << [bonus_type, pos] if pos
        out << [bonus_type, neg] if neg
      end
      out
    end

    # ===== Modifier Breakdown =====
    # Per-source view of the Modifiers on a target, *before* the per-Bonus-Type
    # collapsing Get Modifiers does — so a sheet can name the ability / spell
    # behind each bonus and show which ones lost the non-stacking contest.
    # Each entry: { source:, bonus_type:, amount:, applied: }. `applied` is
    # true only for the single winner of each (Bonus Type, sign) group (the
    # max positive / min negative, matching Get Modifiers' totals); the rest
    # are still returned, flagged `applied: false`, for a struck-out display.
    # Zero amounts are dropped.
    def modifier_breakdown(target_key, current_round: nil)
      relevant = live_effects.select do |e|
        next false unless effect_targets?(e[:target_key], target_key)
        next false if current_round && e[:ends_on_round] && e[:ends_on_round] <= current_round
        next false unless e[:amount].is_a?(Integer)
        next false if e[:amount].zero?
        true
      end
      winners = {}
      relevant.group_by { |e| e[:bonus_type] }.each do |bt, list|
        if (p = list.select { |e| e[:amount].positive? }.max_by { |e| e[:amount] })
          winners[[bt, :pos]] = p.object_id
        end
        if (n = list.select { |e| e[:amount].negative? }.min_by { |e| e[:amount] })
          winners[[bt, :neg]] = n.object_id
        end
      end
      relevant.map do |e|
        sign = e[:amount].positive? ? :pos : :neg
        { source: modifier_source_label(e), bonus_type: e[:bonus_type].to_s,
          amount: e[:amount], applied: winners[[e[:bonus_type], sign]] == e.object_id }
      end
    end

    # A human-facing source name for a Modifier Active Effect: the granting
    # Named Effect (Rage, Magic Vestments — carried in `metadata.effect_name`)
    # when present, else the most meaningful segment of the `source_id`
    # (skipping domain prefixes), else the Bonus Type as a last resort.
    def modifier_source_label(e)
      md = e[:metadata] || {}
      name = md['effect_name'] || md[:effect_name]
      return name.to_s unless name.nil? || name.to_s.strip.empty?
      generic = %w[spell equipment encounter cast special affliction condition creature]
      seg = e[:source_id].to_s.split(':').reject { |s| s.empty? }
      (seg.reject { |s| generic.include?(s.downcase) }.first || seg.last || e[:bonus_type]).to_s
    end

    # ===== Apply Acid Damage =====
    def apply_acid_damage(amount)
      return @state.acid_counter if amount <= 0
      @state.acid_counter += amount
      @state.acid_counter
    end

    # ===== Resolve Acid Turn Start =====
    def resolve_acid_turn_start
      @state.acid_counter = (@state.acid_counter / @catalog.acid_counter_decay_divisor)
      damage = @state.acid_counter
      apply_hit_point_damage(minor: damage) if damage > 0
      damage
    end

    # ===== Clear Acid Counter =====
    def clear_acid_counter
      cleared = @state.acid_counter
      @state.acid_counter = 0
      cleared
    end

    # ===== Apply Elemental (acid/fire) Wound =====
    # Track unhealed acid/fire hit-point damage. While this is positive,
    # Regeneration is suppressed — but ordinary (natural) healing still
    # works and chips this back down toward zero. Once it clears,
    # Regeneration resumes.
    def apply_elemental_wound(amount)
      return @state.elemental_wound if amount <= 0
      @state.elemental_wound += amount
      @state.elemental_wound
    end

    # Regeneration does nothing while unhealed acid or fire damage remains.
    def regeneration_blocked?
      @state.elemental_wound.positive?
    end

    # ===== Regenerate (per turn) =====
    # Each turn, Regeneration mends `minor_amount` Minor hit-point damage (the
    # Creature's Tier + Regeneration Minor Per Turn Bonus, so faster,
    # higher-Tier creatures — which take multiple turns per round — heal more),
    # and every Regeneration Moderate Interval Turns turns 1 Moderate. Each Severity heals only its own counter (no cascade, no
    # Minor↔Moderate conversion). Major damage is left to the hourly
    # Regeneration. Nothing mends while the Creature carries unhealed acid or
    # fire damage; the turn count runs on, as the hourly schedule does.
    def regenerate_turn(minor_amount)
      @state.regen_turns += 1
      fifth = @state.regen_turns >= @catalog.regeneration_moderate_interval_turns
      @state.regen_turns = 0 if fifth
      return { regenerated: false, blocked: true } if regeneration_blocked?

      minor    = heal_severity(:minor, [minor_amount.to_i, 0].max)
      moderate = fifth ? heal_severity(:moderate, 1) : 0
      { regenerated: (minor + moderate).positive?,
        healed: { minor: minor, moderate: moderate } }
    end

    # ===== Mend Turns =====
    # The next +count+ turns of a Spell that heals at the start of the
    # Creature's turns (abilities_design.md → Mending). Called before the turn
    # is counted off, so which turn this is comes from the turns left; `done`
    # keeps a turn that has already mended from mending again when a fight ends
    # in the middle of it. Returns what healed and was cured, nil without one.
    def mend_turns(count)
      entry = entries_named('regrowth').find { |e| (e[:metadata] || {})['mending'] } or return nil
      md    = entry[:metadata]
      total = md['turns'].to_i
      first = total - entry[:turns_left].to_i + 1
      turns = (first...(first + count)).select { |n| n > md['done'].to_i && n.between?(1, total) }
      return nil if turns.empty?
      healed = sev_zero_map
      turns.each do |n|
        due = SEVERITIES.each_with_object({}) do |sev, h|
          amount, every = md['mending'][sev.to_s]
          h[sev] = amount if amount && (n % every).zero?
        end
        apply_heal(due).each { |sev, v| healed[sev] += v } if due.any?
      end
      md['done'] = turns.last
      cured = turns.last == total ? Array(md['mending']['cures']) & active_effect_names.map(&:to_s) : []
      remove_effects_named(cured) if cured.any?
      { healed: healed, cured: cured }
    end

    # ===== Regenerate (hourly Major) =====
    # Regeneration mends 1 Major hit-point damage and cures blindness per whole
    # hour of elapsed game time. `now_round` is the absolute game Round; `rounds_per_hour`
    # converts hours to Rounds. The next-due Round is stored on the
    # Creature's state (`regen_major_round`) so the cadence survives across
    # turns, rests, and reloads — this is the "last fired at" bookkeeping.
    #
    # The schedule always advances with the clock; a Major only mends on an
    # elapsed hour when the Creature is not suppressed and actually carries
    # Major damage, so hours spent blocked (or undamaged) are not banked.
    #
    # `since`: where the clock stood before it moved. A schedule that starts
    # with this call counts its first hour from there, so the wait that
    # starts it mends for the hours it covers.
    def regenerate_hourly_majors(now_round, rounds_per_hour, since: now_round)
      rounds_per_hour = rounds_per_hour.to_i
      return { healed_major: 0 } if rounds_per_hour <= 0 || now_round.nil?

      @state.regen_major_round ||= [(since || now_round).to_i, now_round].min + rounds_per_hour
      # A clock set back never leaves the next Major more than an hour off.
      @state.regen_major_round = [@state.regen_major_round, now_round + rounds_per_hour].min
      healed = 0
      while now_round >= @state.regen_major_round
        if !regeneration_blocked? && (@state.hp_damage[:major] || 0).positive?
          set_hp_counter(:major, @state.hp_damage[:major] - 1)
          healed += 1
        end
        remove_effects_named('blind') unless regeneration_blocked?
        @state.regen_major_round += rounds_per_hour
      end
      { healed_major: healed, blocked: regeneration_blocked? }
    end

    # ===== Apply Mana Cost =====
    def apply_mana_cost(amount:, mana_max:)
      available = mana_max - @state.mana_spent
      spent = [amount, available].min
      spent = 0 if spent < 0
      @state.mana_spent += spent
      spent
    end

    # ===== Follow Mana Max =====
    # Ability Damage moves Mana Max (`lost` = how far below its undamaged
    # value). Current Mana is kept, capped at the new Mana Max; Mana lost to
    # the cap does not come back when the damage heals
    # (conditions_design.md → Follow Mana Max). A Mana Max lowered any other way
    # (a rule or the character changed) caps the Mana spent too.
    def follow_mana_max(mana_max:, lost:)
      return if lost == @state.mana_max_lost && @state.mana_spent <= [mana_max, 0].max
      current = (mana_max + lost - @state.mana_max_lost - @state.mana_spent).clamp(0, [mana_max, 0].max)
      @state.mana_spent = [mana_max - current, 0].max
      @state.mana_max_lost = lost
    end

    # ===== Restore Mana =====
    def restore_mana(amount)
      restored = [amount, @state.mana_spent].min
      restored = 0 if restored < 0
      @state.mana_spent -= restored
      restored
    end

    # ===== Set Mana Spent =====
    def set_mana_spent(amount:, mana_max:)
      @state.mana_spent = [[amount, 0].max, mana_max].min
    end

    # ===== Set Magic Toxicity =====
    # Set by hand: none of what crossing the threshold does is applied.
    def set_magic_toxicity(amount)
      @state.magic_toxicity = [amount.to_i, 0].max
    end

    # ===== Set Hit Point Damage =====
    # One Severity's counter, set by hand: no Temporary Hit Points absorb it
    # and nothing a hit does (Shock, a Concentration save) follows.
    def set_hit_point_damage(severity, amount)
      sev = severity.to_sym
      raise ArgumentError, "unknown severity: #{severity}" unless SEVERITIES.include?(sev)
      set_hp_counter(sev, [amount.to_i, 0].max)
      @state.hp_damage[sev] || 0
    end

    # ===== Set Affliction Potency =====
    # An Affliction's Potency, set by hand: 0 ends it, and one the Creature
    # does not have is inflicted at that Potency (its first save scheduled
    # from +current_round+, as *Inflict Affliction* does). Returns the Potency.
    def set_affliction_potency(name, potency, inflicter_tier: 0, current_round: nil)
      name = name.to_s
      potency = [potency.to_i, 0].max
      entry = @state.afflictions[name]
      if potency.zero?
        @state.afflictions.delete(name)
      elsif entry
        entry[:potency] = potency
      else
        inflict_affliction(name, inflicter_tier: inflicter_tier, delta: potency, current_round: current_round)
      end
      potency
    end

    # ===== Apply Natural Recovery =====
    def apply_natural_recovery(recovery_ticks:, mode:, character_tier:, mana_max:, magic_toxicity_attribute_score:)
      mode = mode.to_sym
      summary = { hp_healed: sev_zero_map, ability_healed: sev_zero_map,
                  mana_restored: 0, toxicity_decayed: 0, temp_hp_cleared: false }

      # 1. HP healing per Severity. Each Severity's heal pool applies
      # only to that Severity's counter (no cascading across severities
      # — Natural Recovery's rate table is the cap, not a Heal Cascade
      # input).
      hp_healed = sev_zero_map
      SEVERITIES.each do |sev|
        amount, tick_length = @catalog.heal_rate(sev, character_tier, mode)
        pool = (amount * recovery_ticks) / tick_length
        counter = @state.hp_damage[sev] || 0
        h = [pool, counter].min
        hp_healed[sev] = h
        new_counter = counter - h
        if new_counter.zero?
          @state.hp_damage.delete(sev)
        else
          @state.hp_damage[sev] = new_counter
        end
      end
      summary[:hp_healed] = hp_healed
      reduce_elemental_wound(hp_healed.values.sum)

      # 2. Ability Damage healing per Severity. Same per-Severity cap
      # rule as HP; within each Severity, attributes pop FIFO.
      ability_healed = sev_zero_map
      SEVERITIES.each do |sev|
        amount, tick_length = @catalog.ability_heal_rate(sev, character_tier, mode)
        pool = (amount * recovery_ticks) / tick_length
        next if pool.zero?
        bucket = @state.ability_damage[sev]
        next unless bucket
        h_at_sev = 0
        bucket.keys.each do |attr|
          break if pool.zero?
          n = bucket[attr]
          take = [pool, n].min
          bucket[attr] -= take
          pool -= take
          h_at_sev += take
        end
        bucket.reject! { |_, v| v.zero? }
        @state.ability_damage.delete(sev) if bucket.empty?
        ability_healed[sev] = h_at_sev
      end
      summary[:ability_healed] = ability_healed

      # 3. Mana.
      per_tick = mana_max / @catalog.mana_per_recovery_tick_divisor
      summary[:mana_restored] = restore_mana(per_tick * recovery_ticks)

      # 4. Magic Toxicity decay.
      tox_per_tick = magic_toxicity_attribute_score / @catalog.magic_toxicity_per_recovery_tick_divisor
      decay = [tox_per_tick * recovery_ticks, @state.magic_toxicity].min
      decay = 0 if decay < 0
      @state.magic_toxicity -= decay
      summary[:toxicity_decayed] = decay

      # 5. Temporary HP clears regardless of ends_on_round.
      if @state.temporary_hit_points
        summary[:temp_hp_cleared] = true
        @state.temporary_hit_points = nil
      end

      summary
    end

    # ===== Apply Named Effect =====
    # Apply a named Effect's Mechanics. `metadata` rides along on each
    # resulting Active Effect (and the formula string, for later read-through).
    # `bindings` supplies values (e.g. `level`) for any Modifier `amount`
    # expressed as a Formula: when given, the Formula is evaluated now and the
    # concrete amount stored, so Get Modifiers surfaces it. Combat / Creatures
    # own deciding the bindings (per the design); Conditions just does the
    # arithmetic. Without `bindings`, a Formula amount stays 0 as before.
    #
    # `turns` times the Effect in the Creature's own turns instead of Rounds:
    # *End Turn* counts one off at the end of each, and the Effect goes with
    # the last (a condition that lasts "1 turn" ends with the Creature's next
    # turn, not a Round later).
    def apply_named_effect(name, source_id:, ends_on_round: nil, turns: nil, metadata: {}, bindings: {})
      if FATIGUE_TRACK.include?(name.to_s) && !@stepping_fatigue
        return apply_fatigue(name.to_s, source_id: source_id, ends_on_round: ends_on_round, turns: turns,
                                          metadata: metadata)
      end
      entry = @catalog.effect_name(name)
      mechanics = entry['mechanics'] || []
      bindings = { 'penalty' => (metadata['penalty'] || 1).to_i } if name.to_s == 'jingled' && bindings.empty?
      applied_ids = []

      mechanics.each_with_index do |mech, idx|
        mech_source_id = "#{source_id}:#{idx}"
        applied_ids << mech_source_id

        case mech['kind']
        when 'modifier'
          amount = mech['amount']
          amount = evaluate_modifier_amount(amount, bindings) unless amount.is_a?(Integer)
          apply_effect(
            target_key: mech['applies_to'] || [],
            bonus_type: mech['modifier_type'].to_s,
            amount: amount,
            source_id: mech_source_id,
            ends_on_round: ends_on_round,
            turns_left: turns,
            metadata: metadata.merge('formula' => mech['amount'].is_a?(String) ? mech['amount'] : nil,
                                     'effect_name' => name.to_s).compact
          )
        else
          # Non-modifier Mechanics (reroll, nudge, set_value, scale_value,
          # flag, display) are recorded on a sidecar list with the same
          # replace-by-source_id contract.
          replace_named_effect_mechanic(
            source_id: mech_source_id,
            kind: mech['kind'],
            data: mech,
            ends_on_round: ends_on_round,
            effect_name: name.to_s,
            turns_left: turns,
            metadata: metadata
          )
        end
      end

      applied_ids
    end

    # Evaluate a Modifier `amount` Formula (e.g. "1 + level / 3") against the
    # caller-supplied bindings. Falls back to 0 when there are no bindings or
    # the Formula references an unbound name.
    def evaluate_modifier_amount(expr, bindings)
      return 0 unless expr.is_a?(String) && !bindings.empty?
      Creatures::Formula.eval(expr, bindings)
    rescue StandardError
      0
    end

    # ===== Clear Expired Effects =====
    def clear_expired_effects(current_round)
      removed = []
      kept = []
      @state.effects.each do |e|
        if e[:ends_on_round] && e[:ends_on_round] <= current_round
          removed << e
        else
          kept << e
        end
      end
      @state.effects = kept

      if @state.temporary_hit_points && @state.temporary_hit_points[:ends_on_round] &&
         @state.temporary_hit_points[:ends_on_round] <= current_round
        removed << @state.temporary_hit_points.merge(kind: :temp_hp)
        @state.temporary_hit_points = nil
      end

      kept_mechs = []
      @state.named_effect_mechanics.each do |m|
        if m[:ends_on_round] && m[:ends_on_round] <= current_round
          removed << m
        else
          kept_mechs << m
        end
      end
      @state.named_effect_mechanics = kept_mechs

      removed
    end

    # ===== Dead? =====
    def dead?(max_hit_points:, attribute_scores:, toxicity_threshold:)
      mult = @catalog.death_multiplier
      hp_total = @state.hp_damage.values.sum
      return true if hp_total >= (mult * max_hit_points).floor

      attribute_scores.each do |attr, score|
        cap = (mult * score).floor
        return true if cap.positive? && ability_damage_to(attr) >= cap
      end
      return true if zero_effect_names(attribute_scores).include?('dead')

      # No Threshold (zero) is no Toxicity track: nobody dies of no toxicity.
      cap = (mult * toxicity_threshold).floor
      cap.positive? && @state.magic_toxicity >= cap
    end

    # ===== Attributes at zero =====
    #
    # An attribute is at zero once the Ability Damage to it has reached its
    # score. `Attributes At Zero` names the Effects each one brings
    # (conditions_design.md → Attributes at zero).
    def attributes_at_zero(attribute_scores)
      attribute_scores.filter_map do |attr, score|
        attr.to_sym if score.to_i.positive? && ability_damage_to(attr) >= score.to_i
      end
    end

    # [{ attribute:, effects: [names] }] for each attribute at zero that brings any.
    def zero_effects(attribute_scores)
      table = @catalog.attributes_at_zero_effects
      attributes_at_zero(attribute_scores).filter_map do |attr|
        names = table[attr] || []
        { attribute: attr, effects: names } if names.any?
      end
    end

    def zero_effect_names(attribute_scores)
      zero_effects(attribute_scores).flat_map { |z| z[:effects] }.uniq
    end

    def ability_damage_to(attribute)
      SEVERITIES.sum { |sev| @state.ability_damage[sev]&.[](attribute.to_sym) || 0 }
    end

    # ===== Dying? =====
    #
    # A Creature whose accumulated HP damage has reached its Max HP but
    # not the death threshold is Dying — down but not dead. First-pass
    # interpretation pending a formal Dying spec in conditions_design.md.
    def dying?(max_hit_points:)
      hp_total = @state.hp_damage.values.sum
      hp_total >= max_hit_points &&
        hp_total < (@catalog.death_multiplier * max_hit_points).floor
    end

    # Gaining fatigue: up one stage from the current one, or straight to
    # +stage+ when that is higher. Already exhausted: unconscious as well.
    # The new stage replaces the old one; its duration is the grantor's.
    def apply_fatigue(stage, source_id:, ends_on_round: nil, turns: nil, metadata: {})
      current = fatigue_stage
      idx = FATIGUE_TRACK.index(stage)
      if current == FATIGUE_TRACK.last
        return apply_named_effect('unconscious', source_id: source_id.sub(/[^:]*\z/, 'unconscious'),
                                                 ends_on_round: ends_on_round, turns: turns, metadata: metadata)
      end
      idx = [idx, FATIGUE_TRACK.index(current) + 1].max if current
      remove_effects_named(FATIGUE_TRACK)
      @stepping_fatigue = true
      apply_named_effect(FATIGUE_TRACK[idx], source_id: source_id, ends_on_round: ends_on_round, turns: turns,
                                             metadata: metadata)
    ensure
      @stepping_fatigue = false
    end

    # The Effect Names laid under a Source ID that starts with +prefix+.
    def effect_names_from(prefix)
      (@state.named_effect_mechanics + @state.effects).select { |e| e[:source_id].to_s.start_with?(prefix) }
                                                      .filter_map { |e| e[:effect_name] || (e[:metadata] || {}).transform_keys(&:to_s)['effect_name'] }
                                                      .map(&:to_s).uniq
    end

    # Remove every mechanic of the named Effects.
    def remove_effects_named(names)
      names = Array(names).map(&:to_s)
      @state.named_effect_mechanics = @state.named_effect_mechanics.reject { |m| names.include?(m[:effect_name].to_s) }
      @state.effects = @state.effects.reject do |e|
        nm = e[:metadata] && (e[:metadata]['effect_name'] || e[:metadata][:effect_name])
        names.include?(nm.to_s)
      end
    end

    # ===== Suppressed Effects ===== (conditions_design.md → Suppressed Effects)
    # Whether an Effect on the Creature holds off Modifiers of this Bonus Type.
    def suppresses_type?(bonus_type)
      suppressors.any? { |s| Array(s['modifier_types']).include?(bonus_type.to_s) }
    end

    def end_suppressed_effects
      rules = suppressors
      @state.named_effect_mechanics = @state.named_effect_mechanics.reject { |m| held_off?(m, rules) }
      @state.effects = @state.effects.reject { |e| held_off?(e, rules) }
    end

    # ===== Has a "cannot act" Active Effect? =====
    #
    # Named Effects (e.g. paralyzed, stunned, unconscious) record a
    # `flag: cannot_act` mechanic on the sidecar list. True when any
    # such flag is active.
    def cannot_act_effect?
      flag?('cannot_act')
    end

    # ===== Flag =====
    # True while a `flag` Mechanic of this name is on the Creature. The flags
    # Encounter reads: `cannot_act`, `no_main_actions`, `single_main_action`,
    # `cannot_react`, `break_free_only`, `move_only`, `no_aggressive_actions`,
    # `ends_when_attacked` (encounter_design.md → Conditions on a turn).
    def flag?(name)
      live_mechanics.any? do |m|
        m[:kind].to_s == 'flag' && (m[:data] && (m[:data]['flag'] || m[:data][:flag])).to_s == name.to_s
      end
    end

    # The Effect Names on the Creature that carry a `flag` Mechanic of this name.
    # +ally+: for a hostile action aimed at an ally, leaving out what ends only
    # for the Creature attacked (abilities_design.md → Save Spec, `attacked_alone`).
    def effects_flagged(name, ally: false)
      live_mechanics.filter_map do |m|
        next if ally && (m[:metadata] || {}).transform_keys(&:to_s)['attacked_alone']
        next unless m[:kind].to_s == 'flag' && (m[:data] && (m[:data]['flag'] || m[:data][:flag])).to_s == name.to_s
        m[:effect_name].to_s
      end.uniq
    end

    # ===== Rerolls =====
    # The `reroll` Mechanics on the Creature that apply to +target+ (a scope
    # tag: `attack_checks` for its own attacks, `attacks_against` for attacks
    # aimed at it): [{ name:, scope: }], scope 'successes' (every Success is
    # rerolled) or 'criticals' (every Ace).
    def rerolls(target)
      live_mechanics.filter_map do |m|
        next unless m[:kind].to_s == 'reroll'
        d = m[:data] || {}
        next unless Array(d['applies_to'] || d[:applies_to]).map(&:to_s).include?(target.to_s)
        scope = (d['scope'] || d[:scope]).to_s == 'criticals' ? 'criticals' : 'successes'
        { name: m[:effect_name].to_s, scope: scope }
      end
    end

    # ===== Modifiers on attacks against =====
    # The `modifier` Mechanics aimed at attack rolls made against the Creature:
    # scoped `attacks_against` (any attack) or `<kind>_attacks_against` (kind:
    # melee or ranged). The Effects an attribute at zero brings count as if
    # applied. → [[bonus_type, amount, effect_name], …], unstacked: the Roll's
    # own per-Type stacking picks the ones that count.
    def modifiers_against(kind, attribute_scores: {}, current_round: nil)
      tags = ['attacks_against', "#{kind}_attacks_against"]
      out = live_effects.filter_map do |e|
        next unless tags.any? { |t| effect_targets?(e[:target_key], t) }
        next if current_round && e[:ends_on_round] && e[:ends_on_round] <= current_round
        next unless e[:amount].is_a?(Integer) && !e[:amount].zero?
        [e[:bonus_type].to_s, e[:amount], modifier_source_label(e)]
      end
      zero_effect_names(attribute_scores).each do |name|
        next unless @catalog.effect_name?(name)
        Array(@catalog.effect_name(name)['mechanics']).each do |m|
          next unless m['kind'].to_s == 'modifier' && m['amount'].is_a?(Integer) && !m['amount'].zero?
          next unless (Array(m['applies_to']).map(&:to_s) & tags).any?
          out << [m['modifier_type'].to_s, m['amount'], name]
        end
      end
      out.uniq
    end

    # ===== Helpless? =====
    # Cannot act, or carries an Effect flagged `helpless`.
    def helpless?(max_hit_points:, attribute_scores: {}, toxicity_threshold: 0)
      return true unless can_act?(max_hit_points: max_hit_points, attribute_scores: attribute_scores,
                                  toxicity_threshold: toxicity_threshold)
      flag?('helpless') || zero_effect_names(attribute_scores).any? { |n| @catalog.effect_flags(n).include?('helpless') }
    end

    # ===== Break Free Conditions =====
    # The Effect Names on the Creature that it can break free of (catalog
    # `break_free:`): [{ name:, leaves:, turns_left:, check: }] (`check`: an
    # attribute rolled alone in place of Athletics or Acrobatics), the ones that leave
    # it no other action first.
    def break_free_conditions
      list = active_conditions.filter_map do |c|
        if (esc = escape_save_of(c[:name]))
          next escape_condition(c, esc)
        end
        rule = (@catalog.effect_name(c[:name]) rescue nil)
        next unless rule.is_a?(Hash) && rule.key?('break_free')
        only = Array(rule['mechanics']).any? { |m| m['kind'].to_s == 'flag' && m['flag'].to_s == 'break_free_only' }
        { name: c[:name].to_s, leaves: (rule['break_free'] || {})['leaves'], turns_left: c[:turns_left],
          check: (rule['break_free'] || {})['check'], only: only }
      end
      list.sort_by { |c| [c[:only] ? 0 : 1, c[:name]] }.map { |c| c.except(:only) }
    end

# The `target_escape_save` of the Spell that laid this Condition, when its
# target saves again with a Main Action or a full turn action (abilities_design.md →
# Target Escape Save); a free one is not broken free of.
def escape_save_of(name)
  esc = entries_named(name).map { |e| (e[:metadata] || {})['escape'] || (e[:metadata] || {})[:escape] }.compact.first
  return nil unless esc.is_a?(Hash)
  esc = esc.transform_keys(&:to_s)
  %w[main full_turn full_round].include?(esc['action'].to_s.tr(' ', '_')) ? esc : nil
end

# A Condition saved against again: a made save ends it, or with
# `on_success: step_down` leaves the next less severe step of its ladder.
def escape_condition(c, esc)
  rule = (@catalog.effect_name(c[:name]) rescue nil) || {}
  leaves = esc['on_success'].to_s == 'step_down' ? (rule['ladder'] || {})['less_severe'] : nil
  { name: c[:name].to_s, leaves: leaves, turns_left: c[:turns_left], save: (esc['attribute'] || 'wis').to_s,
    escape: esc, main_action: esc['action'].to_s == 'main', only: false }
end

    # ===== Free Saves =====
    # The saves against lasting Spells the Creature makes at the start of each
    # of its turns, or at their end (`when: end of turn`), at no cost: the
    # `target_escape_save` with `action: free`
    # (encounter_design.md → Free Saves). One per Spell, whatever number of
    # Conditions it laid that the save ends: [{ key:, source:, attribute:, spell:, descriptors:,
    # caster_tier:, conditions: [{ name:, leaves:, turns_left: }], escape: }].
    FREE_SAVE_PREFIX = 'free_save_'.freeze

    # +at+: 'start of turn' or 'end of turn', for those alone.
    def free_saves(current_round: nil, at: nil)
      found = {}
      (@state.named_effect_mechanics + @state.effects).each do |e|
        next if current_round && e[:ends_on_round] && e[:ends_on_round] <= current_round
        md   = (e[:metadata] || {}).transform_keys(&:to_s)
        name = (e[:effect_name] || md['effect_name']).to_s
        add_turn_save(found, e, name, md['turn_save']) if md['turn_save'].is_a?(Hash) && at != 'end of turn'
        esc = md['escape']
        next unless esc.is_a?(Hash)
        esc = esc.transform_keys(&:to_s)
        next unless esc['action'].to_s == 'free'
        next if at && at != (esc['when'] || 'start of turn').to_s
        next if esc['ends'] && !Array(esc['ends']).include?(name)
        source = e[:source_id].to_s.sub(/:#{Regexp.escape(name)}:\d+\z/, '')
        save = found[source] ||= {
          key: FREE_SAVE_PREFIX + source.downcase.gsub(/[^a-z0-9]+/, '_'), source: source,
          attribute: (esc['attribute'] || 'wis').to_s, spell: esc['spell'], descriptors: Array(esc['descriptors']),
          caster_tier: esc['caster_tier'], escape: esc, conditions: []
        }
        next if save[:conditions].any? { |c| c[:name] == name }
        save[:conditions] << escape_condition({ name: name, turns_left: e[:turns_left] }, esc)
                             .slice(:name, :leaves, :turns_left)
      end
      found.values
    end

    # The Turn Save of a Spell (abilities_design.md → Turn Save), beside its
    # Free Saves: `damage:` and `damage_type:` are what a failed one costs.
    def add_turn_save(found, entry, name, rule)
      rule = rule.transform_keys(&:to_s)
      source = "#{entry[:source_id].to_s.sub(/:#{Regexp.escape(name)}:\d+\z/, '')}:turn"
      found[source] ||= {
        key: FREE_SAVE_PREFIX + source.downcase.gsub(/[^a-z0-9]+/, '_'), source: source,
        attribute: (rule['attribute'] || 'wis').to_s, spell: rule['spell'], descriptors: Array(rule['descriptors']),
        caster_tier: rule['caster_tier'], escape: {}, damage: rule['damage'].to_i, damage_type: rule['damage_type'].to_s,
        conditions: [{ name: name, leaves: nil, turns_left: entry[:turns_left] }]
      }
    end

    # A made Free Save ends everything its Spell laid (or what the save's
    # `ends` names: Hideous Laughter's stun, not its fall), at once or with the
    # turn (`on_success: end_of_turn`), or steps it down; another Spell's
    # Condition of the same name stays.
    def end_free_save(key)
      save = free_saves.find { |s| s[:key] == key.to_s } or return nil
      ends = save[:escape]['ends'] ? save[:conditions].map { |c| "#{save[:source]}:#{c[:name]}:" } : ["#{save[:source]}:"]
      if save[:escape]['on_success'].to_s == 'end_of_turn'
        ends.each { |prefix| end_with_turn(prefix) }
        return save
      end
      ends.each { |prefix| remove_effects_by_prefix(prefix) }
      save[:conditions].each do |c|
        next unless c[:leaves]
        apply_named_effect(c[:leaves], source_id: "#{save[:source]}:#{c[:leaves]}", turns: c[:turns_left],
                                       metadata: { 'escape' => save[:escape] })
      end
      save
    end

    # What +prefix+ laid lasts to the end of the Creature's turn (#end_turn),
    # with nothing left to save against.
    def end_with_turn(prefix)
      (@state.named_effect_mechanics + @state.effects).each do |e|
        next unless e[:source_id].to_s.start_with?(prefix)
        e[:turns_left] = 1
        e[:metadata] = e[:metadata].reject { |k, _| k.to_s == 'escape' } if e[:metadata]
      end
    end

    # ===== Burning =====
    # The fire damage Burning deals at the start of each of the Creature's
    # turns: the N its Effect carries (`metadata.burning`). Several fires burn
    # as the hottest. 0 when the Creature is not burning.
    def burning_amount
      entries_named('burning').map { |e| (e[:metadata] || {}).then { |md| md['burning'] || md[:burning] }.to_i }.max.to_i
    end

    # ===== End Turn =====
    # Count one of the Creature's own turns off every Effect timed in turns,
    # removing those with none left. Returns the removed entries.
    def end_turn
      pass_turns(1)
    end

    # ===== Pass Turns =====
    # Count +count+ turns off every Effect timed in turns. Outside a fight
    # nobody takes a turn: each Round the clock moves is one (Store#pass_time).
    def pass_turns(count)
      removed = []
      tick = lambda do |list|
        list.reject do |e|
          next false unless e[:turns_left]
          e[:turns_left] -= count
          removed << e if e[:turns_left] <= 0
          e[:turns_left] <= 0
        end
      end
      @state.effects = tick.call(@state.effects)
      @state.named_effect_mechanics = tick.call(@state.named_effect_mechanics)
      removed
    end

    # ===== Creature Can Act? =====
    #
    # Delegated target for Encounter's *Creature Can Act?*. False when
    # the Creature is Dead, Dying, has an attribute at zero whose Effects
    # include `cannot_act`, or carries a "cannot act" effect.
    def can_act?(max_hit_points:, attribute_scores: {}, toxicity_threshold: 0)
      return false if dead?(max_hit_points: max_hit_points,
                            attribute_scores: attribute_scores,
                            toxicity_threshold: toxicity_threshold)
      return false if dying?(max_hit_points: max_hit_points)
      return false if zero_effect_names(attribute_scores).any? { |n| @catalog.effect_flags(n).include?('cannot_act') }
      return false if cannot_act_effect?
      true
    end

    # ===== Affliction badges =====
    #
    # Display-facing summary of active Afflictions: name, the catalog
    # `category` (bleed / poison / disease / curse / other) for badge
    # coloring, and current Potency. Used by the Combat Tracker.
    def affliction_badges
      @state.afflictions.map do |name, entry|
        rule = (@catalog.affliction(name) rescue nil) || {}
        { name: name, category: (rule['category'] || 'other').to_s, potency: entry[:potency] }
      end
    end

    # ===== Active Effect display helpers =====
    #
    # The downtime PC card surfaces "Active Effects" as colored badges
    # for non-Modifier Active Effects only. Non-modifier mechanics
    # applied via Apply Named Effect live on a sidecar list — this
    # accessor lets a UI layer read them without poking at internals.
    def active_named_effect_mechanics
      @state.named_effect_mechanics
    end

    # The distinct names of the Conditions (named Effects) currently active
    # on the Creature — e.g. `rage`, `dazzled` — gathered across both the
    # Modifier Active Effects (`effects`) and the non-Modifier sidecar
    # (`named_effect_mechanics`), each tagged with its source Effect Name.
    # Expired entries are dropped when `current_round` is given. For display
    # (character sheet, Combat Tracker badges).
    def active_effect_names(current_round: nil)
      live = ->(ends) { !(current_round && ends && ends <= current_round) }
      names = []
      @state.named_effect_mechanics.each do |m|
        names << m[:effect_name] if m[:effect_name] && live.call(m[:ends_on_round])
      end
      @state.effects.each do |e|
        nm = e[:metadata] && (e[:metadata]['effect_name'] || e[:metadata][:effect_name])
        names << nm if nm && live.call(e[:ends_on_round])
      end
      names.compact.uniq
    end

    # One entry per active Condition for display: its name, the turns it has
    # left (nil when it is not timed in turns) and, for Burning, its N.
    def active_conditions(current_round: nil)
      active_effect_names(current_round: current_round).map do |name|
        entries = entries_named(name)
        turns = entries.filter_map { |e| e[:turns_left] }.max
        out = { name: name.to_s, turns_left: turns }
        out[:burning] = burning_amount if name.to_s == 'burning'
        out[:penalty] = entries.map { |e| (e[:metadata] || {}).then { |md| md['penalty'] || md[:penalty] }.to_i }.max if name.to_s == 'jingled'
        out
      end
    end

    private

    def suppressors
      active_effect_names.filter_map { |n| @catalog.effect_names.dig(n.to_s, 'suppresses') }
    end

    def held_off?(entry, rules)
      md   = (entry[:metadata] || {}).transform_keys(&:to_s)
      name = (entry[:effect_name] || md['effect_name']).to_s
      return false if name.empty? || @catalog.effect_names.dig(name, 'suppresses')
      rules.any? { |r| Array(r['effects']).include?(name) || (r['emotion_spells'] && md['emotion']) }
    end

    def live_mechanics
      rules = suppressors
      return @state.named_effect_mechanics if rules.empty?
      @state.named_effect_mechanics.reject { |m| held_off?(m, rules) }
    end

    def live_effects
      rules = suppressors
      return @state.effects if rules.empty?
      @state.effects.reject { |e| held_off?(e, rules) || rules.any? { |r| Array(r['modifier_types']).include?(e[:bonus_type].to_s) } }
    end

    # Every stored entry (Modifier Active Effect or sidecar Mechanic) of the
    # named Effect.
    def entries_named(name)
      n = name.to_s
      @state.named_effect_mechanics.select { |m| m[:effect_name].to_s == n } +
        @state.effects.select do |e|
          md = e[:metadata] || {}
          (md['effect_name'] || md[:effect_name]).to_s == n
        end
    end

    def replace_named_effect_mechanic(source_id:, kind:, data:, ends_on_round:, effect_name:,
                                      turns_left: nil, metadata: {})
      list = @state.named_effect_mechanics
      existing = list.find_index { |m| m[:source_id] == source_id }
      entry = {
        source_id: source_id,
        kind: kind,
        data: data,
        ends_on_round: ends_on_round,
        effect_name: effect_name
      }
      entry[:turns_left] = Integer(turns_left) if turns_left
      entry[:metadata] = metadata unless metadata.nil? || metadata.empty?
      if existing
        list[existing] = entry
      else
        list << entry
      end
    end

    def sym_severity_map(input)
      out = sev_zero_map
      input.each do |k, v|
        sev = k.to_sym
        next unless SEVERITIES.include?(sev)
        out[sev] = v.to_i
      end
      out
    end

    def sev_zero_map
      SEVERITIES.each_with_object({}) { |s, h| h[s] = 0 }
    end

    # Set a Severity's hit-point-damage counter, deleting the key when it
    # reaches zero so a fully-healed Creature serializes clean.
    def set_hp_counter(sev, value)
      if value <= 0
        @state.hp_damage.delete(sev)
      else
        @state.hp_damage[sev] = value
      end
    end

    # Heal up to `amount` from one Severity's counter (no cascade to other
    # Severities). Returns how much was actually mended.
    def heal_severity(sev, amount)
      have = @state.hp_damage[sev] || 0
      h = [amount.to_i, have].min
      set_hp_counter(sev, have - h) if h.positive?
      h
    end

    # Ordinary healing chips away at any unhealed acid/fire (elemental)
    # wound; once it clears, Regeneration is free to resume.
    def reduce_elemental_wound(total)
      return if total <= 0 || @state.elemental_wound.zero?
      @state.elemental_wound = [@state.elemental_wound - total, 0].max
    end

    def effect_targets?(entry_target, query)
      return true if entry_target == query
      return entry_target.include?(query) if entry_target.is_a?(Array)
      false
    end

    def save_frequency(rule)
      (rule['save_frequency'] || 'round').to_s
    end

    # Substitute "tier" with the Creature's Tier (Tier 0 → Tier Zero Value).
    # Returns a Numeric (Integer or Float).
    def tier_substitute(value, creature_tier)
      if value.is_a?(String) && value.downcase == 'tier'
        creature_tier <= 0 ? Creatures::Config.tier_zero_value : creature_tier
      else
        value
      end
    end

    def dispatch_affliction_effect(effect, net_magnitude, name, current_round)
      case effect['kind']
      when 'hit_point_damage'
        result = apply_hit_point_damage(effect['severity'] => net_magnitude)
        { kind: 'hit_point_damage', severity: effect['severity'], amount: net_magnitude, result: result }
      when 'ability_damage'
        apply_ability_damage(effect['attribute'], effect['severity'] => net_magnitude)
        { kind: 'ability_damage', attribute: effect['attribute'], severity: effect['severity'], amount: net_magnitude }
      when 'named_effect'
        duration = effect['duration_rounds']
        ends = (current_round && duration) ? current_round + duration : nil
        ids = apply_named_effect(effect['name'], source_id: "affliction:#{name}", ends_on_round: ends)
        { kind: 'named_effect', name: effect['name'], applied: ids, ends_on_round: ends }
      else
        raise ArgumentError, "unknown affliction effect kind: #{effect['kind']}"
      end
    end
  end
end
