# New Character (app)

A player builds their own level-1 Player Character on the app. The DM's
browser wizard ([character_creation_stub.md](../common/ui/character_creation_stub.md))
is separate and unchanged.

## Starting it

On the Status page's device table the DM picks **New character** for a device
([device_assignment.md](device_assignment.md)). The device's record carries
`new_character: true` and no Character; `/api/hello` answers
`new_character: true`, and the app shows the New Character screen in place of
its tabs. Picking anything else for the device ends it.

## The screen

The title bar names the step: *New Character — Choose Race*, *Choose Class*,
*Choose Attributes and Skills*, *Choose Feats*, *Choose Deity*, *Choose
Spells*, then each level's stage (*Level 2: Choose Class*), *Choose
Equipment*, *Choose Name*, *Confirm* (*Rebuild Character — …* for a rebuild). Every step after Race names the race at its top, and every
step after Class the race and class (*Forest Gnome Sorcerer*).

**Back** and **Next** (**Confirm** on Review) float at the bottom left of every step, in a box that
hides what scrolls under it. Back is greyed out on the first step. Every choice
is kept when going back, in the app's memory only: closing the app's process
or restarting the tablet loses it. The player's name is not asked for (author,
2026-12-11: players would enter their character's name); the DM is to add it
later, which is not built yet.

**A box that scrolls on its own** shows ▲ at its top while more is above and ▼
at its bottom while more is below.

**No list runs off the screen:** a list of races, classes or Feats scrolls on
its own past about half the screen's height, and a Feat's choice list (its
spells) past about a third, so the description below stays in view.

**Race, Class and Skills are drawn on the character sheet** (the sheet's own
code, so they follow it when it changes): its top, with the portrait and token
stand-ins, the name and the *Tier 1, Level 1 Hill Dwarf Wizard* line, Speed,
Initiative, Perception and the vitals, worked out by the server from the
choices so far (`POST /api/creation/preview`). The name reads **Unnamed**
until given: tapping it asks for it (the Name step shows what was entered).
Until a race and a class are both chosen, each number is the lowest any race
or class not chosen yet could give, and its pop-up is off. In the Attributes'
place, one line each: the short name (STR), − / + within the point buy (from
the first step on), what the next + costs (*(cost 2)*, blank at the most), the score with every bonus in it, then what it is made of,
*11 (9 Base +1 Tier +1 Race)*: the base plain, a bonus in green, a penalty in
red; the points remaining above them. In the Conditions' place, the step's
list. Spells and Items are not shown.

1. **Race.** The playable races beside the Attributes. Below, at full width,
   the picked race's description, size, speed, adjustments and abilities; an
   ability that gives a Feat Slot lists the Feats it offers by name, separated
   by commas.
2. **Class.** The classes beside the Attributes. Picking one bolds and tints
   the Attributes of its good saves, and shows below, at full width, its
   summary, good saves, armor and weapons, and every ability by level, each
   with its description; one that gives a Feat Slot lists its Feats by name.
   Below, the class's Archetypes, one column each with its summary
   (`class_descriptions.yaml`); tapping one shows the abilities it adds by
   level. None can be chosen yet: an Archetype comes at level 3. Next confirms
   the class.
