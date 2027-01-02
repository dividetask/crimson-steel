# Encounter — Tests

Externally-observable behavior of the Encounter domain's public entry points. Each section is a public entry point or a closely related cluster. Today every entry point is part of the Combat mode; Downtime and Travel tests will be added when those modes are designed.

## Test config

Tests use the defaults from `encounter_config.yaml` unless noted:

- Initiative Attribute = `wis`, Initiative Divisor = 2.
- Combat Pool Attribute = `wis`, Combat Pool Step = 5, Combat Pool Martial Multiplier = 4. Budget = `floor(((martial_ranks * Combat Pool Martial Multiplier) + wis) / Turns Per Round[tier])`.
- Turns Per Round = `[1, 1, 1, 2, 4, 8]`.
- Free Action Minimum = 0, Reaction Action Minimum = 2, Bonus Action Minimum = 2, Main Action Minimum = 4.
- Main Actions Per Turn = 2.
- Draw Cost = 1, Move Cost = 4, Retarget Cost = 4.
- Break Free Successes = 2.
- Turns Kept = 10.
- Flatfooted Bonus = `{Circumstance, +1}`, Unaware Bonus = `{Circumstance, +2}`, Helpless Bonus = `{Circumstance, +3}`.
- Inherent Damage Reduction Per Tier = 5.
- Falling Damage Per 10 Feet = 2, Falling Damage Distance Step = 10, Falling Damage Threshold = 5, Falling Damage Bleed Constant = 0.
- Burst Radius Feet = 5, Sneak Attack Range Feet = 30, Rage Exhaustion Minutes = 10.
- Cone Angle = 90 (`atlas_config.yaml`).

Every test assumes Chronicle is present and `creature_lookup` resolves each Combatant's underlying Creature. Dice Resolution behavior is exercised through Combat — tests state rolled dice values rather than calling the random source.

## Start Combat

**Inactive state has nullable counters.** Before any *Start Combat* call: `time_ticks_per_round = null`, `time_tick = null`, `combat_anchor = null`, `acting_combatant_id = null`, `combatants = []`. *Is Stale?* returns `false`.

**Start Combat sets Time Ticks Per Round to the highest tier.** Inputs: three Combatants with Tiers 1, 3, 4. Defaults give Turns Per Round of `[1, 2, 4]` for those tiers; max is 4. After Start Combat: `time_ticks_per_round = 4`, `tick = 1`, `combat_anchor` = Chronicle's current Timestamp at call time, `elapsed_time_ticks = 0`, `acting_combatant_id = null`, `dm_luck_points = 0`. Each Combatant has its `time_tick_schedule` precomputed.

**Start Combat does not roll Initiative.** After Start Combat every Combatant has an empty `initiative_string`. The caller follows up with *Reroll Initiative* to populate them.

**Time Tick Schedule examples** (with Time Ticks Per Round = 4):
- Tier 1 Combatant (T = 1): `[2]`.
- Tier 3 Combatant (T = 2): `[1, 3]`.
- Tier 4 Combatant (T = 4): `[1, 2, 3, 4]`.

**Tier beyond Turns Per Round is an error.** Inputs include a Tier 6 Combatant with the default `[1,1,1,2,4,8]` (length 6, indices 0..5). Start Combat returns an error sentinel; no state is persisted. The campaign config must extend Turns Per Round before high-Tier Combatants enter Combat.

## End Combat

**End Combat notifies the post-combat consumer.** End Combat is called with three Combatants present. The post-combat consumer (Equipment / Loot — target domain pending) receives a list of three entries, each carrying the Combat ID and Creature ID. After the notification: the Combat-mode fields are cleared (`time_ticks_per_round = null`, etc.), each of the three has an empty `initiative_string` and a full Combat Pool (`combat_pool_spent = 0`), and all three are still Combatants.

**End Combat does not end Concentrations.** A Combatant carrying two Concentration entries calls End Combat. State is cleared; no end-of-spell notification fires for either entry. Combat does not own how Concentrations behave once the fight is over.

## Add / Remove Combatant

**Add Combatant raising Time Ticks Per Round triggers Time Tick Schedule recompute.** Active Combat with Tiers `[0, 0]` (Time Ticks Per Round = 1). Adding a Tier-3 Combatant raises Time Ticks Per Round to 2. After the call: the two Tier-0 Combatants' Time Tick Schedules recompute to `[1]` (T = 1 at R = 2), and the Tier-3 Combatant (T = Turns Per Round\[3\] = 2) gets `[1, 2]` per the floored-midpoint formula.

**A newcomer rolls Initiative when the Round ends.** A Combatant added in an active Combat has an empty `initiative_string` and no turn. When the Round's last turn ends it rolls, and takes its place in the order; existing Combatants' `initiative_string` values are unchanged.

**Remove Combatant lowering Time Ticks Per Round triggers Time Tick Schedule recompute and tick clamp.** Active Combat with Tiers `[0, 4]` and `tick = 3`. Removing the Tier-4 Combatant drops Time Ticks Per Round to 1 and `time_tick` clamps to 1 (the new max). The remaining Combatant's Time Tick Schedule becomes `[1]`.

**Remove Combatant clears their Granted Actions.** Combatant 5 has a Granted Action `{combatant_id: 5, ...}` and another Granted Action with `eligible_targets: [5]`. Removing Combatant 5 drops both Granted Actions.

**Remove Combatant ends their Concentration entries.** Removed Combatant has two Concentration Entries. Both source domains receive an end-of-spell notification; entries are dropped.

## Set PC Exclusions

**The supplied list replaces the existing list wholesale.** Combat State has `excluded_pcs = ["7"]`. *Set PC Exclusions* with `["10"]`: `excluded_pcs` becomes `["10"]` (PC `7` is no longer excluded).

**Non-PC Creature IDs are rejected.** *Set PC Exclusions* with `["100"]` (creature `100` is tagged `enemy_template`, not `player_character`): rejected with a non-PC-ID error. `excluded_pcs` is unchanged.

**Unknown Creature IDs are rejected.** *Set PC Exclusions* with `["9999"]` (no such creature): rejected. `excluded_pcs` is unchanged.

