# Troubleshooting Issues

Betatest notes, recorded as the author reports them. Whoever addresses an issue adds its status, cause and fix, with the commit that holds the fix.

Device logs: [device_logs.md](device_logs.md). Effects log (damage, Conditions and spell effects as they happen): [effect_log.md](effect_log.md).

## Builds

The entries name two version series. Issues 1–8 and T-01 to T-13 were seen on `claude/nice-tesla-ln9n7a` (v0.107–v0.296); issues 9 and later on `TEMP-PRODUCTION` and `claude/temp-main`, whose numbering restarted at v0.100. A commit hash from the first series may not be reachable from `main`.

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
- **Logs:** deleted once read, in git history.
  - `20261210-120220-stumpy.log`
  - `20261210-120225-stumpy-ab4b26aa-lenovo-tb-8505fs-1.jpg`
  - `20261210-120225-stumpy-ab4b26aa-lenovo-tb-8505fs.log`
  - Other devices at the same time: `20261210-120157-olga.log`, `20261210-120157-olga.png`, `20261210-120237-device-d1a39f7d.log`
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
- **Changed by the author's answers, 2026-12-10** (v0.184 a, commit `0fd5ec7`; server update only, APK v0.181 still works):
  - Saves are rolled at the start of the turn: Start Turn rolls every due save nobody rolled, before anything else. None is left for End Turn, and a phone's End Turn no longer rolls the other creatures' saves.
  - Start-of-turn effects happen once a turn. **Set** on a creature that has already acted this turn of the order asks for no Start Turn: its Combat Pool and actions are as it left them. **Set** on one that has not acted yet asks for Start Turn.
- **Changed by the author's answers, 2026-12-11** (v0.214 a, commit `d8617fb`; server update, then APK v0.214 for the tablet's new button):
  - End Turn is not offered before Start Turn: not in the builder, not under the Combat Tracker (**Next Turn**), not on a phone.
  - **Automate Turn**, beside Start Turn on the website and under it on the DM tablet: rolls the creature's saves, applies its start of turn and ends the turn, with no public roll. For a creature that does nothing, an incapacitated one most often.
  - Magic toxicity typed into the Combat Tracker sets the number and does nothing else, except that a number high enough to kill kills.
- **Changed by the author's answers, 2026-12-11** (v0.217 a, commit `a707f6e`; server update and APK v0.217):
  - Before a turn starts, the builder and the DM tablet list the saves that are due, each with **Roll**, then **Roll** (all) in Start Turn's place and **Automate Turn**. Rolling shows no dice and applies nothing: each save shows what it will do — its damage and the Potency left — in numbers the DM may change. **Start Turn** takes Roll's place once every save is rolled, and applies them.
  - A player's own saves go to their phone, rolled like any check: the DM approves each (fudge, Circumstance), the dice show on every phone. **Automate saves** on the phone, or **Roll for \<name\>** by the DM, rolls them without dice.
  - A creature that cannot act keeps its turn: End Turn stops on it, for Start Turn or Automate Turn. Only the dead are passed over.
  - A turn the DM stepped back to is not ended twice (confirmed).
- **Left open** ([open_items.md](open_items.md) → Engine): no damage card for a save's damage; no Luck on a player's save.

### 4 — Rolls are approved twice; public rolls should share automatically
- **Reported:** 2026-12-10
- **Device / version:** website (DM) and tablets; build under test as above
- **What happened:** the author's message, as sent (a request, not recorded as implemented):
  > Since we are already approving the rolls before they are made, we don't need to approve them a second time. Once a player makes a public roll it is automatically shared with all devices, and the combat builder can move to the next step (assuming everyone that needs to roll has)
- **Logs:** none sent.
- **Status:** fix pushed, awaiting test.
- **Cause:** the builder's Confirm shared the Rolls, so a player's roll waited for the DM a second time.
- **Fix:** once every player Roll in play has dice, the builder rolls its own and confirms by itself (`autoConfirm` in `public/js/ui/liveSync.js`; [action_flow.md](action_flow.md) → Rules). The DM approves only the damage, on the tablet's new damage card. v0.223 a; server update and APK v0.223.

