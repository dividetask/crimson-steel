# Check Resolution — Tests

Tests for the public entry points of the check resolution domain. Single-Roll behavior is tested in `dice_resolution_tests.md`.

Unless a test specifies a different config, all tests use the values in `dice_resolution_config.yaml`:
- Die Size: 10
- Base Target Number: 8
- Minimum/Maximum Target Number: 3 / 9
- Minimum Dice Count: 6, Dice Count Range: 5 (so Maximum Dice Count = 10)
- Default Success Threshold: 2
- Default Fumble Threshold: 2
- Failure Modifier: -1, Critical Modifier: 2 (the defaults for a Roll's `failure_modifier` / `critical_modifier`)
- Ascendancy Per Point: 2
- Tier Zero Value: 0.5 (`creatures_config.yaml`)

Tests that depend on randomness state the *rolled* dice as input; an implementation should expose a seam for deterministic injection.

---

## Compute Check parameters

**A solo Check has no propagation.** Given `supporting_roll_list = [Roll{ bonus_penalty_list: [('A', +2)] }]` and an empty `opposing_roll_list`: the supporting result is computed exactly as if the Roll had been passed to dice resolution directly. TN = 6, Starting Value = 0. No inversion applied (no hindering side to propagate from).

**The Primary Roll receives inversions from every Hindering Roll.** Given a Supporting Roll with `bonus_penalty_list = [('A', +1)]` and two Hindering Rolls with `[('B', +2)]` and `[('B', +1)]` respectively: the Primary Roll's effective list is `[('A', +1), ('B', -2), ('B', -1)]`. Per-Type stacking on Type B keeps only the lowest negative (-2). TN Net Modifier = +1 − 2 = -1. TN = 8 − (−1) = 9.

**The lead Hindering Roll receives inversions from every Supporting Roll.** Given two Supporting Rolls with `[('A', +3)]` and `[('A', +1)]`, plus a lead Hindering Roll with `[('B', +2)]`: its effective list is `[('B', +2), ('A', -3), ('A', -1)]`. Per-Type stacking on Type A keeps only the lowest negative (-3). TN Net Modifier = +2 − 3 = -1. TN = 8 − (−1) = 9.

**Non-lead Supporting Rolls receive only the lead Hindering Roll's inversion.** Given two Supporting Rolls (the Primary Roll has `[('A', +5)]`, the second has `[]`) and a lead Hindering Roll with `[('B', +1)]`: the second Supporting Roll's effective list is `[('B', -1)]` — it receives the lead Hindering Roll's inversion but not the Primary Roll's. TN Net Modifier = −1. TN = 8 − (−1) = 9.

**Non-lead Hindering Rolls receive only the Primary Roll's inversion.** Symmetric to the above: a hindering Roll that is not the lead holds only the inverted entries from the Primary Roll.

**Inherent crosses sides keeping its name, and drives the Ascendancy.** Given a Supporting Roll `[('Inherent', +1)]` and a hindering Roll `[('Inherent', +2)]`: the Supporting Roll's effective list is `[('Inherent', +1), ('Inherent', -2), ('Ascendancy', -2)]` — the opponent's Inherent is inverted (keeping its name) and the one-point deficit is amplified into an Ascendancy Penalty. TN Net Modifier = +1 − 2 − 2 = −3; TN = 8 − (−3) = 11, clamped to the Maximum TN 9, with the overflow as Starting Failures (Starting Value −2). The Hindering Roll's effective list is `[('Inherent', +2), ('Inherent', -1), ('Ascendancy', +2)]`; Net = +3; TN = 8 − 3 = 5 (no overflow). Every Bonus Type keeps its name when it crosses.

---

## Primary rollers

**A helper keeps no Starting Value.** Given a Primary Roll `[('A', +1)]` and a lead Hindering Roll `[('B', +2), ('C', -6)]`, no `primary` flags: the lead Hindering Roll's list after propagation is `[('B', +2), ('C', -6), ('A', -1)]`, Net −5, TN 13, clamped to 9. It is not primary, so its Starting Value is 0, not −4.

**The Primary Roll keeps its own.** Given a Primary Roll `[('A', +8)]` and no Hindering Roll: TN 0, clamped to 3, Starting Value +3.

**A save is primary, the casting check is not.** Given a save `[('B', -6)]` as the Primary Roll and a casting Roll `[('A', +6)]` hindering it, no `primary` flags: the save's TN is clamped to 9 with its own overflow as Starting Failures; the casting Roll's TN is clamped to 3 with Starting Value 0.

**A Spread Check: every save is primary, the caster is not.** Given `spread: true`, two saves as the Supporting Rolls and a casting Roll hindering them, none flagged: each save keeps its own Starting Value and the casting Roll takes 0.

**An Opposed Skill Check: both leads are primary.** Given a Primary Roll and a lead Hindering Roll flagged `primary: true`, each pushed past a TN limit: both keep their Starting Values; any further Roll on either side takes 0.

## Ascendancy

All four examples name the participants: Adam is the Primary Roll, Ben a second Supporting Roll, Dawn the lead Hindering Roll, Carol a second Hindering Roll. Each carries only its own `('Inherent', +n)` entry before preparation; no Roll carries a Tier.

**Balanced Inherents derive no Ascendancy.** Adam, Ben, Carol, and Dawn all carry `('Inherent', +2)`. After propagation every Roll holds its own `+2` and a crossed `-2` — balanced, so **no** `Ascendancy` entry appears on any Roll.

**A one-point Inherent edge yields a ±2 Ascendancy pair.** Adam carries `('Inherent', +2)`, Dawn `('Inherent', +1)` (no Ben or Carol). Adam's effective list: `[('Inherent', +2), ('Inherent', -1), ('Ascendancy', +2)]` — his Bonus exceeds his crossed Penalty by 1, amplified ×2. Dawn's is the mirror image: `[('Inherent', +1), ('Inherent', -2), ('Ascendancy', -2)]`.

**Each Roll measures against the strongest crossing.** Adam carries `('Inherent', +2)`; Dawn (the lead Hindering Roll) `('Inherent', +1)` and Carol (hindering) `('Inherent', +3)`. Adam receives both Opposers' Inherents (`-1`, `-3`); per-Type stacking counts only the `-3`, so his list ends `[('Inherent', +2), ('Inherent', -1), ('Inherent', -3), ('Ascendancy', -2)]`. Carol receives the Primary Roll's `-2`: `[('Inherent', +3), ('Inherent', -2), ('Ascendancy', +2)]`. Dawn receives the same `-2`: `[('Inherent', +1), ('Inherent', -2), ('Ascendancy', -2)]`.

**A wide gap scales.** A Roll holding `('Inherent', +1)` and a crossed `('Inherent', -4)` (Tier 1 fighting Tier 4) derives `('Ascendancy', -6)`; the mirror image derives `+6`.

**A zero side reads as 0.5 (Tier 0).** A Tier-0 creature's Inherent is `0`: it crosses so the gate fires and is shown on neither Roll. Its Roll against a Tier-1 opponent shows only the crossed `('Inherent', -1)`: gap `0.5 − 1 = −0.5`, so it derives `('Ascendancy', -1)`; the Tier-1 side, showing only its own `('Inherent', +1)`, derives `+1`. Against a Tier-2 opponent the pair is `∓3` (`floor(2 × 1.5)`).

**An Ascendancy entry never crosses sides.** Given a Supporting Roll already carrying `('Ascendancy', +4)` (e.g. a re-prepared Check) and a hindering Roll `[('Competency', +1)]`: the Hindering Roll's effective list gains nothing from it — Ascendancy is derived per Roll, never exchanged.

**No Inherent entries, no Ascendancy.** An opposed skill check whose Rolls carry only `('Competency', …)` entries derives no Ascendancy entry on either side.

---

## Resolve a Check

**A solo Check produces a Degree of Success equal to its Roll's DoIS.** Given a single Supporting Roll with no modifiers and dice that produce DoIS = +3, no Hindering Rolls: `degree_of_success = +3`. Check Outcome = `success` (≥ Default Success Threshold of 2).

**An opposed Check subtracts Hindering DoIS.** Given a Primary Roll producing DoIS = +5 and a lead Hindering Roll producing DoIS = +2: `degree_of_success = 5 − 2 = +3`. Check Outcome = `success`.

**Multiple Supporting Rolls aggregate.** Given three Supporting Rolls producing DoIS = +2, +1, and -1, no Hindering: `degree_of_success = 2 + 1 + (−1) = +2`. Check Outcome = `success`.

**Multiple Hindering Rolls aggregate.** Given Supporting DoIS = +4 and two Hindering Rolls producing +2 and +3: `degree_of_success = 4 − (2 + 3) = -1`. Check Outcome = `failure`.

**A Check with strongly negative Degree of Success Fumbles.** Given Supporting DoIS = -3 and no Hindering Rolls: `degree_of_success = -3`. Check Outcome = `fumble` (≤ −Default Fumble Threshold of 2).

**Check-level Fumble fires regardless of per-Roll `failure_modifier`.** Given a single Supporting Roll with `failure_modifier = 0` (so the Roll's own outcome is `failure`, never `fumble`) and a Starting Value of −3 (e.g. from Penalty overflow — dice cannot drive DoIS negative when `failure_modifier = 0`): the Check's `degree_of_success = -3` and Check Outcome = `fumble`. The Roll-level Fumble suppression rule does not propagate to the Check level.

**An opposed Check that nets to zero is a failure.** Given Supporting DoIS = +3 and Hindering DoIS = +3: `degree_of_success = 0`. Check Outcome = `failure` (below Success Threshold, above Fumble Threshold).

**A save answered by a cast needs the Success Threshold.** Given a save as the Primary Roll producing DoIS = +4 and a casting Roll hindering it producing +3: `degree_of_success = +1`, Check Outcome = `failure` — the creature failed its save and the Spell takes hold. The same save at +5: `degree_of_success = +2`, `success` — it saved.

**Losing to a cast is not a fumble.** Given a save producing DoIS = 0 against a casting Roll producing +4: `degree_of_success = -4`, Check Outcome = `failure`, and the save did not fumble. A save whose own DoIS is −2 fumbled, whatever the casting Roll produced.

**Per-Roll results are returned alongside the aggregate.** A caller resolving a Check with two Supporting and one Hindering Roll receives `supporting_results` (length 2), `opposing_results` (length 1), `degree_of_success`, and `outcome`. Each per-Roll result includes `final_dice`, `reroll_changes`, `nudge_changes`, etc., for callers that render intermediate state.

---

## Roll and Sort

**Sort produces a permutation index.** Given three Rolls whose Dice Result Strings come out as `"986"`, `"987"`, and `"984"`: `order = [1, 0, 2]` — index 1 (`"987"`) is highest, then 0 (`"986"`), then 2 (`"984"`).

**Ties break by original list index.** Given three Rolls whose Dice Result Strings are all `"754"`: `order = [0, 1, 2]`. Earlier indices win ties.

**Roll and Sort skips propagation entirely.** Given a list of Rolls each with non-empty `bonus_penalty_list`: those entries are ignored. The dice resolution no-TN entry point doesn't read `bonus_penalty_list`, and Check Resolution does not apply cross-side propagation here.

---

## Spread Check (area effects)

In each, the caught creatures' saves are the Supporting Rolls and the caster's Roll is the lead Hindering Roll.

**Each save is prepared against the caster by itself.** A caster carrying `['Inherent', 3]` against saves carrying `['Inherent', 1]` and `['Inherent', 3]`. Against the first the casting Roll receives `['Inherent', -1]` and derives `['Ascendancy', 4]`, and the save ends `[['Inherent', 1], ['Inherent', -3], ['Ascendancy', -4]]`. Against the second both end balanced, with no Ascendancy. Neither save's bonuses reach the other's Check.

**One set of dice, a Target Number for each save.** The casting Roll's dice show `[7, 9, 12]`. Against a save that leaves it a Target Number of 8 it counts 2 Successes; against one that leaves it 11 it counts 1. The dice are not rolled again.

**A save's Competency crosses onto the casting Roll for that save alone.** A `spread` Check with a save carrying `['Competency', 3], ['Inherent', 1]` and a caster carrying `['Inherent', 2]`: for that save, propagation produces save `[['Competency', 3], ['Inherent', 1], ['Inherent', -2]]` and caster `[['Inherent', 2], ['Competency', -3], ['Inherent', -1]]`, with save `['Ascendancy', -2]` and caster `['Ascendancy', 2]`.

**Resolution nets each save against the caster independently.** A `spread` Check where the caster's Hindering DoIS is +2 against each save, save 1 rolls +1 and save 2 rolls +4 yields `degree_of_success` of `-1` and `2` respectively (`1 − 2`, `4 − 2`): the first creature failed its save and the second saved — one Outcome per save, and no single Check-level Degree of Success.

---

## Edge cases

**Empty supporting list.** Calling Resolve a Check with `supporting_roll_list = []` is invalid. Validation is unassigned (per the design); behavior is implementation-defined until specified.

**Single Supporting Roll, single Hindering Roll, both with no modifiers.** No propagation entries to invert. Each Roll resolves independently against the Base TN.

**Same Roll in both lists.** The design does not specify behavior for this case. Validation is unassigned.

**A Roll with `value_adjustment` set on the Supporting side.** The Nudge applies to that Roll only. The lead Hindering Roll's dice are not nudged. Same for rerolls.
