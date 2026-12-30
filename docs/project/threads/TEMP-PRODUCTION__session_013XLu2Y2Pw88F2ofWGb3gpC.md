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

## 5. Spiritual Weapon mod above Tier 2; kinds of Check (2026-12-18)

**Asked:** Half Mod for Tier 3 and up. Redefine Checks for the Starting Value
change, which strips both Starting Successes and Failures from all but the
primary roller. Kinds: Individual Checks; Saving Throws (the saver is primary,
alone or opposed by a caster, a Combat Maneuver or a trap; an area Spell makes
one Check per creature, the caster rolling once); Opposed Skill Checks (both
primary).

## 6. Answers on the kinds of Check (2026-12-18)

**Answers:** Spiritual Weapon Tier 1 adds Quarter Mod. Attack Rolls are a kind
of Check, the attacker primary. A caster loses its Starting Value against a
save, as intended. An Individual Check with helpers needs its own name (taken:
**Assisted Check**). Combat Maneuvers are answered by a save, which may be
Athletics, Dexterity, Strength or even Sense Motive.

**Done:**
- Spiritual Weapon: `damage_mod: half` on Tiers 2–5 in spells.yaml; the strike
  deals the default Spell damage (Quarter Mod at Tiers 0–1, Half Mod from 2,
  + Tier + Competency). encounter_design.md's two formulas now agree.
- Check Resolution: *Kinds of Check and the primary roller*. Only primary
  rollers keep a Starting Value. Rolls carry an optional `primary` flag
  (`set_primary` patch); otherwise the Initiating Roll is primary, or every
  Opposer in a Spread Check. Built into check.js / tnComputation.js (website)
  and ServerBuilder (phones); the Cast builder marks a save primary and the
  casting check not; the DM's opposed skill check zeroes all but the first
  Roll on each side. Glossary, tests, Proficiencies' *Working together* and
  Abilities' saves updated.
- Specs: spiritual_weapon_damage_spec, server_builder_primary_spec.

**Open:** Combat Maneuvers have no code yet. `pending_issues_spec` fails on
this branch because `config/release_channel` is `production` (not from this
change).

## 7. Tiger fight reviewed under the new rules (2026-12-18)

**Asked:** TNs and damage ranges, with full Bonus lists, for: the Tiger on Olga
undefended and with Stumpy's block; Olga on the Tiger undefended and dodging;
Lysander's bow, Cottonballs' bow and Spiritual Weapon each with and without a
Dodge; Cottonballs' Grease; Lysander's Fire Bolt.

**Done:** worked out in chat, no code change. Found: the attack builder gives
a Spiritual Weapon strike the Flatfooted bonus, which the rules keep for weapon
attacks only. Lysander knows Fire Dart, not Fire Bolt.

**Open:** Spiritual Weapon and Flatfooted.

## 8. 2026-12-18 — Flatfooted on Spell attacks

**Asked:** "Flatfooted is for all attacks including spells".

**Done:** an attack-roll Spell whose target declares no defense now gains the
Flatfooted bonus (+1 Circumstance), unless the target is Helpless or immune
(Uncanny Dodge). The Spiritual Weapon strike already had it. `encounter_design.md`
now says Flatfooted and Helpless apply to every attack.

**Open:** whether Unaware (+2) also applies to Spell attacks; it stays
weapon-only for now.

## 9. 2026-12-18 — Olga's Martial Competency

**Asked:** why Olga has only +1 Competency with 19 Strength, when Martial
should be Aligned.

**Done:** worked out in chat. Martial is Aligned for a Barbarian (6 ranks) but
runs on Dexterity (17, +3), giving Prowess 9 and Competency +1. Her Strength is
20. The author confirmed Dexterity is correct.

## 10. 2026-12-18 — Competency of each primary skill

**Asked:** the Competency of Olga (Martial), Stumpy (Invocation), Lysander
(Larceny) and Cottonballs (Perform Drums).

**Done:** worked out in chat: Stumpy +2, Olga +1, Lysander +1, Cottonballs +2
(plus +1 Guidance from the Drums). Found that an Arcane Trickster's added
`aligned_proficiencies` turns the Rogue's inverse list into an inclusion list,
so Larceny drops to Unaligned (4 ranks).

