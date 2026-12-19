# Live Updates

The Android app ([android_app.md](android_app.md)) and the DM's pages are told when something changes instead of asking the server over and over.

## How it works

- **Server → listeners.** Each phone (while the app is on screen) and the DM's browser hold one open connection (Server-Sent Events): `GET /api/events` for the app, `GET /encounter/events` for the DM (DM only). Whenever something changes in the game, the server sends `changed` down every connection; each listener then fetches what it shows. Several changes close together become one notice.
- **The app is told at most once every half second.** A phone sends three requests for every notice (its tab, its assignment, its prompts) and drops none, so a run of quick changes (the DM clicking through a builder) must not be a notice each: a change that follows a notice sooner is told when the half second has passed, together with whatever else changed meanwhile. A change after a quiet moment is told at once, and the last change of a run is always told. The DM's page is told every time. ([server_performance.md](server_performance.md) → What a change costs.)
- **A notice leaves at once.** The web server (Puma) corks a connection while it writes a response, and Linux holds a corked connection's small writes back for up to 0.2 seconds. An event stream is only small writes with a wait after each, so every notice left 0.2 seconds late: a listener heard of a change 0.36 seconds after it. The stream's connection is uncorked (`ChangeFeed.send_at_once`), and it hears after 0.15 seconds, the time changes are gathered for.
- **One connection for all the DM's tabs.** Every DM page listens (the notice in the top bar), but only one tab of a browser holds the connection; it passes each notice on to the others. A browser opens at most six connections to a server, so a connection held by every tab left none to load a page with once six DM tabs were open ([troubleshooting_issues.md](troubleshooting_issues.md) → 2). When the holding tab closes, the next takes over. A tab that opens later asks the holder which server run it is on. A browser without the Web Locks API or `BroadcastChannel` falls back to one connection per tab.
- **What counts as a change:** every POST that succeeds — the web app changes the game only through POSTs (a player's request or answer, the DM's approval, a roll, Confirm, a commit, a device assigned to another Character, the turn advancing…).
- **DM's page → server.** An open builder sends its state only when it changes (a step picked, a Change, Roll All, Confirm); the page compares it locally a few times a second. When it hears `changed`, it fetches the answers and Rolls of each open builder (`GET /encounter/live/:id`) and refreshes the Player actions panel.
- **The DM's own click.** A click that loads the Encounter page again (Set, Start Turn, End Turn) brings the new turn with it. The page does not also load itself again for the notice of its own change — that threw the first load away and doubled the wait ([troubleshooting_issues.md](troubleshooting_issues.md) → 3).
- **Fallback.** Every listener still refreshes by itself every 30 seconds, in case a connection dropped. A dropped connection is reopened by itself (the app waits 1, 2, 4 … up to 15 seconds between tries; the browser after 3 seconds) and refreshes when it reconnects. While the app has no live connection (e.g. an older server), it polls at its old pace: Initiative every 2 seconds, Sheet / Items / Scene every 5, Notes every 10.
- **Keeping connections healthy.** The server writes a heartbeat every 20 seconds and closes each connection after 10 minutes (the listener reconnects at once), so a phone that vanished does not hold a thread for long. The app closes its connection when it leaves the screen.

- **Stopping the server.** Ctrl-C closes every live connection first, so the server stops at once instead of waiting minutes for them (`ChangeFeed.close_on_signals!`, installed after the web server boots; the web server also gives open requests at most a second). A **second Ctrl-C** quits at once, whatever is still open. The phones and the DM's page reconnect by themselves when the server is back. Each server run has its own id, sent when a page connects (`ChangeFeed::BOOT`); a DM page with a Turn Action that sees a new id reloads itself (after any typing), so its scripts match the restarted server.

## Capacity

Each open connection holds one web-server thread. The table is planned for **8 players and the DM** (9 connections), plus the ordinary requests they make when they fetch; the server runs with up to **32 threads** (`set :server_settings` in `app.rb` for `ruby app.rb`; `config/puma.rb` for `puma` / `rackup`).

## Implementation

- `lib/change_feed.rb` — the version counter, the wait, and the event stream (`APP_NOTICE_GAP`: the half second between two notices to the app).
- `lib/routes/live_events.rb` — the `after` filter that counts a successful POST as a change, and the two event streams.
- `public/js/ui/dmNotices.js` — the DM browser's one `EventSource`, held by one tab (`navigator.locks`, lock `crimson-steel-live`) and passed to the others (`BroadcastChannel` of the same name), with the notice in the top bar; fires `live:changed` for `public/js/ui/liveSync.js` (builders: send state on change, fetch on `changed`) and `public/js/ui/flowsPanel.js`.
- `android/…/net/LiveEvents.kt` — the app's connection; `MainActivity` refreshes the screen, the assignment and the prompt badge on each notice.
