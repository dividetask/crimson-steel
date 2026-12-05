require_relative 'creatures'
require_relative 'character_creation'
require_relative 'class_list'
require_relative 'creature_sheet'

# The questions a level-up asks, one at a time
# (docs/common/ui/creatures_level_up_stub.md). The answers so far decide the
# next question, so neither the page nor the phone holds a rule of its own.
module LevelUpWizard
  # Between the values of a "many" answer, and between a purchase and the
  # version it replaces. No option value holds either.
  SEPARATOR = ';'.freeze
  REPLACES  = '|'.freeze
  NONE = 'none'.freeze # no Archetype yet; nothing (more) to buy
  NAME_LENGTH = 40     # of a Set Skill's instance, as typed

  module_function

  # Where these answers lead:
  #   { answers: [those that stand], summary: [what the level is so far],
  #     question: { title:, kind: 'one' | 'many' | 'text', count:, options: [{ value:, label:, group: }] },
  #     error: why the next answer did not stand }
  # or, once nothing is left to ask, `ready: { class_key:, picks: }` — the
  # arguments of Creatures.level_up — in place of the question.
  def walk(record, answers)
    out = Walk.new(record, answers).run
    return out unless out[:error] && !out[:question]

    # A step refused as a whole: ask its first question again.
    Walk.new(record, out[:answers]).run.merge(error: out[:error])
  end

  # Take the level the answers add up to. Returns nil, or why not.
  def apply(creature_id, answers)
    rec = Creatures::Dataset.get(creature_id) or raise ArgumentError, "no Creature with id #{creature_id}"
    out = walk(rec, answers)
    return out[:error] || 'The level still has a question to answer.' unless out[:ready]

    Creatures.level_up(creature_id, out[:ready][:class_key], **out[:ready][:picks])
  end

  class Walk
    LU = Creatures::LevelUp

    def initialize(record, answers)
      @rec     = record
      @given   = Array(answers).map(&:to_s)
      @taken   = []
      @summary = []
    end

    def run
      catch(:stop) { steps }.merge(answers: @taken, summary: @summary)
    end

    private

    def steps
      chosen = one('Which Class gains the level?', class_options)
      draft  = LU::Draft.new(@rec, chosen[:value])
      @summary << chosen[:label]

      archetype = archetype_step(draft)
      brings(draft)
      attributes = attribute_step(draft)
      skills = skill_step(draft)
      deity, domains, series = deity_step(draft)
      spells = spell_step(draft)
      buys = purchase_step(draft)

      { ready: { class_key: chosen[:value],
                 picks: { archetype: archetype, tier_picks: attributes, skills: skills, deity: deity,
                          domains: domains, spells: series || spells, purchases: buys } } }
    end

    def class_options
      own = Creatures::Accessor.new(@rec).leveling_classes.map do |key, entry|
        { value: key.to_s, label: "#{LU.label(key)} #{entry[:level]} → #{entry[:level] + 1}" }
      end
      own + LU.new_class_keys(@rec).map { |key| { value: key, label: "#{LU.label(key)} 1", group: 'A new Class' } }
    end

    def archetype_step(draft)
      choice = draft.archetypes or return nil
      options = choice[:keys].map { |key| { value: key, label: LU.label(key) } }
      options.unshift(value: NONE, label: 'No Archetype yet') unless choice[:required]
      picked = step { one("#{LU.label(draft.key)} Archetype", options) }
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

      bonus   = Creatures::Config.per_tier_inherent_chosen_bonus_amount
      options = Creatures::Config.attribute_keys.map { |a| { value: a.to_s, label: attribute_name(a) } }
      picks = step do
        (1..owed).map { |i| one("Attribute +#{bonus}#{" (#{i} of #{owed})" if owed > 1}", options)[:value] }
      end
      refuse(draft.raise_attributes(picks))
      @summary << "Attributes: #{picks.tally.map { |a, n| "#{attribute_name(a)} +#{bonus * n}" }.join(', ')}"
      picks
    end

    def skill_step(draft)
      owed = draft.skills_owed
      return {} if owed.empty?

      trained = step do
        owed.to_h do |key, count|
          options = skill_options(key, draft.work[:classes][key][:skills])
          picked  = many("#{LU.label(key)}: #{count} new Skill#{'s' unless count == 1}", count, options)
          [key, picked.map { |o| o[:set] ? o[:value] + text("Which #{o[:label]}?") : o[:value] }]
        end
      end
      refuse(draft.train(trained))
      trained.each { |key, list| @summary << "#{LU.label(key)} trains #{list.map { |s| LU.label(s) }.join(', ')}" }
      trained
    end

    # Every Skill the Class Entry does not train, by how fast the Class
    # advances it. A Set Skill is always open: it is trained once per instance.
    def skill_options(class_key, held)
      catalog = CharacterCreation.skill_catalog
      CharacterCreation.skill_groups(class_key).flat_map do |rate, keys|
        (keys - held).map do |key|
          { value: key, label: catalog.dig(key, :label) || LU.label(key), group: rate.to_s.capitalize,
            set: key.end_with?('_') || nil }.compact
        end
      end
    end

    def deity_step(draft)
      return [nil, [], nil] unless draft.deity_owed?

      deity, domains, series = step do
        deity   = one('Deity', draft.deity_options.map { |d| { value: d, label: d } })[:value]
        favored = Creatures::Deities.deity_domains(deity)
        count   = draft.domain_count(deity)
        open    = draft.domain_options(deity).partition { |d| favored.include?(d) }.flatten
        domains = many("#{count} domain#{'s' unless count == 1}", count, open.map do |d|
          { value: d, label: d, group: favored.include?(d) ? "Favored by #{deity}" : 'Other domains' }
        end).map { |o| o[:value] }
        count  = draft.series_count(domains)
        series = many("#{count} spell series", count,
                      draft.series_options(domains).map { |s| { value: s, label: s } }).map { |o| o[:value] }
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
      spells = step do
        owed.flat_map do |tier, count|
          options = pool.select { |s| s[:tier] == tier }.map { |s| { value: s[:key], label: s[:label] } }
          many("#{count} Tier #{tier} spell#{'s' unless count == 1}", count, options).map { |o| o[:value] }
        end
      end
      refuse(draft.choose_spells(spells))
      @summary << "Spells: #{spells.join(', ')}"
      spells
    end

    def purchase_step(draft)
      buys = []
      while (shop = draft.purchases) && !shop[:learn].empty?
        options = shop[:learn].map do |e|
          { value: [e[:name], e[:replaces]].compact.join(REPLACES), group: "Tier #{e[:tier]}",
            label: "#{e[:name]}#{", in place of #{e[:replaces]}" if e[:replaces]} (#{e[:cost]})" }
        end
        options.unshift(value: NONE, label: buys.empty? ? 'Buy nothing' : 'Buy nothing more')
        points = draft.buying['mode'].to_s == 'points' ? 'Spell Point' : 'Arcane Study Point'
        left = "#{shop[:free]} #{points}#{'s' unless shop[:free] == 1} left"
        picked = step { one("Buy a spell — #{left}", options) }
        break if picked[:value] == NONE

        learn, replace = picked[:value].split(REPLACES, 2)
        refuse(draft.buy(learn, replace))
        buys << { learn: learn, replace: replace }
      end
      bought = buys.map { |b| b[:replace] ? "#{b[:learn]} in place of #{b[:replace]}" : b[:learn] }
      @summary << "Buys #{bought.join(', ')}" unless buys.empty?
      buys
    end

    # --- Asking ---------------------------------------------------------------

    # The answers a step takes are dropped together when the rules refuse it.
    def step
      @mark = @taken.length
      yield
    end

    def refuse(reason)
      return unless reason

      @taken = @taken.first(@mark)
      throw :stop, { error: reason }
    end

    def one(title, options)
      ask(title, 'one', 1, options) { |answer| options.find { |o| o[:value] == answer } }
    end

    def many(title, count, options)
      ask(title, 'many', count, options) do |answer|
        values = answer.split(SEPARATOR)
        picked = values.map { |v| options.find { |o| o[:value] == v } }
        picked if values.length == count && values.uniq.length == count && !picked.include?(nil)
      end
    end

    # A Set Skill's instance, in key form (perform_ + dance).
    def text(title)
      ask(title, 'text', 1, []) do |answer|
        slug = answer.downcase.strip.gsub(/[^a-z0-9]+/, '_').gsub(/\A_+|_+\z/, '')
        slug unless slug.empty? || answer.length > NAME_LENGTH
      end
    end

    def ask(title, kind, count, options)
      question = { title: title, kind: kind, count: count, options: options }
      throw :stop, { question: question } if @given.empty?

      answer = @given.shift
      result = yield(answer)
      if result.nil?
        wanted = { 'one' => 'Choose one of these.', 'many' => "Choose #{count}.", 'text' => 'Give it a name.' }
        throw :stop, { question: question, error: wanted[kind] }
      end
      @taken << answer
      result
    end

    def attribute_name(key) = ClassList::ATTR_NAMES[key.to_s] || key.to_s.capitalize
  end
end
