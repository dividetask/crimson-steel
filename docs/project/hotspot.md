# Hotspot

Some Wi-Fi networks keep their devices apart ("client isolation"): the phones and the DM's computer are on the same network, yet cannot reach each other, so the app never finds the server ([android_app.md](android_app.md), Connecting). For those places the server can host **its own Wi-Fi network**, beside the Wi-Fi the computer is already on. The phones join it, and the computer keeps its own connection and its internet.

It needs Linux with NetworkManager, a Wi-Fi card that can be on a network and host one at the same time, and a one-time setup with admin rights.

## Setup, once

```
sudo bin/hotspot-setup
```

It lists what it will do and asks before doing it:

| It does | Why |
|---|---|
| Installs the `iw` tool, if it is missing | Creating a Wi-Fi interface, and reading what the card can do, need it. |
| Installs `/usr/local/sbin/crimson-steel-hotspot-if` | A small program, owned by root, that can only add or remove the one Wi-Fi interface the hotspot uses (`crimson0`), and set the Wi-Fi region to "world" (see *When the channel is not allowed*). |
| Adds `/etc/sudoers.d/crimson-steel-hotspot` | Lets the user who ran the setup run that one program as root without a password. The server needs this: creating a Wi-Fi interface takes root, and the server does not run as root. The rule is checked with `visudo` before it is put in place. |
| Adds firewall rules, when `ufw` is installed | For traffic arriving on `crimson0` only: phones get an address (UDP 67), look up names (53), reach the server (TCP 4567) and its discovery (UDP 47567), and use the internet through the computer (a `ufw route` rule). |

`sudo bin/hotspot-setup --remove` takes all of it away again, including `iw` if the setup installed it. `--yes` skips the question.

The helper carries a version number. When the server needs a newer helper than the one installed, the card asks for the setup to be run again.

## The switch

On the DM's **Status** page ([menu_layout.md](menu_layout.md)), under **Hotspot**: a checkbox, **Hotspot enabled**. Players never see it, nor does a DM device ([device_assignment.md](device_assignment.md)): the route behind it (`POST /hotspot/enabled`) answers the server's own machine only.

Checking it starts the hotspot; unchecking it stops it. The choice is remembered in `data/hotspot_state.json`, so while the box is checked the server starts the hotspot by itself every time it starts, and starts it again if it stops (see *The keeper*).

| The card shows | When |
|---|---|
| *Not available on this computer* | There is no NetworkManager. |
| The setup command | The setup has not been run, or the helper it installed is older than the server needs. |
| The checkbox alone | Not enabled. |
| The checkbox, checked, with the network name, its password, the server's address on it, how many phones are on it, and what the server has heard from them | Hosting. |
| The same, with a note that the hotspot has no internet | Hosting while the computer has no internet (see *Without internet*). |
| The checkbox, checked, with why the last start failed and *The server tries again every minute* | Enabled, but not hosting. |

Starting takes a few seconds; the page waits for it.

**Heard from them** counts the app searches and the requests that reached the server over the hotspot since it started, with the time of the last one. Phones on the hotspot whose app still cannot find the server show up here as phones with no searches or no requests.

The network's name and password are defaults, kept in [hotspot.example.json](hotspot.example.json): `Crimson Steel` and `roll-for-initiative`. That file is tracked, so every branch and every copy of the server uses the same ones, and a phone that joined once rejoins by itself wherever the hotspot is started.

To use others, the DM creates `data/hotspot.json` with an `ssid` (1 to 32 characters), a `password` (8 to 63), or both; what it leaves out stays at the default. The server never writes either file, so the password changes only when the DM changes it. A value that cannot be used is refused with a message, not replaced.

## The keeper

While the server runs it looks at the hotspot every 15 seconds:

- **Enabled but not hosting:** it starts the hotspot. This is how the hotspot comes up when the server starts. After a start that failed it waits a minute before the next try.
- **Hosting:** it checks the channel. NetworkManager can go on showing the hotspot as connected after the kernel has stopped it, so the card itself is asked (`iw`) whether it is still hosting; the Status page uses the same check.
- **The region changed back:** when the computer's own Wi-Fi reconnects, its access point's country takes over again and the hotspot's channel turns listen-only; the kernel then stops the hotspot about a minute later. Seen in time, the keeper sets the region to "world" again and the hotspot stays up (see *When the channel is not allowed*).

- **The computer's internet came or went:** when NetworkManager's answer changes (`nmcli networking connectivity`), the keeper adds an entry to the record (`this computer's internet: full to limited`) with the Wi-Fi interfaces as `iw` shows them and what the system logged about the Wi-Fi in the last minute. A venue Wi-Fi that cuts out shows there, each time, beside the phones that lost the server. NetworkManager checks from time to time, so the entry can come some minutes after the change.
- **A device joined or left:** when the number of devices on the hotspot changes, the keeper adds an entry to the record (`devices on the hotspot: 4 to 3`) with the card's list of the devices still on it, whether the computer has internet, and what the system logged about the Wi-Fi in the last minute. The server's terminal shows the same line.
- **A Wi-Fi card with a faulty link:** a card whose PCIe link corrects errors writes three lines to the system log for each, many times a second. The record counts them (`the Wi-Fi card's PCIe link logged 51 errors in the last 1 min`) and leaves their lines out, so the lines that say why a device left still fit. Each start, and each change in the devices on the hotspot, also records the card's own count since the computer started and whether its link saves power — `Wi-Fi card PCIe link: 5120 errors corrected since the computer started (RxErr 5120); power saving: L1 on` — when the computer shows them. The server changes neither.

