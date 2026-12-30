# Thread log

- **Branch:** `claude/hopeful-gauss-q09eqb`
- **Session:** `session_013XLu2ccCYLpmDmBT4FHst2`

## 1. Bump the version so the APK installs over another branch's (2026-12-17)

**Asked:** the tablet won't install this branch's APK because the one installed
from another branch (`claude/nice-tesla-ln9n7a`, built 10:48) is newer.

**Done:** bumped `versionBase` to `v0.286 a` and pushed, so the build automation
makes a fresh APK whose timestamp `versionCode` is higher than the installed one.

**Result:** built as `v0.286.apk`.

## 2. Why the app isn't updating after switching branches (2026-12-17)

**Asked:** did this branch take every APK from `claude/nice-tesla-ln9n7a`;
doesn't CLAUDE.md forbid it; does a lower version number but higher
`versionCode` on the server still force an update?

**Answered:** at that point only the shared history up to v0.284 was on both
branches. The other session on this branch (`session_013XLu2ZHm…`) then
merged nice-tesla and brought its `v0.287`–`v0.292.apk`. CLAUDE.md only
covered `build-logs/` and `device-logs/`. The app compared version numbers
only, never `versionCode`, so a lower number was never offered.

## 3. Never merge build output; update whenever the build differs (2026-12-17)

**Asked:** CLAUDE.md must say never to merge `android/versions/`,
`android/build-logs/` or `device-logs/` from other branches; the app must
update whenever the server's build differs, higher or lower.

**Done:** new CLAUDE.md section *Never merge build output or device logs*.
`AppVersions.needsUpdate` is true whenever the server's commit (or, without
commits, its number) differs; Settings no longer says "older than this app".
A refused downgrade (Android compares the build-time `versionCode`) says to
uninstall and install from the Status page. `app_updates.md` updated.

**Open:** whether to remove nice-tesla's `v0.287`–`v0.292.apk` from this
branch. Meanwhile `v0.293.apk` (this branch's merge) landed; this commit is
`v0.294 a`.
