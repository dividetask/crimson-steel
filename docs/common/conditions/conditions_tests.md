# Conditions — Tests

Tests for the public entry points of the Conditions domain.

Unless a test specifies otherwise, all tests use the values in `conditions_config.yaml`:
- Potency Divisor: 10
- Death Multiplier: 2.0
- Toxicity Threshold: Attribute `cha`, Tier Scaled `true`, Added To Tier 1, Minimum 1
- Toxicity Damage Severity: `major`
- Default Potency Per Success: 1
- Default Potency Per Failure: 1
- Default Potency Decay: `"tier"`
- Base Affliction Magnitude: 1
- Combat Pool Loss Per Major Damage: 2
- Acid Counter Decay Divisor: 2
- Regeneration Minor Per Turn Bonus: 1, Regeneration Moderate Interval Turns: 5
- Attributes At Zero: `str`, `dex` → `prone`, `paralyzed`; `con` → `dead`; `int`, `wis`, `cha` → `unconscious`
- Frequency Rounds: `{round: 1, minute: 10, hour: 600, day: 14400, month: 432000, year: 5256000}`
- Recovery Tick: 14400 rounds (one Day); Mana Per Recovery Tick Divisor: 4; Magic Toxicity Per Recovery Tick Divisor: 4
- Tier Zero Value: 0.5 (`creatures_config.yaml`)
- Natural Recovery rates as configured (Slow/Fast tables for HP Heal Rate and Ability Heal Rate)

And the catalogs in `conditions_afflictions.yaml` and `conditions_effect_names.yaml` as shipped.

Severities follow the canonical order defined in `encounter_glossary.md`: `[minor, moderate, major]`. Heal Cascades pour worst-first (Major → Moderate → Minor).

Test creatures are described by their starting Conditions State. A baseline Creature has all damage counters at zero, no Temporary HP, no Afflictions, no Active Effects, `mana_spent = 0`, `magic_toxicity = 0`, `shock = 0`, `acid_counter = 0` — except where a test overrides specific fields. Mana Max is supplied by the caller per API call; the tests state it explicitly when it matters.

Tests that depend on save Rolls state the resolved Roll's `dois` (Degree of Individual Success) directly rather than driving Dice Resolution end-to-end. The save's Roll Outcome and `successes` / `failures` derive from `dois` as defined in `dice_resolution_design.md`.

---

## Apply Hit Point Damage

**Damage with no Temporary HP lands directly on the counters.** Given `temporary_hit_points = null` and `hp_damage = {minor: 0, moderate: 0, major: 0}`. *Apply Hit Point Damage* with `{minor: 2, moderate: 1, major: 0}`: `hp_damage` becomes `{minor: 2, moderate: 1, major: 0}`. The Temporary HP grant stays null.

**Temporary HP absorbs worst-first.** Given `temporary_hit_points = {amount: 5, source_id: "spell:aid:42", ends_on_round: null}` and zero damage. *Apply Hit Point Damage* with `{minor: 0, moderate: 0, major: 3}`: Temporary HP absorbs 3 Major, leaving the pool at 2 and the damage counters untouched. No Source ID is returned (the grant is still active).

**Pool depletion clears the grant.** Given `temporary_hit_points = {amount: 5, source_id: "spell:aid:42"}` and zero damage. *Apply Hit Point Damage* with `{minor: 0, moderate: 0, major: 5}`: Temporary HP absorbs all 5 Major. The grant clears to null; the returned `displaced_source_id` is `"spell:aid:42"`. Damage counters stay at zero.

**Per-category absorption does not redistribute.** Given `temporary_hit_points = {amount: 3, source_id: "s"}` and zero damage. *Apply Hit Point Damage* with `{minor: 0, moderate: 5, major: 1}`: Temporary HP absorbs 1 Major and then 2 Moderate, leaving 3 Moderate on the counter. The pool was a running counter consumed worst-first, not a per-category cap.

**Damage exceeding the pool splits across categories.** Given `temporary_hit_points = {amount: 2, source_id: "s"}` and zero damage. *Apply Hit Point Damage* with `{minor: 1, moderate: 0, major: 4}`: Major is hit first — Temporary HP absorbs 2 of 4 Major, leaving 2 Major on the counter and 1 Minor on its counter. The pool drops to zero and the grant clears.

**Zero damage is a no-op.** *Apply Hit Point Damage* with `{minor: 0, moderate: 0, major: 0}`: no counters change. If a Temporary HP grant exists it is preserved.

---

## Apply Heal

**Heal at one Severity removes from that counter only.** Given `hp_damage = {minor: 3, moderate: 2, major: 1}`. *Apply Heal* with `{minor: 2, moderate: 0, major: 0}`: counters become `{minor: 1, moderate: 2, major: 1}`. The 2 points apply to Minor; nothing cascades.

**Cascade flows worst → best.** Given `hp_damage = {minor: 1, moderate: 0, major: 1}`. *Apply Heal* with `{minor: 0, moderate: 0, major: 3}`: Major heals 1 (capped at the counter), leaving 2 points to cascade. Moderate has zero damage, so all 2 flow into Minor. Minor heals 1 (capped). The final counters: `{minor: 0, moderate: 0, major: 0}`. The remaining 1 point past Minor is wasted.

**Excess past Minor is wasted.** Given `hp_damage = {minor: 1, moderate: 0, major: 0}`. *Apply Heal* with `{minor: 5, moderate: 0, major: 0}`: Minor heals 1 (capped). The remaining 4 points are discarded. Returned: `{minor: 1, moderate: 0, major: 0}`.

**Temporary HP is unaffected by Apply Heal.** Given `temporary_hit_points = {amount: 4, source_id: "s"}` and `hp_damage = {minor: 2}`. *Apply Heal* with `{minor: 2}`: Minor counter becomes 0; Temporary HP stays at 4 with the same Source ID.

