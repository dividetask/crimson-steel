# The DM tablet's group checks out of combat (author, 2026-12-15; android_app.md
# → Group checks). The DM picks Silent or Public, the players (All or some),
# optionally NPCs, a Circumstance, and a Skill:
#
# - Silent: everyone is rolled here at once; only the DM sees it.
# - Public: each player picked is asked to roll on their tablet.
# - Lore: the DM names the Lore; players never see which, nor the TN or
#   bonuses — only that it is a Lore check, their dice and the outcome. A
#   player without that Lore rolls Lore (Untrained).
# - With NPCs the Skills become opposed pairs (players' Skill / NPCs'
#   Skill); the NPCs are rolled here at once. Each player is matched against
#   each NPC: the initiator's DoIS minus the other's, a success at the Default
#   Success Threshold (check_resolution_design.md → Opposed Checks).
# - A hidden NPC (docs/project/scenes.md → Hidden creatures) is never named to
#   the players, nor is how they fared against it: with only hidden NPCs a
#   public check reads as a plain one (*Perception check*).
#
# The Circumstance applies to the players' rolls only.
GROUP_CHECKS = []
# Roll Log entries made by group checks: the DM tablet shows them on the check's own card.
GROUP_CHECK_LOG_IDS = Set.new

# Loading a save point or changing the Phase ends every check on the tablets
# (author, 2026-12-21). Their rolls stay in the Roll Log, still kept off the
# DM tablet's new rolls.
def clear_group_checks!
  GROUP_CHECKS.clear
end

# [label, players' skill, NPCs' skill, initiator]. "Any" asks the DM for both.
GROUP_CHECK_PAIRS = [
  ['Deception / Sense Motive', 'deception', 'sense_motive', 'players'],
  ['Sense Motive / Deception', 'sense_motive', 'deception', 'npcs'],
  ['Disguise / Perception', 'disguise', 'perception', 'players'],
  ['Perception / Disguise', 'perception', 'disguise', 'npcs'],
  ['Intimidate / Sense Motive', 'intimidate', 'sense_motive', 'players'],
  ['Sense Motive / Intimidate', 'sense_motive', 'intimidate', 'npcs'],
  ['Any / Any', nil, nil, 'players']
].freeze

GROUP_CHECK_SKILLS = %w[perception sense_motive investigation appraisal lore].freeze

