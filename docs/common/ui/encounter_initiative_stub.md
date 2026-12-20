# Encounter Initiative Stub

A widget that shows the Combatants in the active Combat in initiative order, with the Acting Combatant highlighted. The Game Master uses it to track whose turn it is, see at-a-glance HP and Combat Pool, and spot Combatants who need intervention. On the Encounter page it sits directly beneath the Timekeeping Stub.

See `ui_conventions.md` for shared rules.

## Layout

A table titled **Combat Tracker** with one row per Combatant in the active Combat. The row order is by Initiative String, descending — ties broken by Combat ID, as in Combat's *Advance Turn*.

Columns, left to right:

1. **Turn control** — a single-cell button.
   - The Acting Combatant row shows a `▶` indicator (read-only; advancing the turn happens via the page-level Advance Turn control).
   - Every other row shows a `Set` button. Clicking it makes that Combatant the Acting Combatant (i.e. sets `acting_combatant_id` directly). This is the GM override for out-of-band turn changes. The turn it hands over waits to be started, like any other (`encounter_design.md` → *Start Turn*): its Combat Pool is not refilled by `Set`. Stepping back to a Combatant that has already acted in this Time Tick asks for no Start Turn: its turn goes on as it was left.
2. **Initiative** — the Combatant's Initiative String. The acting row's value is bolded and tinted to make the current turn obvious.
3. **Name** — the Combatant's display name. Looked up via `creature_lookup(creature_id)`; falls back to any stored `name` override, then to the Creature ID as a last resort. The name is bold and in the Creature's Tier Color (per `ui_conventions.md`), with the Tier as its tooltip, so each Combatant's Tier shows at a glance; a Combatant with no Creature keeps the plain color.
4. **HP** — a horizontal HP bar plus a numeric breakdown line.
   - The bar has up to four colored segments rendered left-to-right: **green** (current HP), **light red** (Minor damage), **red** (Moderate damage), **dark red** (Major damage). Widths are proportional to the Creature's Max HP.
   - The numeric line reads `<current>/<max>` and, when non-zero, appends `<n> Mod` for Moderate damage and `<n> Maj` for Major damage. Minor damage is folded into the bar only — no numeric annotation — because it heals out fastest.
5. **Mana** — `<remaining>/<max>` plus a thin horizontal bar. Max is the Creature's Max Mana from the Creatures domain; remaining is `max − mana_spent` from Conditions.
6. **Combat Pool** — `<remaining>/<max>`. Max is computed on demand via Combat's *Get Combat Pool*; remaining is the stored `combat_pool_remaining`.
7. **Magic Toxicity** — the Creature's `magic_toxicity` counter from Conditions, displayed with a color ramp (green at zero, ramping toward red as the value approaches and exceeds the Toxicity Threshold). The threshold itself is computed via the Conditions formula using the Creature's Charisma and Tier.
8. **Conditions** — colored badges, one per active effect or counter, in a horizontal row.
   - **Shock**: `<n> Shock` — blue badge.
   - **Pain / Acid**: `<n> Pain` — solid red badge (the project's term for Acid Counter on the tracker; the underlying counter is Conditions' `acid_counter`).
   - **Bleed**: `Bleed: <potency>` — pink badge. (Bleeding is an Active Affliction; the badge reads the Affliction's Potency.)
   - **Poison**: `Poison: <potency>` — green badge. (Affliction badge — any catalog entry tagged as poison.)
   - **Major**: `Major: <n>` — dark red badge. (Appears when major HP damage is non-zero; mirrors the bar's dark-red segment textually for quick scanning.)
   - **Condition** (a named Active Effect): its name — `Stunned`, `Prone` — in an orange badge. Burning shows its N (`Burning 3`), and a Condition timed in turns shows the turns it has left (`Stunned (2 turns)`). The list is Conditions' *Active Conditions*.
   - **Casting**: `Casting <Spell>` — one per Long Cast the Combatant is in the middle of (`encounter_design.md` → *Long Cast*). They stand for the `casting` Condition the cast lays, which has no badge of its own beside them. A `casting` laid by hand is a Condition badge like any other (`Casting (3 turns)`).
   - **Unconscious**: `Unconscious: Charisma 0` — orange, one per attribute at zero that leaves the Creature unconscious (`conditions_design.md` → *Attributes at zero*). It has no `×`: it lifts as the attribute mends.
   - Other Active Effects from Conditions may render as additional badges; color choice is documented per badge type in the project's CSS rather than hard-coded here.
   - Each Condition, Shock, Pain, Affliction and Major badge carries a small `×` dismiss affordance (DM-only). A Condition's `×` removes it (Encounter's *Remove Condition*); a counter's `×` empties that counter (Encounter's *Clear Counter*) — Major heals all the Major damage. A Casting badge's `×` stops that cast (*Clear Counter* with `casting`); the `×` of a `casting` Condition stops every cast of the Combatant.
   - **Add a Condition (DM-only).** After the badges, a small `+` opens a one-line form: the Condition (every Effect Name in the catalog), the turns it lasts (blank: until removed) and, while Burning is the Condition picked, its N. Submitting it calls Encounter's *Add Condition*.
