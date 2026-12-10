# Troubleshooting Issues

Betatest notes, recorded as the author reports them. No diagnosis or fixes here.

Device logs: [device_logs.md](device_logs.md).

## Entry format

```
### N — Short title
- **Reported:** date
- **Device / version:** device and app version
- **What happened:** what the author saw, in their words.
- **Logs:** links to files in `device-logs/`.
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
- **Cause:** the dialog is Android's own, from the app's request to hold the device on the hotspot (`HotspotHold`, made at every connect since v0.159). Android never matched the hotspot: every request on every device (Android 10 and 16, 2026-12-09 and 12-10) ended "Android did not join" after 45 s, while the device was on it.
- **Fix:** v0.175 a switches the request off ([hotspot.md](hotspot.md) → The hold). Devices rejoin the hotspot by themselves. The 11:19–11:32 gap was the server restarting.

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
