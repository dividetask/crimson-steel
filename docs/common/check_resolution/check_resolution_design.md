@chapter 3 Checks

# Check Resolution

@player
A **check** is what the rules call for when an action can fail: swinging a sword, sneaking past a guard, forcing a stuck door, persuading a noble. A check is made of one or more rolls (Chapter 2).

The **primary roller** is the creature making the check: the attacker in an attack, the creature saving in a save. Whether or not the check is successful is determined from their perspective.

Everyone else who rolls is either helping (**assisting rolls**) or working against (**hindering rolls**) the result. They roll at their own TN, but never have starting successes or starting flops. An assisting roll adds its net successes to the primary roll’s; a hindering roll subtracts its own. An assisting roll keeps its bonuses and penalties to itself. Hindering rolls add the inverse of their bonuses and penalties to the primary roll, and the primary roll adds the inverse of its own to every hindering roll, changing their TNs.

A check with only one creature rolling is an **individual check**.

@implementation
Owns multi-Roll composition: cross-side modifier propagation, aggregating Degrees of Individual Success across Rolls, and ordering Rolls relative to each other. Single-Roll mechanics live in `dice_resolution_design.md` and are not duplicated here — Check Resolution defers all per-Roll math to the dice resolution domain.

## The result

@player
The primary roll’s net successes, with every assisting roll’s added and every hindering roll’s subtracted, are the check’s net successes. They give the check its outcome, as for a roll (Chapter 2). The aces for a critical success must be on the primary roll: at least {{Critical Ace Threshold}} of them.

A fumble comes from the check’s net successes and can happen even if the primary roller doesn’t roll any flops.

*Example.* You and two allies push against a door that a guard holds shut.

| Roll | Who | Net successes |
| --- | --- | --- |
| Primary | You | +3 |
| Assisting | First ally | +1 |
| Assisting | Second ally | −1 |
| Hindering | The guard | +3 |

The check’s net successes are 3 + 1 − 1 − 3 = 0: a failure.

## Bonuses cross over

@player
The primary roll’s bonuses count as penalties on every hindering roll, and every hindering roll’s bonuses count as penalties on the primary roll. Penalties cross the same way, as bonuses. Only bonuses and penalties cross, and only between the primary roll and hindering rolls. Rerolls, nudges, starting successes and starting flops stay on their own roll, and so does everything on an assisting roll.

*Example.* You attack from high ground with a +2 circumstance bonus; your target dodges under a spell that gives it a +1 guidance bonus. Your roll has a TN of {{Base Target Number - 1}}: your circumstance bonus lowers it by 2, and their guidance bonus raises it by 1. Your target’s roll has a TN of {{Base Target Number + 1}}: your circumstance bonus raises it by 2, and its guidance bonus lowers it by 1 (Chapter 2).

## Ascendancy

@player
Every creature has an inherent bonus from its tier (Chapter 6), and it counts on every check the creature makes, skill checks included. Wounds and other afflictions grant an inherent penalty on saves against them based upon the inflicting creature’s tier. When creatures of different tiers roll against each other, ascendancy widens the gap.

The primary roll compares its inherent bonus with the strongest inherent bonus among the hindering rolls; each hindering roll compares its own with the primary roller’s. If yours is higher, you gain an ascendancy bonus of {{Ascendancy Per Point}} for each point of difference; if theirs is higher, you take an ascendancy penalty of the same size. A tier 0 creature’s inherent bonus counts as {{Tier Zero Value}} here, and the result is rounded down. Ascendancy does not cross over.

Ascendancy applies to every check where another creature’s inherent bonus counts against you as a penalty: attacks, opposed checks, any check with hindering rolls, and saves against a creature’s spell, poison or affliction, even when that creature doesn’t roll.

*Example.* At a base TN of 8 and ascendancy of 2 per point, Adam (inherent +2) attacks Dawn (inherent +1), who dodges.

- **Adam** counts his inherent +2, Dawn’s inherent bonus as a −1 penalty, and +2 ascendancy for being a point ahead: TN 5.
- **Dawn** counts her inherent +1, Adam’s as a −2 penalty, and −2 ascendancy: TN 11, which stops at the maximum of 9.

Now Carol (inherent +3) casts a spell to deflect the attack, adding a second hindering roll. Only the strongest inherent bonus against Adam counts, Carol’s, so he is now a point behind.

- **Adam** counts his inherent +2, Carol’s inherent bonus as a −3 penalty, and −2 ascendancy: TN 11. It stops at 9, and the 2 points past it become 2 starting flops.
- **Dawn** is unchanged: TN 9.
- **Carol** counts her inherent +3, Adam’s as a −2 penalty, and +2 ascendancy for being a point ahead: TN 5.

## Skill checks

