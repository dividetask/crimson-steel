# Device Tracking and Character Assignment

Crimson Steel identifies a *viewer's role* (DM vs. player) from where the request originates — see `CLAUDE.md` and [menu_layout.md](menu_layout.md). That rule answers "is this the DM?" but it does not answer "**which** player Character is this person?". A household may have several player devices on the LAN, and each player's app must show their own Character.

Device tracking fills that gap. The server remembers every device that connects and lets the DM bind a player Character to each one, so a returning device plays its assigned Character. The DM can also make a device a **DM device** (below), so the DM is not tied to the server's own machine.

## Device identity

Identity is a per-device cookie, independent of the DM/player rule:

- On a device's first request the server mints a random UUID and sets it in a long-lived `crimson_device_id` cookie (`HttpOnly`, root path, multi-year expiry).
- Subsequent requests present the cookie, so the server recognizes the device.
- The server's own machine is the DM by its request origin (loopback), whatever its device record says. Any other device is a player unless its record marks it a DM device.

The lookup runs in a `before` filter (see `lib/routes/devices.rb`) so any device that loads any page is recorded the first time it is seen and has its `last_seen` refreshed on return. Static assets do not trigger it.

## Device Registry

The `DeviceRegistry` class (`lib/device_registry.rb`) owns the device list and persists every mutation to `data/devices.json` (gitignored, like the other `data/` state files). Each record holds only what is needed to recognize the device and resolve its Character:

| Field          | Meaning                                                            |
|----------------|-------------------------------------------------------------------|
| `device_id`    | The UUID from the cookie (the primary key).                       |
| `character_id` | The assigned player Character's id, or `null` when unassigned.    |
| `dm`           | `true` on a DM device; absent otherwise.                          |
| `new_character` | `true` while the device builds a new Character ([player_creation.md](player_creation.md)); absent otherwise. |
| `shared` / `npcs` | `true` on a Shared tablet / an NPCs tablet; absent otherwise. |
| `last_seen`    | ISO-8601 timestamp of the device's most recent request. Kept in memory only, since the server started: not saved, so the committed `data/devices.json` does not change on every request. |
| `user_agent`   | The browser User-Agent string from the device's most recent request, or `null` if none was sent. A diagnostic aid for device-specific display problems. |

The registry starts empty and contains only devices that have genuinely connected — the DM's own machine appears on first load, and each player device is added on its first request. The stub shortens device ids to eight characters for display.

## Device Assignment Stub

The Status page's default landing pane ([menu_layout.md](menu_layout.md), Status page layout) renders the assignment table from `views/_assignment_stub.erb`. Columns:

- **Device** — the eight-character id preview; the viewing device is badged **this device**.
- **Browser** — the device's recorded `user_agent` string (a dash when none has been captured), so the DM can see what each device is running.
- **Last Seen** — the formatted `last_seen` timestamp.
- **Assigned Character** — the bound Character's name, **DM** for a DM device, or *unassigned*.
- **Change** — a Character dropdown per row, and **Remove** — a checkbox per row (none on the DM's own device). One **Save** under the table posts every row to `/devices/save`: each row whose Character changed is assigned, and each ticked row removed, after a confirmation. A DM device is changed only from the server's own machine; from elsewhere its row is skipped.

The dropdown is populated from the live player Characters (those tagged `player_character`). Choosing `(unassign)` clears the binding. On the server's own machine it also offers **DM** (see *DM devices*). **New character** has the device's player build a new Character in the app; once it is made, the device is assigned to it ([player_creation.md](player_creation.md)). The row then reads *new character*.

**Shared** makes the device a Shared tablet (below); the row reads *shared*. **NPCs** makes it an NPCs tablet (below); the row reads *NPCs*.

`POST /devices/assign` answers the DM only: a player device cannot reassign itself or anyone else. It takes a `device_id` and a `character_id` (empty = unassign, `dm` = make it a DM device), writes through the registry, and redirects back.

## DM devices

A device whose record carries `dm` is the DM: its browser gets the DM's menu, pages and controls, exactly as the server's own machine does. It plays no Character — making a device a DM device clears its Character, and giving it a Character (or `(unassign)`) ends its being one.

Only the server's own machine (a loopback request) makes a device a DM device, and only it changes or removes one. So on a DM device the dropdown has no **DM** choice, a DM device's row has no controls, and the routes refuse both. A DM device does everything else on the page: assigning Characters, removing other devices, dice colours.

Not offered, and refused: **the row of the server's own machine** — it is the DM already.

The **Android app** can be a DM device too: the **DM tablet**, which runs combat so the DM does nothing on the server's machine. `/api/hello` then answers `dm: true`, and the app shows its own Initiative screen, the player's screen with more information and options, a **Sheet** tab, and the **Compendium** tab with the DM's groups (no other tabs, no web pages — those stay in a browser). The Sheet tab shows the acting creature's sheet and follows the turn; **Other sheets** opens any creature's (this encounter, the Player Characters, everyone else) and **Current turn** goes back to following. Checks and saves roll from it as they do on a player's sheet, in that creature's name. `GET /api/sheet?creature_id=` and `GET /api/dm/sheets` serve it. It never plays a Character while it is a DM device; giving it one (or `(unassign)`) brings back the player screens. A record the app adopts (its old id renamed to its own) keeps the mark.

### The DM tablet

- **No Encounter page is needed** (author, 2026-12-17): an action approved on the tablet is run by the server ([action_flow.md](action_flow.md) → *On the server*) — its steps, Rolls and outcome are asked and shown on the tablet and the phones. A page open on the server's machine shows it as *On the DM tablet* and opens no builder for it. An action approved on that page instead runs in the page's builder, and the tablet presses its buttons as before.
- **It plays every creature no player's phone plays**: enemies, NPCs, players without the app, and the DM's own Luck. Their steps (a defense, a shield, Luck, a damage reaction) and their Rolls are asked on the tablet the way a phone is asked for its player's, each headed by the creature's name. Meanwhile the builder leaves those Rolls to the tablet (Roll All does not roll them). The tablet counts as on while it has been heard from in the last 90 seconds; after that the builder rolls them again.
- **Initiative** shows every creature's HP, Mana, Combat Pool and Conditions (nothing hidden). The heading reads *\<name\>'s Turn*, never *Your Turn*, and the bar at the bottom shows the acting creature, whoever it is.
- **Start Turn.** A turn waits to be started ([encounter_design.md](../common/encounter/encounter_design.md) → *Start Turn*). Until then the tablet shows no actions. Under the order, on any creature's turn, a player's included, it lists the saves that are due (*Afflictions due*, as the DM's page does: [turn_action_stub.md](../common/ui/turn_action_stub.md) → *Afflictions due*; `turn_saves` in `GET /api/initiative`). Each save has its own **Roll** (`POST /api/dm/turn_saves/roll` `{ affliction }`); a player's also has its fudge, its Circumstance and **Approve** until the DM approves it (`POST /api/dm/turn_saves/approve` `{ affliction, fudge, circumstance }`), and its Roll reads **Roll for \<name\>**. A rolled save shows what it will do, and **Change** sets its two numbers (`POST /api/dm/turn_saves/set` `{ affliction, amount, potency }`). Nothing is rolled with dice on the tablet. Then one gold button: **Roll** (every save left) while one is still to be rolled, **Start Turn** once none is (`POST /api/dm/start_turn`). Under it, **Automate Turn** rolls what is left, starts the turn and ends it at once, for a creature that does nothing (`POST /api/dm/automate_turn`). The DM's Encounter page follows by itself.
- **On a creature's turn that it plays**, it offers that creature's actions, as a player's phone does. **On a player's turn** it offers that player's actions too, so the DM can step in when needed (author, 2026-12-16); the player's tablet can still act, and the steps and Rolls of the acting player are asked on both — whichever answers first. What it asks for is approved at once: an action starts on the server; a Move or a Retarget is applied. Before a creature's turn is started, each Affliction save it owes (a bleeding save) is a Roll on the tablet, scored as on the DM page's Start of Turn pane and applied as soon as it is rolled. Start Turn rolls the ones nobody rolled.
- **Requests**: each player's request with **Approve** and **Deny**; a public check from a player's sheet also offers the fudge and Circumstance for that roll (*No fudge, Success, Failure, Critical, Fumble* — [action_flow.md](action_flow.md) → Fudging). An action's Approve asks neither: its Roll waits under *Being resolved* for its own Approve, where both are asked once (author, 2026-12-16). The Initiative tab's badge counts what waits on the DM's Approve, from any tab.
- **Being resolved**: each action open in a builder — who rolls what and how many Successes (*not shared* until Confirm), a fudge for a player's Roll waiting for the DM and **Approve \<player\>'s roll**, which lets their phone roll it (a Roll already approved, or a weapon's extra dice rolled with the attack, asks no fudge); the Roll's Circumstance (**−** / **+**) on the same line, for the DM's own Rolls not rolled yet and a player's while it waits ([action_flow.md](action_flow.md) → Fudging); the damage screen's lines once there — tap a number the page lets the DM change (damage, an affliction's amount such as Bleed or Poison, Combat Pool…) to change it, and the page's field takes the new value (`POST /api/dm/flows/:id/field`); and **Approve rolls** (the builder's Confirm, rolling any Roll nobody is asked for first; **Approve Changes** for an action with no Roll, such as a Spell cast without one, whose Mana and dice it approves), **Approve rider rolls**, **Approve damage** (Commit, once the damage screen is up; **Approve** for an action with no damage) and **Cancel**, as the builder offers them. The buttons belong to the action open in the builder now: one the builder left for another action, or the page has not had open lately, shows **Open on the DM's page** instead, which opens it there again. When the page runs code from before the tablet (open since before the server was updated), the tablet says to reload it.
- **DM tools** (author, 2026-12-18): two buttons at the top of Initiative, under the turn's heading, on anyone's turn. Adjust is there out of combat too.
  - **Adjust a creature** lists the creatures of the encounter, the acting one first. Picking one opens its numbers, each a field to type over: **Minor**, **Moderate** and **Major damage**; **Mana** and **Combat Pool** (what is left, up to the most it can hold; a creature without one has no field); **Main Actions** (the acting creature only, once its turn is started); **Bleeding** (its Potency: 0 ends it, and a creature that was not bleeding bleeds at its own Tier); **Magic toxicity**. **Set** sends the fields that changed. `GET /api/dm/adjust/:combatant_id` answers `{ combatant_id, name, fields: [{ key, label, value, max }] }`; `POST` to it takes `{ values: { <key>: <whole number> } }`. A value under 0, not a whole number, or for a field that creature is not offered refuses the whole request (422) and sets nothing. What is typed lands as written ([encounter_initiative_stub.md](../common/ui/encounter_initiative_stub.md) → *Editing*).
  - **Back to \<name\>'s turn** is for an End Turn made by mistake ([encounter_design.md](../common/encounter/encounter_design.md) → *Back A Turn*): that creature has the turn again and goes on acting. Nobody's actions are undone. Pressed before anything else has happened, it takes the End Turn itself back, with whatever that End Turn ended. After that, the creature acts with what it has left, and its End Turn returns to the turn that was under way. Pressing it again goes back one turn more. Shown while there is a turn to give back (`dm.back_turn` `{ combatant_id, name }` in `GET /api/initiative`); one press, nothing asked, `POST /api/dm/back_turn` (409 with the reason when there is none). An action in progress stays in progress; what the creature that was up had asked for and the DM had not answered is asked again. The DM's Encounter page has the same button.
- No dice animations are thrown on the tablet for other people's Rolls.

The **Hotspot** switch stays on the server's own machine: it changes that computer's Wi-Fi ([hotspot.md](hotspot.md)). A DM device's Status page leaves the card out.

A DM device is recognized by its device cookie alone, sent over the LAN unencrypted like everything else: anyone who copies that cookie is the DM until the server's own machine takes the role away.

## Shared tablets

A device marked **Shared** plays every Player Character no device is assigned, for players who share one tablet. Under the app's top bar a second row reads **Current**, then each of those Characters (*Current, Olga, Stumpy*). Current is the default: the tablet shows whichever of them is acting, else one a step waits on (a defense), else the one it showed last. When it moves to another Character by itself, the name at the top flashes. Tapping a name shows that Character until Current is tapped again (the app sends `X-Crimson-As` with the Character's id; the server answers as them when the id is one the tablet plays). Its Characters' steps and Rolls are asked on it, as a phone is asked for its player's. Start Combat gives it one **Roll Initiative** button that rolls them all.

