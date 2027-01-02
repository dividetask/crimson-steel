# Equipment — Glossary

Defines the vocabulary used by `equipment_design.md` and `equipment_tests.md`. Equipment is the sole owner of inventory data — every other domain reads or mutates items through Equipment rather than touching the underlying storage. *(configurable)* values come from `equipment_config.yaml`. Field shapes, formulas, prefixes, and file paths belong in the design file; this glossary describes terms in domain language only.

## Core Concepts

**Item**: Anything that can exist in an Inventory.

**Item Type**: The catalog name of an Item, drawn from the Equipment configuration. Equipment treats the name as opaque text.

**Item Stack**: An Inventory entry recording a Quantity of one Item Type sharing every per-instance characteristic.

**Inventory**: The ordered list of Item Stacks belonging to one Owner.

**Owner**: An entity that holds an Inventory.

## Inventory Stack Fields

**Quantity**: How many of the Item Type are in the Stack.

**Stack Identity**: The characteristics that must all match for two Stacks to merge.

**Stack Merge**: Combining two matching-identity Stacks into one. Quantity is summed; identity is preserved.

**Hardness**: What an Armor or Shield takes off damage aimed at it, before its durability suffers.

**Durability**: How much damage an Armor or Shield can take before it is destroyed.

**Durability Damage**: How much Durability an Item has lost.

**Stored Spell**: The single spell currently held in an item.

**Inscribed Spells**: The ordered list of spell names written into a Ritual book.

**Restock Target**: The Quantity of a specific item that a Creature wants to restock whenever an opportunity to do so presents itself.

**Equipped**: Whether or not an item is currently being held or worn in such a way that it can be used.

## Item Definitions

**Item Category**: The top-level grouping of an Item Type.

**Slot**: The body location an Item or piece of Armor occupies.

**Material**: The material an item is primarily made from.

**Weapon Group**: A named set of weapons a Feat may choose (Axes, Heavy Blades). A weapon may belong to several. *(configurable: Weapon Groups)*

**Proficient**: Trained to use an Armor category or a weapon: listed by one of the Creature's Classes, or added by a Feat. Wearing Armor without it costs a Circumstance penalty; wielding a weapon without it, a Competency (Training) penalty. *(configurable: Non-Proficient Armor Penalty, Non-Proficient Weapon Penalty)*

**Weapon Tag**: A mundane structural attribute of a Weapon — distinct from a magical Weapon Property.

**Metal Armor**: Armor primarily made from metal Material.

**Base Price**: Price in Gold of one non-magical unit.

**Default Tier Surcharge**: The default additional cost of enchanting an Item to a specific Tier. *(configurable)*

**Tier Surcharge**: The actual additional cost of enchanting a specific Item to its Tier.

**Default Bonus Surcharge**: The default additional cost of adding an amount of Guidance bonus for a defined range of Checks to an item. *(configurable)*

**Magical Ammunition Divisor**: The divisor that scales a magical Ammunition Stack's magical cost down per unit. *(configurable)*

**Consumable Surcharge Divisor**: The divisor that scales a non-ammo Consumable's magical cost. *(configurable)*

**Innately Usable Price Multiplier**: The multiplier applied to any Item Type that anyone may activate without magical knowledge (notably potions and oils). *(configurable)*

**Unit Price**: The Gold cost of a single copy of a specific Item.

**Magical Property**: A named effect attachable to a Weapon or Armor.

**Property Subtype**: A variant of a Magical Property — for example the elemental kinds (Fire, Acid, Electricity, Cold) of an Elemental Property.

**Enchantment**: A weapon's one typed Property (`flavor:`). Its +X extra dice become flavored, and its bonus damage converts to the enchantment's type. See equipment_design.md → *Enhancement and Enchantment*.

**Generated Display Name**: The Item name composed from the Tier prefix, Property affixes, and Item Type when no Name Override is set. The Tier prefix is omitted at Tier 0 and for any Item Category listed under Tier Hidden For.

**Tier Prefix Format**: The pattern used to render the Tier prefix in a Generated Display Name. *(configurable)*

