# Settings

Opened from the gear on every screen. It covers the whole screen. Notation:
[README.md](README.md). What each row means is in
[android_app.md](../project/android_app.md) → Settings.

```
┌────────────────────────────────────────────────┐
│ Settings                 v0.124 a (1a2b)       │  no gear here
├────────────────────────────────────────────────┤
│ APP①                                           │
│ ╭────────────────────────────────────────────╮ │
│ │ Version     v0.124 a (1a2b)                │ │
│ ╰────────────────────────────────────────────╯ │
│ APP UPDATES②                                   │
│ This app: v0.124 a (1a2b)                      │
│ Server: v0.125 — a different build.            │
│ { UPDATE TO V0.125 }                           │
│ DICE COLOUR③                                   │
│ Everyone sees your dice in this colour. A      │
│ colour someone else has can't be picked.       │
│ ╔═════╗╭─────╮╭─────╮╭─────╮                   │
│ ║ ■   ║│ ■   ││ ■   ││ ■   │                   │
│ ║ Sky ║│Peach││Aqua ││Lilac│                   │
│ ╚═════╝│Olga │╰─────╯╰─────╯                   │
│ CONNECTION④                                    │
│ ╭────────────────────────────────────────────╮ │
│ │ Server      192.168.4.1:4567               │ │
│ │ Device id   a1b2c3d4                       │ │
│ │ …                                          │ │
│ ╰────────────────────────────────────────────╯ │
│ { SEARCH FOR THE SERVER AGAIN }                │
│ Forgets the server used last time and searches │
│ the Wi-Fi network again.                       │
│ DEVICES⑤                                       │
│ { DM · a1b2c3d4 (this tablet) }                │
│ { Olga · 9f8e7d6c }                            │
│ { Shared · 11223344 · off }                    │
│ DEBUG LOG⑥                                     │
│ Records how the app searches for the server …  │
│ { SEND LOG TO SERVER }                         │
│ { SEND SCREENSHOTS TO SERVER }                 │
│ For what the app can't capture itself, …       │
│ { SAVE DEBUG LOG }                             │
│ { COPY LOG TO CLIPBOARD }                      │
│ { VIEW LOG }          { CLEAR LOG }            │
│                                                │
│ { DONE }⑦                                      │
└────────────────────────────────────────────────┘
```

The page scrolls; 16 dp padding. Section headers are Section style. Every
button is a system button; the one to press next has Gold text. An *info card*
is a card of rows: the label 14 sp Dim in a 96 dp column, the value 14 sp Text
(it can be selected and copied).

| # | Section | Contents | Shown when |
|---|---|---|---|
| ① | **APP** | Info card: *Version* — `BuildConfig.VERSION_NAME`. | Always |
| ② | **APP UPDATES** | *This app: \<version\>* (14 sp Text). Then one of (14 sp Dim): *Connect to the server to check for updates.* (Faint, 13 sp); *Server: checking…*; *Server: could not check (\<reason\>)*; *Server: has no app build.*; *Server: \<version\> — a different build.* with **Update to \<version\>** (gold); *Server: \<version\> — up to date.* with **Install \<version\> from the server**. While updating, the server line reads *Downloading \<version\>…*, *Allow Crimson Steel to install apps, then tap Update again.*, *Could not update: \<reason\>* or *Android is installing \<version\>. The app closes when it is done: open it again.* ([app_updates.md](../project/app_updates.md)) | Always |
| ③ | **DICE COLOUR** | *Everyone sees your dice in this colour. A colour someone else has can't be picked.* (13 sp Dim). Swatches four across: a 34 dp colour square, its name (12 sp), and under it who has it (10 sp Dim). This tablet's has a 2 dp Gold edge; a colour someone else has is faded to a third and cannot be picked. A tap on a free one takes it. Before the list loads: *Connect to the server to choose a colour.* or *Loading…*. ([dice_colors.md](../project/dice_colors.md)) | Always |
| ④ | **CONNECTION** | Info card, in this order: *Server* (address, or *Not connected*); *Last server* (+ * — did not answer*) and *Search* (*Searching…* / *\<address\> answered the broadcast, but the connection failed* / *No reply to the broadcast on \<addresses\>* / *Could not send the broadcast: \<reason\>*) — these two only while not connected; *Hotspot* — *"\<name\>", held by the app until it closes*, while the app holds the hotspot; *Route* — while the app opens its connections on the Wi-Fi itself ([app_connecting.md](../project/app_connecting.md) → Wi-Fi only); *Device id* (first 8 characters, or *not issued yet*); *Character* (or *—*); *VPN* (*ON (e.g. a firewall app) — it must allow Crimson Steel* / *off*); *This phone* — one line per address, named *Wi-Fi*, *Mobile data*, *VPN*, *Ethernet* or the interface's name, Wi-Fi first. Then **Search for the server again** (forgets the server, closes Settings and searches) and its note (12 sp Faint). | Always; redrawn when a search starts or ends |
| ⑤ | **DEVICES** | One full-width button per tablet: *\<what it plays\> · \<short id\>*, + * (this tablet)* on this one, + * · off* on one not heard from lately. A tap: a list (Alert) titled *\<what it plays\> · \<short id\>* of what it may be set to — *(unassign)*, *DM*, *New Character*, *Shared*, each Player Character. Changing this tablet, or making another the DM, asks first: *\<short id\>: \<choice\>?* — *This tablet stops being the DM tablet.* — **\<choice\>** / **Cancel**; Settings then closes. Otherwise it is set at once and the list is read again. *Loading…*, or *Could not load the devices: \<reason\>*. ([device_assignment.md](../project/device_assignment.md) → The DM tablet → Devices) | **The DM tablet**, whoever it views as |
| ⑥ | **DEBUG LOG** | *Records how the app searches for the server and talks to it. Send it to the server when something goes wrong; the DM finds it in the server's device-logs folder. A screenshot taken in the app is sent there too.* (13 sp Dim; before Android 14 it ends *… sent there too (needs Android 14 or newer).*). Then: **Send log to server** (gold); **Send screenshots to server**; *For what the app can't capture itself, such as dialogs or the phone's own settings: take the screenshot, then pick it here.* (12 sp Faint); **Save debug log**; **Copy log to clipboard**; **View log** and **Clear log** side by side. **View log** opens and closes the newest 300 lines under the row (11 sp monospace Dim on Surface; *(the log is empty)*). **Clear log** asks *Clear the debug log?* — **Clear** / **Cancel**. ([device_logs.md](../project/device_logs.md)) | Always |
| ⑦ | **Done** | Closes Settings; back returns to where the player was. | Always |

**Notices:** *Saved to Downloads: \<file\>* · *Debug log copied — paste it into
your message* · *Log sent to the server* / *Log not sent: \<reason\>* ·
*Sending N image(s)…* · *Sent to the server* / *Not sent: \<reason\>* · *Not
connected to the server.* · *Updated.* / *Not installed: \<reason\>*.

## App changes needed

- **Devices** is missing while the DM tablet views as a Character: the app
  shows it only when `hello.dm` is true, which is false then
  (`SettingsActivity.kt:93`).
- **Devices** leaves the tablet's current choice out of its list
  (`SettingsActivity.kt:196`); the list is every choice.
