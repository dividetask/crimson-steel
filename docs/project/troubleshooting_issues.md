# Troubleshooting Issues

Issues found while testing, recorded for a batch fix. Each entry holds what was seen and the logs the author sent with it. Nothing here is fixed until its status says so.

Backlog of unbuilt work: [open_items.md](open_items.md). Device logs: [device_logs.md](device_logs.md).

## Entry format

```
### T-NN — Short title
- **Status:** open | fixed (version)
- **Reported:** date
- **Where:** phone / DM tablet / web page / server
- **What happened:** what the author saw, in their words.
- **Expected:** only when the author said.
- **Logs:** inline, in a fenced block, with the file it came from.
```

## Issues

Reported 2026-12-09, all on the DM/player **tablet** (Android app) unless noted. No logs were sent with these.

### T-01 — Scene and Notes tab: NPC names, images, "(NPC)"
- **Status:** open
- **Where:** tablet, Scene and Notes tab
- **Wanted:**
  - Colour an NPC's name by its Tier.
  - Show an image for each NPC.
  - Tapping an image opens it full screen, with pinch-zoom and pan.
  - Remove the text "character of interest"; put "(NPC)" after the name instead.

### T-02 — Notes: tap to enlarge, show attached images
- **Status:** open
- **Where:** tablet, Notes
- **Wanted:**
  - Tapping a note makes its text larger, with zoom and pan gestures.
  - A note that has images associated with it shows them.

### T-03 — Character sheet: portrait and icon
- **Status:** open
- **Where:** tablet, character sheet
- **Wanted:** show the character's portrait and icon on the sheet.
- **Author's question:** can both a portrait and an icon be saved? If not, allow it for all creatures.
- **Found while recording:** [creatures_design.md](../common/creatures/creatures_design.md) has no portrait or icon field; `metadata` is free-form and only `metadata.creature_token` is read (for Map Tokens, [atlas_design.md](../common/atlas/atlas_design.md)). So neither is stored as a field today.

### T-04 — Items tab layout
- **Status:** open
- **Where:** tablet, Items tab
- **Wanted:** look like the website's items page: icons, several columns.

### T-05 — Tattoos: Discard button and confirmation
- **Status:** open
- **Where:** tablet, Items tab
- **Wanted:**
  - No Discard button next to tattoos.
  - Discard (wherever it remains) asks for confirmation in a pop-up.

### T-06 — Item card
- **Status:** open
- **Where:** tablet, Items tab
- **Wanted:** tapping an item opens a card with all the item's details, a larger picture, and the buttons below the picture.

### T-07 — Equip rules not enforced
- **Status:** open
- **Where:** tablet, Items tab (equip)
- **Wanted rules:**
  - A two-handed weapon cannot be equipped with another weapon.
  - No more than two one-handed weapons.
  - An item cannot be equipped into a slot that is already occupied.
  - An equip that breaks a rule asks whether to unequip the blocking item.

### T-08 — Out-of-combat tablet view
- **Status:** open
- **Where:** tablet, when combat has not started
- **Wanted:** each tablet shows:
  - the character's vitals: health, mana, magic saturation, afflictions;
  - consumable items in the inventory;
  - a button to cast spells or use special abilities;
  - the specified skills, as category buttons (see T-09).

### T-09 — Config entry for specified skills
- **Status:** open
- **Where:** config, then tablet
- **Wanted:** a config entry that says which skills are "specified" and sorts them into categories. The tablet shows only the category names as buttons; tapping one shows its skills.
- **Categories, as given:**
  - **Observation:** perception, investigation, sense motive, each knowledge skill.
  - **Social:** appraisal, animal handling, persuasion, deception, sense motive.
  - **Physical:** martial, animal handling, athletics, acrobatics, disguise, stealth, any perform.
  - **Knowledge:** each knowledge skill, evocation, invocation, linguistics.
- **Note:** sense motive and animal handling are listed in two categories each; recorded as given.
- **Unclear:** the message ended with a stray line, "perception, stealth, sense motive.animal handling, evocation, knowledge,". Not recorded as a rule.

### T-10 — Nature still shown on Lysander's sheet; Survival still in skills
- **Status:** open
- **Where:** tablet, Lysander's sheet
- **What happened:** Survival has been merged into Nature, but the author still sees Nature on Lysander's tablet sheet. As written this is ambiguous (see questions below).
- **Found while recording:** `survival` is still defined in [skills.yaml](../common/proficiencies/skills.yaml), and appears in `talents.yaml`, `creatures_advancement.yaml` and the example creature data.

