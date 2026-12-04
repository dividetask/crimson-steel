# Creatures Spell Study Stub

Changes the spell versions the shown Creature holds, one change at a time,
through *Study Spells* (`creatures_design.md`). Sits **below the Character
Sheet** on `/character-sheets`, above the Equipment Inventory Stub.

See `ui_conventions.md` for shared rules.

## When it appears

For a **real Creature** (never an `enemy_template`) with at least one Class
that buys spell versions with points — a Prepared Caster or a Spontaneous
Caster — and a change that Class could make now. A Class with nothing to
forget and nothing its points cover gets no block, and with no block the stub
is not rendered at all.

## Viewer

DM only. The route refuses anyone else.

## Layout

A section titled **Spell study**, then one block per Class, in the Creature's
Class order:

- A heading with the Class name and the points left: `Wizard · 1 AP left`,
  `Sorcerer · 3 Spell Points left`.
- One form, built from the Accessor's `spell_study` for that Class.

Options are grouped by Tier and show their cost in brackets, in the Class's
points.

### Prepared Caster

- **Forget** — `Forget nothing`, then each version that could be forgotten.
- **Learn** — `Learn nothing`, then each version that could be learned.
- **Study** — submits the day's change: either choice alone, or both.

The Learn list follows the Forget choice: a version is disabled while the
points left, plus those of the version chosen to forget, do not cover it, or
while it needs the version chosen to forget. A Learn choice that becomes
disabled is cleared.

### Spontaneous Caster

- **Learn** — `Choose a spell`, then each version the points left cover:
  outright (`Fire Burst (4)`), and once for each lower version it could
  replace (`Fire Burst in place of Fire Dart (3)`).
- **Learn** button — submits it.

## Submitting

`POST /character-sheets/study` with `creature_id`, `class_key`, and `forget`
and/or `learn`. A replacement sends `learn` as the new version, a `|`, and the
version it replaces. The page comes back to the stub.

A refused change shows *Study Spells*' reason in a red line under the title
until the page is next loaded; nothing else on the page reports the change —
the sheet above shows the new spells and the new points.

The stub does not advance the game clock: a Prepared Caster's day of study is
the DM's to account for.