**Apply Heal does not impose Magic Toxicity.** Given a Creature with `magic_toxicity = 0`. *Apply Heal* with any pool sizes: `magic_toxicity` stays 0. Magic-Toxicity-imposing healing (potions, magical healing) must call *Apply Magic Toxicity* separately in the caller.

---

## Apply Ability Damage / Apply Ability Heal

**Ability Damage preserves attribute insertion order.** Given no prior Ability Damage. *Apply Ability Damage* `("str", {minor: 2})`, then `("dex", {minor: 1})`: `ability_damage[minor]` is the ordered map `[("str", 2), ("dex", 1)]`. A subsequent *Apply Ability Damage* `("str", {minor: 1})` increments `str` in place to 3; the order is `[("str", 3), ("dex", 1)]`.

**Ability Heal pops FIFO within a Severity.** Given `ability_damage[minor] = [("str", 2), ("dex", 1)]`. *Apply Ability Heal* with `{minor: 2}`: `str` is first in insertion order, so it absorbs both points. The result: `[("str", 0), ("dex", 1)]`, with the zero entry pruned to `[("dex", 1)]`.

**Ability Heal cascade flows across Severities.** Given `ability_damage[major] = [("con", 1)]` and `ability_damage[minor] = [("wis", 2)]`. *Apply Ability Heal* with `{minor: 0, moderate: 0, major: 3}`: Major heals 1 (clearing `con`), 2 cascade to Moderate (no damage there), then to Minor where `wis` absorbs 2.

**Pruning zero entries keeps order of survivors.** Given `ability_damage[minor] = [("str", 1), ("dex", 1), ("con", 1)]`. *Apply Ability Heal* with `{minor: 1}`: `str` heals to 0 and is pruned. The remaining order is `[("dex", 1), ("con", 1)]` — `dex` did not move forward in insertion order despite `str` being removed.

---

## Apply Temporary Hit Points

**A first grant on an empty slot is accepted.** Given `temporary_hit_points = null`. *Apply Temporary Hit Points* with `amount = 6, source_id = "spell:aid:42", ends_on_round = null`: returns `{accepted: true, displaced_source_id: null}`. The slot now holds the grant.

**A strictly higher grant replaces the existing one.** Given `temporary_hit_points = {amount: 4, source_id: "spell:aid:7"}`. *Apply Temporary Hit Points* with `amount = 6, source_id = "spell:aid:42"`: returns `{accepted: true, displaced_source_id: "spell:aid:7"}`. The slot holds the new grant; the previous absorbed pool is discarded.

**An equal grant is rejected.** Given `temporary_hit_points = {amount: 4, source_id: "spell:aid:7"}`. *Apply Temporary Hit Points* with `amount = 4, source_id = "spell:aid:42"`: returns `{accepted: false, displaced_source_id: null}`. The existing grant is preserved unchanged. Equality is rejection — there is no information gained from swapping the Source ID.

**A lower grant is rejected.** Given `temporary_hit_points = {amount: 4, source_id: "s1"}`. *Apply Temporary Hit Points* with `amount = 3, source_id = "s2"`: returns `{accepted: false, displaced_source_id: null}`. The slot is unchanged.

**A zero-or-negative grant clears the slot.** Given `temporary_hit_points = {amount: 4, source_id: "s1"}`. *Apply Temporary Hit Points* with `amount = 0, source_id = "s2"`: returns `{accepted: true, displaced_source_id: "s1"}`. The slot is now null.

---

## Consume Shock

**Consumption returns the smaller of shock and max_consume.** Given `shock = 3`. *Consume Shock* with `max_consume = 5`: returns 3. `shock` becomes 0.

**Excess Shock persists.** Given `shock = 7`. *Consume Shock* with `max_consume = 4`: returns 4. `shock` becomes 3 — the surplus persists until subsequent calls drain it.

**Zero Shock is a no-op.** Given `shock = 0`. *Consume Shock* with `max_consume = 10`: returns 0. `shock` stays at 0.

**Zero max_consume returns zero without changing Shock.** Given `shock = 5`. *Consume Shock* with `max_consume = 0`: returns 0. `shock` stays at 5.

---

## Apply Magic Toxicity

With `charisma = 5`, `tier = 1` the Toxicity Threshold is `floor(5 × (1 + 1)) = 10`.

**Below the threshold nothing is dealt.** `magic_toxicity = 4`, `amount = 3`: returns 0 and `magic_toxicity` becomes 7.

**Crossing the threshold deals nothing.** `magic_toxicity = 8`, `amount = 5`: returns 0 and `magic_toxicity` becomes 13. `magic_toxicity = 9`, `amount = 1`: returns 0, and the Creature, at 10, is now Oversaturated.

**At or over the threshold every point is dealt.** `magic_toxicity = 10`, `amount = 1`: returns 1, `magic_toxicity` becomes 11 and 1 Major Charisma Ability Damage is dispatched. `magic_toxicity = 11`, `amount = 4`: returns 4.

**An Oversaturated Creature is not healed.** A Spell with a heal and a Temporary HP Effect and 3 Magic Toxicity on a Creature over its threshold: no Effect lands, its toxicity rises by 3 and it takes 3 Charisma damage; the preview says the same and changes nothing. A Spell with Temporary HP alone lands.

**A channel goes by the cast.** A healing Spell takes its target to its threshold: its channel still heals on later turns. Cast on a target already there, it heals neither then nor when channeled.

**Toxicity Threshold with Tier Scaled false uses the attribute alone.** Config override `Toxicity Threshold.Tier Scaled: false`. Given `charisma = 9, tier = 3`: threshold = `floor(9 × 1) = 9`, not `36`.

