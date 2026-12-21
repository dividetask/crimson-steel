# The Action Panel

One panel serves Combat and Social Encounters, so a Spell or a Consumable is
picked the same way in both. What each action costs and how it is sent:
[app_actions.md](../project/app_actions.md). Notation: [README.md](README.md).
Data: `options` in `GET /api/initiative`.

## Closed

```
ABILITIES①
╭────────╮ ╭────────╮ ╭────────╮
│ ▣ 0 2 3│ │ ▣     1│ │ ▣      │
│  Heal  │ │Fire Dart│ │  Rage  │
│Restores│ │A dart of│ │You fly │
│…       │ │…        │ │into…   │
╰────────╯ ╰────────╯ ╰────────╯
╭────────╮ ╭────────╮
│ ▣     2│ │ ▣ ×2   │
│Spiritual│ │Rituals │
│ Weapon │ │        │
│ Active │ │        │
╰────────╯ ╰────────╯
MUNDANE②
╭────────╮ ╭────────╮ ╭────────╮
│ ▣      │ │ ▣      │ │ ▣      │
│Greataxe│ │Bull Rush│ │Longbow │
╰────────╯ ╰────────╯ ╰────────╯
╭────────╮ ╭────────╮ ╭────────╮
│ ▣      │ │ ▣      │ │ ▣      │
│ Draw   │ │  Move  │ │Five-Foot│
│ Arrow  │ │        │ │  Step  │
╰────────╯ ╰────────╯ ╰────────╯
ITEMS③
╭──────╮╭──────╮╭──────╮╭──────╮
│ ▣ ×2 ││ ▣    ││ ▣    ││ ▣    │
│Potion││Scroll││Rope  ││Torch │
│of Heal││of …  ││      ││      │
╰──────╯╰──────╯╰──────╯╰──────╯
```

| # | Section | Header | Tiles, in order | Across | Shown when |
|---|---|---|---|---|---|
| ① | Abilities | *ABILITIES*; *REACTIONS* on anyone else's turn when only Spells are left to offer | One per Spell group; one per active Spell; one per other special action (an Ability such as Rage, **Break Free**, **Finish**, **Retarget**, **Maintain**, **Stop casting**); **Rituals** out of combat | 3 | Any |
| ② | Mundane | *MUNDANE*; *FREE ACTIONS* on anyone else's turn | Melee attacks, **Bull Rush**, **Steal**, **Disarm**, ranged attacks and **Draw**, **Move**, **Five-Foot Step**. Out of combat no Move. | 3 | Any |
| ③ | Items | *ITEMS* | The Consumables, then everything else the Character carries. Left out: what is equipped, Tattoos, Armor, Shields, Clothing, the Sell Pile, a weapon already under Mundane. | As on the Sheet: as many as fit at 120 dp, at least 4 | Not on anyone else's turn |

**End Turn** is the bottom bar's, never a tile ([combat.md](combat.md)).
On the player's own turn, when no Main Actions are left but weapon attacks can
go on, *Full round attack: keep attacking while your Combat Pool lasts.*
(13 sp Gold) sits above the Mundane tiles.

### Tile

```
╭──────────────╮
│ ▣①      0 2 3②│
│    Heal③      │
│ Restores hit  │
│ points to…④   │
╰──────────────╯
```