**Newly-excluded PC currently in the roster is removed.** Active Combat has Combatant `{id: 8, creature_id: "10"}` for Pippin. *Set PC Exclusions* with `["10"]`: the roster no longer contains a Combatant whose `creature_id = "10"`. Time Ticks Per Round is recomputed (the Combatant's Tier may have contributed) and time-tick schedules are recomputed accordingly. *Remove Combatant*'s standard side effects (Granted Actions cleanup, Concentration end-notify, `acting_combatant_id` reset if matched) apply.

**Newly-unexcluded PC is NOT auto-added by this entry point.** Combat State has `excluded_pcs = ["10"]` and no Combatant for Pippin. *Set PC Exclusions* with `[]`: `excluded_pcs` becomes `[]`. The Combatant list is unchanged — re-adding excluded PCs is the consuming page's render-time reconciliation, not this entry point's job.

**Empty list clears all exclusions.** Combat State has `excluded_pcs = ["7", "10"]`. *Set PC Exclusions* with `[]`: `excluded_pcs` becomes `[]`. Combatants for `7` and `10` (if any) are NOT touched (they were already in the roster, which means they were already considered in-combat; clearing exclusions only affects future render-time reconciliation).

**Empty list with currently-excluded-and-absent PCs leaves the roster untouched.** Combat State has `excluded_pcs = ["10"]`, no Combatant for Pippin. *Set PC Exclusions* with `[]`: list cleared; Combatant list still has no entry for Pippin. The consuming page's next render adds Pippin via *Add Combatant*.

**`excluded_pcs` persists across End Combat.** Active Combat with `excluded_pcs = ["10"]`. Call *End Combat*: the Combat-mode fields are wiped (time ticks, Initiative, etc.) but `excluded_pcs` remains `["10"]`. The next *Start Combat* sees the same exclusion set — sitting out persists across fights.

**`excluded_pcs` is unaffected by Add Combatant.** Active Combat with `excluded_pcs = ["10"]`. The DM manually calls *Add Combatant* with `creature_id = "10"` (override). The Combatant is added; `excluded_pcs` is unchanged. The next render-time reconciliation will respect `excluded_pcs` only for PCs *missing* from the roster — Pippin is now present, so reconciliation leaves him alone.

## Reroll Initiative

**Reroll Initiative with no parameters rolls every Combatant.** Dice are rolled (count from `floor(wis / 2)`), sorted descending, and encoded per the Dice Result String entry point in dice resolution. Test injects rolled dice `[8, 6, 5, 3]`; `initiative_string` becomes `"8653"`.

**`missing_only` skips Combatants who already rolled.** Two Combatants present — Combat ID 1 with `initiative_string = "X8"`, Combat ID 2 with `initiative_string = ""`. Reroll Initiative with `missing_only = true`: ID 1 keeps `"X8"`; ID 2 rolls and gets a new `initiative_string`.

**`prerolled_initiatives` overrides the roll.** Reroll Initiative with `prerolled_initiatives = {3: "X95"}`. Combatant 3's `initiative_string` becomes `"X95"` without any dice being rolled. Other Combatants roll normally.

**`prerolled_initiatives` wins over `missing_only`.** Combatant 1 has `initiative_string = "X8"`. Reroll Initiative with `missing_only = true, prerolled_initiatives = {1: "987"}`. Combatant 1's `initiative_string` becomes `"987"` — the explicit preroll overrides the missing-only filter.

**Positive Initiative Luck rerolls the lowest non-Ace dice.** Initial dice `[10, 6, 5, 2]`, `luck = 2`. The lowest two non-Ace dice (5 and 2) are rerolled. The 10 is skipped (already an Ace). If the rerolls produce 7 and 9, the resulting sorted dice are `[10, 9, 7, 6]`.

**Negative Initiative Luck rerolls the highest non-Failure dice.** Initial dice `[9, 8, 1]`, `luck = -2`. The two highest non-Failure dice (9 and 8) are rerolled. The 1 is skipped (already Failure). If the rerolls produce 4 and 3, the resulting sorted dice are `[4, 3, 1]`.

**Positive Initiative Insight prefers a die that becomes an Ace.** Initial dice `[6, 4]`, `insight = 4`. Both dice could reach 10 (4 + 4 = 8, no; 6 + 4 = 10, yes). Pick the *lowest* qualifying die — the 4 fails the qualifier, the 6 succeeds. Result: `[10, 4]`. (When `insight = 4` and both dice would qualify, lowest qualifying wins.)

**Positive Initiative Insight with no Ace-capable dice falls back to the highest non-Ace die.** Initial dice `[10, 5, 3]`, `insight = 1`. None of `5+1`, `3+1` reach 10; the 10 is already an Ace. Fallback: raise the highest non-Ace die, which is 5. Result: `[10, 6, 3]`.

**Negative Initiative Insight lowers the highest die, clamped at 1.** Initial dice `[7, 4]`, `insight = -3`. Highest is 7; lower to 4. Result: `[4, 4]`. With `insight = -8`: 7 lowered, clamped to `max(1, 7-8) = 1`; result `[4, 1]`.

## Round label for the Combat Tracker UI

`../ui/encounter_initiative_stub.md` shows a `Round N` label (with an `s/TPR` sub-tick suffix when Time Ticks Per Round > 1). The label is derived from `time_ticks_per_round` and a cumulative tick count `cumulative = elapsed_time_ticks + 1` (1-based — `cumulative = 1` is the very first tick of Round 1).

Formula:

```
round    = floor((cumulative - 1) / time_ticks_per_round) + 1
sub_tick = (cumulative - 1) mod time_ticks_per_round
label    = (time_ticks_per_round == 1) ? "Round R" : "Round R s/TPR"
```

Cases:

- **TPR = 1, Round = 5** → label `Round 5`. The sub-tick row is suppressed because every Combatant takes exactly one turn per Round.
- **TPR = 2, cumulative = 1** → `Round 1 0/2`. Combat has just started; no sub-tick has fired yet.
- **TPR = 2, cumulative = 2** → `Round 1 1/2`. The first sub-tick of Round 1 has fired; the second is the active one.
- **TPR = 2, cumulative = 10** → `Round 5 1/2`. Four full rounds of two sub-ticks each (8 cumulative ticks) plus the second sub-tick of Round 5 → cumulative 10.

## Advance Turn / Advance Time Tick

**Advance Turn moves to the next Acting Combatant.** Time Tick has three Acting Combatants sorted A, B, C by Initiative; `acting_combatant_id` = A. After one Advance Turn: `acting_combatant_id` = B. After two more Advance Turns: pointer falls off the end → Combat calls Advance Time Tick → `acting_combatant_id` = the first Acting Combatant of the new Time Tick.

**Advance Turn applies Per-Turn Cleanup to the outgoing Combatant.** The outgoing Combatant's `luck_points` is left as it is (*Luck Points*, below). The Combat Pool is **not** refilled by cleanup — `combat_pool_spent` is left untouched (the pool refills at the start of a turn, not the end).

**With every die level, more dice act first.** Combatants with `initiative_string` `"86"`, `"865"` and `"87"`: the order is `"87"`, `"865"`, `"86"`, whatever their Combat IDs. *Fudged Initiative* builds its order the same way.

**Initiative ties break by Combat ID.** Acting Combatants at the current Time Tick include two Combatants with `initiative_string = "97"`, IDs 5 and 12. The sorted order is `[5, 12]` — ascending Combat ID breaks the tie. Advance Turn from `acting_combatant_id = 5` moves to `acting_combatant_id = 12`.

**Advance Time Tick wrapping the Round notifies Chronicle.** Active Combat with `time_ticks_per_round = 4`, `tick = 4`. Advance Time Tick sets `tick = 1`, calls Chronicle's *Advance current Timestamp* with `rounds = 1`, increments `elapsed_time_ticks` by 1.

**Advance Time Tick wrapping the Round triggers Per-Round Cleanup.** Per-Round Cleanup runs cleanly with no Concentration housekeeping (per-turn channel tracking is handled by Per-Turn Cleanup).

## Back A Turn

**Nothing to go back to before a turn has ended.** A Combat that has just started: *Back A Turn* changes nothing and says there is no turn to go back to.

**Only the turn and the Main Actions change.** A has spent 5 Combat Pool dice and both Main Actions, and holds a Concentration it has not channeled this turn. *Advance Turn* ends the Concentration and passes the turn to B, whose turn starts. *Back A Turn* with nothing else done: `acting_combatant_id` = A, `turn_started` true, both Main Actions left, its pool still short those 5 dice, the Concentration still ended; `turn_returns` = [B, started].

**So it is once something has happened.** As above, but B spends 3 dice and A takes damage before *Back A Turn*: A's damage, B's pool, Main Actions and `turn_started` are unchanged; a Token moved since stays where it is.

**A Condition that limits Main Actions limits those given back.** A is `distracted` when *Back A Turn* gives it the turn: it has one Main Action.

**The end of a Round stays passed.** The last Acting Combatant of the last Time Tick ends its turn: the Round and Chronicle's Timestamp move on. *Back A Turn* leaves both where they are, and that Combatant's next *Advance Turn* does not move them again.

**An Automate Turn is given back started.** B's turn is automated. *Back A Turn*: B is the Acting Combatant, its turn started, with its Main Actions; the Saves that landed are not rolled again.

**Ending the turn given back returns to who was up.** A holds two Concentrations, both channeled before its turn ended. After the *Back A Turn* above, A channels one of them again. *Advance Turn*: Conditions' end of turn has run once for A, not twice; both Concentrations are still held, neither marked channeled; `time_tick` and the Round have not moved; `acting_combatant_id` = B, its turn under way with the pool it had; `ended_turns` = [A]; `turn_returns` is empty.

**Who was up had not started.** *Advance Turn* passes the turn to B, and a Save is rolled for B's turn. *Back A Turn*, then *Advance Turn*: B is the Acting Combatant, its turn still waits for *Start Turn*, and the Save is still rolled.

**The turn that ended closed the Round.** C, last in the Round, ends its turn; A's turn in the new Round is started and A spends 2 dice. *Back A Turn* gives the turn to C; *Advance Turn* returns it to A with the pool it had: the Round and `elapsed_time_ticks` move neither time. Later in that Round C's own turn waits for *Start Turn* like any new turn.

**Its own next turn is the one waiting.** A Combatant with two turns in a row has ended the first; the second waits to be started. *Back A Turn*: it acts, its turn started, its Main Actions back, its Combat Pool as it stands. *Advance Turn*: it is still the Acting Combatant, waiting for *Start Turn* again, and no Time Tick has passed. Once that turn is started there is no turn to give back.

**One turn a press.** A, then B, end their turns, and C's is started. *Back A Turn* gives the turn to B, a second to A, a third changes nothing. *Advance Turn* then gives it to B, then to C, each with its turn started.

**No more than `Turns Kept` are held.** With `Turns Kept` = 2, after three turns have ended `ended_turns` holds the last two.

**The Dead.** No turn is given back to a Combatant that has died since its turn ended. A Combatant waiting in `turn_returns` that has died is passed over when the turn given back ends: the next Combatant in the order acts. One removed from the Combat is skipped the same way, and the Combatant whose turn was given back is still not ended twice.

**A Rend held during the turn given back lands when it ends.**

**Forgotten.** *End Combat*, and *Start Combat*, empty `ended_turns` and `turn_returns`. With a turn given back, the Game Master names a third Combatant by hand: `turn_returns` is empty, and that Combatant's *Advance Turn* carries the order on from it.

**Saved.** A Combat State saved with a turn given back and loaded again returns the turn, when it ends, to who was up.

**Turns Before counts who waits.** W and G act in both Time Ticks of a Round, S after them in the first only. G closes the Round; W's turn in the new Round is started; *Back A Turn* gives the turn to G. *Turns Before* for W = [G]; for S = [G, W, G]: G's turn given back, W, then G's own turn.

## Is Stale?

**Is Stale returns false when expected and actual Round agree.** `combat_anchor.round_of_day = 100`, `elapsed_time_ticks = 8`, `time_ticks_per_round = 4`. Expected Round = `100 + floor(8 / 4) = 102`. Chronicle's Current Round = 102. Result: `false`.

**Is Stale returns true when Chronicle moved further.** Same setup, but Chronicle's Current Round = 110 (someone called *Advance Time* between Combat time ticks). Result: `true`.

**Is Stale handles Day rollover.** Anchor has `round_of_day = Rounds Per Day - 2`, `day_index = 50`, `elapsed_time_ticks = 12`, `time_ticks_per_round = 4` → expected Round crosses one Day boundary. Chronicle's Timestamp must match the post-rollover values for `false`; deviation in either field returns `true`.

## Resolve Attack payload

`Encounter::State#resolve_attack_payload` consumes the JSON the JS turn flow emits to `/encounter/resolve_attack` (shape in `../ui/turn_action_stub.md` under *Confirm payload*). The handler spends Combat Pool for every participant, sums Supporting DoIS minus Hindering DoIS (per *Check Resolution*), and applies damage when the net DoS reaches the Default Success Threshold (the attack hits). With that threshold at 2, a net DoS of 1 is a miss: no damage, bleed or poison, `hit: false`.

**Spend reaches every participant.** Payload picks attacker dice = 4 with weapon Speed 2, defender dice = 3 with defense Speed 1, two ally reactions of 2 dice each (Reaction Speed 1). The Combat Pool cost of a Roll is the flat Speed surcharge plus one per die rolled — `Speed + dice`, not `Speed × dice`. After resolve:
- Attacker's `combat_pool_spent` increments by `2 + 4 = 6`.
- Defender's `combat_pool_spent` increments by `1 + 3 = 4`.
- Each ally's `combat_pool_spent` increments by `1 + 2 = 3`.

**Defense `choice: "none"` skips the defender's Combat Pool.** Payload defense = `{"choice": "none"}`. The defender's `combat_pool_spent` is unchanged; no Hindering Roll is summed.

**Net DoS sums Supporting minus Hindering.** Rolls: attacker `successes: 5`, ally reaction `successes: 1`, defender defense `successes: 3`. Net DoS = `5 + 1 − 3 = 3`. Damage applied = `weapon.damage_bonus + net_dos`.

**Negative net DoS deals no damage.** Attacker `successes: 2`, defender `successes: 4`. Net DoS = `−2`. No damage is dispatched. The endpoint still records the spends and returns `damage: 0`.

**Damage routes through apply_damage.** Resolved damage is dispatched to `apply_damage(target_id, damage, "physical")`. Per Severity Calculation, that bucket-sorts the raw damage into the `{minor, moderate, major}` Severity Map and forwards to `Conditions.apply_hit_point_damage`. The endpoint returns `severity_map` so the client can update the tracker.

### Weapon enhancement and enchantment

The attack carries an `enchant` Roll (the weapon's X extra dice) and the weapon its `bonus_damage` (Competency + X) and `enchantment` (`../equipment/equipment_design.md` → *Enhancement and Enchantment*). Examples: base 2, bonus 3, attacker 2 Successes, extra dice faces `[7, 10]` at TN 6 (3 Successes).

**Untyped: everything is physical.** Net 5; damage `2 + 3 + 5 = 10`; no `enchantment` outcome.

**Typed: bonus converts, flavored Successes deal typed damage only.** Flaming: physical `2 + (5 − 3) = 4`; fire `3 + 1 + 2 = 6` as its own Severity Calculation, which adds fire's `damage_bonus`: 7.

**Merciful:** `2 × (3 + 3) = 12` Shock instead of typed damage.

**Vicious:** demonic damage forced Major; each `1` on the attacker's or extra dice deals 1 minor to the wielder.

**Glorious:** the flavored dice's damage is doubled; the builder rolls them only against a higher-Tier target.

**DM overrides** (`enchant_damage`, `shock`, `self_damage`) replace the computed amounts. **A preview applies nothing; a miss deals no enchantment damage.**

### Tier Mismatch weapon damage reduction

**Higher-Tier defender reduces weapon damage.** Attacker Tier 0 hits a Tier 2 defender for a pre-reduction `11` (base 10 + net 1). With the default `Inherent Damage Reduction Per Tier: 5`, the Tier Mismatch Inherent damage reduction `5 × Δ` (Tier 0 = 0.5) removes `floor(5 × 1.5) = 7`; the payload returns `inherent_dr: 7` and `damage: 4`.

**No reduction at equal or lower Tier.** An attacker who equals or outranks the defender gets `inherent_dr: 0` (the gap is clamped at zero); the damage is unreduced.

### Inherent / Ascendancy Tier modifiers on the attack check

With `Tier Minimum Inherent Bonus: [0, 1, 2, 3, 4, 5]`:

**Attacker carries its Inherent Bonus.** `Encounter::Attack.attacker_tier_bonuses(attacker_tier: 1, defender_tier: 2, tier_advantage: 0, no_defense: false)` → `[['Inherent', 1]]`. The defender's Defense Roll carries `[['Inherent', 2]]`, which propagates onto the attacker's TN (fighting up is harder by the gap).

**No-defense injects the un-rolled defender's Inherent, negated.** With `no_defense: true` and no Glory → `[['Inherent', 1], ['Inherent', -2]]` (the Tier-2 defender does not roll, so nothing would propagate; the injected entry recreates the crossing, and Check Resolution derives the `['Ascendancy', -2]` from the imbalance exactly as in the defended case). With Glory the effective Tier rises to the defender's → `[['Inherent', 2], ['Inherent', -2]]` — balanced, so no Ascendancy will be derived.

**Equal Tiers inject a crossing that cancels.** `attacker_tier_bonuses(attacker_tier: 2, defender_tier: 2, tier_advantage: 0, no_defense: true)` → `[['Inherent', 2], ['Inherent', -2]]` — net zero on the TN and no derived Ascendancy, matching the defended case where the equal Inherents cross and cancel the same way.

**Tier 0 shows nothing.** Tier-0 attacker vs Tier-0 defender: `attacker_tier_bonuses` and `defender_tier_bonuses` carry only `0` Inherent entries, which cancel, and neither Roll shows an Inherent or an Ascendancy entry.

## Resolve Cast payload

`resolve_cast_payload` consumes what the Cast and Item panes send to `/encounter/resolve_cast` (`../ui/turn_action_stub.md` → *Cast*).

### A cast uses its own Tier's Variant

A Tier 5 caster knows Fire Dart, Fireball, Judgment, Grease, Silent Entry and Fear.

**The builder aims each Spell by its own Variant.** Fire Dart (Tier 0) offers the other Combatants as targets and, for each, `No defense` and `Dodge`. Fireball (Tier 3) offers only *Place on the map*, with a circle of 4 squares whose creatures roll a Save. Judgment (Tier 5, `target: all`) lets any number of creatures be picked, each rolling a Dexterity save. Fear at Tier 0 is aimed at one creature. Grease, whose two aspects share its name, is still placed on the map. Silent Entry, whose Area is anchored on its caster, is cast on the caster without asking.

**The Saves an Area rolls are its own Tier's.** The rolls for the creatures Fireball catches are Dexterity saves — also when the Spell is named by its series and Tier (`Fire`, Tier 3), as an Item names it.

**Resolution uses the same Variant.** Fireball, casting attribute 18, 3 Successes, no Competency: a creature that fails its Save takes `9 + 3 + 3 = 15`; one that saves takes `floor(15 / 2) = 7`. Neither has a defense to subtract. Committed with a placement at (10, 10), it leaves a circle of 4 squares on the Map at that point.

### A burst

Fire Burst (Tier 2, `damage_mod: half`), casting attribute 10, no Competency: undefended it deals `5 + 2 + Successes`.

| Caster's Successes | The creature it is aimed at | Outcome | Damage |
|---|---|---|---|
| 4 | does not defend | `hit` | 11 |
| 4 | Dodges with 1 Success | `hit` | 10 |
| 4 | Dodges with 6 Successes | `half_damage` | `floor(11 / 2) = 5` |
| 12 | Dodges with 11 Successes | `hit` | 9 — the net 1 gives 8; half of the undefended 19 is 9 |
| 0 | does not defend | `half_damage` | `floor(7 / 2) = 3` |

**The others save for half.** With 4 Successes, a creature beside the target that rolls 1 Success on its Dexterity save takes 11 (`failed_save`); one that rolls 4 fails too; one that rolls 6 takes 5 (`saved_halved`).

**Only the defense costs Combat Pool.** The aimed-at creature Dodging with 3 dice spends 3; a creature rolling the Save spends nothing.

**An attack-roll Spell that is no burst is unchanged.** The same cast without `burst`, Dodged with 6 Successes, is `defended` and applies nothing.

**Who is caught.** Tokens: the Ogre at (5, 5), the Goblin at (6, 5), the Wolf at (4, 4), the Archer at (7, 5), the caster at (12, 12). A burst aimed at the Ogre catches the Goblin and the Wolf (on its diagonal) and nobody else. With the Goblin Dead it catches the Wolf alone.

**Named by hand.** With the Ogre's Token off the Map the burst catches nobody by itself, and the cast asks who is within 5 feet: the caster, the Goblin, the Wolf and the Archer are offered. Naming the Archer and the Wolf gives those two a Save and nobody else. Naming the Ogre itself, or the Dead Goblin, adds nothing. With the Ogre's Token on the Map the names are ignored: the Goblin and the Wolf are caught, whoever is named.

**One cast resolves both.** Casting attribute 18, 3 Successes (14 undefended): the Ogre Dodging with 5 Successes takes 7 (`half_damage`), the Goblin failing its Save takes 14, the Wolf saving takes 7. Committed, the burst leaves no Zone on the Map.

### An aimed cone

The caster knows *Trivial Surface Thoughts* (a Wisdom save, a cone of 6 squares anchored on its caster) and *Fire Dart*. The Goblin, the Orc and the Wolf are the other Combatants. The Default Fumble Threshold is 2.

**Aimed by hand with no Token.** With no Token for the caster, the Target step offers the Goblin, the Orc and the Wolf, any number of them.

**Aimed on the Map with one.** With the caster's Token on the active Map, the Target step offers one option, `place`, carrying `{ shape: cone, size: 6, angle: 90, save: true, origin: <the caster's Combat ID> }`.

**Each creature rolls the Save, and it is kept.** Cast with 3 Successes at the Goblin (0 Successes on its Save), the Orc (1) and the Wolf (5): the outcomes are `failed_save`, `failed_save`, `saved_negated`, the cast begins Concentration, and the entry's `saves` are the Goblin with margin −3, the Orc with margin −2 and the Wolf with margin 2. They read `Failed: Goblin (by 3), Orc (by 2) · Saved: Wolf (by 2)`. An Orc that rolls 4 has failed (margin 1, under the Default Success Threshold). A Goblin whose Save comes to −2 is kept with margin −5 and `fumbled`, and reads `Goblin (by 5, fumbled)`. A Combat State reloaded from its file has the same.

**A preview keeps nothing.** The same cast previewed begins no Concentration.

**No Zone.** Committed with the caster's Token on the Map, the cast returns no `zone` and the Map has no Zone.

**Aimed again.** The first cast caught the Goblin (0) and the Wolf (5); the caster's turn ends and the next begins.

- The Cast list offers the held cast's channel, `Trivial Surface Thoughts (aim again)` (the key `channel:<its id>`), and beside it the Spell under its own name.
- Asked for the Save Rolls of the Goblin, the Orc, the Wolf and the caster, the channel returns the Orc's alone; aimed by hand, the Orc is the only creature offered.
- The channel with 2 Successes at the Goblin (9) and the Orc (1): it returns `channeled`, 0 Mana spent, one target — the Orc, `failed_save` — and `rolled_before` naming the Goblin (`failed_save`) and the Wolf (`saved_negated`). The caster's Mana spent is what it was after the first cast. The caster holds one Concentration Entry, `channeled_this_turn` true, whose `saves` are the Goblin (−3), the Wolf (2) and the Orc (−1).

- Aimed away from the Goblin instead — at the Orc (1) alone — and, a turn later, back onto it: asked for the Save Rolls of the Goblin and the Orc, the channel returns none. Channeled with 1 Success at the Goblin (9), it returns no target, and the Goblin's kept Save is still `failed_save` with a margin of −3, in `rolled_before` as in `saves`.

**Cast again.** In the turn after the first cast, the Spell itself is cast with 2 Successes at the Goblin (9) and the Orc (1): it returns neither `channeled` nor `rolled_before`, the caster's Mana spent goes up, and both roll — the Goblin `saved_negated`, the Orc `failed_save`. The caster holds two Concentration Entries: the first's `saves` are still the Goblin and the Wolf, the second's the Goblin and the Orc. That turn ends: the first, not aimed in it, ends; the second goes on.

**A cast that has ended.** The first cast's turn ends, and the next ends with the cone not aimed. Its channel, asked for by the key it had: refused, `that Spell is no longer held`.

**A Save that is a Critical.** `Critical Ace Threshold = 3`, `Critical Success Threshold = 4`. Cast with 3 Successes at the Goblin (7 Successes on its Save, 3 Aces), the Orc (7 Successes, 2 Aces) and the Wolf (6 Successes, 3 Aces): all three are `saved_negated`, and the Goblin alone comes back with `critical: true`. The entry's `saves` are the Goblin with margin −4 and `critical: true`, the Orc with margin −4 and the Wolf with margin −3. They read `Saved: Goblin (by 4, critical), Orc (by 4), Wolf (by 3)`. Aimed again with 9 Successes at the Goblin (0), `rolled_before` names the Goblin as `saved_negated` with `critical: true`.

**Not aimed, it ends.** A turn that ends with the cone not aimed ends the Concentration; one in which it was aimed does not.

**Its pane.** On the caster's turn the Spell's Active Spells pane shows the Saves, **Aim** and **End**, and no Retarget, Attack or Refill.

**Any other Spell is unchanged.** *Fire Dart* cast at the Goblin returns neither `channeled` nor `rolled_before`.

### Channel a held Spell

The caster knows *Mage Hand* (`maintain`; its channel is upkeep) and *Heal Petty Wounds* (Tier 0; held for `rank turns`, its channel rolls the casting check) and has 4 ranks in each Skill it casts with. The Orc is another Combatant, and bleeds.

**A cast is held and offers its channel.** *Mage Hand* cast: the caster holds one Concentration Entry, and its Cast list offers `Mage Hand (channel)` — a Main Action for no Mana, the key `channel:<its id>` — beside *Mage Hand*.

**Channeled, it goes on; not channeled, it ends.** A turn later that channel is committed: `channeled`, 0 Mana spent, nobody acted on, and the entry is still held when the turn ends. The turn after ends without it: the caster holds nothing.

**Cast again is a second cast.** *Mage Hand* cast while the first is held returns no `channeled`; the caster holds two entries, and their channels read `Mage Hand (channel 1)` and `Mage Hand (channel 2)`.

**Heal heals at every cast.** *Heal Petty Wounds* cast at the Orc with 2 Successes applies `heal` and `bleed_reduction`. A turn later, cast at the Orc again with 2 Successes while the first is held: it applies `heal` and `bleed_reduction` again, returns no `channeled`, and the caster holds two entries.

**Its channel only reduces bleeding, on the creature its cast acted on.** One cast at the Orc. A turn later its channel reads `Heal Petty Wounds (channel: Orc)` and asks for no target. Committed with 3 Successes, the caster named as its target: `channeled`, 0 Mana spent, and its one target is the Orc, with `bleed_reduction` alone.

**Its target gone, it acts on nobody.** One cast at the Orc; the Orc is removed from the Encounter. A turn later the channel reads `Heal Petty Wounds (channel)` and asks for no target. Committed with the caster named as its target: `channeled`, nobody acted on, and the entry is still held when the turn ends.

**Each cast is kept up on its own.** Two casts in one turn, at the Orc and at the caster. A turn later the first is channeled and the second is not: when that turn ends the caster holds the first alone, and the second's channel is no longer offered.

**A cast that has ended is refused.** The key of an entry the caster no longer holds: `that Spell is no longer held`.

**A Potion's cast is held like any other.** A Combatant that knows no Spell, with 4 ranks in `evocation`, 6 Minor damage and Bleeding of Potency 9, drinks a Tier 0 Potion of Heal: `heal` is applied and one entry is held. A turn later its Cast list is that entry's channel alone, `Heal Petty Wounds (channel)`. Committed with 2 Successes: `channeled`, 0 Mana spent, rolled with `evocation`, `bleed_reduction` alone, and the Bleeding is at Potency 6 (`floor((0.5 + 1) × 2) = 3` less). A second Potion drunk that turn heals again, and the channels read `(channel 1)` and `(channel 2)`. Of the two, the one a turn ends without channeling is lost; the other goes on.

### The Skill a Spell is cast with

**A Skill sent in place of the Class's is dropped.** A Sorcerer's Spell sent with `cast_skill: arcana` is resolved with `evocation`; a Wizard's sent with `evocation`, with `arcana`; a Cleric's sent with `healing`, with `invocation`. Sent with none, each is resolved with its Class's Skill.

**A Bard's pick is kept.** A Bard trained in `perform_sing` and `perform_percussion`: a Spell sent with either is resolved with it. Sent with `arcana`, or with none, it is resolved with the one of the two the Bard is best at.

**A Ring's Spell asks nobody.** A Ring grants Spark Shower, which lists `druidic` and `arcana`. Worn by a Combatant as good at each, its dice are offered for `druidic` alone, the first listed. Worn by one with 6 ranks in `arcana`, for `arcana` alone, and a cast sent with `druidic` is resolved with `arcana`. Worn by one with 6 ranks in `evocation`, for `evocation`.

### Spell Tier in a Formula

The caster has 4 ranks in the Skill it casts with, and a minute is 10 Rounds.

**A bonus lasts as its Spell does.** Trivial Resistance (`rank turns`) lays a +1 Guidance bonus on its target's saves, for 4 Rounds. Lesser Resistance (`rank minutes`) lays +1, for 40 Rounds.

**A blessing around its caster.** The caster's Token is at 10,10; an ally's is 2 squares off, another's 4, another's 6, and a foe's is beside it. Proper Might (10-foot radius) is on the caster and the first ally; Greater Might (20-foot) on the second too; neither on the foe, and no Zone is placed. With no Token for the caster, it is on the caster alone. An Oil of Magic Vestments is on the creature it is rubbed on. Mass Guarded Sight is on the caster and the first ally, and places no Zone.

**A Spell that slays.** Death Knell on a paralyzed Tier 1 creature that fails its Save: it is dead, and its caster heals up to 4 minor and 2 moderate damage with no toxicity; on a made Save nothing happens. A dying creature is offered no Save. A creature that is not helpless is not offered as a target. Death Toll on a Tier 1 creature kills it and gives its caster nothing; on a Tier 2 creature its caster also gains +2 Morale on attack rolls. Death Harvest kills every dying creature in its Area without a Save, heals its caster once and leaves no Zone.

**A Spell's save bonus.** With Lesser Resistance on it (+1 Guidance on every save), a creature's Save against a Spell carries +1 Guidance, aimed at it alone or in an Area. With Guarded Sight (+2 Circumstance against the light descriptor) its Save against Dazzle or Flash carries +2 Circumstance; against Stun it does not.

**An Area for foes only.** Grand Rending Chord, placed over an ally and a foe of its caster, asks the foe alone for a Save; the ally is untouched. Mass Paralyze catches both.

**A Spell's physical damage bleeds.** Grand Rending Chord (Tier 3) deals a Creature 20 slashing damage after its reductions: bleeding 26. A save halves the damage first: 10, bleeding 16. No damage left, or an undead target: no bleeding.

**A bonus written out is laid as written.** Minor Grace lays a +1 Guidance bonus on its target's Dexterity, Lesser Grace +2, Proper Grace +4 on its caster's, and that Dexterity reads that much higher each time: bonuses of one Type do not add up. Might, Vigor, Wit, Insight and Presence do the same for Strength, Constitution, Intelligence, Wisdom and Charisma.

### A Reaction Spell

`Main Action Minimum = 4`, `Bonus Action Minimum = 2`, `Reaction Action Minimum = 2`. The Bard knows *Targeted Glamour* and *Grasp* (Reactions), *Lesser Healing Word* (a Reaction that names its own trigger), *Divine Favor* (a Bonus Action) and *Fire Dart* (a Main Action); its Dice Cap is 6. The Orc and the Wolf are the other Combatants. Combat is running.

**In its caster's own list.** On the Bard's turn its Spells name `Targeted Glamour (reaction)`. The dice offered are 2 to 6 for Targeted Glamour, 2 for Grasp (it rolls nothing) and 4 to 6 for Fire Dart.

**A cast's action.** On the Bard's turn, with 2 Main Actions and its full round attack:

- Targeted Glamour committed: 2 Main Actions left, the full round attack stands.
- Divine Favor committed: 2 Main Actions left.
- Fire Dart committed: 1 Main Action left, the full round attack is over.

**On another Combatant's turn.** On the Orc's turn:

- The Bard's Reaction Spells are Targeted Glamour and Grasp, and no other — not Lesser Healing Word, not Fire Dart. Targeted Glamour's dice start at 2.
- Targeted Glamour committed with 3 dice at the Orc: the Bard's Combat Pool is 3 lower and its Mana spent is the Spell's Mana; the Bard's Main Actions and the Orc's are what they were, and the Orc's full round attack stands.
- With the Bard distracted the same cast is refused — `<the Bard's name> cannot react` — and nothing is spent.

**Who can react.** On the Orc's turn the Bard is the one Combatant who can react with a Spell. Distracted, it is not; nor is it on its own turn.

## Light and Heavy

The names the builders give a dice choice (`encounter_design.md` → *Light and Heavy*). Every Skill's Dice Cap is 7.

**A weapon's dice** read `Light 4`, `5`, `6`, `Heavy 7`.

**An attack-roll Spell's dice** (Fire Bolt) are named the same way; a Spell that makes no attack roll (Giggles) shows plain counts.

**A Block's dice** read `2`, `3`, `Light 4`, `5`, `6`, `Heavy 7`, against a weapon and against an attack-roll Spell alike. A Dodge shows plain counts.

**No names without a choice.** A dice choice from 4 to 4 names nothing; one from 2 to 6 names 4 `Light` and 6 `Heavy`.

## Get / Spend / Reset Combat Pool

**Get Combat Pool runs the buy formula.** Combatant has Tier 0, `martial_proficiency_ranks = 4`, attribute = 12. Budget = `floor(((4 * 4) + 12) / 1) = 28`. The tiered Buy cost function (per *Combat Pool computation*: `Step·T(T-1)/2 + R·T` with `T = floor(P/Step)`, `R = P mod Step`) gives `cost(19) = 5·3 + 4·3 = 27 ≤ 28 < cost(20) = 5·6 = 30`. So P = 19 is the largest fit. Result: 19.

**Get Combat Pool guarantees at least Combat Pool Step.** Combatant with Budget = 0 still gets Combat Pool = 5 (Step's free tier).

**Spend Combat Pool increments combat_pool_spent.** Combatant with Combat Pool = 8 and `combat_pool_spent` = 0. Spend Combat Pool of 3 → `combat_pool_spent` = 3, derived remaining = 5.

**Spend Combat Pool refuses to overdraft.** Combat Pool = 8, `combat_pool_spent` = 6 (derived remaining = 2). Spend of 3 returns an error sentinel; `combat_pool_spent` stays at 6.

**Major damage shrinks the pool at once.** Combat Pool = 19, `combat_pool_spent` = 5. The Creature takes 3 Major damage: *Get Combat Pool* is 13 and 8 dice remain. At 8 Major damage the pool is 3 and none remain; a spend of 1 is refused, a spend of 0 is not. *Start Turn* leaves 3. Healing the Major damage brings the pool back to 19.

**Reset Combat Pool zeros combat_pool_spent.** A Combatant whose `combat_pool_spent` was 7 after spending; Reset Combat Pool sets `combat_pool_spent` to 0. Subsequent *Get Combat Pool* − `combat_pool_spent` queries return the full Combat Pool value (e.g. 8).

**Start Combat empties every Combatant's Combat Pool.** After *Start Combat*, each Combatant's `combat_pool_spent` equals its full *Get Combat Pool* size, so derived remaining is 0. The pool refills at the start of the Combatant's turn.

**A turn starts by itself.** *Advance Turn* lands on B, who owes no Affliction Save: B's turn is started, its pool refilled and its Main Actions granted, with nothing asked of the Game Master. Landing on C, who is Bleeding: C's turn waits, C is offered nothing, and no Save is rolled until the Game Master has approved it.

**The Main Action limit holds for everyone.** A Non-Player Character with no Main Actions left is refused a Move (`No Main Actions left`), as a Player Character is. After *Set Main Actions Remaining* gives it 1, the Move is taken.

**Start Turn refills the Combat Pool.** A Combatant whose pool was emptied at *Start Combat* (derived remaining 0): *Start Turn* sets `combat_pool_spent` to 0, so derived remaining returns to the full Combat Pool value.

**Set Main Actions Remaining sets them as written.** The Acting Combatant, its turn started, has 2 Main Actions left and its full round attack. *Set Main Actions Remaining* with 0: `main_actions_remaining` = 0 and `weapon_attacks_only` is unchanged. With 3: 3. With -1: 0.

**Apply Per-Turn Cleanup leaves combat_pool_spent untouched.** Outgoing Combatant had `combat_pool_spent` = 5. After cleanup, `combat_pool_spent` is still 5 — the pool is not refilled at end of turn; it refills at the start of the Combatant's next turn.

## Draw

**A ranged attack draws its ammunition.** A Combatant with a Longbow (Speed 2) and nothing held ready attacks with 4 dice: the attack spends 2 + 1 + 4 = 7 Combat Pool dice.

**A piece held ready costs the attack nothing.** The same Combatant first takes *Draw* for an Arrow: 1 die is spent and `ready_draw` holds the Arrow. The 4-dice attack then spends 2 + 4 = 6, and `ready_draw` is empty afterwards. A second attack spends 7 again.

**Held ready across turns.** An Arrow drawn on one turn is still held ready after *Advance Turn* and the Combatant's next *Start Turn*.

**One piece at a time.** With an Arrow held ready, *Draw* for a Bolt holds the Bolt ready; a Longbow attack draws again.

**Ammunition is shared.** A Combatant with a Longbow and a Short bow holds an Arrow ready: either bow's next attack uses it.

**A thrown weapon begins in hand.** After *Start Combat* a Javelin's first throw adds no Draw Cost; the second adds 1 unless a Javelin was drawn in advance.

**Throwing from the hand leaves a held piece.** With an Arrow held ready, a first Javelin throw leaves the Arrow held ready. A Bolt drawn with a Hand crossbow attack does not: nothing is held ready afterwards.

**Draw refuses what is in hand.** *Draw* for a piece already held ready, or for a Javelin not yet thrown, returns an error and spends nothing.

**Draw refuses to overdraft.** A Combatant with no Combat Pool left cannot Draw; `ready_draw` is unchanged.

**A preview uses nothing.** Resolving an attack without committing it leaves `ready_draw` as it was.

**Melee and natural weapons draw nothing.** A Hand axe (One Handed, `thrown` Tag) and a Bite add no Draw Cost.

**Start Combat resets.** After *Start Combat* nothing is held ready and every thrown weapon is in hand.

## Apply Damage / Severity Calculation

**Non-physical damage uses the catalog Severity.** Defender takes 5 fire damage. Catalog: fire severity = moderate, `damage_bonus` 1. Conditions receives `{moderate: 6}`. 0 fire damage after reductions: `{moderate: 1}`.

**Sub-type inherits from parent.** Damage Type `slashing` declares `parent: physical`. Catalog lookup resolves to physical's `severity: { runtime_bucketed: true }`. Slashing-damage Apply Damage calls go through Runtime Bucketing.

**Runtime Bucketing fills Minor → Moderate → Major.** Defender's `Damage Resilience = 1`. Weapon (slashing) supplies `threshold = 2`. Bucket size = 3. Raw damage = 7. Buckets:
- Minor fills 0..3 (3 points).
- Moderate fills 3..6 (3 points).
- Major: remaining 1. Conditions receives `{minor: 3, moderate: 3, major: 1}`.

**No damage has a Threshold of 0.** Strangling Vines name none: 7 bludgeoning damage on a creature of Damage Resilience 1 uses bludgeoning's 3, a bucket of 4: `{minor: 4, moderate: 3}`. Untyped physical damage takes the lowest of the types'.

**Harm names its Severities.** Improved Harm deals 24: 16 minor and 8 moderate, never major and with no bleeding. Reduced to 20: 16 and 4. Doubled to 48: 32 and 16.

**Acid damage routes through Conditions' Acid Counter.** Defender takes 6 acid damage. Catalog: acid severity = moderate with `apply_acid_counter`. Conditions receives `APPLY_HIT_POINT_DAMAGE {moderate: 6}` and `APPLY_ACID_DAMAGE(6)`.

**Shock shortens the next turn.** A Creature with a Combat Pool of 8 and 3 Shock starts its turn: 5 dice remain and its Shock is 0. With 11 Shock: no dice remain and 3 Shock stays; at its next *Start Turn* 5 dice remain and its Shock is 0. A Creature with no Shock starts with all 8.

**A Free Save is rolled with the Afflictions.** A Creature is confused by a Spell with a Free Save at the start of the turn, and bleeding. Its turn waits with two Saves due: Constitution against Bleeding, Wisdom against the Spell. At 2 Successes on the Wisdom Save, *Start Turn* ends the confusion; at 1 it stays, and the Save is due again at the start of its next turn.

**A made Save that ends with the turn.** A Creature is `paralyzed` with a free Save marked `on_success: end_of_turn`. At 2 Successes *Start Turn* leaves it paralyzed with no Save left to make, and it is free once that turn ends; at 1 it is still paralyzed after the turn, and saves again at the start of its next.

**Fear is saved against at the end of a turn.** A Creature panicked by Lesser Fear starts its turn with no Save due. When its turn is ended, the turn waits on a Wisdom Save and offers no action. Made, the Creature is frightened when the turn passes on; at the end of its next turn a second made Save leaves it shaken, and a third leaves it with nothing. Failed, the Condition stays as it is.

**The Acid Counter bites at the start of a turn.** A Creature with an Acid Counter of 7 starts its turn: the counter is 3, it has taken 3 Minor damage, and it has an elemental wound of 3. At its next *Start Turn* the counter is 1 and it has taken 1 more. A counter of 1 becomes 0 and deals nothing. The tick is not acid damage through *Apply Damage*: the counter is not raised by it.

**Cold hampers from 5 damage.** Defender takes 4 cold damage: `{minor: 4}` and nothing else. At 5: `{minor: 5}` and `hampered` for 1 of its own turns.

**Electricity inflicts a quarter as Shock.** Defender takes 11 electricity damage: `{moderate: 11}` and 2 Shock. At 3 damage: no Shock.

**Electricity against metal armor.** The attack or cast Roll gains +1 Circumstance against a wearer of Chain mail, none against Leather armor. With an Area Save, the wearer's own Save takes −1 Circumstance and nobody else's changes.

**Acid and armor.** A wearer of Plate mail (hardness 10, durability 90) takes 14 acid damage: the plate loses 4. At the starts of its next turns the counter deals 7, 3 and 1, and the plate loses as much each time: 75 left. Leather armor (2 and 5) is destroyed by the hit.

**Burning from damage.** A Tier 3 Spell whose Save lays `burning` and which deals 44 fire damage lays Burning 4; one that deals 24, 6 or none (Grease Fire) lays its Tier: Burning 3.

**Radiant upgrades undead targets.** Undead defender (subtype set via `creature_lookup`) takes 9 radiant damage: `{moderate: 7, major: 2}`. 3 radiant damage: `{moderate: 3}`. A shadow creature and a demon take the same, by Race or by tag.

**Undead by Race.** A creature whose Race is undead, or descends from it (banshee), takes a quarter of radiant damage as major, with no tag.

**Necrotic heals undead.** 6 necrotic damage on a living creature: `{major: 6}`. On an undead with 2 major, 3 moderate and 4 minor damage: no damage, and 3 minor are left.

**Radiant against non-undead.** Non-undead defender takes 5 radiant damage. Base severity = moderate; the `upgrade_severity` mechanic does not fire. Conditions receives `{moderate: 5}`.

**Emotional effects count an Ace as 3.** Lesser Fear is cast with one Ace: 3 Successes. Its target saves with one Ace: 2 Successes. Ice Ball counts 2. On a Wrathful weapon the extra dice count 3; the attack's own dice and the target's Dodge count 2.

**Emotional damage uses critical_value: 3.** *Critical Modifier For* `emotional` returns 3. The attacker's Roll is built with `critical_modifier = 3`; each Ace on the attack Roll contributes 3 to DoIS (versus the default 2). Emotional damage that lands deals minor severity.

**Apply Damage triggers a Concentration Save per active entry.** Defender has two Concentration Entries when 5 damage lands. Combat issues two save Rolls — each keyed by its entry's `cast_skill` and carrying a Circumstance Penalty of `spell_tier + 5`. On failure for an entry, *End Concentration* runs for that entry's spell name.

**Concentration Save penalty math.** Defender holds a Concentration Entry with `spell_tier = 3`. Apply Damage of 5 produces a save Roll whose `bonus_penalty_list` includes `(Circumstance, -8)`. Apply Damage of 0 (a hit that dealt no damage) still issues the save with the penalty equal to just the tier — `(Circumstance, -3)`.

## Granted Actions

**Grant Action persists.** Spell domain calls Grant Action with a `reaction` to Combatant 7 (`source = "Lesser Spiritual Shield"`, `reaction_to = (3, "attack")`). After persistence: List Granted Actions for Combatant 7 returns the entry.

**Revoke Action removes by predicate.** Two Granted Actions with `source = "Lesser Spiritual Shield"` exist on Combatant 7. Revoking by `source = "Lesser Spiritual Shield"` removes both.

**List Granted Actions filters by combatant.** Combatant 7 has 2 actions; Combatant 8 has 1. List for 7 returns 2; List for 8 returns 1.

## Concentration

**Begin Concentration appends an entry.** Combatant 4 calls Begin Concentration with `spell_name = "Sacred Flame"`, `source = "spells:sacred_flame"`, `spell_tier = 0`, `cast_skill = "lore_religion"`, `mode = "fire"`. After call: Combatant 4's `concentration` has one entry with an `id` and `channeled_this_turn = true` (the cast counts as that turn's channel).

**Each cast is an entry of its own.** A caster casts *Phantasmal Speech* (`maintain`) at Combatant 2, then again at Combatant 3. It holds two entries with different `id`s, the first with `targets = [2]`, the second with `targets = [3]`. A Combat State reloaded from its file has the first under the same `id`, and its `next_cast_id` is above it.

**Begin Concentration for an auto-mode spell.** Combatant 6 casts Spiritual Weapon with 4 dice. Begin Concentration is called with `mode = "auto"`: the weapon keeps no dice of its own and strikes from the caster's Combat Pool.

**Channel marks the entry.** A Combatant holding a `fire` entry calls Channel with `dice_spent = 4`: `channeled_this_turn` becomes true.

**Channel below Main Action Minimum is rejected.** Combatant calls Channel with `dice_spent = 2`. The call is refused; the entry is unchanged.

**Channel on an auto-mode entry is rejected.** Combatant holds a Spiritual Weapon entry (`mode = "auto"`). A Channel call refuses.

**End-of-turn check ends spells that were not channeled.** During Apply Per-Turn Cleanup for a Combatant with two Concentration Entries — Sacred Flame `channeled_this_turn = true`, Petty Mockery `channeled_this_turn = false` — the Petty Mockery entry is removed and its `source` receives an end-of-spell notification. Sacred Flame persists.

**End-of-turn check skips auto-mode entries.** A Combatant with a Spiritual Weapon entry (`mode = "auto"`, `channeled_this_turn = false`) does not lose the entry on Per-Turn Cleanup; auto-mode entries persist regardless of channel.

**A strike is a melee attack.** A Spiritual Weapon strikes with 4 Successes. Its target parries with 2: the Parry is accepted, and the strike deals 2 less than it does undefended. A Parry of 4 Successes leaves it no damage. The same strike sent as `attack_kind: ranged` is parried all the same.

**A free attack is a Free action.** A Combatant with all its Main Actions and `weapon_attacks_only = true` strikes with a Spiritual Weapon that has a free attack left this round: the commit spends no Main Action and leaves `weapon_attacks_only = true`. Its next strike that turn has no free attack left: it spends a Main Action and sets `weapon_attacks_only = false`.

**Per-Turn Cleanup resets channeled_this_turn.** After Per-Turn Cleanup runs, every retained Concentration Entry has `channeled_this_turn = false` ready for the Combatant's next turn.

**Apply Damage triggers one Concentration Save per entry.** Defender with three Concentration Entries takes damage; Combat issues three save Rolls; failures end the matching entries; successes leave them.

**End Concentration removes the entry and notifies the source.** Calling *End Concentration* on a Combatant for a specific `spell_name` removes that entry from `concentration` and dispatches an end-of-spell notification to the entry's `source`. Other entries are untouched.

**End Concentration ends one cast.** A caster holds two casts of *Phantasmal Speech*: the first on Combatant 2, with one Zone noted for it (*Note Cast Zone*); the second on Combatant 3. Both targets carry `believes_illusion`. *End Concentration* with the first's `id` returns that `id` and `spell_name = "Phantasmal Speech"`: Combatant 2 loses `believes_illusion` and Combatant 3 keeps it; the Zone removed is the first's own; the second entry still holds `targets = [3]` and no Zone.

**End Expired Channels.** The clock is at Round 1000 of the day. A Combatant holds an entry with `expires_on_round` 4 Rounds on, and carries a Condition its cast laid. The clock moves 3 Rounds: *End Expired Channels* ends nothing. One more: it ends the entry, and the Condition goes with it.

**A caster who cannot act channels nothing.** A caster holds three entries — *Call of Kali Ma* (`maintain`), a Spiritual Weapon (`auto`, timed) and a *Phantasmal Speech* (`maintain`, timed) — and the Gnoll carries the `paralyzed` the first one laid; another Combatant holds a *Mage Hand*. The Game Master lays `paralyzed` on the caster: with that POST the caster holds nothing and the Gnoll is no longer `paralyzed`; the *Mage Hand* goes on. `unconscious` laid outside Combat does the same. `stunned` and `distracted`, which leave the caster its turn, end nothing.

**Dying and Dead.** The same caster brought to Dying with nothing posted holds nothing once *Advance Turn* has run. Dead, *End Channels And Casts Of Those Who Cannot Act* returns the three entries.

**Nothing comes back.** The caster's `paralyzed` is taken off again: it can act, and holds nothing.

**A caster who cannot act casts nothing.** The same caster and the other Combatant are each in the middle of *Whisper to Spirits*, on the clock, and carry `casting`. The Game Master lays `paralyzed` on the caster: with that the caster holds no Casting Entry and carries no `casting`; the other Combatant is casting still. `paralyzed` taken off again, the caster is not casting. `stunned` ends no cast by itself. Brought to Dead with nothing posted, *End Channels And Casts Of Those Who Cannot Act* returns the caster's three channels and then its cast. `unconscious` laid outside Combat ends the cast with the channels.

## Long Cast

**Begin Long Cast appends a Casting Entry.** Combatant 7 starts a 3-turn cast: Begin Long Cast with `spell_name = "Greater Summoning"`, `source = "spells:greater_summoning"`, `spell_tier = 3`, `cast_skill = "arcana"`, `turns_required = 3`. After call: Combatant 7's `casting` has one entry with `turns_remaining = 2` (the call itself counts as the first turn's commitment) and `committed_this_turn = true`.

