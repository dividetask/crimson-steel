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
