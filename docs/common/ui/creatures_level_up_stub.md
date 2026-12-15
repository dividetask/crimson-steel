# Creatures Level Up Stub

One Class Level for the shown Creature, asked for one question at a time,
through *Level Up* (`creatures_design.md`). Sits **below the Character
Sheet** on `/character-sheets`, above the Spell Study Stub.

See `ui_conventions.md` for shared rules.

## When it appears

For a **real Creature** (never an `enemy_template`).

## Viewer

Whoever the consuming project lets level the Creature; the routes refuse
anyone else.

## Layout

A section titled **Level up**. For the DM it is closed until its title is
clicked or a question has been answered; for anyone else who may level the
Creature it is open.

The answers given so far decide the next question, so the stub holds no rule
of its own. Each page shows what the level is so far — a line for each thing
settled — then one question:

1. **Which Class gains the level?** — each Class the Creature levels in, with
   the level it would reach (`Bard 3 → 4`), then under **A new Class** each
   Class it could add (`Fighter 1`).
2. **`<Class>` Archetype** — when the level lets the Class Entry take one: its
   Class's Archetypes, after `No Archetype yet` unless one must be taken.
3. **Attribute +N** — once for each chosen bonus owed
   (`Attribute +2 (1 of 2)`); N is the `Per-Tier Inherent Chosen Bonus
   Amount`. The same attribute may be given each time; one given already
   on this Tier-Up is listed with the smaller gain a second pick brings
   (`Charisma +1`).
4. **`<Class>`: N new Skills** — once for each Class Entry owed Skills: every
   Skill the entry does not train, grouped by the rate its Class advances it
   at. A Set Skill is always listed; choosing one is followed by
   **Which `<Set Skill>`?**, answered with a typed name. A Class Entry that
   took an Archetype with the level is asked **`<Archetype>`: N Skills**
   instead: every Skill, those it trains first under **Trained now**, ticked.
   **Versatile Performance** — when the level gives it: each Perform the
   Creature trains that stands in for Skills, with them
   (`Perform (Dance) (Acrobatics, Evocation)`); then **Swap `<Skill>`?** for
   each Skill the entry trains that the Perform covers, `Keep <Skill>` first.
5. **Deity**, then **N domains** — those the deity favors first — then
   **N spell series**, for a Class that picks them and has none.
6. **N Tier T spells** — once for each Tier a Class that learns a count of
   each Tier is short of.
7. **Buy a spell — N Spell Points left** (or `Arcane Study Points`) — for a
   Class that buys with the level, asked again after each purchase until
   `Buy nothing` (then `Buy nothing more`) is chosen or the points buy
   nothing. Each version carries its cost in brackets, grouped by Tier; one
   bought in place of a lower version reads
   `Lesser Illusion, in place of Faint Illusion (1)`.

The lines above the question read as the answers do: the Class and its level,
`Archetype: Berserker`, the Tier reached and the Abilities gained
(`Tier 1 → 2`, `Gains Versatile Performance`), `Attributes: Charisma +4`,
`Bard trains Stealth`, the deity with its domains, the spell series, the
spells picked, the versions bought. When a Tier Override holds the Creature
below the Tier its level would give it, the Tier line says so instead:
`Tier 2 set by hand, 3 by level`.

A question with one answer is a list. One with several is a set of
checkboxes that lets through exactly the count asked for and shows it
(`2 of 3`). **Next** goes on; **Back** drops the last answer.

With nothing left to ask, **Level up** takes the level, after a confirm
naming the Creature.

## Submitting

A question is answered with `GET /character-sheets`, carrying `creature_id`
and every answer so far, in order, as `lu[]`. Several answers to one question
go as `pick[]` with `many=1`, and count as one answer, joined by `;`. A
version bought in place of a lower one is `<version>|<replaced version>`;
`none` answers `No Archetype yet` and `Buy nothing`.

`POST /character-sheets/level-up` with `creature_id` and `lu[]` takes the
level. The page comes back to the stub.

An answer that does not stand — not one of the choices, the wrong count, or
picks *Level Up* refuses — shows the reason in a red line under the title,
and the question is asked again with the answers before it kept. Nothing else
reports an applied level: the sheet above shows the new level and what
follows from it.

The stub cannot take a level back.