**End-of-turn cast check decrements turns_remaining.** A Casting Entry with `turns_remaining = 2`, `committed_this_turn = true` after Per-Turn Cleanup: `turns_remaining = 1`, `committed_this_turn = false`.

**End-of-turn cast check cancels when not committed.** A Casting Entry with `committed_this_turn = false` (the Combatant did not maintain it this turn): Per-Turn Cleanup removes the entry and dispatches *Cancel Long Cast* with `reason: incomplete_commit` to the entry's source. A ready entry and an entry on the clock are cancelled the same way.

**End-of-turn cast check makes the cast ready at zero.** A Casting Entry begun with `turns_required = 2` (`turns_remaining = 1`), `committed_this_turn = true`, after Per-Turn Cleanup: `turns_remaining = 0`, the entry is still there, *Long Cast Ready?* is true and the source receives `cast_ready` (not a cancellation). Another Per-Turn Cleanup, the entry committed again, leaves it as it is, with no notification. *Finish Long Cast* returns the entry and removes it.

**Apply Damage triggers Concentration Save against Casting entries too.** Defender with one Concentration Entry and one Casting Entry takes 5 damage. Combat issues two save Rolls — each keyed by its entry's `cast_skill`. A failure for the Casting Entry calls *Cancel Long Cast* with `reason: damage`; a failure for the Concentration Entry calls *End Concentration*.

