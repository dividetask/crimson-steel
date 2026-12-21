# Rolling

How the tablet throws and shows dice: the roll window every check uses, the
dice table actions throw onto, and how a die is drawn. The rules of a roll:
[dice_resolution_design.md](../common/dice_resolution/dice_resolution_design.md);
who approves what: [action_flow.md](../project/action_flow.md) → Fudging.
Notation: [README.md](README.md).

## The roll window

Opened by a tap on a Skill (Social Encounter → Skill checks), or by **Test
Roll** / **Public Roll** in an Attribute's or Skill's pop-up on the Sheet. A
Pop-up, 94 % of the screen's width, that does not scroll.

### Before a roll

```
╭──────────────────────────────────────────────╮
│ Sense Motive Check①  TN 7, Bonus +1②         │
│                                              │
│      ○ ○ ○ ○ ○                               │
│      ○ ○③                                    │
│                                              │
│      { TEST ROLL } { PUBLIC ROLL } { CLOSE }④│
╰──────────────────────────────────────────────╯
```

### Waiting for the DM, then approved

```
╭──────────────────────────────────────────────╮
│ Sense Motive Check  TN 7, Bonus +1  [Waiting for DM]⑤
│      ○ ○ ○ ○ ○ ○ ○                           │
│ Waiting for DM to calculate modifiers⑥       │
│                                   { CLOSE }  │
╰──────────────────────────────────────────────╯
╭──────────────────────────────────────────────╮
│ Sense Motive Check  TN 6, Bonus +2 (+1 Circumstance)  [Approved]
│      ○ ○ ○ ○ ○ ○ ○                           │
│                          { ROLL } { CLOSE }  │
╰──────────────────────────────────────────────╯
```

### Rolled

```
╭──────────────────────────────────────────────╮
│ Sense Motive Check  TN 7, Bonus +1  [PUBLIC ROLL]
│   ●● ● ● ● ● ●                               │   two small Starting dice first
│   ● ●                                        │
│ SUCCESS (6 total, 7 Rolled − 1 Starting      │
│ Failure)⑦                                    │
│ 2 Aces⑧                                      │
│                        { REPLAY } { CLOSE }  │
╰──────────────────────────────────────────────╯
```

| # | Element | Text | Style | Shown when |
|---|---|---|---|---|
| ① | The check | Its name, no character name: *Sense Motive Check*, *Strength Save* | 22 sp Text bold, left third | Always |
| ② | TN and Bonus | *TN 7, Bonus +1*; no Bonus at 0; *Bonus −2*. Written out — only the Sheet's rows say *B+1*. Once the DM set a Circumstance it is named after the Bonus like any other part. A fudge is never shown. Blank for *Lore (any)* until the DM approves it. | 20 sp Dim bold, centred | Always |
| ③ | The dice | Five to a row, in the roller's dice colour; blank until thrown. Starting dice before the first. | [How a die is drawn](#how-a-die-is-drawn) | Always |
| ④ | Buttons, right-aligned | **Test Roll**; **Public Roll** (gold text); **Roll** (gold text); **Replay**; **Close** | System buttons; greyed while dice tumble | See the table |
| ⑤ | The roll's kind | Right third. *TEST ROLL*, *Waiting for DM*, *Approved*, *PUBLIC ROLL — sending…*, *PUBLIC ROLL*, *NOT sent* on Crimson; *Not approved*, and *NOT sent* when the ask itself failed, on Surface high | 20 sp Text bold on a 12 dp-cornered badge | From the first roll or ask |
| ⑥ | Waiting line | *Waiting for DM to calculate modifiers*; *The DM did not approve this roll.*; *Connection problem* | 18 sp bold, centred | While it applies |
| ⑦ | Result | The Roll Outcome, large (1.6×), then the total and how it was reached: *Success (6 total, 7 Rolled − 1 Starting Failure)*, or *Success (6 total)* with no Starting Value. The dice values are not written out. | 18 sp bold, centred: green for Success, red for Fumble, Text for Failure | After a roll |
| ⑧ | Aces | *N Ace* / *N Aces* | 14 sp Dim | When there are any |

| Button | Shown | Does |
|---|---|---|
| **Test Roll** | At the start, after a Test Roll, after a denial or a failed ask. Never for *Lore (any)*. | Rolls on this tablet only, never shared. Any number of times. |
| **Public Roll** | as Test Roll | Asks the DM first (`POST /api/checks`): *Waiting for DM*. On the DM tablet it rolls and sends at once. |
| **Roll** | Once approved | Rolls at the TN the server sent, landing the dice in the fudge's band, and sends it (`POST /dm/roll` with its `check_id`). |
| **Replay** | After a public roll | Throws the same dice again. A public roll is never rolled twice. |
| **Close** | Always | Closes it; while it waits, withdraws the ask (`POST /api/checks/:id/cancel`). |

A new ask replaces the Character's earlier one. A Lore (any) check is always
public, and shows no dice or TN until the DM approves it with the Lore it is
([social_encounter.md](social_encounter.md) → Skill checks).