**Each Tier adds the Charisma once more.** Given `charisma = 8`, Tier Scaled true: threshold = 8 at Tier 0, 16 at Tier 1, 24 at Tier 2, 32 at Tier 3.

**The Threshold is never less than its Minimum.** Given `charisma = 0, tier = 0`: `floor(0 × 1) = 0`, so the threshold is the Minimum, 1. Config override `Toxicity Threshold.Minimum: 0`: the threshold is 0.

**Magic Toxicity counter never goes negative.** Given `magic_toxicity = 2`, *Apply Magic Toxicity* with `amount = 0`: returns 0 and the counter stays at 2 (the call is structurally a no-op).

---

## Inflict Affliction

**Inflicting a new Affliction creates an entry at Potency 1 and schedules the next resolution.** Given no Afflictions, `current_round = 100`. *Inflict Affliction* `("bleeding", inflicter_tier = 2, current_round = 100)`: `bleeding` is created with `potency = 1`, `inflicting_tier = 2`, `next_resolution_round = 101` (round-frequency default; 100 + Frequency Rounds.round). It appears last in the order.

**Inflicting without current_round leaves the schedule null.** *Inflict Affliction* `("bleeding", inflicter_tier = 2)` (no `current_round`): entry created with `next_resolution_round = null`. The caller is responsible for any scheduling.

**Inflicting an existing Affliction accumulates Potency and leaves the schedule untouched.** Given `bleeding = {potency: 3, inflicting_tier: 1, next_resolution_round: 47}`. *Inflict Affliction* `("bleeding", inflicter_tier = 2, delta = 2, current_round = 80)`: `bleeding` becomes `{potency: 5, inflicting_tier: 2, next_resolution_round: 47}`. Re-inflicting does not reschedule.

**Inflicter Tier never decreases while the entry lives.** Given `bleeding = {potency: 1, inflicting_tier: 4}`. *Inflict Affliction* `("bleeding", inflicter_tier = 1)`: `potency` becomes 2; `inflicting_tier` stays at 4.

**Unknown Affliction names raise.** *Inflict Affliction* `("not_a_real_affliction", inflicter_tier = 0)`: raises an error. The Conditions State is unchanged.

**Day-frequency Affliction uses the configured day round count.** Given `current_round = 100` and `sleeping_sickness` (`save_frequency: "day"`). *Inflict Affliction* with `current_round = 100`: `next_resolution_round = 100 + 14400 = 14500`.

**Re-inflict after decay re-inserts at the end with fresh scheduling.** Given two Active Afflictions `[bleeding, common_venom]`. After a *Resolve Affliction* resolution decays `bleeding` to zero it is deleted; order becomes `[common_venom]`. A subsequent *Inflict Affliction* `("bleeding", inflicter_tier = 1, current_round = 200)` appends at the end: `[common_venom, bleeding]`, with the new `bleeding`'s `next_resolution_round = 201`.

---

## Resolve Affliction

**A clean save decays Potency by the default decay.** Given a Tier-3 Creature with `bleeding = {potency: 3, inflicting_tier: 1, next_resolution_round: 47}` and a save resolving to `dois = 0`. Decay `"tier"` = 3. New `potency = max(0, 3 − 3) = 0`. The entry is deleted.

**A failure raises Potency.** Given a Tier-1 Creature with `common_venom = {potency: 2}` (uses global defaults) and a save resolving to `dois = -1` (failures = 1). Decay = 1; Per Failure delta = 1. Net delta = 0. New `potency = 2`. Magnitude = `1 + floor(2 / 10) = 1`. Net Magnitude = 1. 1 point of Minor HP damage is dealt.

**A success reduces Potency and the effect's Net Magnitude.** Given a Tier-2 Creature with `bleeding = {potency: 12}` (Per Success `"tier"`, Per Failure 0) and a save resolving to `dois = 1`. Decay = 2; Per Success delta = `floor(1 × 2) = 2`. Net delta = −4. New `potency = 8`. Magnitude pre-save = `1 + floor(12 / 10) = 2`. Net Magnitude = `max(0, 2 − 1) = 1`. 1 point of Minor HP damage is dealt.

**A fully-saved resolution is a no-op for the effect.** Given Magnitude 1 and `successes = 3`: Net Magnitude = 0. No HP damage, no Ability Damage, no Named Effect — but Potency still evolves.

**Potency Save Penalty is appended as a Focus entry.** Given `bleeding = {potency: 25}`. Conditions appends `("Focus", −2)` (per the Potency Divisor of 10) to the Save Input's `modifiers` list **alongside** any existing Focus entry — Dice Resolution's per-type stacking handles "lowest negative wins."

**Resolution reschedules a survivor when current_round is supplied.** Given a Tier-1 Creature with `common_venom = {potency: 5, next_resolution_round: 100}` and a save resolving to `dois = -1`. Potency evolves to 5 (decay = 1, +1 failure). The Affliction survives. *Resolve Affliction* with `current_round = 100`: `next_resolution_round = 100 + 1 = 101` (round frequency).

**Resolution does not reschedule when current_round is omitted.** Same Creature. *Resolve Affliction* with no `current_round`: potency evolves as above but `next_resolution_round` stays at 100.

**Resolution advances one interval at a time after a time jump.** Given a surviving `bleeding = {potency: 5, next_resolution_round: 100}` (round frequency) and `current_round = 110` (time jumped +10). *Resolve Affliction* sets `next_resolution_round = 100 + 1 = 101` (advancing the previous value, not jumping to 111), so the Affliction is still due at round 110. Catching up to the jump takes one resolution per missed Round — eleven resolutions in total move the schedule past 110.

