# Troubleshooting Issues

Issues found while testing, recorded for a batch fix. Each entry holds what was seen and the logs the author sent with it. Nothing here is fixed until its status says so.

Backlog of unbuilt work: [open_items.md](open_items.md). Device logs: [device_logs.md](device_logs.md).

## Entry format

```
### T-NN — Short title
- **Status:** open | fixed (version)
- **Reported:** date
- **Where:** phone / DM tablet / web page / server
- **What happened:** what the author saw, in their words.
- **Expected:** only when the author said.
- **Wanted:** for a request rather than a fault.
- **Decided:** the author's ruling, with its date.
- **Logs:** inline, in a fenced block, with the file it came from.
```

## Issues

Reported 2026-12-09, all on the DM/player **tablet** (Android app) unless noted. No logs were sent with these.

### T-01 — Scene and Notes tab: NPC names, images, "(NPC)"
- **Status:** open
- **Where:** tablet, Scene and Notes tab
- **Wanted:**
  - Colour an NPC's name by its Tier.
  - Show an image for each NPC.
  - Tapping an image opens it full screen, with pinch-zoom and pan.
  - Remove the text "character of interest"; put "(NPC)" after the name instead.

### T-02 — Notes: tap to enlarge, show attached images
- **Status:** open
- **Where:** tablet, Notes
- **Wanted:**
  - Tapping a note makes its text larger, with zoom and pan gestures.
  - A note that has images associated with it shows them.

### T-03 — Character sheet: portrait and icon
- **Status:** open
- **Where:** tablet, character sheet
- **Wanted:** show the character's portrait and icon on the sheet.
- **Author's question:** can both a portrait and an icon be saved? If not, allow it for all creatures.
- **Found while recording:** [creatures_design.md](../common/creatures/creatures_design.md) has no portrait or icon field; `metadata` is free-form and only `metadata.creature_token` is read (for Map Tokens, [atlas_design.md](../common/atlas/atlas_design.md)). So there is no portrait or icon field, but every player character and many other creatures already hold one image in `metadata.creature_token` (e.g. `/images/characters/Lysander.png`). What is missing is a second image: say whether the token serves as the portrait, the icon, or neither.

### T-04 — Items tab layout
- **Status:** open
- **Where:** tablet, Items tab
- **Wanted:** look like the website's items page: icons, several columns.

### T-05 — Tattoos: Discard button and confirmation
- **Status:** open
- **Where:** tablet, Items tab; the web inventory page too
- **Wanted:**
  - No Discard button next to tattoos.
  - Discard (wherever it remains) asks for confirmation in a pop-up.
- **Found while recording:** the web page's Discard (`views/_creature_inventory_stub.erb`) has no confirmation either. The tablet posts to the same route, `/inventory/discard`.

### T-06 — Item card
- **Status:** open
- **Where:** tablet, Items tab
- **Wanted:** tapping an item opens a card with all the item's details, a larger picture, and the buttons below the picture.

### T-07 — Equip rules not enforced
- **Status:** open
- **Where:** server (`/inventory/equip`); seen on the tablet, and the web page has the same hole
- **Found while recording:** the tablet equips through the web route, which checks none of this: `set_equipped` in `lib/equipment/instance.rb` only marks the Item. [equipment_design.md](../common/equipment/equipment_design.md) already gives Creatures the one-Item-per-Slot rule at equip time; it was never built. The fix is on the server, then the tablet's question.
- **Wanted rules:**
  - A two-handed weapon cannot be equipped with another weapon.
  - No more than two one-handed weapons.
  - An item cannot be equipped into a slot that is already occupied.
  - An equip that breaks a rule asks whether to unequip the blocking item.

### T-08 — Out-of-combat tablet view
- **Status:** open
- **Where:** tablet, when combat has not started
- **Wanted:** each tablet shows:
  - the character's vitals: health, mana, magic toxicity, afflictions;
  - consumable items in the inventory;
  - a button to cast spells or use special abilities;
  - the specified skills, as category buttons (see T-09). **Built in v0.160**, on the Initiative tab when there is no combat; the three lines above are not.

