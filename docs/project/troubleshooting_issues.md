# Troubleshooting Issues

Betatest notes, recorded as the author reports them. Whoever addresses an issue adds its status, cause and fix, with the commit that holds the fix.

Device logs: [device_logs.md](device_logs.md).

## Build under test

Every entry below was seen on this build, as the device logs report it. If the author tests a different build, this section changes and the old values move into the entries they apply to.

- **App:** `v0.171 b (3013)`, installed from `android/versions/v0.172.apk`, built from commit `3013113` ("Stumpy Log").
- **Server:** `f177023` (branch `tesla-f177023d`).

## Entry format

```
### N — Short title
- **Reported:** date
- **Device / version:** device and app version
- **What happened:** what the author saw, in their words.
- **Logs:** links to files in `device-logs/`.
- **Status:** open / fix pushed, awaiting test / fixed / won't fix.
- **Cause:** what the logs and code show.
- **Fix:** what was changed, the version and commit hash, and what the author does to get it.
```

## Issues

### 1 — Connection error messages pop up on the tablet
- **Reported:** 2026-12-10
- **Device / version:** Stumpy's tablet (Lenovo TB-8505FS, Android 10), app v0.171 b (3013), server f177023
- **What happened:** "I am having connection error messages popping up in the tablet."
  - Screenshot, 12:01: a dialog over the Initiative tab reads "No devices found. Make sure devices are turned on and available to connect." with CANCEL / TRY AGAIN. The status bar shows the Wi-Fi icon with an x.
  - Log, 12:00:54–12:01:40: the app connected to http://10.42.0.1:4567, asked Android to join the hotspot "Crimson Steel" (12:00:55), and logged "Android did not join "Crimson Steel"" at 12:01:40.
  - Log, 11:19–11:27: "live updates dropped (ConnectException: Failed to connect to /10.42.0.1:4567)" every 15 s, "No reply to the discovery broadcast" at 11:20:15. Connected again at 11:32:22.
- **Logs:**
  - [20261210-120220-stumpy.log](../../device-logs/20261210-120220-stumpy.log)
  - [20261210-120225-stumpy-ab4b26aa-lenovo-tb-8505fs-1.jpg](../../device-logs/20261210-120225-stumpy-ab4b26aa-lenovo-tb-8505fs-1.jpg)
  - [20261210-120225-stumpy-ab4b26aa-lenovo-tb-8505fs.log](../../device-logs/20261210-120225-stumpy-ab4b26aa-lenovo-tb-8505fs.log)
  - Other devices at the same time: [20261210-120157-olga.log](../../device-logs/20261210-120157-olga.log), [20261210-120157-olga.png](../../device-logs/20261210-120157-olga.png), [20261210-120237-device-d1a39f7d.log](../../device-logs/20261210-120237-device-d1a39f7d.log)
- **Status:** fix pushed, awaiting test (APK v0.175).
- **Cause:** the dialog is Android's own. It comes from the app's request to hold the device on the hotspot (`HotspotHold`, `WifiNetworkSpecifier`), made at every connect since v0.159 (commit `5bddf52`). Android never matched the hotspot: every request on every device ended "Android did not join" after 45 s while the device was already on the hotspot — Stumpy (Android 10) at 11:16 and 12:00, Olga and device d1a39f7d (Android 16) at 12:01, and both again on 2026-12-09. Why it does not match is not known; first suspect: the access point's address the server sends (`hotspot_bssid`). The devices did not need the hold: Stumpy stayed on the hotspot, without internet, the whole session.
- **Not this issue:** 11:19–11:32 was the server being restarted (connections refused, no broadcast reply); the tablet reconnected by itself.
- **Fix:** v0.175 a, commit `7dbb08e`: the request is switched off (`HotspotHold.supported`; [hotspot.md](hotspot.md) → The hold). No Android dialog is shown; a device that drops off rejoins the hotspot by itself and the app reconnects. To get it: APK only — install v0.175.
- **Still open:** why Android does not match the hotspot; the hotspot dropping for a few seconds when the laptop's Wi-Fi region flips (laptop on a 5 GHz network).

