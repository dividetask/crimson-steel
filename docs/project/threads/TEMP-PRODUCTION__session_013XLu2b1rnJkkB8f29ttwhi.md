# Thread log

- **Branch:** `TEMP-PRODUCTION`
- **Session:** `session_013XLu2b1rnJkkB8f29ttwhi`

## 1. The app is very slow (2026-12-17)

**Asked:** "The app is very slow. The message waiting for server is constantly
popping up and taking a long time to resolve. Please look through the code for
ways to optimize it and minimize this lag"

**Decisions:** none asked of the author. Assumed without confirmation: the
optimizations were wanted applied, not only listed.

**Done:** server only; recorded as
[troubleshooting_issues.md](../troubleshooting_issues.md) → 9, rules in
[server_performance.md](../server_performance.md).

- Found by profiling a fight of 18 combatants with four phones: every change
  wakes every phone, each sends three requests (its tab, `/api/hello`,
  `/api/prompts`), and each fetch worked the same rules out from the start
  (`/api/initiative` 110–120 ms, `/api/sheet` 150–215 ms per phone, one at a
  time). The app drops none of them when the next notice comes: twenty changes
  in five seconds left 6 simulated phones 6.7 s behind.
- Kept what the rules files say until a file changes: Spell versions, Feat
  Lists, Races, Item Types, formula tokens, the Conditions catalog, Loot
  Tables, and what the sheet cards and the Compendium read from
  `docs/common/`. Granted Abilities are kept by race, Tier and Classes.
  Effective Attributes read equipment and ability modifiers once for all six.
  The open Feat Slot is looked up once for a list.
- `ApiQueue`: the app's reads are answered one at a time.
- Website: versioned URLs for static files (`asset_path`), templates compiled
  once, gzip for a browser on another device.
- Result on the development machine, 6 phones: one change kept the server busy
  0.78 s before and 0.22 s after, the DM's Encounter page during it 0.73 s
  before and 0.09 s after; after twenty quick changes the phones were 6.7 s
  behind before and 0.4 s after.
- Checked: 793 pages and `/api` answers are the same before and after; the
  specs pass except `pending_issues_spec.rb:88`, which fails without this work
  too.

**Not done:**

- The message the author sees was not identified: no screen says "waiting for
  server", and the app's *Looking for the Crimson Steel server…* needs an
  answer slower than 8 seconds, which was not measured.
- The first hour was spent on a checkout 23 commits behind the branch. That
  work was redone on the current code; what the branch had already fixed
  (device registry writes, the initiative editor's redirect) was dropped.
- Nothing was tested on a phone, a tablet or the author's server.
- The app was not changed: it cannot be built or tested from this branch.
- gzip was left off for everything the app's own requests fetch (not testable
  here).
- A second, independent review of the change was started and ran out of usage
  before it reported: the change was re-read by its author only.

## 2. Why so many requests; batch them? (2026-12-18)

**Asked:** "Why so many requests? Wouldn't it be better to batch them?"

**Done:** answered, and measured with simulated phones; nothing in the code
changed for it.

- Why: a notice only says "changed", so each phone fetches again: three
  requests for every notice (its tab, `/api/hello`, `/api/prompts`), none
  dropped when the next notice comes. Every POST that succeeds is a notice,
  the DM's builder posting its state on each click included.
- One combined request instead of three would save little: two of the three
  cost about 2 ms each. It needs a new route and a new APK.
- Merging the changes is what bounds the lag. Tried on a copy of the server,
  not committed: a phone told at most once every 0.5 s. With 8 phones and
  twenty changes in five seconds: 264 requests instead of 480, at most one
  round waiting on a phone instead of 15 requests, the phones up to date 0.6 s
  after the last change instead of 1.2 s. With 6 phones it changes little
  (0.6 s against 0.4 s). A single change is told as fast as now.

**Left open:** whether to space the notices on the server (no new APK), merge
in the app (needs an APK this branch cannot build), or neither: asked of the
author.

## 3. Space notices 0.5 s (2026-12-18)

**Asked:** "Space notices 0.5 s", in answer to "Space the phones' change
notices 0.5 s apart on the server (no new APK)?"

**Decisions:** the author's: half a second, on the server, for the app. Mine:
the DM's page is still told every time (not asked); a change after a quiet
moment is told as fast as before; the wait is cut short when the server stops.

**Done:** `ChangeFeed::APP_NOTICE_GAP`, used by `GET /api/events`
([live_updates.md](../live_updates.md),
[server_performance.md](../server_performance.md) → What a change costs,
[troubleshooting_issues.md](../troubleshooting_issues.md) → 9). Measured with
simulated phones, twenty changes in five seconds: 8 phones 264 requests instead
of 480 and up to date 0.6 s after the last change instead of 1.2 s; 6 phones
198 instead of 342, 0.5 s (0.4 s before).

**Also done, not asked for:** measuring the above showed every live notice
leaving the server 0.2 s late (the web server corks a connection while it
writes a response; an event stream is one long response). Its connection is now
uncorked (`ChangeFeed.send_at_once`): a phone and the DM's page hear of a
change after 0.15 s instead of 0.36 s. Done under instruction 1 (minimize the
lag), in its own commit (v0.101 l) so it can be taken out alone.

**Not done:** nothing tested on a phone or the author's server.

## 4. Keep notice fix (2026-12-18)

**Asked:** "Keep notice fix", in answer to "Keep the extra fix that sends each
notice 0.2 s sooner (not something you asked for)?"

**Decisions:** the author's: the uncorked event stream of entry 3 (v0.101 l,
commit `3bdedf3`) stays.

**Done:** nothing in the code; this entry.
