# The DM tablet's group checks out of combat (author, 2026-12-15, 2026-12-21;
# android_app.md → Group checks). The DM picks Silent or Public, the creatures
# of the first row (All, All PCs, All NPCs, or any PCs and NPCs), optionally
# those of the second row (None, or any PCs and NPCs), a Circumstance, and a
# Skill:
#
# - Silent: everyone is rolled here at once; only the DM sees it.
# - Public: each Player Character in it is asked to roll on their tablet; the
#   DM may roll the ones still to roll. Every other creature is rolled here
#   once every Player Character has rolled.
# - Lore: the DM names the Lore; players never see which, nor the TN or
#   bonuses — only that it is a Lore check, their dice and the outcome. A
#   creature without that Lore rolls Lore (Untrained).
# - With a second row the Skills become opposed pairs (first row's Skill /
#   second row's Skill). Each first-row creature is matched against each
#   second-row one: the initiator's DoIS minus the other's, a success at the
#   Default Success Threshold (check_resolution_design.md → Opposed checks).
# - A hidden creature (docs/project/scenes.md → Hidden creatures) is never named
#   to the players, nor is how they fared against it: with only hidden
#   opponents a public check reads as a plain one (*Perception check*).
#
# The Circumstance applies to the first row, and its inverse to the second.
GROUP_CHECKS = []
# Roll Log entries made by group checks: the DM tablet shows them on the check's own card.
GROUP_CHECK_LOG_IDS = Set.new

# Loading a save point or changing the Phase ends every check on the tablets
# (author, 2026-12-21). Their rolls stay in the Roll Log, still kept off the
# DM tablet's new rolls.
def clear_group_checks!
  GROUP_CHECKS.clear
end

# [label, first row's skill, second row's skill, initiator]. "Any" asks the DM for both.
GROUP_CHECK_PAIRS = [
  ['Deception / Sense Motive', 'deception', 'sense_motive', 'first'],
  ['Sense Motive / Deception', 'sense_motive', 'deception', 'second'],
  ['Disguise / Perception', 'disguise', 'perception', 'first'],
  ['Perception / Disguise', 'perception', 'disguise', 'second'],
  ['Intimidate / Sense Motive', 'intimidate', 'sense_motive', 'first'],
  ['Sense Motive / Intimidate', 'sense_motive', 'intimidate', 'second'],
  ['Stealth / Perception', 'stealth', 'perception', 'first'],
  ['Perception / Stealth', 'perception', 'stealth', 'second'],
  ['Any / Any', nil, nil, 'first']
].freeze

GROUP_CHECK_SKILLS = %w[perception sense_motive investigation appraisal lore].freeze

