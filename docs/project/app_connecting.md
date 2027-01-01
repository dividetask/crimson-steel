# App: Connecting to the Server

How the Android app ([android_app.md](android_app.md)) finds the server and stays on its network. This document says *phone* throughout, because mobile data and VPNs are what make connecting hard; a tablet on Wi-Fi alone takes the simple path.

What each screen says and offers: [before_play.md](../tablet_design/before_play.md).

The app never asks for an IP address, and never probes other devices on the network one by one. It tries, in order:

1. **The last server** it used (remembered on the phone).
2. **Broadcast discovery.** The app broadcasts a UDP probe, `CRIMSON_STEEL_DISCOVER 1`, to port **47567**, up to three times: on the broadcast address of each network the phone is on other than mobile data and a VPN's tunnel, and on `255.255.255.255` when the phone's own route leads over Wi-Fi (see *Wi-Fi only*). The server answers with JSON: `{"service":"crimson-steel","version":1,"http_port":4567,"name":"<campaign name>"}`. The reply's source address is the server's address. See `lib/lan_discovery.rb`.

If both fail the app shows *No server found* with **Search again** (and, when the phone has a VPN on, a note that the VPN may be in the way). When the server answered the broadcast and the connection to it then failed, or Android kept the app off the Wi-Fi (see *Wi-Fi only*), the screen is *Can't reach the server* instead, with the likeliest reason: Android's refusal and what to change on the phone, a VPN or firewall app being on, or else a firewall on the DM's computer. If the connection drops later, it searches again by itself.

