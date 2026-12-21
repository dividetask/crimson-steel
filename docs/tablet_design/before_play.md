# Before Play

What the tablet shows until it plays someone: the search for the server, the
connection problems, the update the server asks for, and the picker. When each
screen comes up is in [app_connecting.md](../project/app_connecting.md) and
[app_updates.md](../project/app_updates.md); this file is how each looks.
Notation: [README.md](README.md).

## The message screen

Every screen here but the picker has this layout:

```
┌────────────────────────────────────────────────┐
│ Crimson Steel①           v0.124 a (1a2b)    ⚙  │
├────────────────────────────────────────────────┤
│                                                │
│                                                │
│              No server found②                  │
│                                                │
│    Couldn't reach a Crimson Steel server on    │
│    this Wi-Fi network. Check the server is     │
│    running and the phone is on the same        │
│    network, then try again.③                   │
│                                                │
│              { SEARCH AGAIN }④                 │
│                                                │
│   Settings (⚙︎) → Save debug log saves what     │
│   the app tried to Downloads.⑤                 │
│                                                │
└────────────────────────────────────────────────┘
```

| # | Element | Style | Shown when |
|---|---|---|---|
| ① | Title bar: *Crimson Steel*, the version, the gear (no History, no Phase) | [frame.md](frame.md) | Always |
| ② | Title | 18 sp Gold bold, centred | Always |
| ③ | Body | Body, Dim, centred, 10 dp under ② | Always |
| ④ | Buttons, one under another, centred, as wide as their label | System button; 20 dp under ③, 8 dp between | As each screen says |
| ⑤ | Hint | 12 sp Faint, centred, 16 dp under ④ | When a button is **Search again** |

The column is centred on the screen, 28 dp from each edge. It does not scroll.
The audio bar can float over it ([frame.md](frame.md)).

## The screens

| Screen | ② Title | ③ Body | ④ Buttons |
|---|---|---|---|
| Looking for the server | *Looking for the Crimson Steel server…* | *Searching this Wi-Fi network. Make sure the DM's server is running and this phone is on the same Wi-Fi.* | none |
| No server found | *No server found* | *Couldn't reach a Crimson Steel server on this Wi-Fi network. Check the server is running and the phone is on the same network, then try again.* + the VPN line | **Search again** |
| Can't reach the server | *Can't reach the server* | *The DM's server answered on this network, but the connection to it did not get through.* (it answered the broadcast) or *The connection to the DM's server did not get through.* Then, after a blank line, the likeliest reason: Android's refusal and what to change ([app_connecting.md](../project/app_connecting.md) → When Android refuses), the VPN line, or *A firewall on the DM's computer may be blocking port 4567.* | **Search again**; **Internet settings** too when Android refused |
| Not on Wi-Fi | *Not on Wi-Fi* | *This device isn't connected to Wi-Fi. Connect it to the same Wi-Fi network as the DM's computer: the app reconnects by itself.* | **Wi-Fi settings**, **Search again** |
| Not on the hotspot | *Not on the hotspot* | *This phone last reached the server over the hotspot "\<hotspot\>" and is now on another Wi-Fi network (\<addresses\>). Join "\<hotspot\>" again: the app reconnects by itself.* | **Wi-Fi settings**, **Search again** |
| On a different Wi-Fi network | *On a different Wi-Fi network* | *The server was last at \<host\>, which is not on this phone's Wi-Fi network (\<addresses\>). Join the Wi-Fi network the DM's computer is on: the app reconnects by itself.* | **Wi-Fi settings**, **Search again** |
| Waiting for the hotspot | *Waiting for the hotspot…* | *This device dropped off "\<hotspot\>" and usually rejoins it by itself.* | **Join now** |
| Joining the hotspot | *Joining the hotspot…* | *Android is putting this phone on "\<hotspot\>". Allow it if Android asks.* | **Cancel** |
| Update required | *Update required* | *The server has Crimson Steel \<version\>. Install it to keep playing.* While Android installs it: *Android is installing \<version\>. The app closes when it is done: open it again.* | **Update to \<version\>**; none while installing |
| Plays nobody | *Connected to \<campaign\>* | *This tablet plays nobody yet.* | none |
| Shared, no one to play | *Shared tablet* | *Every Character is on a tablet of its own.* | none |

- **The VPN line**, after a blank line, only when a VPN is on: *This phone has
  a VPN or firewall app turned on (for example NetGuard). If it blocks Crimson
  Steel, allow the app in it, then try again.*
- **After the hotspot could not be joined**, the Not on Wi-Fi / Not on the
  hotspot / different Wi-Fi screens put **Join "\<hotspot\>"** first and add
  the reason after a blank line: *Android did not join it: it is out of range,
  switched off, or the request was not allowed.*, or *A VPN or firewall app on
  this phone (for example NetGuard) keeps Crimson Steel off the hotspot. Leave
  Crimson Steel out of it, or join the hotspot in Wi-Fi settings.*

| Button | Does |
|---|---|
| **Search again** | Searches from the start. |
| **Wi-Fi settings** | Android's Wi-Fi panel over the app (Android 10 and up), else Wi-Fi settings. |
| **Internet settings** | Android's Internet panel with the mobile data switch (Android 10 and up), else its wireless settings. |
| **Join "\<hotspot\>"** / **Join now** | Asks Android to join the hotspot: *Joining the hotspot…*. |
| **Cancel** | Stops joining; the screen before comes back. |
| **Update to \<version\>** | Downloads and installs the server's build ([app_updates.md](../project/app_updates.md)). |

While any of these is up the app searches again by itself when the phone's
networks change.

## Who plays on this tablet?

A tablet that plays nobody picks ([device_assignment.md](../project/device_assignment.md)
→ Picking on the tablet).

```
┌────────────────────────────────────────────────┐
│ Crimson Steel            v0.124 a (1a2b)    ⚙  │
├────────────────────────────────────────────────┤
│           Who plays on this tablet?①           │
│                                                │
│ [■■■■■■■■■■■■■■ Olga ■■■■■■■■■■■■■■■■■■■■■■■]②│
│ [■■■ Lysander  (on another tablet) ■■■■■■■■■■]│
│ [■■■■■■■■■■■■■■ Stumpy ■■■■■■■■■■■■■■■■■■■■■]│
│                                                │
│ [                    DM                      ]③│
│ [               New Character                ]│
│ [                  Shared                    ]│
└────────────────────────────────────────────────┘
```

| # | Element | Text | Style | Data | Tap | Shown when |
|---|---|---|---|---|---|---|
| ① | Heading | *Who plays on this tablet?* | 20 sp Gold bold, centred | — | — | Always |
| ② | A Player Character | `<name>`, + *  (on another tablet)* when another tablet that is on plays it | Big button, gold-filled, full width, 18 sp, 16 dp padding, 10 dp apart | `choices[]` with a Character's id as `key` | The confirmation | Each Player Character |
| ③ | A role | *DM*, *New Character*, *Shared* | Big button, gold outline, as ②; 28 dp gap above the first | `choices[]` with `key` `dm`, `new`, `shared` | The confirmation | *DM* only while no tablet is the DM |

The list scrolls; 20 dp padding.

**The confirmation** (Alert): *This tablet: \<label\>?*; when another tablet
plays it, the message *\<label\> is on another tablet, which will pick again.*;
buttons **\<label\>** and **Cancel**. Yes sends `POST /api/assignment
{ choice }` and the tablet plays it at once. A refusal shows the notice *Not
available any more*, or *Connection problem*; either way the list is read
again.

## App changes needed

None known.