## NPCs tablets

A device marked **NPCs** (`npcs: true` in its record) plays every non-player Combatant — enemies and friendly NPCs alike — while combat lasts, exactly as a player's phone plays their Character (author, 2026-12-17):

- **Who.** Every Combatant that is not a Player Character, from Start Combat (Initiative included) until combat ends. Out of combat it plays nobody and shows the waiting screen of an unassigned device.
- **Picker.** The Shared tablet's row: **Current**, then each Combatant it plays by its tracker name (`shared` in `/api/hello`, `X-Crimson-As` with the Creature's id). Current follows the acting NPC, else one a step waits on.
- **As a player.** Its actions are requests the DM approves; its Rolls are a player's (approved, with a fudge); its Initiative and Affliction saves are rolled on it; the DM starts each NPC's turn. It sees what a player sees — its own NPC in full (HP, Mana, Combat Pool, Conditions, the Sheet tab), every other non-player Combatant redacted — and no DM routes or DM information.
- **With a DM tablet.** The NPCs' steps and Rolls are asked on both; whichever answers first.
- **While it is off.** It counts as on while it has been heard from in the last 90 seconds, as the DM tablet does; after that the NPCs are the DM's again (the DM tablet, or the Encounter page's Roll All).

## Android app

The Android app ([android_app.md](android_app.md)) does not take a random id: it sends **its own per-phone id** in the `crimson_device_id` cookie — Android's per-app id, 16 hex digits, the same for every install of this app on that phone and different for other apps. The server accepts such an id (`DeviceRegistry::APP_ID`) as the device id, so a phone is always one device and never turns into a new one. The first time it connects with that id, the app also sends its old, server-issued id (`X-Crimson-Previous-Device`), and the server renames that row to the new id so its Character assignment carries over. It appears in the assignment table like any device (its Browser column shows the app's HTTP client). Until the DM assigns it a Character, the app shows a waiting screen with the device's eight-character id so the DM can find the right row.

The DM can **Remove** any device on the Status page (except their own; tick its box, then Save), or **Remove unassigned devices** in one go, which keeps DM devices. A removed device that connects again simply appears again.