**Remove Combatant cancels their Long Casts.** Removed Combatant has one Casting Entry. The source receives *Cancel Long Cast* with `reason: caller`; the entry is dropped.

**A casting time longer than the turn makes a Long Cast.** `3d10 minutes` → `{ unit: minutes, amount: 30, dice: 3d10 }`; `5 minutes` → `{ unit: minutes, amount: 5 }`; `2 turns` → `{ unit: turns, amount: 2 }`; `1d10 turns` → `{ unit: turns, amount: 10, dice: 1d10 }`. `1 turn`, `main` and `full turn` make none. In the Cast builder the Spells read `Whisper to Spirits (3d10 minutes)`, `Detect Overt Magic (10 turns)` and `Fire Dart`.

**A preview rolls nothing.** Previewing *Whisper to Spirits* (`3d10 minutes`) returns `sustain.time = { unit: minutes, amount: 30, dice: 3d10 }` and adds no Casting Entry.

**An Item is a Main Action.** `Main Action Minimum = 4`. A *Scroll of Divine Favor* (a Bonus-action Spell) and a *Scroll of Glamour* (a Reaction Spell) each start at 4 dice and are not offered as Reactions; a Potion of a Bonus-action Spell starts at 4 as well. Using one spends one of its user's Main Actions.

**A Scroll takes its Spell's casting time.** In Combat, with a clock, a Character carries a *Scroll of Hearsay* (Tier 0) and a *Scroll of Detect Magic* (Tier 0). Both are offered as casts to begin, reading `3d10 minutes` and `10 turns`.

