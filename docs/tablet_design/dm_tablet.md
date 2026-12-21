# The DM Tablet

The DM tablet has the player's layout ([frame.md](frame.md)) and adds the parts
below. What it may do: [device_assignment.md](../project/device_assignment.md)
→ *The DM tablet*. Notation: [README.md](README.md).

## Where each part is

| Where | Adds | Drawn in |
|---|---|---|
| Title bar | **Phase** pill | [Phase](#phase) |
| Character bar | **DM**, then every Player Character to view as | [frame.md](frame.md) → Character bar |
| Combat, top of the tab | DM tools | [DM tools](#dm-tools) |
| Combat, the order | Every creature's HP, Mana, Combat Pool and Conditions; *\<name\>'s Turn*, never *Your Turn* | [combat.md](combat.md) → DM tablet |
| Active Box | Approval Request; the saves with **Roll** / **Start Turn** / **Automate Turn** | [cards.md](cards.md) |
| Social Encounter, top of the second box | DM tools (**Adjust a creature** only) | [DM tools](#dm-tools) |
| Social Encounter, under it | Group checks, the newest group check, Pass time, Act for | [social_encounter.md](social_encounter.md) → DM tablet, and below |
| Sheet tab | **Current turn** / **Other sheets** | [sheet.md](sheet.md) → DM tablet |
| Settings | **Devices** | [settings.md](settings.md) |

## Phase

```
╭─────────────────────────────╮
│ Phase①                      │
│ Combat                      │
│ Social Encounter  ✓②        │
│                  { CANCEL } │
╰─────────────────────────────╯
```

| # | Element | Text | Tap |
|---|---|---|---|
| — | Opens from | The title bar's **Phase** pill. Viewing as a Character, the tablet first goes back to **DM**. | |
| ① | List title | *Phase* | |
| ② | Entries | *Combat*, *Social Encounter* (the server's labels); the current one ends in *  ✓* | Below |

| Picked | While | Then |
|---|---|---|
| **Combat** | Not fighting | The Start Combat panel |
| **Combat** | Fighting | Nothing |
| **Social Encounter** | Fighting | *End combat?* first, then the Scene list (when there are Scenes), then it is sent |
| **Social Encounter** | Not fighting, Scenes active | The Scene list, then it is sent; picking the current Phase again switches Scene |
| **Social Encounter** | Not fighting, no Scenes | Sent at once (nothing when already in a Social Encounter) |

Looting, Traveling and Downtime are not offered from the tablet yet.

### End combat?

Alert: *End combat?* — *Changing the Phase ends the fight.* — **End combat** /
**Cancel**.

### Scene list

A list titled *Scene*: *None*, then every active Scene, the current one ending
in *  ✓*. Picking one sends the Phase with it ([scenes.md](../project/scenes.md)).

### Start Combat panel

A Panel, 80 % of the screen's height.

```
╔════════════════════════════════════════════╗
║ Start Combat①                              ║
║ Map                    [ Tavern cellar ]②  ║
║ ────────────────────────────────────────── ║
║ Banshee③                     [ Fudge ]④    ║
║ Wolf                         [ 1st   ]     ║
║ Olga                         [ Fudge ]     ║
║ …                                          ║
║                 { CANCEL }  [■ START COMBAT ■]⑤ ║
╚════════════════════════════════════════════╝
```

| # | Element | Text | Style | Tap |
|---|---|---|---|---|
| ① | Title | *Start Combat* | 22 sp Gold bold | — |
| ② | Map | *Map* (16 sp Text), then a button with the choice: the Active Map, else *No map* | Big button, gold outline, 16 sp | A list titled *Map*: *No map*, then every Map |
| ③ | Creature | Its name, in its Tier's colour, one row each; the rows scroll | 16 sp | — |
| ④ | Its place | *Fudge* (rolled as usual), or *1st* … *Nth* | Big button, gold outline | A list titled with its name: *No fudge*, *1st* … *Nth* |
| ⑤ | **Cancel** / **Start Combat** | | System button / Big button, gold-filled | Closes / starts the fight with the Map and places |

## DM tools

```
{ ADJUST A CREATURE }  { BACK TO OLGA'S TURN }
```

System buttons side by side, equal widths, 6 dp apart, at the top of the
scrolling part, on anyone's turn.

| Button | Shown when | Tap |
|---|---|---|
| **Adjust a creature** | The encounter has creatures, in Combat and in a Social Encounter | [Adjust](#adjust-a-creature) |
| **Back to \<name\>'s turn** | There is a turn to give back (Combat) | Sent at once; nothing asked |

### Adjust a creature

1. A list titled *Adjust*: the encounter's creatures, the acting one first.
2. A dialog in Android's default look, titled with the creature's name, one
   row per number it has:

```
╭──────────────────────────────────────────╮
│ Olga                                     │
│ Minor damage                    [   3 ]  │
│ Moderate damage                 [   0 ]  │
│ Major damage                    [   0 ]  │
│ Mana (of 8)                     [   5 ]  │
│ Combat Pool (of 14)             [   9 ]  │
│ Main Actions                    [   1 ]  │
│ Bleeding                        [   0 ]  │
│ Magic toxicity                  [   2 ]  │
│ Hidden from players (0 no, 1 yes) [ 0 ] │
│                     { CANCEL }  { SET }  │
╰──────────────────────────────────────────╯
```

| Part | Text / looks |
|---|---|
| Label | The field's label, with * (of \<max\>)* when it has a most (Body, the row's width less the field) |
| Field | A whole-number field, 96 dp wide, holding the value now |
| **Set** | Sends the fields that changed, as typed. A refused value (under 0, not whole) shows the server's reason and sets nothing. |
| **Cancel** | Closes |

Which fields a creature gets: [device_assignment.md](../project/device_assignment.md)
→ DM tools.

## Group checks

Out of combat, under the DM tools.

```
GROUP CHECKS①
╭────────────────────────────────────────────╮
│ <* Silent *>  < Public >②                  │
│ < All > <* All PCs *> < All NPCs >③        │
│ < Olga > < Lysander > < Banshee > < Fox (hidden) >│
│ ────────────────────────────────────────── │
│ <* None *> < Olga > < Lysander > < Banshee >④│
│ < Fox (hidden) >                           │
│ Circumstance          ( − )  +1  ( + )⑤    │
│ [ Perception ][Sense Motive][Investigation]⑥│
│ [ Appraisal  ][    Lore    ]               │
╰────────────────────────────────────────────╯
```

| # | Element | Text | Style | Tap |
|---|---|---|---|---|
| ① | Header | *GROUP CHECKS* | Section | — |
| ② | Silent / Public | Silent is picked at first | Chips, three across | Picks one |
| ③ | First row | *All*, *All PCs* (on at first), *All NPCs*, then each Player Character and each NPC in the encounter (*\<name\> (hidden)* for a hidden one) | Chips, three across | *All* / *All PCs* / *All NPCs* picks that group alone; a creature picks / unpicks it, and while any is picked the three are off. Unpicking the last goes back to *All PCs*. |
| ④ | Second row | A 2 dp Surface-high line, then *None* (on while none is picked) and the same creatures | Chips, three across | Picks / unpicks one; *None* unpicks them all. A creature in both rows rolls in the first. |
| ⑤ | Circumstance | *Circumstance* (15 sp Dim), **−**, the value signed (16 sp bold, 48 dp wide), **+** | Pills | One step down / up |
| ⑥ | Skills | Second row *None*: *Perception*, *Sense Motive*, *Investigation*, *Appraisal*, *Lore*. Anyone in the second row: the pairs, *Deception / Sense Motive* … *Stealth / Perception*, *Perception / Stealth*, *Any / Any* (the first row's Skill first). | Big buttons, 14 sp, three across | Sends the check at once |

**Lore** first asks a list titled *Which Lore?*. **Any / Any** asks *First
row rolls* then *Second row rolls*, each a list of every Skill. Nothing else is asked. The
choices stay as they were for the next check. The rules:
[scenes.md](../project/scenes.md) → Group checks.

### Afterwards

The newest group check, in a card under the panel, until the next replaces it,
the DM taps **Dismiss** (a pill at the bottom; it ends the check for everyone),
or the Phase changes. The dice are small, twelve to a row.

```
╭────────────────────────────────────────────╮
│ Deception / Sense Motive  (silent)①        │
│ Olga  Deception  6 Dice TN 7  Success (3)② │
│ ●●●○○○                                     │
│ Banshee  Sense Motive  5 Dice TN 6 Failure (0)│
│ ◆◆○○○                                      │
│ Olga beats Banshee (+3)③                   │
╰────────────────────────────────────────────╯
```

| # | Element | Text | Style |
|---|---|---|---|
| ① | Title | The check, with *  (silent)* when silent | 17 sp Text bold |
| ② | A roll | *\<name\>  \<Skill\>  \<n\> Dice TN \<tn\>* at the left (Amber for an NPC); *\<outcome\> (\<DoIS\>)* or *Waiting* at the right (green Success, red otherwise, Faint while waiting); then its dice, still: the DM's colour for an NPC, the default colour for a player | 14 sp; right bold |
| ③ | A match | *\<first\> beats \<second\> (+n)*, *\<second\> beats \<first\> (+n)*, or *\<first\> vs \<second\>: waiting*, for each first-row creature against each second-row one | 15 sp Gold bold |
| ④ | Roll for players | *Roll for \<n\> players* (*Roll for the player* for one), while a public check has players still to roll | Big button | Rolls for them on the server; the NPCs then roll |

What a player's tablet shows: [cards.md](cards.md) → Checks from the DM.

## Pass time

```
PASS TIME
[ 1 Round ][ 1 Minute ][ 10 Minutes ]
[ 1 Hour  ][ 8 Hours  ][ Rest night ]
```

Big buttons, 14 sp, three across. Each sends at once and gives every Combat
Pool back. **Rest night** asks first: *Rest the night?* — *Every Character
recovers, and the clock moves to \<h AM/PM\> tomorrow.* — **Rest** / **Cancel**.

## Act for

```
ACT FOR
<* Olga *>  < Lysander >  < Kael >
< Bran >    < Fox (hidden) >
```

| Element | Text / looks | Tap |
|---|---|---|
| Header | *ACT FOR* (Section) | — |
| Chips | One per creature in the encounter, Player Characters first, *\<name\> (hidden)* for a hidden one; three across; the one acted for is on | Acts for it; a second tap stops |
| Under them | The creature's box as its player sees it, without Skill checks and the carried Items. What it asks for is approved at once. With nobody picked: *Pick a creature to act for.* (16 sp Dim). | |

## App changes needed

- **Social Encounter during a fight, with Scenes:** the app shows the Scene list
  first and asks *End combat?* after a Scene is picked (`PhaseDialog.kt:38,
  57-58`); *End combat?* comes first.
- **Adjust** clamps a typed value above a field's most down to the most before
  sending (`InitiativeScreen.kt:879`); what is typed is sent as written, and the
  server answers.
