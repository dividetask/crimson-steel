# Thread log

- **Branch:** `claude/project-thread-7sie8t`
- **Session:** `session_013XLu2aTSPUGUM1QtWnYGch`

## 1. Pieces to review and merge into `main` (2026-12-26)

**Asked:** "I do not want you touching main. I would like to start creating
pieces that I can review to merge into main." (The betatest asked for in the
same message is another thread's.)

**Found:** the docs piece (`claude/practical-clarke-cb6hte`, `df5cb682`) is not
in `main`, and `claude/temp-main` had changed 42 files under `docs/` since its
last pull.

**Done:** the docs piece on this branch: `main`, plus that branch, plus the docs
of `claude/temp-main` at `443035e0`, merged file by file with `4dff6d12` as the
base (no conflicts). The 16 held-back YAML and JSON files stay as `main` has
them, the four `*_explainer.md` stay, the removed notes stay removed, and
`android/build-logs/build.log` is left out. `bundle exec rspec`: 1235 examples,
the same 3 failures as `main`. `claude/temp-main` itself: 3049 examples, none
failing.

**The pieces proposed, in order:**

| # | Piece | Needs |
|---|---|---|
| 1 | Docs, and the rule data `main` can already read | Nothing |
| 2 | Rules engine: `lib/` rules folders, the 16 held-back data files, their specs | 1 |
| 3 | Website combat, sheets, creation, store, notes and Compendium | 2 |
| 4 | Devices, hotspot, access rules and the app's `/api` | 3 |
| 5 | Android app | 4 |
| 6 | Campaign `data/`, pending issues, scenario tests | 2 to 4 |

Tried in a scratch copy: the new engine and data under `main`'s routes load, and
291 of 2074 examples fail, most of them combat pages. So 2 leaves `main`'s combat
pages broken until 3 is in, and the two are to be merged back to back.

**Open:** the author's review of piece 1. `claude/temp-main` deletes the 12
JavaScript tests under `test/`; whether that was meant is to be asked with the
piece that would carry it.

## 2. `PRODUCTION` and `TEMP-PRODUCTION` are off limits (2026-12-28)

**Asked:** "Do not touch PRODUCTION or TEMP-PRODUCTION".

**Done:** checked. Piece 1's pull request changes `main` alone, and every later
piece is to do the same. Nothing was pushed to either branch. Piece 6 puts the
campaign's `data/` in `main`, so merging `main` into either branch afterwards
could change the campaign data there; that merge is the author's.

## 3. Production data is the author's; test Scenes stay (2026-12-28)

**Decided:** the author fixes production's data when merging to production, so
piece 6 need not raise it again. The test Scenes are not removed: testing goes
on.

**Done:** nothing to change yet; both apply to piece 6.