- A preview of the *Scroll of Hearsay* returns `begun`, leaves the Scroll carried and adds no Casting Entry.
- Committed, it returns `begun` under the Spell `Whisper to Spirits` with no `draws`; the Scroll is gone, the reader holds a Casting Entry `Whisper to Spirits` and carries `casting`.
- Once the time is up the reader's Cast list offers `Whisper to Spirits` to finish for 0 Mana, though it does not know the Spell. Finished with 1 Success it returns `finished`, 0 Mana spent and one draw, and the Casting Entry is gone.
- The *Scroll of Detect Magic*, committed, leaves a Casting Entry with `turns_remaining = 9`.
- A *Scroll of Divine Favor*, committed, returns no `begun` and adds no Casting Entry.

**The casting time is rolled as the cast is begun, and runs on the clock.** With 14,400 Rounds a day (ten to the minute), the current Round 100 of day 0 and the dice coming up 4, 6, 7: committing *Whisper to Spirits* returns `begun`, `sustain.time = { unit: minutes, amount: 17, dice: 3d10, rolled: [4, 6, 7] }` and adds a Casting Entry with `ends_on_round = 270` (17 minutes are 170 Rounds), not ready. It reads `Casting Whisper to Spirits: 17 minutes (3d10: 4 + 6 + 7), until 00:27`. The entry survives a reload of the Combat State with what was rolled.