## The dice table

An action's dice are thrown right over the screen — no backdrop, no box; the
first tab stays visible underneath ([action_flow.md](../project/action_flow.md)
→ The dice table, for the timing and the rerolls).

```
┌────────────────────────────────────────────────┐
│        Olga attacks Wolf with Great Sword①     │
│ Olga (TN 6) ●●②                                │
│      ⬢  ⬢      ⬢                               │
│   ⬢       ⬢  ⬢     ⬢③                          │
│- - - - - - - - - - - - - - - - - - - - - - - - │  (no line is drawn)
│ Olga (✦ Flaming dice)                          │
│        ⬢✦    ⬢✦④                               │
│- - - - - - - - - - - - - - - - - - - - - - - - │
│ Wolf (TN 9)                                    │
│     ⬢    ⬢   ⬢                                 │
│                                                │
│        Tap anywhere to clear the dice⑤         │
└────────────────────────────────────────────────┘
```

| # | Element | Text | Style |
|---|---|---|---|
| ① | The action's title | `<action>` | Body bold, Text, black shadow, centred 34 dp from the top |
| ② | A strip's label | `<owner> (TN <tn>)`; a weapon's extra dice `<owner> (✦ <what>)`; a Damage Rider `<owner> (<what> Damage)`; Initiative the name alone. Then its Starting dice. | Body bold in the roller's colour, lightened; black shadow; top left of its strip |
| ③ | The dice | Each Roll in its own strip — two Rolls, two halves; three, thirds — the player's own first. Each die flies in, bounces off its strip's edges and the other dice, and stops on its value (about 1.6 s); a second later it turns upright. | In the roller's colour ([dice_colors.md](../project/dice_colors.md)); up to 44 dp |
| ④ | Extra dice | A white **✦** at each die's bottom left | |
| ⑤ | Hint | *Tap anywhere to clear the dice* | 13 sp Text, shadow, centred 18 dp above the bottom, once every die has stopped |

- **Rerolls.** Once upright, a gold **↻** (a nudge: **±**) under each die that
  will change; about four seconds after the first throw stopped, those dice
  are thrown again. After it, the die keeps a small gold badge at its bottom
  right and a much smaller die with its earlier value: top left before a
  reroll, top right before a nudge.
- **It stays** until the player taps the screen, or the turn ends (then it
  clears by itself once the dice stop).
- **Initiative** is thrown the same way, titled *Initiative*, one strip per
  Character, with no borders and no result colours: Initiative has no
  success or failure.
- No dice are thrown on the DM tablet for other people's Rolls.

## How a die is drawn

A d10: a kite face in the body colour, darker edges, a soft shadow.

| State | Body | Number | Border |
|---|---|---|---|
| Blank | The body colour | none | none |
| Tumbling | The body colour | flickers, dark grey `#374151` | none |
| Stopped, a Success (at or above the TN) | The body colour | dark green `#166534` | thick green `#16A34A` |
| Stopped, an Ace (a 10) | The body colour | deep blue `#1E3A8A` | thick blue `#2563EB` |
| Stopped, a 1 | The body colour | dark red `#991B1B` | thick red `#DC2626` |
| Stopped, no effect | The body colour | dark grey `#374151` | none |
| Initiative | The body colour | dark grey | none |

6 and 9 are underlined.

**The body colour** is the roller's own dice colour, the same on every tablet
([dice_colors.md](../project/dice_colors.md)): a player's dice in their colour,
a Roll the DM rolls *for* a player in that player's colour, the DM's own dice
in the DM's. A weapon's extra dice on the player's own Pending Roll take the
flavour's colour ([cards.md](cards.md) → Pending Roll).

**Under an action** (an action card, History) the dice are coloured by what
each counts for, for easy reading: soft green `#86EFAC` a Success, blue
`#93C5FD` an Ace, red `#FCA5A5` a 1, grey `#E5E7EB` no effect — with the
borders above. A die a reroll changed has a small die with its first value at
its top left (a nudge: top right).

**Starting dice.** Each Starting Success is a small blank green d10, each
Starting Failure a small blank red one, before the first die of the first row;
that row holds fewer dice to make room (author, 2026-12-16: before the dice,
never above them). With no dice they are centred. Every place the tablet shows
a Roll's dice shows them: the roll window, the Pending Roll card, the dice
table (after the strip's label) and the saves.

## App changes needed

- **Circumstance** set by the DM is folded into the Bonus but never named in
  the roll window's title (`RollFlow.kt:105, 148-152`).
- **Aces:** the window reads *N crit* / *N crits* (`RollFlow.kt:246-247`).
- **A check the DM tablet rolls for a player** uses the DM's dice colour, not
  the player's (`RollFlow.kt:68`).
- **The dice table's strips** come in the server's order; the player's own
  Roll is put first only for their own prompt
  (`InitiativeScreen.kt:2077-2079, 2103-2107`).
