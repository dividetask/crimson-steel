# Thread log

- **Branch:** `claude/laughing-lovelace-xokxsz` (started from `main` at `d3f5c211`)
- **Session:** `session_013XLu2caCUnpZTEfUN5b7C3`

## 1. Merge everything, including the data directory from production (2027-01-01)

**Asked:** "Please look at each branch. Make sure to read all the session summaries. I want you to start merging everything, including data directory from production. Merge slowly examining and considering everything before merging. Look for any issues, or problems the other threads missed. Give me feedback and opinions on any merged code."

**Read:** all 31 branches and all 71 thread logs, each in its newest version on any branch.

**Found, about the branches:**
- `claude/temp-main` already holds `PRODUCTION`, `TEMP-PRODUCTION`, `testing-prod` and the finished project threads. Seven other threads differ from it only by their own build commits.
- Not in it: pull requests 4 (`tm6gm5`), 6 (`glbqhp`), 7 (`dnrno2`) and 8 (`5l8pm3`), with `37uyu7` as 6 + 7 + 8 and six test set-ups; the notes of `mepgiq` and `hyr79n`; the docs piece `7sie8t` (pull request 3, into `main`).
- The November and early December branches (`nice-tesla`, `hopeful-gauss`, `friendly-mendel`, `gifted-fermi`, `tesla-f177023d`, `practical-hypatia`) were never merged by git; their logs say their work was ported by hand, rewritten, or left out on purpose.

**Found, about `data/`:** `PRODUCTION`'s `data/` is the campaign as of 2026-11-18, in the old skill names. `claude/temp-main`'s is that same data with the author's own commits of the 2026-12-17 and 2026-12-18 session, the skill keys renamed to today's, and the edits the author asked threads for (Laughing Fit, the Tempting Gold Coin, Trailmix Bag, Alric's Locket, the hidden Fox). Every note of `PRODUCTION` is still there but 108, which the author removed on 2026-12-17. So the merge takes `claude/temp-main`'s `data/`; nothing of `PRODUCTION`'s was copied over it.

**Merged, one at a time, each without its APKs, build log and device logs:**

| # | What | Result |
|---|---|---|
| 1 | `claude/temp-main` at `be0a54e8` | The app, today's server, `data/`. 3 examples failed (below). |
| 2 | Pull request 4 (`tm6gm5`) | Rituals charge once and work, Mana spent follows a lowered Mana Max, Rend's second claw. All three faults were still in `claude/temp-main`. |
| 3 | Pull request 6 (`glbqhp`) | Primal Tenacity, Danger Sense and Better Lucky Than Good are offered. |
| 4 | Pull request 7 (`dnrno2`) | Named Items; pending issue 006. |
| 5 | Pull request 8 (`5l8pm3`) | Wands hold charges; pending issue 005. |
| 6 | `37uyu7` | Pending issues 007 to 012. Each was loaded: every DM page opens. |
| 7 | `hyr79n`, `mepgiq` | Their logs; `mepgiq`'s whole, where `claude/temp-main` had its first 35 lines. |
| 8 | Pull request 3 (`7sie8t`, the docs piece) | Its 38 conflicting files keep this branch's newer text. Taken from it: the rulings of 2026-12-20 and 2026-12-21 that `claude/temp-main`'s docs never got. |
| 9 | `claude/temp-main` again, at `d297aac3` | Blind reworked, Mass Blind's square. |

**Conflicts settled by hand:** `lib/encounter/state.rb` (`spend_reaction_mana` public beside the Area Saves methods; a new Combatant keeps both `item_luck` and `saved_again`), `lib/item_mechanics.rb` (a Named Item's lines and a Wand's charges), `lib/routes/encounter_cast_resolution.rb` (same methods, two orders).

**Changed beyond the merges:**
- `spec/app_release_spec.rb` builds its own APKs in a temporary folder: it read the branch's real `android/versions/` and one particular `v0.100.apk`, so it failed wherever a merge had rightly left the APKs out. `AppRelease.source_commit` asks git from the APK's own folder.
- Pull request 4's Rend option takes the creatures it may not aim at from `seen_combatants`: a player's tablet was sent the ids of hidden creatures.
- Brought back from `main`: `public/uploads/0c82f1671165cee6.png`, the image of note 88 (Stockade Map), and the 13 JavaScript test files (`test/check_resolution`, `test/dice_resolution`, `test/atlas`). Both left the `claude/temp-main` line in "Migrating Android App code for testing" (`021b040c`, 2026-12-17). Two test expectations were brought up to today's rules (a hindering roll keeps no Starting Value; a cone's angle comes from config).
- The Cast builder's header button read `Druidic <span class="cb-skill-bonus">-2</span>`; it gets plain text now.
- [action_flow.md](../action_flow.md) → Fudging: a Critical fudge gives three 10s, as the app does; the table said one.
- `spec/api_spec.rb` resets the waiting checks: one example failed whenever `spec/dm_tablet_spec.rb` ran before it.
- The docs piece's rulings, where the code does not follow them yet, are in [open_items.md](../open_items.md): a Skill-bonus Prerequisite counts Prowess alone, Intuitive Caster, the sign of a Bonus on a Target Number line.

**Checked:** `bundle exec rspec` 3494 examples, 0 failures, 1 pending (the Simple Combat scenario, not rewritten yet); `npm test` 92 tests, 0 failing; the server starts on the campaign data and every DM page opens; `data/` is `claude/temp-main`'s, byte for byte.

**Not merged, and why:**
- `claude/practical-hypatia-9ewapj`: one commit against `main`'s old domain lists. [open_items.md](../open_items.md) → *The Healing domain's Spells* keeps what it meant; three of its four series still lack `Healing`.
- `claude/nice-tesla-ln9n7a`, `claude/hopeful-gauss-q09eqb`, `claude/friendly-mendel-yarzhf`: ported by hand into `claude/temp-main` long ago. Compared by content: nothing else of theirs is missing.
- `claude/gifted-fermi-mazp4k` (rewritten on purpose), `tesla-f177023d` (the author: ignore it).
- `claude/practical-clarke-cb6hte` is inside `7sie8t`; the seven threads that differ by build commits only have nothing to give.

**Open, for the author:**
- Whether `claude/temp-main`'s `data/` is the one meant, and not `PRODUCTION`'s older copy.
- `CLAUDE.md`: `main` lost *Tell me what to update* on 2026-12-21; this branch has it again, from `claude/temp-main`.
- `TODO.md` (1599 lines, the conflict list of the 2026-12-17 merge, all settled since): delete it?
- Pull request 3 is inside this branch: merged into `main` first, it would conflict with this one in 38 files.
- Pull requests 4, 6, 7 and 8 are merged here and not tested by the author: pending issues 005 to 012 are their tests.
- Pending Issues: every **Load data** stacks a backup named after the issue loaded, and **Restore** gives back the newest only, so after several loads the live campaign is the oldest backup.
- A Named Item is found by its Stack's display name: renaming the Item drops what it does.
- "full round action" (32 places) against the defined "full turn action".
- `claude/temp-main` still moves: what lands there after `d297aac3` is not here.
