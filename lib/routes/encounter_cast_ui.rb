# Encounter cast UI: the Cast / Item Action-Builder blobs, castable spell and
# item lists, the Ring-of-Parry defense, and casting-skill helpers. Extracted
# from routes/encounter.rb (a separate, accumulating helpers block).
helpers do
  # +reaction+: the Spells it casts as a Reaction alone — a Combatant reacting
  # on another's turn (encounter_design.md → A Reaction Spell).
  def cast_builder_blob(caster, reaction: false)
    acc        = Creatures.lookup(caster[:creature_id]) rescue nil
    pool       = (encounter_state.combat_pool_remaining(caster[:id]) rescue 0) || 0
    mana_max   = (acc&.max_mana rescue nil)
    mana_spent = (Conditions.store.instance_for(caster[:creature_id]).state.mana_spent rescue 0)
    mana_left  = mana_max ? [mana_max - mana_spent, 0].max : nil

    spells = spell_castables(caster, acc, pool, mana_left)
    if reaction
      # Unmarked here: the builder's own title says they are Reactions.
      spells = spells.select { |sp| sp[:reaction] && !sp[:own_trigger] }.map { |sp| sp.merge(reaction: false) }
      return build_cast_blob(caster: caster, acc: acc, spells: spells, pool: pool,
                             title: "#{tracker_name(caster)} reacts", stub_id: "react-#{caster[:id]}")
    end
    # A cast whose time is up is all its caster does: it is finished, or stopped.
    finishing = spells.select { |sp| sp[:finishing] }
    spells = finishing unless finishing.empty?

    # A conjured weapon's strike, activated like a channeled Spell (author, 2026-12-17).
    strikes = finishing.empty? && encounter_state.combat_active? ? api_strike_options(caster, acc, pool) : []
    build_cast_blob(caster: caster, acc: acc, spells: spells, pool: pool, strikes: strikes,
                    title: "#{tracker_name(caster)} #{finishing.empty? ? 'casts' : 'finishes casting'}",
                    stub_id: "cast-#{caster[:id]}")
  end

  # A Spell cast as a Reaction (encounter_design.md → A Reaction Spell).
  def reaction_spell?(name, tier = nil)
    v = (spell_variant_definition(name, tier) rescue nil) or return false
    act = (Abilities.resolve_activation(v) rescue nil)
    !!(act && act[:alias].to_s == Encounter::Special::REACTION)
  end

  # A Reaction Spell that names its own trigger is offered where that trigger
  # is resolved (Healing Word, on a wound), not among the Reactions.
  def reaction_spell_offered?(name, tier = nil)
    v = (spell_variant_definition(name, tier) rescue nil) or return false
    reaction_spell?(name, tier) && v['reaction_trigger'].to_s.empty?
  end

  # The other Combatants who can cast a Spell as a Reaction right now, for
  # the acting Combatant's turn panel: [{ id:, name:, spells: [names] }].
  def reaction_casters(acting_id)
    encounter_state.combatants.filter_map do |c|
      next if c[:id] == acting_id
      next unless (encounter_state.creature_can_react?(c[:id]) rescue false)
      acc = (Creatures.lookup(c[:creature_id]) rescue nil) or next
      known = (CreatureSheet.spells(acc) rescue []).flat_map { |g| Array(g[:names]).map { |n| [n.to_s, g[:tier]] } }
      held  = (granted_spell_items(c[:creature_id]) rescue []).map { |it| [spell_variant_name(it[:spell], it[:tier]).to_s, it[:tier]] }
      names = (known + held).uniq(&:first).select { |n, t| reaction_spell_offered?(n, t) }.map(&:first)
      next if names.empty?
      { id: c[:id], name: tracker_name(c), spells: names }
    end
  end

  # An aggressive Spell (encounter_design.md → No aggressive actions): it
  # rolls to hit, deals damage, or makes its targets roll a Save. One whose
  # Save only calms (Calm) is not.
  def hostile_variant?(v)
    return false unless v.is_a?(Hash)
    return true if v['polarity'].to_s == 'forced' || v['attack_roll'] || v['slay'] || Array(v['damage_type']).compact.any?
    save = Array(v['save']).first or return false
    return false unless %w[target area_creatures].include?((save['save_target'] || 'target').to_s)
    laid = Array(save['fail']).map(&:to_s)
    !(laid.any? && laid.all? { |n| calming_condition?(n) })
  end

  def hostile_spell?(name, tier = nil)
    hostile_variant?((spell_variant_definition(name, tier) rescue nil))
  end

  def calming_condition?(name)
    rule = (Conditions.store.catalog.effect_name(name) rescue nil) or return false
    Array(rule['mechanics']).any? { |m| m['kind'].to_s == 'flag' && m['flag'].to_s == 'no_aggressive_actions' }
  end

  # Why the Combatant takes no aggressive action right now ("lulled: no
  # aggressive actions"), nil when nothing holds it.
  def aggression_barred_reason(combatant_id)
    name = (encounter_state.aggression_barred_by(combatant_id) rescue nil) or return nil
    "#{condition_label(name).downcase}: no aggressive actions"
  end

  # The Conditions a hostile action aimed at these Combatants ends (lulled):
  # on each one and on its allies — its side, Player Characters or the rest.
  # [{ condition:, label:, ids: [...], names: [...] }], one per Condition.
  def attacked_conditions(target_ids)
    sides = Array(target_ids).filter_map { |id| encounter_state.combatant(id.to_i) }
                             .map { |t| creature_is_pc?(t[:creature_id]) }.uniq
    aimed = Array(target_ids).map(&:to_i)
    found = {}
    encounter_state.combatants.each do |c|
      next unless sides.include?(creature_is_pc?(c[:creature_id]))
      encounter_state.attacked_conditions(c[:id], ally: !aimed.include?(c[:id])).each do |n|
        e = (found[n] ||= { condition: n, label: condition_label(n), ids: [], names: [] })
        e[:ids] << c[:id]
        e[:names] << tracker_name(c)
      end
    end
    found.values
  end

  def end_attacked_conditions!(ended)
    ended.each { |e| e[:ids].each { |id| encounter_state.remove_condition(id, e[:condition]) } }
  end

  # The Spells a Combatant casts: the ones it knows and the ones its Items
  # grant, Long Casts among them (encounter_design.md → Long Cast). One whose
  # time is up is there as the cast to finish — whether or not its caster
  # still has the Spell. The casts it holds lead the list, each as its own
  # channel (encounter_design.md → Channel a held Spell).
  def spell_castables(caster, acc, pool, mana_left)
    ready  = encounter_state.casting(caster[:id]).select { |e| e[:ready] }
    names  = ready.map { |e| e[:spell_name].to_s }
    spells = known_spell_castables(acc, pool, mana_left, ready: names) +
             granted_item_castables(caster, acc, pool, mana_left, ready: names)
    lost = ready.reject { |e| spells.any? { |sp| sp[:finishing] && sp[:name].to_s == e[:spell_name].to_s } }
    spells = spells.flat_map { |sp| [sp, *alt_aim_castables(sp)] }
    spells += lost.map do |e|
      castable_descriptor(acc, e[:spell_name].to_s, e[:spell_tier], pool, mana_left,
                          skill: e[:cast_skill], mana_cost: 0, finishing: true)
    end
    all = channel_castables(caster, acc, pool) + spells.flat_map { |sp| [sp, *recharge_castables(caster, sp)] }
    mark_suppressed(caster, acc, all)
  end

  # Each cast the creature's magic is held from (encounter_design.md →
  # Suppressed magic) carries why, in `suppressed`.
  def mark_suppressed(caster, acc, spells)
    spells.each do |sp|
      form = sp[:item] ? sp[:item][:form] : sp[:item_form]
      why = Encounter::MagicSuppression.cast_barred(caster[:creature_id], acc, form: form, skill: sp[:skill])
      why ||= sp[:item] && sp[:item][:beyond]
      sp[:suppressed] = why if why
    end
  end

  ALT_AIM_LABELS = { 'point' => 'at a point', 'object' => 'on an object' }.freeze
  ALT_AIM_KEY = /\A(.+)@(point|object)\z/.freeze

  # A Spell aimed at a creature or a point / an object (abilities_design.md →
  # `alt_target`): one more entry in the Cast list for each, "Silence (at a
  # point)", with no Save and no roll — the Action Minimum is spent — unless its
  # Area has a Save of its own (`on_create`: Grease). On an
  # object its Area is placed where the object is, like a point's, and the
  # DM moves it with the object (encounter_design.md → Aimed at a creature or a point).
  def alt_aim_castables(sp)
    return [] if Array(sp[:alt_aim]).empty? || sp[:channeling] || sp[:finishing] || sp[:begins]
    sp[:alt_aim].map do |alt|
      save = placed_save(sp[:area])
      sp.merge(key: "#{sp[:key]}@#{alt}", display: "#{sp[:display]} (#{ALT_AIM_LABELS[alt]})",
               requires_roll: !!save, save: save, attack_roll: false, burst: false, multi_max: nil,
               creature_area: false, alt_aim: nil, aimed_at: alt,
               skill_options: save ? sp[:skill_options] : [Array(sp[:skill_options]).first].compact,
               area: sp[:area], object_target: alt == 'object' && !sp[:area])
    end
  end

  # The Save an `alt_target` Spell's Area asks of those in it when it is placed.
  def placed_save(area) = area.is_a?(Hash) ? Array(area['on_create']).first : nil

  def alt_aims(variant)
    Array(variant && variant['alt_target']).map(&:to_s).select { |a| ALT_AIM_LABELS.key?(a) }
  end

  # One channel per cast the Combatant holds, whatever it was cast from (a
  # Spell it knows, a Potion, a Scroll): keyed by the cast's own id, rolled
  # with the Skill it was cast with.
  def channel_castables(caster, acc, pool)
    held = aimed_casts(caster[:id])
    held.map do |e|
      castable_descriptor(acc, e[:spell_name].to_s, e[:spell_tier], pool, nil,
                          skill: e[:cast_skill], mana_cost: 0, key: "channel:#{e[:id]}",
                          display: held_cast_label(e, held, caster[:id]), channel: e)
    end
  end

  # A held cast as its channel reads: "Heal Petty Wounds (channel)", with whom
  # it is on when that is not only its caster — "(channel: Olga)" — and its
  # place among the casts of the same Spell when there are several: "(channel 2)".
  def held_cast_label(entry, held, caster_id)
    name  = held_cast_name(entry)
    same  = held.select { |e| e[:spell_name].to_s == entry[:spell_name].to_s && e[:spell_tier] == entry[:spell_tier] }
    word  = aimed_spell?(entry[:spell_name].to_s, entry[:spell_tier]) ? 'aim again' : 'channel'
    word  = "#{word} #{same.index { |e| e[:id] == entry[:id] }.to_i + 1}" if same.size > 1
    "#{name} (#{[word, held_cast_targets(entry, caster_id)].compact.join(': ')})"
  end

  # The Spell of a held cast by its Tier's own name: a Potion of Heal is held
  # as "Heal", and reads "Heal Petty Wounds".
  def held_cast_name(entry)
    # One cast from an Item goes by the Item's name (author, 2026-12-15).
    return entry[:item_name].to_s unless entry[:item_name].to_s.empty?
    (spell_variant_name(entry[:spell_name], entry[:spell_tier]) rescue nil) || entry[:spell_name].to_s
  end

  # Whom a held cast's channel acts on, by name; nil when that is only its
  # caster, or when the channel is pointed anew each turn.
  def held_cast_targets(entry, caster_id)
    return nil unless held_cast_kind(entry) == :check
    ids = held_cast_present_targets(entry) || []
    return nil if ids.empty? || ids == [caster_id]
    ids.map { |id| tracker_name(encounter_state.combatant(id)) }.join(', ')
  end

  # The creatures a held cast acted on that are still in the tracker: whom
  # its channel acts on. nil for an Entry that kept none (one begun before
  # they were kept): the page points its channel.
  def held_cast_present_targets(entry)
    ids = entry && entry[:targets] or return nil
    Array(ids).select { |id| encounter_state.combatant(id) }
  end

  def held_cast_kind(entry)
    name = entry[:spell_name].to_s
    v    = (spell_variant_definition(name, entry[:spell_tier]) rescue nil) || {}
    base = (spell_base_axis(name).first rescue nil)
    raw  = (Abilities.catalog.ability(name) rescue nil) || ((base && Abilities.catalog.ability(base)) rescue nil) || {}
    channel_kind(v, raw, cast_area_of(v, raw))
  end

  # A cone anchored on its caster is aimed by it, at the cast and on each
  # turn after (encounter_design.md → An aimed cone).
  def aimed_cone?(variant, area)
    area.is_a?(Hash) && area['shape'].to_s == 'cone' && area['anchor'].to_s == 'caster' &&
      !Array(variant && variant['save']).empty?
  end

  # An Area around its caster whose creatures roll the Save (encounter_design.md
  # → A Save around its caster). A Save its observers roll later is not one.
  def around_caster?(variant, area)
    save = Array(variant && variant['save']).first
    area.is_a?(Hash) && area['anchor'].to_s == 'caster' && area['shape'].to_s != 'cone' && !!save &&
      %w[target area_creatures].include?((save['save_target'] || 'target').to_s)
  end

  # What a save against this Spell is against, for the bonuses that count only then.
  def save_descriptors(variant)
    [variant['school'], *variant['descriptors']].compact
  end

  # What a Spell's Save may lay, its Conditions among them: what the Save is against.
  def save_conditions(save)
    save.is_a?(Hash) ? save.values_at('fail', 'fumble', 'success').flatten.compact.map(&:to_s) : []
  end

  # Whether a Spell that kills outright works on this Combatant (abilities_design.md → Slay Block).
  def slayable?(combatant_id, slay)
    return false if encounter_state.creature_dead?(combatant_id)
    slay['target'].to_s == 'dying' ? encounter_state.creature_dying?(combatant_id) : encounter_state.creature_helpless?(combatant_id)
  end

  # A blessing on its caster and the allies around it (encounter_design.md →
  # A blessing around its caster).
  def ally_area?(variant, area)
    area.is_a?(Hash) && area['anchor'].to_s == 'caster' && Array(variant && variant['modifiers']).any? &&
      Array(variant['save']).empty? && !variant['attack_roll']
  end

  # Drunk or rubbed on, such a Spell works on that one creature.
  def one_creature_item?(item) = %w[potion oil].include?((item && (item[:form] || item['form'])).to_s)

  def aimed_spell?(name, tier = nil)
    v = (spell_variant_definition(name, tier) rescue nil) or return false
    base, = (spell_base_axis(name) rescue nil)
    aimed_cone?(v, cast_area_of(v, ((base && Abilities.catalog.ability(base)) rescue nil) || {}))
  end

  # The casts a Combatant holds as Concentration and channels on its turn:
  # a cone aimed again, or a `fire` / `maintain` channel (encounter_design.md
  # → Channel a held Spell).
  def aimed_casts(combatant_id)
    Array((encounter_state.combatant(combatant_id) || {})[:concentration]).select { |e| hand_channeled?(e) }
  end

  # A held cast its caster keeps up with a Main Action each turn.
  def hand_channeled?(entry)
    Encounter::Cast::CHANNELED_MODES.include?(entry[:mode].to_s) ||
      aimed_spell?(entry[:spell_name].to_s, entry[:spell_tier])
  end

  # What channeling a held Spell does: :aim (a cone aimed again), :attack (a
  # fire channel that attacks again), :check (a fire channel
  # whose effect scales with a casting check: Heal's bleeding), or :upkeep
  # (nothing rolled; the Spell goes on).
  def channel_kind(variant, raw, area)
    return :aim if aimed_cone?(variant, area)
    ch = variant['channel'] || raw['channel'] || {}
    return :upkeep unless ch['mode'].to_s == 'fire'
    return :attack if ch['attack_roll']
    return :check if (ch['effect_hash'] || {})['bleed_reduction']
    :upkeep
  end

  # A channel that attacks where the cast itself does not (Greater Illusion).
  def channel_attack?(variant)
    ch = (variant && variant['channel']) || {}
    ch['mode'].to_s == 'fire' && !!ch['attack_roll'] && !variant['attack_roll'] && Array(variant['save']).empty?
  end

  # Who has rolled a Save against an aimed Spell, as the panels read it:
  #   "Failed: Goblin (by 5, fumbled), Orc (by 2) · Saved: Wolf (by 5, critical)"
  def cast_saves_text(combatant_id, spell_name)
    rows = encounter_state.cast_saves(combatant_id, spell_name).map do |s|
      c = encounter_state.combatant(s[:id])
      margin = s[:margin].to_i
      failed = !s[:outcome].to_s.start_with?('saved')
      # A Save ahead by less than the Default Success Threshold still fails.
      short = DiceResolution.config.default_success_threshold - margin
      note = if !failed then "by #{margin}#{', critical' if s[:critical]}"
             elsif margin.negative? then "by #{-margin}#{', fumbled' if s[:fumbled]}"
             else "#{short} short#{', fumbled' if s[:fumbled]}"
             end
      [failed, "#{c ? tracker_name(c) : "##{s[:id]}"} (#{note})"]
    end
    [['Failed', rows.select(&:first)], ['Saved', rows.reject(&:first)]]
      .reject { |_, list| list.empty? }
      .map { |label, list| "#{label}: #{list.map(&:last).join(', ')}" }.join(' · ')
  end

  # The Long Casts a Combatant is in the middle of, worded for the panels
  # (encounter_design.md → While casting):
  #   "Casting Whisper to Spirits: 17 minutes (3d10: 4 + 6 + 7), until 14:32"
  #   "Casting Detect Magic: turn 1 of 2"
  #   "Detect Magic: ready to finish"
  # A `casting` Condition laid by hand has no Spell: its line carries the
  # `condition` that Stop casting takes off.
  # On its caster's own turn a Long Cast's line also says whether the turn
  # was given to it (`maintained`) and, if not, what keeps it from being
  # (`maintain_refusal`; encounter_design.md → Maintaining).
  def casting_lines(combatant_id)
    by_hand = encounter_state.cast_only_conditions(combatant_id).map do |cond|
      turns = cond[:turns_left]
      { condition: cond[:name], text: condition_label(cond[:name]) + (turns ? ": #{turns} #{turns == 1 ? 'turn' : 'turns'} left" : '') }
    end
    own_turn = encounter_state.combat_active? && encounter_state.acting_combatant_id == combatant_id
    by_hand + encounter_state.casting(combatant_id).map do |e|
      time = e[:time]
      owed = if own_turn
               kept = !!e[:committed_this_turn]
               { maintained: kept, maintain_refusal: (encounter_state.maintain_refusal(combatant_id, e[:spell_name]) unless kept) }
             else
               {}
             end
      next owed.merge(spell: e[:spell_name].to_s, ready: true, text: "#{e[:spell_name]}: ready to finish") if e[:ready]
      detail =
        if e[:ends_on_round]
          rod = e[:ends_on_round] % Timekeeping.rounds_per_day
          [time && Encounter::Cast.casting_time_text(time), "until #{Timekeeping.time_of_day(rod)[0, 5]}"].compact.join(', ')
        elsif time
          turn   = [time[:amount].to_i - e[:left].to_i + 1, 1].max
          rolled = time[:rolled] ? " (#{time[:dice]}: #{Array(time[:rolled]).join(' + ')})" : ''
          "turn #{turn} of #{time[:amount].to_i}#{rolled}"
        else
          "#{e[:left]} #{e[:left] == 1 ? 'turn' : 'turns'} left"
        end
      owed.merge(spell: e[:spell_name].to_s, text: "Casting #{e[:spell_name]}: #{detail}")
    end
  end

  # What Spells drew on their Roll Tables, one card per Spell per caster
  # (encounter_design.md → Roll Tables of a Spell).
  def spell_draw_cards
    encounter_state.combatants.flat_map do |c|
      encounter_state.spell_draws(c[:id]).map do |d|
        { combatant_id: c[:id], name: tracker_name(c), spell: d[:spell_name].to_s, lines: Array(d[:lines]),
          critical: d[:critical] ? true : false }
      end
    end
  end

  def item_builder_blob(actor)
    acc        = Creatures.lookup(actor[:creature_id]) rescue nil
    pool       = (encounter_state.combat_pool_remaining(actor[:id]) rescue 0) || 0
    mana_max   = (acc&.max_mana rescue nil)
    mana_spent = (Conditions.store.instance_for(actor[:creature_id]).state.mana_spent rescue 0)
    mana_left  = mana_max ? [mana_max - mana_spent, 0].max : nil
    spells = mark_suppressed(actor, acc, consumable_castables(actor, acc, pool) +
                                         granted_item_castables(actor, acc, pool, mana_left))
    build_cast_blob(caster: actor, acc: acc, spells: spells, pool: pool,
                    title: "#{tracker_name(actor)} uses an item", stub_id: "item-#{actor[:id]}",
                    spell_label: 'Item', cast_verb: 'Use')
  end

  # The Combatant's known Spells as castable descriptors (the Cast list).
  # +ready+: the names of the Spells whose Long Cast the caster is to finish.
  def known_spell_castables(acc, pool, mana_left, ready: [])
    (CreatureSheet.spells(acc) rescue []).flat_map do |g|
      cost = mana_cost_for_tier(g[:tier])
      Array(g[:names]).map do |name|
        v     = spell_variant_definition(name, g[:tier])
        skill = cast_skill_for(acc, v, name)
        choices = cast_skill_choices(acc, name)
        castable_descriptor(acc, name, g[:tier], pool, mana_left, skill: skill, mana_cost: cost,
                            skill_options: (choices if choices.size > 1),
                            finishing: ready.include?(name.to_s))
      end
    end
  end

  def granted_item_castables(caster, acc, pool, mana_left, ready: [])
    known = (CreatureSheet.spells(acc) rescue []).flat_map { |g| Array(g[:names]).map(&:to_s) }
    granted_spell_items(caster[:creature_id]).filter_map do |it|
      vname = spell_variant_name(it[:spell], it[:tier])
      next if known.include?(vname)
      v    = spell_variant_definition(vname)
      wand = it[:wand]
      cost = wand ? 0 : mana_cost_for_tier(it[:tier])
      sp = castable_descriptor(acc, vname, it[:tier], pool, mana_left,
                               skill: best_item_skill(acc, v), mana_cost: cost,
                               finishing: ready.include?(vname.to_s)).merge(item_form: it[:form].to_s)
      next sp unless wand
      sp[:wand] = wand
      sp[:suppressed] = 'the wand is empty' if wand[:charges].zero? && !sp[:finishing]
      sp
    end
  end

  # equipment_design.md → Wand charges: the Wand a cast of +name+ is made
  # through, { ref:, owner:, charges:, … }, or nil when its caster has the
  # Spell from a class, or from an Item that is no Wand.
  def cast_wand(creature_id, acc, name)
    known = (CreatureSheet.spells(acc) rescue []).any? { |g| Array(g[:names]).map(&:to_s).include?(name.to_s) }
    return nil if known
    granted_spell_items(creature_id).find { |it| spell_variant_name(it[:spell], it[:tier]).to_s == name.to_s }&.dig(:wand)
  end

  WAND_KEY = /\A(.+)@wand:([^:|]+):(\d+)\z/.freeze

  # The Mana a Spell restores (Recharge), 0 for any other.
  def spell_mana_restored(name, tier)
    base, = spell_base_axis(name)
    Array((Abilities.resolve_spell(base, tier: tier) || {})[:effects]).sum { |e| e.transform_keys(&:to_s)['mana'].to_i }
  rescue StandardError
    0
  end

  # The Wands a caster may recharge: its own, and those of the Player
  # Characters with it. Full ones are left out.
  def rechargeable_wands(caster)
    encounter_state.combatants.flat_map do |c|
      next [] unless c[:id] == caster[:id] || creature_is_pc?(c[:creature_id])
      (Equipment.instance.get_inventory(equipment_owner(c[:creature_id])) || []).each_with_index.filter_map do |s, i|
        next unless Wands.wand?(s) && !(v = Wands.view(s))[:full]
        { creature_id: c[:creature_id], ref: i, holder: tracker_name(c),
          name: CreatureSheet.item_display_name(s, Equipment.catalog), **v }
      end
    end
  end

  # A Spell that restores Mana, cast on a Wand: one more entry in the Cast
  # list for each Wand, with nothing to roll. Never from a Wand itself.
  def recharge_castables(caster, sp)
    return [] if sp[:channeling] || sp[:begins] || sp[:item] || sp[:wand] || !spell_mana_restored(sp[:name], sp[:tier]).positive?
    rechargeable_wands(caster).map do |w|
      sp.merge(key: "#{sp[:key]}@wand:#{w[:creature_id]}:#{w[:ref]}",
               display: "#{sp[:display]} on #{w[:name]} (#{w[:holder]}, #{w[:charges]} of #{w[:max]} charges)",
               requires_roll: false, save: nil, attack_roll: false, multi_max: nil, no_target: true, hostile: false,
               skill_options: [Array(sp[:skill_options]).first].compact)
    end
  end

  def spell_variant_name(spell, tier)
    CreatureSheet.spell_variant_name(spell, tier)
  end

  # The catalog definition behind a Spell name, falling back to the base Spell
  # when the name is a Variant. A Variant name (e.g. "Shooting Stars", a Variant
  # of "Spark Shower") is not itself a catalog key, so a bare Abilities.lookup
  # returns nil — dropping the base Spell's casting Skills (druidic / arcana) and
  # leaving only the default `evocation` for a granted Item like the Ring of
  # Shooting Stars.
  # With `tier`, a Tier-axis Spell resolves to that Tier's version (a Potion of
  # Blindspot is Tier 2, not the series' Tier 0). A Variant's own name
  # (Fireball) carries its place on the axis: it resolves to that Variant, not
  # the series' first (abilities_design.md → Variant resolution).
  # Competency the caster's Feats add to a Spell cast with the Skill (School Specialization).
  def spell_feat_competency(acc, skill, definition)
    return 0 unless acc && definition
    Feats.competency(acc, 'spell_check', skill: skill, schools: [definition['school'], definition['subschool']].compact)
  end

  # The caster's own bonuses and penalties on a casting roll
  # (encounter_design.md → Casting Action): +competency+ (a [type, amount]
  # pair), Inherent, the Skill's from Items, and what its Conditions do to a
  # casting check (`spell_checks`: the fear ladder, flustered) and to an
  # attack (`attack_checks`: dazzled). The damage counts the same list.
  def casting_bonuses(acc, skill, competency:, attack_roll:)
    tier   = (acc&.tier rescue nil) || 0
    checks = %w[spell_checks] + (attack_roll ? %w[attack_checks] : [])
    held   = acc ? checks.flat_map { |key| CreatureModifiers.check_modifiers(acc, key) } : []
    items  = acc ? Array(roll_inputs_for(acc, skill)[:skill_modifiers]) : []
    [competency, ['Inherent', Encounter::Attack.inherent_amount(Creatures::Config.tier_minimum_inherent_bonus, tier)]].compact +
      items + CreatureModifiers.stack_pairs(held)
  end

  def spell_variant_definition(name, tier = nil)
    unless tier.nil?
      axis = Array((Abilities.catalog.ability(name) rescue nil)&.dig('tier')).index(tier.to_i)
      v = axis && (Abilities.lookup(name, axis_index: axis) rescue nil)
      return v if v && !v.empty?
    end
    resolve_named_spell(name)
  end

  def item_display_with_variant(stack, cat, _spell, _tier)
    CreatureSheet.item_display_name(stack, cat)
  end

  # An Item's Spell is cast with the Skill its user is best at: nobody is
  # asked (equipment_design.md → Item Forms → Casting skill).
  def consumable_castables(actor, acc, pool)
    consumable_spell_items(actor[:creature_id]).map do |it|
      v = spell_variant_definition(it[:spell], it[:tier])
      castable_descriptor(acc, it[:spell], it[:tier], pool, nil, skill: best_item_skill(acc, v),
                          mana_cost: 0, key: "item:#{it[:ref]}", display: it[:display],
                          item: it, self_only: it[:form] == 'potion', quantity: it[:quantity])
    end
  end

  # The Skills an Item's Spell may be cast with: the Spell's own — a family
  # (`perform_`) as each of its Skills the user has trained — or evocation.
  def item_skill_options(variant, acc = nil)
    trained = Array((acc&.trained_skills rescue nil)).map(&:to_s)
    listed = spell_cast_skills(variant).flat_map do |s|
      s.end_with?('_') ? trained.select { |t| t.start_with?(s) }.sort : [s]
    end
    (listed + ['evocation']).uniq
  end

  # The Skills a Spell is cast with. One only a domain grants names none, and
  # is cast with Invocation (abilities_design.md → `domains`).
  def spell_cast_skills(variant)
    skills = Array(variant && variant['skills']).map(&:to_s)
    return skills unless variant && (skills - Abilities.catalog.config.universal_casting_skills).empty?
    ['invocation'] + skills
  end

  # The one of them its user is best at: the highest bonus, then the highest
  # Prowess; of equals, the first listed.
  def best_item_skill(acc, variant)
    best_skill_of(acc, item_skill_options(variant, acc))
  end

  def best_skill_of(acc, skills)
    skills.each_with_index.max_by { |skill, i| skill_standing(acc, skill) + [-i] }&.first
  end

  # [bonus, Prowess] of a Skill for its user. The bonus is the Competency
  # its roll carries, so an untrained Skill counts its penalty, plus what
  # equipped gear adds (an instrument's +1).
  def skill_standing(acc, skill)
    b = Proficiencies::Compute.breakdown(key: skill, creature: acc)
    gear = (DiceResolution.net_modifier(Array(acc.skill_modifiers(skill))).to_i rescue 0)
    [b[:bonus].to_i + b[:penalty].to_i + gear, b[:prowess].to_i]
  rescue StandardError
    [0, 0]
  end

  def item_granted_spell?(acc, spell_name)
    granted_spell_items(acc.id).any? { |it| spell_variant_name(it[:spell], it[:tier]).to_s == spell_name.to_s }
  rescue StandardError
    false
  end

  # The least `rank` an Item's Spell is cast with: a Potion's own
  # (equipment_design.md → Item Forms → Rank); nothing for any other form.
  def item_minimum_rank(form, tier)
    return 0 unless form.to_s == 'potion'
    (Equipment.instance.potion_minimum_rank(tier) rescue 0).to_i
  end

  # +finishing+: a Long Cast whose time is up, resolved now with its Mana
  # already paid (encounter_design.md → Long Cast).
  # +channel+: the Concentration Entry of a cast its caster holds — the
  # descriptor is that cast's channel, a Main Action for no Mana
  # (encounter_design.md → Channel a held Spell).
  def castable_descriptor(acc, name, tier, pool, mana_left, skill: nil, mana_cost:,
                          key: nil, display: nil, item: nil, self_only: false,
                          skill_options: nil, quantity: nil, finishing: false, channel: nil)
    # The cast Tier's own Variant: its target, Save, attack roll and Area are
    # the ones the builder asks about (Fireball is not Fire Dart).
    v   = spell_variant_definition(name, tier)
    bname = (spell_base_axis(name).first rescue nil) if name
    raw  = (Abilities.catalog.ability(name) rescue nil) || (bname && Abilities.catalog.ability(bname) rescue nil) || {}
    area = cast_area_of(v, raw)
    act  = (Abilities.resolve_activation(v) rescue nil)
    channel_mode = v.dig('channel', 'mode').to_s
    fills_reservoir = %w[reservoir auto].include?(channel_mode) &&
                      v.dig('reservoir', 'fill', 'source').to_s == 'channel_dice'
    # A channel that scales an effect with casting successes (e.g. Heal's
    # bleed_reduction = spell_tier*2*success) needs a real casting check rolled.
    channel_check = !!(v.dig('channel', 'effect_hash', 'bleed_reduction') ||
                       raw.dig('channel', 'effect_hash', 'bleed_reduction'))
    # Roll Tables its caster rolls once per Success (Hearsay) need the check too.
    rolls_tables = Array(v['roll_table']).any?
    requires_roll = !fills_reservoir &&
                    !!(v['attack_roll'] || Array(v['save']).first || Array(v['damage_type']).compact.first ||
                       channel_check || rolls_tables || v['affliction'])

    candidate_skills = (skill_options || [skill]).compact
    candidate_skills = ['evocation'] if candidate_skills.empty?
    skopts = candidate_skills.uniq.map do |sk|
      r = roll_inputs_for(acc, sk)
      comp = Feats.raise_competency(r[:competency_modifier], spell_feat_competency(acc, sk, v))
      { skill: sk, label: Encounter::Special.pretty_skill(sk),
        dice_cap: r[:dice_cap].to_i, competency: comp,
        bonus: DiceResolution.net_modifier([comp, *Array(r[:skill_modifiers])].compact) }
    end
    # The Skill its caster is best at leads: the one cast with when none is picked.
    skopts = skopts.each_with_index.sort_by { |o, i| skill_standing(acc, o[:skill]).map(&:-@) + [i] }.map(&:first)
    skopts = [skopts.first] if !requires_roll && skopts.any?
    primary = skopts.first || { skill: 'evocation', dice_cap: 0, competency: nil }

    reacts = !!(act && act[:alias].to_s == Encounter::Special::REACTION)
    # A Potion or a Scroll is a Main Action, whatever its Spell's own action
    # (encounter_design.md → A Spell's action).
    action_min = Encounter::Special.action_cost(item ? 'main' : (act && act[:alias]))
    target_rank = [(acc&.ranks_for(primary[:skill]) rescue 0).to_i,
                   item ? item_minimum_rank(item[:form], item[:tier]) : 0].max
    # A per-rank Area `size` (e.g. "rank", "8*rank") resolves to a concrete
    # 5-foot-square count against the caster's rank before the footprint
    # reaches the placement UI / Atlas.
    if area.is_a?(Hash) && area['size'].is_a?(String)
      rsize = (Abilities.resolver.resolve_area_size(area['size'], rank: target_rank) rescue nil)
      area = area.merge('size' => rsize) if rsize
    end
    multi_max   = if Array(v['save']).first || v['attack_roll']
                    multi_target_max(v['target'], target_rank)
                  end
    area = nil if !area.is_a?(Hash) || (one_creature_item?(item) && ally_area?(v, area))
    anchor = area && area['anchor'].to_s
    aimed  = aimed_cone?(v, area)
    around = !fills_reservoir && around_caster?(v, area)
    # A Scroll takes its Spell's casting time when that is longer; a Potion
    # never does (encounter_design.md → Long Cast).
    long_time = item && item[:form].to_s != 'scroll' ? nil : Encounter::Cast.long_cast_time(act)
    d = { name: name, key: (key || name), display: (display || name),
      tier: tier, mana_cost: mana_cost, skill: primary[:skill], skill_options: skopts,
      dice_cap: primary[:dice_cap], competency: primary[:competency],
      damage_type: Array(v['damage_type']).compact.first, school: v['school'],
      descriptors: save_descriptors(v), slay: v['slay'],
      attack_roll: (fills_reservoir ? false : !!v['attack_roll']), save: (fills_reservoir ? nil : Array(v['save']).first),
      # A Touch Spell's attack roll is a melee attack; any other is ranged.
      touch: Array(v['range']).first.to_s.casecmp?('touch'),
      area: area,
      # A burst (abilities_design.md → Elemental Ladder): an attack roll at one
      # creature that also catches the creatures around it.
      burst: !fills_reservoir && !!v['attack_roll'] && anchor == 'target',
      multi_max: multi_max,
      # Its Affliction allows no Save: the creatures it catches are named, and roll nothing.
      unsaved: !!v['affliction'] && Array(v['save']).empty? && !v['attack_roll'],
      requires_roll: requires_roll,
      reservoir: fills_reservoir,
      action_min: action_min,
      # A casting time longer than the turn, as the Spell states it ("3d10 minutes").
      cast_time: long_time && Encounter::Cast.casting_time_label(long_time),
      affordable: mana_left.nil? || mana_cost <= mana_left,
      # An Area anchored on its caster is cast on the caster: its Zone follows them.
      # A cone is the exception: its caster aims it at the creatures it catches.
      item: item, self_only: self_only || v['target'].to_s == 'self' || (anchor == 'caster' && !aimed && !around),
      aimed: aimed, around: around,
      # Cast as a Reaction (encounter_design.md → A Reaction Spell); one that
      # names its own trigger is offered where that trigger is resolved.
      reaction: reacts && !item, own_trigger: !v['reaction_trigger'].to_s.empty?,
      hostile: hostile_variant?(v),
      # An object-targeted Spell (Silent Portal targets a door/window, not a
      # Creature) has no Creature to pick — the Target step auto-resolves with
      # no defender rather than prompting for one.
      object_target: v['target'].to_s == 'object', quantity: quantity,
      # A Spell that only rolls its tables, at nobody (Hearsay calls the spirits of a town).
      no_target: rolls_tables && v['target'].nil? && !area && Array(v['save']).empty? && !v['attack_roll'],
      # Aimed at a creature or at a point / an object (abilities_design.md → `alt_target`).
      alt_aim: alt_aims(v).then { |a| a.empty? ? nil : a } }
    # Its creature-aimed cast: that creature saves, and the Area follows it.
    d[:creature_area] = true if d[:alt_aim] && area && anchor == 'target' && !d[:burst]
    return d.merge(finishing: true, mana_cost: 0, affordable: true, cast_time: nil) if finishing
    if channel
      kind = channel_kind(v, raw, area)
      ch = d.merge(channeling: true, channel_kind: kind, mana_cost: 0, affordable: true, cast_time: nil,
                   reaction: false, action_min: Encounter::Special.action_cost('main'),
                   skill_options: [skopts.first].compact,
                   # What the channel does each turn, as the Spell words it.
                   channel_text: (v.dig('channel', 'description') || raw.dig('channel', 'description')).to_s)
      plain = { attack_roll: false, save: nil, area: nil, burst: false, multi_max: nil,
                object_target: false, no_target: false }
      if channel_attack?(v)
        return ch.merge(plain).merge(attack_roll: true, requires_roll: true, self_only: false, hostile: true,
                                     damage_type: v.dig('channel', 'damage_type'))
      end
      case kind
      when :aim, :attack then return ch
      when :check
        # The check alone, on the creatures the cast acted on; with none of
        # them left in the tracker, on nobody.
        own = held_cast_present_targets(channel)
        return ch.merge(plain).merge(self_only: d[:self_only]) if own.nil?
        return ch.merge(plain).merge(held_targets: own, self_only: false, no_target: own.empty?)
      else
        return ch.merge(plain).merge(requires_roll: false, self_only: true)
      end
    end
    return d unless long_time && encounter_state.long_cast_held?(long_time)
    # A Long Cast that holds its caster is only begun here: nothing is asked
    # but the Spell. Its check and its targets come when the time is up.
    d.merge(begins: true, requires_roll: false, reservoir: false, attack_roll: false, save: nil,
            area: nil, burst: false, multi_max: nil, action_min: 0, self_only: true,
            object_target: false, no_target: false, skill_options: [skopts.first].compact)
  end

  # `target: all` — every creature in range: the DM toggles the ones that are.
  MULTI_TARGET_ALL = 99

  def multi_target_max(target, rank)
    return nil if target.nil?
    s = target.to_s
    return nil if %w[self object 1].include?(s)
    return MULTI_TARGET_ALL if s == 'all'
    n = (Abilities.resolver.resolve_target({ 'target' => target }, rank: rank) rescue nil)
    n = n.to_i if n.is_a?(Numeric)
    (n.is_a?(Integer) && n > 1) ? n : nil
  end

  def granted_spell_items(creature_id)
    return [] if Equipment.magic_suppressed?(equipment_owner(creature_id))
    cat = Equipment.catalog
    inv = (Equipment.instance.inventory_in_effect(equipment_owner(creature_id)) rescue [])
    inv.each_with_index.flat_map do |s, i|
      next [] unless s.equipped
      defn = cat.definition_of(s.item_type) || {}
      next [] unless defn['grants_spell']
      form = item_form_of(s.item_type, defn)
      display = CreatureSheet.item_display_name(s, cat)
      wand = Wands.view(s, cat).merge(ref: i, owner: equipment_owner(creature_id), name: display) if Wands.wand?(s, cat)
      granted_spell_names(s, defn).map do |spell|
        { ref: i, item_type: s.item_type, display: display,
          spell: spell, tier: (wand ? Wands.spell(s, cat)[:tier] : granted_spell_tier(spell, s.tier)), form: form, wand: wand }
      end
    end.then { |items| one_source_per_spell(items) }
  end

  # Of two sources of one Spell, the first Wand with a charge, else the Item
  # that needs none, else an empty Wand.
  def one_source_per_spell(items)
    return items if items.none? { |it| it[:wand] }
    items.group_by { |it| spell_variant_name(it[:spell], it[:tier]).to_s }.values.map do |same|
      same.find { |it| it[:wand] && it[:wand][:charges].positive? } || same.find { |it| it[:wand].nil? } || same.first
    end
  end

  def ring_parry_item(creature_id)
    return nil if Equipment.magic_suppressed?(equipment_owner(creature_id))
    cat = Equipment.catalog
    inv = (Equipment.instance.inventory_in_effect(equipment_owner(creature_id)) rescue [])
    inv.each_with_index do |s, i|
      next unless s.equipped
      defn = cat.definition_of(s.item_type) || {}
      return { ref: i, stack: s } if defn['grants_parry']
    end
    nil
  end

  # Per-day Parry cap from the ring's catalog definition (default 1/day).
  def ring_parry_uses_per_day(item_type)
    ((Equipment.catalog.definition_of(item_type) || {})['uses_per_day'] || 1).to_i
  end

  def ring_parry_available?(creature_id)
    it = ring_parry_item(creature_id) or return false
    cap = ring_parry_uses_per_day(it[:stack].item_type)
    Equipment.instance.daily_charge_remaining(it[:stack], 'parry', cap,
                                              encounter_state.current_day_index).positive?
  end

  def consume_ring_parry!(creature_id)
    it = ring_parry_item(creature_id) or return
    Equipment.instance.spend_daily_charge!(equipment_owner(creature_id), it[:ref], 'parry',
                                           encounter_state.current_day_index)
  end

  def granted_spell_names(stack, defn)
    names = defn['spells'].is_a?(Array) ? defn['spells'] : [stack.stored_spell || defn['spell']]
    names.compact.map(&:to_s)
  end

  def granted_spell_tier(spell, stack_tier) = CreatureSheet.granted_spell_tier(spell, stack_tier)

  def consumable_spell_items(creature_id)
    cat   = Equipment.catalog
    owner = equipment_owner(creature_id)
    inv   = (Equipment.instance.get_inventory(owner) rescue [])
    inv.each_with_index.filter_map do |s, i|
      next unless s.quantity.to_i.positive?
      next unless cat.category_of(s.item_type) == 'Consumable'
      defn  = cat.definition_of(s.item_type) || {}
      spell = s.stored_spell || defn['spell']
      next unless spell
      form = item_form_of(s.item_type, defn)
      next unless %w[potion scroll].include?(form)
      { ref: i, owner_id: owner, item_type: s.item_type,
        display: item_display_with_variant(s, cat, spell, s.tier),
        spell: spell, tier: s.tier, form: form, quantity: s.quantity,
        beyond: Equipment.instance.beyond_tier(owner, s),
        icon: (stack_icon_web_path(s) rescue nil) }
    end
  end

  def item_form_of(item_type, defn)
    return defn['form'].to_s if defn && defn['form']
    n = item_type.to_s.downcase
    return 'potion' if n.include?('potion')
    return 'oil'    if n.include?('oil')
    return 'scroll' if n.include?('scroll')
    return 'wand'   if n.include?('wand')
    return 'ring'   if n.include?('ring')
    ''
  end

  def build_cast_blob(caster:, acc:, spells:, pool:, title:, stub_id:, spell_label: 'Spell', cast_verb: 'Cast', strikes: [])
    die     = DiceResolution.config.die_size
    base_tn = DiceResolution.config.base_target_number

    targets = encounter_state.combatants.map do |c|
      tacc = Creatures.lookup(c[:creature_id]) rescue nil
      { id: c[:id], creature_id: c[:creature_id],
        name: tracker_name(c) + (c[:id] == caster[:id] ? ' (self)' : ''),
        pool: (encounter_state.combat_pool_remaining(c[:id]) rescue 0) || 0,
        tier: (tacc&.tier rescue nil),
        dodge:   roll_inputs_for(tacc, Feats.dodge_proficiency(tacc), attribute_override: :dex),
        martial: (tmartial = roll_inputs_for(tacc, 'martial', attribute_override: :dex)),
        block:   feat_competency_inputs(block_inputs(tacc, c[:creature_id]), Feats.competency(tacc, 'block')),
        has_shield: equipped_shield?(c[:creature_id]),
        # No Reaction — so no Dodge or Block — while helpless or distracted. A Save is not one.
        no_reactions: !(encounter_state.creature_can_react?(c[:id]) rescue true),
        helpless: (encounter_state.creature_helpless?(c[:id]) rescue false),
        dying: (encounter_state.creature_dying?(c[:id]) rescue false),
        flatfooted_immune: flatfooted_immune?(tacc),
        against: %w[melee ranged].to_h { |kind| [kind, attacks_against_modifiers(c[:id], kind)] },
        saves: %i[str dex con int wis cha].each_with_object({}) { |a, h| h[a] = roll_inputs_for(tacc, "#{a}_save", attribute_override: a) } }
    end

    rolls = [
      { id: 'caster', side: 'supporting', creature_name: tracker_name(caster),
        roll_name: 'Cast', die_size: die, tn: base_tn, starting_value: 0,
        base_tn: base_tn, bonus_penalty_list: [], dice_count: 2, speed: 0, excluded: false },
      { id: 'target', side: 'opposing', creature_name: '—',
        roll_name: 'Defense', die_size: die, tn: base_tn, starting_value: 0,
        base_tn: base_tn, bonus_penalty_list: [], dice_count: 0, speed: 0, excluded: true }
    ]

    has_skill_step = spells.any? { |sp| Array(sp[:skill_options]).size > 1 }

    inh_table  = (Creatures::Config.tier_minimum_inherent_bonus rescue [])
    known_bonuses = {}
    cast_bonuses = lambda do |skill, competency, sp|
      known_bonuses[[skill, competency, !!sp[:attack_roll]]] ||=
        casting_bonuses(acc, skill, competency: competency, attack_roll: sp[:attack_roll])
    end
    calm = aggression_barred_reason(caster[:id])
    spell_opts = []
    by_tier = spells.group_by { |sp| sp[:tier].to_i }
    strikes.each { |o| by_tier[o[:tier].to_i] ||= [] }
    by_tier.sort_by { |tier, _| tier }.each_with_index do |(tier, group_spells), gi|
      hdr = "tier-#{tier}-h"
      grp = "tier-#{tier}"
      br  = gi.zero? ? '' : '<br>'
      spell_opts << { kind: 'info', group: hdr, value: "#{hdr}|label", label: %(#{br}<span class="cb-tier-head tier-#{tier}">Tier #{tier}</span>) }
      group_spells.each do |sp|
        # Against a save the saver is the primary roller, not the caster
        # (check_resolution_design.md → Primary rollers).
        patch = { set_speed: [{ id: 'caster', speed: 0 }],
                  set_name:  [{ id: 'caster', roll_name: "#{cast_verb} #{sp[:display]}" }],
                  set_critical: [{ id: 'caster', value: Encounter::Severity.ace_value(sp[:descriptors]) }],
                  set_primary: [{ id: 'caster', primary: !(sp[:save] && !sp[:attack_roll]) }] }
        unless has_skill_step
          patch[:set_bpl] = [{ id: 'caster', bonus_penalty_list: cast_bonuses.call(sp[:skill], sp[:competency], sp) }]
        end
        button = sp[:quantity].to_i > 1 ? "#{sp[:display]} ×#{sp[:quantity]}" : sp[:display]
        button = "#{button} (#{sp[:cast_time]})" if sp[:cast_time]
        button = "#{button} (reaction)" if sp[:reaction]
        barred = (calm && sp[:hostile]) || sp[:suppressed]
        opt = { value: sp[:key], key: sp[:key], group: grp,
                label: button, summary: sp[:display],
                disabled: !sp[:affordable] || !!barred,
                # A channel goes by its own key wherever the page names it
                # (the Saves of the creatures its cone catches).
                spell_name: (sp[:channeling] ? sp[:key] : sp[:name]), spell_tier: sp[:tier],
                cast: { roll: sp[:requires_roll], reservoir: sp[:reservoir], burst: sp[:burst], unsaved: sp[:unsaved] },
                patch: patch }
        opt[:title] = sp[:suppressed] || calm if barred
        spell_opts << opt
      end
      # Picking it opens the Spell's strike (Active Spells → Attack) in its own builder.
      strikes.select { |o| o[:tier].to_i == tier }.each do |o|
        free = o[:category] == 'free' ? ' (free)' : ''
        why = o[:disabled_reason] || calm
        spell_opts << { value: o[:key], key: o[:key], group: grp, label: "#{o[:label]}#{free}", summary: o[:label],
                        strike: o[:spell], disabled: !why.nil?, title: (why || o[:detail]).to_s }
      end
    end
    spell_step = { key: 'spell', label: spell_label, options: spell_opts }

    dice_map = {}
    header_map = {}
    # The "which skill" button shows the Skill name plus what the Skill itself
    # brings to the Roll, Competency and Items (e.g. "Arcana +3"), so the DM can
    # compare skills at a glance. The other bonuses are the same for every Skill.
    skill_bonus = ->(so) { so[:bonus].to_i >= 0 ? "+#{so[:bonus].to_i}" : so[:bonus].to_i.to_s }
    skill_lead_label = ->(so) { %(#{so[:label]} <span class="cb-skill-bonus">#{skill_bonus.call(so)}</span>) }
    # A header button's label is set as text, so it carries no markup.
    skill_header_label = ->(so) { "#{so[:label]} #{skill_bonus.call(so)}" }
    spells.each do |sp|
      variants = has_skill_step ? Array(sp[:skill_options]) :
                 [{ skill: sp[:skill], label: Encounter::Special.pretty_skill(sp[:skill]),
                    dice_cap: sp[:dice_cap], competency: sp[:competency],
                    bonus: (sp[:skill_options]&.first || {})[:bonus] }]
      body   = []
      header = []
      variants.each_with_index do |so, idx|
        cap = so[:dice_cap].to_i
        min = sp[:action_min].to_i
        set = lambda do |n|
          patch = { set_dice: [{ id: 'caster', count: n }] }
          # Blind rerolls the caster's own attack roll; a Spell with no attack
          # roll sheds a reroll an earlier pick left.
          patch[:set_condition_reroll] =
            [sp[:attack_roll] ? condition_reroll_patch('caster', caster[:creature_id]) : { id: 'caster', clear: true }]
          if has_skill_step
            patch[:set_bpl] = [{ id: 'caster', bonus_penalty_list: cast_bonuses.call(so[:skill], so[:competency], sp) }]
          end
          patch
        end
        grp    = "dice-#{so[:skill]}"
        prefix = "#{sp[:key]}|#{so[:skill]}"
        if sp[:requires_roll] || sp[:reservoir]
          if cap < min
            body << { kind: 'info', group: grp, value: "#{prefix}|none", label: "#{so[:label]} — no dice available" }
            next
          end
          g = dice_count_group(prefix: prefix, group: grp, min: min, max: cap,
                               aff: ->(n) { n <= pool }, patch: set,
                               summary: ->(n) { "#{so[:label]} — #{n} dice" },
                               lead_label: skill_lead_label.call(so),
                               header_label: skill_header_label.call(so),
                               names: (sp[:attack_roll] ? light_heavy_names(min, cap) : nil))
          body.concat(g[:body])
          # Only the primary (highest-prowess) skill goes on the top bar.
          header << g[:header] if idx.zero?
        else
          affordable = min <= pool
          opt = { value: "#{prefix}|#{min}", key: min, group: grp,
                  label: "#{min} dice", summary: "#{min} dice",
                  disabled: !affordable, patch: set.call(min) }
          opt[:auto] = true if affordable && variants.size == 1
          body.concat([opt])
        end
      end
      dice_map[sp[:key]]   = body
      header_map[sp[:key]] = header
    end
    dice_step = { key: 'dice', label: 'Dice', options_by: %w[spell], options_map: dice_map,
                  header_options_by: %w[spell], header_options_map: header_map, no_summary: true }

    combatant_target_opts = target_options(encounter_state.combatants, roll_id: 'target', self_id: caster[:id])
    # A Spell that rolls an attack at one target: its concealment or blur rerolls the cast.
    attack_target_opts = target_options(encounter_state.combatants, roll_id: 'target', self_id: caster[:id],
                                        attack: { roll_ids: %w[caster], creature_id: caster[:creature_id] })
    self_combatant   = encounter_state.combatant(caster[:id])
    self_target_opts = self_combatant ? target_options([self_combatant], roll_id: 'target', self_id: caster[:id]).map { |o| o.merge(auto: true) } : []
    aim_on_map  = combatant_on_map?(caster[:id])
    aim_by_hand = encounter_state.combatants.reject { |c| c[:id] == caster[:id] || (encounter_state.creature_dead?(c[:id]) rescue false) }
    target_map = {}
    spells.each do |sp|
      own = Array(sp[:held_targets]).filter_map { |id| encounter_state.combatant(id) }
      target_map[sp[:key]] =
        if own.size == 1
          # A channel on the creature its cast acted on: nobody is asked.
          target_options(own, roll_id: 'target', self_id: caster[:id]).map { |o| o.merge(auto: true) }
        elsif own.size > 1
          names = own.map { |c| tracker_name(c) }.join(', ')
          [{ value: 'held', key: 'held', group: 'held', label: names, summary: names, auto: true,
             patch: { set_excluded: [{ id: 'target', excluded: true }] } }]
        elsif sp[:self_only]
          self_target_opts
        elsif sp[:aimed]
          # encounter_design.md → An aimed cone: aimed on the Map from the
          # caster's Token; with no Token, the Game Master names who it catches.
          if aim_on_map
            [{ value: 'place', key: 'place', group: 'place', label: 'Aim the cone on the map',
               summary: 'Aim the cone on the Atlas',
               place: { shape: 'cone', size: sp[:area]['size'], angle: Atlas::Config.cone_angle,
                        save: true, origin: caster[:id] } }]
          else
            # A cone cast anew is a cast nobody has rolled against yet.
            held   = sp[:channeling] ? held_cast_for(caster[:id], sp[:key]) : nil
            rolled = Array(held && held[:saves]).map { |s| s[:id].to_i }
            target_options(aim_by_hand.reject { |c| rolled.include?(c[:id]) }, roll_id: 'target', self_id: caster[:id])
          end
        elsif sp[:around]
          # encounter_design.md → A Save around its caster.
          if aim_on_map
            near  = creatures_around(caster[:id], sp[:area])
            near  = foes_of(caster[:id], near) if sp[:area]['foes']
            near  = near.filter_map { |id| encounter_state.combatant(id) }
            names = near.empty? ? 'no creatures' : near.map { |c| tracker_name(c) }.join(', ')
            [{ value: 'around', key: 'around', group: 'around', label: "Every creature in the area: #{names}", summary: names,
               caught: near.map { |c| { combatant_id: c[:id], label: tracker_name(c) } } }]
          else
            target_options(aim_by_hand, roll_id: 'target', self_id: caster[:id])
          end
        elsif sp[:creature_area]
          combatant_target_opts
        elsif sp[:area] && !sp[:burst]
          [{ value: 'place', key: 'place', group: 'place', label: 'Place on the map',
             summary: 'Place the spell effect on the Atlas',
             place: { shape: sp[:area]['shape'], size: sp[:area]['size'], save: !!sp[:save] } }]
        elsif sp[:no_target]
          # Nobody to aim at: the cast sends no target at all (turnCast.js).
          [{ value: 'none', key: 'none', group: 'none', label: 'No target',
             summary: 'No target', auto: true,
             patch: { set_excluded: [{ id: 'target', excluded: true }] } }]
        elsif sp[:object_target]
          # No Creature target: a single auto option that excludes the (absent)
          # defender Roll, so the builder never prompts for a target.
          [{ value: 'object', key: 'object', group: 'object', label: 'Object',
             summary: 'Object', auto: true,
             patch: { set_excluded: [{ id: 'target', excluded: true }] } }]
        elsif sp[:slay]
          combatant_target_opts.select { |o| slayable?(o[:value].to_i, sp[:slay]) }
        elsif sp[:attack_roll] && sp[:multi_max].to_i <= 1
          attack_target_opts
        else
          combatant_target_opts
        end
    end
    multi_map = spells.each_with_object({}) { |sp, h| h[sp[:key]] = sp[:multi_max] if sp[:multi_max] }
    spells.each { |sp| multi_map[sp[:key]] = MULTI_TARGET_ALL if (sp[:aimed] || sp[:around]) && !aim_on_map }
    target_step = { key: 'target', label: 'Target', options_by: %w[spell], options_map: target_map,
                    multi_by: %w[spell], multi_map: multi_map }

    # A burst aimed at a creature with no Token on the Map: the Game Master
    # picks the creatures within 5 feet of it (encounter_design.md → A burst).
    near_map = {}
    bursts = spells.select { |sp| sp[:burst] }
    unless bursts.empty?
      encounter_state.combatants.reject { |c| combatant_on_map?(c[:id]) }.each do |t|
        others = encounter_state.combatants.reject { |c| c[:id] == t[:id] || (encounter_state.creature_dead?(c[:id]) rescue false) }
        opts   = target_options(others, roll_id: 'target', self_id: caster[:id]).map { |o| o.except(:patch) }
        bursts.each { |sp| near_map["#{sp[:key]}|#{t[:id]}"] = opts } unless opts.empty?
      end
    end
    near_step = unless near_map.empty?
                  { key: 'near', label: "Within #{Encounter::Config.burst_radius_feet} feet", options_by: %w[spell target], options_map: near_map, pick_many: true }
                end

    defense_map = {}
    targets.each do |t|
      spells.each do |sp|
        opts = []
        def_inh = Encounter::Attack.defender_tier_bonuses(defender_tier: t[:tier], inherent_table: inh_table)
        caster_bpl = cast_bonuses.call(sp[:skill], sp[:competency], sp) + metal_armor_bonuses(t[:id], [sp[:damage_type]])
        if sp[:attack_roll]
          # The target's own state on an attack roll made against it:
          # encounter_design.md → Helpless, Attacks against a Condition.
          caster_bpl += t[:against][sp[:touch] ? 'melee' : 'ranged'] +
                        Encounter::Attack.attacker_bonuses(flatfooted: false, unaware: false, helpless: t[:helpless])
          # No defense: the target does not roll, so nothing propagates, and it
          # is Flatfooted against a Spell's attack as against any attack
          # (author, 2026-12-18) — unless Helpless, which supersedes it.
          none_bpl = caster_bpl + def_inh.map { |type, amt| [type, -amt] }
          none_bpl += Encounter::Attack.attacker_bonuses(flatfooted: true, unaware: false) unless t[:helpless] || t[:flatfooted_immune]
          opts << { value: 'none', group: 'none', summary: 'No defense',
                    label: (t[:no_reactions] ? 'No defense (no reactions)' : 'No defense'),
                    patch: { set_bpl: [{ id: 'caster', bonus_penalty_list: none_bpl }],
                             set_excluded: [{ id: 'target', excluded: true }] } }
          unless t[:no_reactions]
            opts.concat(cast_defense_branch('dodge', 'Dodge', t[:dodge], speed: 0, save: false, pool: t[:pool],
                                            extra_bpl: def_inh, caster_bpl: caster_bpl))
            opts.concat(cast_defense_branch('block', 'Block', t[:block], speed: 0, save: false, pool: t[:pool],
                                            extra_bpl: def_inh, caster_bpl: caster_bpl)) if t[:has_shield]
          end
        elsif sp[:save] && sp[:slay] && t[:dying]
          opts << { value: 'none', group: 'none', label: 'No save (dying)', summary: 'No save (dying)', auto: true,
                    patch: { set_excluded: [{ id: 'target', excluded: true }] } }
        elsif sp[:save] && sp.dig(:item, :form).to_s == 'potion'
          # Its drinker has chosen to fail (encounter_design.md → Saving Throws).
          opts << { value: 'none', group: 'none', label: 'No save (potion)', summary: 'No save (potion)', auto: true,
                    patch: { set_excluded: [{ id: 'target', excluded: true }] } }
        elsif sp[:save]
          attr = sp[:save]['attribute'].to_s
          tacc  = Creatures.lookup(t[:creature_id]) rescue nil
          extra = tacc ? CreatureModifiers.save_modifiers(tacc, attr, descriptors: sp[:descriptors], except: save_conditions(sp[:save])) : []
          opts.concat(cast_defense_branch("save:#{attr}", "#{attr_label(attr)} save",
                                          t[:saves][attr.to_sym] || t[:dodge], speed: 0, save: true,
                                          pool: t[:pool], extra_bpl: extra + def_inh, caster_bpl: caster_bpl))
        end
        defense_map["#{t[:id]}|#{sp[:key]}"] = opts
      end
    end
    spells.select { |sp| sp[:area] && !sp[:burst] && !sp[:self_only] && !sp[:creature_area] && !sp[:around] }.each do |sp|
      defense_map["place|#{sp[:key]}"] = [
        { value: 'area', key: 'area', group: 'area', label: 'Resolve in the area',
          summary: 'Apply to the creatures in the footprint',
          patch: { set_excluded: [{ id: 'target', excluded: true }] } }
      ]
    end
    defense_step = { key: 'defense', label: 'Target&rsquo;s defense', options_by: %w[target spell], options_map: defense_map }

    steps = [spell_step, dice_step, target_step, near_step, defense_step].compact
    steps.concat(luck_steps(actor_id: caster[:id],
                            targets: [{ roll_id: 'caster', label: tracker_name(caster) },
                                      { roll_id: 'target', label: 'Defender' }]))

    blob = { title: title, stub_id: stub_id, rolls: rolls, steps: steps }
    items = spells.select { |sp| sp[:item] }.each_with_object({}) { |sp, h| h[sp[:key]] = sp[:item] }
    blob[:items] = items unless items.empty?
    blob
  end

  def cast_defense_branch(key, name, inputs, speed:, save:, pool:, extra_bpl: [], caster_bpl: nil)
    di   = inputs || { dice_cap: 0 }
    dcmp = di[:competency_modifier] ? [di[:competency_modifier]] : []
    dcmp += Array(di[:shield_bonus]) + Array(extra_bpl)
    cap  = di[:dice_cap].to_i
    mk = lambda do |dice, label, disabled|
      # A rolled defense restores the caster's base list (sheds the No-defense
      # injection); the target's own Inherent crosses via propagation instead.
      set_bpl = [{ id: 'target', bonus_penalty_list: dcmp }]
      set_bpl.unshift({ id: 'caster', bonus_penalty_list: caster_bpl }) if caster_bpl
      { value: "#{key}|#{dice}", group: key, label: label, summary: "#{name} — #{dice} dice", disabled: disabled,
        patch: { set_bpl: set_bpl,
                 # A Dodge's Competency stays on the dodger's Roll (encounter_design.md → Defensive Actions).
                 set_no_propagate: [{ id: 'target', types: key == 'dodge' ? %w[Competency Prowess Training Focus] : [] }],
                 set_dice: [{ id: 'target', count: dice }],
                 set_primary: [{ id: 'target', primary: save }, { id: 'caster', primary: !save }],
                 set_speed: [{ id: 'target', speed: speed }],
                 set_name: [{ id: 'target', roll_name: name }],
                 set_excluded: [{ id: 'target', excluded: false }] } }
    end
    if save
      o = mk.call(cap, name, cap.zero?)
      o[:summary] = name
      o[:auto] = true
      return [o]
    end

    out = []
    aff_max = (Encounter::Config.reaction_action_minimum..cap).select { |n| speed + n <= pool }.max
    out << mk.call(aff_max || cap, "#{name} (speed #{speed})", aff_max.nil?)
    names = key == 'block' ? light_heavy_names(Encounter::Config.reaction_action_minimum, cap) : nil
    (Encounter::Config.reaction_action_minimum..cap).each { |n| out << mk.call(n, dice_count_label(n, names), speed + n > pool) }
    out << { kind: 'info', group: key, value: "#{key}|info",
             label: (dcmp.empty? ? 'no bonuses' : dcmp.map { |type, amt| "#{amt >= 0 ? '+' : ''}#{amt} #{type}" }.join(' ')) }
    out
  end

  # Tier → UI color name (ui_conventions.md → Tier Colors).
  TIER_COLORS = %w[red orange yellow green blue purple].freeze
  def tier_color(tier)
    TIER_COLORS[tier.to_i] || "tier #{tier}"
  end

  def attr_label(attr)
    { 'str' => 'Strength', 'dex' => 'Dexterity', 'con' => 'Constitution',
      'int' => 'Intelligence', 'wis' => 'Wisdom', 'cha' => 'Charisma' }[attr.to_s] || attr.to_s
  end

  # The Skill a Creature casts a Spell with (creatures_design.md → Casting
  # Skill): its class's own, for a Spell that class gave it; for any other —
  # an Item's, a spell-like ability — the one it is best at of the Skills the
  # Spell lists and Evocation.
  def cast_skill_for(acc, variant, spell_name)
    klass = spell_source_classes(acc)[spell_name.to_s]
    (klass && class_casting_skill(acc, klass, spell_name)) || best_item_skill(acc, variant || resolve_named_spell(spell_name))
  end

  # The Skills a class's Spell may be cast with, when the class casts with a
  # family of them (a Bard's Perform Skills; each may carry its own bonus,
  # e.g. drums for Percussion).
  def cast_skill_choices(acc, spell_name)
    klass = spell_source_classes(acc)[spell_name.to_s] or return []
    family = Creatures::Advancement.casting_skill(klass).to_s
    return [] unless family.end_with?('_')
    family_cast_skills(acc, family, spell_name)
  end

  # creatures_design.md → Casting Skill
  def family_cast_skills(acc, family, spell_name)
    listed = Array(resolve_named_spell(spell_name)['skills']).map(&:to_s).select { |s| s.start_with?(family) }
    return listed.uniq.sort unless listed.empty? || listed.include?(family)
    (acc&.trained_skills rescue []).select { |s| s.start_with?(family) }.sort
  end

  def spell_source_classes(acc)
    map = {}
    (acc&.granted_abilities rescue []).each do |g|
      src = g[:source].to_s
      next unless src.start_with?('class:')
      info = (CreatureSheet.spell_info(g[:name]) rescue nil) or next
      map[info[:name]] ||= src.sub('class:', '')
    end
    map
  end

  # A family of Skills (`perform_`) is the one of them its caster is best at.
  def class_casting_skill(acc, class_key, spell_name = nil)
    skill = Creatures::Advancement.casting_skill(class_key) or return nil
    return skill unless skill.end_with?('_')
    best_skill_of(acc, family_cast_skills(acc, skill, spell_name))
  end

  def combatant_mana_left(creature_id, acc)
    mana_max = (acc&.max_mana rescue nil)
    return nil unless mana_max
    spent = (Conditions.store.instance_for(creature_id).state.mana_spent rescue 0)
    [mana_max - spent, 0].max
  end

  def creature_raging?(creature_id)
    (Conditions.store.instance_for(creature_id).active_effect_names rescue []).include?('rage')
  rescue StandardError
    false
  end

  # A reaction with no mana_cost of its own costs the Mana Cost Per Tier of
  # its Tier (Tier 1 when it has none).
  def reaction_mana_cost(ability_name)
    cost = (Abilities.lookup(ability_name)&.dig('mana_cost') rescue nil)
    cost ||= (Abilities.catalog.ability(ability_name)&.dig('mana_cost') rescue nil)
    return cost.to_i if cost.to_i.positive?
    mana_cost_for_tier((Abilities.catalog.ability(ability_name)&.dig('tier') rescue nil) || 1)
  end

end
