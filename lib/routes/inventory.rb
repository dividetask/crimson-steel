# Creature inventory management — the Inventory stub under a Character
# Sheet (docs/common/ui/equipment_inventory_stub.md).
#
# The stub is keyed to the Creature shown on the Character Sheets page and
# only appears for a real Creature (PC / NPC / spawned instance) — never
# for an enemy_template stat block. Three sections:
#   Equipped  — equipped Stacks; Unequip each.
#   Inventory — unequipped Stacks; Equip (if equippable) or Discard to the
#               Sell Pile.
#   Sell Pile — the shared Party Inventory (unclaimed items); Claim to the
#               shown Creature, or Equip (claim one + equip).
#
# Each action is a form POST that mutates through the Equipment domain and
# redirects back to the sheet. The Android app posts to the same endpoints
# for a player (lib/routes/devices.rb → PLAYER_PATHS); a player's device
# changes only the gear of a Character it plays.
# Endpoints (DM + Player):
#   POST /inventory/equip        — equip an unequipped Stack
#   POST /inventory/unequip      — unequip an equipped Stack
#   POST /inventory/discard      — move qty from the Creature to the Party
#   POST /inventory/claim        — move qty from the Party to the Creature
#   POST /inventory/claim_equip  — move one from the Party and equip it

helpers do
  # A template (an enemy_template stat block) — never a concrete character.
  # The enemy_template tag is the template marker, but group is authoritative:
  # a promoted NPC keeps group 'npc' even if a stray enemy_template tag lingers
  # from before promotion, and is not a template.
  def creature_template?(rec)
    return false if %w[npc pc].include?(rec[:group].to_s)
    Array(rec[:tags]).include?('enemy_template')
  end

  # A Creature whose inventory may be managed: it exists and is not a
  # template stat block (templates are shared and have no real inventory).
  def manageable_creature?(id)
    a = Creatures.lookup(id) rescue nil
    !!(a && !creature_template?(a.record))
  end

  # A player's device plays its assigned Character; a Shared tablet, every
  # Player Character no device is assigned to.
  def plays_creature?(id)
    mine = shared_device? ? shared_character_ids : [assigned_character_id]
    mine.compact.map(&:to_s).include?(id.to_s)
  end

  # The spawn-time Roll Tables declared on a template, for the roll-tables
  # stub shown above the sheet. Returns nil for anything that is not a
  # template — a Player, an NPC, or a spawned instance — even if it retains
  # vestigial table fields (e.g. equipment_table kept on a spawn for loadout
  # rolls). Each table is the record's own normalized shape; the equipment
  # loadout is expanded into readable rows.
  def roll_tables_data(id)
    rec = (Creatures.lookup(id).record rescue nil) or return nil
    return nil unless creature_template?(rec)
    data = {}
    data[:equipment]        = equipment_loadout_summary(rec[:equipment_table]) if rec[:equipment_table]
    if rec[:spell_loadout]
      data[:spells] = Creatures::SpellLoadouts.summary(rec[:spell_loadout]).merge(id: rec[:spell_loadout])
    end
    data[:race]             = rec[:race_table]   unless Array(rec[:race_table]).empty?
    data[:classes]          = rec[:class_table]  unless Array(rec[:class_table]).empty?
    data[:skills]           = Array(rec[:skill_table])
    data.delete(:skills) if data[:skills].empty?
    data[:tier_advancement] = rec[:tier_advancement_table] if rec[:tier_advancement_table]
    data.empty? ? nil : data
  end

  # Flatten an Equipment Loot Table into displayable rows: each row lists
  # the item(s) it can grant, with per-option chances, the gating `when`,
  # and whether the result is equipped. Option lists referenced by name
  # are resolved. Returns { id:, rows: [...] }, or nil for an unknown id.
  def equipment_loadout_summary(table_id)
    lt    = (Equipment::LootTables.shared rescue nil) or return { id: table_id, rows: [] }
    table = lt.table(table_id) or return { id: table_id, rows: [] }
    rows = Array(table['rolls']).map do |row|
      opts = row['options']
      items =
        if opts.is_a?(String)
          Array(lt.option_list(opts)).map { |o| { name: o.dig('item', 'item'), chance: o['chance'] } }
        elsif opts.is_a?(Array)
          opts.map { |o| { name: o.dig('item', 'item'), chance: o['chance'] } }
        elsif row['item']
          [{ name: row.dig('item', 'item'), qty: row.dig('item', 'quantity') }]
        else
          []
        end
      { equipped: row['equipped'], when: row['when'], chance: row['chance'],
        items: items.reject { |i| i[:name].to_s.empty? } }
    end
    { id: table_id, rows: rows }
  end

  # Equippable: every Weapon and Armor, plus an Item only when it
  # declares an equipment Slot. Items without a Slot (Rations, Bedroll,
  # Whetstone) are carried but not worn/wielded; Consumables, Ammunition,
  # Currency, and Gems are never equippable.
  def item_equippable?(item_type, catalog = Equipment.catalog)
    defn = catalog.definition_of(item_type) || {}
    case catalog.category_of(item_type)
    when 'Weapon', 'Armor' then true
    # Ritual books and other inscribable books are carried for their
    # inscribed Ritual list, not worn — never equippable.
    when 'Item'            then !defn['inscribable'] && !defn['slot'].to_s.empty?
    else false
    end
  end

  # The inscribed Ritual names for a Stack (an inscribable book), resolved
  # to display names, or nil for a non-book Stack. Empty list = an empty
  # book. Used to render the "(N rituals)" count and the click-to-open
  # list in the inventory stub.
  def inscribed_ritual_names(stack, catalog = Equipment.catalog)
    defn = catalog.definition_of(stack.item_type) || {}
    return nil unless defn['inscribable']
    Array(stack.inscribed_spells).map { |key| ritual_display_name(key) }
  end

  # A spell key (often snake_case) resolved to its catalog display name,
  # falling back to a Title-cased form, then the raw key.
  def ritual_display_name(key)
    title = key.to_s.split(/[_\s]+/).map(&:capitalize).join(' ')
    entry = (Abilities.catalog.ability(title) || Abilities.catalog.ability(key.to_s) rescue nil)
    entry ? title : (title.empty? ? key.to_s : title)
  rescue StandardError
    key.to_s
  end

  # Build the three sections the inventory stub renders for one Creature.
  # Each row carries the Stack's index in its owner Inventory (the ref the
  # action forms submit) plus display fields.
  def inventory_stub_data(creature_id)
    cat   = Equipment.catalog
    inst  = Equipment.instance
    owner = "creature:#{creature_id}"

    mine = inst.get_inventory(owner)
    # What an Equip would have to unequip first (EquipRules, T-07).
    block = lambda do |row, s, skip|
      next row unless row[:equippable] && !row[:equipped]
      b = EquipRules.blockers(mine, s, cat, skip: skip)
      b ? row.merge(equip_block: b) : row
    end
    creature_rows = mine.each_with_index.map do |s, i|
      block.call(inventory_row(s, i, cat), s, i)
    end
    party_rows = inst.get_inventory('party').each_with_index.map do |s, i|
      block.call(inventory_row(s, i, cat), s, nil)
    end

    # Only equippable items belong in the Equipped section. A stored
    # `equipped: true` on a non-equippable Stack (e.g. a Ritual book left
    # over in a persisted data file) is shown as carried, not equipped.
    shown_equipped = ->(r) { r[:equipped] && r[:equippable] }

    {
      creature_id: creature_id,
      equipped:    creature_rows.select { |r| shown_equipped.call(r) },
      inventory:   creature_rows.reject { |r| shown_equipped.call(r) },
      sell:        party_rows
    }
  end

  # The indexes an Equip may unequip first (form field `unequip`, "1,3"),
  # kept to the blockers EquipRules names.
  def equip_choice(blk, raw)
    chosen = raw.to_s.split(',').map { |x| Integer(x, exception: false) }.compact & blk[:unequip]
    blk[:choose] ? chosen.first(1) : chosen
  end

  def equip_choice_ok?(blk, raw)
    chosen = equip_choice(blk, raw)
    blk[:choose] ? chosen.any? : (blk[:unequip] - chosen).empty?
  end

  # Equip +stack+ (at +idx+ of +inv+, or nil for one just moved in), after
  # unequipping the blockers the player agreed to. Returns nil when equipped,
  # or the EquipRules blockers when refused (troubleshooting T-07).
  def equip_with_rules(owner, inv, stack, idx, raw_unequip)
    inst = Equipment.instance
    if (why = inst.beyond_tier(owner, stack))
      return { message: "It does not work for you: #{why}.", unequip: [], choose: false }
    end
    blk = EquipRules.blockers(inv, stack, Equipment.catalog, skip: idx)
    if blk
      return blk unless equip_choice_ok?(blk, raw_unequip)
      equip_choice(blk, raw_unequip).map { |i| inv[i] }.each { |s| inst.unequip_stack(owner, s) }
    end
    inst.equip_stack(owner, stack)
    nil
  end

  def inventory_row(stack, index, catalog = Equipment.catalog)
    {
      index:      index,
      name:       (CreatureSheet.item_display_name(stack, catalog) rescue Equipment::DisplayName.call(stack, catalog)),
      icon:       stack_icon_web_path(stack),
      category:   catalog.category_of(stack.item_type),
      quantity:   stack.quantity,
      equipped:   stack.equipped,
      equippable: item_equippable?(stack.item_type, catalog),
      rituals:    inscribed_ritual_names(stack, catalog),
      wand:       (Wands.view(stack, catalog).merge(text: Wands.text(stack, catalog), tier: stack.tier.to_i,
                                                     price: Equipment::Pricing.unit_price(stack, catalog)) if Wands.wand?(stack, catalog)),
      durability: Equipment::Details.durability(stack, catalog)
    }
  end

  # Who may have made a Wand: the Player Characters and the Creature shown.
  def wand_crafters(creature_id)
    ids = Creatures.player_controlled.map { |c| c[:id].to_s } | [creature_id.to_s]
    ids.filter_map { |id| (Creatures.lookup(id) rescue nil) }.map { |a| { id: a.id, name: a.name, tier: a.tier.to_i } }
  end

  # The crafter's check (equipment_design.md → Wand charges): every die of the
  # Skill they are best at for the Wand's Spell, the Wand's own inherent bonus
  # against them.
  def wand_check_roll(crafter, stack)
    sp    = Wands.spell(stack)
    skill = best_item_skill(crafter, spell_variant_definition(sp[:name], sp[:tier]))
    ri    = roll_inputs_for(crafter, skill)
    table = Creatures::Config.tier_minimum_inherent_bonus
    bpl   = [ri[:competency_modifier], *Array(ri[:skill_modifiers])].compact.map { |t, v| [t.to_s, v.to_i] }
    bpl  += [['Inherent', table[crafter.tier.to_i].to_i], ['Inherent', -table[stack.tier.to_i].to_i]]
    tn    = DiceResolution.compute_target_number(bpl)
    { skill: skill, dice_count: ri[:dice_cap].to_i, tn: tn[:tn], starting_value: tn[:starting_value], bonus_penalty_list: bpl }
  end

  # Redirect target after an inventory mutation: back to the acting
  # Creature's sheet, preserving the detail mode.
  def inventory_redirect(creature_id, detail)
    d = detail == 'full' ? 'full' : 'minimal'
    "/character-sheets?creature_id=#{creature_id}&detail=#{d}"
  end

  # Parsed, clamped move quantity for discard / claim. Defaults to the
  # whole stack when absent; clamped to [1, available].
  def inventory_quantity(param, available)
    n = (Integer(param) rescue available)
    n = available if n > available
    n < 1 ? 1 : n
  end

  # Like inventory_quantity but does NOT clamp to what is available: the loot
  # pile's Give lets the DM hand out more than the pile holds. Defaults to the
  # available amount when the field is blank/invalid; minimum 1.
  def loot_give_quantity(param, available)
    n = (Integer(param) rescue available)
    n < 1 ? 1 : n
  end