| # | Part | Style | Data |
|---|---|---|---|
| — | The tile | Surface, 8 dp corners, 6 dp padding; tiles in a row as tall as the tallest; a tile with nothing that can be done now at half strength (dimmed) | |
| ① | Icon, 40 dp ([spell_icons.yaml](../common/abilities/spell_icons.yaml); a weapon's own; Move the boots). An action that ends an Ability (**End Rage**) shows the Ability's icon greyed. *×N* (12 sp Gold bold) over its bottom right for several. | — | `icon`, `group_icon`, `icon_ended` |
| ② | The Tiers the Character has, each in its Tier's colour (*0 2 3*) | 13 sp bold, top right | the group's versions |
| ③ | Name. A Spell group with one version goes by that version's name. | 13 sp bold, two lines; a Spell in its lowest Tier's colour | `group_name`, `name` |
| ④ | Second line: a Spell group's description; *Active* on an active Spell's tile; a mundane action's detail | 11 sp Dim, two lines | `group_description`, `detail` |

The **Rituals** tile shows the ritual-book picture, *Rituals* in Gold and *×N*
(the number of Spell groups).

**An active Spell's tile** holds everything that Spell offers — its strike,
**Retarget**, its channel, **Maintain**, **Stop casting**, its *End* / *(conc)*
— and says under *Active* what the strike costs now: *Free attack* while one is
left this turn (*2 left* when there are more), *Main Action* after
([app_actions.md](../project/app_actions.md) → Active Spells).

## Open

A tap on a tile opens it: the tile moves to the top left with **Back** under it,
the section's other tiles are hidden, and its action cards stand to its right,
lowest Tier first. One action opens straight onto its card, already picked. The
tile or **Back** closes it and unpicks the choice. The other sections stay.

```
ABILITIES
╔══════════╗ ╭──────────────────────────────╮
║ ▣   1 2  ║ │ Lesser Heal (Invocation +3)① │
║  Heal    ║ │ 4–7 dice · 2 mana②           │
╚══════════╝ │ Touch · Instant · Main ·     │
{ BACK }     │ No save③                     │
             │ Restores hit points…④        │
             ╰──────────────────────────────╯
             ╔══════════════════════════════╗
             ║ Heal (Invocation +3)         ║  picked
             ║ 6–9 dice · 4 mana            ║
             ║ …                            ║
             ║ Target: Olga⑥                ║
             ║ (map)                        ║
             ║ ( Hide map )                 ║
             ║ < Olga >  < Lysander >       ║
             ║ < Yourself >                 ║
             ║ Main Action⑦                 ║
             ║ Combat Pool: 14 dice — this  ║
             ║ uses 6⑧                      ║
             ║ ●●●●●●●●◆◆◆◆◆◆               ║
             ║ Mana: 5 of 8 — this uses 4⑨  ║
             ║ How many dice?⑪              ║
             ║ ● ● ● ⑥ ⑦ ⑧ ⑨                ║
             ║ { CAST HEAL ON OLGA }⑫       ║
             ╚══════════════════════════════╝
```

The open tile: Surface high with a 1 dp Gold edge, a third of the width; the
cards two thirds, 4 dp apart. The panel scrolls the open tile to the top.

### Action card

Surface, 10 dp corners, 12 dp padding; picked: Surface high with a 1 dp Gold
edge. A tap picks it (and scrolls it to the top); another unpicks it. Picking
another card keeps nothing of the last but the target.

| # | Part | Text | Style | Shown when |
|---|---|---|---|---|
| ① | Name | *Heal (Invocation +3)* — a Spell with the Skill it is cast with and its bonus; otherwise the action's name, with *N mana* at the right | 16 sp bold in its Tier's colour (Faint when it cannot be done) | Always |
| ② | Dice and cost | *4–7 dice · 2 mana* (a Spell); *\<Skill\>: \<n\> dice, \<±bonus\>* (other actions) | 13 sp Text bold | When it rolls |
| ③ | Range · Duration · Activation · Save | | 12 sp Text | A Spell, or a Potion's or Scroll's Spell |
| ④ | Description | The Spell's, as its Tier reads it (a Potion's or Scroll's: its Spell's, with what its channel does); an action's detail (*Speed 2 + 1 to draw + 1 per die*) | 12 sp Dim | Always |
| — | Why it can't be done | *No Main Actions left.*, *Not enough mana.*, *Not enough Combat Pool.*, *pinned: break free first*, *lulled: no aggressive actions*, *casting Faint Hearsay* … | 12 sp Red | It cannot be done (and is not picked) |
| ⑤ | Which skill? | *Which skill?*, then a chip per Skill with its bonus, two across, the best first | 13 sp bold; chips | A Bard's Spell with two or more Perform Skills |
| ⑥ | Target | [Picking a target](#picking-a-target); or one line: *Target: yourself*; *Target: an object (the DM handles it)*; *An area: the DM places it on the map, and everyone caught in it saves.*; *A point: the DM places it on the map. No save.* | 13 sp | Picked |
| ⑦ | Kind | *Main Action*, *Bonus Action*, *Free Action*, *Reaction*, or the casting time (*takes 3d10 minutes: no actions or reactions while casting, then you finish it*) | 13 sp Dim | Picked |
| ⑧ | Pool | *Combat Pool: \<n\> dice — this uses \<cost\>*, then the pool with the cost in yellow | 13 sp bold | Picked, it spends dice |
| ⑨ | Mana | *Mana: \<cur\> of \<max\> — this uses \<n\>* | 13 sp | Picked, it costs Mana |
| ⑩ | Magic toxicity | What will land on its target: *Magic toxicity: \<target's\> (threshold \<target's\>) — this adds \<n\>*, Red when it would pass the threshold | 13 sp | Picked, it adds toxicity |
| ⑪ | How many dice? | *How many dice?*, then the picker (below); with Speed, *\<n\> dice + Speed \<s\> = \<cost\> Combat Pool dice* (12 sp Dim) | 13 sp bold | Picked, it rolls |
| ⑫ | Send | *Choose a target* / *Choose dice* (greyed) until ready; then *Attack \<target\> with \<weapon\>*, *Cast \<Spell\> on \<target\>* (*on yourself*), *\<Spell\> to \<target\>* (Retarget), *Use \<item\>*, … | System button, full width | Picked |

