# Rebuild characters

The rules changed a great deal after the first characters were made, so the DM
can have every Player Character remade from scratch, keeping what its player
chose before as the starting point.

## Asking for it

On the **Status** page, **Player options** has **Rebuild characters** after
the Party level. It asks *"Prompt each player to rebuild their characters?"*
and, confirmed, marks every Player Character (no NPC) to be rebuilt. Its row
then reads `Rebuilding` until its New Character steps are confirmed. A
character asked again while it is being rebuilt keeps the record it had when
first asked. There is no cancel.

Kept on the character itself, in its own data file
(`data/creatures_data_pcs.yaml`), as `metadata: rebuild: { stage, old }`: that
it is being rebuilt (`create`) and its record as it was. Nothing else
holds it, so putting that file back (e.g. `git checkout` / `git stash`) undoes a
rebuild.

## On the tablet

Only in the app. On the character's tablet — or on a Shared tablet, where a
character that must be rebuilt (or levelled up) goes before any other, whatever
is picked — the app shows **Rebuild Character** in place of everything else ([new_character.md](../tablet_design/new_character.md) → Rebuild Character):
the New Character steps ([player_creation.md](player_creation.md)) with its old
choices filled in, the tutorial's pages as on a new character
([player_creation.md](player_creation.md) → The tutorial), and no Equipment step. Its levels are a step of their own,
before Name and Confirm.

- **Name**, **race**, **class**, **Skills** (the first trained, up to the Skill
  Picks), **spells** on offer at level 1, **deity** and **domains**, and the
  **Feats** of the level-1 Feat Slots. A deity that can no longer be chosen
  (deities.yaml → `Selectable`) is left for the player to pick anew.
- **Attributes** exactly as the record holds them — its Base, which leaves out
  the Tier bonuses, items and the Tier picks. One outside the point buy's range
  costs on at the table's last step past either end, so **points remaining** can
  go below zero; Next waits until it is zero.
- What no longer exists is named on the Race step: `No longer exists: Ride`.

**Confirm** remakes the same character at level 1, then takes its levels: name, race, attributes,
Class Entry and Feats are replaced, the Tier picks emptied and a Tier set by
hand cleared. Everything else stays: items and money, hit points and
Conditions, notes, portrait and token, dice colour.
The sheet on every step already shows them: its portrait and token, and its
own Items in place of starting gear.

## Levels back

The rebuilt character is owed its old level (or the DM's level, if higher). Its
Levels step asks them as [level_up.md](level_up.md) has it. Each question starts
on the old pick, so **Next** keeps it:

- the Class: the first of its old Classes it has fewer levels in now;
- the Archetype it had; the attribute it picked at that place in its Tier
  picks;
- the Skills its old Class Entry trained, in order; the Perform of Versatile
  Performance, and Keep for a swap;
- the deity, domains and spells it had; a spell version it had, else Buy
  nothing;
- a Feat it had from the Slot's Grant, and its Choice.

Confirm takes them with the rest, and the rebuild is over.

## Routes

| Route | Who | Does |
|---|---|---|
| `POST /player_rebuild` | The DM | Marks every Player Character to be rebuilt. |
| `GET /api/creation/rebuild` | The app, for a character being rebuilt | `{ id, choices, dropped }`: the old choices in New Character's shape, and what no longer exists. |
| `POST /api/creation` | The same | Rebuilds the character in place of creating one. |

`/api/hello` answers `rebuild: true` while the character waits on its steps.
