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
