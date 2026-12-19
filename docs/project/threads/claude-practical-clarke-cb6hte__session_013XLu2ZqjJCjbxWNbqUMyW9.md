# Thread log

- **Branch:** `claude/practical-clarke-cb6hte`
- **Session:** `session_013XLu2ZqjJCjbxWNbqUMyW9`

## 1. Bring the docs to `main`, cleaned up and reviewed (2026-12-19)

**Asked:** "Version 0.2." Bring all the work into `main`, in several pieces. Review
the other branches, `TEMP-PRODUCTION` and `claude/temp-main` included, and the
tablet interface rework of `session_013XLu2ZvEAGYP411XQuFFQU` in particular.
First piece: migrate `CLAUDE.md` and the docs, clean them up as far as possible,
and review them for issues and inconsistencies; the author pushes that commit to
`main` by hand. The interface must be written clearly and concisely.

**Found:** `claude/temp-main` (`ce97cca3`) holds everything `PRODUCTION`,
`TEMP-PRODUCTION`, `temp-main` and `testing-prod` hold. Three commits are on no
branch that reaches it: `cd2f8bba` (the inventory routes' ownership check),
`368994ee` (rulings and input cleaning), `e78e9809` (Healing domain Spells).

**Done,** on a branch from `main`, in three commits:

1. Every `.md` under `CLAUDE.md`, `TODO.md` and `docs/` as on `claude/temp-main`,
   unchanged. YAML and JSON stay with the code: `main`'s code reads its own. The
   four `*_explainer.md` that `main`'s `lib/explainer_docs.rb` reads are kept.
2. The documents of `cd2f8bba` and `368994ee`.
3. The clean-up:
   - `CLAUDE.md` reorganized; every rule kept.
   - `android_app.md` (72 KB) split: a short hub, and `app_layout.md` (the
     redesign as one spec, checked against the Kotlin), `app_connecting.md`,
     `app_sheet.md`, `app_actions.md`.
   - `action_flow.md`, `device_assignment.md`, `scenes.md`, `menu_layout.md`
     brought in line with the redesign (*tablet*, Recent Action, the red tab).
   - Every other document read against the code and YAML of `claude/temp-main`;
     typos, dead paths, old names and literals fixed.
   - `open_items.md` and `troubleshooting_issues.md`: entries the code has
     overtaken corrected.
   - `docs_review.md`: what the review found and did not change.

`bundle exec rspec` on `main` with the docs in place: the same 3 failures as
before them (`dm_out_of_combat_spec.rb:213`, `:225`,
`store_recipient_and_sell_delete_spec.rb:56`).

**Open:** everything in [docs_review.md](../docs_review.md): the rulings, the
ten changes made without one, the notes recommended for deletion (nothing was
deleted), and the three commits to port. What "Version 0.2" names. How the code
is to be split into the next pieces. The branch has no `android/`, so no version
was bumped and the build automation has nothing to build.
