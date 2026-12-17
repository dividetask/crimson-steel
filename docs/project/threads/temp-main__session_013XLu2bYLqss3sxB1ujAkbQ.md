# Thread log

- **Branch:** `temp-main`
- **Session:** `session_013XLu2bYLqss3sxB1ujAkbQ`

## 1. Combat Pool Step 4 → 5 (2026-12-17)

**Asked:** players' Combat Pool is too low; where is the every-4-dice price
step set, and raise it to 5.

**Answers:** version label `v0.101 a` (from the newest APK, `v0.100.apk`,
rather than `build.gradle`'s `v0.294 a`).

**Done:** `Combat Pool Step` set to 5 in
`docs/common/encounter/encounter_config.yaml` (and the fallback in
`lib/encounter/config.rb`). The first 5 dice are now free, so the minimum pool
is 5. Specs and the worked examples in `encounter_tests.md` and
`creatures_minimal_stub.md` updated to step-5 numbers; all specs pass.

**Open:** `temp-main` is not a `claude/*` branch, so the build automation
does not build an APK from it.

## 2. Natural armor missing from the witch doctor's dream creatures (2026-12-17)

**Asked:** on `TEMP-PRODUCTION`, the dream Tiger has natural armor 2
(Damage Reduction 2) but its sheet doesn't show it; the other creatures likely
have the same problem.

**Found:** always-on Ability Modifiers on `damage_reduction` /
`damage_resilience` (`modifier_abilities.yaml`) were applied nowhere: neither
the sheet nor combat. Affected dream creatures: Tiger, Mother Bear, Yoked Ox
(natural armor inherited from `large_beast`), Boar (natural armor + ferocity),
Wolverine (ferocity). Speed, skill and save modifiers were already applied.

**Done:** `CreatureSheet` and `Encounter::State#equipped_defensive_totals` add
them, stacked per Bonus Type; the sheet popup lists each by Ability. Fixed on
`temp-main` (the files are the same on `TEMP-PRODUCTION`); spec added.
