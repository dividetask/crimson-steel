# Thread log

- **Branch:** `claude/nice-tesla-ln9n7a`
- **Session:** `session_013XLu2cF9FqfJghnGavCAkU`

## 1. Dream sequence: DM notes and dream creatures (2026-12-15)

**Asked:** split the session guide *The Witch Doctor's Dream* (a Claude Doc)
into private DM notes that can be made public once encountered, DM-only text
kept apart from what players see; build challenge-appropriate creatures for
the aspects not yet defeated (not the snake or the elven woman).

**Decided (author's answers):**
- Notes go in `data/chronicle_data.json` on this branch; the author ports them
  to the live server by hand after review.
- New Chapter 6, *The Witch Doctor's Dream*.
- 15 notes: an overview (never shared), one per dream, one per remaining
  aspect.
- Note #108 (*Stumpy Dream – Name-taker*) merged into the new name-taker
  note, keeping its image.
- Difficulty: tiger and name-taker hard; huntmaster medium-hard; bear, boar,
  wolverine, fey host, banshee medium; ox and fox easy. Balanced against the
  four level-4, Tier 2 PCs, three of them plus the goat per dream.
- New races (tiger, bear, boar, ox, wolverine, fox, banshee) in the common
  race file, plus a Gore natural weapon.
- Dream powers (drink compulsion, keening, memory theft, fox's boon) are DM
  text, run by hand, not coded abilities.
- Huntmaster human barbarian, name-taker sidhe sorcerer, fey host satyr bard,
  banshee undead.
- Creatures in `data/creatures_data_witch_doctors_dream.yaml`, tagged
  `category:witch_doctors_dream`.
- "Will save" in the guide is written as "Wisdom save".

**Done:**
- Notes #109–#122 added and #108 merged; all private (#108 was shared, now
  private). The overview, Lysander's dream and the tiger are Active.
- Creatures #390–#399; gear for the huntmaster, name-taker and fey host in
  `data/equipment_data.yaml`.
- Common rules: races in `creatures_race.yaml`, `Gore` weapon
  (`equipment_config.yaml`) and talent (`talents.yaml`), `pounce`
  description ability (`modifier_abilities.yaml`).

**Open:** the name-taker's rank and memory losses and the banshee's way to
finish mourning are marked as suggestions in the notes. The guide's own open
items (the skulls, the pouch's name) are listed in the overview note.

## 2. Damage Reduction bug, Rend, Pounce (2026-12-15)

**Asked:**
- The tiger has natural armor 2 but shows 0 Damage Reduction, as do the
  other animals: record it in the troubleshooting docs.
- Rend: add the damage of both claw attacks together to decide wound
  Severity; the first claw's damage waits until the second claw resolves.
- Pounce: after a charge the creature can make a full round attack; a Move
  by a creature with Pounce does not end the full round attack.

**Done:**
- Issue 8 in [troubleshooting_issues.md](../troubleshooting_issues.md): no
  ability's Damage Reduction or Resilience Modifier is counted (natural
  armor, Ferocity, Scaled Hide, Armor Training), on the sheet or in combat.
  Not fixed.
- Pounce: `Encounter::State#apply_move` keeps `weapon_attacks_only` for a
  Creature with `pounce`; description and `encounter_design.md` updated; the
  tiger's note says so.

**Open:** Rend waits on the author's answers (how claws pair, what ends a
held claw, what happens to Bleed, Damage Reduction and the old +Tier damage).
