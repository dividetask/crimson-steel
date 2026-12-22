# Level Up

Who levels a character in Crimson Steel, and where. What a level is made of
is *Level Up* in
[creatures_design.md](../common/creatures/creatures_design.md); the questions
it asks are the
[Level Up Stub](../common/ui/creatures_level_up_stub.md).

## Who levels a character

- **The DM** levels any Creature the Character Sheets page manages, one level
  at a time, whenever they like, from the **Level up** section below its sheet.
- **A player** levels their own character — the one their device is
  assigned — while it is below the level the DM set. In the app it is forced:
  **Level up** stands in for everything else until the levels are taken
  ([android_app.md](android_app.md)).

## The level the DM sets

On the **Status** page, **Player options** has:

- **Party level** — None, or 1–20.
- A row for each Player Character (no NPC): its **Level** — *Party level*,
  or 1–20, which wins over the party's — its level now, `Owes N levels`
  when it is below, and its dice colour ([dice_colors.md](dice_colors.md)).

A Player Character below its level owes the difference; a rebuilt one is owed
at least the level it had ([rebuild_characters.md](rebuild_characters.md)). One above it owes
nothing: a level is never taken back. Kept in `data/level_targets.json`
(`{ "party": 5, "players": { "<creature id>": 7 } }`); survives a restart.

## A player's levels

How each question looks: [level_up.md](../tablet_design/level_up.md).

Every level owed is asked for in turn, one question at a time, each as
*Level Up* in [creatures_design.md](../common/creatures/creatures_design.md)
asks it; after each level, every open Feat Slot is filled
([feats.md](feats.md)). The answers for all the levels are one list, so
**Back** undoes the last answer however many levels back. Nothing is kept
until the last **Level up**, which takes every level owed together; a request
that arrives twice takes them once.

The title bar names the level and the stage: *Garroth — Level Up — Level 4:
Choose Class* (then *Choose Archetype*, *Choose Attributes*, *Choose Skills*,
*Versatile Performance*, *Choose Deity*, *Choose Domains*, *Choose Spells*,
*Buy Spells*, *Choose Feats*; *Confirm* once every level is ready). Each
question carries its `stage`. A level that first takes Cleric offers only the
deities in deities.yaml → `Selectable`.

Rules the author added (2026-12-15):

- **An Archetype must be chosen** whenever one is on offer: there is no
  *No Archetype yet*.
- **Skills** are picked on New Character's Skills screen
  ([new_character.md](../tablet_design/new_character.md) → Skills): the Attributes and the
  trained Skills on the left, the Skills box on the right, the description
  below. A Set Skill is trained for its subject there (`lore_history`).
- **Spells** are picked on New Character's spell screen
  ([new_character.md](../tablet_design/new_character.md) → Spells): the spell groups, then
  the spells of the group in view. Buying is one question
  (kind `buy`): every version on offer, each with its cost, and *X in place of
  Y* as its own line for a version that replaces a lower one; tick any, the
  points left shown above. Where the level buys the lower versions first
  (Arcane Study), ticking a version ticks the lower ones of its series.
- **The Class's description** shows only what the level being taken gives,
  for a Class the character has; a new Class shows every level.

Rules the author added (2026-12-16):

- **A Tier-Up's attribute picks** are one question (kind `attributes`, with
  `bonus` and `again`): − / + on each attribute, every pick at once; a second
  pick of one attribute adds `again` (half). The DM's page asks one list per pick.
- **The recap** of the levels (*Level 4*, *Bard 3 → 4*, …) shows only once
  every question is answered, beside Level up.
- **An option list** scrolls on its own past about half the screen's height.

Rules the author added (2026-12-16, later):

- **Skills are asked only** when the level brings new ones: a new Class, or a
  Skill budget the level raises (more Intelligence, or the Class's count).
  Taking an Archetype no longer re-picks them.
- **Versatile Performance** asks which Perform stands in, then, for each
  Skill the Bard trains that the Perform covers, whether to keep it or to
  train another Skill in its place. No other Skill is picked again, and the
  Perform Skills are not touched. (The code still has the Bard pick its
  whole list anew: [open_items.md](open_items.md).)
- **A Tier-Up's attributes** read *score (base +N Tier +M Chosen)*: the base
  without any Tier bonus, the whole Tier bonus after the level, and every
  chosen bonus with the picks so far.
- **Spells** ~~everywhere are tiles, three to a row: the spell's icon, its
  name under it, highlighted once picked~~ — the spell screen shows spell
  groups as tiles and their spells below ([new_character.md](../tablet_design/new_character.md) → Spells). A Feat's spell choice
  keeps its spell tiles.
- On a rebuild, the sheet keeps the character's portrait, token and Items on
  every level's question too.

Rules the author added (2026-12-14):

- **A new Class** picks its Skills afresh (the *Multiclass Skill Pick
  Formula*'s count), even Skills another Class trains: ranks are summed over
  Classes, so each Class adds its own. A Class levelled again keeps the
  Skills it picked before.
- ~~An Archetype re-picks its Skills~~ — dropped.
- **Versatile Performance** — see *2026-12-16, later* above.

Rules the author added (2026-12-16, second round):

- **Feats** are asked one at a time, for each open Slot in turn, each named
  by its kind (`Arcana Feat`) — see [feats.md](feats.md).
- **Buy Spells** ~~lists the versions by Tier (`Tier 0`, `Tier 1`, …), three
  tiles to a row~~ lists the versions under their spell group (author,
  2026-12-18). On a rebuild the old spells start ticked even when they
  cost more than this level's points; the counter then shows a negative
  number until enough are unticked.
- **No page scrolling** — see [new_character.md](../tablet_design/new_character.md) → Frame.

## Routes

| Route | Who | Does |
|---|---|---|
| `GET /character-sheets` with `creature_id` and `lu[]` | The DM | Asks the next question. |
| `POST /character-sheets/level-up` | The DM | Takes the level. |
| `POST /player_levels` | The DM | `party` (blank for None), or `who` and `level` (blank for Party level). |
| `POST /api/level_up` | The app, for its Character, while levels are owed | See [android_app.md](android_app.md) → API. With `"commit": true` it takes every level owed: `{ done: true }`, or `422` with the reason. |

## Not built

- **Intelligence from an item.** A magic item that raises Intelligence, worn
  for at least a week, trains a new Skill as a higher Tier does. The app does
  not know how long an item has been worn, so Level Up counts Intelligence
  without items, Abilities or Conditions; the Skill is added in the
  Creature's data file.
- **A Tier set by hand** (`tier:`) stays as it is when the character levels.
  Only the DM changes it, in the Creature's data file.
- **Versatile Performance for a Bard that has it already**: the Perform is
  asked only at the level that gives the ability.
- Taking a level back.
