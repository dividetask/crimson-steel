# Spell Priority — Next Session

Branch `claude/wizardly-allen-y2tj56`. Ride's trackers are copied beside this file ([spell_rework_context.md](spell_rework_context.md), [spell_rework_handoff.md](spell_rework_handoff.md), [spell_rework_other_threads.md](spell_rework_other_threads.md), [spell_review/](spell_review/)). Every spell is shown exactly as it appears in the YAML, in Appendix A.

Contents: 1 Decided so far · 2 Applied to the catalog this round · 3 Repo checks · 4 Bonus guidelines · 5 Arcane Trickster abilities · 6 Bard, Wizard and Sorcerer by level · 7 Cottonballs · 8 Caelian · 9 Stumpy's book · 10 Notes for implementing branches · 11 Questions · Appendix A YAML

---

## 1. Decided so far

- **Rituals:** everyone can cast spells from a ritual book; a spell's Tier may not exceed the caster's. Class-learned spells are cheaper, faster, easier to cast covertly, and save gold. Ability text does not mention rituals.
- **Bonus guidelines (§4):** tentatively accepted; testing happens elsewhere.
- **Sorcerer and Bard points** use no attribute: Sorcerer level² + 5, Bard level² ÷ 2 + 4 (§6), tentatively accepted.
- **Carry capacity:** each point of Strength is 10 lb of maximum carry. (Not defined anywhere else in the repo; no encumbrance steps exist.)
- **Mage Hand:** approved. Directing the hand is a Main Action; a free action from Tier 3; multiple hands at Tier 4 (advanced) and Tier 5 (advanced). Strength is 1 / 3 / 10 / 20 / 30 / 40, Dexterity 1 / 3 / 6 / 10 / 15 / 20.
- **Mage Hand Legerdemain:** the rogue manipulates objects with their own skill ranks and Dexterity at a −1 Circumstance penalty instead of the hand's Dexterity, and may make the hand invisible.
- **`advanced: true`:** only classes that focus on magic (Wizard, Sorcerer) learn it. Mage Hand Tiers 4–5 and Hold Person are advanced.
- **`distracted`:** one Main Action per turn instead of two, no reactions.
- **Hideous Laughter:** Giggles gives `distracted` for 1 turn; Tier 1 lasts rank turns with a new save each turn for a full round action; Tier 2 is a 10-foot square; Tier 3 a 30-foot square, `distracted` on a successful save; Tier 4 deals emotional damage at Quarter Mod each turn spent laughing. Tier 5 is out of scope this session.
- **Silent Portal:** Tier 0–3 only for now (Silent Entry targets self, 10 feet).
- **Descriptions** never name the save type; they say "save". The save field names it.
- **No spell is excluded individually.** The Arcane Trickster pool is: enchantment and illusion spells that use Arcana, plus a listed set of exceptions; advanced spells cannot be learned. Doom no longer uses Arcana; Hold Person is advanced.
- **Spontaneous casters** (Sorcerer, Bard) buy spells with points like the Wizard but need no lower versions, and may upgrade a version at level up by paying the difference. A Sorcerer who bought all lower versions would hold far fewer spells than a Wizard; a Bard has one half to three quarters of a Sorcerer's points (§6).
- **Upgrading** replaces the old version and pays the difference, for Sorcerers and Bards. **Full casters** (Wizard, Sorcerer, Druid, Cleric) learn up to their Tier; Bards and Arcane Tricksters stay at Tier 1 until level 5 or 6.
- **Rules are explained once:** a term and its rules are defined in one place; ability and spell text does not repeat them.
- **Cottonballs:** Mockery Tier 0 and 1, Illusionary Image, Vacuous Vessel (Tier 1 stand-in), Ears of the City Tier 1. A level 4 Bard has no Tier 2.
- **Stumpy's spell book:** "Apprentice Guide to Healing" (§9). Purify is dropped (Cleanse covers it); Stabilize is obsolete (merged into Heal); Diagnose is in the book but not in the Healing domain.
- **Mockery:** trimmed to Tier 0–2 for now. **Ears of the City is replaced by Hearsay** (the spirit spell from the ride branch, v0.096; Cottonballs' Ears of the City becomes Modest Hearsay).
- **This round:** no unnecessary comments in YAML. Mage Hand fine work uses half your ranks in the skill; its combat maneuvers (bull rush, steal) use your casting skill check. Resisting a shove is an Athletics check. Resistance targets and durations follow Grace, Tier 5 permanent for one creature. Doom (ride's Tier 0–5 Morale series, the opposite of Bless) moves to the not-approved file. Hideous Laughter Tier 0–2 approved, Tier 2 renamed Uproar. Silent Portal series renamed **Muffle** and approved at Tier 0–4. **Diagnose** approved at Tier 0–2. `distracted` approved.

---

## 2. Applied to the catalog this round

| File | Change |
|---|---|
| `spells.yaml` | **Mage Hand** cleaned (comments removed; can do fine work and attempt skill checks with half your ranks; bull rush or steal combat maneuver using your casting skill check; Tier 0–2 cannot enter a creature's square). **Resistance** targets and durations follow Grace. **Hideous Laughter** Tier 0–2 only (Giggles, Hideous Laughter, Uproar). **Muffle** (was Silent Portal) Tier 0–4. **Diagnose** Tier 0–2. **Doom** removed. |
| `talents.yaml` | **Mage Hand Legerdemain** reworded. **Combat Trickery** lists Muffle. |
| `creatures_advancement.yaml` | Arcane Trickster extra spells list Muffle. |
| `conditions_effect_names.yaml` | **distracted** added. |
| `spell_review/spells_not_approved.yaml` | Doom stays here (ride's draft); inline "not yet approved" comments removed. |

Not applied: **Hearsay**. It uses a random casting time (`3d10 minutes`) that the catalog loader on this branch does not accept (only ride has that support). Hearsay is in Appendix C until that support is brought over; the old Ears of the City entry stays in `spells.yaml` until then. Spell descriptions elsewhere (Charm and others) still name the save type; say if you want a sweep.

---

## 3. Repo checks

| Question | Finding |
|---|---|
| Carry capacity | Not defined. `creatures_design.md`: "Encumbrance: carry capacity from Strength has no consumer yet." |
| Rituals | Gold per Tier 25 / 50 / 200 / 800 / 3,000 / 12,000 and minutes 1 / 10 / 60 / 360 / 1,440 / 10,080 exist in `abilities_config.yaml`. The "Tier no higher than yours" limit is new. |
| Bonus guidelines | Written in §4 (new). |
| `distracted` | New condition (YAML at the end of Appendix A). |

---

## 4. Bonus guidelines (tentatively accepted; testing is done elsewhere)

| Bonus to | Rule | Tier 0 | 1 | 2 | 3 | 4 | 5 |
|---|---|---|---|---|---|---|---|
| Weapon or armor | Guidance bonus equal to the Tier; Tier 0 grants +1 | +1 | +1 | +2 | +3 | +4 | +5 |
| Attribute | Guidance, Tier × 2 (Tier 0 = 0.5) | +1 | +2 | +4 | +6 | +8 | +10 |
| Skill | same as attribute | +1 | +2 | +4 | +6 | +8 | +10 |
| Saves | same as attribute (Resistance) | +1 | +2 | +4 | +6 | +8 | +10 |

Weapon and armor bonuses are +1 at Tier 0 and Tier 1, so the Tiers must differ a lot in duration. Duration ladder already used by Resistance: 1 minute, rank minutes, rank × 10 minutes, rank hours, 1 day, rank days.

Other save-bonus spells to check against this rule: Cleanse Tier 0 (+1 to saves against afflictions), Divine Favor, Ward.

---

## 5. Arcane Trickster abilities (as players see them)

Today: **Arcane Spellcasting** "Cast arcane spells." · **Combat Trickery** "Your Arcane Study also covers roguish spells outside enchantment and illusion: Message, Muffle, Mage Hand, Sift, Grease, Obscuring Mist, Darkness, Dimensional Space and Grace." · Arcane Study and the pool have no ability text (glossary and class data only).

Proposed merged ability (the author's wording; replaces Arcane Spellcasting, Arcane Study, the pool and Combat Trickery for the Arcane Trickster):

```yaml
Arcane Study:
  type: talent
  description: "You can cast a limited number of memorized spells without needing a ritual circle. You gain a number of Arcane Study Points equal to your Intelligence / 4 + 2 x your level + 2. You can use these points to learn any arcana spells from the enchantment school or illusion subschool or spells from this list: Message, Muffle, Mage Hand, Sift, Grease, Obscuring Mist, Darkness, Dimensional Space, Grace and Latchwork. You cannot learn Advanced spells."
```

Everyone can cast spells from a ritual book, so the text does not mention rituals. This wording no longer states the point costs (1 / 2 / 4 / 8 / 16 / 32 per Tier) or that lower versions must be learned first; those stay in the glossary and class data. Wizard version in the same style:

```yaml
Arcane Study:
  type: talent
  description: "You can cast a limited number of memorized spells without needing a ritual circle. You gain a number of Arcane Study Points equal to your Intelligence / 2 + your level squared + 5. You can use these points to learn any arcana spells, including Advanced spells."
```

Sorcerer and Bard spells are bought with points as in §6. Mage Hand Legerdemain is in Appendix A.

---

## 6. Points for Wizard, Sorcerer and Bard, with example progressions

**Why the Bard had more spells than the Sorcerer:** the two were never tied together. The Sorcerer's "4 × level" and the Bard's per-Tier table (4/2, 5/3, 6/4, 6/5) were written separately, so at levels 1 and 2 the Bard's table (6 and 8 spells) equalled or beat the Sorcerer's (4 and 8). The point system below replaces both counts.

**Proposed system (tentative).** All three classes spend points on spell versions. A version costs 1 / 2 / 4 / 8 / 16 / 32 points at Tier 0 to 5.

| Class | Points | Lower versions needed? |
|---|---|---|
| Wizard | Intelligence ÷ 2 + level² + 5 | Yes, every lower version is bought |
| Sorcerer | level² + 5 | No |
| Bard | level² ÷ 2 (rounded down) + 4 | No; only spells that use a Perform skill |

The Sorcerer and Bard formulas use no attribute. They reproduce the earlier Charisma-based values for Charisma 16–19 exactly. **Upgrading** (author-confirmed, Bards too): at level up a Sorcerer or Bard may swap a version they know for a higher version of the same spell by paying the difference in cost (Tier 0 to 1 costs 1, 1 to 2 costs 2, 2 to 3 costs 4). The old version is replaced, so a character's points spent always equal the cost of the versions they hold. **Spell Tier limit:** full casters (Wizard, Sorcerer, Druid, Cleric) learn versions up to their Tier (levels 1–3 Tier 1, level 4 Tier 2). Bards and Arcane Tricksters stay at Tier 1 until level 5 or 6 (undecided which). I read the author's "start at tier till 5 or 6" this way; correct me if it means something else.

**Points by level**

| Level | Wizard, Intelligence 16 | Wizard, Intelligence 20 | Sorcerer | Bard | Bard ÷ Sorcerer |
|---|---|---|---|---|---|
| 1 | 14 | 16 | 6 | 4 | 67% |
| 2 | 17 | 19 | 9 | 6 | 67% |
| 3 | 22 | 24 | 14 | 8 | 57% |
| 4 | 29 | 31 | 21 | 12 | 57% |
| 5 | 38 | 40 | 30 | 16 | 53% |
| 6 | 49 | 51 | 41 | 22 | 54% |

A Sorcerer who bought every lower version would hold fewer spells than a Wizard of the same level, as required.

### Example progressions

Counts are spell versions known at each Tier (Tier 0 / Tier 1 / Tier 2). A name followed by `+` means the character also knows the lower version (one `+` per lower version).

**Lira Duskmoor, Wizard** (Intelligence 20; points 16 / 19 / 24 / 31; every lower version bought)

| Level | Points | Tier 0 / 1 / 2 | Spells known | Bought this level |
|---|---|---|---|---|
| 1 | 16 | 8 / 4 / 0 | Fire Bolt+, Telepathy+, Lesser Illusion+, Detect Stationary Magic+, Light, Mage Hand, Trivial Charm, Sift | all of these (16) |
| 2 | 19 | 9 / 5 / 0 | Fire Bolt+, Telepathy+, Lesser Illusion+, Detect Stationary Magic+, Lesser Charm+, Light, Mage Hand, Giggles, Sift | Lesser Charm (2), Giggles (1) |
| 3 | 24 | 10 / 7 / 0 | Fire Bolt+, Telepathy+, Lesser Illusion+, Detect Stationary Magic+, Lesser Charm+, Deft Hand+, Lesser Disguise+, Light, Giggles, Sift | Deft Hand (2), Faint Disguise (1), Lesser Disguise (2) |
| 4 | 31 | 11 / 8 / 1 | Fire Bolt+, Telepathy+, Lesser Illusion+, Detect Stationary Magic+, Standard Charm++, Bright Light+, Deft Hand+, Lesser Disguise+, Giggles, Darkness, Sift | Standard Charm (4), Bright Light (2), Darkness (1) |

**Vessa Thornbridge, Sorcerer** (points 6 / 9 / 14 / 21; no lower versions needed)

| Level | Points | Tier 0 / 1 / 2 | Spells known | Change this level |
|---|---|---|---|---|
| 1 | 6 | 2 / 2 / 0 | Fire Bolt, Lesser Charm, Message, Light | all of these (6) |
| 2 | 9 | 3 / 3 / 0 | Fire Bolt, Lesser Charm, Lesser Illusion, Message, Light, Mage Hand | Lesser Illusion (2), Mage Hand (1) |
| 3 | 14 | 4 / 5 / 0 | Fire Bolt, Lesser Charm, Lesser Illusion, Lesser Disguise, Detect Stationary Magic, Message, Light, Mage Hand, Sift | Lesser Disguise (2), Detect Stationary Magic (2), Sift (1) |
| 4 | 21 | 5 / 4 / 2 | Fire Burst, Standard Charm, Hideous Laughter+, Lesser Illusion, Lesser Disguise, Detect Stationary Magic, Message, Light, Mage Hand, Sift | Upgrade Fire Bolt to Fire Burst (+2), Lesser Charm to Standard Charm (+2); add Hideous Laughter (2) and Giggles (1) |

**Ash Windmere, Bard** (points 4 / 6 / 8 / 12; Perform-skill spells only)

| Level | Points | Tier 0 / 1 / 2 | Spells known | Change this level |
|---|---|---|---|---|
| 1 | 4 | 4 / 0 / 0 | Vicious Mockery, Trivial Charm, Light, Detect Overt Magic | all of these (4) |
| 2 | 6 | 4 / 1 / 0 | Vicious Mockery, Lesser Charm, Light, Detect Overt Magic, Sift | Trivial Charm to Lesser Charm (+1), Sift (1) |
| 3 | 8 | 4 / 2 / 0 | Biting Words, Lesser Charm, Light, Detect Overt Magic, Sift, Faint Illusion | Vicious Mockery to Biting Words (+1), Faint Illusion (1) |
| 4 | 12 | 4 / 4 / 0 | Biting Words, Lesser Charm, Modest Hearsay, Timely Inspiration, Light, Detect Overt Magic, Sift, Faint Illusion | Modest Hearsay (2), Timely Inspiration (2) |

**Comparison at level 4:** Bard 8 spells (12 points), Sorcerer 11 spells (21 points), Wizard 20 versions (31 points). Bard ÷ Sorcerer is 73% by spells and 57% by points. At levels 1–2 the Bard has as many spells as the Sorcerer because Tier 0 spells cost only 1 point, so spell count is a poorer yardstick than points. Cottonballs keeps both Vicious Mockery and Biting Words by paying for both (1 + 2) instead of upgrading.

---

## 7. Cottonballs (Bard 4; production list, mapped to the catalog)

Bard points at level 4: 12. No Tier 2. Fixed by you: Vicious Mockery (1), Biting Words (2), Lesser Illusion, the Illusionary Image (2), Lesser Dimensional Painting standing in for Vacuous Vessel (2), Hearsay (Modest Hearsay, 2) = 9 points. Three points remain; proposed: Detect Overt Magic (1), Sift (1), Trivial Charm (1). Timely Inspiration (2) does not fit unless something else goes. The new bard rules may change this.

---

## 8. Caelian di Soliastres (NPC doppelganger, Tier 3, borrowed Wizard 4, 31 points)

Any spell in his spell book of Tier 3 or lower can be cast as a ritual (gold 25 / 50 / 200 / 800; 1 / 10 / 60 / 360 minutes). Class-learned spells (31 points) are for speed and covert casting:

| Series | Tiers | Points |
|---|---|---|
| Detect Magic | 0–2 | 7 |
| Charm | 0–2 | 7 |
| Search (Sift) | 0–1 | 3 |
| Message | 0–1 | 3 |
| Hearsay | 0–1 | 3 |
| Disguise | 0–1 | 3 |
| Phantasm | 0–1 | 3 |
| Hideous Laughter (Giggles) | 0 | 1 |
| Fire | 0 | 1 |

Spell book (ritual-only): divination first (Scry 0–3, Detect Magic 3, Search 2–3, Hearsay 0–2, Diagnose 0–2), a good dose of enchantment (Charm 3, Command, Confusion, Fear, Distract, Beguiling Gift, Hideous Laughter 1–3, Phantasm 2–3), illusion and utility (Disguise 2–3, Illusion 0–3, Dimensional Space 0–3, Darkness, Light, Silent Portal 0–3, Mage Hand 0–3), and a few offensive spells (Fire 1–3, Dazzle 1–2). Not yet drafted: Surface Thoughts, Locate, Lore, Omen.

---

## 9. Stumpy's spell book: "Apprentice Guide to Healing"

Replaces the "Book of Surgery" ritual book carried by Stumpy and Thora (`data/equipment_data.yaml`, `equipment_data.example.yaml`). A ritual book (`item: Ritual book`, `inscribed_spells`) for a non-combatant. A domain grants no spells, so Stumpy never had Surgery, Cleanse or Restoration through his class; the book is his only access to them. Heal is also a class pick of his.

| Series | Tier 0 | Tier 1 | Tier 2 |
|---|---|---|---|
| Surgery | Trivial Surgery | Lesser Surgery | Standard Surgery |
| Cleanse | Trivial Cleanse | Lesser Cleanse | Standard Cleanse |
| Restoration | Trivial Restoration | Lesser Restoration | Standard Restoration |
| Heal | Trivial Heal | Lesser Heal | Standard Heal |
| Diagnose (draft, no domain) | Trivial Diagnose | Lesser Diagnose | Standard Diagnose |

Ritual cost to cast the whole set once at Tier 2: 5 × 200 = 1,000 gold and 5 hours. Diagnose is added only once approved; the author wants it fleshed out and more powerful (revised draft in Appendix A.2).

---

## 10. Notes for implementing branches (no code written)

1. **Carry capacity:** maximum carry = 10 lb × Strength. No encumbrance rules yet.
2. **`distracted`:** add to `conditions_effect_names.yaml` and the glossary (YAML at the end of Appendix A).
3. **`advanced: true`:** on a version; classes other than Wizard and Sorcerer cannot learn it. Mage Hand Tiers 4–5 and Hold Person carry it. The Arcane Trickster pool excludes it.
4. **Mage Hand:** the hand has its own Strength, Dexterity and move speed; directing is a Main Action (free from Tier 3); with Mage Hand Legerdemain the rogue's own skill ranks and Dexterity apply at −1 Circumstance, and the hand may be invisible.
5. **Arcane Study ability** (author's wording in §5): replace `arcane_spellcasting` and `combat_trickery` in the Arcane Trickster progression; update `creatures_tests.md` (lines listing them) and the archetype resolution spec.
6. **Sorcerer and Bard points:** change both classes' `spell_selection` from counts to a point pool (the existing `points` mode, cost doubling by Tier, no prerequisite, upgrade by paying the difference): Sorcerer `level * level + 5`, Bard `level * level / 2 + 4` (floor). Vessa's example picks (16 versions) and Ash's (14) predate this and should be replaced by §6's lists. Check that nothing counts the example PCs.
7. **Resistance:** modifier uses `tier * 2`; check the Modifier Entry formula `add` supports it, and review Cleanse, Divine Favor and Ward against §4.
8. **Spell descriptions:** say "save", never the save type.

---

---

## 11. Open items for the next few sessions

Deferred: Tier 5 and higher, and anything not needed in the next few sessions.

| # | Item | State |
|---|---|---|
| 1 | Cottonballs' final list (§7) | Author reviewing |
| 2 | Approve Mockery (0–2) | Draft in Appendix C |
| 3 | Bring random casting times to this branch so Hearsay loads | Needs the ride engine change |
| 4 | Caelian's class list and spell book (§8) | Divination drafts in Appendix C |
| 5 | Arcane Trickster pool Tier 0–3; Grease and Obscuring Mist have no Tier 0 | Slick and Wisp proposed |
| 6 | Extra bard spells | Drafts in Appendix C |
| 7 | Distracted ladder | Suggestions in §12 |
| 8 | Bard and Arcane Trickster Tier 2 at level 5 or 6 | Undecided |

---

## 12. Distracted ladder (suggestions)

`distracted` (approved): one Main Action per turn instead of two, no reactions. Two ways to build the ladder above it:

**Option A, action economy (recommended).**

| Rung | Condition | Effect |
|---|---|---|
| 1 | distracted | One Main Action per turn; no reactions. |
| 2 | dazed (new) | One Main Action per turn, no Bonus Action, no reactions, and speed halved. |
| 3 | stunned (existing) | Loses its next turn. |
| 4 | paralyzed (existing) | Cannot act. |

**Option B, the head track from the earlier drafts (Rattled, Reeling, Senseless).**

| Rung | Condition | Effect |
|---|---|---|
| 1 | distracted | One Main Action per turn; no reactions. |
| 2 | reeling (new) | As distracted, plus a −2 Circumstance penalty to all checks. |
| 3 | senseless (new) | As stunned: loses its next turn. |

`flustered` (a −2 Circumstance penalty to rolls) stays a separate penalty condition in both options. Which do you want?

---

## Appendix A. Spells exactly as they appear in the YAML (applied to the catalog)

```yaml
Mage Hand:
  type: spell
  tier: [0, 1, 2, 3, 4, 5]
  name: [Mage Hand, Deft Hand, Telekinetic Hand, Telekinesis, Greater Telekinesis, Supreme Telekinesis]
  school: transmutation
  range: Close
  target: object
  duration: rank turns
  skills: [arcana]
  channel:
    mode: maintain
  effect_hash:
    hands: [1, 1, 1, 1, rank, rank]
    hand_strength: [1, 3, 10, 20, 30, 40]
    hand_dexterity: [1, 3, 6, 10, 15, 20]
    hand_speed: [5, 10, 15, 20, 30, 40]
  variant_overrides:
    - description: "A glowing incorporeal hand with Strength {hand_strength}, Dexterity {hand_dexterity} and a move speed of {hand_speed} lifts and moves one unattended object within range. It cannot enter another creature's square. It can be directed with a Main Action."
    - range: Medium
      description: "A glowing incorporeal hand with Strength {hand_strength}, Dexterity {hand_dexterity} and a move speed of {hand_speed} lifts and moves one unattended object within range, and can do fine work: open an unlocked container and attempt skill checks using half your ranks in that skill. It cannot enter another creature's square. It can be directed with a Main Action."
    - range: Medium
      description: "A glowing incorporeal hand with Strength {hand_strength}, Dexterity {hand_dexterity} and a move speed of {hand_speed} lifts and moves one unattended object within range, and can do fine work. It cannot enter another creature's square. It can be directed with a Main Action, which can also perform a bull rush or steal combat maneuver using your casting skill check."
    - range: Long
      target: "1"
      save:
        - attribute: str
          fail: "0"
          success: "0"
      description: "A glowing incorporeal hand with Strength {hand_strength}, Dexterity {hand_dexterity} and a move speed of {hand_speed} lifts and moves one object, or one creature that fails a save, within range, and can do fine work. You direct it as a free action, which can also perform a bull rush or steal combat maneuver using your casting skill check."
    - range: Long
      target: rank
      advanced: true
      save:
        - attribute: str
          fail: "0"
          success: "0"
      description: "Up to rank glowing incorporeal hands, each with Strength {hand_strength}, Dexterity {hand_dexterity} and a move speed of {hand_speed}, lift and move objects or creatures within range; a creature makes a save to resist. You direct each hand as a free action."
    - range: Long
      target: rank
      advanced: true
      save:
        - attribute: str
          fail: "0"
          success: "0"
      description: "As Greater Telekinesis, with Strength {hand_strength}, Dexterity {hand_dexterity} and a move speed of {hand_speed} for each hand. A creature that fails its save is held in place."
  description: "A glowing incorporeal hand that lifts and moves things at a distance."

Resistance:
  type: spell
  tier: [0, 1, 2, 3, 4, 5]
  prefix: [Trivial, Lesser, Simple, Improved, Advanced, Superior]
  school: pneumancy
  range: Touch
  target: "1"
  duration: rank minutes
  skills: [perform_, arcana, healing, nature]
  effect_hash:
    bonus: "tier * 2"
  modifiers:
    - { target: save, type: Guidance, descriptors: [all], add: "tier * 2" }
  variant_overrides:
    - { description: "One touched creature gains a +{bonus} Guidance bonus to all saving throws." }
    - { description: "One touched creature gains a +{bonus} Guidance bonus to all saving throws." }
    - { range: Close, target: "2", description: "Up to 2 creatures within range gain a +{bonus} Guidance bonus to all saving throws." }
    - { range: Close, target: "4", duration: rank hours, description: "Up to 4 creatures within range gain a +{bonus} Guidance bonus to all saving throws." }
    - { range: Close, target: all, duration: rank hours, description: "Every ally within range gains a +{bonus} Guidance bonus to all saving throws." }
    - { range: Close, target: all, duration: 24 hours, description: "Every ally within range gains a +{bonus} Guidance bonus to all saving throws. If you choose only one creature, the bonus is permanent." }
  description: "Grant a Guidance bonus to all saving throws."

Hideous Laughter:
  type: spell
  tier: [0, 1, 2]
  name: [Giggles, Hideous Laughter, Uproar]
  school: enchantment
  range: Medium
  target: "1"
  properties: [language_dependent]
  save:
    - attribute: wis
      fail: laughing_fit
      success: "0"
  target_escape_save:
    action: full turn
    attribute: wis
  duration: rank turns
  skills: [arcana, perform_]
  variant_overrides:
    - range: Close
      duration: "1 turn"
      save:
        - attribute: wis
          fail: distracted
          success: "0"
      target_escape_save: null
      description: "One creature within range makes a save or is distracted."
    - description: "One creature within range makes a save or falls prone in a laughing fit and cannot act. At the start of each of its turns it may spend a full round action to save again and end it."
    - target: null
      area:
        shape: square
        size: 2
        anchor: point
      description: "Every creature in a 10-foot square within range makes a save or falls prone in a laughing fit."
  description: "Laughter that leaves its targets helpless."

Muffle:
  type: spell
  tier: [0, 1, 2, 3, 4]
  name: [Silent Portal, Hushed Steps, Silent Entry, Muffled Room, Stifling Silence]
  school: resonance
  range: Close
  target: object
  duration: rank turns
  skills: [arcana]
  variant_overrides:
    - description: "Target door or window makes no sound when opened or closed. This does not prevent other sounds such as objects falling from the door frame."
    - target: "1"
      duration: rank minutes
      modifiers:
        - { target: stealth, type: Guidance, descriptors: [moving_quietly], add: 2 }
      description: "The touched creature's movement makes no sound, and it gains a +2 Guidance bonus to Stealth checks to move quietly."
    - range: Self
      target: self
      area:
        shape: circle
        size: 2
        anchor: caster
      duration: "rank*10 minutes"
      description: "Creates a 10-foot-radius bubble around you, moving with you, in which sound cannot escape but can still be heard inside. You can talk and cast spells inside without alerting creatures outside, and doors, locks and floors inside make no sound outside."
    - range: Medium
      target: null
      area:
        shape: square
        size: 8
        anchor: point
      duration: rank hours
      description: "Creates a stationary 40-foot cube bubble within range in which sound cannot escape but can still be heard inside. A spell you cast inside the bubble can have its area reduced so that it remains inside the bubble."
    - range: Medium
      target: null
      area:
        shape: square
        size: 12
        anchor: point
      duration: rank hours
      description: "As Muffled Room in a 60-foot cube, and enemies inside the bubble cannot speak or cast spells with verbal components."
  description: "Keep a break-in quiet: silent doors and steps, then bubbles of silence."

Diagnose:
  type: spell
  tier: [0, 1, 2]
  prefix: [Trivial, Lesser, Standard]
  school: augury
  range: Touch
  target: "1"
  duration: rank minutes
  skills: [healing]
  effect_hash:
    bonus: "tier * 2"
  variant_overrides:
    - description: "Identify any non-magical conditions affecting the touched creature and their severity. Treatments against those conditions gain a +{bonus} Guidance bonus."
    - { range: Close, duration: "rank*10 minutes", description: "Identify any conditions affecting the creature and their severity. Treatments against those conditions gain a +{bonus} Guidance bonus." }
    - { range: Medium, duration: rank hours, description: "Attempt to scry the source of the conditions affecting the creature. You may make a knowledge check to identify its creature type with a +{bonus} Guidance bonus, and treatments against those conditions gain a +{bonus} Guidance bonus." }
  description: "Read the conditions affecting a creature."

Mage Hand Legerdemain:
  type: talent
  description: "When you cast any Mage Hand spell the hand can be invisible and your hand can enter unwilling creature's square regardless of spell tier. The hand can use your Dexterity score and your skill ranks instead of the spell's but with a -1 Circumstance penalty."

# conditions_effect_names.yaml (under Effect Names)
  distracted:
    description: "The target is distracted: it may take only one Main Action on its turn instead of two, and cannot take reactions."
    mechanics:
      - kind: flag
        flag: single_main_action
      - kind: flag
        flag: cannot_react
```

---

## Appendix B. Every condition (Effect Name) and its exact text

From `docs/common/conditions/conditions_effect_names.yaml`, which is identical on this branch and on ride. `distracted` is the newest entry. Afflictions (sickness, poison, disease, curse) live in `conditions_afflictions.yaml` and are not repeated here.

```yaml
Effect Names:

  regenerating:
    description: "Each turn the creature mends minor damage equal to its tier plus 1 moderate, and 1 major each hour. Suppressed while it carries unhealed acid or fire damage (which still heals normally)."
    mechanics:
      - kind: display
        text: "Regeneration: tier minor + 1 moderate per turn, 1 major/hour; stops while unhealed acid or fire damage remains."

  blind:
    description: "The target cannot see; all sight-based perception fails."
    mechanics:
      - kind: reroll
        scope: successes_and_criticals

  dazzled:
    description: "The target suffers a minor penalty to sight-based checks."
    mechanics:
      - kind: modifier
        modifier_type: Circumstance
        amount: -1
        applies_to: [dex_checks, wis_checks, casting_checks]

  deafened:
    mechanics:
      - kind: reroll
        scope: successes_and_criticals
        applies_to: [initiative]
        amount: -1
      - kind: modifier
        modifier_type: Circumstance
        amount: -2
        applies_to: [verbal_spell_checks]

  stunned:
    description: "The target loses its next turn."
    mechanics:
      - kind: set_value
        target: combat_dice
        value: 0

  paralyzed:
    mechanics:
      - kind: flag
        flag: cannot_act
      - kind: modifier
        modifier_type: Circumstance
        amount: 2
        applies_to: [attacks_against]

  prone:
    mechanics:
      - kind: modifier
        modifier_type: Circumstance
        amount: -2
        applies_to: [ranged_attacks_against]
      - kind: modifier
        modifier_type: Circumstance
        amount: 2
        applies_to: [melee_attacks_against]

  # Fear ladder: (-1) shaken, (-2, must flee) frightened, (-3, must flee, drop held items) panicked
  shaken:
    description: "The target is shaken, suffering a -1 Morale penalty on all checks."
    mechanics:
      - kind: modifier
        modifier_type: Morale
        amount: -1
        applies_to: [attack_checks, ability_checks, spell_checks]

  frightened:
    description: "The target is frightened, suffering a -2 Morale penalty on all checks and must flee from the source of the effect."
    mechanics:
      - kind: modifier
        modifier_type: Morale
        amount: -2
        applies_to: [attack_checks, ability_checks, spell_checks]

  panicked:
    description: "The target is panicked, suffering a -3 Morale penalty on all checks, must flee from the source of the effect, and must drop anything held in its hands."
    mechanics:
      - kind: modifier
        modifier_type: Morale
        amount: -3
        applies_to: [attack_checks, ability_checks, spell_checks]

  flustered:
    description: "The target is rattled and distracted, suffering a penalty to its rolls until the condition ends."
    mechanics:
      - kind: modifier
        modifier_type: Circumstance
        amount: -2
        applies_to: [attack_checks, ability_checks, spell_checks]

  distracted:
    description: "The target is distracted: it may take only one Main Action on its turn instead of two, and cannot take reactions."
    mechanics:
      - kind: flag
        flag: single_main_action
      - kind: flag
        flag: cannot_react

  confused:
    description: "The target acts unpredictably and cannot take reactions. At the start of its turn it rolls a d10: 1-3 it attacks the nearest creature, 4-5 it attacks itself, 6-7 it moves in a random direction, 8 it does nothing, 9-10 it acts normally."
    mechanics:
      - kind: display
        text: "No reactions. d10 each turn: 1-3 attack nearest, 4-5 attack self, 6-7 move randomly, 8 nothing, 9-10 act normally."

  cursed:
    description: "The target carries a curse (an affliction of the curse category) whose effect the spell that laid it describes."
    mechanics:
      - kind: display
        text: "Cursed; see the spell for its penalty."

  burning:
    description: "The target is on fire: at the start of its turn it takes 3 fire damage, reduced by a Dexterity save."
    mechanics:
      - kind: display
        text: "3 fire damage at the start of its turn; a Dexterity save reduces it."

  charmed:
    description: "The target treats the caster as a trusted ally."
    mechanics:
      - kind: display

  silenced:
    mechanics:
      - kind: flag
        flag: cannot_speak
      - kind: flag
        flag: cannot_cast_verbal

  hampered:
    description: "Half speed and cannot run."
    mechanics:
      - kind: scale_value
        target: movement
        factor: 0.5
      - kind: flag
        flag: cannot_run

  held:
    description: "Cannot move. An Athletics check as a Main Action breaks free."
    mechanics:
      - kind: set_value
        target: movement
        value: 0
      - kind: modifier
        modifier_type: Circumstance
        amount: -2
        applies_to: [str_checks, dex_checks]
      - kind: modifier
        modifier_type: Circumstance
        amount: 2
        applies_to: [melee_attacks_against, ranged_attacks_against]
      - kind: flag
        flag: cannot_run

  frozen:
    description: "Encased in ice: cannot move or act except to break free with an Athletics check as a Main Action; breaking free leaves it hampered."
    mechanics:
      - kind: set_value
        target: movement
        value: 0
      - kind: flag
        flag: cannot_run
      - kind: modifier
        modifier_type: Circumstance
        amount: 4
        applies_to: [melee_attacks_against, ranged_attacks_against]

  pinned:
    description: "Cannot act except to break free with an Athletics check as a Main Action; breaking free leaves it held."
    mechanics:
      - kind: set_value
        target: movement
        value: 0
      - kind: flag
        flag: cannot_run
      - kind: modifier
        modifier_type: Circumstance
        amount: 4
        applies_to: [melee_attacks_against, ranged_attacks_against]

  believes_illusion:
    description: "The target perceives the illusion as real."
    mechanics:
      - kind: display

  dominated:
    description: "Dominated by a caster's Charm: it obeys the caster's commands."
    mechanics:
      - kind: display
        text: "Obeys its dominator. Resolved by the DM."

  compelled:
    mechanics:
      - kind: display

  laughing_fit:
    description: "The target convulses with helpless laughter — prone and unable to act on their next turn."
    mechanics:
      - kind: modifier
        modifier_type: Circumstance
        amount: -2
        applies_to: [ranged_attacks_against]
        notes: "Does not apply when the attacker has higher ground than the prone target."
      - kind: modifier
        modifier_type: Circumstance
        amount: 2
        applies_to: [melee_attacks_against]
      - kind: set_value
        target: combat_dice
        value: 0

  in_pit:
    mechanics:
      - kind: display
        text: "Escape: Main Action Athletics check. Each Success moves the target one 5-foot square up the pit wall. Each Fumble drops the target to the bottom and triggers Combat's *Apply Falling Damage* against the pit's `depth × 5` feet, using the metadata's `falling_modifier`. The check carries a Guidance Penalty (the metadata's `penalty`, typically the spell's tier). On entry, the target also takes falling damage for the full depth. Metadata: `depth` (in 5-foot squares), `penalty` (Athletics Guidance Penalty), `falling_modifier` (per-10-feet damage adjustment — 0 for a normal pit, 1 for spiked, etc.)."

  trapfinding:
    mechanics:
      - kind: flag
        flag: detects_magical_traps_and_illusions

  rage:
    mechanics:
      - kind: modifier
        modifier_type: Circumstance
        amount: "1 + level / 3"
        applies_to: [damage_reduction]
      - kind: modifier
        modifier_type: Circumstance
        amount: "1 + level / 2"
        applies_to: [damage_resilience]
      - kind: flag
        flag: raging

  # Fatigue track (lib/conditions/instance.rb FATIGUE_TRACK): winded → tired →
  # exhausted. Gaining fatigue moves up one stage (or straight to the stage
  # applied, if higher); gaining it while exhausted adds unconscious. Each
  # stage's duration comes from the Effect that grants it.
  winded:
    description: "Fatigue track stage 1 of 3: Strength, Combat Pool and speed reduced by 25%. Gaining fatigue again moves to tired."
    mechanics:
      - kind: scale_value
        target: str
        factor: 0.75
      - kind: scale_value
        target: combat_pool
        factor: 0.75
      - kind: scale_value
        target: speed
        factor: 0.75
      - kind: flag
        flag: fatigued

  tired:
    description: "Fatigue track stage 2 of 3: Strength, Combat Pool and speed reduced by 50%. Gaining fatigue again moves to exhausted."
    mechanics:
      - kind: scale_value
        target: str
        factor: 0.5
      - kind: scale_value
        target: combat_pool
        factor: 0.5
      - kind: scale_value
        target: speed
        factor: 0.5
      - kind: flag
        flag: fatigued

  exhausted:
    description: "Fatigue track stage 3 of 3: Strength, Combat Pool and speed reduced by 75%. Gaining fatigue again moves to unconscious."
    mechanics:
      - kind: scale_value
        target: str
        factor: 0.25
      - kind: scale_value
        target: combat_pool
        factor: 0.25
      - kind: scale_value
        target: speed
        factor: 0.25
      - kind: flag
        flag: fatigued

  # Not on the fatigue track.
  unconscious:
    description: "Helpless and unaware. Strength, Dexterity, Wisdom, Intelligence and Combat Pool are 0."
    mechanics:
      - kind: flag
        flag: cannot_act
      - kind: flag
        flag: helpless
      - kind: flag
        flag: unaware
      - kind: set_value
        target: str
        value: 0
      - kind: set_value
        target: dex
        value: 0
      - kind: set_value
        target: wis
        value: 0
      - kind: set_value
        target: int
        value: 0
      - kind: set_value
        target: combat_pool
        value: 0

  martial_devotion:
    mechanics:
      - kind: modifier
        modifier_type: Competency
        amount: "1 + level / 4"
        applies_to: [attack]
      - kind: flag
        flag: martial_devotion

  strength_devotion:
    mechanics:
      - kind: modifier
        modifier_type: Morale
        amount: 2
        applies_to: [str]
      - kind: modifier
        modifier_type: Morale
        amount: 2
        applies_to: [con]
      - kind: flag
        flag: strength_devotion


  unaware:
    description: "The target has yet to act in combat."
    mechanics:
      - kind: flag
        flag: unaware

  blindspot:
    description: "The creature is invisible to one or more observers; an affected observer cannot see it and treats it as unseen."
    mechanics:
      - kind: flag
        flag: unseen
      - kind: display
        text: "The creature is unseen by each observer that failed its save. The DM adjudicates the consequences of invisibility (attacks against the unseen creature, the creature's own attacks, Perception to locate it, etc.)."

  blurred:
    description: "The creature's form is blurred; Aces rolled on attacks against it are rerolled, blunting decisive blows."
    mechanics:
      - kind: reroll
        scope: criticals
        applies_to: [attacks_against]
        amount: -1

  shielded:
    description: "An incorporeal floating shield hovers beside the creature. Its caster controls it, spending Reservoir dice as a reaction to interpose it and block an attack made against this creature."
    mechanics:
      - kind: display
        text: "The shielding caster may block attacks against this creature with Reservoir dice (an Ally Defense)."

  ward:
    description: "Protected by a Ward — temporary hit points that absorb damage until the spell expires."
    mechanics:
      - kind: display
        text: "Has temporary hit points from Ward; they and this condition fade together when the spell expires."

  # Advanced / Superior Challenge on a critically failed Wisdom save.
  frenzied:
    description: "Frenzied by a Glory caster's challenge: it deals +4 damage but takes a -2 Competency penalty."
    mechanics:
      - kind: modifier
        modifier_type: Morale
        amount: 4
        applies_to: [damage]
      - kind: modifier
        modifier_type: Competency
        amount: -2
        applies_to: [attack, ability_checks, spell_checks]

  frenzied_superior:
    description: "Frenzied by a Superior Challenge: it deals +5 damage but takes a -3 Competency penalty."
    mechanics:
      - kind: modifier
        modifier_type: Morale
        amount: 5
        applies_to: [damage]
      - kind: modifier
        modifier_type: Competency
        amount: -3
        applies_to: [attack, ability_checks, spell_checks]

  challenged:
    description: "Challenged by a Glory caster: it must attack only that caster, who deals bonus damage to it."
    mechanics:
      - kind: display
        text: "Must attack only its challenger. Ends if the challenger is out of range."

  jingled:
    description: "A tune is stuck in the target's head: a Circumstance penalty to its reactions and Perception checks, and at higher Tiers to Intelligence saves and concentration checks."
    mechanics:
      - kind: display
        text: "Penalty to reactions and Perception (and, by Tier, Intelligence saves and concentration)."

  spiritual_weapon:
    description: "A floating spiritual weapon hovers under the creature's control, ready to strike when the creature channels it."
    mechanics:
      - kind: display
        text: "As a Main Action the creature may channel the weapon to attack, spending its own Combat Pool dice. It fades when its time runs out."
```

---

## Appendix C. Drafts for review: extra bard spells, Tier 0 spells, divination spells

Not loaded by the server. `Hearsay` is the approved ride text, held back until random casting times load. `Hideous Laughter Higher Tiers` is the deferred Tier 3–4. The old Muffle proposals (quiet one creature's footfalls) are superseded by the Muffle series. Scry is the current catalog entry, shown first.

```yaml
Scry:
  type: spell
  tier: [0, 1, 2, 3]
  prefix: [Petty, Lesser, Basic, Improved]
  school: augury
  target: [self, self, "1", "1"]
  duration: rank minutes
  resolution: dm
  area: { shape: circle, size: "rank", anchor: point }
  variant_overrides:
    - range: "50*rank"
      description: "See a remote location. Requires an unobstructed path. The location is not illuminated, and darkvision and other senses do not function through the scry."
    - range: "100*rank"
      description: "See a remote location. Requires an unobstructed path. Provides minor illumination visible only to the scrier; darkvision and other senses do not function through the scry. The line can make small bends around trees, but cannot change direction more than 10 degrees from the direct path."
    - range: "200*rank"
      save:
        - attribute: cha
          save_target: target
          fail: "0"
          success: "0"
      description: "See a remote location regardless of light level as though you had darkvision. May target a creature or a location within range. A targeted creature gets a Charisma save to negate the spell unless the caster has a piece of the target's body (hair, blood, etc.). Targeting a creature out of range fails, and the caster cannot tell a successful save from an out-of-range target."
    - range: "1000*rank"
      save:
        - attribute: cha
          save_target: target
          fail: "0"
          success: "0"
      description: "See a remote location regardless of light level as though you had darkvision. May target a creature or a location within range. A targeted creature gets a Charisma save to negate the spell unless the caster has a piece of the target's body (hair, blood, etc.). Caster knows if target made a successful save. All senses can see through the scry as though the creature was in the target location as do any other detection spells."

Hideous Laughter Higher Tiers:
  type: spell
  tier: [3, 4]
  name: [Hysterical Laughter, Cruel Laughter]
  school: enchantment
  range: Medium
  properties: [language_dependent]
  save:
    - attribute: wis
      fail: laughing_fit
      success: distracted
  duration: rank turns
  skills: [arcana, perform_]
  variant_overrides:
    - target: null
      area: { shape: square, size: 6, anchor: point }
      description: "Every creature in a 30-foot square within range makes a save or falls prone in a laughing fit; one that succeeds is distracted."
    - target: null
      area: { shape: square, size: 6, anchor: point }
      damage_type: emotional
      damage_mod: quarter
      description: "As Hysterical Laughter, and each creature in a laughing fit takes emotional damage at the start of each turn it spends laughing."
  description: "Laughter that leaves its targets helpless."

Mockery:
  type: spell
  tier: [0, 1, 2]
  name: [Vicious Mockery, Biting Words, Cutting Words]
  school: enchantment
  range: Close
  target: "1"
  properties: [language_dependent]
  damage_type: emotional
  skills: [perform_]
  save:
    - attribute: wis
      fail: flustered
      success: "0"
  duration: rank turns
  channel:
    mode: fire
    apply_on_cast: true
    retarget: true
    description: "Repeat the spell's effects against any valid target within range."
  variant_overrides:
    - description: "Hurl mocking words at a target, demoralizing them with stinging insults. A target failing its save is flustered."
    - attack_roll: true
      damage_mod: half
      prerequisite: Vicious Mockery
      description: "An attack roll lands the insult and deals emotional damage, and a target failing its save is flustered."
    - range: Medium
      target: null
      area: { shape: square, size: 2, anchor: point }
      damage_mod: half
      description: "Every creature in a 10-foot square within range makes a save or is flustered and takes emotional damage."
  description: "Words that wound."

Hearsay:
  type: spell
  tier: [0, 1, 2]
  prefix: [Faint, Modest, Full]
  school: augury
  activation_time: 3d10 minutes
  duration: instant
  skills: [perform_woodwind, perform_oratory]
  variant_overrides:
    - description: "Only works in a town or larger settlement. Play and speak aloud, then roll a spell check. One tier 0 spirit per success is drawn to listen. Tell them something, true or false; how it lands depends on each spirit's preferences and what it already knows, and it may improve their attitude toward you or pass among them as a rumor. On a Critical, one spirit also answers one yes-or-no question about what it has seen. Once per month in the same settlement."
    - description: "Only works in a town or larger settlement. Play and speak aloud, then roll a spell check. One spirit of tier 1 or lower per success is drawn to listen. Tell them something, true or false; how it lands depends on each spirit's preferences and what it already knows. Each also answers one yes-or-no question about what it has seen. Once per week in the same settlement."
    - description: "Only works in a town or larger settlement. Play and speak aloud, then roll a spell check. One spirit of tier 2 or lower per success is drawn to listen. Tell them something, true or false; how it lands depends on each spirit's preferences and what it already knows. Each also answers two yes-or-no questions about what it has seen. Once per day in the same settlement."

Lull:
  type: spell
  tier: [0, 1, 2]
  prefix: [Trivial, Lesser, Standard]
  school: enchantment
  range: Close
  target: "1"
  properties: [language_dependent]
  save:
    - attribute: wis
      fail: "0"
      success: "0"
  duration: "1 turn"
  skills: [arcana, perform_]
  variant_overrides:
    - description: "One creature within range makes a save or cannot take aggressive actions until the start of its next turn."
    - { duration: rank turns, description: "One creature within range makes a save or cannot take aggressive actions for the duration." }
    - { range: Medium, target: null, area: { shape: square, size: 2, anchor: point }, duration: rank turns, description: "Every creature in a 10-foot square within range makes a save or cannot take aggressive actions for the duration." }
  description: "Calm a creature's hostility."

Daze:
  type: spell
  tier: [0, 1, 2]
  prefix: [Trivial, Lesser, Standard]
  school: enchantment
  range: Close
  target: "1"
  save:
    - attribute: wis
      fail: "0"
      success: "0"
  duration: "1 turn"
  skills: [arcana, perform_]
  variant_overrides:
    - description: "One creature within range makes a save or cannot take reactions until the start of its next turn."
    - description: "One creature within range makes a save or loses its Move Action on its next turn."
    - { range: Medium, target: null, area: { shape: square, size: 2, anchor: point }, description: "Every creature in a 10-foot square within range makes a save or loses its Move Action on its next turn." }
  description: "Leave a creature briefly stunned."

Echo:
  type: spell
  tier: [0, 1, 2]
  prefix: [Faint, Lesser, Standard]
  school: resonance
  range: Close
  target: "1"
  duration: rank turns
  skills: [perform_, arcana]
  variant_overrides:
    - description: "Throw your voice so it seems to come from a point within range."
    - { range: Medium, description: "Throw your voice, or any sound you can make, so it seems to come from a point within range, and it can carry a short phrase." }
    - { range: Long, duration: rank minutes, description: "Throw your voice so it seems to come from a point within range, and it can carry a conversation. Creatures that fail a Perception check against your casting skill check cannot tell where it really comes from." }
  description: "Throw a sound to a place you choose."

Rally:
  type: spell
  tier: [0, 1, 2]
  prefix: [Trivial, Lesser, Standard]
  school: enchantment
  polarity: positive
  range: Close
  target: "1"
  duration: rank turns
  skills: [perform_]
  variant_overrides:
    - description: "One ally within range is no longer shaken."
    - { target: "3", description: "Up to 3 allies within range are no longer shaken or frightened." }
    - { target: all, description: "Every ally within range is no longer shaken, frightened or panicked, and gains a +1 Morale bonus to checks for the duration." }
  description: "Steady allies against fear."

Glamour:
  type: spell
  tier: [0, 1, 2]
  prefix: [Faint, Lesser, Standard]
  school: enchantment
  range: Self
  target: self
  duration: rank hours
  skills: [arcana, perform_act]
  variant_overrides:
    - description: "Change small details of your appearance: hair, scent, voice or the colour of your clothes."
    - description: "Change your apparent age, build or complexion."
    - description: "Change your apparent race or sex, within the same size."
  description: "Subtly reshape how others perceive you."

Dissonance:
  type: spell
  tier: [0, 1, 2]
  prefix: [Trivial, Lesser, Standard]
  school: resonance
  range: Close
  target: "1"
  save:
    - attribute: con
      fail: deafened
      success: "0"
  duration: "1 turn"
  skills: [perform_]
  damage_type: sonic
  variant_overrides:
    - description: "One creature within range makes a save or is deafened until the start of its next turn."
    - { duration: rank turns, description: "One creature within range makes a save or is deafened for the duration." }
    - { range: Medium, target: null, area: { shape: square, size: 2, anchor: point }, duration: rank turns, damage_mod: quarter, description: "Every creature in a 10-foot square within range takes sonic damage and makes a save or is deafened for the duration." }
  description: "A discordant blast of sound."

Benediction:
  type: spell
  tier: [0, 1, 2]
  prefix: [Trivial, Lesser, Standard]
  school: pneumancy
  polarity: positive
  range: Close
  target: "1"
  duration: rank turns
  skills: [perform_, healing]
  variant_overrides:
    - description: "One ally within range gains a +1 Morale bonus to its next check."
    - { target: "3", description: "Up to 3 allies within range gain a +1 minor Providence bonus on all checks." }
    - { target: all, description: "Every ally within range gains a +1 minor Providence bonus on all checks." }
  description: "A blessing delivered in song."

Grasp:
  type: spell
  tier: [0, 1, 2]
  prefix: [Trivial, Lesser, Standard]
  school: transmutation
  range: Touch
  target: "1"
  duration: rank turns
  skills: [perform_]
  effect_hash:
    bonus: "tier * 2"
  variant_overrides:
    - description: "One touched creature gains a +{bonus} Guidance bonus to Climb checks."
    - description: "One touched creature gains a +{bonus} Guidance bonus to Climb and Athletics checks."
    - { range: Close, target: "3", description: "Up to 3 creatures within range gain a +{bonus} Guidance bonus to Climb and Athletics checks." }
  description: "Boost a creature's grip and climbing."

Whisper:
  type: spell
  tier: [0, 1, 2]
  prefix: [Faint, Lesser, Standard]
  school: augury
  range: Self
  target: self
  duration: rank turns
  skills: [arcana, perform_]
  variant_overrides:
    - description: "Hear whispers and quiet conversations within 30 feet as if you stood beside the speakers."
    - { duration: rank minutes, description: "Hear whispers and quiet conversations within 100 feet as if you stood beside the speakers, and pick out one speaker through background noise." }
    - { duration: "rank*10 minutes", description: "Hear whispers and quiet conversations within 300 feet as if you stood beside the speakers, and follow one conversation through walls." }
  description: "Hear what is meant to stay quiet."

Jeer:
  type: spell
  tier: 0
  school: enchantment
  range: Close
  target: "1"
  properties: [language_dependent]
  save:
    - attribute: wis
      fail: "0"
      success: "0"
  duration: "1 turn"
  skills: [arcana, perform_]
  description: "One creature within range makes a save or takes a -1 Circumstance penalty on its next attack."

Hurl:
  type: spell
  tier: 0
  school: transmutation
  range: Close
  target: "1"
  attack_roll: true
  damage_type: physical
  threshold: 1
  damage_mod: quarter
  duration: instant
  skills: [arcana]
  description: "Throw a small unattended object at a creature within range; an attack roll deals physical damage."

Script:
  type: spell
  tier: 0
  school: transmutation
  range: Touch
  target: object
  duration: instant
  skills: [arcana]
  description: "Write or copy a short message on a surface or page you touch, without a quill."

Sigil:
  type: spell
  tier: 0
  school: resonance
  range: Touch
  target: object
  duration: rank hours
  skills: [arcana]
  description: "Place a harmless mark on a surface you touch, visible only to you and creatures you choose."

Slick:
  type: spell
  tier: 0
  school: transmutation
  range: Close
  area: { shape: square, size: 1, anchor: point }
  duration: rank turns
  skills: [arcana, perform_]
  description: "A 5-foot square within range becomes slippery. Creatures in it take a -2 Circumstance penalty to combat checks."

Wisp:
  type: spell
  tier: 0
  school: transmutation
  range: Close
  area: { shape: square, size: 1, anchor: point }
  duration: rank turns
  skills: [arcana]
  description: "A 5-foot puff of mist within range lightly obscures the square."

Surface Thoughts:
  type: spell
  tier: [0, 1, 2, 3]
  prefix: [Trivial, Lesser, Standard, Improved]
  school: augury
  range: Close
  target: "1"
  save:
    - attribute: wis
      fail: "0"
      success: "0"
  duration: instant
  skills: [arcana]
  variant_overrides:
    - description: "Learn the single strongest emotion of one creature within range."
    - description: "Learn the single thought at the front of one creature's mind."
    - { duration: rank minutes, description: "Read the thoughts at the front of one creature's mind for the duration. A creature that succeeds on its save notices the probing." }
    - { range: Medium, target: rank, duration: rank minutes, description: "Read the thoughts at the front of the minds of up to rank creatures within range for the duration." }
  description: "Read what a creature is thinking right now."

Locate:
  type: spell
  tier: [0, 1, 2, 3]
  prefix: [Trivial, Lesser, Standard, Improved]
  school: augury
  range: Self
  target: self
  duration: rank minutes
  skills: [arcana]
  variant_overrides:
    - description: "Sense the direction of a familiar object within 100 feet."
    - description: "Sense the direction of a familiar object or creature within 500 feet."
    - { duration: rank*10 minutes, description: "Sense the direction and distance of a familiar object or creature within a mile." }
    - { duration: rank hours, description: "Sense the direction and distance of any object or creature you can describe within 10 miles." }
  description: "Point the way to something you are looking for."

Lore:
  type: spell
  tier: [0, 1, 2, 3]
  prefix: [Trivial, Lesser, Standard, Improved]
  school: augury
  range: Self
  target: self
  duration: instant
  skills: [arcana]
  variant_overrides:
    - description: "Recall one fact about a subject you can see that a commoner might know."
    - description: "Recall one fact about a subject you can see that a scholar might know."
    - description: "Recall two facts about a subject you can see, including one a specialist might know."
    - description: "Recall everything a specialist would know about a subject you can see."
  description: "Recall what is known about something."

Omen:
  type: spell
  tier: [0, 1, 2, 3]
  prefix: [Trivial, Lesser, Standard, Improved]
  school: augury
  activation_time: 1 minute
  range: Self
  target: self
  duration: instant
  skills: [arcana]
  variant_overrides:
    - description: "Ask whether a course of action in the next hour will go well or ill."
    - description: "Ask whether a course of action in the next day will go well or ill, and learn one reason."
    - description: "Ask about a course of action in the next three days and learn the reason and one danger."
    - description: "Ask about a course of action in the next week and learn the reasons and every danger you would face."
  description: "A brief glimpse of how an action will go."
```