### T-09 — Config entry for specified skills
- **Status:** fixed (v0.160) — the config entry and the buttons; the rest of the out-of-combat view (T-08) is open
- **Where:** config, then tablet
- **Wanted:** a config entry that says which skills are "specified" and sorts them into categories. The tablet shows only the category names as buttons; tapping one shows its skills.
- **Categories, as given:**
  - **Observation:** perception, investigation, sense motive, each knowledge skill.
  - **Social:** appraisal, animal handling, persuasion, deception, sense motive.
  - **Physical:** martial, animal handling, athletics, acrobatics, disguise, stealth, any perform.
  - **Knowledge:** each knowledge skill, evocation, invocation, linguistics.
- **Note:** sense motive and animal handling are listed in two categories each; recorded as given.
- **Decided (author, 2026-12-09):** the knowledge skills are a Set Skill, `lore_`, like `perform_` and `craft_`: Lore (Local), (Religion), (Nobility), (Linguistics), (History), (Dungeoneering) and (Planes), and since v0.157 (Arcana) and (Nature). A Set Skill can name Defined Skills with their own descriptions ([proficiencies_design.md](../common/proficiencies/proficiencies_design.md)); Perform's are defined too. Built in v0.156. Linguistics is a Lore now, so the Knowledge line names it twice.
- **Decided (author, 2026-12-09):** "each knowledge skill" is each Lore skill, and the point of the entry is buttons that roll them: a knowledge check is a Lore roll made from these buttons. Not built. The buttons list the Lore skills the character has ranks in, plus one "untrained" button: without ranks the roll is the same whichever Lore is asked. A sheet lists the same since v0.159 (a row named Lore (Untrained)).
- **Built (v0.160; author, 2026-12-10: "adjust the categories as you see best"):** `Skill Categories` in [proficiencies_config.yaml](../common/proficiencies/proficiencies_config.yaml). Animal Handling is merged into Nature, and every Skill now has a category:
  - **Observation:** perception, investigation, sense motive, nature, each Lore.
  - **Social:** persuasion, deception, intimidate, sense motive, appraisal, each Perform.
  - **Physical:** martial, athletics, acrobatics, stealth, larceny, disguise, nature, each Perform.
  - **Knowledge:** each Lore, arcana, evocation, invocation, healing, restricted magic.
  - **Trade:** each Craft, Game and Profession; shown only when the character has one.
- **Was open before v0.160:** these Skills were in no category, and "shows only the category names" would hide them: larceny, arcana, restricted magic, healing, nature, intimidate, and every craft, game and profession. A sheet lists a Lore or a Perform only when the character has it (v0.157).
- **Unclear:** the message ended with a stray line, "perception, stealth, sense motive.animal handling, evocation, knowledge,". Not recorded as a rule.

### T-10 — Survival merged into Nature
- **Status:** fixed (v0.156)
- **Where:** tablet, Lysander's sheet
- **What happened:** Survival was merged into Nature, but the sheet still listed Survival: `survival` was still a Skill in [skills.yaml](../common/proficiencies/skills.yaml), and a sheet lists every Skill, trained or not.
- **Decided (author, 2026-12-09):** there is no Survival; anyone who had it has Nature. Also merged: Escape Artist into Acrobatics, Sleight of Hand into Larceny, Ride into Athletics.
- **Done:** the four Skills are gone from the catalog, the Class lists and the example data. `skills.yaml` → `Merged Skills` maps each old key to its Skill, and a Creature that lists an old key is read as having the new one, once — so the campaign's files in `data/` were not edited (they are written with the new keys the next time that file is saved).
- **What the merge changed for a character:**
  - **Lysander** listed Larceny and Sleight of Hand; he now trains Larceny once, 7 Skills in all.
  - **Bard** (author, 2026-12-09; v0.157): unaligned with Nature and with Arcana. Two new Lore skills, Lore (Arcana) and Lore (Nature), hold the knowledge of each without the casting, and Lore (Nature) without the survival skills, so a Bard can name a plant but not track. Cottonballs's Nature drops from 6 ranks to 4.
  - **Larceny** now asks for a target (Perception opposes a picked pocket), which may be left empty for a lock.

