@chapter 3 Check Resolution

# Check Resolution

@player
A **Check** is what happens when an action has a chance of failing — swinging a sword at a creature, sneaking past a guard, pushing open a stuck door, persuading a noble. Every Check builds on the single-Roll mechanics from the previous chapter; this one is about how multiple Rolls combine when more than one creature has a hand in the result.

@implementation
Owns multi-Roll composition: cross-side modifier propagation, aggregating Degrees of Individual Success across Rolls, and ordering Rolls relative to each other. Single-Roll mechanics live in `dice_resolution_design.md` and are not duplicated here — Check Resolution defers all per-Roll math to the dice resolution domain.

## The shape of a Check

@player
Every Check is two ordered lists of Rolls:

- The **Supporting side** — the participants trying to make the action succeed. Required, never empty.
- The **Opposing side** — the participants trying to make it fail. Often empty (when nothing actively opposes you).

The first Roll on each side has a special name:

- The **Primary Roll** is the first Supporting Roll. It is made by the Check's primary roller, the creature the Check is about: the attacker in an attack, the creature saving in a save.
- The **lead Opposing Roll** is the first Opposing Roll, when one exists. It is the Roll that answers the Primary Roll: the target's defense against an attack, the caster's casting Roll against a save. The Opposing side may have Rolls without a lead (a hazardous environment contributing resistance, for example); in that case the lead Opposer slot is left blank.

Any number of additional Rolls can pile in on either side — an ally throwing in moral support, a second guard joining the patrol — and they aggregate using the rules below.

## Common types

### Roll Lists

@implementation
A Check is two ordered lists of Rolls:

- `supporting_roll_list` — required, non-empty. The first entry is the Primary Roll.
- `opposing_roll_list` — may be empty. The first entry is either the lead Opposing Roll or null. A null first entry indicates the Check has Opposing Rolls but no lead.

Each Roll uses the structure defined by the dice resolution domain. Check Resolution does not extend or modify it.

### Per-Roll Result

@implementation
A single Roll's resolved result, as returned by dice resolution's roll-with-TN entry point: `tn`, `starting_value`, `initial_dice`, `reroll_changes`, `nudge_changes`, `final_dice`, `dois`, `critical_count`, `outcome`. Check Resolution does not interpret these fields; it just collects and forwards them.

## Kinds of Check and the primary roller

@player
Every Check has one or more **primary rollers**: the creatures whose own attempt or resistance the Check is about. A Check lists its primary roller first: the Supporting side is the primary roller's, and the Check's result is counted from it. Only a primary roller keeps its **Starting Value** — the free Successes or Starting Failures that Bonuses and Penalties past the TN limits turn into (see the **Dice Resolution** chapter). Every other Roll in the Check is a **helper**: it rolls at its Target Number like any Roll, but starts from zero. A helper's own 1s can still cost the side, but helping is always more likely to help than to hurt.

There are five kinds of Check:

| Kind | Who rolls | Primary roller |
|---|---|---|
| **Individual Check** | One creature, nobody else | That creature |
| **Assisted Check** | One creature attempts; allies add their Rolls to its side | The creature attempting |
| **Saving Throw** | The creature saving, sometimes against an opposing Roll | The creature saving |
| **Attack Roll** | The attacker, against the target's defense | The attacker |
| **Opposed Skill Check** | Two creatures, each working against the other | Both |

**What the target's Roll is called.** The word says whose Check it is, and no rule uses one where another applies.

| The target's Roll | Whose Check | Who must reach the Default Success Threshold |
|---|---|---|
| A **save** (a Saving Throw) | The target's: it rolls first | The target, to save |
| A **defense** (a Dodge, Block or Parry; a Skill answering a Skill) | The attacker's, or that of the creature attempting | The attacker or the creature attempting |

**Saving Throws.** A save is an Individual Check when nothing rolls against it — Bleeding, a poison, a lingering Spell. It is opposed when a hostile caster targets you (their casting check) or when a trap rolls against you. Either way the creature saving is the primary roller: its save is the Primary Roll, and the caster's or trap's Roll opposes it. The creature **saves** when the Check succeeds, its Successes less the opposing Roll's reaching the Default Success Threshold of {{Default Success Threshold}}; anything less and it has failed the save. A save is always named for an Attribute — a Dexterity save, a Strength save. A Roll with a Skill is never a save.

