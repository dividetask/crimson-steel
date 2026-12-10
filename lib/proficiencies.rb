require 'yaml'

# Proficiencies domain (partial). Currently implements:
#   - Skill catalog loader (skills.yaml) with Prefix Match for Set Skills.
#   - Skill Rate Resolution + ranks computation (Proficiencies::Ranks).
#
# Not yet implemented:
#   - Direct Prowess / Substituted Prowess / Compute Roll inputs entry point.
#   - Floor Ability / Substitution Map handling.
# These will land alongside the rest of the Creatures domain.
module Proficiencies
  SKILLS_PATH = File.expand_path(
    '../docs/common/proficiencies/skills.yaml', __dir__
  )
  CONFIG_PATH = File.expand_path(
    '../docs/common/proficiencies/proficiencies_config.yaml', __dir__
  )

  module_function

  def catalog
    @catalog ||= YAML.safe_load_file(SKILLS_PATH) || {}
  end

  def skills
    catalog['Skills'] || {}
  end

  # Old Skill key → the Skill it was merged into.
  def merged
    catalog['Merged Skills'] || {}
  end

  # The key a Skill goes by today (a merged Skill's successor).
  def current_key(key)
    merged.fetch(key.to_s, key.to_s)
  end

  def current_keys(keys)
    Array(keys).map { |k| current_key(k) }.uniq
  end

  # A Set Skill's Defined Skills, as full keys (`lore_history`).
  def defined_keys(family)
    ((skills[family] || {})['defined'] || {}).keys.map { |suffix| "#{family}#{suffix}" }
  end

  # Every Skill that can be rolled as listed: the plain Skills and each Set
  # Skill's Defined Skills. A bare Set Skill (`lore_`) cannot.
  def concrete_keys
    skills.keys.flat_map { |k| k.end_with?('_') ? defined_keys(k) : [k] }
  end

  # The ranks a Creature acts with in a Skill: its own, or the Floor
  # Ability's when that is higher (proficiencies_design.md → Direct Prowess).
  def effective_ranks(key, creature)
    base = creature.ranks_for(key).to_i
    [base, (Compute.floor_lift(key.to_s, look_up(key.to_s), creature) rescue 0).to_i].max
  end

  # The Skills that are not Set Skills: every Creature can roll these.
  def plain_keys
    skills.keys.reject { |k| k.end_with?('_') }
  end

  def config
    @config ||= YAML.safe_load_file(CONFIG_PATH) || {}
  end

  # Look up a Skill catalog entry by key. Applies Prefix Match: an
  # exact key wins, otherwise the longest Set Skill key (ending `_`)
  # that prefixes the queried key — with the Defined Skill's own
  # description when the key is one. Returns nil when nothing matches.
  def look_up(key)
    return skills[key] if skills.key?(key)
    best = nil
    skills.each_key do |k|
      next unless k.end_with?('_')
      next unless key.start_with?(k)
      best = k if best.nil? || k.length > best.length
    end
    return nil unless best
    family = skills[best]
    own = (family['defined'] || {})[key.delete_prefix(best)]
    own ? family.merge('description' => own) : family
  end

  # Driving attribute (e.g. :str) for a skill key, or nil when the
  # key doesn't resolve in the catalog.
  def attribute_for(key)
    entry = look_up(key)
    entry && entry['attribute'].to_sym
  end

  def reset!
    @catalog = nil
    @config = nil
  end
end

require_relative 'proficiencies/config'
require_relative 'proficiencies/ranks'
require_relative 'proficiencies/compute'
