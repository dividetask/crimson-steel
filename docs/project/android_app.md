# Android App

A native Android client for Crimson Steel DM Tools. It has its own GUI (not a WebView) and gets everything from the Ruby server over the local Wi-Fi network. Players play here: the website is the DM's ([menu_layout.md](menu_layout.md) → Players).

The Gradle project lives in `android/` and is built by `build_branches.sh` (see the claude-basics repository). Built APKs are committed to `android/versions/` ([app_updates.md](app_updates.md)).

Runs on Android 5.1 (API 22) and newer, so the Fire 7 (2017, Fire OS 5) can use it. On older Android a few extras are missing: screenshots are sent only from Android 14, Save debug log writes straight to Downloads only from Android 10, and tapped cards flash a ripple only from Android 6.

**Tablet or phone.** These documents say *tablet* for any device running the app; a phone works the same.

## The app's documents

| Document | Covers |
|---|---|
| [docs/tablet_design/](../tablet_design/README.md) | **What every screen looks like**: the frame, connecting and picking, Combat, Social Encounter, the cards, the action panel, rolling, the Sheet, Notes, the Compendium tab, History, Settings, the DM tablet, New Character and Level up. Each file ends with the app changes it still needs. |
| [app_actions.md](app_actions.md) | Every action a Character can take from the tablet, what it costs, and how it is sent. |
| [action_flow.md](action_flow.md) | How an action runs between the tablets, the DM tablet and the DM's page. |
| [app_connecting.md](app_connecting.md) | Finding the server; Wi-Fi, mobile data, VPNs and the hotspot. |
| [device_assignment.md](device_assignment.md) | Which tablet plays whom; the DM tablet; Shared tablets. |
| [player_creation.md](player_creation.md), [level_up.md](level_up.md), [rebuild_characters.md](rebuild_characters.md) | New Character, Level up and rebuilding on the tablet. |
| [app_updates.md](app_updates.md), [device_logs.md](device_logs.md) | Installing and updating the app; the logs and screenshots it sends. |
| [dice_colors.md](dice_colors.md), [action_sounds.md](action_sounds.md), [live_updates.md](live_updates.md) | Dice colours, sounds, and how the screen stays current. |

## Which Character the app shows

The app is identified by the `crimson_device_id` cookie, which it sends on every request: its own per-device id ([device_assignment.md](device_assignment.md) → Android app).

- **While it plays nobody** it shows **Who plays on this tablet?**: each Player Character, **DM** (while no tablet is the DM), **New Character** and **Shared** ([device_assignment.md](device_assignment.md) → Picking on the tablet). A pick is confirmed, takes effect at once, and is the DM's to change afterwards. The app re-checks every few seconds.
- **A device set to New Character** shows the New Character screen instead ([player_creation.md](player_creation.md)).
- **While playing**, it checks again whenever the server says something changed (every 4 seconds without live updates). When the DM sets the device to another Character, the app switches to them by itself (*You are now \<name\>*), on the same tab, with no restart.
- **The DM tablet.** A request from the app is a player's unless the DM has made that tablet the DM device. Then `/api/hello` answers `dm: true` and the app is the DM tablet ([device_assignment.md](device_assignment.md) → The DM tablet): the same screen played as the DM, a Sheet tab that opens any creature's sheet, a Notes tab with every note and its DM text (`GET /api/notes` sends `dm_body`, read only), and the Compendium with its DM pages. Taking the role away brings back the picker or the player screens at the next check.

## Player visibility

The API answers only for the Character the tablet plays:

