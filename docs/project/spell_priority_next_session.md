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
- **Mockery and Ears of the City:** trimmed to Tier 0–2 for now.

---

## 2. Applied to the catalog this round

| File | Change |
|---|---|
| `docs/common/abilities/spells.yaml` | **Mage Hand** replaced by the approved version. **Resistance**: save bonus is `tier * 2` (Tier 0 counts as 0.5), so +1 / +2 / +4 / +6 / +8 / +10. **Doom**: no longer uses Arcana. **Hold Person**: `advanced: true`. |
| `docs/common/abilities/talents.yaml` | **Mage Hand Legerdemain** reworded. |
| `docs/common/creatures/creatures_advancement.yaml` | Arcane Trickster: the individual exclusion list is removed. |
| `docs/common/creatures/creatures_data_pcs.example.yaml` | New sorcerer test character **Vessa Thornbridge** (id 11, level 4) beside Ash (bard 3), Lira (wizard 3), Thora (cleric 4) and Garroth (barbarian 4). |

Nothing else is loaded; the drafts stay in `spell_review/spells_proposed_next_session.yaml`.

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

Today: **Arcane Spellcasting** "Cast arcane spells." · **Combat Trickery** "Your Arcane Study also covers roguish spells outside enchantment and illusion: Message, Silent Portal, Mage Hand, Sift, Grease, Obscuring Mist, Darkness, Dimensional Space and Grace." · Arcane Study and the pool have no ability text (glossary and class data only).

