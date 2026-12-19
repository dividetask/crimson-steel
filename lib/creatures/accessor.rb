require_relative 'config'
require_relative 'advancement'
require_relative 'races'
require_relative 'deities'
require_relative 'formula'
require_relative 'dataset'
require_relative '../proficiencies/ranks'
require_relative '../feats'

module Creatures
  # Read-only accessor over a single Creature Record. Reads fresh
  # from the underlying record each call (no snapshotting).
  class Accessor
    SPELLCASTING_ABILITIES = %w[
      bardic_spellcasting arcane_spellcasting druidic_spellcasting
      arcane_study combat_trickery domain
    ].freeze

    GRANTED_CACHE_LIMIT = 2_000

    class << self
      # Started again whenever a rules file it was read from is loaded again.
      def granted_cache
        sources = [Creatures::Races.data, Creatures::Advancement.data, Creatures::Deities.data, Abilities.catalog]
        cache = @granted_cache
        unless cache && cache[:sources].each_with_index.all? { |src, i| src.equal?(sources[i]) }
          cache = @granted_cache = { sources: sources, entries: {} }
        end
        cache[:entries]
      end

      def deep_freeze(value)
        case value
        when Hash  then value.each { |k, v| deep_freeze(k); deep_freeze(v) }
        when Array then value.each { |v| deep_freeze(v) }
        end
        value.freeze
      end
    end

    def initialize(record)
      @record = record
    end

    # ---- identity ----
    def id        ; @record[:id]     ; end
    def name      ; @record[:name]   ; end
    def player    ; @record[:player] ; end
    def group     ; @record[:group]  ; end
    def tags      ; @record[:tags]   ; end
    def race      ; @record[:race]   ; end
    def record    ; @record          ; end
    def loot_table      ; @record[:loot_table]      ; end
    def equipment_table ; @record[:equipment_table] ; end

    def creature_token
      (@record[:metadata] || {})['creature_token']
    end

    # The sheet's picture; the map token is creature_token.
    def portrait
      (@record[:metadata] || {})['portrait']
    end

    # ---- attributes ----
    def base_attribute_value(attr)
      @record[:attributes][attr.to_sym]
    end

    def attribute_value(attr)
      effective_attributes[attr.to_sym]
    end

    def effective_attributes
      @effective ||= compute_effective_attributes
    end

    # Effective Attributes before Ability Damage: the scores Conditions'
    # attribute-at-zero and death checks compare the damage against.
    def undamaged_attributes
      @undamaged ||= compute_effective_attributes(damaged: false)
    end

    # Ability Damage per attribute, all Severities summed.
    def ability_damage
      st = defined?(::Conditions) && (::Conditions.store.instance_for(id)&.state rescue nil)
      return {} unless st
      %i[major moderate minor].each_with_object(Hash.new(0)) do |sev, h|
        st.ability_damage_at(sev).each { |k, n| h[k.to_sym] += n.to_i }
      end
    end

    # The attribute as the record alone gives it (creatures_design.md →
    # Effective Attribute Computation): no Aggregated Modifier, no Condition.
    def unmodified_attribute_value(attr)
      attr = attr.to_sym
      attr = attribute_substitution.fetch(attr, attr)
      [@record[:attributes][attr].to_i + racial_adjustment(attr) + inherent_bonus(attr) + Feats.attribute_bonus(self, attr), Creatures::Config.minimum_attribute_score].max
    end

    # attribute => the attribute the Race uses in its place (undead: con => cha).
    # A substituted attribute has no score of its own (creatures_design.md →
    # Attribute substitution).
    def attribute_substitution
      @attribute_substitution ||= (Creatures::Races.look_up(@record[:race]) || {})[:attribute_substitution] || {}
    end

    # The attributes the Creature has a score of its own in, for Conditions'
    # attribute-at-zero and death checks.
    def scored_attributes
      undamaged_attributes.reject { |a, _| attribute_substitution.key?(a) }
    end

    def attribute_breakdown(attr)
      attr = attr.to_sym
      if (src = attribute_substitution[attr])
        parts = attribute_breakdown(src)
        parts[0] = parts[0].merge(label: "base (#{src})")
        return parts
      end
      parts = [{ label: 'base', amount: @record[:attributes][attr].to_i }]
      racial = racial_adjustment(attr)
      parts << { label: 'racial', amount: racial } unless racial.zero?
      inherent = inherent_bonus(attr)
      parts << { label: 'inherent', amount: inherent } unless inherent.zero?
      feat = Feats.attribute_bonus(self, attr)
      parts << { label: 'feat', amount: feat } unless feat.zero?
      attribute_modifier_tokens(attr).each do |tok|
        parts << { label: tok[:type], amount: tok[:amount] }
      end
      parts
    end

    # ---- tier ----
    def tier
      return @record[:tier] if @record[:tier]
      compute_tier
    end

    def total_level
      leveling_classes.values.sum { |e| e[:level] }
    end

    def leveling_classes
      @record[:classes].reject { |_k, e| e[:borrowed] }
    end

    def class_summary
      @record[:classes].map { |k, e| [k, e[:level]] }
    end

    def level_for_class(class_key)
      entry = @record[:classes][class_key.to_s]
      entry ? entry[:level] : 0
    end

    def tier_attribute_advancement
      @record[:tier_attribute_advancement]
    end

    def speed
      race = Creatures::Races.look_up(@record[:race])
      base = race && race[:speed]
      base ||= Creatures::Config.default_base_speed

      bonus = stacked_modifiers('speed', active_effects: true)
      condition_adjusted(:speed, [Feats.speed(self, base) + bonus, 0].max)
    end

    def max_hit_points
      hit_points_breakdown[:total]
    end

    # The parts behind max_hit_points, for showing the math: the Tier's HP
    # Formula, the values it read, and the hp_bonus Modifiers.
    def hit_points_breakdown
      formulas = Creatures::Advancement.data['HP Formula'] || []
      t = tier
      raise "Tier #{t} beyond HP Formula range" if t >= formulas.length
      base = Creatures::Formula.eval(formulas[t], hp_formula_vars)
      modifiers = stacked_modifiers('hp_bonus')
      { tier: t, formula: formulas[t], vars: hp_formula_vars, base: base,
        modifiers: modifiers, total: base + modifiers }
    end

    def max_mana
      mana_breakdown[:total]
    end

    # The parts behind max_mana: the Tier's Mana Base Formula, each leveling
    # Class's mana_per_level × Class Level, and the mana_bonus Modifiers.
    def mana_breakdown
      formulas = Creatures::Advancement.data['Mana Base Formula'] || []
      t = tier
      raise "Tier #{t} beyond Mana Base Formula range" if t >= formulas.length
      base = Creatures::Formula.eval(formulas[t], mana_formula_vars)
      classes = leveling_classes.map do |key, entry|
        cls = Creatures::Advancement.look_up_class(key) || {}
        per_level = Integer(cls['mana_per_level'] || 0)
        { class_key: key, level: entry[:level], per_level: per_level, amount: per_level * entry[:level] }
      end
      modifiers = stacked_modifiers('mana_bonus')
      total = base + classes.sum { |c| c[:amount] } + modifiers
      follow_mana_max(t, formulas, total)
      { tier: t, formula: formulas[t], vars: mana_formula_vars, base: base, classes: classes,
        modifiers: modifiers, total: total }
    end

    # Intelligence damage lowers Mana Max; Conditions keeps Current Mana
    # across that (Instance#follow_mana_max).
    def follow_mana_max(tier, formulas, total)
      return unless defined?(::Conditions) && ::Conditions.store.state?(id)
      ea = undamaged_attributes
      vars = mana_formula_vars.merge(ea.slice(:str, :dex, :con, :int, :wis, :cha))
      lost = [Creatures::Formula.eval(formulas[tier], vars) - Creatures::Formula.eval(formulas[tier], mana_formula_vars), 0].max
      ::Conditions.store.instance_for(id).follow_mana_max(mana_max: total, lost: lost)
    rescue StandardError
      nil
    end

    def trained_skills
      (@record[:classes].values.flat_map { |e| Array(e[:skills]).map(&:to_s) } + Feats.trained_skills(self)).uniq
    end

    def skill_modifiers(key)
      return [] unless defined?(::CreatureModifiers)
      ::CreatureModifiers.skill_modifiers(self, key)
    rescue StandardError
      []
    end

    def ranks_for(key)
      rank_sources(key).sum { |s| s[:ranks] }
    end

    # Each leveling Class's part in ranks_for(key) (Ranks Computation):
    # `category` is the Proficiency Category the Class gives the key, `rate`
    # the one it advances at — nil for a Skill the Class Entry has not
    # trained, which gets no ranks.
    def rank_sources(key)
      key = key.to_s
      always = key == 'martial' || key.end_with?('_save')
      best = multidisciplinary?(key) ? fastest_category(key) : nil
      leveling_classes.map do |class_key, entry|
        category = best || proficiency_category(class_key, key)
        rate = always || trained?(class_key, key) ? category : nil
        { class_key: class_key, level: entry[:level], category: category, rate: rate,
          ranks: Proficiencies::Ranks.apply_rate(entry[:level], rate || :_none) }
      end
    end

    def granted_abilities(source: nil)
      list = rules_granted_abilities.map(&:dup)
      seen = list.to_h { |g| [g[:name], true] }
      # What the Feats it holds grant (feats_design.md → Spells from Feats).
      Feats.granted_abilities(self).each do |g|
        next if seen[g[:name]]
        list << { name: g[:name], source: g[:source] }
        seen[g[:name]] = true
      end

      filter_by_source(list, source)
    end

    # What the Race and the Classes grant. The same for every Creature with
    # this Race, Tier and Class Entries, and asked for dozens of times a page,
    # so each is worked out once (docs/project/server_performance.md →
    # Creature values).
    def rules_granted_abilities
      key = granted_key or return derive_rules_granted_abilities
      cache = Accessor.granted_cache
      cache[key] || remember_granted(cache, key)
    end

    # nil for a record the key cannot be read from: the list is then worked
    # out as before, with whatever error that raises.
    def granted_key
      classes = @record[:classes]
      [@record[:race], tier, classes.keys, classes]
    rescue StandardError
      nil
    end

    # The record may change later, or right now on another request's thread:
    # the key kept is a copy made before the record is read, and nothing is
    # kept from a record that changed meanwhile. The list is shared: frozen.
    def remember_granted(cache, key)
      kept = begin
        Accessor.deep_freeze(Marshal.load(Marshal.dump(key)))
      rescue TypeError
        return derive_rules_granted_abilities
      end
      list = Accessor.deep_freeze(Marshal.load(Marshal.dump(derive_rules_granted_abilities)))
      if kept == granted_key
        cache.clear if cache.size >= GRANTED_CACHE_LIMIT
        cache[kept] = list
      end
      list
    end

    def derive_rules_granted_abilities
      list = []
      seen = {}
      push = lambda do |name, src|
        next if seen[name]
        list << { name: name, source: src }
        seen[name] = true
      end

      # Race chain abilities filtered by min_level <= Tier.
      race = Creatures::Races.look_up(@record[:race])
      (race && race[:abilities] || []).each do |ab|
        next unless ab[:min_level] <= tier
        push.call(ab[:name], 'race')
      end

      # Class progression + granted_spells + choices (deity/domain + spellcasting).
      @record[:classes].each do |key, entry|
        cls = Creatures::Advancement.look_up_class(key)
        next unless cls

        progression = cls['ability_progression'] || {}
        progression.keys.sort_by(&:to_i).each do |level_key|
          next if Integer(level_key) > entry[:level]
          Array(progression[level_key]).each { |name| push.call(name, "class:#{key}") }
        end

        Array(cls['granted_spells']).each { |name| push.call(name, "class:#{key}") }
        listed_spells(cls['spell_selection'], entry[:level]).each { |name| push.call(name, "class:#{key}") }

        deity = entry[:choices]['deity']
        chosen_domains = Array(entry[:choices]['domains'])
        chosen_domains = [entry[:choices]['domain']].compact if chosen_domains.empty?
        god_domains = deity ? Creatures::Deities.deity_domains(deity) : []
        chosen_domains.each do |dom|
          if god_domains.include?(dom)
            cd = Creatures::Deities.domain_channel_divinity(dom)
            push.call(cd, "class:#{key}") if cd
          end
        end
        if deity && entry[:level] >= Creatures::Config.deity_channel_divinity_level
          dcd = Creatures::Deities.deity_channel_divinity(deity)
          push.call(dcd, "class:#{key}") if dcd
        end

        # A second list (a Mystic Theurge's arcane spells), cast with its own Skill.
        Creatures::Advancement.spell_lists(key).drop(1).each do |list, _, choice|
          Array(entry[:choices][choice]).each { |name| push.call(name, "class:#{list}") if known_spell?(name) }
        end

        casting_picks = Array(entry[:choices]['spellcasting'])
        next if casting_picks.empty?
        granted_so_far = progression.select { |lvl, _| Integer(lvl) <= entry[:level] }
                                   .values.flatten
        next unless granted_so_far.any? { |a| SPELLCASTING_ABILITIES.include?(a) }
        series_picks = (cls['spell_selection'] || {})['mode'] == 'divine'
        casting_picks.each do |name|
          if series_picks && Creatures::Deities.candidate_series?(name)
            series_versions(name).each { |v| push.call(v, "class:#{key}") }
          elsif known_spell?(name)
            push.call(name, "class:#{key}")
          end
        end
      end

      list
    end
    private :rules_granted_abilities, :granted_key, :remember_granted, :derive_rules_granted_abilities

    # The Feats the Creature holds: [{ name:, grant:, choice: }].
    def feats = Array(@record[:feats])

    # The Competency penalty of Armor worn without proficiency, or 0.
    def armor_penalty = EquipmentTraining.armor_penalty(self)

    # Budget and spend for each Class buying spell versions with points
    # (Arcane Study, or the Sorcerer's and Bard's Spell Points):
    # [{ class_key:, mode:, budget:, spent:, missing:, not_allowed:, over_tier:, max_tier: }].
    def spell_points
      point_lists.map do |key, entry, sel, choice|
        chk = Creatures::SpellPoints.check(sel, entry[:choices][choice], level: entry[:level], tier: tier)
        { class_key: key, mode: sel['mode'].to_s,
          budget: Creatures::SpellPoints.budget(sel, level: entry[:level], int: attribute_value(:int)),
          spent: chk[:spent], missing: chk[:missing], not_allowed: chk[:not_allowed], over_tier: chk[:over_tier],
          max_tier: Creatures::SpellPoints.max_tier(sel, level: entry[:level], tier: tier) }
      end
    end

    # What each such Class may change about its picks now (creatures_design.md
    # → Study Spells): [{ class_key:, mode:, free:, forget: [...], learn: [...] }].
    def spell_study
      point_lists.map do |key, entry, sel, choice|
        opts = Creatures::SpellPoints.study_options(sel, entry[:choices][choice],
                                                    level: entry[:level], tier: tier, int: attribute_value(:int))
        opts.merge(class_key: key, mode: sel['mode'].to_s)
      end
    end

    # Each spell list bought with points: [list key, Class Entry, selection, choices key].
    # A second list's key names it (`mystic_theurge@arcane`).
    def point_lists
      @record[:classes].flat_map do |key, entry|
        Creatures::Advancement.spell_lists(key).filter_map do |list, sel, choice|
          [list, entry, sel, choice] if Creatures::SpellPoints.mode?(sel)
        end
      end
    end

    # What one more level in each leveling Class would bring
    # (creatures_design.md → Level Up).
    def level_up_options
      Creatures::LevelUp.options(@record)
    end

    # A picked Cleric series is known at every Tier up to the Creature's.
    # A spell a Class Entry lists is granted only while the catalog has it: a
    # name it no longer has is ignored, never read as another spell.
    def known_spell?(name)
      require_relative '../creature_sheet' unless defined?(CreatureSheet)
      !CreatureSheet.spell_info(name.to_s).nil?
    end

    # An `auto` selection's `spells` list (the Beguiler): every version of each
    # listed spell up to the Tier the Class allows (creatures_advancement.yaml).
    def listed_spells(sel, level)
      return [] unless sel.is_a?(Hash) && sel['mode'].to_s == 'auto' && level.to_i >= (sel['starts_at_level'] || 1).to_i

      cap = Creatures::SpellPoints.max_tier(sel, level: level, tier: tier)
      Array(sel['spells']).map(&:to_s).select { |s| Abilities.catalog.ability?(s) }.flat_map do |s|
        count = Array(Abilities.catalog.ability(s)['tier']).size
        Array.new(count) { |i| Abilities.lookup(s, axis_index: i) }.select { |v| v && v['tier'].to_i <= cap }.map { |v| v['name'] }
      end
    end

    def series_versions(series)
      count = Abilities.catalog.ability(series)['tier'].size
      Array.new(count) { |i| Abilities.lookup(series, axis_index: i) }
           .select { |v| v && v['tier'].to_i <= tier }
           .map { |v| v['name'] }
    end

    def filter_by_source(list, source)
      return list unless source
      case source.to_s
      when 'race'  then list.select { |g| g[:source] == 'race' }
      when 'class' then list.select { |g| g[:source].start_with?('class:') }
      else              list.select { |g| g[:source] == source }
      end
    end

    def has_ability(name)
      granted_abilities.any? { |g| g[:name] == name }
    end

    def ability_choices(name)
      (@record[:classes] || {}).values.flat_map { |entry| Array((entry[:choices] || {})[name.to_s]) }
                               .map(&:to_s).reject(&:empty?)
    end

    def level_for_ability(name)
      g = granted_abilities.find { |x| x[:name] == name }
      return 0 unless g
      if g[:source] == 'race' || g[:source].start_with?('feat:')
        tier
      elsif g[:source].start_with?('class:')
        class_key = Creatures::Advancement.class_of(g[:source].sub(/\Aclass:/, ''))
        level_for_class(class_key)
      else
        0
      end
    end

    # ---- aggregated modifiers ----
    # What the Creature's always-on Granted Abilities add (creatures_design.md
    # → Get Aggregated Modifiers). A Spell or other activated Ability adds
    # nothing here: its Modifiers come with the Effect its use lays.
    def aggregated_modifiers(target: nil)
      return [] unless defined?(::CreatureModifiers)
      ::CreatureModifiers.ability_modifier_entries(self).filter_map do |name, m|
        next if target && m['target'].to_s != target.to_s
        amount = ::CreatureModifiers.eval_amount(m['add'], self, name)
        next unless amount.is_a?(Integer) && !amount.zero?
        { target: m['target'].to_s, type: m['type'].to_s, descriptors: Array(m['descriptors']).map(&:to_s),
          amount: amount, source: name }
      end
    end

    # The unconditional Aggregated Modifiers on +target+, stacked per Bonus
    # Type (creatures_design.md → Aggregated Modifier Application to Speed).
    # +active_effects+: with what the Creature's Active Effects add to it (a
    # cast Expeditious Retreat), stacked together with them.
    def stacked_modifiers(target, active_effects: false)
      pairs = aggregated_modifiers(target: target).select { |m| m[:descriptors].empty? }
                                                  .map { |m| [m[:type], m[:amount]] }
      pairs += ::CreatureModifiers.condition_attribute_pairs(self, target) if active_effects && defined?(::CreatureModifiers)
      pairs.empty? ? 0 : ::DiceResolution.net_modifier(pairs)
    end

    private

    def compute_tier
      lists = Creatures::Advancement.breakpoints
      matching = @record[:tags].select { |t| lists.key?(t) }
      total = total_level
      if matching.any?
        matching.map { |t| tier_for_breakpoints(lists[t], total) }.max
      else
        # No tag matched — cautious fallback: minimum Tier across every list.
        lists.values.map { |bp| tier_for_breakpoints(bp, total) }.min || 0
      end
    end

    def tier_for_breakpoints(breakpoints, total_level)
      best = 0
      breakpoints.each_with_index do |bp, i|
        best = i if bp <= total_level
      end
      best
    end

    def compute_effective_attributes(damaged: true)
      base = @record[:attributes]
      damage = damaged ? ability_damage : {}
      keys = Creatures::Config.attribute_keys
      modifiers = attribute_modifiers(keys)
      out = keys.each_with_object({}) do |a, h|
        raw = base[a] + racial_adjustment(a) + inherent_bonus(a) + Feats.attribute_bonus(self, a) + modifiers[a]
        # Every Effective Attribute floors at 1 — racial penalties (notably
        # beasts' -8 Int) never drop a score below 1 — before Ability Damage
        # and Conditions' fatigue / unconscious adjustments (which may take
        # it to 0).
        h[a] = condition_adjusted(a, [[raw, Creatures::Config.minimum_attribute_score].max - damage.fetch(a, 0).to_i, 0].max)
      end
      attribute_substitution.each { |from, to| out[from] = out[to] }
      out
    end

    def condition_adjusted(target, value)
      return value unless defined?(::Conditions) && ::Conditions.respond_to?(:adjust_value)
      ::Conditions.adjust_value(id, target, value)
    end

    def racial_adjustment(attr)
      race = Creatures::Races.look_up(@record[:race])
      racial = race ? race[:attribute_adjustments] : nil
      (racial && racial[attr.to_sym]) || 0
    end

    def inherent_bonus(attr)
      per_tier = Creatures::Config.tier_minimum_inherent_bonus[tier] || 0
      per_tier + chosen_inherent_bonuses[attr.to_sym]
    end

    def chosen_inherent_bonuses
      @chosen_inherent_bonuses ||=
        Creatures::Config.chosen_bonuses(@record[:tier_attribute_advancement], tier)
    end

    # attribute key => its Aggregated Modifier, the Creature's equipment and
    # abilities read once for all of them.
    def attribute_modifiers(keys)
      return keys.to_h { |a| [a, 0] } unless defined?(::CreatureModifiers)
      ::CreatureModifiers.attribute_bonuses(self, keys)
    rescue StandardError
      keys.to_h { |a| [a, 0] }
    end

    def attribute_modifier_tokens(attr)
      return [] unless defined?(::CreatureModifiers)
      ::CreatureModifiers.attribute_bonus_tokens(self, attr)
    rescue StandardError
      []
    end

    # The Proficiency Category a Class gives a key: Martial from
    # `martial_advancement`, a Save from the Class's `saves` lists, a Skill by
    # Skill Rate Resolution (as if trained). nil for a Skill of an unknown Class.
    RATE_ORDER = %i[opposed unaligned aligned].freeze

    # Multidisciplinary (feats.yaml): the Skill it is bound to advances in
    # every Class at the fastest rate any of the Creature's Classes gives it.
    # Read from the record, not Feats.held, which can ask for ranks.
    def multidisciplinary?(key)
      Array(@record[:feats]).any? do |f|
        f[:name].to_s == 'Multidisciplinary' && (bound = Feats.bound_skill(f).to_s) != '' &&
          (bound == key || (bound.end_with?('_') && key.start_with?(bound)))
      end
    end

    def fastest_category(key)
      leveling_classes.keys.map { |c| proficiency_category(c, key) }.compact.max_by { |r| RATE_ORDER.index(r).to_i }
    end

    def proficiency_category(class_key, key)
      cls = Creatures::Advancement.look_up_class(class_key) || {}
      if key == 'martial'
        (cls['martial_advancement'] || 'unaligned').to_sym
      elsif key.end_with?('_save')
        attr  = key.sub(/_save\z/, '')
        saves = cls['saves'] || {}
        # Aligned (fast) and Opposed (slow) are explicit; a Save Attribute in
        # neither list takes the Unaligned (medium) rate — so emptying a Class's
        # `saves.aligned` drops those Saves to Unaligned.
        if (saves['aligned'] || []).include?(attr)
          :aligned
        elsif (saves['opposed'] || []).include?(attr)
          :opposed
        else
          :unaligned
        end
      else
        deity = (@record[:classes][class_key.to_s] || {}).dig(:choices, 'deity')
        Proficiencies::Ranks.skill_rate(class_key, key, trained: true, deity: deity)
      end
    end

    def trained?(class_key, skill_key)
      entry = @record[:classes][class_key.to_s]
      return false unless entry
      # A Skill a Feat trains (Skilled) advances with every Class.
      entry[:skills].include?(skill_key.to_s) || Feats.trained_skills(self).include?(skill_key.to_s)
    end

    def hp_formula_vars
      ea = effective_attributes
      { str: ea[:str], dex: ea[:dex], con: ea[:con],
        int: ea[:int], wis: ea[:wis], cha: ea[:cha], tier: tier, level: total_level }
    end
    alias mana_formula_vars hp_formula_vars
  end
end
