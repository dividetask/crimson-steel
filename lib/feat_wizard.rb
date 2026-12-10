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
  def walk(record, answers)
    out = Walk.new(record, answers).run
    return out unless out[:error] && !out[:question]

    Walk.new(record, out[:answers]).run.merge(error: out[:error])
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

    def initialize(record, answers)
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
      if slots.length > 1
        picked = one('Which Feat Slot?', slots.map { |s| { value: s[:key], label: slot_label(s) } })
        slot = slots.find { |s| s[:key] == picked[:value] }
      end
      @summary << slot_label(slot)

      picked = step { one('Feat', feat_options(slot)) }
      name, fixed = picked[:value].split(FIXED, 2)
      choice = fixed || choice_step(name, slot[:key])
      refuse(Feats.refused(@acc, slot[:key], name, choice))
      @summary << Feats.held_label(name: name, choice: choice)
      ready = { grant: slot[:grant], feat: name, choice: choice }
      ready[:skill] = Feats.recorded_skill(slot) if Feats.recorded_skill(slot)
      { ready: ready }
    end

    # "Wizard — Magical Feats (Arcana)": a Class Slot names the Skill it binds to.
    def slot_label(slot)
      bound = slot[:source] == 'class' && slot[:skill] ? " (#{Feats.skill_label(slot[:skill])})" : ''
      "#{slot[:from]} — #{slot[:list]}#{bound}"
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
      case q[:kind]
      when 'one'  then one(q[:title], q[:options])[:value]
      when 'many' then many(q[:title], q[:count], q[:options]).map { |o| o[:value] }
      else words(q[:title])
      end
    end
  end
end
