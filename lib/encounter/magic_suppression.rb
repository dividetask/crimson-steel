module Encounter
  # What holds a creature's magic (encounter_design.md → Suppressed magic):
  # the `silenced` Condition, or a Zone with a `suppress` level its Token
  # stands in, read from where it stands now.
  module MagicSuppression
    # Weakest first: each level holds everything the ones before it do.
    LEVELS = %w[silence items spells magic].freeze
    QUAFFED = %w[potion oil].freeze
    HELD_ITEMS = %w[scroll wand].freeze

    module_function

    def rank(level) = LEVELS.index(level.to_s).to_i + 1

    # The suppressing Zones the creature's Token stands in, strongest first:
    # [{ source_id:, level:, spell: }].
    def zones_holding(creature_id, zones = suppressing_zones)
      return [] if zones.empty?
      atlas = Atlas.state
      map_id = atlas.active_map_id or return []
      tokens = atlas.list_tokens(map_id: map_id).select { |t| t[:creature_id].to_s == creature_id.to_s }
      return [] if tokens.empty?
      ids = tokens.flat_map { |t| atlas.zones_in_position(map_id, t[:x], t[:y], t[:size]) }.uniq
      zones.select { |z| ids.include?(z[:atlas_zone_id]) }
    rescue StandardError
      []
    end

    # Every Zone that suppresses: [{ source_id:, atlas_zone_id:, level:, spell: }], strongest first.
    def suppressing_zones
      round = (Encounter.state.current_round rescue nil)
      Conditions.store.list_zone_effects(current_round: round).filter_map do |z|
        level = (z[:metadata] || {})['suppress'].to_s
        next unless LEVELS.include?(level)
        { source_id: z[:source_id].to_s, atlas_zone_id: z[:atlas_zone_id], level: level,
          spell: z[:source_id].to_s.split(':')[2].to_s }
      end.sort_by { |z| -rank(z[:level]) }
    rescue StandardError
      []
    end

    def strongest(creature_id) = zones_holding(creature_id).first

    def nullifying_zones = suppressing_zones.select { |z| z[:level] == 'magic' }

    def nullified?(creature_id, zones = nullifying_zones) = !zones_holding(creature_id, zones).empty?

    # Nullify Magic ends every spell and spell effect on the creatures inside
    # it but its own, and the creatures' magic items go mundane while they are
    # there (encounter_design.md → Suppressed magic). Run whenever a cast
    # lands or a Token or Zone moves. Returns what ended: [{ combatant_id:, ended: [...] }].
    def nullify_sweep!(state = Encounter.state)
      zones = nullifying_zones
      out = []
      state.combatants.each do |c|
        inside = zones_holding(c[:creature_id], zones)
        owner = "creature:#{c[:creature_id]}"
        (Equipment.instance.reconcile_loadout(owner) rescue nil)
        next if inside.empty?
        ended = state.nullify_magic_on(c[:id], keep: inside.map { |z| own_cast_source(z) })
        out << { combatant_id: c[:id], ended: ended } unless ended.empty?
      end
      end_zones_inside!(state, zones)
      (Conditions.store.persist! rescue nil)
      out
    rescue StandardError => e
      warn "nullify_sweep!: #{e.class}: #{e.message}\n#{e.backtrace.first(3).join("\n")}"
      []
    end

    # The cast source of a Zone's own Spell: "encounter:zone:<spell>:<caster>#2"
    # was laid by "encounter:cast:<spell>@<caster>".
    def own_cast_source(zone)
      caster = zone[:source_id].split(':')[3].to_s.split('#').first
      "encounter:cast:#{zone[:spell]}@#{caster}"
    end

    # The other Spells' Zones centered inside a Nullify Magic Zone end, with
    # the casts that hold them.
    def end_zones_inside!(state, zones)
      atlas = Atlas.state
      nulls = zones.filter_map { |z| atlas.get_zone(z[:atlas_zone_id]) }
      return if nulls.empty?
      null_ids = zones.map { |z| z[:atlas_zone_id] }
      Conditions.store.list_zone_effects.each do |ze|
        next if null_ids.include?(ze[:atlas_zone_id]) || !ze[:source_id].to_s.start_with?('encounter:zone:')
        other = atlas.get_zone(ze[:atlas_zone_id]) or next
        next unless nulls.any? { |n| inside_zone?(n, other[:anchor]) }
        state.end_zone_spell(ze[:source_id])
      end
    end

    def inside_zone?(zone, point)
      return false unless point && zone[:map_id]
      dx = point[:x].to_f - zone[:anchor][:x].to_f
      dy = point[:y].to_f - zone[:anchor][:y].to_f
      half = zone[:shape].to_s == 'square' ? zone[:size].to_f / 2.0 : zone[:size].to_f
      dx.abs <= half && dy.abs <= half
    end

    def silenced_by_condition?(creature_id)
      Conditions.store.instance_for(creature_id).flag?('cannot_cast_verbal')
    rescue StandardError
      false
    end

    # Why the creature cannot cast this Spell right now, or nil.
    # +form+: the Item Form it is cast from (scroll, wand, potion…), nil for
    # a Spell it knows (or a cast it holds). +skill+: the Skill it is cast
    # with, for Silent Spell.
    def cast_barred(creature_id, acc, form: nil, skill: nil)
      zone = strongest(creature_id)
      level = zone && zone[:level]
      form = form.to_s
      return "#{zone[:spell]}: no magic works here" if level == 'magic'
      return "#{zone[:spell]}: no spell can be cast here" if level == 'spells' && !QUAFFED.include?(form)
      return "#{zone[:spell]}: no scrolls or wands" if level == 'items' && HELD_ITEMS.include?(form)
      return nil unless form.empty?
      return nil unless level || silenced_by_condition?(creature_id)
      return nil if silent_spell?(acc, skill)
      zone ? "#{zone[:spell]}: silenced" : 'silenced'
    end

    # Why the creature cannot use an Ability that costs Mana, or nil.
    def mana_barred(creature_id)
      zone = strongest(creature_id)
      zone && zone[:level] == 'magic' ? "#{zone[:spell]}: no magic works here" : nil
    end

    # Silent Spell, held for the Skill the Spell is cast with (feats_design.md).
    def silent_spell?(acc, skill)
      return false unless acc
      Feats.held(acc).any? { |f| f[:name].to_s == 'Silent Spell' && Feats.applies_with?(f, skill&.to_s, acc) }
    rescue StandardError
      false
    end
  end
end
