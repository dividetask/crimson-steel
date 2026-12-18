# Thread log

- **Branch:** `TEMP-PRODUCTION`
- **Session:** `session_013XLu2Y2Pw88F2ofWGb3gpC`

## 1. Recalculate the tiger fight's checks (2026-12-18)

**Asked:** the TN, starting Successes and Failures of last session's checks
looked wrong. Recalculate, from the rules, the Tiger (Witch Doctor's Dream)
fight: Tiger's claw and bite on Olga with Stumpy's Standard Spiritual Shield
blocking; Olga's axe on the Tiger flatfooted and dodging; Lysander's bow on
it flatfooted; Stumpy's Standard Spiritual Weapon on it flatfooted. Damage at
2 net Successes.

**Done:** worked out in chat, no code change. Main findings: Tier 2 vs Tier 3
gives the PCs Inherent −3 and Ascendancy −2 (the Tiger +2); Olga's Uncanny
Dodge means she is never Flatfooted; Stumpy's Plate mail (Heavy, not a Cleric
proficiency) puts −2 Competency on his Invocation; Lysander's Longbow is a
martial weapon a Rogue is not proficient with (−2 Competency); Flatfooted does
not apply to a Spiritual Weapon strike (spell attack).

**Open:** the app's own figures were not given, so where it went wrong is not
yet pinned down. The device log shows Cottonballs, not Lysander, shooting the
Tiger. Spiritual Weapon damage has two formulas in encounter_design.md.

## 2. Stumpy's Competency, helping rolls, Cottonballs and Grease (2026-12-18)

**Asked:** Stumpy's block often does more harm than good. The author says
Stumpy has a Competency bonus from Invocation. Proposed rule: only the
Initiating Roll gains Starting Successes or Failures, so helping never makes
things worse. The shot was Cottonballs', not Lysander's: work out both, and
Cottonballs' Grease.

**Found:** Stumpy's Invocation Competency is +2. His Plate mail (Heavy armor,
which Clerics aren't proficient with, and no Feat recorded) takes −2 off every
roll, so the net is 0. Even at +2 his block starts at TN 9 with −1. Without
Starting Failures a 6-die helper at TN 9 still goes below 0 17% of the time
(from rolled 1s), so the proposed rule alone doesn't stop help from hurting.
Suggested instead: a helper's DoIS counts only when positive. Cottonballs'
Shortbow vs the flatfooted Tiger: TN 8. Grease vs the Tiger's Dexterity save:
TN 9 against TN 7 on 10 dice, about an 8% chance to take hold.

**Open:** heavy armor for Stumpy (a Feat, or no penalty on casting); the
helping-roll rule; who the Defending Roll is under it; Grease's target.

## 3. Helping should be a good bet, not harmless (2026-12-18)

**Asked:** the author corrected the aim: help may hurt (all 1s should), but
it must be more likely to help than hurt.

**Found:** without Starting Failures a helper is always the better bet, even at
TN 9 (2 dice: helps 34%, hurts 15%). So the author's rule meets the aim.

**Open:** whether helpers keep Starting Successes, and whether the Defending
Roll is left out of the rule.

## 4. Stumpy's heavy armor; Spiritual Weapon damage mod (2026-12-18)

**Asked:** give Stumpy the heavy armor Feat. Spiritual Weapon should add
Quarter Mod at Tier 0 and Half Mod at Tier 2.

**Done:** Stumpy holds Armor Training from his Hill Dwarf bonus Feat Slot
(Dwarven Feats). A Cleric has Light and Medium, so it gives Heavy: the −2 for
Plate mail is gone, and Invocation is Competency +2.

**Open:** the Spiritual Weapon mod at Tiers 1 and 3–5; nothing changed for it
yet.
