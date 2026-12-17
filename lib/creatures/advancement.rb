require 'yaml'

module Creatures
  # Loads `creatures_advancement.yaml` and exposes Class catalog
  # lookup with Archetype merge. This is the minimum slice of the
  # Creatures domain needed for Proficiencies' Skill Rate
  # Resolution; the rest of the domain (Creature Records, Effective
  # Attributes, Tier resolution, etc.) is not implemented yet.
  module Advancement
    DEFAULT_PATH = File.expand_path(
      '../../docs/common/creatures/creatures_advancement.yaml', __dir__
    )

    module_function

    def data
      @data ||= YAML.safe_load_file(DEFAULT_PATH)
    end

    def classes
      data['Classes'] || {}
    end

    def breakpoints
      data['Tier Breakpoints'] || {}
    end

    # True when the Class is flagged `npc_class: true` — an enemy/NPC-only
    # Class (e.g. `warrior`, `serf`) that should not be offered in the
    # player-character class picker.
    def npc_class?(key)
      entry = classes[key.to_s]
      !!(entry && entry['npc_class'])
    end

    # Catalog spells a Class picking by `filter` (a casting Skill prefix, or
    # `any`) chooses from, by lowest Tier then name: [{ key:, label:, tier: }].
    def spell_pool(filter)
      filters = Array(filter).map(&:to_s)
      Abilities.catalog.catalog.filter_map do |name, entry|
        next unless entry['type'] == 'spell'
        skills = Array(entry['skills'])
        skills = ['arcana'] if skills.empty? # catalog default per spells.yaml
        next unless filters.empty? || filters.include?('any') ||
                    skills.any? { |s| filters.any? { |f| s.to_s.start_with?(f) } }

        tier = entry['tier']
        { key: name, label: name, tier: tier.is_a?(Array) ? tier.map(&:to_i).min : tier.to_i }
      end.sort_by { |s| [s[:tier], s[:label]] }
    end

    # Class keys selectable by player characters: every Class except those
    # flagged `npc_class: true`.
    def pc_class_keys
      classes.reject { |_k, entry| entry['npc_class'] }.keys
    end

    # The Skill a Class casts its Spells with (creatures_design.md → Casting
    # Skill): a Skill key, or a family of them (`perform_`). nil for a Class
    # that names none.
    def casting_skill(key)
      class_key, sel, = spell_list(key)
      skill = (sel && key.to_s.include?(LIST_MARK) ? sel['casting_skill'] : (look_up_class(class_key) || {})['casting_skill']).to_s
      skill.empty? ? nil : skill
    end

    # Between a Class key and the name of a second spell list it keeps
    # (`mystic_theurge@arcane`): a Mystic Theurge's arcane spells.
    LIST_MARK = '@'.freeze
    # A second list's selection block, and where its picks are kept.
    EXTRA_LISTS = { 'arcane' => %w[arcane_selection arcane_spellcasting] }.freeze

    # Every spell list a Class Entry keeps, [list key, selection, choices key]:
    # its own (`spellcasting`), then any second one.
    def spell_lists(class_key)
      cls = look_up_class(class_key.to_s) || {}
      own = [[class_key.to_s, cls['spell_selection'], 'spellcasting']]
      own + EXTRA_LISTS.filter_map do |name, (field, choice)|
        [class_key.to_s + LIST_MARK + name, cls[field], choice] if cls[field]
      end
    end

    # [class key, selection, choices key] of a list key (`cleric`, `mystic_theurge@arcane`).
    def spell_list(list_key)
      class_key, name = list_key.to_s.split(LIST_MARK, 2)
      spell_lists(class_key).find { |k, _, _| k == list_key.to_s }&.then { |_, sel, choice| [class_key, sel, choice] } ||
        [class_key, name ? nil : (look_up_class(class_key) || {})['spell_selection'], 'spellcasting']
    end

    # The Class key of a list key or a `class:` source's key.
    def class_of(key) = key.to_s.split(LIST_MARK, 2).first

    # Look up a Class key. Returns the resolved Class Catalog Entry,
    # applying Archetype merge when the entry declares `parent_class`.
    # Returns nil when the key is absent.
    def look_up_class(key)
      entry = classes[key]
      return nil unless entry
      return entry unless entry['parent_class']

      parent = classes[entry['parent_class']]
      raise "Archetype #{key.inspect} declares parent_class " \
            "#{entry['parent_class'].inspect}, which is absent" unless parent
      merge_archetype(entry, parent)
    end

    # Merge an Archetype entry over its parent per creatures_design.md
    # `Archetype` section: wholesale-override fields use the
    # archetype's value when present; proficiency-list fields are
    # additive adjustments; ability_progression appends per level.
    def merge_archetype(archetype, parent)
      merged = parent.dup
      merged['parent_class'] = archetype['parent_class']

      %w[martial_advancement saves bonus_skills mana_per_level granted_spells spell_selection arcane_selection
         casting_skill].each do |f|
        merged[f] = archetype[f] if archetype.key?(f)
      end

      added_aligned   = archetype['aligned_proficiencies']   || []
      added_unaligned = archetype['unaligned_proficiencies'] || []
      added_opposed   = archetype['opposed_proficiencies']   || []

      base_aligned   = parent['aligned_proficiencies']
      base_unaligned = parent['unaligned_proficiencies']
      base_opposed   = parent['opposed_proficiencies'] || []

      # Additive merge with cross-removal on aligned/unaligned per the
      # design's "removed from Aligned if present there" rule.
      if base_aligned || added_aligned.any?
        eff_aligned = (base_aligned || []) + added_aligned
        eff_aligned -= added_unaligned
        merged['aligned_proficiencies'] = eff_aligned
      end
      if base_unaligned || added_unaligned.any?
        eff_unaligned = (base_unaligned || []) + added_unaligned
        eff_unaligned -= added_aligned
        merged['unaligned_proficiencies'] = eff_unaligned
      end
      merged['opposed_proficiencies'] = base_opposed + added_opposed

      ap = (parent['ability_progression'] || {}).each_with_object({}) do |(k, v), h|
        h[k] = v.dup
      end
      (archetype['ability_progression'] || {}).each do |level, abs|
        ap[level] = (ap[level] || []) + abs
      end
      merged['ability_progression'] = ap

      merged
    end

    def reset!
      @data = nil
    end
  end
end
