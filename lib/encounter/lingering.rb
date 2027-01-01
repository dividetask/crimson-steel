module Encounter
  # Areas that keep hurting after the cast (encounter_design.md → Lingering
  # Areas): the Zone Effects whose metadata carries `linger`, read against
  # the Tokens on the active Map.
  module Lingering
    module_function

    # The lingering Areas this Creature's Token stands in.
    # → [{ source_id:, spell:, amount:, damage_type:, caster_tier:, spares:, double: }, ...]
    def areas_for(creature_id, round)
      zones_for(creature_id, round, 'linger').reject { |a| a[:spares] && a[:spares].to_s == creature_id.to_s }
    end

    # The Areas it stands in that afflict (encounter_design.md → Afflicting Areas).
    # `nets` is the Zone's own: a dose given takes the creature off it.
    # → [{ source_id:, spell:, name:, potency:, caster_tier:, nets: }, ...]
    def afflictions_for(creature_id, round) = zones_for(creature_id, round, 'afflict')

    def zones_for(creature_id, round, key)
      map_id = Atlas.state.active_map_id or return []
      token = Atlas.state.list_tokens(map_id: map_id).find { |t| t[:creature_id].to_s == creature_id.to_s } or return []
      Conditions.store.list_zone_effects.filter_map do |z|
        kept = (z[:metadata] || {})[key] or next
        # Its last Round is the one its caster's turn takes it off the Map in.
        next if round && z[:ends_on_round] && z[:ends_on_round] < round
        zone = z[:atlas_zone_id] && Atlas.state.get_zone(z[:atlas_zone_id]) or next
        next unless zone[:map_id] == map_id && inside?(token, zone)
        kept.transform_keys(&:to_sym).merge(source_id: z[:source_id])
      end
    rescue StandardError
      []
    end

    # As the Map catches creatures for a cast (atlasMap.js → tokensInArea): a
    # Token is inside when its centre is.
    def inside?(token, zone)
      side = (token[:size] || 1).to_f
      dx = token[:x].to_f + side / 2 - zone[:anchor][:x].to_f
      dy = token[:y].to_f + side / 2 - zone[:anchor][:y].to_f
      reach = zone[:size].to_f
      return dx.abs <= reach / 2 && dy.abs <= reach / 2 if zone[:shape].to_s == 'square'
      Math.sqrt(dx * dx + dy * dy) <= reach
    end
  end
end