## How many dice?

```
S S ● ● ● ⑥ ⑦ ⑧ ⑨ ⑩
◆ ◆ ◆ ◆ ◆ ◆ ◆ ⑧ ⑨ ⑩     after picking 7, at Speed 2
```

| Die | Means | Looks |
|---|---|---|
| **S** | One per point of the weapon's Speed, on the far left. Lit with the count: 5 dice at Speed 1 lights 6 while the count reads 5. | Amber (`#8A5A00` lit), *S* on it |
| Plain | One per die below the action's minimum (always included) | Faint outline |
| Numbered | One per count that can be picked | Surface high, Dim outline, its number |
| Lit | Every die up to the count picked | Crimson with a Gold edge |
| Out of reach | A count the player cannot afford | Surface, faint number |

Ten to a row, each a tenth of the width. Tapping a die that cannot be picked — a
Speed die, one below the minimum, or one out of reach — flashes it red for a
third of a second and does nothing else: the action stays open.

## Picking a target

When there is an Active Map (the player's view: fogged and hidden Tokens are
left out), the target is picked by tapping its token.

```
Target: tap one on the map①
┌──────────────────────────────────────────┐
│ (map)          ◎ Banshee②                │
│        ◉ Olga         ◌③       ✖④        │
└──────────────────────────────────────────┘
( Hide map )⑤
< Banshee >  < Wolf >⑥
< Olga >     < Lysander (dying) >
```

| # | Element | Text / looks | Tap |
|---|---|---|---|
| ① | Prompt | *Target: tap one on the map*, *Target: choose one*, then *Target: \<name\>* (13 sp bold); *Target* with no map | — |
| ② | The chosen target | A gold ring outside it, its name in Gold under it | — |
| — | A token | Outer ring: the dice colour of the player who plays it ([dice_colors.md](../project/dice_colors.md)); the DM's for monsters and Characters with no tablet. Inner circle: its Tier's colour. Its picture, or a grey disc with its first letter. | Picks it, and puts the map away |
| ③ | Cannot be targeted | Faded to a third | — |
| ④ | Taken out by damage (Dying, Dead, or an attribute at 0 that stops it acting) | A red X | as a token |
| ⑤ | *Hide map* / *Show map* | Pill | Hides / shows the map |
| ⑥ | Name buttons | A chip per target, two across, *\<name\>* + * (dying)*; an enemy's edge Red. *No one to target.* when none. | Picks it, and puts the map away |

The map is as wide as the card and at most 1.25 times as tall; pinch to zoom,
drag to move. A target whose token is not on the Active Map (never placed,
hidden, under fog) can only be picked by its button; the DM places tokens. A
conjured weapon already aimed strikes its own target: it is picked for the
player. Picking a target puts the map away so the dice and the button are in
view; **the map comes back for the next action**, and on the DM tablet when the
turn moves on. The DM's Encounter map on the website rings and crosses out
tokens the same way.

## Rituals

