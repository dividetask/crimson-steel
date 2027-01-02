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
      performance, relearn = performance_step(draft)
      deity, domains, series = deity_step(draft)
      spells = spell_step(draft)
      buys = purchase_step(draft)
      lists = list_step(draft)

      { ready: { class_key: chosen[:value],
                 picks: { archetype: archetype, tier_picks: attributes, skills: skills, performance: performance,
                          relearn: relearn, deity: deity, domains: domains, spells: series || spells, purchases: buys,
                          extra_spells: lists } } }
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
      was = @old && @old[:classes].keys.find { |k| k != draft.key && base(k) == draft.key }
      stage 'Choose Archetype'
      picked = step { one("#{LU.label(draft.key)} Archetype", options, **suggest(was)) }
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
      spells, rest = attuned_gains(draft, gains)
      named = rest.map { |g| CreatureSheet.titleize_ability(g) } + spells
      @summary << "Gains #{named.join(', ')}" unless named.empty?
    end

    # An Attuned Caster's new spells as one line: naming each would list dozens.
    def attuned_gains(draft, gains)
      sel = (Creatures::Advancement.look_up_class(draft.key) || {})['spell_selection'] || {}
      return [[], gains] unless sel['mode'] == 'attuned'

      spells, rest = gains.partition { |g| CreatureSheet.spell_info(g) }
      tiers = spells.map { |g| CreatureSheet.spell_info(g)[:tier] }.uniq.sort
      return [[], gains] if tiers.empty?

      [["every #{Array(sel['filter']).join(' and ')} spell of Tier #{tiers.minmax.uniq.join(' to ')}"], rest]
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
      # Every pick of the Tier-Up on one screen; an attribute picked again gains `again`.
      options = Creatures::Config.attribute_keys.map { |a| { value: a.to_s, label: attribute_name(a) } }
      was = @old && Array(@old[:tier_attribute_advancement])[held.length, owed]
      picks = step do
        ask("#{owed} × Attribute +#{bonus}", 'attributes', owed, options, bonus: bonus, again: repeat_gain(held, tier),
            attributes: attribute_rows(draft, start, start), **suggest(Array(was).join(SEPARATOR))) do |answer|
          values = answer.split(SEPARATOR)
          values if values.length == owed && values.all? { |v| options.any? { |o| o[:value] == v } }
        end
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
          held    = draft.work[:classes][key][:skills]
          options = skill_options(key, held)
          title   = "#{LU.label(key)}: #{count} new Skill#{'s' unless count == 1}"
          was = old_skills(key, options, count)
          picked  = skill_pick(title, count, options, **skill_class(key), **suggest(was.join(WizardAsking::SEPARATOR)))
          [key, picked.map { |o| o[:set] ? o[:value] + text("Which #{o[:label]}?") : o[:value] }]
        end
      end
      refuse(draft.train(trained))
      trained.each { |key, list| @summary << "#{LU.label(key)} trains #{list.map { |s| LU.label(s) }.join(', ')}" }
      trained
    end

    # A "many" question whose answer may name a Set Skill's instance
    # (lore_history) in place of the Set Skill (lore_) it offers.
    def skill_pick(title, count, options, **extra)
      ask(title, 'many', count, options, skills: true, **extra) do |answer|
        values = answer.split(SEPARATOR)
        picked = values.map { |v| options.find { |o| o[:value] == v } || instance_option(options, v) }
        picked if values.length == count && values.uniq.length == count && !picked.include?(nil)
      end
    end

    def instance_option(options, value)
      set = options.find { |o| o[:set] && value.start_with?(o[:value]) && value.length > o[:value].length } or return nil
      return nil unless value.delete_prefix(set[:value]).match?(/\A[a-z0-9]+(?:_[a-z0-9]+)*\z/) && value.length <= NAME_LENGTH

      { value: value, label: LU.label(value) }
    end

    # Every Skill the Class Entry does not train, by how fast the Class
    # advances it. A Set Skill is always open: it is trained once per instance.
    # Those it trains now come first, checked, when it picks its Skills anew.
    def skill_options(class_key, held, selected: [])
      catalog = CharacterCreation.skill_catalog
      label = ->(key) { catalog.dig(key, :label) || LU.label(key) }
      groups = CharacterCreation.skill_groups(class_key)
      rate = ->(key) { (groups.find { |_, keys| keys.include?(key) || keys.include?(fam(key)) } || ['unaligned']).first.to_s }
      kept = selected.map { |key| { value: key, label: label.(key), group: 'Trained now', selected: true, rate: rate.(key) } }
      kept + groups.flat_map do |rt, keys|
        (keys - held - selected).map do |key|
          { value: key, label: label.(key), group: rt.to_s.capitalize, rate: rt.to_s, set: key.end_with?('_') || nil }.compact
        end
      end
    end

    def fam(key) = Proficiencies.skills.keys.map(&:to_s).find { |k| k.end_with?('_') && key.to_s.start_with?(k) } || key.to_s

    # Versatile Performance: the Perform that stands in, then a swap for each
    # Skill the entry trains that it covers.
    def performance_step(draft)
      return [nil, []] unless draft.performance_owed?

      stage 'Versatile Performance'
      perform, relearn = step do
        catalog = CharacterCreation.skill_catalog
        label = ->(key) { catalog.dig(key, :label) || LU.label(key) }
        was = Array(old_entry(draft.key)&.dig(:choices, 'versatile_performance')).first
        perform = one('Versatile Performance', draft.performance_options.map do |p|
          covers = Array(Proficiencies::Config.substitution_map[p]).map { |k| label.(k) }.join(', ')
          { value: p, label: "#{label.(p)} (#{covers})" }
        end, **suggest(was && "perform_#{was.to_s.delete_prefix('perform_')}"))[:value]
        held  = draft.work[:classes][draft.key][:skills]
        count = held.length
        options = skill_options(draft.key, [], selected: held)
        stage 'Choose Skills'
        picked = skill_pick("#{LU.label(draft.key)}: #{count} Skills", count, options, **skill_class(draft.key),
                            dropped: draft.covered(perform), **suggest(old_skills(draft.key, options, count).join(SEPARATOR)))
        [perform, picked.map { |o| o[:set] ? o[:value] + text("Which #{o[:label]}?") : o[:value] }]
      end
      held = draft.work[:classes][draft.key][:skills].dup
      refuse(draft.choose_performance(perform, relearn))
      @summary << "Versatile Performance: #{LU.label(perform.delete_prefix('perform_'))}"
      dropped = held - relearn
      @summary << "#{LU.label(draft.key)} trains #{(relearn - held).map { |s| LU.label(s) }.join(', ')} in place of " \
                  "#{dropped.map { |s| LU.label(s) }.join(', ')}" unless dropped.empty?
      [perform, relearn]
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
        series = many("#{count} spell series", count, draft.series_options(domains).map { |s| { value: s, label: s, tier: CharacterCreation.series_tier(s) }.compact }, **spell_extra(draft),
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
          options = pool.select { |s| s[:tier] == tier }.map { |s| { value: s[:key], label: s[:label], tier: s[:tier], series: s[:series] } }
          was = old_spells(draft.key).filter_map { |n| options.find { |o| norm(o[:value]) == n }&.dig(:value) }
          many("#{count} Tier #{tier} spell#{'s' unless count == 1}", count, options, **spell_extra(draft),
               **tiered_later(draft.selection, draft.work[:classes][draft.key][:level]),
               **suggest(was.first(count).join(SEPARATOR))).map { |o| o[:value] }
        end
      end
      refuse(draft.choose_spells(spells))
      @summary << "Spells: #{spells.join(', ')}"
      spells
    end

    # Every version the level can buy, on one screen: the answer lists the
    # picks (a version, or one in place of a lower version), bought lowest Tier
    # first; an empty answer buys nothing.
    def purchase_step(draft)
      offer = draft.purchase_offer
      return [] if offer.nil? || offer[:learn].empty?

      stage 'Buy Spells'
      points = draft.buying['mode'].to_s == 'spontaneous' ? 'Spell Point' : 'Arcane Study Point'
      options = offer[:learn].map do |e|
        { value: [e[:name], e[:replaces]].compact.join(REPLACES), label: e[:name], tier: e[:tier], cost: e[:cost],
          series: e[:series], replaces: e[:replaces], required: e[:required] }.compact
      end
      title = "#{offer[:free]} #{points}#{'s' unless offer[:free] == 1}"
      buys = step do
        picked = ask(title, 'buy', 0, options, points: offer[:free], **spell_extra(draft), **later(offer),
                     lower_first: draft.buying['mode'].to_s != 'spontaneous', **suggest(old_buys(draft.key, options))) do |answer|
          values = answer.split(SEPARATOR)
          found = values.map { |v| options.find { |o| o[:value] == v } }
          found unless found.include?(nil) || values.uniq.length != values.length
        end
        refuse_unbought(options, picked)
        picked.sort_by { |o| o[:tier] }.map { |o| { learn: o[:label], replace: o[:replaces] } }
      end
      buys.each { |b| refuse(draft.buy(b[:learn], b[:replace])) }
      bought = buys.map { |b| b[:replace] ? "#{b[:learn]} in place of #{b[:replace]}" : b[:learn] }
      @summary << "Buys #{bought.join(', ')}" unless buys.empty?
      buys
    end

    # Each attribute before the level, what the new Tier adds, and what the
    # picks so far on this Tier-Up add: { key:, label:, was:, tier:, chosen: }.
    # What a second pick of one attribute on the same Tier-Up adds.
    def repeat_gain(held, tier)
      once  = Creatures::Config.chosen_bonuses(held + [:str], tier)[:str]
      twice = Creatures::Config.chosen_bonuses(held + %i[str str], tier)[:str]
      twice - once
    end

    def attribute_rows(draft, before, now)
      was = Creatures::Accessor.new(@rec)
      raised = Creatures::Accessor.new(draft.work)
      # `was` leaves out every Tier bonus; `tier` is the whole Tier bonus after the level, `chosen` the picks before it.
      tiers = Creatures::Config.tier_minimum_inherent_bonus
      Creatures::Config.attribute_keys.map do |a|
        base = was.unmodified_attribute_value(a) - (tiers[was.tier] || 0) - before[a]
        { key: a.to_s, label: attribute_name(a), was: base, tier: tiers[raised.tier] || 0, chosen: now[a] }
      end
    end

    # ---- a rebuilt character's old picks ----

    def suggest(value) = value.to_s.empty? ? {} : { suggested: value.to_s }

    # A tiered_count Class's spells of the Tiers it knows none of yet, each
    # with the class level its first one opens at.
    def tiered_later(sel, level)
      rows = sel['by_level'] || {}
      tiers = Array(sel['tiers']).map(&:to_i)
      opens = tiers.each_with_index.to_h do |t, i|
        at = rows.keys.map(&:to_i).sort.find { |l| Array(rows[l.to_s] || rows[l])[i].to_i.positive? }
        [t, at]
      end
      list = Creatures::Advancement.spell_pool(sel['filter']).filter_map do |s|
        at = opens[s[:tier]]
        { value: s[:key], label: s[:label], tier: s[:tier], series: s[:series], unlock_level: at } if at && at > level.to_i
      end
      list.empty? ? {} : { later: list }
    end

    # The versions the Class learns at a later level, shown greyed on the
    # spell screen with the level each opens at; never an answer.
    def later(offer)
      list = Array(offer[:later]).map do |e|
        { value: e[:name], label: e[:name], tier: e[:tier], cost: e[:cost], series: e[:series], unlock_level: e[:unlock_level] }.compact
      end
      list.empty? ? {} : { later: list }
    end

    # A second spell list the level opens (a new Mystic Theurge's arcane
    # spells): bought whole, as a Prepared Caster's first spells are. { list => names }.
    def list_step(draft)
      draft.lists_owed.to_h do |list, sel, choice|
        stage 'Buy Spells'
        entry = draft.work[:classes][draft.key]
        acc = Creatures::Accessor.new(draft.work)
        offer = Creatures::SpellPoints.study_offer(sel, [], level: entry[:level], tier: acc.tier, int: acc.attribute_value(:int),
                                                   char_level: acc.total_level)
        old = @old && @old[:classes].values.flat_map { |e| Array((e[:choices] || {})[choice]) }
        names = list_buy(list, sel, offer, suggested: Array(old).join(SEPARATOR))
        refuse(draft.fill_list(list, names))
        @summary << "#{LU.label(list)}: #{names.join(', ')}"
        [list, names]
      end
    end

    # One "buy" question for a whole list: { free:, learn: } from study_offer.
    def list_buy(list, sel, offer, suggested: '')
      options = offer[:learn].map { |e| { value: e[:name], label: e[:name], tier: e[:tier], cost: e[:cost], series: e[:series], required: e[:required] }.compact }
      arcane = Creatures::SpellPoints.lower_versions_needed?(sel)
      points = arcane ? 'Arcane Study Point' : 'Spell Point'
      class_key = Creatures::Advancement.class_of(list)
      step do
        picked = ask("#{offer[:free]} #{points}#{'s' unless offer[:free] == 1}", 'buy', 0, options,
                     points: offer[:free], spells: true, **skill_class(class_key), lower_first: arcane, **later(offer),
                     **suggest(with_lower_versions(options.select { |o| suggested.split(SEPARATOR).map { |n| norm(n) }.include?(norm(o[:value])) }
                                      .map { |o| o[:value] }.join(SEPARATOR), options, arcane))) do |answer|
          values = answer.split(SEPARATOR)
          found = values.map { |v| options.find { |o| o[:value] == v } }
          found unless found.include?(nil) || values.uniq.length != values.length
        end
        refuse_unbought(options, picked)
        picked.sort_by { |o| [o[:tier], o[:label]] }.map { |o| o[:label] }
      end
    end

    # A required version (`required: true`) left out of the picks.
    def refuse_unbought(options, picked)
      left = options.select { |o| o[:required] } - picked
      refuse("#{left.map { |o| o[:label] }.join(', ')} #{left.one? ? 'is' : 'are'} required.") unless left.empty?
    end

    # Arcane Study: a version held without its lower ones (picked under older
    # rules) comes with them, even past the points; the player then drops
    # some before the screen can be confirmed.
    def with_lower_versions(held, options, arcane)
      return held unless arcane

      picks = held.split(SEPARATOR).filter_map { |v| options.find { |o| o[:value] == v } }
      lower = options.select do |o|
        o[:series] && picks.any? { |p| p[:series] == o[:series] && o[:tier].to_i < p[:tier].to_i }
      end
      (picks + lower).uniq.sort_by { |o| [o[:tier].to_i, o[:label]] }.map { |o| o[:value] }.join(SEPARATOR)
    end

    # What the spell screen needs for "(Unlocked Cleric Level 4)": the Class and the level being taken.
    def spell_extra(draft)
      { spells: true, **skill_class(draft.key), class_level: (draft.work[:classes][draft.key.to_s] || {})[:level] }.compact
    end

    def base(key) = (Creatures::Advancement.classes[key.to_s] || {})['parent_class'] || key.to_s

    # The Skills or spell screen's Class, and its Archetype once it has one: the
    # app recommends that Archetype's Skills, else every Archetype's by name,
    # and names a spell's Skill when it is not the Archetype's casting Skill.
    def skill_class(key) = { class_key: base(key), archetype: (key.to_s unless base(key) == key.to_s) }.compact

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

    # The versions it had that it can buy now, each once.
    def old_buys(key, options)
      return nil unless @old
      had = old_spells(key)
      hits = options.select do |o|
        learn, replace = o[:value].split(REPLACES, 2)
        had.include?(norm(learn)) && (replace.nil? || !had.include?(norm(replace)))
      end
      hits.uniq { |o| o[:label] }.map { |o| o[:value] }.join(SEPARATOR)
    end

    def norm(name) = name.to_s.downcase.gsub(/[^a-z0-9]+/, '_')

    def attribute_name(key) = ClassList::ATTR_NAMES[key.to_s] || key.to_s.capitalize
  end
end
