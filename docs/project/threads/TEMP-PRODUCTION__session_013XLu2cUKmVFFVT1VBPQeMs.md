# Thread log

- **Branch:** `TEMP-PRODUCTION` (started by mistake on `claude/practical-hypatia-9ewapj`, branched from `main`)
- **Session:** `session_013XLu2cUKmVFFVT1VBPQeMs`

## 1. Domains and their spells (2026-12-18)

**Asked:** "Please show me the domains available and the spells granted by each",
then only the number of spell groups per domain.

**Done:** answered from `main` by mistake (its `deities.yaml` spell lists). On
`TEMP-PRODUCTION` a domain's spells are the `domains:` field in `spells.yaml`:
Healing 3 (Heal, Restoration, Cleanse), War 3 (Divine Favor, Spiritual Weapon,
Silence), Chaos, Death, Greed, Secrets, Strength 1 each, the rest 0.

## 2. Four healing-skill spells for the Healing domain (2026-12-18)

**Asked:** pick four Spells cast with the healing skill and add them to Healing.

**Done:** committed on `claude/practical-hypatia-9ewapj` against `main`'s data
model; not brought to `TEMP-PRODUCTION`, whose model differs.

**Open:** the author to pick the four on `TEMP-PRODUCTION` (suggested Healing
Word, Surgery, Resistance, Ward).

## 3. New APKs and compiling one (2026-12-18)

**Asked:** "Please verify we have been getting new apks", then how to compile one.

**Done:** none since `v0.100` (which holds `v0.294 a (f948)` from
`claude/hopeful-gauss-q09eqb`): the build automation builds only `claude/*`
branches. Gave `./gradlew assembleDebug` and copying the APK to
`android/versions/v0.<versionBase number>.apk`. The author pushed `v0.101.apk`
and `v0.102.apk`.

## 4. Work on TEMP-PRODUCTION (2026-12-18)

**Asked:** "You were supposed to work on TEMP-PRODUCTION."

**Done:** switched to `TEMP-PRODUCTION`.

## 5. Phones not asking to update (2026-12-18)

**Asked:** why the phones were not asked to download the newest version.

**Done:** the server offered `v0.101` correctly. Left unresolved; the next
APK the author pushed (`v0.102`) was installed on Olga's tablet.

## 6. Rage missing on Olga's tablet (2026-12-18)

**Asked:** "We need a button for rage" — Olga's tablet (Kindle Fire, Android
5.1.1, `v0.102 a`).

**Done:** the server sends Rage in every state. The app drew the Special
heading with nothing under it: in `Ui.grid` an equal-height row whose blank
fillers were not full height measured to 0, so a row of one tile vanished.
The fillers now take the row's height.

**Open:** check on the tablet; then delete
`device-logs/20261217-203837-olga-*`.

## 7. Other buttons gone after the Rage fix (2026-12-18)

**Asked:** "Now I can't see the other buttons" (DM tablet, Android 16,
`v0.103 a`).

**Done:** the full-height fillers stretched a short row down the screen. An
equal-height row now has no fillers: `weightSum` keeps each tile a full row's
width and end padding stands in for the missing gaps.

**Open:** check on the Kindle (Olga) and the DM tablet.