helpers do
  # Everyone a check can hold, Player Characters (once each) first:
  # { combatant_id, creature_id, name, pc, hidden }.
  def group_check_creatures
    pcs = Creatures.player_controlled.map { |c| c[:id].to_s }
    all = encounter_state.combatants.map do |c|
      { combatant_id: c[:id], creature_id: c[:creature_id].to_s, name: tracker_name(c),
        pc: pcs.include?(c[:creature_id].to_s), hidden: c[:hidden] == true }
    end
    all.select { |c| c[:pc] }.uniq { |c| c[:creature_id] } + all.reject { |c| c[:pc] }
  end

  # An app from before 2026-12-21 lists the players by Character and the NPCs by Combatant.
  def group_check_players = group_check_creatures.select { |c| c[:pc] }.map { |c| c.slice(:creature_id, :name) }
  def group_check_npcs = group_check_creatures.reject { |c| c[:pc] }

  # GROUP_CHECK_PAIRS, then those a creature in the Encounter may boast in
  # (equipment_design.md → Named Items), with the Skill boasted as a fifth entry.
  def group_check_pairs
    accs = group_check_creatures.filter_map { |c| Creatures.lookup(c[:creature_id]) rescue nil }
    GROUP_CHECK_PAIRS + GROUP_CHECK_PAIRS.filter_map do |label, a, b, initiator|
      skill = [a, b].compact.find { |k| accs.any? { |acc| Equipment::NamedItems.boast(acc, k) } } or next
      name = Proficiencies.pretty_name(skill)
      [label.sub(name, "#{name} (boasting)"), a, b, initiator, skill]
    end
  end

  def group_check_dm_name(c) = c[:hidden] ? "#{c[:name]} (hidden)" : c[:name]

  # What the DM tablet's panel offers.
  def group_check_panel
    list = group_check_creatures
    { creatures: list.map { |c| { combatant_id: c[:combatant_id], name: group_check_dm_name(c), pc: c[:pc] } },
      players: group_check_players,
      npcs: group_check_npcs.map { |n| { combatant_id: n[:combatant_id], creature_id: n[:creature_id], name: group_check_dm_name(n) } },
      skills: GROUP_CHECK_SKILLS.map { |k| { key: k, name: k == 'lore' ? 'Lore' : Proficiencies.pretty_name(k) } },
      pairs: group_check_pairs.each_with_index.map { |(label, *), i| { key: i.to_s, name: label } },
      lore_types: Proficiencies.defined('lore_').map { |k, v| { key: k, name: v['label'] || k.split('_').map(&:capitalize).join(' ') } },
      all_skills: Proficiencies.concrete_keys.reject { |k| k.start_with?('lore_') }
                               .map { |k| { key: k, name: Proficiencies.pretty_name(k) } }.sort_by { |s| s[:name] } }
  end

  # The two rows from a request body: [first, second], each a list of
  # group_check_creatures entries. A creature in both rolls in the first only.
  def group_check_rows(b)
    list = group_check_creatures
    if b.key?('first_mode')
      ids = Array(b['first']).map(&:to_i)
      first = case b['first_mode'].to_s
              when 'all' then list
              when 'pcs' then list.select { |c| c[:pc] }
              when 'npcs' then list.reject { |c| c[:pc] }
              else list.select { |c| ids.include?(c[:combatant_id]) }
              end
      second_ids = Array(b['second']).map(&:to_i)
    else
      wanted = Array(b['players']).map(&:to_s)
      first = list.select { |c| c[:pc] && (wanted.empty? || wanted.include?(c[:creature_id])) }
      second_ids = Array(b['npcs']).map(&:to_i)
    end
    second = list.select { |c| second_ids.include?(c[:combatant_id]) }
    [first, second.reject { |c| first.any? { |f| f[:combatant_id] == c[:combatant_id] } }]
  end

  # One Roll for creature +c+ (group_check_creatures) at Skill +key+ (a Lore
  # the creature lacks falls back to Lore (Untrained)).
  def group_check_roll(c, key, circumstance, row:, boast: false)
    acc = (Creatures.lookup(c[:creature_id]) rescue nil) or return nil
    if key.start_with?('lore_') && !Array((acc.trained_skills rescue [])).map(&:to_s).include?(key)
      key = CreatureSheet::UNTRAINED_LORE
    end
    spec = CreatureSheet.skill_roll(acc, key) or return nil
    bpl = DiceResolution.with_circumstance(spec[:bonus_penalty_list], circumstance)
    secret = boast ? Equipment::NamedItems.boast(acc, key) : nil
    tn = DiceResolution.compute_target_number(bpl + [secret].compact)
    # `hidden` as it stood when the check was made: showing the creature later changes no earlier roll.
    { 'creature_id' => c[:creature_id], 'combatant_id' => c[:combatant_id], 'name' => c[:name], 'row' => row,
      'pc' => c[:pc], 'hidden' => c[:hidden],
      'skill' => Proficiencies.pretty_name(key), 'dice_count' => spec[:dice_count].to_i,
      'tn' => tn[:tn], 'starting_value' => tn[:starting_value].to_i,
      'bonus' => DiceResolution.net_modifier(bpl), 'secret_bonus' => secret&.last.to_i, 'dice' => nil,
      'fumble_threshold' => spec[:fumble_threshold] }
  end

  def group_check_throw!(r)
    r['dice'] = Array.new(r['dice_count']) { TestDice.rng('group check').rand(1..ActionFlow.die_size) }
    r['dois'] = ActionFlow.dois(r['dice'], r['tn'], r['starting_value'])
  end

  # A Player Character's roll, from their tablet or the DM's: into the Roll
  # Log, so the DM Page and every tablet's History show it.
  def group_check_throw_pc!(gc, r)
    group_check_throw!(r)
    GROUP_CHECK_LOG_IDS << RollLog.store.add('scene_id' => encounter_state.current_scene_id, 'creature_id' => r['creature_id'], 'creature_name' => r['name'],
                      'roll_name' => group_check_title(gc, r), 'tn' => r['tn'], 'dice_count' => r['dice_count'],
                      'starting_value' => r['starting_value'], 'dice' => r['dice'], 'dois' => r['dois'],
                      'bonus_penalty_list' => r['bonus'].to_i.zero? ? [] : [['Bonus', r['bonus']]],
                      'fumble_threshold' => r['fumble_threshold'], 'at' => Time.now.to_i)['id']
  end

  # The other creatures roll once every Player Character has (author, 2026-12-21).
  def group_check_unrolled_pcs(gc)
    gc['rolls'].select { |r| r['pc'] && !r['dice'] }
  end

  def group_check_settle!(gc)
    return unless group_check_unrolled_pcs(gc).empty?
    gc['rolls'].each { |r| group_check_throw!(r) unless r['pc'] || r['dice'] }
  end

  def group_check_outcome(dois, fumble_threshold = nil)
    dois.nil? ? nil : DiceResolution.outcome_label(dois, fumble_threshold)
  end

  # Each first-row creature against each second-row one: { first, second (the
  # two Rolls), player, npc (their names), net, player_wins (whether the first
  # row's side won) }.
  def group_check_matches(gc)
    return [] unless gc['opposed']
    firsts = gc['rolls'].select { |r| r['row'] == 'first' }
    seconds = gc['rolls'].select { |r| r['row'] == 'second' }
    firsts.product(seconds).map do |a, b|
      m = { first: a, second: b, player: a['name'], npc: b['name'], net: nil, player_wins: nil }
      next m unless a['dois'] && b['dois']
      init, other = gc['initiator'] == 'first' ? [a, b] : [b, a]
      net = init['dois'] - other['dois']
      init_wins = net >= DiceResolution.config.default_success_threshold
      m.merge(net: net, player_wins: gc['initiator'] == 'first' ? init_wins : !init_wins)
    end
  end

  # The DM's view: everything. `side` colours a roll as a player's or the DM's.
  def group_check_dm_view(gc)
    { id: gc['id'], label: gc['label'], public: gc['public'],
      # Player Characters still to roll on their tablets: the DM's Roll button.
      waiting: gc['public'] ? group_check_unrolled_pcs(gc).size : 0,
      opposed: !!gc['opposed'],
      rolls: gc['rolls'].map do |r|
        { name: r['hidden'] ? "#{r['name']} (hidden)" : r['name'], side: r['pc'] ? 'players' : 'npcs', row: r['row'],
          skill: r['skill'], dice_count: r['dice_count'], tn: r['tn'],
          starting_value: r['starting_value'], bonus: r['bonus'].to_i + r['secret_bonus'].to_i, dice: r['dice'], dois: r['dois'],
          # Opposed: the matches say who won; a roll alone neither succeeds nor fails.
          outcome: (gc['opposed'] ? nil : group_check_outcome(r['dois'], r['fumble_threshold'])) }
      end,
      matches: group_check_matches(gc).map { |m| m.slice(:player, :npc, :net, :player_wins) } }
  end

  # "TN 7, Bonus +1" (no Bonus when it is 0).
  def group_check_tn_line(r)
    "TN #{r['tn']}" + (r['bonus'].to_i.zero? ? '' : ", Bonus #{r['bonus'].positive? ? '+' : "−"}#{r['bonus'].abs}")
  end

  # "Deception check", "Deception check against Kael and Bran" (author, 2026-12-16):
  # +r+'s opponents, the other row. What the players read: a hidden creature is left out.
  def group_check_title(gc, r)
    title = gc['lore'] ? 'Lore check' : "#{r['skill']} check"
    names = gc['rolls'].select { |x| gc['opposed'] && x['row'] != r['row'] && !x['hidden'] }.map { |x| x['name'] }
    return title if names.empty?
    against = names.size == 1 ? names[0] : "#{names[0..-2].join(', ')}#{names.size > 2 ? ',' : ''} and #{names[-1]}"
    "#{title} against #{against}"
  end

  # A player's view of the public checks they are in: a Lore check hides its
  # type, TN and bonuses.
  # A part already rolled goes once a newer check reaches the player, though
  # others may still be rolling theirs (author, 2026-12-16).
  def group_checks_for_player(creature_id)
    views = group_check_player_views(creature_id)
    views.each_with_index.reject { |v, i| (v[:dice] || v[:watching]) && i < views.size - 1 }.map(&:first)
  end

  # The Player Characters other than +creature_id+ still to roll +gc+.
  def group_check_waiting_for(gc, creature_id)
    group_check_unrolled_pcs(gc).reject { |x| x['creature_id'] == creature_id.to_s }.map { |x| x['name'] }
  end

  # A public check this player is not in, while someone still has to roll:
  # who, so their tablet says so (author, 2026-12-26). They may dismiss it.
  def group_check_watch_view(gc, creature_id)
    waiting = group_check_waiting_for(gc, creature_id)
    return nil if waiting.empty?
    first = gc['rolls'].find { |x| x['row'] == 'first' } || gc['rolls'].first
    title = gc['lore'] ? 'Lore check' : "#{first && first['skill']} check"
    { id: gc['id'], title: title, lore: gc['lore'], watching: true, waiting_for: waiting,
      dice_count: 0, tn: 0, starting_value: 0, params: nil, dice: nil, outcome: nil, against: [] }
  end

  def group_check_player_views(creature_id)
    GROUP_CHECKS.select { |gc| gc['public'] && !Array(gc['dismissed']).include?(creature_id.to_s) }.filter_map do |gc|
      r = gc['rolls'].find { |x| x['pc'] && x['creature_id'] == creature_id.to_s }
      next group_check_watch_view(gc, creature_id) unless r
      lore = gc['lore']
      against = group_check_matches(gc).filter_map do |m|
        next unless m[:first].equal?(r) || m[:second].equal?(r)
        other = m[:first].equal?(r) ? m[:second] : m[:first]
        next if other['hidden'] || m[:player_wins].nil?
        won = m[:first].equal?(r) ? m[:player_wins] : !m[:player_wins]
        "#{won ? 'Succeeded' : 'Failed'} against #{other['name']}"
      end
      # An opposed roll succeeds or fails only against the other side's: no
      # outcome of its own, and who is still to roll until they have (author, 2026-12-26).
      { id: gc['id'], title: group_check_title(gc, r), lore: lore,
        dice_count: r['dice_count'], tn: r['tn'], starting_value: (lore ? 0 : r['starting_value']),
        params: (lore ? nil : group_check_tn_line(r)),
        dice: r['dice'], outcome: (gc['opposed'] ? nil : group_check_outcome(r['dois'], r['fumble_threshold'])),
        against: against, watching: false,
        waiting_for: (r['dice'] ? group_check_waiting_for(gc, creature_id) : []) }
    end
  end
