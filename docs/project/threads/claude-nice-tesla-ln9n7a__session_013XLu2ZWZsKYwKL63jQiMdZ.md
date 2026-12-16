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