**A removed Affliction discards its scheduling.** Given `bleeding = {potency: 1, next_resolution_round: 47}` and a Tier-3 save resolving to `dois = 0`. Potency decays to 0; the entry is removed. The `next_resolution_round` is discarded along with it.

**Tier substitution applies floor to Tier 0.** Given a Tier-0 Creature with `bleeding = {potency: 1}` and a save resolving to `dois = 1`. Per Success `"tier"` substitutes 0.5; `floor(1 × 0.5) = 0`. Decay `"tier"` substitutes 0.5; `floor(0.5) = 0`. Net delta = 0. New `potency = 1`. The entry survives despite a successful save.

---

## List Pending Afflictions / Resolve Due Afflictions

**Pending list returns due Afflictions in insertion order.** Given three Active Afflictions:
- `bleeding`: `next_resolution_round = 100`
- `common_venom`: `next_resolution_round = 105`
- `sleep_venom`: `next_resolution_round = 100`

*List Pending Afflictions* with `current_round = 100`: returns `[bleeding, sleep_venom]` (insertion order; `common_venom` not yet due).

**Pending list filters out Afflictions with null scheduling.** Given two Active Afflictions, one with `next_resolution_round = null` and the other with `next_resolution_round = 50`. *List Pending Afflictions* with `current_round = 100`: returns only the second.

**Resolve Due Afflictions dispatches per-Affliction Save Inputs.** Given two due Afflictions `[bleeding, common_venom]` and a `save_input_provider` callable. *Resolve Due Afflictions* with `current_round = 100`: calls `save_input_provider("bleeding")`, resolves bleeding, then calls `save_input_provider("common_venom")`, resolves common_venom. Both survivors are rescheduled to `next_resolution_round = 101`. The returned list contains the two *Resolve Affliction* result structs in order.

**Resolve Due Afflictions sees Afflictions inflicted mid-call.** Given one due Affliction `bleeding`, whose effect dispatches to a callback that inflicts `common_venom` with `current_round = 99` (a round-frequency Affliction, so it schedules to `next_resolution_round = 100` and is immediately due). *Resolve Due Afflictions* with `current_round = 100`: resolves `bleeding`, then sees the newly-due `common_venom` and resolves it as well in the same call. Behavior matches a manual one-by-one loop that re-reads the pending list each iteration.

**Pending list is empty when nothing is due.** Given a Conditions Instance with two Active Afflictions, both scheduled in the future. *List Pending Afflictions* with `current_round` before both: returns `[]`. *Resolve Due Afflictions* returns `[]`.

---

## Apply Effect / Get Modifiers

**Apply Effect appends a new entry.** Given no Active Effects. *Apply Effect* with `target_key = "str", bonus_type = "Enhancement", amount = +2, source_id = "spell:bull_strength:7"`: `effects` has one entry. The omitted `ends_on_round` defaults to null and the omitted `metadata` defaults to `{}`.

**Apply Effect with the same Source ID overwrites in place.** Given one Active Effect with `source_id = "spell:bull_strength:7", amount = +2`. *Apply Effect* with the same Source ID and `amount = +4`: the existing entry is updated to `amount = +4`; no new entry is appended.

**Get Modifiers returns the largest positive and most-negative amount per type.** Given `effects = [`
  `(target_key: "str", type: "Enhancement", amount: +2, source_id: "a"),`
  `(target_key: "str", type: "Enhancement", amount: +4, source_id: "b"),`
  `(target_key: "str", type: "Enhancement", amount: −1, source_id: "c"),`
  `(target_key: "str", type: "Circumstance", amount: +1, source_id: "d")` `]`.
*Get Modifiers* for `target_key = "str"`: returns `[("Enhancement", +4), ("Enhancement", −1), ("Circumstance", +1)]`. The `amount = +2` Enhancement entry is shadowed by the `+4`; the lone Penalty on Enhancement contributes as-is; Circumstance has only a positive Amount so no negative entry is emitted.

**Get Modifiers filters by target_key.** With effects targeting `"str"` and `"dex"`: *Get Modifiers* for `"dex"` returns only the `"dex"` entries.

**Get Modifiers respects expiry when current_round is supplied.** Given an Active Effect with `ends_on_round = 5`. *Get Modifiers* with `current_round = 4`: the entry contributes. With `current_round = 5`: the entry is filtered out (expiry boundary is inclusive). With no `current_round` argument: the entry contributes regardless.

**Removing a stronger Effect promotes the survivor at lookup time.** Given two Enhancement positives on `"str"` of amounts +4 and +2. *Get Modifiers* returns the +4. After removing the source of the +4 (via *Remove Effects by Prefix* or a fresh *Apply Effect* with the same Source ID at amount 0), the next *Get Modifiers* returns the +2.

---

## Remove Effects by Prefix

**Prefix match removes every matching Effect.** Given `effects` containing four entries with `source_id` values `["equipment:char_42:belt:body", "equipment:char_42:ring:hand", "equipment:char_99:cloak:body", "spell:aid:7"]`. *Remove Effects by Prefix* with `prefix = "equipment:char_42:"`: removes the first two entries. Returns those two entries in their original order. The remaining `effects` is `[char_99's cloak, spell:aid:7]`.

**Prefix match is literal — no globbing.** Given `effects` with Source IDs `["equipment:char_42", "equipment:char_42:belt"]`. *Remove Effects by Prefix* with `prefix = "equipment:char_42:"`: removes only the second. The first does not start with that exact string (missing the trailing colon).

**No matching entries returns an empty list.** Given `effects` with `source_id = "spell:aid:7"` only. *Remove Effects by Prefix* with `prefix = "equipment:"`: returns `[]`. `effects` is unchanged.

---

## Break Free Conditions

**Only Effects the catalog marks.** A Creature carrying `prone` and `held` lists `held`, leaving nothing. One carrying `frozen` lists it, leaving nothing; `pinned` leaves `held`.