**Beginning asks for the Spell alone and pays its Mana.** In the Cast builder *Whisper to Spirits* rolls no check, its Dice step has one automatic option of 0 dice and its Target step one automatic option. Committing it with 4 dice and a target in the payload returns no targets and a Combat Pool spend of 0 for the caster; the caster's Mana spent is the Spell's Mana Cost.

**While casting: no Reactions, no actions.** After that commit *Creature Can React?* is false for the caster and true for another Combatant. In Combat the caster's turn panel reads the cast as `maintained`, with no Maintain, and offers Stop casting and End Turn, and no Attack, Move or Cast; its Combat Tracker row carries a `Casting Whisper to Spirits` badge with a `×`.

**The `casting` Condition follows the cast.** Before that commit the caster's Creature carries no `casting`; after it, it does, and another Combatant's does not; once the cast is finished it carries none. It is lifted as well by *Clear Counter* with `casting`, by damage whose Concentration Save fails, and by *Remove Combatant*. With *Whisper to Spirits* and *Detect Overt Magic* both under way, cancelling the first leaves it and cancelling the second lifts it. *Remove Condition* with `casting` cancels the cast. The caster's Combat Tracker row shows `Casting Whisper to Spirits` and no second `Casting` badge. A Combat State loaded with the cast in it, beside Conditions that hold no `casting`, lays it again on *Sync Casting Conditions*, and on nobody else.

**`casting` laid by hand.** With no Long Cast under way, *Add Condition* `casting` with `turns = 2` on the Combatant whose turn it is: *Cast Only?* is true (false for another Combatant), *Creature Can React?* is false, and no Casting Entry exists. Its turn panel reads `Casting: 3 turns left` — the turn it is in is not one of the two — with Stop casting and End Turn, and no Attack, Move or Cast; Stop casting carries the Condition's name and no `kind`. Its Combat Tracker row carries `Casting (3 turns)` with a `×`. *Remove Condition* `casting` gives it its Reactions back. Left alone, *Cast Only?* is still true at the start of its next turn and of the one after, and false at the start of the third.

**A cast on the clock is ready when its Round has come.** At Round 269 the entry is not ready. At Round 270 it is, with nothing left of it; the caster still has no Reactions. It reads `Whisper to Spirits: ready to finish`; the Combat Tracker badge reads `Whisper to Spirits: ready`.

**Maintaining is offered on the turns after the one a cast is begun in.** In Combat, *Whisper to Spirits* is begun and the caster's next turn has come: *Maintain Refusal* is null, and the caster's turn panel offers Maintain, Stop casting and End Turn — no `maintained`, no Attack and no Cast.

**Maintaining takes both Main Actions.** The caster has 2 Main Actions. Maintained, it has 0 and its full round attack is over; the panel reads the cast as `maintained` and offers no Maintain. At the caster's next turn it is casting still, and carries `casting`.

**A cast that is not maintained ends with the turn.** That turn ended with the cast not maintained instead: at the caster's next turn it holds no Casting Entry, carries no `casting` and may react — on the clock though the cast is.

**Maintaining needs every Main Action, once a turn.** With one Main Action spent, *Maintain Refusal* is `needs both Main Actions`, *Maintain Long Cast* changes nothing, the panel's Maintain is disabled and says why, and the cast is gone at the caster's next turn. Once maintained, the refusal is `maintained this turn`; on another Combatant's turn it is `not its turn`; for a Spell the caster is not casting, `not casting Fire Dart`.

**A ready cast is maintained like any other.** At Round 270 the panel reads `Whisper to Spirits: ready to finish` and offers Maintain beside `Finish Whisper to Spirits`. Maintained, the cast is ready still at the caster's next turn; that turn ended with nothing done, it is gone.

**A stunned caster cannot maintain.** The caster maintains, and is `stunned` before its turn ends. Its next turn has 0 Main Actions and the refusal is `needs both Main Actions`: the cast is there through that turn, and gone at the one after.

**A cast begun before the fight is owed its caster's first turn in it.** After *End Combat* and *Start Combat*, with the caster's turn begun, *Maintain Refusal* is null and the panel offers Maintain.

