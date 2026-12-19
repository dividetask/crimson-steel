# What a held Feat does to its Creature's numbers
# (docs/common/feats/feats_design.md → Effects). Each Feat's `effects` list in
# feats.yaml names a target and what it does to it; only an active Feat counts.
module Feats
  # Every `target` an effect may name, with who reads it.
  EFFECT_TARGETS = %w[
    combat_pool damage_resilience toxicity_reduction initiative speed
    chosen_attributes trained_skill dodge temp_hp_duration draw
    spell_check block failed_block_resilience attack_reroll
    weapon_attack weapon_damage weapon_proficiency armor_proficiency
    power_attack skill_check
  ].freeze

  module_function

  # [held Feat, effect] for every effect on the target among the Creature's
  # active Feats. `skill` leaves out a Feat bound to another Skill.
  def effects(accessor, target, skill: nil)
    return [] unless accessor.respond_to?(:record) && accessor.record.is_a?(Hash)
    held(accessor).flat_map do |f|
      list = effect_entries(f[:name], target)
      next [] if list.empty? || !applies_with?(f, skill) || !active?(accessor, f)
      list.map { |e| [f, e] }
    end
  rescue StandardError
    []
  end

  def effect_entries(name, target)
    Array((feat(name) || {})['effects']).select { |e| e['target'].to_s == target.to_s }
  end

  # Sum of an untyped `add`: each time the Feat is held counts.
  def total(accessor, target)
    effects(accessor, target).sum { |_, e| e['add'].to_i }
  end

  # [{ name:, amount: }] behind total, one row per Feat name.
  def total_parts(accessor, target)
    effects(accessor, target).group_by { |f, _| f[:name] }
                             .map { |name, list| { name: name, amount: list.sum { |_, e| e['add'].to_i } } }
                             .reject { |p| p[:amount].zero? }
  end

  # ---- Attributes and Skills --------------------------------------------------

  # A Feat that raises chosen Attributes (Prodigy). Read while the Creature's
  # own scores are computed, so it is never checked for Prerequisites: such a
  # Feat has none.
  def attribute_bonus(accessor, attr)
    held(accessor).sum do |f|
      next 0 unless Array(f[:choice]).map(&:to_s).include?(attr.to_s)
      effect_entries(f[:name], 'chosen_attributes').sum { |e| e['add'].to_i }
    end
  end

  # Skills a Feat trains (Skilled): its Choice.
  def trained_skills(accessor)
    held(accessor).flat_map do |f|
      effect_entries(f[:name], 'trained_skill').empty? ? [] : Array(f[:choice]).map(&:to_s)
    end.uniq
  end

  # ---- Movement, defense ------------------------------------------------------

  def speed(accessor, base)
    ([base] + effects(accessor, 'speed').map { |_, e| e['set'].to_i }).max
  end

  # The Proficiency a Dodge rolls with: `dex_save`, or the Skill a Feat lets
  # the Creature dodge with when it has more ranks there.
  def dodge_proficiency(accessor)
    keys = ['dex_save'] + effects(accessor, 'dodge').map { |_, e| e['skill'].to_s }
    keys.max_by { |k| [(accessor.ranks_for(k) rescue 0), k == 'dex_save' ? 1 : 0] }
  end

  # ---- Feat Competency --------------------------------------------------------

  # The Competency a roll gains from Feats: the highest among those that
  # apply (Feat Competency). `context` is what the roll is made with or at —
  # { school:, weapon_groups: [] } — matched against each effect's own
  # `school` / `weapon_group` (`choice` stands for the Feat's Choice).
  # A `stacks` Feat adds every time it is held for the Choice, up to its cap.
  def competency(accessor, target, skill: nil, **context)
    matched = effects(accessor, target, skill: skill).select do |f, e|
      e['type'].to_s == 'Focus' && effect_matches?(f, e, context)
    end
    matched.group_by { |f, _| f[:name] }.map do |name, list|
      entry = feat(name) || {}
      next list.map { |_, e| e['add'].to_i }.max unless entry['stacks']
      [list.sum { |_, e| e['add'].to_i }, stack_max(accessor, entry)].min
    end.max.to_i
  end

  def effect_matches?(held_feat, effect, context)
    %w[school weapon_group].all? do |field|
      want = effect[field] or next true
      want = held_feat[:choice] if want.to_s == 'choice'
      have = Array(context[field.to_sym] || context["#{field}s".to_sym]).map { |v| normal(v) }
      Array(want).any? { |w| have.include?(normal(w)) }
    end
  end

  def normal(word) = word.to_s.downcase.strip.sub(/s\z/, '')

  # A roll's Competency entry raised by the Feats': one Competency entry, or
  # the Feat's own when the roll has none. `already` is the Focus the entry
  # carries (Skill Focus): Focus bonuses do not stack, so only what `bonus`
  # beats it by is added.
  def raise_competency(entry, bonus, already = 0)
    add = bonus.to_i - already.to_i
    return entry unless add.positive?
    entry ? [entry[0], entry[1].to_i + add, *entry[2..]] : ['Competency', add]
  end

  # Methodical: the Fumble Threshold of its Skill's checks; nil (the Default)
  # without it.
  def fumble_threshold(accessor, key)
    held_for_skill?(accessor, 'Methodical', key) ? METHODICAL_FUMBLE_THRESHOLD : nil
  end

  METHODICAL_FUMBLE_THRESHOLD = 3

  # Read from the record: Feats.held can ask for ranks.
  def held_for_skill?(accessor, name, key)
    key = key.to_s
    return false if key.empty? || !accessor.respond_to?(:record)
    Array(accessor.record[:feats]).any? do |f|
      bound = f[:name].to_s == name ? bound_skill(f).to_s : ''
      !bound.empty? && (bound == key || (bound.end_with?('_') && key.start_with?(bound)))
    end
  end

  # What a Feat's Focus `bonus` adds over the Focus a roll already carries.
  def focus_over(bonus, already) = [bonus.to_i - already.to_i, 0].max

  # Skill Focus: +1 Focus for each time it is held for the Skill (or its Set
  # Skill). Read from the record: Feats.held can ask for ranks, which ask for this.
  def skill_focus(accessor, key)
    key = key.to_s
    Array(accessor.record[:feats]).sum do |f|
      bound = f[:name].to_s == 'Skill Focus' ? bound_skill(f).to_s : ''
      next 0 if bound.empty?
      bound == key || (bound.end_with?('_') && key.start_with?(bound)) ? effect_entries('Skill Focus', 'skill_check').sum { |e| e['add'].to_i } : 0
    end
  end

  # ---- Initiative -------------------------------------------------------------

  # Improved Initiative: one die raised by the total, never above `cap`, the
  # die chosen that leaves the best roll (dice compared highest first).
  def raise_initiative(accessor, dice, cap)
    n = effects(accessor, 'initiative').sum { |_, e| e['raise'].to_i }
    return dice if n.zero? || dice.empty?
    (0...dice.length).map { |i| dice.each_with_index.map { |d, j| j == i ? [d + n, [d, cap].max].min : d } }
                     .max_by { |roll| roll.sort.reverse }
  end

  # Damage each die held back from a melee attack adds (Power Attack), or 0.
  def power_attack_damage(accessor)
    effects(accessor, 'power_attack').map { |_, e| e['damage_per_die'].to_i }.max.to_i
  end

  # ---- Rerolls ----------------------------------------------------------------

  # The rerolls the attacker's own Conditions lay on its attack roll
  # ([{ name:, scope: }]), as its Feats ease them: Blind Fight turns blind's
  # every-Success reroll into every Ace.
  def ease_rerolls(accessor, rerolls)
    eased = effects(accessor, 'attack_reroll').to_h { |_, e| [e['condition'].to_s, e['scope'].to_s] }
    rerolls.map { |r| eased[r[:name].to_s] == 'criticals' ? r.merge(scope: 'criticals') : r }
  end

  # ---- Other ------------------------------------------------------------------

  def toxicity_reduction(accessor) = total(accessor, 'toxicity_reduction')

  def temp_hp_duration_factor(accessor)
    effects(accessor, 'temp_hp_duration').map { |_, e| e['multiply'].to_i }.max || 1
  end

  # Combat Pool dice a draw costs the Creature, given the usual cost.
  def draw_cost(accessor, piece, cost)
    return cost unless piece
    kind = piece[:thrown] ? 'thrown' : 'ammunition'
    costs = effects(accessor, 'draw').select { |_, e| Array(e['pieces']).map(&:to_s).include?(kind) }
                                     .map { |_, e| e['set'].to_i }
    ([cost] + costs).min
  end
end
