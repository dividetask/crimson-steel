# Thread log

- **Branch:** `claude/temp-main`
- **Session:** `session_013XLu2YEsH9scDmbjL3mZoH`

## 1. Tablet design documents (2026-12-21)

**Asked:** a design folder for the tablet, as `docs/website_design/` is for the
website, from the notes of session `013XLu2ZvEAGYP411XQuFFQU`
([TEMP-PRODUCTION__session_013XLu2ZvEAGYP411XQuFFQU.md](TEMP-PRODUCTION__session_013XLu2ZvEAGYP411XQuFFQU.md)),
laying out exactly what each screen looks like, with no room for doubt.

**Decided:** the folder is `docs/tablet_design/`; screen descriptions are
moved out of `docs/project/` into it, not copied; each screen gets a
wireframe per state, an element table (position, exact text, style, data,
tap, shown when) and the DM tablet's version as its own wireframe; the files
are not shown in the Compendium; they say what the app is supposed to do,
and each lists where the app differs today (*App changes needed*); the file
split is mine to choose, the author will review it.

**Done:**

- `docs/tablet_design/`: README (notation, styles, windows), frame,
  before_play, combat, social_encounter, cards, action_panel, rolling, sheet,
  notes, compendium_tab, history, settings, dm_tablet, new_character,
  level_up. Where the docs were silent the files describe what the code does;
  *App changes needed* lists only where a doc said otherwise.
- Moved out: `app_layout.md` and `app_sheet.md` are gone. Their rules went to
  `app_actions.md` (Items, Equip rules, Silence at a point), `action_flow.md`
  (Public and test rolls; *On the tablet* and *The dice table* cut to rules),
  `android_app.md` (Settings rules, The server does the math, What each part
  reads), `scenes.md` (Group checks). `player_creation.md` → *The screen* and
  *No page scrolling* became *The steps*, rules only. Links fixed everywhere,
  `device_assignment.md`'s stale line on Adjust being Combat-only included.
- Doc-vs-doc conflicts settled by the newer rule: Starting dice are small
  d10s; roll-window dice are in the roller's colour; Skills A–Z; Pending Roll
  shows the player's own lines; Spell versions are full-width cards under the
  group tiles (not `Tier N` tiles); level-up recap only once all is answered;
  attribute picks by − / +; *Rebuild Character*.
- Item 7 of my questions (the open items of that session): the Recent Action
  wording and the Five-Foot Step were since built (f26941a, 72deaf0). Still
  open: Fire's bleeding reduction is not in the Damage Type data, and the
  flavour colours were chosen without the author (in `cards.md` → Not built
  yet).

**Open:** out of combat the server offers no Mundane section at all
(`social_encounter.md` → App changes needed) — the author to decide which
actions belong there.