@player
A **skill check** is made with a skill: climbing a wall, picking a lock, spotting an ambush. Allies who can lend a hand add assisting rolls; creatures working against you add hindering rolls, as the guard holding the door does. The DM makes a task easier or harder with a circumstance bonus or penalty; the net successes a check needs never change.

## Opposed checks

@player
In an **opposed check** two creatures are each acting, and each tries to get the better of the other: a lie against the listener’s sense motive, sneaking or a disguise against a guard’s perception, two rivals racing for the same rope. Each has its own primary roll, with its starting successes and starting flops, and either side can have assisting rolls. Subtract one side’s net successes from the other’s. If one side comes out {{Default Success Threshold}} or more ahead, it succeeds. Anything closer is a tie, and nothing happens.

A creature that only resists is not a primary roller. In a combat maneuver, for instance, the attacker is the primary roller and the target’s roll hinders it (Chapter 10).

Critical successes and fumbles still happen in an opposed check. Skill and attribute checks give them no set effect, so the DM decides what they bring.

## Saving throws

@player
A **saving throw**, or **save**, resists something done to you: a spell, a poison, a trap. Most saves are named for an attribute: a Dexterity save, a Strength save. Some spells let a skill stand in, such as a sense motive save against a spell or a lore check against an illusion. The creature saving is the primary roller and saves when the check succeeds. Resisting a combat maneuver is not a save (Chapter 10).

When a creature or a trap causes the save, its roll hinders yours. Nothing rolls against a save from bleeding, a poison already in your blood or a lingering spell, but the inherent bonus of the creature that caused it still counts against you as a penalty.

A spell that catches several creatures gives each of them a separate save. The caster throws once, and that throw hinders every save. Its TN can differ from one target to the next, because each target’s bonuses cross over to it differently.

## Attack rolls

@player
An **attack roll** is a weapon attack, or a spell with an attack roll. The attacker is the primary roller.

Targets, and allies with certain spells or abilities, can answer with a **defense**, a hindering roll. The attacker is still the only primary roller. Dodging, blocking and parrying are allowed if the target is aware of the attack and has combat dice to spare.

## Common types

### Roll Lists

@implementation
A Check is two ordered lists of Rolls:

- `supporting_roll_list` — required, non-empty. The first entry is the Primary Roll.
- `opposing_roll_list` — may be empty. The first entry is either the lead Hindering Roll or null. A null first entry indicates the Check has Hindering Rolls but no lead.

Each Roll uses the structure defined by the dice resolution domain. Check Resolution does not extend or modify it.

### Per-Roll Result

@implementation
A single Roll's resolved result, as returned by dice resolution's roll-with-TN entry point: `tn`, `starting_value`, `initial_dice`, `reroll_changes`, `nudge_changes`, `final_dice`, `dois`, `critical_count`, `outcome`. Check Resolution does not interpret these fields; it just collects and forwards them.

## Kinds of Check and the primary roller

@implementation
A Roll may carry an optional boolean **`primary`**. After cross-side propagation each Roll is marked primary by this rule, and TN computation gives a Roll with `primary: false` a Starting Value of 0 — its `starting_contribution` and the overflow past the TN bounds both drop. Its TN is unchanged.

1. A Roll's own `primary` flag wins.
2. Otherwise, in a Spread Check every Supporting Roll is primary and no Hindering Roll is.
3. Otherwise only the Primary Roll is primary.

So an Attack Roll, a Saving Throw and an Individual or Assisted Check need no flag: the builder lists the primary roller's Roll first, a save before the casting check it answers. An Opposed Skill Check's lead Hindering Roll is flagged `primary: true`. A weapon's extra dice never take a Starting Value either.

The builders send a save answered by a cast as the Check above with its Rolls flagged: the save `primary: true`, the casting check `primary: false` (`set_primary`; `ServerBuilder#primary?` for the tablets). Propagation and Starting Values come out as for the save listed first, and the server decides the save by the saver's net (`Encounter::Cast.resolve_save`, `save_margin`). The DM's opposed skill check (`combatant_skill_rolls`) keeps the Starting Value of the first Roll on each side and zeroes the rest.

## Public entry points

### Compute Check parameters

@implementation
Pure calculation — no dice rolled. Applies cross-side modifier propagation to each Roll's `bonus_penalty_list`, then asks dice resolution to compute each Roll's TN and Starting Value (dice resolution derives the Tier-mismatch Ascendancy entry itself, during TN computation — see **Ascendancy** below).

Input: a Check (two Roll lists).

Returns: parallel lists of `{tn, starting_value}` results. The list shapes match the input — `supporting_results[i]` corresponds to `supporting_roll_list[i]`, and similarly for hindering.

Used by interfaces that preview a Check before rolling — for example, a tooltip showing what TN each participant would face.