### 2 — Website extremely slow when switching between Gnoll and Gnoll Fang
- **Reported:** 2026-12-10
- **Device / version:** DM browser on the server machine (127.0.0.1), server f177023 (tesla-f177023d)
- **What happened:** "The website is going extremely slow. Clicking between Gnoll and Gnoll Fang caused the website to take a full minute or more to load."
  - The author changed `data/encounter_data.json` before the slowdown. The change is commit `1142aa3` on `tesla-f177023d` ("Website is running slowly"): `phase` went from `downtime` to `combat`, combatants 64 (`creature_id` 2037) and 65 (`creature_id` 2038) were added, `next_combatant_id` went from 64 to 66, and every combatant gained `drawn`, `weapon_attacks_only`, `ready_draw`, `thrown` and `turn_start`. `next_cast_id` (3) and a per-entry `id` on the two casting entries of combatant 1 were also added. View it with `git show 1142aa3`.
  - Server log: `/character-sheets?creature_id=700&detail=minimal` was served at 12:05:34 in 0.0486 s. The next requests, the page's JS files, did not arrive until 12:05:53, 19 s later. `/encounter/events` was held open for 345.4810 s. `/api/initiative` took 0.2856 s on one request from 10.42.0.129.
- **Logs:** server access log, as pasted by the author (the 304 static-file lines for `/js/*` are cut; request times are in seconds, last column):

```
10.42.0.98 - - [10/Dec/2026:12:05:32 -0800] "GET /api/prompts HTTP/1.1" 200 73 0.0031
127.0.0.1 - - [10/Dec/2026:12:05:34 -0800] "GET /character-sheets?creature_id=700&detail=minimal HTTP/1.1" 200 88231 0.0486
127.0.0.1 - - [10/Dec/2026:12:05:34 -0800] "GET /style.css HTTP/1.1" 304 - 0.0014
127.0.0.1 - - [10/Dec/2026:12:05:34 -0800] "GET /js/ui/dmNotices.js HTTP/1.1" 304 - 0.0012
127.0.0.1 - - [10/Dec/2026:12:05:34 -0800] "GET /app.js HTTP/1.1" 304 - 0.0012
127.0.0.1 - - [10/Dec/2026:12:05:53 -0800] "GET /js/ui/rollController.js HTTP/1.1" 304 - 0.0071
  ... (/js/* 304s, 12:05:53 to 12:05:54, each under 0.01 s) ...
127.0.0.1 - - [10/Dec/2026:12:05:53 -0800] "GET /dm/notices HTTP/1.1" 200 69 0.0046
127.0.0.1 - - [10/Dec/2026:12:05:54 -0800] "GET /js/ascendancy.js HTTP/1.1" 304 - 0.0014
127.0.0.1 - - [10/Dec/2026:12:05:57 -0800] "GET /encounter/events HTTP/1.1" 200 - 345.4810
10.42.0.129 - - [10/Dec/2026:12:06:00 -0800] "GET /api/initiative HTTP/1.1" 200 2446 0.2856
10.42.0.129 - - [10/Dec/2026:12:06:00 -0800] "GET /api/hello HTTP/1.1" 200 304 0.0028
10.42.0.129 - - [10/Dec/2026:12:06:00 -0800] "GET /api/prompts HTTP/1.1" 200 88 0.0043
```

