# App: Character Sheet and Rolling

The **Sheet** tab of the Android app ([android_app.md](android_app.md)), and the roll window every check on the tablet uses. The rest of the screen is in [app_layout.md](app_layout.md).

## Character sheet

The app is held in portrait. From top to bottom:

- **Top:** the portrait (`metadata.portrait`; each Player Character's starts as a copy of its token picture, in `public/images/portraits/`) over the left third. To its right: the map token (`metadata.creature_token`), the name in its Tier's colour with *Tier 2, Level 6 Halfling Bard 2/Cleric 4* under it (one Class shows no level, a hidden Tier is left off); under those, **Speed** (*35 feet*), **Initiative** (its dice count) and **Perception** (its Prowess) in one row, then the vitals in two columns: HP (current/max, *+X* for temporary HP) | Damage Reduction; Mana | Damage Resilience; Toxicity | Combat Pool. Tapping the portrait or the token shows it full screen; a tap closes it. On the DM tablet, *Current turn* and *Other sheets* are pinned above the sheet.
- **Attributes** | **Conditions**. Each Attribute shows its score less any Ability Damage (all Severities), with a green `*` when a spell, item or ability raises it and a red `*` when something (damage, a Condition, a spell) lowers it; base, racial, inherent and Feat parts do not count. Conditions lists the active effects, the Afflictions (tap one for its save, what a failed save does at most, and the Round it next resolves), Major and Moderate damage to hit points, and Ability Damage of every Severity. Minor hit point damage is left off.
- **Skills** | **Abilities**. Skills lists the trained ones, Aligned first, then Unaligned, then Opposed, each alphabetical; **Show all** adds the rest below them, greyed. Each row: the Proficiency Category letter (**A** green, **U** amber, **O** red — the best among the Classes that train it), a little space, its ranks in a lighter shade of the letter's colour, the name, and the dice and bonus it rolls (*8d  B+2*), with a green `*` before them when a spell or item adds to it. Tapping an Ability opens its description. A Player Character's Feats still to choose read *N Remaining Feats*, in red.
- **Spells**, by Tier; tapping them opens every known Spell, by Tier, each with its name in its Tier's colour, its school, *Range · Duration · Activation · Save*, *Cast with* its Skills and its full description (it scrolls). With one or more Ritual books carried, the list is narrower and a spellbook picture stands beside it under its own **Ritual Book** heading (*×N* for several); tapping it shows each book under its own name, its spells by Spell group — the catalog Spell whose versions they are (Lesser Ward, Ward → Ward; one of a single version goes by that version's name) — as tiles three across, each with its icon (`spell_icons.yaml`: a lone version's own, else the catalog Spell's, else its first version's) and its description; a tap on a group lists its versions as above. A Cleric (a Creature with Sacred Rites) also gets a holy-symbol picture under a **Prayers** heading, listing by Spell group the same way the Invocation rituals they can cast without a book (abilities_design → Rituals); a Cleric with a Ritual book shows both.
- **Items** (see *Items* below).

Every Skill is listed (a Lore, a Perform or any other Set Skill only when the character has it, and one Lore (Untrained) row for every Lore it has not).

Tapping an Attribute opens its pop-up:

```
Strength 18
(19 base + 2 inherent + 1 Enhancement - 4 damage)
Raw physical power. Defines attack damage, … (the player's manual)
ATTRIBUTE CHECK
10 dice, Bonus +0
[Test Roll] [Public Roll]
SAVING THROW
Good Save  9 dice, Bonus +1
[Test Roll] [Public Roll]
```

The pop-ups write *Bonus*; the sheet's own rows keep *B*. A Save is a **Good Save** (green) unless every Class lists its Attribute as Opposed, which makes it a **Bad Save** (yellow).

Tapping a Skill opens:

```
Stealth
Aligned Skill (fast progression)
Prowess 8 (4 Dexterity + 4 ranks)
7 dice, Bonus +2  (+1 Competency +1 Guidance)
[Test Roll] [Public Roll]
```

The second line names the Skill's Proficiency Category — *Aligned Skill (fast progression)*, *Unaligned Skill (medium progression)* or *Opposed Skill (slow progression)* — in its letter's colour; an untrained Skill has none.

The server computes every Roll's Dice Count, final TN and Starting Value (Proficiencies, Dice Resolution, and the Character's items and active Modifiers), so the app and the web sheet always agree. The app only throws and scores the dice ([dice_resolution_design.md](../common/dice_resolution/dice_resolution_design.md)). The full Dice Cap is always rolled from the sheet; only combat actions let the player commit fewer dice.

## Items

The inventory, in small tiles as many across as fit (at least four), each with the item's picture (the web's item images, SVG), its name and its count; the tiles of a row are all as tall as its tallest; equipped items are outlined in gold. Tiles are grouped as **Equipped**, **Carried**, **Tattoos** and the **Sell Pile**, each shown only when it holds anything; Tattoos sit in their own group, never under Equipped or Carried. A magic item's picture has a blue glow behind it: an enhanced or enchanted item, a Tattoo, a Wand, Scroll, Potion or Oil, or an item whose Type grants or casts something (`ItemMechanics.magic?`). A named item can have its own picture in the Item Icon Map, ahead of its Type's (*Orin (Key)*). Tapping a tile opens the item's card: a larger picture, name, category and description, and what can be done with it, through the web sheet's routes ([equipment_inventory_stub.md](../common/ui/equipment_inventory_stub.md)):