### T-11 — Skill list order
- **Status:** open
- **Where:** tablet, skill list
- **Wanted:** known skills first, then untrained skills.

### T-12 — Test-roll pop-up: dice graphic instead of per-die results
- **Status:** open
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
- **Status:** open (the Circumstance rule is built, v0.156; the waiting text and showing the modifiers to the player are not)
- **Reported:** 2026-12-09
- **Where:** tablet, while a roll waits for the DM's approval
- **Wanted:**
  - The waiting text says "waiting for DM to calculate modifiers".
  - Whether the DM fudges stays hidden from the player. Any modifiers the DM applies are shown to the player.
  - The DM's modifiers are currently untyped; make them circumstance bonuses/penalties.
- **Decided (author, 2026-12-09):** the DM's box holds the roll's current Circumstance, Bonuses and Penalties combined. Changing it removes every Circumstance Bonus and Penalty on the roll and puts one in their place, a Bonus for a positive value and a Penalty for a negative one. There is no Untyped Bonus.
- **Built (v0.156):** on a public check, on any Roll in the builder (the DM's page and the DM tablet) and with a request's Approve ([action_flow.md](action_flow.md) → Fudging). A request is approved before its Roll exists, so its box starts empty.

### T-14 — Redesign the tablet character sheet
- **Status:** open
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

### T-15 — Still having connection issues: tablet cannot find or stay on the hotspot
- **Status:** open
- **Reported:** 2026-12-09 (screenshots and logs in the author's commits `195b8013` and `b40f877f`)
- **Where:** tablet (Stumpy, Lenovo TB-8505FS, Android 10), connecting to the server's hotspot
- **What happened (author):** we are still having connection issues.
- **Screenshots** (app v0.143 a (476e), tablet clock 1:56 PM): Android's own "Device to use with Crimson Steel" dialog with a spinner, and "No devices found. Make sure devices are turned on and available to connect."
  - [screenshot 1: No devices found](../../device-logs/20261209-111359-stumpy-ab4b26aa-lenovo-tb-8505fs-1.jpg)
  - [screenshot 2: Device to use with Crimson Steel](../../device-logs/20261209-111359-stumpy-ab4b26aa-lenovo-tb-8505fs-2.jpg)
- **What the logs show** (tablet log `20261209-105434-stumpy.log`; the tablet's log times are 3 hours ahead of the server's (the log was received at 10:54 on the server), so the log's 13:5x is the server's 10:5x):
  - 13:50:02: after a long spell on another Wi-Fi network (10.0.40.164, "On a different Wi-Fi network"), the tablet joined the hotspot (10.42.0.98) and found the server by broadcast at 10.42.0.1. It then updated itself from v0.136 to v0.143.
  - 13:50:38: v0.143 started and connected (200s on `/api/hello`, `/api/sheet`).
  - 13:53:37: live updates dropped ("Software caused connection abort"), then "on no Wi-Fi or wired network".
  - 13:53:45: the app asked Android to join the hotspot "Crimson Steel"; at 13:54:25 the join was "cancelled" (screenshots taken at 13:56). The app then took the phone's own route and showed "playing as Stumpy" with live updates connected.
  - Server side (`hotspot.log`): the tablet joined at 10:55:38, 10:55:40 and 10:55:53 (DHCP gave it 10.42.0.98); the Wi-Fi card's PCIe link logged 1178 correctable errors in one minute.
- **Logs, tablet, from the v0.143 start to the end of the file** (`device-logs/20261209-105434-stumpy.log`):

```
2026-12-09 13:50:38.273 [session] app started: Crimson Steel v0.143 a (476e); Android 10 (API 29); LENOVO Lenovo TB-8505FS
2026-12-09 13:50:38.376 [main] screen: Looking for the Crimson Steel server…
2026-12-09 13:50:38.604 [session] searching for the server
2026-12-09 13:50:38.666 [route] networks: Wi-Fi 10.42.0.98/24, takes this app's connections
2026-12-09 13:50:38.670 [session] trying last server http://10.42.0.1:4567
2026-12-09 13:50:38.718 [route] taking the phone's own route
2026-12-09 13:50:38.910 [http] GET /api/hello -> 200 in 225ms
2026-12-09 13:50:38.928 [session] connected to http://10.42.0.1:4567; campaign "", device ab4b26aa, character Stumpy
2026-12-09 13:50:38.937 [main] screen: playing as Stumpy
2026-12-09 13:50:39.646 [http] GET /api/initiative -> 200 in 579ms
2026-12-09 13:50:41.197 [http] GET /api/sheet -> 200 in 1513ms
2026-12-09 13:50:41.337 [live] live updates connected
2026-12-09 13:50:41.831 [http] GET /api/prompts -> 200 in 17ms
2026-12-09 13:53:37.837 [live] live updates dropped (SocketException: Software caused connection abort); retrying
2026-12-09 13:53:38.859 [route] on no Wi-Fi or wired network: nothing is sent
2026-12-09 13:53:38.864 [live] live updates dropped (NotOnWifiException: this phone is on no Wi-Fi or wired network, and the app does not use mobile data); retrying
2026-12-09 13:53:40.877 [live] live updates dropped (NotOnWifiException: this phone is on no Wi-Fi or wired network, and the app does not use mobile data); retrying
2026-12-09 13:53:44.892 [live] live updates dropped (NotOnWifiException: this phone is on no Wi-Fi or wired network, and the app does not use mobile data); retrying
2026-12-09 13:53:45.681 [main] ERROR lost the server; searching again: NotOnWifiException: this phone is on no Wi-Fi or wired network, and the app does not use mobile data
2026-12-09 13:53:45.685 [main] screen: Looking for the Crimson Steel server…
2026-12-09 13:53:45.724 [session] searching for the server
2026-12-09 13:53:45.725 [main] ERROR lost the server; searching again: NotOnWifiException: this phone is on no Wi-Fi or wired network, and the app does not use mobile data
2026-12-09 13:53:45.728 [route] networks: none
2026-12-09 13:53:45.730 [session] trying last server http://10.42.0.1:4567
2026-12-09 13:53:45.744 [session] last server not reachable: NotOnWifiException: this phone is on no Wi-Fi or wired network, and the app does not use mobile data
2026-12-09 13:53:45.747 [session] broadcasting a discovery probe on UDP 47567
2026-12-09 13:53:45.768 [discovery] no active IPv4 network interface (is Wi-Fi on?)
2026-12-09 13:53:45.772 [discovery] no Wi-Fi or wired network to search on
2026-12-09 13:53:45.776 [session] ERROR search failed: IOException: No reply to the discovery broadcast
2026-12-09 13:53:45.791 [main] screen: Joining the hotspot…
2026-12-09 13:53:45.856 [hotspot] asking Android to join the hotspot "Crimson Steel"
2026-12-09 13:54:25.242 [hotspot] joining the hotspot was cancelled
2026-12-09 13:54:25.374 [route] taking the phone's own route
2026-12-09 13:54:25.473 [main] screen: playing as Stumpy
2026-12-09 13:54:26.321 [live] live updates connected
2026-12-09 13:54:26.987 [main] screen: playing as Stumpy
2026-12-09 13:54:27.136 [live] live updates connected
2026-12-09 13:54:31.923 [settings] opened
2026-12-09 13:54:31.994 [http] GET /api/app/latest -> 200 in 21ms
2026-12-09 13:54:32.024 [http] GET /api/dice_colors -> 200 in 27ms
```

- **Logs, tablet, from joining the hotspot to the update** (same file, discovery retries left out):

```
2026-12-09 13:50:02.492 [main] screen: Looking for the Crimson Steel server…
2026-12-09 13:50:02.527 [session] searching for the server
2026-12-09 13:50:02.535 [route] networks: Wi-Fi 10.42.0.98/24, takes this app's connections
2026-12-09 13:50:02.536 [session] trying last server http://192.168.4.42:4567
2026-12-09 13:50:06.561 [http] ERROR GET /api/hello to http://192.168.4.42:4567 failed: SocketTimeoutException: failed to connect to /192.168.4.42 (port 4567) from /10.42.0.98 (port 33284) after 4000ms
2026-12-09 13:50:06.563 [session] last server not reachable: SocketTimeoutException: failed to connect to /192.168.4.42 (port 4567) from /10.42.0.98 (port 33284) after 4000ms
2026-12-09 13:50:06.565 [session] broadcasting a discovery probe on UDP 47567
2026-12-09 13:50:06.585 [discovery] interface wlan0: 10.42.0.98/24 broadcast 10.42.0.255
2026-12-09 13:50:06.604 [discovery] reply from 10.42.0.1: {"service":"crimson-steel","version":1,"http_port":4567,"name":""}
2026-12-09 13:50:06.607 [session] found server at http://10.42.0.1:4567 by broadcast
2026-12-09 13:50:06.649 [http] GET /api/hello -> 200 in 40ms
2026-12-09 13:50:06.659 [session] connected to http://10.42.0.1:4567; campaign "", device ab4b26aa, character Stumpy
2026-12-09 13:50:06.666 [main] screen: Update required
2026-12-09 13:50:08.816 [live] live updates connected
2026-12-09 13:50:09.368 [settings] opened
2026-12-09 13:50:09.449 [http] GET /api/app/latest -> 200 in 19ms
2026-12-09 13:50:09.470 [http] GET /api/dice_colors -> 200 in 19ms
2026-12-09 13:50:13.092 [http] POST /api/logs -> 200 in 310ms
2026-12-09 13:50:13.095 [logs] log saved on the server: 20261209-105012-stumpy.log
2026-12-09 13:50:18.146 [live] live updates connected
2026-12-09 13:50:18.944 [update] updating to v0.143
2026-12-09 13:50:18.947 [update] Downloading v0.143…
2026-12-09 13:50:19.449 [http] GET /api/app/apk -> 200 (1821153 bytes)
2026-12-09 13:50:19.451 [update] downloaded v0.143 (1821153 bytes)
2026-12-09 13:50:19.943 [update] install session 1472039171 committed; answer goes to MainActivity
2026-12-09 13:50:19.952 [update] installer answered in MainActivity: session 1472039171 status -1 
2026-12-09 13:50:19.978 [update] showing Android's install confirmation
2026-12-09 13:50:19.983 [update] Android is installing v0.143. The app closes when it is done: open it again.
2026-12-09 13:50:21.819 [live] live updates connected
2026-12-09 13:50:35.449 [live] live updates connected
```

- **Logs, server, last lines of `device-logs/hotspot.log`:**

```
Dec 09 10:55:38 tardis wpa_supplicant[1305]: crimson0: AP-STA-DISCONNECTED xx:xx:xx:xx:xx:xx
Dec 09 10:55:38 tardis wpa_supplicant[1305]: crimson0: CTRL-EVENT-REGDOM-CHANGE init=COUNTRY_IE type=COUNTRY alpha2=US
Dec 09 10:55:38 tardis wpa_supplicant[1305]: crimson0: EAPOL-4WAY-HS-COMPLETED xx:xx:xx:xx:xx:xx
Dec 09 10:55:38 tardis wpa_supplicant[1305]: wlp1s0: CTRL-EVENT-CONNECTED - Connection to xx:xx:xx:xx:xx:xx completed [id=0 id_str=]
Dec 09 10:55:40 tardis wpa_supplicant[1305]: crimson0: AP-STA-CONNECTED xx:xx:xx:xx:xx:xx
Dec 09 10:55:40 tardis wpa_supplicant[1305]: crimson0: EAPOL-4WAY-HS-COMPLETED xx:xx:xx:xx:xx:xx
Dec 09 10:55:45 tardis wpa_supplicant[1305]: crimson0: CTRL-EVENT-REGDOM-CHANGE init=BEACON_HINT type=UNKNOWN
Dec 09 10:55:45 tardis wpa_supplicant[1305]: crimson0: CTRL-EVENT-REGDOM-CHANGE init=BEACON_HINT type=UNKNOWN
Dec 09 10:55:45 tardis wpa_supplicant[1305]: crimson0: CTRL-EVENT-REGDOM-CHANGE init=BEACON_HINT type=UNKNOWN
Dec 09 10:55:45 tardis wpa_supplicant[1305]: crimson0: CTRL-EVENT-REGDOM-CHANGE init=BEACON_HINT type=UNKNOWN
Dec 09 10:55:45 tardis wpa_supplicant[1305]: crimson0: CTRL-EVENT-REGDOM-CHANGE init=USER type=WORLD
Dec 09 10:55:48 tardis dnsmasq-dhcp[21248]: DHCPACK(crimson0) 10.42.0.149 xx:xx:xx:xx:xx:xx
Dec 09 10:55:48 tardis dnsmasq-dhcp[21248]: DHCPDISCOVER(crimson0) xx:xx:xx:xx:xx:xx
Dec 09 10:55:48 tardis dnsmasq-dhcp[21248]: DHCPDISCOVER(crimson0) xx:xx:xx:xx:xx:xx
Dec 09 10:55:48 tardis dnsmasq-dhcp[21248]: DHCPDISCOVER(crimson0) xx:xx:xx:xx:xx:xx
Dec 09 10:55:48 tardis dnsmasq-dhcp[21248]: DHCPOFFER(crimson0) 10.42.0.149 xx:xx:xx:xx:xx:xx
Dec 09 10:55:48 tardis dnsmasq-dhcp[21248]: DHCPOFFER(crimson0) 10.42.0.149 xx:xx:xx:xx:xx:xx
Dec 09 10:55:48 tardis dnsmasq-dhcp[21248]: DHCPOFFER(crimson0) 10.42.0.149 xx:xx:xx:xx:xx:xx
Dec 09 10:55:48 tardis dnsmasq-dhcp[21248]: DHCPREQUEST(crimson0) 10.42.0.149 xx:xx:xx:xx:xx:xx
Dec 09 10:55:53 tardis dnsmasq-dhcp[21248]: DHCPACK(crimson0) 10.42.0.98 xx:xx:xx:xx:xx:xx
Dec 09 10:55:53 tardis dnsmasq-dhcp[21248]: DHCPDISCOVER(crimson0) xx:xx:xx:xx:xx:xx
Dec 09 10:55:53 tardis dnsmasq-dhcp[21248]: DHCPOFFER(crimson0) 10.42.0.98 xx:xx:xx:xx:xx:xx
Dec 09 10:55:53 tardis dnsmasq-dhcp[21248]: DHCPREQUEST(crimson0) 10.42.0.98 xx:xx:xx:xx:xx:xx
Dec 09 10:55:53 tardis wpa_supplicant[1305]: crimson0: EAPOL-4WAY-HS-COMPLETED xx:xx:xx:xx:xx:xx

# the Wi-Fi card's PCIe link logged 1178 errors in the last 1 min (severity=Correctable, type=Physical Layer; severity=Correctable, type=Data Link Layer); their lines are left out
```
