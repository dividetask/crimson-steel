# Damage reactions (docs/project/action_flow.md → Damage reactions): once the
# DM's first Confirm shows a hit's damage (a weapon attack or a Spell), every
# creature on the hurt one's side with Healing Word and its reaction still free
# is asked whether to cast it, and the hurt creature whether to use Danger
# Sense / Primal Tenacity, or Karthak's Resolve (a free action, so even after
# it defended). Phone players answer and roll on their phones; the DM answers
# for the rest on the damage screen. The DM's Commit applies what was answered
# by then: no answer counts as no.
helpers do
  KARTHAKS_RESOLVE = "Karthak's Resolve".freeze

  def damage_none_option
    { value: 'none', label: 'No reaction', summary: 'No reaction', group: 'none', group_label: 'No reaction',
      dice: nil, disabled: false }
  end

  # +damaged+: [{ id:, defended: }] — each creature the action is about to hurt,
  # and whether it already spent its reaction defending (Block, Dodge…).
  def damage_reaction_offers(flow, damaged, attacker_id)
    rmin = Encounter::Config.reaction_action_minimum
    offers = {}
    damaged.each do |d|
      target = encounter_state.combatant(d[:id].to_i) or next
      side = creature_is_pc?(target[:creature_id])
      tname = tracker_name(target)
      encounter_state.combatants.each do |c|
        next if c[:id] == attacker_id.to_i
        next unless (encounter_state.creature_can_act?(c[:id]) rescue true)
        next unless creature_is_pc?(c[:creature_id]) == side
        acc = Creatures.lookup(c[:creature_id]) rescue nil
        next unless acc
        self_hit = c[:id] == target[:id]
        offer = offers[c[:id]] ||= { id: c[:id], name: tracker_name(c), claimed: prompt_claimed?(c[:id]),
                                     options: [damage_none_option], hw_roll: nil, karthak: false }
        offer[:karthak] ||= self_hit && karthak_eligible?(c, acc, attacker_id)
        can_react = (encounter_state.creature_can_react?(c[:id]) rescue true) &&
                    !flow.reaction_spent_before_damage?(c[:id]) && !(self_hit && d[:defended])
        next unless can_react
        mana_left = combatant_mana_left(c[:creature_id], acc)
        if (hw = healing_word_version(c)) && (mana_left.nil? || mana_left >= hw[:mana_cost])
          spec = healing_word_roll_spec(c, acc, hw)
          pool = (encounter_state.combat_pool_remaining(c[:id]) rescue 0).to_i
          top = [pool, spec['dice_cap'].to_i].min
          on = self_hit ? 'yourself' : tname
          (rmin..top).each do |n|
            offer[:options] << { value: "hw|#{target[:id]}|#{n}", label: "#{n} dice",
                                 summary: "#{hw[:spell_name]} on #{on} — #{n} dice (#{hw[:mana_cost]} mana)",
                                 group: "hw:#{target[:id]}", group_label: "#{hw[:spell_name]} on #{on}",
                                 dice: n, disabled: false }
          end
          offer[:hw_roll] ||= spec if top >= rmin
        end
        next unless self_hit
        abilities = granted_ability_names(acc)
        POST_ROLL_REACTIONS.each do |key, name|
          next unless abilities.include?(name)
          next if name == 'Primal Tenacity' && !creature_raging?(c[:creature_id])
          cost = reaction_mana_cost(name)
          next unless mana_left.nil? || mana_left >= cost
          offer[:options] << { value: "#{key}|#{target[:id]}", label: name, summary: "#{name} (#{cost} mana)",
                               group: key, group_label: name, dice: nil, disabled: false }
        end
      end
    end
    offers.values.select { |o| o[:options].size > 1 || o[:karthak] }
  end

  # Healing Word's casting Roll: the caster's best of its Skills, and of the
  # casting Skill of the class that taught it. A domain's Spell never lists
  # Invocation, and its Cleric still casts it with that
  # (abilities_design.md → domains).
  def healing_word_roll_spec(combatant, acc, hw)
    skills = Array((Abilities.lookup('Healing Word') rescue nil)&.dig('skills'))
    klass = spell_source_classes(acc)[hw[:spell_name].to_s]
    skills |= [class_casting_skill(acc, klass, hw[:spell_name])].compact if klass
    skills = ['healing'] if skills.empty?
    best = skills.map { |s| [s, roll_inputs_for(acc, s)] }
                 .max_by { |_, ri| [ri[:dice_cap].to_i, Array(ri[:competency_modifier])[1].to_i] }
    skill, ri = best
    bpl = []
    bpl << ri[:competency_modifier] if ri[:competency_modifier]
    tier = (acc.tier rescue 0).to_i
    bpl << ['Inherent', tier] if tier.positive?
    roll = api_roll(hw[:spell_name].to_s, 0, bpl)
    { 'name' => hw[:spell_name].to_s, 'creature_name' => tracker_name(combatant), 'tn' => roll[:tn],
      'starting_value' => roll[:starting_value], 'positive_reroll' => 0, 'negative_reroll' => 0,
      'speed' => 0, 'side' => '', 'what' => "#{Encounter::Special.pretty_skill(skill)} (#{hw[:spell_name]})",
      'bonus' => Array(ri[:competency_modifier])[1].to_i, 'failure_modifier' => DiceResolution.config.failure_modifier, 'dice_cap' => ri[:dice_cap].to_i }
  end

  # Karthak's Resolve: known, paid for, and only against a higher-Tier attacker
  # or when surrounded (talents.yaml → Karthak's Resolve → surrounded).
  def karthak_eligible?(combatant, acc, attacker_id)
    return false unless (acc.granted_abilities rescue []).any? { |g| g[:name] == KARTHAKS_RESOLVE }
    cost = reaction_mana_cost(KARTHAKS_RESOLVE)
    left = combatant_mana_left(combatant[:creature_id], acc)
    return false if left && left < cost
    attacker = encounter_state.combatant(attacker_id.to_i)
    tier = ->(c) { (Creatures.lookup(c[:creature_id])&.tier rescue 0).to_i }
    return true if attacker && tier.(attacker) > tier.(combatant)
    side = creature_is_pc?(combatant[:creature_id])
    rule = (Abilities.catalog.ability(KARTHAKS_RESOLVE)&.dig('surrounded') rescue nil) || {}
    near = combatants_within_squares(combatant[:id], 0)
    enemies = near.count { |id| (c = encounter_state.combatant(id)) && creature_is_pc?(c[:creature_id]) != side }
    ally_gap = Atlas::Config.squares_between_within(rule['no_allies_within_feet'].to_i)
    allies = combatants_within_squares(combatant[:id], ally_gap).count do |id|
      (c = encounter_state.combatant(id)) && creature_is_pc?(c[:creature_id]) == side
    end
    enemies >= rule['adjacent_enemies'].to_i && allies.zero?
  rescue StandardError
    false
  end

  # Combatants whose Token is at most +gap+ squares from this one's on the
  # active Map (0: within 5 feet; 2: within 15 feet). None without a Map.
  def combatants_within_squares(combatant_id, gap_max)
    me = encounter_state.combatant(combatant_id) or return []
    map_id = Atlas.state.active_map_id or return []
    tokens = Atlas.state.list_tokens(map_id: map_id)
    mine = tokens.find { |t| t[:creature_id].to_s == me[:creature_id].to_s } or return []
    gap = ->(a, asz, b, bsz) { [b - (a + asz), a - (b + bsz)].max }
    ids = tokens.select do |t|
      t[:id] != mine[:id] && gap.call(mine[:x], mine[:size], t[:x], t[:size]) <= gap_max &&
        gap.call(mine[:y], mine[:size], t[:y], t[:size]) <= gap_max
    end.map { |t| t[:creature_id].to_s }
    encounter_state.combatants.select { |c| c[:id] != me[:id] && ids.include?(c[:creature_id].to_s) }
                   .reject { |c| (encounter_state.creature_dead?(c[:id]) rescue false) }.map { |c| c[:id] }
  end

  # Ask again for the damage a preview just showed (+damaged+ as for
  # #damage_reaction_offers; empty when nothing is hurt).
  def offer_damage_reactions!(flow, damaged, attacker_id)
    return unless flow
    action_flows.synchronize do
      if damaged.empty?
        flow.clear_damage_offers!
      else
        flow.offer_damage_reactions(damage_reaction_offers(flow, damaged, attacker_id))
      end
    end
  rescue StandardError => e
    warn "offer_damage_reactions!: #{e.class}: #{e.message}"
  end

  # What was answered, per hurt creature: { target_id => { keys: [...],
  # healing_words: [...], karthak: bool } }. Phones' answers come from the
  # flow; the DM's for the others from +dm_picks+ ([{ combatant_id, choice,
  # successes, karthak }]). Only what was offered counts.
  def answered_damage_reactions(flow, dm_picks)
    out = Hash.new { |h, k| h[k] = { keys: [], healing_words: [], karthak: false } }
    return out unless flow&.damage_offers
    phones = flow.damage_answers
    picks = Array(dm_picks).to_h { |x| [x['combatant_id'].to_i, x] }
    flow.damage_offers.each do |o|
      a = if o[:claimed]
            p = phones.fetch(o[:id], {})
            # A Healing Word not rolled yet counts as no answer (the DM confirmed without it).
            choice = p[:choice].to_s.start_with?('hw|') && !p[:rolled] ? nil : p[:choice]
            { choice: choice, successes: p[:successes], karthak: p[:karthak] }
          else
            p = picks[o[:id]] || {}
            { choice: p['choice'], successes: p['successes'], karthak: p['karthak'] }
          end
      if o[:karthak] && a[:karthak]
        out[o[:id]][:karthak] = true
      end
      choice = a[:choice].to_s
      next if choice.empty? || choice == 'none'
      next unless o[:options].any? { |x| x[:value].to_s == choice }
      kind, tid, dice = choice.split('|')
      if kind == 'hw'
        c = encounter_state.combatant(o[:id]) or next
        v = healing_word_version(c) or next
        out[tid.to_i][:healing_words] << v.transform_keys(&:to_s)
                                           .merge('caster_id' => o[:id], 'dice' => dice.to_i, 'successes' => a[:successes].to_i)
      else
        out[tid.to_i][:keys] << kind
      end
    end
    out
  end

  # Karthak's Resolve, used as the damage lands: its +5 lasts the turn.
  def use_karthaks_resolve!(answers)
    answers.each do |tid, a|
      next unless a[:karthak]
      r = encounter_state.use_special_payload('combatant_id' => tid, 'ability' => KARTHAKS_RESOLVE)
      warn "Karthak's Resolve: #{r[:error]}" unless r[:ok]
    end
  end

  # An attack's Commit: the answers become its defender Reactions and Healing Words.
  def apply_attack_damage_reactions!(payload)
    flow = payload['flow_id'] && action_flows.find(payload['flow_id'])
    return unless flow&.damage_offers
    answers = answered_damage_reactions(flow, payload['damage_reactions_dm'])
    use_karthaks_resolve!(answers)
    a = answers[payload['target_id'].to_i]
    payload['defender_reactions'] = (Array(payload['defender_reactions']) + a[:keys]).uniq unless a[:keys].empty?
    payload['healing_words'] = a[:healing_words] unless a[:healing_words].empty?
  end

  # A Spell's Commit: per target, Primal Tenacity's reduction, Danger Sense's
  # resilience, their Mana, and the Healing Words.
  def apply_cast_damage_reactions!(payload)
    flow = payload['flow_id'] && action_flows.find(payload['flow_id'])
    return unless flow&.damage_offers
    answers = answered_damage_reactions(flow, payload['damage_reactions_dm'])
    use_karthaks_resolve!(answers)
    payload['damage_reactions'] = answers.to_h do |tid, a|
      specs = a[:keys].filter_map do |key|
        name = POST_ROLL_REACTIONS[key] or next
        mod = Array((Abilities.catalog.ability(name) rescue nil)&.dig('modifiers')).first || {}
        cost = reaction_mana_cost(name)
        { target: mod['target'].to_s, amount: mod['add'].to_i, cost: cost }
      end
      [tid.to_s, { 'reduce' => specs.select { |s| s[:target] == 'damage_reduction' }.sum { |s| s[:amount] },
                   'resilience' => specs.select { |s| s[:target] == 'damage_resilience' }.sum { |s| s[:amount] },
                   'mana' => specs.map { |s| { 'id' => tid, 'amount' => s[:cost] } },
                   'healing_words' => a[:healing_words] }]
    end
  end

  # The creatures a Spell preview hurts: [{ id:, defended: }].
  def cast_damaged_targets(result, payload)
    defended = Array(payload['targets']).to_h do |t|
      [t['id'].to_i, !(t.dig('defense', 'choice').to_s.empty? || t.dig('defense', 'choice').to_s == 'none')]
    end
    Array(result[:targets]).filter_map do |t|
      hurt = Array(t[:effects]).any? { |e| e[:kind].to_s == 'damage' && e[:amount].to_i.positive? }
      { id: t[:id].to_i, defended: defended[t[:id].to_i] || false } if hurt
    end
  end
end
