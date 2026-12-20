# App: Screen Layout

What a tablet running the Android app ([android_app.md](android_app.md)) shows while a Character is being played, and where everything sits. One layout serves every Phase; only the first tab's contents change.

Related: the Sheet tab and the roll window are in [app_sheet.md](app_sheet.md); what each action costs is in [app_actions.md](app_actions.md); how an action runs between tablets is in [action_flow.md](action_flow.md).

## Design rules

1. **One layout.** The same bars in the same places in every Phase, on a player's tablet, a Shared tablet and the DM tablet.
2. **One thing at a time.** The first tab shows the one thing this tablet has to deal with now. Everything else is a tap away, never stacked above it.
3. **The screen says who is waited on.** A red first tab means *you*. The bottom bar names everyone else.
4. **No filler.** No line tells the player what they already know or what happens anyway.

## The frame

```
┌────────────────────────────────────────────────┐
│ Lysander            Phase  History  v0.107  ⚙  │  Title bar
│ DM │ Olga │ Lysander │ Stumpy                  │  Character bar (DM and Shared tablets)
│ Initiative │ Sheet │ Notes │ Compendium        │  Tabs
├────────────────────────────────────────────────┤
│                                                │
│              the tab's contents                │
│                                                │
└────────────────────────────────────────────────┘
```

### Title bar

| Position | Shows |
|---|---|
| Left | The Character's name. *DM* on the DM tablet, whoever it views as. *Crimson Steel* before the tablet plays anyone. |
| Right, in order | **Phase** (DM tablet only) · **History** · the app version, small and grey · the **gear** (Settings) |

