# Spell Priority — Next Session (everything in one file)

Branch `claude/wizardly-allen-y2tj56`. Ride's trackers are copied beside this file: [spell_rework_context.md](spell_rework_context.md), [spell_rework_handoff.md](spell_rework_handoff.md), [spell_rework_other_threads.md](spell_rework_other_threads.md), [spell_review/](spell_review/). Nothing here is approved until the author says so.

Contents: A YAML definitions (end of file) · 1 Rulings recorded this round · 2 Rules checked in the repo · 3 Mage Hand · 4 Hideous Laughter · 5 Silent Portal · 6 Bonus guidelines · 7 Arcane Trickster ability text (as players see it) · 8 Spontaneous and prepared casters · 9 Cottonballs · 10 Caelian · 11 Other proposals · 12 Notes for the implementing branches · 13 Questions · 14 Stumpy's spell book

---

## 1. Rulings recorded this round (the author's words, tidied)

- **Rituals:** any spell in a caster's spell book can be cast as a ritual if the spell's Tier is no higher than the caster's Tier. A ritual is slower and costs gold; learning the spell through the class is cheaper and faster, easier to cast covertly and quickly, and saves gold. (Caelian does not need to "learn" everything.)
- **Carry capacity:** each point of Strength is 10 pounds of maximum carry capacity.
- **Mage Hand Tier 0 text:** "A glowing incorporeal hand with Strength 1, Dexterity 1 and a move speed of 5 lifts and moves one unattended object within range. It can be directed with a Move action." Allen's version is the base. Later versions allow multiple hands, and control as a free action around Tier 3. Dexterity stays low (10 at most) so Mage Hand Legerdemain remains potent.
- **New spell descriptor "advanced":** only classes that focus on magic (Wizard, Sorcerer) can learn it. Mage Hand Tier 4 carries it; lower versions do not.
- **Hideous Laughter:** Tier 0 gives the new `distracted` condition (one Main Action per turn instead of two; no reactions). Tier 1 lasts rank turns with a new save each turn if the creature spends a full round action. Tier 2 targets a 10-foot square. Tier 3 is a 30-foot save and gives `distracted` on a successful save. Tier 4 deals emotional damage at Quarter Mod each turn spent laughing.
- **Bonus guidelines** (see §6): weapons and armor, attributes, skills.
- **Silent Entry:** targets self; doors, windows, locks and floors within 10 feet of the target make no sound. Higher versions need a reason to exist (§5).
- **Arcane Spellcasting, Arcane Study and the spell pool merge** into one ability (§7). No spell is excluded individually.
- **Spontaneous casters** (Sorcerer, Bard) need no lower versions to take a higher one. A Sorcerer who took the lower versions of all their spells must end up with far fewer spells than a Wizard of their level. A Bard has about one half to three quarters of a Sorcerer's spells (§8).
- **Stumpy's spell book** becomes the "Apprentice Guide to Healing" for non-combatants: Surgery, Cleanse, Restoration and Heal up to Tier 2 (§14). Diagnose and Purify join it if approved. Stabilize is obsolete (merged into Heal); Soothe is dropped.
- **Round 3 answers:** Mage Hand Dexterity may rise to 20 at Tier 5, and Tier 5 is advanced. Giggles lasts 1 turn; Hideous Laughter Tier 1 lasts rank turns. Tier 5 spells are out of scope this session. Weapon bonus at Tier 1 is +1 (the Tiers differ by duration). Spells are never excluded individually: list the exceptions to the enchantment and illusion rule and say advanced spells cannot be learned. Lesser Dimensional Painting stands in for Vacuous Vessel.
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

Strength is the weight limit (10 lb per point). Dexterity rises to 20 at Tier 5, which a rogue of that Tier should exceed with items, so Mage Hand Legerdemain keeps its edge. Approved by the author: this ladder, and Tier 5 is advanced.