**The one that leaves no other action comes first.** A Creature carrying `held` and `pinned` lists `pinned`, then `held`.

**The turn count is reported.** `pinned` applied for 3 turns is listed with `turns_left = 3`; applied without turns, with none.

## Rerolls

**By scope tag.** A Creature carrying `full_concealment` and `partial_concealment` lists, for `attacks_against`, `full_concealment` reaching `successes` and `partial_concealment` reaching `criticals`; for `attack_checks` it lists nothing. A `blind` Creature lists `blind` reaching `successes` for `attack_checks`.

**Other Mechanics are not rerolls.** A Creature carrying only `dazzled` (a Modifier on `attack_checks`) lists nothing for `attack_checks`.

## Acid Counter

**Apply Acid Damage adds to the counter.** Given `acid_counter = 0`. *Apply Acid Damage* with `amount = 7`: counter becomes 7. Returns 7.

**Zero-or-negative apply is a no-op.** Given `acid_counter = 5`. *Apply Acid Damage* with `amount = 0`: counter stays at 5; returns 5. With `amount = -3`: same — counter stays at 5.

**Resolve Acid Turn Start halves then deals.** Given `acid_counter = 7`. *Resolve Acid Turn Start*: counter becomes `floor(7 / 2) = 3`; the Creature takes 3 Minor HP damage; the counter persists at 3. Returns 3.

**Clear Acid Counter empties it and deals nothing.** Given `acid_counter = 7`. *Clear Acid Counter*: counter becomes 0; no HP damage is dealt. Returns 7. Called again: returns 0.

**Counter dropping to zero is removed.** Given `acid_counter = 1`. *Resolve Acid Turn Start*: counter becomes `floor(1 / 2) = 0`; no Minor damage is dealt (zero is a no-op against the counters); counter is cleared.

---

## Mana

**Apply Mana Cost increments mana_spent up to Mana Max.** Given `mana_spent = 0, mana_max = 10`. *Apply Mana Cost* with `amount = 3, mana_max = 10`: returns 3; `mana_spent` becomes 3.

**Mana cost greater than available returns the actual spend.** Given `mana_spent = 8, mana_max = 10`. *Apply Mana Cost* with `amount = 5, mana_max = 10`: returns 2 (only 2 Mana were available); `mana_spent` becomes 10.

**Restore Mana decrements mana_spent toward zero.** Given `mana_spent = 5`. *Restore Mana* with `amount = 3`: returns 3; `mana_spent` becomes 2.

**Restore Mana floors at zero.** Given `mana_spent = 2`. *Restore Mana* with `amount = 5`: returns 2 (only 2 were spent and could be restored); `mana_spent` becomes 0.

**Set Mana Spent clamps to `[0, mana_max]`.** Given `mana_spent = 5`. *Set Mana Spent* with `amount = 100, mana_max = 12`: `mana_spent` becomes 12. *Set Mana Spent* with `amount = -3, mana_max = 12`: `mana_spent` becomes 0.

**Set Magic Toxicity sets the counter as written.** Given `magic_toxicity = 2` and a Toxicity Threshold of 5. *Set Magic Toxicity* with `amount = 9`: `magic_toxicity` becomes 9 and no Charisma Ability Damage is inflicted. With `amount = -4`: `magic_toxicity` becomes 0.

**Set Hit Point Damage sets one Severity as written.** Given `hp_damage = {minor: 3, major: 1}` and a Temporary HP grant of 5. *Set Hit Point Damage* with `moderate, 2`: `hp_damage = {minor: 3, moderate: 2, major: 1}` and the grant still holds 5. With `minor, 0`: the Minor counter is gone. With `major, -2`: the Major counter is gone. An unknown Severity raises.

**Set Affliction Potency changes an active Affliction and keeps its schedule.** Given `bleeding` at Potency 2, `inflicting_tier = 1`, `next_resolution_round = 7`. *Set Affliction Potency* with `bleeding, 5`, inflicter Tier 3: Potency 5, `inflicting_tier` still 1, `next_resolution_round` still 7. With `bleeding, 0`: the entry is removed.

**Set Affliction Potency inflicts what was not there.** No `bleeding` entry. *Set Affliction Potency* with `bleeding, 3`, inflicter Tier 2, `current_round = 4`: an entry at Potency 3 with `inflicting_tier = 2`, scheduled as *Inflict Affliction* schedules it from Round 4.

---

## Apply Natural Recovery

**Slow mode heals minor at the configured slow rate.** Given a Tier-1 Creature with `hp_damage = {minor: 5, moderate: 5, major: 1}`. *Apply Natural Recovery* with `recovery_ticks = 1, mode = slow, mana_max = 8, magic_toxicity_attribute_score = 4`: Heal Rate Tier 1 Minor slow `[1, 1]` → `floor((1 × 1) / 1) = 1` Minor healed. Moderate slow `[1, 7]` → `floor((1 × 1) / 7) = 0`. Major slow `[1, 30]` → 0. Final HP damage: `{minor: 4, moderate: 5, major: 1}`.

**Fast mode doubles the slow rate.** Same Creature, same starting damage. *Apply Natural Recovery* with `recovery_ticks = 1, mode = fast`: Minor fast `[2, 1]` → `floor((2 × 1) / 1) = 2` Minor healed. Moderate fast `[2, 7]` → 0. Major fast `[2, 30]` → 0. Final: `{minor: 3, moderate: 5, major: 1}`.

**Multiple Recovery Ticks accumulate.** Given Tier 1, `hp_damage = {minor: 10}`. *Apply Natural Recovery* with `recovery_ticks = 7, mode = slow`: Minor `[1, 1]` → `floor((1 × 7) / 1) = 7` healed. Final: `{minor: 3}`.