A Spell that catches several creatures makes one separate Saving Throw for each of them, each its own Check with that creature as its primary roller. The caster rolls only once: the same dice are scored against each creature's save, at the Target Number that creature's save gives the caster.

**Attack Rolls.** Weapon attacks, Spells with an attack roll and a Spiritual Weapon's strike. The target's Roll is a **defense**: its own Dodge, Block or Parry, an ally's shield blocking for it and any other Roll that joins the defense are helpers.

**Opposed Skill Checks.** A Skill against a Skill: a lie against Sense Motive, a Combat Maneuver against Athletics. The creature attempting rolls first and must reach the Threshold; the other's Roll is a **defense**. Unlike a defense against an attack it keeps its Starting Value: the first Roll on each side is a primary roller, and anyone who joins either side helps.

@implementation
A Roll may carry an optional boolean **`primary`**. After cross-side propagation each Roll is marked primary by this rule, and TN computation gives a Roll with `primary: false` a Starting Value of 0 — its `starting_contribution` and the overflow past the TN bounds both drop. Its TN is unchanged.

1. A Roll's own `primary` flag wins.
2. Otherwise, in a Spread Check every Supporting Roll is primary and no Opposing Roll is.
3. Otherwise only the Primary Roll is primary.

So an Attack Roll, a Saving Throw and an Individual or Assisted Check need no flag: the builder lists the primary roller's Roll first, a save before the casting check it answers. An Opposed Skill Check's lead Opposing Roll is flagged `primary: true`. A weapon's extra dice never take a Starting Value either.

The builders send a save answered by a cast as the Check above with its Rolls flagged: the save `primary: true`, the casting check `primary: false` (`set_primary`; `ServerBuilder#primary?` for the tablets). Propagation and Starting Values come out as for the save listed first, and the server decides the save by the saver's net (`Encounter::Cast.resolve_save`, `save_margin`). The DM's opposed skill check (`combatant_skill_rolls`) keeps the Starting Value of the first Roll on each side and zeroes the rest.

## Solo Checks — one Roll, no opposition

@player
The simplest Check has one Supporting Roll and nothing on the Opposing side. It resolves exactly like a Roll from the previous chapter: roll the dice, apply modifiers, score DoIS, classify the Outcome.

The only real reason to call it a "Check" instead of a "Roll" at that point is that the rest of the system speaks in Checks — so when an Ability says "make a Stealth Check," that's a one-Roll Check whose Roll Outcome is also the Check Outcome.

## Opposed Checks — cross-side propagation

@player
When both sides have Rolls, something distinctive happens: **Bonuses and Penalties propagate across sides, inverted.** A Bonus that helps the attacker becomes a Penalty against the defender, and vice versa. This is the rule that lets you skip a separate "attacker rolls, defender rolls, subtract" step — every modifier just lands on the right side automatically.

```mermaid
flowchart LR
  subgraph Sup["Supporting side"]
    I[Primary Roll]
    S2["Other Supporting Rolls<br/>(allies)"]
  end
  subgraph Opp["Opposing side"]
    D[lead Opposing Roll]
    O2["Other Opposing Rolls<br/>(other foes)"]
  end
  D -. inverts to .-> I
  O2 -. inverts to .-> I
  I -. inverts to .-> D
  S2 -. inverts to .-> D
  D -. inverts to .-> S2
  I -. inverts to .-> O2
```

The rules are uniform once you internalize the two lead roles:

| Roll | Receives inverted entries from |
|---|---|
| **Primary Roll** | every Opposing Roll |
| **lead Opposing Roll** | every Supporting Roll |
| Other Supporting Rolls | the lead Opposing Roll only |
| Other Opposing Rolls | the Primary Roll only |

Only Bonus/Penalty entries propagate. A defender's Reroll modifier doesn't affect an attacker's dice, and the Primary Roll's Starting Value doesn't subtract from the lead Opposer's. The cross-side effect is purely about TN shifting.

### Worked example — a Bonus on the Primary Roll becomes a Penalty on the lead Opposer

@player
The Primary Roll has a +2 Skill Bonus. The lead Opposer has a +1 Equipment Bonus. There are no other Rolls.