**On another network.** A phone moves between its saved Wi-Fi networks by itself, so it can leave the server's network in the middle of play. When the last server did not answer and its address is outside the phone's own Wi-Fi network, the screen says that instead: *Not on the hotspot* — naming the DM's hotspot ([hotspot.md](hotspot.md)), when that is how the phone last reached the server — or *On a different Wi-Fi network*, with the phone's address. It has two buttons: **Wi-Fi settings** (Android's Wi-Fi list, shown over the app from Android 10) and **Search again**. *Not on Wi-Fi* has the same two. A server that answered the broadcast on the network the phone is on now comes first: the screen is then *Can't reach the server*, wherever the last server was. The app changes the phone's Wi-Fi in one case only, the next paragraph's.

**Back onto the hotspot.** When the phone has left the DM's hotspot, the app asks Android to join it again and holds the phone on it ([hotspot.md](hotspot.md) → The hold; Android 10 and up, `CHANGE_NETWORK_STATE` permission). The screen is *Joining the hotspot…* with **Cancel**, for up to 45 seconds. If Android does not join it, the screens above come back with the reason and a third button, **Join "\<name\>"**, first.

**Searching again by itself.** While any of these screens is up, the app looks every 3 seconds at the phone's own addresses and at the network its connections go to, and searches again as soon as either changes — the phone joined another network, mobile data went off, the Wi-Fi's internet came back — so getting back to the server's Wi-Fi is all it takes. Nothing is sent while they stay the same.

**Wi-Fi only.** The app never uses mobile data (the DM's decision, 2026-12-04). The server is on the local network, so a connection that leaves over mobile data cannot arrive, and it is not sent.

Android gives an app's connections to one network: the one it has found to reach the internet. A Wi-Fi with no internet — the DM's hotspot ([hotspot.md](hotspot.md) → No internet) — is not that network on a phone with mobile data on. The phone stays joined to it and would send every connection over mobile data, where the server is not. Seen on 2026-12-04: the search found the server, and every connection after it timed out.

So the app decides for each connection where it is opened (`LanRoute`); nothing has to be undone when the phone's networks change.

| The phone's own route leads | The connection is opened |
|---|---|
| Over the Wi-Fi (or wired network) the server is on — or over any Wi-Fi, when the server's address is on none of the phone's networks | On the phone's own route. |
| Through a VPN or firewall app that runs over Wi-Fi | On the phone's own route, through that app: the player's rule for Wi-Fi stands. |
| Over mobile data, through a VPN that runs over mobile data, or nowhere | On the Wi-Fi itself (`Network.openConnection`): the one the server's address is on, else the phone's Wi-Fi. Settings then has a **Route** row. |
| The same, on a phone with no Wi-Fi or wired network | Nowhere: nothing is sent, and the screen is *Not on Wi-Fi*. |

A server on a network the phone hosts itself — the phone's own hotspot, a cable to a computer — is reached on the phone's own route: such a network is none of Android's, and what is addressed to it goes straight there.

The search follows the same rule. A broadcast to a network's own broadcast address leaves on that network whatever the phone's route is, so those are always sent, except on mobile data and into a VPN's tunnel. `255.255.255.255` follows the phone's route, so it is sent only when that leads over Wi-Fi.

If Android will not tell the app its networks at all, the app takes the phone's own route, as it did before, and the debug log says so.

**When Android refuses.** Android does not let an app name the network once a VPN or firewall app has taken that app's traffic. The connection then fails. It is not made again on the phone's own route, which is mobile data. *Can't reach the server* says so, and what to change on the phone:

- **Turn mobile data off**, or
- **choose to stay connected** when Android says the Wi-Fi has no internet. Android asks that about a Wi-Fi the player picked in its Wi-Fi list; a phone that joined by itself may not be asked.

Either makes the Wi-Fi the phone's main network, so the firewall app's rule for Wi-Fi applies again. The screen has an **Internet settings** button: Android's panel with the mobile data switch (Android 10 and up; before that, its network settings). The app searches again by itself when the phone's networks change.

**VPNs and firewall apps.** Firewall apps such as NetGuard work as a VPN: Android sends the traffic of the apps they take into their tunnel (`tun0`), and they drop what the player has blocked. Whenever the phone's own route leads over Wi-Fi, the app's connections take it, through such an app, and the player's rule there stands: going around it would be working around the player's own security setting (v0.008). Two cases go straight over the Wi-Fi instead, and Android refuses both to an app whose traffic the firewall app has taken: while the app holds the phone on the DM's hotspot (the DM's decision, 2026-12-03), and when the phone's own route leads over mobile data (*Wi-Fi only*).

If Crimson Steel is blocked in the firewall app, the search may still get a reply — a broadcast to the Wi-Fi's own broadcast address leaves on the Wi-Fi, outside the tunnel — but the connection that follows is blocked, and the app shows *Can't reach the server* with a note that a VPN or firewall app is on. The player allows Crimson Steel in the firewall app. Settings shows whether a VPN is on (`LocalNetwork`, `ACCESS_NETWORK_STATE` permission).

NetGuard has one rule per app for Wi-Fi and one for mobile data, and by its source goes by the phone's main network. On a Wi-Fi with no internet that is mobile data, so an app allowed on Wi-Fi only is blocked there, and Android then refuses the app the Wi-Fi. That is how the DM's phone is set (confirmed 2026-12-04), and it fits that phone's log of 2026-12-04, where every connection left from the VPN's address. Allowing Crimson Steel on mobile data in NetGuard would end the refusal as well — the app would still open its connections on the Wi-Fi only — but that rule is the player's, and the app does not ask for it to be changed.

The server starts the UDP responder when run with `ruby app.rb`, and from `config.ru` when started with rackup or puma (set `CRIMSON_STEEL_HTTP_PORT` if you pass rackup a different `-p`). It uses Ruby's standard library only, and prints one line per probe it answers — `[discovery] probe from <phone address> — told it to use port 4567` — so the DM can see whether a phone's search arrives.

The server and the phone must be on the same network. Guest networks with "client isolation" block discovery, and everything else between the phone and the server; there the server can host its own network instead ([hotspot.md](hotspot.md)). A firewall on the server must allow UDP 47567 (discovery) and TCP 4567 (the web server).
