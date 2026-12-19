# Thread log

- **Branch:** `claude/nice-tesla-ln9n7a`
- **Session:** `session_013XLu2amcmcW61KJith5HPa`

## 1. Split Nature into Survival and Druidic (2026-12-15)

**Asked:** Nature is no longer a Skill; Lore (Nature) stays. Druidic casts
druid spells; Survival covers tracking, living in the wild and everything else
Nature did that Lore (Nature) and Druidic don't. Druidic is opposed for every
Class but the Druid (aligned); some deities make it unaligned for their
Clerics — suggest which.

**Done:** nothing changed; the thread listed what was missing and suggested
Verana, Drennar and Nyrene (Vorthul optional), with three ways to apply it.

## 2. Answers, and Rage (2026-12-15)

**Asked:** Rage costs 4 mana and lasts at most half Constitution plus level
turns. Answers to entry 1:
- Survival takes Nature's place in every Class list; Feral, Fighter and Warrior
  get it aligned too.
- The Ranger inherits the Druid's lists (Druidic aligned).
- Every character with Nature swaps it for Survival.
- Poison Crafter works with Survival or Craft (Alchemy).
- Bards get no easy Druidic: Percussion and Woodwind stand in for Survival.
- Clerics of Drennar and Nyrene have Druidic unaligned.

**Done (v0.255 a):**
- Rage: `mana_cost: 4`, `duration: "con / 2 + level turns"`, text to match.
- `skills.yaml`: `nature` replaced by `druidic` and `survival` (both Wisdom);
  `Merged Skills` maps `nature` → `survival`.
- Every Class but the Druid lists `druidic` in `opposed_proficiencies`; the
  Druid casts with and filters by `druidic`. The Wizard's old aligned Nature
  became aligned Survival, as for every Class list.
- Deities take `unaligned_proficiencies` (Drennar, Nyrene: `druidic`), applied
  in Skill Rate Resolution from the Class Entry's `choices.deity`.
- Spells, the Druid's Feat Slot (`druidic_feat`; a saved `nature_feat` loads as
  it), Fey Magic, the Casting Skills list, Skill Categories, Versatile
  Performance pairs, required and recommended Skills, examples, specs and docs.
- The Swamp Druid and Archdruid templates train Druidic as well as Survival,
  so they can still cast.
- Recorded in [open_items.md](../open_items.md) → *Nature split*.

## 3. Corrections (2026-12-15)

**Asked:**
- Drop the load-time translation of `nature` → `survival`: characters rebuild
  anyway; rebuild the example characters as needed.
- Woodwind stands in for Handle Animal, not Survival.
- The Wizard has Druidic unaligned.
- Barbarians start with mana from their attributes, so a level-4 Barbarian
  has far more than 4 mana (the thread's warning was wrong).

**Done (v0.257 a):** `nature: survival` removed from `Merged Skills` and
`nature_feat` from the renamed Feat Grants; the campaign files in `data/`
have `nature` swapped for `survival`; Woodwind is (Persuasion, Handle Animal);
the Wizard no longer lists `druidic` as opposed, so it takes its unaligned
default. Open: whether the Wizard keeps Survival aligned.

## 4. Feat review list (2026-12-16)

**Asked:** the details of every Feat each Race and Skill allows, for review.

**Done (v0.259 a):** [feat_review.md](../feat_review.md): which Feats each
Race, Skill and Class Slot offers, points worth a look, and every Feat's
prerequisites, choice and text. Nothing in the rules changed.

## 5. Feat review answers (2026-12-16)

**Asked:**
- Superior Low Light needs low light vision, so Humans cannot take it.
- Humans may take other races' Feats: yes.
- Dwarven Magic: any Tier 1 spell.
- Envoy: create Comprehend Languages, Tiers 0–5 (Tier 0 basic), for approval;
  Envoy grants the Tier 1 version.
- Elven Study: name Detect Overt Magic.
- Uncanny Concentration: drop "can only be taken once".
- The weapon-group Feats stay pending.
- Share the full list of offered Feats with their descriptions.

**Done (v0.270 a):** a new `ability` Prerequisite (from the Race, or another
held Feat's `grants`) on Superior Low Light; the three text fixes in
`feats.yaml`; Comprehend Languages drafted in
[pending_approval.md](../pending_approval.md); [feat_review.md](../feat_review.md)
updated. Open: Dwarves, Elves and Gnomes have no `low_light_vision` in
`creatures_race.yaml`, so no Dwarf can take Superior Low Light yet.

## 6. Low light vision (2026-12-16)

**Asked:** add low light vision (to Dwarves, Elves and Gnomes, as asked in
entry 5).

**Done (v0.272 a):** Dwarves already had it from another thread; Elves and
Gnomes (and so their subraces) now list `low_light_vision` in
`creatures_race.yaml`. Drow Heritage now adds nothing for an Elf.

## 7. Feat rewrites, Languages, Ritual Magic Feats (2026-12-16)

**Asked:**
- Correction to entry 5: Dwarven Magic keeps the earth descriptor; it is
  limited to Tier 1 spells.
- The Envoy spell's base name is Languages: Childish Speech (0), Emergency
  Languages (1), Comprehend Languages (2, rank hours), Fluent Languages (3,
  rank days), Polyglot (4, Medium), Code Breaker (5, Long), with the author's
  text for each.
- Dodge gives proficiency with dodging (no −2 Circumstance penalty); add a todo
  for that penalty on every dodge, spell attacks included; check that a Dodge
  does not change the attack's modifiers and that Block and Parry do.
- New text for Improved Initiative, Saturation Resistance, Toughness, Grab,
  Feint, Riposte, Trip, Blind Fight (no repeated concealment rule), Familiar,
  Spirit Trapper, Bridled Spirit; Fey Magic and Arcane Training say "druidic"
  and "arcane" spell.
- Ritual Magic Feats: Spend Thrift and Memorized Rituals, both repeatable.

**Done (v0.274 a):** the text in `feats.yaml`; Dodge's old martial-ranks
effect removed; the two Ritual Magic Feats; Languages redrafted in
[pending_approval.md](../pending_approval.md), with guessed values marked.
Checked: a weapon-attack Dodge already kept its Competency off the attacker
and Block/Parry let theirs cross; a spell-attack Dodge let it cross, now
fixed. Recorded in [open_items.md](../open_items.md): the unbuilt −2 dodge
penalty, and that Spells carry no earth descriptor for Dwarven Magic to pick by.
Open: which Languages tier Envoy grants; the guessed durations, ranges, school
and skill.

## 8. Envoy's spell (2026-12-16)

**Asked:** Envoy grants Emergency Languages.

**Done (v0.275 a):** Envoy's text names Emergency Languages (Tier 1 of the
Languages draft). It grants nothing until the spell is approved into the
catalog. Still open: the guessed values in the Languages draft.

## 9. Approve Languages (2026-12-16)

**Asked:** approve the Languages spell series.

**Done (v0.278 a):** the series (Childish Speech, Emergency Languages,
Comprehend Languages, Fluent Languages, Polyglot, Code Breaker) moved from
pending_approval.md into `spells.yaml` (augury, Arcana, icon `open_book.png`).
Envoy now grants Emergency Languages.
