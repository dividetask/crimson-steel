require 'json'
require 'cgi'

# The Action Builder, run on the server (docs/project/action_flow.md → On the
# server): the same blob the Encounter page's builder runs
# (public/js/ui/actionBuilder.js), stepped here so an action needs no page.
#
# It owns the steps and the Rolls' parameters only. Who answers a step, the
# dice, and what the action does are the driver's (lib/routes/server_flows.rb).
class ServerBuilder
  DICE = '__dice'.freeze
  # A step that takes several creatures is answered one at a time: each
  # answer adds or removes one, this one finishes.
  DONE = '__done'.freeze

  attr_reader :steps, :choices, :rolls, :no_roll, :spread, :fetch, :extras
  # Creatures an area may catch, as options ({ 'value', 'label' }): with no
  # Map on the server, the Game Master names them.
  attr_accessor :area_candidates

  def initialize(blob)
    blob = JSON.parse(JSON.generate(blob))
    @steps = Array(blob['steps'])
    @rolls = Array(blob['rolls'])
    @extras = blob.except('steps', 'rolls')
    @choices = {}
    @luck = {}
    @state = {}
    @summaries = {}
    @picked = {}
    @circumstances = {}
    @area_candidates = []
    activate_from(0)
  end

  def step(key) = @steps.find { |s| s['key'] == key.to_s }
  def roll(id) = @rolls.find { |r| r['id'].to_s == id.to_s }
  def active_step = @steps.find { |s| @state[s['key']] == 'active' }
  def dice_up? = @state[DICE] == 'active'
  def in_play = @rolls.reject { |r| r['excluded'] }
  def summary(key) = @summaries[key.to_s]
  def choice_values = @choices.transform_values { |c| c['value'] }

  # A defense with nothing to pick: why ("flatfooted", "no dice") and the
  # No defense option to answer it with; nil when there is a defense to pick.
  def cannot_defend
    st = active_step
    return nil unless st && st['key'] == 'defense'
    opts = interactive(st)
    none = opts.find { |o| o['group'].to_s == 'none' } or return nil
    real = opts.reject { |o| o['group'].to_s == 'none' }
    why = if real.empty? then 'flatfooted'
          elsif real.all? { |o| o['disabled'] } then 'no dice'
          end
    why && { why: why, value: none["value"] }
  end

  # Answer the step +key+ with +value+. False when it is not the step being
  # asked, or not one of its options.
  def pick(key, value)
    st = step(key)
    return false unless st && @state[st['key']] == 'active'
    return pick_luck(st, value) if st['dynamic'] == 'luck'
    return value.to_s == DONE ? several_done(st) : toggle(st, value) if several?(st)
    opt = options_for(st).find { |o| o['kind'] != 'info' && o['value'].to_s == value.to_s }
    return false if opt.nil? || opt['disabled']
    choose(st, opt)
    if opt['cast']
      @no_roll = !opt['cast']['roll']
      @burst = !!opt['cast']['burst']
      @unsaved = !!opt['cast']['unsaved']
    end
    unless opt['spell_name'].nil?
      @spell_name = opt['spell_name']
      @spell_tier = opt['spell_tier']
    end
    burst_targeted(opt['value']) if st['key'] == 'target' && @burst
    @summaries[st['key']] = opt['summary'] || strip(opt['label']) unless st['no_summary']
    # An Area around the caster names whom it catches: each rolls its own Save.
    caught(opt['caught'].map { |c| c['combatant_id'] }, opt['summary']) if opt['caught']
    activate_from(index(st['key']) + 1)
    true
  end

  # Make the choices a request declared ([[step, value], ...] in step order).
  # Returns the steps it could not answer: they are asked as usual.
  def replay(pairs)
    Array(pairs).filter_map do |key, value|
      key = key.to_s
      next if @choices[key] && @choices[key]['value'].to_s == value.to_s
      st = step(key)
      if st && several?(st) && @state[key] == 'active'
        named = value.to_s.split(',').map { |v| toggle(st, v) }
        next several_done(st) ? nil : key if named.any? && named.all?
        @picked.delete(key)
        next key
      end
      pick(key, value) ? nil : key
    end
  end

  # The Circumstance the DM set on a Roll ({ roll id => amount }): it replaces
  # what the Roll has.
  def circumstances=(set)
    return if set == @circumstances
    @circumstances = set
    preview_tns
  end

  # The no-roll action reached its end: there is nothing to roll, only to confirm.
  def nothing_to_roll? = dice_up? && !!@no_roll

  # --- What the flow mirrors (ActionFlow#sync!) ---------------------------------

  def sync_state
    target = choice_values['target'].to_s
    { 'choices' => choice_values, 'target_id' => (target.match?(/\A\d+\z/) ? target.to_i : nil),
      'step' => (st = active_step) && step_state(st),
      'rolls' => (rolls_state if dice_up? && !@no_roll) }
  end

  # What Confirm hands on: the choices and every Roll in play with its result
  # (+results+: { roll id => { 'successes', 'crits', 'final' } }).
  def detail(results, auto: false)
    rolls = in_play.map do |r|
      v = results[r['id'].to_s] || {}
      { 'id' => r['id'].to_s, 'side' => r['side'], 'successes' => v['successes'].to_i, 'crits' => v['crits'].to_i,
        'dice_count' => r['dice_count'], 'speed' => r['speed'], 'tn' => r['tn'], 'dice' => v['final'] }
    end
    { 'choices' => choice_values, 'rolls' => rolls, 'caught' => (@caught if @unsaved), 'noRoll' => !!@no_roll, 'auto' => auto }
  end

  # The Save Rolls of the creatures a cast catches, asked for in #fetch
  # ({ 'spell', 'tier', 'affected' | 'around', 'near' }).
  def fulfil!(rolls)
    asked = @fetch or return
    @fetch = nil
    rolls = JSON.parse(JSON.generate(rolls))
    drop_save_rolls
    set_excluded('target', true) if asked['affected']
    @rolls.concat(rolls)
    if asked['around'] && !asked['near'] && rolls.any?
      @summaries['target'] = "#{strip(@choices.dig('target', 'label'))} — also #{rolls.map { |r| r['creature_name'] }.join(', ')}"
    end
    preview_tns
  end

  private

  def index(key) = @steps.index { |s| s['key'] == key.to_s }
  def strip(html) = CGI.unescapeHTML(html.to_s.gsub(/<[^>]*>/, '')).strip

  def options_for(st)
    return [] if st['dynamic'] == 'luck'
    return st['options'] if st['options']
    return [] unless st['options_by'] && st['options_map']
    part = st['options_by_value'] ? 'value' : 'key'
    st['options_map'][map_key(st['options_by'], part)] || []
  end

  def header_options_for(st)
    return st['header_options'] || [] unless st['header_options_by'] && st['header_options_map']
    st['header_options_map'][map_key(st['header_options_by'], 'key')] || []
  end

  def map_key(by, part) = by.map { |s| @choices[s] ? @choices[s][part].to_s : '' }.join('|')

  # A conjured weapon's strike listed with the Spells opens another builder: not this one's to pick.
  def interactive(st) = options_for(st).reject { |o| o['header_only'] || o['kind'] == 'info' || o['strike'] }

  def choose(st, opt)
    @choices[st['key']] = { 'value' => opt['value'], 'label' => opt['label'],
                            'key' => opt['key'].nil? ? opt['value'] : opt['key'] }
    apply_patch(opt['patch'])
    @state[st['key']] = 'complete'
  end

  # The first step from +idx+ with something to ask becomes the one being
  # asked; with none left, the dice are up.
  def activate_from(idx)
    @steps[idx..].to_a.each do |st|
      key = st['key']
      if st['dynamic'] == 'luck'
        if @no_roll || luck_targets(st).empty?
          @state[key] = 'complete'
          next
        end
        return @state[key] = 'active'
      end
      opts = interactive(st)
      if opts.empty?
        @state[key] = 'complete'
        next
      end
      if opts.length == 1 && opts.first['auto']
        choose(st, opts.first)
        next
      end
      return @state[key] = 'active'
    end
    @state[DICE] = 'active'
    preview_tns
  end

  # --- Several creatures (a multi-target Spell, an area, a burst's neighbours) ---

  # An area with no Map: its "Place on the map" option is the only one.
  def area?(st) = st['key'] == 'target' && interactive(st).any? { |o| o['place'] }

  def several_max(st)
    return Float::INFINITY if st['pick_many'] || area?(st)
    return 0 unless st['key'] == 'target' && st['multi_by'] && st['multi_map']
    st['multi_map'][map_key(st['multi_by'], 'key')].to_i
  end

  def several?(st) = several_max(st) > 1

  def several_options(st) = area?(st) ? @area_candidates : interactive(st).reject { |o| o['disabled'] }

  def picked(st) = several_options(st).select { |o| (@picked[st['key']] || []).include?(o['value'].to_s) }

  def toggle(st, value)
    opt = several_options(st).find { |o| o['value'].to_s == value.to_s } or return false
    list = (@picked[st['key']] ||= [])
    v = opt['value'].to_s
    return !!list.delete(v) if list.include?(v)
    return false if list.length >= several_max(st)
    list << v
    true
  end

  def several_done(st)
    sel = picked(st)
    names = sel.map { |o| strip(o['label']) }.join(', ')
    ids = sel.map { |o| o['value'].to_i }
    key = st['key']
    if st['pick_many']
      names = 'nobody' if sel.empty?
      @choices[key] = { 'value' => ids.empty? ? 'none' : ids.join(','), 'key' => 'multi', 'label' => names }
      @state[key] = 'complete'
      @summaries[key] = names
      burst_targeted(@choices.dig('target', 'value'), ids)
      activate_from(index(key) + 1)
    elsif area?(st)
      opt = interactive(st).find { |o| o['place'] }
      choose(st, opt)
      caught(ids, names.empty? ? 'no creatures' : names)
    else
      return false if sel.empty?
      @choices[key] = { 'value' => 'multi', 'key' => 'multi', 'label' => names }
      @state[key] = 'complete'
      caught(ids, names)
      activate_from(index(key) + 1)
    end
    true
  end

  # The creatures a cast catches each roll a Save by itself (a Spread Check);
  # there is no single Defense to choose.
  def caught(ids, names)
    @spread = true
    @caught = ids
    @summaries['target'] = names
    skip_step('defense')
    # Aimed at a point ("Silence@point"): nobody saves,
    # unless the cast rolls for its Area's own Save (Grease).
    return if @no_roll && @choices.dig('spell', 'value').to_s.end_with?('@point')
    @fetch = fetch_for('affected' => ids)
  end

  def burst_targeted(target, near = nil)
    @spread = true
    @fetch = fetch_for('around' => target, 'near' => near)
  end

  def fetch_for(what)
    { 'spell' => @spell_name || @choices.dig('spell', 'value'), 'tier' => @spell_tier }.merge(what)
  end

  def skip_step(key)
    i = index(key) or return
    @choices[key] = { 'value' => 'skip', 'label' => 'skip', 'key' => 'skip' }
    @state[key] = 'complete'
    @summaries.delete(key)
    activate_from(i + 1)
  end

  def drop_save_rolls = @rolls.reject! { |r| r['id'].to_s.start_with?('save-') }

  # --- Luck (one step per source) -----------------------------------------------

  # The Rolls this source may still aid or hamper: one source aids and one
  # hampers each Roll (talents.yaml → Bardic Inspiration).
  def luck_targets(st)
    src = st.dig('luck', 'source') || {}
    taken = lambda do |roll_id, sign|
      @luck.any? { |k, ch| k != st['key'] && ch && ch['roll_id'] == roll_id && ch['sign'] == sign }
    end
    Array(st.dig('luck', 'targets')).filter_map do |t|
      r = roll(t['roll_id'])
      cap = [src['amount'].to_i, r && !r['excluded'] ? r['dice_count'].to_i : 0].min
      next if cap <= 0
      pos = !taken.call(t['roll_id'], 'pos')
      neg = !!src['penalty'] && !taken.call(t['roll_id'], 'neg')
      { 'roll_id' => t['roll_id'], 'cap' => cap, 'pos' => pos, 'neg' => neg } if pos || neg
    end
  end

  def pick_luck(st, value)
    sid, sign, count, roll_id = value.to_s.split('|')
    heading = st['heading'] || 'Luck'
    if sign == 'none' || roll_id.nil?
      @luck[st['key']] = nil
      label = 'No luck'
    else
      t = luck_targets(st).find { |x| x['roll_id'] == roll_id }
      n = count.to_i
      return false unless t && %w[pos neg].include?(sign) && t[sign] && n.between?(1, t['cap'])
      @luck[st['key']] = { 'roll_id' => roll_id, 'sign' => sign, 'count' => n }
      label = "#{sign == 'pos' ? '+' : '−'}#{n} #{roll_label(roll_id)}"
    end
    @choices[st['key']] = { 'value' => value.to_s, 'label' => label, 'key' => value.to_s }
    @summaries[st['key']] = "#{heading}: #{label}"
    recompute_luck
    @state[st['key']] = 'complete'
    activate_from(index(st['key']) + 1)
    true
  end

  # Per Roll the aid and the hampering cancel: 3 Luck against 1 unluck rerolls
  # 2 as Luck. Sources do not add up: the highest of each counts.
  def recompute_luck
    agg = Hash.new { |h, k| h[k] = { 'pos' => 0, 'neg' => 0 } }
    @luck.each_value { |ch| agg[ch['roll_id']][ch['sign']] = [agg[ch['roll_id']][ch['sign']], ch['count']].max if ch }
    @rolls.each do |r|
      net = agg.key?(r['id'].to_s) ? agg[r['id'].to_s]['pos'] - agg[r['id'].to_s]['neg'] : 0
      r['positive_reroll'] = [net, 0].max
      r['negative_reroll'] = [-net, 0].max
    end
  end

  def roll_label(roll_id)
    r = roll(roll_id) or return roll_id
    name = r['roll_name'].to_s.delete('()').strip
    name.empty? ? r['creature_name'].to_s : name
  end

  # --- Patches (an option's effect on the Rolls) ----------------------------------

  def apply_patch(patch)
    return unless patch
    each = ->(op, &blk) { Array(patch[op]).each { |p| (r = roll(p['id'])) && blk.call(r, p) } }
    each.call('set_dice') do |r, p|
      r['dice_count'] = p['count']
      r.delete('_base_dice')
    end
    # Better Lucky Than Good halves the attacker's dice; another defense puts them back.
    each.call('scale_dice') do |r, p|
      base = (r['_base_dice'] ||= r['dice_count'])
      scaled = base * (p['num'] || 1) / (p['den'] || 1)
      r['dice_count'] = [base, [p['min'] || 1, scaled].max].min
    end
    each.call('restore_dice') { |r, _| r['dice_count'] = r.delete('_base_dice') if r['_base_dice'] }
    each.call('set_speed') { |r, p| r['speed'] = p['speed'] }
    each.call('set_bpl') { |r, p| r['bonus_penalty_list'] = p['bonus_penalty_list'] || [] }
    each.call('set_no_propagate') { |r, p| r['no_propagate'] = p['types'] || [] }
    each.call('set_critical') { |r, p| r['critical_modifier'] = p['value'] }
    each.call('set_primary') { |r, p| r['primary'] = !!p['primary'] }
    each.call('set_condition_reroll') do |r, p|
      p['clear'] ? r.delete('condition_reroll') : r['condition_reroll'] = { 'scope' => p['scope'], 'label' => p['label'] }
    end
    each.call('set_name') do |r, p|
      r['creature_name'] = p['creature_name'] unless p['creature_name'].nil?
      r['roll_name'] = p['roll_name'] unless p['roll_name'].nil?
    end
    Array(patch['set_excluded']).each { |p| set_excluded(p['id'], p['excluded']) }
    preview_tns
  end

  def set_excluded(id, excluded)
    r = roll(id) and r['excluded'] = !!excluded
  end

  # --- Target Numbers (check_resolution_design.md → Propagation) ------------------

  # Every Roll in play gets its TN: its own Bonuses and Penalties, plus what
  # crosses from the other side.
  def preview_tns
    rolls = in_play
    supporting = rolls.select { |r| r['side'] == 'supporting' }
    opposing = rolls.select { |r| r['side'] == 'opposing' }
    natural = propagate(supporting, opposing, {})
    rolls.each { |r| r['circumstance'] = DiceResolution.circumstance_of(natural[r['id'].to_s]) }
    lists = @circumstances.empty? ? natural : propagate(supporting, opposing, @circumstances)
    rolls.each do |r|
      tn = DiceResolution.compute_target_number(lists[r['id'].to_s])
      r['tn'] = tn[:tn]
      # A weapon's extra dice share the TN, not the Starting Value: it counts once per Check.
      r['starting_value'] = r['extra_dice'] || !primary?(r, supporting, opposing) ? 0 : tn[:starting_value]
    end
  end

  # check_resolution_design.md → Primary rollers; mirrors CheckResolution.isPrimary
  # (public/js/check.js). A Roll's own flag wins; in a Spread Check each Opposer
  # is a separate saver; otherwise only the Primary Roll keeps its Starting Value.
  def primary?(r, supporting, opposing)
    return r['primary'] if [true, false].include?(r['primary'])
    return opposing.include?(r) if @spread
    supporting.first.equal?(r)
  end

  # { roll id => its list after propagation }. The Primary Roll takes from
  # every opposing Roll and the Lead Opposing Roll from every supporting one; the
  # others take from the first of the other side only. Entries cross inverted.
  def propagate(supporting, opposing, set)
    extend = lambda do |r, sources|
      list = Array(r['bonus_penalty_list']).map(&:dup)
      sources.compact.each do |src|
        next if src.equal?(r)
        Array(src['bonus_penalty_list']).each do |type, value, source|
          next if Array(src['no_propagate']).include?(type) || type == 'Ascendancy'
          list << [type, -value, source].compact
        end
      end
      amount = set[r['id'].to_s]
      next list if amount.nil?
      list = list.reject { |type, _| type == DiceResolution::CIRCUMSTANCE }
      amount.to_i.zero? ? list : list + [[DiceResolution::CIRCUMSTANCE, amount.to_i, 'DM']]
    end
    out = {}
    supporting.each_with_index { |r, i| out[r['id'].to_s] = extend.call(r, i.zero? ? opposing : [opposing.first]) }
    opposing.each_with_index { |r, j| out[r['id'].to_s] = extend.call(r, j.zero? ? supporting : [supporting.first]) }
    out
  end

  # --- State for the flow ---------------------------------------------------------

  def step_state(st)
    base = { 'key' => st['key'], 'label' => strip(st['label']) }
    if st['dynamic'] == 'luck'
      open = luck_targets(st).to_h { |t| [t['roll_id'], t] }
      targets = Array(st.dig('luck', 'targets')).map do |t|
        r = roll(t['roll_id'])
        who = r ? r['creature_name'].to_s : ''
        what = r ? r['roll_name'].to_s.delete('()').strip : ''
        label = !who.empty? && who != '—' && !what.empty? ? "#{who}’s #{what}" : (r ? roll_label(t['roll_id']) : t['label'] || t['roll_id'])
        { 'roll_id' => t['roll_id'], 'label' => label, 'cap' => open.dig(t['roll_id'], 'cap').to_i }
      end
      return base.merge('luck' => { 'source' => st.dig('luck', 'source') || {}, 'targets' => targets })
    end
    return base.merge('options' => several_state(st)) if several?(st)
    options = (header_options_for(st) + interactive(st)).map do |o|
      { 'value' => o['value'], 'label' => strip(o['label']), 'summary' => strip(o['summary'] || o['label']),
        'group' => o['group'], 'disabled' => !!o['disabled'], 'speed' => o['speed'].to_i, 'fixed' => !!o['fixed'] }
    end
    base.merge('options' => options)
  end

  # One option per creature (ticked when chosen), then Done.
  def several_state(st)
    chosen = picked(st)
    names = chosen.map { |o| strip(o['label']) }.join(', ')
    names = st['pick_many'] ? 'nobody' : 'no creatures' if names.empty?
    opts = several_options(st).map do |o|
      on = chosen.include?(o)
      label = strip(o['label'])
      { 'value' => o['value'], 'label' => "#{on ? '✓ ' : ''}#{label}", 'summary' => "#{on ? 'Remove' : 'Add'} #{label}",
        'group' => 'creature', 'disabled' => !on && chosen.length >= several_max(st), 'speed' => 0 }
    end
    need_one = !st['pick_many'] && !area?(st)
    opts + [{ 'value' => DONE, 'label' => 'Done', 'summary' => "Done: #{names}", 'group' => 'done',
              'disabled' => need_one && chosen.empty?, 'speed' => 0 }]
  end

  def rolls_state
    in_play.map do |r|
      cond = r['condition_reroll'] || {}
      { 'id' => r['id'].to_s, 'side' => r['side'], 'creature_name' => strip(r['creature_name']),
        'roll_name' => strip(r['roll_name']).delete('()').strip,
        'dice_count' => r['dice_count'], 'tn' => r['tn'], 'starting_value' => r['starting_value'].to_i, 'speed' => r['speed'],
        'positive_reroll' => r['positive_reroll'].to_i, 'negative_reroll' => r['negative_reroll'].to_i,
        'condition_reroll' => cond['scope'], 'condition_reroll_label' => cond['label'],
        'bonus_penalty_list' => r['bonus_penalty_list'] || [], 'circumstance' => r['circumstance'].to_i,
        'failure_modifier' => nil, 'critical_modifier' => r['critical_modifier'] }
    end
  end
end
