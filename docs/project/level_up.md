# Level Up

Who levels a character in Crimson Steel, and where. What a level is made of
is *Level Up* in
[creatures_design.md](../common/creatures/creatures_design.md); the questions
it asks are the
[Level Up Stub](../common/ui/creatures_level_up_stub.md).

## Who levels a character

- **The DM** levels any Creature the Character Sheets page manages, whenever
  they like, from the **Level up** section below its sheet.
- **A player** levels their own character — the one their device is
  assigned — once the DM has granted it a level. The section then stands open
  below their sheet in a browser, and the app shows a **Level up** button at
  the top of its Sheet tab ([android_app.md](android_app.md)). Both ask the
  same questions.

## Granting a level

For a Player Character, the DM's **Level up** section carries:

- **Grant a level** — one more level for its player to take.
- **Take one back** — while a granted level has not been taken.
- **Grant every Player Character a level** — one each.

A granted level waits until it is taken, and several may wait: the section
says how many. Taking a level uses one up, whoever takes it. With none
waiting, a player is refused. Levels are taken one at a time, so a request
that arrives twice takes one level.

Grants are kept in `data/level_grants.json` (`{ "<creature id>": count }`)
and survive a restart.

## Routes

| Route | Who | Does |
|---|---|---|
| `GET /character-sheets` with `creature_id` and `lu[]` | The DM; the player, with a granted level | Asks the next question. |
| `POST /character-sheets/level-up` | The same | Takes the level. |
| `POST /character-sheets/grant-level` | The DM | `creature_id` and `amount` (`1`, or `-1` to take one back), or `everyone=1` for every Player Character. |
| `POST /api/level_up` | The app, for its Character, with a granted level | Body `{ "answers": [...] }`: answers `{ answers, summary, question, error }` — the answers that stand, the level so far, and the next question (`null` once the level can be taken). With `"commit": true` it takes the level: `{ done: true }`, or `422` with the reason. |

## Not built

- **Intelligence from an item.** A magic item that raises Intelligence, worn
  for at least a week, trains a new Skill as a higher Tier does. The app does
  not know how long an item has been worn, so Level Up counts Intelligence
  without items, Abilities or Conditions; the Skill is added in the
  Creature's data file.
- **A Tier set by hand** (`tier:`) stays as it is when the character levels.
  Only the DM changes it, in the Creature's data file.
- **An Archetype without a level.** A character already at the Archetype
  Level is asked at its next level in that Class.
- **Class picks no question covers**: the Bard's Versatile Performance
  subject. The Feat a level grants is chosen in the Feats section
  ([feats.md](feats.md)).
- **Retraining for free with Versatile Performance** (author, 2026-12-09).
  A Bard who has trained a Skill the chosen Perform now stands in for may
  swap it for another Skill at no cost, at the level that gives the ability.
  Level Up asks for it once the subject is asked for.
- Taking a level back.
