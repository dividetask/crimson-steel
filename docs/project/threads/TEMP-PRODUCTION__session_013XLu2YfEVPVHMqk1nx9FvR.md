# Thread log

- **Branch:** `TEMP-PRODUCTION`
- **Session:** `session_013XLu2YfEVPVHMqk1nx9FvR`

## 1. Too many devices listed; players pick their own Character (2026-12-18)

**Asked:** look through recent commits for why about 15 devices were listed for
5 tablets, and why a tablet seemed to get a new id on one update. Also: the
screen showing the device id lets each player pick their own Character, with
no approval, even for DM; only one device can be DM, and the choice is not
shown to tablets once a DM tablet is assigned.

**Done:** the cause, recorded as
[troubleshooting_issues.md](../troubleshooting_issues.md) → 10: two signing
keys (the build automation's, and the machine that built v0.101 to v0.103),
which forces an uninstall and gives an Android 8+ tablet a new id; the
tablet's browser is a device of its own, once per server address; no row is
ever dropped. Nothing changed in the code yet.

**Open:** asked the author which keystore every build signs with, what picking
a Character another device has does, whether a player can change Character
later, whether a player's browser stays a device, and for `data/devices.json`
to confirm the count.