3. **Skills.** The left column holds the Attributes and under them the
   **Trained Skills**; the right column one **Skills** box exactly as tall as
   the left column, which scrolls on its own; the description runs the full
   width below both. A box that scrolls on its own fades at an edge with more
   past it and keeps its scrollbar showing. The Skills box holds **Recommended** first: the class's list
   (character creation config → *Recommended Skills*) and its required Skills,
   marked *(required)*, plus every Skill of the character's highest Attribute,
   less any recommended Skill of the lowest that isn't required (ties count;
   with every Attribute equal, neither applies). The list follows the
   Attributes as they change. A Set Skill there reads *Lore (any)* and opens
   its list; a Set Skill brought in by the Attribute is listed once, as
   *Profession (any)*, never by each of its subjects. Under it, **All**: every Skill the class can train. Every
   Skill list — Recommended, All, the Trained Skills, and the sheet's own
   Skills — is A–Z by name (a Set Skill by its own name, *Lore (History)* under
   L); the category shows only in the shade. Each Skill's shade shows its category for the class: Aligned a
   little brighter and bold, Opposed a little dimmer and smaller. A Set Skill's subject
   has the shade of its own category (the class's `skill_rates`): a Cleric's *Lore (Religion)* is Aligned where
   its other Lores are not. The toggle
   before a Skill trains it; more may be trained than allowed (Remaining goes
   negative). Under the Attributes: *5 Remaining (3 Class + 2
   Intelligence)*, then each trained Skill as the sheet lists it, its A / U / O
   first, with its Prowess where the sheet has its dice, then a gap and its
   parts: *Athletics 4      (1 + 3)*,
   Prowess (ranks + Attribute modifier), from the server's preview; its toggle
   untrains it. Below, the description of the Skill tapped
   last (else the first trained): its name as a heading, its Attribute, its
   category as a smaller heading with the category's text beside it (*Aligned
   Skill — Aligned skills synergize with your class…*, the heading in the
   colour of its A / U / O letter), then *Prowess* with the number and how it
   is worked out, in words read from the formulas (*Prowess 4   (5 × level / 3,
   rounded down) + ((Wisdom − 10) / 2, rounded down)*; catalog → `prowess`),
   then *Description*,
   a heading in the same style, before the Skill's description; its Attribute is tinted.
   A Class with advice (character creation config → *Skill Choice Advice*:
   the Bard's on choosing performance types) shows it in a box above the
   description, here, on level up and on a Spot Check — nowhere else. A Bard
   looking at a Perform type also sees, under its description, the Skills it
   stands in for with **Versatile Performance** and its own **Spells** (those
   that name that performance), each with its general description, not each
   Tier's (catalog → `perform_details`). A Set Skill (Craft, Game, Lore,
   Perform, Profession) has one row; its toggle lists its Defined Skills not
   yet taken plus **Custom…**, which asks for any subject. A Class's required
   Skills (character creation config → *Required Skills*: Wizard Arcana,
   Sorcerer Evocation, Druid Druidic, Cleric Invocation, Bard any Perform, Rogue
   Perception) are trained on arrival and can't be untrained (their toggle is
   greyed). A required Set Skill holds a *Perform (choose one)* place among the
   trained Skills until one is picked from it; the last Perform left can't be
   untrained, but with two either may go. They count against the Skill Picks.
   Changing Class drops the Skills the old one added. One Craft, Game or
   Profession Skill is free (character creation config → *Optional Skill*):
   once one is trained the line reads *0 Remaining (3 Class + 2 Intelligence +1
   optional)*. Next needs every attribute point spent and Remaining at exactly
   0; tapping it while greyed flashes red whichever of *points remaining* and
   *Remaining* is not yet 0.

From Feats on, the steps are their own pages again, under the race and class
picked (*Forest Gnome Sorcerer*).

4. **Feats**, when the race, class or Skills give a Feat Slot
   ([feats_design.md](../common/feats/feats_design.md)). Each Slot lists its
   Feats on the left half of the screen; one whose Prerequisites are not met is
   greyed out with the reason. A Feat that asks for a choice (a Spell, a Skill,
   an Attribute…) asks on the right half once taken; a Spell choice shows the
   spell tiles, its box as tall as the Feat list beside it. In a Slot of one, tapping
   another Feat swaps it for the one taken. Below, the description of the last
   Feat tapped, or of the last Spell tapped in a choice. A Slot whose list is
   empty is left out. A Slot is headed by its name (*Wood Elf Bonus Feat*); a count (*1 of 2*)
   follows only when it takes more than one. Next needs every Slot filled and
   every choice made.