The hotspot is not tied to the server process: it stays up while the server restarts. It ends when the DM unchecks the box, or when the computer restarts (and then comes back with the server, if still enabled).

## How it works

Starting, in `lib/hotspot.rb`:

1. Picks the Wi-Fi card: one that is on no network if there is one, otherwise the one the computer is connected through.
2. Chooses the channel. A card that is on a network must host on **that network's channel**; a card on none uses 2.4 GHz channel 6, 1 or 11.
3. Asks the root helper to add the interface `crimson0` to the card. It gets its own address: the card's, marked locally administered and one bit off.
4. Has NetworkManager run a WPA2 hotspot on `crimson0` with a shared connection (the profile `Crimson Steel hotspot`): NetworkManager hands out addresses and passes the phones' traffic on to the computer's own connection.

Stopping takes down and deletes that profile and removes `crimson0`. The computer's own Wi-Fi connection is not touched by either.

The hotspot counts as running only when NetworkManager shows the profile connected **and** the card reports the interface as hosting on a channel.

Requests from the hotspot's phones come from its own address range, so they are players like any other device ([device_assignment.md](device_assignment.md)).

## When the channel is not allowed

A card may not host on every channel. `iw` marks a channel it may only listen on as *no IR*, and one kept for radar as *radar detection*. When the computer's Wi-Fi is on such a channel the hotspot cannot simply share it. Start then tries, in order:

1. **Setting the Wi-Fi region to "world"**, by itself, when the channel is only *no IR*. A card sold for any country may only listen on 5 GHz, except on a channel where it has heard an access point; Linux stops applying that exception while it follows the country an access point announces. "World" is Linux's most cautious region, and with it the exception applies again, so the card may host on the channel its own access point is on. This is done through the root helper (`iw reg set 00`). It lasts until the computer's Wi-Fi next connects, when the access point's country takes over again; the hotspot then stops and has to be started again.
2. **Saying so**, when that did not help or the channel is kept for radar.

The card then offers a second button: **Move this computer's Wi-Fi to a channel it can host on, then start**. It reconnects the computer's own Wi-Fi through the strongest access point of the same network that is on an allowed channel, which takes a few seconds, and then starts the hotspot there. Nothing saved is changed: the choice of access point lasts for that connection only. If the move does not work, the computer is put back on its Wi-Fi as before.

Under the buttons the card names the other networks in range that are on channels the card can host on: with the computer on one of them, the hotspot can start. Network names do not say which band they are on, so this is how the DM finds out. The list is for the DM's screen only and is not written to the log.

## When a phone drops off it

A phone that has another Wi-Fi network in range saved may move to that one by itself, in the middle of play: Android joins whichever saved network it rates best. The hotspot is still up and the other devices stay on it; only that phone is gone. Seen on 2026-12-03: one phone's address changed from the hotspot's range (`10.42.0.x`) to the venue's while the app was in use; the logs do not say why Android moved it.

- **The app puts the phone back, and holds it there** (Android 10 and up; see *The hold* below).
- **On the phone, as before:** Wi-Fi settings → the other network → turn off **Auto-connect** (or forget it) while playing over the hotspot.
- **The app says so** ([android_app.md](android_app.md) → Connecting): *Not on the hotspot*, naming the hotspot to rejoin, with **Join "\<name\>"**, **Wi-Fi settings** and **Search again**; it reconnects by itself once the phone is back on it.
- **The record says which side ended it:** the keeper's *a device joined or left* entry has the system's own lines from that minute, where the access point dropping a device and a device leaving read differently.

### The hold

When a request comes in over the hotspot, `/api/hello` carries `hotspot` (the hotspot's name), `hotspot_password` and `hotspot_bssid` (the access point's own address), and the app remembers them with the server's address. No other device is told: one that is on the hotspot has the password already.

When the server the phone last reached over the hotspot stops answering, the search finds no other, and the phone is no longer on the hotspot's network, the app asks Android to join that one access point (`HotspotHold`, `WifiNetworkSpecifier`):