| What | A player sees |
|---|---|
| A Player Character in the turn order | Name, place, whether it has acted, HP, Mana, Combat Pool, Conditions, and its Tier (for the name's colour). |
| Any other creature in the turn order | Name, place, whether it has acted, its Combat Pool, its HP bar (never the numbers) and the names of its conditions (never an Affliction's Potency). HP numbers and Mana are marked hidden and the app shows *?*. No Tier. |
| Notes and scene entries | Only those visible to the Character (`visible_to`), and only the public text, never `dm_description`. |
| A hidden creature | Never sent ([scenes.md](scenes.md) → Hidden creatures). |

Redaction is `Encounter::Visibility`; the DM tablet sees everything.

## Settings

Reached from the gear at the top of every screen; **Done** (or back) returns to where the player was. What it shows: [settings.md](../tablet_design/settings.md). Its rules:

- **Server** shows the server the app is talking to, never a remembered address. **Search for the server again** forgets the remembered server and searches from scratch ([app_connecting.md](app_connecting.md)).
- **Devices** is on the DM tablet only ([device_assignment.md](device_assignment.md) → The DM tablet → Devices).
- **Save debug log** saves `crimson-steel-debug-<date>-<time>.log` in the device's **Downloads** folder (Android 10+: straight into Downloads, no permission; Android 5.1–9: the system "save as" picker). **Copy log to clipboard** keeps a very long log's newest 2,000 lines. There is no share sheet ([device_logs.md](device_logs.md)).

## Pop-ups

Every pop-up (the app's own panels and Android's alerts) is at most 60% of the screen wide and 60% tall, so 20% stays clear at every edge (author, 2026-12-28); a longer one scrolls inside (`Popup.SHARE`, `showFit()`). The full-screen picture zoom is not a pop-up.

## The server does the math

The server computes every Roll's Dice Count, final TN and Starting Value (Proficiencies, Dice Resolution, and the Character's items and active Modifiers), so the app and the web sheet always agree; the app only throws and scores the dice. It also writes every line of the math behind a number (`lib/sheet_math.rb`, worded by `lib/sheet_cards.rb`) from the same code that computes the number, so the math always ends on what the sheet shows. A Creature whose Tier is hidden (`hide_tier`) gets no math, no pop-ups and no **?**, because the math names the Tier.

## Debug log

A plain-text file in the app's private storage (`debug.log`), one line per event: `yyyy-MM-dd HH:mm:ss.SSS [tag] message`. It is capped at 512 KB; past that the oldest half is dropped. Lines are also written to logcat.

What is logged:

- `session` — app start (version, Android release, phone model), each search step and its result, the connection (server, campaign, device id, Character), forgetting the server.
- `discovery` — the phone's network interfaces and broadcast addresses, every probe sent (or the error), every reply received, and timeouts.
- `http` — every request that fails or changes status, and every POST (turn requests, inventory actions, public rolls), with the status and time taken; the device id the first time the server issues it. Repeated polling GETs with an unchanged status are not repeated in the log.
- `main` — which screen is showing (searching, no server, waiting, playing, DM), losing the server, being unassigned.
- `route` — the phone's networks when a search starts (what each is, its addresses, whether it has internet, which one takes the app's connections), each change between the Wi-Fi itself, the phone's own route and sending nothing, and Android refusing the first.
- `crash` — any uncaught exception, with its stack trace, before the app closes.

The saved file starts with a header: the version, Android release and phone model, the same Server / Last server / Search rows as Settings, the device id and Character, whether a VPN is on, the phone's network addresses (interface name, what it is, address, broadcast address), and the time it was saved. Nothing secret is logged; the device cookie only ever appears as its first 8 characters.

## API

All endpoints answer JSON for the device's Character, or `409 {"error":"unassigned"}` while it plays nobody. Implemented in `lib/routes/api.rb`. These are the main routes; each feature's document lists its own.

