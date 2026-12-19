# Thread log

- **Branch:** `TEMP-PRODUCTION`
- **Session:** `session_013XLu2ZvxaD79mcfuhenEdv`

## 1. Combat rework (2026-12-18)

**Asked:** keep Initiative on screen until the DM presses a Start Combat
button, so everyone sees the rolls; show each creature's Initiative roll next
to its name with *HP* and a health bar (Minor / Moderate / Major in their
colours); drop the cards closed with ✕ and the "what happened" pop-ups for one
thing on screen that the next thing replaces (History stays).

**Answers:**
1. NPC rolls show once the last player rolls; everything stays until the DM
   tablet's new **Start Combat** (the Phase pop-up's Start Combat is unchanged).
2. Both lists: the pre-combat roll board and the turn order.
3. Players see the bar, never the numbers.
4. Reuse the Combat Tracker's bar and colours.
5. Replace In play, Just happened, damage cards, toasts, the DM tablet's
   Rolled cards and the group-check cards.
6. Show the latest action or a roll under way, whichever is newer; a player
   who can roll sees that.
7. A turn ending clears it, so the screen shows whose turn it is.

## 2. Remove most approvals (2026-12-18)

**Asked:** no waiting for a target that cannot dodge (they see why); the DM
approves only Rolls (fudge, Circumstance) and a hit's effects (damage,
Threshold, Bleed…); no approval of a Spell's cast, Mana or action; actions
without rolls need no approval.

**Answers:** the DM tablet handles everything (no web-page approve controls);
a rolled outcome that is not a hit applies without the DM; every roll-less
request applies at once (Move, Retarget, Rage and other Abilities, End Rage,
Spells that roll nothing, Use, ending an active Spell, Give); the DM's own
picks (an NPC's defense, an area's creatures) stay on the DM tablet.

**Done:**
- Server: `initiative_open` on the Encounter state; `POST /api/dm/start_first_turn`
  and `/encounter/start_first_turn`; `initiative_ready`, `hp_bar` and
  `initiative_dice` in `GET /api/initiative`; `latest` (one item) replaces news,
  in-play actions and damage cards; every phone request is approved at once
  and runs on the server, its Roll held for the DM's Approve; server actions
  commit by themselves unless a hit; a target with no defense takes No defense
  at once; Move / Retarget / ending a Spell / Give apply at once.
- App: Start Combat button, HP bars and dice in both lists, the *Latest* card;
  removed the ✕ cards, damage cards and news toasts.
- Docs: `android_app.md`, `action_flow.md`, `encounter_design.md`.

**Open:** a Refill of an active Spell still goes to the DM by hand.

## 3. After the first test fight (2026-12-18)

**Asked:**
- Left-align the Initiative dice shown while Initiative is rolled.
- Skip Start Turn for a creature with no Afflictions.
- Lysander's +1 bow on the banshee read *3 Bonus + 1 success* for the
  Emotional damage: name the parts (+1 Guidance, +2 Competency).
- The hit showed 3 Bleed with no work shown: show it; no physical damage
  means no Bleed; Undead are immune to Bleed.
- "The display is not working at all, and looks terrible": rework it.

**Done:**
- Roll board dice are left-aligned (`DiceView.alignStart`).
- A turn owing no Affliction save starts by itself, as part of the End Turn
  (Back a Turn still takes it back), at the first turn, and when the DM
  names who acts (`auto_start_turn!`).
- The damage card names bonus damage *Competency* (martial Competency with a
  Feat's or Sneak Attack's raise) and *Guidance* (the weapon's +X).
- Bleed is 0 when the hit deals no physical damage; the card shows
  *Bleed N (W weapon Bleed + D damage)*.

**Open (asked):** which display to rework and how; how Undead immunity to
Bleed is recorded.

## 4. Undead immune to Bleed (2026-12-19)

**Asked:** make Undead immunity to Bleed an ability the Undead race grants.
The display rework is handled in another thread.

**Done:**
- The Undead race's existing `undead_traits` ability gains an `immunity`
  Modifier for `bleeding` (`stateful_abilities.yaml`).
- `Abilities.immunity_source` names the granted ability that gives an
  immunity. Weapon Bleed (including Rend) is 0 on an immune target, and the
  DM card reads *Bleed 0 (immune: Undead Traits)*. The DM's own Bleeding
  adjustment is not blocked.