| Roll | Before propagation | After propagation |
|---|---|---|
| Primary | `[(Skill, +2)]` | `[(Skill, +2), (Equipment, -1)]` |
| Lead Opposer | `[(Equipment, +1)]` | `[(Equipment, +1), (Skill, -2)]` |

Each Roll then computes its own TN via the usual per-Type stacking and TN clamping from the Dice Resolution chapter. The Primary Roll now faces an *easier* TN (its +2 Skill stacks with a small inverted Penalty from the lead Opposer's Equipment), and the lead Opposer faces a *harder* TN (the +1 Equipment is partly canceled by the inverted Skill Penalty).

### Worked example — an ally piles on against the lead Opposer

@player
Two Supporting Rolls (the Primary Roll with `[(Skill, +5)]` and an unarmed ally with `[]`) face a lead Opposer with `[(Armor, +2)]`.

| Roll | Before propagation | After propagation |
|---|---|---|
| Primary | `[(Skill, +5)]` | `[(Skill, +5), (Armor, -2)]` |
| Ally | `[]` | `[(Armor, -2)]` |
| Lead Opposer | `[(Armor, +2)]` | `[(Armor, +2), (Skill, -5)]` |

The ally's empty list contributes nothing back to the lead Opposer — there's nothing to invert. But the lead Opposer's Armor still propagates to *both* Supporting Rolls (the lead Opposer is the lead Opposer, so it broadcasts to all Supporters). The ally's whole contribution on this Check is to throw an extra DoIS attempt at the lead Opposer, paying the inverted Armor cost in exchange for whatever dice they roll.

## Ascendancy — when raw power tips the scales

@player
Some Bonuses measure training or circumstance; the **Inherent** Bonus measures raw, Tier-derived power. When two sides of a Check aren't in the same league, the gap does more than shift a die or two — the system amplifies it with the **Ascendancy** modifier.

It works on the Inherent entries on a Roll, and nothing else. It is **not** a Check step — it's derived per Roll during TN computation (Roll Resolution), so any Roll with an Inherent imbalance gets it, combat or not (an Affliction save, which carries the saver's Inherent Bonus and the inflicter's Inherent Penalty, is amplified the same way):

1. For a combat Check, propagation runs first, so each Roll holds its own Inherent Bonus plus the other side's Inherent as an inverted Inherent Penalty. (A one-sided Roll like a save already has both entries.)
2. TN computation compares the Roll's strongest Inherent Bonus `B` with its strongest Inherent Penalty `P` (only the strongest of each counts, exactly like per-Type stacking).
3. If they differ, the Roll gains one extra entry: an **Ascendancy Bonus of {{Ascendancy Per Point}} × the gap** (rounded down) when its own Inherent is stronger, or an **Ascendancy Penalty of {{Ascendancy Per Point}} × the gap** when the Penalty is stronger. If they balance, nothing is added.

The **gate**: a Roll derives Ascendancy only when it carries an Inherent **Penalty** (an Inherent entry of value ≤ 0). A lone Inherent Bonus has no opponent, so it derives nothing; an opposed skill check, carrying no Inherent entries at all, likewise sees no Ascendancy. Nobody passes a Tier to Check Resolution; the Inherent entries carry all the information. An Inherent entry of `0` is carried for this derivation only: it is never shown among a Roll's bonuses, so a Tier-0 creature shows none. One wrinkle inherited from the Tier table: a Tier-0 creature's Inherent is 0, so a combat builder **injects a +0 Inherent Penalty** against a Tier-0 opponent precisely so the gate fires — and a zero side of the comparison counts as **{{Tier Zero Value}}**, the usual Tier-0 convention. Fighting a Tier-0 creature as a Tier 1 is a ±1 Ascendancy pair (`floor(2 × 0.5)`), not ±{{Ascendancy Per Point}}.

### Worked example — Adam, Ben, Carol, and Dawn

@player
Adam makes the Primary Roll and Ben supports him; Dawn makes the lead Opposing Roll and Carol opposes alongside her.

**Everyone equal.** All four carry `Inherent +2`. After propagation each Roll holds `+2` and a crossed `−2` — balanced. **No one gets an Ascendancy.**

**Adam +2 vs Dawn +1.** Adam ends with his `Inherent +2`, Dawn's crossed `Inherent −1`, and — one point ahead — an `Ascendancy +{{Ascendancy Per Point}}` Bonus. Dawn gets the exact opposite: `Inherent +1`, `Inherent −2`, `Ascendancy −{{Ascendancy Per Point}}`. Out-classing your opponent helps twice over.

**Adam +2 vs Dawn +1 and Carol +3.** Adam receives both Opposers' Inherents, but only the strongest (Carol's `−3`) counts against his `+2` — one point behind, so `Ascendancy −{{Ascendancy Per Point}}`. Carol, facing Adam's crossed `−2` with her `+3`, gains `Ascendancy +{{Ascendancy Per Point}}`. Dawn, facing the same `−2` with her `+1`, takes `Ascendancy −{{Ascendancy Per Point}}`. Even though Carol and Dawn are on the same side, each measures her own standing against the opposition.

