# First Tab: Social Encounter

The first tab while the Phase is Social Encounter, titled **Encounter**. Out of
combat is combat without initiative: everyone acts at once and pays from the
Combat Pool; Main Actions are not counted; every way the DM passes time gives
every Combat Pool back. Notation: [README.md](README.md). Data:
`GET /api/initiative`.

## Player's tablet

```
┌────────────────────────────────────────────────┐
│ (title bar and tabs: frame.md)                 │
├────────────────────────────────────────────────┤
│╭──────────────────────────────────────────────╮│
││  ☀①         The Gilded Stag②        12 Mar③  ││  pinned
│╰──────────────────────────────────────────────╯│
├────────────────────────────────────────────────┤
│ ╭────────────────────────────────────────────╮ │
│ │ The Gilded Stag④                           │ │
│ │ ┌──────┐ A low tavern, smoke curling from  │ │
│ │ │  ▣⑤  │ the hearth. Kael sits alone by    │ │
│ │ └──────┘ the fire.⑥                        │ │
│ │ ┌────────────────────────────────────────┐ │ │
│ │ │              (map)⑦                    │ │ │
│ │ └────────────────────────────────────────┘ │ │
│ ╰────────────────────────────────────────────╯ │
│ ╭────────────────────────────────────────────╮ │
│ │ Olga: Sense Motive check — Success⑧        │ │
│ ╰────────────────────────────────────────────╯ │
│ ╭────────────────────────────────────────────╮ │
│ │ HP        30 / 40 +3   Mana      5 / 8     │ │
│ │ Toxicity   2 / 36      Combat Pool 14 / 18⑨│ │
│ │ Damage: Minor 4, Moderate 2                │ │
│ │ Bleeding 3                                 │ │
│ ╰────────────────────────────────────────────╯ │
│ SKILL CHECKS⑩                                  │
│ [Knowledge][Observation][Social][Physical]…    │
│ CASTING⑪                                       │
│ ╭────────────────────────────────────────────╮ │
│ │ Casting Faint Hearsay, until 10:17         │ │
│ ╰────────────────────────────────────────────╯ │
│ (the action panel: action_panel.md)⑫           │
└────────────────────────────────────────────────┘
```

No bottom bar.

### The second box

Under the Scene card and the Recent Action, the first of these that applies:

| # | Shows | When |
|---|---|---|
| 1 | **Approval Request** ([cards.md](cards.md)) | DM tablet: something waits on the DM. |
| 2 | **Pending Roll** or **Pending Choice** ([cards.md](cards.md)) | A step waits on this tablet. |
| 3 | The player's own box: ⑨, Checks from the DM, Loot, ⑩, ⑪, ⑫ | Otherwise. |

While a check from the DM is still to roll, the player's own box stops after
it: only the vitals and the check.

## Elements

| # | Element | Text | Style | Data | Tap | Shown when |
|---|---|---|---|---|---|---|
| ① | Sky bar: the sun or moon | The time is never written. The bar is a sky, 72 dp tall, 10 dp corners: night blue `rgb(14,20,46)` blending to day blue `rgb(74,128,196)` as the sun rises, reddening (`rgb(190,90,60)`, up to 60 %) within 90 minutes of 06:00 and 18:00. The sun (`rgb(255,214,92)`), a 9 dp disc, and the moon (`rgb(226,232,240)`), a crescent cut from a 9 dp disc, travel an arc from the bottom left, over the top middle, to the bottom right: the sun tops it at noon, the moon at midnight; each is up twelve hours, so at 06:00 and 18:00 they sit in opposite corners. | — | `clock.minute` | — | Always |
| ② | Title | The Scene's name, else the Phase's | 20 sp Text bold, black shadow, centred | `clock.title` | — | Always |
| ③ | Date | `<date>` | 12 sp Text, shadow, right, 10 dp in | `clock.date` | — | Always |
| ④ | Scene title | `<title>` | 20 sp Gold bold | `scene.title` | — | A Scene is picked ([scenes.md](../project/scenes.md)) |
| ⑤ | Scene picture | A square a quarter of the card's width, cropped to fit | — | `scene.image` | Full-screen picture | The Scene has one |
| ⑥ | Scene text | The player text | 16 sp Text, beside ⑤ | `scene.body` | — | Always with a Scene |
| — | DM text | *DM* (13 sp Dim bold), then the DM text (15 sp Dim), under ⑥ | | `scene.dm_body` | — | DM tablet |
| ⑦ | Scene map | The Active Map as players see it ([action_panel.md](action_panel.md) → Picking a target); nothing to pick | — | `scene.map` | Pinch, drag | The Scene has a map |
| ⑧ | Recent Action | [cards.md](cards.md) → Recent Action | | `latest` | — | When there is one |
| ⑨ | Vitals | Two to a line: *HP* `cur / max` (+ ` +N` temporary HP; Red under half), *Mana* `cur / max` (with Mana), *Toxicity* `cur / threshold` (Red at the threshold), *Combat Pool* `left / max` (less pending actions). Under them, 13 sp, only when there are any: *Damage: Minor n, Moderate n, Major n* (each in its colour: `#FCA5A5`, `#EF4444`, `#B91C1C`); Ability Damage (Amber); Afflictions with Potency (Red); Effects (Gold). | Card; label 14 sp Dim, value Body bold | `downtime.vitals` | — | The Character is in the encounter |
| — | Checks from the DM | [cards.md](cards.md) → Checks from the DM | | `group_checks` | | A public group check for this player |
| — | Loot | *Loot* below | | `loot` | | Looting Phase |
| ⑩ | Skill checks | *SKILL CHECKS*, then one button per Skill Category, all in one row | Section; big buttons, 14 sp; the open one filled | `skill_categories` | Opens / closes that category's list (below) | Player's tablet; never on the DM tablet |
| ⑪ | Casting | *CASTING*; one line per Long Cast under way: *Casting \<Spell\>, until \<time\>* | Section; card, Body | `downtime.casting` | — | A Long Cast under way |
| ⑫ | Action panel | Without Move and the Five-Foot Step ([action_panel.md](action_panel.md)); an attack or maneuver resolves as in combat, and only the DM's phase change starts a Combat | | `options` | | The Character is in the encounter |