### Resolve a Check

@implementation
The full pipeline. Applies cross-side propagation, runs each Roll through dice resolution's full roll-with-TN entry point (which derives the Ascendancy entry from the propagated Inherent imbalance), aggregates per-Roll results into the Check-level Degree of Success, and classifies the Check Outcome.

Input: a Check.

Pipeline:
1. Apply cross-side propagation to produce a propagated copy of each Roll. Ascendancy is no longer a Check step — TN computation derives it per Roll. See **Cross-side propagation** and **Ascendancy** below.
2. For each prepared Roll, invoke the roll-with-TN entry point in dice resolution.
3. Sum DoIS from Supporting results minus DoIS from Hindering results to produce `degree_of_success`.
4. Classify `degree_of_success` against the outcome thresholds via the dice resolution classifier. See **Check Outcome classification** below.

Returns:

| Field | Type | Description |
|---|---|---|
| `supporting_results` | list of Per-Roll Result | Aligned with `supporting_roll_list`. |
| `opposing_results` | list of Per-Roll Result | Aligned with `opposing_roll_list`. May be empty. |
| `degree_of_success` | signed integer | Sum of Supporting DoIS minus sum of Hindering DoIS. |
| `outcome` | Check Outcome (success, failure, or fumble) | Derived from `degree_of_success`. |

Callers that walk the resolution step-by-step (e.g., a UI that lets the GM fudge dice between Rolls) can call dice resolution's per-Roll entry point directly and aggregate themselves; this entry point is the convenience bundle for "resolve everything at once."

### Roll and Sort

@implementation
For Rolls used purely for relative ordering — no TN, no Successes, no propagation. Calls dice resolution's no-TN roll entry point on each Roll, then sorts the resulting Dice Result Strings descending (lex compare).

Input: a list of Rolls.

Returns:

| Field | Type | Description |
|---|---|---|
| `results` | list of dice resolution no-TN results | Aligned with the input list. |
| `order` | list of integers | A permutation of `[0..n-1]`. The first entry is the index of the Roll that ordered highest. |

Tie-breaking is by original list index — the Roll appearing earlier in the input list wins ties. Callers needing a different tie-breaker reorder `results` themselves after this returns.

This entry point does not apply cross-side propagation, does not aggregate, and does not classify a Check Outcome. It is a self-contained helper for ordering use cases.

## Operations

### Cross-side propagation

@implementation
Bonuses and Penalties on Rolls on one side are inverted (Bonus ↔ Penalty) and added to the `bonus_penalty_list` of specific Roll(s) on the other side. The propagation rules:

- The Primary Roll receives inverted entries from **every** Hindering Roll.
- The lead Hindering Roll receives inverted entries from **every** Supporting Roll.
- Other Supporting Rolls receive inverted entries from the lead Hindering Roll only.
- Other Hindering Rolls receive inverted entries from the Primary Roll only.

Only `bonus_penalty_list` propagates. `starting_contribution` and Roll Modifiers (reroll, nudge, failure modifier, critical modifier) do not. A lead Hindering Roll's reroll doesn't affect the Primary Roll's dice; a Supporting ally's `starting_contribution` doesn't affect anyone else's Starting Value.

