require_relative 'creatures'
require_relative 'feats'
require_relative 'wizard_asking'

# The questions taking a Feat asks, one at a time (docs/project/feats.md):
# which open Slot, which Feat, and the Feat's Choice. The answers so far
# decide the next question, as in LevelUpWizard.
module FeatWizard
  FIXED = '|'.freeze # between a Feat and the Choice its list fixes

  module_function

  # Where these answers lead:
  #   { answers:, summary:, question: { title:, kind:, count:, options: }, error: }
  # or, once nothing is left to ask, `ready: { grant:, feat:, choice:, skill: }` — the
  # arguments of Creatures.take_feat — in place of the question. With no Slot
  # to fill there is neither.
  def walk(record, answers, old: nil)
    out = Walk.new(record, answers, old).run
    return out unless out[:error] && !out[:question]

    Walk.new(record, out[:answers], old).run.merge(error: out[:error])
  end

  # Take the Feat the answers add up to. Returns nil, or why not.
  def apply(creature_id, answers)
    rec = Creatures::Dataset.get(creature_id) or raise ArgumentError, "no Creature with id #{creature_id}"
    out = walk(rec, answers)
    return out[:error] || 'The Feat still has a question to answer.' unless out[:ready]

    Creatures.take_feat(creature_id, **out[:ready])
  end

  class Walk
    include WizardAsking

    def initialize(record, answers, old = nil)
      @old     = old
      @acc     = Creatures::Accessor.new(record)
      @given   = Array(answers).map(&:to_s)
      @taken   = []
      @summary = []
    end

    def run
      catch(:stop) { steps }.merge(answers: @taken, summary: @summary)
    end

    private

    def steps
      slots = Feats.pickable_slots(@acc)
      return {} if slots.empty?

      slot = slots.first
      stage "Choose #{slot_label(slot)}"
      @summary << slot_label(slot)

      options = feat_options(slot)
      was = old_feats(slot).first
      hint = was && options.find { |o| o[:value].split(FIXED, 2).first == was[:name] }
      left = slots.sum { |s| s[:open] }
      title = left > 1 ? "#{slot_label(slot)} · #{left} Feats left" : slot_label(slot)
      picked = step { one(title, options, **suggest(hint && hint[:value])) }
      name, fixed = picked[:value].split(FIXED, 2)
      choice = fixed || choice_step(name, slot[:key])
      refuse(Feats.refused(@acc, slot[:key], name, choice))
      @summary << Feats.held_label(name: name, choice: choice)
      ready = { grant: slot[:grant], feat: name, choice: choice }
      ready[:skill] = Feats.recorded_skill(slot) if Feats.recorded_skill(slot)
      { ready: ready }
    end

    # What kind of Feat the Slot takes, one at a time (docs/project/feats.md):
    # "Arcana Feat", "Invocation Feat (Cleric)", "Human Bonus Feat".
    def slot_label(slot)
      return slot[:list].sub(/Feats\z/, 'Feat') unless slot[:skill]
      type = "#{Feats.skill_label(slot[:skill])} Feat"
      slot[:source] == 'class' ? "#{type} (#{slot[:from]})" : type
    end

    def feat_options(slot)
      slot[:feats].map do |f|
        entry = Feats.feat(f[:name])
        group = entry['category'] || (entry['race'] ? "#{Feats.label(entry['race'])} Feats" : nil)
        { value: [f[:name], f[:choice]].compact.join(FIXED), label: Feats.held_label(f), group: group,
          detail: [entry['flavor'], entry['description']].compact.join(' ') }.compact
      end
    end

    def choice_step(name, grant)
      q = Feats.choice_question(@acc, name, grant) or return nil
      was = Array(@old && Array(@old[:feats]).find { |f| f[:name] == name && f[:grant] == grant }&.dig(:choice))
      case q[:kind]
      when 'one'  then one(q[:title], q[:options], **q.slice(:spells), **suggest(was.first))[:value]
      when 'many' then many(q[:title], q[:count], q[:options], **suggest(was.join(WizardAsking::SEPARATOR))).map { |o| o[:value] }
      else words(q[:title])
      end
    end

    # A rebuilt character's Feats from this Slot's Grant that it has not taken again.
    def old_feats(slot)
      return [] unless @old
      held = Array(@acc.record[:feats]).map { |f| [f[:name], f[:grant]] }
      Array(@old[:feats]).select { |f| f[:grant] == slot[:grant] && !held.include?([f[:name], f[:grant]]) }
    end

    def suggest(value) = value.to_s.empty? ? {} : { suggested: value.to_s }
  end
end