Proposed merged ability (the author's wording; replaces Arcane Spellcasting, Arcane Study, the pool and Combat Trickery for the Arcane Trickster):

```yaml
Arcane Study:
  type: talent
  description: "You can cast a limited number of memorized spells without needing a ritual circle. You gain a number of Arcane Study Points equal to your Intelligence / 4 + 2 x your level + 2. You can use these points to learn any arcana spells from the enchantment school or illusion subschool or spells from this list: Message, Silent Portal, Mage Hand, Sift, Grease, Obscuring Mist, Darkness, Dimensional Space, Grace and Latchwork. You cannot learn Advanced spells."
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
| 4 | 12 | 4 / 4 / 0 | Biting Words, Lesser Charm, Ears of the City, Timely Inspiration, Light, Detect Overt Magic, Sift, Faint Illusion | Ears of the City (2), Timely Inspiration (2) |

**Comparison at level 4:** Bard 8 spells (12 points), Sorcerer 11 spells (21 points), Wizard 20 versions (31 points). Bard ÷ Sorcerer is 73% by spells and 57% by points. At levels 1–2 the Bard has as many spells as the Sorcerer because Tier 0 spells cost only 1 point, so spell count is a poorer yardstick than points. Cottonballs keeps both Vicious Mockery and Biting Words by paying for both (1 + 2) instead of upgrading.

---

## 7. Cottonballs (Bard 4; production list, mapped to the catalog)

Bard points at level 4: 12. No Tier 2. Fixed by you: Vicious Mockery (1), Biting Words (2), Lesser Illusion, the Illusionary Image (2), Lesser Dimensional Painting standing in for Vacuous Vessel (2), Ears of the City (2) = 9 points. Three points remain; proposed: Detect Overt Magic (1), Sift (1), Trivial Charm (1). Timely Inspiration (2) does not fit unless something else goes. The new bard rules may change this.

---

## 8. Caelian di Soliastres (NPC doppelganger, Tier 3, borrowed Wizard 4, 31 points)

Any spell in his spell book of Tier 3 or lower can be cast as a ritual (gold 25 / 50 / 200 / 800; 1 / 10 / 60 / 360 minutes). Class-learned spells (31 points) are for speed and covert casting:

| Series | Tiers | Points |
|---|---|---|
| Detect Magic | 0–2 | 7 |
| Charm | 0–2 | 7 |
| Search (Sift) | 0–1 | 3 |
| Message | 0–1 | 3 |
| Ears of the City | 0–1 | 3 |
| Disguise | 0–1 | 3 |
| Phantasm | 0–1 | 3 |
| Hideous Laughter (Giggles) | 0 | 1 |
| Fire | 0 | 1 |

Spell book (ritual-only): divination first (Scry 0–3, Detect Magic 3, Search 2–3, Ears of the City 2–3, Diagnose 0–2), a good dose of enchantment (Charm 3, Command, Confusion, Fear, Distract, Beguiling Gift, Hideous Laughter 1–3, Phantasm 2–3), illusion and utility (Disguise 2–3, Illusion 0–3, Dimensional Space 0–3, Darkness, Light, Silent Portal 0–3, Mage Hand 0–3), and a few offensive spells (Fire 1–3, Dazzle 1–2). Not yet drafted: Surface Thoughts, Locate, Lore, Omen.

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

## 11. Open items for the next few sessions

Scope rule: only what the next few sessions need. **Deferred:** Tier 5 and higher (every Tier 5 version stays a placeholder), and Diagnose (stays a draft; Stumpy's book gets it only once approved).

| # | Item | State |
|---|---|---|
| 1 | Cottonballs' final spell list (§7) | Author is reviewing |
| 2 | Approve drafts: Hideous Laughter (Tier 0–4), Silent Portal (Tier 0–3), Mockery (Tier 0–2), Ears of the City (Tier 0–2) | Waiting for approval; Lysander and Cottonballs use them |
| 3 | Caelian's spell book and class list (§8) | Divination series (Scry 0–3, Surface Thoughts, Locate, Lore, Omen) not drafted |
| 4 | Arcane Trickster pool: Tier 0–3 of every pool series | Grease and Obscuring Mist have no Tier 0; Tier 0 options (Daze, Lull, Jeer, Hurl, Script, Sigil, Slick, Wisp, Muffle) unapproved |
| 5 | Additional bard spells (§5 earlier list) | Proposed, not chosen |
| 6 | Bard and Arcane Trickster reach Tier 2 at level 5 or 6 | Undecided; matters only after level 4 |

---

## Appendix A. Spells exactly as they appear in the YAML

### A.1 Applied to the catalog (spells.yaml and talents.yaml)

```yaml
Mage Hand:
  # Approved. Strength is the weight limit: 10 lb per point. Dexterity stays
  # below a rogue's of the same Tier so Mage Hand Legerdemain (talents.yaml)
  # remains potent.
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
    - description: "A glowing incorporeal hand with Strength {hand_strength}, Dexterity {hand_dexterity} and a move speed of {hand_speed} lifts and moves one unattended object within range. It can be directed with a Main Action."
    - range: Medium
      description: "A glowing incorporeal hand with Strength {hand_strength}, Dexterity {hand_dexterity} and a move speed of {hand_speed} lifts and moves one unattended object within range, and does fine work: open an unlocked container, pour a vial, turn a key. It can be directed with a Main Action."
    - range: Medium
      save:
        - attribute: str
          fail: "0"
          success: "0"
      description: "A glowing incorporeal hand with Strength {hand_strength}, Dexterity {hand_dexterity} and a move speed of {hand_speed} lifts and moves one unattended object within range, and does fine work. It can be directed with a Main Action, which can also shove a creature 5 feet or knock an item from its grip; the creature makes a save to resist."
    - range: Long
      target: "1"
      save:
        - attribute: str
          fail: "0"
          success: "0"
      description: "A glowing incorporeal hand with Strength {hand_strength}, Dexterity {hand_dexterity} and a move speed of {hand_speed} lifts and moves one object, or a creature that fails a save, within range. It does fine work and shoves as Telekinetic Hand. You direct it as a free action."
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
  prefix:
    - Trivial
    - Lesser
    - Simple
    - Improved
    - Advanced
    - Superior
  school: pneumancy
  range: Close
  target: "1"
  duration: 1 minute
  skills: [perform_, arcana, healing, nature]
  # Save bonuses follow the attribute guideline: Tier * 2, Tier 0 counting as 0.5.
  effect_hash:
    bonus: "tier * 2"
  modifiers:
    - target: save
      type: Guidance
      descriptors: [all]
      add: "tier * 2"
  variant_overrides:
    - null
    - { duration: rank minutes }
    - { duration: rank*10 minutes }
    - { duration: rank hours }
    - { duration: 1 day }
    - { duration: rank days }
  description: "Grants the target a +{bonus} Guidance bonus to all saving throws for the duration."

Doom:
  type: spell
  tier: 1
  school: enchantment
  range: Medium
  area:
    shape: circle
    size: 6
  duration: rank turns
  skills: [perform_]
  effects:
    - shaken
  description: "A pall of doom settles over a 30-foot-radius circle within range. Every creature in the area is afflicted with the shaken effect — a -1 Morale penalty on all checks — for the duration (1 round per rank)."

Hold Person:
  type: spell
  tier: 2
  advanced: true
  school: enchantment
  range: Close
  target: "1"
  save:
    - attribute: wis
      fail: paralyzed
      success: "0"
  target_escape_save:
    action: full turn
    attribute: wis
  duration: "rank turns"
  description: "Paralyzes a single creature on a failed Wisdom save."

Mage Hand Legerdemain:
  type: talent
  description: "When you cast any Mage Hand spell the hand can be invisible. You can manipulate objects with the hand using your own skill ranks and Dexterity instead of the spell's Dexterity, with a -1 Circumstance penalty. Use it to stow or retrieve an item from a container worn or carried by another creature (Sleight of Hand against the creature's Perception), or to use thieves' tools to pick locks and disarm traps at range."
```

### A.2 Drafts for approval (spell_review/spells_proposed_next_session.yaml)

```yaml
# Spells proposed for the next session (docs only; NOT loaded by the server).
# Branch claude/wizardly-allen-y2tj56. Every entry is a draft until the author
# approves it. Mage Hand (approved), Resistance, Doom, Hold Person and the
# Mage Hand Legerdemain talent were applied to the catalog directly; they are
# repeated in the review file, not here.
#   advanced: true   a version only classes that focus on magic (Wizard,
#                    Sorcerer) may learn. Approved name.
#   distracted       NEW condition, approved name; definition at the end.

Hideous Laughter:
  type: spell
  tier: [0, 1, 2, 3, 4]
  name: [Giggles, Hideous Laughter, Contagious Laughter, Uproar, Cruel Laughter]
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
    # Tier 0: distracted for 1 turn.
    - range: Close
      duration: "1 turn"
      save:
        - attribute: wis
          fail: distracted
          success: "0"
      target_escape_save: null
      description: "One creature within range makes a save or is distracted."
    # Tier 1: rank turns; a new save each turn for a full round action.
    - description: "One creature within range makes a save or falls prone in a laughing fit and cannot act. At the start of each of its turns it may spend a full round action to save again and end it."
    - target: null
      area:
        shape: square
        size: 2
        anchor: point
      description: "Every creature in a 10-foot square within range makes a save or falls into a laughing fit."
    - target: null
      area:
        shape: square
        size: 6
        anchor: point
      save:
        - attribute: wis
          fail: laughing_fit
          success: distracted
      description: "Every creature in a 30-foot square within range makes a save or falls into a laughing fit; one that succeeds is distracted."
    - target: null
      area:
        shape: square
        size: 6
        anchor: point
      save:
        - attribute: wis
          fail: laughing_fit
          success: distracted
      damage_type: emotional
      damage_mod: quarter
      description: "As Uproar, and each creature in a laughing fit takes emotional damage at the start of each turn it spends laughing."
  description: "Laughter that leaves its targets helpless."

Silent Portal:
  type: spell
  tier: [0, 1, 2, 3]
  name: [Silent Portal, Hushed Steps, Silent Entry, Muffled Room]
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
      description: "Doors, windows, locks and floors within 10 feet of you make no sound when opened, picked or walked on. The area moves with you."
    - range: Medium
      target: null
      area:
        shape: square
        size: 8
        anchor: point
      duration: rank hours
      description: "No sound made inside a 40-foot cube can be heard outside it. Conversation inside is heard normally and spells can still be cast inside."
  description: "Keep a break-in quiet: silent doors, steps and entries, then covert talk and casting."

Diagnose:
  type: spell
  tier: [0, 1, 2]
  prefix: [Trivial, Lesser, Standard]
  school: augury
  range: Touch
  target: "1"
  duration: instant
  skills: [healing]
  # Draft; the author wants it fleshed out and more powerful. No domain.
  variant_overrides:
    - description: "Learn how much minor, moderate and major damage the touched creature has, and the name of every condition affecting it."
    - range: Close
      duration: rank turns
      description: "Learn the damage and conditions of one creature within range, as Trivial Diagnose, and also its ability damage and each affliction's category and potency. For the duration you know the moment any of them changes."
    - range: Medium
      target: rank
      duration: "rank*10 minutes"
      description: "Learn the damage, conditions, ability damage and afflictions of up to rank creatures within range, plus each affliction's source Tier, whether any damage is permanent, and the cheapest spell that would cure each. For the duration you know the moment any of it changes."
  description: "Read the damage and conditions of a creature."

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

Ears of the City:
  type: spell
  tier: [0, 1, 2]
  name: [Open Ear, Ears of the City, Eyes of the Street]
  school: augury
  activation_time: full turn
  range: Self
  target: self
  duration: "1 turn"
  skills: [arcana, perform_]
  variant_overrides:
    - description: "The caster hears a stream of rumors and pieces of conversations from lower-tier creatures within the room they occupy, maximum 30 feet."
    - description: "The caster sees and hears a stream of past scenes and pieces of conversations from lower-tier creatures within the building they occupy, maximum 100 feet. The caster gains the benefit of a 'gather information' check in a single turn rather than hours using the caster's spell check instead of persuasion."
    - description: "As Ears of the City across a street or city block, maximum 300 feet."
  description: "Listen to what a place is saying."

# Proposed addition to docs/common/conditions/conditions_effect_names.yaml
distracted:
  description: "The target is distracted: it may take only one Main Action on its turn instead of two, and cannot take reactions."
  mechanics:
    - kind: flag
      name: single_main_action
    - kind: flag
      name: cannot_react
```
