# Creatures Spell Study Stub

A Prepared Caster's day of study: changes the spell versions the shown
Creature holds, one change at a time, through *Study Spells*
(`creatures_design.md`). Sits **below the Character Sheet** on
`/character-sheets`, under the Level Up Stub and above the Equipment
Inventory Stub.

See `ui_conventions.md` for shared rules.

## When it appears

For a **real Creature** (never an `enemy_template`) with at least one
Prepared Caster Class and a change that Class could make now. A Class with
nothing to forget and nothing its points cover gets no block, and with no
block the stub is not rendered at all.

A Spontaneous Caster gets no block: it buys spell versions only when it
levels up, in the Level Up Stub (`creatures_level_up_stub.md`), and this stub
is a tool for any day.

## Viewer

DM only. The route refuses anyone else.

## Layout

A section titled **Spell study**, then one block per Class, in the Creature's
Class order:

- A heading with the Class name and the points left: `Wizard · 1 AP left`.
- One form, built from the Accessor's `spell_study` for that Class.

Options are grouped by Tier and show their cost in brackets.

- **Forget** — `Forget nothing`, then each version that could be forgotten.
- **Learn** — `Learn nothing`, then each version that could be learned.
- **Study** — submits the day's change: either choice alone, or both.

The Learn list follows the Forget choice: a version is disabled while the
points left, plus those of the version chosen to forget, do not cover it, or
while it needs the version chosen to forget. A Learn choice that becomes
disabled is cleared.

## Submitting

`POST /character-sheets/study` with `creature_id`, `class_key`, and `forget`
and/or `learn`. The page comes back to the stub. A Spontaneous Caster's Class
is refused.

A refused change shows *Study Spells*' reason in a red line under the title
until the page is next loaded; nothing else on the page reports the change —
the sheet above shows the new spells and the new points.

The stub does not advance the game clock: a Prepared Caster's day of study is
the DM's to account for.
