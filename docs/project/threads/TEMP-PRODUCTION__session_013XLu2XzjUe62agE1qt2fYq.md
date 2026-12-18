# Thread log

- **Branch:** `TEMP-PRODUCTION`
- **Session:** `session_013XLu2XzjUe62agE1qt2fYq`

## 1. Icons for special abilities; one tile per active Spell (2026-12-18)

**Asked:** special abilities need icons like the Spells on the action panel,
in and out of combat; the buttons were drawn wrong, so combat could not be
played. Every Spell being concentrated on with actions of its own (Spiritual
Weapon's free attacks) becomes one button that opens those actions. Say which
images to make.

**Found:** the installed `v0.103.apk` was built from `21d4b` (`v0.103 a`),
before the short-row fix (`v0.103 b`, `626d213`): that APK stretched a lone
Special tile down the screen. The fix needs the next APK.

**Done:**
- Server: an Ability's special action, End Rage and Break Free carry an
  `icon` from `spell_icons.yaml`; an entry whose file is not in
  `public/spell_images/` yet gives no icon, so a new image needs no edit or
  restart.
- Server: a strike, Retarget, channel, Maintain, Stop casting and End/(conc)
  carry `tile_spell` (their Spell) and the Spell's icon.
- App: those options share one Special tile per Spell (name, icon, *Active*),
  opening onto them as cards.

**Open:** the images to make (listed in `spell_icons.yaml` under *Special
actions*); check the tiles on the Kindle and the DM tablet.
