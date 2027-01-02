module Encounter
  # Severity Calculation per encounter_design.md → Operations. Turns a
  # raw damage total + Damage Type into a per-Severity Hit Point Damage
  # map plus a list of post-damage side effects (acid counter, shock,
  # inflict). The caller routes the map to Conditions' APPLY_HIT_POINT_DAMAGE
  # and dispatches the side effects.
  module Severity
    SEVERITY_KEYS = %i[minor moderate major].freeze

    module_function

    # Resolve a Damage Type's effective `severity` and `mechanics` by
    # walking its `parent` chain. The entry's own fields override
    # inherited ones; mechanics inherit when the entry declares none.
    def resolve_type(name)
      catalog = Config.damage_types
      sev = nil
      mechanics = nil
      # Damage Type catalog keys are lowercase; callers (e.g. Equipment weapon
      # Damage Types like "Bludgeoning") may pass capitalized names.
      key = name.to_s.downcase
      seen = {}
      while key && catalog.key?(key) && !seen[key]
        seen[key] = true
        entry = catalog[key] || {}
        sev ||= entry['severity']
        mechanics ||= entry['mechanics']
        key = entry['parent']
      end
      { severity: sev, mechanics: mechanics || [] }
    end

    # Whether a Damage Type has a mechanic of this kind (its parents' included).
    # Bludgeoning, slashing, piercing, or untyped physical damage.
    def physical?(type)
      key = type.to_s.downcase
      key == 'physical' || (Config.damage_types[key] || {})['parent'].to_s == 'physical'
    end

    def mechanic(type, kind)
      resolve_type(type)[:mechanics].find { |m| m['kind'] == kind.to_s }
    end

    # What a Damage Type adds to all its damage, even damage reduced to 0.
    def damage_bonus(type) = (mechanic(type, :damage_bonus) || {})['amount'].to_i

    # Compute the Severity Map + side effects.
    #   raw               — raw damage integer
    #   type              — Damage Type name
    #   threshold         — Runtime Bucketing threshold (weapon/ability); nil: the type's own
    #   split             — Severities the Spell names itself (Harm), in place of the type's
    #   damage_resilience — defender's Damage Resilience
    #   target_tags       — defender Creature tags (for upgrade_severity)
    def compute(raw:, type:, threshold: nil, damage_resilience: 0, target_tags: [], split: nil)
      resolved  = resolve_type(type)
      mechanics = resolved[:severity].is_a?(Hash) ? resolved[:mechanics] : resolved[:mechanics]
      mechanics = Array(resolved[:mechanics])

      amount = raw
      upgrade = nil
      heals = false
      side_effects = []

      mechanics.each do |m|
        case m['kind']
        when 'damage_bonus'
          amount += Integer(m['amount'] || 0)
        when 'damage_multiplier'
          amount = (amount * (m['factor'] || m['amount'] || 1)).floor
        when 'upgrade_severity'
          upgrade = m if condition_met?(m['when'], target_tags)
        when 'heal_instead'
          heals = true if condition_met?(m['when'], target_tags)
        when 'apply_acid_counter'
          side_effects << { kind: 'acid', amount: amount }
        when 'inflict'
          dealt = [amount, 0].max
          next if dealt < m['at_least'].to_i
          amt = dealt / (m['divisor'] || 1).to_i
          side_effects << { kind: 'inflict', effect: m['effect'].to_s, amount: amt, turns: m['turns'] }.compact if amt.positive?
        when 'corrode_armor'
          side_effects << { kind: 'corrode_armor', amount: amount }
        when 'reduce_bleeding'
          side_effects << { kind: 'reduce_bleeding', constant: Integer(m['constant'] || 0) }
        end
      end

      amount = 0 if amount.negative?
      return { severity_map: {}, side_effects: [{ kind: 'heal', amount: amount }] } if heals

      severity_map =
        if split
          named_split(amount, split)
        elsif resolved[:severity].is_a?(Hash) && resolved[:severity]['runtime_bucketed']
          runtime_bucket(amount, threshold: threshold || threshold_for(type), damage_resilience: damage_resilience)
        else
          sev = resolved[:severity]&.to_sym || :minor
          raised = upgrade ? amount / (upgrade['divisor'] || 1).to_i : 0
          { sev => amount - raised }.tap { |map| map[upgrade['to'].to_sym] = map[upgrade['to'].to_sym].to_i + raised if upgrade }
        end

      { severity_map: severity_map.reject { |_, v| v.to_i.zero? }, side_effects: side_effects }
    end

    # A hit's Threshold: its own, or where it names none the one its Damage Type
    # has (equipment_config.yaml → Damage Type Defaults). Untyped physical
    # damage takes the lowest, as a weapon of several types does. 0 for a type
    # that is not split.
    def threshold_for(type, own = nil)
      return own.to_i if own.to_i.positive?
      return 0 unless physical?(type)
      defaults = Equipment.catalog.damage_type_defaults.transform_keys { |k| k.to_s.downcase }.transform_values { |d| d['threshold'].to_i }
      defaults[type.to_s.downcase] || defaults.values.min
    end

    # Damage whose Spell names its Severities: less than it names leaves the
    # least severe first, more is shared out alike.
    def named_split(amount, split)
      parts = SEVERITY_KEYS.map { |k| [k, (split[k] || split[k.to_s]).to_i] }
      total = parts.sum(&:last)
      return { minor: amount } unless total.positive?
      left = amount
      map  = parts.to_h { |k, n| [k, (amount > total ? amount * n / total : [n, left].min).tap { |x| left -= x }] }
      map[parts.reverse.find { |_, n| n.positive? }.first] += left
      map
    end

    # Fill Minor up to (Threshold + Damage Resilience), then Moderate up
    # to another such bucket, then everything else into Major.
    def runtime_bucket(amount, threshold:, damage_resilience:)
      bucket = threshold + damage_resilience
      bucket = 1 if bucket <= 0 # avoid a zero-width bucket dumping all into minor/major
      minor = [amount, bucket].min
      rest  = amount - minor
      moderate = [rest, bucket].min
      major = rest - moderate
      { minor: minor, moderate: moderate, major: major }
    end

    # Critical Modifier For a Damage Type — the integer to set as the
    # attacker Roll's `critical_modifier`. Reads the Type's
    # `critical_value` Mechanic (resolving the parent chain); falls back
    # to the Critical Modifier when absent.
    def critical_modifier_for(type)
      mechanics = Array(resolve_type(type)[:mechanics])
      cv = mechanics.find { |m| m['kind'] == 'critical_value' }
      cv ? Integer(cv['amount']) : DiceResolution.config.critical_modifier
    end

    # What an Ace counts on a Roll that makes an effect with these
    # Spell Descriptors (encounter_design.md → Emotional effects).
    def ace_value(descriptors)
      Array(descriptors).map { |d| d.to_s.downcase }.include?('emotional') ? critical_modifier_for('emotional') : DiceResolution.config.critical_modifier
    end

    # One condition or a list, of which any will do.
    def condition_met?(condition, target_tags)
      (subtypes(condition) & Array(target_tags).map(&:to_s)).any?
    end

    def subtypes(condition) = Array(condition).filter_map { |w| w.to_s[/\Atarget_has_subtype:(.+)\z/, 1] }
  end
end