### 5 — Cottonballs: magical performance used Perform (sing) instead of his better Perform (percussion)
- **Reported:** 2026-12-10
- **Device / version:** not stated; build under test as above
- **What happened:** "Cottonballs has +1 drums. His perform percussion is superior to perform sing. Despite that sing was used for his magical performance. That is a bug"
- **Logs:** none sent.
- **Status:** fix pushed, awaiting test (v0.234 a)
- **Cause:** Magical Performance listed the Bard's Perform skills in the order they were trained, and the tablet (and the web builder's first choice) took the first. The best-Skill choice for casting also left out an equipped instrument's bonus.
- **Fix:** the Perform skills are listed best first: Competency plus equipped bonuses, then Dice Cap (`Encounter::Special.check_skills`); casting's best Skill counts equipped bonuses too (`skill_standing`). Cottonballs now performs with Percussion. Server update.

### 6 — Out-of-combat skill check buttons differ in width
- **Reported:** 2026-12-10
- **Device / version:** tablet; build under test as above
- **What happened:** "The skill check buttons for out of combat should all be the same width"
  - In the Stumpy and Olga screenshots of the Initiative tab (issue 1), Observation, Social and Physical share one row and Knowledge fills the row below it.
- **Logs:** `20261210-120225-stumpy-ab4b26aa-lenovo-tb-8505fs-1.jpg`, `20261210-120157-olga.png` (deleted once read, in git history)
- **Reported again:** 2026-12-15 — "The knowledge button, on downtime, takes up the same space as three buttons. … Each button should be the same length regardless of how much empty space is left."
- **Status:** fix pushed, awaiting test (v0.233 a)
- **Cause:** each row split its width among the buttons it held, so a last row with one button filled the row.
- **Fix:** a short last row is padded with empty space; every button is a third of the row (`InitiativeScreen.skillCategorySection`).

### 7 — Hotspot will not start: laptop's Wi-Fi on channel 56
- **Reported:** 2026-12-14
- **Device / version:** server (laptop), branch `claude/nice-tesla-ln9n7a`
- **What happened:** the hotspot card said "This computer's Wi-Fi is on channel 56 (5 GHz), where its card may not host (no IR, radar detection), and the hotspot has to share that channel." The **Move** button then said "No access point of this network is on a channel the card may host on: here it is on channels 48 and 56 only."
- **Logs:** `device-logs/hotspot.log`, 2026-12-14 15:33–15:41 (commits `4612e84`, `cf0e6ce`); deleted once read, in git history.
- **Status:** fix tested 2026-12-14, did not work: the move said "This computer could not reconnect on a channel it may host on: Connection successfully activated … It is back on its Wi-Fi." Its log did not reach the branch: `device-logs/hotspot.log` is in `.gitignore`, so once the file was deleted from git a plain `git add` skipped it (`git add -f` sends it). The move's error now says which of the two went wrong: the laptop not landing on channel 48, or the region "world" not freeing 48 (commit below).
- **Cause:** the card has one channel, so the hotspot must share the laptop's. Channel 56 is kept for radar: no hosting there, and the region "world" does not change that. The venue's other access point, on 48, is listen-only ("no IR"), which the region "world" does lift — the server already does that when the laptop is on such a channel — but the move only looked for channels with no restriction at all, so it refused 48.
- **Fix:** v0.229 a, commit `4f6e93a`: the move also takes a listen-only channel of the same network (after any unrestricted one), then sets the region to "world" there and starts the hotspot on it. To get it: server update; then press **Move this computer's Wi-Fi…** on the hotspot card. The laptop keeps its internet.

