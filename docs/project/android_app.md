# Android App

A native Android client for Crimson Steel DM Tools. It has its own GUI (not a WebView) and gets everything from the Ruby server over the local Wi-Fi network. Players play here: the website is the DM's ([menu_layout.md](menu_layout.md) → Players).

The Gradle project lives in `android/` and is built by `build_branches.sh` (see the claude-basics repository). Built APKs are committed to `android/versions/` ([app_updates.md](app_updates.md)).

Runs on Android 5.1 (API 22) and newer, so the Fire 7 (2017, Fire OS 5) can use it. On older Android a few extras are missing: screenshots are sent only from Android 14, Save debug log writes straight to Downloads only from Android 10, and tapped cards flash a ripple only from Android 6.

**Tablet or phone.** These documents say *tablet* for any device running the app; a phone works the same.

## The app's documents

| Document | Covers |
|---|---|
| [app_layout.md](app_layout.md) | **The screen**: title bar, Character bar, tabs, the first tab in Combat and in a Social Encounter, the cards, the action panel, the DM tablet's additions. |
| [app_sheet.md](app_sheet.md) | The Sheet tab: character sheet, Items, Level up, the math behind each number, and the roll window. |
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

Reached from the gear at the top of every screen. **Done** (or back) returns to where the player was.

| Section | Contents |
|---|---|
| App | The version (`BuildConfig.VERSION_NAME`, e.g. `v0.006 a (1a2b)`). |
| App updates | Checking for and installing a newer build ([app_updates.md](app_updates.md)). |
| Dice colour | The player's dice colour ([dice_colors.md](dice_colors.md)). |
| Connection | **Server** — the address of the server the app is talking to, or *Not connected*; never a remembered address. While the app opens its connections on the Wi-Fi itself ([app_connecting.md](app_connecting.md) → *Wi-Fi only*), a **Route** row says so: *Straight over Wi-Fi, which has no internet. Everything else on the phone uses mobile data.* While not connected, two more rows: **Last server** — the address remembered from the last connection, marked *did not answer* once a search has tried it — and **Search** — what the last search did: *No reply to the broadcast on \<addresses\>*, *\<server\> answered the broadcast, but the connection failed*, *Could not send the broadcast* (with the reason: *not on Wi-Fi* when there was no network to search on), or *Searching…* while one runs. Then the device id (the first 8 characters, as in the DM's device table), the assigned Character, whether a VPN is on, and **This phone**: one line per IPv4 address, each named for what it is (*Wi-Fi*, *Mobile data*, *VPN*, *Ethernet*; otherwise the interface name), Wi-Fi first — a phone usually has several at once. The rows are redrawn when a search starts or ends. **Search for the server again** forgets the remembered server and searches from scratch. |
| Devices | On the DM tablet only: what each tablet plays, and changing it ([device_assignment.md](device_assignment.md) → The DM tablet → Devices). |
| Debug log | **Send log to server** and **Send screenshots to server** ([device_logs.md](device_logs.md)). **Save debug log** saves a copy as `crimson-steel-debug-<date>-<time>.log` in the device's **Downloads** folder (Android 10+: straight into Downloads, no permission; Android 5.1–9: the system "save as" picker). **Copy log to clipboard**, to paste into a message; a very long log keeps its newest 2,000 lines. **View log** shows the newest 300 lines on screen. **Clear log** empties it, after a confirmation. There is no share sheet. |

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
| `GET /api/initiative` | Everything the first tab shows ([app_layout.md](app_layout.md) → Data): combat state, the turn order with what this viewer may see, the player's pool / Main Actions / Mana, and on their turn the options and this turn's requests. |
| `POST /api/turn/requests` | Body `{ "key": "<option key>", "dice": <n>, "target_id": <Combatant id> }` (`dice` and `target_id` when the option asks for them). Asks for an action, which starts or applies at once ([app_actions.md](app_actions.md) → Sending an action). An option's `not_targets` lists the Combatants its target picker leaves out. |
| `POST /api/turn/requests/:id/delete` | Withdraws one of this turn's requests. |
| `GET /api/history` | What has happened: the committed actions with their outcome and shared Rolls ([action_flow.md](action_flow.md) → History). |
| `GET /api/prompts`, `POST /api/prompts/:flow_id/:task_id` | Attack steps waiting on this player, and answering one ([action_flow.md](action_flow.md)). |
| `GET /api/notes` | Chronicle entries visible to the Character (public text only), with chapter names. |
| `GET /api/scene` | Current chapter, in-game time, and the active Chronicle entries visible to the Character. No longer shown by the app: the Scene tab is gone. |
| `POST /encounter/player_requests/:id/apply` | DM only: apply an approved Move or Retarget. |
| `POST /encounter/player_requests/:id/dismiss` | DM only: dismiss a request from the turn panel. |
