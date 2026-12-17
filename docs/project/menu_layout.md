# Menu Layout and Pages

Defines the website's top navigation menu and the set of pages it links to. The DM/player split is the identification rule described in `CLAUDE.md` (a loopback request or a DM device = DM, anything else = player).

## Players

The website is the DM's (author, 2026-12-17): players play in the Android app ([android_app.md](android_app.md)), and the website is being phased out. A player's device — any request that is not the DM's — reaches only:

- the app's routes, `/api/…` (the APK download `/api/app/apk` among them);
- the two website routes the app still posts to: `POST /inventory/equip|unequip|discard|claim|claim_equip` and `POST /dm/roll`;
- **Status** (`/status`): which Character the device is, its device id and **Download the app**, with no menu. This is how a new phone gets the app ([app_updates.md](app_updates.md)). `/` sends a player there.

Every other page answers 403 with that same Status page, and every other change is refused (403) — one rule, in the `before` filter of `lib/routes/devices.rb` (`PLAYER_PATHS`), ahead of every route's own check.

The address a request is judged by is the connection's own (`REMOTE_ADDR`), never a forwarded one: a phone that sends `X-Forwarded-For: 127.0.0.1` is still a player (`remote_addr` in `lib/helpers.rb`).

Where this document says a page or a control is for players, read: for the DM while viewing as a player. **View As Player** still shows the pages' player variants; they are no longer what a player sees, and go when the pages do.

## Menu bar

The menu bar sits at the top of every page. It matches the page content's width (centered, with the same maximum width as `.page`) and has a solid black background. Its contents lay out in a single horizontal row.

The bar has two regions:

1. **Menu items** (left) — the links listed in the next section, in the listed order.
2. **Right-aligned group** — pushed to the far right of the bar, in this order:
   - **Encounter Phase selector** (DM only) — a dropdown, immediately to the left of the View-As toggle, that sets the Encounter Phase: `Combat`, `Looting`, `Traveling`, `Social Encounter`, or `Downtime`. It is a pure view selector — it only changes which stubs the Encounter page shows (see the Encounter page entry below) and does **not** start or stop Combat mechanics. Changing it takes effect immediately. The Phase persists with the Encounter and defaults to `Downtime`. Players never see this dropdown. While the Phase is `Social Encounter`, a **Scene** dropdown follows it: *None* or an active Scene ([scenes.md](scenes.md)).
   - **View-As toggle** (DM only) — When the DM is currently viewing the site as a DM, the button reads `View As Player`; pressing it switches the session to the player view and the button label flips to `View As DM`. Pressing it again returns to the DM view. Players never see this button.
   - **Server address** (DM only) — the server's IP address (and port, if non-default), shown as plain text at the far-right edge of the bar, immediately to the right of the View-As toggle. Players never see the server address, and it is hidden while the DM is viewing as a player.

When a DM is viewing as a player, the menu obeys the player visibility rules for the duration of the override.

## Menu items

Listed in display order. Each item links to the page named in the next section.

| # | Label             | Destination URL    | Visible to |
|---|-------------------|--------------------|------------|
| 1 | Home              | `/`                | DM + Player |
| 2 | Sheets            | `/character-sheets`| DM + Player |
| 3 | Encounter         | `/encounter`       | DM + Player |
| 4 | Store             | `/store`           | DM + Player |
| 5 | Notes             | `/notes`           | DM + Player |
| 6 | Compendium        | `/compendium`      | DM + Player |
| 7 | DM                | `/dm`              | DM only    |
| 8 | Pending Issues    | `/pending-issues`  | DM only, development only ([pending_issues.md](pending_issues.md)) |
| 9 | Status            | `/status`          | Everyone (players see their own page) |

A player's own browser is shown no menu items (*Players*, above).

`Home` always points at the website root (`/`). The root is not a page in its own right — it immediately redirects to `/character-sheets`, which is the default landing page. Clicking `Home` therefore lands the viewer on Character Sheets.

## Pages

Each page is listed with a short description and its access rule. Detailed page content is defined elsewhere; this section only fixes which viewers may reach each page.

