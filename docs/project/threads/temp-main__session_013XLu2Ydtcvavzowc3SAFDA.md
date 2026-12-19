# Thread log

- **Branch:** `temp-main`
- **Session:** `session_013XLu2Ydtcvavzowc3SAFDA`

Continues [TEMP-PRODUCTION__session_013XLu2Ydtcvavzowc3SAFDA.md](TEMP-PRODUCTION__session_013XLu2Ydtcvavzowc3SAFDA.md)
(entries 1–9), whose work `temp-main` already holds.

## 1. Move to temp-main; list Skill Feat options (2026-12-19)

**Asked:** all work from now on goes on `temp-main`, not `TEMP-PRODUCTION`.
List each skill (a skill group as one) with its number of feat options, and
propose Skill Feats for the skills that need more.

**Done:** switched to `temp-main`. Counted the options per skill from
`feat_lists.yaml` Grants: martial 42, the six casting skills 26 each, healing
6, every other skill only the 4 Skill Feats. Proposed three new feats for each
skill with 4 or 6 options, in chat; none is added yet.

**Open:** which proposals to keep, and how many options each skill should have.

## 2. Skill Feats per skill (2026-12-19)

**Asked:** "What do you mean martial has 42 options? I'm asking how many skill
feats they have?"

**Answered:** every skill has the same 4 Skill Feats; the 42 and 26 counted
the Martial, Magical and Ritual Magic lists too. Then gave the full Martial
list (38 Martial Feats + 4 Skill Feats) on request.

## 3. First choices on the proposed feats (2026-12-19)

**Decided:** Swift Climber (climb at half speed), Sure-Footed (5 foot step in
difficult terrain), Thrifty (mundane materials 20% less), Quick Change and
Mimic are in. Saturation Resistance is not a Martial Feat. Most Martial Feats
are to become class feats; feats that involve athletics move to Athletics.
Appraisal gets a feat to feel an examined object's magic after 1 minute, as
Detect Overt Magic, repeatable one step up the detect ladder per copy.

## 4. Move the athletics feats; propose a Martial list (2026-12-19)

**Decided:** move Trip, Knock Back and Grab to Athletics. Each skill's list
should hold 8–12 feats. Saturation Resistance goes on a list of unassigned
feats. The Appraisal feat is **Arcane Touch**. The author will review the
other proposals later.

**Done:**
- `feats.yaml`: Trip, Knock Back, Grab → `skill: athletics`; Saturation
  Resistance → `skill: unassigned` (offered by no list). New feats: Swift
  Climber (athletics), Sure-Footed (acrobatics), Arcane Touch (appraisal,
  repeatable), Thrifty (craft), Quick Change and Mimic (disguise).
- `feat_lists.yaml`: Athletics, Acrobatics, Appraisal, Craft and Disguise
  Feats lists, and a Grant for each offering its list with the Skill Feats.
- feats_design.md updated; specs for the moves.
- Proposed in chat a Martial list of 8 + the 4 Skill Feats, the rest as class
  feats.

**Open:** the Martial / class-feat split; which classes get class feats; the
other proposals.

## 5. Martial Feats and Combat (class) Feats (2026-12-19)

**Decided:** Dodge is a class feat. The Martial Feats are Agile, Weapon
Training, Armor Training, Weapon Focus, Weapon Specialization and Toughness.
The author suspects some overlap with general feats.

**Done:**
- Every other former Martial Feat is now `skill: combat` on a new **Combat
  Feats** list; no Skill offers it. A Class's `combat_feat` Slot offers the
  Combat Feats and the Martial Feats. Improved Initiative and Extended Health,
  not named, went with the Combat Feats.
- Martial now offers 10: the six + the 4 Skill Feats.
- feats_design.md, feat_review.md and the specs updated.
- Overlap checked: the only feat on both the Martial list and a race list is
  Armor Training (Human and Dwarven lists).

**Open:** Improved Initiative and Extended Health placement; the Armor
Training overlap; which classes get Combat Feats.
