# Server Performance

Crimson Steel is one Ruby process serving the DM's browser and every phone at the table. Ruby runs one thread at a time, so everything a request works out is time every other request waits. This document records what the server does to keep that small, and the rules a change to the code has to follow so it stays that way.

Nothing here changes what a page or the app shows. Every value that is kept is either looked up by the values it was worked out from, or checked against the files it was read from: an edit to a template, script, image, rules file or Creature shows on the next request (a file edit within a second), without restarting the server.

## What a change costs

Every POST that succeeds is a change ([live_updates.md](live_updates.md)), the DM's builder posting its state on each click included. Each phone then sends three requests, one after another: the tab it shows (`/api/initiative` or `/api/sheet` most often), `/api/hello` and `/api/prompts`. The DM's page fetches its notice and its open builders. One change costs those requests once for every phone.

The app sends its three requests for every notice and drops none. When notices come faster than the answers, each phone's queue grows, and the server is still answering it after the changes have stopped: the phones show an old state, and a player's tap waits behind the queue. So the server tells the app at most once every half second (`ChangeFeed::APP_NOTICE_GAP`, [live_updates.md](live_updates.md)): however fast the changes come, a phone has at most one round of requests waiting. The app also gives a request 8 seconds (`readTimeout` in `android/…/net/Api.kt`); one that takes longer counts as a lost server and the tablet shows *Looking for the Crimson Steel server…* ([troubleshooting_issues.md](troubleshooting_issues.md) → 9).

The requests a change sets off are the ones to keep cheap. Measured on the development machine with a fight of 18 combatants and every phone on the Initiative tab:

| One change | 4 phones | 6 phones | 8 phones |
|---|------:|------:|------:|
| DM's Encounter page during it, before | 0.56 s | 0.73 s | 0.96 s |
| after | 0.09 s | 0.09 s | 0.10 s |
| Phones up to date, before | 0.59 s | 0.78 s | 1.02 s |
| after | 0.16 s | 0.22 s | 0.32 s |

| 20 changes in 5 seconds | 6 phones | 8 phones |
|---|------:|------:|
| Phones up to date after the last one, before | 6.7 s | 9.0 s |
| rules kept | 0.4 s | 1.2 s |
| and notices half a second apart, sent at once | 0.3 s | 0.4 s |
| Most requests waiting on one phone, before | 35 | 35 |
| rules kept | 5 | 15 |
| and notices half a second apart | 3 | 3 |
| Requests in all, rules kept | 342 | 480 |
| and notices half a second apart | 198 | 264 |

A listener hears of a change 0.15 s after it, where it was 0.36 s: the web server held every notice back 0.2 s ([live_updates.md](live_updates.md) → A notice leaves at once). The times for one change start when the phones have heard.

## One phone at a time

`ApiQueue` (`lib/api_queue.rb`) answers the app's reads (`GET /api/…`) one at a time, in the order they arrive. Answered side by side, every answer was as late as the last one, and the DM's page shared the processor with every phone. Answered in turn, each phone has its answer as soon as it is worked out and the DM's page shares the processor with one phone.

- Only reads wait: a POST, a page of the website and the live-update stream (`/api/events`) are never held.
- A read that has waited 2 seconds is answered anyway, so one read that hangs cannot stop the rest.

## Static files

Every file under `public/` (stylesheet, scripts, images, uploads, icons) is linked through a **versioned URL**:

```
/style.css         ->  /assets/<version>/style.css
/uploads/ab12.png  ->  /assets/<version>/uploads/ab12.png
```

`StaticAssets::Server` (`lib/static_assets.rb`) answers those with `Cache-Control: public, max-age=31536000, immutable`: a browser fetches each file once and does not ask about it again. A changed file has a new version, so a new URL. After the first visit the Encounter page is 7 requests instead of 64.

Rules:

