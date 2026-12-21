# Cards

The cards the first tab shows one at a time — in Combat's Active Box
([combat.md](combat.md)) and a Social Encounter's second box
([social_encounter.md](social_encounter.md)). How an action runs, who is asked
what and when: [action_flow.md](../project/action_flow.md). Notation:
[README.md](README.md).

| Card | Tablet | When |
|---|---|---|
| [Approval Request](#approval-request) | DM | Something waits on the DM's Approve. |
| [Damage](#damage) | DM | An attack's damage is up. |
| [Pending Roll](#pending-roll) | Any | A roll of an action waits on this tablet. |
| [Pending Choice](#pending-choice) | Any | A choice waits on this tablet: a defense, an ally's shield, Luck. |
| [Saves](#saves) | Any | Affliction saves are owed before a turn. |
| [Recent Action](#recent-action) | Any | Nothing else; what just happened. |
| [Checks from the DM](#checks-from-the-dm) | Player | A public group check, out of combat. |

## Approval Request

DM tablet only. The first thing waiting on the DM's Approve, one at a time.

```
                                   1 of 3 waiting①
╭──────────────────────────────────────────────╮
│ Olga②                                        │
│ Sense Motive check③                          │
│ <*No fudge*>< Success >< Failure >< Critical >< Fumble >④
│ − ±0 +⑤                                      │
│ { APPROVE }           { DENY }⑥              │
╰──────────────────────────────────────────────╯
```

An action being resolved:

```
╭──────────────────────────────────────────────╮
│ Olga Attacks Banshee with Greataxe⑦          │
│ Waiting on Banshee.⑧                         │
│ • Olga — Athletics: waiting for your approval⑨│
│   <*No fudge*>< Success >…  − +2 +           │
│   { APPROVE OLGA'S ROLL }⑩                   │
│ • Banshee — Dodge: 2 successes (not shared)  │
│ Damage      [ 8 ]⑪                           │
│ { APPROVE ROLLS } { APPROVE DAMAGE } { CANCEL }⑫
╰──────────────────────────────────────────────╯
```

| # | Element | Text | Style | Data | Tap | Shown when |
|---|---|---|---|---|---|---|
| ① | Queue | *1 of N waiting* | 13 sp Dim, right-aligned, above the card | `dm.requests`, `dm.actions` | — | More than one waits |
| ② | Who asks | `<actor>` | 13 sp Dim bold | `actor` | — | A request |
| ③ | What | `<text>` | 16 sp Text bold | `text` | — | A request |
| — | Which Lore | One big button per Lore the Character knows and *Lore (Untrained)*, each with its dice and TN | Big button, 15 sp; the picked one filled | `lore_options` | Picks it | A Lore (any) check. Approve without one: notice *Choose the Lore first*. |
| ④ | Fudge | *No fudge*, *Success*, *Failure*, *Critical*, *Fumble*, equal widths | Chips, 12 sp; picked: Crimson, Gold edge | — | Picks it ([action_flow.md](../project/action_flow.md) → Fudging) | A player's public check, or a Roll waiting for approval |
| ⑤ | Circumstance | *−*, the value (*±0* Dim, else signed bold), *+* | Steppers 40 × 36 dp, 16 sp Gold bold; value 15 sp | `circumstance` | Steps it by 1 | as ④; also the DM's own Rolls not rolled yet. Alone (with *Circumstance* as its label) when there is no fudge. |
| ⑥ | Approve / Deny | *Approve*, *Deny* | System buttons, equal widths | — | Answers it; the next card shows at once | A request |
| ⑦ | Action | `<action_line>` | 16 sp Text bold | `action_line` | — | An action |
| ⑧ | Waiting on | *Waiting on \<who\>.* | 13 sp Gold | `waiting_on` | — | While the action waits on someone |
| — | Outdated page | *Reload the Encounter page on the DM's computer.* | 13 sp Red | `page_outdated` | — | The DM's page runs code older than the server |
| ⑨ | Each Roll | *• \<owner\> — \<roll\>: \<state\>* — *N successes* (+ * (not shared)* until Confirm), *waiting for your approval*, or *not rolled* | 14 sp Text | `rolls[]` | — | Always |
| ⑩ | Release | *Approve \<owner\>'s roll* | System button | — | Lets that tablet roll it | A player's Roll waiting for the DM |
| ⑪ | A number the DM may change | `<label>`, then the value in a gold box | Label 14 sp Dim (140 dp); box 15 sp Gold bold, 1 dp Gold edge | `result[]` with `key` | Alert with the label: a signed number, **Set** / **Cancel** (`POST /api/dm/flows/:id/field`) | The damage screen's lines are up |
| ⑫ | The builder's buttons | **Approve rolls** (**Approve Changes** for an action with no Roll), **Approve rider rolls**, **Approve damage** (**Approve** for an action with no damage), **Cancel** — each only when the builder offers it | System buttons, equal widths | — | `POST /api/dm/flows/:id/command`. **Cancel** asks *Cancel \<action\>?* — **Cancel it** / **Keep**. | as offered |
| ⑫ | Open on the DM's page | *Open on the DM's page* | System button | — | Opens it in the builder again | **Instead of** the others, when the builder is on another action or the page has not had it open lately |

**Answers are sent in the background**, in order, and again while the
connection is down until the server takes them (`ApprovalOutbox`, in memory
only). A refusal brings the card back. After a restart the server asks again
for what it still waits on.

## Damage

DM tablet only: an attack whose damage is up replaces its action card
([action_flow.md](../project/action_flow.md) → Damage card on the DM tablet).

```
╭──────────────────────────────────────────────╮
│ Olga hits Banshee  (3 successes)①            │
│ [ 9 ] Slashing damage (6 base + 3 successes)②│
│       2 Moderate, 1 Minor③                   │
│ Threshold [ 4 ] (2 armor + 2 Tier)④          │
│ Bleed  [ 2 ]⑤                                │
│ { CONFIRM }          { CANCEL }⑥             │
╰──────────────────────────────────────────────╯
```

| # | Text | Style | Data |
|---|---|---|---|
| ① | The headline, then its Successes small | 19 sp Text bold; the Successes 0.7× Dim | `card.title`, `card.detail` |
| ② | Per damage: its total in a gold box, then *\<label\> (\<reckoning\>)* | Box as ⑪ above (16 sp); 15 sp Text | `card.lines[]` |
| ③ | The split by Severity | 13 sp Dim | `severity` |
| ④ | *Threshold*, a gold box, its reckoning | 14 sp Dim | `threshold`, `threshold_math` |
| ⑤ | Bleed and the like, when not 0: label and a gold box (or a bold value when it cannot change) | 14 sp | `extras[]` |
| ⑥ | **Confirm** commits; **Cancel** asks first, as above | System buttons | `POST /api/dm/flows/:id/command` |

A tap on a gold box changes that number on the DM's page.

## Pending Roll

A roll waiting on this tablet (author, 2026-12-19). Shown from the moment the
DM's builder opens the action, blank, until the action is committed.

```
╔══════════════════════════════════════════════╗
║ Attacking The Banshee with Greataxe①         ║
║ Banshee deciding on defence②                 ║
║ Gary Axe (TN 4)③   Bonus +4 (+1 Competency   ║
║                    +1 Guidance +2 Circum.)④  ║
║ Full Concealment rerolls every Success⑤      ║
║ 2 Additional Fire Dice (Fire does 1 more     ║
║ damage on a hit)⑥                            ║
║ ● ● ● ● ● ● ● ● ●  ● ●⑦                      ║
║ { ROLL }⑧                                    ║
╚══════════════════════════════════════════════╝
```

After the roll:

```
║ ● ● ● ● ● ● ● ● ●  ● ●                       ║
║ 4 successes · 1 crit (waiting for the DM)⑨   ║
║ Luck rerolled 2 dice⑩                        ║
║ { REPEAT }⑪                                  ║
```

The card: Title-bar colour, 10 dp corners, 14 dp padding, a 2 dp edge — Gold
while it waits on this tablet, else Surface high.

| # | Element | Text | Style | Data | Shown when |
|---|---|---|---|---|---|
| ① | What the roll is for, from the player's side | *Attacking The Banshee with Greataxe*; a target sees *Ash Windmere casting Fire Dart at you*; saves: *Your saves* | H1 Gold | `headline` | Always |
| ② | What it waits on | One line: *\<creature\> deciding on defence*, *Waiting on Reaction Opportunities* (an ally's Shield, Luck, Timely Inspiration), or *Waiting for DM to calculate modifiers* while the DM has not approved the Roll | 14 sp Text | `waiting_for` | While **Roll** is greyed |
| ③ | The weapon or check and its TN | `<weapon> (TN <tn>)`; *TN ?* until the builder reaches the dice | H2 | `title`, `tn` | Always |
| ④ | Bonus | *Bonus +4* (*Penalty −2* when negative), its parts small after it: *(+1 Competency +1 Guidance +2 Circumstance)* — each Bonus or Penalty, then the Roll's Circumstance once the DM set it. A fudge is never shown. | 16 sp bold; the parts 0.75× Dim | `bonuses`, `circumstance` | The Roll has a Bonus or Penalty |
| ⑤ | Rerolls | A Condition's (*Full Concealment rerolls every Success*) and Luck's (*Luck reroll +1 / −2*) | 12 sp Faint | `condition_reroll`, `luck` | Any |
| ⑥ | The weapon's extra dice | One line each: *1 Additional Enhancement Die* (unflavoured); *2 Additional Fire Dice (Fire does 1 more damage on a hit)*; *1 Additional Emotional Die (Emotional dice deal 3 damage on an Ace instead of 2)*. The note is written from the Damage Type's `mechanics` in `encounter_config.yaml`. | 15 sp bold in the flavour's colour; the note 0.85× Dim | `flavor { type, label, note }` | The weapon has extra dice |
| ⑦ | The dice | The player's dice and the extra dice in one row: the player's in their colour, the extra dice in the flavour's (table below). Blank until rolled; Starting dice before the first ([rolling.md](rolling.md)). | Dice | `dice_count`, `starting_value` | Always |
| ⑧ | Roll | *Roll* | System button, full width | — | Rolls every line at once on the dice table, then sends it. Greyed while ② shows. | Until rolled |
| ⑨ | Result | *N successes · K crits*; + * (waiting for the DM)* until the DM confirms; *Rolling…* while thrown | 14 sp Dim | — | After the roll |
| ⑩ | Luck's and a Condition's rerolls | *Luck rerolled 2 dice*; *Full Concealment and Luck rerolled 4 dice*; *Luck: no dice rerolled (none below the TN)* / *(no Successes)*; *Blurred: no dice rerolled (no Aces)* | 12 sp Faint | — | After a roll with a reroll |
| ⑪ | Repeat | *Repeat* | System button | Throws the same dice again on the dice table | After the roll |

| Flavour | Dice colour |
|---|---|
| Enhancement (unflavoured) | The player's own |
| Fire | Orange `#F97316` |
| Cold | Ice blue `#7DD3FC` |
| Electricity | Yellow `#FACC15` |
| Acid | Lime `#84CC16` |
| Emotional | Pink `#EC4899` |
| Radiant | Pale gold `#FDE68A` |
| Demonic | Dark red `#991B1B` |
| Force | Violet `#8B5CF6` |
| Any other | Lavender `#A78BFA` |

The other creatures' Rolls of the action are not on this card: they are thrown
on the dice table as they are shared, and kept in History.

## Pending Choice

A choice waiting on this tablet, on anyone's turn ([action_flow.md](../project/action_flow.md)
→ On the tablet → Your move).

```
╔══════════════════════════════════════════════╗
║ Garroth Vask Attacks Wolf with Great Sword①  ║
║ Choose your defense②                         ║
║ Dodge③                                       ║
║ ● ● ① ② ③ ④ ⑤ ⑥ ⑦ ⑧④                         ║
║ Parry with Rapier (Speed 2)③                 ║
║ S S ● ● ① ② ③ ④ ⑤ ⑥④                         ║
║ 4 dice + Speed 2 = 6 Combat Pool dice⑤       ║
║ < No defense >⑥                              ║
║ { DODGE WITH 4 DICE }⑦                       ║
╚══════════════════════════════════════════════╝
```

Luck:

```
║ Garroth Vask Attacks Wolf with Great Sword   ║
║ Use your luck?   3 Luck remaining②           ║
║ < Help Garroth Vask's Attack >⑥              ║
║ < Hinder Garroth Vask's Attack >             ║
║ < Help Wolf's Dodge >                        ║
║ < No luck >                                  ║
║ { HELP GARROTH VASK'S ATTACK — REROLL 2 DICE }⑦ (green)
```

Card as Pending Roll's, 12 dp padding.

| # | Element | Text | Style | Data | Shown when |
|---|---|---|---|---|---|
| ① | The action | *Garroth Vask Attacks Wolf with Great Sword* — an attack by its weapon type; *You* when it is the player | 20 sp Text bold | `action_line` | Always |
| ② | The question | *Choose your defense*, *Shield \<ally\>?*, *Use your luck?*; then *N Luck remaining* | 17 sp Gold bold; the count 14 sp Dim | `title`, `luck_remaining` | Always |
| ③ | A choice with dice | Its name; a Parry adds *(Speed N)* | 15 sp Text bold | `group_label` | Each such choice |
| ④ | Its dice | **How many dice?** ([action_panel.md](action_panel.md) → How many dice?), one picker per choice | | | as ③ |
| ⑤ | Its cost | *\<n\> dice + Speed \<s\> = \<total\> Combat Pool dice* | 12 sp Dim | | Speed applies and a count is picked |
| — | Can't afford | The reason, or *Not enough Combat Pool.* | 12 sp Red | | Every count is out of reach |
| ⑥ | A plain choice | *No defense*, *No luck*, a Luck line | Chip, full width, 10 dp apart | | Each |
| ⑦ | The button | The choice made: *Dodge with 4 dice*, *Help Garroth Vask's Attack — reroll 2 dice*; *Choose one* (greyed) until then | System button, full width; green fill to help, red to hinder | `POST /api/prompts/:flow_id/:task_id` | Always |

Once answered: *Sent: \<choice\> — waiting for the DM.* (DM tablet: *Sent:
\<choice\>.*), 13 sp Dim, and nothing else. A target with nothing to defend
with is not asked ([action_flow.md](../project/action_flow.md) → Cannot defend);
when it is asked with no way to answer, the reason (16 sp bold) and
**Confirm**.

## Saves

The Affliction saves owed before a turn ([action_flow.md](../project/action_flow.md)
→ Saves before a turn).

**Player's tablet** — one Pending Roll card headed *Your saves*: one line per
save (③–⑦ each), one **Roll** for them all. Each save already rolled reads
what it will do, 15 sp Text: *Bleeding: 3 minor damage · Potency 9 → 7*. Under
the card:

```
{ AUTOMATE SAVES }
```

System button, full width: rolls the saves left without dice
(`POST /api/turn/saves/automate`). Shown while any save is left. No action is
offered until the turn starts.

**DM tablet** —

```
AFFLICTIONS DUE
╭──────────────────────────────────────────────╮
│ Olga: Bleeding①                              │
│ Constitution save, 6 dice②                   │
│ <*No fudge*>< Success >…   − ±0 +            │
│ { APPROVE }  { ROLL FOR OLGA }③              │
╰──────────────────────────────────────────────╯
╭──────────────────────────────────────────────╮
│ Banshee: Poison                              │
│ 3 minor damage · Potency 4 → 3② (gold)       │
│ { CHANGE }③                                  │
╰──────────────────────────────────────────────╯
[■■■■■■■■■■■■■■■■■ Roll ■■■■■■■■■■■■■■■■■■■■■]④
[              Automate Turn                  ]⑤
```

| # | Element | Style | Tap |
|---|---|---|---|
| ① | The save's label | 16 sp Text bold | — |
| ② | What it rolls, or once rolled what it will do | 14 sp; Dim, Gold once rolled | — |
| ③ | **Roll** (the DM's own creature); for a player's save its fudge and Circumstance, **Approve**, **Roll for \<name\>** — then *Waiting for \<name\> to roll.* (13 sp Gold) once approved; **Change** once rolled | System buttons | **Change**: Alert with the label, its amount and *Potency*, **Set** / **Cancel** |
| ④ | **Roll** while a save is left, then **Start Turn** | Big button, gold-filled, 18 sp | Rolls every save left / starts the turn |
| ⑤ | **Automate Turn** | Big button, gold outline, 16 sp | Rolls what is left, starts the turn and ends it. On a player's turn it asks *Automate \<name\>'s turn? Their saves are rolled and their turn ends.* — **Automate** / **Cancel**. |

## Recent Action

One line saying what just happened ([action_flow.md](../project/action_flow.md)
→ Recent Action, for what counts and its wording).

```
╭──────────────────────────────────────────────╮
│ Banshee hit Lysander for 8 damage            │
╰──────────────────────────────────────────────╯
```

A small card: Surface, 8 dp corners, 8 dp padding, 6 dp above. The line is
15 sp bold: **Gold** when it is about this player, else Text. No dice and no
buttons: History keeps the dice. Data: `latest`.

| It is replaced or cleared when | |
|---|---|
| Something newer happens | It takes its place. |
| It becomes the player's turn, or the player has a roll | The turn or the roll is shown instead. |
| A turn ends | Cleared, so the next screen shows whose turn it is. |
| The DM picks another Scene, or None | Cleared. A public roll made in another Scene is never shown. |

## Checks from the DM

A public group check, on a player's tablet out of combat
([dm_tablet.md](dm_tablet.md) → Group checks).

```
CHECKS FROM THE DM
╭──────────────────────────────────────────────╮
│ Deception check   TN 7, Bonus +1             │
│ against Kael and Bran①                       │
│ ○ ○ ○ ○ ○ ○ ○②                               │
│ [■■■■■■■■■■■■■■■■■ Roll ■■■■■■■■■■■■■■■■■■■]③│
╰──────────────────────────────────────────────╯
```

Rolled:

```
│ ● ● ● ● ● ● ●                                │
│ Success④                                     │
│ Succeeded against Kael                       │
│ Failed against Bran⑤                         │
│ ( Replay )⑥                                  │
```

| # | Element | Text | Style | Data |
|---|---|---|---|---|
| ① | Title line | The check at the left — *Deception check*, or *Deception check against Kael* (*against Kael and Bran*) — and *TN 7, Bonus +1* in the centre. A Lore check: *Lore check*, no TN or bonus. A check against a hidden creature: no *against*. | 18 sp Text bold; the TN 17 sp Dim bold, centred | `title`, `params` |
| ② | The dice | In the player's colour; blank until rolled | Dice, twelve to a row, from the left | `dice_count` |
| ③ | Roll | *Roll* | Big button, gold-filled, 18 sp | `POST /api/group_checks/:id/roll` |
| ④ | Outcome | *Success*, *Failure* | 18 sp bold; green for Success, else red | `outcome` |
| ⑤ | Against each NPC | *Succeeded against \<npc\>* / *Failed against \<npc\>* | Body | `against` |
| ⑥ | Replay | *Replay*, once rolled | Pill | Throws the same dice again |
| ⑦ | Dismiss | *Dismiss*, once rolled | Pill, beside Replay | `POST /api/group_checks/:id/dismiss`: off this tablet only |

Each check still to roll is shown, else the newest one rolled. Until it is
rolled the player's box shows only the vitals and the check. A Phase change
ends every check.

## Not built yet

- **Fire's bleeding reduction** is not in the Damage Type data, so the Fire
  dice note does not mention it.
- **The flavour colours** were chosen without the author and are open to change.

## App changes needed

- **Pending Roll ①** shows the action's third-person line (*Ash Attacks The
  Banshee with …*, *\<name\>'s saves*) instead of the player's own headline
  (`InitiativeScreen.kt:2165`).
- **Pending Roll ②** shows two waiting lines while the DM has not approved
  (*Waiting on the DM* at the top and *Waiting for DM to calculate modifiers*
  under the dice; `InitiativeScreen.kt:2166, 2229`): one line, at the top.
- **Pending Roll ⑩ and ⑪** (the reroll line and **Repeat**) are on the older
  roll card only, which the live screen no longer uses
  (`InitiativeScreen.kt:2298, 2334`).
- **Saves on a player's tablet:** with two or more saves only the first is
  shown and rolled, and the second never gets a **Roll**
  (`InitiativeScreen.kt:2158-2160, 2207`); **Automate saves** is never shown
  while a save is left, because the saves' Pending Roll takes the box first
  (`InitiativeScreen.kt:157`).
- **Open on the DM's page** is added beside the other buttons instead of
  replacing them (`InitiativeScreen.kt:1071-1078`).
