# Equipment — Tests

Tests for the public entry points of the Equipment domain.

Unless a test specifies otherwise, all tests use the values in `equipment_config.yaml`:
- Default Tier Surcharge: `{1: 250, 2: 1000, 3: 4000, 4: 16000, 5: 80000}`.
- Default Bonus Surcharge: `{1: 500, 2: 1000, 3: 2000, …}`.
- Magical Ammunition Divisor: 100.
- Consumable Surcharge Divisor: 10.
- Innately Usable Price Multiplier: 2.0.
- Spell Item Price Multipliers: `{arcana: 1, healing: 1, craft_: 1, invocation: 2, perform_: 2, perception: 2, druidic: 4, domain: 4}` and Restricted Spell Item Price Multiplier 8.
- Tier Prefix Format: `"+{tier}"`, Tier Hidden For: `[Consumable]`, Default Property Position: `prefix`.
- Consumable Saturation: `Base = [2, 4, 6, 8, 10, 12]`, `Minimum = [1, 2, 3, 4, 5, 6]`, `Lower Tier Multiplier = 2`.
- Potion Minimum Rank: `"tier + 1"`.
- Slots, Weapons, Armor, Weapon / Armor Properties, Materials, Items, Consumables, Books, Misc Items: as configured.

Test Owners are referenced by Owner ID. `creature:42` denotes a Creature whose accessor returns the listed Inventory; `party`, `ground:<location>`, `shop:<id>`, `generic_shop:<id>` follow the conventions defined in `equipment_design.md`.

Conditions, Combat, and Abilities are mocked as recorded-call stubs. A test asserting on a Conditions side-effect names the *Conditions entry point* called and the arguments passed.

---

## Stack Identity and Merge

### Add Item

**Adding a Stack to an empty Inventory appends it.** Given Owner `party` with empty Inventory, calling *Add Item* with `{item_type: Long sword, quantity: 1, tier: 0}` produces a one-Stack Inventory at index 0.

**Two Stacks with identical identity merge.** Given an Inventory containing `{Long sword, tier: 0, properties: []}` Quantity 1, *Add Item* with the same identity and Quantity 1 leaves a single Stack at index 0 with Quantity 2.

**Two Stacks differing on `tier` do not merge.** Given an Inventory with `{Long sword, tier: 0}`, *Add Item* with `{Long sword, tier: 1}` produces two Stacks. Order: index 0 is the pre-existing Stack; index 1 is the new one.

**Properties matter in order.** Stacks of `Long sword` with `properties: [Elemental(Fire), Keen]` and `properties: [Keen, Elemental(Fire)]` do not merge — list equality is order-sensitive.

**Equipped and unequipped copies do not merge.** Given an Inventory with `{Long sword, tier: 1, equipped: false}` Quantity 1, *Add Item* with `{Long sword, tier: 1, equipped: true, quantity: 1}` produces two Stacks. The wearer can distinguish the equipped from the carried copy.

**Inscribed Spells are an identity field.** Given a `Ritual book` with `inscribed_spells: [mending, light]`, *Add Item* of a `Ritual book` with `inscribed_spells: [light, mending]` (same set, different order) produces two Stacks. *Add Item* with the identical order merges.

**Gem identity requires `value_in_gold` and `gem_name` to match.** A Gem Stack with `{value_in_gold: 50, gem_name: ruby}` and a Gem Stack with `{value_in_gold: 50, gem_name: sapphire}` do not merge. Two unnamed Gem Stacks with the same `value_in_gold` do.

**Guidance Bonus is an identity field on Guidance Items.** Two `Belt of Strength` Stacks with `guidance_bonus: 2` and `guidance_bonus: 4` do not merge, even though both are Tier 1.

**Restock Target conflict logs a warning and keeps the earlier value.** Given an Inventory with `{Arrow, tier: 0, restock_target: 20}`, *Add Item* with `{Arrow, tier: 0, restock_target: 50, quantity: 5}` merges (identity matches), produces Quantity 25, leaves `restock_target` at 20, and logs a warning.

### Cleanup

**Zero-Quantity Stacks without Restock Target are removed.** Given an Inventory with `{Long sword, quantity: 0, restock_target: null}` and `{Arrow, quantity: 0, restock_target: 20}`, *Cleanup* removes the Long sword but preserves the Arrow Stack.

**Zero-Quantity Stack with Restock Target survives Cleanup.** Confirms the previous test's preservation case in isolation.

**Cleanup is a no-op on positive-Quantity Stacks.** Given an Inventory with one Stack of Quantity 1, *Cleanup* leaves it untouched.

---

## Remove Item, Adjust Stack Quantity, Transfer Stack

**Remove Item decrements without deleting.** Given an Inventory with `{Alchemist's fire, quantity: 2}`, *Remove Item* with `quantity: 1` produces `{Alchemist's fire, quantity: 1}`. The Stack remains at its index.

**Remove Item with default `quantity` removes the whole Stack.** Given `{Alchemist's fire, quantity: 2}`, *Remove Item* with no `quantity` argument sets Quantity to 0. *Cleanup* would then delete the Stack.

**Remove Item refuses to go negative.** Given Quantity 2, *Remove Item* with `quantity: 5` returns an error sentinel and does not persist.

**Remove Item refuses negative `quantity`.** Returns an error sentinel.

**Adjust Stack Quantity sets the value directly.** Given `{Gold, quantity: 12}`, *Adjust Stack Quantity* with `new_quantity: 0` sets Quantity to 0. The Stack persists until Cleanup.

**Transfer Stack moves a Quantity between Owners.** Given `creature:1` with `{Long sword, quantity: 1}` and `party` empty, *Transfer Stack* of the full Stack moves the Long sword to `party` and empties the Creature's Inventory of it (post-Cleanup).

**Transfer Stack is atomic.** When the destination's *Add Item* would fail (hypothetical — Equipment has no failing path today, but the contract holds against future preconditions), the source Inventory is unchanged.

---

## Equip and Reconcile Loadout

### Equip Stack

**Equipping a Stack peels off a Quantity-1 equipped copy.** Given `creature:1` with `{Long sword, quantity: 2, equipped: false}`, *Equip Stack* against the Stack produces two Stacks: the carried copy keeps Quantity 1 at the original index, and a new `{Long sword, quantity: 1, equipped: true}` appears at the next index. *Reconcile Loadout* is then called automatically.

**Unequipping reverses the split.** *Unequip Stack* on the equipped copy flips `equipped` to false, then *Reconcile Loadout* runs. The unequipped copy merges with the carried Stack by Stack Identity, producing a single `{Long sword, quantity: 2, equipped: false}` Stack.

**Equipping a Consumable is an error.** *Equip Stack* on an `Alchemist's fire` returns an error sentinel — Stable Stack Key is undefined for Consumables.