| Page              | URL                | Description                                                                 | Access     |
|-------------------|--------------------|-----------------------------------------------------------------------------|------------|
| Character Sheets  | `/character-sheets`| Per-character sheets for the party. The default landing page. The DM's roster sidebar carries a **New Character** button linking to the Character Creation Stub (`/character-creation`, see `docs/common/ui/character_creation_stub.md`). Below the sheet the DM also gets the Level Up Stub (`docs/common/ui/creatures_level_up_stub.md`) — as does a player whose character has a level to take ([level_up.md](level_up.md)) — the Feats section ([feats.md](feats.md)), as does a player whose character has a Feat to choose, and, for a Prepared Caster, the Spell Study Stub (`docs/common/ui/creatures_spell_study_stub.md`). | DM + Player |
| Encounter         | `/encounter`       | What is happening right now. Which stubs are shown is driven by the DM's Encounter Phase selector (see the menu bar above): **Combat** hides the Advance Time control and shows the Combat Tracker (initiative) + Atlas map (both to players too), and — when Combat is active — the Acting Combatant's Character Sheet beneath the map and above the notes (the DM sees it for whoever is acting, enemies and NPCs included; players see it only when the Acting Combatant is a Player Character), with the scene notes shown to the DM only; **Looting** shows only the loot stubs (the DM also sees the notes underneath); **Traveling / Social Encounter / Downtime** show only the notes plus the DM's Advance Time control. | DM + Player |
| Store             | `/store`           | Provision Creatures with gear — the Equipment Provision Stub (Weapons, Armor, Alchemy, Magical Items, Magical Weapons, Magical Armor), with the shared Party gold shown top-right. A recipient that is a Player Character is charged (its own wealth first, then the Party); non-PCs are provisioned free. Enemies are hidden from players. Natural attacks are not gear and never appear. | DM + Player |
| Notes             | `/notes`           | Shared and per-character game notes.                                        | DM + Player |
| Compendium        | `/compendium`      | Reference material drawn from the rules documents: the Glossary, the Spell and Class lists, and the chapters of the player's manual. The DM also sees the full Common Rules pages and the website-design pages. | DM + Player |
| DM                | `/dm`              | The DM's out-of-combat operations surface. Sections: (1) **Time & Scene Round** — the timekeeping stub, a Scene Round counter ("Round like Combat" — each Next Round also ticks the Chronicle clock forward one Round), and the Advance Time / Set date-time / Rest-for-the-night controls (reusing the `/chronicle` endpoints). Whichever of them moves the clock — or anything else that does — ends the timed Effects, Zones and held Spells it passes (`conditions_design.md` → *Pass Time*): the server compares the clock before and after every request that changes the game. (2) **Party** — the Downtime PC Card (`conditions_downtime_pc_card_stub.md`) for every Player Character, the same compact status cards shown atop the Encounter page during downtime. (3) **Out-of-combat actions** — pick a Player Character and run the Combat Turn Action panel for them with Attack / Move / End Turn hidden, so they can drink a Potion, use an Item, cast a utility Spell, or make an opposed **Skill** check outside of Combat; the panel is fetched over JS (`GET /dm/actor_panel`, no page reload) and reuses `/encounter/item_builder` + `/encounter/resolve_cast` and the Check Resolution Stub (`GET /dm/skill_check`). A Player Character in the middle of a Long Cast is named above the panel with how long it takes and when it is over (*Thora Stoneveil Casting Faint Hearsay: 17 minutes (3d10: 4 + 6 + 7), until 10:17*) and a **Stop casting** button; their panel offers nothing else until the cast is finished or stopped (`encounter_design.md` → *Long Cast*). Once the clock has passed that time the line reads *Thora Stoneveil Faint Hearsay: ready to finish* and gains a **Finish** button, which opens their panel's Cast pane on that Spell. What a Spell drew on its Roll Tables (Hearsay's spirits) is listed there too, a numbered line per draw, until **Clear** is pressed (`turn_action_stub.md` → *Spell draws*). (4) **Quick Monster** — a link to the stub-enemy builder (`/monster-creation`). (5) **Roll Log** — every player Skill Roll, newest first, with the Character, Skill, **Ranks**, TN, the actual (coloured) dice, and result. When a player rolls a Skill (from the Character Sheet's Skill list), the compact roll shows the dice once, then POSTs the roll here (`POST /dm/roll`) so a player cannot silently re-roll for a better result — every attempt is recorded. Clicking a roll's **TN** cell opens a popup showing the TN math: the Base Target Number, each Bonus/Penalty as its effect on the TN (a Bonus lowers it, a Penalty raises it), and the resulting TN. The DM refreshes the page to see new rolls, and can clear the log. | DM only |
| Quick Monster     | `/monster-creation`| The DM's fast stub-enemy builder, reached from the DM Page. Stands up an enemy Creature mid-session (name, race, optional class + level, six attributes, optional Tier + hide-tier, trained skills, token) so an unlisted monster can be added to Combat without hand-authoring a data file. The monster's abilities come from the chosen race + class/level; it is saved to the enemy roster tagged `enemy_template` + `category:custom`. | DM only |
| Status            | `/status`          | DM operations surface — the default landing pane hosts the Hotspot switch (see [hotspot.md](hotspot.md)) and the live Device Assignment tool for tracking devices and assigning player Characters to them (see [device_assignment.md](device_assignment.md)); the sub-views host the inspection stubs (Dice/Check Resolution, Conditions, Creatures, Encounter, Timekeeping, Chronicle, Equipment) fed with dummy data. A player sees only their own page: which Character the device is assigned to, the device id, and a download button for the Android app (the newest APK on the server — see [app_updates.md](app_updates.md)). | Everyone (player view limited) |