**Tier Hidden For**: The Item Categories that suppress the Tier prefix in their Generated Display Names. *(configurable)*

**Default Property Position**: Whether a Property word defaults to prefix or suffix when its Display block does not declare a position. *(configurable)*

**Guidance Bonus**: A flat numeric bonus a Guidance Item grants to a specific Attribute. Posted as an Active Effect of Bonus Type `Guidance` (the canonical name from the Bonus Types List in `abilities/abilities_config.yaml`). The Bonus value is primary; the Item's Tier is secondary, since multiple Bonus values may map to the same Tier.

**Guidance Attribute**: The Attribute a Guidance Item's Bonus targets. Equipment passes the Attribute name through opaquely.

## Currency and Gems

**Currency**: An Item Type with a fixed Value in Gold. Currency Stacks merge by Item Type alone and admit fractional Quantities.

**Gem**: An Item Type whose individual Stacks carry their own Value in Gold and optional name. Gem Stacks merge only when both match.

**Value in Gold**: The Gold-equivalent value of one unit of a Currency or Gem.

**Total Wealth**: An Owner's combined Gold-equivalent buying power, summed across every Currency and Gem Stack.

**Debit Wealth**: Spending Gold to cover a cost. Coins are spent cheapest-first so that heavier denominations last longest; if insufficient, Gems are consumed cheapest-first, with any overpayment refunded as a Gold Stack. A Debit exceeding Total Wealth fails atomically.

## Loot Tables

**Loot Table**: A named, rollable definition of what Items a creature, chest, or Shop carries.

**Roll Row**: One entry in a Loot Table. A Row has one of four shapes: Guaranteed (always drops), Independent Chance (a single probability check), Weighted Choice (one of several options picked by cumulative-probability sample), or Gated Weighted Choice (a probability check followed by a Weighted Choice on success).

**Roll Variable**: A named, table-scoped value set by one Row and read by later Rows in the same table to gate themselves. Roll Variables live for one Loot Table Roll and never persist.

**Option List**: A named, reusable Weighted Choice list defined alongside Loot Tables. A Row may pull from an Option List by name; an Option List entry may recurse into another Option List.

**Dice Expression**: A small expression like `2d6 + 3` used for Loot Table quantities. Equipment's evaluator handles dice notation and integer arithmetic; it is unrelated to the Dice Resolution domain's success-counting dice.

**Loot Table Roll**: Applying a Loot Table to produce Item Stacks. Currencies appear as ordinary Stacks with a Dice Expression Quantity; there is no separate gold payload.

## Magical Item Generation

**Magical Item Constraint**: The configuration handed to the magical-item generator — an Item Category restriction, an allowed Tier list with optional weights, a weighted Property pool, and an optional weighted Item Type pool. At most one Property is applied to a generated Item, plus an optional Secondary Property and an optional chance of being Mana-Bound. A reserved name in the Property pool produces a tiered but propertyless result.

**Inline Magical Row**: A Roll Row whose payload is a Magical Item Constraint rather than a literal Item Type, resolved at roll time.

## Shops

**Shop**: An Owner that buys from and sells to the party. Two kinds: Specific and Generic.

**Specific Shop**: A named Shop with persistent Inventory and Wealth. Trades mutate Shop state between DM-initiated Refreshes.

**Shop Template**: The Loot Table reference a Specific Shop draws from on first stock and on every Refresh. (Generic Shops are not template-backed — see Generic Shop.)

**Refresh Specific Shop**: A DM-initiated refresh. Each existing Stack independently flips between removal and a reduced-Quantity carry-over; afterward the Shop Template is rolled and merged in.

**Generic Shop**: A reusable Shop with no persistent Inventory, stocked by a **population model** rather than a Loot Table. Visiting one with a given population materializes fresh stock — per-item Quantity scales with population (`qty_base + floor(qty_per_kpop * population / 1000)`), items below their `min_pop` are omitted, and the Shop's purchasing budget is `base_gold + floor(gold_per_sqrt_pop * sqrt(population))`. The stock lasts for one Game Day.

**Population**: The settlement size supplied to *Visit Generic Shop*. The load-bearing variable for Generic Shop stocking: it sets both how many of each item is carried and the Shop's buying budget.