- **Phase** changes what the party is doing (*Phase*, below).
- **History** replaces the first tab's live view with what has happened ([action_flow.md](action_flow.md) → History). **Back** returns; a step that starts waiting on the player closes it.
- The **version** is there so a screenshot shows which build it came from.
- The **gear** is also on the screens before play (*Looking for the server*, *No server found*, *Can't reach the server*, *Who plays on this tablet?*), so the debug log can be saved when the app cannot connect.

### Character bar

Shown on the DM tablet and on a Shared tablet only ([device_assignment.md](device_assignment.md)).

| Tablet | First choice | Then |
|---|---|---|
| DM tablet | **DM** | Every Player Character |
| Shared tablet | **Shared** — follows the turn | Each Character it plays |

Picking a Character makes the tablet behave exactly as that Character's own tablet would. The title bar and the Character bar stay as they are. On the DM tablet this is *viewing as* a player: the DM sees what the player sees, never levels up or rebuilds the Character, and the creatures the DM plays wait until the bar is back on **DM**.

### Tabs

| Tab | Shows |
|---|---|
| **Initiative** | The first tab, and the one the app opens on. Its title follows the Phase: **Initiative** in Combat, **Encounter** in a Social Encounter, otherwise the Phase's name. |
| **Sheet** | The character sheet ([app_sheet.md](app_sheet.md)). On the DM tablet, any creature's. |
| **Notes** | The Chronicle notes this Character can see (*Notes tab*, below). |
| **Compendium** | The rules ([compendium.md](compendium.md) → The tablet's Compendium tab). |

**The first tab turns red while something waits on this tablet**: a step of an action, or, on the DM tablet, an Approval Request. From another tab the app also says *Your move: …* once, naming the first tab by the title it has then (*Initiative* or *Encounter*). There is no count or badge.

A Scene has no tab of its own: it shows on the first tab.

## Combat

```
┌────────────────────────────────────────────────┐
│ INITIATIVE — ROUND 1 0/2                       │  Heading (pinned)
│ Your Turn  ●●●●●○○○   2 Main Actions Remaining │
│ HP 30/40   Mana 5/8   Toxicity 2/10            │
├────────────────────────────────────────────────┤
│                                                │
│                  Active Box                    │  scrolls
│                                                │
├────────────────────────────────────────────────┤
│ Lysander  ●●●●●○○○               [ End Turn ]  │  Bottom bar (pinned)
└────────────────────────────────────────────────┘
```

### Heading

Pinned: it stays at the top however far the Active Box scrolls.

- **Line 1** — *INITIATIVE — ROUND 1 0/2*, large. The Round, then the Time Tick within it when a Round has more than one. Before the first turn it reads *INITIATIVE* alone.
- **Line 2** — whose turn it is: *\<name\>'s Turn*, or *Your Turn*, with that Combatant's Combat Pool dice. The DM tablet always reads *\<name\>'s Turn*.
- **On the player's own turn**, also what is left to act with — *2 Main Actions Remaining*; *Full Round Attack* when none are left but weapon attacks can go on; else *No Actions Remaining* — and *HP 30/40   Mana 5/8   Toxicity 2/10*.

**A tap on the heading shows the turn order under it; another tap hides it.** A long order scrolls on its own, so the Active Box stays in view. Each row:

| Part | Shows |
|---|---|
| Place and name | Its place in the order; *Player character* or *Enemy*. |
| Conditions | Afflictions by name (never their Potency), Shock, Pain, its Conditions, and what an attacker gains from: **Unaware** (Round 1, before its turn), **Helpless**, **Flatfooted** (no Combat Pool dice left to defend with). |
| Initiative | Its Initiative dice. |
| State | *Turn*, *Acted* or *Waiting*. |
| HP bar | Green for what is left, then Minor (light red), Moderate (red) and Major (dark red) damage, each a share of maximum HP. |

Everyone sees every creature's conditions and HP bar. Players never see another creature's HP as numbers; the DM tablet adds *current/max*.

### Active Box

One thing at a time: the first row of this table that applies.

| # | Card | When | What it is |
|---|---|---|---|
| 1 | **Approval Request** | DM tablet: something waits on the DM | The first Roll or damage to approve (*Cards*, below). |
| 2 | **Pending Roll** or **Pending Choice** | A step of an action waits on this tablet | A roll with its **Roll** button, or a choice: a defense, an ally's shield, Luck. |
| 3 | **Saves** | The turn has not started and saves are owed | The Affliction saves due before the turn. |
| 4 | **Your Turn** | The player's own turn | The action panel (*The action panel*, below). |
| 5 | **Recent Action** | Otherwise | One line saying what just happened. On anyone else's turn the Free actions and Reactions the player may take follow it. |

Before the first turn, the Active Box holds the Recent Action and *Roll Initiative* (below).

### Bottom bar

Pinned. The player's own row: the name in its Tier colour and the Combat Pool as small d10s. On the DM tablet it shows the acting creature.

On the right, one of:

- **Waiting for Lysander and Cottonballs** — everyone this tablet waits on: the acting creature; the players whose step an action of this player's waits on; *the DM*.
- **End Turn** — on the player's own turn with nothing under way (no roll, request or step pending). It asks *End your turn?* and ends it at once.

Tapping the row opens HP, Mana, Combat Pool, Conditions and Main Actions left.

**Reading the pool.** Remaining dice are filled, spent dice hollow. The fill colour says how much is left: more than half green, a quarter to a half amber, under a quarter red. The player's own pool and Mana already subtract what this turn's pending actions will spend. While the player chooses how many dice an action uses, that many turn yellow, from the left.

### Roll Initiative

Start Combat rolls every creature's Initiative on the server and holds it back ([encounter_design.md](../common/encounter/encounter_design.md) → *Rolling Initiative*). Until the first turn there is no Round and no turn line.

| Tablet | Shows |
|---|---|
| Still to roll | A **Roll Initiative** button and nothing else new, so Free actions can still be taken first. Its dice are thrown over the screen in plain colours with no border: Initiative has no success or failure. A Shared tablet's button rolls all of its Characters at once, each under its name in its own dice colour. |
| Has rolled | *Waiting for: Olga, Lysander, and Stumpy* — the Characters still to roll. |
| DM tablet | **Roll Initiative for Players** while some are still to roll, then **Start Combat**. |

Under that, every tablet shows **the rolls so far**, which are public: each creature that has rolled, in turn order, with its name, its dice and its HP bar, re-ordered as each one rolls; then each Character still to roll, with one greyed, blank die per die it rolls. The creatures no tablet plays are added once the last tablet has rolled.

Everything stays on every screen until the DM presses **Start Combat**, so everyone sees the rolls. Only then does the first turn begin.

## Social Encounter

```
┌────────────────────────────────────────────────┐
│ ☀            The Gilded Stag              date │  Sky bar (pinned)
├────────────────────────────────────────────────┤
│ Scene card                                     │
│ Recent Action                                  │
│ Second box                                     │
└────────────────────────────────────────────────┘
```

Out of combat is combat without initiative: everyone acts at once and pays from the Combat Pool; Main Actions are not counted. Every way the DM passes time gives every Combat Pool back, and so does ending combat.

1. **Sky bar** (pinned) — the title centred: the Scene's name, else the Phase's. The date small on the right. The time is not written: the bar is a sky, and a sun or moon on an arc from the bottom left, over the top middle, to the bottom right tells it. The sun tops the arc at noon and the moon at midnight; each is up twelve hours, so at 06:00 and 18:00 they sit in opposite corners. The sky is day blue or night blue and reddens near 06:00 and 18:00.
2. **Scene card**, when the DM has picked a Scene ([scenes.md](scenes.md)) — its title; the picture as a small square on the left (a tap opens it full screen) with the player text beside it, and on the DM tablet the DM text under that; then its map.
3. **Recent Action**, when there is one.
4. **Second box** — the first of these that applies:

| # | Shows | When |
|---|---|---|
| 1 | **Approval Request** | DM tablet: something waits on the DM. |
| 2 | **Pending Roll** or **Pending Choice** | A step waits on this tablet. |
| 3 | The player's own box (below) | Otherwise. |

**The player's own box**, top to bottom, each part only when it has something to show:

1. **Vitals** — two to a line: HP (with temporary HP), Mana, magic toxicity and Combat Pool. Under them the damage by Severity (coloured as on the HP bar), ability damage, Afflictions and Effects.
2. **Checks from the DM** — each public group check still to roll, else the newest one rolled (*Group checks*, below). While one is still to roll, nothing below it is shown.
3. **Loot** (Looting Phase) — the pile, each item with **Claim** and **Give** (to anyone in the encounter; several ask how many). **Loot** sends what is left to the Party's Sell Pile once every player in the encounter has pressed it (*Loot (1/3)*), or at once when the DM presses it.
4. **Skill checks** — one button per Skill Category, in one row (*Skill checks*, below).
5. **Casting** — each Long Cast under way (*Casting X, until …*).
6. **The action panel**, without Move.

A Character that is not in the encounter reads *Not in the encounter.*

### Skill checks

A tap on a Skill Category (`Skill Categories` in `proficiencies_config.yaml`) lists its Skills with their dice and bonus; a tap on a Skill rolls it as the Sheet does ([app_sheet.md](app_sheet.md) → Rolling). A category holds the Perform, Craft, Game and Profession Skills the Character has.

**Lore.** Knowledge and Observation hold one **Lore (any)** in place of every Lore. The player never says which Lore.

- It is always a public roll (no Test Roll), and the window shows no dice or TN until the DM approves it.
- To approve it the DM picks the Lore: one the Character knows, or Lore (Untrained), each shown with its dice and TN.
- The tablet rolls what the server sends back. The player sees only *Lore check*.

The Sheet's own Skill list still shows each Lore by name.

## Cards

### Approval Request

DM tablet only. The first thing waiting on the DM's Approve — a Roll's fudge and Circumstance, or a hit's damage — with *1 of 3 waiting* when there are more.

- Approving or cancelling it shows the next one at once.
- The answer is sent in the background, in order, and sent again while the connection is down until the server takes it. A refusal brings the request back.
- The queue lives in memory only: after a restart the server asks again for what it still waits on.

**Damage.** An attack whose damage is up is a small card ([action_flow.md](action_flow.md) → *Damage card on the DM tablet*): the headline with its Successes in small print; a line per damage with its total as a gold box and its reckoning; the split under it; **Threshold** as a gold box; Bleed and the like when not 0; **Confirm** and **Cancel**. Tapping a gold box changes that number.

### Pending Roll

A roll waiting on this tablet, top to bottom:

1. **What the roll is for** — *Attacking The Banshee with Greataxe*.
2. **The weapon or check, and its TN** — *Gary Axe (TN 4)*, then *Bonus +4* with its parts small after it: *(+1 Competency +1 Guidance +2 Circumstance)*. With no bonus, no Bonus line.
3. **Rerolls**, small, when there are any (a Condition's, Luck's).
4. **The weapon's extra dice**, one line each, in the flavour's colour:
   - *1 Additional Enhancement Die* — unflavoured dice;
   - *2 Additional Fire Dice (Fire does 1 more damage on a hit)*;
   - *1 Additional Emotional Die (Emotional dice deal 3 damage on an Ace instead of 2)*.

   A weapon has one kind or the other; there is nothing to choose. The note is written from the Damage Type's rules in `encounter_config.yaml`, so a rule that is not in that data is not shown.
5. **The dice** — the player's dice and the extra dice in one row: the player's in their own colour ([dice_colors.md](dice_colors.md)), the extra dice in the flavour's.
6. **Roll** — rolls every line at once.

While the DM has not approved the Roll, the card reads *Waiting for DM to calculate modifiers* and **Roll** is greyed out. Once approved, the Circumstance the DM set is listed like any other Bonus or Penalty. A fudge is never shown.

| Flavour | Dice colour |
|---|---|
| Enhancement (unflavoured) | The player's own |
| Fire | Orange |
| Cold | Ice blue |
| Electricity | Yellow |
| Acid | Lime |
| Emotional | Pink |
| Radiant | Pale gold |
| Demonic | Dark red |
| Force | Violet |
| Any other | Lavender |

### Pending Choice

A choice waiting on this tablet, on anyone's turn ([action_flow.md](action_flow.md) → *Your move*): the action as a heading (*Garroth Vask Attacks Wolf with Great Sword*), the question (*Choose your defense*, *Shield \<ally\>?*, *Use your luck?*), the choices with the dice picker, and one button that names the choice.

### Saves

The Affliction saves a Character owes before its turn ([action_flow.md](action_flow.md) → *Saves before a turn*).

- **Player's tablet** — one card, a line per save. Each save already rolled reads what it will do (*Bleeding: 3 minor damage · Potency 9 → 7*). **Automate saves** rolls the ones left without dice. No action is offered until the turn starts.
- **DM tablet** — the saves due, then one gold button: **Roll** while a save is still to be rolled, **Start Turn** once none is. **Automate Turn** rolls what is left, starts the turn and ends it, for a creature that does nothing; on a player's turn it asks first. Details: [device_assignment.md](device_assignment.md) → *The DM tablet* → Start Turn.

### Recent Action

One bold line in a small card saying what just happened:

- *Banshee hit Lysander for 8 damage*
- *Banshee is attacking you, you cannot dodge (Flatfooted)*

No dice and no buttons: History keeps the dice. The line is gold when it is about this player.

| It is replaced or cleared when | |
|---|---|
| Something newer happens | It takes its place. |
| It becomes the player's turn, or the player has a roll | The turn or the roll is shown instead. |
| A turn ends | Cleared, so the next screen shows whose turn it is. |
| The DM picks another Scene, or None | Cleared. A public roll made in another Scene is never shown. |

What counts as an action, and the wording of each line, is in [action_flow.md](action_flow.md) → *Recent Action*.

## The action panel

One panel serves Combat and Social Encounters, so a Spell or a Consumable is picked the same way in both. Three sections of tiles:

| Section | Tiles | On anyone else's turn |
|---|---|---|
| **Abilities** | One per Spell group, one per active Spell, one per other special action (an Ability such as Rage, **Break Free**, **Finish**, **Retarget**, **Maintain**, **Stop casting**), and **Rituals** out of combat. | Titled **Reactions** when only Spells are left to offer. |
| **Mundane** | One per action, in this order: melee attacks, ranged attacks and **Draw**, **Move**. A weapon's tile carries the weapon's own icon; Move, the boots. | Titled **Free actions**. |
| **Items** | Consumables first, then everything else the Character carries (a tap shows its description). | Not shown. |

Left out of **Items**: what is equipped, Tattoos, Armor, Shields, Clothing, the Sell Pile, and a weapon already under Mundane. Out of combat Move is left out. **End Turn** is the bottom bar's, never a tile.

### Tiles

- Tiles are three across. A tile shows its icon ([spell_icons.yaml](../common/abilities/spell_icons.yaml); an Ability's too) and its name. A Spell group's tile adds its description and, at its top right, the Tiers the Character has, each number in its Tier's colour (*0 2 3*). The Ritual and Sheet tiles do the same.
- A Spell group with one version goes by that version's name. A tile with nothing that can be done now is dimmed.
- An action that ends an Ability, such as **End Rage**, shows the Ability's icon greyed.

**Opening a tile.** A tap moves the tile to the top left with **Back** under it and hides the other tiles. To its right are its action cards: a Spell group's versions, lowest Tier first; an active Spell's actions; or the one card of a single action, which opens at once. The tile or **Back** closes it again and unpicks the choice.

**An action card** reads, top to bottom: *Heal (Invocation +3)*; *4–7 dice · 2 mana*; its Range, Duration, activation and Save; the description. Then, as the action needs them: **Which skill?** (a Bard's Spell), the target, **How many dice?**, and the button that sends it.

### How many dice?

The dice picker under a chosen action: one plain die for each die below the action's minimum (always included), then one numbered die per count.

- A weapon's **Speed** adds one amber die marked **S** on the far left per point of Speed. They light up with the count, so 5 dice at Speed 1 lights 6 dice while the count still reads 5.
- Tapping a die that cannot be picked — a Speed die, one below the minimum, or a count the player cannot afford — flashes it red and does nothing else. The action stays open.

### Picking a target

When there is an Active Map, the target is picked by tapping its token. The map is the player's view: fogged and hidden Tokens are left out.

| On the map | Means |
|---|---|
| Outer ring | The dice colour of the player who plays it ([dice_colors.md](dice_colors.md)); the DM's for monsters and Characters with no tablet. |
| Inner circle | The token's Tier colour. |
| Gold ring with a name | The chosen target. |
| Faded | Cannot be targeted. |
| Red X | Taken out by damage: Dying, Dead, or an attribute at 0 that stops it acting. |

- Pinch to zoom, drag to move.
- Every target also has a name button under the map. A target whose token is not on the Active Map (never placed, hidden, or under fog) can only be picked by its button. Tokens are not placed automatically: the DM places them.
- Picking a target **puts the map away**, so the dice and the button are in view. **Show map** / **Hide map** sits above the target buttons. The map comes back for the next action; on the DM tablet, also when the turn moves to another creature.

The DM's Encounter map on the website rings and crosses out tokens the same way.

## The DM tablet

The DM tablet has the same layout. What it adds:

| Where | Adds |
|---|---|
| Title bar | **Phase**. |
| Character bar | **DM**, then every Player Character to view as. |
| Combat, top of the tab | **DM tools**: **Adjust a creature** and **Back to \<name\>'s turn** ([device_assignment.md](device_assignment.md) → *The DM tablet* → DM tools). |
| Social Encounter, top of the second box | **Adjust a creature**, whenever the encounter has creatures. |
| Active Box | **Approval Request** first; the saves' **Roll** / **Start Turn** / **Automate Turn**; the actions of whichever creature is acting. |
| Social Encounter, under it | **Group checks**, the newest group check, **Pass time**, **Act for**. |
| Settings | **Devices**. |

### Phase

The **Phase** button lists the Phases: **Combat** and **Social Encounter**. Looting, Traveling and Downtime are not offered from the tablet yet. Viewing as a Character, the tablet goes back to **DM** first.

- **Combat** starts a fight. It asks for the **Map** — every Map, and **No map**, starting at the Active Map — then lists every creature with its place in the turn order: **Fudge** (the default: rolled as usual; *No fudge* first in its list) or 1st … Nth, to make sure the big bad goes first, or last ([encounter_design.md](../common/encounter/encounter_design.md) → *Fudged Initiative*). **Start Combat** sends it.
- **Social Encounter** asks which Scene: *None* or an active Scene, the current one ticked. Picking it again while in a Social Encounter switches Scene ([scenes.md](scenes.md)).
- Picking Social Encounter during a fight asks *End combat?* first; yes ends the fight and sets the Phase.

### Pass time and Act for

- **Pass time** — 1 Round, 1 Minute, 10 Minutes, 1 Hour, 8 Hours, Rest night. Each gives every Combat Pool back.
- **Act for** — a chip per creature in the encounter, Player Characters first. Picking one shows that creature's box, and what it asks for is approved at once.

### Group checks

Out of combat the DM tablet opens with **Group checks**:

| Setting | Choices |
|---|---|
| **Silent / Public** | Silent rolls everyone at once on the server; only the DM sees it. Public asks each player picked to roll on their tablet. |
| **Players** | **All** (every Player Character in the encounter) or the ones picked. |
| **NPCs** | **None**, or the NPCs picked. Picking any turns the Skills into opposed pairs. |
| **Circumstance** | **−** / **+**. It applies to the players' rolls only. |
| **Skills** | Perception, Sense Motive, Investigation, Appraisal, Lore. **Lore** asks which Lore; a player without it rolls Lore (Untrained). |

**Against NPCs** the Skills are opposed pairs, the players' Skill first: Deception / Sense Motive, Sense Motive / Deception, Disguise / Perception, Perception / Disguise, Intimidate / Sense Motive, Sense Motive / Intimidate, and Any / Any (which asks the DM for both Skills). The NPCs are rolled at once. The side named by the active Skill (Deception, Disguise, Intimidate) makes the check; Any / Any has the players make it. Each player is matched against each NPC: the checking side's DoIS minus the other's, a success at the Default Success Threshold ([check_resolution_design.md](../common/check_resolution/check_resolution_design.md) → Opposed Checks).

**On a player's tablet** a public check is a card under *Checks from the DM*: the check at the left of its title line — *Deception check*, or *Deception check against Kael and Bran* — and *TN 7, Bonus +1* in the centre; **Roll**, then the dice, the outcome and **Replay**. Until it is rolled the player's box shows only the vitals and the check. For a Lore check the player sees only *Lore check*, the dice and the outcome — never the Lore, the TN or the bonuses.

**Afterwards.** The DM tablet shows the newest group check only, every roll and match, until the next check replaces it. A player's tablet shows each check still to roll, else its newest rolled one. Nothing has a ✕. Each player's roll goes into the Roll Log, so it is in the DM Page's Roll Log and every tablet's History.

## Notes tab

The Chronicle notes this Character can see, grouped by chapter, most recent first: the latest chapter, and its last note, on top. Each note shows two lines of its text and its pictures — the note's own, and on a creature's note the creature's portrait, or its token without one.

- **A tap on a note** opens it in large type with its pictures under it (on the DM tablet the DM's text too), in a panel over most of the screen with the list dimmed around it. The title and a ✕ stay at the top; the rest is dragged to scroll, pinched to zoom and double-tapped back to full size. ✕ or a tap outside the panel closes it.
- **A tap on a picture** in the list opens it full screen: pinch to zoom, drag to pan, a tap closes it.

## Keeping the screen current

The screen on display is refreshed when the server says something changed ([live_updates.md](live_updates.md)), and every 30 seconds just in case. Without a live connection (an older server, say) it falls back to polling: the first tab every 2 seconds, Sheet every 5, Notes every 10. The Compendium is read when the tab or one of its pages is opened, not on every change. A screen is only rebuilt when the server's answer changed.

## Data

What the server sends for each part. Routes are listed in [android_app.md](android_app.md) → API.

| Part | From |
|---|---|
| Character bar | `dm_tablet` and `characters`, or `shared`, in `GET /api/hello`. Viewing as a Character sends the `X-Crimson-As` header with its id. |
| First tab's title | `tab_title` in `GET /api/hello` and `GET /api/initiative`. |
| Heading | `round_label`; `order` (each row's `states` and `hp_bar`). |
| Roll Initiative | `initiative_roll`, `initiative_waiting`, `initiative_board`, `initiative_ready`; `POST /api/initiative/roll`, `POST /api/dm/roll_all_initiative`, `POST /api/dm/start_first_turn`. |
| Approval Request | `dm.requests` and `dm.actions` (a damage card is `card`); `ApprovalOutbox` in the app; `POST /api/dm/flows/:id/field`, `POST /api/dm/flows/:id/command`. |
| Pending Roll, Pending Choice | `prompts`. An attacker's roll carries `title` (the weapon's name) and `bonuses`; an extra-dice line carries `flavor { type, label, note }`. |
| Saves | `turn_saves`, `awaiting_start`; `POST /api/turn/saves/automate`. |
| Recent Action | `latest`. Roll Log entries carry the `scene_id` they were rolled in. |
| Sky bar | `clock { date, minute, title }`. |
| Scene card | `scene`. |
| Skill checks | `skill_categories` (none in combat, none on the DM tablet). A Lore check: `lore_options` on the request, `lore` in `POST /api/dm/checks/:id/approve`, then `dice_count`, `tn`, `starting_value` and `bonus_penalty_list` in `GET /api/checks/:id`. |
| Action panel | `options`; on each: `group`, `group_name`, `group_description`, `icon`, `group_icon`, `icon_ended`, `meta`, `tile_spell`, `not_targets`. |
| Target map | `map` in `GET /api/initiative`. |
| Phase | `POST /api/dm/phase` `{ phase, places, scene_id, map_id }` (`map_id` null for no map); `maps` and `active_map_id` in the DM tablet's `GET /api/initiative`. |
| Pass time, Act for, Loot | `POST /api/dm/time`; `actor_id` on `GET /api/initiative` and the requests; `POST /api/loot/claim`, `/give`, `/sweep` (`lib/routes/downtime_api.rb`). |
| Group checks | `group_checks` (the player's part); `POST /api/dm/group_check`, `POST /api/dm/group_checks/:id/close`, `POST /api/group_checks/:id/roll` (`lib/routes/group_checks.rb`). |

## Not built yet

- **Adjust a creature in a Social Encounter**. The app draws the DM tools in Combat only.
- **The *Your move* notice names the tab by its title.** It says *(Initiative tab)* whatever the tab is titled.
- **Recent Action wording.** Some lines still use the server's older text rather than the short form above (*… you cannot dodge (Flatfooted)*, *critically hit … (2 major damage)*).
- **Five-foot step.** Not offered.
- **Fire's bleeding reduction** is not in the Damage Type data, so the Fire dice note does not mention it.
- **Flavour colours** were chosen without the author and are open to change.
- **Looting, Traveling and Downtime** are not in the tablet's Phase list.
- **A player tablet with several creatures** would get the Character bar, once a device can be assigned more than one.
