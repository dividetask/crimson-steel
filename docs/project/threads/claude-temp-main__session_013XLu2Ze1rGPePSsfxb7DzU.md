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
to `v0.101 q`), renamed this log. Deleting `temp-main` was refused (403); the author
deletes it on GitHub. Version
`v0.101 r`; the build automation now builds this branch.

**Open:** a thread still set to `temp-main` (e.g. `session_013XLu2Ydtcvavzowc3SAFDA`)
would recreate it on its next push.

## 3. Are APKs built on the new branch? (2026-12-19)

**Asked:** whether new APKs are generated now that the branch is renamed.

**Done:** yes: `Build v0.101.apk (from e73c10f)` landed on `claude/temp-main`.

## 4. Hide the Fox in Cottonball's Fey Glade Scene (2026-12-19)

**Asked:** set the Fox (#397) as hidden in "Cottonball's Dream (Fey Glade)"
(#121) in every copy of the data, using what another thread built, and make
one of the replays have that Scene active.

**Found:** the thread `TEMP-PRODUCTION__session_013XLu2azDYsrLEE9HErZAhd`
recorded the design for hidden Scene creatures but lists it as open; no branch
has the code, so there is no data field to set.

## 5. Wait for the hidden-creature feature (2026-12-19)

**Author:** wait for that thread.

**Open:** once hidden Scene creatures exist, hide the Fox in `data/` and the
save points, and add a Fey Glade replay.
