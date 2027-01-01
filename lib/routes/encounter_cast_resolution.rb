# Encounter cast resolution: applying a resolved Cast — routing effects,
# placing area zones, registering sustains, consuming cast items. Extracted
# from routes/encounter.rb (a separate, accumulating helpers block).
helpers do
  def spell_base_axis(name)
    info = (CreatureSheet.spell_info(name) rescue nil)
    return [info[:base], info[:axis].to_i] if info && info[:base]
    [name.to_s, 0]
  end

  def resolve_named_spell(name)
    base, axis = spell_base_axis(name)
    (Abilities.lookup(base, axis_index: axis) rescue nil) || {}
  rescue StandardError
    {}
  end

  # encounter_glossary.md → Light / Heavy Attack and Block: the names of a dice
  # choice's two ends — the fewest dice it may roll, never fewer than the Main
  # Action Minimum, and its Dice Cap. { count => name }; none when they meet.
  def light_heavy_names(min, cap)
    light = [min.to_i, Encounter::Config.main_action_minimum].max
    cap.to_i > light ? { light => 'Light', cap.to_i => 'Heavy' } : {}
  end

  # "Light 4" / "Heavy 7" for a named dice count, else the bare count.
  def dice_count_label(count, names)
    names && names[count] ? "#{names[count]} #{count}" : count.to_s
  end

  def dice_count_group(prefix:, group:, min:, max:, aff:, patch:, summary:,
                       header_label:, info: nil, key: nil, lead_label: nil, header_min: false, names: nil)
    aff_max = (min..max).select { |n| aff.call(n) }.max
    opt = lambda do |dice, label, disabled|
      o = { value: "#{prefix}|#{dice}", group: group, label: label,
            summary: summary.call(dice), disabled: disabled, patch: patch.call(dice) }
      o[:key] = key unless key.nil?
      o
    end
    body = []
    body << opt.call(aff_max || max, lead_label, aff_max.nil?) if lead_label
    (min..max).each { |n| body << opt.call(n, dice_count_label(n, names), !aff.call(n)) }
    # Optional trailing note (e.g. an Attack's weapon bonuses). Omitted when empty.
    body << { kind: 'info', group: group, value: "#{group}|info", label: info } if info && !info.to_s.empty?
    hdice = header_min ? min : (aff_max || max)
    { body: body, header: { value: "#{prefix}|#{hdice}", label: header_label,
                            disabled: (header_min ? !aff.call(min) : aff_max.nil?) } }
  end

  def spell_defends_spec(v)
    return { block_dice: 'reservoir' } if v.dig('reservoir', 'discharge', 'defends').to_s == 'target'
    d = v['defends']
    return { block_dice: (d['block_dice'] || 'combat_pool').to_s } if d.is_a?(Hash)
    { block_dice: 'combat_pool' } if d.to_s == 'target'
  end

  # The per-Tier Mana Cost (abilities_config.yaml → Mana Cost Per Tier).
  def mana_cost_for_tier(tier)
    tbl = (Abilities.catalog.config.mana_cost_per_tier rescue {})
    (tbl[tier] || tbl[tier.to_s] || tbl[tier.to_i] || 0).to_i
  end

  # A channel is asked for by its own key, "channel:<id>": the id of the
  # Concentration Entry it keeps going (encounter_design.md → Channel a held
  # Spell). Whether a cast is a channel is the server's to say, never the
  # page's: the Spell, its Tier and its Skill are read from the Entry.
  CHANNEL_KEY = /\Achannel:(\d+)\z/.freeze

  # The held cast a Spell key names, or nil: for a plain Spell name, and for
  # the key of a cast that is no longer held.
  def held_cast_for(caster_id, key)
    m = key.to_s.match(CHANNEL_KEY) or return nil
    encounter_state.concentration_entry(caster_id.to_i, m[1].to_i)
  end

  # Turn a channel's key into the Spell of the cast it belongs to. Returns
  # why it cannot be channeled, or nil.
  def claim_channel!(payload)
    payload.delete('channel_id')
    payload.delete('channeling')
    spell = (payload['spell'] ||= {})
    key = (spell['name'] || payload['spell_name']).to_s
    return nil unless key.match?(CHANNEL_KEY)
    held = held_cast_for(payload.dig('caster', 'id'), key) or return 'that Spell is no longer held'
    payload['channel_id'] = held[:id]
    payload['spell_name'] = held[:spell_name].to_s
    spell.merge!('name' => held[:spell_name].to_s, 'tier' => held[:spell_tier], 'cast_skill' => held[:cast_skill].to_s)
    payload.delete('item')
    nil
  end

  # "Silence@point": the Spell aimed at a point or an object, with no Save
  # but the one its Area asks (`on_create`: Grease)
  # (abilities_design.md → `alt_target`). Whether it may be is the server's to say.
  def claim_alt_aim!(payload)
    spell = (payload['spell'] ||= {})
    key = (spell['name'] || payload['spell_name']).to_s
    m = key.match(ALT_AIM_KEY) or return nil
    v = spell_variant_definition(m[1], spell['tier'])
    return "#{m[1]} cannot be cast #{ALT_AIM_LABELS[m[2]]}" unless alt_aims(v).include?(m[2])
    spell['name'] = payload['spell_name'] = m[1]
    payload['aimed_at'] = m[2]
    payload['targets'] = [] unless placed_save(v['area'])
    nil
  end

  # "Minor Recharge@wand:4:5": a Spell that restores Mana, cast on a Wand
  # (equipment_design.md → Wand charges). Returns why it cannot be, or nil.
  def claim_recharge!(payload)
    payload.delete('recharge')
    spell = (payload['spell'] ||= {})
    m = (spell['name'] || payload['spell_name']).to_s.match(WAND_KEY) or return nil
    spell['name'] = payload['spell_name'] = m[1]
    payload['targets'] = []
    caster = encounter_state.combatant(payload.dig('caster', 'id').to_i) or return 'unknown caster'
    return 'a wand cannot recharge a wand' if cast_wand(caster[:creature_id], Creatures.lookup(caster[:creature_id]), m[1])
    wand = rechargeable_wands(caster).find { |w| w[:creature_id].to_s == m[2] && w[:ref] == m[3].to_i } or return 'that wand cannot be recharged'
    mana = spell_mana_restored(m[1], (CreatureSheet.spell_info(m[1]) || {})[:tier])
    return "#{m[1]} restores no mana" unless mana.positive?
    payload['recharge'] = { 'owner' => equipment_owner(wand[:creature_id]), 'ref' => wand[:ref], 'mana' => mana, 'name' => wand[:name] }
    nil
  end

  # The Wand this cast takes its charge from, named on the payload; the caster
  # pays no Mana. Returns why it cannot be cast, or nil.
  def claim_cast_wand!(payload)
    payload.delete('wand')
    return nil if payload['item'] || payload['channel_id'] || payload['finishing']
    comb = encounter_state.combatant(payload.dig('caster', 'id').to_i) or return nil
    wand = cast_wand(comb[:creature_id], (Creatures.lookup(comb[:creature_id]) rescue nil), payload.dig('spell', 'name')) or return nil
    return "#{wand[:name]} is empty" if wand[:charges].zero?
    payload['spell']['mana_cost'] = 0
    payload['wand'] = { 'owner' => wand[:owner], 'ref' => wand[:ref], 'name' => wand[:name],
                        'left' => wand[:charges] - 1, 'max' => wand[:max] }
    nil
  end

  # What a committed cast does to a Wand: the charge it took, the Mana it stored.
  def settle_wands!(payload)
    if (w = payload['wand']) then Wands.spend!(w['owner'], w['ref']) end
    if (r = payload['recharge']) then Wands.recharge!(r['owner'], r['ref'], r['mana']) end
  end

  # The same, as the result block words it.
  def wand_note(payload)
    if (w = payload['wand']) then { label: w['name'], value: "1 charge (#{w['left']} of #{w['max']} left)" }
    elsif (r = payload['recharge']) then { label: r['name'], value: "+#{r['mana']} mana" }
    end
  end

  # Why the caster's magic is held from this cast (encounter_design.md →
  # Suppressed magic), or nil. A cast it holds counts as a Spell it knows.
  def cast_suppressed_reason(payload)
    comb = encounter_state.combatant(payload.dig('caster', 'id').to_i) or return nil
    acc  = (Creatures.lookup(comb[:creature_id]) rescue nil)
    name = (payload.dig('spell', 'name') || payload['spell_name']).to_s
    form =
      if (item = payload['item']) then item['form']
      elsif !payload['channel_id'] && acc
        known = (CreatureSheet.spells(acc) rescue []).flat_map { |g| Array(g[:names]).map(&:to_s) }
        unless known.include?(name)
          (granted_spell_items(comb[:creature_id]) rescue []).find { |it| spell_variant_name(it[:spell], it[:tier]).to_s == name }&.dig(:form)
        end
      end
    skill = payload.dig('spell', 'cast_skill').to_s
    skill = (cast_skill_for(acc, resolve_named_spell(name), name) rescue nil) if skill.empty? && acc
    Encounter::MagicSuppression.cast_barred(comb[:creature_id], acc, form: form, skill: skill)
  end

  def enrich_cast_payload!(payload)
    spell  = (payload['spell'] ||= {})
    spell['name'] ||= payload['spell_name']
    caster = payload['caster'] || {}
    # A constructed per-Tier name ("Standard Spiritual Shield") resolves to its base
    # catalog key + Tier axis so every Abilities lookup below succeeds.
    base_name, = spell_base_axis(spell['name']) if spell['name']

    # How a cast is ranked is an Item's own rule, never the page's.
    spell.delete('min_rank')
    if (item = payload['item']) && spell['name']
      spell['mana_cost'] = 0
      ccomb = (encounter_state.combatant(caster['id'].to_i) rescue nil)
      cacc  = ccomb && (Creatures.lookup(ccomb[:creature_id]) rescue nil)
      # The Item carries its Spell's Tier (a Potion of Heal is one Tier of Heal).
      spell['tier'] = item['tier'] if spell['tier'].nil? && !item['tier'].nil?
      # Cast with the Skill its user is best at, whatever the page picked
      # (equipment_design.md → Item Forms → Casting skill).
      spell['cast_skill'] = best_item_skill(cacc, spell_variant_definition(spell['name'], spell['tier']))
      rank = item_minimum_rank(item['form'], item['tier'])
      spell['min_rank'] = rank if rank.positive?
      if %w[potion oil].include?(item['form'].to_s)
        # The drinker's own reducer (Saturation Resistance) is taken off on
        # them, with the Spell's own toxicity (Encounter::State). The Item's
        # part goes by the Tier of whoever it lands on (Item-Form Toxicity).
        tcomb = (encounter_state.combatant(Array(payload['targets']).first.to_h['id'].to_i) rescue nil)
        tacc  = tcomb ? (Creatures.lookup(tcomb[:creature_id]) rescue nil) : cacc
        args = { item_tier: item['tier'].to_i, target_tier: ((tacc || cacc)&.tier rescue nil) }
        item_toxicity = [(Equipment.instance.item_form_toxicity(**args) rescue 0).to_i,
                         (Equipment.instance.item_form_toxicity(**args, saturation_reducer: 10**6) rescue 0).to_i]
      end
    end

    # A Spell its caster has from a class, or from an Item it wears, is cast
    # with the Skill that source gives it (creatures_design.md → Casting
    # Skill), whatever the page sent: only a pick among the Skills a class
    # casts with (a Bard's Perform Skills) is the caster's own. A held cast
    # keeps the Skill it was cast with.
    if !payload['item'] && !payload['channel_id'] && caster['id'] && spell['name']
      ccomb = (encounter_state.combatant(caster['id'].to_i) rescue nil)
      cacc  = ccomb && (Creatures.lookup(ccomb[:creature_id]) rescue nil)
      if cacc
        picked = spell['cast_skill'].to_s
        sourced = spell_source_classes(cacc).key?(spell['name'].to_s) || item_granted_spell?(cacc, spell['name'])
        unless cast_skill_choices(cacc, spell['name']).include?(picked) || (!sourced && !picked.empty?)
          spell['cast_skill'] = cast_skill_for(cacc, resolve_named_spell(spell['name']), spell['name'])
        end
      end
    end

    if spell['tier'].nil? && spell['name']
      info = (CreatureSheet.spell_info(spell['name']) rescue nil)
      spell['tier'] = info[:tier] if info
    end
    spell['mana_cost'] ||= mana_cost_for_tier(spell['tier']) unless spell['tier'].nil?


    if spell['bleed_reduction'].nil? && base_name
      raw_v   = (Abilities.catalog.ability(base_name) rescue nil) || {}
      formula = raw_v.dig('channel', 'effect_hash', 'bleed_reduction')
      if formula
        tier       = spell['tier'].to_i
        tier_value = Creatures::Config.tier_multiplier(tier)
        succ       = (caster['successes'] || 0).to_i
        amt        = (Abilities::Formula.evaluate(formula.to_s, 'tier' => tier_value, 'success' => succ) rescue 0)
        spell['bleed_reduction'] = [amt.floor, 0].max
      end
    end

    if Abilities.respond_to?(:resolve_spell) && spell['name']
      resolved = (Abilities.resolve_spell(base_name, tier: spell['tier']) rescue nil)
      apply_resolved_spell!(payload, resolved) if resolved
    end
    spell['cast_skill'] ||= Encounter::Cast::DEFAULT_CAST_SKILL
    set_cast_toxicity!(payload, item_toxicity) if spell['name'] && !payload['channel_id']

    if spell['cast_competency'].nil? && caster['id']
      ccomb = (encounter_state.combatant(caster['id'].to_i) rescue nil)
      cacc  = ccomb && (Creatures.lookup(ccomb[:creature_id]) rescue nil)
      cri   = cacc ? roll_inputs_for(cacc, spell['cast_skill']) : {}
      comp  = cri[:competency_modifier]
      spell['cast_competency'] = (comp ? comp[1].to_i : 0) +
                                 spell_feat_competency(cacc, spell['cast_skill'], spell_variant_definition(spell['name'], spell['tier']))
    end
    set_cast_bonus!(payload)
    set_spell_affliction!(payload)
    set_turn_save!(payload)
    channel_linger!(payload)
  end

  # The Affliction the Spell inflicts (abilities_design.md → Affliction
  # Spells), at its potency before the net Successes. `on_turn`: its Area on
  # the Map gives it, as each creature starts its turn there.
  def set_spell_affliction!(payload)
    spell = payload['spell']
    spell.delete('affliction')
    name = (spell_variant_definition(spell['name'], spell['tier']) || {})['affliction'] or return
    caster_id = payload.dig('caster', 'id')
    acc  = (Creatures.lookup(combatant_for_id_creature(caster_id)) rescue nil)
    stat = (acc&.attribute_value((Proficiencies.attribute_for(spell['cast_skill']) || :cha).to_sym) rescue 0).to_i
    spell['affliction'] = {
      'name' => name.to_s,
      'potency' => spell_affliction_base(
        Encounter::Cast.default_spell_damage(casting_stat: stat, bonus: spell['cast_bonus'], damage_mod: spell['damage_mod']),
        spell['tier']
      ),
      'on_turn' => spell['area'].is_a?(Hash) && !Atlas.state.active_map_id.nil?
    }
  end

  # The Magic Toxicity each target of the cast takes (conditions_design.md →
  # Magic Toxicity): the Spell's own `saturation` (floored, never below its
  # `minimum_saturation`), plus a Potion's or Oil's own (`item_toxicity`,
  # [amount, minimum]). A caster with Improved Healing takes Tier × 2 (Tier 0
  # counts as ½) off a beneficial Spell they cast, never below 1; a Potion is
  # not theirs, so it is not reduced. The target's own reducer is taken off in
  # Encounter::State, which also lands it on the targets, never the caster.
  def set_cast_toxicity!(payload, item_toxicity)
    spell   = payload['spell']
    variant = spell_variant_definition(spell['name'], spell['tier']) || {}
    hash    = variant['effect_hash'] || {}
    amount  = hash['saturation'].to_f.floor
    minimum = [hash['minimum_saturation'].to_f.floor, amount].min
    if item_toxicity.nil? && amount.positive? && (spell['polarity'] || variant['polarity']).to_s != 'forced' &&
       improved_healing?(payload)
      ih   = (Abilities.catalog.ability('Improved Healing') rescue nil) || {}
      cut  = (Creatures::Config.tier_multiplier(spell['tier']) * ih['toxicity_reduction_per_tier'].to_i).floor
      amount = [amount - cut, ih['toxicity_minimum'].to_i].max
      minimum = [minimum, amount].min
    end
    if item_toxicity
      amount  += item_toxicity[0]
      minimum += item_toxicity[1]
    end
    spell['toxicity'] = amount
    spell['toxicity_minimum'] = minimum
  end

  # What a Potion or Oil of +spell_name+ lands on +target+: its own toxicity
  # and its Spell's, less the target's reducer, as set_cast_toxicity! and
  # Encounter::State#target_toxicity reckon it. For the numbers shown before
  # the Item is used.
  def item_toxicity_on(form, item_tier, spell_name, target)
    return 0 unless %w[potion oil].include?(form.to_s)
    args    = { item_tier: item_tier.to_i, target_tier: (target&.tier rescue nil) }
    amount  = Equipment.instance.item_form_toxicity(**args).to_i
    minimum = Equipment.instance.item_form_toxicity(**args, saturation_reducer: 10**6).to_i
    hash    = (spell_variant_definition(spell_name, item_tier) || {})['effect_hash'] || {}
    spell   = hash['saturation'].to_f.floor
    amount += spell
    minimum += [hash['minimum_saturation'].to_f.floor, spell].min
    reducer = target ? Feats.toxicity_reduction(target).to_i : 0
    reducer.positive? ? [amount - reducer, [minimum, amount].min].max : amount
  rescue StandardError
    0
  end

  def improved_healing?(payload)
    ccomb = (encounter_state.combatant(payload.dig('caster', 'id').to_i) rescue nil)
    cacc  = ccomb && (Creatures.lookup(ccomb[:creature_id]) rescue nil)
    Array(cacc && (cacc.granted_abilities rescue [])).any? { |g| g[:name].to_s.tr('_', ' ').casecmp?('improved healing') }
  end

  # What the caster's bonuses on the casting roll add to its damage
  # (abilities_design.md → Spell damage). An attack roll's also depend on whom
  # it is made against, so each target carries its own.
  def set_cast_bonus!(payload)
    caster = payload['caster'] || {}
    spell  = payload['spell']
    ccomb  = caster['id'] && (encounter_state.combatant(caster['id'].to_i) rescue nil)
    acc    = ccomb && (Creatures.lookup(ccomb[:creature_id]) rescue nil)
    comp   = spell['cast_competency'].to_i
    list   = casting_bonuses(acc, spell['cast_skill'], competency: (['Competency', comp] unless comp.zero?),
                                                       attack_roll: spell['attack_roll'])
    spell['cast_bonus'] = roll_bonus_total(list, caster['circumstance'])
    type = spell['damage_type']
    unless spell['attack_roll']
      Array(payload['targets']).each do |t|
        metal = metal_armor_bonuses(t['id'], [type])
        t['cast_bonus'] = roll_bonus_total(list + metal, caster['circumstance']) if metal.any?
      end
      return
    end
    kind = Array(spell_variant_definition(spell['name'], spell['tier'])['range']).first.to_s.casecmp?('touch') ? 'melee' : 'ranged'
    Array(payload['targets']).each do |t|
      next if t['save']
      t['cast_bonus'] = roll_bonus_total(list + attack_target_bonuses(t['id'], kind, t['defense'], types: [type]), caster['circumstance'])
    end
  end

  # +circumstance+: the DM's own total for the roll, in place of its
  # Circumstance bonuses (server_builder.rb → propagate).
  def roll_bonus_total(list, circumstance = nil)
    return DiceResolution.net_modifier(list) if circumstance.nil?
    DiceResolution.net_modifier(list.reject { |type, _| type == DiceResolution::CIRCUMSTANCE }) + circumstance.to_i
  end

  # What a target's own state adds to an attack roll made against it, as the
  # builders put it on the roll.
  def attack_target_bonuses(combatant_id, kind, defense, unaware: false, types: [])
    target = encounter_state.combatant(combatant_id.to_i) or return []
    immune = flatfooted_immune?((Creatures.lookup(target[:creature_id]) rescue nil))
    open   = ['', 'none'].include?((defense || {})['choice'].to_s) && !immune
    attacks_against_modifiers(target[:id], kind) + metal_armor_bonuses(target[:id], types) +
      Encounter::Attack.attacker_bonuses(flatfooted: open, unaware: open && unaware,
                                         helpless: (encounter_state.creature_helpless?(target[:id]) rescue false))
  end

  # The Circumstance bonus of a Damage Type on a Roll against a creature that
  # wears metal armor (encounter_config.yaml → circumstance_against).
  def metal_armor_bonuses(combatant_id, types)
    n = Array(types).map { |t| Encounter::Severity.mechanic(t, :circumstance_against).to_h['amount'].to_i }.max.to_i
    return [] unless n.positive?
    target = encounter_state.combatant(combatant_id.to_i) or return []
    return [] unless Equipment.instance.metal_armor?("creature:#{target[:creature_id]}")
    [[DiceResolution::CIRCUMSTANCE, n, 'metal armor']]
  end

  def apply_resolved_spell!(payload, resolved)
    r = (resolved.transform_keys(&:to_s) rescue {})
    spell = (payload['spell'] ||= {})
    spell['polarity'] = r['polarity'] unless r['polarity'].nil?

    # The cast Tier's own Variant (an Item names the series and carries the Tier).
    variant = spell_variant_definition(spell['name'], spell['tier'])
    spell['cast_skill'] ||= (spell_cast_skills(variant).first || Encounter::Cast::DEFAULT_CAST_SKILL)

    effects = cast_effects_from_consumption(r['effects'])
    spell['duration'] ||= variant['duration'] if variant && variant['duration']
    spell['temp_hp_condition'] = 'ward' if (spell_base_axis(spell['name']).first rescue nil) == 'Ward'
    if variant && variant['duration']
      effects = effects.map { |e| e['kind'] == 'temp_hp' ? e.merge('duration' => variant['duration']) : e }
    end
    if variant && Array(variant['modifiers']).any?
      effects += [{ 'kind' => 'modifiers', 'modifiers' => variant['modifiers'],
                    'duration' => variant['duration'] }]
    end
    effects += [{ 'kind' => 'poison_relief', 'amount' => variant['poison_relief'].to_i }] if variant && variant['poison_relief']

    base_name, = spell_base_axis(spell['name']) if spell['name']
    raw_entry = (Abilities.catalog.ability(base_name) rescue nil) || variant || {}
    area_hash = cast_area_of(variant, raw_entry)
    # Aimed at an object, an Area goes where the object is, placed like a point's.
    area_hash = nil if payload['aimed_at'] == 'object' && !payload['placement']
    if variant && ally_area?(variant, area_hash)
      # It rides the creatures it blessed: no Zone stays on the Map.
      # A named Range or a per-rank size, in squares (Wind Runners).
      rank = (Proficiencies.effective_ranks(spell['cast_skill'], Creatures.lookup(combatant_for_id_creature(payload.dig('caster', 'id')))) rescue 0).to_i
      reach = area_hash.merge('size' => Abilities.resolver.resolve_area_size(area_hash['size'], rank: rank).to_i)
      payload['targets'] = allies_in_area(payload.dig('caster', 'id'), reach).map { |id| { 'id' => id } } unless one_creature_item?(payload['item'])
      area_hash = nil
    end
    if area_hash.is_a?(Hash) && area_hash['foes']
      foes = foes_of(payload.dig('caster', 'id'), Array(payload['targets']).map { |t| t['id'] })
      payload['targets'] = Array(payload['targets']).select { |t| foes.include?(t['id']) }
    end
    oe = area_hash.is_a?(Hash) ? Array(area_hash['on_enter']).first : nil
    # A failed Save that counts as entering lays nothing itself: the Zone asks
    # its own (ask_saves_of_the_caught!). With no Map there is no Zone to ask.
    oe = nil if save_enters?(variant) && Atlas.state.active_map_id
    effects += condition_effects(oe['fail'], oe['duration']) if oe
    Array(payload['targets']).each { |t| t['effects'] = effects }

    if area_hash.is_a?(Hash)
      spell['area'] = area_hash
      spell['duration'] = variant['duration'] || raw_entry['duration']
    end

    reservoir_channel = %w[reservoir auto].include?((variant && variant.dig('channel', 'mode')).to_s) &&
                        (variant && variant.dig('reservoir', 'fill', 'source')).to_s == 'channel_dice'

    spell['damage_mod'] ||= variant['damage_mod'] if variant && variant['damage_mod']
    spell['threshold'] ||= variant['threshold'] if variant && variant['threshold']
    if variant && variant['attack_roll'] && !reservoir_channel
      spell['attack_roll'] = true
      # abilities_design.md → Elemental Ladder: an attack roll with an Area
      # around its target is a burst.
      spell['burst'] = true if area_hash.is_a?(Hash) && area_hash['anchor'].to_s == 'target'
      spell['splash'] = area_hash['splash'].to_s if spell['burst'] && area_hash['splash']
      spell['damage_type'] ||= Array(variant['damage_type']).compact.first
      spell['casting_attribute'] ||= (Proficiencies.attribute_for(spell['cast_skill']) || :cha).to_s
    elsif variant && !reservoir_channel && Array(variant['damage_type']).compact.any? && effects.none? { |e| e['kind'] == 'damage' } &&
          Abilities.written_damage(variant).empty?
      spell['default_damage'] = true
      spell['damage_type'] ||= Array(variant['damage_type']).compact.first
      spell['casting_attribute'] ||= (Proficiencies.attribute_for(spell['cast_skill']) || :cha).to_s
    end

    save_meta = variant && Array(variant['save']).first
    if variant && variant['target_escape_save']
      caster = (Creatures.lookup(combatant_for_id_creature(payload.dig('caster', 'id'))) rescue nil)
      spell['escape'] = variant['target_escape_save'].merge(
        'spell' => spell['name'].to_s, 'descriptors' => save_descriptors(variant), 'caster_tier' => caster&.tier
      ).compact
    end
    save_meta = placed_save(area_hash) if payload['aimed_at']
    spell['attacked_alone'] = true if save_meta && save_meta['attacked_alone']
    spell['ends_suppressed'] = true if save_meta && save_meta['ends_suppressed']
    spell['emotion'] = true if variant && variant['subschool'].to_s == 'emotion'
    if save_meta
      on_success = spell['default_damage'] ? 'halved' : (%w[half halved].include?(save_meta['success'].to_s) ? 'halved' : 'none')
      on_success = 'none' if save_meta['damage_on_success'].to_s == 'none'
      # The Conditions the Save itself names (abilities_design.md → Save
      # Spec): `fail` for a target that fails it, `success` for one that makes
      # it. Only where the Spell's targets are the ones who roll: a Save its
      # observers or its caster rolls says nothing about them.
      rolls   = %w[target area_creatures].include?((save_meta['save_target'] || 'target').to_s)
      # A Save Spec's own `duration` outlasts an instant Spell (Ice Ball: hampered for 1 turn).
      dur     = save_meta['duration'] || spell['duration'] || variant['duration']
      own_durs = save_meta['condition_durations']
      failed  = rolls ? condition_effects(save_meta['fail'], dur, own_durs) : []
      saved   = rolls ? condition_effects(save_meta['success'], dur, own_durs) : []
      # A fumbled Save lays what `fumble` names in place of `fail` — the
      # Area's own `on_enter` likewise (Strangling Vines: pinned, not held).
      fumbled = rolls && save_meta.key?('fumble') ? condition_effects(save_meta['fumble'], dur, own_durs) : nil
      if fumbled && oe && oe.key?('fumble')
        fumbled += condition_effects(oe['fumble'], nil).reject { |e| fumbled.any? { |f| f['name'] == e['name'] } }
        replaced = condition_effects(oe['fail'], nil).map { |e| e['name'] }
      end
      saved = condition_effects(save_meta['success'], save_meta['success_duration']) if rolls && save_meta['success_duration']
      Array(payload['targets']).each do |t|
        if rolls && above_score?(save_meta['above'], t['id'])
          own = save_meta['above']
          t['fail_conditions']    = condition_effects(own['fail'], dur, own_durs)
          t['success_conditions'] = condition_effects(own['success'], dur, own_durs)
          t['fumble_conditions']  = condition_effects(own['fumble'], dur, own_durs) if own.key?('fumble')
        else
          t['fail_conditions']    = failed unless failed.empty?
          t['success_conditions'] = saved unless saved.empty?
          t['fumble_conditions']  = fumbled if fumbled
        end
        t['fumble_replaces']    = replaced if replaced && !replaced.empty?
        next unless t['save']
        t['save']['on_success'] ||= on_success
      end
    end

    # A harmful Spell without a Save lays the Conditions of its `effects`.
    if variant && variant['polarity'].to_s == 'forced' && save_meta.nil?
      laid = condition_effects(variant['effects'], spell['duration'])
      Array(payload['targets']).each { |t| t['effects'] = Array(t['effects']) + laid } unless laid.empty?
    end
    condition_values!(payload, variant)
    mark_reflecting_targets!(payload, spell, save_meta, area_hash)

    slay_payload!(payload, variant, area_hash) if variant && variant['slay']

    if payload['sustain'].nil? && variant && variant['channel']
      sustain = Encounter::Cast.sustain_spec(channel: variant['channel'], reservoir: variant['reservoir'])
      payload['sustain'] = sustain if sustain
    end
    if payload['sustain'].nil? && variant && variant['strike']
      payload['sustain'] = { 'kind' => 'concentration', 'mode' => 'auto', 'reservoir_reset' => 'persistent', 'unbroken' => true }
    end
    # A cone its caster aims (encounter_design.md → An aimed cone): each
    # creature rolls one Save per cast.
    spell['aimed'] = true if variant && aimed_cone?(variant, area_hash)
    # A channel fires the held cast's channel, not the cast again: its Mana
    # was paid when it was cast, and it begins no Concentration of its own.
    if payload['channel_id']
      held = encounter_state.concentration_entry(payload.dig('caster', 'id').to_i, payload['channel_id'])
      spell['mana_cost'] = 0
      payload.delete('sustain')
      apply_channel_shape!(payload, channel_kind(variant || {}, raw_entry, area_hash), held)
      if channel_attack?(variant)
        spell.delete('area')
        spell.merge!('attack_roll' => true, 'damage_type' => (variant.dig('channel', 'damage_type') || 'force').to_s,
                     'damage_mod' => variant['damage_mod'],
                     'casting_attribute' => (Proficiencies.attribute_for(spell['cast_skill']) || :cha).to_s)
      end
    end
    # Roll Tables its caster rolls (Hearsay's spirits: abilities_design.md → `roll_table`).
    tables = Array(variant && variant['roll_table']).map(&:to_s)
    spell['roll_tables'] = tables unless tables.empty?
    # A casting time longer than the turn (encounter_design.md → Long Cast):
    # the cast is begun, and finished — its check, its targets, its Effects —
    # once the time is up. A Scroll takes its Spell's time; a Potion is drunk
    # in its Main Action whatever the Spell's.
    item = payload['item']
    if variant && (item.nil? || item['form'].to_s == 'scroll') &&
       (time = Encounter::Cast.long_cast_time((Abilities.resolve_activation(variant) rescue nil)))
      caster_id = payload.dig('caster', 'id').to_i
      entry = item ? nil : encounter_state.casting(caster_id).find { |e| e[:ready] && e[:spell_name].to_s == spell['name'].to_s }
      if entry
        payload['finishing'] = true
        spell['mana_cost'] = 0 # paid as the cast began
        # Finished with the Skill it was begun with (a Scroll's: the one its reader is best at).
        spell['cast_skill'] = entry[:cast_skill].to_s unless entry[:cast_skill].to_s.empty?
      elsif encounter_state.long_cast_held?(time)
        payload['begin']   = true
        payload['targets'] = []
        payload['caster']  = (payload['caster'] || {}).merge('dice' => 0, 'speed' => 0, 'successes' => 0)
        payload['sustain'] = { 'kind' => 'long_cast', 'time' => time }
        payload.delete('placement')
        # A Scroll's cast is held under its Tier's own name: the Scroll is
        # gone as the cast begins, and its reader finishes it by that name.
        spell['name'] = spell_variant_name(spell['name'], spell['tier']).to_s if item
      end
    end
  end

  # Mirror Shield (equipment_design.md → Named Items): the targets whose
  # Critical turns this Spell on its caster. One with an attack roll can be
  # Blocked; one with a Dexterity save must be aimed beside its bearer.
  def mark_reflecting_targets!(payload, spell, save_meta, area)
    targets = Array(payload['targets'])
    dex = save_meta && save_meta['attribute'].to_s == 'dex'
    targets.each do |t|
      c = encounter_state.combatant(t['id'].to_i) or next
      name, = Equipment::NamedItems.equipped(c[:creature_id], 'reflects_spells')
      next unless name
      t['reflects'] = name if t['save'] ? dex && aimed_beside?(payload, area, t, targets.first) : spell['attack_roll']
    end
  end

  # Whether the Spell is aimed at +target+'s own space or a square next to it:
  # the point its Area is centered on, or the creature it is aimed at. A cone,
  # or an Area around its caster, is aimed at no square.
  def aimed_beside?(payload, area, target, aimed_at)
    if area.is_a?(Hash)
      return false if area['shape'].to_s == 'cone' || area['anchor'].to_s == 'caster'
    elsif payload['placement'].nil?
      return true
    end
    spot = payload['placement']
    return true if spot.nil? && aimed_at['id'].to_i == target['id'].to_i
    mine = active_token(target['id']) or return false
    from = spot ? { x: spot['x'].to_f, y: spot['y'].to_f, size: 0 } : active_token(aimed_at['id'])
    return false unless from
    reach = spot ? 1 : 0
    %i[x y].all? { |k| [from[k] - (mine[k] + mine[:size]), mine[k] - (from[k] + from[:size])].max <= reach }
  end

  def active_token(combatant_id)
    c = encounter_state.combatant(combatant_id.to_i) or return nil
    map_id = Atlas.state.active_map_id or return nil
    Atlas.state.list_tokens(map_id: map_id).find { |t| t[:creature_id].to_s == c[:creature_id].to_s }
  end

  # abilities_design.md → `condition_values`: the number a Condition the Spell lays carries.
  def condition_values!(payload, variant)
    values = (variant && variant['condition_values']) or return
    Array(payload['targets']).each do |t|
      %w[effects fail_conditions success_conditions fumble_conditions].each do |key|
        next unless t[key]
        t[key] = t[key].map { |e| e['kind'] == 'effect' && values[e['name']] ? e.merge('amount' => values[e['name']]) : e }
      end
    end
  end

  # abilities_design.md → Turn Save: its damage is fixed at the cast.
  def set_turn_save!(payload)
    spell = payload['spell']
    spell.delete('turn_save')
    variant = spell_variant_definition(spell['name'], spell['tier']) || {}
    rule = variant['turn_save'] or return
    acc  = (Creatures.lookup(combatant_for_id_creature(payload.dig('caster', 'id'))) rescue nil)
    spell['turn_save'] = {
      'attribute' => rule['attribute'], 'damage_type' => rule['damage_type'], 'spell' => spell['name'].to_s,
      'descriptors' => save_descriptors(variant), 'caster_tier' => acc&.tier,
      'damage' => Encounter::Cast.default_spell_damage(casting_stat: 0, damage_mod: 'none', bonus: spell['cast_bonus'])
    }.compact
  end

  # abilities_design.md → Save Spec, `above`: the score Ability Damage leaves counts.
  def above_score?(above, combatant_id)
    return false unless above
    creature = Creatures.lookup(combatant_for_id_creature(combatant_id)) or return false
    creature.attribute_value(above['attribute']).to_i > above['score'].to_i
  end

  # The Area a cast uses: the cast Tier's own (a Variant Override). A Spell
  # whose aspects share one name (on an object, or as an area) is cast
  # under that name, so its area form is the one placed on the Map.
  def cast_area_of(variant, raw_entry)
    raw    = raw_entry || {}
    ra     = raw['area']
    listed = ra.is_a?(Array) ? ra.find { |x| x.is_a?(Hash) } : ra
    return listed if variant.nil? || variant.empty?
    variant['area'] || (raw['aspects'] ? listed : nil)
  end

  # abilities_design.md → Slay Block: whom the cast kills, and what its caster
  # gains by it. The dying in its Area roll nothing, so the page names none of them.
  def slay_payload!(payload, variant, area)
    slay = variant['slay']
    spot = payload['placement']
    targets = Array(payload['targets'])
    if area.is_a?(Hash) && spot
      zone  = { shape: area['shape'], size: area['size'], anchor: { x: spot['x'].to_f, y: spot['y'].to_f } }
      known = targets.map { |t| t['id'].to_i }
      targets += combatants_in(zone).select { |id| !known.include?(id) && encounter_state.creature_dying?(id) }.map { |id| { 'id' => id } }
    end
    targets = targets.select { |t| slayable?(t['id'].to_i, slay) }
    targets.each do |t|
      t.delete('save') if encounter_state.creature_dying?(t['id'].to_i)
      t['effects'] ||= []
      t['fail_conditions'] = [{ 'kind' => 'slay' }]
    end
    payload['targets'] = targets
    tier = payload['spell']['tier'].to_i
    caps = (Abilities.catalog.ability(slay['heal_as']) || {})['effect_hash'] || {}
    heal = %w[minor moderate major].to_h { |k| [k, Array(caps["#{k}_damage"])[tier].to_i] }.select { |_, n| n.positive? }
    payload['spell']['slay'] = { 'heal' => heal, 'modifiers' => Array(slay['modifiers']), 'duration' => variant['duration'] }
  end

  # abilities_design.md → Save Spec, `fail_enters` (Quicksand).
  def save_enters?(variant) = !!(variant && Array(variant['save']).first&.dig('fail_enters'))

  # The Combatants whose Token's centre is in an Area placed on the active Map.
  def combatants_in(zone)
    map_id = Atlas.state.active_map_id or return []
    inside = Atlas.state.list_tokens(map_id: map_id).select { |t| Encounter::Lingering.inside?(t, zone) }.map { |t| t[:creature_id].to_s }
    encounter_state.combatants.select { |c| inside.include?(c[:creature_id].to_s) }.map { |c| c[:id] }
  end

  # Those of these Combatants on the other side from the caster's.
  def foes_of(caster_id, ids)
    caster = encounter_state.combatant(caster_id.to_i) or return ids
    side   = creature_is_pc?(caster[:creature_id])
    ids.select { |id| (c = encounter_state.combatant(id.to_i)) && creature_is_pc?(c[:creature_id]) != side }
  end

  # The caster and the living Combatants of its side — Player Characters or
  # the rest — whose Token's centre is in the Area around the caster's. The
  # caster alone when it has no Token on the active Map.
  def allies_in_area(caster_id, area)
    caster = encounter_state.combatant(caster_id.to_i) or return []
    near   = creatures_around(caster[:id], area)
    [caster[:id]] + (near - foes_of(caster[:id], near))
  end

  # The other living Combatants whose Token's centre is in the Area around
  # this one's. None when it has no Token on the active Map.
  def creatures_around(combatant_id, area)
    c = encounter_state.combatant(combatant_id.to_i) or return []
    map_id = Atlas.state.active_map_id or return []
    mine = Atlas.state.list_tokens(map_id: map_id).find { |t| t[:creature_id].to_s == c[:creature_id].to_s } or return []
    half = mine[:size].to_f / 2
    zone = { shape: area['shape'], size: area['size'], anchor: { x: mine[:x] + half, y: mine[:y] + half } }
    combatants_in(zone).reject { |id| id == c[:id] || encounter_state.creature_dead?(id) }
  end

  # The other living Combatants within Burst Radius Feet of this one on the
  # active Map, diagonals included (abilities_design.md → Elemental Ladder,
  # burst). None when it has no Token there.
  def combatants_within_burst(combatant_id)
    target = encounter_state.combatant(combatant_id) or return []
    map_id = Atlas.state.active_map_id or return []
    tokens = Atlas.state.list_tokens(map_id: map_id)
    mine   = tokens.find { |t| t[:creature_id].to_s == target[:creature_id].to_s } or return []
    # Squares between two spans; none when they touch or overlap.
    gap  = ->(a, asz, b, bsz) { [b - (a + asz), a - (b + bsz)].max }
    reach = Atlas::Config.squares_between_within(Encounter::Config.burst_radius_feet)
    near = tokens.select do |t|
      t[:id] != mine[:id] &&
        gap.call(mine[:x], mine[:size], t[:x], t[:size]) <= reach &&
        gap.call(mine[:y], mine[:size], t[:y], t[:size]) <= reach
    end
    ids = near.map { |t| t[:creature_id].to_s }
    encounter_state.combatants
                   .select { |c| c[:id] != target[:id] && ids.include?(c[:creature_id].to_s) }
                   .reject { |c| encounter_state.creature_dead?(c[:id]) }
                   .map { |c| c[:id] }
  end

  # Whether this Combatant has a Token on the active Map.
  def combatant_on_map?(combatant_id)
    c = encounter_state.combatant(combatant_id) or return false
    map_id = (Atlas.state.active_map_id rescue nil) or return false
    Atlas.state.list_tokens(map_id: map_id).any? { |t| t[:creature_id].to_s == c[:creature_id].to_s }
  end

  # The creatures a burst catches around the one it is aimed at. With no
  # Token for that creature there is no Map to read them from: the Game
  # Master names them (+named+, Combat IDs).
  def burst_neighbours(target_id, named = [])
    return combatants_within_burst(target_id) if combatant_on_map?(target_id)
    ids = Array(named).map(&:to_i)
    encounter_state.combatants
                   .select { |c| c[:id] != target_id && ids.include?(c[:id]) }
                   .reject { |c| encounter_state.creature_dead?(c[:id]) }
                   .map { |c| c[:id] }
  end

  # A creature-aimed `alt_target` Spell (Silence) whose creature saved:
  # negated, so no Area goes on the Map.
  def creature_saved_area?(payload, result)
    return false if payload['aimed_at'] || payload['placement']
    v = spell_variant_definition(payload.dig('spell', 'name'), payload.dig('spell', 'tier')) || {}
    return false if alt_aims(v).empty?
    outs = Array(result[:targets])
    !outs.empty? && outs.all? { |t| t[:outcome].to_s.start_with?('saved') }
  end

  def place_spell_area_zone!(payload)
    spell = payload['spell'] || {}
    area  = spell['area']
    return nil unless area.is_a?(Hash)
    # An instant Spell (a burst) is over when it resolves: nothing stays on the Map.
    return nil if spell['duration'].to_s.strip == 'instant'
    # A cone is aimed anew each turn: it leaves no Zone.
    return nil if spell['aimed']
    return nil if spell['slay'] || area['zone'] == false
    map_id = Atlas.state.active_map_id
    return nil unless map_id
    caster = payload['caster'] || {}
    source_id = "encounter:zone:#{spell['name']}:#{caster['id']}"
    # Cast again while the first still stands: a Zone of its own, with its own end.
    nth = 1
    nth += 1 while Conditions.store.zone_effect(source_id: nth == 1 ? source_id : "#{source_id}##{nth}")
    source_id = "#{source_id}##{nth}" if nth > 1
    placement = payload['placement']
    anchor =
      if placement && placement['x'] && placement['y']
        { 'type' => 'point', 'x' => placement['x'].to_i, 'y' => placement['y'].to_i }
      else
        # Aimed at a creature, an `alt_target` Spell's Area goes down only when
        # it is centered on that creature (Silence); Grease just coats it.
        v = spell_variant_definition(spell['name'], spell['tier']) || {}
        return nil if !alt_aims(v).empty? && area['anchor'].to_s != 'target'
        # An Area on its caster follows the caster, whoever rolls against it.
        target = area['anchor'].to_s == 'caster' ? caster : Array(payload['targets']).first
        return nil unless target
        combatant = encounter_state.combatant(target['id'].to_i) or return nil
        { 'type' => 'target', 'creature_id' => combatant[:creature_id] }
      end
    cacc  = (Creatures.lookup(combatant_for_id_creature(caster['id'])) rescue nil)
    rank  = [(Proficiencies.effective_ranks(spell['cast_skill'], cacc) rescue 0).to_i, spell['min_rank'].to_i].max
    # Resolve a per-rank Area `size` Formula to a concrete square count
    # before the footprint reaches Atlas (which requires an integer size).
    size  = (Abilities.resolver.resolve_area_size(area['size'], rank: rank) rescue nil) || area['size']
    zone_id = Atlas.state.place_zone(map_id: map_id, source_id: source_id,
                                     shape: area['shape'], size: size,
                                     anchor: anchor, texture: area['texture'])
    return nil unless zone_id.is_a?(Integer)
    rounds = duration_in_rounds(spell['duration'], rank)
    ends   = rounds && encounter_state.current_round ? encounter_state.current_round + rounds : nil
    Conditions.store.create_zone_effect(
      source_id: source_id, atlas_zone_id: zone_id, ends_on_round: ends,
      triggers: { on_create: area['on_create'], on_enter: area['on_enter'],
                  on_start_of_turn: area['on_start_of_turn'], on_end_of_turn: area['on_end_of_turn'] },
      metadata: { 'caster_id' => caster['id'], 'linger' => lingering_damage(spell, cacc),
                  'afflict' => zone_affliction(payload, cacc),
                  'save' => zone_save(spell, caster['id'], cacc, rank),
                  'suppress' => area['suppress'] }.compact
    )
    { source_id: source_id, atlas_zone_id: zone_id, map_id: map_id,
      shape: area['shape'], size: size, ends_on_round: ends }
  end

  # What the Saves this Zone asks later need of its cast (encounter_design.md → Area Saves).
  def zone_save(spell, caster_id, caster_acc, rank)
    return nil unless Encounter::AreaSaves::TRIGGERS.any? { |t| spell['area'][t] }
    variant = spell_variant_definition(spell['name'], spell['tier']) || {}
    { 'spell' => (variant['name'] || spell['name']).to_s, 'rank' => rank, 'duration' => spell['duration'],
      'source' => (spell['source'] || "encounter:cast:#{spell['name']}@#{caster_id}").to_s,
      'caster_tier' => (caster_acc&.tier rescue 0).to_i, 'descriptors' => save_descriptors(variant) }
  end

  # What an Area that lingers deals each creature that starts its turn in it
  # (abilities_design.md → Area → `linger`): the default Spell damage on no
  # Successes, with the Area's own mod. Fixed at the cast.
  def lingering_damage(spell, caster_acc)
    mod = spell.dig('area', 'linger') or return nil
    variant = (spell_variant_definition(spell['name'], spell['tier']) rescue nil) || {}
    stat = (caster_acc&.attribute_value((spell['casting_attribute'] || Proficiencies.attribute_for(spell['cast_skill']) || 'cha').to_sym) rescue 0).to_i
    { 'spell'       => (variant['name'] || spell['name']).to_s,
      'amount'      => Encounter::Cast.default_spell_damage(casting_stat: stat, bonus: spell['cast_bonus'], damage_mod: mod),
      'damage_type' => (spell.dig('area', 'damage_type') || spell['damage_type'] || Array(variant['damage_type']).compact.first || 'force').to_s,
      'caster_tier' => (caster_acc&.tier rescue 0).to_i,
      'spares'      => (caster_acc&.id if spell.dig('area', 'spares_caster')),
      'double'      => spell.dig('area', 'double') }.compact
  end

  # What an Area that afflicts gives each creature that starts its turn in it
  # (encounter_design.md → Afflicting Areas): its potency, and for each
  # creature the cast caught, the Successes its first dose adds.
  def zone_affliction(payload, caster_acc)
    spell = payload['spell']
    af = spell['affliction'] or return nil
    successes = Encounter::Cast.affliction_successes(payload.dig('caster', 'successes'))
    nets = Array(payload['targets']).to_h { |t| [t['id'].to_s, successes] }
    { 'spell' => (spell_variant_name(spell['name'], spell['tier']) || spell['name']).to_s, 'name' => af['name'],
      'potency' => af['potency'], 'caster_tier' => (caster_acc&.tier rescue 0).to_i, 'nets' => nets }
  end

  # The Creature ID behind a Combatant ID (for caster lookups).
  def combatant_for_id_creature(combatant_id)
    c = encounter_state.combatant(combatant_id.to_i)
    c && c[:creature_id]
  end

  def duration_in_rounds(duration, rank)
    Encounter::Duration.rounds(duration, { 'rank' => rank.to_i })
  end

  # Channeling a held cast fires its channel, not the cast again
  # (encounter_design.md → Channel a held Spell): an upkeep touches nobody;
  # a check channel (Heal) only reduces the bleeding of the creatures the
  # cast acted on, whoever the page names.
  # abilities_design.md → Channel Block, `linger`: what a kept-up channel
  # deals the creatures its cast still has under a Condition, with no roll.
  def channel_linger!(payload)
    return unless payload['channel_id']
    spell = payload['spell']
    variant = spell_variant_definition(spell['name'], spell['tier']) || {}
    mod  = variant.dig('channel', 'linger') or return
    held = encounter_state.concentration_entry(payload.dig('caster', 'id').to_i, payload['channel_id'])
    acc  = (Creatures.lookup(combatant_for_id_creature(payload.dig('caster', 'id'))) rescue nil)
    stat = (acc&.attribute_value((Proficiencies.attribute_for(spell['cast_skill']) || :cha).to_sym) rescue 0).to_i
    hurt = { 'kind' => 'damage', 'damage_type' => Array(variant['damage_type']).compact.first.to_s, 'threshold' => 0,
             'amount' => Encounter::Cast.default_spell_damage(casting_stat: stat, bonus: spell['cast_bonus'], damage_mod: mod) }
    names = Array(variant['save']).flat_map { |s| Array(s['fail']) }.map(&:to_s)
    under = Array(held_cast_present_targets(held)).select do |id|
      state = Conditions.store.instance_for(combatant_for_id_creature(id)).state
      (state.named_effect_mechanics + state.effects).any? do |e|
        names.any? { |n| e[:source_id].to_s.start_with?("#{held[:source]}:#{n}:") }
      end
    end
    payload['targets'] = under.map { |id| { 'id' => id, 'effects' => [hurt] } }
  end

  def apply_channel_shape!(payload, kind, held = nil)
    spell = payload['spell']
    case kind
    when :upkeep
      payload['targets'] = []
      %w[attack_roll burst default_damage area].each { |k| spell.delete(k) }
    when :check
      own = held_cast_present_targets(held)
      payload['targets'] = own.map { |id| { 'id' => id } } unless own.nil?
      %w[attack_roll burst default_damage area].each { |k| spell.delete(k) }
      Array(payload['targets']).each do |t|
        t['effects'] = []
        %w[save fail_conditions success_conditions fumble_conditions].each { |k| t.delete(k) }
      end
    end
  end

  def expire_caster_zones!(combatant_id)
    round = encounter_state.current_round or return []
    removed = Conditions.store.expire_zone_effects_for(combatant_id, round)
    # A Zone a Round past its end: its caster took no turn to end it (dead, or gone).
    removed += Conditions.store.clear_expired_zone_effects(round - 1)
    removed.each { |z| Atlas.state.remove_zone(z[:atlas_zone_id]) if z[:atlas_zone_id] }
    removed.map { |z| z[:source_id] }
  end

  def begin_turn_side_effects!(combatant_id)
    expire_caster_zones!(combatant_id)
    Conditions.store.persist!
  end

  # The DM starts the Acting Combatant's turn, or ends the one that waits on
  # its end of turn saves. False when there is none to start.
  def start_turn!
    id = encounter_state.acting_combatant_id
    return finish_turn! if id && encounter_state.turn_ending?(id)
    return false unless id && !encounter_state.turn_started?(id)
    roll_due_saves_of!(id)
    encounter_state.start_turn(id)
    begin_turn_side_effects!(id)
    true
  end

  # Automate Turn (encounter_design.md → Automate Turn): a turn nobody has
  # started starts by itself and ends at once. False when there is none.
  def automate_turn!
    id = encounter_state.acting_combatant_id
    return false unless id && !encounter_state.turn_under_way?(id)
    finish_turn!
  end

  def finish_turn!
    end_turn!
    action_flows.clear_table!
    true
  end

  # End Turn: a turn that owes end of turn saves waits for them to be rolled
  # (encounter_design.md → Saves at the end of a turn); any other ends at once.
  def request_end_turn!
    id = encounter_state.acting_combatant_id
    end_turn! unless id && encounter_state.hold_turn_end(id)
    action_flows.clear_table!
  end

  # A turn ended before it was started is started first (Encounter::State#advance_turn).
  # Its end of turn saves land first, the ones nobody rolled being rolled here.
  def end_turn!
    id = encounter_state.acting_combatant_id
    start_turn! if id && !encounter_state.turn_started?(id)
    encounter_state.hold_turn_end(id) if id
    roll_due_saves_of!(id) if id && encounter_state.turn_ending?(id)
    new_id = encounter_state.advance_turn
    auto_start_turn!
    Conditions.store.persist!
    new_id
  end

  # A turn with no Affliction save or Free Save due starts by itself: Start Turn is only
  # for a turn whose saves are rolled first (author, 2026-12-18).
  def auto_start_turn!
    es = encounter_state
    return false unless es.combat_active?
    c = es.combatant(es.acting_combatant_id) or return false
    return false if es.turn_started?(c[:id]) || turn_saves_due(c).any?
    start_turn!
  end

  def grant_defend_reaction!(payload)
    spell = payload['spell'] || {}
    v = resolve_named_spell(spell['name'])
    spec = spell_defends_spec(v) or return
    caster = payload['caster'] || {}
    ally = Array(payload['targets']).first or return
    # The block rolls up to the caster's Dice Cap in the casting skill; each die
    # spends one Reservoir die (Shield of Faith) or one Combat Pool die (Shield).
    skill = (spell['cast_skill'] || Encounter::Cast::DEFAULT_CAST_SKILL).to_s
    cacc  = (Creatures.lookup(combatant_for_id_creature(caster['id'])) rescue nil)
    cap   = (roll_inputs_for(cacc, skill)[:dice_cap].to_i rescue 0)
    # Replace any prior shield from the same caster+spell on a new cast.
    encounter_state.revoke_action { |g| g[:source] == spell['name'].to_s && g[:combatant_id] == caster['id'] }
    encounter_state.grant_action({ combatant_id: caster['id'], name: spell['name'], source: spell['name'],
                                   spell_name: spell['name'], defends: ally['id'],
                                   cast_skill: skill, dice_cap: cap,
                                   dice_source: spec[:block_dice],
                                   shield_bonus: v['shield_bonus'].to_i })
    # Show the protected ally a visible "shielded" condition (the caster still
    # controls the block). Refreshed each cast.
    apply_shielded_condition(ally['id'], spell['name'].to_s)
  end

  def consume_cast_item!(payload)
    item  = payload['item'] or return nil
    owner = item['owner_id']
    ref   = item['ref']
    return nil if owner.nil? || ref.nil?
    inst = Equipment.instance
    name = item['display'] || item['item_type']
    inst.remove_item(owner, ref.to_i, quantity: 1)
    inst.cleanup(owner)
    caster = payload.dig('caster', 'id')
    (encounter_state.label_held_cast(caster.to_i, payload['spell_name'], name) rescue nil) if caster && name
    name
  end

  # Mark the shielded Combatant with the `shielded` named effect for display.
  def apply_shielded_condition(combatant_id, source_name)
    c = encounter_state.combatant(combatant_id.to_i) or return
    inst = Conditions.store.instance_for(c[:creature_id])
    inst.apply_named_effect('shielded', source_id: "shield:#{source_name}") if inst.respond_to?(:apply_named_effect)
  rescue StandardError
    nil
  end

  # Drop the `shielded` marker from whichever Combatant a protective Spell
  # currently guards (its granted defend-action's ally).
  def clear_shielded_condition!(caster_id, spell_name)
    prior = encounter_state.granted_actions.find { |g| g[:source].to_s == spell_name.to_s && g[:combatant_id] == caster_id }
    return unless prior && (old_ally = encounter_state.combatant(prior[:defends]))
    inst = (Conditions.store.instance_for(old_ally[:creature_id]) rescue nil)
    inst.remove_effects_by_prefix("shield:#{spell_name}") if inst.respond_to?(:remove_effects_by_prefix)
  end

  # Retarget a protective Spell (Shield of Faith): move the `shielded` marker to
  # the new ally and rebuild the caster's granted defend-action so the block now
  # guards them. The block's Dice Cap tracks the caster's casting Skill, as at
  # cast time (grant_defend_reaction!).
  def retarget_defend_action!(caster_id, spell_name, ally_id)
    v = resolve_named_spell(spell_name)
    spec = spell_defends_spec(v) or return
    caster = encounter_state.combatant(caster_id) or return
    # Preserve the block's parameters as first cast. Read them from the existing
    # grant (a Standard Spiritual Shield conjures no concentration entry, so the grant is
    # the only record); fall back to the concentration entry / recomputing them.
    prior  = encounter_state.granted_actions.find { |g| g[:source].to_s == spell_name.to_s && g[:combatant_id] == caster_id }
    entry  = Array(caster[:concentration]).find { |e| e[:spell_name].to_s == spell_name.to_s }
    skill  = ((prior && prior[:cast_skill]) || (entry && entry[:cast_skill]) || Encounter::Cast::DEFAULT_CAST_SKILL).to_s
    cacc   = (Creatures.lookup(caster[:creature_id]) rescue nil)
    cap    = (prior && prior[:dice_cap]) || (roll_inputs_for(cacc, skill)[:dice_cap].to_i rescue 0)
    bonus  = (prior && prior[:shield_bonus]) || v['shield_bonus'].to_i
    clear_shielded_condition!(caster_id, spell_name)
    encounter_state.revoke_action { |g| g[:source].to_s == spell_name.to_s && g[:combatant_id] == caster_id }
    encounter_state.grant_action({ combatant_id: caster_id, name: spell_name, source: spell_name,
                                   spell_name: spell_name, defends: ally_id, cast_skill: skill,
                                   dice_cap: cap.to_i, dice_source: spec[:block_dice],
                                   shield_bonus: bonus.to_i })
    apply_shielded_condition(ally_id, spell_name)
    Conditions.store.persist!
  end

  # Tear down a protective Spell's defend-action + shielded marker when the
  # Spell is ended.
  def retarget_end_defend_action!(caster_id, spell_name)
    clear_shielded_condition!(caster_id, spell_name)
    encounter_state.revoke_action { |g| g[:source].to_s == spell_name.to_s && g[:combatant_id] == caster_id }
    Conditions.store.persist!
  rescue StandardError
    nil
  end

  # A Save outcome as named-Effect entries for resolve_cast_payload: one per
  # Effect Name it lists (a single name or a list — abilities_design.md →
  # Flavored conditions). `"0"`, `halved`, `full` and damage Formulas name no
  # Condition and give none.
  # `own` holds the durations of Conditions that have one of their own (Save Spec → `condition_durations`).
  def condition_effects(outcome, duration, own = nil)
    known = Conditions.store.catalog
    names = Array(outcome).map(&:to_s)
    names.select { |n| known.effect_name?(n) }.map do |n|
      # A fire burns until it is put out, not for the Spell's duration.
      { 'kind' => 'effect', 'name' => n, 'duration' => ((own || {})[n] || duration unless n == 'burning') }.compact
    end
  rescue StandardError
    []
  end

  def cast_effects_from_consumption(effects)
    Array(effects).flat_map do |raw|
      e = (raw.transform_keys(&:to_s) rescue raw)
      if e.key?('damage')
        d = (e['damage'] || {}).transform_keys(&:to_s)
        [{ 'kind' => 'damage', 'amount' => d['amount'].to_i,
           'damage_type' => (d['type'] || 'physical'), 'threshold' => 0 }]
      elsif e.key?('temp_hp')
        [{ 'kind' => 'temp_hp', 'amount' => e['temp_hp'].to_i }]
      elsif e.key?('mana')
        [{ 'kind' => 'mana', 'amount' => e['mana'].to_i }]
      elsif %w[minor_damage moderate_damage major_damage].any? { |k| e.key?(k) }
        sev = { 'minor' => e['minor_damage'].to_i, 'moderate' => e['moderate_damage'].to_i,
                'major' => e['major_damage'].to_i }
        if sev.values.all? { |v| v <= 0 }
          heal = sev.each_with_object({}) { |(k, v), h| h[k] = -v if v.negative? }
          [{ 'kind' => 'heal', 'severity_map' => heal }]
        else
          [{ 'kind' => 'damage', 'amount' => sev.values.select(&:positive?).sum,
             'damage_type' => 'physical', 'threshold' => 0 }]
        end
      else
        []
      end
    end
  end

end
