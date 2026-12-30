require_relative '../test_dice'

module Encounter
  # Spell Cast assembly (encounter_design.md → Attack / Cast / Use Item;
  # turn_action_stub.md → Cast). Parallel to Encounter::Attack: a pure helper
  # module — no state, no dice. Resolution is client-side (the JS Dice/Check
  # engine rolls the casting check and each target's Save); the resolved
  # Successes come back to Encounter::State#resolve_cast_payload, which spends
  # Combat Pool, debits Mana, applies Magic Toxicity, and routes each resolved
  # Effect to Conditions / Combat.
  #
  # The spell itself is interpreted by the Abilities domain
  # (`Abilities.resolve_spell`) — Combat never reads spell YAML. The payload
  # carries already-evaluated Effects, exactly as the Attack flow carries an
  # already-evaluated weapon (`resolve_attack_payload`).
  module Cast
    # Default casting skill when a spell names none (abilities_design.md →
    # `skills`, turn_action_stub.md → Cast step 3).
    DEFAULT_CAST_SKILL = 'arcana'.freeze

    # Sustain kinds Combat tracks for a cast (encounter_design.md → Begin
    # Concentration / Begin Long Cast).
    SUSTAIN_KINDS = %w[concentration long_cast].freeze

    # Channel Modes a caster keeps up by hand, a Main Action each turn
    # (abilities_design.md → Channel Block). Each cast of such a Spell is held
    # on its own (encounter_design.md → Channel a held Spell).
    CHANNELED_MODES = %w[fire maintain].freeze

    module_function

    # Can the caster pay a spell's per-Tier Mana Cost out of what remains?
    def mana_affordable?(remaining:, cost:)
      cost.to_i <= remaining.to_i
    end

    # The Combat-Pool cost of a cast: the casting time's flat Speed plus one
    # per die rolled — `Speed + dice` (mirrors a weapon Attack). Speed is a
    # flat surcharge, not a per-die multiplier.
    def pool_cost(speed:, dice:)
      speed.to_i + dice.to_i
    end

    # Halved Effect (abilities_design.md): on a successful Save whose
    # `on_success` is `halved`, each Severity's count is floor-halved
    # independently. Zero results are dropped.
    def halve_severity_map(map)
      (map || {}).each_with_object({}) do |(sev, n), h|
        half = n.to_i / 2
        h[sev] = half if half.positive?
      end
    end

    def halve_amount(value)
      value.to_i / 2
    end

    # Default damage for a damage-dealing Spell that declares no explicit damage
    # Effect: Quarter Mod (or Half Mod, per the Spell's `damage_mod`) of the
    # casting stat + Spell Tier + casting-skill Competency +
    # Successes rolled. The casting stat is the attribute backing the Spell's
    # casting skill; the Competency is that skill's Competency Modifier (which
    # also rides the casting-check Roll — Competency applies to both the roll
    # and the damage). Tier 0 is treated as 0.5 (project formula convention);
    # the total is floored. A Spell that states its own damage formula overrides
    # this default.
    # `damage_mod: none` adds no attribute. `damage_successes: aces` counts
    # Critical Modifier per Ace instead of the Successes (abilities_design.md → damage_successes).
    def default_spell_damage(casting_stat:, tier:, successes:, competency: 0, damage_mod: nil,
                             aces: 0, damage_successes: nil)
      tier_value = Creatures::Config.tier_multiplier(tier)
      mod = case damage_mod.to_s
            when 'none' then 0
            when 'half' then casting_stat.to_i / 2
            else casting_stat.to_i / 4
            end
      rolled = damage_successes.to_s == 'aces' ? aces.to_i * DiceResolution.config.critical_modifier : successes.to_i
      (mod + tier_value + competency.to_i + rolled).floor
    end

    # Floor-halve a single resolved Effect for the Halved rule. Damage /
    # heal Severity maps halve per Severity; scalar amounts (`amount`)
    # floor-halve. Non-numeric Effects (a bare named Active Effect) are
    # returned unchanged.
    def halve_effect(effect)
      e = effect.dup
      case e[:kind].to_s
      when 'damage'
        if e.key?(:severity_map) then e[:severity_map] = halve_severity_map(e[:severity_map])
        elsif e.key?(:amount)    then e[:amount] = halve_amount(e[:amount]) end
      when 'heal'
        e[:severity_map] = halve_severity_map(e[:severity_map])
      when 'mana', 'temp_hp'
        e[:amount] = halve_amount(e[:amount])
      when 'effect'
        e[:amount] = halve_amount(e[:amount]) if e.key?(:amount)
      end
      e
    end

    # Resolve one target's Save against the caster's casting-check Successes
    # and return [outcome, effects]. With no Save the full Effects always
    # land. A Save is the saver's own Check with the casting check opposing
    # it (check_resolution_design.md → Kinds of Check and the primary roller):
    # the target saves when its Successes less the caster's reach the Default
    # Success Threshold, and `on_success` decides the reduction — `halved`
    # floor-halves every Effect, `none`/`0` negates them, anything else swaps
    # in the Save's `success_effects`. Anything less and it takes the full
    # Effects.
    def resolve_save(effects:, caster_successes:, save:)
      effects = Array(effects)
      return ['hit', effects] unless save

      return ['failed_save', effects] unless DiceResolution.success?(save_margin(caster_successes, save))

      case (save[:on_success] || 'none').to_s
      when 'halved'
        ['saved_halved', effects.map { |e| halve_effect(e) }]
      when 'none', '0', ''
        ['saved_negated', []]
      else
        ['saved_alternate', Array(save[:success_effects])]
      end
    end

    # The net Successes an Affliction Spell adds to its potency: the casting
    # check's less the Save's, never below 0 (conditions_design.md → Afflictions).
    def affliction_net(caster_successes, save)
      save = save.to_h.transform_keys(&:to_sym)
      [caster_successes.to_i - save[:successes].to_i, 0].max
    end

    # The saver's net: its Save Successes less the casting check's.
    def save_margin(caster_successes, save)
      save[:successes].to_i - caster_successes.to_i
    end

    # A Save is fumbled by its own Roll: the Default Fumble Threshold of net
    # failures, whatever the casting check rolled (author, 2026-12-15;
    # abilities_design.md → Saves and spell attacks). Whether the Spell takes
    # hold is the other question, and resolve_save's.
    def save_fumbled?(save:)
      return false unless save
      save[:successes].to_i <= -DiceResolution.config.default_fumble_threshold
    end

    # Classify a spell's sustain from its Channel / Reservoir / casting-time
    # metadata into the Encounter bookkeeping it needs:
    #   nil                                   — instantaneous, single-turn cast.
    #   { kind: :concentration, mode:, ... }  — a Channeled spell (Begin Concentration).
    #   { kind: :long_cast, turns_required: } — a multi-turn cast (Begin Long Cast).
    # A single-turn (`turns_required <= 1`), non-channeled cast needs no entry.
    def sustain_spec(channel: nil, reservoir: nil, turns_required: 1)
      if channel
        reset = (reservoir && (reservoir[:reset] || reservoir['reset'])) || 'per_turn'
        { kind: :concentration,
          mode: (channel[:mode] || channel['mode'] || 'maintain').to_s,
          reservoir_reset: reset.to_s }
      elsif turns_required.to_i > 1
        { kind: :long_cast, turns_required: turns_required.to_i }
      end
    end

    # The casting time of a Long Cast (encounter_design.md → Long Cast), from
    # a resolved activation: nil for a cast that is over within its turn.
    #   { unit: 'turns' | 'minutes', amount:, dice: '3d10' | nil }
    # +amount+ is the most a random time can come to, until it is rolled.
    def long_cast_time(activation)
      a = activation || {}
      case a[:kind].to_s
      when 'turns'
        { unit: 'turns', amount: a[:turns].to_i, dice: a[:dice] } if a[:dice] || a[:turns].to_i > 1
      when 'real_time'
        { unit: 'minutes', amount: a[:minutes].to_i, dice: a[:dice] } if a[:minutes].to_i >= 1
      end
    end

    # Roll a random casting time: its dice, summed. A fixed time is itself.
    def roll_casting_time(time, rng: TestDice.rng('casting time'))
      m = time[:dice].to_s.match(/\A(\d+)d(\d+)\z/) or return time
      rolled = Array.new(m[1].to_i) { rng.rand(1..m[2].to_i) }
      time.merge(amount: rolled.sum, rolled: rolled)
    end

    # A casting time as it came out: "17 minutes (3d10: 4 + 6 + 7)", "2 turns".
    def casting_time_text(time)
      n = time[:amount].to_i
      text = "#{n} #{n == 1 ? time[:unit].to_s.chomp('s') : time[:unit]}"
      time[:rolled] ? "#{text} (#{time[:dice]}: #{Array(time[:rolled]).join(' + ')})" : text
    end

    # A casting time as its Spell states it: "3d10 minutes", "5 minutes".
    def casting_time_label(time)
      time[:dice] ? "#{time[:dice]} #{time[:unit]}" : casting_time_text(time)
    end
  end
end
