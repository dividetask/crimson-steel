# Scenes

A **Scene** is a kind of note (a Chronicle Entry of type `scene`, [chronicle_design.md](../common/chronicle/chronicle_design.md)) for a place or moment the DM brings the party to. It holds:

- a **title**, a **picture**, the **player text** and the **DM text**, like any note;
- the **NPCs and monsters** in it, each with a **count** (*Goblin ×3*) and **Shown** or **Hidden** ([Hidden creatures](#hidden-creatures));
- a **map** (an Atlas Map; optional).

Like other notes it belongs to a Chapter and is **active** or not. A new Scene is active and **private** (`shared` false).

## Making a Scene

The web **Notes** page has a **Scenes** section for the DM, between DM Notes and Characters of Interest, with an **Add Scene** form under it: title, chapter, player text, DM text, picture, a row per NPC or monster (a creature, its count and Shown / Hidden; empty rows are ignored, and two rows of the same creature and choice are added together), and the map. Each Scene's card shows its creatures and map; **Edit** changes all of it. The creatures offered are the NPCs, then the monster templates grouped by their category (`category:<key>` tag, named as on the roster sidebar; untagged ones under *Other*), each group by name.

## Bringing the party to a Scene

In the **Social Encounter** Phase the DM picks the Scene, or **None**:

- **Web** — a **Scene** dropdown beside the Phase dropdown, shown while the Phase is Social Encounter. It lists *None* and the active Scenes (plus the current Scene if it has since been made inactive).
- **DM tablet** — picking **Social Encounter** in the Phase list asks which Scene: *None* or an active Scene, the current one ticked. Picking it again while already in a Social Encounter switches Scene. During a fight it asks *End combat?* first.

Picking a Scene:

1. ends any fight under way and sets the Phase to Social Encounter;
2. makes the Scene **public** (`shared` true) — it stays public afterwards;
3. **replaces the encounter's creatures**: every Combatant but the Player Characters is removed (a monster spawned from a template is deleted with it, as the roster's − does), then each of the Scene's creatures joins *count* times — a monster template spawns that many, an NPC is added that many times — hidden when its row is Hidden;
4. makes the Scene's map the **Active Map**, when it has one;
5. clears the **Recent Action** on every tablet, as a turn ending does. A public roll made in another Scene is never shown as one.

If combat is then started, those creatures are in it.

Picking **None** clears the current Scene and the Recent Action, and changes nothing else: the Social Encounter then has no Scene card. Moving to another Phase clears nothing: the Scene, creatures and map stay as they were, and the Scene shows again when the Phase is back to Social Encounter (an older app that sends no Scene leaves it as it is).

## Hidden creatures

A creature the players do not know is there (author, 2026-12-18): the fox lurking in the glade. Its Scene row is **Hidden**, so it joins the encounter hidden. Only Social Encounters hide anyone: **Start Combat** shows every creature, and none can be hidden during a fight.

The players' tablets get no sign of it, nor of how many there are:

- it is left out of the turn order, the targets (a Spell's, an Item's, a throw's, **Give**), and the map (its Token is not sent);
- a request aimed at it is refused (*choose a target*), as for a creature that is not there;
- an action it takes, or that is aimed at it, is not shown — not as Recent Action, in History or as an action card — to a player with no part in it; one it is aimed at, or who is asked to roll in it, sees it as usual;
- damage done to it without an action (Burning) is not shown either.

A **public group check** against it (Perception / Disguise, …) asks each player only for their roll: the card reads *Perception check* — no *against*, no *Succeeded against …* — and so does the Roll Log and History. Against a hidden creature and a shown one, only the shown one is named. Only the DM sees the creature's roll and who beat it.

The DM sees it everywhere, marked *(hidden)* (the DM tablet's turn order, targets, *Act for* chips and group-check NPCs; the web Combat Tracker), and changes it:

- **Web** — in a Social Encounter, the Encounter page's **Creatures** panel lists every creature but the Player Characters with **Hide** / **Show**; the Combat Tracker has the same button until Start Combat.
- **DM tablet** — **Adjust a creature** → *Hidden from players (0 no, 1 yes)* (out of a fight, never a Player Character).

What it did is not rewritten: showing a creature later does not name it in an earlier check or bring back its earlier actions, and hiding one leaves what the players already saw.

## What the tablets show

In a Social Encounter with a Scene, the first tab (titled *Encounter*) of every tablet shows the Scene card under the Sky bar, with its map when it has one, and the DM tablet's card also the DM text ([social_encounter.md](../tablet_design/social_encounter.md)). Once public, a Scene is listed on the tablet's **Notes** tab like any other note.

## Group checks

Out of combat the DM tablet runs group checks ([dm_tablet.md](../tablet_design/dm_tablet.md) → Group checks). What each setting means:

| Setting | Choices |
|---|---|
| **Silent / Public** | Silent rolls everyone at once on the server; only the DM sees it. Public asks each player picked to roll on their tablet. |
| **First row** | **All** (everyone in the encounter), **All PCs** (the default), **All NPCs**, or the Player Characters and NPCs picked. |
| **Second row** | **None**, or the Player Characters and NPCs picked. Picking any turns the Skills into opposed pairs. A creature in both rows rolls in the first only. |
| **Circumstance** | **−** / **+**. It applies to the first row's rolls; its inverse applies to the second row's (+2 to the first is −2 to the second). |
| **Skills** | Perception, Sense Motive, Investigation, Appraisal, Lore. **Lore** asks which Lore; a player without it rolls Lore (Untrained). |

**With a second row** the Skills are opposed pairs, the first row's Skill first: Deception / Sense Motive, Sense Motive / Deception, Disguise / Perception, Perception / Disguise, Intimidate / Sense Motive, Sense Motive / Intimidate, Stealth / Perception, Perception / Stealth, and Any / Any (which asks the DM for both Skills). Either row may hold Player Characters, NPCs or both. The row named by the active Skill (Deception, Disguise, Intimidate, Stealth) makes the check; Any / Any has the first row make it. Each creature in the first row is matched against each in the second: the checking side's DoIS minus the other's, a success at the Default Success Threshold ([check_resolution_design.md](../common/check_resolution/check_resolution_design.md) → Opposed Checks).

**NPCs roll last.** In a public check the NPCs roll on the server once every player picked has rolled, with no button. Until then the DM tablet offers **Roll for \<n\> players**, which rolls the rest on the server; the NPCs follow. A check with no players rolls its NPCs at once.

**On a player's tablet** a public check is a card under *Checks from the DM* ([cards.md](../tablet_design/cards.md) → Checks from the DM). Until it is rolled the player's box shows only the vitals and the check. For a Lore check the player sees only *Lore check*, the dice and the outcome — never the Lore, the TN or the bonuses.

**Afterwards.** The DM tablet shows the newest group check only, every roll and match, until the next check replaces it. A player's tablet shows each check still to roll, else its newest rolled one. Each player's roll goes into the Roll Log, so it is in the DM Page's Roll Log and every tablet's History. The dice are small, twelve to a row, so a whole check fits on the screen.

**Dismiss.** Each card has a **Dismiss** button. On the DM tablet it ends the check for everyone; on a player's tablet it takes the check off that tablet only (a part not rolled stays unrolled, and no longer holds the NPCs back). A Phase change and loading a save point ([pending_issues.md](pending_issues.md)) end every check; their rolls stay in the Roll Log.

## Data

- Chronicle Entry, `entry_type: scene`: `scene_creatures` (list of `{ creature_id, count, hidden }`) and `map_id` (Atlas Map ID or null).
- Encounter Combatant: `hidden` (true while hidden from the players; false for everyone once combat starts).
- `POST /encounter/set_hidden` `combatant_id`, `hidden` (`1` hide, `0` show) — the web Hide / Show. The DM tablet sets it with `POST /api/dm/adjust/:combatant_id` `{ values: { hidden: 0 | 1 } }`.
- Encounter state: `current_scene_id` (Entry ID or null).
- `GET /api/initiative`: `scene` — `{ id, title, image, body, dm_body, map }`, only in a Social Encounter with a Scene; `dm_body` on the DM tablet only, `map` only when the Scene has one. The DM tablet also gets `scenes` (`[{ id, title }]`) and `scene_id`.
- `POST /api/dm/phase` `{ phase: "social", scene_id }` — `scene_id` null for None; 404 for an unknown or inactive Scene. Without the `scene_id` key the Scene is left as it is.
- `POST /encounter/set_scene` `scene_id` (`none` for None) — the web picker.