### Reconcile Loadout

**Reconcile clears the `equipment:<owner_id>:` namespace first.** Given `creature:3` with one equipped Stack, *Reconcile Loadout* calls Conditions' *Remove Effects by Prefix* with `equipment:creature:3:` exactly once, before any *Apply Effect* call.

**Each equipped Stack posts its Guidance Bonus.** Given `creature:3` equipping `{Belt of Strength, tier: 1, guidance_bonus: 2, equipped: true, slot: belt}`, *Reconcile Loadout* calls Conditions' *Apply Effect* with `{target_key: str, bonus_type: Guidance, amount: 2, source_id: "equipment:creature:3:Belt of Strength:belt"}`.

**Multiple Properties produce indexed Source IDs.** Given an equipped Weapon Stack with two Property Effects, *Reconcile Loadout* posts Source IDs `equipment:creature:3:<key>:0` and `equipment:creature:3:<key>:1` in order. Re-applying the same Stack uses the same Source IDs — replace-by-Source-ID makes the call idempotent.

**Reconcile is idempotent.** Calling *Reconcile Loadout* twice in a row produces the same Conditions state. The second call clears the namespace and re-posts the same Effects.

**Removing the last equipped Stack clears the namespace.** Given a `creature:3` whose equipped Stack is removed (via *Remove Item* or *Unequip Stack*), the next *Reconcile Loadout* still calls *Remove Effects by Prefix* but issues no *Apply Effect* calls.

**Stable Stack Key uses the catalog Slot.** For `Belt of Strength` (slot `belt`), the Stable Stack Key is `Belt of Strength:belt`. For `Long sword` (no declared slot, Weapon), the key uses `hand:<index>` — equipping two Long swords produces keys `Long sword:hand:0` and `Long sword:hand:1`.

---

## Unit Price

**Tier 0 non-magical Weapon prices as Base Price.** A `{Long sword, tier: 0, properties: []}` Stack has Unit Price 35.

**Tier 1 Weapon adds Default Tier Surcharge.** A `{Long sword, tier: 1, properties: []}` Stack has Unit Price `35 + 250 = 285`.

**Property cost stacks into Unit Price.** A `{Long sword, tier: 1, properties: [Elemental(Fire) cost 500]}` Stack has Unit Price `35 + 250 + 500 = 785`.

**Per-Item Tier Surcharge overrides the Default.** With a homebrew config setting `tier_surcharge: {1: 100}` on `Long sword`, a Tier 1 Long sword prices at `35 + 100 = 135`.

**Guidance Items use Bonus Surcharge plus Tier Surcharge, ignoring Base Price.** A `{Belt of Strength, tier: 1, guidance_bonus: 2}` Stack has Unit Price `Default Tier Surcharge[1] + Default Bonus Surcharge[2] = 250 + 1000 = 1250`.

**Guidance Items at Tier 0 (hypothetical homebrew) price at the Bonus Surcharge alone.** Bypasses Default Tier Surcharge[0] which is undefined.

**Ammunition magical cost divides by Magical Ammunition Divisor.** A `{Arrow, tier: 1, bundle_size: 20, properties: [Elemental(Fire) cost 500]}` Stack has per-unit Unit Price `(5 / 20) + (250 + 500) / 100 = 0.25 + 7.5 = 7.75`.

**Non-ammo Consumable magical cost divides by Consumable Surcharge Divisor.** A `{Alchemist's fire, tier: 1}` Stack has Unit Price (pre-Innately-Usable) `25 + 250 / 10 = 50`.

**Innately Usable doubles the final price.** A `{Alchemist's fire, tier: 0, innately_usable: true}` Stack has Unit Price `25 × 2.0 = 50`. A `{Alchemist's fire, tier: 1}` Stack has Unit Price `(25 + 250 / 10) × 2.0 = 50 × 2 = 100`.

**Item Forms price by their Spell's Tier.** With Scroll Price Fraction 0.5, and Tier Zero Value 0.5, for Tiers 0 to 5:

| Form | 0 | 1 | 2 | 3 | 4 | 5 |
|---|---|---|---|---|---|---|
| Potion, Oil | 25 | 50 | 200 | 800 | 3200 | 16000 |
| Scroll | 12 | 25 | 100 | 400 | 1600 | 8000 |
| Wand, 1 charge | 125 | 250 | 1000 | 4000 | 16000 | 80000 |
| Wand, 2 charges | 375 | 750 | 3000 | 12000 | 48000 | 240000 |
| Wand, 3 charges | 625 | 1250 | 5000 | 20000 | 80000 | 400000 |
| Wand, 5 charges | 940 | 1875 | 7500 | 30000 | 120000 | 600000 |
| Wand, 8 charges | 1875 | 3750 | 15000 | 60000 | 240000 | 1200000 |
| Wand, 10 charges | 2815 | 5625 | 22500 | 90000 | 360000 | 1800000 |

A Tier 0 Potion is `floor(250 × 0.5 / 10 × 2.0) = 25`, a Tier 0 Scroll `floor(25 × 0.5) = 12`, a Tier 0 Wand of 5 charges `250 × 0.5 × 5 × 150% = 937.5`, rounded to 940. An empty Wand costs what a full one does.

**Item Forms cost more when few can make them.** With Spell Item Price Multipliers `{arcana: 1, healing: 1, craft_: 1, invocation: 2, perform_: 2, perception: 2, druidic: 4, domain: 4}` and Restricted Spell Item Price Multiplier 8, a Tier 1 Scroll costs: Acid (`arcana`, `druidic`) 25; Heal (`healing`, `druidic`, `perform_`) 25; Creation (`craft_`, a domain) 25; Prayer (`invocation`) 50; Silence (`perform_`, a domain) 50; Mockery (`perform_comedy`, `perform_sing`) 50; Entangle (`druidic`, a domain) 100; Spiritual Weapon (a domain alone) 100; Blind (`invocation`, `restricted_magic`, evil) 200; Death Knell (`restricted_magic`, a domain) 200.

**Currency Unit Price is `value_in_gold`.** A Gold Stack prices at 1.0; Silver at 0.1; Copper at 0.01.

**Gem Unit Price is the Stack's own `value_in_gold`.** A `{Gem, value_in_gold: 250}` Stack prices at 250 regardless of Tier.

---

## Total Wealth and Debit Wealth

**Total Wealth sums Currencies and Gems.** Given an Inventory of `{Gold, quantity: 5}`, `{Silver, quantity: 12}`, `{Gem, value_in_gold: 50, quantity: 1}`, Total Wealth = `5 × 1.0 + 12 × 0.1 + 1 × 50 = 56.2`.

**Other Item Categories do not contribute.** A Long sword Stack does not add to Total Wealth.

