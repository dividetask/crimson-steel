# Device Tracking and Character Assignment

Crimson Steel identifies a *viewer's role* (DM vs. player) from where the request originates — see `CLAUDE.md` and [menu_layout.md](menu_layout.md). That rule answers "is this the DM?" but it does not answer "**which** player Character is this person?". Each player's tablet must show their own Character.

Device tracking fills that gap. The server remembers every tablet that connects with the app, and each tablet picks what it plays: a Player Character, **DM**, **New Character** or **Shared**. After that first pick, the DM changes it.

## Device identity

A device is a tablet running the Android app ([android_app.md](android_app.md)), recognized by the id it sends in the `crimson_device_id` cookie (see *Android app*, below).

- A record is made the first time the app calls an `/api` route (`current_device` in `lib/helpers.rb`), and its `last_seen` is refreshed on every request.
- **A browser is not a device**. It gets no record and no cookie, is not listed, and plays nobody: a player's browser is only offered the app's download ([menu_layout.md](menu_layout.md) → Players). The APK's routes (`/api/app/…`) make no record either.
- The server's own machine is the DM by its request origin (loopback) and has no record. Any other request is a player's unless it comes from the DM device.

Records written before this rule are cleaned once, when the server first loads them (`DeviceRegistry#migrate!`): a browser's record is dropped unless it is a DM device, and an NPCs tablet becomes unassigned.

## Device Registry

The `DeviceRegistry` class (`lib/device_registry.rb`) owns the device list and persists every mutation to `data/devices.json` (gitignored, like the other `data/` state files). Each record holds only what is needed to recognize the device and resolve its Character:

| Field          | Meaning                                                            |
|----------------|-------------------------------------------------------------------|
| `device_id`    | The id from the cookie (the primary key).                         |
| `character_id` | The Player Character's id, or `null` when it plays none.          |
| `dm`           | `true` on the DM device; absent otherwise.                        |
| `new_character` | `true` while the device builds a new Character ([player_creation.md](player_creation.md)); absent otherwise. |
| `shared`       | `true` on a Shared tablet; absent otherwise.                      |
| `last_seen`    | ISO-8601 timestamp of the device's most recent request. Kept in memory only, since the server started: not saved, so `data/devices.json` does not change on every request. |
| `user_agent`   | The User-Agent string from the device's most recent request (the app's HTTP client), or `null` if none was sent. |
| `v`            | The record's format (2). A record without it is from before 2026-12-18 and is cleaned as above. |

Two rules hold whoever makes the change (the tablet, the Status page, the DM tablet):

- **A Character is on one device.** Giving a device a Character takes it from the device that had it, which plays nobody again and picks anew.
- **One DM device.** Making a device the DM device unassigns the one that was.

## Picking on the tablet

A tablet that plays nobody shows **Who plays on this tablet?** ([before_play.md](../tablet_design/before_play.md)):

- Each Player Character (those tagged `player_character`). One that is on another tablet which is on (heard from in the last 90 seconds) reads *(on another tablet)*; it can still be picked, and that tablet then picks again.
- **DM**, only while no device is the DM device.
- **New Character**: the tablet builds one ([player_creation.md](player_creation.md)).
- **Shared**: a Shared tablet (below).

The pick is confirmed once on the tablet and takes effect at once: nobody approves it, DM included. From then on the tablet is not asked again, and only the DM changes what it plays — on the Status page or on the DM tablet (**Settings → Devices**, below). A tablet the DM unassigns picks again.