Out of combat, the **Rituals** tile opens a Pop-up titled *Rituals*: the Ritual
books' Spells and a Cleric's Sacred Rites as Spell-group tiles, three across
(icon 48 dp, name in its Tier's colour, three lines of description, the Tiers).
A tap on one lists its versions:

```
╭──────────────────────────────────────────────╮
│ Hearsay                                      │   22 sp, Tier colour
│ Faint Hearsay  ·  Tier 1                     │   17 sp bold, Tier colour
│ Divination · Self · Instant · …              │
│ Cast with Arcana                             │
│ Draws spirits who …                          │
│ 3d10 minutes · 25 gp · 2 Mana       { DRAW } │   13 sp Gold; Draw greyed above your Tier
│ Standard Hearsay  ·  Tier 2                  │
│ … · above your Tier               { DRAW }   │
│                                   { CLOSE }  │
╰──────────────────────────────────────────────╯
```

**Draw** asks *Draw \<Spell\>?* — *Takes \<time\> and costs \<gold\> gp (you
have \<gold\> gp with the Party's) and \<mana\> Mana. Neither is refunded.* —
**Draw** / **Cancel** ([app_actions.md](../project/app_actions.md) → Rituals).

## Consumables

**In combat** a Potion or a Scroll is an Items tile opening onto its **Use**
card; a thrown item is an attack among the ranged attacks
([app_actions.md](../project/app_actions.md) → Consumables).

**Out of combat** a tap on the tile shows an Alert:

```
╭──────────────────────────────────────────────╮
│ Potion of Petty Healing①                     │   20 sp bold, Tier colour
│ Tier 1②                                      │   14 sp
│ A red draught that …③                        │   Body
│ Heal: restores …                             │
│ { QUAFF }        { GIVE }④                   │   gold text
│                                   { CANCEL } │
╰──────────────────────────────────────────────╯
```

| # | Part |
|---|---|
| ① | The item's name, in its Tier's colour (a mundane item plain) |
| ② | *Tier N* (none for a mundane item) |
| ③ | Its description, then its Spell's as that Tier reads it, with what its channel does |
| ④ | Its verbs — **Quaff** (Potion: the drinker only), **Read** (Scroll: anyone), **Throw** / **Apply** (Oil), **Throw** (a thrown item: another creature or **An object**), **Use** (anything else) — then **Give** |

Then, as the action needs: whom (*\<Verb\> \<item\> on* — *Yourself* and
everyone else; *\<Verb\> \<item\> at* for a throw), **How many dice?** for a use
that rolls (the d10 picker above, its affordable counts), and a confirmation
*\<Verb\> \<item\>?* — *On \<who\>.* — **\<Verb\>** / **Cancel**. **Give**:
*Give \<item\> to*, then how many (under 20 a box per amount, five to a row;
20 or more a number field), given at once. Nobody else here: the notice
*Nobody else is in the encounter*.

## App changes needed

- **Card order:** the app puts the target first and *Which skill?* after the
  Pool, Mana and magic toxicity lines (`InitiativeScreen.kt:1731-1787`); the
  order is the table's: *Which skill?*, target, kind, Pool, Mana, magic
  toxicity, *How many dice?*, Send.

- **Free actions and reactions:** on anyone else's turn with both, the header
  should read *Free actions and reactions*; the app has only *Reactions* and
  *Free actions* (`InitiativeScreen.kt:1497-1499`).
- **An active Spell's tile** always reads *Active*; it should also say what the
  strike costs now (*Free attack*, *2 left*, *Main Action*). The app shows that
  only on the strike's card (`InitiativeScreen.kt:1610`).
- **A Potion's or Scroll's Use card** has no Range / Duration / Save line and no
  Spell description (`InitiativeScreen.kt:1616, 1710-1718`).
- **Magic toxicity** on a card is the actor's own meter, whoever the target is
  (`InitiativeScreen.kt:1757-1760`); out of combat a Potion's or Oil's pop-up
  shows none (the server sends none: `lib/routes/downtime_api.rb:72-95`).
- **How many dice? out of combat** is a list of *N dice* lines in a dialog, not
  the d10 picker (`InitiativeScreen.kt:503-526`).
- **The map does not come back** when another card is picked in the same open
  tile (`InitiativeScreen.kt:1724-1727` leaves `mapOpen` as it was).
