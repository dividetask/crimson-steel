module Encounter
  # The Saves a Spell's Zone asks after the cast (encounter_design.md → Area
  # Saves): of a Creature that enters it, or ends a turn in it.
  module AreaSaves
    TRIGGERS = %w[on_enter on_end_of_turn].freeze

    module_function

    # The Source IDs of the Zones with a Save that this Creature's Token stands in.
    def standing_in(creature_id, round) = Lingering.zones_for(creature_id, round, 'save').map { |z| z[:source_id] }

    # What a Zone asks on +trigger+ — { spec:, spell:, source:, caster_tier:,
    # rank:, descriptors:, duration:, ends_on_round: } — or nil: it asks
    # nothing then, or is gone.
    def rule(zone_source, trigger)
      z = Conditions.store.zone_effect(source_id: zone_source) or return nil
      cast = (z[:metadata] || {})['save'] or return nil
      spec = Array((z[:triggers] || {})[trigger.to_sym]).first
      return nil unless spec.is_a?(Hash)
      cast.transform_keys(&:to_sym).merge(spec: spec, ends_on_round: z[:ends_on_round])
    end

    # What +result+ (fail, fumble, success) lays on a Creature that carries
    # +active+. `deepens` puts a failed Save one step past the last it carries
    # (abilities_design.md → Save Spec); past the last step, nothing.
    def outcome(spec, result, active)
      steps = Array(spec['deepens']).map(&:to_s)
      if result != 'success' && steps.any?
        at = steps.rindex { |s| active.include?(s) }
        return Array(steps[at ? at + 1 : 0])
      end
      result = 'fail' if result == 'fumble' && !spec.key?('fumble')
      Array(spec[result]).map(&:to_s) - ['0']
    end

    # Whether some result would lay what the Creature does not carry.
    # +laid+: the Effect Names this Spell has on it; +active+: all of them.
    def matters?(spec, laid, active)
      %w[fail fumble success].any? { |r| (outcome(spec, r, active) - laid).any? }
    end

    # +names+ and what breaking free of them leaves: a pinned Creature is held too.
    def with_lesser(names, catalog)
      names + names.filter_map { |n| ((catalog.effect_name(n) rescue nil) || {}).dig('break_free', 'leaves') }
    end
  end
end
