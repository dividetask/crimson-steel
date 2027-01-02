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
only (not the Android app).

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

1. with no set-up loaded, copies the whole of `data/`, the live campaign, to
   `data_backups/live/` (git-ignored). With one loaded, nothing is backed up:
   `data/` holds test data then, and it is dropped;
2. empties `data/` and copies the issue's `data/` in — a full replace;
3. has every store read `data/` again, and drops the action flows, check
   requests, player requests and group checks in progress, and the Recent
   Action. No restart is needed; open pages
   are told something changed.

`devices.json`, `hotspot.json` and `hotspot_state.json` belong to the server's
machine, not the campaign: they are never backed up, removed or replaced, so
device assignments, DM devices and the hotspot survive a load.

## Restore

While a set-up is loaded the tab names it, with the time it was loaded, and
shows **Restore live data**: the live campaign is put back (the same full
replace) and its backup removed. One Restore is enough however many set-ups
were loaded; what `data/` held is dropped.

## Earlier backups

Until 2027-01-02 every load made its own backup,
`data_backups/<date>-<time>-<id>/`, and Restore went back one load at a time.
Where such folders are left, the tab lists them oldest first, each with
**Restore** (puts that one back and removes it) and **Delete**. The oldest holds
`data/` as it was before the first of those loads. None is restored or removed
unasked, and **Load data** is off until none is left: while they remain,
`data/` may hold the campaign or a set-up.