### Debit Wealth ordering

**Coins spent cheapest-first.** Given `{Copper, quantity: 50}`, `{Silver, quantity: 5}`, `{Gold, quantity: 1}` (Total Wealth `0.5 + 0.5 + 1 = 2.0`), *Debit Wealth* with `amount: 0.7` consumes all 50 Copper (0.5 gp), then 2 Silver (0.2 gp), leaving `{Silver, quantity: 3}` and the Gold Stack intact.

**Gems consumed when coins are exhausted, cheapest first.** Given `{Copper, quantity: 5}` (0.05 gp), `{Gem, value_in_gold: 10}`, `{Gem, value_in_gold: 50}` — Total Wealth 60.05. *Debit Wealth* with `amount: 30` consumes all 5 Copper, then the 10-gp Gem fully (cumulative 10.05), then the 50-gp Gem fully (overpayment 30.05). A `{Gold, quantity: 30.05}` Stack is added as change via *Add Item*.

**Refund as Gold Stack.** Same setup as above — the refund is added via *Add Item*, so it merges with any existing Gold Stack.

**Atomic failure when amount > Total Wealth.** *Debit Wealth* with `amount: 100` against Total Wealth 60.05 returns an error sentinel and modifies nothing.

**Zero amount is a no-op.** *Debit Wealth* with `amount: 0` leaves the Inventory unchanged.

---

## Loot Table rolling

### Row shapes

**Guaranteed row always produces its payload.** A table whose single row is `{item: {item: Long sword}}` produces one `{Long sword, quantity: 1}` Stack on every roll.

**Independent Chance respects the probability.** A row `{chance: 0.5, item: {item: Long sword}}` produces the Stack iff the random draw `u < 0.5`. Test with seed pinning `u = 0.4` (drops) and `u = 0.6` (does not).

**Weighted Choice picks the first cumulative bucket above `u`.** Row `{options: [{chance: 0.3, item: {item: A}}, {chance: 0.5, item: {item: B}}]}`. With `u = 0.2` produces A; `u = 0.5` produces B; `u = 0.9` produces nothing (remainder).

**Gated Weighted Choice rolls `chance` first.** Row `{chance: 0.5, options: [{chance: 1.0, item: {item: A}}]}`. With outer draw < 0.5, inner Weighted Choice runs and produces A. With outer draw ≥ 0.5, nothing.

**Plural `items:` produces multiple Stacks at once.** Row `{items: [{item: Shortbow}, {item: Arrow, quantity: 20}]}` produces both Stacks in a single Row resolution.

**Row-level `equipped: true` propagates to every produced Stack.** A row `{equipped: true, items: [{item: Rapier}, {item: Studded leather}]}` produces two Stacks both with `equipped: true`.

**Dice Expression `quantity` evaluates per roll.** Row `{item: {item: Gold, quantity: "2d6 + 3"}}` produces a Gold Stack whose Quantity is the rolled expression result.

### Roll Variables

**`as:` publishes the winning `key:`.** A Weighted Choice row `{as: hand, options: [{chance: 0.5, key: one_handed, item: {item: Short sword}}, {chance: 0.4, key: two_handed, item: {item: Spear}}]}` publishes `hand = one_handed`, `hand = two_handed`, or `hand = null` (remainder), depending on the draw.

**`when:` against a matching variable allows the row.** A row `{when: {hand: one_handed}, chance: 0.5, item: {item: Light wooden shield}}` rolls normally when `hand == one_handed`. With `hand == two_handed`, the row is skipped.

**`when:` against an unset variable compares to null.** If no earlier row published `hand`, then `when: {hand: one_handed}` treats `hand == null` and skips the row. `when: {hand: null}` would allow it.

**A skipped row does not publish.** A row carrying both `when:` and `as:` whose `when:` fails does not publish its `as:` value — the variable retains whatever it held before.

**`when:` against a list matches a member.** With the caller-seeded variable `spell = [Fireball, Fire]`, a row `when: {spell: Fireball}` rolls and a row `when: {spell: Web}` is skipped.

**Multiple `when:` pairs are AND-ed.** `when: {hand: one_handed, armor: heavy}` skips the row unless both variables match.

**Variables are scoped to one roll.** Two consecutive *Roll Loot Table* calls do not share Roll Variables; each starts with an empty variable set.

### Option Lists

**Named Option List substitutes for inline `options:`.** A row `{options: tier_one_magical_melee}` resolves identically to a row whose `options:` literally lists every entry from `option_lists.tier_one_magical_melee`.

**Recursive `from:` follows the chain.** An Option List entry `{chance: 0.2, from: tier_two_magical}` recurses into the named list when picked.

---

## Magical Item generation

**`none` produces a propertyless tiered item.** Constraint `{category: melee, tier: [1], properties_weighted: {none: 1}}` produces `{Long sword (or weighted alternative), tier: 1, properties: []}`. Any weapon with `category` matching `melee` may be picked uniformly.

**Property filter applies `min_tier` and `applies_to`.** Constraint `{category: ammo, tier: [1], properties_weighted: {Elemental: 1, Vicious: 1}}` filters out `Vicious` (its `applies_to: [melee]` excludes ammo). The generated Stack carries `Elemental` (with a random Subtype) or — if the catalog change makes the filtered pool empty — falls back to `none`.

**Subtyped Property picks a Subtype uniformly.** With Property `Elemental` selected (subtypes `[Fire, Acid, Electricity, Cold]`), each Subtype is equally likely. Test by pinning the random draw to each quartile of `[0, 1)`.

**`items_weighted` controls Item Type choice.** Constraint `{category: melee, tier: [1], properties_weighted: {none: 1}, items_weighted: {Long sword: 3, Mace: 1}}` picks `Long sword` with probability 0.75 and `Mace` with probability 0.25.

**`tier_weights` weights the Tier draw.** Constraint `{tier: [1, 2], tier_weights: {1: 3, 2: 1}, ...}` picks Tier 1 with probability 0.75.

**No matching Property falls back to `none`.** A pool where every Property is filtered out (e.g., all Properties have `min_tier > picked_tier`) yields a propertyless item.

---

## End-of-Combat loot

**Collect Combat Loot moves non-ally Inventory and Currency into the Ground Pile.** Given:
- Combat hand-off: `[{combatant_id: 1, creature_id: pc_1, ally: true}, {combatant_id: 2, creature_id: goblin_a, ally: false}, {combatant_id: 3, creature_id: goblin_b, ally: false}]`.
- `creature:goblin_a` Inventory: `[{Short sword, quantity: 1, equipped: true}, {Gold, quantity: 3}]`.
- `creature:goblin_b` Inventory: `[{Dagger, quantity: 1, equipped: true}, {Silver, quantity: 10}]`.