end

# Body: { public, first_mode: all | pcs | npcs | pick, first: [combatant ids],
#         second: [combatant ids], circumstance, skill: key | "lore", lore: type key,
#         pair: index into GROUP_CHECK_PAIRS, first_skill, second_skill (Any / Any) }.
# An app from before 2026-12-21 sends players: [creature ids] (empty: all) and
# npcs: [combatant ids] for the rows, and player_skill / npc_skill.
post '/api/dm/group_check' do
  api_dm!
  api_error(409, 'in combat') if api_in_combat? || encounter_state.phase == :combat
  b = (JSON.parse(request.body.read) rescue {}) || {}
  pub = !!b['public']
  circ = b['circumstance'].to_i
  first, second = group_check_rows(b)
  api_error(422, 'nobody to roll') if first.empty?

  lore = false
  if second.any?
    pair = group_check_pairs[b['pair'].to_i] or api_error(422, 'unknown pair')
    a_skill = pair[1] || (b['first_skill'] || b['player_skill']).to_s
    b_skill = pair[2] || (b['second_skill'] || b['npc_skill']).to_s
    initiator = pair[3]
    boast = pair[4]
    label = "#{Proficiencies.pretty_name(a_skill)} vs #{Proficiencies.pretty_name(b_skill)}#{' (boasting)' if boast}"
  else
    a_skill = b['skill'].to_s
    if a_skill == 'lore'
      lore = true
      a_skill = "lore_#{b['lore']}"
    end
    label = Proficiencies.pretty_name(a_skill)
  end
  [a_skill, (b_skill if second.any?)].compact.each do |k|
    api_error(422, 'unknown skill') unless Proficiencies.attribute_for(k) || k.start_with?('lore_')
  end
  label += " #{circ.positive? ? '+' : "−"}#{circ.abs}" unless circ.zero?

  rolls = first.filter_map { |c| group_check_roll(c, a_skill, circ, row: 'first', boast: boast == a_skill) } +
          second.filter_map { |c| group_check_roll(c, b_skill, -circ, row: 'second', boast: boast == b_skill) }
  gc = { 'id' => SecureRandom.hex(4), 'label' => label, 'public' => pub, 'lore' => lore,
         'opposed' => second.any?, 'initiator' => initiator, 'rolls' => rolls }
  if pub
    group_check_settle!(gc)
  else
    rolls.each { |r| group_check_throw!(r) }
  end
  # A finished check closes itself when the next one starts (author, 2026-12-16).
  GROUP_CHECKS.reject! { |old| old['rolls'].all? { |x| x['dice'] } }
  GROUP_CHECKS << gc
  api_json(ok: true, check: group_check_dm_view(gc))
