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

  # A key the catalog has: a Skill, or an instance of a Set Skill (prefix
  # match). A key that is no longer a Skill is never read as another one.
  def known?(key)
    k = key.to_s
    skills.key?(k) || skills.keys.any? { |f| f.end_with?('_') && k.start_with?(f) && k.length > f.length }
  end

  # A Creature's listed Skills, minus any the catalog no longer has (ignored,
  # not converted: proficiencies_design.md → Skills no longer in the catalog).
  def known_keys(keys)
    Array(keys).map(&:to_s).select { |k| known?(k) }.uniq
  end

  # suffix → { 'description' =>, 'instrument' =>, 'label' => }; a bare
  # string in skills.yaml is the description.
  def defined(family)
    ((skills[family] || {})['defined'] || {}).transform_values { |v| v.is_a?(Hash) ? v : { 'description' => v } }
  end

  def defined_keys(family)
    defined(family).keys.map { |suffix| "#{family}#{suffix}" }
  end

  def pretty_name(key)
    k = key.to_s
    family = skills.keys.find { |f| f.end_with?('_') && k.start_with?(f) }
    return k.split('_').map(&:capitalize).join(' ') unless family
    suffix = k.delete_prefix(family)
    label = defined(family).dig(suffix, 'label') || suffix.split('_').map(&:capitalize).join(' ')
    "#{family.chomp('_').split('_').map(&:capitalize).join(' ')} (#{label})"
  end

  def concrete_keys
    skills.keys.flat_map { |k| k.end_with?('_') ? defined_keys(k) : [k] }
  end

  # proficiencies_design.md → Effective ranks
  def effective_ranks(key, creature)
    base = creature.ranks_for(key).to_i
    [base, (Compute.floor_lift(key.to_s, look_up(key.to_s), creature) rescue 0).to_i].max
  end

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
    own = defined(best)[key.delete_prefix(best)]
    own ? family.merge('description' => own['description']) : family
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
