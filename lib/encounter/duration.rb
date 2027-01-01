module Encounter
  # A Spell `duration` ("rank turns", "1 minute", "rank*10 minutes", "rank
  # hours") as a count of Rounds; nil for an instant or open-ended one.
  # `rank` is the caster's ranks in the casting Skill (abilities_glossary.md).
  module Duration
    UNIT_SECONDS = { 'minute' => 60, 'hour' => 3600 }.freeze

    module_function

    def rounds(duration, binds)
      return nil if duration.nil?
      m = duration.to_s.strip.match(/\A(.+?)\s+(turn|minute|hour)s?\z/) or return nil
      n = Abilities::Formula.evaluate(m[1], binds).to_f
      return n.to_i if m[2] == 'turn'
      (n * UNIT_SECONDS[m[2]] / round_length).ceil
    rescue StandardError
      nil
    end

    def round_length
      rl = (Timekeeping.config.round_length.to_f rescue 6.0)
      rl.positive? ? rl : 6.0
    end
  end
end
