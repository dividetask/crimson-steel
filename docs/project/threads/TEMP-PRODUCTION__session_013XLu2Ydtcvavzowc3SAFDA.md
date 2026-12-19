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

## 3. PC skill list with Prowess and rate (2026-12-18)

**Asked:** list each player character's skills, their Prowess, and whether
each is aligned, unaligned or opposed.

**Done:** answered in chat, from the server's own rules code. No trained skill
on any PC is opposed.

## 4. Game aligned only for Wizard, Rogue, Bard; skill-count math (2026-12-18)

**Asked:** make Game unaligned for most classes, and aligned for Wizard, Rogue
and Bard. Show the math for how many skills each character gets.

**Done:** Rogue and Bard (and their archetypes) already had Game aligned, as
inverse-form classes. Every other class already had it unaligned. Added
`game_` to Wizard's `aligned_proficiencies`, plus a spec that checks every
class. Skill count = `floor(int / 4) + bonus_skills` (Intelligence = base +
racial + inherent), plus 1 optional Craft/Game/Profession skill. Answered in
chat. Stumpy trains 6 skills but is owed 5 and has no Craft/Game/Profession
skill: left for the author to decide.

## 5. Skill feats, Bonus Types, splitting Competency; Stumpy spot check (2026-12-18)

**Asked:** (a) at least 4 generic feats every skill grants, one being Skill
Focus (+1 Competency); (b) list every Bonus Type with its description; (c)
opinion on splitting Competency into Competency (Prowess), (Class) and
(Feats) so they stack; (d) find the new archetype ability or spell that grants
a Competency bonus; (e) flag Stumpy's skills for a spot check.

**Done:** (e) Stumpy already has `spot_check: [skills]`, so nothing changed.
(a)–(d) answered in chat with proposals and questions. No rules changed yet.

## 6. Generic Skill Feats chosen; Competency follow-ups (2026-12-18)

**Asked / decided:** keep Skill Focus. Keep the Luck reroll feat under a
better name. Add a feat that raises the Fumble Threshold to 3. Add
Multidisciplinary (the skill advances, in every Class the Creature holds, at
the fastest rate among those Classes). No to Instinct, Mentor and
Cross-Training. Quick Work to be judged skill by skill later. Weapon Training
is meant to stack with Prowess and with weapon-group Feats. Two class sources
do not stack. Abilities that grant Fighter Weapon Training should add
effective Fighter levels that stack with real ones, capped at character level.
The ability in question is probably the Prophet's.

**Done:** answered in chat. The Prophet's Foretold and the Loremaster's
Bardic Knowledge are Luck, not Competency. They interact with the reroll feat.
Gave the exact Competency wording of Intuitive Caster and Selective Spell, and
the Competency penalties (untrained, armor and weapon without proficiency,
Affliction Potency, low Prowess). Fighter Weapon Training is not in the code
yet. Martial Devotion is the only grant of it found, and it uses the full
Cleric level. Proposed names; nothing built until the questions are answered.

## 7. Competency split into Prowess / Ability / Focus; feat names (2026-12-18)

**Decided:** the reroll feat is **Fortune's Favor**, a +1 Luck bonus that
rerolls one die. The fumble feat is **Methodical**. Competency splits into
three Bonus Types, written in the data: **Prowess**, **Ability** (from
Abilities, not Classes) and **Focus** (from Feats). Selective Spell uses the
total Competency (Prowess + Ability + Focus), for its effect and its
prerequisite. Untrained and weapon-without-proficiency penalties become Focus,
and do not stack with each other. Armor without proficiency may be
Circumstance. Affliction Potency penalty: keep it, typed Focus, and re-examine
what changes Potency. Martial Devotion at the full Cleric level needs no cap
rule. Every skill earns Feat Slots. Skill Focus is repeatable; the other feats
are to be evaluated. Luck does not stack. Multidisciplinary uses the fastest
rate among held Classes. The ability remembered was Foretold.

**Done:** answered in chat with the full Intuitive Caster text, what changes
Potency, and opinions on the names and assignments. Nothing built yet; waiting
on the remaining questions.

## 8. Build the Competency split and the Skill Feats (2026-12-19)

**Decided:** Fortune's Favor is not repeatable; Skill Focus gives +1 per time
taken. Every skill earns Feat Slots at 5 ranks. The class-ability type is
**Training** (not Ability). Armor without proficiency is Circumstance.
Frenzied's penalty is Focus; Monk fast movement and Barkskin are Training.
Every feat that reads "your Competency bonus" uses the total (Prowess +
Training + Focus). The ability remembered was Foretold.

**Done:**
- Bonus Types List: Competency replaced by **Prowess**, **Training** and
  **Focus**; Competency is their sum. Retyped: Weapon Training, Armor
  Training, Silver Tongue, Trapfinding, Sneak Attack, Martial Devotion →
  Training; every Feat effect, Frenzied, untrained, weapon without
  proficiency, Affliction Potency → Focus; armor without proficiency →
  Circumstance.
- Rolls keep one merged Competency entry: Prowess + Skill Focus + best other
  Focus feat (only what beats Skill Focus) + worst Focus penalty + the armor
  penalty. Sneak Attack now adds its whole bonus. A Dodge keeps all three
  types off the attacker.
- Selective Spell, Intuitive Caster and `minimum_skill_bonus` use total
  Competency.
- New Skill Feats: Skill Focus (+1 Focus per copy), Fortune's Favor,
  Methodical, Multidisciplinary (ranks use the fastest rate among held
  Classes). A `skill_feat` Grant gives every other trained skill its Slots;
  the existing skill Grants offer Skill Feats too.
- Fortune's Favor and Methodical are applied from their text (by the DM) for
  now.

## 9. Build Fortune's Favor and Methodical into the dice (2026-12-19)

**Asked:** "Build both into dice."

**Done:**
- Server: a Skill's roll carries `luck` (Fortune's Favor, 1) and
  `fumble_threshold` (Methodical, 3). Group checks reroll with the Luck and
  label with the threshold; the Roll Log keeps `fumble_threshold` and the
  History labels with it; the DM's compact skill roll and opposed checks
  reroll with it.
- Combat builder: `ActionFlow#sync!` takes `traits:`; each Roll's Skill
  (attack/Block/Parry → martial, Break Free → athletics, casting → its dice's
  Skill, Performance → its Perform, Dodge → the dodging Skill) gets
  Fortune's Favor as Luck that does not stack (highest Luck, then the
  hampering cancels) and Methodical's threshold.
- App: RollSpec reads `luck`/`fumble_threshold`; the Roller rerolls with the
  Luck and labels with the threshold; a Lore (any) check takes the picked
  Lore's. The roll shows "n rerolled (Fortune's Favor)".
- Docs: feats_design.md → *Skill Feats in the dice*. Spec:
  `spec/feats/skill_feats_dice_spec.rb`.
