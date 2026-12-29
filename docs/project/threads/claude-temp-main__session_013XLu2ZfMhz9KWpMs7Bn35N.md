# Thread log

- **Branch:** `claude/temp-main`
- **Session:** `session_013XLu2ZfMhz9KWpMs7Bn35N`

## 2026-12-29 — Compendium spells as the tablet's spell screen

**Asked:** make the website Compendium's spell list follow the structure and design of the tablet's spell screen (New Character, level up, Spot Check).

**Done:** the Spells view now draws the spell screen with nothing to pick: a tile per spell series boxed by School and Subschool, six across, with the same box layout (`SpellList.box_spans`, ported from `SpellPicker.boxSpans`); the group in view's versions below with talents and conditions above; a School or Subschool opens larger in a pop-up. The School / Tier / Skill filters and the table are gone from the page. A version opens the existing spell popup. Rules in [compendium.md](../compendium.md) → The Spells view.

**Left open:** the tablet's own Compendium tab still shows the spell rows and filters (`/api/compendium` unchanged).
