# Thread log

- **Branch:** `claude/project-thread-dnrno2`
- **Session:** `session_013XLu2amyMHTrucidvW1GqE`

## 2026-12-30 — List the items of interest in TEMP-PRODUCTION

**Asked:** look through Temp production, find the items of interest and give the list. (The same message asked for wand charges and a list of character abilities; other threads have those.)

**Reading used:** the `TEMP-PRODUCTION` branch (at `348f8a0`). Nothing there is labelled "items of interest", so it was read as the named or unique in-game items in `data/equipment_data.yaml`, player characters first.

**Done:** the list was given in the thread, each item marked by whether the code does what its text says. Checked by reading the code and running `ItemMechanics` over the data, not in play. No code or data changed.

**Found:**

- Text only, no code: Martha, Mirror Shield, Ceremonial Dagger's sacrifice, Hat of Disguise, Ring of Bound Whimsy, Petey, Tempting Gold Coin, Mirror Marble, Heart Seeker and Poison Arrows' special effects.
- Last Laugh Axe's text says 4 extra emotional dice; its data gives 1.
- Kesser's Ring is not offered for actions run on the DM tablet.
- Ring of Shooting Stars' night-only limit is not enforced.
- Properties still unwritten: Narn, Orin, Alric's Liquor, Gary Axe's beyond +2, Alric's Locket.

**Open:** which items to build, and the unwritten properties, are the author's to decide.

## 2026-12-30 — Test the Ring of Parry; build and test the text-only Items

**Asked:** "I don't remember ring of parry offering a chance to use it. We need to test this item." "Add these to testing and review Martha, Mirror Shield, Mirror Marble, Heart Seeker Arrows, Poison Arrows, narn." Ignore the dagger, Alric's Liquor, Orin, Alric's Locket, Ring of Bound Whimsy, Tempting Gold Coin, Hat of Disguise, Petey and Trailmix Bag. (Wand charges, in the same message, have their own thread.)

**Reading used:** make the written effects of the listed Items work, then put them up for testing.

**Done:**

- Ring of Parry: it was offered, as a row of ten dice with only the last one live. Now one button that says it is free.
- Martha, Mirror Shield, Mirror Marble, Heart Seeker Arrows and Poison Arrows do what their text says (`Named Items` in `equipment_config.yaml`, keyed by the Item's name; `data/` unchanged).
- Test set-up `pending_issues/006-named-items`, and issue 12 in [troubleshooting_issues.md](../troubleshooting_issues.md), which lists the numbers chosen where the text gave none.

**Open:** what Narn does (asked), the author's test, and those numbers.

## 2026-12-30 — Narn's rule

**Asked:** "I don't need ideas for these items. I've already created them. Narn grants bonuses to intimidate and deception checks. But only when boasting about past (or fictional) achievements. This will always be a bonus double stumpies tier. These bonuses need to be hidden and not shown on stumpies sheet."

**Done:**

- Narn: twice the wearer's Tier on an Intimidate or Deception check the DM marks as a boast. It appears on no sheet, card or Bonus list a player sees.
- Searched every branch for the author's own rules for the other five Items: only the item cards in `equipment_data.yaml` have any, and the build follows them. What the cards leave out is listed in issue 12, for the author to supply.

**Open:** those missing rules; the author's test.

## 2026-12-30 — The author's rules for the other Items

**Asked:** "Martha: 1 Luck when Olga is damaged for all attacks that round. Mirror Shield: it's a plus 1 shield. Critical saves versus effects reflect the spell at the caster. This requires the spell to either allow a block reaction or grant a dexterity save while target a square adjacent to stumpy. Heart Seeker Arrows: ignore a higher Tier, and each critical deals 4 damage instead of 2. Poison Arrows: moderate Constitution damage. Mirror Marble: remind me of the wording of this."

**Done:**

- Martha: 1 Luck on each of Olga's attacks for the rest of the Round she is damaged in, in place of a point kept until spent.
- Mirror Shield: +1 Guidance on Blocks, in place of -1 to all attackers. It reflects on a Critical (3 Aces and 4 net Successes): a Block against a Spell, or a Dexterity save against one aimed at Stumpy's space or a square beside it. The caster gets no save.
- Both arrows already did this.
- Mirror Marble's text was quoted to the author; its build is unchanged.
- Corrected: the Ring of Parry is once a day, not once a Round as this branch's docs said.

**Open:** Mirror Marble; the author's test.

## 2026-12-31 — Mirror Marble out, Martha's timing

**Asked:** "Remove Mirror Marble from our list. It will remain a magic item that isn't coded. Martha should affect her next turn after getting hit. You are reading mirror shield correctly."

**Done:** Mirror Marble's effect was taken out again; the Item and its text are untouched. Martha's Luck is on each of Olga's attacks in her next turn after she is damaged, whichever Round that is. Mirror Shield is unchanged.

**Open:** the author's test.

**Merged with `claude/temp-main` (v0.216 a):** its rule that items above their user's Tier do nothing now covers the Named Items. Lysander (Tier 2) is therefore not offered his Tier 3 Heart Seeker Arrows; the test data has them at Tier 2 so they can be tried. **Open:** whether the arrows are an exception.
