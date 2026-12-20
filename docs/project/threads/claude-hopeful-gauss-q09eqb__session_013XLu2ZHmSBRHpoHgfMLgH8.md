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

## 2 — 2026-12-17 — Action Builder on the server; View As Player removed

**Asked** (answers to the two questions entry 1 ended on): *1. Moving action
builder to server. 2. Yes* — the Action Builder moves to the server before the
tablet gets the DM-only screens, and View As Player goes with the pages' player
variants.

**Done:**

- *The builder on the server.* An action approved on the DM tablet (a player's
  request, or what the tablet asks for a creature it plays) runs with no
  Encounter page open. `lib/server_builder.rb` is the page's builder as a
  model (steps, options' effects on the Rolls, TNs, Luck);
  `lib/routes/server_flows.rb` steps it, asks each step and Roll on the phones
  and the tablet through the existing `ActionFlow#sync!`, and after the last
  Roll previews and commits. Attack, Spell, Item, Special and Break Free; Rend;
  hand-named areas; Luck; damage card and editable numbers.
- *One resolver per action, not two.* The bodies of `POST /encounter/resolve_attack`,
  `resolve_cast`, `use_special` and `break_free`, and of `GET /encounter/cast_area_rolls`,
  are helpers now (`resolve_attack_request`…), called by the routes and by the
  server's builder.
- *Decided without asking:* approved on the tablet → the server runs it;
  approved or started on the DM's page → that page's builder, as before. No app
  change: the tablet already draws what the server sends.
- *View As Player removed*, with the pages' player variants (`POST /view-as`,
  `viewing_as_player?`, `dm_view?`, the viewer branches of the views, the web
  Claim on the Loot Pile). What the app reads through `/api` is unchanged. The
  sentence about the toggle is out of `CLAUDE.md`.
- Docs: `action_flow.md` → *On the server*, `device_assignment.md` → *The DM
  tablet*, `menu_layout.md` → *Players*, `open_items.md`.

**Checked:** `bundle exec rspec`: 2704 examples, 0 failures. New:
`spec/server_builder_spec.rb`, `spec/server_flows_spec.rb` (attack, dodge,
Spell with and without a Roll, area, Break Free, Luck, a refusal, the page left
out). Every action the example Characters and the Wolf can ask for was also
played through the tablet's routes once. Nothing was run on a device.

**Open** (`open_items.md` → Engine):

- Not built for server-run actions: Kesser's Gambit; a Zone on the Map for an
  area Spell; changing a pick (cancel and ask again).
- The page's builder is still there for actions approved on the page, so a
  step's rules live in two places until it goes.
- Found while removing the player variants, not fixed: the app's inventory
  routes (`POST /inventory/equip|unequip|discard|claim|claim_equip`) do not
  check that the Creature is the device's own Character.
- The DM-only screens with no tablet version, and the review's other 31
  findings, as before.

## 3 — 2026-12-17 — Merge `claude/nice-tesla-ln9n7a` again

**Asked:** pull `claude/nice-tesla-ln9n7a` again, get its recent commits and
merge them as before.

**Done:** merged its commits since `0e76ed8c` (through `08285dc8`, v0.292):
the `once` Feat field (Familiar), free attacks per turn, the Spiritual
Weapon's strike listed as a channel, the Scene form's monsters by category,
Spot Check, the Dream scenes, Skills A–Z, the Cleric and Bard archetypes with
Choose Archetype.

- *Conflicts.* `spec/level_up_stub_spec.rb`: its changes were to the web
  player-view examples this branch removed; they stay removed.
  `android_app.md`: this branch's action panel text kept. The APKs both
  branches numbered v0.284–v0.286 stay this branch's; build logs too.
- *Fitted to the action panel.* Its strike change put the strike in a "Spell"
  group this branch's panel does not have, which would have hidden it. The
  strike now carries its Spell's group (`api_spell_tile_fields`, shared with the
  cast options) and shows on that Spell's tile as *\<Spell\> (channel)*.
- *Server-run builder.* The Cast builder's new strike entries open another
  builder on the page; `ServerBuilder` leaves them out of its steps.
- *Consolidated.* The Spot Check button labels were written twice
  (`MainActivity`, `SheetScreen`): one `SPOT_CHECK_LABELS` now.

**Checked:** `bundle exec rspec`: 2732 examples, 0 failures. Kotlin
type-checked here; nothing run on a device.

**Open:** nothing new.

## 4 — 2026-12-17 — Fix the inventory routes; merge `PRODUCTION`

**Asked:** fix the inventory routes (the open item from entry 2); pull and
merge `PRODUCTION`.

**Done:**

- *Inventory routes.* `POST /inventory/equip|unequip|discard|claim|claim_equip`
  now answer 403 unless the request is the DM's or the Creature is one the
  device plays: its assigned Character, or for a Shared tablet any Player
  Character no device is assigned to (`plays_creature?` in
  `lib/routes/inventory.rb`). Specs in `spec/inventory_ownership_spec.rb`; the
  open item is removed from `open_items.md`.
- *`PRODUCTION`* (through `089365d3`). This branch already held all of it in a
  later form: its `data/` came in on 2026-12-09 (`483fe2c5`) and has been edited
  since, and its code is this branch's as of August. Every conflict is resolved
  to this branch's side. The merge brings one file,
  `public/uploads/dde995868fd4b4c5.jpeg`, which the Chronicle refers to.
  `spec/store_recipient_and_sell_delete_spec.rb`, removed here in v0.111, stays
  removed. `config/release_channel` stays `development`.

**Checked:** `bundle exec rspec`: 2738 examples, 0 failures. Nothing run on a
device.

**Open:** nothing new.
