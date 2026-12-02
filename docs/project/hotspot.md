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

On the DM's **Status** page ([menu_layout.md](menu_layout.md)), under **Hotspot**. Players never see it, and the routes behind it (`POST /hotspot/start`, `POST /hotspot/stop`) answer the DM only.

| The card shows | When |
|---|---|
| *Not available on this computer* | There is no NetworkManager. |
| The setup command | The setup has not been run, or the helper it installed is older than the server needs. |
| **Start hotspot** | Ready. Above it, why the last start failed, if it did. |
| The network name, its password, the server's address on it, how many phones are on it, and **Stop hotspot** | Hosting. |

Starting takes a few seconds; the page waits for it.

The network's name and password are defaults, kept in [hotspot.example.json](hotspot.example.json): `Crimson Steel` and `roll-for-initiative`. That file is tracked, so every branch and every copy of the server uses the same ones, and a phone that joined once rejoins by itself wherever the hotspot is started.

To use others, the DM creates `data/hotspot.json` with an `ssid` (1 to 32 characters), a `password` (8 to 63), or both; what it leaves out stays at the default. The server never writes either file, so the password changes only when the DM changes it. A value that cannot be used is refused with a message, not replaced.

The hotspot stays up when the server restarts. It ends when the DM stops it, or when the computer restarts.

## How it works

Starting, in `lib/hotspot.rb`:

1. Picks the Wi-Fi card: one that is on no network if there is one, otherwise the one the computer is connected through.
2. Chooses the channel. A card that is on a network must host on **that network's channel**; a card on none uses 2.4 GHz channel 6, 1 or 11.
3. Asks the root helper to add the interface `crimson0` to the card. It gets its own address: the card's, marked locally administered and one bit off.
4. Has NetworkManager run a WPA2 hotspot on `crimson0` with a shared connection (the profile `Crimson Steel hotspot`): NetworkManager hands out addresses and passes the phones' traffic on to the computer's own connection.

Stopping takes down and deletes that profile and removes `crimson0`. The computer's own Wi-Fi connection is not touched by either.

Requests from the hotspot's phones come from its own address range, so they are players like any other device ([device_assignment.md](device_assignment.md)).

## When the channel is not allowed

A card may not host on every channel. `iw` marks a channel it may only listen on as *no IR*, and one kept for radar as *radar detection*. When the computer's Wi-Fi is on such a channel the hotspot cannot simply share it. Start then tries, in order:

1. **Setting the Wi-Fi region to "world"**, by itself, when the channel is only *no IR*. A card sold for any country may only listen on 5 GHz, except on a channel where it has heard an access point; Linux stops applying that exception while it follows the country an access point announces. "World" is Linux's most cautious region, and with it the exception applies again, so the card may host on the channel its own access point is on. This is done through the root helper (`iw reg set 00`). It lasts until the computer's Wi-Fi next connects, when the access point's country takes over again; the hotspot then stops and has to be started again.
2. **Saying so**, when that did not help or the channel is kept for radar.

The card then offers a second button: **Move this computer's Wi-Fi to a channel it can host on, then start**. It reconnects the computer's own Wi-Fi through the strongest access point of the same network that is on an allowed channel, which takes a few seconds, and then starts the hotspot there. Nothing saved is changed: the choice of access point lasts for that connection only. If the move does not work, the computer is put back on its Wi-Fi as before.

Under the buttons the card names the other networks in range that are on channels the card can host on: with the computer on one of them, the hotspot can start. Network names do not say which band they are on, so this is how the DM finds out. The list is for the DM's screen only and is not written to the log.

## When it does not start

The card says why in one sentence.

For more, the server can keep a record: started with `CRIMSON_STEEL_HOTSPOT_LOG=1 ruby app.rb`, it writes what each start and stop ran, and what each command answered, to `device-logs/hotspot.log`. The password, MAC addresses and other networks' names are left out of it. The record is off otherwise.

| The card says | Meaning |
|---|---|
| The one-time setup is missing or out of date | Run the setup (again). |
| This computer has no Wi-Fi card that can host a hotspot | No card with hotspot (AP) mode. |
| …can host a hotspot only instead of its Wi-Fi connection | The card cannot do both at once. A second Wi-Fi adapter that is on no network would be used instead. |
| This computer's Wi-Fi is on channel … where its card may not host | See above. |
| No access point of this network is on a channel the card may host on | The move found the network only on channels the card may not host on; it names them. |
| The hotspot did not start: … | NetworkManager's own reason; the record, when it is on, has the steps. |