### 8 — Natural armor and other ability bonuses missing from Damage Reduction and Resilience
- **Reported:** 2026-12-15
- **Device / version:** website character sheet, branch `claude/nice-tesla-ln9n7a` (v0.242 a)
- **What happened:** "The tiger has natural armor 2, but it shows 0 damage reduction. … I see the same issue with the other animals."
- **Logs:** none; reproduced from the data.
- **Status:** fix pushed (`6526774e`, v0.101 b), awaiting test
- **Cause:** an always-on ability's `damage_reduction` and `damage_resilience` Modifiers (`modifier_abilities.yaml`) are aggregated (`Creatures::Accessor#aggregated_modifiers`, which Speed already reads) but never added to either total. The sheet (`CreatureSheet#vitals`) and combat (`Encounter::State#equipped_defensive_totals`) count only armor, Feats, active effects and Tier, so combat applies the same wrong values the sheet shows. These are race and class abilities, not Feats.
  - Abilities lost: `natural_armor`, `natural_armor_2`, `natural_armor_4`, `ferocity`, `scaled_hide`, and `armor_training` (whose Modifiers apply only while armor is worn, descriptor `wearing_armor`).
  - Creatures hit in the current data, among others: Tiger, Mother Bear, Boar, Yoked Ox (#390–394), Carnivorous Ape, Winter Wolf, Ankheg, Troll, Rock Troll, Cloaker, Ogre, Ogre Brute, The Executioner (natural armor); every orc, the Boar and the Wolverine (Ferocity); every fighter NPC, e.g. Fort Commander Icar (Armor Training).
- **Fix:** the sheet and combat add the stacked ability Modifiers (`CreatureSheet#ability_defense_totals`, `Encounter::State#equipped_defensive_totals`).

### 9 — App very slow; a "waiting for server" message keeps popping up
- **Reported:** 2026-12-17
- **Device / version:** not stated; the server on `TEMP-PRODUCTION`. Checked against commit `3c56f86` (v0.101 g).
- **What happened:** "The app is very slow. The message waiting for server is constantly popping up and taking a long time to resolve."
- **Logs:** none sent.
- **Status:** fix pushed, awaiting test (server at v0.101 l; first part v0.101 h, commit `5f89991`). Measured on the development machine only, with simulated phones: no phone, tablet or the author's server was tested.
- **Cause:**
  - *Slow.* Every POST that succeeds wakes every phone ([live_updates.md](live_updates.md)), the DM's builder posting its state on each click included. Each phone then sends three requests (its tab, `/api/hello`, `/api/prompts`), and the app drops none of them when the next notice comes. In a fight of 18 combatants one phone's `/api/initiative` took 110–120 ms and its `/api/sheet` 150–215 ms, and Ruby works them out one thread at a time: one change kept the server busy 0.6 s with 4 phones, 0.8 s with 6 and 1.0 s with 8, and the DM's Encounter page took 0.55–0.95 s in that time instead of 0.1 s. Twenty changes in five seconds left 6 phones 6.7 s behind and 8 phones 9.0 s behind after the last one, each with up to 35 requests queued, ahead of anything the player tapped. A slower laptop takes longer still.
  - *Where the time went.* The same rules were worked out again for every request: every version of every Spell series resolved from the catalog (over half of a spell-point caster's sheet), the open Feat Slots looked up once for each Feat on a list, Granted Abilities, the six Effective Attributes each reading the equipment, the glossary and rules files read from disk for each sheet card, the Conditions catalog and Loot Tables parsed on each page. The website also compiled its templates on every request and asked the server about each script and image on every page view (64 requests for the Encounter page).
  - *Late notices.* Every live notice left the server 0.2 s late: the web server corks a connection while it writes a response, and an event stream is one long response ([live_updates.md](live_updates.md) → A notice leaves at once). A phone, and the DM's page, heard of a change 0.36 s after it.
  - *The message.* Not identified. No screen says "waiting for server". The nearest is the app's *Looking for the Crimson Steel server…* (`MainActivity.search`), shown when a request fails or gets no answer within 8 seconds (`readTimeout` in `Api.kt`). No answer took that long in the measurements (the slowest was 1.5 s), so either the author's server is much slower than the development machine, or the message comes from the network (issue 1). A device log taken when it shows would settle it.
- **Fix:** v0.101 h (commit `5f89991`), server only ([server_performance.md](server_performance.md)). To get it: server update (pull, restart `ruby app.rb` — a restart drops any action in progress). The installed app keeps working: no `/api` answer changed.
  - What the rules files say is worked out once and kept until a file changes; nothing about one Creature is kept between requests.
  - The app's reads are answered one at a time, so the DM's page shares the processor with one phone instead of all (`ApiQueue`).
  - Scripts, stylesheets and images are kept by the browser (versioned URLs); templates are compiled once; pages are gzipped for a browser on another device.
  - Measured after, same fight: `/api/initiative` 34–35 ms, `/api/sheet` 24–29 ms. One change: phones up to date after 0.16 s (4 phones), 0.22 s (6), 0.32 s (8); the DM's Encounter page 0.09–0.10 s in that time. Twenty changes in five seconds: 6 phones 0.4 s behind after the last one, 8 phones 1.2 s. Encounter page 102 → 23 ms, a caster's sheet page 230 → 16 ms, and 7 requests instead of 64 after the first visit. With 12 clients asking at once: 93 answers a second instead of 15.
  - Checked: 793 pages and `/api` answers (DM, four phones, an unassigned device) are the same before and after; the specs pass except `pending_issues_spec.rb:88`, which fails without this change too (it expects the `development` channel; this branch says `production`).
  - v0.101 k (commit `08a8827`): the app is told of changes at most once every half second ([live_updates.md](live_updates.md)); a change after a quiet moment is told as fast as before. Twenty changes in five seconds with 8 phones: 264 requests instead of 480, at most one round (3 requests) waiting on a phone instead of 15, the phones up to date 0.6 s after the last change instead of 1.2 s. With 6 phones 198 requests instead of 342, up to date after 0.5 s (0.4 s before).
  - v0.101 l (commit `3bdedf3`): a notice leaves the server when it is written. A phone and the DM's page hear of a change after 0.15 s instead of 0.36 s; with that, twenty changes in five seconds leave 8 phones up to date 0.4 s after the last one and 6 phones 0.3 s.
- **Still open:**
  - Which message the author sees, and why (above).
  - The app still sends three requests for every notice and drops none; merging them in the app needs an APK this branch cannot build.
  - The app treats one slow answer as a lost server and replaces the whole screen (not changed: the app cannot be built or tested from this branch).
  - The Notes page is 1.7 MB of HTML and the attack builder up to 1.3 MB.

### 10 — About 15 devices listed for 5 tablets; a tablet got a new id on an update
- **Reported:** 2026-12-18
- **Device / version:** all tablets, session of 2026-12-17 (apps v0.100 to v0.103, server `de17319`)
- **What happened:** "We only had 5 tablets total, yet we saw something like 15 listed. When updating a tablet, on one of the updates, it seemed like the tablet got a new id."
- **Logs:** `20261217-205613-device-a026e713.log` (deleted once read; in git history on `TEMP-PRODUCTION`; a tablet that kept its id from v0.101 to v0.103). `data/devices.json` is not in git, so the rows themselves were not read.
- **Status:** fix pushed, awaiting test (APK v0.104).
- **Cause:** up to three rows per tablet, and no row is ever dropped by itself.
  - **Two signing keys.** The build automation's APKs (`v0.100.apk`, `latest.apk`, every `claude/*` build) are signed with one debug key (certificate from 2026-06-30, SHA-256 `05:5E:3F:4C…`). `v0.101.apk` to `v0.103.apk`, built on 2026-12-17, are signed with another (certificate from 2020-01-17, SHA-256 `76:56:95:A3…`): each machine signs with its own `~/.android/debug.keystore`. Android refuses to install one over the other, so the app is uninstalled first. On Android 8 and later the app's own id (`ANDROID_ID`, the device id since the per-phone id) depends on the signing key, so the reinstalled app has a new id; the uninstall also wiped the old id, so nothing carried the assignment over. On Android 5 (Fire 7) the id is the tablet's own and stays.
  - **The browser is a device too.** The app is installed from the Status page in the tablet's browser. That browser gets a random id of its own (and the page shows it, not the app's). The id is a cookie kept per server address, so the same browser is one device at `192.168.1.18` and another at the hotspot's `10.42.0.1`; both were used that evening.
  - **Nothing is forgotten.** Old rows stay in `data/devices.json` until the DM removes them.
- **Fix:** v0.104 v:
  - Every build is signed with `android/keystore/debug.keystore`, the key of v0.101–v0.103 ([app_updates.md](app_updates.md) → Signing), so a tablet keeps its id through any update or reinstall. A `claude/*` branch signs with it once it has this change.
  - A browser is no device any more, and the browsers' old rows are dropped when the server starts ([device_assignment.md](device_assignment.md) → Device identity).
  - A tablet picks what it plays, and a Character is on one device: a tablet with a new id takes its Character back by picking it, which leaves the old row unassigned for **Remove unassigned devices**.
  - To get it: server update, then build and install the APK. The tablets' old rows (the ids from before v0.101) are still listed until removed.

### 11 — All poison rules need heavy testing
- **Reported:** 2026-12-30
- **What happened:** the author approved the poison rules and the Deadly Cloud series for now, and will battle test them: "Please make a note that all poison rules need heavy testing".
- **Status:** built in v0.228, awaiting the author's test.
- **To test:**
  - Potency of a poison a spell gives ([conditions_design.md](../common/conditions/conditions_design.md) → Afflictions): Poisonous Vines, Poisonous Vapors, Poisonous Cloud, Deadly Cloud.
  - Doses that add up each round in a cloud, and the poison's own save each round.
  - Protection from Poison: +1, +2, +4 and +6 on saves against poison, on the save against the spell that poisons too, and Purge Poison taking 10 potency off each poison.
  - How deadly it is. Simulated, no cure, middle values of the campaign's creatures, one round of exposure: about 1 Constitution lost by a creature of the spell's Tier; 50 to 99% dead one Tier lower.
  - Weapon and natural attacks that carry a poison, such as spider bites: as much poison as bleeding, the weapon's bleed plus the damage dealt ([encounter_design.md](../common/encounter/encounter_design.md)).
- **Left to the DM:** creatures that don't breathe, moving Deadly Cloud, the partial concealment in it, and creatures with no Token on the Map.

### 12 — Named Items and the Ring of Parry need testing
- **Reported:** 2026-12-30
- **What happened:** "I don't remember ring of parry offering a chance to use it. We need to test this item", and "Add these to testing and review Martha, Mirror Shield, Mirror Marble, Heart Seeker Arrows, Poison Arrows, narn".
- **Status:** fix pushed, awaiting test (v0.212 b). Narn: v0.213 a.
- **Cause:** the ring was offered, but as a row of ten dice of which only the tenth could be tapped, with nothing saying it was free. It is not offered while Olga's axe is sheathed: a sheathed weapon cannot parry. The five other Items were text only.
- **Fix:** the ring is one button, "Ring of Parry (Gary Axe) — 10 dice, free". The other Items do what [equipment_design.md](../common/equipment/equipment_design.md) → Named Items says.
- **To test:** Pending Issues → Named Items and the Ring of Parry.
- **Narn (author, 2026-12-30):** "Narn grants bonuses to intimidate and deception checks. But only when boasting about past (or fictional) achievements. This will always be a bonus double stumpies tier. These bonuses need to be hidden and not shown on stumpies sheet". The DM says when it is a boast.
- **The others (author, 2026-12-30):** "Martha: 1 Luck when Olga is damaged for all attacks that round. Mirror Shield: it's a plus 1 shield. Critical saves versus effects reflect the spell at the caster. This requires the spell to either allow a block reaction or grant a dexterity save while target a square adjacent to stumpy. Heart Seeker Arrows: ignore a higher Tier, and each critical deals 4 damage instead of 2. Poison Arrows: moderate Constitution damage." Built in v0.213.
- **Then (author, 2026-12-31):** "Remove Mirror Marble from our list. It will remain a magic item that isn't coded. Martha should affect her next turn after getting hit. You are reading mirror shield correctly".
- **Open:** items above their user's Tier do nothing, so Lysander (Tier 2) is not offered his +3 Heart Seeker Arrows (Tier 3).

## Earlier issues (T-01 to T-15)

Reported 2026-12-09 on the tablet unless noted, and restored from commit `6d4d8a0` (this file was rewritten in `e638ba7`). No logs were sent with T-01 to T-14.

### T-01 — Scene and Notes tab: NPC names, images, "(NPC)"
- **Status:** open
- **Where:** tablet, Scene and Notes tab
- **Wanted:**
  - Colour an NPC's name by its Tier.
  - Show an image for each NPC.
  - Tapping an image opens it full screen, with pinch-zoom and pan.
  - Remove the text "character of interest"; put "(NPC)" after the name instead.

### T-02 — Notes: tap to enlarge, show attached images
- **Status:** fix pushed, awaiting test (v0.235 b) — [notes.md](../tablet_design/notes.md). The sheet's portrait and token open with the same zoom.
- **Where:** tablet, Notes
- **Wanted:**
  - Tapping a note makes its text larger, with zoom and pan gestures.
  - A note that has images associated with it shows them.

### T-03 — Character sheet: portrait and icon
- **Status:** fix pushed, awaiting test (v0.182 d, in APK v0.182)
- **Where:** tablet, character sheet
- **Wanted:** show the character's portrait and icon on the sheet.
- **Author's question:** can both a portrait and an icon be saved? If not, allow it for all creatures.
- **Found while recording:** [creatures_design.md](../common/creatures/creatures_design.md) has no portrait or icon field; `metadata` is free-form and only `metadata.creature_token` is read (for Map Tokens, [atlas_design.md](../common/atlas/atlas_design.md)). So there is no portrait or icon field, but every player character and many other creatures already hold one image in `metadata.creature_token` (e.g. `/images/characters/Lysander.png`). What is missing is a second image: say whether the token serves as the portrait, the icon, or neither.
- **Decided:** the map token is the icon; add a second field. Built: `metadata.portrait` ([creatures_design.md](../common/creatures/creatures_design.md)), shown at the sheet's top left, the token at its right. No creature has a portrait yet; set it in the creature's data.

### T-04 — Items tab layout
- **Status:** fix pushed, awaiting test (v0.182 d, in APK v0.182) — the Items tab is gone; items are small tiles with their pictures at the bottom of the sheet ([sheet.md](../tablet_design/sheet.md) → Items)
- **Where:** tablet, Items tab
- **Wanted:** look like the website's items page: icons, several columns.

### T-05 — Tattoos: Discard button and confirmation
- **Status:** fix pushed, awaiting test (v0.182 d, in APK v0.182) — no Discard on a Tattoo (tablet and web; the server refuses it too), and Discard is confirmed on both
- **Where:** tablet, Items tab; the web inventory page too
- **Wanted:**
  - No Discard button next to tattoos.
  - Discard (wherever it remains) asks for confirmation in a pop-up.
- **Found while recording:** the web page's Discard (`views/_creature_inventory_stub.erb`) has no confirmation either. The tablet posts to the same route, `/inventory/discard`.

### T-06 — Item card
- **Status:** fix pushed, awaiting test (v0.182 d, in APK v0.182)
- **Where:** tablet, Items tab
- **Wanted:** tapping an item opens a card with all the item's details, a larger picture, and the buttons below the picture.

### T-07 — Equip rules not enforced
- **Status:** fix pushed, awaiting test (v0.235 a) — the rules in [app_actions.md](app_actions.md) → *Equip rules*, on the tablet and the web. Two rings and any number of `bag` items are allowed, and a ranged weapon counts as one of the two weapons: not in the rules as given; see the thread log.
- **Where:** server (`/inventory/equip`); seen on the tablet, and the web page has the same hole
- **Found while recording:** the tablet equips through the web route, which checks none of this: `set_equipped` in `lib/equipment/instance.rb` only marks the Item. [equipment_design.md](../common/equipment/equipment_design.md) already gives Creatures the one-Item-per-Slot rule at equip time; it was never built. The fix is on the server, then the tablet's question.
- **Wanted rules:**
  - A two-handed weapon cannot be equipped with another weapon.
  - No more than two one-handed weapons.
  - An item cannot be equipped into a slot that is already occupied.
  - An equip that breaks a rule asks whether to unequip the blocking item.

### T-08 — Out-of-combat tablet view
- **Status:** built (v0.237 b), to be tested — see [social_encounter.md](../tablet_design/social_encounter.md).
- **Where:** tablet, when combat has not started
- **Wanted:** each tablet shows:
  - the character's vitals: health, mana, magic toxicity, afflictions;
  - consumable items in the inventory;
  - a button to cast spells or use special abilities;
  - the specified skills, as category buttons (see T-09). **Built in v0.160**, on the Initiative tab when there is no combat; the three lines above are not.

### T-09 — Config entry for specified skills
- **Status:** fixed (v0.160) — the config entry and the buttons
- **Where:** config, then tablet
- **Wanted:** a config entry that says which skills are "specified" and sorts them into categories. The tablet shows only the category names as buttons; tapping one shows its skills.
- **Categories, as given:**
  - **Observation:** perception, investigation, sense motive, each knowledge skill.
  - **Social:** appraisal, animal handling, persuasion, deception, sense motive.
  - **Physical:** martial, animal handling, athletics, acrobatics, disguise, stealth, any perform.
  - **Knowledge:** each knowledge skill, evocation, invocation, linguistics.
- **Note:** sense motive and animal handling are listed in two categories each; recorded as given.
- **Decided:** the knowledge skills are a Set Skill, `lore_`, like `perform_` and `craft_`: Lore (Local), (Religion), (Nobility), (Linguistics), (History), (Dungeoneering) and (Planes), and since v0.157 (Arcana) and (Nature). A Set Skill can name Defined Skills with their own descriptions ([proficiencies_design.md](../common/proficiencies/proficiencies_design.md)); Perform's are defined too. Built in v0.156. Linguistics is a Lore now, so the Knowledge line names it twice.
- **Decided:** "each knowledge skill" is each Lore skill, and the point of the entry is buttons that roll them: a knowledge check is a Lore roll made from these buttons. Not built. The buttons list the Lore skills the character has ranks in, plus one "untrained" button: without ranks the roll is the same whichever Lore is asked. A sheet lists the same since v0.159 (a row named Lore (Untrained)).
- **Built (v0.160; "adjust the categories as you see best"):** `Skill Categories` in [proficiencies_config.yaml](../common/proficiencies/proficiencies_config.yaml). Animal Handling is merged into Nature, and every Skill now has a category:
  - **Observation:** perception, investigation, sense motive, nature, each Lore.
  - **Social:** persuasion, deception, intimidate, sense motive, appraisal, each Perform.
  - **Physical:** martial, athletics, acrobatics, stealth, larceny, disguise, nature, each Perform.
  - **Knowledge:** each Lore, arcana, evocation, invocation, healing, restricted magic.
  - **Trade:** each Craft, Game and Profession; shown only when the character has one.
- **Was open before v0.160:** these Skills were in no category, and "shows only the category names" would hide them: larceny, arcana, restricted magic, healing, nature, intimidate, and every craft, game and profession. A sheet lists a Lore or a Perform only when the character has it (v0.157).
- **Unclear:** the message ended with a stray line, "perception, stealth, sense motive.animal handling, evocation, knowledge,". Not recorded as a rule.

### T-10 — Survival merged into Nature
- **Status:** fixed (v0.156), then reversed (2026-12-15): Nature is split into Druidic, Survival and Lore (Nature), and `Merged Skills` is gone ([open_items.md](open_items.md) → Skills). The other three merges stand.
- **Where:** tablet, Lysander's sheet
- **What happened:** Survival was merged into Nature, but the sheet still listed Survival: `survival` was still a Skill in [skills.yaml](../common/proficiencies/skills.yaml), and a sheet lists every Skill, trained or not.
- **Decided:** there is no Survival; anyone who had it has Nature. Also merged: Escape Artist into Acrobatics, Sleight of Hand into Larceny, Ride into Athletics.
- **Done:** the four Skills are gone from the catalog, the Class lists and the example data. `skills.yaml` → `Merged Skills` maps each old key to its Skill, and a Creature that lists an old key is read as having the new one, once — so the campaign's files in `data/` were not edited (they are written with the new keys the next time that file is saved).
- **What the merge changed for a character:**
  - **Lysander** listed Larceny and Sleight of Hand; he now trains Larceny once, 7 Skills in all.
  - **Bard**: unaligned with Nature and with Arcana. Two new Lore skills, Lore (Arcana) and Lore (Nature), hold the knowledge of each without the casting, and Lore (Nature) without the survival skills, so a Bard can name a plant but not track. Cottonballs's Nature drops from 6 ranks to 4.
  - **Larceny** now asks for a target (Perception opposes a picked pocket), which may be left empty for a lock.

### T-11 — Skill list order
- **Status:** fix pushed, awaiting test (v0.182 d, in APK v0.182) — the sheet lists trained Skills; **Show all** adds the rest below them. v0.234 b: an out-of-combat Skill category lists its trained Skills first too.
- **Where:** tablet, skill list
- **Wanted:** known skills first, then untrained skills.

### T-12 — Test-roll pop-up: dice graphic instead of per-die results
- **Status:** fix pushed, awaiting test (v0.234 b) — the layout below; the small starting dice show on every roll the tablet draws ("All checks should show these starting successes/failures including from the character sheet, combat, or out of combat"). Server update: the sheet's Skill rolls now send their Prowess.
- **Reported:** 2026-12-09
- **Where:** tablet, test roll result pop-up
- **What happened:** the results of each die are written below the outcome, though the player can see the dice images.
- **Wanted:**
  - Drop the written per-die results.
  - Show small dice with no numbers, one per starting success or starting failure, coloured to show success or failure.
  - Leave out the character's name.
  - Leave out the "starting with 1 failure" text; the `S-1` in the title already says it.
  - The modifier line says "-2 Competency Penalty" for a negative Competency and "+3 Competency Bonus" for a positive one.
- **Layout, as given** (`<H1>`/`<H2>` are heading levels):

```
<H1>Dungeoneering Check TN 9, S-1
<H2>8 Dice B-2   (Prowess 0, -2 Competency Penalty)
<Dice Graphic>
<H2>Success (6 total, 7 Rolled - 1 Starting Failure)
<buttons>
```

### T-13 — Waiting for DM approval: text, and the DM's modifier as Circumstance
- **Status:** fix pushed, awaiting test (v0.234 b) — the Circumstance rule since v0.156; the waiting text and the DM's Circumstance shown to the player (the roll dialog's heading, an action's roll card) now
- **Reported:** 2026-12-09
- **Where:** tablet, while a roll waits for the DM's approval
- **Wanted:**
  - The waiting text says "waiting for DM to calculate modifiers".
  - Whether the DM fudges stays hidden from the player. Any modifiers the DM applies are shown to the player.
  - The DM's modifiers are currently untyped; make them circumstance bonuses/penalties.
- **Decided:** the DM's box holds the roll's current Circumstance, Bonuses and Penalties combined. Changing it removes every Circumstance Bonus and Penalty on the roll and puts one in their place, a Bonus for a positive value and a Penalty for a negative one. There is no Untyped Bonus.
- **Built (v0.156):** on a public check, on any Roll in the builder (the DM's page and the DM tablet) and with a request's Approve ([action_flow.md](action_flow.md) → Fudging). A request is approved before its Roll exists, so its box starts empty.

### T-14 — Redesign the tablet character sheet
- **Status:** fix pushed, awaiting test (v0.182 d, in APK v0.182) — on the player and the DM tablet; the roll result layout (T-12) is still open
- **Reported:** 2026-12-09
- **Where:** tablet, character sheet
- **What happened:** the sheet is ugly and hard to read. Hide most of the information until something is tapped.
- **Related:** T-03 (portrait and icon), T-04 and T-06 (items layout and item card), T-10 (Nature/Survival), T-11 (skill order). The Items tab goes away and items are shown on the sheet (below).
- **Wanted, top to bottom:**
  - **Header:** portrait at top left; the name beside it, coloured by Tier; the character icon to its right. Below: race, and class with class level.
  - **Attributes:** a left column of attributes with their totals. An asterisk beside an attribute that equipment, a spell or another effect modifies. Tapping one opens the attribute pop-up (below).
  - **Skills:** a column of every skill the character has ranks in. Each skill has a letter before it (`A` aligned, `U` unaligned, `O` opposed) and its rank count after it. An asterisk before the name when a spell, ability or equipment benefits it. After the last skill, a "show all" button reveals the remaining skills, which have zero ranks. Tapping a skill opens the skill pop-up (below).
  - **Abilities:** a column listing the abilities, to the right of the skills.
  - **Items:** below everything, the character's items. The separate Items tab is removed.
- **Pop-up layouts, as given:**

```
Attribute pop-up
<H1>Strength 18 (19 base + 2 inherent + 1 equipment - 4 damage)
<H3>Attribute Check
10 dice, B+0
<Button: Test Roll> <Button: Public Roll>
<H3>Saving Throw
<B>Aligned: 4 Ranks
9 dice, B+1
<Button: Test Roll> <Button: Public Roll>

Skill pop-up
<H1>Stealth
<H3>Prowess 8 (4 attribute + 4 ranks)
7 dice, B+2  (+1 Competency + 1 guidance)
<Button: Test Roll> <Button: Public Roll>
```

- **Roll pop-ups:** the Test Roll and Public Roll pop-ups look alike. Test Roll needs no DM approval and shows "Test" on the pop-up. See T-12 for the result layout.
- **Layout (author, confirmed):** the attributes are on top, then two columns below them: skills in the left column, abilities in the right.
- **Placeholder numbers:** the numbers in the pop-up layouts are examples. "4 Ranks" shows the character's actual rank count, and likewise every other figure.
- **Asked again**, as a general idea rather than a hard rule: the name coloured by Tier; *Tier 2, Level 6 Halfling Bard 2/Cleric 4* (one Class without its level); vitals in two columns — HP (with *+X* temporary HP) | Damage Reduction, Mana | Damage Resilience, Toxicity | Combat Pool; Attributes (green `*` raised, red `*` lowered) | Conditions (Afflictions included, Major and Moderate damage but not Minor); Skills | Abilities; Items below, smaller, with pictures, Discard confirmed. Speed, Initiative, Perception and Spells stay. The app stays in portrait.

### T-15 — Still having connection issues: tablet cannot find or stay on the hotspot
- **Status:** carried into issue 1 above
- **Reported:** 2026-12-09 (screenshots and logs in the author's commits `195b8013` and `b40f877f`)
- **Where:** tablet (Stumpy, Lenovo TB-8505FS, Android 10), connecting to the server's hotspot
- **What happened (author):** we are still having connection issues. Android showed "Device to use with Crimson Steel" and "No devices found".
- **Logs:** `device-logs/20261209-105434-stumpy.log`, `device-logs/hotspot.log` and the screenshots of `b40f877f`, all deleted once read (in git history); the excerpts recorded here are in commit `6d4d8a0`.
