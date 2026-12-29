# Thread log

- **Branch:** `claude/temp-main`
- **Session:** `session_013XLu2YrJFHTC5bhu6GBpih`

## 2026-12-29 — A default icon, and the icons still needed

Asked what a default icon for Spells and actions with none should look like, and for the list of icons still missing. Proposed a grey, empty rune circle. Missing were Acid Bolt/Burst/Rain, Lightning Bolt/Burst, Thunderstorm, Frost Bolt/Burst, Ice Storm, the Draw <ammo> action and the Club weapon; reactions show no icon as they are prompts, not tiles. No change made.

## 2026-12-29 — Use the imported icons; default everywhere else

The author added `imported-icons/` (40 images) and asked to use them, with the default wherever there is no other image.

- Moved into `public/spell_images/`: `default.png` (the rune circle), `acid_glob.png` (Acid Bolt), `light_streak.png` (Lightning Bolt), `lightning_burst.png` (Lightning Burst), `ice_shard.png` (Frost Bolt), `ice_storm.png` (Ice Storm), `quiver_draw.png` (Draw ammunition). `club.png` went to `public/item_images/` for the Club.
- `SpellIcons.default_path` / `web_path_or_default`: every turn option but an Item and End Turn, the Spell groups and cards, the Spell picker and the Compendium Spell list fall back to `default.png`.
- Acid Burst, Acid Rain, Thunderstorm and Frost Burst show the default. The other 32 imported images are unused and stay in `imported-icons/`.
