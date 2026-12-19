# Thread log

- **Branch:** `claude/temp-main` (was `temp-main`)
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

## 6. Armor penalty by weight (2026-12-19)

**Asked:** being non-proficient with armor costs −1, −2 or −4 by its weight
(light, medium, heavy), defined in a YAML. Asked back how shields and armor
plus shield should work.

## 7. The Martial Feat list (2026-12-19)

**Asked:** the Martial list with descriptions. Given in chat.

## 8. Shields, overlap, Weapon Specialization, removals (2026-12-19)

**Decided:**
- Shields are treated like weapons for proficiency: the penalty applies only to
  Blocks made with them.
- The overlap the author meant: Skill Focus and Weapon Specialization. Focus
  bonuses should apply to a portion of a skill, as Weapon Specialization does
  to a weapon group; Skill Focus is to be reworked per skill and is not
  offered to martial.
- Armor Training → **Armor Proficiency**, Weapon Training → **Weapon
  Proficiency** (texts given).
- **Weapon Specialization:** a weapon group, +1 Focus on all checks with those
  weapons, +1 per copy up to the Tier.
- Remove Weapon Focus. Remove Fortune's Favor from all skills.

**Done:**
- `equipment_config.yaml`: `Non-Proficient Armor Penalty` Light −1, Medium
  −2, Heavy −4 (Circumstance, every check and save; the worst of several).
  Shields leave the armor penalty; an untrained shield puts the Non-Proficient
  Weapon Penalty (Focus) on its Blocks (`EquipmentTraining.shield_penalty`).
- Parries now use the parrying weapon's own inputs: its non-proficiency
  penalty and Weapon Specialization, as attacks do.
- Feats: renames (data and pending-issue data too), Weapon Focus and Fortune's
  Favor removed with the Luck plumbing built for it (server, web, app);
  Weapon Specialization `stacks: tier` (held per group up to the Tier, at
  least once; its bonus sums to that cap); `martial_feat` `except: [Skill
  Focus]`.
- Docs and specs updated.

**Open:** Skill Focus subsections per skill; whether Focus penalties
(untrained) are narrowed too; Tier 0 cap for Weapon Specialization.

## 9. Craft feats; Focus covers part of a skill; Skill Specialization parts (2026-12-19)

**Asked:** Craft gets a feat to cast Repair, repeatable for the next Tier each
time, and a Skill Specialization for one item (longswords, arrows, wagons,
acid flasks). Focus penalties should apply to part of a skill too, so
Affliction Potency moves off Focus. List each skill (not martial) split into 4+
parts for Skill Specialization (the new name for Skill Focus).

**Answered back:** questions on Repair's Tiers, the Affliction type, the
untrained penalty and Spell Focus; proposed parts for each skill.

## 10. Repair Tiers, Training penalties, the parts (2026-12-19)

**Decided:** Repair gets Tier names, descriptions TBD; the feat is **Tinker's
Touch**. The Affliction penalty and the untrained penalty are **Training**.
Spell Focus becomes the casting skills' Skill Specialization; Spell Focus and
Spell Specialization to be reviewed. The author corrected the parts for most
skills.

**Done:**
- `spells.yaml`: Repair is Tier 0–5 (Trivial … Superior Repair); Tiers 1–5
  read "TBD".
- `feats.yaml`: Tinker's Touch (craft, repeatable, the next Repair Tier each
  time).
- Untrained → Training penalty, adding to the Focus weapon/shield penalty and
  the Circumstance armor penalty. The Potency Save Penalty → Training.
- docs/project/feats.md → *Skill Specialization (planned)*: the parts.
- Docs and specs updated.

**Open:** building Skill Specialization (how a roll names its part); the
Spell Focus / Spell Specialization review; the parts not yet confirmed.

## 11. Game skills by kind (2026-12-19)

**Asked:** the Game skills become dice, cards, board and verbal; Skill
Specialization then applies to one game (poker, or a former Game skill).

**Done:** `skills.yaml` `game_` defines dice, cards, board, verbal (former
chess, draughts, tafl → board; knucklebones → dice). `game_chess` →
`game_board` in data, pending-issue data, examples and specs. The Game row of
*Skill Specialization (planned)* names one game.

## 12. Penalty types, School Specialization, Skill Specialization (2026-12-19)

**Asked:** weapon non-proficiency is Training too; the Affliction penalty is
Focus (it applies to that Affliction only); descriptions say "Competency
(Focus) bonus", since Focus is a kind of Competency, not a bonus of its own.
Spell Focus → School Specialization; remove Spell Specialization; add
Signature Spell (requires School Specialization; halves the mana cost of one
spell of that school). Skill Specialization can be picked but does nothing
yet. Remind the author of the unconfirmed parts.

**Done:**
- Weapon and shield without proficiency → Training penalty: with untrained,
  only the worst counts; armor stays Circumstance and adds.
- Affliction Potency penalty back to Focus.
- `feats.yaml`: School Specialization (+1 Competency (Focus) for a school),
  Signature Spell (choice of a spell of a specialized school; the halving is
  its text: shown mana costs are not halved yet), Spell Specialization
  removed. Bard Performance Feats offer School Specialization.
- Skill Focus → Skill Specialization: a typed-in part, no effect; its bonus
  code (`Feats.skill_focus`, the `skill_check` target, `focus_over`) removed.
- Descriptions and docs reworded to Competency (Prowess/Training/Focus).

**Open:** Signature Spell's halved cost in the mana-cost code; the Skill
Specialization parts still to confirm (docs/project/feats.md).

## 13. Specializations stack to the Tier; Signature Spell by Tier (2026-12-19)

**Asked:** School Specialization and Skill Specialization are repeatable
like Weapon Specialization: for one choice, up to the Tier (minimum 1).
Signature Spell requires School Specialization taken once per Tier of the
spell (minimum 1).

**Done:** both are `stacks: tier`; School Specialization's casting bonus
sums its copies up to the Tier. Signature Spell offers a Spell only when the
school (or subschool) is held at least max(Tier of the Spell, 1) times for
one Bound Skill. Descriptions, docs and specs updated.

## 14. Skill Specialization parts confirmed (2026-12-19)

**Asked:** the parts for Stealth (hiding, moving silently, shadowing
someone), Intimidate (demoralizing foes, coercion, cowing crowds),
Persuasion (haggling, diplomacy, rallying and inspiring, gathering
information), Investigation (secret doors/mechanisms, deduction, finding
clues, interrogation), Perform (one instrument, story, song or act, or a
bardic performance), Lore (one subject). Profession: none for now, as each
profession probably has its own list.

**Done:** docs/project/feats.md → *Skill Specialization (planned)* table
updated; the unconfirmed list removed.

**Open:** each profession's own parts.

## 15. Branch renamed (2026-12-19)

**Asked:** the branch is renamed to `claude/temp-main`; use the new name.

**Done:** work moves to `claude/temp-main`; this log renamed to match.