helpers do
  def group_check_players
    pcs = Creatures.player_controlled.map { |c| c[:id].to_s }
    encounter_state.combatants.select { |c| pcs.include?(c[:creature_id].to_s) }
                   .uniq { |c| c[:creature_id] }.map { |c| { creature_id: c[:creature_id], name: tracker_name(c) } }
  end

  def group_check_npcs
    pcs = Creatures.player_controlled.map { |c| c[:id].to_s }
    encounter_state.combatants.reject { |c| pcs.include?(c[:creature_id].to_s) }
                   .map { |c| { combatant_id: c[:id], creature_id: c[:creature_id], name: tracker_name(c), hidden: c[:hidden] == true } }
  end

  # What the DM tablet's panel offers.
  def group_check_panel
    { players: group_check_players,
      npcs: group_check_npcs.map { |n| n.except(:hidden).merge(name: n[:hidden] ? "#{n[:name]} (hidden)" : n[:name]) },
      skills: GROUP_CHECK_SKILLS.map { |k| { key: k, name: k == 'lore' ? 'Lore' : Proficiencies.pretty_name(k) } },
      pairs: GROUP_CHECK_PAIRS.each_with_index.map { |(label, *), i| { key: i.to_s, name: label } },
      lore_types: Proficiencies.defined('lore_').map { |k, v| { key: k, name: v['label'] || k.split('_').map(&:capitalize).join(' ') } },
      all_skills: Proficiencies.concrete_keys.reject { |k| k.start_with?('lore_') }
                               .map { |k| { key: k, name: Proficiencies.pretty_name(k) } }.sort_by { |s| s[:name] } }
  end

  # One Roll for +acc+ at Skill +key+ (a Lore the creature lacks falls back to
  # Lore (Untrained)).
  def group_check_roll(acc, key, circumstance, side:, name:, creature_id:, combatant_id: nil)
    if key.start_with?('lore_') && !Array((acc.trained_skills rescue [])).map(&:to_s).include?(key)
      key = CreatureSheet::UNTRAINED_LORE
    end
    spec = CreatureSheet.skill_roll(acc, key) or return nil
    bpl = DiceResolution.with_circumstance(spec[:bonus_penalty_list], circumstance)
    tn = DiceResolution.compute_target_number(bpl)
    { 'creature_id' => creature_id.to_s, 'combatant_id' => combatant_id, 'name' => name, 'side' => side,
      'skill' => Proficiencies.pretty_name(key), 'dice_count' => spec[:dice_count].to_i,
      'tn' => tn[:tn], 'starting_value' => tn[:starting_value].to_i,
      'bonus' => DiceResolution.net_modifier(bpl), 'dice' => nil,
      'fumble_threshold' => spec[:fumble_threshold] }
  end

  def group_check_throw!(r)
    r['dice'] = Array.new(r['dice_count']) { TestDice.rng('group check').rand(1..ActionFlow.die_size) }
    r['dois'] = ActionFlow.dois(r['dice'], r['tn'], r['starting_value'])
  end

  def group_check_outcome(dois, fumble_threshold = nil)
    dois.nil? ? nil : DiceResolution.outcome_label(dois, fumble_threshold)
  end

  # Each player against each NPC: { player, npc, net, player_wins (whether the
  # player's side won), npc_hidden }.
  def group_check_matches(gc)
    return [] unless gc['opposed']
    players = gc['rolls'].select { |r| r['side'] == 'players' }
    npcs = gc['rolls'].select { |r| r['side'] == 'npcs' }
    players.product(npcs).map do |p, n|
      m = { player: p['name'], npc: n['name'], net: nil, player_wins: nil, npc_hidden: n['hidden'] == true }
      next m unless p['dois'] && n['dois']
      init, other = gc['initiator'] == 'players' ? [p, n] : [n, p]
      net = init['dois'] - other['dois']
      init_wins = net >= DiceResolution.config.default_success_threshold
      m.merge(net: net, player_wins: gc['initiator'] == 'players' ? init_wins : !init_wins)
    end
  end

  # The DM's view: everything.
  def group_check_dm_view(gc)
    { id: gc['id'], label: gc['label'], public: gc['public'],
      rolls: gc['rolls'].map do |r|
        { name: r['name'], side: r['side'], skill: r['skill'], dice_count: r['dice_count'], tn: r['tn'],
          starting_value: r['starting_value'], bonus: r['bonus'], dice: r['dice'], dois: r['dois'],
          outcome: group_check_outcome(r['dois'], r['fumble_threshold']) }
      end,
      matches: group_check_matches(gc).map { |m| m.except(:npc_hidden) } }
  end

  # "TN 7, Bonus +1" (no Bonus when it is 0).
  def group_check_tn_line(r)
    "TN #{r['tn']}" + (r['bonus'].to_i.zero? ? '' : ", Bonus #{r['bonus'].positive? ? '+' : "−"}#{r['bonus'].abs}")
  end

  # "Deception check", "Deception check against Kael and Bran" (author, 2026-12-16).
  # What the players read: a hidden NPC is left out.
  def group_check_title(gc, r)
    title = gc['lore'] ? 'Lore check' : "#{r['skill']} check"
    npcs = gc['rolls'].select { |x| x['side'] == 'npcs' && !x['hidden'] }.map { |x| x['name'] }
    return title if npcs.empty?
    against = npcs.size == 1 ? npcs[0] : "#{npcs[0..-2].join(', ')}#{npcs.size > 2 ? ',' : ''} and #{npcs[-1]}"
    "#{title} against #{against}"
  end

  # A player's view of the public checks they are in: a Lore check hides its
  # type, TN and bonuses.
  # A part already rolled goes once a newer check reaches the player, though
  # others may still be rolling theirs (author, 2026-12-16).
  def group_checks_for_player(creature_id)
    views = group_check_player_views(creature_id)
    views.each_with_index.reject { |v, i| v[:dice] && i < views.size - 1 }.map(&:first)
  end

  def group_check_player_views(creature_id)
    GROUP_CHECKS.select { |gc| gc['public'] && !Array(gc['dismissed']).include?(creature_id.to_s) }.filter_map do |gc|
      r = gc['rolls'].find { |x| x['side'] == 'players' && x['creature_id'] == creature_id.to_s } or next
      lore = gc['lore']
      mine = group_check_matches(gc).select { |m| m[:player] == r['name'] && !m[:npc_hidden] }
      { id: gc['id'], title: group_check_title(gc, r), lore: lore,
        dice_count: r['dice_count'], tn: r['tn'], starting_value: (lore ? 0 : r['starting_value']),
        params: (lore ? nil : group_check_tn_line(r)),
        dice: r['dice'], outcome: group_check_outcome(r['dois'], r['fumble_threshold']),
        against: mine.filter_map { |m| m[:player_wins].nil? ? nil : "#{m[:player_wins] ? 'Succeeded' : 'Failed'} against #{m[:npc]}" } }
    end
  end
end