**Finishing resolves the Spell, its Mana already paid.** With the cast ready, the Cast builder is titled `… finishes casting` and offers `Whisper to Spirits` alone, with the dice of its check — 4, 5 or 6 for a caster whose Dice Cap is 6 — and no target. The caster's turn panel offers `Finish Whisper to Spirits`, Stop casting and End Turn, and no Attack or Move. A preview returns `finished` and leaves the entry. Committing it with 4 dice returns `finished`, a Mana spent of 0, a Combat Pool spend of 4 and no `sustain`; the caster's Mana spent is what it was after beginning, the entry is gone and the caster may react again.

**Stopping gives nothing back.** *Clear Counter* with `kind = casting`, `name = "Whisper to Spirits"` removes the entry. The caster's Mana spent is more than 0 and the same before and after.

**A recast takes the place of the cast before it.** With the first cast not yet ready (Round 150) and the dice coming up 1, 2, 3, beginning *Whisper to Spirits* again leaves one Casting Entry, `ends_on_round = 210`.

**A cast on the clock goes on through Start Combat and End Combat.** The caster is still casting after each.

**A cast counted in turns is begun on one turn and finished on its last.** In Combat, on the caster's turn, committing *Detect Overt Magic* (`10 turns`) returns `begun` and `sustain.time = { unit: turns, amount: 10 }`, and it reads `Casting Detect Overt Magic: turn 1 of 10`. On the caster's next turn it reads `turn 2 of 10`. Maintained on that turn and on each of the seven after it, it reads `Detect Overt Magic: ready to finish` on the tenth, and committing it again returns `finished` and removes the entry. Maintained instead, turn after turn, it is still ready three of the caster's turns later; the first turn it is neither finished nor maintained in ends it.

**A cast counted in turns is cast at once out of Combat.** Committing *Detect Overt Magic* out of Combat returns neither `begun` nor `sustain`, spends its 4 dice and adds no Casting Entry. Begun in Combat, it reads `Detect Overt Magic: ready to finish` after *End Combat*, and is still ready after the next *Start Combat*.

**A Spell cast within its turn holds nobody.** Committing *Fire Dart* returns no `sustain` and adds no Casting Entry.

## Roll Tables of a Spell

The caster knows *Whisper to Spirits* (`roll_table: [Town Spirits, Spirit Interests]`). Every die below is a d10.

**A draw rolls a table, then the tables its row sends to.** *Town Spirits* on a 5 lands on `Humanoid`, which sends to *Humanoid Spirits*; a 2 there lands on `Baker`. The draw is those two rows.

**A table not written yet is named and not rolled.** *Town Spirits* on a 1 lands on `Wilderness`, which sends to *Wilderness Spirits* and *Wild Agenda*; *Wilderness Spirits* on a 10 lands on `Druid`, which sends to *Druid Agenda*. The draw is `Wilderness`, `Druid`, then *Druid Agenda* and *Wild Agenda* as unwritten, and two dice were rolled.

**A draw reads table by table.** The Spell's two tables with the dice coming up 5, 2, 3:
`Town Spirits: Humanoid → Baker · Spirit Interests: Something lost or taken (d10: 5, 2, 3)`. With 1, 10, 5:
`Town Spirits: Wilderness → Druid → Druid Agenda (no table yet) → Wild Agenda (no table yet) · Spirit Interests: A death it witnessed (d10: 1, 10, 5)`.

**Nothing is rolled as a Long Cast is begun.** Committing *Whisper to Spirits* returns `begun` and neither `roll_tables` nor `draws`; the caster has no draws kept.

**The players are told the count alone.** *Town Spirits* is drawn in `spirit`s. A committed cast with 2 Successes is told as `2 spirits`, one with no Success as `no spirits`; neither the tables' names nor a drawn line reaches a player.

**A preview names the tables.** With the cast ready, a preview with 2 Successes returns `roll_tables = { tables: [Town Spirits, Spirit Interests], times: 2 }` and no `draws`; the caster has no draws kept.

**A committed cast draws once per Success.** With the dice coming up 5, 2, 3 and then 2, 9, 10, committing with 2 Successes returns two `draws`, and the caster's `drawn` is one entry for `Whisper to Spirits` with the lines
`Town Spirits: Humanoid → Baker · Spirit Interests: Something lost or taken (d10: 5, 2, 3)` and
`Town Spirits: City Animal → Bird spirit · Spirit Interests: Something it could not understand (d10: 2, 9, 10)`. Another Combatant has none. A Combat State reloaded from its file has the same.

**No Success draws nothing.** Committing with 0 Successes returns `roll_tables.times = 0` and `draws = []`; nothing is kept.

**A Critical is kept with the draws.** `Critical Ace Threshold = 3`, `Critical Success Threshold = 4`. Finished with 4 Successes and 3 Aces, the cast returns `critical: true` and the caster's `drawn` entry carries `critical: true`; the Game Master's card reads `Whisper to Spirits · Critical`. With 4 Successes and 2 Aces neither does. Begun with 4 Successes and 3 Aces, the cast returns no `critical`.

**The draws stay until cleared.** The Game Master's Encounter page lists both lines with a Clear button. *Clear Counter* with `kind = drawn`, `name = "Whisper to Spirits"` empties them and the page no longer lists them.

**A new cast's draws take the place of the last.** Casting *Whisper to Spirits* again and finishing it with 1 Success, the dice coming up 7, 7, 7, leaves one entry with the one line
`Town Spirits: Humanoid → Sailor · Spirit Interests: Something it badly wanted (d10: 7, 7, 7)`.

**The builder asks for the check and no target.** With the cast ready and a Dice Cap of 6, the Dice step offers 4, 5 and 6 dice and the Target step one automatic option, `none`.

## Luck Points

**Per-Combatant Luck clears at start of that Combatant's turn.** Bard Combatant has `luck_points = 5`. After Apply Per-Turn Cleanup at the end of their turn: still `5`. When their next turn begins: `luck_points = 0`.

**A turn the Bard cannot take clears it too.** The Bard has `luck_points = 3` and is paralyzed. Through the rest of the Round it stays `3`; once the Bard's turn has been started (or automated) it is `0`, and the Bard, freed afterwards, is offered no Luck step on the next Combatant's roll. The same for a Bard who is Dying. A Dead Bard's is cleared as *Advance Turn* passes over it.

**It is spent on any other creature's roll.** The Bard, a Player Character with `luck_points = 3` who knows *Unsettling Words*, is offered a Luck step — amount `3`, to inspire or to unsettle — on an enemy's attack, on another Player Character's and on a Non-Player Character's, each with the attacker's roll and the defender's among its Rolls; on a cast, with the caster's roll and the target's. A Bard who is a Non-Player Character is offered the same on a Player Character's attack and on an enemy's.

**Never in its holder's own action.** The same Bard attacks, or casts: no Luck step is offered for the Bard's own Luck — not on the Bard's roll, and not on the defence or the Save against it. A Reaction is not used on one's own action.

**DM Luck Points persist across turns and rounds.** With `dm_luck_points = 4`, advancing through several turns and a Round boundary leaves `dm_luck_points = 4`. Only End Combat clears it.

## Creature Predicates

**Can Act delegates to Conditions.** Combat asks Conditions whether the Combatant has any "cannot act" Active Effect (Paralyzed, Unconscious) or is Dying / Dead. Result is forwarded.

**Is Dying / Is Dead delegate to Conditions.** Same pattern.

**Can React.** A baseline Combatant can react. One carrying `distracted` cannot (it can still act). One carrying `paralyzed` can neither act nor react.

## Conditions on a turn

**Distracted: one Main Action, no full round attack.** A Combatant carrying `distracted` begins its turn with `main_actions_remaining = 1` and `weapon_attacks_only = false`. Without the Condition: 2 and `true`.

**Stunned: the turn comes up empty.** A Combatant carrying `stunned` is not passed over. It begins its turn with `main_actions_remaining = 0`, `weapon_attacks_only = false`, and *Get Combat Pool* returns 0.

**A one-turn stun costs exactly one turn.** A is acting and lays `stunned` on B for 1 turn. B's next turn begins with 0 Main Actions; when that turn ends the Condition is gone, and the turn after it begins with 2. Had B been the Acting Combatant when the Condition landed, it would carry `turns_left = 2`: the turn it is in the middle of is not counted.

