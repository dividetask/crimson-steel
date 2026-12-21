# First Tab: Combat

The first tab while the Phase is Combat, titled **Initiative**. Notation:
[README.md](README.md). The cards it shows are in [cards.md](cards.md), the
action panel in [action_panel.md](action_panel.md). The rules: Combat in
[encounter_design.md](../common/encounter/encounter_design.md); how an action
runs between tablets in [action_flow.md](../project/action_flow.md). Data:
`GET /api/initiative`, `GET /api/prompts`.

The tab has three parts: a **heading** pinned at the top, the **Active Box**
that scrolls, and a **bottom bar** pinned at the bottom.

## States

| State | When | Wireframe |
|---|---|---|
| Rolling Initiative | Start Combat until the DM's **Start Combat** | *1. Rolling Initiative* |
| Your turn | The player's Combatant acts | *2. Your turn* |
| Someone else's turn | Anyone else acts | *3. Someone else's turn* |
| Saves before a turn | The turn waits to be started and saves are owed | *2* or *3* with the Saves card ([cards.md](cards.md) → Saves) |
| Turn order open | The heading was tapped | *4. Turn order* |
| DM tablet | Any of the above on the DM tablet | *5. DM tablet* |

## 1. Rolling Initiative

### Still to roll

```
┌────────────────────────────────────────────────┐
│ (title bar and tabs: frame.md)                 │
├────────────────────────────────────────────────┤
│ INITIATIVE①                                    │  pinned
├────────────────────────────────────────────────┤
│ ╭────────────────────────────────────────────╮ │
│ │ Banshee shrieks from the doorway②          │ │
│ ╰────────────────────────────────────────────╯ │
│ [■■■■■■■■■■■ Roll Initiative ■■■■■■■■■■■■■■■]③ │
│              Olga and Stumpy④                  │
│ ╭────────────────────────────────────────────╮ │
│ │ Lysander     ●●●●●●       HP ▰▰▰▰▱⑤        │ │
│ │ Banshee      ●●●●         HP ▰▰▰▰▰         │ │
│ │ Olga         ○○○○○                         │ │
│ │ Stumpy       ○○○○                          │ │
│ ╰────────────────────────────────────────────╯ │
│ FREE ACTIONS⑥                                  │
│ (tiles: action_panel.md)                       │
└────────────────────────────────────────────────┘
```

### Has rolled

```
├────────────────────────────────────────────────┤
│ INITIATIVE                                     │
├────────────────────────────────────────────────┤
│ Waiting for: Olga, Lysander, and Stumpy⑦       │
│ ╭────────────────────────────────────────────╮ │
│ │ (the rolls so far ⑤)                       │ │
│ ╰────────────────────────────────────────────╯ │
│ FREE ACTIONS⑥                                  │
│ (tiles)                                        │
└────────────────────────────────────────────────┘
```

No Round, no turn line and no bottom bar until the first turn begins.