*Collect Combat Loot* with `location: map_7` produces Ground Pile Owner `ground:map_7` with Inventory `[{Short sword, quantity: 1}, {Gold, quantity: 3}, {Dagger, quantity: 1}, {Silver, quantity: 10}]`. The two goblin Inventories are emptied (the moved Stacks are removed via *Remove Item*, then *Cleanup*). The player character is untouched.

**Ally entries are skipped entirely.** With the same hand-off, *Collect Combat Loot* never reads `creature:pc_1`'s Inventory and never calls the player character's Loot Table.

**Loot Table Reference is rolled in addition to Inventory.** When `creature:goblin_a` carries a `loot_table: goblin_pocket_change` reference, *Collect Combat Loot* rolls the table and appends the rolled Stacks to the Ground Pile alongside the moved Inventory.

**Empty hand-off (or all allies) produces no Ground Pile.** *Collect Combat Loot* returns `null` and writes nothing.

**Equipped Stacks have `equipped` reset.** Moved Stacks arrive in the Ground Pile with `equipped: false`. Equipment treats this as part of the move — a Ground Pile has no equipped concept.

---

## Loot Archive

**Open Loot Archive snapshots the Ground Pile.** Given `ground:combat_42` with two Stacks, *Open Loot Archive* creates an Archive Entry containing two item records, each carrying the original Stack and `claimed_by: null`. The Ground Pile remains in place.

**Claim From Loot Archive transitions one item.** *Claim From Loot Archive* with `claimer_owner_id: creature:pc_1` on item record 0 sets `claimed_by = creature:pc_1` and moves the matching Stack out of the Ground Pile into `creature:pc_1`'s Inventory.

**Claim refuses a previously claimed item.** A second *Claim From Loot Archive* on the same item record returns an error sentinel.

**Close Loot Archive removes the Ground Pile and marks the entry closed.** After *Close Loot Archive*, the Archive Entry persists with `closed: true` and the corresponding `ground:combat_42` Owner is gone.

---

## Distribute Loot Pile

**Each Stack transfers to its assigned target.** Pile `ground:combat_7` holds three Stacks: `{Rapier, 1, equipped: false}`, `{Healing Draught, 2}`, `{Gold, 30}`. *Distribute Loot Pile* with assignments `[{stack_ref: 0, target_owner_id: "character:1"}, {stack_ref: 1, target_owner_id: "party"}, {stack_ref: 2, target_owner_id: "party"}]`: the Rapier lands in `character:1`'s Inventory, the Healing Draught and Gold land in the Party Owner. The pile is empty afterward.

**Empty pile is removed via Cleanup.** Continuing from the previous case: after all transfers, the pile has no Stacks. *Cleanup* fires automatically and the `ground:combat_7` Owner is gone. *Get Inventory* on `ground:combat_7` returns an empty result (no such Owner).

**`skip` assignments leave the Stack on the pile.** Pile holds `[A, B, C]`. *Distribute Loot Pile* with assignments `[{stack_ref: 0, target_owner_id: "party"}, {stack_ref: 1, target_owner_id: "skip"}, {stack_ref: 2, target_owner_id: "character:2"}]`: Stack A goes to party, Stack C goes to character:2, Stack B remains on the pile. The pile is non-empty afterward; *Cleanup* does not fire.

**`null` target behaves like `skip`.** Same as the previous case with `target_owner_id: null` in place of `"skip"`: the Stack stays on the pile, no transfer.

**Mixed assignments produce a result list in input order.** Inputs `[party, skip, character:2]`: returned list is `[<destination Party Stack>, null, <destination character:2 Stack>]`.

**`character:<id>` to a PC who already owns a matching Stack merges.** PC `character:1` already has `{Healing Draught, quantity: 1, innately_usable: true}`. Pile has `{Healing Draught, quantity: 2, innately_usable: true}` (same identity fields). *Distribute Loot Pile* with `{stack_ref: 0, target_owner_id: "character:1"}`: per Stack Identity, the two Stacks merge — `character:1`'s Healing Draught now reads `quantity: 3`. No new Stack is created.

**`character:<id>` to an unknown Creature ID rejects.** *Distribute Loot Pile* with `{stack_ref: 0, target_owner_id: "character:99999"}`: rejected with an unknown-owner error. The pile is unchanged; no transfers run.

**Non-existent pile rejects.** *Distribute Loot Pile* with `pile_owner_id = "ground:never_existed"`: rejected. No state changes.

**`stack_ref` out of range rejects.** Pile holds two Stacks. *Distribute Loot Pile* with `{stack_ref: 5, target_owner_id: "party"}`: rejected with an out-of-range error. The pile is unchanged.

**Currency Stacks distribute alongside item Stacks.** Pile holds `{Gold, 30}` and `{Rapier, 1}`. *Distribute Loot Pile* with `{stack_ref: 0, target_owner_id: "party"}` and `{stack_ref: 1, target_owner_id: "character:1"}`: the Gold moves to the party (the Party Owner gains 30 gp; if it already held a Gold Stack, the quantity adds), the Rapier to `character:1`.