## Aggregating to the Check's Degree of Success

@player
After every Roll resolves on its own, sum them across the two sides:

**Degree of Success = (sum of Supporting DoIS) − (sum of Opposing DoIS)**

The Degree of Success is the primary roller's: an attack's says how well the attacker hit, a save's how well the creature saved.

When this number is negative, its absolute value is the **Degree of Failure** — used by anything (damage, follow-on effects) that scales with how badly you missed.

### Worked example — three Supporting Rolls, two Opposing

@player

| Side | Roll | DoIS |
|---|---|---|
| Supporting | Primary | +3 |
| Supporting | Ally A | +1 |
| Supporting | Ally B | −1 |
| Opposing | Lead Opposer | +2 |
| Opposing | Hazard | +1 |

Degree of Success = (3 + 1 + (−1)) − (2 + 1) = 3 − 3 = **0**.

A Degree of Success of zero is a Failure — see the threshold rules below.

## From Degree of Success to Check Outcome

@player
The Check Outcome uses the same Default Success / Default Fumble Thresholds the per-Roll classifier uses:

- **Success** if Degree of Success ≥ Default Success Threshold, which is {{Default Success Threshold}}.
- **Fumble** if Degree of Success ≤ −Default Fumble Threshold, which is −{{Default Fumble Threshold}}.
- **Failure** otherwise — including a Degree of Success of exactly zero.

```mermaid
flowchart LR
  P[Apply cross-side propagation] --> R[Resolve each Roll<br/>through Dice Resolution]
  R --> A[Sum Supporting DoIS<br/>− Sum Opposing DoIS]
  A --> O{Check Outcome}
  O -->|≥ Success Threshold| OS[Success]
  O -->|≤ -Fumble Threshold| OF[Fumble]
  O -->|otherwise| OFail[Failure]
```

Unlike a single Roll, a Check **can always Fumble**. The per-Roll rule that says "a Roll with `failure_modifier = 0` can't Fumble" doesn't propagate to the Check level — even if every Supporting Roll individually ignores its 1s, the Check as a whole can still Fumble if its Degree of Success drops far enough below zero.

One Check is the exception: a Saving Throw that an opposing Roll answers. Losing to a strong cast is not a fumble. Such a save fumbles only when its own Roll comes up with {{Default Fumble Threshold}} or more net failures, whatever was rolled against it.

## Ordering-only Checks

@player
Some uses of the dice system aren't really about Success or Failure — they're about ordering Rolls relative to each other. A footrace, a Stealth-versus-Stealth chase, "who notices the assassin first." For those, Check Resolution has a separate entry point that:

- Runs Dice Resolution's no-TN ordering Roll on each input Roll
- Compares the resulting Dice Result Strings
- Returns a sorted permutation (ties broken by original list index)

There's no cross-side propagation, no DoIS aggregation, and no Outcome — the deliverable is just the order. If you need to break ties differently, reorder the results yourself afterward.

## Public entry points

### Compute Check parameters

@implementation
Pure calculation — no dice rolled. Applies cross-side modifier propagation to each Roll's `bonus_penalty_list`, then asks dice resolution to compute each Roll's TN and Starting Value (dice resolution derives the Tier-mismatch Ascendancy entry itself, during TN computation — see **Ascendancy** below).

Input: a Check (two Roll lists).

Returns: parallel lists of `{tn, starting_value}` results. The list shapes match the input — `supporting_results[i]` corresponds to `supporting_roll_list[i]`, and similarly for opposing.

