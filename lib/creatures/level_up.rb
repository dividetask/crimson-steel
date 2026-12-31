require_relative 'config'
require_relative 'advancement'
require_relative 'spell_points'
require_relative 'deities'
require_relative 'formula'

module Creatures
  # One Class Level gained (creatures_design.md → Level Up): what the level
  # would bring, and the change itself.
  module LevelUp
    module_function

    # What a level in each of the Creature's leveling Classes would bring now
    # (see `block`).
    def options(rec)
      Accessor.new(rec).leveling_classes.keys.map { |key| block(rec, key) }
    end

    # What one more level in the Class — or the first, in a Class the Creature
    # could add — would bring:
    #   { class_key:, level:, new_class:, tier:, new_tier:, tier_by_level:, gains: [ability names],
    #     tier_picks:, archetypes: nil | { required:, keys: [...] },
    #     purchases: nil | { free:, learn: [...] } }
    # `tier_by_level` is the Tier the level would reach were none set by hand
    # (nil without a Tier Override). `gains` and `purchases` are the Class's
    # own: an Archetype taken with the level changes both.
    def block(rec, class_key)
      draft = Draft.new(rec, class_key)
      key   = draft.key
      now   = Accessor.new(rec)
      after = Accessor.new(draft.work)
      { class_key: key, level: now.level_for_class(key), new_class: !rec[:classes].key?(key),
        tier: now.tier, new_tier: after.tier,
        tier_by_level: (Accessor.new(draft.work.merge(tier: nil)).tier if rec[:tier]),
        gains: after.granted_abilities.map { |g| g[:name] } - now.granted_abilities.map { |g| g[:name] },
        tier_picks: draft.attributes_owed, archetypes: draft.archetypes, purchases: draft.purchases }
    end

    # Raise the Class by one level — or take the first level in a Class the
    # Creature could add — with the picks the level asks for. `purchases` is a
    # list of { learn:, replace: } (Study Spells), bought in order; `skills`
    # maps each Class Entry's key after the level to the Skills it trains.
    # Returns nil once applied, or the reason it was refused — the record is
    # then left as it was.
    def apply(rec, class_key, tier_picks: [], purchases: [], archetype: nil, skills: {},
              deity: nil, domains: [], spells: [], performance: nil, relearn: [], extra_spells: {})
      draft = Draft.new(rec, class_key)
      return "#{rec[:name]} cannot take a level in #{label(class_key)}." unless draft.open?

      reason = draft.take_archetype(archetype) || draft.raise_attributes(tier_picks) || draft.train(skills) ||
               draft.choose_performance(performance, relearn) ||
               draft.choose_deity(deity, domains, spells) || draft.choose_spells(draft.deity_chosen? ? [] : spells)
      return reason if reason

      Array(purchases).reject { |p| p[:learn].to_s.strip.empty? }.each do |p|
        reason = draft.buy(p[:learn], p[:replace]) and return reason
      end
      (extra_spells || {}).each { |list, names| reason = draft.fill_list(list, names) and return reason }
      draft.commit!
      nil
    end

    # Classes the Creature could take its first level in: not an Archetype, not
    # one it has, not the Parent Class of an Archetype it has — and an NPC
    # Class only for a Creature that is not a Player Character.
    def new_class_keys(rec)
      held    = rec[:classes].keys.map(&:to_s)
      parents = held.filter_map { |k| (Advancement.classes[k] || {})['parent_class'] }
      pc      = Array(rec[:tags]).map(&:to_s).include?('player_character')
      Advancement.classes.reject do |key, cls|
        cls['parent_class'] || held.include?(key) || parents.include?(key) || (pc && cls['npc_class'])
      end.keys
    end

    # The Archetypes a Class Entry may take: those of its Class, once it has
    # the Archetype Level. One must be taken when the Class offers enough.
    def archetypes(rec, key)
      keys = Advancement.classes.select { |_, cls| cls['parent_class'].to_s == key.to_s }.keys
      return nil if keys.empty? || rec[:classes][key.to_s][:level] < Config.archetype_level
      { required: keys.length >= Config.archetype_required_count, keys: keys }
    end

    # Chosen bonuses the Tier grants that the Creature's list does not hold yet.
    def tier_picks_owed(rec, tier)
      counts = Config.tier_inherent_chosen_bonus_count
      [(0..tier).sum { |t| counts[t].to_i } - rec[:tier_attribute_advancement].length, 0].max
    end

    # Skills a Class Entry is expected to train, by its Class and the
    # Creature's Effective Intelligence.
    def skill_budget(accessor, class_key, formula = Config.skill_pick_formula)
      cls = Advancement.look_up_class(class_key) || {}
      [Formula.eval(formula, int: accessor.unmodified_attribute_value(:int),
                             bonus_skills: Integer(cls['bonus_skills'] || 0)), 0].max
    end

    # A Skill a Class Entry can list: a catalog Skill, or an instance of a Set
    # Skill (perform_dance) — never the bare Set Skill.
    def skill?(key)
      key = key.to_s
      return false unless key.match?(/\A[a-z0-9]+(?:_[a-z0-9]+)*\z/)
      catalog = Proficiencies.skills
      catalog.key?(key) || catalog.keys.any? { |k| k.end_with?('_') && key.start_with?(k) }
    end

    def points_selection(key)
      sel = (Advancement.look_up_class(key) || {})['spell_selection']
      sel if sel.is_a?(Hash) && sel['mode'].to_s == 'spontaneous'
    end

    # A copy of the record with one more level in the Class (its first, in a
    # Class the Creature does not have).
    def raised(rec, key)
      copy = Marshal.load(Marshal.dump(rec))
      entry = (copy[:classes][key.to_s] ||= { level: 0, skills: [], choices: {}, borrowed: false })
      entry[:level] += 1
      copy
    end

    # "Mystic Theurge", and a second spell list as "Mystic Theurge (Arcane)".
    def label(key)
      cls, list = key.to_s.split('@', 2)
      name = cls.split('_').map(&:capitalize).join(' ')
      list ? "#{name} (#{list.capitalize})" : name
    end

    # A level being put together on a copy of the record, one step at a time
    # and in this order: Archetype, chosen bonuses, Skills, deity, spells,
    # purchases. Each step checks its picks and returns nil, or the reason
    # they are refused. `commit!` writes the level into the record.
    class Draft
      attr_reader :key, :work

      def initialize(rec, class_key)
        @rec  = rec
        @was  = class_key.to_s
        @key  = @was
        @work = LevelUp.raised(rec, @was)
        @deity_chosen = false
        # A Prepared Caster buys with the level only while it holds no spell.
        @first_spells = Array(@work[:classes][@was][:choices]['spellcasting']).empty?
      end

      # Whether the Creature can take this level at all.
      def open?
        entry = @rec[:classes][@was]
        entry ? !entry[:borrowed] : LevelUp.new_class_keys(@rec).include?(@was)
      end

      def archetypes = @key == @was ? LevelUp.archetypes(@work, @key) : nil

      def take_archetype(name)
        arch   = name.to_s.strip
        choice = archetypes
        if arch.empty?
          return choice && choice[:required] ? "Choose an Archetype for #{LevelUp.label(@key)}." : nil
        end
        return "#{LevelUp.label(arch)} cannot be taken with this level." unless choice && choice[:keys].include?(arch)

        # The Class Entry keeps its place, level, Skills and choices under the Archetype's key.
        @work[:classes] = @work[:classes].to_h { |k, entry| [k == @key ? arch : k, entry] }
        @key = arch
        nil
      end

      def attributes_owed = LevelUp.tier_picks_owed(@rec, Accessor.new(@work).tier)

      def raise_attributes(picks)
        picks = clean(picks)
        owed  = attributes_owed
        unknown = picks.find { |a| !Config.attribute_keys.include?(a.to_sym) }
        return "Unknown attribute #{unknown}." if unknown
        unless picks.length == owed
          return owed.zero? ? 'No attribute bonus is owed.' : "Choose #{owed} attribute#{'s' unless owed == 1} to raise."
        end

        @work[:tier_attribute_advancement] += picks.map(&:to_sym)
        nil
      end

      # Skills each Class Entry trains with the level, by its key after the
      # level: a new Class those of the Multiclass Skill Pick Formula, any
      # other the rise in its Skill Pick Budget.
      def skills_owed
        before = Accessor.new(@rec)
        after  = Accessor.new(@work)
        after.leveling_classes.keys.each_with_object({}) do |k, owed|
          was = k == @key ? @was : k
          n = if @rec[:classes].key?(was)
                LevelUp.skill_budget(after, k) - LevelUp.skill_budget(before, was)
              else
                LevelUp.skill_budget(after, k, Config.multiclass_skill_pick_formula)
              end
          owed[k] = n if n.positive?
        end
      end

      # New Skills by entry: only a new Class, or a budget the level raises
      # (author, 2026-12-16: an Archetype no longer picks them anew).
      def skill_counts = skills_owed

      def train(skills)
        owed  = skill_counts
        given = (skills || {}).to_h { |k, list| [k.to_s, clean(list)] }.reject { |_, list| list.empty? }
        extra = given.keys - owed.keys
        return "#{LevelUp.label(extra.first)} trains no new Skill with this level." unless extra.empty?

        owed.each do |k, count|
          list = given[k] || []
          return "Choose #{count} Skill#{'s' unless count == 1} for #{LevelUp.label(k)} to train." unless list.length == count

          held = @work[:classes][k][:skills]
          unknown = list.find { |s| !LevelUp.skill?(s) }
          return "Unknown Skill #{unknown}." if unknown
          twice = list.find { |s| held.include?(s) || list.count(s) > 1 }
          return "#{LevelUp.label(k)} trains #{LevelUp.label(twice)} already." if twice

          @work[:classes][k][:skills] = held + list
        end
        nil
      end

      # Versatile Performance gained with the level: the Perform that stands
      # in, and the entry picks its Skills anew, as many as it trains
      # (author, 2026-12-16; the Skills the Perform covers are no longer needed).
      def performance_owed?
        ability = Proficiencies::Config.substitution_ability.to_s
        gained = Accessor.new(@work).granted_abilities.map { |g| g[:name].to_s } -
                 Accessor.new(@rec).granted_abilities.map { |g| g[:name].to_s }
        gained.include?(ability) && !performance_options.empty?
      end

      # The Performs the Creature trains that stand in for a Skill.
      def performance_options
        trained = @work[:classes].values.flat_map { |e| e[:skills] }.uniq
        Proficiencies::Config.substitution_map.keys.map(&:to_s) & trained
      end

      # The Skills the entry trains that the Perform covers.
      def covered(perform)
        Array(Proficiencies::Config.substitution_map[perform]).map(&:to_s) & @work[:classes][@key][:skills]
      end

      # `relearn`: the entry's whole Skill list anew; empty keeps it.
      def choose_performance(perform, relearn)
        perform = perform.to_s.strip
        relearn = clean(relearn)
        unless performance_owed?
          return perform.empty? && relearn.empty? ? nil : "#{LevelUp.label(@key)} chooses no Perform with this level."
        end
        return 'Choose the Perform for Versatile Performance.' unless performance_options.include?(perform)

        entry = @work[:classes][@key]
        unless relearn.empty?
          count = entry[:skills].length
          return "Choose #{count} Skills for #{LevelUp.label(@key)} to train." unless relearn.length == count
          unknown = relearn.find { |s| !LevelUp.skill?(s) }
          return "Unknown Skill #{unknown}." if unknown
          twice = relearn.find { |s| relearn.count(s) > 1 }
          return "#{LevelUp.label(@key)} trains #{LevelUp.label(twice)} already." if twice

          entry[:skills] = relearn
        end
        entry[:choices] = entry[:choices].merge('versatile_performance' => [perform.delete_prefix('perform_')])
        nil
      end

      def selection = (Advancement.look_up_class(@key) || {})['spell_selection'] || {}

      # A Class that picks a deity, domains and spell series, and has none yet.
      def deity_owed?
        return false unless selection['mode'].to_s == 'divine'
        choices = @work[:classes][@key][:choices]
        %w[deity domain domains spellcasting].all? { |c| Array(choices[c]).join.empty? }
      end

      def deity_chosen? = @deity_chosen

      def deity_options = Deities.deities.keys.select { |d| Deities.selectable?(d) }

      # Every domain but the deity's anathema.
      def domain_options(deity) = Deities.domains.keys - Array((Deities.deities[deity.to_s] || {})['anathema'])
      def domain_count(deity) = [Integer(selection['domains'] || 2), domain_options(deity).length].min
      def series_options(domains) = Deities.candidate_series(nil, domains)
      def series_count(domains) = [Integer(selection['series_picks'] || 8), series_options(domains).length].min

      def choose_deity(deity, domains, series)
        deity   = deity.to_s.strip
        domains = clean(domains)
        series  = clean(series)
        unless deity_owed?
          return deity.empty? && domains.empty? ? nil : "#{LevelUp.label(@key)} chooses no deity with this level."
        end
        return 'Choose a deity.' unless deity_options.include?(deity)

        need = domain_count(deity)
        unless domains.length == need && domains.uniq.length == need && (domains - domain_options(deity)).empty?
          return "Choose #{need} domain#{'s' unless need == 1} open to #{deity}."
        end

        need = series_count(domains)
        unless series.length == need && series.uniq.length == need && (series - series_options(domains)).empty?
          return "Choose #{need} spell series."
        end

        entry = @work[:classes][@key]
        entry[:choices] = entry[:choices].merge('deity' => deity, 'domains' => domains, 'spellcasting' => series)
        @deity_chosen = true
        nil
      end

      # Spells a Class that learns a number of each Tier (tiered_count) is
      # short of at its new level: { tier => count }.
      def spells_owed
        sel = selection
        return {} unless sel['mode'].to_s == 'tiered_count'

        entry = @work[:classes][@key]
        rows  = sel['by_level'] || {}
        row   = Array(rows[entry[:level].to_s] || rows[entry[:level]])
        held  = Array(entry[:choices]['spellcasting']).map { |s| norm(s) }
        pool  = Advancement.spell_pool(sel['filter'])
        Array(sel['tiers']).each_with_index.each_with_object({}) do |(tier, i), owed|
          n = row[i].to_i - pool.count { |s| s[:tier] == tier.to_i && held.include?(norm(s[:key])) }
          owed[tier.to_i] = n if n.positive?
        end
      end

      # The spells such a Class picks from that it does not hold: [{ key:, label:, tier:, series: }].
      def spell_options
        held = Array(@work[:classes][@key][:choices]['spellcasting']).map { |s| norm(s) }
        Advancement.spell_pool(selection['filter']).reject { |s| held.include?(norm(s[:key])) }
      end

      def choose_spells(names)
        names = clean(names)
        owed  = spells_owed
        return (names.empty? ? nil : "#{LevelUp.label(@key)} picks no spell with this level.") if owed.empty?

        pool   = spell_options
        picked = names.map { |n| pool.find { |s| norm(s[:key]) == norm(n) } }
        return "#{LevelUp.label(@key)} cannot learn #{names[picked.index(nil)]}." if picked.include?(nil)
        return 'A spell can be picked once.' unless picked.uniq.length == picked.length
        owed.each do |tier, count|
          next if picked.count { |s| s[:tier] == tier } == count
          return "Choose #{count} Tier #{tier} spell#{'s' unless count == 1}."
        end
        return 'Choose only spells of the Tiers owed.' unless picked.all? { |s| owed.key?(s[:tier]) }

        entry = @work[:classes][@key]
        entry[:choices] = entry[:choices].merge('spellcasting' => Array(entry[:choices]['spellcasting']) + picked.map { |s| s[:key] })
        nil
      end

      # The points selection the level buys with: a Spontaneous Caster's, or a
      # Prepared Caster's while its Class Entry holds no spell.
      def buying
        sel = selection
        return nil unless SpellPoints.mode?(sel)
        sel if sel['mode'].to_s == 'spontaneous' || @first_spells
      end

      # The points left at the new level and what they buy, or nil for a Class
      # that buys nothing with the level.
      def purchases
        sel = buying or return nil
        entry = @work[:classes][@key]
        after = Accessor.new(@work)
        SpellPoints.study_options(sel, entry[:choices]['spellcasting'], level: entry[:level], tier: after.tier,
                                  int: after.attribute_value(:int)).slice(:free, :learn)
      end

      # Everything the level could buy, for one screen: SpellPoints.study_offer.
      def purchase_offer
        sel = buying or return nil
        entry = @work[:classes][@key]
        after = Accessor.new(@work)
        SpellPoints.study_offer(sel, entry[:choices]['spellcasting'], level: entry[:level], tier: after.tier,
                                int: after.attribute_value(:int), char_level: after.total_level)
      end

      def buy(learn, replace = nil)
        sel = buying or return "#{LevelUp.label(@key)} buys no spell versions when it levels up."
        entry = @work[:classes][@key]
        after = Accessor.new(@work)
        spells, reason = SpellPoints.study(sel, entry[:choices]['spellcasting'], level: entry[:level], tier: after.tier,
                                           int: after.attribute_value(:int), learn: learn, replace: replace)
        return reason if reason

        entry[:choices] = entry[:choices].merge('spellcasting' => spells)
        nil
      end

      # A second spell list the Class Entry keeps and holds nothing in yet
      # (a new Mystic Theurge's arcane spells): [list key, selection, choices key].
      def lists_owed
        entry = @work[:classes][@key]
        Advancement.spell_lists(@key).drop(1).select do |_, sel, choice|
          SpellPoints.mode?(sel) && Array(entry[:choices][choice]).empty? &&
            SpellPoints.budget(sel, level: entry[:level], int: Accessor.new(@work).attribute_value(:int)).positive?
        end
      end

      # The whole of such a list, bought at once with its points.
      def fill_list(list, names)
        _, sel, choice = lists_owed.find { |k, _, _| k == list.to_s } || Advancement.spell_list(list)
        return "#{LevelUp.label(@key)} keeps no such spell list." unless sel && SpellPoints.mode?(sel)

        entry = @work[:classes][@key]
        after = Accessor.new(@work)
        names = clean(names)
        chk = SpellPoints.check(sel, names, level: entry[:level], tier: after.tier)
        budget = SpellPoints.budget(sel, level: entry[:level], int: after.attribute_value(:int))
        return "Those cost #{chk[:spent]} points; #{budget} are there." if chk[:spent] > budget
        return "Learn #{chk[:missing].join(', ')} first." unless chk[:missing].empty?
        bad = chk[:not_allowed] + chk[:over_tier]
        return "#{LevelUp.label(@key)} cannot learn #{bad.join(', ')}." unless bad.empty?

        entry[:choices] = entry[:choices].merge(choice => names)
        nil
      end

      def commit!
        @rec[:classes] = @work[:classes]
        @rec[:tier_attribute_advancement] = @work[:tier_attribute_advancement]
      end

      private

      def clean(list) = Array(list).map { |s| s.to_s.strip }.reject(&:empty?)
      def norm(name) = name.to_s.downcase.gsub(/[^a-z0-9]+/, '_')
    end
  end
end