# Body: { public, players: [creature ids] (empty: all), npcs: [combatant ids],
#         circumstance, skill: key | "lore", lore: type key,
#         pair: index into GROUP_CHECK_PAIRS, player_skill, npc_skill (Any / Any) }
post '/api/dm/group_check' do
  api_dm!
  api_error(409, 'in combat') if api_in_combat?
  b = (JSON.parse(request.body.read) rescue {}) || {}
  pub = !!b['public']
  circ = b['circumstance'].to_i
  wanted = Array(b['players']).map(&:to_s)
  players = group_check_players.select { |p| wanted.empty? || wanted.include?(p[:creature_id].to_s) }
  npc_ids = Array(b['npcs']).map(&:to_i)
  npcs = group_check_npcs.select { |n| npc_ids.include?(n[:combatant_id]) }
  api_error(422, 'no players') if players.empty?

  lore = false
  if npcs.any?
    pair = GROUP_CHECK_PAIRS[b['pair'].to_i] or api_error(422, 'unknown pair')
    p_skill = pair[1] || b['player_skill'].to_s
    n_skill = pair[2] || b['npc_skill'].to_s
    initiator = pair[3]
    label = "#{Proficiencies.pretty_name(p_skill)} vs #{Proficiencies.pretty_name(n_skill)}"
  else
    p_skill = b['skill'].to_s
    if p_skill == 'lore'
      lore = true
      p_skill = "lore_#{b['lore']}"
    end
    label = Proficiencies.pretty_name(p_skill)
  end
  api_error(422, 'unknown skill') unless Proficiencies.attribute_for(p_skill) || p_skill.start_with?('lore_')
  label += " #{circ.positive? ? '+' : "−"}#{circ.abs}" unless circ.zero?

  rolls = players.filter_map do |p|
    acc = (Creatures.lookup(p[:creature_id]) rescue nil) or next
    group_check_roll(acc, p_skill, circ, side: 'players', name: p[:name], creature_id: p[:creature_id])
  end
  rolls.each { |r| group_check_throw!(r) } unless pub
  npcs.each do |n|
    acc = (Creatures.lookup(n[:creature_id]) rescue nil) or next
    r = group_check_roll(acc, n_skill, 0, side: 'npcs', name: n[:name], creature_id: n[:creature_id], combatant_id: n[:combatant_id]) or next
    # As it stood when the check was made: showing the creature later changes no earlier roll.
    r['hidden'] = true if n[:hidden]
    group_check_throw!(r)
    rolls << r
  end
  gc = { 'id' => SecureRandom.hex(4), 'label' => label, 'public' => pub, 'lore' => lore,
         'opposed' => npcs.any?, 'initiator' => initiator, 'rolls' => rolls }
  # A finished check closes itself when the next one starts (author, 2026-12-16).
  GROUP_CHECKS.reject! { |old| old['rolls'].all? { |x| x['dice'] } }
  GROUP_CHECKS << gc
  api_json(ok: true, check: group_check_dm_view(gc))
end

# A player takes the check off their own tablet; a part not rolled is left unrolled.
post '/api/group_checks/:id/dismiss' do
  acc = api_character!
  gc = GROUP_CHECKS.find { |x| x['id'] == params[:id] } or api_error(404, 'that check is gone')
  (gc['dismissed'] ||= []) << acc.id.to_s
  api_json(ok: true)
end

post '/api/dm/group_checks/:id/close' do
  api_dm!
  GROUP_CHECKS.reject! { |gc| gc['id'] == params[:id] }
  api_json(ok: true)
end

# The player rolls their part of a public check; the dice are thrown here.
post '/api/group_checks/:id/roll' do
  acc = api_character!
  gc = GROUP_CHECKS.find { |x| x['id'] == params[:id] && x['public'] } or api_error(404, 'that check is gone')
  r = gc['rolls'].find { |x| x['side'] == 'players' && x['creature_id'] == acc.id.to_s } or api_error(404, 'not yours')
  api_error(409, 'already rolled') if r['dice']
  group_check_throw!(r)
  # Into the Roll Log, so the DM Page and every tablet's History show it.
  GROUP_CHECK_LOG_IDS << RollLog.store.add('scene_id' => encounter_state.current_scene_id, 'creature_id' => r['creature_id'], 'creature_name' => r['name'],
                    'roll_name' => group_check_title(gc, r), 'tn' => r['tn'], 'dice_count' => r['dice_count'],
                    'starting_value' => r['starting_value'], 'dice' => r['dice'], 'dois' => r['dois'],
                    'bonus_penalty_list' => r['bonus'].to_i.zero? ? [] : [['Bonus', r['bonus']]],
                    'fumble_threshold' => r['fumble_threshold'], 'at' => Time.now.to_i)['id']
  api_json(ok: true)
end
