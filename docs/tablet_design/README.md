# Tablet Design

What every screen of the Android app looks like, drawn and listed so there is
one way to read it. These files say what the app is **supposed** to show. Where
the app does something else today, the file's last section, *App changes
needed*, lists it: that list is the work still to do in `android/`.

- **The rules behind a screen** (what an action costs, how it runs between
  tablets, who may see what) stay in `docs/project/`: [android_app.md](../project/android_app.md),
  [app_actions.md](../project/app_actions.md), [action_flow.md](../project/action_flow.md),
  [device_assignment.md](../project/device_assignment.md),
  [app_connecting.md](../project/app_connecting.md). These files link to them
  and do not repeat them.
- **The website** is designed in [`../website_design/`](../website_design/README.md).
- These files are not shown in the Compendium.

## Contents

| File | Screen |
|---|---|
| [frame.md](frame.md) | The frame every playing screen shares: title bar, Character bar, tabs. Pop-ups and full-screen pictures. |
| [before_play.md](before_play.md) | Looking for the server, the connection problem screens, *Who plays on this tablet?* |
| [combat.md](combat.md) | The first tab in Combat: Roll Initiative, the heading, turn order, Active Box, bottom bar. |
| [social_encounter.md](social_encounter.md) | The first tab in a Social Encounter: Sky bar, Scene card, the player's box, Skill checks. |
| [cards.md](cards.md) | The cards the first tab shows one at a time: Approval Request, Damage, Pending Roll, Pending Choice, Saves, Recent Action, Checks from the DM. |
| [action_panel.md](action_panel.md) | Abilities / Mundane / Items tiles, the action card, **How many dice?**, picking a target, Consumables. |
| [rolling.md](rolling.md) | The roll window, the dice table, how a die is drawn. |
| [sheet.md](sheet.md) | The Sheet tab, its pop-ups, Items and the item card. |
| [notes.md](notes.md) | The Notes tab. |
| [compendium_tab.md](compendium_tab.md) | The Compendium tab. |
| [history.md](history.md) | History, opened from the title bar. |
| [settings.md](settings.md) | Settings, opened from the gear. |
| [dm_tablet.md](dm_tablet.md) | What only the DM tablet has: Phase, DM tools, Adjust a creature, Group checks, Pass time, Act for, Devices. |
| [new_character.md](new_character.md) | New Character and Rebuild Character, step by step. |
| [level_up.md](level_up.md) | Level up. |

## How to read a screen

Each screen has:

1. **A wireframe per state** — e.g. *before Initiative is rolled*, *your turn*,
   *someone else's turn*. The DM tablet's version is its own wireframe, never a
   sentence of differences.
2. **An element table** — one row per element, top to bottom:

   | Column | Says |
   |---|---|
   | **#** | The number the wireframe marks it with, e.g. `①`. |
   | **Element** | Its name, as these files call it. |
   | **Text** | The exact words, in *italics*; `<angle brackets>` for what is filled in. |
   | **Style** | One of the styles below. |
   | **Data** | The field it is read from (in `GET /api/initiative` unless another route is named). |
   | **Tap** | What a tap does. *—* when it does nothing. |
   | **Shown when** | When it is there. *Always* when it always is. |

3. **App changes needed** — where the app differs from the file today.

### Wireframe notation

The tablet is held in portrait. Wireframes are 50 characters wide, the full
width of the screen; a part drawn half as wide is half as wide on the screen.

| Drawn | Means |
|---|---|
| `┌─┐ │ └─┘` | The screen's edge. |
| `├───┤` | A line between pinned and scrolling parts. |
| `╭─╮ ╰─╯` | A card (rounded, `Surface`). |
| `[ Roll ]` | A big button, gold outline. |
| `[■ Roll ■]` | A big button, gold-filled: the one thing to do next. |
| `{ CLOSE }` | A system button: Android's own grey button, its label in capitals. |
| `( History )` | A pill: a small rounded button. |
| `< Fire >` / `<*Fire*>` | A chip; `*` = the chip that is on (crimson with a gold edge). |
| `●` `○` | A die: filled = there / lit, hollow = spent. |
| `◆` | A die picked in **How many dice?** (yellow). |
| `S` | A Speed die (amber). |
| `▣` | A picture or icon. |
| `⚙` | The gear (Settings). |
| `☰` | The Compendium's nav button. |
| `✕` | Close. |
| `▲` `▼` | A box that scrolls on its own: more above / below. |
| `…` | The text goes on; long text wraps, it is never cut. |
| `①②③` | Numbers that tie a part to its row in the element table. |

