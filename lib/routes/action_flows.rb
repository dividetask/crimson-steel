# Player-driven attacks (docs/project/action_flow.md, lib/action_flow.rb).
#
# Players (Android app, lib/routes/api.rb identification): the attacker asks
# for an attack with a target; every Combatant with a choice answers its prompt
# on its own phone (defense, ally shield, Luck, then the dice). The DM approves
# each answer — or answers on the owner's behalf — on the Encounter page's
# "Player actions" panel, then finishes the attack in the pre-filled Attack
# builder, which commits through the usual /encounter/resolve_attack.

helpers do
  def action_flows = ActionFlows.instance

  def flow_names
    encounter_state.combatants.to_h { |c| [c[:id], tracker_name(c)] }
  end

  # Combatant ids played by this device's assigned Character.
  def my_combatant_ids(acc)
    return acc if acc.is_a?(Array) # the DM tablet's: every creature no phone plays
    encounter_state.combatants.select { |c| c[:creature_id].to_s == acc.id.to_s }.map { |c| c[:id] }
  end

  # A hidden creature's action stays off the tablets of the players with no
  # part in it (docs/project/scenes.md → Hidden creatures). The DM tablet
  # plays the creature, so it always has one.
  def flow_unseen?(flow, mine) = flow.unseen? && !flow.part_of?(mine)

  # A prompt for a phone: what is asked, the options (grouped), or the roll.
  def flow_prompt_view(flow, t, viewer_ids = [t['owner_id']])
    what = "#{flow.actor_name} #{flow_verb(flow)}: #{flow.summary}."
    title, body =
      case t['step']
      when 'defense'      then ['Choose your defense', what]
      when 'ally_defense' then ["Shield #{flow.name_of(flow.target_id)}?", what]
      when /\Aluck:/      then [t['luck_title'] || 'Use your luck?', what]
      when /\Ainspire:/   then ["Inspire #{flow.name_of(flow.target_id)}? (Timely Inspiration)", what]
      when /\Areaction:/  then ["#{t.dig('reaction', 'ability')}? (your reaction)", what]
      when /\Adamage:/    then ['Reduce the damage? (your reaction)', damage_prompt_body(flow)]
      when /\Akarthak:/   then ["Use Karthak's Resolve? (free action)", damage_prompt_body(flow)]
      when /\Aroll:/      then ["Roll #{t.dig('roll', 'name')}", what]
      else [t['label'] || t['step'].to_s, what]
      end
    visible = t['kind'] != 'roll' || flow.visible_to?(t, viewer_ids)
    # A DM roll not yet approved: the owner still sees their Roll button.
    status = visible ? t['status'] : 'waiting'
    view = { flow_id: flow.id, task_id: t['id'], kind: t['kind'], step: t['step'], title: title, body: body,
             status: status, summary: visible ? t['summary'] : nil,
             # "Garroth Vask Attacks Wolf with Great Sword" — the prompt's heading.
             action_line: flow.title_line(viewer_ids), luck_remaining: t['luck_amount'] }
    if t['kind'] == 'roll'
      view[:roll] = t['roll'].slice('name', 'dice_count', 'tn', 'starting_value', 'positive_reroll', 'negative_reroll',
                                    'condition_reroll', 'condition_reroll_label', 'failure_modifier', 'critical_modifier',
                                    'fumble_threshold')
      # The DM's fudge, if any: the phone lands its dice in that band (never shown).
      view[:roll]['fudge'] = t['fudge'] if t['fudge']
      # Not approved by the DM yet: the phone waits to roll.
      if flow.locked?(t)
        view[:roll]['locked'] = true
        view[:waiting_for] = 'Waiting on the DM'
      end
      view[:result] = t['value'] if t['value'] && visible
      # Everyone's roll in this action, so the player sees the whole picture
      # (and each phone can show the others' dice rolling as they arrive).
      # A roll the DM has not approved is shown as not rolled.
      flavor = nil
      view[:all_rolls] = flow.public_roll_overview(viewer_ids).map do |r|
        r = r.except(:claimed, :by).merge(color: roll_color(r[:owner_id]))
        # A weapon's extra dice: flavored by its enchantment, plain (Enhancement) without one.
        r[:extra] ? r.merge(flavor: (flavor ||= weapon_flavor_view(flow))) : r
      end
      view[:headline] = flow.headline(viewer_ids)
    else
      view[:options] = flow.options_for(t)
      # No defense left to pick: the card says why, and Confirm answers No defense.
      if t['step'] == 'defense'
        real = view[:options].reject { |o| (o[:group] || o['group']).to_s == 'none' }
        view[:cannot] = if real.empty? then 'Cannot dodge (flatfooted)'
                        elsif real.all? { |o| o[:disabled] || o['disabled'] } then 'Cannot dodge (no dice)'
                        end
      end
    end
    view
  end

  # The enchantment of the weapon an attack declared, for its extra dice on the Pending Roll card:
  # { type:, label:, note: } — note says what the Damage Type does. An unenchanted weapon's extra
  # dice are Enhancement dice: { type: nil, label: 'Enhancement', note: nil }.
  def weapon_flavor_view(flow)
    c = encounter_state.combatant(flow.actor_id)
    type = flow.declared_weapon_type
    w = c && type && attack_weapons(c).find { |x| x[:item_type].to_s == type }
    ench = w && w[:enchantment]
    return { type: nil, label: 'Enhancement', note: nil } unless ench
    dt = ench[:damage_type].to_s.downcase
    # Glorious dice keep the weapon's own type: they go by the enchantment's name.
    label = ench[:only_vs_higher_tier] ? ench[:label].to_s : dt.capitalize
    { type: dt, label: label, note: damage_type_note(dt, ench) }
  rescue StandardError
    { type: nil, label: 'Enhancement', note: nil }
  end

  # A Damage Type's rules in a line, from its mechanics (encounter_config.yaml → damage_types).
  def damage_type_note(dt, ench = {})
    name = dt.capitalize
    parts = Encounter::Severity.resolve_type(dt)[:mechanics].filter_map do |m|
      case m['kind']
      when 'damage_bonus' then "#{name} always does #{m['amount']} more damage"
      when 'reduce_bleeding' then "#{name} reduces Bleeding by #{m['constant']} + its damage"
      when 'no_weapon_bleed' then "#{name} inflicts no Bleeding"
      when 'critical_value' then "#{name}: each Ace counts as #{m['amount']} Successes"
      when 'inflict' then "#{name} #{ItemMechanics.inflicts(m)}"
      when 'corrode_armor' then "#{name} damages the target's armor"
      when 'apply_acid_counter' then "#{name} adds its damage to the target's Pain"
      when 'circumstance_against' then "#{name} gains +#{m['amount']} Circumstance against #{m['armor']} armor"
      when 'upgrade_severity' then "#{name} damage is #{m['to'].to_s.capitalize} against #{m['when'].to_s.split(':').last}"
      end
    end
    parts << "the dice are rolled only against a higher Tier" if ench[:only_vs_higher_tier]
    parts << "their damage is multiplied by #{ench[:multiplier]}" if ench[:multiplier].to_i > 1
    parts.empty? ? nil : parts.join('; ').then { |t| t[0].upcase + t[1..] }
  end

  # "Wolf hits Lira Duskmoor for 7." — the damage a damage reaction answers.
  def damage_prompt_body(flow)
    hurt = Array(flow.damage_offers).flat_map { |o| o[:options].filter_map { |x| x[:value].to_s.split('|')[1] } }.uniq
    names = hurt.map { |id| flow.name_of(id.to_i) }
    names = [flow.name_of(flow.target_id)] if names.empty? && flow.target_id
    what = flow.summary.to_s.strip
    "#{flow.actor_name}#{what.empty? ? '' : " (#{what})"} is about to hurt #{names.join(', ')}."
  end

  # One line per step for the actor's own status view (nothing the DM has
  # not shared).
  def flow_status_view(flow)
    mine = [flow.actor_id]
    { flow_id: flow.id, kind: flow.kind, category: flow.category, stage: flow.stage, summary: flow.summary, blocking: flow.blocking?,
      pool_cost: flow.declared_pool_cost, mana_cost: flow.mana_cost.to_i,
      tasks: flow.tasks.reject { |t| t['kind'] == 'declare' }.map do |t|
        shown = t['kind'] != 'roll' || flow.visible_to?(t, mine)
        view = { step: t['step'], owner: t['owner_name'], status: shown ? t['status'] : 'waiting', summary: shown ? t['summary'] : nil }
        # A roll's dice, to draw them coloured by result.
        if t['kind'] == 'roll' && shown && t['value']
          v = t['value']
          view.merge!(dice: v['dice'], rerolled: v['rerolled'], final: v['final'], successes: v['successes'],
                      tn: t.dig('roll', 'tn'), starting_value: t.dig('roll', 'starting_value'))
        end
        view
      end }
  end

  # The dice colour of a Roll's owner: a player Character's own colour, or
  # the DM's for everyone else (docs/project/dice_colors.md).
  def roll_color(owner_id)
    c = owner_id && encounter_state.combatants.find { |x| x[:id] == owner_id }
    who = c && creature_is_pc?(c[:creature_id]) ? c[:creature_id] : DiceColors::DM
    DiceColors.instance.hex_for(who)
  end

  # A Combatant whose Character is assigned to a phone: its choices and dice
  # go to that phone. Everyone else's are the DM's.
  # ActionFlow#sync!'s +traits+: a Combatant's Methodical
  # for a Skill (feats.yaml → Skill Feats).
  def flow_traits
    lambda do |combatant_id, skill|
      c = encounter_state.combatants.find { |x| x[:id] == combatant_id.to_i } or return nil
      acc = Creatures.lookup(c[:creature_id]) or return nil
      key = skill == :dodge ? Feats.dodge_proficiency(acc) : skill.to_s
      { fumble_threshold: Feats.fumble_threshold(acc, key) }
    end
  end

  def claimed_combatant?(combatant_id)
    c = encounter_state.combatants.find { |x| x[:id] == combatant_id.to_i }
    return false unless c
    return false unless creature_is_pc?(c[:creature_id])
    DeviceRegistry.instance.list.any? { |d| d['character_id'].to_s == c[:creature_id].to_s } ||
      (DeviceRegistry.instance.any_shared? && shared_character_ids.include?(c[:creature_id].to_i))
  end

  # Prompts waiting on this device's Character (its turn or not), from the
  # builders open on the DM's page.
  # Kesser's Gambit (a Roll Table reaction) on any attack or spell roll, once
  # the actor's dice are up: offered to every other phone player who holds it,
  # has not used their reaction on this action, and can pay for it.
  def offer_reactions!(flow)
    return unless %w[attack cast item].include?(flow.kind)
    return unless flow.roll_tasks.any? { |t| %w[attacker caster].include?(t.dig('roll', 'roll_id')) }
    rmin = Encounter::Config.reaction_action_minimum
    encounter_state.combatants.each do |c|
      next if c[:id] == flow.actor_id || flow.reaction_offered?(c[:id]) || flow.reaction_used?(c[:id])
      next unless claimed_combatant?(c[:id])
      acc = (Creatures.lookup(c[:creature_id]) rescue nil) or next
      found = roll_table_reaction_for(acc, c[:creature_id]) or next
      pool = (encounter_state.combat_pool_remaining(c[:id]) rescue 0).to_i
      cost = reaction_mana_cost(found[:ability])
      mana = combatant_mana_left(c[:creature_id], acc)
      info = roll_table_channel_info(acc, c[:creature_id])
      top = [pool, info[:dice_cap].to_i].min
      next if top < rmin || (mana && mana < cost)
      roll = api_roll(found[:ability].to_s, 0, info[:bpl])
      spec = { 'name' => found[:ability].to_s, 'creature_name' => tracker_name(c), 'tn' => roll[:tn],
               'starting_value' => roll[:starting_value], 'positive_reroll' => 0, 'negative_reroll' => 0,
               'speed' => 0, 'side' => '', 'what' => "#{Encounter::Special.pretty_skill(info[:skill])} (channel)",
               'bonus' => (info[:bpl].find { |b| b[0] == 'Competency' } || [nil, 0])[1].to_i, 'failure_modifier' => DiceResolution.config.failure_modifier }
      flow.offer_reaction(c[:id], ability: found[:ability].to_s, mana_cost: cost, dice: (rmin..top).to_a, roll: spec)
    end
  rescue StandardError => e
    warn "offer_reactions!: #{e.class}: #{e.message}"
  end

  def my_prompts(acc)
    mine = my_combatant_ids(acc)
    # A player's own saves before their turn starts come first; the DM
    # tablet's (+acc+ its Combatant ids) are rolled without dice.
    saves = acc.is_a?(Array) ? [] : turn_save_prompts(acc) + area_save_prompts(acc)
    # A prompt stays until the builder moves on, closes, or the action ends —
    # however long the player takes (a DM page in a background tab syncs
    # less often, but its prompts stay).
    saves + action_flows.active.select { |f| f.stage == 'builder' }.flat_map do |f|
      tasks = f.tasks.select do |t|
        next false unless mine.include?(t['owner_id'])
        next false if t['step'].start_with?('reaction:', 'damage:', 'karthak:') && t['status'] == 'approved' # answered
        t['kind'] == 'choice' || (t['kind'] == 'roll' && t['claimed'])
      end
      views = tasks.map { |t| flow_prompt_view(f, t, mine) }
      early = !acc.is_a?(Array) && early_roll_view(f, mine)
      early ? [early] + views : views
    end
  end

  # The actor's roll card before the builder reaches its Rolls: their dice,
  # TN unknown, Roll not yet possible, and what it waits on
  # (action_flow.md → Waiting roll card).
  def early_roll_view(flow, mine)
    return nil unless mine.include?(flow.actor_id) && %w[attack cast].include?(flow.kind)
    return nil if flow.roll_tasks.any? { |t| t['owner_id'] == flow.actor_id }
    dice = flow.declared_dice or return nil
    { flow_id: flow.id, task_id: "early:#{flow.id}", kind: 'roll', step: 'roll:early', title: "Roll #{flow.action_name}",
      body: '', status: 'waiting', summary: nil, action_line: flow.title_line(mine),
      headline: flow.headline(mine), waiting_for: flow.waiting_text,
      roll: { 'name' => flow.action_name, 'dice_count' => dice, 'tn' => 0, 'starting_value' => 0,
              'positive_reroll' => 0, 'negative_reroll' => 0, 'locked' => true, 'tn_unknown' => true },
      all_rolls: [] }
  end

  # What the DM committed lately, for every phone: shown once each.
  def news_view(acc)
    mine = my_combatant_ids(acc)
    action_flows.recent_done.reject { |f| flow_unseen?(f, mine) }.map do |f|
      { flow_id: f.id, text: f.outcome, yours: mine.include?(f.actor_id) }
    end
  end

  # The one thing every screen shows under whose turn it is (action_flow.md →
  # Latest): the newest of an action with dice (under way or committed), an
  # action committed without dice, a public roll, damage no action dealt
  # (Burning, a fall) and a turn's saves. A newer one replaces it; a turn
  # ending clears it. +mine+: the viewer's Combatant ids. nil when nothing.
  def latest_view(mine, dm: false)
    since = action_flows.cleared_at
    found = []
    flows = action_flows.active.select { |f| f.stage == 'builder' && f.roll_tasks.any? } + action_flows.recent_done(3600)
    flows.uniq(&:id).each do |f|
      at = [f.created_at, f.shared_at, f.finished_at].compact.max.to_f
      next if at <= since || flow_unseen?(f, mine)
      rolls = f.public_roll_overview(mine).map { |r| r.except(:claimed, :by).merge(color: roll_color(r[:owner_id])) }
      done = f.status == 'done'
      next if rolls.empty? && !done
      text = done ? f.outcome : recent_cannot_line(f, mine)
      found << [at, { flow_id: f.id, action_line: f.title_line(mine), headline: f.headline(mine), rolls: rolls,
                      done: done, text: text.to_s.empty? ? nil : text, yours: mine.include?(f.actor_id) }]
    end
    scene = encounter_state.current_scene_id
    unseen = hidden_combatant_ids
    RollLog.store.recent(20).each do |e|
      next if e['at'].to_f <= since || e['scene_id'] != scene || (e['dm_only'] && !dm)
      v = history_check_view(e, mine.include?(e['creature_id'].to_i), dm: dm)
      found << [e['at'].to_f, v.merge(action_line: v[:text], headline: v[:text], done: true, text: nil)]
    end
    DamageFeed.recent.each do |e|
      # An action's damage is in its own line.
      next if e[:by_id] || e[:at].to_f <= since
      next if !dm && unseen.include?(e[:target_id])
      amounts = e[:damage].map { |d| "#{d[:amount]} #{d[:type]}".strip }.join(' + ')
      text = "#{e[:by]} did #{amounts} damage to #{e[:target]}"
      text += " (#{e[:afflictions].join(', ')})" if e[:afflictions].any?
      found << [e[:at].to_f, { flow_id: "damage-#{e[:id]}", action_line: '', headline: '', rolls: [], done: true, text: text,
                               yours: mine.include?(e[:target_id]) }]
    end
    turn_save_feed.recent(action_flows.clears).each do |e|
      found << [e[:at].to_f, { flow_id: e[:flow_id], action_line: e[:action_line], headline: e[:action_line],
                               rolls: e[:rolls], done: true, text: nil, yours: false }]
    end
    found.max_by(&:first)&.last
  end

  # An attack still under way whose target had no defense to pick, from the
  # viewer's side: "Banshee is attacking you, you cannot dodge (Flatfooted)".
  def recent_cannot_line(f, mine)
    why = f.runner && f.runner[:cannot_why] or return nil
    you = ->(id) { mine.include?(id) }
    target = you.(f.target_id) ? 'you' : f.name_of(f.target_id)
    return "#{target.capitalize} cannot defend (#{why})" unless f.kind == 'attack'
    actor = you.(f.actor_id) ? 'You are' : "#{f.actor_name} is"
    "#{actor} attacking #{target}, #{target} cannot dodge (#{why.capitalize})"
  end

  # Damage dealt in the last minute, for every phone's damage cards
  # (action_flow.md → Damage cards): "Garroth Vask did 7 slashing damage to Wolf".
  def damage_view(acc)
    return [] unless api_in_combat?
    mine = my_combatant_ids(acc)
    now = Time.now
    DamageFeed.recent(now).map do |e|
      amounts = e[:damage].map { |d| "#{d[:amount]} #{d[:type]}".strip }.join(' + ')
      { id: e[:id], text: "#{e[:by]} did #{amounts} damage to #{e[:target]}",
        afflictions: e[:afflictions], age_seconds: (now - e[:at]).to_i,
        yours: mine.include?(e[:target_id]) || mine.include?(e[:by_id]) }
    end
  end

  # Every committed action, newest first, for the phone's History: what it
  # did, and its Rolls as this player was shown them. A Roll that was never
  # shared stays out — the commit does not reveal it.
  def history_view(acc)
    mine = my_combatant_ids(acc)
    flows = action_flows.history.reject { |f| flow_unseen?(f, mine) }.map do |f|
      rolls = f.public_roll_overview(mine).select { |r| r[:final] }
               .map { |r| r.except(:claimed, :by).merge(color: roll_color(r[:owner_id])) }
      [f.finished_at.to_f, { flow_id: f.id, text: f.outcome, action_line: f.title_line(mine), round: f.round,
                             yours: mine.include?(f.actor_id), rolls: rolls }]
    end
    mine_pcs = encounter_state.combatants.select { |c| mine.include?(c[:id]) }.map { |c| c[:creature_id].to_s }
    checks = RollLog.store.recent(50).reject { |e| e['dm_only'] && !acc.is_a?(Array) }.map { |e| [e['at'].to_f, history_check_view(e, mine_pcs.include?(e['creature_id'].to_s))] }
    (flows + checks).sort_by { |at, _| -at }.first(50).map(&:last)
  end

  # A public roll (the Roll Log: a tablet's public check, or the DM's group
  # check) as a History entry. A Lore check keeps its TN to the DM.
  def history_check_view(e, yours, dm: false)
    lore = !dm && e['roll_name'] == 'Lore check'
    bonus = Array(e['bonus_penalty_list']).sum { |_, v| v.to_i }
    dois = e['dois'].to_i
    outcome = DiceResolution.outcome_label(dois, e['fumble_threshold'])
    { flow_id: "roll-#{e['id']}", text: "#{e['creature_name']}: #{e['roll_name']} — #{outcome} (#{dois})",
      action_line: '', round: nil, yours: yours,
      rolls: [{ task_id: "roll-#{e['id']}", owner: e['creature_name'], name: e['roll_name'], what: e['roll_name'],
                bonus: lore ? 0 : bonus, dice_count: e['dice_count'], tn: lore ? 0 : e['tn'],
                starting_value: lore ? 0 : e['starting_value'], positive_reroll: 0, negative_reroll: 0,
                status: 'approved', summary: nil, dice: e['dice'], rerolled: nil, final: e['dice'], successes: dois,
                color: DiceColors.instance.hex_for(e['creature_id']) }] }
  end

  # What a committed action did, in a line for every phone.
  # The Combatants taken out by damage now (Dying, Dead, or unable to act).
  def downed_ids
    encounter_state.combatants.map { |c| c[:id] }.select { |id| (encounter_state.down_from_damage?(id) rescue false) }
  end

  # "Half-Orc Soldier collapses from their wounds." for each creature this
  # action took out (+before+: #downed_ids before it), nil when none.
  def down_line(before)
    es = encounter_state
    lines = (downed_ids - before).filter_map do |id|
      c = es.combatant(id) or next
      (es.creature_dead?(id) rescue false) ? "#{tracker_name(c)} is killed." : "#{tracker_name(c)} collapses from their wounds."
    end
    lines.empty? ? nil : lines.join(' ')
  end

  def attack_outcome(flow, result, downed: nil)
    target = flow.target_id ? flow.name_of(flow.target_id) : 'the target'
    weapon = flow.action_name
    dmg = result[:damage].to_i
    line = if result[:rend_held]
             "#{flow.actor_name} hit #{target} with #{weapon}; the damage lands with the next claw (Rend)"
           elsif dmg.positive?
             major = (result[:severity_map] || {})[:major].to_i
             verb = major.positive? ? 'critically hit' : 'hit'
             "#{flow.actor_name} #{verb} #{target} with #{weapon} for #{dmg} #{result[:damage_type]} damage".squeeze(' ') +
               (major.positive? ? " (#{major} major damage)" : '')
           elsif result[:hit]
             "#{flow.actor_name} hit #{target} with #{weapon}, but did no damage"
           else
             "#{flow.actor_name} missed #{target} with #{weapon}"
           end
    extras = Array(result[:rider_outcomes]).filter_map do |o|
      amt = (o[:damage] || o[:amount]).to_i
      "#{o[:label]} #{amt}" if amt.positive?
    end
    line += " (#{extras.join(', ')})" unless extras.empty?
    ["#{line}.", downed].compact.join(' ')
  end

  def break_free_outcome(flow, result)
    held = condition_label(result[:condition]).downcase
    if result[:saved]
      return "#{flow.actor_name} failed the save: still #{held}." unless result[:freed]
      left = result[:leaves] ? "#{condition_label(result[:leaves]).downcase} instead of #{held}" : "no longer #{held}"
      return "#{flow.actor_name} saved: #{left}."
    end
    return "#{flow.actor_name} did not break free: still #{held}." unless result[:freed]
    left = result[:leaves] ? "#{condition_label(result[:leaves]).downcase} instead of #{held}" : "no longer #{held}"
    "#{flow.actor_name} broke free: #{left}."
  end

  def cast_outcome(flow, result)
    spell = result[:spell] || flow.action_name
    # A Long Cast is only begun: its casting time, as it was rolled.
    if result[:begun]
      time = result.dig(:sustain, :time)
      return "#{flow.actor_name} begins casting #{spell}#{": #{Encounter::Cast.casting_time_text(time)}" if time}."
    end
    # A held Spell channeled on its caster's turn; a cone is aimed again
    # (encounter_design.md → Channel a held Spell, An aimed cone).
    if result[:channeled]
      return result[:aimed] ? "#{flow.actor_name} aims #{spell} again." : "#{flow.actor_name} channels #{spell}."
    end
    verb = flow.kind == 'item' ? 'used' : 'cast'
    target = flow.target_id ? " on #{flow.name_of(flow.target_id)}" : ''
    count = draw_count_text(result)
    "#{flow.actor_name} #{verb} #{spell}#{target}#{": #{count}" if count}.#{oversaturated_text(flow, result)}"
  end

  # A healing Spell does an Oversaturated target no good (conditions_design.md
  # → Magic toxicity): the DM and the players are told.
  def oversaturated_text(flow, result)
    names = Array(result[:targets]).select { |t| t[:oversaturated] }.map { |t| flow.name_of(t[:id]) }
    names.empty? ? '' : " It restored nothing to #{names.join(', ')}: too much magic toxicity."
  end

  # "3 spirits": how many draws a committed cast made on its Roll Tables.
  # The players are told the count and never what was drawn
  # (encounter_design.md → Roll Tables of a Spell).
  def draw_count_text(result)
    tables = Array(result.dig(:roll_tables, :tables))
    return nil if tables.empty? || result[:draws].nil?
    n = Array(result[:draws]).size
    noun = Abilities.catalog.config.roll_table_draw_name(tables.first) || 'draw'
    "#{n.zero? ? 'no' : n} #{noun}#{'s' unless n == 1}"
  end

  # Every action with Rolls on the table, for every phone in combat — the
  # ones in progress in a builder and the ones confirmed in the last
  # minutes — so a player sees the action even when they roll nothing in it
  # (and can watch its dice again). Only what the viewer may see.
  def action_views(acc)
    mine = my_combatant_ids(acc)
    flows = action_flows.active.select { |f| f.stage == 'builder' && f.roll_tasks.any? } + action_flows.recent_shared
    # An action with no dice (a no-roll Cast such as Standard Spiritual Shield) is left out.
    flows.uniq(&:id).filter_map do |f|
      next if flow_unseen?(f, mine)
      rolls = f.public_roll_overview(mine).map { |r| r.except(:claimed, :by).merge(color: roll_color(r[:owner_id])) }
      next if rolls.empty?
      # done: committed — nothing more happens in it, so the phone lets its card be closed.
      { flow_id: f.id, action_line: f.title_line(mine), headline: f.headline(mine), rolls: rolls, done: f.status == 'done' }
    end + shared_turn_saves.map { |s| s.except(:version) }
  end

  # Actions whose Rolls the DM shared (Confirm) in the last minutes: every
  # phone in combat throws their dice once, as if just rolled.
  def shared_actions(acc)
    mine = my_combatant_ids(acc)
    action_flows.recent_shared.filter_map do |f|
      next if flow_unseen?(f, mine)
      rolls = f.public_roll_overview(mine).select { |r| r[:final] }.map do |r|
        r.except(:claimed, :by).merge(color: roll_color(r[:owner_id]))
      end
      next if rolls.empty?
      { flow_id: f.id, version: f.shared_version, action_line: f.title_line(mine), rolls: rolls }
    end + shared_turn_saves.map { |s| s.except(:headline, :done) }
  end

  # The DM approves a request (from the panel or the DM tablet): it opens in
  # its builder on the Encounter page, or — an Ability with no builder — is
  # used at once. Returns the refusal, or nil.
  # +server+: approved on the DM tablet, so its builder runs on the server
  # (lib/routes/server_flows.rb) and no page is needed.
  def approve_flow!(f, task_id, fudge = nil, circumstance: nil, modifier: nil, server: false)
    action_flows.synchronize do
      f.request_fudge = fudge if fudge
      f.request_circumstance = circumstance if circumstance
      f.request_modifier = modifier if modifier
      f.approve(task_id)
    end
    return commit_plain_cast!(f) if plain_cast_flow?(f) && !encounter_state.combat_active?
    unless f.kind == 'special' && f.blob.nil?
      start_server_flow!(f) if server
      return nil
    end
    result = if f.ability.to_s == 'End Rage'
               encounter_state.end_rage(f.actor_id)
             else
               encounter_state.use_special_payload('combatant_id' => f.actor_id, 'ability' => f.ability.to_s)
             end
    return "#{f.ability}: #{result[:error]}" unless result[:ok]
    Conditions.store.persist!
    f.done!("#{f.actor_name} used #{f.ability}.", round: encounter_state.round_label)
    nil
  rescue ArgumentError => e
    e.message
  end

  # A Spell cast with no roll at all (Spiritual Shield, Ward): nothing to
  # fudge, and out of combat the DM's Approve casts it, as Rage is used
  # (author, 2026-12-16).
  def plain_cast_flow?(f)
    return false unless f.kind == 'cast'
    name = f.declared['spell'].to_s
    return false if name.empty?
    return true if name.match?(WAND_KEY)
    base, axis = spell_base_axis(name)
    !item_cast_requires_roll?(base, axis)
  rescue StandardError
    false
  end

  def commit_plain_cast!(f)
    name = f.declared['spell'].to_s
    target = f.declared['target'].to_s
    target_id = target.match?(/\A\d+\z/) ? target.to_i : f.actor_id
    payload = { 'commit' => true, 'spell_name' => name,
                'caster' => { 'id' => f.actor_id, 'dice' => 0, 'speed' => 0, 'successes' => 0 },
                'targets' => [{ 'id' => target_id }] }
    why = claim_recharge!(payload)
    return why if why
    on_wand = payload['recharge']
    name = payload['spell_name']
    enrich_cast_payload!(payload)
    why = claim_cast_wand!(payload)
    return why if why
    info = (CreatureSheet.spell_info(name) rescue nil) || {}
    buff = self_buff_effects(info[:base] || name, info[:tier])
    Array(payload['targets']).each { |t| t['effects'] = Array(t['effects']) + buff } unless buff.empty?
    result = encounter_state.resolve_cast_payload(payload)
    return "#{name}: #{result[:error] || 'could not be cast'}" unless result[:committed]
    settle_wands!(payload)
    grant_defend_reaction!(payload) rescue nil
    encounter_state.spend_combat_pool(f.actor_id, f.declared_pool_cost) if f.declared_pool_cost.positive?
    Conditions.store.persist!
    on = on_wand ? " on #{on_wand['name']}" : target_id == f.actor_id ? '' : " on #{flow_names[target_id]}"
    f.done!("#{f.actor_name} cast #{name}#{on}.", round: encounter_state.round_label)
    nil
  end

  def flow_and_task!(flow_id, task_id)
    f = action_flows.find(flow_id)
    halt 404, JSON.generate(ok: false, error: 'unknown action') unless f && f.active?
    t = f.task(task_id)
    halt 404, JSON.generate(ok: false, error: 'unknown step') unless t
    [f, t]
  end

  # Run a DM action on a flow, then go back to the page. A refused action
  # (e.g. approving twice) is shown once on the panel.
  def flow_dm_action(&block)
    halt 403 unless dm?
    f = action_flows.find(params[:id])
    halt 404 unless f
    begin
      action_flows.synchronize { block.call(f) }
    rescue ArgumentError => e
      session[:flow_error] = e.message
    end
    redirect(request.referer || '/encounter')
  end

  # Create a Cast or Item flow from a player's request (+opt+ is the turn
  # option). Returns [flow, error].
  def start_cast_flow(combatant, opt, dice, target_id, skill: nil)
    item = opt[:kind] == 'item'
    reacting = !!opt[:reacts] && encounter_state.acting_combatant_id != combatant[:id]
    blob = item ? item_builder_blob(combatant) : cast_builder_blob(combatant, reaction: reacting)
    spell_key = opt[:key].sub(/\A(cast|item):/, '')
    step = ->(k) { blob[:steps].find { |st| st[:key] == k } }
    spell = Array(step.call('spell')[:options]).find { |o| o[:value].to_s == spell_key && o[:kind] != 'info' }
    return [nil, 'unknown spell'] unless spell
    return [nil, 'not enough Mana'] if spell[:disabled]

    dice_opts = Array(step.call('dice')[:options_map][spell_key]).reject { |o| o[:kind] == 'info' }
    # The Skill the player picked ("<spell>|<skill>|<dice>"); none, the first.
    unless skill.to_s.empty?
      dice_opts = dice_opts.select { |o| o[:value].to_s.split('|')[-2] == skill.to_s }
      return [nil, 'unknown skill'] if dice_opts.empty?
    end
    n = opt[:dice].empty? ? opt[:pool_cost].to_i : dice.to_i
    dice_opt = dice_opts.find { |o| o[:value].to_s.split('|').last.to_i == n } ||
               (opt[:dice].empty? ? dice_opts.first : nil)
    return [nil, 'choose a dice count'] unless dice_opt
    return [nil, 'not enough Combat Pool'] if dice_opt[:disabled]

    target_opts = Array(step.call('target')[:options_map][spell_key])
    target =
      case opt[:target]
      when 'creature'
        t = target_opts.find { |o| o[:value].to_s == target_id.to_s }
        return [nil, 'choose a target'] unless t
        t[:value].to_s
      else
        # Several creatures the Game Master names in the builder (a cone aimed
        # with no Map): nothing is declared for them.
        many = step.call('target')[:multi_map].to_h[spell_key].to_i > 1
        many ? nil : (target_opts.first || {})[:value].to_s
      end
    where = case opt[:target]
            when 'creature' then " at #{flow_names[target.to_i]}"
            when 'self' then ' on yourself'
            when 'object' then ' on an object'
            when 'area', 'point' then ' (the DM places it on the map)'
            else ''
            end
    n_text = opt[:dice].empty? ? '' : " \u2014 #{n} dice"
    flow = ActionFlow.new(kind: opt[:kind], category: opt[:category], actor_id: combatant[:id], actor_name: tracker_name(combatant),
                          turn_key: PlayerRequests.turn_key(encounter_state, combatant[:id]), blob: blob,
                          declare: [['spell', spell[:value]], ['dice', dice_opt[:value]], (['target', target] if target)].compact,
                          summary: "#{opt[:name]}#{n_text}#{where}", pool_cost: n, names: flow_names)
    flow.mana_cost = opt[:mana_cost].to_i
    [action_flows.add(flow.note_hidden!(hidden_combatant_ids)), nil]
  end

  # Create a Special Ability flow. A channeled Ability (Bardic Performance)
  # rolls its check on the performer's phone; any other (e.g. Rage) is just
  # approved and confirmed by the DM. Returns [flow, error].
  def start_special_flow(combatant, opt, dice)
    name = opt[:key].sub('special:', '')
    declare = []
    blob = nil
    cost = opt[:pool_cost].to_i
    summary = opt[:name]
    unless opt[:dice].empty?
      blob = special_builder_blob(combatant, name)
      perf = blob[:steps].find { |st| st[:key] == 'performance' }
      declare << ['performance', perf[:options].first[:value]] if perf
      n = dice.to_i
      choice = opt[:dice].find { |d| d[:dice] == n }
      return [nil, 'choose a dice count'] unless choice
      return [nil, 'not enough Combat Pool'] unless choice[:affordable]
      declare << ['dice', n]
      cost = n
      summary = "#{opt[:name]} \u2014 #{n} dice"
    end
    flow = ActionFlow.new(kind: 'special', category: opt[:category], actor_id: combatant[:id], actor_name: tracker_name(combatant),
                          turn_key: PlayerRequests.turn_key(encounter_state, combatant[:id]), blob: blob,
                          declare: declare, summary: summary, pool_cost: cost, ability: name, names: flow_names)
    [action_flows.add(flow.note_hidden!(hidden_combatant_ids)), nil]
  end

  # Create a Break Free flow from a player's request: its check is
  # rolled on their own phone (encounter_design.md → Break Free). Returns
  # [flow, error].
  def start_break_free_flow(combatant, opt, dice)
    blob = break_free_builder_blob(combatant) or return [nil, 'nothing to break free of']
    choice = opt[:dice].find { |d| d[:dice] == dice.to_i }
    return [nil, 'choose a dice count'] unless choice
    return [nil, 'not enough Combat Pool'] unless choice[:affordable]
    flow = ActionFlow.new(kind: 'break_free', category: 'main', actor_id: combatant[:id], actor_name: tracker_name(combatant),
                          turn_key: PlayerRequests.turn_key(encounter_state, combatant[:id]), blob: blob,
                          declare: [['dice', choice[:dice]]], summary: "#{opt[:name]} — #{choice[:dice]} dice",
                          pool_cost: choice[:pool_cost], ability: opt[:name], names: flow_names)
    [action_flows.add(flow.note_hidden!(hidden_combatant_ids)), nil]
  end

  # An action with a die roll still waiting on this player (theirs to roll
  # on the phone — or one the DM rolled but has not approved, which the
  # player may still roll over), or nil. Until it is rolled the player cannot
  # ask for anything else.
  def blocking_flow(combatant)
    action_flows.active.find do |f|
      f.stage == 'builder' && f.roll_tasks.any? do |t|
        t['claimed'] && t['owner_id'] == combatant[:id] && (t['status'] == 'waiting' || f.dm_pending?(t))
      end
    end
  end

  # Free actions that are still the player's own turn only.
  OWN_TURN_FREE = %w[end_turn draw draw_weapon sheathe five_foot_step attack stop_cast active_spell].freeze

  # What a player may ask for right now: everything on their own turn; on
  # anyone else's, Free actions (Rage…) — never End Turn, a Draw or a
  # conjured weapon's free attack — and, while they can react, the Spells
  # they cast as a Reaction (encounter_design.md → A Reaction Spell).
  # Out of combat ("combat without initiative", T-08) everything but moving
  # and the turn itself is offered; an attack or maneuver resolves like one in
  # combat, and only the DM's phase change starts a Combat (author, 2026-12-21).
  OUT_OF_COMBAT_EXCLUDED = %w[move five_foot_step end_turn].freeze

  def api_available_options(mine, my_turn)
    return [] unless mine
    unless api_in_combat?
      return [] if blocking_flow(mine)
      return api_turn_options(mine).reject { |o| OUT_OF_COMBAT_EXCLUDED.include?(o[:kind]) }
    end
    # Nothing is offered on a turn the DM has not started, nor on one that waits to end.
    return [] if my_turn && !encounter_state.turn_under_way?(mine[:id])
    opts = api_turn_options(mine)
    return opts if my_turn
    reacts = (encounter_state.creature_can_react?(mine[:id]) rescue false)
    opts.select { |o| o[:category] == 'free' ? !OWN_TURN_FREE.include?(o[:kind]) : (o[:reacts] && reacts) }
  end

  # How each kind reads in a sentence ("Ash casts at you: …").
  def flow_verb(flow)
    { 'attack' => 'attacks', 'cast' => 'casts', 'item' => 'uses an item', 'special' => 'uses an ability',
      'break_free' => 'rolls', 'maneuver' => 'uses a maneuver' }[flow.kind]
  end

  # Create an attack flow from a player's request. Returns [flow, error].
  # +strike+: the phone's option for an active Spell's attack (Spiritual
  # Weapon), which runs in that Spell's own builder; nil for a weapon.
  def start_attack_flow(combatant, weapon_type, dice, target_id, strike: nil)
    blob = if strike
             attack_builder_blob(combatant, active_spells: true, strike_spell: strike[:spell],
                                 free_asked: free_attacks_asked(combatant[:id], strike[:spell]))
           else
             attack_builder_blob(combatant)
           end
    action_value = "#{weapon_type}|#{dice.to_i}"
    action = Array(blob[:steps].find { |s| s[:key] == 'action' }&.dig(:options))
             .find { |o| o[:value].to_s == action_value && !o[:auto] }
    return [nil, 'choose a weapon and dice count'] unless action
    return [nil, 'not enough Combat Pool'] if action[:disabled]
    choice = strike && strike[:dice].find { |d| d[:dice] == dice.to_i }
    targets = Array(blob[:steps].find { |s| s[:key] == 'target' }&.dig(:options))
    unless targets.any? { |o| o[:value].to_s == target_id.to_s }
      # A conjured weapon already aimed at someone strikes only that target.
      aimed = strike && targets.length == 1 && targets.first[:auto] && targets.first[:label]
      return [nil, aimed ? "#{strike[:spell]} is aimed at #{aimed}: retarget it first" : 'choose a target']
    end

    flow = ActionFlow.new(attacker_id: combatant[:id], attacker_name: tracker_name(combatant),
                          turn_key: PlayerRequests.turn_key(encounter_state, combatant[:id]), blob: blob,
                          target_id: target_id.to_i, action_value: action_value, names: flow_names,
                          strike_spell: strike && strike[:spell], category: strike && strike[:category],
                          pool_cost: choice && choice[:pool_cost])
    [action_flows.add(flow.note_hidden!(hidden_combatant_ids)), nil]
  end
end

# --- Player (Android app) ---------------------------------------------------------

# The tracker's name for a combatant (tracker_name), for the damage cards.
DamageFeed.namer = lambda do |cid|
  c = Encounter.state.combatants.find { |x| x[:id] == cid.to_i } or next nil
  next c[:name] unless c[:name].to_s.empty?
  (Creatures.lookup(c[:creature_id]).name rescue nil)
end

get '/api/prompts' do
  if dm_device?
    ids = dm_combatant_ids
    prompts = dm_prompts
    # What waits on the DM's Approve, for the Initiative tab's badge on any tab.
    approvals = dm_requests_view.size + dm_actions_view.sum { |a| a[:rolls].count { |r| r[:locked] } }
    api_json(ok: true, count: prompts.count { |p| p[:status] == 'waiting' }, prompts: prompts, news: news_view(ids),
             damage: damage_view(ids), table_clears: action_flows.clears, dm_waiting: approvals)
  end
  acc = api_character!
  prompts = my_prompts(acc)
  api_json(ok: true, count: prompts.count { |p| p[:status] == 'waiting' }, prompts: prompts, news: news_view(acc),
           damage: damage_view(acc), table_clears: action_flows.clears)
end

# What has happened so far (the app's History button).
get '/api/history' do
  api_json(ok: true, actions: history_view(dm_combatant_ids)) if dm_device?
  acc = api_character!
  api_json(ok: true, actions: history_view(acc))
end

# Answer a prompt. Body: { "value": "<option value>" } for a choice, or
# { "roll": { "dice": [...], "rerolled": [... or null], "final": [...] } }.
post '/api/prompts/:flow_id/:task_id' do
  dm_tablet = dm_device?
  # The DM tablet answers for every Combatant no phone plays, the acting player too (and the DM's own Luck).
  acc = dm_tablet ? dm_prompt_ids + [nil] : api_character!
  body = (JSON.parse(request.body.read) rescue nil)
  api_error(400, 'invalid payload') unless body.is_a?(Hash)
  f = action_flows.find(params[:flow_id])
  api_error(404, 'unknown action') unless f && f.active?
  action_flows.synchronize do
    t = f.task(params[:task_id])
    api_error(404, 'unknown step') unless t
    api_error(403, 'not your step') unless my_combatant_ids(acc).include?(t['owner_id'])
    api_error(409, 'already approved') if t['status'] == 'approved'
    begin
      f.submit(t['id'], t['kind'] == 'roll' ? body['roll'] : body['value'])
    rescue ArgumentError => e
      api_error(422, e.message)
    end
  end
  run_server_flow!(f)
  api_json(ok: true, prompts: dm_tablet ? dm_prompts : my_prompts(acc))
end

# --- DM -----------------------------------------------------------------------------

helpers do
  # Apply a plain request of the acting Combatant (+acting+) and take it off
  # the list. Returns the refusal, or nil.
  def apply_player_request!(acting, req)
    err = nil
    if req['key'] == 'move'
      result = encounter_state.apply_move(acting)
      err = result[:error] if result.is_a?(Hash) && result[:error]
    elsif req['key'].to_s.start_with?('retarget:')
      result = retarget_active_spell!(acting, req['spell_name'], req['target_id'], strict: true)
      err = "#{req['label']}: #{result[:error]}" unless result[:ok]
    elsif req['key'].to_s.start_with?('active:')
      # Ending a Spell needs no approval (author, 2026-12-18); a Refill stays the DM's.
      end_active_spell!(acting, req['key'].to_s.delete_prefix('active:')) or err = "#{req['label']}: not active"
    end
    PlayerRequests.instance.remove(req['id'])
    err
  end
end


# Approve a player's request. An Ability with no builder (Rage…) is used at
# once — on anyone's turn, from any page. Anything else opens in its builder
# on the Encounter page (the panel opens it by itself); approved from another
# page (the DM notice), the DM is taken there.
post '/encounter/flows/:id/tasks/:task_id/approve' do
  halt 403 unless dm?
  f = action_flows.find(params[:id])
  halt 404 unless f
  err = approve_flow!(f, params[:task_id], params[:fudge], circumstance: params[:circumstance])
  session[:flow_error] = err if err
  redirect(params[:go] == 'encounter' && f.active? ? '/encounter' : (request.referer || '/encounter'))
end

# The Encounter page could not open a just-approved request in its builder
# (public/js/ui/flowsPanel.js): say why in the console.
post '/encounter/flows/:id/open_failed' do
  halt 403 unless dm?
  f = action_flows.find(params[:id])
  why = ((JSON.parse(request.body.read) rescue {})['why']).to_s[0, 2000]
  acting = encounter_state.acting_combatant_id
  warn "[flows] #{f ? "#{f.actor_name}: #{f.summary}" : params[:id]} did not open in the builder " \
       "(acting combatant #{acting.inspect}, actor #{f&.actor_id.inspect}): #{why}"
  status 204
end

post '/encounter/flows/:id/cancel' do
  flow_dm_action(&:cancel!)
end

# --- The DM's builder (public/js/ui/liveSync.js) ----------------------------------------

helpers do
  # The turn a page shows: it changes whenever the Acting Combatant or the Round does.
  def encounter_turn_stamp
    es = encounter_state
    acting = es.combat_active? ? es.acting_combatant_id : nil
    c = acting && es.combatant(acting)
    # Started or not is part of the stamp: Start Turn pressed on the DM tablet
    # brings the builder's actions onto the DM's page.
    started = acting && es.turn_started?(acting) ? 'started' : 'waiting'
    started = 'ending' if acting && es.turn_ending?(acting)
    { turn: [acting, es.round_label, es.time_tick, started, turn_save_stamp].join('|'), acting_name: c ? tracker_name(c) : nil }
  end

  def live_json!
    halt 403, JSON.generate(ok: false, error: 'DM only') unless dm?
    content_type :json
    body = (JSON.parse(request.body.read) rescue nil)
    halt 400, JSON.generate(ok: false, error: 'invalid payload') unless body.is_a?(Hash)
    body
  end

  def live_flow!(id)
    f = action_flows.find(id)
    halt 404, JSON.generate(ok: false, error: 'unknown action') unless f && f.active?
    f
  end
end

# The builder's state, about once a second while it is on screen. Creates the
# flow on the first sync of a builder the DM opened (no flow_id yet). Answers
# with a player's pick for the current step and where every Roll stands.
post '/encounter/live/sync' do
  s = live_json!
  f = s['flow_id'].to_s.empty? ? nil : action_flows.find(s['flow_id'])
  # The server runs it: a page's builder does not.
  return JSON.generate(ok: true, **f.builder_view) if f && f.active? && f.server_run?
  # Cancelled (on the DM tablet or the panel): the page clears its builder
  # rather than start a new action from the old one's choices.
  return JSON.generate(ok: true, flow_id: nil, cancelled: true) if f && f.status == 'cancelled'
  f = nil if f && !f.active?
  if f.nil?
    return JSON.generate(ok: true, flow_id: nil) if s['idle']
    actor = encounter_state.combatants.find { |c| c[:id] == s['actor_id'].to_i }
    halt 404, JSON.generate(ok: false, error: 'unknown combatant') unless actor
    kind = ActionFlow::KINDS.include?(s['kind'].to_s) ? s['kind'].to_s : 'attack'
    f = action_flows.add(ActionFlow.new(kind: kind, actor_id: actor[:id], actor_name: tracker_name(actor),
                                        turn_key: PlayerRequests.turn_key(encounter_state, actor[:id]), blob: nil,
                                        category: (Encounter::Special::REACTION if s['reaction']),
                                        names: flow_names, dm_started: true))
  end
  action_flows.synchronize do
    f.sync!(s, claimed: ->(cid) { prompt_claimed?(cid) }, player: ->(cid) { claimed_combatant?(cid) }, traits: flow_traits)
    f.note_hidden!(hidden_combatant_ids)
    offer_reactions!(f) unless s['idle']
  end
  # A builder the DM closed without committing: nothing was spent.
  f.cancel! if s['idle'] && f.dm_started?
  JSON.generate(ok: true, **f.builder_view)
end

# The DM is leaving the Encounter page (sent as the page closes): its builders
# are closed now, so the notice on the other pages shows their actions as in
# progress at once. Nothing else changes. With +flow_ids+: only those (the
# builder moved on to another action), so the DM tablet stops pressing them.
post '/encounter/live/left' do
  halt 403 unless dm?
  ids = Array((JSON.parse(request.body.read) rescue {}).to_h['flow_ids']).map(&:to_s)
  open = action_flows.active.select { |f| f.stage == 'builder' && !f.last_sync.nil? && (ids.empty? || ids.include?(f.id)) }
  action_flows.synchronize { open.each(&:page_left!) }
  JSON.generate(ok: true)
end

# The DM's Encounter page just loaded: the actions in progress in a builder,
# which the page reopens where they were (public/js/ui/liveSync.js). Their
# phone prompts stayed up meanwhile.
get '/encounter/live/open' do
  halt 403, JSON.generate(ok: false, error: 'DM only') unless dm?
  content_type :json
  open = action_flows.active.select { |f| f.stage == 'builder' && !f.last_sync.nil? && !f.server_run? }
  JSON.generate(ok: true, flows: open.map { |f| { flow_id: f.id, kind: f.kind, actor_id: f.actor_id } })
end

# Whose turn it is, for the DM's Encounter page to notice a turn it did not
# end itself (a player ended theirs from the phone; public/js/ui/liveSync.js).
get '/encounter/live/turn' do
  halt 403, JSON.generate(ok: false, error: 'DM only') unless dm?
  content_type :json
  # With a DM tablet on, nobody types on this page: it follows the turn at once.
  JSON.generate(ok: true, dm_tablet: dm_tablet_present?, **encounter_turn_stamp)
end

# Where an open builder's action stands (a phone's answer, every Roll), fetched
# when the page hears that something changed. Counts as the builder being open.
get '/encounter/live/:id' do
  halt 403, JSON.generate(ok: false, error: 'DM only') unless dm?
  content_type :json
  f = live_flow!(params[:id])
  f.touch!
  JSON.generate(ok: true, **f.builder_view)
end

# DM rolls a player's Roll for them, as often as they like (only the DM sees it until Confirm shares it).
post '/encounter/live/:id/rolls/:task_id/roll' do
  live_json!
  f = live_flow!(params[:id])
  begin
    action_flows.synchronize { f.roll_for(params[:task_id]) }
  rescue ArgumentError => e
    halt 422, JSON.generate(ok: false, error: e.message)
  end
  JSON.generate(ok: true, **f.builder_view)
end

# DM fudges a phone's Roll before it is rolled. Body: { fudge: none|success|failure|crit|fumble }.
post '/encounter/live/:id/rolls/:task_id/fudge' do
  s = live_json!
  f = live_flow!(params[:id])
  begin
    action_flows.synchronize { f.set_fudge(params[:task_id], s['fudge']) }
  rescue ArgumentError => e
    halt 422, JSON.generate(ok: false, error: e.message)
  end
  JSON.generate(ok: true, **f.builder_view)
end

# DM approves a phone's Roll (with its fudge): the player may roll it. Body: { fudge }.
post '/encounter/live/:id/rolls/:task_id/release' do
  s = live_json!
  f = live_flow!(params[:id])
  begin
    action_flows.synchronize { f.release(params[:task_id], s['fudge'], circumstance: s['circumstance']) }
  rescue ArgumentError => e
    halt 422, JSON.generate(ok: false, error: e.message)
  end
  JSON.generate(ok: true, **f.builder_view)
end

# The DM sets the Circumstance of any Roll not rolled yet. Body: { circumstance }.
post '/encounter/live/:id/rolls/:task_id/circumstance' do
  s = live_json!
  f = live_flow!(params[:id])
  begin
    action_flows.synchronize { f.set_circumstance(params[:task_id], s['circumstance']) }
  rescue ArgumentError => e
    halt 422, JSON.generate(ok: false, error: e.message)
  end
  JSON.generate(ok: true, **f.builder_view)
end

# Confirm in the builder: share every Roll. Body: { rolls: { roll_id => { dice, rerolled, final } } }
# for the Rolls the builder rolled itself (Roll All).
post '/encounter/live/:id/share' do
  s = live_json!
  f = live_flow!(params[:id])
  begin
    action_flows.synchronize { f.share!(s['rolls'].is_a?(Hash) ? s['rolls'] : {}) }
  rescue ArgumentError => e
    halt 422, JSON.generate(ok: false, error: e.message)
  end
  JSON.generate(ok: true, **f.builder_view)
end

# The pre-fill for the DM's Attack builder (choices in step order + roll results).
get '/encounter/flows/:id/prefill' do
  require_dm!
  f = action_flows.find(params[:id])
  halt 404, JSON.generate(ok: false, error: 'unknown action') unless f && f.active?
  content_type :json
  JSON.generate(ok: true, **f.prefill)
end

# The Player actions panel alone, for the Encounter page to refresh itself.
get '/encounter/flows_panel' do
  halt 403 unless dm?
  erb :_action_flows, layout: false, locals: { flows: action_flows.active, acting_id: encounter_state.acting_combatant_id,
                                               anyone: params[:anyone] == '1' && !api_in_combat? }
end

# The DM approves a plain player request and applies it: a Move spends its
# Combat Pool cost, a Retarget redirects the Spell to the target asked for.
# (Other plain requests are resolved by hand and dismissed; End Turn is never
# a request — it happens at once, lib/routes/api.rb.) DM only.
post '/encounter/player_requests/:id/apply' do
  halt 403 unless dm?
  acting = encounter_state.acting_combatant_id
  key = PlayerRequests.turn_key(encounter_state, acting)
  req = PlayerRequests.instance.for_turn(acting, key).find { |r| r['id'] == params[:id] }
  halt 404 unless req
  err = apply_player_request!(acting, req)
  session[:flow_error] = err if err
  redirect(request.referer || '/encounter')
end
