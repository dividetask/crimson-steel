# Thread log

- **Branch:** `claude/temp-main`
- **Session:** `session_013XLu2aF7UGNVXcdcXqNE95`

## 1. Hidden creatures (2026-12-19)

**Asked:** implement the changes the thread
[TEMP-PRODUCTION__session_013XLu2azDYsrLEE9HErZAhd](TEMP-PRODUCTION__session_013XLu2azDYsrLEE9HErZAhd.md)
left open: hidden Scene creatures, public checks against them, and a saved
damage / spell-effect log. Its design answers (entry 2) were followed.

**Done:**
- A Scene row is **Shown** or **Hidden** (Notes form); a Hidden row joins the
  encounter hidden (Combatant `hidden`). Start Combat shows everyone.
- The players' tablets are told nothing of a hidden creature: left out of the
  turn order, targets, Give and the map; a request at it is refused; its
  actions are kept from players with no part in them (`ActionFlow#unseen?`,
  sticky); Burning-type damage to it is not shown.
- A public group check against it reads *Perception check* to the players,
  with no *against* line; the DM sees the creature's roll and the matches.
  Earlier checks and actions stay as they were when shown later.
- The DM sees *(hidden)* everywhere and toggles it: web Encounter page
  **Creatures** panel (Social Encounter) and the Combat Tracker before Start
  Combat (`POST /encounter/set_hidden`); DM tablet **Adjust a creature** →
  *Hidden from players (0 no, 1 yes)*, so no new APK was needed.
- Effects log: every saved change to a creature's Conditions goes to
  `device-logs/<date>-effects.log` with the request and game state
  ([effect_log.md](../effect_log.md)).
- Docs: [scenes.md](../scenes.md) → Hidden creatures, chronicle_design.md
  (`scene_creatures.hidden`), android_app.md, troubleshooting_issues.md.
  Specs: `spec/hidden_creatures_spec.rb`, `spec/effect_log_spec.rb`.

**Open:** the Fox (#397) in *Cottonball's Dream (Fey Glade)* (#121) is not yet
set Hidden in `data/` or the save points — thread
`claude-temp-main__session_013XLu2Ze1rGPePSsfxb7DzU` is waiting on this.

## 2. Hide the Fox; Fey Glade replay (2026-12-19)

**Build:** `Build v0.103.apk (from 6c98cff)` — entry 1 compiled.

**Asked:** hide the Fox and add a Fey Glade replay.

**Done:**
- The Fox (#397) row of *Cottonball's Dream (Fey Glade)* (#121) is Hidden in
  `data/` and in save points 001–003.
- `pending_issues/004-cottonballs-dream-fey-glade`: save point 001's data
  with that Scene picked through `/encounter/set_scene` (start-up migrations
  run first): Social Encounter, the Fox spawned as #2037, hidden. Loading it
  was checked: a player's `/api/initiative` has no Fox; the DM page shows it
  *(hidden)*.

**Open:** entry 5 of `claude-temp-main__session_013XLu2Ze1rGPePSsfxb7DzU`
(waiting on this) is now done here.
