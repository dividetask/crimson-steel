# Thread log

- **Branch:** `TEMP-PRODUCTION`
- **Session:** `session_013XLu2Ydtcvavzowc3SAFDA`

## 1. Lysander's unaligned skills (2026-12-18)

**Asked:** why most of Lysander's (Arcane Trickster 4) skills are unaligned,
when Rogues should have most skills aligned.

**Done:** explained the cause. Rogue lists the skills that are unaligned
(`unaligned_proficiencies`), and every other skill is aligned. The Arcane
Trickster archetype added `aligned_proficiencies: [arcana]`, and the archetype
merge then treated that as an aligned-only list, so every other skill fell to
unaligned. `creatures_tests.md` described the same wrong result.

## 2. Fix the merge; Arcana opposed for Rogue, unaligned for Arcane Trickster (2026-12-18)

**Asked:** make the fix. Also, Rogue should have Arcana opposed and Arcane
Trickster should have it unaligned.

**Done:**
- `Advancement.merge_archetype` keeps the parent's form (aligned list or
  unaligned list). An archetype's lists now only move the skills they name to
  that rate and out of the other lists.
- `creatures_advancement.yaml`: Rogue's Arcana moved from unaligned to
  opposed. Arcane Trickster now lists Arcana as `unaligned_proficiencies`
  instead of aligned.
- Lysander: Arcana unaligned, his other 7 skills aligned.
- Updated `creatures_design.md` (Archetype, Skill Rate Resolution),
  `creatures_tests.md` and the specs. With Arcana at 4 ranks instead of 6, Vex
  (fixture) no longer earns an Arcana Feat slot. Lysander holds no feats, so he
  loses nothing he had picked.
