# Spell Priority — Next Session (everything in one file)

Branch `claude/wizardly-allen-y2tj56`. Ride's trackers are copied beside this file: [spell_rework_context.md](spell_rework_context.md), [spell_rework_handoff.md](spell_rework_handoff.md), [spell_rework_other_threads.md](spell_rework_other_threads.md), [spell_review/](spell_review/). Nothing here is approved; all of it is a proposal for the author.

Contents: 1 Scope · 2 Mage Hand, Hideous Laughter, Silent Portal (both versions) · 3 What an Arcane Trickster is granted · 4 Cottonballs · 5 Bard proposals · 6 Caelian · 7 Arcane Trickster and Wizard Tier 0 proposals · 8 Questions

---

## 1. Scope

| Character | Class | Casting | Status |
|---|---|---|---|
| Stumpy | Cleric | picks 8 series | Done on this branch ([../review/cleric_spells_review.md](../review/cleric_spells_review.md)). |
| Lysander | Arcane Trickster 4 | prepared, buys with Arcane Study points (AP) | 12 AP pool drafted ([../review/arcane_trickster_spells_review.md](../review/arcane_trickster_spells_review.md)). |
| Cottonballs | Bard 4 | **spontaneous**, spells known | Picks mapped in §4; bard rules still being decided. |
| Caelian di Soliastres | NPC doppelganger, borrowed Wizard persona | prepared, AP | Guess in §6. |

Casting model: bards are **spontaneous** (a fixed number of spells known per Tier, from `spell_selection` in `creatures_advancement.yaml`; Bard 4 is 6 Tier 0, 5 Tier 1, 0 Tier 2). Arcane Tricksters and Wizards are **prepared** and buy versions with AP, each needing every lower version of its series.

