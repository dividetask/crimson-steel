# Spell Priority — Next Session

Scope for the next game: the spells the current characters chose, plus the Arcane Trickster pool. Trackers copied from `claude/wizardly-ride-tbxz4c` (v0.123) are in [spell_rework_context.md](spell_rework_context.md), [spell_rework_handoff.md](spell_rework_handoff.md), [spell_rework_other_threads.md](spell_rework_other_threads.md) and [spell_review/](spell_review/). Work happens on this branch only; ride is read-only except when the author asks for a migration.

## Characters in scope

| Character | Class | Status |
|---|---|---|
| Stumpy | Cleric (Karthak; War, Healing) | Done on this branch ([review/cleric_spells_review.md](../review/cleric_spells_review.md)). Ride's list differs (adds Magic Vestments, Magic Weapon, Hold Person, Blind, Protection from Poison, Glory domain); not adopted. |
| Lysander | Arcane Trickster | Pool of 12 AP drafted ([review/arcane_trickster_spells_review.md](../review/arcane_trickster_spells_review.md)). |
| Cottonballs | Bard | Every pick needs a Tier 0–5 series. See below. |
| Caelian di Soliastres | NPC doppelganger, borrowed Wizard persona (31 AP) | Needs many more spells. See below. |

## Work list

1. **Arcane Trickster:** every spell option in the pool, as a full Tier 0–5 series (Combat Trickery list plus Enchantment and Resonance illusion).
2. **Cottonballs:** every spell he picked, plus several more bard spells.
3. **Caelian:** a much larger spellbook (divination and information core, charms, illusions, a few combat picks).
4. **Duplicated drafts** (Mage Hand, Hideous Laughter, Silent Portal): the author chooses; see below.

## Catalog status of Cottonballs's picks (this branch)

| Pick (this branch's data) | Catalog |
|---|---|
| Detect Magic | exists, single tier; ride: draft |
| Trivial Charm | no Charm-series entry named so; Charm series exists (6 tiers) |
| Faint Illusion, Lesser Illusion | Illusion series exists (6 tiers) |
| Faint Dimensional Painting | Dimensional Space exists |
| Sift | Search on ride (renamed); Sift here |
| Vicious Mockery, Biting Words | one tier each |
| Ears of the City, Timely Inspiration | one tier each |

Ride's data lists different picks for him (Friends, Create Illusionary Sound, Vacuous Vessel, Create Illusionary Image). Which list is current is an open question for the author.

## Side by side: duplicated drafts

### Mage Hand

| Tier | This branch (allen) | Ride (draft) |
|---|---|---|
| 0 | Mage Hand: object ≤ 10 lb, propel 15 ft as a move action, Close | Mage Hand: invisible hand, Strength 2, Close, Move Action to move 15 ft |
| 1 | Deft Hand: 25 lb, fine work (open container, pour vial, turn key), Medium | Lesser: Strength 6, Medium |
| 2 | Telekinetic Hand: 100 lb, Main Action shove 5 ft or knock an item free (Strength save) | Steady: Strength 10, moves 15 ft each turn with no action |
| 3 | Telekinesis: 500 lb or one creature (Strength save), 30 ft, Long | Greater: Strength 16, 30 ft each turn, no action |
| 4 | Greater Telekinesis: rank objects or creatures, 2,000 lb total | Mighty: Strength 24, creature allowed (grapple check to resist) |
| 5 | Supreme Telekinesis: 8,000 lb total, 60 ft, holds a creature | Grand: Strength 32, 60 ft |

**Third option (merge):** allen's names and fine-work step at Tier 1, ride's Strength scale and free control from Tier 2 (so weight is a Strength value, not pounds). Tier 3 onward moves creatures with allen's Strength save, not grapple. Arcane Trickster talent: Sleight of Hand and thieves' tools at range at Tier 1 and up, replacing the invisible-hand default.

### Hideous Laughter

| Tier | This branch (allen) | Ride (draft) |
|---|---|---|
| 0 | Giggles: Close, 1 turn, loses reactions until its next turn | Giggle: loses its next turn, keeps reactions |
| 1 | Hideous Laughter: prone, cannot act next turn | Hideous Laughter: laughing fit, repeats save with a Full Turn |
| 2 | Uncontrollable Laughter: up to rank creatures, prone, cannot act next turn | Contagious Laughter: every creature in a 10-foot square |
| 3 | Hysterical Laughter: up to rank creatures, repeat save each turn | Uproar: 30-foot square; a successful save still loses the next turn |
| 4 | Mass Hysteria | Cruel Laughter: as Uproar plus emotional damage (Half Mod) each turn |
| 5 | Endless Laughter | Mad Laughter: all enemies in range, two saves in a row to end |

**Third option (merge):** ride's areas and emotional damage (the author prefers areas to "up to N creatures"), allen's Tier 0 reaction-loss, and keep the laughing-fit condition's existing save-to-end. Needs the author to pick the Tier 0 effect.

### Silent Portal

Ride keeps Tier 0 only (silent door or window). Allen has a full series: Silent Portal (door), Hushed Steps (one creature's movement silent, +1 Stealth), Silent Entry (20-foot square, +2), Muffled Room (40-foot cube, sound doesn't leave), Silent Company (rank creatures, +4), Soundless Hall (80-foot cube, chosen creatures hear). Ride's idea list (handoff §4, item 6): whole-building doors, locks as well as closes, door looks like a wall to chosen creatures, one-way passage, a portal only you can open.

**Third option (merge):** allen's Tiers 0–2 as written, then replace Tiers 3–5 with ride's ideas (door seen as wall; one-way passage; permanent portal only you can open), which are less generic than "bigger silence".

## Questions for the author

1. Mage Hand, Hideous Laughter and Silent Portal: allen, ride or the merged third option each?
2. Cottonballs: is this branch's list or ride's list current?
3. Caelian: keep the divination core, and what level of combat? Does he keep Standard Charm, Lesser Charm, Visual Illusion, Hasty Search as named, or are those the Charm, Illusion and Search series?
4. Arcane Trickster pool: do I draft the Tier 0 proposals from the old drafts (Latchwork, Dazzle, Daze, Jeer, Clatter) or only what is in the pool today?
5. "Several additional bard spells": any you have in mind, or should I propose a list?