## 11. 2026-12-18 — Skill issue handled elsewhere

**Asked:** drop the Arcane Trickster skill-rate issue; the author is handling
it on another thread. Nothing changed here.

## 12. 2026-12-18 — Elves and the Longbow; Rage; damage Thresholds

**Asked:** Lysander is trained with the Longbow because Elves gain Longbow
proficiency; fix that. Consider Olga raging and not raging, and show the
Threshold of each damaging effect with its math.

**Done:** Races can now list `weapon_proficiencies` (joined down the race
chain, counted with the Classes' lists); Elf lists `[Longbow]`. Lysander's
Longbow penalty (−2 Competency) is gone. Spec in `spec/equipment/training_spec.rb`.
The Thresholds and the raging / not raging numbers were worked out in chat:
Rage at Barbarian 4 adds Damage Reduction 2 and Damage Resilience 3 to Olga,
and changes nothing on her own attacks.

## 13. 2026-12-18 — Rapier, Claw and Bite, Fire Dart, damage by type

**Asked:** Elves are proficient with the Rapier too. Give Claw and Bite
different damage: Bite Speed 1 and Half Mod, Claw Quarter Mod. Lysander's fire
spell is the Tier 0 one (Fire Dart); use it from now on. Show each attack's
damage and range split by Damage Type, term by term.

**Done:** Elf `weapon_proficiencies: [Longbow, Rapier]`. In
`equipment_config.yaml`, Claw `base_damage` is `str / 4`, and Bite (Jaws) has
`speed: 1` (it was already `str / 2`). Bite (Acid) and the other natural bites
are unchanged. The damage breakdown was worked out in chat from the code. Found
there: melee Martial rolls on Strength and ranged on Dexterity in the code, but
the docs say Dexterity; Sneak Attack is not applied by the server; an enchanted
weapon's Competency and +X skip Damage Reduction and the Tier gap.

## 14. 2026-12-18 — All bites Speed 2; reductions roll over to flavored damage

**Asked:** every Bite gets Speed 2, not only the Jaws. Noted the bow carries no
number. Confirm Lysander's 2 Emotional assumed neither Success came from the
Emotional die, and that Tier 0's 0.5 rounds to nothing. New rule: Damage
Reduction takes physical damage first and rolls the rest over onto the
flavored damage. Show the damage breakdown again.

**Done:** Bite (Fangs), Bite (Jaws) and Bite (Acid) have `speed: 2`. Reductions
(armor, Inherent damage reduction, a Reaction's) come off the physical part of
an enchanted weapon's hit first; the leftover comes off the enchantment's
damage, floored at 0 (`Encounter::State#apply_enchantment_damage` `reduce:`;
the DM tablet card shows it). Spec in `spec/encounter/attack_spec.rb`; docs in
`encounter_design.md` and `equipment_design.md`. In chat: a weapon's +X is its
Tier, so the Tier 1 bows are +1; both confirmations given.

**Open:** whether the Tier gap should roll over as well as armor (applied for
now); whether melee Martial rolls on Strength (code) or Dexterity (docs).

## 15. 2026-12-18 — Martial on Dexterity; automatic Sneak Attack

**Asked:** Martial is Dexterity, not Strength; fix anything that rolls it on
Strength. Add Sneak Attack damage against a flat-footed target automatically.

**Done:** every Martial Roll (weapon attacks, parries, blocks, the sheet's
weapon rows) now uses Dexterity. Sneak Attack (`1 + (level − 1) / 2`, from the
Class that grants it) is added to a weapon attack's damage when the target
declares no defense and has no Uncanny Dodge; as a Competency Bonus it counts
only by what it beats the Martial Competency Bonus by. The 30-foot limit is
not checked. Spec `spec/encounter/sneak_attack_spec.rb`; doc line in
`encounter_design.md`. The Tier gap rolling over onto enchantment damage is
still open.

## 16. 2026-12-18 — All damage reduction works alike

**Asked:** no mechanical difference between damage reduction from one source
and another; the source only decides whether they stack.

**Done:** settles entry 14's open question: the Tier gap rolls over onto
enchantment damage like armor does, which the code already did. The rule is
now stated in `encounter_design.md`.