5. **Deity**, for the Cleric: the deities, then the domains below them, each
   in four columns. Only the deities in deities.yaml → `Selectable` (Karthak
   and Kesser for now) can be chosen; the rest are red and struck through,
   and a tap only shows their description. The chosen deity's favored domains come first in bold,
   then the rest, then the forbidden ones in red (shown, never picked). Under
   each domain, its ability (its Channel Divinity), struck through unless the
   chosen deity favors the domain. Below both, the description of whichever
   deity or domain was tapped last: a deity's favored and forbidden domains,
   its unique ability (its level-4 Channel Divinity, when it has one) and its
   lore; a domain's description starts with the chosen deity's lines, then the
   domain's ability (struck through the same way), definition and spells. Next needs a
   deity and every domain.
6. **Spells**, for a class that picks them at level 1: spell points (Bard,
   Sorcerer), Arcane Study (Wizard), or spell series from the class and the
   chosen domains (Cleric). Next needs every point or pick spent. The same
   screen serves level up and the Spot Check (author, 2026-12-18):
   - At the top, what is left to spend (*3 of 5 spell points remaining*).
   - Below, a box that scrolls on its own holding every **spell group** (a
     series: *Healing Word*) as a tile, three to a row: its icon (catalog →
     `spell_icons`), its name in the Tier Color of its lowest version, gold-
     framed once any of it is picked (*2 picked* under a group whose versions
     are picked one by one). Tapping a group picks nothing: it only changes the
     group shown below. The first group with a pick, else the first group, is
     shown to start with.
   - Below that, every spell (version) of the group in view, lowest Tier
     first, each with *Tier 2 — Standard Healing Word* in its Tier Color (a
     Tier above the character's marked with the level that opens it:
     *(Unlocked Cleric Level 4)*, catalog → `tier_levels`), its cost, its
     school, range, duration, action and save, and its text
     (`GET /api/creation/spell_versions?name=`). A picked one is gold-framed.
     A spell that takes a minute or longer to cast says in red: *You can
     already cast this spell using a ritual. Choosing this spell will allow
     you to cast it without spending gold*.
   - Tapping a spell picks by the caster type
     ([creatures_glossary.md](../common/creatures/creatures_glossary.md)):
     - **Divine Caster** (Cleric): any version picks or drops the whole
       series.
     - **Prepared Caster** (Wizard, Arcane Trickster): a version and every
       lower version of its series; dropping one drops it and every higher
       version.
     - **Spontaneous Caster** (Sorcerer, Bard, and the Bloodrager, which
       knows a number of each Tier): just that spell.
     - A Mystic Theurge picks twice: as a Divine Caster, then its arcane
       spells as a Prepared Caster.
   - A Feat's spell choice keeps its own tiles (Feats, above).
7. **Levels**, when the character starts above level 1: the party's level
   (Status → Player options), or a rebuilt character's own level if higher
   ([level_up.md](level_up.md), [rebuild_characters.md](rebuild_characters.md)).
   Each level is asked here exactly as a level up asks it, on the same
   screens, with its own Back and Next: Back before the first question goes
   to the step before, Next after the last to the next step. Coming forward,
   the answers given before are offered again; coming back, it opens at the
   last question. The levels are taken only on Confirm, and Review shows the
   sheet they leave (`POST /api/creation/levels`).
8. **Equipment.** Armor, shield, melee weapon and ranged weapon, and an
   instrument for a Bard: only non-magical items the class is proficient with,
   or none, three to a row. Below, the starting gear the character also gets,
   also three to a row.
9. **Name.** The character's name, filled in if given on the sheet. The keyboard
   starts with Shift on, and spaces at either end are dropped. A name is at most
   40 characters of letters, numbers, spaces, apostrophes, hyphens and periods;
   the server refuses any other (see *What the server checks*).
