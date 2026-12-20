require_relative '../test_dice'
require 'yaml'
require_relative 'dataset'
require_relative 'dice_expression'
require_relative 'spell_loadouts'

module Creatures
  # Spawn Creature From Template + Delete Creature + Random
  # Encounter Table loading + Roll Random Encounter.
  #
  # Random Encounter Row shapes recognized:
  #   Guaranteed             — { spawn: [SpawnRef, ...] }
  #   Independent Chance     — { chance: 0..1, spawn: [...], as: var }
  #   Gated Independent Chance — { when: {...}, chance: 0..1, spawn: [...], as: var }
  #
  # Weighted Choice / Gated Weighted Choice rows are not yet
  # implemented — none of the shipped random_encounter_tables.yaml entries
  # use them. They mirror Equipment's Loot Roll Row shape; the
  # Equipment domain hasn't landed yet.
  module RandomEncounter
    TABLES_PATH = File.expand_path(
      '../../docs/common/creatures/random_encounter_tables.yaml', __dir__
    )

    # Raised when a table references template Creatures that aren't in the
    # loaded Dataset — typically because the table ships in tracked config but
    # the referenced Creatures live in an untracked, per-deployment data file.
    class MissingTemplates < ArgumentError
      attr_reader :table_id, :missing

      def initialize(table_id, missing)
        @table_id = table_id
        @missing  = missing
        super("Random Encounter Table #{table_id.inspect} references " \
              "missing template Creature ids: #{missing.join(', ')}")
      end
    end

    module_function

    # ---- Spawn / Delete -------------------------------------------------

    def spawn_from_template(template_id, name_override: nil, loot_table: nil, rng: TestDice.rng)
      template = Dataset.get(Integer(template_id))
      raise ArgumentError, "no template Creature with id #{template_id}" unless template

      new_id = Dataset.next_id
      copy = deep_dup(template)
      copy[:id] = new_id
      copy[:name] = unique_spawn_name(name_override || copy[:name])
      copy[:loot_table] = loot_table if loot_table
      # Resolve a weighted race_table (if any) to a concrete race on the
      # spawn, then clear the table so the instance is a fixed-race Creature.
      unless Array(copy[:race_table]).empty?
        copy[:race] = weighted_pick(copy[:race_table], rng)[:race]
        copy[:race_table] = []
      end
      # Resolve a weighted class_table (if any) to a single concrete class,
      # replacing the template's classes, then clear the table.
      unless Array(copy[:class_table]).empty?
        chosen = weighted_pick(copy[:class_table], rng)
        choices = deep_dup(chosen[:choices] || {})
        unless Array(chosen[:domain_picks]).empty?
          choices['domains'] = roll_domain_picks(chosen[:domain_picks], rng, existing: choices['domains'])
        end
        copy[:classes] = {
          chosen[:class] => { level: chosen[:level], skills: chosen[:skills], choices: choices }
        }
        copy[:class_table] = []
      end
      # Roll Tier Attribute Advancement picks (if specified) into the spawn.
      unless copy[:tier_advancement_table].nil?
        spec = copy[:tier_advancement_table]
        pool = Array(spec[:from])
        unless pool.empty?
          picks = Array.new(spec[:count] || 0) { pool[rng.rand(pool.size)] }
          copy[:tier_attribute_advancement] = Array(copy[:tier_attribute_advancement]) + picks
        end
        copy[:tier_advancement_table] = nil
      end
      # Assign random trained skills (if a skill_table is present): shuffle
      # the candidates and keep the first N the spawn can train.
      unless Array(copy[:skill_table]).empty?
        assign_random_skills(copy, rng)
        copy[:skill_table] = []
      end
      # Roll the Spell Loadout (if any) last: the Class, its level and the
      # Tier picks above set what the spawn can learn.
      roll_spell_loadout(copy, rng) if copy[:spell_loadout]
      # Record the template this instance was cloned from so the Roster
      # Sidebar / Character Sheets can group spawned Creatures under their
      # source. A spawned instance is NOT itself a template — drop the
      # `enemy_template` tag so it isn't listed as a selectable template.
      copy[:spawned_from] = Integer(template_id)
      copy[:tags] = Array(copy[:tags]).reject { |t| t == 'enemy_template' }

      Dataset.insert!(copy)
      new_id
    end

    # creatures_design.md → Roll Spell Loadout. A spawn with no Class the
    # loadout can fill keeps its choices.
    def roll_spell_loadout(copy, rng)
      key, entry, sel = SpellLoadouts.caster_class(copy[:classes])
      if key
        acc = Accessor.new(copy)
        entry[:choices] = SpellLoadouts.roll(copy[:spell_loadout], choices: deep_dup(entry[:choices] || {}), sel: sel,
                                             level: entry[:level], tier: acc.tier, int: acc.attribute_value(:int), rng: rng)
      end
      copy[:spell_loadout] = nil
    end

    # A name no other Creature has (docs/project/encounter_naming.md): the
    # first spawn keeps the plain name ("Common Orc"); the second renames
    # that one "Common Orc 1" and is "Common Orc 2"; after that each takes
    # the lowest free number. Templates do not count; only spawned
    # Creatures are ever renamed.
    def unique_spawn_name(base)
      base = base.to_s
      numbered = /\A#{Regexp.escape(base)} (\d+)\z/
      others = Dataset.all.values.reject { |r| Array(r[:tags]).include?('enemy_template') }
      plain = others.select { |r| r[:name].to_s == base }
      used = others.filter_map { |r| r[:name].to_s[numbered, 1]&.to_i }
      return base if plain.empty? && used.empty?
      free = -> { n = 1; n += 1 while used.include?(n); used << n; n }
      plain.select { |r| r[:spawned_from] }.each { |r| Dataset.rename!(r[:id], "#{base} #{free.call}") }
      "#{base} #{free.call}"
    end

    # Roll Cleric domains from a domain_picks spec (list of { count, from }).
    # Draws are distinct and never repeat a domain already chosen (within or
    # across draws, and any pre-existing `existing` domains). Returns the
    # full domain list.
    def roll_domain_picks(picks, rng, existing: nil)
      chosen = Array(existing).dup
      picks.each do |pick|
        pool = Array(pick[:from]) - chosen
        (pick[:count] || 0).times do
          break if pool.empty?
          chosen << pool.delete_at(rng.rand(pool.size))
        end
      end
      chosen
    end

    # Shuffle the spawn's skill_table and assign the first N to its (single)
    # class, where N is the Skill Pick Budget: floor(Eff Int / 4) +
    # class.bonus_skills — the `Skill Pick Formula` from creatures_config.yaml,
    # computed against the spawn's resolved race/tier. The count does NOT
    # scale with Class Level: higher level advances the chosen skills further
    # (more ranks), it does not grant more distinct skills.
    def assign_random_skills(copy, rng)
      classes = copy[:classes]
      return if classes.nil? || classes.empty?

      key, entry = classes.first
      cls = Creatures::Advancement.look_up_class(key) || {}
      bonus = cls['bonus_skills'] || 0
      eff_int = Creatures::Accessor.new(copy).attribute_value(:int)
      budget = Creatures::Formula.eval(Creatures::Config.skill_pick_formula, int: eff_int, bonus_skills: Integer(bonus))
      budget = 0 if budget.negative?

      pool = Array(copy[:skill_table]).shuffle(random: rng)
      picks = pool.first([budget, pool.size].min)
      entry[:skills] = (Array(entry[:skills]) + picks).uniq
    end

    # Weighted pick over a table of entries carrying a `:chance`
    # (race_table / class_table). Chances are absolute and conventionally
    # sum to 1; any leftover probability falls through to the last entry.
    # Returns the chosen entry.
    def weighted_pick(table, rng)
      u = rng.rand
      acc = 0.0
      table.each do |e|
        acc += e[:chance].to_f
        return e if u < acc
      end
      table.last
    end

    def delete_creature(id)
      Dataset.delete!(id)
    end

    # ---- Random Encounter Tables -----------------------------------------------

    def tables
      @tables ||= (YAML.safe_load_file(TABLES_PATH) || {})
    end

    def reset!
      @tables = nil
    end

    # Validates table refs against the current Dataset. Raises on
    # any Spawn Ref whose template_id doesn't exist. Use at boot
    # after the dataset has been loaded.
    def validate_tables!
      tables.each do |table_id, table|
        (table['rolls'] || []).each do |row|
          (row['spawn'] || []).each do |spawn|
            tid = Integer(spawn['template_id'])
            unless Dataset.get(tid)
              raise ArgumentError, "Random Encounter Table #{table_id.inspect} row references missing template_id #{tid}"
            end
          end
        end
      end
      true
    end

    # Collect the distinct template_ids a table references whose Creatures are
    # not present in the loaded Dataset. Empty when every ref resolves.
    def missing_template_ids(table)
      ids = []
      Array(table['rolls']).each do |row|
        Array(row['spawn']).each do |sref|
          tid = Integer(sref['template_id'])
          ids << tid unless Dataset.get(tid)
        end
      end
      ids.uniq
    end

    # Roll Random Encounter. Returns the list of newly-spawned Creature IDs
    # in roll order. The optional `seed` makes the result
    # reproducible (used by tests and replayable encounter rolls).
    #
    # Raises MissingTemplates if any referenced template Creature is absent
    # from the Dataset, so the caller can report it rather than spawning a
    # partial encounter or crashing mid-roll.
    def roll_random_encounter(table_id, seed: nil)
      table = tables[table_id.to_s]
      raise ArgumentError, "no Random Encounter Table #{table_id.inspect}" unless table

      missing = missing_template_ids(table)
      raise MissingTemplates.new(table_id, missing) unless missing.empty?

      rng = seed.nil? ? TestDice.rng : Random.new(seed)
      vars = {}
      new_ids = []

      Array(table['rolls']).each do |row|
        next unless when_matches?(row['when'], vars)

        fired = true
        if row.key?('chance')
          chance = row['chance'].to_f
          fired = rng.rand < chance
        end

        next unless fired

        # Publish the `as` variable when the row fires.
        vars[row['as']] = true if row['as']

        Array(row['spawn']).each do |sref|
          count = DiceExpression.eval(sref['count'] || 1, rng)
          count.times do
            new_ids << spawn_from_template(
              Integer(sref['template_id']),
              name_override: sref['name_override'],
              loot_table:    sref['loot_table'],
              rng:           rng
            )
          end
        end
      end

      new_ids
    end

    def when_matches?(filter, vars)
      return true if filter.nil? || filter.empty?
      filter.all? { |k, v| vars[k] == v }
    end

    # ---- helpers --------------------------------------------------------

    def deep_dup(obj)
      case obj
      when Hash  then obj.transform_values { |v| deep_dup(v) }
      when Array then obj.map { |v| deep_dup(v) }
      else obj.dup rescue obj
      end
    end
  end
end