9. **Ability Damage** — a flat row of small chips, one per `(attribute, severity)` entry in the Creature's `ability_damage` map from Conditions. Each chip reads `<attr> <severity> <n>` (e.g. `Str Minor 2`). Chips for the same attribute across Severities render side by side. Empty when the Creature has no Ability Damage.

A row whose Combatant returns false from *Creature Can Act?* is rendered with a red row background — the GM may need to act on their behalf.

### Editing

For the GM, a double-click on a row's **Initiative**, **Mana**, **Combat Pool** or **Magic Toxicity** cell swaps it for an input with **Set** / **Cancel** (Enter and Esc do the same). Initiative takes a Dice Result String (`POST /encounter/set_initiative`). The other three take a whole number (`POST /encounter/set_resource`, `field` = `mana`, `pool` or `toxicity`):

- **Mana** and **Combat Pool** — what is left; held between 0 and the maximum.
- **Magic Toxicity** — the counter itself; never below 0. It is set as written: nothing that crossing the Toxicity Threshold does is applied. The one exception is a value high enough to kill: the Creature is then dead of it, as it would be of any toxicity that high.

`POST /encounter/set_resource` also takes the fields that have no cell on this page: `minor`, `moderate` and `major` (that Severity's damage — Conditions' *Set Hit Point Damage*), `main_actions` (Encounter's *Set Main Actions Remaining*: the Acting Combatant only, once its turn has been started) and `bleeding` (the Potency — Conditions' *Set Affliction Potency*; a Creature that was not bleeding bleeds at its own Tier). A project may offer all of them in one form ([device_assignment.md](../../project/device_assignment.md) → *DM tools*).

