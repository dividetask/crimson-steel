# Thread log

- **Branch:** `claude/nice-tesla-ln9n7a`
- **Session:** `session_013XLu2ZWZsKYwKL63jQiMdZ`

## 1. Pending Issues tab (2026-12-16)

**Asked:** a website tab, **Pending Issues**, shown only in development, never
on production, with a flag on `PRODUCTION` and on this branch saying which is
which. It lists issues that need testing with particular data: the issue, its
Claude session id, and a button that rewrites `data/` for the test (e.g. sets up
a combat with the wanted combatants). One subdirectory per issue, so the data
can be changed by hand.

**Answers:** a flag file, pushed to `PRODUCTION` too; the button replaces
`data/` in full; back `data/` up first, with a Restore button; folders under
`pending_issues/<id>-<slug>/`; no issues seeded; DM only, website only.

**Done:** `config/release_channel` (`development` here, `production` on
`PRODUCTION`; missing = production); `/pending-issues` and its menu item;
Load data (backup to `data_backups/`, full replace, stores reloaded without a
restart; `devices.json`, `hotspot.json`, `hotspot_state.json` never touched);
Restore (newest backup first). Rules in
[pending_issues.md](../pending_issues.md), format in `pending_issues/README.md`
(v0.265 a).

**Note:** this checkout's local branch had diverged from the remote (the remote
had been rewritten, with the Issue 7 work under other commits); the work was
put on the remote tip, and the old local tip kept only in a local tag.

## 2. Issue: Conditions Display (2026-12-16)

**Asked:** a pending issue "Conditions Display": Olga with 3 minor, 2 moderate
and 1 major damage; 3 moderate and 2 minor Strength damage; 1 major Charisma
damage; poison affliction potency 4; bleeding 18. The rest of `data/` as it is
now.

**Answers:** the poison is Common Venom; both afflictions inflicted at Tier 2.

**Done:** `pending_issues/001-conditions-display/` — a copy of the branch's
`data/` with Olga's (creature 2) damage, ability damage and afflictions set as
asked; her other conditions (magic toxicity 4) kept (v0.269 a).

## 3. CLAUDE.md: how to add a pending issue (2026-12-16)

**Asked:** describe the tab in CLAUDE.md so other threads can add their own
issues when prompted.

**Done:** CLAUDE.md → *Pending issues*: folder naming and numbering,
`issue.yml` fields, how to build `data/`, when to delete a folder, and the
release flag (v0.269 b).

## 4. Campaign session issues: 1, Tiger Fight (2026-12-16)

**Asked:** a series of pending issues, one per step of the next campaign
session, with creatures from the Witch Doctor's Dream templates. First: Tiger
Fight — Olga, Stumpy, Cottonballs and the Tiger in initiative, the Tiger last
and on his turn; Olga at half health (half moderate, half minor) with 30
bleeding; Stumpy holding a Standard Spiritual Shield on Olga and a Standard
Spiritual Weapon on the Tiger; the Tiger with 4 minor damage; Olga out of combat
dice, Stumpy with half, Cottonballs with 1 Luck and no dice.

**Done:** `pending_issues/002-tiger-fight/`, built through the server's own
routes on a copy of `data/` (the other PCs taken out of the fight, the Tiger
spawned from template 390 as creature 2037, the two casts committed on Stumpy's
turn). Olga: 17 of 34 (8 moderate, 9 minor). Bleeding at Tier 2. The Tiger's
turn is set but not started (v0.276 b).