end

before %r{/inventory/(?:equip|unequip|discard|claim|claim_equip)} do
  halt 403, 'Not your Character.' unless dm? || plays_creature?(params[:creature_id])
end

post '/inventory/equip' do
  cid = params[:creature_id].to_s
  if manageable_creature?(cid)
    inst  = Equipment.instance
    owner = "creature:#{cid}"
    stack = inst.get_inventory(owner)[params[:index].to_i]
    # The Equipment domain treats any Item as equippable; this stub
    # additionally requires an Item to declare a Slot (Rations / Bedroll /
    # Whetstone have none and stay carried).
    if stack && item_equippable?(stack.item_type)
      refused = equip_with_rules(owner, inst.get_inventory(owner), stack, params[:index].to_i, params[:unequip])
      halt 409, refused[:message] if refused && params[:reply] == 'json'
    end
  end
  redirect inventory_redirect(cid, params[:detail])
end

post '/inventory/unequip' do
  cid = params[:creature_id].to_s
  if manageable_creature?(cid)
    Equipment.instance.unequip_stack("creature:#{cid}", params[:index].to_i)
  end
  redirect inventory_redirect(cid, params[:detail])
end

post '/inventory/discard' do
  cid = params[:creature_id].to_s
  if manageable_creature?(cid)
    inst  = Equipment.instance
    owner = "creature:#{cid}"
    idx   = params[:index].to_i
    stack = inst.get_inventory(owner)[idx]
    # A Tattoo is part of its bearer: never discarded.
    if stack && Equipment.catalog.category_of(stack.item_type) != 'Tattoo'
      qty = inventory_quantity(params[:quantity], stack.quantity)
      inst.transfer_stack(owner, 'party', idx, quantity: qty)
      inst.cleanup(owner)
    end
  end
  redirect inventory_redirect(cid, params[:detail])