Whatever is set this way lands as written. The one thing it does by itself: a Creature it leaves unable to act loses its channels and casts (Encounter's *End Channels And Casts Of Those Who Cannot Act*).

Not offered to players or on the static demo.

### Killed combatants

A second table titled **Killed Combatants** renders directly beneath the main tracker. It lists every Combatant whose Creature is Dead (per Conditions' *Dead?*), with two columns: **Name** and **Cause** (a short string summarizing how the Combatant died — typically the last damage entry from the Combatant's log, supplied by the parent). The killed-combatants table is hidden when the parent passes `show_killed = false`.

## Below the table — page-level controls

The page that hosts this stub places these controls below the table (they are page chrome, not part of the stub):

- **Next Turn** — POSTs to `/encounter/advance_turn` (Combat's *Advance Turn*). Shown to the GM during Combat once the Acting Combatant's turn has been started (before that the turn-action panel offers Start Turn and Automate Turn, and the route does nothing), rendered at the bottom of the Combat Tracker, directly above the turn-action panel. Advances to the next Combatant in turn order, rolling the Round over when the last (bottom-row) Combatant ends their turn.
- **◀ Back to <name>'s turn** — POSTs to `/encounter/back_turn` (Combat's *Back A Turn*). Shown to the GM during Combat, under Next Turn, while there is a turn to give back; `<name>` is the Combatant the turn goes back to. One press: Next Turn returns from it, so nothing is asked first.
- **Start Combat** — opens a pop-up listing every Combatant, each with a place in the turn order (*Roll*, the default, or 1st … Nth: the fudge, [encounter_design.md](../encounter/encounter_design.md) → *Fudged Initiative*). Its **Start Combat** POSTs them to `/encounter/start_combat` (`place_<combat id>`). Shown only when Combat is not active.
- **Roll All** — POSTs to `/encounter/roll_all_initiative`: shows every Initiative still held back and hands the first turn over (*Rolling Initiative*). Shown while the players' tablets are still rolling.
- **End Combat** — POSTs to `/encounter/end_combat`. Shown only when Combat is active.
- **DM Luck Points** — a read-only display of the GM's current Luck Points pool (read from Combat State's `dm_luck_points`). Shown only to the GM. Spent via the Luck stage of the turn action panel; this control surfaces only the running total.

The turn-action panel (see `turn_action_stub.md`) renders directly below the Combat Tracker when a turn is active.

## PC roster panel

A second small panel beneath the tracker — visible only to the GM — lists every Player Character on the roster (every Creature whose `tags` include `player_character`) with a checkbox per PC. The checkbox state is the inverse of `excluded_pcs` membership: checked = "in combat", unchecked = "sitting out".

Toggling a checkbox POSTs the new exclusion set to `/encounter/set_pc_exclusions`, which calls Combat's *Set PC Exclusions*. When unchecking a PC who is currently a Combatant, the entry point also removes them from the roster; when checking a previously-excluded PC, the consuming page's render-time reconciliation re-adds them via *Add Combatant* on the next render.

The panel persists between fights — it shows the same set whether a Combat is active or not — because `excluded_pcs` itself survives *End Combat*.

## Parameters

Required:
- The Combat State — list of Combatants, `acting_combatant_id`, `time_tick`, `time_ticks_per_round`.

Optional:
- `creature_lookup` — defaults to the Creatures domain's *Look up Creature*.
- `conditions_lookup` — defaults to the Conditions domain. Used to populate the HP segments and the condition badges.

## Cannot-act highlight

A Combatant for whom *Creature Can Act?* returns false (Dead, Dying, or affected by a "cannot act" condition) is shown with a red row background. The row is still listed in initiative order. *Advance Turn* skips its turn, upkeep run, unless it owes an Affliction Save or its Condition allows it an action (`../encounter/encounter_design.md` → *A Creature that cannot act is skipped, not passed over*).

The stub queries *Creature Can Act?* for each Combatant when rendering. The result is presentation-only — the stub does not call *Advance Turn* or otherwise mutate Combat state.

## Partial-round skip highlight

Within a Round, higher-Tier Combatants act on more **Time Ticks** than lower-Tier ones (each Combatant's Time Tick Schedule lists the ticks it acts on). On any given tick — a partial round / "half turn" — only the Combatants scheduled for the **current** Time Tick act; the rest sit that tick out. Those sitting-out rows are **greyed** and marked **`(skip)`** next to the name, so the GM can see at a glance who is passed over this partial round versus who still acts.

This is distinct from the *Cannot-act highlight* above (Dead / Dying / a "cannot act" condition): a `(skip)` row is a healthy Combatant that simply is not scheduled for the current Time Tick. The flag is set only while Combat is active (Time Ticks seeded) and is presentation-only — a Combatant not scheduled for the current tick is exactly one absent from *Acting Combatants* for that tick.

## Placement and visibility

Embedded by `views/encounter.erb` directly below the Timekeeping Stub, in the Combat Phase. The page is the DM's, so the stub shows every column of every row.

### Player visibility of non-player vitals

A player reads the same rows in the consuming project's player surface (here the Android app's Initiative tab), redacted first. Only the party's own Player Characters show full vitals to players — every other Combatant's vitals (enemy **or** NPC) are the DM's to see. For a player, no non-Player-Character row carries its Tier, each has its **Mana** and **Conditions** blanked, and its cannot-act flag cleared so incapacitation is not leaked. Its **HP** stays as a rough health gauge, but the raw `current/max` numbers are withheld, and its **Magic Toxicity** is blanked outright — unless the viewer qualifies for the See Injury exception below. The **Combat Pool** stays visible to players. Player-Character rows are always sent in full, and the DM always sees every column.