**Recovery Tick count smaller than tick_length heals zero.** Given Tier 0, `hp_damage = {minor: 5}`. *Apply Natural Recovery* with `recovery_ticks = 6, mode = slow`: Minor `[1, 7]` → `floor((1 × 6) / 7) = 0`. No healing — partial progress is not retained for a future call.

**Recovery Tick count equal to tick_length heals one.** Same setup, `recovery_ticks = 7`: `floor((1 × 7) / 7) = 1` Minor healed.

**Tier 0 Major is zero in both modes.** Given Tier 0, `hp_damage = {major: 5}`. *Apply Natural Recovery* with `recovery_ticks = 365, mode = fast`: Major `[0, 1]` → 0 healed. No matter how long a Tier 0 creature rests, the configured rate prevents any Major recovery.

**Heal caps at the current counter.** Given Tier 5, `hp_damage = {minor: 2}`. *Apply Natural Recovery* with `recovery_ticks = 1, mode = fast`: Minor `[10, 1]` would heal 10, but the counter is 2 — capped. Final: `{minor: 0}`.

**Mana restored by floor(mana_max / divisor) per Recovery Tick.** Given `mana_spent = 8, mana_max = 12`, Mana Per Recovery Tick Divisor = 4. *Apply Natural Recovery* with `recovery_ticks = 2`: per-Recovery-Tick = `floor(12 / 4) = 3`. Restored = `3 × 2 = 6`. New `mana_spent = max(8 − 6, 0) = 2`.

**Magic Toxicity decays by floor(attr / divisor) per Recovery Tick.** Given `magic_toxicity = 10`, `magic_toxicity_attribute_score = 9`, Magic Toxicity Per Recovery Tick Divisor = 4. *Apply Natural Recovery* with `recovery_ticks = 3`: per-Recovery-Tick decay = `floor(9 / 4) = 2`. Total decay = 6. New `magic_toxicity = max(0, 10 − 6) = 4`.

**Temporary HP clears regardless of duration.** Given `temporary_hit_points = {amount: 8, source_id: "s", ends_on_round: null}`. *Apply Natural Recovery* with any positive `recovery_ticks`: the grant is cleared to null. Permanent grants are not immune to natural-recovery clearing.

**Ability Damage heals FIFO across attributes.** Given Tier-0, `ability_damage[minor] = [("str", 2), ("dex", 1)]`. Ability Heal Rate Tier 0 Minor slow `[1, 7]`. *Apply Natural Recovery* with `recovery_ticks = 7, mode = slow`: `floor((1 × 7) / 7) = 1` Minor heal point. `str` (FIFO) absorbs it. Result: `[("str", 1), ("dex", 1)]`.

---

## Apply Named Effect

**Modifier mechanics are stored as Active Effects with per-mechanic Source IDs.** *Apply Named Effect* with `name = "dazzled", source_id = "spell:glitterdust:7", ends_on_round = 12`: looks up `dazzled` in `conditions_effect_names.yaml`, finds one `modifier` Mechanic (Circumstance Bonus Type, amount −1, applies to `[attack_checks, wis_skill_checks]`). One Active Effect is appended (or replaced) with `bonus_type = "Circumstance"`, `amount = −1`, `source_id = "spell:glitterdust:7:0"`. The `applies_to` tag list is stored on the entry as the Target Key context.

**Unknown Effect Names raise.** *Apply Named Effect* with `name = "not_a_real_effect"`: raises an error. No Active Effects are added.

**Re-applying the same Effect Name with the same Source ID overwrites every Mechanic slot.** Given `paralyzed` already applied with `source_id = "x"` (Mechanics 0 and 1). *Apply Named Effect* with `name = "paralyzed", source_id = "x"` again: the entries at `"x:0"` and `"x:1"` are overwritten in place; nothing is duplicated.

**Affliction-dispatched named effects use a deterministic Source ID.** When *Resolve Affliction* fires on `ghoul_paralysis` and dispatches to *Apply Named Effect*, the Source ID is `"affliction:ghoul_paralysis"`. A later re-resolution of the same Affliction overwrites the same slots.

**Turns and metadata ride on every Mechanic.** *Apply Named Effect* with `name = "stunned", source_id = "spell:x:stunned", turns = 2`: both of `stunned`'s Mechanics (the `set_value` and the `flag`) are stored with `turns_left = 2`. *Apply Named Effect* with `name = "burning", source_id = "dm:burning", metadata = {burning: 3}`: the stored Mechanic carries `metadata.burning = 3`.

---

## End Turn

**A Condition timed in turns lasts that many of the Creature's turns.** Given `stunned` applied with `turns = 2`. *End Turn*: nothing is removed, `turns_left` is 1, *Has Flag?* `no_main_actions` is still true. *End Turn* again: both Mechanics are returned as removed and the flag is gone.

**Untimed entries are left alone.** Given `prone` applied without `turns` and `dazzled` applied with `ends_on_round = 9`. *End Turn* any number of times: both stay.

---

## Pass Time

**An Effect on the clock ends when the clock reaches it.** Given Creature A with an Active Effect `ends_on_round = 110`. *Pass Time* with `current_round = 109, rounds = 9`: nothing is removed. *Pass Time* with `current_round = 110, rounds = 1`: the Effect is removed and returned under A.

**Each Round is a turn.** Given `dazzled` applied to A with `turns = 3`. *Pass Time* with `rounds = 2`: `turns_left` is 1. *Pass Time* with `rounds = 1`: it is removed. Given `stunned` applied to B with `turns = 2`: one *Pass Time* with `rounds = 5` returns both of its Mechanics as removed.

**No Rounds, no turns.** Given `dazzled` applied with `turns = 1`. *Pass Time* with `rounds = 0` (a fight ended and the clock did not move): it stays.

