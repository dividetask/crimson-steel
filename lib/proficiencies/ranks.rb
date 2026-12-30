require_relative '../creatures/advancement'
require_relative '../creatures/deities'
require_relative '../creatures/config'
require_relative '../creatures/formula'

module Proficiencies
  # Ranks computation per creatures_design.md `Ranks Computation` +
  # `Skill Rate Resolution`. Inputs are a (class_key, level, skill_key,
  # trained:) tuple — i.e. one Class Entry's contribution to one
  # Skill. Aggregating across Class Entries (a multi-class Creature's
  # total ranks for a skill) is the caller's job.
  module Ranks
    module_function

    # Returns :aligned / :unaligned / :opposed / nil. nil means the
    # Creature gains no ranks from this Class for the given skill key
    # (untrained, or the class doesn't categorize it at all). The
    # input skill_key must not end in `_` (no bare Set Skill keys).
    # A `deity` naming the Skill in its `unaligned_proficiencies`
    # (deities.yaml) lifts an Opposed rate to Unaligned.
    def skill_rate(class_key, skill_key, trained:, deity: nil)
      return nil unless trained

      cls = Creatures::Advancement.look_up_class(class_key)
      return nil unless cls

      opposed   = cls['opposed_proficiencies']   || []
      aligned   = cls['aligned_proficiencies']
      unaligned = cls['unaligned_proficiencies']

      if matches_any?(skill_key, opposed)
        return matches_any?(skill_key, Creatures::Deities.unaligned_skills(deity)) ? :unaligned : :opposed
      end

      if aligned
        # Inclusion form (also the merged form for an Archetype that
        # declares aligned_proficiencies on top of an inverse-form
        # parent — see creatures_tests.md `game_board` case).
        return matches_any?(skill_key, aligned) ? :aligned : :unaligned
      elsif unaligned
        # Inverse form.
        return matches_any?(skill_key, unaligned) ? :unaligned : :aligned
      else
        :unaligned
      end
    end

    # Class Level through its Proficiency Advancement Rate formula
    # (creatures_config.yaml); a Skill with no rate gets no ranks.
    def apply_rate(level, rate)
      formula = Creatures::Config.proficiency_advancement_rates[rate.to_s.capitalize]
      return 0 unless formula
      Creatures::Formula.eval(formula, level: level.to_i).to_i
    end

    # Convenience: rate × level for one Class's contribution.
    def ranks_for_skill(class_key, level, skill_key, trained:)
      rate = skill_rate(class_key, skill_key, trained: trained)
      apply_rate(level, rate || :_none)
    end

    # Set-Skill-aware membership test: `perform_` in a list matches
    # `perform_sing`. Exact match also wins.
    def matches_any?(skill_key, list)
      list.any? do |entry|
        entry == skill_key || (entry.end_with?('_') && skill_key.start_with?(entry))
      end
    end
  end
end