### T-11 — Skill list order
- **Status:** open
- **Where:** tablet, skill list
- **Wanted:** known skills first, then untrained skills.

### T-12 — Test-roll pop-up: dice graphic instead of per-die results
- **Status:** open
- **Reported:** 2026-12-09
- **Where:** tablet, test roll result pop-up
- **What happened:** the results of each die are written below the outcome, though the player can see the dice images.
- **Wanted:**
  - Drop the written per-die results.
  - Show small dice with no numbers, one per starting success or starting failure, coloured to show success or failure.
  - Leave out the character's name.
  - Leave out the "starting with 1 failure" text; the `S-1` in the title already says it.
  - The modifier line says "-2 Competency Penalty" for a negative Competency and "+3 Competency Bonus" for a positive one.
- **Layout, as given** (`<H1>`/`<H2>` are heading levels):

```
<H1>Dungeoneering Check TN 9, S-1
<H2>8 Dice B-2   (Prowess 0, -2 Competency Penalty)
<Dice Graphic>
<H2>Success (6 total, 7 Rolled - 1 Starting Failure)
<buttons>
```

### T-13 — Waiting for DM approval: text, and DM modifiers made public circumstance modifiers
- **Status:** open (the second part needs a decision)
- **Reported:** 2026-12-09
- **Where:** tablet, while a roll waits for the DM's approval
- **Wanted:**
  - The waiting text says "waiting for DM to calculate modifiers".
  - Whether the DM fudges stays hidden from the player. Any modifiers the DM applies are shown to the player.
  - The DM's modifiers are currently untyped; make them circumstance bonuses/penalties.
- **Decided (author):** the type is Circumstance, as the DM's social row bonus already is ([encounter_dm_social_stub.md](../common/ui/encounter_dm_social_stub.md)).
- **Open problem (author):** a roll may already carry circumstance bonuses/penalties, and the DM's would then clash with them. A way to handle that is still to be decided.

### T-14 — Redesign the tablet character sheet
- **Status:** open
- **Reported:** 2026-12-09
- **Where:** tablet, character sheet
- **What happened:** the sheet is ugly and hard to read. Hide most of the information until something is tapped.
- **Related:** T-03 (portrait and icon), T-04 and T-06 (items layout and item card), T-10 (Nature/Survival), T-11 (skill order). The Items tab goes away and items are shown on the sheet (below).
- **Wanted, top to bottom:**
  - **Header:** portrait at top left; the name beside it, coloured by Tier; the character icon to its right. Below: race, and class with class level.
  - **Attributes:** a left column of attributes with their totals. An asterisk beside an attribute that equipment, a spell or another effect modifies. Tapping one opens the attribute pop-up (below).
  - **Skills:** a column of every skill the character has ranks in. Each skill has a letter before it (`A` aligned, `U` unaligned, `O` opposed) and its rank count after it. An asterisk before the name when a spell, ability or equipment benefits it. After the last skill, a "show all" button reveals the remaining skills, which have zero ranks. Tapping a skill opens the skill pop-up (below).
  - **Abilities:** a column listing the abilities, to the right of the skills.
  - **Items:** below everything, the character's items. The separate Items tab is removed.
- **Pop-up layouts, as given:**

```
Attribute pop-up
<H1>Strength 18 (19 base + 2 inherent + 1 equipment - 4 damage)
<H3>Attribute Check
10 dice, B+0
<Button: Test Roll> <Button: Public Roll>
<H3>Saving Throw
<B>Aligned: 4 Ranks
9 dice, B+1
<Button: Test Roll> <Button: Public Roll>

Skill pop-up
<H1>Stealth
<H3>Prowess 8 (4 attribute + 4 ranks)
7 dice, B+2  (+1 Competency + 1 guidance)
<Button: Test Roll> <Button: Public Roll>
```

- **Roll pop-ups:** the Test Roll and Public Roll pop-ups look alike. Test Roll needs no DM approval and shows "Test" on the pop-up. See T-12 for the result layout.
- **Layout (author, confirmed):** the attributes are on top, then two columns below them: skills in the left column, abilities in the right.
- **Placeholder numbers:** the numbers in the pop-up layouts are examples. "4 Ranks" shows the character's actual rank count, and likewise every other figure.
