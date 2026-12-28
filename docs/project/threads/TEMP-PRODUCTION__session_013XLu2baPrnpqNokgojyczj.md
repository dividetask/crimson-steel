# Thread log

- **Branch:** `TEMP-PRODUCTION`
- **Session:** `session_013XLu2baPrnpqNokgojyczj`

## 1. Tier 3 turns per round (2026-12-17)

**Asked:** do Tier 3 creatures still get two turns per round, and is the extra
turn first or second?

**Done:** answered only. Turns Per Round `[1, 1, 1, 2, 4, 8]` gives Tier 3 two
turns. With Tier 3 the highest in the fight (2 Time Ticks), everyone acts on
tick 1 and Tier 3 acts again on tick 2. With Tier 4 present (4 ticks), Tier 3
acts on ticks 1 and 3, lower tiers on tick 2.

## 2. Combat Pool: 4 × martial prowess (2026-12-17)

**Asked:** the Combat Pool Budget gets 4 × martial ranks instead of 2 ×.

**Done:** changed the formula, code and specs. The push was rejected: the remote
had moved on, including Combat Pool Step 4 → 5.

**Decisions:** the author chose to rewrite the outdated Get Combat Pool example
in `encounter_tests.md` (it used martial + half Wisdom) for the new formula.

## 3. Longbow speed 1 (2026-12-17)

**Asked:** the Longbow gets speed 1.

**Done:** `speed: 1` on the Longbow in `equipment_config.yaml` (it used the
Ranged default of 2).

## 4. Merge the remote and redo ×4 on top (2026-12-17)

**Asked:** merge the remote in and redo the ×4 change on top, with the encounter
tests example.

**Done:** merged; kept the remote's `encounter_tests.md` and
`combat_state_spec.rb` and redid ×4 there. Also changed the creature sheet, web
popup and phone sheet text, which spelled out × 2. Example: budget 28, pool 19
at Step 5. Pushed.

**Open:** `spec/pending_issues_spec.rb:88` fails on the remote too
(`config/release_channel` says `production`, the spec expects `development`).
`docs/project/android_app.md` and `android/…/NetTest.kt` still show × 2 samples.

## 5. Martial multiplier into the config (2026-12-18)

**Asked:** why are the numbers hard-coded? The YAML exists so values are easy to
change while the game is tested.

**Decisions:** key `Combat Pool Martial Multiplier` in `encounter_config.yaml`;
fix only this value now and look for other literals tomorrow; stay on
`TEMP-PRODUCTION`.

**Done:** added the key (4) and `Encounter::Config.combat_pool_martial_multiplier`.
The Budget and every displayed formula read it. The design doc and UI spec use
`{{Combat Pool Martial Multiplier}}`; the tests doc lists it under Test config.
The specs work the expected pool out from the config, and they passed with the
multiplier set to both 4 and 3.

**Open:** a search for other config values written as literals, scheduled for
2026-12-19 (run early, see 6).

## 6. Search for hard-coded values now (2026-12-18)

**Asked:** do the search for hard-coded values now instead of tomorrow.

**Done:** cancelled the scheduled search. Searched `lib/`, `views/`, `public/`,
`android/` and `docs/`, spot-checked the serious findings, and wrote them to
[hardcoded_values_audit.md](../hardcoded_values_audit.md). Nothing was changed.
Wrong today: Base TN 6 in two tests files (YAML 8), the Android Critical fudge
(1 Ace vs 3), a literal d10/d6 in website JS, the Bleeding example, the
Toxicity attribute ignored in code.

**Open:** which findings to fix.

## 7. Fix all of them (2026-12-19)

**Asked:** fix every finding in
[hardcoded_values_audit.md](../hardcoded_values_audit.md).

**Answers:** gods are never built, so code handles only `Tiers` (0–5) while the
compendium still mentions Tier 6; shop refresh rolls d`{{Die Size}}`, not d2;
scrolls stay half price (`Scroll Price Fraction: 0.5`) and the doc says so; the
server sends the dice rules to the app, and the app's dead Prowess/TN functions
are deleted.

**Done:** new config keys (dice, creatures, encounter, conditions,
proficiencies, equipment, timekeeping, atlas) set to today's values, and talent
and spell numbers moved onto their catalog entries. `lib/`, `views/` and
`public/js` read them, including the Toxicity attribute and Tier Zero Value.
Docs use `{{Key}}`, and the dice and check tests were reworked for Base TN 8.
`/api/hello` sends `dice_rules` and `rules`; the app fills `DiceConfig` and
`GameRules` from them. The one behaviour change: the app's Critical fudge needs
the Critical Ace Threshold (3 Aces). Shop refresh: d10 at or under half removes
the line, otherwise the quantity scales by the roll.

**Open:** the items listed as left on purpose in the audit's status note.
