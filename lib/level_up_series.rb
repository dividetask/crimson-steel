require_relative 'creatures'
require_relative 'level_up_wizard'
require_relative 'feat_wizard'

# Every level a player owes, one after another, then the Feat Slots each
# opens (docs/project/level_up.md). The levels are put together on a copy of
# the record from one list of answers, so Back can undo any of them; none is
# kept until all are taken together.
module LevelUpSeries
  module_function

  # { answers:, summary:, question:, error:, work: } — `work` is the record as
  # the answers so far leave it. With nothing left to ask, `ready: true`.
  # `old`: a rebuilt character's record as it was; its picks are suggested.
  def walk(record, owed, answers, old: nil)
    work  = Marshal.load(Marshal.dump(record))
    given = Array(answers).map(&:to_s)
    taken = []
    summary = []
    owed.times do
      summary << "Level #{Creatures::Accessor.new(work).total_level + 1}"
      out = LevelUpWizard.walk(work, given, old: old)
      taken += out[:answers]
      summary.concat(out[:summary])
      return stop(out, taken, summary, out[:work] || work) unless out[:ready]

      given = given.drop(out[:answers].length)
      reason = Creatures::LevelUp.apply(work, out[:ready][:class_key], **out[:ready][:picks])
      return stop({ error: reason }, taken, summary, work) if reason

      loop do
        out = FeatWizard.walk(work, given, old: old)
        break unless out[:question] || out[:ready]

        taken += out[:answers]
        summary.concat(out[:summary])
        return stop(out, taken, summary, work) unless out[:ready]

        given = given.drop(out[:answers].length)
        reason = Creatures.add_feat(work, **out[:ready])
        return stop({ error: reason }, taken, summary, work) if reason
      end
    end
    { answers: taken, summary: summary, question: nil, error: nil, work: work, ready: true }
  end

  # Take every owed level the answers add up to, together. Returns nil, or why not.
  def apply(creature_id, owed, answers, old: nil)
    rec = Creatures::Dataset.get(creature_id) or raise ArgumentError, "no Creature with id #{creature_id}"
    out = walk(rec, owed, answers, old: old)
    return out[:error] || 'The level still has a question to answer.' unless out[:ready]

    %i[classes tier_attribute_advancement feats].each { |k| rec[k] = out[:work][k] if out[:work].key?(k) }
    Creatures::Dataset.persist_source!(rec[:source]) if rec[:source]
    nil
  end

  def stop(out, taken, summary, work)
    { answers: taken, summary: summary, question: out[:question], error: out[:error], work: work }
  end
end
