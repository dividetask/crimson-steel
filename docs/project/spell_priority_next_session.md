# Spell Priority — Next Session (everything in one file)

Branch `claude/wizardly-allen-y2tj56`. Ride's trackers are copied beside this file: [spell_rework_context.md](spell_rework_context.md), [spell_rework_handoff.md](spell_rework_handoff.md), [spell_rework_other_threads.md](spell_rework_other_threads.md), [spell_review/](spell_review/). Nothing here is approved until the author says so.

Contents: 1 Rulings recorded this round · 2 Rules checked in the repo · 3 Mage Hand · 4 Hideous Laughter · 5 Silent Portal · 6 Bonus guidelines · 7 Arcane Trickster ability text (as players see it) · 8 Spontaneous and prepared casters · 9 Cottonballs · 10 Caelian · 11 Other proposals · 12 Notes for the implementing branches · 13 Questions · 14 Stumpy's spell book

---

## 1. Rulings recorded this round (the author's words, tidied)

- **Rituals:** any spell in a caster's spell book can be cast as a ritual if the spell's Tier is no higher than the caster's Tier. A ritual is slower and costs gold; learning the spell through the class is cheaper and faster, easier to cast covertly and quickly, and saves gold. (Caelian does not need to "learn" everything.)
- **Carry capacity:** each point of Strength is 10 pounds of maximum carry capacity.
- **Mage Hand Tier 0 text:** "A glowing incorporeal hand with Strength 1, Dexterity 1 and a move speed of 5 lifts and moves one unattended object within range. It can be directed with a Move action." Allen's version is the base. Later versions allow multiple hands, and control as a free action around Tier 3. Dexterity stays low (10 at most) so Mage Hand Legerdemain remains potent.
- **New spell descriptor "advanced":** only classes that focus on magic (Wizard, Sorcerer) can learn it. Mage Hand Tier 4 carries it; lower versions do not.
- **Hideous Laughter:** Tier 0 gives the new `distracted` condition (one Main Action per turn instead of two; no reactions). Tier 1 lasts rank turns with a new save each turn if the creature spends a full round action. Tier 2 targets a 10-foot square. Tier 3 is a 30-foot save and gives `distracted` on a successful save. Tier 4 deals emotional damage at Quarter Mod each turn spent laughing.
- **Bonus guidelines** (see §6): weapons and armor, attributes, skills.
- **Silent Entry:** targets self; doors, windows, locks and floors within 10 feet of the target make no sound. Higher versions need a reason to exist (§5).
- **Arcane Spellcasting, Arcane Study and the spell pool merge** into one ability (§7).
- **Spontaneous casters** (Sorcerer, Bard) need no lower versions to take a higher one. A Sorcerer who took the lower versions of all their spells must end up with far fewer spells than a Wizard of their level. A Bard has about one half to three quarters of a Sorcerer's spells (§8).
- **Stumpy's spell book** becomes a healer's guide for non-combatants: Surgery, Cleanse, Restoration and Heal up to Tier 2, plus suggestions (§14).
- **Cottonballs:** both Tier 0 and Tier 1 Mockery, Illusionary Image, Vacuous Vessel, Tier 1 Ears of the City. A level 4 Bard has no Tier 2 magic; level 5 or 6 does (§9).

---

## 2. Rules checked in the repo