| Tier | Name | Range | Hands | Strength | Dexterity | Move speed | Control | Effect |
|---|---|---|---|---|---|---|---|---|
| 0 | Mage Hand | Close | 1 | 1 (10 lb) | 1 | 5 | Move action | A glowing incorporeal hand with Strength 1, Dexterity 1 and a move speed of 5 lifts and moves one unattended object within range. It can be directed with a Move action. |
| 1 | Deft Hand | Medium | 1 | 3 (30 lb) | 3 | 10 | Move action | As Mage Hand, and the hand does fine work: open an unlocked container, pour a vial, turn a key. |
| 2 | Telekinetic Hand | Medium | 1 | 10 (100 lb) | 6 | 15 | Move action | As Deft Hand. As a Main Action the hand shoves a creature 5 feet or knocks an item from its grip; the creature makes a Strength save to resist. |
| 3 | Telekinesis | Long | 1 | 20 (200 lb) | 10 | 20 | Free action | As Telekinetic Hand; the hand can also move a creature that fails a Strength save. You direct it as a free action. |
| 4 (advanced) | Greater Telekinesis | Long | up to rank | 30 each (300 lb) | 15 | 30 | Free action | Up to rank hands, each directed as a free action. |
| 5 (advanced) | Supreme Telekinesis | Long | up to rank | 40 each (400 lb) | 20 | 40 | Free action | As Greater Telekinesis; a creature failing its save is held in place. |

Weights are lower than allen's old 500 / 2,000 / 8,000 lb because 10 lb per Strength point would need Strength 50 to 800. Full YAML in Appendix A.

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
| 0 | Giggles | Close, 1 creature | Wisdom save or distracted for 1 turn. |
| 1 | Hideous Laughter | Medium, 1 creature | Wisdom save or laughing fit (prone, cannot act) for rank turns. A creature may spend a full round action to save again and end it. |
| 2 | Contagious Laughter | 10-foot square | Every creature in the square, as Tier 1. |
| 3 | Uproar | 30-foot square | Every creature in the square makes the save; one that succeeds is distracted. |
| 4 | Cruel Laughter | 30-foot square | As Uproar, and each creature in a laughing fit takes emotional damage (Quarter Mod) at the start of each turn it spends laughing. |
| 5 | Mad Laughter | placeholder | Ride's text kept as a placeholder; the author will not review Tier 5 this session. |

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

The attribute row reproduces the existing Grace series (+1, +2, +4, +6, +8, +10). The weapon and armor bonus is +1 at both Tier 0 and Tier 1 (author-confirmed), so the Tiers must differ a lot in duration. Proposed duration ladder (as Resistance already uses): Tier 0 for 1 minute, Tier 1 rank minutes, Tier 2 rank × 10 minutes, Tier 3 rank hours, Tier 4 1 day, Tier 5 rank days. For Tier 0 and Tier 1 weapon spells the gap is therefore rank minutes against 1 minute.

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

> You learn arcane spells by studying them. You have Arcane Study points equal to your Intelligence ÷ 4 + 2 × your level + 2. Studying a version of a spell costs 1, 2, 4, 8, 16 or 32 points at Tier 0 to 5, and you must already know every lower version of that spell. You may study enchantment spells and illusion spells, and also these spells: Message, Silent Portal, Mage Hand, Sift, Grease, Obscuring Mist, Darkness, Dimensional Space, Grace and Latchwork. You cannot study Advanced spells. You can also cast any spell in your spell book as a ritual if its Tier is no higher than yours.

(Combat Trickery is folded in. Rule recorded: no spell is ever excluded individually; the text names only the exceptions added to the enchantment and illusion spells. **Consequence:** Doom and Hold Person are enchantment spells, so an Arcane Trickster could now study them. The author did not want them for the trickster before. Remove the exclusion from the class data, or accept them.)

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

Bard fits the one-half to three-quarters target only at levels 4–6; at levels 1–3 it exceeds a Sorcerer.

**Recommendation (the author is unsure of the number):** keep the Sorcerer at 4 × level for now, provided the Sorcerer is limited to the same Tier access as the Wizard. At level 4 a Wizard with Intelligence 16 has 29 points; Tier 0–1 of one series costs 3, so about 9 series. A Sorcerer with 16 versions who also took every lower version would have 8 series (Tier 0–1), slightly fewer than the Wizard, as required. The Bard then sits at 69% at level 4, inside the target. Levels 1–3 of the Bard table are too generous and should drop toward 50–75% of 4 × level (about 2–3 spells at level 1, 4–6 at level 2, 6–9 at level 3). Needs tier-access-by-level numbers.

---

## 9. Cottonballs (Bard 4)

Production list, mapped to the current catalog, with the rulings:

| Spell | Tier | Source | Status |
|---|---|---|---|
| Vicious Mockery | 0 | Mockery series | ruled: keep; series to write |
| Biting Words | 1 | Mockery series | ruled: keep; series to write |
| Illusionary Image (Lesser Illusion) | 1 | Illusion series | ruled: keep |
| Vacuous Vessel | **2** in the catalog (Standard Dimensional Bag) | Dimensional Space series | Tier 2 is too high for a level 4 bard; Lesser Dimensional Painting (Tier 1) stands in (author-confirmed). |
| Ears of the City | 1 | Ears of the City series | ruled: keep; series to write |
| Others (Detect Magic, Friends, Illusionary Sound, Sift, Timely Inspiration) | 0–1 | various | "not certain"; proposal below |

Proposed list within today's limit (6 Tier 0, 5 Tier 1; no Tier 2; spontaneous, so no lower versions needed):

- **Tier 0 (6):** Vicious Mockery, Detect Magic, Search (Sift), Faint Illusion (sound), Charm Tier 0 (Friends), Faint Dimensional Painting.
- **Tier 1 (5):** Biting Words, Lesser Illusion (image), Ears of the City, Timely Inspiration, Lesser Dimensional Painting (stand-in for Vacuous Vessel until Tier 2).

The author confirmed the stand-in. The new bard rules will probably change the counts. Bards reach Tier 2 at level 5 or 6.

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

1. **Doom and Hold Person:** with no individual exclusions they become studyable by an Arcane Trickster. Accept, or reclassify them?
2. **Sorcerer and Bard counts:** do you want the recommendation in §8 (keep Sorcerer at 4 × level, trim Bard levels 1–3)? It needs the Tier each level may cast.
3. **Mage Hand Legerdemain:** which roll does the invisible hand use, and is it limited by the hand's Strength?
4. **Silent Portal Tiers 3–5:** do "covert talking and casting" justify them, as drafted?
5. **Diagnose and Purify (Appendix A):** approve, edit, or reject? Does Purify belong to the Healing domain?
6. **Mockery and Ears of the City (Appendix A):** Tiers 2–5 are my guesses beyond your Tier 0–1 rulings. Approve, or trim to Tier 0–2 for now?
7. **`advanced` and `distracted`:** are the schema names acceptable (`advanced: true` on a version; condition `distracted`)?

---

## 14. Stumpy's spell book: "Apprentice Guide to Healing"

Replaces the "Book of Surgery" ritual book (today: Trivial, Lesser and Standard Surgery) that Stumpy and Thora carry in `data/equipment_data.yaml` and `equipment_data.example.yaml`. It is a ritual book (`item: Ritual book`, `inscribed_spells`): each spell is cast once as a ritual, gold per cast 25 / 50 / 200 and 1 / 10 / 60 minutes at Tier 0 / 1 / 2. It is for a non-combatant. Having a domain grants no spells, so Stumpy never had Surgery, Cleanse or Restoration through his class; the book is his only access to them. Heal is a class pick of his; the book's copy is the ritual form.

**Contents (Tier 0–2 of each, 12 versions):**

| Series | Tier 0 | Tier 1 | Tier 2 |
|---|---|---|---|
| Surgery | Trivial Surgery | Lesser Surgery | Standard Surgery |
| Cleanse | Trivial Cleanse | Lesser Cleanse | Standard Cleanse |
| Restoration | Trivial Restoration | Lesser Restoration | Standard Restoration |
| Heal | Trivial Heal | Lesser Heal | Standard Heal |

**Added when approved:** Diagnose and Purify, Tier 0–2 (Appendix A).

**Considered and left out:** Stabilize (obsolete, merged into Heal), Soothe (not approved), and every combat spell. Other catalog spells that suit a novice healer but are not in the book unless you say so: Resistance (0–2), Protection from Poison (2), Light (0–2), Detect Magic (0–1).

**Cost note:** casting the whole set once at Tier 2 costs 4 × 200 = 800 gold and 4 hours of rituals, so the book is slow and expensive beside spells learned through a class.

**For implementing branches:** rename the book item in `data/equipment_data.yaml` and the example file; the book's `inscribed_spells` stay the lowercase ids already used (e.g. `trivial_cleanse`); Diagnose and Purify are added only after approval.

---

## Appendix A. Full YAML definitions of every spell under review

Also in [spell_review/spells_proposed_next_session.yaml](spell_review/spells_proposed_next_session.yaml). Format is the one used in `docs/common/abilities/spells.yaml`. `{hand_strength}`-style tokens are Effect Hash substitutions. New schema items: `advanced: true` and the `distracted` condition at the end.