The one exception is the cleric ability **See Injury** (`see_injury`). When the viewing device's assigned Character has that ability, non-PC rows also show their **HP numbers** and **Magic Toxicity** — but still not Mana or Conditions (identifying an affliction requires a Heal check, per the ability's description). Redaction is applied by `Encounter::Visibility.redact_rows` after the row hashes are built in `build_tracker_row`, keyed off each row's `is_pc` flag and the viewer's `see_injury` status.

## Embedded in a scene

When the Combat Tracker is embedded inside a scene page (rather than rendered on its own Combat page), the parent passes a flag that makes the table read-only — the `Set` buttons, badge dismiss affordances, and any inline-edit inputs are suppressed. The GM still uses the dedicated Combat page for actual management; the scene embed is informational.

In the embedded scene context the parent may also pass a name-masking flag. When set and the viewer role is `player`, non-`player_character` Combatant names render as `DM` in the Name column so the player cannot see hidden Combatants' identities. The GM viewer always sees the real names regardless of the flag.

## Acting Combatant indicator

The row whose `combat_id` matches `acting_combatant_id` is visually emphasized — yellow row background, `▶` instead of `Set` in the Turn Control column, and a bold Initiative String. When the Combat State has no active Combatant (e.g. before the first *Reroll Initiative*, or after *End Combat*), no row carries the indicator.

## First-pass implementation status

The full layout above is the target. The shipped `views/_initiative_stub.erb` renders the subset whose data is wired today and grows as the owning domains land:

- **Rendered now:** the **Combat Tracker** title; the **Name** column (resolved via `Creatures.lookup`, falling back to the Combatant's stored `name`, then `Creature #<id>`); the Acting Combatant row highlight; the DM-only **Start Combat** / **End Combat** control in the header; and the empty-roster message.
- **Placeholder now:** the **Initiative** column renders `—` until Encounter's *Reroll Initiative* entry point lands.
- **Conditions column:** the `×` posts to `POST /encounter/conditions/remove` — a Condition's with its `name` (Encounter's *Remove Condition*), a Shock, Pain, Affliction, Major or Casting badge's with its `kind` (*Clear Counter*) — and the `+` add form to `POST /encounter/conditions/add` (*Add Condition*). The `regenerating` badge has no `×` and is not on the add list: Combat lays it each turn from the Creature's own Ability. Concentration, Luck and ready-ammunition badges have no `×`. Neither control renders for players or on the static demo.
- **Deferred:** the **Killed Combatants** table, the **PC roster panel**, and **DM Luck Points**. Each ships when its owning domain (Conditions vitals, Creatures Combat Pool, Encounter combat-mode turn tracking) exposes the needed reads. (The page-level **Next Turn** control and the **Set**/**▶** turn controls now ship; the HP / Mana / Combat Pool / Toxicity / Conditions columns render when their reads are available.)

## Mutations and the roster

- The Combatant roster is owned by the Encounter domain. New Combatants are added through `creatures_roster_sidebar_stub.md`'s `+` button, the `Roll` button on a Random Encounter Table row, or the Active/Absent toggles for Players and NPCs. Every successful add immediately surfaces in the next render of this stub.
- The stub does not mutate the roster itself. Removing a Combatant happens from the Roster Sidebar, not from this widget (until the deferred Turn control lands).