end

post '/inventory/claim' do
  cid = params[:creature_id].to_s
  if manageable_creature?(cid)
    inst  = Equipment.instance
    idx   = params[:index].to_i
    stack = inst.get_inventory('party')[idx]
    if stack
      qty = inventory_quantity(params[:quantity], stack.quantity)
      inst.transfer_stack('party', "creature:#{cid}", idx, quantity: qty)
      inst.cleanup('party')
    end
  end
  redirect inventory_redirect(cid, params[:detail])
end

# Durability an Armor or Shield has lost, by hand: a Sunder, a repair. DM-only.
post '/inventory/durability' do
  halt 403 unless dm?
  cid = params[:creature_id].to_s
  if manageable_creature?(cid) && (lost = Integer(params[:lost].to_s, exception: false))
    Equipment.instance.set_durability_damage("creature:#{cid}", params[:index].to_i, lost)
  end
  redirect inventory_redirect(cid, params[:detail])
end

# Permanently remove qty from the Sell Pile (the shared Party Inventory) —
# the destructive counterpart to Claim. A Discard drops an item here; Delete
# throws it away for good. DM-only, so a player can't destroy shared party
# gear.
post '/inventory/sell_delete' do
  if dm?
    inst  = Equipment.instance
    idx   = params[:index].to_i
    stack = inst.get_inventory('party')[idx]
    if stack
      qty = inventory_quantity(params[:quantity], stack.quantity)
      inst.remove_item('party', idx, quantity: qty)
      inst.cleanup('party')
    end
  end
  redirect inventory_redirect(params[:creature_id].to_s, params[:detail])
