# Actions run on the server (docs/project/action_flow.md → On the server).
#
# An action the DM tablet approved needs no Encounter page: its builder
# (lib/server_builder.rb) is stepped here. Every step is asked of someone as a
# prompt (ActionFlow#sync!): a player's on their tablet, everything else on the
# DM tablet. Once every Roll is in, the Rolls are shared and the outcome is
# worked out through the same resolve helpers the page's builder posts to; the
# DM tablet changes its numbers and approves it.
#
# What the page's hosts do after Confirm (public/js/ui/turnAttack.js,
# turnCast.js, turnItem.js, turnSpecial.js, turnBreakFree.js) is done here, per
# kind: #server_preview! and #server_commit!.

SERVER_FLOWS_LOCK = Monitor.new

helpers do
  # Run +f+ on the server from here on.
  def start_server_flow!(f)
    actor = encounter_state.combatant(f.actor_id) or return
    blob = server_flow_blob(f, actor) or return
    builder = ServerBuilder.new(blob)
    alive = encounter_state.combatants.reject { |c| (encounter_state.creature_dead?(c[:id]) rescue false) }
    builder.area_candidates = target_options(alive, roll_id: 'target', self_id: actor[:id])
                              .map { |o| { 'value' => o[:value], 'label' => o[:label] } }
    builder.replay(f.prefill[:choices])
    action_flows.synchronize do
      f.runner = { builder: builder, command: 0, edits: 0 }
      f.needs_open = false
    end
    run_server_flow!(f)
  end

  # The builder as it stands now: a request waits a moment for its approval,
  # and the Combat Pools may have moved. A cast keeps the request's own (a
  # Reaction's differs).
  def server_flow_blob(f, actor)
    case f.kind
    when 'attack' then attack_builder_blob(actor, active_spells: !f.strike_spell.nil?, strike_spell: f.strike_spell)
    when 'item' then item_builder_blob(actor)
    when 'special' then special_builder_blob(actor, f.ability.to_s)
    when 'break_free' then break_free_builder_blob(actor)
    when 'maneuver'
      rules = (f.blob || {})[:maneuver] || (f.blob || {})['maneuver'] || {}
      kind = rules[:kind] || rules['kind']
      target = encounter_state.combatant((rules[:target_id] || rules['target_id']).to_i)
      maneuver_builder_blob(actor, kind.to_s, target)
    else f.blob
    end
  end

  def run_server_flows!
    action_flows.active.select(&:server_run?).each { |f| run_server_flow!(f) }
  end

  # Move +f+ on as far as it goes by itself: a phone answered, rolled, or the
  # DM tablet pressed something.
  def run_server_flow!(f)
    return unless f.server_run?
    SERVER_FLOWS_LOCK.synchronize do
      moved = false
      10.times do
        break unless f.active? && server_flow_step!(f)
        moved = true
      end
      ChangeFeed.instance.bump! if moved
    end
  rescue StandardError => e
    warn "[server flow] #{f.actor_name}: #{f.summary}: #{e.class}: #{e.message}\n  #{Array(e.backtrace).first(6).join("\n  ")}"
    server_failed!(f, "#{e.class}: #{e.message}")
  end

  # One move. True when something changed (and there may be more to do).
  def server_flow_step!(f)
    r = f.runner
    b = r[:builder]
    if (ask = b.fetch)
      b.fulfil!(cast_area_roll_specs(caster_id: f.actor_id, spell_key: ask['spell'], tier_param: ask['tier'],
                                     affected_ids: ask['affected'], around: ask['around'], near: ask['near']) || [])
    end
    server_flow_sync!(f)
    set = f.roll_tasks.each_with_object({}) { |t, h| h[t['roll']['roll_id']] = t['circumstance'] unless t['circumstance'].nil? }
    if set != (r[:circumstances] || {})
      r[:circumstances] = b.circumstances = set
      return true
    end
    server_cannot_defend!(f) || server_flow_answer!(f) || server_flow_command!(f) || server_flow_edits!(f) || server_flow_auto!(f)
  end

  # A target with no defense to pick is not asked: No defense is taken for it,
  # and every screen says why (author, 2026-12-18).
  def server_cannot_defend!(f)
    b = f.runner[:builder]
    c = b.cannot_defend or return false
    return false unless b.pick('defense', c[:value])
    f.runner[:cannot] = "#{f.name_of(f.target_id)} cannot defend (#{c[:why]})"
    f.runner[:cannot_why] = c[:why]
    true
  end

  def server_flow_sync!(f)
    r = f.runner
    s = r[:builder].sync_state.merge('flow_id' => f.id, 'kind' => f.kind, 'actor_id' => f.actor_id,
                                     'strike_spell' => f.strike_spell, 'ui' => server_flow_ui(f))
    s['step'] = r[:ask] if r[:ask]
    s['step'] = s['step'].merge('dm' => true) if s['step']
    action_flows.synchronize do
      f.sync!(s, claimed: ->(_) { true }, player: ->(cid) { claimed_combatant?(cid) }, traits: flow_traits)
      f.note_hidden!(hidden_combatant_ids)
    end
  end

  # The builder's own Rolls (not a reaction's).
  def server_roll_tasks(f)
    b = f.runner[:builder]
    f.roll_tasks.select { |t| b.roll(t['roll']['roll_id']) }
  end

  # What the DM tablet may press, and the outcome's lines.
  def server_flow_ui(f)
    r = f.runner
    b = r[:builder]
    lines = Array(r[:fields]).map do |x|
      { 'label' => x[:label].to_s, 'value' => [x[:value], x[:after] || x[:suffix]].compact.join(' ').strip,
        'key' => x[:key], 'editable' => x[:editable] != false }
    end
    notes = Array(r[:notes]).map { |n| { 'label' => n[:label].to_s, 'value' => n[:value].to_s, 'key' => nil, 'editable' => false } }
    notes.unshift('label' => 'Stopped', 'value' => r[:error].to_s, 'key' => nil, 'editable' => false) if r[:error]
    rolled = b.dice_up? && !b.no_roll && r[:phase] != :result && server_roll_tasks(f).then { |ts| ts.any? && ts.none? { |t| t['value'].nil? } }
    { 'confirm' => !!(r[:confirm] || rolled), 'rider_confirm' => false, 'commit' => !!r[:commit],
      'result' => lines + notes, 'card' => (server_attack_card(f) if f.kind == 'attack' && r[:commit] && r[:res]) }
  end

  # A step answered on a tablet: the builder takes it.
  def server_flow_answer!(f)
    r = f.runner
    b = r[:builder]
    a = f.builder_view[:answer] or return false
    if r[:ask] && r[:ask]['key'] == a[:step]
      return server_catch!(f, a[:value].to_s) if a[:step] == 'catch'
      return server_rend!(f, a[:value].to_s)
    end
    st = b.active_step
    return false unless st && st['key'] == a[:step]
    taken = b.pick(a[:step], a[:value])
    # Not one it could take, or a step that takes several: asked again.
    action_flows.synchronize { f.reask!(a[:step]) } if !taken || b.active_step&.dig('key') == a[:step]
    taken
  end

  # The DM tablet's Approve rolls / Approve (ActionFlow#command!).
  def server_flow_command!(f)
    r = f.runner
    cmd = f.pending_command
    return false if cmd.nil? || cmd[:seq] <= r[:command]
    r[:command] = cmd[:seq]
    if r[:phase] == :result
      return false unless cmd[:action] == 'commit' ? r[:commit] : r[:confirm]
      server_commit!(f)
    else
      return false unless cmd[:action] == 'confirm' && server_flow_ui(f)['confirm']
      server_confirm!(f)
    end
    true
  end

  # Numbers the DM tablet changed on the outcome (ActionFlow#edit_field!).
  def server_flow_edits!(f)
    r = f.runner
    fresh = f.field_edits.select { |e| e[:seq] > r[:edits] }
    return false if fresh.empty?
    r[:edits] = fresh.map { |e| e[:seq] }.max
    fresh.each do |e|
      field = Array(r[:fields]).find { |x| x[:key] == e[:key] && x[:editable] != false }
      field[:value] = [e[:value].to_i, 0].max if field
    end
    true
  end

  # Nothing left to ask: a no-roll action shows what it will do; a rolled one
  # is confirmed once every Roll is in (each was the DM's to approve before
  # it was made).
  def server_flow_auto!(f)
    r = f.runner
    b = r[:builder]
    return server_auto_commit!(f) if r[:phase] == :result
    return false unless b.dice_up?
    return false unless b.no_roll || server_flow_ui(f)['confirm']
    server_confirm!(f, auto: b.no_roll)
    true
  end

  # The outcome applies by itself unless it is a hit: the DM approves a hit's
  # damage, Threshold, Bleed and the rest on the tablet; anything else (a
  # miss, a heal, a buff, Break Free) needs no approval (author, 2026-12-18).
  def server_auto_commit!(f)
    r = f.runner
    return false if r[:error] || r[:ask] || r[:auto_committed] || !(r[:commit] || r[:confirm]) || server_hit?(f)
    r[:auto_committed] = true
    server_commit!(f)
    true
  end

  def server_hit?(f)
    res = f.runner[:res] || {}
    case f.kind
    when 'attack' then !!res['hit']
    when 'cast', 'item' then Array(f.runner[:fields]).any? { |x| x[:key].to_s.start_with?('damage:') && x[:value].to_i.positive? }
    else false
    end
  end

  # Confirm: the Rolls are shared, and the outcome is worked out without
  # changing anything yet.
  def server_confirm!(f, auto: false)
    r = f.runner
    b = r[:builder]
    action_flows.synchronize { f.share! } unless b.no_roll
    results = server_roll_tasks(f).to_h { |t| [t['roll']['roll_id'], t['value'] || {}] }
    r[:detail] = b.detail(results, auto: auto)
    r[:phase] = :result
    r[:rend] = nil
    server_preview!(f)
  end

  def server_failed!(f, message)
    r = f.runner or return
    r.merge!(phase: :result, error: message, fields: [], notes: [], commit: false, confirm: false, ask: nil)
  end

  # A resolve helper's [status, result], with string keys as the page reads it.
  # nil (and the action stops with its reason) when it was refused.
  def server_result(f, pair, fallback)
    res = JSON.parse(JSON.generate(pair[1]))
    return res unless pair[0] >= 400 || res['ok'] == false
    server_failed!(f, res['error'] || fallback)
    nil
  end

  def server_field_values(f) = Array(f.runner[:fields]).reject { |x| x[:editable] == false }.to_h { |x| [x[:key], x[:value].to_i] }

  def server_luck_spends(choices)
    choices.filter_map do |k, v|
      next unless k.start_with?('luck:')
      sid, sign, n, roll_id = v.to_s.split('|')
      next if sign == 'none' || roll_id.nil?
      { 'source_id' => (if sid == 'dm' then nil else sid.start_with?('item:') ? sid : sid.to_i end), 'sign' => sign, 'amount' => n.to_i, 'roll_id' => roll_id }
    end
  end

  def server_preview!(f)
    r = f.runner
    r.merge!(error: nil, fields: [], notes: [], commit: false, confirm: false, ask: nil, res: nil)
    case f.kind
    when 'attack' then server_attack_preview!(f)
    when 'cast', 'item' then server_cast_preview!(f)
    when 'special' then server_special_preview!(f)
    when 'break_free' then server_break_free_preview!(f)
    when 'maneuver' then server_maneuver_preview!(f)
    end
  end

  def server_commit!(f)
    r = f.runner
    pair =
      case f.kind
      when 'attack'
        resolve_attack_request(server_attack_payload(f, true).merge('override' => server_attack_override(f), 'defender_reactions' => []))
      when 'cast', 'item'
        resolve_cast_request(server_cast_payload(f, true).merge('override' => server_cast_override(f)))
      when 'special'
        use_special_request(r[:pending].merge('combatant_id' => f.actor_id, 'ability' => f.ability.to_s, 'flow_id' => f.id))
      when 'break_free'
        break_free_request(r[:pending].merge('combatant_id' => f.actor_id, 'pool' => server_field_values(f)['pool'], 'flow_id' => f.id))
      when 'maneuver'
        v = server_field_values(f)
        maneuver_request(r[:pending].merge('combatant_id' => f.actor_id, 'pool' => v['pool'], 'defense_pool' => v['defense_pool'],
                                           'flow_id' => f.id))
      end
    server_result(f, pair, 'Could not be applied.')
  end

  # --- Attack (public/js/ui/turnAttack.js) -----------------------------------------

  def server_attack_payload(f, commit)
    r = f.runner
    choices = r[:detail]['choices']
    roll = ->(id) { r[:detail]['rolls'].find { |x| x['id'] == id } }
    atk = roll.call('attacker') || {}
    out = { 'target_id' => choices['target'], 'weapon_type' => choices['action'].to_s.split('|').first.to_s, 'commit' => commit,
            'luck' => server_luck_spends(choices), 'flow_id' => f.id,
            'attacker' => { 'id' => f.actor_id, 'dice' => atk['dice_count'], 'speed' => atk['speed'],
                            'successes' => atk['successes'], 'faces' => atk['dice'],
                            'circumstance' => (r[:circumstances] || {})['attacker'] }.compact }
    # Power Attack: dice paid for and held back ("power|<n>").
    out['power_attack'] = choices['power'].to_s.split('|')[1].to_i if choices['power']
    if (ench = roll.call('enchant'))
      out['enchant'] = { 'dice' => ench['dice_count'], 'successes' => ench['successes'], 'tn' => ench['tn'], 'faces' => ench['dice'] }
    end
    out['active_spell_name'] = f.strike_spell if f.strike_spell
    out['rend'] = r[:rend] if r[:rend]
    # "<type>|<dice>", where the type may be "parry:<weapon>".
    kind = (choices['defense'] || 'none').to_s.split('|').first.to_s.split(':').first.to_s
    df = roll.call('defender')
    out['defense'] = if df && kind != 'none'
                       { 'choice' => kind, 'id' => choices['target'], 'dice' => df['dice_count'], 'speed' => df['speed'].to_i,
                         'successes' => df['successes'] }
                     else
                       { 'choice' => 'none' }
                     end
    # "shield:<caster>|<dice>": an ally's shield, an Opposing Roll of its own.
    ally, ally_dice = (choices['ally_defense'] || 'none').to_s.split('|')
    if ally.to_s.start_with?('shield:')
      out['shield'] = { 'id' => ally.split(':')[1].to_i, 'dice' => ally_dice.to_i, 'successes' => (roll.call('shield') || {})['successes'].to_i }
    end
    # Timely Inspiration: "inspire:<caster>|<dice>", rolled as "inspire-<caster>".
    inspiration = choices.select { |k, _| k.start_with?('inspire:') }.values.filter_map do |v|
      who, dice = v.to_s.split('|')
      next unless who.to_s.start_with?('inspire:') && dice.to_i.positive?
      id = who.split(':')[1].to_i
      { 'id' => id, 'dice' => dice.to_i, 'successes' => (roll.call("inspire-#{id}") || {})['successes'].to_i }
    end
    out['inspiration'] = inspiration unless inspiration.empty?
    out
  end

  def server_attack_preview!(f)
    r = f.runner
    res = server_result(f, resolve_attack_request(server_attack_payload(f, false)), 'Could not resolve the attack.') or return
    r[:res] = res
    # Rend (talents.yaml → Rend): asked before the damage settles, so its
    # reactions answer the whole wound.
    if res['rend_available']
      r[:notes] = [{ label: 'Rend', value: "The claw hits for #{res['damage'].to_i} damage. A second claw lands with it as one wound." }]
      r[:ask] = { 'key' => 'rend', 'label' => 'Rend',
                  'options' => [{ 'value' => 'second', 'label' => 'Second claw', 'group' => 'second' },
                                { 'value' => 'stop', 'label' => 'Stop at one claw', 'group' => 'stop' }] }
      return
    end
    fields = [{ key: 'damage', label: 'Damage', value: res['damage'].to_i, suffix: res['damage_type'] },
              { key: 'threshold', label: 'Threshold', value: res['threshold'].to_i + res['damage_resilience'].to_i,
                after: "#{res['threshold'].to_i} weapon + #{res['damage_resilience'].to_i} Damage Resilience" }]
    if (ench = res['enchantment'])
      fields << if ench.key?('shock') then { key: 'shock', label: "#{ench['label']} shock", value: ench['shock'].to_i }
                else { key: 'enchant_damage', label: "#{ench['label']} damage", value: ench['damage'].to_i, suffix: ench['damage_type'] }
                end
      # Only a weapon that hurts its wielder (Vicious), on an attack that rolled a 1.
      self_damage = ench['self_damage']
      if self_damage && self_damage['amount'].to_i.positive?
        fields << { key: 'self_damage', label: 'Self damage (wielder)', value: self_damage['amount'].to_i, suffix: self_damage['severity'] }
      end
    end
    bm = res.dig('damage_math', 'bleed') || {}
    fields << { key: 'bleed', label: 'Bleed', value: res['bleed'].to_i,
                after: if bm['immune'] then "(immune: #{bm['immune'].to_s.split('_').map(&:capitalize).join(' ')})"
                       elsif res['bleed'].to_i.positive? then "(#{bm['weapon'].to_i} #{bm['spell'] ? 'spell Tier' : 'weapon Bleed'} + #{bm['damage'].to_i} damage)"
                       end }
    fields << { key: 'poison', label: 'Poison', value: res['poison'].to_i, suffix: res['poison_name'] } if res['poison_name']
    r[:fields] = fields + server_pool_fields(f, res)
    r[:notes] = server_ends_notes(res)
    r[:commit] = true
  end

  def server_pool_fields(f, res)
    Array(res['pool_spends']).select { |s| s['amount'].to_i.positive? }.map do |s|
      { key: "pool:#{s['id']}", label: "Combat Pool — #{f.name_of(s['id'])}", value: s['amount'].to_i }
    end
  end

  # A hostile action ends the Conditions that say so (lulled).
  def server_ends_notes(res)
    Array(res['ends_conditions']).map { |e| { label: "Ends #{e['label']}", value: Array(e['names']).join(', ') } }
  end

  def server_rend!(f, value)
    r = f.runner
    if value == 'second'
      # This claw's damage is held: it lands with the next claw.
      r[:rend] = 'hold'
      r[:ask] = nil
      server_result(f, resolve_attack_request(server_attack_payload(f, true)), 'Could not resolve the attack.')
    else
      r[:rend] = 'decline'
      server_preview!(f)
    end
    true
  end

  # A Steal's Critical: the attacker catches the item, or lets it fall.
  def server_catch!(f, value)
    r = f.runner
    r[:catch] = value == 'catch' ? 'catch' : 'drop'
    r[:ask] = nil
    server_preview!(f)
    true
  end

  def server_attack_override(f)
    v = server_field_values(f)
    res = f.runner[:res]
    out = v.slice('damage', 'bleed', 'poison', 'enchant_damage', 'shock', 'self_damage')
    out['threshold'] = v['threshold'] if v.key?('threshold') && v['threshold'] != res['threshold'].to_i + res['damage_resilience'].to_i
    server_pool_override(v, out)
  end

  def server_pool_override(values, out)
    pools = values.select { |k, _| k.start_with?('pool:') }.map { |k, amount| { 'id' => k.delete_prefix('pool:').to_i, 'amount' => amount } }
    out['pool_spends'] = pools unless pools.empty?
    out
  end

  # The DM tablet's damage card (#damage_card_view): the numbers as they stand.
  def server_attack_card(f)
    res = f.runner[:res]
    v = server_field_values(f)
    return nil unless res && v.key?('damage')
    bucket = v['threshold'] || (res['threshold'].to_i + res['damage_resilience'].to_i)
    ench = res['enchantment']
    severity = Encounter::Severity.runtime_bucket([v['damage'], 0].max, threshold: bucket, damage_resilience: 0)
    { 'hit' => !!res['hit'], 'net_dos' => res['net_dos'].to_i, 'damage' => v['damage'], 'damage_type' => res['damage_type'].to_s,
      'math' => res['damage_math'], 'threshold' => bucket,
      'threshold_math' => { 'weapon' => res['threshold'].to_i, 'resilience' => res['damage_resilience'].to_i },
      'severity' => severity.transform_keys(&:to_s),
      'enchantment' => (if ench && !ench.key?('shock')
                          { 'label' => ench['label'], 'damage_type' => ench['damage_type'].to_s, 'math' => ench['math'],
                            'damage' => v['enchant_damage'] || ench['damage'].to_i, 'severity' => ench['severity_map'] || {} }
                        end) }
  end

  # --- Cast and Item (public/js/ui/turnCast.js, turnItem.js) --------------------------

  def server_cast_payload(f, commit)
    r = f.runner
    choices = r[:detail]['choices']
    rolls = r[:detail]['rolls']
    caster = rolls.find { |x| x['id'] == 'caster' } || {}
    item = f.kind == 'item' ? (r[:builder].extras['items'] || {})[choices['spell'].to_s] : nil
    name = item ? item['spell'] : choices['spell']
    # The Skill rides the Dice option: "<spell>|<skill>|<n>" (an Item's: "<stack>|<skill>").
    dice = choices['dice'].to_s.split('|')
    skill = f.kind == 'item' ? dice[1] : (dice[-2] if dice.length >= 3)
    out = { 'commit' => commit, 'spell_name' => name, 'spell' => { 'name' => name, 'cast_skill' => skill },
            'luck' => server_luck_spends(choices), 'flow_id' => f.id,
            'caster' => { 'id' => f.actor_id, 'dice' => caster['dice_count'], 'speed' => caster['speed'].to_i,
                          'successes' => caster['successes'], 'aces' => caster['crits'].to_i,
                          'circumstance' => (r[:circumstances] || {})['caster'] }.compact,
            'targets' => server_cast_targets(choices, rolls, r[:detail]['caught']) }
    if f.kind == 'item'
      out['spell']['tier'] = item && item['tier']
      out['item'] = item&.slice('ref', 'owner_id', 'form', 'tier', 'item_type', 'display')
    end
    out
  end

  # Each caught creature's Save; a single target's Save or Defensive Action
  # — and, for a burst, the Saves of the creatures around it after it.
  # +caught+: the creatures of a cast that allows no Save.
  def server_cast_targets(choices, rolls, caught = nil)
    saves = rolls.select { |x| x['id'].start_with?('save-') }.map do |x|
      { 'id' => x['id'].delete_prefix('save-').to_i, 'save' => { 'successes' => x['successes'], 'aces' => x['crits'].to_i } }
    end
    saves += Array(caught).map { |id| { 'id' => id.to_i } }
    picked = choices['target'].to_s
    return saves if ['', 'none', 'multi', 'place', 'around'].include?(picked)
    own = rolls.find { |x| x['id'] == 'target' } || {}
    kind = choices['defense'].to_s.split('|').first.to_s
    target = { 'id' => choices['target'] }
    if kind.start_with?('save')
      target['save'] = { 'successes' => own['successes'].to_i, 'aces' => own['crits'].to_i }
    elsif %w[dodge block].include?(kind)
      target['defense'] = { 'choice' => kind, 'successes' => own['successes'].to_i, 'aces' => own['crits'].to_i,
                            'dice' => own['dice_count'].to_i, 'speed' => own['speed'].to_i }
    elsif kind == 'none'
      target['defense'] = { 'choice' => 'none' }
    end
    [target] + saves
  end

  def server_cast_preview!(f)
    r = f.runner
    res = server_result(f, resolve_cast_request(server_cast_payload(f, false)), 'Could not resolve the cast.') or return
    r[:res] = res
    split = ->(sev) { %w[minor moderate major].filter_map { |k| "#{sev[k]} #{k}" if sev.to_h[k].to_i.positive? }.join(', ').then { |t| t.empty? ? 'none' : t } }
    # An Item supplies its Spell: no Mana.
    fields = res['consumable'] ? [] : [{ key: 'mana', label: 'Mana', value: res['mana_spent'].to_i }]
    fields.concat(server_pool_fields(f, res))
    targets = Array(res['targets'])
    applied = ->(t, kind) { Array(t['applied']).select { |a| a['kind'] == kind } }
    healed = targets.reject { |t| applied.call(t, 'heal').empty? }
    healed.each do |t|
      applied.call(t, 'heal').each do |a|
        sev = a['severity_map'] || a['healed'] || {}
        %w[minor moderate major].each do |k|
          next unless sev[k].to_i.positive?
          fields << { key: "heal:#{t['id']}:#{k}", label: "Heal #{"#{f.name_of(t['id'])} — " if healed.size > 1}#{k}", value: sev[k].to_i }
        end
      end
    end
    damaged = targets.reject { |t| applied.call(t, 'damage').empty? }
    damaged.each do |t|
      a = applied.call(t, 'damage').first
      fields << { key: "damage:#{t['id']}", label: "Damage #{f.name_of(t['id']) if damaged.size > 1}".strip, value: a['amount'].to_i,
                  suffix: "#{a['damage_type']} (#{split.call(a['severity_map'])})" }
    end
    tox = res['toxicity'] || {}
    notes = [{ label: res['spell'] || 'Spell',
               value: "#{res['cast_skill']}#{" · Toxicity #{tox['requested'].to_i}#{", #{tox['charisma_damage']} Charisma damage" if tox['charisma_damage'].to_i.positive?}" if tox['requested'].to_i.positive?}" }]
    targets.each do |t|
      fx = Array(t['applied']).reject { |a| %w[heal damage].include?(a['kind']) }.filter_map { |a| server_effect_text(a) }.join(', ')
      fx = 'nothing restored: too much magic toxicity' if t['oversaturated'] && fx.empty?
      notes << { label: f.name_of(t['id']), value: "#{t['outcome']}#{', critical' if t['critical']}#{" — #{fx}" unless fx.empty?}" }
    end
    notes << { label: res['wand']['label'], value: res['wand']['value'] } if res['wand']
    notes << { label: 'Casting check', value: 'Critical' } if res['critical']
    if (time = res.dig('sustain', 'time'))
      notes << { label: 'Casting time', value: "#{time['dice'] || time['amount'].to_i} #{time['unit']}#{', rolled when approved' if time['dice']}" }
    elsif res['sustain']
      notes << { label: 'Sustain', value: res['sustain']['kind'].to_s }
    end
    if res['rolled_before']
      notes << { label: 'Rolled before', value: res['rolled_before'].map do |s|
        "#{s['name'] || f.name_of(s['id'])} #{s['outcome'].to_s.start_with?('saved') ? 'saved' : 'failed'}#{' (critical)' if s['critical']}"
      end.join(', ') }
    end
    if (rt = res['roll_tables'])
      notes << { label: 'Roll tables', value: rt['times'].to_i.positive? ? "#{rt['times'].to_i} × #{Array(rt['tables']).join(', ')}, rolled when approved" : 'no Success: nothing is rolled' }
    end
    r[:fields] = fields
    r[:notes] = notes + server_ends_notes(res)
    # Nothing was rolled: the one Confirm applies it.
    r[r[:detail]['noRoll'] ? :confirm : :commit] = true
  end

  def server_effect_text(a)
    case a['kind']
    when 'mana' then "mana +#{a['restored'] || a['amount']}"
    when 'slay' then 'slain'
    when 'affliction' then "#{a['name'].to_s.tr('_', ' ')} #{a['amount'].to_i}#{' as its turn starts' if a['on_turn']}"
    when 'poison_relief' then "each poison −#{a['amount'].to_i}"
    when 'mending' then "heals over #{a['turns'].to_i} turns"
    when 'temp_hp' then "temp HP #{a['amount'].to_i}"
    when 'effect' then "#{a['name']}#{" (#{a['turns'].to_i} #{a['turns'].to_i == 1 ? 'turn' : 'turns'})" if a['turns']}"
    when 'bleed_reduction' then "bleeding −#{(a['removed'] || a['requested']).to_i}"
    else a['error'] && "error: #{a['error']}"
    end
  end

  def server_cast_override(f)
    v = server_field_values(f)
    out = v.slice('mana')
    heals = Hash.new { |h, k| h[k] = {} }
    v.each do |k, amount|
      kind, id, severity = k.split(':')
      heals[id.to_i][severity] = amount if kind == 'heal'
    end
    out['heals'] = heals.map { |id, map| { 'target_id' => id, 'severity_map' => map } } unless heals.empty?
    damages = v.select { |k, _| k.start_with?('damage:') }.map { |k, amount| { 'target_id' => k.delete_prefix('damage:').to_i, 'amount' => amount } }
    out['damages'] = damages unless damages.empty?
    server_pool_override(v, out)
  end

  # --- Special Ability and Break Free (turnSpecial.js, turnBreakFree.js) ---------------

  def server_pending(f, roll_id)
    d = f.runner[:detail]
    roll = d['rolls'].find { |x| x['id'] == roll_id } || {}
    { 'dice' => roll['dice_count'].to_i, 'successes' => roll['successes'].to_i, 'luck' => server_luck_spends(d['choices']) }
  end

  def server_special_preview!(f)
    r = f.runner
    r[:pending] = server_pending(f, 'performance')
    luck = r[:pending]['successes'] * (r[:builder].extras['reservoir_ratio'] || 1).to_i
    r[:notes] = [{ label: 'Luck', value: "Gaining #{luck} luck point#{'s' unless luck == 1}" }]
    r[:commit] = true
  end

  def server_break_free_preview!(f)
    r = f.runner
    rules = r[:builder].extras['break_free'] || {}
    p = r[:pending] = server_pending(f, 'break_free')
    held = condition_label(rules['condition'])
    outcome = if p['successes'] < rules['needs'].to_i.clamp(1..) then "Still #{held}"
              elsif rules['leaves'] then "#{condition_label(rules['leaves'])} instead of #{held}"
              else "No longer #{held}"
              end
    r[:fields] = [({ key: 'pool', label: "Combat Pool — #{f.actor_name}", value: [p['dice'], rules['minimum'].to_i].max } unless rules['save']),
                  { key: 'successes', label: 'Successes', value: p['successes'], editable: false }].compact
    r[:notes] = [{ label: 'Result', value: outcome }]
    r[:commit] = true
  end
end

# Every tablet's fetch moves the server's actions on first, so what it reads
# is where they stand; what a tablet sent moves them on before the next fetch.
before('/api/*') { run_server_flows! }
after('/api/*') { run_server_flows! if request.post? }