**Active Generic Shop**: The transient stock generated by a Visit to a Generic Shop. Cleared by Advance Time.

**Game Day**: An integer counter Equipment maintains independently of Chronicle's Timestamp. Advance Time increments it and expires Active Generic Shops generated on earlier days.

**Shop Purchase**: A Shop refuses to buy when its Total Wealth would not cover the price. A Generic Shop's Wealth is its finite, population-scaled budget (held as a Gold Stack in its materialized stock). Partial purchases (fewer units than offered) are the caller's choice.

## Restock

**Restock Cost**: The Gold required to bring every Stack in an Inventory up to its Restock Target. Stacks without a Restock Target contribute zero.

**Restock Operation**: A manual, caller-initiated, atomic refill — the full Restock Cost is debited and every understocked Stack is brought to target, or nothing changes. Fails when Total Wealth is below Restock Cost.

## End-of-Combat Loot

**Ground Pile**: A loot pile sitting at a location in the world. A kind of Owner.

**Collect Combat Loot**: The end-of-Combat hand-off invoked by Combat. For each non-ally Combatant supplied, Equipment moves the Combatant's Inventory and Currency into a Ground Pile keyed by the Combat, optionally rolling the Combatant's death Loot Table for additional drops. Ally Combatants are skipped.

**Ally Flag**: A per-Combatant boolean supplied by Combat at end-of-Combat hand-off. Marks a Combatant as untouched by Collect Combat Loot.

**Loot Table Reference**: An optional Loot Table named on a Creature Reference that Collect Combat Loot rolls in addition to taking the Combatant's existing Inventory.

## Loot Archive

**Loot Archive**: The persistent record of every Ground Pile the party has formally encountered, who claimed what, and what remains on the floor.

**Archive Entry**: One record in the Loot Archive. Carries a reference to the corresponding Ground Pile, an optional label, an optional notes reference, a closed flag, and the snapshotted item records.

**Pickup**: A single transition of one Archive item record from unclaimed to a specific Owner. Records the claim and transfers the matching Stack out of the Ground Pile in the same step.

**Open Loot Archive**: Creating a new Archive Entry from an existing Ground Pile. The Ground Pile remains in place; the Archive coexists with it until Close.

**Close Loot Archive**: Finalizing an Archive Entry. The Entry is marked closed and the corresponding Ground Pile is removed.

## Item Detail Lookups

The Equipment domain exposes three detail-fetcher entry points so other domains can read everything about an Item from a single call.

**Get Item Details**: Returns the generic Item information: Category, Item Type definition, Tier, Properties, equipped status, Durability Damage, Display Name, Unit Price, Slot when applicable, Value in Gold for Currencies and Gems, and Guidance fields.

**Get Weapon Details**: Get Item Details extended with weapon-specific information: resolved damage formula, Damage Type list, effective Bleed and Threshold, Tags, and ammo type.

**Get Armor Details**: Get Item Details extended with armor-specific information: Damage Reduction, Material, base Hardness, Effective Hardness, Hit Points formula, Thickness, Resilience Increment, computed Resilience, and the Metal Armor flag.

## Item Consumption

**Item Consumption**: Invoking a spell held by a Potion, Oil, Scroll, Wand, or other spell-storing Item. Consume Item applies the spell's effects to the target's Conditions, imposes Magic Toxicity per Item-form rules (Potion and Oil only), and decrements the Stack's Quantity by one for Consumables.

**Consumable Saturation Base**: The per-Tier magic toxicity imposed by Potions and Oils, indexed by the Item's Tier. *(configurable)*

**Consumable Saturation Minimum**: The per-Tier minimum toxicity of Potions and Oils ([conditions_design.md](../conditions/conditions_design.md) → Magic toxicity). *(configurable)*

**Lower Tier Multiplier**: The multiplier applied to both Consumable Saturation Base and Consumable Saturation Minimum when the target Creature's Tier is strictly lower than the Item's Tier. *(configurable)*