| Question | Finding |
|---|---|
| Carry capacity and Strength | **Not established.** `creatures_design.md` lists "Encumbrance: carry capacity from Strength has no consumer yet; deferred until Equipment lands its weight rules." Equipment stores `weight` on Currencies and items but no rule acts on it. The ruling above (10 lb per Strength point, as a maximum) is the first rule; nothing defines what happens near the maximum (encumbrance steps). |
| Ritual rules | Exist in `abilities_config.yaml`: gold per Tier 25 / 50 / 200 / 800 / 3,000 / 12,000; cast time 1 / 10 / 60 / 360 / 1,440 / 10,080 minutes. A ritual lets one creature cast a single spell once, with the normal activation time and mana. The glossary adds that the ritual circle is consumed. The "Tier no higher than the caster's" limit is new. |
| Bonus guidelines | **Not written.** The Guidance bonus type exists ("magical assistance directing a creature's actions or providing additional force"); no guideline sets how big a spell's bonus is. |
| `distracted` condition | **Does not exist.** Closest is `flustered` (−2 Circumstance penalty to rolls). Needs adding to `conditions_effect_names.yaml`. |
| Spell descriptors | A Modifier Entry has free-form `descriptors`; there is no spell-level "who may learn it" tag, so `advanced` is new. |
| Spontaneous vs prepared | Classes already differ: Wizard and Arcane Trickster use `arcane_study` (points, lower versions required); Sorcerer `count` (4 × level, no prerequisite listed); Bard `tiered_count` (per-Tier counts). |

---

## 3. Mage Hand

### 3.1 Allen version as it stands (the base the author prefers)

| Tier | Name | Range | Effect |
|---|---|---|---|
| 0 | Mage Hand | Close | Object up to 10 lb, lift and move at will; as a move action propel it up to 15 feet; spell ends if the object leaves range. |
| 1 | Deft Hand | Medium | As Mage Hand, up to 25 lb, and fine work: open an unlocked container, pour a vial, turn a key. |
| 2 | Telekinetic Hand | Medium | As Deft Hand, up to 100 lb. As a Main Action shove a creature 5 feet or knock an item from its grip (Strength save to resist). |
| 3 | Telekinesis | Long | One object up to 500 lb, or a creature failing a Strength save, up to 30 feet as a move action. |
| 4 | Greater Telekinesis | Long | Up to rank objects or creatures (2,000 lb total), 30 feet. |
| 5 | Supreme Telekinesis | Long | Up to rank objects or creatures (8,000 lb total), 60 feet; a creature failing its save is held. |

### 3.2 Ride's version (draft, for comparison)

Strength 2 / 6 / 10 / 16 / 24 / 32, ranges Close, Medium, Medium, Long, Long, Long, invisible by default, free control from Tier 2, creatures from Tier 4 (grapple check to resist), names Mage Hand, Lesser, Steady, Greater, Mighty, Grand.

### 3.3 Proposed revision (author's rulings applied; numbers are test values)