end

# Claim a single copy from the Sell Pile and equip it on the Creature.
post '/inventory/claim_equip' do
  cid = params[:creature_id].to_s
  if manageable_creature?(cid)
    inst  = Equipment.instance
    owner = "creature:#{cid}"
    idx   = params[:index].to_i
    stack = inst.get_inventory('party')[idx]
    if stack && item_equippable?(stack.item_type)
      blk = EquipRules.blockers(inst.get_inventory(owner), stack, Equipment.catalog)
      if (why = inst.beyond_tier(owner, stack))
        halt 409, "It does not work for you: #{why}." if params[:reply] == 'json'
      elsif blk && !equip_choice_ok?(blk, params[:unequip])
        halt 409, blk[:message] if params[:reply] == 'json'
      else
        dest = inst.transfer_stack('party', owner, idx, quantity: 1)
        inst.cleanup('party')
        unless Equipment.error?(dest)
          refused = equip_with_rules(owner, inst.get_inventory(owner), dest, nil, params[:unequip])
          halt 409, refused[:message] if refused && params[:reply] == 'json'
        end
      end
    end
  end
  redirect inventory_redirect(cid, params[:detail])
end

# The DM sets a Wand's charges and maximum by hand.
post '/inventory/wand' do
  require_dm!
  cid = params[:creature_id].to_s
  max = Integer(params[:max].to_s, 10, exception: false)
  now = Integer(params[:charges].to_s, 10, exception: false)
  halt 422, 'Charges are whole numbers of 0 or more.' unless max && now && max.positive? && !now.negative?
  Wands.set!("creature:#{cid}", params[:index].to_i, max: max, charges: now) if manageable_creature?(cid)
  redirect inventory_redirect(cid, params[:detail])
end

# Roll the crafter's check, which sets the Wand's maximum; the Wand is made full.
post '/inventory/wand_check' do
  require_dm!
  cid   = params[:creature_id].to_s
  owner = "creature:#{cid}"
  stack = Equipment.instance.get_inventory(owner)[params[:index].to_i]
  crafter = (Creatures.lookup(params[:crafter_id]) rescue nil) or halt 422, 'Choose who made it.'
  halt 404, 'No such wand.' unless stack && Wands.wand?(stack)
  halt 422, "#{crafter.name} cannot make a wand above their own Tier." if crafter.tier.to_i < stack.tier.to_i
  roll = wand_check_roll(crafter, stack)
  dice = Array.new(roll[:dice_count]) { TestDice.rng('wand check').rand(1..ActionFlow.die_size) }
  dois = ActionFlow.dois(dice, roll[:tn], roll[:starting_value])
  Wands.set!(owner, params[:index].to_i, max: Wands.crafted_charges(stack, dois))
  RollLog.store.add('scene_id' => encounter_state.current_scene_id, 'creature_id' => crafter.id, 'creature_name' => crafter.name,
                    'roll_name' => "Craft #{CreatureSheet.item_display_name(stack, Equipment.catalog)} (#{roll[:skill].tr('_', ' ').capitalize})",
                    'tn' => roll[:tn], 'bonus_penalty_list' => roll[:bonus_penalty_list], 'dice_count' => roll[:dice_count],
                    'starting_value' => roll[:starting_value], 'dice' => dice, 'dois' => dois, 'at' => Time.now.to_i)
  redirect inventory_redirect(cid, params[:detail])
end
