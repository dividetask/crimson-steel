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

**Done:** answered, and measured with simulated phones. Three requests per
phone for every change, none dropped when the next notice comes; two of the
three cost about 2 ms, so one combined request would save little. Merging the
changes (one round of requests for a run of changes) is what bounds the lag:
with 8 phones and twenty changes in five seconds the phones were 1.2 s behind
after the last one, 0.5 s when they merged.

**Left open:** whether to merge on the server (no new APK), in the app, or
both: asked of the author.