| # | Element | Text | Style | Data | Tap | Shown when |
|---|---|---|---|---|---|---|
| ① | Heading | *INITIATIVE* | H1 Gold, on Background, 12 dp padding | — | — | Always |
| ② | Recent Action | [cards.md](cards.md) → Recent Action | | `latest` | — | When there is one |
| ③ | Roll Initiative | *Roll Initiative* | Big button, gold-filled, full width, 18 sp, 14 dp padding | `initiative_roll` | `POST /api/initiative/roll`; the dice are thrown over the screen on this tablet only ([rolling.md](rolling.md) → Initiative) | This tablet still has a Character to roll |
| ④ | Who it rolls for | `<name>, <name> and <name>` | Dim, centred | `initiative_roll.names` | — | A Shared tablet rolling for two or more |
| ⑤ | The rolls so far | One row per creature: its name (120 dp, Body; bold once rolled), its Initiative dice (small, left-aligned, ten to a row; in its roller's colour once rolled, else one greyed blank die per die it rolls), then *HP* and its HP bar ([HP bar](#hp-bar)) | A card | `initiative_board` | — | Always. Rolled creatures in turn order, re-ordered as each rolls; then those still to roll. The creatures no tablet plays are added once the last tablet has rolled. |
| ⑥ | Free actions | The action panel's Free actions | [action_panel.md](action_panel.md) | `options` | | When the Character has any |
| ⑦ | Waiting line | *Waiting for: \<names\>* — the Characters still to roll | Body, Dim | `initiative_waiting` | — | This tablet has rolled, and some have not |

## 2. Your turn

```
┌────────────────────────────────────────────────┐
│ (title bar and tabs: frame.md)                 │
├────────────────────────────────────────────────┤
│ INITIATIVE — ROUND 1 0/2①                      │  pinned
│ ╭────────────────────────────────────────────╮ │
│ │ Your Turn②      2 Main Actions Remaining③ ▾④│ │
│ │ HP 30/40   Mana 5/8   Toxicity 2/10⑤       │ │
│ │ ●●●●●●●●●●●●●○○○○○⑥                        │ │
│ ╰────────────────────────────────────────────╯ │
├────────────────────────────────────────────────┤
│ SENT TO THE DM THIS TURN⑦                      │  scrolls
│ ╭────────────────────────────────────────────╮ │
│ │ • Move                     { UNDO LAST }   │ │
│ ╰────────────────────────────────────────────╯ │
│ IN PROGRESS⑧                                   │
│ ╭────────────────────────────────────────────╮ │
│ │ Attack Banshee with Greataxe               │ │
│ │ The DM is running it                       │ │
│ │ • Banshee: Dodge — choosing                │ │
│ ╰────────────────────────────────────────────╯ │
│ (the action panel: action_panel.md)⑨           │
├────────────────────────────────────────────────┤
│ ╭────────────────────────────────────────────╮ │  pinned
│ │ Lysander (you)⑩                ( End Turn )⑪│ │
│ │ ●●●●●●●●●●●●◆◆◆◆○○○○⑫                      │ │
│ ╰────────────────────────────────────────────╯ │
└────────────────────────────────────────────────┘
```

The Active Box shows the first card that applies ([Active Box](#the-active-box));
on the player's own turn with nothing waiting that is the action panel.

## 3. Someone else's turn

```
├────────────────────────────────────────────────┤
│ INITIATIVE — ROUND 1 1/2①                      │
│ ╭────────────────────────────────────────────╮ │
│ │ Banshee's Turn②                          ▾④│ │
│ │ ●●●●●●●●●●○○○○⑥                            │ │
│ ╰────────────────────────────────────────────╯ │
├────────────────────────────────────────────────┤
│ ╭────────────────────────────────────────────╮ │
│ │ Banshee is attacking you, you cannot dodge │ │
│ │ (Flatfooted)⑬                              │ │
│ ╰────────────────────────────────────────────╯ │
│ REACTIONS / FREE ACTIONS⑭                      │
│ (tiles)                                        │
├────────────────────────────────────────────────┤
│ ╭────────────────────────────────────────────╮ │
│ │ Lysander (you)       Waiting for Banshee⑪  │ │
│ │ ●●●●●●●●●●●●○○○○○○⑫                        │ │
│ ╰────────────────────────────────────────────╯ │
└────────────────────────────────────────────────┘
```

## 4. Turn order

A tap on the heading opens the turn order under the turn card, inside the
pinned heading; another tap on the heading, or a tap on a row, closes it. It
scrolls on its own past 45 % of the screen's height, so the Active Box stays
in view.

```
│ INITIATIVE — ROUND 1 1/2                       │
│ ╔════════════════════════════════════════════╗ │  gold edge while open
│ ║ Banshee's Turn                           ▴ ║ │
│ ║ ●●●●●●●●●●○○○○                             ║ │
│ ╚════════════════════════════════════════════╝ │
│ ┏━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┓ │  the acting row
│ ┃ 1  Banshee              ●●●●●●   Turn      ┃ │
│ ┃    Enemy                         HP ▰▰▰▱   ┃ │
│ ┃    Bleeding, Shock                         ┃ │
│ ┗━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┛ │
│ ╭────────────────────────────────────────────╮ │
│ │ 2  Lysander (you)       ●●●●●   Waiting    │ │
│ │    Player character              HP ▰▰▰▰▱  │ │
│ ╰────────────────────────────────────────────╯ │
│ ╭────────────────────────────────────────────╮ │
│ │ 3  Olga                 ●●●●    Acted      │ │
│ │    Player character              HP ▰▰▰▰▰  │ │
│ │    Flatfooted                              │ │
│ ╰────────────────────────────────────────────╯ │
```

| Part | Text | Style | Data |
|---|---|---|---|
| Row | — | Surface, 10 dp corners, 12 dp padding, 6 dp apart. The acting row: Title-bar colour with a 2 dp Crimson edge | `order[]` |
| Place | `<n>` | 16 sp Dim bold, 28 dp column | its place |
| Name | `<name>`, + *  (you)* on the player's own | 15 sp in its Tier's colour (Text without one); bold when acting or the player's own | `name`, `tier` |
| Side | *Player character* (Dim) or *Enemy* (Red) | 12 sp | `tags` |
| Conditions | Afflictions by name (never their Potency), Shock, Pain, its Conditions, and **Unaware** (Round 1, before its turn), **Helpless**, **Flatfooted** (no Combat Pool dice left to defend with), comma-separated | 12 sp Amber | `states` |
| Initiative | Its Initiative dice, one row | Small dice on Surface high, plain | `initiative_dice` |
| State | *Turn* (Gold bold), *Acted* or *Waiting* (Dim) | 13 sp | `acting`, `acted` |
| HP bar | *HP* and the bar | [HP bar](#hp-bar) | `hp_bar` |

Everyone sees every creature's conditions and HP bar; players never see another
creature's HP as numbers.

### HP bar

*HP* (12 sp Dim bold), then a 70 × 9 dp rounded bar on Surface high: green
`#16A34A` for what is left, then Minor (`#FCA5A5`), Moderate (`#EF4444`) and
Major (`#7F1D1D`) damage, each a share of maximum HP. The DM tablet adds
*current/max* after it (11 sp Dim).

## 5. DM tablet

```
┌────────────────────────────────────────────────┐
│ (title bar, Character bar on DM, tabs)         │
├────────────────────────────────────────────────┤
│ INITIATIVE — ROUND 1 1/2                       │
│ ╭────────────────────────────────────────────╮ │
│ │ Banshee's Turn                           ▾ │ │
│ │ ●●●●●●●●●●○○○○                             │ │
│ ╰────────────────────────────────────────────╯ │
├────────────────────────────────────────────────┤
│ { ADJUST A CREATURE } { BACK TO OLGA'S TURN }⑮ │
│ (Active Box: Approval Request, Pending Roll,   │
│  Saves with Roll / Start Turn / Automate Turn, │
│  or the acting creature's actions)             │
├────────────────────────────────────────────────┤
│ ╭────────────────────────────────────────────╮ │
│ │ Banshee                  ( End Turn )      │ │
│ │ ●●●●●●●●●●○○○○                             │ │
│ ╰────────────────────────────────────────────╯ │
└────────────────────────────────────────────────┘
```

While Initiative is rolled:

```
├────────────────────────────────────────────────┤
│ INITIATIVE                                     │
├────────────────────────────────────────────────┤
│ { ADJUST A CREATURE }                          │
│ ╭────────────────────────────────────────────╮ │
│ │ { ROLL INITIATIVE FOR PLAYERS }⑯           │ │
│ ╰────────────────────────────────────────────╯ │
│ Waiting for: Olga and Stumpy                   │
│ (the rolls so far)                             │
└────────────────────────────────────────────────┘
```

then, once everyone has rolled:

```
│ [■■■■■■■■■■■■■■ Start Combat ■■■■■■■■■■■■■■■■]⑰│
│ (the rolls so far)                             │
```

What differs from a player's tablet:

- The heading always reads *\<name\>'s Turn*, never *Your Turn*, with the
  acting creature's Combat Pool dice.
- The turn order shows every creature's HP, Mana, Combat Pool and Conditions
  in full (nothing hidden; [device_assignment.md](../project/device_assignment.md)
  → The DM tablet).
- The bottom bar is the acting creature's, whoever it is.
- The Active Box can hold an Approval Request first ([cards.md](cards.md)).
- On a creature's turn that the DM tablet plays, and on a player's turn too, it
  offers that creature's actions; what it asks for is approved at once.

| # | Element | Text | Style | Tap | Shown when |
|---|---|---|---|---|---|
| ⑮ | DM tools | **Adjust a creature**, **Back to \<name\>'s turn** | System buttons, side by side, equal widths, at the top of the scrolling part | [dm_tablet.md](dm_tablet.md) → DM tools | Adjust: while the encounter has creatures. Back: while there is a turn to give back (`dm.back_turn`). |
| ⑯ | Roll Initiative for Players | *Roll Initiative for Players* | System button, Gold text, in a card | `POST /api/dm/roll_all_initiative` | While some players are still to roll (`initiative_pending`) |
| ⑰ | Start Combat | *Start Combat* | Big button, gold-filled, full width, 18 sp | `POST /api/dm/start_first_turn`; the first turn begins | Everyone has rolled (`initiative_ready`) |

## Elements (turns)

| # | Element | Text | Style | Data | Tap | Shown when |
|---|---|---|---|---|---|---|
| ① | Heading | *INITIATIVE — \<ROUND\>*: the Round, then the Time Tick within it when a Round has more than one (*ROUND 1 0/2*) | H1 Gold | `round_label` | Opens / closes the turn order | Always |
| ② | Whose turn | *Your Turn* (Gold) on the player's own; else *\<name\>'s Turn* (Text) | 16 sp bold | `order[].acting`, `is_you` | as ① | A creature is acting |
| ③ | Actions left | *N Main Actions Remaining* (Text); *Full Round Attack* (Gold) when none are left but weapon attacks can go on; else *No Actions Remaining* (Dim) | 14 sp bold | `main_actions_remaining`, less this turn's pending actions | as ① | The player's own turn |
| ④ | Chevron | *▾* closed, *▴* open | 16 sp Dim | — | as ① | Always |
| ⑤ | Stats | *HP 30/40   Mana 5/8   Toxicity 2/10*; a part with no maximum is left out; Mana less this turn's pending actions | 14 sp Text | `hp`, `mana`, `toxicity` | as ① | The player's own turn |
| ⑥ | Pool | The acting creature's Combat Pool as small dice ([bottom bar](#bottom-bar) colours) | — | `pool` of the acting row | as ① | A creature is acting and its pool is not hidden |
| — | Turn card | ② to ⑥ | Surface card, 10 dp corners, 12 dp padding; a 1 dp Gold edge while the order is open | | as ① | A creature is acting |
| ⑦ | Sent to the DM | *SENT TO THE DM THIS TURN*; one *• \<summary\>* line per request (14 sp); **Undo last** at the right | Section; a card; system button | `requests` | **Undo last** withdraws the newest | The player has requests this turn (a Move, a Retarget) |
| ⑧ | In progress | *IN PROGRESS*; per action a card: its summary (Body bold), its stage (12 sp Gold: *Waiting for the DM to approve* / *The DM is running it*), one *• \<step\>: \<state\>* line per step (13 sp), with the dice of a roll step | Section; cards | `flows` | — | The player has actions under way |
| ⑨ | Action panel | [action_panel.md](action_panel.md) | | `options` | | The player's own turn, nothing waiting |
| ⑬ | Recent Action | [cards.md](cards.md) → Recent Action | | `latest` | — | Not the player's turn, nothing waiting |
| ⑭ | Free actions and Reactions | The action panel as it is on anyone else's turn | [action_panel.md](action_panel.md) | `options` | | When the Character has any |

## The Active Box

One thing at a time: the first row that applies.

| # | Card | When |
|---|---|---|
| 1 | **Approval Request** | DM tablet: something waits on the DM. |
| 2 | **Pending Roll** or **Pending Choice** | A step of an action waits on this tablet. |
| 3 | **Saves** | The turn has not started and saves are owed. |
| 4 | **Your Turn** — ⑦, ⑧, the action panel | The player's own turn. |
| 5 | **Recent Action**, then Free actions and Reactions | Otherwise. |

Before the first turn it holds the Recent Action, *Roll Initiative* and the
Free actions (*1. Rolling Initiative*). The cards: [cards.md](cards.md).

## Bottom bar

```
├────────────────────────────────────────────────┤
│ ╭────────────────────────────────────────────╮ │
│ │ Lysander (you)①     Waiting for Lysander   │ │
│ │                     and Cottonballs②       │ │
│ │ ●●●●●●●●●●●●◆◆◆◆○○○○○③                     │ │
│ ╰────────────────────────────────────────────╯ │
└────────────────────────────────────────────────┘
```

Pinned; 8 dp padding on Surface. The row is a card, 12 dp padding: the
Title-bar colour with a 1 dp Crimson edge while this creature acts, else
Surface; a 2 dp Gold edge while open.

| # | Element | Text | Style | Data | Tap | Shown when |
|---|---|---|---|---|---|---|
| ① | Name | `<name>`, + *  (you)* on a player's tablet | 16 sp bold, Tier colour | the player's `order` row | Opens / closes the status | From the first turn. On the DM tablet: the acting creature. |
| ② | Waiting | *Waiting for \<names\>* — everyone this tablet waits on: the acting creature; the players whose step an action of this player's waits on; *the DM*. Joined *A and B*, *A, B, and C*. | 13 sp Gold bold, right-aligned, wraps | prompts, requests, flows | — | Anything is waited on that is not this tablet |
| ② | End Turn | *End Turn* | Pill | `options` `end_turn` | Alert *End your turn?* — **End turn** / **Cancel**; ends the turn at once | The player's own turn, nothing under way (no roll, request or step pending) |
| ③ | Pool | The Combat Pool, 26 dp dice, wrapping | Remaining dice filled: green when more than half is left, Amber a quarter to a half, Red under a quarter. Spent dice: a Faint outline. While an action's dice are being picked, that many turn yellow (`#FACC15`), from the left. | `pool`, less this turn's pending actions | as ① | The pool is not hidden |

When nothing waits on anyone but this tablet, ② is empty: the red first tab
says it ([frame.md](frame.md)).

**The status**, opened by a tap on the row, under ③ in the same card:

```
│ │ HP            30 / 40                      │ │
│ │ Mana           5 / 8                       │ │
│ │ Combat Pool   14 / 18                      │ │
│ │ Main Actions   1 / 2                       │ │
│ │ Conditions    Rage, Arrow ready            │ │
│ │ Combat Pool and Mana leave out what this   │ │
│ │ turn's requests would spend (4 dice).      │ │
```

Each line: the label (14 sp Dim, 110 dp column), the value (14 sp Text bold).
*Main Actions* on the player's own row only; *Conditions* reads *None* when
there are none. The last line (12 sp Faint) only while pending actions spend
something. *?* for a value that is hidden.

## App changes needed

- **Free actions before the first turn:** the app offers none while Initiative
  is rolled (`InitiativeScreen.kt:159-163`).
- **Waiting for: \<names\>** is not drawn in the Active Box while Initiative is
  rolled; the names show only in the bottom bar, which does not exist yet then
  (`InitiativeScreen.kt:239, 266`).
- **The turn card's pool dice** are drawn only when someone else acts, and
  never on the DM tablet (`InitiativeScreen.kt:1391-1393`): draw them for the
  acting creature always.
- **The bottom bar reads *Waiting for you*** when a step waits on the player's
  own tablet (`InitiativeScreen.kt:246`): the red tab says that; leave *you* out.
- **Mana** in ⑤ subtracts nothing, and in the status it subtracts pending
  requests but not actions under way (`InitiativeScreen.kt:115, 1401`): both
  less everything pending, as the pool is.
- **DM tablet's turn order** shows only conditions and the HP bar (with
  numbers), not each creature's Mana and Combat Pool
  (`InitiativeScreen.kt:1433-1446`).
