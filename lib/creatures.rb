require_relative 'test_dice'
require 'json'

require_relative 'creatures/config'
require_relative 'creatures/advancement'
require_relative 'creatures/races'
require_relative 'creatures/deities'
require_relative 'creatures/formula'
require_relative 'creatures/record'
require_relative 'creatures/dataset'
require_relative 'creatures/spell_points'
require_relative 'creatures/accessor'
require_relative 'creatures/level_up'
require_relative 'creatures/random_encounter'

# Top-level Creatures module surface. Exposes the public entry
# points listed in creatures_design.md against the multi-file
# dataset loaded by Creatures::Dataset.
#
# Still stubbed: Weighted Choice / Gated Weighted Choice
# random encounter row variants (mirror Equipment's Loot Roll Row, which
# hasn't been designed yet).
module Creatures
  module_function

  # ---- look-up entry points -------------------------------------------

  def lookup(id)
    rec = Dataset.get(id)
    rec && Accessor.new(rec)
  end

  def list(group: nil, tags: nil)
    Dataset.ids_in_load_order.filter_map do |id|
      rec = Dataset.get(id)
      next unless rec
      next if group && rec[:group] != group.to_s
      next if tags && !Array(tags).all? { |t| rec[:tags].include?(t.to_s) }
      [rec[:id], rec[:name]]
    end
  end

  def find_by_name(name)
    Dataset.ids_in_load_order.each do |id|
      rec = Dataset.get(id)
      return Accessor.new(rec) if rec && rec[:name] == name
    end
    nil
  end

  # ---- chronicle / status compat shims --------------------------------

  # Old shape: { id:, name:, tier:, player_controlled: bool }. The
  # Chronicle Creature Reference Entry resolver and the
  # player-Creatures dropdowns read this directly. Lookup goes
  # through the live Dataset / Accessor now.
  def get(id)
    a = lookup(id)
    return nil unless a
    { id: a.id, name: a.name, tier: a.tier,
      player_controlled: a.group == 'pc' || a.tags.include?('player_character') }
  end

  def player_controlled
    list(tags: ['player_character']).map { |(id, name)| { id: id, name: name } }
  end

  # ---- update entry points --------------------------------------------

  def set_tier_override(id, tier_value)
    rec = Dataset.get(id) or raise ArgumentError, "no Creature with id #{id}"
    rec[:tier] = tier_value.nil? ? nil : Integer(tier_value)
    nil
  end

  def set_tier_attribute_advancement(id, list)
    rec = Dataset.get(id) or raise ArgumentError, "no Creature with id #{id}"
    list.each do |a|
      unless Config.attribute_keys.include?(a.to_sym)
        raise ArgumentError, "unknown attribute key #{a.inspect}"
      end
    end
    rec[:tier_attribute_advancement] = list.map(&:to_sym)
    nil
  end

  def set_class_level(id, class_key, level)
    rec = Dataset.get(id) or raise ArgumentError, "no Creature with id #{id}"
    class_key = class_key.to_s
    unless Advancement.classes.key?(class_key)
      raise ArgumentError, "unknown class #{class_key.inspect}"
    end
    rec[:classes][class_key] ||= { level: 0, skills: [], choices: {} }
    rec[:classes][class_key][:level] = Integer(level)
    Record.send(:validate_archetype_exclusivity!, rec[:classes], rec[:id], nil)
    nil
  end

  def set_trained_skills(id, class_key, skills)
    rec = Dataset.get(id) or raise ArgumentError, "no Creature with id #{id}"
    key = class_key.to_s
    raise ArgumentError, "Creature does not have class #{key.inspect}" unless rec[:classes].key?(key)
    skills = Proficiencies.known_keys(skills)
    skills.each do |s|
      raise ArgumentError, "bare Set Skill key #{s.inspect} not allowed" if s.end_with?('_')
    end
    rec[:classes][key][:skills] = skills
    nil
  end

  def set_class_choices(id, class_key, choices)
    rec = Dataset.get(id) or raise ArgumentError, "no Creature with id #{id}"
    key = class_key.to_s
    raise ArgumentError, "Creature does not have class #{key.inspect}" unless rec[:classes].key?(key)
    raise ArgumentError, '`choices` must be a Hash' unless choices.is_a?(Hash)
    rec[:classes][key][:choices] = choices.transform_keys(&:to_s)
    nil
  end

  # One change to a Class Entry's spell picks (creatures_design.md → Study
  # Spells): a Prepared Caster forgets and/or learns one version, a
  # Spontaneous Caster buys one, outright or in place of a lower version.
  # Returns nil once applied and persisted, or the reason it was refused.
  def study_spells(id, class_key, forget: nil, learn: nil, replace: nil)
    rec = Dataset.get(id) or raise ArgumentError, "no Creature with id #{id}"
    key, sel, choice = Advancement.spell_list(class_key)
    entry = rec[:classes][key] or raise ArgumentError, "Creature does not have class #{key.inspect}"
    raise ArgumentError, "class #{class_key.to_s.inspect} buys no spell versions" unless SpellPoints.mode?(sel)
    a = Accessor.new(rec)
    picks, reason = SpellPoints.study(sel, entry[:choices][choice], level: entry[:level], tier: a.tier,
                                      int: a.attribute_value(:int), forget: forget, learn: learn, replace: replace)
    return reason if reason
    entry[:choices] = entry[:choices].merge(choice => picks)
    Dataset.persist_source!(rec[:source]) if rec[:source]
    nil
  end

  # One Class Level gained (creatures_design.md → Level Up), with the picks
  # the level asks for (LevelUp.apply). Returns nil once applied and
  # persisted, or the reason it was refused.
  def level_up(id, class_key, **picks)
    rec = Dataset.get(id) or raise ArgumentError, "no Creature with id #{id}"
    reason = LevelUp.apply(rec, class_key, **picks)
    return reason if reason
    Dataset.persist_source!(rec[:source]) if rec[:source]
    nil
  end

  # Spend one of the Creature's open Feat Slots (feats_design.md): the Feat,
  # from a Slot of the Feat Grant, with its Choice. Returns nil once taken and
  # persisted, or the reason it was refused.
  # `grant` may be a Slot row's key; `skill` picks the Slot of a Class Grant
  # that binds to that Skill.
  def take_feat(id, grant:, feat:, choice: nil, skill: nil)
    rec = Dataset.get(id) or raise ArgumentError, "no Creature with id #{id}"
    reason = add_feat(rec, grant: grant, feat: feat, choice: choice, skill: skill)
    return reason if reason
    Dataset.persist_source!(rec[:source]) if rec[:source]
    nil
  end

  # As take_feat, on a record that is not saved (a level-up being put together).
  def add_feat(rec, grant:, feat:, choice: nil, skill: nil)
    choice = nil if Array(choice).join.strip.empty?
    acc = Accessor.new(rec)
    reason = Feats.refused(acc, grant, feat, choice, skill: skill)
    return reason if reason
    slot = Feats.open_slot(acc, grant, skill)
    held = { name: feat.to_s, grant: slot[:grant], choice: choice }
    held[:skill] = Feats.recorded_skill(slot) if Feats.recorded_skill(slot)
    rec[:feats] = Array(rec[:feats]) + [held]
    nil
  end

  # Take a held Feat off the Creature, opening its Slot again: the one at
  # `index` of its `feats` list. Returns nil, or the reason it was refused.
  def drop_feat(id, index)
    rec = Dataset.get(id) or raise ArgumentError, "no Creature with id #{id}"
    feats = Array(rec[:feats])
    i = Integer(index, exception: false)
    return 'No such Feat.' unless i && i >= 0 && i < feats.length
    rec[:feats] = feats[0...i] + feats[(i + 1)..]
    Dataset.persist_source!(rec[:source]) if rec[:source]
    nil
  end

  # Promote a generated/spawned Creature to a named NPC: optionally rename it
  # and set its group to `npc`, then persist its source file. An NPC is kept
  # (grouped as an ally) through post-combat cleanup rather than deleted with
  # the enemy spawns.
  def promote_to_npc(id, name = nil)
    rec = Dataset.get(id) or raise ArgumentError, "no Creature with id #{id}"
    n = name.to_s.strip
    rec[:name]  = n unless n.empty?
    rec[:group] = 'npc'
    # An NPC is a concrete character, not a spawn template — drop the
    # enemy_template tag so the Character Sheet renders the real sheet rather
    # than the template (spawn tables) view.
    rec[:tags] = Array(rec[:tags]).reject { |t| t == 'enemy_template' }
    Dataset.persist_source!(rec[:source]) if rec[:source]
    rec
  end

  # ---- random encounter / spawn / delete ------------------------------

  def spawn_from_template(template_id, name_override: nil, loot_table: nil, rng: TestDice.rng)
    RandomEncounter.spawn_from_template(template_id, name_override: name_override, loot_table: loot_table, rng: rng)
  end

  # Everything kept elsewhere under the Creature's id goes too: Dataset.next_id
  # hands the id to the next spawn, which would inherit it (a Scene's fox
  # showing the damage of the tiger it replaced).
  def delete(id)
    deleted = RandomEncounter.delete_creature(id)
    forget_creature(id) if deleted
    deleted
  end

  def forget_creature(id)
    Conditions.store.forget!(id) if defined?(Conditions) && Conditions.respond_to?(:store)
    return unless defined?(Atlas) && Atlas.respond_to?(:state)
    Atlas.state.list_tokens.select { |t| t[:creature_id].to_s == id.to_s }.each { |t| Atlas.state.remove_token(t[:id]) }
  end

  def roll_random_encounter(table_id, seed: nil)
    RandomEncounter.roll_random_encounter(table_id, seed: seed)
  end

  # ---- meta -----------------------------------------------------------

  def reset!
    Dataset.reset!
    Advancement.reset!
    Races.reset!
    Deities.reset!
    Config.reset!
    RandomEncounter.reset!
  end
end