The propagation is structural — every entry in a Roll's `bonus_penalty_list` propagates per the rules above, **except** Bonus Types named in the Roll's optional **`no_propagate`** field (a list of Bonus Type names). Those entries stay on the Roll's own side: the Roll's own Target Number still includes them, but they are **not** inverted onto the opponent. (A Dodge uses this so its Competency helps the dodger's own Roll without penalizing the attacker.)

Every Bonus Type keeps its name when it crosses — an opponent's Inherent Bonus arrives as an Inherent Penalty. The Tier-mismatch **Ascendancy** amplification then reads that imbalance, but it is no longer a Check operation: it is derived per Roll during TN computation (see **Ascendancy** below).

When `opposing_roll_list` is empty, no Hindering Roll exists to propagate from, and the Primary Roll receives no inverted entries. Other Supporting Rolls also receive no inverted entries (they would have received them from a non-existent lead Hindering Roll). The Check resolves with Supporting-side DoIS only.

### Ascendancy

@implementation
The Tier-mismatch Ascendancy amplification is **not** a Check Resolution step. It is derived per Roll, from the Roll's own Inherent imbalance, as a step of **TN computation** (Roll Resolution) — see `../dice_resolution/dice_resolution_design.md` → *Ascendancy*. Moving it there lets *any* Roll with an Inherent Penalty derive it, not only combat Checks (an Affliction save, composed one-sidedly, gets it too).

Check Resolution's only role is to deliver the Inherent entries the derivation reads: cross-side propagation inverts each side's Inherent onto the other as an Inherent Penalty (keeping its name), so after propagation a Roll holds its own Inherent Bonus plus the strongest opponent's Inherent as a Penalty. The amplification then multiplies that gap by {{Ascendancy Per Point}} at TN time.

Worked examples — Adam is the Primary Roll, Dawn the lead Hindering Roll, Carol another Hindering Roll. The lists shown are **after propagation**, before TN computation derives each Roll's Ascendancy:

1. **Everyone equal.** All Rolls carry `Inherent +2`; each ends with `Inherent +2` and a crossed `Inherent −2` — balanced, so TN computation derives **no Ascendancy anywhere**.
2. **Adam +2 vs Dawn +1.** Adam ends `Inherent +2`, `Inherent −1` (Dawn's, crossed) → TN computation derives `Ascendancy +{{Ascendancy Per Point}}`. Dawn ends `Inherent +1`, `Inherent −2` → `Ascendancy −{{Ascendancy Per Point}}`.
3. **Adam +2 vs Dawn +1 (the lead Hindering Roll) and Carol +3 (hindering).** Adam receives every Hindering Roll's Inherent (−1 and −3); per-Type stacking counts only the −3 → `Ascendancy −{{Ascendancy Per Point}}`. Carol receives Adam's +2 (`Inherent +3`, `Inherent −2`) → `Ascendancy +{{Ascendancy Per Point}}`. Dawn receives the +2 (`Inherent +1`, `Inherent −2`) → `Ascendancy −{{Ascendancy Per Point}}`.

Combat is what places Inherent entries on Rolls — a Creature's own Tier Inherent on its attack, cast, and defense Rolls (emitted even at Tier 0, as a `0`, so it crosses and the opponent's Ascendancy gate fires; a Spell's Tier rides the casting Roll as a **Guidance** Bonus, not an Inherent, so it stays out of the Ascendancy). When one side does not roll at all (a No-defense attack), the combat builder injects the un-rolled side's Inherent, negated — `0` included — so the gap, and the derived Ascendancy, match the defended case. Opposed *skill* checks carry no Inherent entries and so derive nothing.

### Spread Check (area effects)

@implementation
A Check flagged `spread: true` models an **area effect**: every creature caught makes its own Saving Throw against one casting Roll. Each save is a Primary Roll, so the Supporting side holds the saves — *N independent* Rolls, peers, none leading the others — and the Hindering side holds the caster's Roll, with any Roll supporting the cast behind it.

A Spread Check is **one Saving Throw for each caught creature, all sharing the caster's dice**. Each follows the Saving Throw rules by itself:

- **Preparation is per save.** For each caught creature the save and the casting Roll are prepared as a Check of their own: the caster's casting bonuses (Competency, the caster's own Tier Inherent, the Spell's Tier as a Guidance Bonus, …) invert onto that save, and that save's bonuses, and no other creature's, invert onto the casting Roll. TN computation derives each Roll's Ascendancy from that pair's Inherent imbalance. So the casting Roll has **one Target Number for each save**, which may differ from creature to creature.
- **The dice are rolled once.** The caster rolls one set of dice. Against each save the same faces are counted at the Target Number that save gave the casting Roll, into a hindering DoIS for that save.
- **Resolution is per save.** `degree_of_success_i = Save_i DoIS − Hindering DoIS_i`, classified into its own Outcome. There is **no single Check-level Degree of Success** — the result is one Outcome per caught creature.

A burst (`../encounter/encounter_design.md` → *A burst*) shares one casting Roll between two Checks: an Attack Roll at the creature it is aimed at, the casting Roll first and that creature's Defensive Action hindering it, and a Spread Check of the Saves of the creatures around it.

A non-spread Check pools its Rolls: `Σ Supporting − Σ Hindering`.

### Check Outcome classification

@implementation
Once `degree_of_success` is computed, the Check Outcome is derived by calling dice resolution's "classify a value against outcome thresholds" entry point with `can_fumble = true`. The Default Success and Default Fumble Thresholds applied are the dice resolution config values.

A Check can always Fumble — the Roll-level "failure_modifier == 0 suppresses Fumble" rule does not apply at the Check level. A Saving Throw with a hindering Roll is the exception: its Outcome is `success` or `failure` by its Degree of Success, and whether it fumbled is read from the save's own Roll (a DoIS of −Default Fumble Threshold or less).

## Cross-domain interactions

@implementation
- Callers in higher-level domains construct a Check from per-creature Rolls and invoke either the parameters-only or full-resolution entry point.
- Cross-side propagation is a Check Resolution operation; the dice domain has no awareness of Check sides or propagation.
- Check Outcome classification is delegated to the dice resolution classifier so Default Success and Default Fumble Thresholds remain owned by dice resolution.
