# Thread log

- **Branch:** `claude/hopeful-gauss-q09eqb`
- **Session:** `session_013XLu2ZHmSBRHpoHgfMLgH8`

## 1. Migrate nice-tesla, share the tablet's combat and downtime screens, start phasing out the website, review spells, feats and abilities (2026-12-17)

**Asked:** pull `claude/nice-tesla-ln9n7a`, review its changes and migrate
them; consolidate code so the same logic is not repeated; make the tablet's
combat interface use what downtime got (pictures for the spells), the two
sharing as much GUI code as is practical, with no skill buttons in combat;
start phasing out the website (no player access, no browser the DM must keep
open); and look over the spell, feat and ability changes for sense and
consistency.

**Done:**

- *Migrate.* This branch was at `main`; `claude/nice-tesla-ln9n7a` (833 commits
  ahead, none behind) came in as a fast-forward. `device-logs/` emptied, as for
  any new branch.
- *One action panel.* `InitiativeScreen#actionPanel` now draws combat and out
  of combat: Spells as Spell-group tiles with their icons (the Tier rows are
  gone), Actions (in combat by group: Melee, Ranged, Move, Special, End Turn),
  and Consumables as tiles. In combat a Potion or Scroll is a tile that opens
  its Use card; the server sends its `icon` and `quantity` on the option. A
  spell's card says its Mana (the Tier row used to). Docs:
  `android_app.md` → *The action panel*.
- *Consolidation (app).* `Popup` (one pop-up shell, confirm, pick-one, quantity
  and number field for every screen), `Ui.grid`, `Ui.bigButton`, `Ui.pill`,
  `Ui.chip`; `InitiativeScreen#send` in place of some thirty copies of the
  busy/afterChange wrapper. About 240 lines fewer in `InitiativeScreen`.
- *Consolidation (server).* `api_spell_group` (a Spell group's name and text,
  for the turn options and the Spell families), `player_status_page`,
  `remote_addr`.
- *Website, step 1.* A player's device reaches `/api/…`, the two website routes
  the app still posts to, and the Status page (to download the app); every
  other page is refused (403, showing Status) and every other change is refused
  (`PLAYER_PATHS` in `lib/routes/devices.rb`; `menu_layout.md` → *Players*).
  The specs of the pages' player view were dropped, or moved to the DM's View
  As Player where the view is still reachable (Compendium).
- *A hole found on the way.* A phone sending `X-Forwarded-For: 127.0.0.1` was
  taken for the server's own machine, so for the DM: `dm_host?` read
  `request.ip`. It reads the connection's address now; spec added.
- *Review.* `docs/review/spell_feat_ability_review.md`: 34 findings. Three were
  plain errors and are fixed: Harm's save negated instead of halving
  (`success: half`); True and Perfect Disguise kept the resonance subschool as
  transmutation spells; a Bard could not take Spell Focus (illusion). Olga's
  Prodigy and Stumpy's Armor Training are legal and recorded correctly.

**Checked:** `bundle exec rspec`: 2686 examples, 0 failures. The app's Kotlin
was type-checked here against a stand-in Android library; the build automation
is the real compile. Nothing was run on a device.

**Open:**

- The DM still needs the Encounter page open for anything that rolls. What is
  left is listed in `open_items.md` → *Phasing out the website*; the order is
  the author's to choose (asked).
- The review's other 31 findings need a rule decided or text written.
- The pages' player variants and View As Player are still in the code.