An Item with a name of its own shows what it is under its name (*Wyrd Bow of Myrth* — *+1 Wrathful Longbow*). Under the description the card says what the Item does by the rules (`mechanics`, `lib/item_mechanics.rb`), whether or not it has a description: a weapon's +X (*+1 Guidance on the attack, +1 bonus damage, and 1 extra die rolled free*) and its enchantment with its Damage Type's rules; an Armor's Damage Reduction and Damage Resilience with where they come from; an Item's Guidance.

| Group | Actions |
|---|---|
| Equipped | **Unequip** (`/inventory/unequip`) |
| Carried | **Equip** for equippable items (`/inventory/equip`); **Discard** to the Sell Pile (`/inventory/discard`), always confirmed, asking how many when the stack has more than one. A Tattoo has no Discard. |
| Sell Pile | **Claim**, asking how many (`/inventory/claim`); **Equip** to claim one and equip it (`/inventory/claim_equip`) |

**Equip rules** ([troubleshooting_issues.md](troubleshooting_issues.md) → T-07; the web sheet the same): a two-handed weapon is equipped alone; at most two other weapons, one-handed or ranged; one body Armor, one Shield, two rings, and one Item in every other worn Slot (one Tattoo per Tattoo Slot); the `bag` Slot holds any number. Natural weapons are not counted. An **Equip** that breaks a rule asks first: *Unequip and equip* when everything in the way must go, or one **Unequip \<item\>** button per item when any one is enough (a third weapon, a third ring). The server checks again (`EquipRules`, `lib/equipment/equip_rules.rb`): each inventory row carries `equip_block` (`message`, `unequip` indexes, `choose`), the routes take the agreed `unequip` indexes, and a refused Equip answers 409 when the request asked for `reply=json` (the tablet), or goes back to the sheet unchanged.

The server refuses to discard a Tattoo, and the web sheet's Discard asks for confirmation too. The Sell Pile's **Delete** stays DM-only, as on the web.

## Level up

While the Character is below the level the DM set ([level_up.md](level_up.md)), the app opens **Level up** in place of everything else, with no way out until the levels are taken. It is drawn on the character sheet, as New Character's first steps are ([player_creation.md](player_creation.md)): the top with the numbers the answers so far give, the **Level up** place (where Conditions is) with what the levels are so far (a gold `Level 5` line before each level's own) and the question, and below them what the option in view is.

- **Which Class gains the level?** — the Classes the Character has are bold, with their levels (`Bard 3 → 4`); then **A new Class** (`Fighter 1`). A tap shows the Class's summary and its Abilities by level below, the level being taken marked.
- **Archetype** — a tap shows the Archetype's summary and Abilities.
- **Attribute +N** — in the Attributes' place: each attribute as it was, the new Tier's rise in green (`+1 Tier`), and the picks so far on this Tier-Up (`+2 Chosen`). A tap picks one.
- **Skills** — in the Skills' place, ticked to the count asked for (`2 of 3`), grouped by rate; the Skill in view's text in the Abilities' place. An Archetype's Skills picked anew start with the Skills trained now ticked.
- **Feats**, **Versatile Performance**, deity, spells and the rest — a list in the Level up place; a Feat's text below.

**Next** answers; **Back** drops the last answer, however many levels back. With nothing left to ask, **Level up** takes every level owed, after a confirm. The server asks every question and holds every rule (`POST /api/level_up`); an answer it refuses comes back with the reason above the question.

## The math

**Vitals.** Tapping a vital opens its pop-up (`vitals.cards` in `GET /api/sheet`, worded by `lib/sheet_cards.rb`): for each section a heading, a line saying what it is, then the figures — the main one yellow, the working small:

- **Hit Points** — *34 maximum hp (17 Con × 2 [Tier 2])*; **Death Threshold** — *68 (34 maximum hp × 2)* (the Death Multiplier, [conditions_design.md](../common/conditions/conditions_design.md) → *Death Threshold*); **Wounds** — *18 Remaining Hit Points*, then the damage held at each Severity: Minor pink, Moderate orange, Major red.
- **Mana** — *15 maximum mana (11 Int [Tier 2] + 4 Berserker)*; **Remaining** — *15 Remaining Mana*, and what is spent.
- **Magic Toxicity** — *0 Magic Toxicity*; under smaller headings, **Magic Toxicity Threshold** — *36 Threshold (18 Cha × 2 Tier)* in orange — and **Death Threshold** — *72 Threshold (18 Cha × 2 Tier × 2)* in red.
- **Damage Reduction** / **Damage Resilience** — *2 Points of Damage Reduction (+ 1 Armor + 1 Rage)*: each source, equipped Armor named *Armor*.
- **Combat Pool** — *18 Dice*; *Budget 25 (3 martial ranks × 4 + 13 Wisdom)*; *18 dice = 5 (free) + 5 (costs 5) + 5 (costs 10) + 3 (costs 9)*; *1 Remaining with the next die costing 3*.

