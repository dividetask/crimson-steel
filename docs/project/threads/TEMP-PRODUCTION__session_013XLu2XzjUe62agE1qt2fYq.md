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

## 2. Review of the icon sheet (2026-12-18)

**Asked:** whether a 20-icon sheet looked good (rows 1–2 the Abilities, rows
3–4 others).

**Done:** answered: the subjects fit, but the icons are framed and bright
where the spell icons are transparent and muted; End Rage had none; rows 3–4
are not needed for the Abilities. Nothing changed.

## 3. End Rage shares Rage's icon (2026-12-18)

**Asked:** End Rage uses Rage's icon in another colour, and other Abilities
follow the same pattern.

**Done:** an `End <Ability>` action with no icon of its own gets the
Ability's icon and `icon_ended`; the app shows it greyed. `end_rage.png` is
off the list.

**Open:** grey is a first pick of colour; the author may want another.

## 4. Grey kept (2026-12-18)

**Asked:** "Yes" to keeping grey for an ended Ability's icon.

**Done:** nothing changed; grey stays. Settles item 3's open question.

## 5. Second icon sheets (2026-12-18)

**Asked:** two more sheets, unlabelled: 20 new icons, and the 20 earlier ones
remade in muted gold without frames.

**Done:** answered: the remade Abilities match the spell icons; both sheets
are JPGs on white, so the icons need a transparent background; Break Free
looks like Cleanse's broken chains. Asked what the first sheet is for: not
answered.

## 6. The author exports the icons (2026-12-18)

**Asked:** "I'll export them": the author makes the transparent PNGs.

**Done:** nothing. They go in `public/spell_images/` under the names in
`spell_icons.yaml` → *Special actions*.

## 7. Sort the exported icons (2026-12-18)

**Asked:** look at the 40 icons the author cut into `spell-icons/` (with
`bin/split_sheet.rb`), rename and move them to the right folder, delete those
too like existing icons, pick the best for each Ability and say which fit
badly.

**Done:**
- `split_sheet.rb` cleared every near-white pixel, punching holes in bright
  centres (the sun, a flame, the lantern). It now floods from the tile's
  corners. The icons were cut again from the sheets the author posted, except
  the lute, grappling hook and bear trap, whose enclosed white the flood keeps.
- 21 kept in `public/spell_images/` under picture names; the 10 Abilities
  mapped in `spell_icons.yaml`. 19 deleted as near-duplicates (bow, potions,
  spiral, silenced bell, lightning, winged boot, rune shield, anvil, skull key,
  campfire, compass, horn, hourglass, crown, lantern, chalice, feather,
  padlock); `spell-icons/` removed.
- Weak fits reported: Magical Performance (lute, as Rending Chord), Winning
  Smile (mask, like Hideous Laughter), Unflinching Gaze (one more eye, like
  Omen's), Break Free (chains, like Cleanse).