**All-`skip` assignment leaves the pile in place.** Pile holds three Stacks. *Distribute Loot Pile* with every assignment `target_owner_id: "skip"`: no transfers run. The pile is unchanged; *Cleanup* does not fire. To discard a pile wholesale the caller invokes *Cleanup* directly (or the implementation's pile-delete sentinel).

**Distribute does not touch Combat State.** Combat State has a Combatant pointing at `creature_id = "1000"` (the dead enemy whose loot is being distributed). After *Distribute Loot Pile*, the Combatant entry is unchanged — Combat removal is the caller's separate concern (typically already done by the post-combat creatures stub before this stub runs).

---

## Item Consumption

**Consume Item routes a spell's effects through Conditions.** Given `creature:1` with `{Potion of Cure Light Wounds, quantity: 2, tier: 1, innately_usable: true}` and a `cure_light_wounds` spell that produces an `{minor_damage: -10}` Effect (heal 10 Minor), *Consume Item* with `target_creature_id: creature:1`, `toxicity_threshold: 6`, `saturation_reducer: 0`:
- Calls Conditions' *Apply Heal* with `{minor: 10}` against `creature:1`.
- Calls Conditions' *Apply Magic Toxicity* with the Item-form Toxicity Cost (per the rules below).
- Decrements the Potion Stack to Quantity 1.
- Calls *Cleanup*.

### Item-Form Toxicity

**Potion at target's Tier uses Base[item_tier].** A Tier 2 Potion consumed by a Tier 2 (or higher) target with `saturation_reducer: 0`: Toxicity Cost = `max(Base[2] − 0, Minimum[2]) = max(6, 3) = 6`.

**Reducer lowers the cost down to Minimum[item_tier].** Same Tier 2 Potion on a Tier 2 target with `saturation_reducer: 5`: `max(6 − 5, 3) = 3`. The floor is `Minimum[2] = 3`; a larger reducer (e.g. 10) yields the same 3.

**Below-Tier target multiplies both Base and Minimum.** Same Tier 2 Potion on a Tier 1 target with `saturation_reducer: 0`: `Base[2] × Lower Tier Multiplier = 12`, `Minimum[2] × Lower Tier Multiplier = 6`; Toxicity Cost = `max(12 − 0, 6) = 12`.

**Reducer applies after the multiplier.** Same Tier 2 Potion on a Tier 1 target with `saturation_reducer: 4`: `max(12 − 4, 6) = 8`. With `saturation_reducer: 10`: `max(12 − 10, 6) = 6` (floor).

**Tier 0 Potion uses Base[0].** A Tier 0 Potion on a Tier 0+ target: Toxicity Cost = `max(Base[0] − 0, Minimum[0]) = max(2, 1) = 2`. On a Tier 0 target there is no below-Tier case (no Creature can be below Tier 0).

**Scroll consumption imposes no Equipment-side magic toxicity.** *Consume Item* on a Scroll Stack returns Toxicity Cost = 0 and does not call Conditions' *Apply Magic Toxicity*. The spell's own Mana cost is the Abilities domain's concern.

**Wand consumption imposes no Equipment-side magic toxicity.** *Consume Item* on a Wand Stack returns Toxicity Cost = 0 and does not call Conditions' *Apply Magic Toxicity*. The Mana spend is delegated to Abilities.

### Casting skill

*Heal* lists the skills `healing` and `druidic`. A skill's bonus and Prowess are stated directly rather than derived from ranks.

**An item's spell takes the best of the spell's own skills and evocation.** A user with 3 ranks in `evocation` and none in `healing` or `druidic` casts a Potion of Heal with `evocation`. A user with 6 ranks in `druidic`, 3 in `evocation` and none in `healing` casts a Potion of Heal, and a Scroll of Heal, with `druidic`.

**Bonus first.** `healing` Prowess 4 at +0, `druidic` Prowess 5 at +1, `evocation` Prowess 3 at +0: `druidic` — though Prowess 5 rolls 6 dice and Prowess 4 rolls 10. All untrained but `evocation` — `healing` and `druidic` Prowess 4 at −2, `evocation` Prowess 1 at +0: `evocation`.

**Then Prowess.** All three at +1; `healing` Prowess 5, `druidic` 7, `evocation` 6: `druidic`.

**Then the order listed, evocation last.** All three Prowess 6 at +1: `healing`.

**A family of skills is each one trained.** A spell listing `perform_` and `arcana`, for a user who has trained `perform_sing`, `perform_dance` and `arcana`: the skills are `perform_dance`, `perform_sing`, `arcana`, `evocation`. For a user with none trained, a spell listing `perform_` alone: `evocation`.

**A domain's spell takes Invocation.** *Spiritual Weapon* names no skill: a Scroll of it is cast with the better of `invocation` and `evocation`.

**Nobody picks.** A Potion or a Scroll offers one skill. Cast with `evocation` sent in its place by a user who is best at `druidic`: the cast, and the Concentration it begins, carry `druidic`.

**A Wand or a Ring is the same.** *Spark Shower* lists `druidic` and `arcana`. The wearer of a Ring that grants it, with 6 ranks in `arcana` and none in `druidic` or `evocation`, is offered it with `arcana` alone, and casts it with `arcana` whatever skill is sent. With 6 ranks in `evocation` and none in the others: `evocation`. With no ranks in any: `druidic`, the first listed.

### Potion Minimum Rank

**The Formula of the Potion's Tier.** `Potion Minimum Rank = "tier + 1"`: a Tier 0 Potion gives `floor(0.5 + 1) = 1`, a Tier 1 Potion 2, a Tier 2 Potion 3.

**It lifts a lower rank.** A drinker with no ranks in the cast's skill drinks a Tier 0 and a Tier 1 Potion of Heal (held for `rank turns`): the first cast is held until 1 Round after it, the second until 2.

**It leaves a higher one.** A drinker with 5 ranks in the cast's skill drinks a Tier 0 Potion of Heal: the cast is held until 5 Rounds after it.

**It times a bonus.** A drinker with no ranks drinks a Tier 1 Potion of Expeditious Retreat (`rank minutes`): its speed bonus ends 2 minutes after the cast.

**A Scroll has none.** A reader with no ranks reads a Tier 0 Scroll of Heal: `rank` is 0, and the cast is held no further than the Round it was made in.

**The caller cannot set it.** The same Scroll read with a minimum rank of 9 sent with the cast: `rank` is still 0.

### Saturation Gate

**Cure / mana Effects skip when target ≥ threshold.** Given `target_creature_id` whose Conditions reports `magic_toxicity = 7` and `toxicity_threshold: 6`, *Consume Item* of a cure Potion: the Cure Effect is skipped. The Potion's magic toxicity is still imposed.

**Ward effects bypass the gate.** A Potion granting Temporary HP applies the Ward even when toxicity is at the cap.

### Other

**Item-Only spell exposed via Is Item-Only.** When the Abilities catalog flags `dragon_breath` as `item_only: true`, *Is Item-Only?* returns true. Other spells return false.

**A Wand's charges.** A Tier 1 Wand (4 Mana a charge) with no record holds 3 of 3 charges, 12 Mana. A cast takes 4 and none of the caster's Mana. With 3 Mana stored it cannot be cast from; Minor Recharge (4 Mana) brings it to 7, one charge and 3 toward the next. With a maximum of 3, Basic Recharge twice stores 12, not 19.

**A crafter's check sets the maximum.** A Tier 2 crafter making a Tier 1 Wand rolls with Inherent +2 and Inherent −1. 7 net successes: 7 of 7 charges. 13: 10 of 10. On a Tier 2 Wand the first 2 net successes give nothing: 7 gives 5. The Tier 2 crafter cannot make a Tier 3 Wand. −2: 1 of 1.

**A Wand cannot recharge a Wand.** *Basic Recharge* cast through a Wand of Recharge at another Wand is refused, and takes no charge.

**Non-Consumable Item Type is not decremented.** *Consume Item* on a Wand (Category `Item`, not `Consumable`) does not decrement Quantity. Consumable Items (Potions, Oils, Scrolls, Alchemist's fire, Acid jar) decrement by one.

**Alchemist's fire routes its damage Effect through Combat.** *Consume Item* on an `{Alchemist's fire, quantity: 1}` with a fire-damage Effect calls Combat's *Apply Damage* against the target. The Stack is decremented to 0; *Cleanup* removes it.

---

## Get Item / Weapon / Armor Details

**Get Item Details returns generic fields.** For `{Long sword, tier: 1, properties: [Elemental(Fire) cost 500], equipped: true}`: returns `category: Weapon`, `definition: <catalog block>`, `tier: 1`, `properties` as a list of Property Applications, `equipped: true`, `display_name: "+1 Flaming Long sword"`, `unit_price: 785`, `durability_damage: 0`, `slot: null` (Weapon — implicit slot `hand`).

**Get Weapon Details adds weapon-specific fields.** For the same Stack: `damage_formula: "str / 4 - 2"` (Category default — no Tag override), `damage_types: [Slashing, Piercing]`, `bleed: 7` (max of Slashing 7 and Piercing 3), `threshold: 4` (min of Slashing 5 and Piercing 4), `tags: []`, `ammo_type: null`.

**Tag damage_formula override wins over Category default.** A `{Great sword, tier: 0}` Stack carries Tag `heavy`. `Get Weapon Details` returns `damage_formula: "str / 2 + 2"` (from `heavy`), not `"str / 2"` (from `Two Handed`).

**Per-Weapon `base_damage` override wins over Tag and Category defaults.** A `{Whip, tier: 0}` Stack has `base_damage: 0` configured. `Get Weapon Details` returns `damage_formula: 0`, not the Category default.

**Per-Weapon `threshold: null` propagates.** `Whip` declares `threshold: null`; *Get Weapon Details* returns `threshold: null` rather than the min over Damage Type defaults.

**Enchantment surfaces with sentinels resolved.** A `{Long sword, tier: 1, properties: [Elemental(Fire)]}` Stack returns `enhancement: 1` and `enchantment: {property: Elemental, subtype: Fire, label: "Flaming", damage_type: fire, multiplier: 1}`. A second enchantment is refused.

**Property `threshold_delta` raises the weapon Threshold.** A `{Mace, tier: 1, properties: [Subdual]}` Stack returns `threshold: 8` — the Bludgeoning default 3 plus Subdual's `weapon_modifiers.threshold_delta: 5`. A weapon whose Threshold is `null` (Whip) stays `null`.

**Glorious doubles, only against higher Tiers.** A `{Long sword, tier: 1, properties: [Glory]}` Stack returns `enchantment: {damage_type: slashing, multiplier: 2, only_vs_higher_tier: true}`.

**Get Armor Details computes Effective Hardness and Resilience.** For `{Chain mail, tier: 2, properties: []}`: `material: Metal`, `base_hardness: 10`, `effective_hardness: 20`, `damage_reduction: 3`, `resilience_increment: 2`, `resilience: 4`, `hit_points_formula: "30 * thickness"`, `thickness: 2`, `is_metal_armor: true` (Chain mail's catalog entry declares `metal: true`).

**Hardness and durability.** Chain mail: 10 and 60; +1, 15 and 80; +2, 20 and 100; +3, 30 and 140; +4, 50 and 220. Leather armor: 2 and 5; +1, 7 and 25.

**Damaged, broken, destroyed.** Chain mail (60) with 14 lost is fine: damage reduction 3. At 15 it is damaged: 2. At 30, broken: 1. At 60, destroyed: it gives nothing. +1 Leather armor (25, damage reduction 1, resilience 1) with 13 lost is broken: damage reduction 0, resilience 0. +2 Chain mail (100, damage reduction 3, resilience 4) with 25 lost is damaged: 2 and 3; with 50, broken: 1 and 2.

**Damage Armor.** Plate mail takes 14: it loses 4. It takes 8: nothing. Ignoring hardness it takes 8: it loses 8. A shield held beside it loses nothing.

**Shields read the per-Item Metal flag.** For `{Tower shield, tier: 3}`: `damage_reduction: null`, `resilience_increment: null`, `resilience: 0` (the null guard), `is_metal_armor: true` (Tower shield declares `metal: true`). For `{Light wooden shield, tier: 0}`: `is_metal_armor: false` (no `metal` flag).

**`metal` defaults to false when omitted.** For `{Leather armor, tier: 0}` and `{Studded leather, tier: 0}` (neither declares `metal:`): `is_metal_armor: false`. A Medium-Category Armor without `metal: true` (e.g. `Hide armor`) also reports `is_metal_armor: false` — the flag is per-Item, not per-Category.

**Non-magical armor has zero Resilience.** For `{Chain mail, tier: 0}`: `resilience: 0` (`tier × increment = 0 × 2`).

---

## Generated Display Name

**Tier 0 omits the prefix.** `{Long sword, tier: 0}` → `"Long sword"`.

**Tier ≥ 1 produces a tier prefix from the format string.** `{Long sword, tier: 2}` → `"+2 Long sword"`.

**Consumable Category hides the Tier prefix.** `{Alchemist's fire, tier: 2}` → `"Alchemist's fire"` (Consumable is in Tier Hidden For).

**Property prefix Display sits between the Tier prefix and the Item Type.** `{Long sword, tier: 1, properties: [Elemental(Fire)]}` → `"+1 Flaming Long sword"`.

**Properties apply in `properties` order.** `{Long sword, tier: 1, properties: [Elemental(Fire), Keen]}` → `"+1 Flaming Keen Long sword"`. Reversing the list reverses the prefix order in the name.

**Suffix-position Property sits after the Item Type.** With a homebrew Property `Of Demonslaying` Display `{word: of Demonslaying, position: suffix}`, `{Long sword, tier: 1, properties: [Of Demonslaying]}` → `"+1 Long sword of Demonslaying"`.

**Name Override replaces the entire Generated Display Name.** `{Lute of the Wandering Bard, tier: 1, name_override: "Lute of the Wandering Bard"}` displays exactly the override — no Tier prefix, no Property affixes.

---

## Shops

### Visit Generic Shop (population model)

**First Visit scales stock by population.** A Generic Shop visited on Game Day 5 with `population: 1000` produces an Active Generic Shop Owner with `generated_at_day: 5`. A stock entry `{qty_base: 2, qty_per_kpop: 4}` materializes at Quantity `2 + floor(4 * 1000 / 1000) = 6`.

**Items below their `min_pop` are omitted.** At `population: 100`, an entry with `min_pop: 200` is not stocked.

**A stock entry may carry magical `properties`.** A stock entry `{item: Long sword, tier: 1, properties: [Elemental(Fire)]}` materializes a Stack with that Property attached; its Unit Price uses the catalog Property cost (`35 + 250 + 500 = 785`). This is how a Shop sells a magical weapon.

**Budget scales with population.** *Get Total Wealth* on the Active Generic Shop equals `base_gold + floor(gold_per_sqrt_pop * sqrt(population))` (e.g. `80 + floor(18 * sqrt(1000)) = 649`), held as a Gold Stack in its materialized stock.

**Same-day re-Visit returns the existing Active Generic Shop.** A second Visit on Day 5 reads the same Active Generic Shop without re-materializing — the first visit's population stands for the day.

**Advance Time expires yesterday's Active Generic Shop.** *Advance Time* on Day 5 → Day 6 removes every Active Generic Shop with `generated_at_day < 6`. A subsequent Visit on Day 6 materializes fresh stock.

### Refresh Specific Shop

**Each Stack flips a d2.** Given a Specific Shop with three Stacks and a pinned RNG producing `[1, 2, 1]`: Stacks 0 and 2 are removed; Stack 1 has its Quantity rerolled in `[1, current]`.

**After flip-and-decay, the Shop Template is rolled and merged.** Stacks rolled from the template are added via *Add Item* — matching identities merge.

**Currency Stacks are treated the same way.** A Shop's Gold Stack is subject to the same d2 flip.

**Refresh persists.** After *Refresh Specific Shop*, the Shop's Inventory in `shops.yaml` reflects the new state.

### Shop Purchase

**Specific Shop with insufficient Wealth refuses to buy.** A Shop with Total Wealth 5 asked to buy a Stack worth 10 returns an error sentinel.

**Generic Shop refuses a buy beyond its budget.** A Generic Shop's Wealth is its finite population-scaled budget; *Shop Purchase* of a Stack priced above that budget is refused, and one within it is accepted.

---

## Restock

**Restock Cost sums understocked deltas.** Given an Inventory with `{Arrow, quantity: 5, restock_target: 20, tier: 0}` (Unit Price 0.25 per arrow) and `{Bolt, quantity: 20, restock_target: 20, tier: 0}` (fully stocked): Restock Cost = `(20 − 5) × 0.25 = 3.75`. The Bolt Stack contributes zero.

**Restock pays the cost and refills the understocked Stacks.** With Total Wealth ≥ 3.75, *Restock* debits 3.75 via *Debit Wealth* and sets the Arrow Quantity to 20. Atomic.

**Restock fails atomically when Total Wealth is insufficient.** With Total Wealth 1.0 against a Restock Cost of 3.75, *Restock* returns an error sentinel and modifies nothing.

**Stacks without Restock Target contribute zero.** A Stack with `restock_target: null` is ignored entirely.

---

## Source-file tracking and multi-file overlays

**Loading two `loot_tables-*.yaml` files merges Loot Tables by ID.** Tables from both files appear in the in-memory catalog; duplicate IDs across files raise at load time.

**Mutation writes back to the source file.** A Ground Pile loaded from `loot-arc1.yaml` and modified via *Drop Stack* re-writes `loot-arc1.yaml`, not `loot.yaml`.

**Runtime-created Owners go to the base file.** A Ground Pile created at runtime via *Collect Combat Loot* writes to `loot.yaml`.

**Adding a Loot Table writes to the base.** *Add Loot Table* persists to `loot_tables.yaml`.

---

## Armor and Weapon Proficiency

With `Non-Proficient Armor Penalty` Light −1, Medium −2, Heavy −4, and `Non-Proficient Weapon Penalty = -2`.

**Armor the Classes do not list.** A Wizard wearing Leather armor and Robes is not proficient with the Leather armor: Armor penalty −1. In Chain mail −2, in Plate mail −4, in Robes alone 0. A Fighter in Plate mail with a Tower shield: 0.

**A shield is a weapon.** A Wizard with a Light wooden shield: Armor penalty 0, shield penalty −2 (on its Blocks). A Fighter with a Tower shield: shield penalty 0.

**Non-metal only.** A Druid in Hide armor: 0. In Chain mail: −2.

**No list.** A Creature with no Class in Plate mail: 0, and no penalty with a Great axe.

**Armor Proficiency.** A Wizard with one Armor Proficiency: Leather armor 0, Chain mail −2. With two: Chain mail 0, Plate mail −4.

**Every check and Saving Throw.** A Wizard trained in `arcana`, in Chain mail: the Competency Modifier of `arcana` and of `dex_save` are each 2 lower than in Robes; the breakdown names the penalty's source as Armor without proficiency.

**Untrained and Armor.** The same Wizard's untrained `stealth` takes −4: the untrained −2 (Training) and the Armor −2 (Circumstance). With an unproficient weapon besides, only the worst Training penalty counts.

**Weapons.** A Wizard: Dagger 0, Long sword −2. A Fighter: Long sword 0. A Bard: Rapier 0 (named), Great axe −2. A Wizard with a Claw or Unarmed: 0. An elf Wizard (High Elf, Wood Elf or Eladrin): Longbow 0, Rapier 0, Long sword −2; a Wizard who is no elf: Longbow −2.

**Weapon Proficiency.** A Wizard holding Weapon Proficiency (Light Blades): Long sword 0, Great axe −2. Holding Weapon Proficiency (Whip): Whip 0.

**Weapon groups.** Hand axe is in Axes and Thrown Weapons, Javelin in Spears and Thrown Weapons, Claw in Natural, Long sword in Light Blades, Unarmed in Monk Weapons and Natural. Every weapon a group names is in the weapon catalog, and every weapon is in at least one group.

**The sheet.** A Fighter 6 holding Weapon Specialization (Axes): the Hand axe row of Actions shows 1 more attack than without it, and the same damage; the Long sword row is unchanged. A Wizard with a Dagger and a Long sword: the Long sword row shows 2 less attack.

---

## Named Items

**Luck in the next turn.** A wearer of `luck_on_damage: 1` damaged twice since its last turn has 1 Luck on each attack of its next turn, however many it makes, also when that turn is in the next Round. The turn after has none. Damaged in its own turn, it gets the Luck in the following one.

**A +1 shield.** The Block of a wearer of `enhancement: 1` carries +1 Guidance; its Dodge does not.

**A critical Block reflects.** Fire Dart Blocked with 3 Aces and 4 net Successes hits its caster. With 2 Aces, with 3 net Successes, or Dodged, it does not.

**A critical Dexterity save reflects.** A burst centered one square from the wearer, saved with a Critical, deals its caster the full damage. Centered two squares away, or saved by Constitution, it does not.

**Named ammunition is its own choice.** A Longbow with Arrows, Poison Arrows and Heart Seeker Arrows is offered three times; committing one uses one of that Stack.

**Ignores Tier.** A Tier 2 archer's Heart Seeker against a Tier 3 target meets no Tier Modifier and no inherent Damage Reduction.

**Critical Modifier 4.** Each Critical on a Heart Seeker's attack dice deals 4.

**A boast is hidden.** A Tier 2 wearer's Deception check approved as *Boasting* rolls at +4; the player's Bonus list is unchanged. Approved as *Not boasting*, or on a Perception check, nothing is added.

**Another name does nothing.** The same Item Type under another name has none of these.

## Loot Economy

Unless stated otherwise: Max Secondary Properties 1, Death Shatter Range 30, Death Shatter Dice `{1: 4, 2: 6, 3: 8, 4: 10, 5: 12}`, Mana Upkeep Price Fraction 0.125, Mana Upkeep Per Tier `{1: 3, 2: 6, 3: 12, 4: 18, 5: 24}`, Provenance Return Reward 0.1, Sentience Tier 3, Essence Shard Value `{1: 10, 2: 40, 3: 160, 4: 640, 5: 3200}`, Salvage Ratio 0.1, Reaping Minimum Intelligence 6. Long sword Base Price 35; Elemental cost 500; Vicious cost 2000; Oathbound cost 300; Death Shatter cost 750.

### Property limit

**A second primary Property is rejected.** *Add Item* of `{Long sword, tier: 1, properties: [Elemental(Fire), Glory]}` returns an error; the Inventory is unchanged.

**One primary plus one Secondary is allowed.** `{Long sword, tier: 1, properties: [Elemental(Fire), Oathbound]}` is accepted.

**Two Secondaries are rejected.** `{Long sword, tier: 1, properties: [Elemental(Fire), Oathbound, Death Shatter]}` returns an error.

### Unit Price

**Secondary Property cost is flat.** `+1 Flaming Oathbound Long sword` = `35 + 250 + 500 + 300 = 1085`.

**Mana-Bound reduces only the Magic Portion.** `{Long sword, tier: 1, properties: [Elemental(Fire)], mana_upkeep: true}` = `35 + floor((250 + 500) × 0.125) = 35 + 93 = 128`.

**Mana-Bound never reduces Secondary cost.** The same sword with Death Shatter added = `128 + 750 = 878`.

**Essence Shard price is by Tier.** One Tier 3 `Essence shard` = 160.

### Oathbound

**Dormant for anyone but the sworn bearer.** A `+1 Flaming Oathbound Long sword` with `sworn_to: "17"` in the Inventory of `creature:42`: *Get Item Details* returns `dormant: true`, `dormant_reasons: [oathbound]`, and *Get Weapon Details* returns no `damage_riders`.

**Works for the sworn bearer.** The same Stack in `creature:17`'s Inventory returns `dormant: false` and the Elemental Fire rider.

### Death Shatter

**Killer within range takes the damage.** Tier 2 Vengeful Long sword; the bearer dies; the killer is 10 ft away. 6 dice are rolled; 3 Successes → 3 Major force damage. The killer passes the Dexterity save → `floor(3 / 2) = 1`. The Stack is removed and is not in the Ground Pile after *Collect Combat Loot*.

**Killer out of range is safe.** Same, killer 40 ft away: no dice rolled, no damage, the Stack is still removed.

**Not carried, no shatter.** The sword lies in a Ground Pile when its former bearer dies: nothing happens.

### Mana-Bound upkeep

**Paid today, magical today.** Tier 2 Mana-Bound sword, `upkeep_paid_day: 5`, current Game Day 5 → `dormant: false`.

**Unpaid, dormant.** Same Stack on Game Day 6 → `dormant: true`, `dormant_reasons: [upkeep_unpaid]`.

**Paying spends Mana.** Paying on Game Day 6 spends 6 Mana and sets `upkeep_paid_day: 6`. Paying again on Game Day 6 is rejected.

### Provenance Marks

**Return reward.** A `+1 Flaming Oathbound Long sword` (Unit Price 1085) with `provenance: "House Varrow"` → reward `floor(1085 × 0.1) = 108`.

**Provenance is an identity field.** Two otherwise identical Long swords, one with `provenance: "House Varrow"` and one with `null`, do not merge.

### Semi-Sentient

**Untrusted bearer gets penalties.** A Tier 3 weapon whose Property posts `+1 Guidance` to an attack key, carried by a bearer not in `trusted_by`: the effect is posted as `-1 Guidance`; its `damage_rider` is not returned.

**Trusted bearer gets bonuses.** The same weapon with the bearer in `trusted_by` posts `+1 Guidance` and returns the rider.

**Below Sentience Tier, trust is ignored.** A Tier 2 weapon with empty `trusted_by` works normally for anyone.

### Charge Tattoos

**Each activation spends a charge.** `Ironhide Glyph` (3 charges): activating posts `+1 Guidance` to `damage_resilience` for Charge Tattoo Duration turns and sets `charges_used: 1`.

**Last charge fades the Tattoo.** Activating with `charges_used: 2` posts the effect, then removes the Tattoo Stack; the chest Tattoo Slot is free.

### Essence Shards

**Sunder yield, Tier 1.** `+1 Flaming Long sword` → `floor((250 + 500) × 0.1 / 10) = 7` Tier 1 shards. The sword becomes a Tier 0 Long sword with no Properties.

**Sunder yield counts Secondary cost.** `+1 Flaming Oathbound Long sword` → `floor((250 + 500 + 300) × 0.1 / 10) = 10` Tier 1 shards; `sworn_to` is cleared.

**Sunder yield, Tier 3.** `+3 Vicious Long sword` → `floor((4000 + 2000) × 0.1 / 160) = 3` Tier 3 shards.

**Provenance survives sundering.** A sundered sword with `provenance: "House Varrow"` keeps it.

**Reap yield.** Victim Tier 2, Intelligence 12 → 6 Tier 2 shards with `provenance: "reaped"`.

**Tier 0 victim yields Tier 1 shards.** Victim Tier 0, Intelligence 10 → 5 Tier 1 shards.

**Non-sentient victim is rejected.** Victim Intelligence 5 → the spell fails; no shards.

Remnant and corpse tests use Reaping Corpse Minimum Tier 2 and Lingering Essence Window 60.

**A destroyed magic item becomes a remnant.** A `+1 Flaming Long sword` destroyed at 14:00 stays in the Inventory with `remnant_at: 14:00`.

**Remnant within the window sunders normally.** Sundering it at 14:45 yields 7 Tier 1 shards and removes the remnant.

**Remnant past the window cannot be sundered.** At 15:01 the spell fails; the next *Cleanup* removes the remnant.

**Death Shatter leaves no remnant.** A Vengeful item that shatters is removed outright.

**Corpse reaping needs Tier 2.** Reap Essence Tier 1 on a corpse fails. Tier 2 on the corpse of a Tier 2, Intelligence 12 creature dead 30 minutes yields 6 Tier 2 shards.

**Old corpse is rejected.** Tier 2 on a corpse dead 61 minutes fails.

### Generated Display Name

**Mana-Bound comes first.** `{Long sword, tier: 1, properties: [Elemental(Fire)], mana_upkeep: true}` → `Mana-Bound +1 Flaming Long sword`.