A player who attempts to navigate to a DM-only URL is treated as if the page did not exist for them; the application is free to redirect them to the default landing page or render a not-available response. A DM viewing as a player is, for access purposes, a player.

## Compendium page layout

The Compendium page has its own internal left-hand navigation that switches the right-hand content pane. The left nav sits flush against the left edge of the page content (below the global top menu bar) and lists:

1. **The chapters of the player's manual**, in `@chapter` order, each labelled with its number — currently **Magical Tier** (1), introducing magic density and the Tier scale (0–6), magic toxicity, and the six attributes; **Dice Resolution** (2); **Check Resolution** (3); **Conditions** (4); **Combat Maneuvers** (5); **Feats** (6); **Characters** (7); **Skills** (8); **Equipment** (9); **Combat** (10); **Magic and Abilities** (11); **Time and the Calendar** (12); **The Map** (13); and **The Chronicle** (14). The chapter list, with what each one covers and what the book still lacks, is kept in [`../rulebook_index.md`](../rulebook_index.md).
2. **Spells** — the Spell List (see `docs/common/ui/abilities_spell_list_stub.md`): a filterable table of every Spell, expanded into its individual Variants — a Tier-axis Spell shows one row per Tier (Heal → Heal Petty Wounds, Heal Lesser Wounds, …), an aspect-axis Spell one row per aspect (Elemental Dart → Fire / Acid / Electricity / Cold Dart). Rows are **sorted by Tier** (lowest first) with no Tier column. Filters: School / Tier / Skill. Casting Skills exclude the Universal Spell Casting Skills (Evocation). Clicking a spell name opens its description (`abilities_spell_detail_stub.md`); clicking its **School** opens the School's description (from `abilities_config.yaml` → Spell Schools) — both in the shared modal.
3. **Classes** — the Class List (see `docs/common/ui/class_list_stub.md`): a card per **base** playable Class (every Class in `creatures_advancement.yaml` not flagged `npc_class: true` and not an archetype — so Ranger and Arcane Trickster are excluded), each showing a short summary. Clicking a card opens the Class's page in the shared modal, laid out like the Classes design document — Proficiencies (Armor / Weapons / Saving Throws), the Skills count, Aligned Skills and All Skills, a level progression table (Mana; the Aligned / Unaligned / Opposed proficiency-rate ranks; per-Tier Spells Known for a Class with an authored spell progression such as the Bard; and the Special Abilities per level, all derived live from the advancement config), and the Class Features with their descriptions. The one-line summary shows only on the list, never on the page.
4. **Glossary** — always the last entry. Visiting `/compendium` with no sub-view opens the first chapter. The right pane renders the union of every `*_glossary.md` under `docs/common/`, discovered by directory scan with `common_glossary.md` first. Each source becomes its own group; within a group, `##` headings become subsections and each `**Term**: definition` paragraph becomes a definition-list entry. The Glossary needs no chapter number.

Numbered and unnumbered entries never interleave: the chapters run as an unbroken numbered block, anything without a chapter number sits below the highest-numbered chapter, and the Glossary is always last.

A chapter is the player-facing half of a concept's design document under `docs/common/<concept>/<concept>_design.md`, selected by its `@player` markers and ordered by its `@chapter` directive. Adding a chapter needs no code change — see [compendium.md](compendium.md) and `docs/common/file_conventions.md`. Each chapter also carries the concept's configuration table, showing the live values from `<concept>_config.yaml`. If two concepts claim the same chapter number, both are flagged in red rather than silently ordered.

Below the player entries the **DM sees two extra nav groups**:

- **Common Rules (DM)** — one entry per concept folder under `docs/common/`, discovered by directory scan, followed by a **Coverage** overview. The group mirrors the player list above it: numbered chapters first, each labelled with its number and chapter title, then the concepts that are not in the player's manual, then Coverage last — the position the Glossary holds in the player list. Each concept page shows the whole design document (player passages visually marked), its configuration table, and its canonical tests. Coverage lists every concept against the four files it should carry so a half-finished concept is visible at a glance.
- **Website Design (DM)** — reference pages sourced from `docs/website_design/` and registered in `lib/design_docs.rb` (currently `Combat`, `Action Builder`, `Combat — Interfaces`, and `Combat — Test Data`), documenting how a stub is implemented, what it relies on, and its dummy data.

