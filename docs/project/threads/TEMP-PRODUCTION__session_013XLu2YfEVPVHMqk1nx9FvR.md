# Thread log

- **Branch:** `TEMP-PRODUCTION`
- **Session:** `session_013XLu2YfEVPVHMqk1nx9FvR`

## 1. Too many devices listed; players pick their own Character (2026-12-18)

**Asked:** look through recent commits for why about 15 devices were listed for
5 tablets, and why a tablet seemed to get a new id on one update. Also: the
screen showing the device id lets each player pick their own Character, with
no approval, even for DM; only one device can be DM, and the choice is not
shown to tablets once a DM tablet is assigned.

**Done:** the cause, recorded as
[troubleshooting_issues.md](../troubleshooting_issues.md) → 10: two signing
keys (the build automation's, and the machine that built v0.101 to v0.103),
which forces an uninstall and gives an Android 8+ tablet a new id; the
tablet's browser is a device of its own, once per server address; no row is
ever dropped. Nothing changed in the code yet.

**Open:** asked the author which keystore every build signs with, what picking
a Character another device has does, whether a player can change Character
later, whether a player's browser stays a device, and for `data/devices.json`
to confirm the count.

## 2. Answers; tablets pick for themselves; forced updates checked (2026-12-18)

**Answers:**

1. The keystore of v0.101–v0.103 is committed (`debug.keystore` at the repo root, "please move that to a subfolder").
2. A device that takes a Character kicks out any device that has it.
3. After the first pick only the DM's Status page and the DM tablet change it; the DM tablet gets that function.
4. No NPCs option (it does not work as expected). New Character and Shared are options.
5. Browsers are not listed; a player's browser only offers the APK. The tablet always has an option to install the server's APK, because the forced update did not reach tablets with a higher number.

Also asked: verify the server forces the update whenever the version differs, a higher one on the tablet included.

**Done:**

- Keystore moved to `android/keystore/`; `build.gradle` signs every build with it ([app_updates.md](../app_updates.md) → Signing).
- Picker in the app in place of the waiting screen; `POST /api/assignment`; one Character per device, one DM device ([device_assignment.md](../device_assignment.md) → Picking on the tablet).
- DM tablet: **Devices** in the DM tools (`/api/dm/devices`).
- NPCs tablets removed (option, server code, spec). Decided here: the whole device kind goes, not only the option.
- A browser gets no device record; old browser rows are dropped once at start. Decided here: a browser that is already a DM device keeps its row.
- Decided here: the host-only rule for DM devices is gone, since a tablet makes itself DM with no approval (`CLAUDE.md` → DM vs. player identification).
- Settings → App updates always offers the server's build.
- Forced updates: the comparison is in the app. The builds the tablets ran on 2026-12-17 (`v0.294`, shipped here as `v0.100.apk`) only asked when the server's number was higher. v0.101 and later ask for any other number. Now exact: the server reads the version name from the APK itself and the app asks whenever it is not its own.
- [troubleshooting_issues.md](../troubleshooting_issues.md) → 10 updated.

**Open:**

- Android still refuses an APK built earlier than the installed one, whatever the app asks for (uninstall first). A fixed `versionCode` would end that; it is against `CLAUDE.md` → Android build versioning, so it is the author's call.
- `NetTest.kt` does not compile (`hasMath` is gone from the app); not touched.
- The app was compiled on the JVM against the Android 15 framework jar, not with the Android SDK: the first real build is the author's.

## 3. Keep the timestamp `versionCode` (2026-12-18)

**Asked:** answer to the open question in entry 2: "Keep timestamp code".

**Decided by the author:** `versionCode` stays the build minute. An APK built earlier than the installed one keeps needing an uninstall first; [app_updates.md](../app_updates.md) already says so.

**Done:** nothing but this entry.

**Open:** the four files in `device-logs/` (`20261217-203837-olga-…`, `20261217-205613-device-a026e713…`): asked whether they are still needed, no answer yet.

## 4. Delete the device logs (2026-12-18)

**Asked:** answer to the open question in entry 3: "Delete device logs".

**Done:** deleted the four files in `device-logs/` (`20261217-203837-olga-d3acda71-kfauwi` log and screenshot, `20261217-205613-device-a026e713` log and screenshot). `.gitkeep` stays.

## 5. Devices moves from Initiative to Settings (2026-12-18)

**Asked:** the button to adjust devices should not be on the Encounter page; put it in the settings somewhere.

**Done:**

- The **Devices** button is gone from the DM tools on Initiative.
- Settings has a **Devices** section on the DM tablet only, between Connection and Debug log: a button per tablet, saying what it plays; tapping one lists what it may be set to. Giving the DM role away still asks first, then closes Settings.
- Decided here: the list is shown in the section itself, not behind one more button.
- The server is unchanged (`/api/dm/devices`).
- [device_assignment.md](../device_assignment.md) → The DM tablet and [android_app.md](../android_app.md) → Settings updated.

**Open:** compiled on the JVM only, as before.
