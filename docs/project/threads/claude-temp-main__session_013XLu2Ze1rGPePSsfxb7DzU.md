# Thread log

- **Branch:** `claude/temp-main` (was `temp-main`)
- **Session:** `session_013XLu2Ze1rGPePSsfxb7DzU`

## 1. Merge TEMP-PRODUCTION; save points to replay last session (2026-12-19)

**Asked:** pull and merge `TEMP-PRODUCTION`, then make Pending Issues save
points to replay last session: *Tiger Arrives* (Tiger Scene picked), *Tiger
Combat* (then the Phase moved to Combat), *Stumpy's Dream (Fey Tollmaster)*
(that Scene picked, Social Encounter).

**Done:**
- Merged `TEMP-PRODUCTION`, keeping this branch's `android/versions/`,
  `android/build-logs/`, `device-logs/` and `config/release_channel`.
  Version label `v0.101 c` (newest APK here is still `v0.100.apk`).
- Base data: `chronicle_data.json`, `encounter_data.json` and
  `conditions_data.json` from `de17319` (Dec 17 20:10, the last data commit
  before play); the session's spawned Tiger (2037) dropped from
  `creatures_data_witch_doctors_dream.yaml`; every other file as on
  `TEMP-PRODUCTION` (current characters, incl. Stumpy's Armor Training).
- Each save point made by running the server on that data and using the DM
  routes (`/encounter/set_scene`, `/encounter/set_phase combat`):
  `pending_issues/001-tiger-arrives`, `002-tiger-combat`,
  `003-stumpys-dream-fey-tollmaster`. Loading each was checked.

**Open:** Tiger Combat sets the Phase only; Start Combat (Initiative) is left
to the DM.

## 2. Rename the branch to `claude/temp-main` (2026-12-19)

**Asked:** rename `temp-main` to start with `claude`, and whether that changes
other Claude threads.

**Answers:** `claude/temp-main`; delete the old `temp-main`.

**Done:** pushed `claude/temp-main` (including the other thread's 19 commits up
to `v0.101 q`), deleted `temp-main` on GitHub, renamed this log. Version
`v0.101 r`; the build automation now builds this branch.

**Open:** a thread still set to `temp-main` (e.g. `session_013XLu2Ydtcvavzowc3SAFDA`)
would recreate it on its next push.
