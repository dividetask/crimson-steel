require 'yaml'

# The Uses of each Skill (proficiencies_design.md → Skill Uses), read from
# skill_uses.yaml. Skill Specialization picks one (feats.yaml, `choice: part`).
module Proficiencies
  module SkillUses
    PATH = File.expand_path('../../docs/common/proficiencies/skill_uses.yaml', __dir__)
    # Spellcasting is narrowed only by school, through School Specialization.
    NOT_A_PICK = %w[spellcasting].freeze

    module_function

    def data = (@data ||= YAML.safe_load_file(PATH) || {})

    def reset! = (@data = nil)

    # The catalog entry for a Skill key, a Set Skill instance (`lore_arcana`)
    # reading its Set Skill's (`lore_`) and its own `defined` Uses.
    def entry(skill)
      key = skill.to_s
      all = data['Skill Uses'] || {}
      return all[key] if all.key?(key)
      set = all.keys.find { |k| k.end_with?('_') && key.start_with?(k) } or return nil
      own = (all[set]['defined'] || {})[key.delete_prefix(set)] || {}
      all[set].merge('uses' => (all[set]['uses'] || {}).merge(own['uses'] || {}))
    end

    # [{ value:, label:, description: }] for each Use Skill Specialization may
    # take on the Skill: its own Uses, then the Magical Uses of a Magical Skill.
    def options(skill)
      e = entry(skill) or return []
      uses = (e['uses'] || {}).to_a
      uses += (data['Magical Uses'] || {}).to_a if e['magical']
      uses.reject { |k, _| NOT_A_PICK.include?(k) }.map do |k, v|
        { value: k, label: v['label'] || k.split('_').map(&:capitalize).join(' '), description: v['description'].to_s }
      end
    end

    # A Skill whose Uses are named by the player: one item, game, subject or act.
    def open?(skill) = !!(entry(skill) || {})['open']
  end
end