Players never see either group, and a player who requests one of their `?view=` keys is bounced to the Glossary (the "page did not exist" rule). See [compendium.md](compendium.md) for the view keys and the rendering rules.

The layout follows the same convention as the Status page (highlighted active entry, sub-views addressed by an implementation-chosen mechanism, global URL stays under `/compendium`). The Mermaid client-side renderer is loaded only on pages that contain a Mermaid block.

The Compendium's player entries are visible to both DMs and players; the `Common Rules (DM)` and `Website Design (DM)` groups are DM-only.

## Status page layout

The Status page has its own internal left-hand navigation that switches the right-hand content pane. The left nav sits flush against the left edge of the page content (below the global top menu bar) and lists the following entries, top to bottom (the live nav also carries Creatures and Encounter sub-views between Conditions and Timekeeping):

1. **Status** — the default landing pane for `/status`. Acts as the hub and hosts the live Device Assignment Stub (see [device_assignment.md](device_assignment.md)). Unlike the inspection sub-views, which run on Status sample data, this stub runs on live state: it lists every device the server has tracked (from the Device Registry, persisted in `data/devices.json`) and lets the DM assign a player Character to each device. Assigning a Character changes which sheet that device opens on by default on the Character Sheets page. The viewing device is badged "this device". Above it sits the **Hotspot** switch, with which the DM has the server host its own Wi-Fi network (see [hotspot.md](hotspot.md)).
2. **Dice Resolution** — the right pane renders the Roll Resolution Stub (see `docs/common/ui/dice_resolution_roll_stub.md`) for each example Roll, with each Roll inside its own demo Rolls wrapper.
3. **Check Resolution** — the right pane renders the Check Resolution Stub (see `docs/common/ui/check_resolution_stub.md`) with one shared Rolls wrapper containing multiple example Rolls (Supporting and Opposing sides separated by a divider), followed by three example Conditions Save Resolution Stubs (see `docs/common/ui/conditions_save_resolution_stub.md`) — each wrapping the Action Builder Stub (see `docs/common/ui/action_builder_stub.md`) over a sample Affliction save (Bleed vs Tier 3 with Bardic Inspiration, Poison vs Tier 1 with Bardic Inspiration, Bleed vs Tier 2 with no Reroll).
4. **Conditions** — the right pane renders the Conditions Downtime PC Card Stub (see `docs/common/ui/conditions_downtime_pc_card_stub.md`) for each example player Creature. The stub runs on example data; the panel emits no real state changes.
5. **Timekeeping** — the right pane renders the Timekeeping Stub (see `docs/common/ui/timekeeping_stub.md`) once per example Timestamp, stacked vertically. The examples vary the Time of Day across early morning, dawn, midday, dusk, midnight, and a Leap Day to show the sky's day/night transitions and the sun/moon's arc across the full width of the stub.
6. **Chronicle** — the right pane renders the Chronicle Entry Stub (see `docs/common/ui/chronicle_entry_stub.md`). Five example Entries are rendered twice: first under a **DM View** heading, then again under a **Player View** heading using a player viewer (Bryn, Creature id 1). The five Entries cover a shared Note with a long public description, a private GM Note with a long DM-only description, a shared Note with long content in both descriptions, a Creature Reference with an image, and a player-owned shared Note (whose owner can edit it under both views). Each example is labeled above the card so reviewers can compare what does and does not render for each viewer role.
7. **Equipment** — the right pane renders the Equipment Store Stub (see `docs/common/ui/equipment_store_stub.md`) on hand-curated sample stock. The selectors and Buy buttons are inert here (`purchasable: false`); the live, purchasable version of the same stub is the `/store` page.

The currently-selected nav entry is visually highlighted.

Navigation between the three sub-views happens within `/status` — the global menu's `Status` link returns the viewer to the default sub-view. The sub-views may be addressed by an implementation-chosen mechanism (query string, sub-path, fragment, etc.); the rule is that the global URL remains under `/status`.

Both stubs are supplied with dummy data for now; the stubs themselves are the deliverable. Real data wiring is out of scope for this page. The Rolls wrapper's Roll All button populates the dice in every embedded Roll. Its Confirm All button is intentionally a no-op at this layer — parent stubs that embed these are responsible for capturing the confirmed output.