A **?** at the pop-up's top right opens the passage of the player's manual it rests on: a section's paragraph (Hit Points and Damage Severity, Mana, Magic Toxicity in Conditions) or a Glossary entry (Damage Reduction, Damage Resilience, Combat Pool). A Creature whose Tier is hidden gets no pop-ups. In an Attribute's or Skill's pop-up, the score and dice lines are gold and open the math behind them.

| Tap | Shows |
|---|---|
| HP, Mana | The Tier's formula with the Character's values filled in, each Class's Mana per level, then the damage taken or Mana spent. |
| Toxicity | The Toxicity Threshold. |
| Damage Reduction, Damage Resilience | One line per source: the Tier, each piece of armor, each active effect. |
| Combat Pool | The Budget and the price table of the web sheet's Combat Pool popup ([creatures_minimal_stub.md](../common/ui/creatures_minimal_stub.md)). |
| An Attribute's score (pop-up) | Its base, racial, inherent and item parts. |
| Its Check's or Save's dice, a Skill's dice (pop-up) | For each Class, the rate the ranks advance at (Aligned, Unaligned or Opposed; for an untrained Skill, the rate it would have) and the ranks that gives; then the Prowess, the bonus and dice it becomes, and the TN. |

The server writes every line (`lib/sheet_math.rb`) from the same code that computes the number, so the math always ends on what the sheet shows; the app only displays it. A Character whose Tier is hidden (`hide_tier`) gets no math and no **?**, because the math names the Tier.

## Rolling

1. A tap on a Skill (the Initiative screen's Skill checks) opens the roll window at once: the check, its blank dice, and **Test Roll**, **Public Roll** and **Close** at the bottom. An Attribute's or Skill's pop-up on the Sheet has its own Test Roll / Public Roll, which open the same window with that roll started.
2. The window's title line holds the check's name at the left (*Sense Motive Check*, no character name) and its TN and net Bonus in the centre (*TN 7, Bonus +1*; no Bonus when it is 0) — written out, not *B+1*, on every full-size screen; only the condensed Sheet rows say *B+1*. Then d10s tumbling onto the screen and settling on their values, colored by state (Failure red, Success green, Ace blue, Neutral plain — the web sheet's colors).
3. **Starting dice.** Each starting success is a small green d10, each starting failure a small red one, with no number, before the first die of the first row; when the row is full, the first row holds fewer dice to make room (before the dice, never above them). Only the dice table's bands put them on a row of their own. Every place the tablet shows a Roll's dice shows them: this window, an action's roll card, the dice table (after the Roll's label) and the saves before a turn.
4. The result line shows the Roll Outcome, large, then the total and how it was reached: *Success (6 total, 7 Rolled − 1 Starting Failure)*, or *Success (6 total)* with no Starting Value; under it the Ace Count when there are any. The dice values are not written out: the dice show them.

| | Public roll | Test roll |
|---|---|---|
| Waits for the DM's **Approve** | Yes — the DM may fudge it first ([action_flow.md](action_flow.md) → Fudging) | No |
| Sent to the DM's Roll Log | Yes — `POST /dm/roll`, the same fields the web sheet's compact roll sends | Never; not shared with anyone |
| Can be rolled again from the window | No — one roll, like the web sheet's compact roll; **Replay** throws the same dice again | Yes; Public Roll stays on offer after any number of Test Rolls |

A Spell aimed at a creature or a point (Silence) is listed twice: as itself, at a creature, and as *Silence (at a point)* (`target` `point`), which reads *A point: the DM places it on the map. No save.* and rolls nothing.

A public roll asks first (`POST /api/checks`): its window reads *Waiting for DM to calculate modifiers* under its blank dice. Once approved, the heading lists the Circumstance the DM set like any other Bonus or Penalty; a fudge is never shown. An action's roll card does the same: *Waiting for DM to calculate modifiers* under a Roll the DM has yet to approve, and the Roll's Circumstance after its TN once set. The DM approves it — with a fudge, with the roll's Circumstance set to a new value, or neither (a new Circumstance moves the TN the tablet rolls at; [action_flow.md](action_flow.md) → Fudging) — or denies it, in the notice on every DM page or on the DM tablet. Approved, the window shows a **Roll** button: nothing is rolled until the player taps it; then the tablet rolls, landing the dice in the fudge's band, sends it with its `check_id`, and offers **Replay**. Denied, the window says so and offers Test Roll / Public Roll again. Closing the window while it waits withdraws the ask, and a new ask replaces the Character's earlier one. The DM tablet's own rolls from a sheet do not ask.

The roll's kind sits at the right of the title line: *TEST ROLL* (red, as *Waiting for DM* is), or for a public roll *Waiting for DM*, *Approved* until rolled, then *PUBLIC ROLL* (*Not approved* when denied, *NOT sent* when the server could not be reached).