**Untimed entries are left alone.** Given `prone` applied without `turns` or `ends_on_round`. *Pass Time* with any `current_round` and `rounds`: it stays, and nothing is returned.

**Every Creature with recorded Conditions.** Given A and B, each with an Active Effect `ends_on_round = 5`. *Pass Time* with `current_round = 5, rounds = 1`: both are removed.

**`except` waits for its own turns.** The same, A also carrying `dazzled` with `turns = 1`, and `except = [A]`: B's Effect is removed and returned; A keeps both of its own.

---

## Has Flag? / Adjust Value / Burning Amount

**Flags.** `distracted` carries `single_main_action` and `cannot_react`; `nauseated` carries `single_main_action`, `move_only` and `cannot_react`; `stunned` carries `no_main_actions`; `paralyzed` carries `cannot_act` and `helpless`; `frozen` and `pinned` carry `helpless`, `break_free_only` and `cannot_react` with no `cannot_act`; `casting` carries `cast_only` and `cannot_react`. A baseline Creature carries none.

**The catalog's second spellings are read.** With `stunned` applied, *Adjust Value* `combat_pool, 6` returns 0 (the entry sets `combat_dice` to 0). With `hampered` applied, *Adjust Value* `speed, 30` returns 15 (the entry halves `movement`).

**Major damage takes Combat Pool dice.** With 3 Major damage, *Adjust Value* `combat_pool, 16` returns 10; with 9 it returns 0. Minor, Moderate and Major Ability Damage change nothing. With 3 Major damage and `winded`, 16 returns 6: fatigue first takes 4, then the damage 6. *Adjust Value* `speed, 30` returns 30.

**Several fires burn as the highest.** With Burning 2 and Burning 3 applied under different Source IDs, *Burning Amount* is 3. With no Burning Effect it is 0.

**Active Conditions.** With `stunned` applied for 2 turns and Burning 3 applied untimed, *Active Conditions* returns `{name: stunned, turns_left: 2}` and `{name: burning, turns_left: null, burning: 3}`.

---

## Regenerate Turn

**Minor every turn, 1 Moderate on every fifth.** Given `hp_damage = {minor: 20, moderate: 3}`. *Regenerate Turn* with `minor_amount = 2`, four times: `minor` is 12, `moderate` is 3. A fifth time: `minor` is 10 and `moderate` is 2. The turn count is back at 0.

**Each Severity mends only its own counter.** Given `hp_damage = {minor: 1, moderate: 4}`. *Regenerate Turn* with `minor_amount = 3`: `minor` is 0, `moderate` is still 4 — nothing cascades.

**Suppressed turns bank nothing.** Given `hp_damage = {minor: 10, moderate: 2}` and an unhealed fire wound. *Regenerate Turn* five times: nothing mends. Once the wound is healed, the next *Regenerate Turn* mends Minor only — the Moderate of the suppressed interval is not owed.

---

## Regenerate Hourly Majors

All with 600 Rounds in an hour.

**Each hour cures blindness.** Given `blind`, and an hour come due: `blind` is gone. With an unhealed fire wound it stays.

**The first call starts the count.** Given `hp_damage = {major: 3}` and no `regen_major_round`. *Regenerate Hourly Majors* at Round 1000: nothing mends and `regen_major_round` is 1600.

**A whole hour mends 1 Major.** Given `hp_damage = {major: 3}` and `regen_major_round = 1600`. At Round 1599: nothing mends. At Round 1600: `major` is 2 and `regen_major_round` is 2200. Asked again at Round 1600: nothing more.

**Several hours are caught up at once.** Given `hp_damage = {major: 5}` and `regen_major_round = 600`. At Round 1800: the hours due at 600, 1200 and 1800 mend 3, and `major` is 2.

**The wait that starts the count is counted.** Given `hp_damage = {major: 3}` and no `regen_major_round`. At Round 2200 with `since = 1000`: the hours due at 1600 and 2200 mend 2, and `regen_major_round` is 2800.

**A suppressed hour is not owed.** Given `hp_damage = {major: 3}`, `regen_major_round = 100` and an unhealed fire wound. At Round 700: nothing mends and `regen_major_round` is 1300.

**A clock set back.** Given `regen_major_round = 90000`. At Round 1000: nothing mends and `regen_major_round` is 1600.

**Every clock movement outside a fight.** A Troll (`regeneration`) and a Fighter each carry 5 Major Damage. A wait of an hour less a Round: the Troll's is 5. One Round more: 4. A wait of two hours: 2. A night's rest instead: 0. The Fighter's is 5 throughout.

**A Combatant waits for its own turns.** The Troll is in a fight that is on while the clock passes its hour: its Major Damage is 5 until its next turn begins, then 4.

---

## Clear Expired Effects

**Active Effects past their expiry are removed.** Given `effects` containing entries with `ends_on_round` values `[3, 5, null, 10]`. *Clear Expired Effects* with `current_round = 5`: removes the entries with `ends_on_round` 3 and 5 (boundary inclusive). The entry with `null` and the entry with 10 remain.

**Expired Temporary HP is cleared and its pool lost.** Given `temporary_hit_points = {amount: 6, source_id: "s", ends_on_round: 4}`. *Clear Expired Effects* with `current_round = 4`: the grant clears to null. The 6 absorbed-pool points are discarded (no rebate).

**Permanent entries are never cleared by expiry.** Given an Active Effect with `ends_on_round = null`. *Clear Expired Effects* with any `current_round`: the entry stays.

---

## Dead?

**HP track triggers death at the threshold.** Given `max_hit_points = 20`, Death Multiplier = 2.0, and `hp_damage` summing to 40 across all Severities. *Dead?*: returns `true`. With `hp_damage` summing to 39: returns `false`.