- **Android asks the player the first time**, in a dialog of its own that names the network. Once allowed, later requests for the same access point go through without the question.
- **The app asks by itself once** each time the connection is lost; if that fails, the screen says why and the **Join** button asks again.
- **A phone on no Wi-Fi at all waits first**, up to 30 seconds, on *Waiting for the hotspot…* (with **Join now**): the hotspot itself was likely off the air for a moment, and a phone that has it saved rejoins it by itself. Asking straight away showed Android's dialog with *No devices found*. Seen on 2026-12-09: each time the computer's Wi-Fi region flipped (*hold the region* in the record), the hotspot went quiet for about 20 seconds and a tablet got that dialog.
- **Android's dialog closes by itself** when the phone gets back on the hotspot without it (on it 3 seconds with no answer from the request); the app then connects.
- **While it lasts** Android does not move the phone to another network, and Settings has a **Hotspot** row: the name, *held by the app until it closes*. The hold ends when the hotspot stops, when the app is closed, or with **Forget server**; the phone then goes back to its own Wi-Fi by itself.
- **Only the app uses that connection.** Android gives such a connection to the app that asked for it and to nothing else, so the rest of the phone uses its own Wi-Fi (on phones that can be on two Wi-Fi networks at once) or mobile data, even though the hotspot shares the computer's internet. A phone that needs the hotspot's internet joins it in Wi-Fi settings instead.
- **It goes around a VPN or firewall app.** The app's connections go straight over the hotspot and not through such an app's tunnel ([android_app.md](android_app.md) → VPNs and firewall apps). Android does not allow that when the firewall app captures Crimson Steel's traffic; the app then says so, lets go of the hotspot, and the phone is joined in Wi-Fi settings as before.
- **Before Android 10** there is no such request: those devices keep the screen and the Wi-Fi settings button.

The password and the access point's address are not written to the app's debug log.

## Without internet

The hotspot passes the phones' traffic on to the computer's own connection. When the computer has none — its Wi-Fi is on no network, or on one that has lost its own internet, and no cable is in — the hotspot is a Wi-Fi with no internet, and a phone treats such a network differently:

- **A phone with mobile data on keeps using mobile data.** It stays joined to the hotspot and sends its connections over mobile data all the same, where the server is not: a browser does not open the server's page. Searches still arrive, because broadcasts go out on the Wi-Fi, so the card shows phones with searches and no requests.
- **A firewall app may apply its rule for mobile data.** An app allowed there on Wi-Fi only is then blocked ([android_app.md](android_app.md) → VPNs and firewall apps).
- **Android may move the phone** to another saved network that has internet (see *When a phone drops off it*).

A venue Wi-Fi that cuts out again and again does this to every phone each time, in the middle of play, and undoes it each time it comes back.

Seen on 2026-12-04, at a venue whose Wi-Fi kept cutting out: the computer's Wi-Fi was on no network when the hotspot started, and the one phone on the hotspot found the server by broadcast four times while every connection after it left from its VPN's address and timed out. The day before, with the computer on a Wi-Fi network, the same phone connected.

What gets a phone through:

- **The app, by itself, on a phone without a VPN or firewall app.** It opens its connections on the hotspot itself and never uses mobile data ([android_app.md](android_app.md) → Wi-Fi only), so the computer's internet coming and going does not matter to it.
- **On a phone with a firewall app, one of two things on the phone:** mobile data off, or staying connected when Android says the Wi-Fi has no internet. Android does not let the app name the Wi-Fi while such an app holds its traffic, and either of these makes the hotspot the phone's main network, whatever the computer's internet does afterwards. The app's screen says so.
- **The computer online**, over its own Wi-Fi or a cable. The hotspot then has internet and phones use it for everything — for as long as it lasts.

While it lasts the card says so: *NetworkManager finds no internet on this computer, so the hotspot has none…*, with the two things to do on a phone that cannot reach the server. It goes by `nmcli networking connectivity`, and shows the note for `none`, `limited` and `portal`. The same answer goes into the record with every start, every change in the devices on the hotspot, and every change of its own (see *The keeper*).

Not known yet, and not something the record of 2026-12-04 shows: what the hotspot itself does when the computer's own Wi-Fi drops and comes back. The card has one radio, so both are on one channel. A network that comes back on another channel may then not be rejoined while the hotspot runs, which leaves the computer offline, or may take the hotspot down, which the keeper starts again. The keeper's entries for the computer's internet are there to show which.

## When it does not start

The card says why in one sentence.

Every start, stop and rescue by the keeper is also added to the end of `device-logs/hotspot.log`: what it ran and what each command answered. When the hotspot is found stopped, or fails to start, the entry includes what the system logged about the Wi-Fi in the minutes before (region changes, the computer's own connection coming and going, the hotspot's interface). The password, MAC addresses, other networks' names and phones' names are left out. The file is cut back to its newer half when it grows past 400 KB.

| The card says | Meaning |
|---|---|
| The one-time setup is missing or out of date | Run the setup (again). |
| This computer has no Wi-Fi card that can host a hotspot | No card with hotspot (AP) mode. |
| …can host a hotspot only instead of its Wi-Fi connection | The card cannot do both at once. A second Wi-Fi adapter that is on no network would be used instead. |
| This computer's Wi-Fi is on channel … where its card may not host | See above. |
| No access point of this network is on a channel the card may host on | The move found the network only on channels the card may not host on; it names them. |
| The hotspot did not start: … | NetworkManager's own reason; the record has the steps. |
