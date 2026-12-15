# Thread log

- **Branch:** `claude/nice-tesla-ln9n7a`
- **Session:** `session_013XLu2chciwF8Jxa9nhPctm`

## 1. Upload screenshots the app cannot capture (2026-12-09)

**Asked:** "Hotspot testing": a way to upload screenshots when the app cannot
capture them, as an option in Status, named so it is obvious which device they
came from.

**Done:** an upload form on the website's Status page (player and DM views),
saving into `device-logs/` as `<time>-<who>-<id>-<model>-<n>.<ext>` with a
header `.log`, and a *From* list to pick the device (v0.145 a, v0.146 a).

## 2. The tablet uploads, from Settings (2026-12-09)

**Asked:** the tablet should upload to the server, not the server reach out;
then: in the app's Settings, where the log is sent.

**Done:** Settings → **Send screenshots to server**: pick images from the
gallery, sent to `POST /api/screenshots`, named after the sending device
(v0.147 a).

## 3. Remove the website upload; images only (2026-12-09)

**Asked:** remove the Status page upload; the tablet sends images only, not
other documents.

**Done:** the website form, its route and specs removed (v0.147 b).

## 4. Screenshots of app issues (2026-12-09)

**Asked:** look at commits `195b8013` and `b40f877f`; the screenshots show app
issues.

**Found:** Android's own *Device to use with Crimson Steel* / *No devices
found* dialog. The tablet dropped off the hotspot when the computer's Wi-Fi
region flipped (the hotspot goes off the air for a few seconds); the app asked
Android to rejoin at once, and the dialog stayed up after the tablet had
rejoined by itself.

**Done:** the app waits up to 30 s on *Waiting for the hotspot…* before asking
Android, and closes Android's request when the device is back on the hotspot
by itself (v0.148 a, v0.149 a).

## 5. What "No devices found" is; does the hotspot give internet? (2026-12-09)

**Answered:** the message is Android's; the hotspot shared the computer's
internet (NetworkManager "shared").

## 6. No internet through the hotspot; keep tablets on it (2026-12-09)

**Asked:** no internet through the hotspot (it seemed to cause issues), and
the tablets should not drop the Wi-Fi for having no internet. The author could
not send logs: the server had no internet then.

**Decided:** both proposals accepted.

**Done:** helper v3 in `bin/hotspot-setup` refuses all forwarding on
`crimson0` (nft, or iptables); the `ufw route` rule removed; the card always
says the hotspot has no internet. The app asks Android to hold the hotspot as
soon as it connects over it (v0.159 b). The author re-ran the setup.

## 7. Region changes: does the DM have to act? (2026-12-10)

**Asked:** after `the region had changed back; set to "world" again` — must
the author change the region? Wants as little administration as possible.

**Answered:** no, the server does it. Offered to drop the laptop's own Wi-Fi
while the hotspot runs, and to keep the session secret across restarts.

## 8. The laptop must keep its internet (2026-12-10)

**Decided:** cutting the laptop's internet is not acceptable.

**Answered:** the card has one channel (`#channels <= 1`), shared by the
laptop's Wi-Fi and the hotspot; options: move the laptop's Wi-Fi to a 2.4 GHz
access point of the same network automatically, a USB Wi-Fi adapter for the
hotspot, or a cable. **Open:** the author has not chosen.

## 9. Still getting Android connection messages (2026-12-10)

**Asked:** look at recent commits. App v0.167 a; the logs were after the setup
was re-run. Server folder: `~/Projects/crimson-steel-aid`.

**Found:** the hold request failed at 11:16 with the tablet on the hotspot;
11:19–11:32 was the server restarting. The 11:17 screenshots never reached the
repo; the author chose to treat them as lost.

## 10. `last_seen` in devices.json (2026-12-10)

**Asked:** why `last_seen` is saved in `devices.json`, which must then be
committed or checked out all the time.

**Done:** `last_seen` kept in memory only; the file is written only when a
device is added, removed, assigned, or its user agent changes (v0.173 a).

## 11. Check the logs again: still getting the errors (2026-12-10)

**Found** (troubleshooting issue 1): the *No devices found* dialog is the
app's hold request; it never matched the hotspot on any device (Android 10 and
16), every request ending after 45 s while the device was on it.

**Done:** the request is switched off (`HotspotHold.supported`), v0.175 a.
**Open:** why Android does not match the hotspot (first suspect: the access
point's address the server sends); the 2.4 GHz / adapter choice from 8.

## 12. Keep the troubleshooting document up to date (2026-12-10)

**Asked:** update `troubleshooting_issues.md` whenever an issue in it is
addressed; add notes and the commit hash to issue 1.

**Done:** the document's header and entry format now take Status, Cause and
Fix (with commit hash); issue 1 updated with fix commit `7dbb08e` (v0.175 a).

## 13. Hotspot will not start on channel 56 (2026-12-14)

**Asked:** the hotspot card says the laptop's Wi-Fi is on channel 56 (no IR,
radar detection); check the latest commit's logs. Then: the Move button says no
access point of the network is on a usable channel (only 48 and 56); logs
pushed again.

**Found:** 56 is a radar channel (no hosting); 48 is only listen-only, which
the region "world" lifts, but the move refused it.

**Done:** the move also takes a listen-only channel and sets the region to
"world" there (troubleshooting issue 7). **Open:** whether to make the move
automatic when the hotspot starts (asked on 2026-12-14, not answered yet).

## 14. Delete log files once done with them (2026-12-14)

**Asked:** delete the log files after I'm done with them.

**Done:** deleted `device-logs/hotspot.log` (issues 7 and T-15) and the two
`20261209-111359-stumpy` screenshots (T-15); the troubleshooting entries say
they are in git history. Kept the issue 1 screenshots: issue 6, not this
thread's, still links them.

## 15. Move failed; its log lost (2026-12-14 – 2026-12-15)

**Reported:** the Move said "This computer could not reconnect on a channel it
may host on: Connection successfully activated … It is back on its Wi-Fi." The
logs pushed (`334a9f17`) and uploaded were the old log, ending 15:41:39,
without that attempt or any later one.

**Author's decision:** assume the log is lost.

**Done:** issue 7 status set to tested, did not work, cause unknown; the
re-pushed old `hotspot.log` deleted again. **Open:** how to go on with issue 7.

## 16. Move failed again; make it say why (2026-12-15)

**Reported:** the server's "did not start … channel 56" line; then the Move
failed again the same way ("Connection successfully activated … It is back on
its Wi-Fi"); then the access point list: Library on 56 (in use) and 48,
Library2 on channel 1.

**Found:** `device-logs/hotspot.log` is in `.gitignore`; after entry 14
deleted it from git, a plain `git add` skipped it, so the log is likely still
on the laptop (correction to entry 15).

**Done:** the move's error says which channel the laptop joined, or that the
region "world" did not free it; a failed write of `hotspot.log` is printed in
the server's terminal. **Open:** issue 7; joining Library2 (channel 1, 2.4 GHz)
as a workaround.
