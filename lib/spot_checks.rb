require_relative 'creatures'

# The DM's Spot Check (docs/project/spot_check.md): each Player Character is
# asked to confirm its Skills, Feats and Spells, each on its own. Held on the
# character, in its own data file, as metadata → spot_check: [aspects still
# to confirm].
module SpotChecks
  KEY = 'spot_check'.freeze
  ASPECTS = %w[skills feats spells].freeze

  module_function

  # Every one of the ids is asked for every aspect it has, again if asked before.
  def start!(ids)
    ids.each do |id|
      rec = Creatures::Dataset.get(id.to_i) or next
      update(id) { aspects_for(rec) }
    end
  end

  def pending(id)
    rec = Creatures::Dataset.get(id.to_i) or return []
    Array((rec[:metadata] || {})[KEY]).map(&:to_s) & ASPECTS
  end

  def pending?(id, aspect) = open(id).include?(aspect.to_s)

  # What the player's sheet offers to confirm: the flags, then `archetype`
  # while a Class is past the Archetype Level without one (no flag holds it).
  def open(id)
    rec = Creatures::Dataset.get(id.to_i) or return []
    pending(id) + (archetypes_owed(rec).empty? ? [] : %w[archetype])
  end

  # Class Entries at the Archetype Level or above whose Class offers Archetypes
  # and that have taken none.
  def archetypes_owed(rec)
    return [] unless Array(rec[:tags]).map(&:to_s).include?('player_character')

    rec[:classes].keys.map(&:to_s).select { |key| Creatures::LevelUp.archetypes(rec, key) }
  end

  def finish(id, aspect)
    update(id) { |now| now - [aspect.to_s] }
  end

  # Skills and Feats for everyone; Spells only with a Class that picks its spells.
  def aspects_for(rec)
    %w[skills feats] + (SpotCheckWizard.spell_classes(rec).empty? ? [] : %w[spells])
  end

  # The block gives the new list from the list now; an empty list removes it.
  def update(id)
    rec = Creatures::Dataset.get(id.to_i) or return
    meta = rec[:metadata] ||= {}
    now = Array(meta[KEY]).map(&:to_s)
    after = yield(now)
    return if after == now
    after.empty? ? meta.delete(KEY) : meta[KEY] = after
    Creatures::Dataset.persist_source!(rec[:source]) if rec[:source]
  end
end

require_relative 'spot_check_wizard'
