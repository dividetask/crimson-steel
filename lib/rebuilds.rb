require_relative 'creatures'

# Player Characters the DM asked to be rebuilt from scratch
# (docs/project/rebuild_characters.md). Each keeps the record it had when the
# DM asked, so its choices fill in the New Character steps and then the
# levels back up to where it was.
#
# Held on the character itself, in its own data file (creatures_data_pcs.yaml),
# as metadata → rebuild: { stage: create | level, old: <record> }, so the file
# alone says who is mid-rebuild: restoring it undoes a rebuild.
module Rebuilds
  KEY = 'rebuild'.freeze

  module_function

  # Every one of the ids is rebuilt. One already being rebuilt keeps the
  # record it had when first asked.
  def start!(ids)
    ids.each do |id|
      update(id) do |rec, now|
        old = now&.fetch('old', nil) || snapshot(rec)
        { 'stage' => 'create', 'old' => old }
      end
    end
  end

  def creating?(id) = stage(id) == 'create'
  def leveling?(id) = stage(id) == 'level'
  def stage(id) = entry(id)&.fetch('stage', nil)

  # The record as it was when the DM asked, or nil.
  def old_record(id)
    raw = entry(id)&.fetch('old', nil) or return nil
    Creatures::Record.normalize(raw)
  rescue ArgumentError
    nil
  end

  # The level it had: it is owed the levels back.
  def old_level(id)
    return nil unless leveling?(id)
    rec = old_record(id) and Creatures::Accessor.new(rec).total_level
  end

  def created(id) = update(id) { |_, now| now && now.merge('stage' => 'level') }
  def finish(id) = update(id) { nil }

  def entry(id)
    rec = Creatures::Dataset.get(id.to_i) or return nil
    (rec[:metadata] || {})[KEY]
  end

  def snapshot(rec)
    # A copy that shares nothing with the record: shared objects would be written as YAML aliases.
    old = Marshal.load(Marshal.dump(Creatures::Record.serialize(rec)))
    old['metadata'] = old['metadata'].reject { |k, _| k == KEY } if old['metadata']
    old
  end

  # The block gives the new entry from the record and its entry now; nil removes it.
  def update(id)
    rec = Creatures::Dataset.get(id.to_i) or return
    meta = rec[:metadata] ||= {}
    now = meta[KEY]
    after = yield(rec, now)
    return if after == now
    after ? meta[KEY] = after : meta.delete(KEY)
    Creatures::Dataset.persist_source!(rec[:source]) if rec[:source]
  end
end