`GET /api/hello` lists the choices as `choices: [{ key, label, taken }]` (a Character's id, `dm`, `new`, `shared`), or `null` once the tablet plays someone. `POST /api/assignment` `{ choice }` takes one of those keys: 409 `assigned` when the tablet may not pick, 422 `not offered` for anything else, 409 `taken` when another tablet became the DM device first.

## Device Assignment Stub

The Status page's default landing pane ([menu_layout.md](menu_layout.md), Status page layout) renders the assignment table from `views/_assignment_stub.erb`. Columns:

- **Device** — the eight-character id preview; a DM device looking at the page in its own browser is badged **this device**.
- **App** — the device's recorded `user_agent` string (a dash when none has been captured).
- **Last Seen** — the formatted `last_seen` timestamp.
- **Assigned Character** — the Character's name, **DM**, *new character*, *shared*, or *unassigned*.
- **Change** — a dropdown per row: `(unassign)`, **DM**, **New character**, **Shared**, and each Player Character. **Remove** — a checkbox per row. One **Save** under the table posts every row to `/devices/save`: each row that changed is set, and each ticked row removed, after a confirmation.

**Remove unassigned devices** forgets every device that plays nobody. A removed device that connects again simply appears again, and picks.

`POST /devices/assign` answers the DM only. It takes a `device_id` and a `character_id` (a Character's id, `dm`, `new`, `shared`, or empty to unassign), writes through the registry, and redirects back.

## DM devices

The device whose record carries `dm` is the DM: the app on it is the **DM tablet**, which runs combat so the DM does nothing on the server's machine. `/api/hello` then answers `dm: true`, and the app shows its own Initiative screen, the player's screen with more information and options, a **Sheet** tab, and the **Compendium** tab with the DM's groups. The Sheet tab shows the acting creature's sheet and follows the turn; **Other sheets** opens any creature's (this encounter, the Player Characters, everyone else) and **Current turn** goes back to following. Checks and saves roll from it as they do on a player's sheet, in that creature's name. `GET /api/sheet?creature_id=` and `GET /api/dm/sheets` serve it. It plays no Character while it is the DM device.

There is one DM device. A tablet makes itself the DM device from the picker while there is none; the DM — the server's own machine, or the DM tablet — hands the role to another device, or ends it by giving the device a Character or `(unassign)`. A record the app adopts (its old id renamed to its own) keeps the mark.

### The DM tablet

- **No Encounter page is needed**: an action approved on the tablet is run by the server ([action_flow.md](action_flow.md) → *On the server*) — its steps, Rolls and outcome are asked and shown on the DM tablet and the players' tablets. A page open on the server's machine shows it as *On the DM tablet* and opens no builder for it. An action approved on that page instead runs in the page's builder, and the tablet presses its buttons as before.
- **It plays every creature no player's tablet plays**: enemies, NPCs, players without the app, and the DM's own Luck. Their steps (a defense, a shield, Luck, a damage reaction) and their Rolls are asked on the DM tablet the way a player's tablet is asked for its player's, each headed by the creature's name. Meanwhile the builder leaves those Rolls to the tablet (Roll All does not roll them). The tablet counts as on while it has been heard from in the last 90 seconds; after that the builder rolls them again.
- **Initiative** shows every creature's HP, Mana, Combat Pool and Conditions (nothing hidden). The heading reads *\<name\>'s Turn*, never *Your Turn*, and the bottom bar shows the acting creature, whoever it is.
- **Start Turn.** A turn waits to be started ([encounter_design.md](../common/encounter/encounter_design.md) → *Start Turn*). Until then the tablet shows no actions. Under the order, on any creature's turn, a player's included, it lists the saves that are due (*Afflictions due*, as the DM's page does: [turn_action_stub.md](../common/ui/turn_action_stub.md) → *Afflictions due*; `turn_saves` in `GET /api/initiative`). Each save has its own **Roll** (`POST /api/dm/turn_saves/roll` `{ affliction }`); a player's also has its fudge, its Circumstance and **Approve** until the DM approves it (`POST /api/dm/turn_saves/approve` `{ affliction, fudge, circumstance }`), and its Roll reads **Roll for \<name\>**. A rolled save shows what it will do, and **Change** sets its two numbers (`POST /api/dm/turn_saves/set` `{ affliction, amount, potency }`). Nothing is rolled with dice on the tablet. Then one gold button: **Roll** (every save left) while one is still to be rolled, **Start Turn** once none is (`POST /api/dm/start_turn`). Under it, **Automate Turn** rolls what is left, starts the turn and ends it at once, for a creature that does nothing (`POST /api/dm/automate_turn`). The DM's Encounter page follows by itself.
- **On a creature's turn that it plays**, it offers that creature's actions, as a player's tablet does. **On a player's turn** it offers that player's actions too, so the DM can step in when needed; the player's tablet can still act, and the steps and Rolls of the acting player are asked on both — whichever answers first. What it asks for is approved at once: an action starts on the server; a Move or a Retarget is applied. Before a creature's turn is started, each Affliction save it owes (a bleeding save) is a Roll on the tablet, scored as on the DM page's Start of Turn pane and applied as soon as it is rolled. Start Turn rolls the ones nobody rolled.
- **Approval Requests** are shown one at a time in the Active Box ([cards.md](../tablet_design/cards.md) → Approval Request). There are two kinds, *Requests* and actions *Being resolved*.
- **Requests**: each player's request with **Approve** and **Deny**; a public check from a player's sheet also offers the fudge and Circumstance for that roll (*No fudge, Success, Failure, Critical, Fumble* — [action_flow.md](action_flow.md) → Fudging). An action's Approve asks neither: its Roll waits as an action *Being resolved* for its own Approve, where both are asked once. The first tab turns red while anything waits on the DM's Approve, from any tab.
- **Being resolved**: each action open in a builder — who rolls what and how many Successes (*not shared* until Confirm), a fudge for a player's Roll waiting for the DM and **Approve \<player\>'s roll**, which lets their tablet roll it (a Roll already approved, or a weapon's extra dice rolled with the attack, asks no fudge); the Roll's Circumstance (**−** / **+**) on the same line, for the DM's own Rolls not rolled yet and a player's while it waits ([action_flow.md](action_flow.md) → Fudging); the damage screen's lines once there — tap a number the page lets the DM change (damage, an affliction's amount such as Bleed or Poison, Combat Pool…) to change it, and the page's field takes the new value (`POST /api/dm/flows/:id/field`); and **Approve rolls** (the builder's Confirm, rolling any Roll nobody is asked for first; **Approve Changes** for an action with no Roll, such as a Spell cast without one, whose Mana and dice it approves), **Approve rider rolls**, **Approve damage** (Commit, once the damage screen is up; **Approve** for an action with no damage) and **Cancel**, as the builder offers them. The buttons belong to the action open in the builder now: one the builder left for another action, or the page has not had open lately, shows **Open on the DM's page** instead, which opens it there again. When the page runs code from before the tablet (open since before the server was updated), the tablet says to reload it.
- **DM tools**: buttons at the top of the first tab, under the heading, on anyone's turn. **Adjust a creature** is there in a Social Encounter too. How they look: [dm_tablet.md](../tablet_design/dm_tablet.md) → DM tools.
  - **Adjust a creature** lists the creatures of the encounter, the acting one first. Picking one opens its numbers, each a field to type over: **Minor**, **Moderate** and **Major damage**; **Mana** and **Combat Pool** (what is left, up to the most it can hold; a creature without one has no field); **Main Actions** (the acting creature only, once its turn is started); **Bleeding** (its Potency: 0 ends it, and a creature that was not bleeding bleeds at its own Tier); **Magic toxicity**. **Set** sends the fields that changed. `GET /api/dm/adjust/:combatant_id` answers `{ combatant_id, name, fields: [{ key, label, value, max }] }`; `POST` to it takes `{ values: { <key>: <whole number> } }`. A value under 0, not a whole number, or for a field that creature is not offered refuses the whole request (422) and sets nothing. What is typed lands as written ([encounter_initiative_stub.md](../common/ui/encounter_initiative_stub.md) → *Editing*).
  - **Back to \<name\>'s turn** is for an End Turn made by mistake ([encounter_design.md](../common/encounter/encounter_design.md) → *Back A Turn*): that creature has the turn again and goes on acting. Nobody's actions are undone. Pressed before anything else has happened, it takes the End Turn itself back, with whatever that End Turn ended. After that, the creature acts with what it has left, and its End Turn returns to the turn that was under way. Pressing it again goes back one turn more. Shown while there is a turn to give back (`dm.back_turn` `{ combatant_id, name }` in `GET /api/initiative`); one press, nothing asked, `POST /api/dm/back_turn` (409 with the reason when there is none). An action in progress stays in progress; what the creature that was up had asked for and the DM had not answered is asked again. The DM's Encounter page has the same button.
- **Devices** is a section of the tablet's **Settings**, on the DM tablet only ([settings.md](../tablet_design/settings.md)). It lists every tablet as *\<what it plays\> · \<short id\>*, with *(this tablet)* on its own and *off* on one not heard from lately. Tapping one lists what it may be set to — `(unassign)`, DM, New Character, Shared, each Player Character — and picking that sets it at once. Changing the DM tablet itself, or making another tablet the DM, asks first: this tablet stops being the DM tablet, and Settings closes. `GET /api/dm/devices` answers `{ devices: [{ id, short, label, value, on, mine }], options: [{ key, label }] }`; `POST /api/dm/devices/:id` takes `{ choice }`.
- No dice animations are thrown on the tablet for other people's Rolls.
- **Character bar**: under the title bar, **DM** then every Player Character (`dm_tablet: true` and `characters` in `/api/hello`, also while viewing as one). Tapping a Character makes the tablet behave exactly as that Character's own tablet: the app sends `X-Crimson-As` with its id, and the server answers the DM tablet as that Character's device (`assigned_character_id`; `dm: false`, so no DM view, DM routes or DM-only data), so the DM sees what the player sees. It never levels up or rebuilds the Character. The title bar still reads *DM*. **DM** goes back; so does **Phase**, before listing the Phases. While it views as a Character the server still counts it as the DM tablet that plays the monsters, so their steps wait until it is back on DM.

The **Hotspot** switch stays on the server's own machine: it changes that computer's Wi-Fi ([hotspot.md](hotspot.md)). A DM device's Status page leaves the card out.

A DM device is recognized by its device cookie alone, sent over the LAN unencrypted like everything else: anyone who copies that cookie is the DM until the server's own machine takes the role away.

## Shared tablets

A device marked **Shared** plays every Player Character no device is assigned, for players who share one tablet. Under the title bar the Character bar reads **Shared**, then each of those Characters (*Shared, Olga, Stumpy*). Shared is the default: the tablet shows whichever of them is acting, else one a step waits on (a defense), else the one it showed last. When it moves to another Character by itself, the name at the top flashes. Tapping a name shows that Character until Shared is tapped again (the app sends `X-Crimson-As` with the Character's id; the server answers as them when the id is one the tablet plays). Its Characters' steps and Rolls are asked on it, as a player's own tablet is asked for its player's. Start Combat gives it one **Roll Initiative** button that rolls them all. With every Character on a tablet of its own, it reads *Every Character is on a tablet of its own.*

## Android app

The Android app ([android_app.md](android_app.md)) does not take a random id: it sends **its own per-device id** in the `crimson_device_id` cookie — Android's per-app id, 16 hex digits, the same for every install of this app on that device and different for other apps. The server accepts such an id (`DeviceRegistry::APP_ID`) as the device id, so a tablet is always one device and never turns into a new one. The first time it connects with that id, the app also sends its old, server-issued id (`X-Crimson-Previous-Device`), and the server renames that row to the new id so its Character assignment carries over. Only a server-issued id is taken over this way: naming another app's own id does nothing, as those ids are printed in the logs the devices send. An app Android gives no such id is issued a random one on its first request and keeps it. On Android 8 and later that id also depends on the key the app is signed with, so every build is signed with the one key in the repo ([app_updates.md](app_updates.md) → Signing).