Production data is the current source for Cottonballs (production = ride's `data/`).

---

## 2. Duplicated drafts, both versions in full

Allen = this branch. Ride = `claude/wizardly-ride-tbxz4c` (drafts in `spell_review/spells_not_approved.yaml`).

### 2.1 Mage Hand

**Allen** — school transmutation · Range Close at Tier 0, then as listed · Duration rank turns · Maintain (channel) · skills arcana

| Tier | Name | Range | Effect |
|---|---|---|---|
| 0 | Mage Hand | Close | Point at an object of up to 10 lb and lift and move it at will from a distance. As a move action, propel it up to 15 feet in any direction; the spell ends if the distance between you and the object exceeds the spell's range. |
| 1 | Deft Hand | Medium | As Mage Hand, for an object of up to 25 lb, and the hand can do fine work: open an unlocked container, pour a vial, turn a key. |
| 2 | Telekinetic Hand | Medium | As Deft Hand, for an object of up to 100 lb. As a Main Action the hand can shove a creature 5 feet or knock an item from its grip; the creature makes a Strength save to resist. |
| 3 | Telekinesis | Long | One object of up to 500 lb, or a creature that fails a Strength save, moved up to 30 feet as a move action. |
| 4 | Greater Telekinesis | Long | Up to rank objects or creatures (2,000 lb total) moved up to 30 feet as a move action. A creature makes a Strength save to resist. |
| 5 | Supreme Telekinesis | Long | Up to rank objects or creatures (8,000 lb total) moved up to 60 feet as a move action; a creature failing a Strength save is held in place. |

**Ride** (draft) — school transmutation · target object · duration rank turns · "The spell ends if the object goes beyond range." · no tier names, tier adjective prefixes (Lesser, Steady, Greater, Mighty, Grand)

| Tier | Name | Range | Effect |
|---|---|---|---|
| 0 | Mage Hand | Close | An invisible hand with Strength 2 lifts and moves one unattended object within range; moving it up to 15 feet takes a Move Action. |
| 1 | Lesser Mage Hand | Medium | Strength 6; same text. |
| 2 | Steady Mage Hand | Medium | Strength 10; lifts and moves one unattended object within range up to 15 feet each turn, without an action. |
| 3 | Greater Mage Hand | Long | Strength 16; up to 30 feet each turn, without an action. |
| 4 | Mighty Mage Hand | Long | Strength 24; one object or creature within range up to 30 feet each turn, without an action; a creature resists with a grapple check. |
| 5 | Grand Mage Hand | Long | Strength 32; up to 60 feet each turn, without an action; a creature resists with a grapple check. |

Note: no strength value for Mage Hand exists on any branch or in the rules repo; ride's Strength scale 2/6/10/16/24/32 is its own proposal.

**Third option (merge)** — allen's names and Tier 1 fine work, ride's Strength scale and free control:

| Tier | Name | Range | Effect |
|---|---|---|---|
| 0 | Mage Hand | Close | Hand of Strength 2 lifts and moves one unattended object; moving it up to 15 feet takes a Move Action. |
| 1 | Deft Hand | Medium | Strength 6; does fine work: open an unlocked container, pour a vial, turn a key. |
| 2 | Telekinetic Hand | Medium | Strength 10; moves up to 15 feet each turn with no action. As a Main Action it shoves a creature 5 feet or knocks an item from its grip (Strength save). |
| 3 | Telekinesis | Long | Strength 16; one object, or a creature failing a Strength save, up to 30 feet each turn with no action. |
| 4 | Greater Telekinesis | Long | Strength 24; up to rank objects or creatures, a creature resists with a Strength save. |
| 5 | Supreme Telekinesis | Long | Strength 32; as Greater, up to 60 feet; a creature failing its save is held. |

### 2.2 Hideous Laughter

**Allen** — enchantment · Wisdom save · target_escape_save: Wisdom (full turn) · Medium · rank turns

| Tier | Name | Effect |
|---|---|---|
| 0 | Giggles | Close, 1 turn. Target makes a Wisdom save or cannot take reactions until the start of its next turn. |
| 1 | Hideous Laughter | One creature falls prone in gales of laughter on a failed Wisdom save and is unable to act on its next turn (laughing_fit). |
| 2 | Uncontrollable Laughter | Up to rank creatures each make a Wisdom save or fall prone laughing, unable to act on their next turn. |
| 3 | Hysterical Laughter | Up to rank creatures fall prone laughing, unable to act, for the duration. Each repeats the save at the end of its turn, ending the effect on a success. |
| 4 | Mass Hysteria | Long. Every enemy in a 20-foot radius, as Hysterical Laughter. |
| 5 | Endless Laughter | Long. Every enemy within range; a fumbled save leaves it laughing until dispelled. |

**Ride** (draft) — enchantment · language_dependent · Medium · Wisdom save, fail: laughing_fit · rank turns · "A laughing creature cannot act or take reactions; at the start of each of its turns it may spend a Full Turn to save again and end it."

| Tier | Name | Effect |
|---|---|---|
| 0 | Giggle | 1 turn. One creature within range makes a save or laughs through its next turn: it loses that turn, but does not fall prone and keeps its reactions. |
| 1 | Hideous Laughter | One creature within range makes a save or falls into a laughing fit. |
| 2 | Contagious Laughter | Every creature in a 10-foot square within range makes a save or falls into a laughing fit. |
| 3 | Uproar | Every creature in a 30-foot square within range; one that succeeds still laughs through its next turn, losing it. |
| 4 | Cruel Laughter | As Uproar, and each creature in a laughing fit takes emotional damage (Half Mod) at the start of each of its turns. |
| 5 | Mad Laughter | As Cruel Laughter against every enemy within range; a creature must succeed on two saves in a row to end its laughing fit. |

**Third option (merge)** — ride's areas and emotional damage, allen's Tier 0 and prone/laughing_fit wording:

| Tier | Name | Effect |
|---|---|---|
| 0 | Giggles | Close, 1 turn. One creature cannot take reactions until the start of its next turn (allen) **or** loses its next turn but keeps reactions (ride): author picks. |
| 1 | Hideous Laughter | One creature falls prone laughing and cannot act on its next turn. |
| 2 | Contagious Laughter | Every creature in a 10-foot square, as Hideous Laughter. |
| 3 | Uproar | 30-foot square; the laughing continues for the duration, each repeats the save at the end of its turn. |
| 4 | Cruel Laughter | As Uproar, plus emotional damage (Half Mod) each turn. |
| 5 | Mad Laughter | Every enemy within range; two saves in a row to end. |

### 2.3 Silent Portal

**Allen** — resonance · Close · rank turns at Tier 0, then as listed

| Tier | Name | Effect |
|---|---|---|
| 0 | Silent Portal | Target door or window makes no sound when opened or closed. This does not prevent other sounds such as objects falling from the door frame. |
| 1 | Hushed Steps | The touched creature's movement makes no sound; +1 Circumstance bonus to Stealth to move quietly. Duration rank minutes. |
| 2 | Silent Entry | Doors, windows, locks and the floor in a 20-foot square make no sound when opened, picked or walked on; +2 Circumstance bonus to Stealth inside. |
| 3 | Muffled Room | Medium. No sound made inside a 40-foot cube can be heard outside it. |
| 4 | Silent Company | Medium. Up to rank creatures and their gear make no sound; +4 Circumstance bonus to Stealth. |
| 5 | Soundless Hall | Long. Inside an 80-foot cube, sound is heard only by creatures you choose; nothing inside can be heard outside. Rank hours. |

**Ride** — Tier 0 only, the same text as allen's Tier 0 (Close, object, rank turns). Ideas listed for Tiers 1–5, none written: silence a whole building's doors; doors and windows lock as well as close silently; the portal shows the door as a wall to chosen creatures; one-way passage; a portal only you can open, permanent at Tier 5. It stays Tier 0 until the author chooses.

**Third option (merge)** — allen's Tiers 0–2 unchanged, Tiers 3–5 from ride's ideas:

| Tier | Name | Effect |
|---|---|---|
| 0 | Silent Portal | As above. |
| 1 | Hushed Steps | As allen. |
| 2 | Silent Entry | As allen. |
| 3 | Locked Silence | A door or window you touch closes, locks and makes no sound; to chosen creatures it looks like plain wall. |
| 4 | Hidden Passage | A door becomes one-way: only creatures you choose can pass from one side, and from the other side it looks like wall. |
| 5 | Private Portal | A portal only you can open. Permanent. |

---

## 3. What an Arcane Trickster is granted

From `talents.yaml` and `creatures_advancement.yaml` (Arcane Trickster, from level 3 for spells):

- **Arcane Spellcasting** — cast arcane spells.
- **Arcane Study** — Arcane Study points (AP) = Effective Intelligence ÷ 4 + 2 × level + 2. A version costs 1 / 2 / 4 / 8 / 16 / 32 AP at Tier 0–5 (the doubling is the other thread's reading, unconfirmed), and needs every lower version of the series first. Lysander: 13 AP with effective Intelligence 13 (the author chose 12 for his build; open whether effective or base Intelligence is used).
- **Spell pool** — Arcana spells of the enchantment school, plus the resonance illusion subschool.
- **Combat Trickery** — "Your Arcane Study also covers roguish spells outside enchantment and illusion: Message, Silent Portal, Mage Hand, Sift, Grease, Obscuring Mist, Darkness, Dimensional Space and Grace." (the review file also lists Latchwork). Doom and Hold Person are not wanted.
- **Mage Hand Legerdemain** — "When you cast any Mage Hand spell the hand can be invisible. Use it to stow or retrieve an item from a container worn or carried by another creature (Sleight of Hand against the creature's Perception), or to use thieves' tools to pick locks and disarm traps at range."
- **Elven Study** (high elf, not class) — one Tier 0 spell free: Fire Dart, Light, Message, Mage Hand or Detect Magic.
- Other Arcane Trickster talents: Trapfinding, Sneak Attack, Thieves' Cant, Danger Sense.

How this bears on Mage Hand: the talent already makes the hand *optionally* invisible and gives it Sleight of Hand and thieves' tools at range, so Mage Hand itself should **not** be invisible by default (ride's draft is). The talent text says "any Mage Hand spell", so it applies at every Tier. Open: does the hand use the caster's Sleight of Hand, or the spell check, and does Strength bound how much it can steal from a container?

---

## 4. Cottonballs (Bard 4)

Production picks, and what each is in the catalog now (ride migrated old names into series):

| Production pick | Series | Today |
|---|---|---|
| Detect Magic | Detect Magic | exists Tier 0–5 on allen; draft on ride |
| Friends | Charm | exists Tier 0–5 (Friends/Charm Person/Suggestion folded in) |
| Create Illusionary Sound | Illusion (Faint Illusion, Tier 0) | exists Tier 0–5 |
| Create Illusionary Image | Illusion (Lesser Illusion, Tier 1) | exists |
| Sift | Search (ride) / Sift (allen, Tier 0 only) | ride has Search, Tier 0–5; allen has Sift |
| Vacuous Vessel | Dimensional Space (Standard Dimensional Bag, Tier 2) | exists Tier 0–5 |
| Vicious Mockery | Mockery | one Tier only; needs series |
| Biting Words | Mockery | one Tier only; needs series |
| Ears of the City | Ears of the City | one Tier only; needs series |
| Timely Inspiration | Inspiration | one Tier only; ride has a draft |
| (Auditory Hallucination, Lysander's list) | Phantasm | exists Tier 0–5 |

Bard rule check: Bard 4 knows 6 Tier 0 and 5 Tier 1 spells; his list has 10 entries, so counts may not match under the new bard rules. Proposed series to write (all augury or enchantment, skills perform_):

- **Mockery** (Tier 0–5): Vicious Mockery is Tier 0 (Wisdom save, emotional damage, flustered on a failed save; ride/draft: 2 emotional damage per Critical). Biting Words is Tier 1. Proposed ladder: Jeer (Tier 0, single target, Combat Save to avoid) → Vicious Mockery → Biting Words → Cutting Words (area, flustered) → Scathing Tirade (shaken to frightened) → Ruinous Insult (target takes Circumstance penalty to all checks for the duration).
- **Ears of the City** (Tier 0–5): Tier 0 *Open Ear* (a rumor from the room you stand in) → Ears of the City (building, gather-information check as a turn) → Eyes of the Street (a block) → Whispering Quarter (a district, past and present scenes) → Heard by All (a city, names and secrets) → The City Speaks (ask one question of the whole settlement).
- **Search/Sift** (Tier 0–5): ride already has Search; adopt it when migrating.
- **Inspiration** (Tier 0–5): *Timely Inspiration* is a Tier 1 reaction; Tier 0 *Encouragement* (+1 on one roll, not a nudge), then the existing Tier 1, then group versions with rank targets and rank rounds.

---

## 5. Additional bard spells (proposed list)

Spontaneous casters need a broad base of Tier 0 and Tier 1 options (the Bard knows only 6 and 5 at level 4). The catalog already tags these `perform_`: Charm, Command, Phantasm, Illusion, Disguise, Light, Darkness, Silence, Healing Word, Heal, Resistance, Beguiling Gift, Recharge, Harm, Detect Magic, Grasp, Grease, Doom, Dimensional Space. Proposed **new or newly-converted** bard series:

1. **Lull** (enchantment, T0 → T5): calm a creature (reduces hostility) → sleep an area; Tier 0: target cannot take aggressive actions until its next turn on a failed Wisdom save.
2. **Daze** (enchantment, T0 → T5): target loses its Move Action; ends with a stunned multi-target at Tier 5.
3. **Echo** (resonance, T0 → T5): throw your voice (replaces Ventriloquist's Echo and Phantom Sound); Tier 5 echoes one phrase across a mile.
4. **Muffle** (resonance, T0 → T5): quiet one creature's footfalls; same family as Silent Portal, bardic version.
5. **Rally** (enchantment, T0 → T5): remove shaken, then frightened, then panicked from allies; Morale bonus.
6. **Glamour** (resonance, T0 → T5): minor personal appearance change (hair, voice, scent), distinct from Disguise's full change.
7. **Dissonance** (resonance, T0 → T5): a discordant note: deafened, then area, then a damaging blast (damage_mod half).
8. **Benediction** (pneumancy, T0 → T5): a bard blessing with Providence nudges from Tier 1 (Tier 0 grants none per the old principle).
9. **Grasp** series (already one Tier): needs Tier 0–5; boost Athletics, Acrobatics and Climb checks of allies.
10. **Whisper** (augury, T0 → T5): hear nearby whispers, then a rumor, then remote hearing; pairs with Ears of the City.

Conditions touched: none of these need new conditions except Rally (shaken, frightened, panicked exist).

---

## 6. Caelian di Soliastres (NPC doppelganger, borrowed Wizard 4)

Facts from `creatures_data_npcs.yaml`: Level 8 Paragon, Tier 3, effective Intelligence 20, Wizard persona 4 (borrowed, flagged). Posing as a landless elf noble and minor wizard. Reads surface thoughts and launders them as "divinations". Current spellbook: Detect Magic, Hasty Search, Ears of the City, Message, Mage Hand, Light, Lesser Disguise, Lesser Charm, Hideous Laughter, Visual Illusion, Trivial Charm, Standard Charm, Grease, Fire Dart.

Wizard AP = Intelligence ÷ 2 + level² + 5 (any Arcana spell) = 31 AP per the data comment. A series up to Tier 2 costs 7 AP, up to Tier 3 costs 15 AP.

**Proposed spellbook (31 AP, divination-first, enchantment secondary, one offensive):**

| Series | Tiers | AP |
|---|---|---|
| Detect Magic (divination) | 0–2 | 7 |
| Sift / Search (divination) | 0–1 | 3 |
| Ears of the City | 0–1 | 3 |
| Charm (enchantment) | 0–2 | 7 |
| Message | 0–1 | 3 |
| Disguise | 0–1 | 3 |
| Hideous Laughter | 0 | 1 |
| Fire (the one offensive) | 0–1 | 3 |
| Light | 0 | 1 |
| **Total** | | **31** |

Proposed new divination series so he has more than the thin augury base (all proposals, none drafted): **Scry** (extend the existing 0–3 to 0–5), **Surface Thoughts** (his racial ability as a spell: read the top thought of a creature, a deeper layer at higher Tiers), **Locate** (find a familiar object or person), **Lore** (recall a fact a scholar of your tier would know), **Omen** (a short vision of how an action will go).

Because 31 AP buys few Tier 2+ versions, "a lot of spells" needs a decision: either Caelian ignores AP as a DM-built NPC (and gets the whole list above to Tier 2–3, about 12 series), or his AP is raised. Guess: raise him to a DM-built list without AP bookkeeping.

---

## 7. Arcane Trickster and Wizard: Tier 0 proposals

Already drafted on this branch at Tier 0: Dazzle, Clatter, Latchwork, Giggles, Silent Portal, Message, Mage Hand, Light, Detect Magic, Fire Dart, Calm Draw, Faint Illusion. Gaps (Grease and Obscuring Mist have no Tier 0, so "learn lower versions first" cannot apply). Proposals:

- **Daze** (enchantment): target makes a Wisdom save or loses its Move Action next turn.
- **Lull** (enchantment): target cannot take aggressive actions until its next turn on a failed Wisdom save.
- **Jeer** (enchantment): a mocking word; target takes a −1 Circumstance penalty to its next attack, Wisdom save negates.
- **Hurl** (transmutation): throw a small object with a Combat Save; deals Quarter Mod damage.
- **Script** (transmutation): write or copy a short message in a duration of rank minutes without a quill.
- **Sigil** (resonance): a harmless mark visible only to you or to chosen creatures.
- **Slick** (transmutation): a Tier 0 Grease (5-foot square, −2 Circumstance penalty to combat checks).
- **Wisp** (transmutation): a Tier 0 Obscuring Mist (a 5-foot puff, Lightly Obscured).
- **Muffle** (resonance): quiet one creature's footfalls (see §5).

Principles from the old record that bound these: Tier 0 is small and real; no Tier 0 spell is a Bonus Action; no Tier 0 grants nudges.

---

## 8. Questions

1. Mage Hand, Hideous Laughter, Silent Portal: allen, ride, or the merged third option for each?
2. Hideous Laughter Tier 0: lose reactions (allen) or lose the turn (ride)?
3. Caelian: DM-built list with no AP limit, or fit everything in 31 AP?
4. Mage Hand Legerdemain: which skill rolls the hand's Sleight of Hand?
5. Bard rules: send the new known-spells rules when decided; the series above wait on them.