Used by interfaces that preview a Check before rolling — for example, a tooltip showing what TN each participant would face.

### Resolve a Check

@implementation
The full pipeline. Applies cross-side propagation, runs each Roll through dice resolution's full roll-with-TN entry point (which derives the Ascendancy entry from the propagated Inherent imbalance), aggregates per-Roll results into the Check-level Degree of Success, and classifies the Check Outcome.

Input: a Check.

Pipeline:
1. Apply cross-side propagation to produce a propagated copy of each Roll. Ascendancy is no longer a Check step — TN computation derives it per Roll. See **Cross-side propagation** and **Ascendancy** below.
2. For each prepared Roll, invoke the roll-with-TN entry point in dice resolution.
3. Sum DoIS from Supporting results minus DoIS from Opposing results to produce `degree_of_success`.
4. Classify `degree_of_success` against the outcome thresholds via the dice resolution classifier. See **Check Outcome classification** below.

Returns:

| Field | Type | Description |
|---|---|---|
| `supporting_results` | list of Per-Roll Result | Aligned with `supporting_roll_list`. |
| `opposing_results` | list of Per-Roll Result | Aligned with `opposing_roll_list`. May be empty. |
| `degree_of_success` | signed integer | Sum of Supporting DoIS minus sum of Opposing DoIS. |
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

- The Primary Roll receives inverted entries from **every** Opposing Roll.
- The lead Opposing Roll receives inverted entries from **every** Supporting Roll.
- Other Supporting Rolls receive inverted entries from the lead Opposing Roll only.
- Other Opposing Rolls receive inverted entries from the Primary Roll only.

Only `bonus_penalty_list` propagates. `starting_contribution` and Roll Modifiers (reroll, nudge, failure modifier, critical modifier) do not. A lead Opposer's reroll doesn't affect the Primary Roll's dice; a Supporting ally's `starting_contribution` doesn't affect anyone else's Starting Value.

