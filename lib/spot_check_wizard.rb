require_relative 'creatures'
require_relative 'feats'
require_relative 'feat_wizard'
require_relative 'level_up_wizard'
require_relative 'character_creation'

# A Spot Check's questions (docs/project/spot_check.md): one aspect of a
# Player Character picked again, its current picks suggested. Skills: one
# Skills screen per Class. Feats: each Feat Slot in turn. Spells: each Class
# that picks its spells, its whole list on one screen (a Cleric's deity and
# domains first). Nothing is kept until the aspect is confirmed.
module SpotCheckWizard
  SEPARATOR = WizardAsking::SEPARATOR
  SP = Creatures::SpellPoints
  LU = Creatures::LevelUp

  module_function

  # { answers:, summary:, question:, error:, work: }, with `ready: true` once
  # nothing is left to ask. `work` is the record as the answers leave it.
  def walk(record, aspect, answers)
    return feats_walk(record, answers) if aspect.to_s == 'feats'

    out = Walk.new(record, aspect.to_s, answers).run
    return out unless out[:error] && !out[:question]

    # A step refused as a whole: ask its first question again.
    Walk.new(record, aspect.to_s, out[:answers]).run.merge(error: out[:error])
  end

  # The walk for the phone: its question marked `last` when answering it with
  # the pick shown first (the one held, else the first offered) ends the walk,
  # and once nothing is left to ask, the `changes` the answers make.
  def view(record, aspect, answers)
    out = walk(record, aspect, answers)
    if (q = out[:question])
      probe = q[:suggested] || Array(q[:options]).first&.dig(:value) || ''
      out[:question] = q.merge(last: !!walk(record, aspect, out[:answers] + [probe.to_s])[:ready])
    elsif out[:ready]
      out[:changes] = changes(record, aspect, out[:work])
    end
    out
  end

  # What confirming would change, a line each: "Cleric — Added: Stealth; Removed: Appraisal".
  def changes(record, aspect, work)
    case aspect.to_s
    when 'skills'
      record[:classes].keys.filter_map do |key|
        diff(LU.label(key), Array(record[:classes][key][:skills]).map { |k| LU.label(k) },
             Array(work[:classes][key][:skills]).map { |k| LU.label(k) })
      end
    when 'feats'
      [diff('Feats', feat_names(record), feat_names(work))].compact
    when 'archetype'
      (work[:classes].keys - record[:classes].keys).flat_map do |key|
        was = (Creatures::Advancement.classes[key.to_s] || {})['parent_class']
        lists = Creatures::Advancement.spell_lists(key).drop(1).filter_map do |list, _, choice|
          names = Array(work[:classes][key][:choices][choice])
          "#{LU.label(list)} spells: #{names.join(', ')}" unless names.empty?
        end
        ["#{LU.label(was)} → #{LU.label(key)}"] + lists
      end
    else
      record[:classes].keys.flat_map do |key|
        was = record[:classes][key][:choices] || {}
        now = work[:classes][key][:choices] || {}
        lines = []
        lines << "Deity: #{was['deity']} → #{now['deity']}" if now['deity'] && was['deity'] != now['deity']
        was_doms = Array(was['domains']) + Array(was['domain'])
        lines << diff("#{LU.label(key)} domains", was_doms, Array(now['domains'])) if now.key?('domains')
        lines << diff("#{LU.label(key)} spells", Array(was['spellcasting']), Array(now['spellcasting']))
        lines.compact
      end
    end
  end

  def feat_names(rec)
    Array(rec[:feats]).map { |f| [f[:name], *Array(f[:choice])].then { |n, *c| c.empty? ? n.to_s : "#{n} (#{c.join(', ')})" } }
  end

  # "Label — Added: …; Removed: …", or nil when nothing changed.
  def diff(label, was, now)
    added = multiset_minus(now, was).sort
    removed = multiset_minus(was, now).sort
    return nil if added.empty? && removed.empty?

    parts = []
    parts << "Added: #{added.join(', ')}" unless added.empty?
    parts << "Removed: #{removed.join(', ')}" unless removed.empty?
    "#{label} — #{parts.join('; ')}"
  end

  def multiset_minus(a, b)
    left = b.dup
    a.reject { |x| (i = left.index(x)) && left.delete_at(i) }
  end

  # Keep what the answers add up to and clear the aspect's flag. Nil, or why not.
  def apply(creature_id, aspect, answers)
    rec = Creatures::Dataset.get(creature_id) or raise ArgumentError, "no Creature with id #{creature_id}"
    out = walk(rec, aspect, answers)
    return out[:error] || 'The Spot Check still has a question to answer.' unless out[:ready]

    key = aspect.to_s == 'feats' ? :feats : :classes
    rec[key] = out[:work][key]
    Creatures::Dataset.persist_source!(rec[:source]) if rec[:source]
    SpotChecks.finish(creature_id, aspect) unless aspect.to_s == 'archetype'
    nil
  end

  # The Class Entries that pick their spells and have some to pick now.
  def spell_classes(record)
    acc = Creatures::Accessor.new(record)
    record[:classes].keys.select do |key|
      sel = selection(key)
      case sel['mode'].to_s
      when 'spontaneous', 'prepared' then SP.budget(sel, level: record[:classes][key][:level], int: acc.attribute_value(:int)).positive?
      when 'divine' then true
      when 'tiered_count' then tier_caps(sel, record[:classes][key][:level]).values.sum.positive?
      else false
      end
    end
  end

  # Character creation config → Optional Skill: a free Craft / Game /
  # Profession pick on top of the Skill Pick Budget.
  def optional_count = Integer((CharacterCreation.config['Optional Skill'] || {})['count'] || 0)

  def optional_skill?(key)
    Array((CharacterCreation.config['Optional Skill'] || {})['families']).any? { |f| key.to_s.start_with?(f.to_s) && key.to_s.length > f.to_s.length }
  end

  def selection(key) = (Creatures::Advancement.look_up_class(key) || {})['spell_selection'] || {}

  # { tier => spells of that Tier } a tiered_count Class knows at its level.
  def tier_caps(sel, level)
    rows = sel['by_level'] || {}
    row = Array(rows[level.to_s] || rows[level.to_i])
    Array(sel['tiers']).each_with_index.to_h { |t, i| [t.to_i, row[i].to_i] }
  end

  # Each Feat Slot in turn, on a copy without its Slots' Feats; the Feat it
  # held is suggested.
  def feats_walk(record, answers)
    work  = Marshal.load(Marshal.dump(record))
    work[:feats] = Array(work[:feats]).reject { |f| Feats.grant?(f[:grant].to_s.split('@').first) }
    given = Array(answers).map(&:to_s)
    taken = []
    summary = []
    loop do
      out = FeatWizard.walk(work, given, old: record)
      break unless out[:question] || out[:ready]

      taken += out[:answers]
      summary.concat(out[:summary])
      return { answers: taken, summary: summary, question: out[:question], error: out[:error], work: work } unless out[:ready]

      given = given.drop(out[:answers].length)
      reason = Creatures.add_feat(work, **out[:ready])
      return { answers: taken, summary: summary, question: nil, error: reason, work: work } if reason
    end
    { answers: taken, summary: summary, question: nil, error: nil, work: work, ready: true }
  end

  class Walk < LevelUpWizard::Walk
    def initialize(record, aspect, answers)
      super(record, answers)
      @aspect = aspect
      @work = Marshal.load(Marshal.dump(record))
    end

    def run
      catch(:stop) { send(:"#{@aspect}_steps"); { ready: true } }.merge(answers: @taken, summary: @summary, work: @work)
    end

    private

    # One Skills screen per Class, as many Skills as the rules give it (its
    # Skill Pick Budget, as on a level up) — not as many as it holds, so a
    # Class holding too many or too few is put right. The first Class (the one
    # the character was made with) also keeps its free Optional Skill (a Craft,
    # Game or Profession) while it holds one. A borrowed Class Entry trains
    # none of its own.
    def skills_steps
      stage 'Confirm Skills'
      acc = Creatures::Accessor.new(@work)
      first = @work[:classes].keys.find { |k| !@work[:classes][k][:borrowed] }
      @work[:classes].each do |key, entry|
        next if entry[:borrowed]

        budget = LU.skill_budget(acc, key)
        free = key == first ? [entry[:skills].count { |s| SpotCheckWizard.optional_skill?(s) }, SpotCheckWizard.optional_count].min : 0
        count = budget + free
        next if count.zero?

        held = entry[:skills].first(count)
        picked = step do
          options = skill_options(key, [], selected: held)
          chosen = skill_pick("#{LU.label(key)}: #{count} Skill#{'s' unless count == 1}", count, options,
                              **skill_class(key), **suggest(held.join(SEPARATOR)))
          chosen.map { |o| o[:set] ? o[:value] + text("Which #{o[:label]}?") : o[:value] }
        end
        refuse("#{LU.label(key)} cannot train #{picked.find { |s| !LU.skill?(s) }}.") unless picked.all? { |s| LU.skill?(s) }
        refuse('A Skill can be trained once.') unless picked.uniq.length == picked.length
        if free.positive? && picked.count { |s| !SpotCheckWizard.optional_skill?(s) } > budget
          refuse("#{LU.label(key)} trains #{budget} Skill#{'s' unless budget == 1} plus one Craft, Game or Profession.")
        end
        entry[:skills] = picked
        @summary << "#{LU.label(key)} trains #{picked.map { |s| LU.label(s) }.join(', ')}"
      end
    end

    def spells_steps
      stage 'Confirm Spells'
      SpotCheckWizard.spell_classes(@work).each do |key|
        sel = SpotCheckWizard.selection(key)
        case sel['mode'].to_s
        when 'spontaneous', 'prepared' then bought_spells(key, sel)
        when 'divine' then domain_spells(key)
        when 'tiered_count' then tiered_spells(key, sel)
        end
        second_lists(key, rebuy: true)
      end
    end

    # The Archetype each Class past the Archetype Level takes, as on its level
    # up; a Mystic Theurge then buys its arcane spells.
    def archetype_steps
      stage 'Choose Archetype'
      SpotChecks.archetypes_owed(@work).each do |key|
        choice = LU.archetypes(@work, key) or next
        options = choice[:keys].map { |k| { value: k, label: LU.label(k) } }
        picked = step { one("#{LU.label(key)} Archetype", options) }
        arch = picked[:value]
        @work[:classes] = @work[:classes].to_h { |k, entry| [k.to_s == key ? arch : k, entry] }
        @summary << "Archetype: #{picked[:label]}"
        second_lists(arch, rebuy: false)
      end
    end

    # A Class Entry's second spell lists (a Mystic Theurge's arcane spells),
    # each bought whole; `rebuy` asks again for one already held.
    def second_lists(key, rebuy:)
      entry = @work[:classes][key]
      acc = Creatures::Accessor.new(@work)
      Creatures::Advancement.spell_lists(key).drop(1).each do |list, sel, choice|
        next unless SP.mode?(sel)
        held = Array(entry[:choices][choice])
        next unless rebuy || held.empty?

        offer = SP.study_offer(sel, [], level: entry[:level], tier: acc.tier, int: acc.attribute_value(:int),
                               char_level: acc.total_level)
        next unless offer[:free].positive?

        stage(rebuy ? 'Confirm Spells' : 'Buy Spells')
        names = list_buy(list, sel, offer, suggested: held.join(SEPARATOR))
        chk = SP.check(sel, names, level: entry[:level], tier: acc.tier)
        refuse("Those cost #{chk[:spent]} points; #{offer[:free]} are there.") if chk[:spent] > offer[:free]
        refuse("Learn #{chk[:missing].join(', ')} first.") unless chk[:missing].empty?
        entry[:choices] = entry[:choices].merge(choice => names)
        @summary << "#{LU.label(list)}: #{names.join(', ')}"
      end
    end

    # The whole list bought anew with every point the level gives.
    def bought_spells(key, sel)
      entry = @work[:classes][key]
      acc = Creatures::Accessor.new(@work)
      level = entry[:level]
      tier = acc.tier
      int = acc.attribute_value(:int)
      offer = SP.study_offer(sel, [], level: level, tier: tier, int: int, char_level: acc.total_level)
      options = offer[:learn].map { |e| { value: e[:name], label: e[:name], tier: e[:tier], cost: e[:cost], series: e[:series], required: e[:required] }.compact }
      arcane = SP.lower_versions_needed?(sel)
      points = arcane ? 'Arcane Study Point' : 'Spell Point'
      names = step do
        picked = ask("#{offer[:free]} #{points}#{'s' unless offer[:free] == 1}", 'buy', 0, options,
                     points: offer[:free], **spell_extra_for(key), **later(offer), lower_first: arcane,
                     **suggest(with_lower_versions(held_values(entry, options), options, arcane))) do |answer|
          values = answer.split(SEPARATOR)
          found = values.map { |v| options.find { |o| o[:value] == v } }
          found unless found.include?(nil) || values.uniq.length != values.length
        end
        refuse_unbought(options, picked)
        picked.sort_by { |o| [o[:tier], o[:label]] }.map { |o| o[:label] }
      end
      chk = SP.check(sel, names, level: level, tier: tier)
      refuse("Those cost #{chk[:spent]} points; #{offer[:free]} are there.") if chk[:spent] > offer[:free]
      refuse("Learn #{chk[:missing].join(', ')} first.") unless chk[:missing].empty?
      refuse("#{LU.label(key)} cannot learn #{(chk[:not_allowed] + chk[:over_tier]).join(', ')}.") unless (chk[:not_allowed] + chk[:over_tier]).empty?
      entry[:choices] = entry[:choices].merge('spellcasting' => names)
      @summary << "#{LU.label(key)}: #{names.join(', ')}"
    end

    # A Cleric: the deity and its domains on one screen, then the spell series.
    def domain_spells(key)
      entry = @work[:classes][key]
      draft = LU::Draft.new(@rec, key)
      choices = entry[:choices]
      blob = CharacterCreation.spell_selection_blob(Creatures::Advancement.look_up_class(key) || {})
      was = ([choices['deity']] + Array(choices['domains']) + Array(choices['domain'])).compact.map(&:to_s).reject(&:empty?)
      deity, domains, series = step do
        deity, domains = ask('Deity and Domains', 'deity', blob[:max_domains], [], deity_sel: blob,
                             **suggest(was.join(SEPARATOR))) do |answer|
          d, *doms = answer.split(SEPARATOR)
          need = d && draft.domain_count(d)
          ok = draft.deity_options.include?(d) && doms.length == need && doms.uniq.length == need &&
               (doms - draft.domain_options(d)).empty?
          [d, doms] if ok
        end
        count = draft.series_count(domains)
        offered = draft.series_options(domains)
        held = Array(choices['spellcasting']) & offered
        series = many("#{count} spell series", count, offered.map { |s| { value: s, label: s } },
                      **spell_extra_for(key), **suggest(held.join(SEPARATOR))).map { |o| o[:value] }
        [deity, domains, series]
      end
      entry[:choices] = entry[:choices].except('domain').merge('deity' => deity, 'domains' => domains, 'spellcasting' => series)
      @summary << "Deity: #{deity} · Domains: #{domains.join(', ')}" << "Spell series: #{series.join(', ')}"
    end

    # A Class that knows a number of each Tier: all of them on one screen.
    def tiered_spells(key, sel)
      entry = @work[:classes][key]
      caps = SpotCheckWizard.tier_caps(sel, entry[:level]).select { |_, n| n.positive? }
      pool = Creatures::Advancement.spell_pool(sel['filter']).select { |s| caps.key?(s[:tier]) }
      options = pool.map { |s| { value: s[:key], label: s[:label], tier: s[:tier], series: s[:series] } }
      total = caps.values.sum
      title = caps.map { |t, n| "#{n} Tier #{t}" }.join(', ') + ' spells'
      names = step do
        many(title, total, options, **spell_extra_for(key), **tiered_later(sel, entry[:level]),
             **suggest(held_values(entry, options))).map { |o| o[:value] }
      end
      caps.each do |t, n|
        got = names.count { |v| options.find { |o| o[:value] == v }[:tier] == t }
        refuse("Choose #{n} Tier #{t} spell#{'s' unless n == 1}.") unless got == n
      end
      entry[:choices] = entry[:choices].merge('spellcasting' => names)
      @summary << "#{LU.label(key)}: #{names.join(', ')}"
    end

    def spell_extra_for(key) = { spells: true, **skill_class(key), class_level: @work[:classes][key][:level] }

    # The options the entry holds now, by name.
    def held_values(entry, options)
      had = Array(entry[:choices]['spellcasting']).map { |n| norm(n) }
      options.select { |o| had.include?(norm(o[:value])) }.map { |o| o[:value] }.uniq.join(SEPARATOR)
    end
  end
end
