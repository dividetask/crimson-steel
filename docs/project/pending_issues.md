# Pending Issues

A DM-only website tab listing the issues that wait for a test needing particular
data, with a button that puts that data in place. It exists only during
development.

## Production or development

`config/release_channel` holds one word: `production` on the `PRODUCTION`
branch, `development` on every other branch. A missing or unreadable file
counts as `production`. On production the tab is not in the menu and
`/pending-issues` answers 404.

A merge into `PRODUCTION` must keep `PRODUCTION`'s own `config/release_channel`.

## The tab

Menu item **Pending Issues** (`/pending-issues`), after **DM**; DM only, website
only (not the Android app). A player, or the DM viewing as a player, is sent to
the Character Sheets.

Each issue is one row: its title (and its folder name, plus a reference such as
a troubleshooting issue number), the Claude session id it belongs to, what to
test, and **Load data**.

## Issue folders

`pending_issues/<id>-<slug>/`, each with `issue.yml` (`title`, `session`,
`test`, optional `reference`) and a `data/` folder. Format:
[pending_issues/README.md](../../pending_issues/README.md). The folders are
edited by hand; one is deleted once its issue has been tested.

## Load data

After a confirmation, **Load data**:

1. copies the whole of `data/` to `data_backups/<date>-<time>-<id>/`
   (git-ignored);
2. empties `data/` and copies the issue's `data/` in — a full replace;
3. has every store read `data/` again, and drops the action flows, check
   requests and player requests in progress. No restart is needed; open pages
   are told something changed.

`devices.json`, `hotspot.json` and `hotspot_state.json` belong to the server's
machine, not the campaign: they are never backed up, removed or replaced, so
device assignments, DM devices and the hotspot survive a load.

## Backups

The tab lists the backups, newest first. **Restore** puts the newest one back
(the same full replace) and deletes it, so each Restore goes one load further
back.