- **Views use `asset_path`**: `<script type="module" src="<%= asset_path('/app.js') %>">`, `<img src="<%= asset_path(icon) %>">`. A path that is not a file under `public/` (an outside URL, `nil`, a missing file) comes back unchanged.
- **`asset_path` is for the website's display only.** What is stored in a data file, posted back, or sent to the app (`/api`) keeps its plain path.
- **Scripts, stylesheets and the map textures share one version** (the *bundle*): a digest of every `.js` and `.css` file, `public/images/terrain` and `public/images/zones`. `/assets/<version>/app.js` imports `./js/ui/x.js`, which the browser reads under the same prefix, so the whole module graph is versioned without rewriting an import. Module imports must stay relative.
- **A script that builds a bundle URL itself** puts the prefix from `<html data-asset-root="/assets/<version>">` before it (`public/js/ui/atlasMap.js`).
- **Every other file has its own version**, from its modification time and size.
- A versioned URL whose version is not the file's current one still gets the current file, with `no-cache`, so a browser never keeps a file under a version that is not its own.
- `/assets/` is taken: no route, and no folder under `public/`, may be named `assets`.

Plain paths (`/style.css`) still work and are answered `no-cache`. A static answer sets no session cookie.

## Compression

The website's HTML, CSS, JavaScript, JSON and SVG are gzipped for a browser on another device (a DM device, a player's Status page). Not for the server's own browser, where there is no network to save. Not for the app's own requests either (its `/api` answers, the files it downloads): they were not tested compressed, so they stay as they were.

## Templates

Compiled templates are kept between requests. `ViewReloader` (`lib/view_reloader.rb`) looks at `views/` once a second at most and has Sinatra compile again only when a file there was added, removed or edited.

## Rules files

The rules are YAML and Markdown files that change only when someone edits one.

- **Parsed once, read again when a file changes** (`FileMemo`, `lib/file_memo.rb`, which looks at the files once a second at most): `Conditions::Catalog.shared`, `Equipment::LootTables.shared`, and what `CommonDocs` reads from `docs/common/` (the concept list, config values, glossary entries, a chapter's player paragraphs, the rendered rules pages). `load` still builds a private copy.
- **Worked out once per catalog**, and again when the catalog is loaded again (Pending Issues → Load data, for the catalogs it reloads): a resolved Race (`Creatures::Races.look_up`), a resolved Item Type (`Equipment::Catalog#item_type`), the versions of a Spell series (`Creatures::SpellPoints.versions`), a Feat List and what a Feat Grant offers (`Feats.offered`, `Feats.grant_offered`).
- **The tokens of a formula** are kept by its text (`Creatures::Formula`).

What is kept is shared between requests. It is either frozen, so a change raises instead of spreading, or the caller gets a copy.

## Creature values

A Creature Accessor reads its record afresh on every call. No answer about one Creature is kept between requests, so there is nothing to clear when a sheet, an Inventory or a Condition changes. What it does not do is repeat work whose inputs are the same:

- **Granted Abilities** from the rules are kept by race, Tier and Class entries, not by Creature. A record that changes (a level gained, a domain chosen) is looked up by its new values. What a held Feat grants is added on each call.
- **Effective Attributes** read the Creature's equipped effects and ability modifiers once for all six attributes (`CreatureModifiers.attribute_bonuses`).
- **The Combat Pool bonus** resolves an ability's level only for an ability that changes the pool.
- **Feat Slots**: the Feats a Slot may take are checked against the open Slot looked up once for the list (`Feats.selectable`).

## Keeping it fast

- Link a new static file through `asset_path`; keep module imports relative.
- Do not read or parse a rules file on a request: use the shared catalog, or `FileMemo` for a new one.
- Keep a worked-out value only by the values it is worked out from, never by an id or by time. If its inputs cannot be listed exactly, do not keep it.
- Freeze what is shared, or hand out copies.
- A request a change sets off on every phone is paid once per phone: measure it before adding to it.
