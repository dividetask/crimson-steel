# Pending issues

One folder per issue waiting for a test that needs particular data. The
website's **Pending Issues** tab lists them (development only, DM only); see
[docs/project/pending_issues.md](../docs/project/pending_issues.md).

```
pending_issues/
  <id>-<slug>/          e.g. 012-gnoll-combat
    issue.yml
    data/               copied over data/ by "Load data"
```

`issue.yml`:

```yaml
title: Combat with the Gnoll and Gnoll Fang
session: session_013XLu2ZWZsKYwKL63jQiMdZ
reference: troubleshooting_issues.md → 2   # optional
test: |
  Open the Encounter page and switch between the two Gnolls.
```

`data/` is the whole of `data/` for the test: loading it removes every file in
`data/` and copies these in. `devices.json`, `hotspot.json` and
`hotspot_state.json` are never touched. Edit the files by hand as needed.

Delete the folder once the issue has been tested.