Strength is now the weight limit (10 lb per point). Dexterity stays at 10 or below at every Tier (a Tier 5 rogue's Dexterity is far higher, so Mage Hand Legerdemain keeps its edge).

| Tier | Name | Range | Hands | Strength | Dexterity | Move speed | Control | Effect |
|---|---|---|---|---|---|---|---|---|
| 0 | Mage Hand | Close | 1 | 1 (10 lb) | 1 | 5 | Move action | A glowing incorporeal hand with Strength 1, Dexterity 1 and a move speed of 5 lifts and moves one unattended object within range. It can be directed with a Move action. |
| 1 | Deft Hand | Medium | 1 | 3 (30 lb) | 2 | 10 | Move action | As Mage Hand, and the hand does fine work: open an unlocked container, pour a vial, turn a key. |
| 2 | Telekinetic Hand | Medium | 1 | 10 (100 lb) | 4 | 15 | Move action | As Deft Hand. As a Main Action the hand shoves a creature 5 feet or knocks an item from its grip; the creature makes a Strength save to resist. |
| 3 | Telekinesis | Long | 1 | 20 (200 lb) | 6 | 20 | Free action | As Telekinetic Hand; the hand can also move a creature that fails a Strength save. You direct it as a free action. |
| 4 (advanced) | Greater Telekinesis | Long | up to rank | 30 each (300 lb) | 8 | 30 | Free action | Up to rank hands, each directed as a free action. |
| 5 (advanced) | Supreme Telekinesis | Long | up to rank | 40 each (400 lb) | 10 | 40 | Free action | As Greater Telekinesis; a creature failing its save is held in place. |

Notes: weights are lower than allen's old 500 / 2,000 / 8,000 lb because 10 lb per Strength point would need Strength 50 to 800; confirm the ladder. Tier 5 is advanced too (implied by "Tier 4 and above"); confirm.

---

## 4. Hideous Laughter

### 4.1 Allen version (before this round)

| Tier | Name | Effect |
|---|---|---|
| 0 | Giggles | Close, 1 turn. Wisdom save or no reactions until the start of its next turn. |
| 1 | Hideous Laughter | Prone in gales of laughter, unable to act on its next turn (laughing_fit). |
| 2 | Uncontrollable Laughter | Up to rank creatures, as Tier 1. |
| 3 | Hysterical Laughter | Up to rank creatures laugh for the duration; each repeats the save at the end of its turn. |
| 4 | Mass Hysteria | Every enemy in a 20-foot radius, as Tier 3. |
| 5 | Endless Laughter | Every enemy within range; a fumbled save laughs until dispelled. |

### 4.2 Ride's version (draft, for comparison)

Giggle (loses its turn, keeps reactions) → Hideous Laughter → Contagious Laughter (10-foot square) → Uproar (30-foot square, success still loses the next turn) → Cruel Laughter (+ emotional damage Half Mod each turn) → Mad Laughter (all enemies in range, two saves in a row to end).

### 4.3 Proposed revision (author's rulings applied)

New condition **distracted**: the creature may take only one Main Action per turn instead of two, and cannot take reactions.

| Tier | Name | Area / target | Effect |
|---|---|---|---|
| 0 | Giggles | Close, 1 creature | Wisdom save or distracted. Duration open (§13). |
| 1 | Hideous Laughter | Medium, 1 creature | Wisdom save or laughing fit (prone, cannot act) for rank turns. A creature may spend a full round action to save again and end it. |
| 2 | Contagious Laughter | 10-foot square | Every creature in the square, as Tier 1. |
| 3 | Uproar | 30-foot square | Every creature in the square makes the save; one that succeeds is distracted. |
| 4 | Cruel Laughter | 30-foot square | As Uproar, and each creature in a laughing fit takes emotional damage (Quarter Mod) at the start of each turn it spends laughing. |
| 5 | Mad Laughter | not yet ruled | Keep ride's: every enemy within range; two saves in a row to end. Author to confirm. |

---

## 5. Silent Portal

### 5.1 Allen version (before this round)

Tier 0 Silent Portal (a door or window makes no sound) · Tier 1 Hushed Steps (touched creature's movement silent, +1 Circumstance Stealth) · Tier 2 Silent Entry (20-foot square of doors, windows, locks, floor; +2 Stealth) · Tier 3 Muffled Room (no sound leaves a 40-foot cube) · Tier 4 Silent Company (rank creatures and gear silent, +4 Stealth) · Tier 5 Soundless Hall (80-foot cube, only chosen creatures hear). Ride keeps Tier 0 only, with idea notes (building-wide doors, locks, door looks like wall, one-way passage, private portal).

### 5.2 Proposed revision

Idea for Tiers 3–5: the spell prevents sound leaving, which is a **covert-casting and covert-talking tool**. Inside the range, conversation can be heard and spells can still be cast, and nothing of it is heard outside. That makes high Tiers worth learning even for a sneaking party.

| Tier | Name | Target / area | Effect |
|---|---|---|---|
| 0 | Silent Portal | One door or window | Makes no sound when opened or closed. Does not stop other sounds such as objects falling from the door frame. |
| 1 | Hushed Steps | 1 touched creature | Its movement makes no sound; Stealth to move quietly gains a Guidance bonus per the guidelines (+2). |
| 2 | Silent Entry | Self | Doors, windows, locks and floors within 10 feet of you make no sound. The area moves with you. |
| 3 | Muffled Room | 40-foot cube | No sound made inside is heard outside. Conversation inside is heard normally and spells can still be cast inside. |
| 4 | Silent Company | 20-foot radius on you, moves with you | Rank creatures inside are silent in movement and gear; inside, conversation and casting work normally and nothing is heard outside. |
| 5 | Soundless Hall | 80-foot cube | As Muffled Room, and only creatures you choose hear anything from outside; sound-based detection and scrying cannot hear inside; ritual casting made inside is unheard. |

Open: numbers and whether Tier 1 should also use the bonus guideline's +2 Guidance.

---

## 6. Bonus guidelines (proposed; needs testing)

| Bonus to | Guideline | Tier 0 | 1 | 2 | 3 | 4 | 5 |
|---|---|---|---|---|---|---|---|
| Weapon or armor | Guidance bonus equal to the spell's Tier; Tier 0 grants +1 | +1 | +1 | +2 | +3 | +4 | +5 |
| Attribute | Guidance bonus of Tier × 2, with Tier 0 counting as 0.5 | +1 | +2 | +4 | +6 | +8 | +10 |
| Skill | Same as attribute | +1 | +2 | +4 | +6 | +8 | +10 |

The attribute row reproduces the existing Grace series (+1, +2, +4, +6, +8, +10), which is a useful check. The weapon/armor row at Tier 1 comes out +1 (same as Tier 0): confirm whether Tier 0 should be +1 and Tier 1 +1, or Tier 1 +2.

---

## 7. Arcane Trickster ability text (as players see it)

### 7.1 Exact text today

Each ability appears by name with this description on the character sheet (from `talents.yaml`):

- **Arcane Spellcasting:** "Cast arcane spells."
- **Combat Trickery:** "Your Arcane Study also covers roguish spells outside enchantment and illusion: Message, Silent Portal, Mage Hand, Sift, Grease, Obscuring Mist, Darkness, Dimensional Space and Grace."
- **Mage Hand Legerdemain:** "When you cast any Mage Hand spell the hand can be invisible. Use it to stow or retrieve an item from a container worn or carried by another creature (Sleight of Hand against the creature's Perception), or to use thieves' tools to pick locks and disarm traps at range."
- **Elven Study** (high elf): "High elves learn one Tier 0 spell of their choice: Fire Dart, Light, Message, Mage Hand or Detect Magic. It is known without spending Arcane Study points."
- **Arcane Study** has no player-facing ability text. It is defined only in the glossary: "How an Arcane Trickster or Wizard learns spells: by spending Arcane Study points on individual spell versions. A version can be learned only once every lower version of its series is learned." and "The budget for Arcane Study, set per Class from Effective Intelligence and Class Level. A version costs 1 AP at Tier 0, doubling each Tier (2, 4, 8, 16, 32)." The pool (enchantment school, illusion subschool, extras, exclusions) sits in the class data, so a player never sees it as text.

### 7.2 Proposed merged ability (replaces Arcane Spellcasting, Arcane Study and the spell pool)

**Arcane Trickster — "Arcane Study"** (level 3):

> You learn arcane spells by studying them. You have Arcane Study points equal to your Intelligence ÷ 4 + 2 × your level + 2. Studying a version of a spell costs 1, 2, 4, 8, 16 or 32 points at Tier 0 to 5, and you must already know every lower version of that spell. You may study enchantment spells, illusion spells, and these roguish spells: Message, Silent Portal, Mage Hand, Sift, Grease, Obscuring Mist, Darkness, Dimensional Space, Grace and Latchwork. You cannot study spells marked Advanced. You can also cast any spell in your spell book as a ritual if its Tier is no higher than yours.

(Combat Trickery is folded in, since its list is the pool. Mage Hand Legerdemain stays separate. Doom and Hold Person are no longer excluded by a hidden rule; they are simply not in the pool, unless "enchantment spells" would include them. That needs a decision: list exclusions in the text, or name only the allowed spells.)

**Wizard — "Arcane Study"** (level 1):

> You learn arcane spells by studying them. You have Arcane Study points equal to your Intelligence ÷ 2 + your level squared + 5. Studying a version of a spell costs 1, 2, 4, 8, 16 or 32 points at Tier 0 to 5, and you must already know every lower version of that spell. You may study any arcane spell, including Advanced spells. You can also cast any spell in your spell book as a ritual if its Tier is no higher than yours.

Sorcerer and Bard keep their own ability (§8).

---

## 8. Spontaneous and prepared casters

- **Prepared (Wizard, Arcane Trickster):** buy versions with points; every lower version required.
- **Spontaneous (Sorcerer, Bard):** pick versions directly; no lower version required. That is their advantage. If a Sorcerer took all the lower versions of every spell, they would end up with far fewer spells than a Wizard of the same level.

Current numbers in the data: Sorcerer picks `4 × level` spells (no Tier limit listed). Bard's table:

| Level | Sorcerer (4 × L) | Bard (Tier 0 / 1 / 2 known) | Bard ÷ Sorcerer |
|---|---|---|---|
| 1 | 4 | 4 / 2 / 0 = 6 | 150% |
| 2 | 8 | 5 / 3 / 0 = 8 | 100% |
| 3 | 12 | 6 / 4 / 0 = 10 | 83% |
| 4 | 16 | 6 / 5 / 0 = 11 | 69% |
| 5 | 20 | 6 / 6 / 0 = 12 | 60% |
| 6 | 24 | 6 / 6 / 2 = 14 | 58% |

Bard fits the one-half to three-quarters target only at levels 4–6; at levels 1–3 it exceeds a Sorcerer. Also, the Sorcerer's 4 × level is probably too generous: at level 4 it is 16 versions, while a level 4 Wizard with Intelligence 16 has 29 points (about two full Tier 0–3 series). If the Sorcerer takes lower versions it would have four series. The Sorcerer's count needs lowering, and the Bard follows from it. Number needed from the author (§13).

---

## 9. Cottonballs (Bard 4)

Production list, mapped to the current catalog, with the rulings:

| Spell | Tier | Source | Status |
|---|---|---|---|
| Vicious Mockery | 0 | Mockery series | ruled: keep; series to write |
| Biting Words | 1 | Mockery series | ruled: keep; series to write |
| Illusionary Image (Lesser Illusion) | 1 | Illusion series | ruled: keep |
| Vacuous Vessel | **2** in the catalog (Standard Dimensional Bag) | Dimensional Space series | **Conflict:** level 4 bards have no Tier 2. See §13. |
| Ears of the City | 1 | Ears of the City series | ruled: keep; series to write |
| Others (Detect Magic, Friends, Illusionary Sound, Sift, Timely Inspiration) | 0–1 | various | "not certain"; proposal below |

Proposed list within today's limit (6 Tier 0, 5 Tier 1; no Tier 2; spontaneous, so no lower versions needed):

- **Tier 0 (6):** Vicious Mockery, Detect Magic, Search (Sift), Faint Illusion (sound), Charm Tier 0 (Friends), Faint Dimensional Painting.
- **Tier 1 (5):** Biting Words, Lesser Illusion (image), Ears of the City, Timely Inspiration, Lesser Dimensional Painting (stand-in for Vacuous Vessel until Tier 2).

The new bard rules will probably change the counts. Bards reach Tier 2 at level 5 or 6.

---

## 10. Caelian di Soliastres (NPC doppelganger, borrowed Wizard 4)

**How he casts.** Anything in his spell book of Tier 3 or lower he can cast as a ritual (gold 25 / 50 / 200 / 800; 1 / 10 / 60 / 360 minutes at Tier 0–3). Spells he has learned through the class can be cast without a ritual: cheaper (no gold), faster, and covert. So the spell book is wide and the class list is small.

**Class-learned list (31 AP):**

| Series | Tiers | AP |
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
| **Total** | | **31** |

**Spell book (ritual-only spells): divination first, a good dose of enchantment, the occasional offensive spell.**

- **Divination:** Scry (0–3), Surface Thoughts (his racial ability as a spell; to be drafted), Locate, Lore, Omen (to be drafted), Detect Magic Tier 3, Search Tier 2–3, Ears of the City Tier 2–3.
- **Enchantment:** Charm Tier 3, Command, Confusion, Fear, Distract, Beguiling Gift, Hideous Laughter 1–3, Phantasm 2–3, Doom.
- **Illusion and utility:** Disguise 2–3, Illusion 0–3, Dimensional Space 0–3, Darkness, Light, Silent Portal 0–3, Mage Hand 0–3.
- **Offensive:** Fire 1–3, Dazzle 1–2, Grease (once it has a Tier 0).

Caelian's actual data uses old names (Hasty Search, Visual Illusion, Trivial/Lesser/Standard Charm, Lesser Disguise, Fire Dart); they map onto the series above.

---

## 11. Other proposals (unchanged from last round)

**Bard series to write** (all proposals): Mockery, Ears of the City, Inspiration, Lull, Daze, Echo, Muffle, Rally, Glamour, Dissonance, Benediction, Grasp (Tier 0–5), Whisper. Bard counts follow §8.

**Tier 0 options for the Arcane Trickster and Wizard:** Daze (Wisdom save or loses its Move Action), Lull (cannot take aggressive actions until its next turn), Jeer (−1 Circumstance on its next attack), Hurl (small thrown object, Combat Save, Quarter Mod damage), Script, Sigil, Slick (Tier 0 Grease), Wisp (Tier 0 Obscuring Mist), Muffle. Already drafted at Tier 0: Dazzle, Clatter, Latchwork, Giggles, Silent Portal, Message, Mage Hand, Light, Detect Magic, Fire Dart, Calm Draw, Faint Illusion.

---

## 12. Notes for the implementing branches (no code written here)

1. **Carry capacity:** maximum carry = 10 lb × Strength. No encumbrance steps exist; do not add penalties until the author defines them.
2. **`distracted` condition:** one Main Action per turn; no reactions. Add to `conditions_effect_names.yaml` and the glossary.
3. **`advanced` descriptor:** new tag on a spell version; classes Wizard and Sorcerer may learn it, others may not. The Arcane Trickster pool must exclude it. Mage Hand Tiers 4–5 carry it.
4. **Mage Hand:** summoned hand has its own Strength, Dexterity and move speed; multiple hands from Tier 4; free-action control from Tier 3. Mage Hand Legerdemain's Sleight of Hand and thieves' tools rolls use the spell check (open).
5. **Merged Arcane Study ability:** remove `arcane_spellcasting` and `combat_trickery` from the Arcane Trickster progression, add one ability with §7.2's text; Wizard gets §7.2's Wizard text. Update `creatures_tests.md` lines that list `arcane_spellcasting` and `combat_trickery`.
6. **Sorcerer and Bard counts:** pending the author's numbers (§13). Spontaneous classes ignore the lower-version rule.
7. **Rituals:** caster Tier limit and spell book are new; the gold and time costs already exist.
8. **Bonus guidelines (§6):** write into `abilities_design.md` once approved, and review existing Guidance spells (Grace, Might, Magic Weapon, Magic Vestments, Ward) against them.

---

## 13. Questions

1. **Mage Hand ladder (§3.3):** are the Strength values 1 / 3 / 10 / 20 / 30 / 40 and Dexterity 1 / 2 / 4 / 6 / 8 / 10 acceptable as test values? Is Tier 5 also advanced?
2. **Giggles duration:** one turn, or rank turns? (Older rule: Tier 0 durations are rank rounds.)
3. **Hideous Laughter Tier 5:** keep ride's Mad Laughter?
4. **Weapon and armor bonus:** Tier 0 +1 and Tier 1 +1, or Tier 1 +2?
5. **Arcane Study text:** fold Combat Trickery into it (as proposed), and list the excluded spells (Doom, Hold Person) by name or name only the allowed ones?
6. **Rituals:** does the spell-book ritual rule apply to every class with a spell book (Wizard, Arcane Trickster) or only to Caelian-style casters?
7. **Sorcerer count:** what number of spells should a level 4 Sorcerer have, so a Bard comes to one half to three quarters of it? (Today 16 against Bard 11.)
8. **Vacuous Vessel:** Tier 2 in the catalog, but a level 4 Bard has no Tier 2. Should Cottonballs take Lesser Dimensional Painting (Tier 1) for now, or does Vacuous Vessel get a Tier 1 version?
9. **Silent Portal Tiers 3–5 (§5.2):** does "covert talking and covert casting" make them worth learning, or do you want something else?
10. **Mage Hand Legerdemain:** which roll does the hand use, and can an invisible hand carry only what its Strength allows?

---

## 14. Stumpy's spell book: "Apprentice Guide to Healing"

Replaces the "Book of Surgery" ritual book (today: Trivial, Lesser and Standard Surgery) that Stumpy and Thora carry in `data/equipment_data.yaml` and `equipment_data.example.yaml`. It is a ritual book (`item: Ritual book`, `inscribed_spells`), so each spell is cast as a ritual: gold per cast 25 / 50 / 200 and 1 / 10 / 60 minutes at Tier 0 / 1 / 2. It is built for a non-combatant: everything is out-of-combat care.

**Requested (Tier 0–2 of each, 12 versions):**

| Series | Tier 0 | Tier 1 | Tier 2 |
|---|---|---|---|
| Surgery | Trivial Surgery | Lesser Surgery | Standard Surgery |
| Cleanse | Trivial Cleanse | Lesser Cleanse | Standard Cleanse |
| Restoration | Trivial Restoration | Lesser Restoration | Standard Restoration |
| Heal | Trivial Heal | Lesser Heal | Standard Heal |

(Tier names shown are the words used today; each series has its own names in `spells.yaml`.) What each does at these Tiers: Surgery sets up a surgeon's table that eases bleeding, then helpless or willing patients lose temporary hit points and take moderate damage in exchange for major damage healed; Cleanse reduces sickness and poison potency per success; Restoration restores minor and moderate ability damage (not major below Superior); Heal restores hit points.

**Suggested additions for a novice healer (existing in the catalog):**

| Spell | Tiers | Why |
|---|---|---|
| Resistance | 0–2 | A bonus to saves against afflictions before treating a plague or poison; avoids needing the patient to roll badly first. |
| Protection from Poison | 2 | Only one Tier exists; protects a patient or the healer while treating poisoned creatures. |
| Light | 0–2 | Light for night surgery and for treating wounds in a dark camp. |
| Detect Magic | 0–1 | Tell a curse or magical affliction from an ordinary sickness before choosing a cure. |

**Suggested new spells (proposals, not drafted):**

| Spell | Tiers | Idea |
|---|---|---|
| Diagnose (augury) | 0–2 | Learn a touched creature's wounds, afflictions, poisons and ability damage by Tier (T0: whether it is hurt or sick; T1: which afflictions; T2: potency and cause). |
| Purify (pneumancy) | 0–2 | Cleanse food, water or a wound dressing of sickness and poison (T0: a meal; T1: a day's water for the party; T2: a barrel). |
| Stabilize (pneumancy) | 0–2 | A dying or bleeding creature stops getting worse; the out-of-combat counterpart to Healing Word, which is a combat reaction and stays out. |
| Soothe (enchantment) | 0–2 | Calms a frightened, shaken or panicked patient so it can be treated; a healer's version of Rally. |

Left out on purpose: Healing Word (combat reaction), Harm, Ward, Divine Favor, Spiritual Weapon and Shield, Sacred Flame (all combat).

Cost note: casting the full requested set once at Tier 2 costs 4 × 200 = 800 gold and 4 hours of rituals; the book makes healing slow and expensive compared with learning the spells through the class, which is Stumpy's real healing path.

**Notes for implementing branches:** rename the book item in `data/equipment_data.yaml` and the example file; inscribe the requested spells in the spell's lowercase ids (`trivial_cleanse`, etc., as the data names them); the suggested additions wait for approval and, for the new ones, drafts.

**Questions:**
11. Should Stumpy's own Cleric picks keep any of Surgery, Cleanse, Restoration and Heal at class level, or is the book now his only access to Surgery, Cleanse and Restoration?
12. Which suggested additions do you want in the book, and should I draft Diagnose, Purify, Stabilize and Soothe as full Tier 0–5 series?