```yaml
# Spells proposed for the next session (docs only; NOT loaded by the server).
# Branch claude/wizardly-allen-y2tj56. Every entry is a draft until the author
# approves it. New schema items marked NEW:
#   advanced: true   (NEW, variant field) only classes that focus on magic
#                    (Wizard, Sorcerer) may learn this version.
#   distracted       (NEW condition) one Main Action per turn instead of two;
#                    no reactions. Definition at the end of this file.
# Durations follow the bonus guideline ladder: Tier 0 short (turns), Tier 1
# minutes, Tier 2 tens of minutes, Tier 3 hours, Tier 4-5 a day or more.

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
  # Strength is the weight limit: 10 lb per point. Dexterity stays well under
  # a rogue's of the same Tier so Mage Hand Legerdemain remains potent.
  effect_hash:
    hands: [1, 1, 1, 1, rank, rank]
    hand_strength: [1, 3, 10, 20, 30, 40]
    hand_dexterity: [1, 3, 6, 10, 15, 20]
    hand_speed: [5, 10, 15, 20, 30, 40]
  variant_overrides:
    - description: "A glowing incorporeal hand with Strength {hand_strength}, Dexterity {hand_dexterity} and a move speed of {hand_speed} lifts and moves one unattended object within range. It can be directed with a Move action."
    - range: Medium
      description: "A glowing incorporeal hand with Strength {hand_strength}, Dexterity {hand_dexterity} and a move speed of {hand_speed} lifts and moves one unattended object within range, and does fine work: open an unlocked container, pour a vial, turn a key. It can be directed with a Move action."
    - range: Medium
      save:
        - attribute: str
          fail: "0"
          success: "0"
      description: "A glowing incorporeal hand with Strength {hand_strength}, Dexterity {hand_dexterity} and a move speed of {hand_speed} lifts and moves one unattended object within range, and does fine work. It can be directed with a Move action. As a Main Action it shoves a creature 5 feet or knocks an item from its grip; the creature makes a Strength save to resist."
    - range: Long
      target: "1"
      save:
        - attribute: str
          fail: "0"
          success: "0"
      description: "A glowing incorporeal hand with Strength {hand_strength}, Dexterity {hand_dexterity} and a move speed of {hand_speed} lifts and moves one object, or a creature that fails a Strength save, within range. It does fine work and shoves as Telekinetic Hand. You direct it as a free action."
    - range: Long
      target: rank
      advanced: true
      save:
        - attribute: str
          fail: "0"
          success: "0"
      description: "Up to rank glowing incorporeal hands, each with Strength {hand_strength}, Dexterity {hand_dexterity} and a move speed of {hand_speed}, lift and move objects or creatures within range; a creature makes a Strength save to resist. You direct each hand as a free action."
    - range: Long
      target: rank
      advanced: true
      save:
        - attribute: str
          fail: "0"
          success: "0"
      description: "As Greater Telekinesis, with Strength {hand_strength}, Dexterity {hand_dexterity} and a move speed of {hand_speed} for each hand. A creature that fails its Strength save is held in place."
  description: "A glowing incorporeal hand that lifts and moves things at a distance."

Hideous Laughter:
  type: spell
  tier: [0, 1, 2, 3, 4, 5]
  name: [Giggles, Hideous Laughter, Contagious Laughter, Uproar, Cruel Laughter, Mad Laughter]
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
    # Tier 5: placeholder from the ride branch; not reviewed this round.
    - target: all
      save:
        - attribute: wis
          fail: laughing_fit
          success: distracted
      damage_type: emotional
      damage_mod: half
      description: "As Cruel Laughter against every enemy within range, and a creature must succeed on two saves in a row to end its laughing fit."
  description: "Laughter that leaves its targets helpless."

Silent Portal:
  type: spell
  tier: [0, 1, 2, 3, 4, 5]
  name: [Silent Portal, Hushed Steps, Silent Entry, Muffled Room, Silent Company, Soundless Hall]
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
    - range: Self
      target: rank
      area:
        shape: circle
        size: 4
        anchor: caster
      duration: rank hours
      modifiers:
        - { target: stealth, type: Guidance, descriptors: [moving_quietly], add: 8 }
      description: "Up to rank creatures inside a 20-foot radius around you make no sound moving, and their gear makes none either; each gains a +8 Guidance bonus to Stealth checks to move quietly. Conversation inside is heard normally, spells can still be cast inside, and nothing is heard outside. The area moves with you."
    - range: Long
      target: null
      area:
        shape: square
        size: 16
        anchor: point
      duration: 1 day
      description: "As Muffled Room in an 80-foot cube, and only creatures you choose hear anything from outside. Sound-based detection and scrying cannot hear inside, and a ritual cast inside is not heard."
  description: "Keep a break-in quiet: silent doors, then silent steps, and covert talk and casting."

Diagnose:
  type: spell
  tier: [0, 1, 2, 3, 4, 5]
  prefix: [Trivial, Lesser, Standard, Improved, Advanced, Superior]
  school: augury
  range: Touch
  target: "1"
  duration: instant
  skills: [healing]
  variant_overrides:
    - description: "Learn whether the touched creature is wounded, sick, poisoned or cursed."
    - description: "Learn which of its wounds are minor, moderate or major, and which afflictions (sickness, poison, disease or curse) it carries."
    - description: "Learn the potency and source of each affliction, any ability damage it has, and whether its wounds would kill it untreated."
    - { range: Close, target: rank, description: "As Standard Diagnose, on up to rank creatures within range, and learn the cheapest Tier of spell that would cure each affliction." }
    - { range: Medium, target: all, description: "As Improved Diagnose on every creature within range, and learn the Tier and nature of any magical affliction's caster." }
    - { range: Long, target: all, description: "As Advanced Diagnose, and learn the exact cause of every affliction and whether any cure exists." }
  description: "Read what ails a creature."

Purify:
  type: spell
  tier: [0, 1, 2, 3, 4, 5]
  prefix: [Trivial, Lesser, Standard, Improved, Advanced, Superior]
  school: pneumancy
  domains: [Healing]
  polarity: positive
  range: Touch
  target: object
  duration: instant
  skills: [healing, nature]
  variant_overrides:
    - description: "Remove sickness and poison from one meal or a gallon of water you touch."
    - description: "Remove sickness and poison from a day's food and water for rank people."
    - { range: Close, area: { shape: square, size: 2, anchor: point }, description: "Remove sickness, poison and disease from all food, drink and bandages in a 10-foot square, or from a cask or small pool." }
    - { range: Close, area: { shape: square, size: 4, anchor: point }, description: "As Standard Purify in a 20-foot square, and from stores of grain or a well." }
    - { range: Medium, area: { shape: square, size: 8, anchor: point }, duration: "rank days", description: "As Improved Purify in a 40-foot square, and the water or food stays pure for the duration." }
    - { range: Long, area: { shape: square, size: 16, anchor: point }, duration: "rank days", description: "As Advanced Purify in an 80-foot square, and curses on consumables in the area are lifted." }
  description: "Cleanse food, drink and dressings of sickness and poison."

Mockery:
  type: spell
  tier: [0, 1, 2, 3, 4, 5]
  name: [Vicious Mockery, Biting Words, Cutting Words, Scathing Tirade, Crushing Insult, Ruinous Mockery]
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
    - range: Medium
      target: null
      area: { shape: square, size: 4, anchor: point }
      damage_mod: half
      save:
        - attribute: wis
          fail: flustered
          success: "halved"
      description: "Every creature in a 20-foot square within range takes emotional damage, halved on a successful save, and is flustered on a failed one."
    - range: Long
      target: null
      area: { shape: square, size: 6, anchor: point }
      damage_mod: half
      save:
        - attribute: wis
          fail: shaken
          success: "halved"
      description: "Every enemy in a 30-foot square within range takes emotional damage, halved on a successful save, and is shaken on a failed one."
    - range: Long
      target: all
      damage_mod: half
      save:
        - attribute: wis
          fail: frightened
          success: "halved"
      description: "Every enemy within range takes emotional damage, halved on a successful save, and is frightened on a failed one."
  description: "Words that wound."

Ears of the City:
  type: spell
  tier: [0, 1, 2, 3, 4, 5]
  name: [Open Ear, Ears of the City, Eyes of the Street, Whispering Quarter, Heard by All, The City Speaks]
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
    - description: "As Ears of the City across a quarter or district of a town, maximum a quarter mile."
    - description: "As Ears of the City across a whole town, and learn names and secrets spoken in the last day."
    - description: "As Ears of the City across a city; ask one question and the city's gossip answers it."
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
