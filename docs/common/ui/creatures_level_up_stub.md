# Creatures Level Up Stub

One more Class Level for the shown Creature, with the picks that level asks
for, through *Level Up* (`creatures_design.md`). Sits **below the Character
Sheet** on `/character-sheets`, above the Spell Study Stub.

See `ui_conventions.md` for shared rules.

## When it appears

For a **real Creature** (never an `enemy_template`) with at least one Class
it has levels of its own in.

## Viewer

DM only. The route refuses anyone else.

## Layout

A section titled **Level up**, closed until its title is clicked, then one
block per Class the Creature levels in, in the Creature's Class order. Each
block is its own form, built from the Accessor's `level_up_options` for that
Class:

- A heading with the Class and the level it would reach: `Bard 3 → 4`.
- What the level brings, when it brings any: the Tier reached and the
  Abilities gained — `Tier 1 → 2 · Gains Versatile Performance`. When a Tier
  Override holds the Creature below the Tier the level would give it, the
  line says so in place of a Tier reached: `Tier 2 set by hand, 3 by level`.
- **Attributes** — one list per chosen bonus owed, each opening on
  `Attribute +N` (N the `Per-Tier Inherent Chosen Bonus Amount`) and
  required. The same attribute may be chosen in more than one list.
- **Purchases**, for a Spontaneous Caster's Class — the points left at the
  new level (`4 Spell Points left`) and one list per purchase: `Buy nothing`,
  then each version the points could buy, grouped by Tier, with its cost in
  brackets. A version bought in place of a lower one reads
  `Lesser Illusion, in place of Faint Illusion (1)`.
- **Level up** — submits, after a confirm naming the Creature, the Class and
  the level.

A purchase list given a version is followed by a new empty one; a list
emptied again is removed. The points left follow the versions chosen. A
version is disabled while the points left do not cover it, while another list
buys it, or while another list replaces the same lower version.

## Submitting

`POST /character-sheets/level-up` with `creature_id`, `class_key`,
`tier_picks[]` (attribute keys) and `buy[]` — each a version name, or
`<version>|<replaced version>`. The page comes back to the stub.

A refused level shows *Level Up*'s reason in a red line under the title, with
the section open, until the page is next loaded. Nothing else reports an
applied level: the sheet above shows the new level and what follows from it.

The stub cannot take a level back.