**Saturation Gate**: The rule by which Cure and Mana-restore effects refuse to land when the target is at or above the Toxicity Threshold supplied by the caller. Ward effects bypass the gate.

**Innately Usable**: An Item Type classification marking the Item as usable without magical knowledge. Multiplies Unit Price by the Innately Usable Price Multiplier.

**Item-Only Spell**: A spell that can be invoked only through Item Consumption — never as a standalone Ability.

## Loot Economy

**Dormant**: An item whose magic does not work for its current bearer. It works as a mundane item of its type.

**Secondary Property**: A Property that may sit alongside a Weapon's or Armor's one primary Property. A Stack carries at most Max Secondary Properties of them. *(configurable)*

**Oathbound**: A Secondary Property. The item is sworn to one bearer and is Dormant for anyone else. Only its Oath Holder can swear it to someone new.

**Oath Holder**: The lord, company, or other authority that commissioned an Oathbound item and may re-swear it.

**Death Shatter**: A Secondary Property. When the bearer dies carrying the item, it is destroyed and deals force damage to the killer if within Death Shatter Range. *(configurable)*

**Mana-Bound**: An item sold at a fraction of the normal magical price that is magical only on Game Days its bearer pays the Mana Upkeep. *(configurable)*

**Mana Upkeep**: The Mana a Mana-Bound item's bearer spends each Game Day to keep it magical, set by the item's Tier. *(configurable)*

**Provenance Mark**: A sigil in an item's aura naming its rightful owner. Merchants always see it and refuse to buy the item. Returning it earns the Provenance Return Reward. *(configurable)*

**Semi-Sentient**: A weapon of Sentience Tier or higher. For a bearer it does not trust, its bonuses become penalties of the same size. *(configurable)*

**Charge Tattoo**: A Tattoo whose magic has a limited number of charges, each used as a Free Action. It fades when the last charge is spent.

**Wand Charge**: One cast's worth of Mana stored in a Wand: the Mana Cost of its Spell. The crafter's check sets how many a Wand holds. *(configurable)*

**Essence Shard**: A Tiered crafting component made of condensed magic. Made by Sunder Enchantment, Condense Essence, or the restricted Reap Essence.

**Lingering Essence Window**: How long after a death or a magic item's destruction its essence can still be drawn out: Reap Essence on a corpse, Sunder Enchantment on a remnant. *(configurable)*

**Remnant**: What is left of a destroyed magic Weapon or Armor. Useless except as a Sunder Enchantment target within the Lingering Essence Window.

**Salvage Ratio**: The share of an enchantment's value recovered as Essence Shards when it is sundered. *(configurable)*

**Restricted Spell**: A spell whose casting is a crime and stains the caster's aura.

## Equip-Time Wiring

**Equipment Source ID Namespace**: The reserved namespace into which Equipment writes Active Effects when posting equipped Items to Conditions. Equipment is the sole writer to this namespace.

**Stable Stack Key**: A deterministic identifier for an equipped Stack, derived from the Item Type and its Slot. Combined with the Owner to form the per-Stack Source ID used in the Equipment Source ID Namespace.

**Reconcile Loadout**: The equip-time operation that clears every Active Effect Equipment has posted for an Owner and re-applies the current loadout's effects. Idempotent — Equipment never reads Conditions back to verify state.

## Interactions with other domains

- **Conditions** receives the Active Effects Equipment posts on equip. Equipment owns the Equipment Source ID Namespace; Conditions never validates Source IDs.
- **Combat** notifies Equipment at End Combat via Collect Combat Loot, supplying the list of Combatants and their Ally Flags. Combat queries Equipment through Get Weapon Details and Get Armor Details during Severity Calculation.
- **Creatures** owns Creature identity and the one-Slot-one-Item enforcement at equip time. Equipment stores Slot strings but does not enforce.
- **Abilities** owns spell catalogs. Equipment looks up Inscribed Spells, Stored Spells, and Item-form Effect data through Abilities at Consume Item time.
- **Modifiers** owns the canonical Bonus Types List. Property catalog entries declare Bonus Type names by reference; Equipment carries them through opaquely.
- **Chronicle** is not consulted. Equipment's Game Day counter is independent.