The propagation is structural — every entry in a Roll's `bonus_penalty_list` propagates per the rules above, **except** Bonus Types named in the Roll's optional **`no_propagate`** field (a list of Bonus Type names). Those entries stay on the Roll's own side: the Roll's own Target Number still includes them, but they are **not** inverted onto the opponent. (A Dodge uses this so its Competency helps the dodger's own Roll without penalizing the attacker.)

Every Bonus Type keeps its name when it crosses — an opponent's Inherent Bonus arrives as an Inherent Penalty. The Tier-mismatch **Ascendancy** amplification then reads that imbalance, but it is no longer a Check operation: it is derived per Roll during TN computation (see **Ascendancy** below).

When `opposing_roll_list` is empty, no Opposing Roll exists to propagate from, and the Primary Roll receives no inverted entries. Other Supporting Rolls also receive no inverted entries (they would have received them from a non-existent lead Opposing Roll). The Check resolves with Supporting-side DoIS only.

### Ascendancy

@implementation
The Tier-mismatch Ascendancy amplification is **not** a Check Resolution step. It is derived per Roll, from the Roll's own Inherent imbalance, as a step of **TN computation** (Roll Resolution) — see `../dice_resolution/dice_resolution_design.md` → *Ascendancy*. Moving it there lets *any* Roll with an Inherent Penalty derive it, not only combat Checks (an Affliction save, composed one-sidedly, gets it too).

Check Resolution's only role is to deliver the Inherent entries the derivation reads: cross-side propagation inverts each side's Inherent onto the other as an Inherent Penalty (keeping its name), so after propagation a Roll holds its own Inherent Bonus plus the strongest opponent's Inherent as a Penalty. The amplification then multiplies that gap by {{Ascendancy Per Point}} at TN time.

Worked examples — Adam is the Primary Roll, Dawn the lead Opposing Roll, Carol another Opposing Roll. The lists shown are **after propagation**, before TN computation derives each Roll's Ascendancy:

1. **Everyone equal.** All Rolls carry `Inherent +2`; each ends with `Inherent +2` and a crossed `Inherent −2` — balanced, so TN computation derives **no Ascendancy anywhere**.
2. **Adam +2 vs Dawn +1.** Adam ends `Inherent +2`, `Inherent −1` (Dawn's, crossed) → TN computation derives `Ascendancy +{{Ascendancy Per Point}}`. Dawn ends `Inherent +1`, `Inherent −2` → `Ascendancy −{{Ascendancy Per Point}}`.
3. **Adam +2 vs Dawn +1 (the lead Opposer) and Carol +3 (opposing).** Adam receives every Opposer's Inherent (−1 and −3); per-Type stacking counts only the −3 → `Ascendancy −{{Ascendancy Per Point}}`. Carol receives Adam's +2 (`Inherent +3`, `Inherent −2`) → `Ascendancy +{{Ascendancy Per Point}}`. Dawn receives the +2 (`Inherent +1`, `Inherent −2`) → `Ascendancy −{{Ascendancy Per Point}}`.

Combat is what places Inherent entries on Rolls — a Creature's own Tier Inherent on its attack, cast, and defense Rolls (emitted even at Tier 0, as a `0`, so it crosses and the opponent's Ascendancy gate fires; a Spell's Tier rides the casting Roll as a **Guidance** Bonus, not an Inherent, so it stays out of the Ascendancy). When one side does not roll at all (a No-defense attack), the combat builder injects the un-rolled side's Inherent, negated — `0` included — so the gap, and the derived Ascendancy, match the defended case. Opposed *skill* checks carry no Inherent entries and so derive nothing.

### Spread Check (area effects)

@implementation
A Check flagged `spread: true` models an **area effect**: every creature caught makes its own Saving Throw against one casting Roll. Each save is a Primary Roll, so the Supporting side holds the saves — *N independent* Rolls, peers, none leading the others — and the Opposing side holds the caster's Roll, with any Roll supporting the cast behind it.

A Spread Check is **one Saving Throw for each caught creature, all sharing the caster's dice**. Each follows the Saving Throw rules by itself:

- **Preparation is per save.** For each caught creature the save and the casting Roll are prepared as a Check of their own: the caster's casting bonuses (Competency, the caster's own Tier Inherent, the Spell's Tier as a Guidance Bonus, …) invert onto that save, and that save's bonuses, and no other creature's, invert onto the casting Roll. TN computation derives each Roll's Ascendancy from that pair's Inherent imbalance. So the casting Roll has **one Target Number for each save**, which may differ from creature to creature.
- **The dice are rolled once.** The caster rolls one set of dice. Against each save the same faces are counted at the Target Number that save gave the casting Roll, into an Opposing DoIS for that save.
- **Resolution is per save.** `degree_of_success_i = Save_i DoIS − Opposing DoIS_i`, classified into its own Outcome. There is **no single Check-level Degree of Success** — the result is one Outcome per caught creature.

A burst (`../encounter/encounter_design.md` → *A burst*) shares one casting Roll between two Checks: an Attack Roll at the creature it is aimed at, the casting Roll first and that creature's Defensive Action opposing it, and a Spread Check of the Saves of the creatures around it.

A non-spread Check pools its Rolls: `Σ Supporting − Σ Opposing`.

### Check Outcome classification

@implementation
Once `degree_of_success` is computed, the Check Outcome is derived by calling dice resolution's "classify a value against outcome thresholds" entry point with `can_fumble = true`. The Default Success and Default Fumble Thresholds applied are the dice resolution config values.

A Check can always Fumble — the Roll-level "failure_modifier == 0 suppresses Fumble" rule does not apply at the Check level. A Saving Throw with an Opposing Roll is the exception: its Outcome is `success` or `failure` by its Degree of Success, and whether it fumbled is read from the save's own Roll (a DoIS of −Default Fumble Threshold or less).

## Cross-domain interactions

@implementation
- Callers in higher-level domains construct a Check from per-creature Rolls and invoke either the parameters-only or full-resolution entry point.
- Cross-side propagation is a Check Resolution operation; the dice domain has no awareness of Check sides or propagation.
- Check Outcome classification is delegated to the dice resolution classifier so Default Success and Default Fumble Thresholds remain owned by dice resolution.

## What lives in the next chapter

@player
The next chapter, **Conditions**, covers the per-Creature state that drives many of the Bonuses, Penalties, and Failures the Dice and Check chapters keep referring to: hit points and damage Severity, Afflictions and saves, Mana, Magic Toxicity, Shock. The Roll and Check mechanics from these two chapters are the engine that resolves all of it.
