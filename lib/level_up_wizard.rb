require_relative 'creatures'
require_relative 'character_creation'
require_relative 'class_list'
require_relative 'creature_sheet'
require_relative 'wizard_asking'

# The questions a level-up asks, one at a time
# (docs/common/ui/creatures_level_up_stub.md). The answers so far decide the
# next question, so neither the page nor the phone holds a rule of its own.
module LevelUpWizard
  # Between a purchase and the version it replaces. No option value holds it.
  SEPARATOR = WizardAsking::SEPARATOR
  REPLACES  = '|'.freeze
  NONE = 'none'.freeze # no Archetype yet; nothing (more) to buy
  KEEP = 'keep'.freeze # a Skill Versatile Performance covers, kept
  NAME_LENGTH = WizardAsking::NAME_LENGTH

  module_function

  # Where these answers lead:
  #   { answers: [those that stand], summary: [what the level is so far],
  #     question: { title:, kind: 'one' | 'many' | 'text', count:, options: [{ value:, label:, group: }] },
  #     error: why the next answer did not stand }
  # or, once nothing is left to ask, `ready: { class_key:, picks: }` — the
  # arguments of Creatures.level_up — in place of the question.
  # `old`: a rebuilt character's record as it was (docs/project/rebuild_characters.md);
  # each question then suggests the pick it made.
  def walk(record, answers, old: nil)
    out = Walk.new(record, answers, old).run
    return out unless out[:error] && !out[:question]

    # A step refused as a whole: ask its first question again.
    Walk.new(record, out[:answers], old).run.merge(error: out[:error])
  end

  # Take the level the answers add up to. Returns nil, or why not.
  def apply(creature_id, answers)
    rec = Creatures::Dataset.get(creature_id) or raise ArgumentError, "no Creature with id #{creature_id}"
    out = walk(rec, answers)
    return out[:error] || 'The level still has a question to answer.' unless out[:ready]

    Creatures.level_up(creature_id, out[:ready][:class_key], **out[:ready][:picks])
  end

  class Walk
    include WizardAsking

    LU = Creatures::LevelUp
    KEEP = LevelUpWizard::KEEP

    def initialize(record, answers, old = nil)
      @old     = old
      @rec     = record
      @given   = Array(answers).map(&:to_s)
      @taken   = []
      @summary = []
    end

    def run
      catch(:stop) { steps }.merge(answers: @taken, summary: @summary, work: @draft&.work)
    end

    private

    def steps
      stage 'Choose Class'
      chosen = one('Which Class gains the level?', class_options, **suggest(old_class))
      draft  = @draft = LU::Draft.new(@rec, chosen[:value])
      @summary << chosen[:label]

      archetype = archetype_step(draft)
      brings(draft)
      attributes = attribute_step(draft)
      skills = skill_step(draft)
      performance, swaps = performance_step(draft)
      deity, domains, series = deity_step(draft)
      spells = spell_step(draft)
      buys = purchase_step(draft)

      { ready: { class_key: chosen[:value],
                 picks: { archetype: archetype, tier_picks: attributes, skills: skills, performance: performance,
                          swaps: swaps, deity: deity, domains: domains, spells: series || spells, purchases: buys } } }
    end

    def class_options
      own = Creatures::Accessor.new(@rec).leveling_classes.map do |key, entry|
        { value: key.to_s, label: "#{LU.label(key)} #{entry[:level]} → #{entry[:level] + 1}", held: entry[:level] }
      end
      own + LU.new_class_keys(@rec).map { |key| { value: key, label: "#{LU.label(key)} 1", group: 'A new Class' } }
    end

    def archetype_step(draft)
      choice = draft.archetypes or return nil
      options = choice[:keys].map { |key| { value: key, label: LU.label(key) } }
      options.unshift(value: NONE, label: 'No Archetype yet') unless choice[:required]
      was = @old && @old[:classes].keys.find { |k| k != draft.key && base(k) == draft.key }
      stage 'Choose Archetype'
      picked = step { one("#{LU.label(draft.key)} Archetype", options, **suggest(was)) }
      return nil if picked[:value] == NONE

      refuse(draft.take_archetype(picked[:value]))
      @summary << "Archetype: #{picked[:label]}"
      picked[:value]
    end

    # What the level brings without a pick: the Tier and the Abilities.
    def brings(draft)
      now   = Creatures::Accessor.new(@rec)
      after = Creatures::Accessor.new(draft.work)
      by_level = (Creatures::Accessor.new(draft.work.merge(tier: nil)).tier if @rec[:tier])
      @summary << "Tier #{now.tier} → #{after.tier}" if after.tier != now.tier
      @summary << "Tier #{after.tier} set by hand, #{by_level} by level" if by_level.to_i > after.tier
      gains = after.granted_abilities.map { |g| g[:name] } - now.granted_abilities.map { |g| g[:name] }
      @summary << "Gains #{gains.map { |g| CreatureSheet.titleize_ability(g) }.join(', ')}" unless gains.empty?
    end

    def attribute_step(draft)
      owed = draft.attributes_owed
      return [] if owed.zero?

      bonus  = Creatures::Config.per_tier_inherent_chosen_bonus_amount
      tier   = Creatures::Accessor.new(draft.work).tier
      held   = draft.work[:tier_attribute_advancement].dup
      stage 'Choose Attributes'
      chosen = ->(list) { Creatures::Config.chosen_bonuses(list, tier) }
      start = chosen.(held)
      picks = step do
        (1..owed).each_with_object([]) do |i, taken|
          # An attribute picked already on this Tier-Up gains less: its option says how much.
          before  = chosen.(held + taken)
          options = Creatures::Config.attribute_keys.map do |a|
            gain = chosen.(held + taken + [a])[a] - before[a]
            { value: a.to_s, label: gain == bonus ? attribute_name(a) : "#{attribute_name(a)} +#{gain}" }
          end
          was = @old && @old[:tier_attribute_advancement][held.length + taken.length]
          taken << one("Attribute +#{bonus}#{" (#{i} of #{owed})" if owed > 1}", options,
                       attributes: attribute_rows(draft, start, chosen.(held + taken)), **suggest(was))[:value].to_sym
        end.map(&:to_s)
      end
      refuse(draft.raise_attributes(picks))
      before, after = chosen.(held), chosen.(held + picks.map(&:to_sym))
      @summary << "Attributes: #{picks.uniq.map { |a| "#{attribute_name(a)} +#{after[a.to_sym] - before[a.to_sym]}" }.join(', ')}"
      picks
    end

    def skill_step(draft)
      owed = draft.skill_counts
      return {} if owed.empty?

      stage 'Choose Skills'
      trained = step do
        owed.to_h do |key, count|
          again   = key == draft.retraining
          held    = draft.work[:classes][key][:skills]
          options = skill_options(key, again ? [] : held, selected: again ? held : [])
          title   = again ? "#{LU.label(key)}: #{count} Skills" : "#{LU.label(key)}: #{count} new Skill#{'s' unless count == 1}"
          was = old_skills(key, options, count)
          picked  = many(title, count, options, **suggest(was.join(WizardAsking::SEPARATOR)))
          [key, picked.map { |o| o[:set] ? o[:value] + text("Which #{o[:label]}?") : o[:value] }]
        end
      end
      refuse(draft.train(trained))
      trained.each { |key, list| @summary << "#{LU.label(key)} trains #{list.map { |s| LU.label(s) }.join(', ')}" }
      trained
    end

    # Every Skill the Class Entry does not train, by how fast the Class
    # advances it. A Set Skill is always open: it is trained once per instance.
    # Those it trains now come first, checked, when it picks its Skills anew.
    def skill_options(class_key, held, selected: [])
      catalog = CharacterCreation.skill_catalog
      label = ->(key) { catalog.dig(key, :label) || LU.label(key) }
      kept = selected.map { |key| { value: key, label: label.(key), group: 'Trained now', selected: true } }
      kept + CharacterCreation.skill_groups(class_key).flat_map do |rate, keys|
        (keys - held - selected).map do |key|
          { value: key, label: label.(key), group: rate.to_s.capitalize, set: key.end_with?('_') || nil }.compact
        end
      end
    end

    # Versatile Performance: the Perform that stands in, then a swap for each
    # Skill the entry trains that it covers.
    def performance_step(draft)
      return [nil, {}] unless draft.performance_owed?

      stage 'Versatile Performance'
      perform, swaps = step do
        catalog = CharacterCreation.skill_catalog
        label = ->(key) { catalog.dig(key, :label) || LU.label(key) }
        was = Array(old_entry(draft.key)&.dig(:choices, 'versatile_performance')).first
        perform = one('Versatile Performance', draft.performance_options.map do |p|
          covers = Array(Proficiencies::Config.substitution_map[p]).map { |k| label.(k) }.join(', ')
          { value: p, label: "#{label.(p)} (#{covers})" }
        end, **suggest(was && "perform_#{was.to_s.delete_prefix('perform_')}"))[:value]
        held = draft.work[:classes][draft.key][:skills]
        swaps = draft.covered(perform).to_h do |old|
          open = skill_options(draft.key, held).reject { |o| o[:set] }
          picked = one("Swap #{label.(old)}?", [{ value: KEEP, label: "Keep #{label.(old)}" }] + open, **suggest(@old && KEEP))[:value]
          [old, picked == KEEP ? old : picked]
        end
        [perform, swaps]
      end
      refuse(draft.choose_performance(perform, swaps))
      @summary << "Versatile Performance: #{LU.label(perform.delete_prefix('perform_'))}"
      swaps.each { |a, b| @summary << "#{LU.label(a)} swapped for #{LU.label(b)}" unless a == b }
      [perform, swaps]
    end

    def deity_step(draft)
      return [nil, [], nil] unless draft.deity_owed?

      deity, domains, series = step do
        choices = old_entry(draft.key)&.dig(:choices) || {}
        stage 'Choose Deity'
        deity   = one('Deity', draft.deity_options.map { |d| { value: d, label: d } }, **suggest(choices['deity']))[:value]
        favored = Creatures::Deities.deity_domains(deity)
        count   = draft.domain_count(deity)
        open    = draft.domain_options(deity).partition { |d| favored.include?(d) }.flatten
        stage 'Choose Domains'
        was = (Array(choices['domains']) + Array(choices['domain'])) & open
        domains = many("#{count} domain#{'s' unless count == 1}", count, open.map do |d|
          { value: d, label: d, group: favored.include?(d) ? "Favored by #{deity}" : 'Other domains' }
        end, **suggest(was.first(count).join(SEPARATOR))).map { |o| o[:value] }
        count  = draft.series_count(domains)
        was = Array(choices['spellcasting']) & draft.series_options(domains)
        stage 'Choose Spells'
        series = many("#{count} spell series", count, draft.series_options(domains).map { |s| { value: s, label: s } },
                      **suggest(was.first(count).join(SEPARATOR))).map { |o| o[:value] }
        [deity, domains, series]
      end
      refuse(draft.choose_deity(deity, domains, series))
      @summary << "Deity: #{deity} · Domains: #{domains.join(', ')}" << "Spell series: #{series.join(', ')}"
      [deity, domains, series]
    end

    def spell_step(draft)
      owed = draft.spells_owed
      return [] if owed.empty?

      pool = draft.spell_options
      stage 'Choose Spells'
      spells = step do
        owed.flat_map do |tier, count|
          options = pool.select { |s| s[:tier] == tier }.map { |s| { value: s[:key], label: s[:label] } }
          was = old_spells(draft.key).filter_map { |n| options.find { |o| norm(o[:value]) == n }&.dig(:value) }
          many("#{count} Tier #{tier} spell#{'s' unless count == 1}", count, options,
               **suggest(was.first(count).join(SEPARATOR))).map { |o| o[:value] }
        end
      end
      refuse(draft.choose_spells(spells))
      @summary << "Spells: #{spells.join(', ')}"
      spells
    end

    def purchase_step(draft)
      buys = []
      stage 'Buy Spells'
      while (shop = draft.purchases) && !shop[:learn].empty?
        options = shop[:learn].map do |e|
          { value: [e[:name], e[:replaces]].compact.join(REPLACES), group: "Tier #{e[:tier]}",
            label: "#{e[:name]}#{", in place of #{e[:replaces]}" if e[:replaces]} (#{e[:cost]})" }
        end
        options.unshift(value: NONE, label: buys.empty? ? 'Buy nothing' : 'Buy nothing more')
        points = draft.buying['mode'].to_s == 'points' ? 'Spell Point' : 'Arcane Study Point'
        left = "#{shop[:free]} #{points}#{'s' unless shop[:free] == 1} left"
        picked = step { one("Buy a spell — #{left}", options, **suggest(old_buy(draft.key, options))) }
        break if picked[:value] == NONE

        learn, replace = picked[:value].split(REPLACES, 2)
        refuse(draft.buy(learn, replace))
        buys << { learn: learn, replace: replace }
      end
      bought = buys.map { |b| b[:replace] ? "#{b[:learn]} in place of #{b[:replace]}" : b[:learn] }
      @summary << "Buys #{bought.join(', ')}" unless buys.empty?
      buys
    end

    # Each attribute before the level, what the new Tier adds, and what the
    # picks so far on this Tier-Up add: { key:, label:, was:, tier:, chosen: }.
    def attribute_rows(draft, before, now)
      was = Creatures::Accessor.new(@rec)
      raised = Creatures::Accessor.new(draft.work)
      Creatures::Config.attribute_keys.map do |a|
        old = was.unmodified_attribute_value(a)
        { key: a.to_s, label: attribute_name(a), was: old,
          tier: raised.unmodified_attribute_value(a) - old, chosen: now[a] - before[a] }
      end
    end

    # ---- a rebuilt character's old picks ----

    def suggest(value) = value.to_s.empty? ? {} : { suggested: value.to_s }

    def base(key) = (Creatures::Advancement.classes[key.to_s] || {})['parent_class'] || key.to_s

    def old_entry(key)
      return nil unless @old
      @old[:classes].find { |k, _| base(k) == base(key) }&.last
    end

    # The first of its old Classes (in their order) it has fewer levels in now.
    def old_class
      return nil unless @old
      now = Hash.new(0)
      @rec[:classes].each { |k, e| now[base(k)] += e[:level] }
      pick = @old[:classes].find { |k, e| !e[:borrowed] && e[:level] > now[base(k)] }&.first or return nil
      @rec[:classes].keys.find { |k| base(k) == base(pick) } || base(pick)
    end

    # Its old Skills in the entry that are on offer, in the order it trained them.
    def old_skills(key, options, count)
      values = options.map { |o| o[:value] }
      Array(old_entry(key)&.dig(:skills)).select { |s| values.include?(s) }.first(count)
    end

    def old_spells(key) = Array(old_entry(key)&.dig(:choices, 'spellcasting')).map { |n| norm(n) }

    # The first version it had that it can buy now; nothing more once none is left.
    def old_buy(key, options)
      return nil unless @old
      had = old_spells(key)
      hit = options.find do |o|
        learn, replace = o[:value].split(REPLACES, 2)
        o[:value] != NONE && had.include?(norm(learn)) && (replace.nil? || !had.include?(norm(replace)))
      end
      hit ? hit[:value] : NONE
    end

    def norm(name) = name.to_s.downcase.gsub(/[^a-z0-9]+/, '_')

    def attribute_name(key) = ClassList::ATTR_NAMES[key.to_s] || key.to_s.capitalize
  end
end
