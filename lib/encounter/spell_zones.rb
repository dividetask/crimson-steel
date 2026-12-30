module Encounter
  # The Zones a caster's Spell placed (routes/encounter_cast_resolution.rb →
  # place_cast_zone: "encounter:zone:<spell>:<caster>", then "#2", "#3"…).
  module SpellZones
    module_function

    # +only+: the Zones one cast kept as its own (their source ids); nil
    # takes every Zone of the Spell by that caster.
    def remove(caster_id, spell_name, only: nil)
      base = "encounter:zone:#{spell_name}:#{caster_id}"
      gone = Conditions.store.list_zone_effects.select do |z|
        next only.include?(z[:source_id].to_s) if only
        z[:source_id] == base || z[:source_id].to_s.start_with?("#{base}#")
      end
      gone.each do |z|
        Conditions.store.remove_zone_effect(source_id: z[:source_id])
        Atlas.state.remove_zone(z[:atlas_zone_id]) if z[:atlas_zone_id]
      end
      Conditions.store.persist! unless gone.empty?
      gone.map { |z| z[:source_id] }
    rescue StandardError
      []
    end
  end
end