end

# A player takes a check they have rolled off their own tablet (author, 2026-12-21).
post '/api/group_checks/:id/dismiss' do
  acc = api_character!
  gc = GROUP_CHECKS.find { |x| x['id'] == params[:id] } or api_error(404, 'that check is gone')
  mine = gc['rolls'].find { |r| r['pc'] && r['creature_id'] == acc.id.to_s }
  api_error(422, 'roll it first') if mine && !mine['dice']
  (gc['dismissed'] ||= []) << acc.id.to_s
  api_json(ok: true)
end

post '/api/dm/group_checks/:id/close' do
  api_dm!
  GROUP_CHECKS.reject! { |gc| gc['id'] == params[:id] }
  api_json(ok: true)
end

# The DM rolls for every Player Character still to roll; the rest roll after.
post '/api/dm/group_checks/:id/roll_players' do
  api_dm!
  gc = GROUP_CHECKS.find { |x| x['id'] == params[:id] } or api_error(404, 'that check is gone')
  group_check_unrolled_pcs(gc).each { |r| group_check_throw_pc!(gc, r) }
  group_check_settle!(gc)
  api_json(ok: true, check: group_check_dm_view(gc))
end

# The player rolls their part of a public check; the dice are thrown here.
post '/api/group_checks/:id/roll' do
  acc = api_character!
  gc = GROUP_CHECKS.find { |x| x['id'] == params[:id] && x['public'] } or api_error(404, 'that check is gone')
  r = gc['rolls'].find { |x| x['pc'] && x['creature_id'] == acc.id.to_s } or api_error(404, 'not yours')
  api_error(409, 'already rolled') if r['dice']
  group_check_throw_pc!(gc, r)
  group_check_settle!(gc)
  api_json(ok: true)
end