| Endpoint | Returns / does |
|---|---|
| `POST /api/assignment` | `{ choice }`: a tablet that plays nobody picks for itself, one of the keys in `/api/hello`'s `choices` ([device_assignment.md](device_assignment.md) → Picking on the tablet). 409 once it plays someone, 422 for a choice not offered. |
| `GET /api/dm/devices`, `POST /api/dm/devices/:id` | The DM tablet's **Devices**: every tablet with what it plays, and `{ choice }` to change one ([device_assignment.md](device_assignment.md) → The DM tablet), in its Settings. |
| `GET /api/hello` | Server identity, campaign name, the device's short id, the assigned Character (or `null`), `choices` (what a tablet that plays nobody may pick: `[{ key, label, taken }]`, else `null`), and `hotspot`, `hotspot_password`, `hotspot_bssid`: the server's hotspot by name and what rejoins it, when the request came in over it ([hotspot.md](hotspot.md)), else `null`; and `levels_owed`, the levels the Character is below the DM's (0 for a DM device or a Shared tablet), which opens Level up; and `rebuild`, true while the DM's rebuild waits on the character's New Character steps ([rebuild_characters.md](rebuild_characters.md)). |
| `GET /api/sheet` | The character sheet with server-computed Rolls, the math behind each number (`math`, `check_math`, `save_math`), and `levels_to_take`: the levels the Character is below the DM's ([level_up.md](level_up.md)). |
| `POST /api/level_up` | Body `{ "answers": [...] }`, the answers for every level owed in one list: where they lead — `owed`, `answers` (those that stand), `summary`, `question` (`{ title, kind, count, options, attributes }`, or `null` once the levels can be taken), `error` and `sheet` (the Character as the answers leave it). With `"commit": true` it takes every level owed. `403` with none owed ([level_up.md](level_up.md)). |
| `GET /api/inventory` | Equipped, carried and Sell Pile rows, as the web inventory stub shows them. |
| `GET /api/initiative` | Everything the first tab shows (*What each part reads*, below): combat state, the turn order with what this viewer may see, the player's pool / Main Actions / Mana, and on their turn the options and this turn's requests. |
| `POST /api/turn/requests` | Body `{ "key": "<option key>", "dice": <n>, "target_id": <Combatant id> }` (`dice` and `target_id` when the option asks for them). Asks for an action, which starts or applies at once ([app_actions.md](app_actions.md) → Sending an action). An option's `not_targets` lists the Combatants its target picker leaves out. |
| `POST /api/turn/requests/:id/delete` | Withdraws one of this turn's requests. |
| `GET /api/history` | What has happened: the committed actions with their outcome and shared Rolls ([action_flow.md](action_flow.md) → History). |
| `GET /api/prompts`, `POST /api/prompts/:flow_id/:task_id` | Attack steps waiting on this player, and answering one ([action_flow.md](action_flow.md)). |
| `GET /api/notes` | Chronicle entries visible to the Character (public text only), with chapter names. |
| `GET /api/scene` | Current chapter, in-game time, and the active Chronicle entries visible to the Character. No longer shown by the app: the Scene tab is gone. |
| `POST /encounter/player_requests/:id/apply` | DM only: apply an approved Move or Retarget. |
| `POST /encounter/player_requests/:id/dismiss` | DM only: dismiss a request from the turn panel. |

## What each part reads

What the server sends for each part of the screen ([docs/tablet_design/](../tablet_design/README.md)).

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
| Saves a spell's area asks | On the DM tablet a request of `kind: check` whose id starts with `area-`, answered as a skill check is; on the player's, a prompt whose `flow_id` starts with `area~` (`lib/routes/encounter_area_saves.rb`). |
| Action panel | `options`; on each: `group`, `group_name`, `group_description`, `icon`, `group_icon`, `icon_ended`, `meta`, `tile_spell`, `not_targets`. |
| Target map | `map` in `GET /api/initiative`. |
| Phase | `POST /api/dm/phase` `{ phase, places, scene_id, map_id }` (`map_id` null for no map); `maps` and `active_map_id` in the DM tablet's `GET /api/initiative`. |
| Pass time, Act for, Loot | `POST /api/dm/time`; `actor_id` on `GET /api/initiative` and the requests; `POST /api/loot/claim`, `/give`, `/sweep` (`lib/routes/downtime_api.rb`). |
| Group checks | `group_checks` (the player's part); `POST /api/dm/group_check`, `POST /api/dm/group_checks/:id/close`, `POST /api/dm/group_checks/:id/roll_players`, `POST /api/group_checks/:id/roll`, `POST /api/group_checks/:id/dismiss` (`lib/routes/group_checks.rb`). |