**Burning.** A Combatant that is Burning 3 begins its turn: 4 fire damage lands (`{moderate: 4}`: 3, and the fire Type's `damage_bonus` of 1). A Creature with `regeneration` that is burning mends nothing that turn — the fire damage is an unhealed elemental wound.

**Regeneration by Tier.** A Tier 0 Creature with `regeneration` and 5 Minor Damage begins its turn: 4 Minor remain (`floor(0.5 + 1) = 1`). A Tier 2 one: 2 remain (`2 + 1 = 3`).

**A Spell that heals each turn.** Regrowth (Tier 3: `mending: {minor: [1, 1], moderate: [1, 5], cures: [blind]}`, 10 turns) on a Creature with `{minor: 12, moderate: 4}` and `blind`: after 10 of its turns it carries `{minor: 2, moderate: 2}` and is not blind; an 11th heals nothing. Knit Skin (`minor: [1, 10]`) heals its 1 on the 10th turn alone.

**The turn of a Creature that cannot act still counts.** Order A, B, C; B carries `paralyzed` for 1 turn, laid while A is acting. *Advance Turn* from A skips B, which cannot act: B's turn is started and ended in that step, C is acting and B's `paralyzed` is gone. On the next Round, *Advance Turn* from A lands on B.

**A skipped Creature with something to do is not skipped.** B is `paralyzed` and Bleeding: *Advance Turn* from A stops on B, whose turn waits on its Bleeding save and offers no action. B is `stunned` by a Spell with a Free Save at the start of the turn: the turn stops on B and waits on it. Made, B has its Main Actions. B is `stunned` and `prone` from Hideous Laughter: its turn has no Main Actions and, ended, waits on its Free Save. Made, B is `prone` alone.

**A turn whose upkeep frees the Creature is its own.** B is Dying and has `regeneration`. *Advance Turn* from A lands on B; *Start Turn* runs B's upkeep once, and when the mending leaves B no longer Dying, B has its Main Actions.

**The Dead get no upkeep.** A Dead Combatant that is Burning 3 is passed over without taking the fire damage.

**Afflicting Areas.** Poisonous Cloud (Tier 2), Competency 2, casting attribute 18, caster of Tier 3: 2 + 2 + 3 + 4 = 11 before Successes. Cast with 5 Successes on a Creature, which rolls no Save: nothing yet; it starts its turn inside: choking death 16, first resolved on its next turn. A second turn inside: 11 more. A Creature that walks in after the cast: 11.

**Lingering Areas.** Fireball (Tier 3, `linger: quarter`), casting attribute 18, no Competency, caster of Tier 4 and rank 3, cast in Round 10 on (10, 10): its Zone Effect keeps `floor(18 / 4) + 3 = 7` fire damage, and ends in Round 13.

- A Tier 4 Creature whose Token is at (10, 10) begins its turn: 7 + 1 (`damage_bonus`) = 8 fire damage, and its `turn_start` names Fireball with 8. Beginning a second turn there: 16 in all.
- A Token at (13, 13) is inside the radius's bounding square and outside the circle (its centre is 4.9 squares away): nothing.
- A Tier 5 Creature inside: `7 - 5 + 1 = 3` (Tier Mismatch).
- A `paralyzed` Creature inside: nothing when *Advance Turn* lands on it, 8 once its turn is started.
- A Creature that has moved its Token out: nothing.
- In Round 13 a Creature inside still takes 8; in Round 14 it takes nothing, and the next turn to begin takes the Zone off the Map.
- Sacred Pyre keeps radiant damage the same way. Firestorm (Tier 4, no `linger`) keeps none.
- Fireball cast twice by the same caster: two Zone Effects and two Zones.
- A Token of size 1 at (13, 10) is inside a radius-4 circle on (10, 10) and one at (14, 10) is not; at (11, 11) it is inside a square of side 4 there and at (12, 10) it is not.

**An Area that spares its caster.** Brilliant Light, casting attribute 20, Competency 2, Tier 3: a human that starts its turn in it takes `floor(20 / 4) + 3 + 2 = 10` radiant damage and a banshee (undead) 20; its caster takes none. Pitch Darkness deals both of them 10 emotional damage.

**Conditions from a Save.** A Cast whose Save has `fail: stunned` and whose `duration` is `1 turn`: a target that fails carries `stunned` with `turns_left = 1`; a target that saves carries nothing. With `fail: [stunned, prone]` the failing target carries both. With `success: dazzled`, the target that saves carries `dazzled`. With a `duration` of `rank minutes` the Condition carries no turn count. With `save_target: observers`, nothing is laid on the one who rolls. A `fail` outcome of `halved` lays nothing.

**A fumbled Save.** Default Success Threshold 2, Default Fumble Threshold 2; the caster rolled 2 Successes. A Save with `fail: distracted` and `fumble: stunned`:
- The target rolls 4 Successes: `saved_negated`, it carries nothing.
- The target rolls 3, 0, or −1: `failed_save`, it carries `distracted`.
- The target rolls −2: `fumbled_save`, it carries `stunned` and not `distracted`.
- The same Save with no `fumble`, rolled at −3: `failed_save`, `distracted`.
- A Spell whose Save and whose Area's `on_enter` both read `fail: [hampered, held]`, `fumble: [hampered, pinned]`, `success: hampered` (Strangling Vines): the target that rolls −2 carries `hampered` and `pinned`, not `held`; the one that rolls 0 `hampered` and `held`; the one that saves `hampered` alone.

**Area Saves.** Lesser Web (`fail: hampered`, `fumble: held`) and Quicksand (`deepens: [held, pinned, buried]`):
- A Token moved from outside a Zone to inside it: one Save is asked. Moved again inside, or out: none.
- A creature hampered by Lesser Web ends its turn there: it is asked, since a fumble would hold it. Once held by it, it is not asked again.
- Create Pit has no `on_end_of_turn`: ending a turn in it asks nothing.
- Quicksand cast on a creature that fails its Dexterity Save: nothing is laid, and the Strength Save is asked. One that makes it is asked nothing.
- Its Strength Saves failed one after another: held, then pinned, then *buried* named and nothing laid. Pinned, it cannot react, so the third fails without a roll.

**Add / Remove Condition.** *Add Condition* `burning` with `amount = 3`: the Creature is Burning 3. Again with `amount = 5`: Burning 5, one Effect (same Source ID `dm:burning`). *Add Condition* with a name the catalog does not hold returns false and lays nothing. *Remove Condition* `burning` removes it, and removes a `stunned` laid by a Cast just the same.

**Break Free.** A held Creature whose check has 2 Successes is no longer held; with 1 Success it stays held. Either way one Main Action is spent and the full round attack ends. A check of 5 dice spends 5 Combat Pool dice; of 4 dice, 4; a check of 3 dice would cost 4 (the Main Action Minimum). With 3 dice left in the Combat Pool a check of 4 dice is refused: the Creature stays held, with its 3 dice and both Main Actions. When the Game Master sends a figure of 2 for a check of 6 dice, 2 dice are spent. A pinned Creature that breaks free is held; a frozen one is hampered, and has nothing more to break free of. Pinned for 3 turns and broken free of: held with 3 turns left. A Creature both held and pinned breaks free of pinned first. *Break Free* for a Creature that is only prone is refused and spends nothing. Held's penalty on Strength and Dexterity checks is not on the Break Free's Roll, with Athletics or with Acrobatics; a shaken Creature's penalty is.

**Can Move?** False for a held, a frozen and a pinned Creature, whose *Move* is refused with nothing spent; true for a hampered one, which moves.

**Break free only.** A frozen or pinned Creature is offered only Break Free and has no Reaction; a held one keeps its other actions and its Reactions.

**No aggressive actions.** The Bard is a Player Character; the Orc and the Wolf are not. Every one of them knows *Fleeting Calm* (a Wisdom save, `fail: lulled`, `1 turn`), *Fire Dart* (an attack roll), *Daze* (a Save its target rolls) and *Divine Favor* (neither).

- The Bard casts Fleeting Calm at the Orc. The Orc fails: it carries `lulled` with `turns_left = 1`. The Orc saves: it carries nothing.
- The lulled Orc's attack on the Bard is refused, previewed or committed — `<the Orc's name> is lulled: no aggressive actions` — and so are its Fire Dart and its Daze. Its Divine Favor on itself is cast, and so is its Fleeting Calm at the Bard; it is still lulled after both.
- Its Cast list holds Fire Dart back with that reason and leaves Fleeting Calm open.
- With `lulled` removed by the Game Master, its attack goes through.

**Ended by a hostile action.** The Orc and the Wolf are both lulled.

- The Bard's attack on the Wolf, previewed: it names `lulled` on the Orc and the Wolf as what it ends, and both still carry it. Committed, hit or miss: neither does.
- The Bard's Fire Dart at the Orc, committed: neither carries it.
- With only the Wolf lulled, the Orc's attack on the Bard ends nothing: the Bard is not the Wolf's ally.
- With only the Wolf lulled, the Bard's Fleeting Calm at the Orc ends nothing, and the Orc is lulled too; nor does the Bard's Divine Favor on the Wolf.

**Clear Counter.** A Creature with 3 Shock, an Acid Counter of 4, `bleeding` at Potency 2, 1 Minor and 2 Major damage. *Clear Counter* `shock`: Shock is 0 and nothing else changes. `pain`: the Acid Counter is 0 and no damage is dealt. `affliction` `bleeding`: no Affliction is active. `major`: the Major damage is gone and the 1 Minor stays. *Clear Counter* with an unknown `kind`, or `affliction` for one that is not active, returns false and changes nothing.

**Rerolls from Conditions.** Attack rolls at TN 7.

- Target under `full_concealment`: dice `[2, 9, 3, 7, 10]` reroll the 9, the 7 and the 10, each once; the 2 and the 3 stay. With a Luck penalty of 1 as well, the same three dice are rerolled and no fourth.
- Target under `partial_concealment`: dice `[10, 9, 8, 2]` reroll the 10 alone. With a Luck penalty of 1 as well, the 10 and then the 9 — the highest Success left.
- A rerolled die that lands on an Ace again stays.
- Target under `full_concealment` and `partial_concealment`: every Success is rerolled, named for full concealment alone.
- A `blind` attacker rerolls every Success against any target, on the weapon's extra dice too.
- A target with no such Condition: no reroll, and one set by an earlier target choice is shed.
- A Spell that rolls an attack at one target under `partial_concealment` rerolls its casting Roll's Aces; a Spell with a Save and no attack roll rerolls nothing against a fully concealed target, nor for a blind caster.
- A player's roll sent in as `[10, 10, 9]` with only the first die rerolled, against a target under `partial_concealment`: the second 10 is rerolled where the roll is scored; the first is not rerolled again.

**Casting check modifiers.** A caster carrying `dazzled` (−1 to `attack_checks`) casting a Spell that makes an attack roll has that −1 on its casting Roll; casting a Spell that makes none, it does not.

## Critical Modifier For

**Damage Type with critical_value Mechanic.** A Damage Type with `critical_value: 4` mechanic returns 4. The attacker's Roll is built with `critical_modifier = 4`.

**Damage Type without critical_value.** Returns the Roll struct default of 2 (per `../dice_resolution/dice_resolution_design.md`).

## Tier Mismatch

The Ascendancy (Check) half is tested in the JavaScript suite (`test/check_resolution/ascendancy.test.js`); the Inherent damage-reduction half is tested here / in `spec/encounter`.

**Inherent damage reduction scales with the Tier difference.** `inherent_damage_reduction(defender, attacker)` returns `5 × Δ` when the defender out-Tiers the attacker (`(3, 1) → 10`), and 0 when the defender is equal or lower (`(1, 1)`, `(1, 3) → 0`). Tier 0 counts as 0.5 and the result is floored (`(1, 0) → 2`).

**Inherent DR is subtracted in resolve_attack_payload.** A Tier-3 defender struck by a Tier-1 attacker for net 12 takes `12 − (5 × 2) = 2`; the result reports `inherent_dr: 10`. No reduction applies when the attacker is equal or higher Tier.

**Default Spell damage adds Quarter Mod, or Half Mod under `damage_mod: half`.** A casting stat of 14, casting bonuses of 2 and 3 Successes deal `3 + 2 + 3 = 8`; with `damage_mod: half` they deal `7 + 2 + 3 = 12`. Fire Dart (`quarter`) and Fire Bolt (`half`) cast with a stat of 18 and 3 net Successes deal `4 + 3 = 7` and `9 + 3 = 12` before the casting bonuses. The Spell's Tier adds nothing; a penalty on the casting roll comes off.

**Inherent DR also applies to spell damage (resolve_cast_payload).** A Tier-3 target hit by a Tier-1 caster's 14-damage spell takes `14 − (5 × 2) = 4`; it is subtracted from each resolved damage Effect (after Save halving) so preview and commit agree. None applies when the caster is equal or higher Tier; `caster.tier_bonus` (Glorious Charge) shrinks the gap.

**Effective-Tier override shrinks the gap.** Passing `attacker.tier_bonus` to the attack payload raises the attacker's effective Tier for that attack — Glorious Charge's +1 against a one-Tier-higher foe drives Δ to 0, dropping the Inherent DR to `inherent_dr: 0`.

**Ascendancy on the Check (JS).** `Ascendancy.modifier(bonus_penalty_list)` returns `['Ascendancy', floor(2 × gap)]`, where the gap is the Roll's strongest Inherent Bonus minus its strongest Inherent Penalty after propagation — a Bonus when its own Inherent is stronger (`[['Inherent', 2], ['Inherent', -1]] → +2`), a Penalty when the crossed Penalty is stronger (`[['Inherent', 1], ['Inherent', -3]] → −4`), and null when they balance or no Inherent entry exists. A zero or absent side of the comparison reads as 0.5 — the Tier-0 value — so a lone crossed `['Inherent', -1]` yields `−1`. No Tier is read. `CheckResolution` runs it after Propagation; its entry is never inverted back onto the other side. The full worked examples live in `../check_resolution/check_resolution_tests.md` → *Ascendancy*.

