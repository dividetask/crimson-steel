# Thread log

- **Branch:** `claude/nice-tesla-ln9n7a`
- **Session:** `session_013XLu2boknLNaPEAWToQo3x`
- **Purpose:** record betatest issues from the author's branch `tesla-f177023d` in [troubleshooting_issues.md](../troubleshooting_issues.md). No code or other documentation changes.

## 2026-12-10 — Set up the betatest notes

Asked: record every issue the author reports on this branch, migrate the logs and screenshots from `tesla-f177023d` (branched from `f177023d` off `nice-tesla-ln9n7a`), change no code or documentation, edit mainly `docs/project/troubleshooting_issues.md`.
Done: asked clarifying questions (branch name, which logs, entry format, version bump, push routine). Nothing else changed.

## 2026-12-10 — Branch is on GitHub

Answered: `origin/tesla-f177023d` exists. Fetched it; its tip was `f177023`, 70 commits ahead of this branch.
Done: copied the 3 files in `device-logs/` that this branch lacked (2 screenshots, 1 stumpy log), committed and pushed. No version bump, since nothing in `android/` changed. Proposed the entry format; the author accepted it.

## 2026-12-10 — Start the issues file fresh

Asked: the file should already exist; delete its current contents and start fresh.
Done: the file had come in with the merge (313 lines, entries T-01 to T-15). Replaced it with a short intro, the agreed entry format and an empty Issues section. The old text stays in git history.

## 2026-12-10 — Tablet connection errors

Asked: connection error messages pop up on the tablet; check the logs and add it to the document.
Done: copied 9 new logs and screenshots from `tesla-f177023d` (commit `acb6af2`). Recorded as issue 1: the "No devices found" dialog on Stumpy's tablet at 12:01, the hotspot join that Android did not complete at 12:01:40, and the live-update drops between 11:19 and 11:27. No diagnosis.

## 2026-12-10 — Website very slow

Asked: switching between Gnoll and Gnoll Fang took a minute or more. The author pasted a server access log and mentioned their `encounter_data` changes.
Done: the paste held no `encounter_data` diff, so read it from the author's commit `1142aa3` on `tesla-f177023d`. Recorded as issue 2 with a summary of that diff and the log lines. Left open: which `creature_id` is Gnoll and which is Gnoll Fang.

## 2026-12-10 — Combat control slow; pool, mana, toxicity editing; Start Turn

Asked: place the author's message into the document rather than implement it. The message asks for sub-second combat changes on the website, editing combat pool, mana and toxicity from the website like initiative, and a DM "start turn" button that replaces the automatic combat pool reset at turn start.
Done: recorded the message verbatim as issue 3. Nothing implemented. Also created this thread log, as required by the updated `CLAUDE.md`.

## 2026-12-10 — Show the build under test at the top of the issues file

Asked: the issues file must say at the top which app version is being run and which commit built it, so other threads do not get confused.
Done: added a "Build under test" section above the entry format: app `v0.171 b (3013)` (APK `v0.172.apk`, built from `3013113`) and server `f177023` (`tesla-f177023d`), taken from the headers of the 2026-12-10 device logs and the build commit `2c54bd1`. Left open: the author's branch has moved on (`1142aa3`, `d73fccb`); the section must be updated if a newer build is tested.

## 2026-12-10 — Roll approval requested only once

Asked (no instruction to place it, treated as another betatest note): rolls are already approved before they are made, so they should not be approved a second time. A public roll is shared with all devices automatically, and the combat builder moves to the next step once everyone who needs to roll has.
Done: recorded verbatim as issue 4. Nothing implemented.

## 2026-12-10 — Cottonballs performs with sing instead of percussion

Asked: Cottonballs has +1 drums, so Perform (percussion) is better than Perform (sing), yet sing was used for his magical performance. The author calls it a bug.
Done: recorded as issue 5, in the author's words. No logs were sent, and no device or time was given. Nothing investigated or fixed.

## 2026-12-10 — Skill check buttons out of combat should be the same width

Asked: the out-of-combat skill check buttons should all be the same width.
Done: recorded as issue 6 in the author's words, with the existing Initiative-tab screenshots from issue 1 as the visible example (Knowledge fills its own row). Nothing changed in code.