**Fractional Death Multiplier scales the threshold.** Config override `Death Multiplier: 1.5`. Given `max_hit_points = 20`: HP threshold = `floor(1.5 × 20) = 30`. *Dead?* returns `true` at `hp_damage` summing to 30, `false` at 29.

**Any single attribute crossing the threshold triggers death.** Given `attribute_score("str") = 5`, Death Multiplier = 2.0, and `ability_damage` summing 10 against `str` across Severities. *Dead?*: returns `true`. Other attributes are below their thresholds — the rule is "any single attribute".

**Toxicity track triggers death at the threshold.** Given a precomputed Toxicity Threshold of 4, Death Multiplier = 2.0, and `magic_toxicity = 8`. *Dead?*: returns `true`. At `magic_toxicity = 7`: returns `false`.

**A cap of zero kills nobody.** Given a Toxicity Threshold of 0, an `attribute_score("str")` of 0 and no damage or toxicity at all. *Dead?*: returns `false`.

**Death triggers on the first track to hit.** Given a Creature with HP track at 90% of its threshold and Toxicity at the threshold. *Dead?*: returns `true`. The check is a disjunction over the three tracks.


---

## Attributes at zero

**Charisma at zero leaves a Creature unconscious.** Given `attribute_score("cha") = 3` and Ability Damage to `cha` of 2 Minor and 1 Major. *Attributes At Zero*: `[cha]`. *Zero Effects*: `cha → [unconscious]`. *Creature Can Act?*: `false`. *Dead?*: `false` (the cap is 6). With 2 Ability Damage in all: nothing is at zero and the Creature can act.

**Any mental attribute at zero leaves a Creature unconscious.** Given `attribute_score("int") = 4` and 4 Ability Damage to `int`: *Zero Effects*: `int → [unconscious]`, and the Creature cannot act. The same for `wis`.

**Strength or Dexterity at zero leaves a Creature prone and paralyzed.** Given `attribute_score("str") = 4` and 4 Ability Damage to `str`. *Attributes At Zero*: `[str]`. *Zero Effects*: `str → [prone, paralyzed]`. The Creature cannot act. The same for `dex`. Config override `Attributes At Zero: { str: [prone] }`: `str → [prone]`, and it can act (prone carries no `cannot_act`).

**Constitution at zero kills.** Given `attribute_score("con") = 4` and 4 Ability Damage to `con`: *Dead?* is `true` and the Creature cannot act. With a score of 5: `false`. With no `con` passed (an Undead): `false`.

**Modifiers Against.** A Creature carrying `prone`: for `melee`, `[Circumstance, +2, prone]`; for `ranged`, `[Circumstance, -2, prone]`. Carrying `held`: `[Circumstance, +2, held]` for both. Carrying `frozen`, `pinned`, `paralyzed` or `unconscious` alone: nothing, for either kind (they are Helpless instead). A baseline Creature: nothing.

**Modifiers Against, attribute at zero.** Given `attribute_score("str") = 4` and 4 Ability Damage to `str`, and no Effect applied: for `melee`, `[Circumstance, +2, prone]`; for `ranged`, `[Circumstance, -2, prone]`.

**Helpless?** A baseline Creature: false. Carrying `asleep`, `paralyzed` or `unconscious`: true. Carrying `prone`, `held` or `stunned`: false. Dying: true. Strength or Dexterity at zero: true.

**Toxicity past the Threshold costs Charisma until the Creature drops.** Given `charisma = 2, tier = 1` (threshold 4) and `magic_toxicity = 4`. *Apply Magic Toxicity* with `amount = 2, kind = forced`: 2 Charisma damage, so Charisma is at zero and the Creature cannot act; `magic_toxicity = 6` is short of the Toxicity cap `floor(2 × 4) = 8`, so it is not Dead. With `amount = 1`: 1 Charisma damage, and it can still act.

---

## Serialization

**Round-trip preserves field shapes.** Given a populated Conditions State (some HP damage, two Active Afflictions with `next_resolution_round` set, one Temporary HP grant, three Active Effects, non-zero Acid Counter and Shock). *Save State* produces a dict; *Load State* on the dict restores an equivalent instance. Iteration order of `ability_damage`, `afflictions`, and `effects` is preserved.

**Turn counts round-trip.** A state holding `regen_turns = 3` and a Named Effect Mechanic with `turns_left = 2` and `metadata = {burning: 3}` saves and loads to the same values. `regen_turns` is left out of the saved dict at 0.

**Load State rejects malformed input.** Given a state dict with `hp_damage.minor = -1` or a Severity key not present in `Severities`: *Load State* raises rather than silently coercing. The previous in-memory state is left unchanged.

**Load State accepts a missing next_resolution_round.** A serialized Active Affliction without `next_resolution_round` (or with `next_resolution_round: null`) loads with that field null. Pending Afflictions / Resolve Due Afflictions ignore it until the caller schedules it.

**Load State fills defaults for omitted Conditions State fields.** Given the input dict `{}`: *Load State* produces an instance with `hp_damage` empty (all Severity counters treated as zero), `ability_damage` empty, `temporary_hit_points = null`, `mana_spent = 0`, `magic_toxicity = 0`, `shock = 0`, `acid_counter = 0`, `afflictions` empty, `effects` empty. Every field has a documented default; an empty dict represents a Creature with no Conditions state.

**Load State fills defaults for omitted Active Effect fields.** A serialized Active Effect that omits `ends_on_round` and `metadata` loads with `ends_on_round = null` (permanent) and `metadata = {}`.

**Load State fills defaults for omitted Temporary HP Grant fields.** A serialized Temporary HP Grant that omits `ends_on_round` loads with `ends_on_round = null` (permanent until explicitly removed).