- **Status:** fix pushed, awaiting test (server at v0.181).
- **Cause:** the browser, not the server. Every DM page held one live-update connection open (`/encounter/events`, the notice in the top bar), and a browser opens at most six connections to one server. With six DM tabs open there was none left to load a page with: the next page waited until a held connection closed. That is the 19 s gap in the log between the sheet (served in 0.05 s) and its script files. Measured on the author's server state (commit `1142aa3`): the Gnoll / Gnoll Fang sheet loads in 0.1–0.2 s in a clean browser and with two other DM tabs open; with five other DM tabs open it did not load in 120 s. The change to `data/encounter_data.json` is not the cause: the Encounter page with those combatants is served in about 0.2 s.
- **Fix:** v0.181 a, commit `ab1bf00`: one tab of a browser holds the connection and passes each notice to the other tabs; when it closes, the next tab takes over ([live_updates.md](live_updates.md) → One connection for all the DM's tabs). Tested with eight DM tabs: the eighth loaded in 0.12 s, a change reached all eight, and the notices kept coming after the holding tab was closed. To get it: server update (pull, restart `ruby app.rb`), then reload every open DM tab once — a tab still running the old script keeps its own connection.

### 3 — Combat control from the website is slow; combat pool, mana and toxicity editing; Start Turn button
- **Reported:** 2026-12-10
- **Device / version:** website (DM) and tablet; server f177023 (tesla-f177023d)
- **What happened:** the author's message, as sent (a request, not recorded as implemented):
  > Controlling combat from the website is very slow. We need to optimize it so that each change is quick (less then a second)
  >
  > We should be able to change the remaining combat pool for each creature from the website similiarly to how we can change their initiative. We should allow the same for mana, and toxicity as well.
  >
  > When I change the active player in initiative it does not reset their combat pool. For now on, a creatures combat pool is not reset at the start of their turn. Instead before a creature can act the DM must (from the website or tablet) click the 'start turn' button. The combat builder will not show any action buttons for the player, only the start turn button, until the start turn button is pushed. The combat builder should still show any remaining conditions that need to be rolled in addition to the start turn button. It is expected the conditions will be handled before pushing the start of turn button, and all condition saving throws will be hidden after hitting that button. All start of turn effects, including bards having their luck reset, will not activate until the start of turn button is shown. The players tablet will indicate it is waiting for the DM for the tablet held by the player whose turn it is
- **Logs:** none sent. Related: issue 2 (website slow).
- **Status:** fix pushed, awaiting test (server and APK v0.181).
- **Cause:**
  - *Slow.* Two things. The connections of issue 2. And after Set or End Turn the Encounter page loaded twice: the notice of its own change arrived while the new page was still loading, the page loaded itself again for it, and the first load was thrown away. Measured: 1.4–1.5 s from click to page. The initiative editor also had the server render the whole page once before loading it.
  - *Editing* and *Start Turn* are new rules, not faults.
- **Fix:** v0.181 a, commit `ab1bf00`. To get it: server update (pull, restart `ruby app.rb` — a restart drops any action in progress), then install APK v0.181 on the tablets. An older app still connects, but shows no Start Turn button and no "waiting" line.
  - *Slow.* The page no longer loads itself again for its own click, and the tracker's editors no longer follow the server's redirect. Measured after: Set 0.5 s, Start Turn 0.5–0.75 s, a value set by hand 0.75–0.85 s.
  - *Editing.* Double-click a creature's **Mana**, **Tox** or **Pool** cell in the Combat Tracker, type what is left, **Set** (Enter) or **Cancel** (Esc), as for initiative. Mana and Combat Pool are held between 0 and the maximum. Magic toxicity is the counter itself and is set as written: nothing that crossing the threshold does is applied ([encounter_initiative_stub.md](../common/ui/encounter_initiative_stub.md) → Editing).
  - *Start Turn.* A turn handed over by Start Combat, End Turn or **Set** waits ([encounter_design.md](../common/encounter/encounter_design.md) → Start Turn). The builder shows the saves that are due and a **Start Turn** button, and no actions. Start Turn fills the Combat Pool, ends the Luck, runs the upkeep (expired Effects, Burning, lingering Areas, Regeneration), grants the Main Actions and hides the saves. The DM tablet shows **Start Turn** on anyone's turn; the phone of the player whose turn it is reads *Waiting for the DM to start your turn.* and offers no actions.
- **Decided without the author, to confirm** ([open_items.md](open_items.md) → Engine): End Turn on a turn never started starts it first, so its upkeep is not lost; a creature that cannot act is passed over without a Start Turn (its upkeep runs, its Luck ends); a save nobody rolled before Start Turn is hidden and rolled by the server at End Turn; Set on the creature already acting does not ask for Start Turn again; a fight saved before the update counts its current turn as started.

### 4 — Rolls are approved twice; public rolls should share automatically
- **Reported:** 2026-12-10
- **Device / version:** website (DM) and tablets; build under test as above
- **What happened:** the author's message, as sent (a request, not recorded as implemented):
  > Since we are already approving the rolls before they are made, we don't need to approve them a second time. Once a player makes a public roll it is automatically shared with all devices, and the combat builder can move to the next step (assuming everyone that needs to roll has)
- **Logs:** none sent.

### 5 — Cottonballs: magical performance used Perform (sing) instead of his better Perform (percussion)
- **Reported:** 2026-12-10
- **Device / version:** not stated; build under test as above
- **What happened:** "Cottonballs has +1 drums. His perform percussion is superior to perform sing. Despite that sing was used for his magical performance. That is a bug"
- **Logs:** none sent.

### 6 — Out-of-combat skill check buttons differ in width
- **Reported:** 2026-12-10
- **Device / version:** tablet; build under test as above
- **What happened:** "The skill check buttons for out of combat should all be the same width"
  - In the Stumpy and Olga screenshots of the Initiative tab (issue 1), Observation, Social and Physical share one row and Knowledge fills the row below it.
- **Logs:** [20261210-120225-stumpy-ab4b26aa-lenovo-tb-8505fs-1.jpg](../../device-logs/20261210-120225-stumpy-ab4b26aa-lenovo-tb-8505fs-1.jpg), [20261210-120157-olga.png](../../device-logs/20261210-120157-olga.png)