10. **Review.** The finished sheet exactly as the character sheet draws it
   (the sheet always keeps the portrait's third and the token's square; with no
   picture each holds what the map draws for a token without one, a grey disc
   with the name's first letter),
   its Items section included (the picked equipment equipped, the starting
   gear carried, each with its icon; tapping one shows its card, with no
   actions), then anything still missing. Confirm creates the
   character, gives it its items, and assigns the device to it; the app then
   opens on its tabs.

## No page scrolling

From the first step to Equipment, and on every level-up question, the screen
itself never scrolls (author, 2026-12-16). It is held to the screen's height:
each box that can run long (a list, the Attributes, a Feat's spells, the
description) scrolls on its own, with ▲ / ▼ while there is more, and the
description box keeps a fixed place at the bottom, whatever is picked above
it. Spell screens list their versions by Tier under a `Tier N` heading, three
tiles to a row, so a series no longer takes a row of its own.

## Configuration

| File | Provides |
|---|---|
| `creatures/character_creation.yaml` | `Player Attribute Allocation` (starts at 9, 15 points, 7–16), `Required Skills`, `Recommended Skills`, `Optional Skill`, `Skill Category Descriptions`, `Skill Choice Advice`, `Starting Gear`, `Instruments`. |
| `creatures/race_descriptions.yaml` | Each playable race's description. |
| `creatures/class_descriptions.yaml` | `armor_proficiencies`, `weapon_proficiencies`; an Archetype's `summary`. |
| `equipment/equipment_config.yaml` | Each weapon's `proficiency` (simple or martial). |

A new Player Character is Tier 1 at level 1 (the `player_character` Tier
Breakpoints), so every Attribute gets the Tier 1 inherent bonus.

## Routes

Only a device marked New character; any other gets `409 not creating`.

| Route | Does |
|---|---|
| `GET /api/creation` | The catalogs: point buy, races, classes (features, skill groups, spell selection, equipment options, starting gear), skills. |
| `POST /api/creation/preview` | Body `{ "choices": {…}, "answers": [...]? }`: `{ errors: { step: [...] }, sheet, feat_slots, levels_owed }` — what each step still lacks, the sheet once race and class are chosen (with `answers`, as the levels leave it), the Feat Slots with their options, and the levels past 1 owed. Not a change: live updates are not told. |
| `POST /api/creation/levels` | Body `{ "choices": {…}, "answers": [...] }`: where the levels' answers lead, as `POST /api/level_up` answers. Not a change. |
| `POST /api/creation` | Body `{ "choices": {…}, "answers": [...] }`: creates the character, takes its levels and assigns the device: `{ id }`, or `422` with the first error. |

`choices`: `player`, `name`, `race`, `class`, `attributes` (base scores),
`skills`, `feats` (`[{ feat, grant, choice }]`), `spells`, `deity`, `domains`, `equipment`
(`armor`, `shield`, `melee`, `ranged`, `instrument`).

### What the server checks

Nothing a device sends is used as it comes (`PlayerCreation.clean`): every
value is read as one line of text without control characters, cut to 80
characters, and a list to its first 100 entries.

- **Name:** at most 40 characters; letters, numbers, spaces, apostrophes,
  hyphens and periods only. A name that fails is an error on the Name step, and
  the preview's sheet reads **Unnamed** rather than showing it.
- **Skills:** each a Skill of the catalog, or a subject of a Set Skill written
  `family_subject` in lower-case letters, digits and underscores, and one of
  the family's own subjects when it has any (Lore, Perform). Any other is
  named under *Unknown skills* and left out of the previewed sheet.
- **Domains:** each a domain of the catalog.
- Race, class, deity, spells, Feats and equipment are checked against what the
  catalog offers.

## Not built

- **The Cleric's deity's favored weapon** is not offered: deities name no
  weapon yet.
- **A Wizard's spellbook** is not among the starting gear.

The same steps rebuild an existing character, its old choices filled in: [rebuild_characters.md](rebuild_characters.md).