A Character not in the encounter reads *Not in the encounter.* (16 sp Dim)
after the vitals' place, and nothing more.

### Skill checks

A tap on a category opens its list under the row:

```
SKILL CHECKS
[■Knowledge■][Observation][Social][Physical]
╭──────────────────────────────────────────────╮
│ Arcana                             5d  +2    │
│ History                            4d  +1    │
│ Lore (any)                                   │
│ Religion                           3d  +0    │
╰──────────────────────────────────────────────╯
```

Each Skill: its name (Body; Text bold when trained, Dim when not) and *\<dice\>d
\<±bonus\>* (14 sp, same colour). A tap opens the roll window with it
([rolling.md](rolling.md)). A category holds the Perform, Craft, Game and
Profession Skills the Character has. Knowledge and Observation hold one **Lore
(any)** in place of every Lore, with no dice: the player never says which Lore;
it is always public; the DM picks the Lore to approve it; the player sees only
*Lore check*.

### Loot

```
LOOT
╭──────────────────────────────────────────────╮
│ Longsword                  ( Claim ) ( Give )│
│ Arrow  ×20                 ( Claim ) ( Give )│
│ [■■■■■■■■■■■■■■■■ Loot (1/3) ■■■■■■■■■■■■■■■]│
╰──────────────────────────────────────────────╯
```

Each item: `<name>` (+ *  ×N*), **Claim** and **Give** (pills). **Claim** asks
*Claim how many \<name\>?* when there are several; **Give** asks *Give \<name\>
to* (anyone in the encounter), then how many. **Loot** (big button, gold-filled,
16 sp): *Loot*, + * (votes/voters)* once anyone pressed it; it asks *Send what
is left to the Sell Pile?* — *It goes once every player has pressed Loot.* —
**Loot** / **Cancel**; once pressed it greys out. The DM's goes at once. An
empty pile: *The pile is empty.*

**How many** (Alert): under 20, a big button per amount, five to a row, 20 sp;
20 or more, a number field titled *\<question\> (up to N)*.

## DM tablet

```
┌────────────────────────────────────────────────┐
│ (title bar, Character bar on DM, tabs)         │
├────────────────────────────────────────────────┤
│ (Sky bar)                                      │
├────────────────────────────────────────────────┤
│ (Scene card, with the DM text)                 │
│ (Recent Action)                                │
│ { ADJUST A CREATURE }①                         │
│ GROUP CHECKS②                                  │
│ ╭────────────────────────────────────────────╮ │
│ │ (group checks panel: dm_tablet.md)         │ │
│ ╰────────────────────────────────────────────╯ │
│ ╭────────────────────────────────────────────╮ │
│ │ (the newest group check)③                  │ │
│ ╰────────────────────────────────────────────╯ │
│ PASS TIME④                                     │
│ [ 1 Round ][ 1 Minute ][ 10 Minutes ]          │
│ [ 1 Hour  ][ 8 Hours  ][ Rest night ]          │
│ ACT FOR⑤                                       │
│ <*Olga*>  < Lysander >  < Kael >               │
│ < Bran >  < Fox (hidden) >                     │
│ (the box of the creature acted for)⑥           │
└────────────────────────────────────────────────┘
```

| # | Element | Where it is drawn |
|---|---|---|
| ① | DM tools | [dm_tablet.md](dm_tablet.md) → DM tools |
| ② | Group checks | [dm_tablet.md](dm_tablet.md) → Group checks |
| ③ | The newest group check | [dm_tablet.md](dm_tablet.md) → Group checks → Afterwards |
| ④ | Pass time | [dm_tablet.md](dm_tablet.md) → Pass time |
| ⑤ | Act for | [dm_tablet.md](dm_tablet.md) → Act for |
| ⑥ | The acted-for creature's box | As the player's own box, without Skill checks and the carried Items; what it asks for is approved at once. With no creature picked: *Pick a creature to act for.* (16 sp Dim). |

As the phase leaves combat, a card *Sheathe your weapons?* heads the action
panel — the drawn weapons under it, then **Sheathe** and **Keep drawn** — until
answered (`downtime.sheathe_prompt`, `POST /api/downtime/sheathe`).

An Approval Request or a Pending Roll / Choice takes the place of ① to ⑥
while it waits.

## App changes needed

None known.