### Styles

The app's own values (`Ui.kt`). Sizes are in sp.

| Style | Size | Colour | Weight | Used for |
|---|---|---|---|---|
| **Title** | 24 | Text | Bold | The title bar's name. |
| **H1** | 22 | Text | Bold | A screen's or card's main heading (*INITIATIVE — ROUND 1*). |
| **H2** | 18 | Text | Bold | A card's second heading (the weapon and TN). |
| **H3** | 16 | Text | Bold | A row's name, a group's name. |
| **Section** | 14 | Gold | Bold, CAPITALS | A section's header (*ABILITIES*). |
| **Body** | 15 | Text | Regular | Ordinary text. |
| **Dim** | 14 | Dim | Regular | A second line, a description. |
| **Small** | 13 | Dim | Regular | Working and parts (*(+1 Competency +1 Guidance)*). |
| **Tiny** | 11 | `#9E9E9E` | Regular | The app version. |
| **Button** | 14 | Gold (Background on gold) | Bold | Big buttons. |
| **Pill** | 13 | Gold | Bold | Pills. |
| **Chip** | 14 | Text (Faint when off-limits) | Bold when on | Chips. |
| **System button** | Android's | Android's | Android's, CAPITALS | Plain Android buttons: Close, dialogs, Settings, the screens before play. |

| Colour | Value | Used for |
|---|---|---|
| Background | `#14161A` | The screen. |
| Surface | `#22252B` | Cards. |
| Surface high | `#2E323A` | Buttons, pills, tiles. |
| Title bar | `#5A0E14` | The title bar. |
| Crimson | `#9F1D24` | A chip that is on; the first tab when it is red. |
| Text | `#E5E7EB` | Ordinary text. |
| Dim | `#9CA3AF` | Second lines. |
| Faint | `#6B7280` | What cannot be picked. |
| Gold | `#D4A84A` | Buttons, section headers, what concerns this player. |
| Amber | `#F59E0B` | Speed dice; a pool a quarter to a half full. |
| Red | `#EF4444` | Warnings; a pool under a quarter full; *TEST ROLL*. |
| Picked | `#FACC15` | Dice picked in **How many dice?** |
| Tier 0–5 | `#EF5350` `#FF9800` `#FFEB3B` `#66BB6A` `#42A5F5` `#AB47BC` | A name, a Spell or an item in its Tier's colour ([ui_conventions.md](../common/ui/ui_conventions.md)). |

Dice colours are in [rolling.md](rolling.md) → *How a die is drawn*.

### Windows over the screen

| Kind | Looks | Closes |
|---|---|---|
| **Pop-up** | A panel over the dimmed screen: Background, 14 dp corners, a 1 dp Surface-high edge, 18 dp padding, 94 % of the screen's width (at most 620 dp, or less where a screen says), scrolling when long. A `{ CLOSE }` system button at its bottom right. | `{ CLOSE }`, or a tap outside it. |
| **Alert** | Android's own dialog: a title, a message, its buttons at the bottom right (system buttons). Used to confirm, to pick from a list, and to type a number or a name. | Its buttons only. A list ends with `{ CANCEL }`. |
| **Panel** | Over most of the screen, 36 dp from each edge, the rest dimmed: Background, a 1 dp Gold edge; a head row with the title (26 sp bold) and a ✕ button. The body is dragged to scroll, pinched to zoom, double-tapped back to full size. | ✕, or a tap outside it. |
| **Full-screen picture** | The picture on black over the whole screen. Pinch to zoom (up to 5×), drag to pan, double-tap back to 1×. | A single tap. |
| **Notice** | Android's short message at the bottom of the screen for a few seconds. | By itself. |

### Words

- **Tablet** means any device running the app; a phone works the same.
- **The player** is whoever the tablet plays now: its Character, or the
  Character picked on the Character bar.
- **The DM tablet** is the one device marked DM ([device_assignment.md](../project/device_assignment.md)).
- **Pinned** means it stays where it is while the rest scrolls.
