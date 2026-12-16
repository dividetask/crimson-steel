# Thread log

- **Branch:** `claude/nice-tesla-ln9n7a`
- **Session:** `session_013XLu2aSYZUSxnj7DzCtVAN`

## 1. Combat encounters walkthrough (2026-12-15)

**Asked:** walk through combat encounters and fix issues:

1. Two Trolls added on the website were named Troll 3 and Troll 4 — why?
2. After Start Combat on the website the DM tablet read *Waiting for the DM*;
   it should read *Waiting for: Olga, Lysander, and Stumpy*. Player tablets
   should not say *Waiting for the DM* while players roll Initiative.
3. Initiative dice should not have a green (or any) border: no success or
   failure.
4. Rolling Initiative on a shared tablet does not let the author hide the dice.

**Done:**

- (2) `initiative_waiting` (names still to roll on a tablet) in both
  `GET /api/initiative` payloads; the app's line reads *Waiting for: …* while
  it is non-empty, on the DM tablet and the players'. The DM tablet's
  *Players rolling Initiative* title is gone (the line says it); Roll All stays.
  Spec in `spec/initiative_rolling_spec.rb`; `android_app.md` updated.
- (3) `DiceView.neutral`: no result border or number colour; the Roll
  Initiative card uses it.
- (1) Explained, no change: numbering counts every Creature not deleted
  (`encounter_naming.md`), so Troll 1 and 2 from an earlier fight still exist.

**Open:** (1) whether numbering should change; (4) what "hide the dice" means —
asked the author.

## 2. Roll Initiative as a button, not a card (2026-12-16)

**Asked:** (1) Troll numbering is fine — no change. (4) The problem was that
the Roll Initiative card could not be closed. Remove the card: before the first
turn rolling Initiative is the only action, so put a **Roll Initiative** button
on the screen like other buttons; it throws the dice over the screen like
combat rolls, then shows the results below the *Waiting for:* line. That also
lets players use Free actions before rolling.

**Done:** `InitiativeRollCard` deleted. The Initiative screen shows the button
under *Waiting for:* while `initiative_roll` is set; rolling throws the dice on
the dice table (`RollTable.Zone.neutral`: no border or number colour). New
`initiative_rolled` in `GET /api/initiative` (this tablet's rolled dice while
others still roll) shows them under the line. Spec and `android_app.md`
updated.

## 3. Initiative screen before the first turn; Threshold reckoning (2026-12-16)

**Asked:** no *Waiting for …* on a player's tablet before it has rolled; no
*Nobody's turn yet* and no Round before Initiative is rolled; after rolling,
smaller dice under *Olga rolled XX21 for Initiative*. When confirming damage,
the Threshold shows its formula after the box.

**Done:** the line shows only once the tablet has nothing left to roll; the
Initiative header and turn card are hidden while nobody is acting (History
stays); rolled dice at 10 a row with the title (`string` added to
`initiative_rolled`). Threshold: *8 weapon + 2 Damage Resilience* after the box
on the website's damage screen and on the DM tablet's damage card
(`threshold_math`; *set; was …* once changed). Specs and docs updated.

## 4. Phase button; Roll Initiative for Players; empty player screen (2026-12-16)

**Asked:** a way to start combat from the tablet — a Phase button to the left
of History; the DM tablet's Roll All reads *Roll Initiative for Players*; the
players' Initiative screen is empty, with no Roll Initiative button.

**Done:** DM tablet: **Phase** pill left of every History pill (opens the
existing Phase list; Combat → Start Combat with the fudge pop-up). Roll All
renamed. The empty screen could not be reproduced: replaying Start Combat
from the website on a copy of `data/devices.json` and `data/encounter_data.json`
gives the shared tablet `initiative_roll` for all four Characters. The app now
writes its Initiative state to the debug log while nobody is acting.

**Open:** asked the author for a screenshot (gear → send) of the empty screen
taken with the new APK.

## 5. Empty Initiative screen: screenshot sent (2026-12-16)

**Asked:** the author sent the screenshot of the empty Initiative screen.

**Found:** History sat at the bottom of the screen: the blank spacer that
replaced the Round header before the first turn was a bare View with
wrap-content height, which takes all the height it is offered, so the Roll
Initiative button was pushed off the screen.

**Done:** the spacer is zero height; the same spacer under a DM result line's
box fixed too. Screenshot deleted.

## 6. Silence: a creature (with a save) or a point (no save, no dice) (2026-12-16)

**Asked:** Silence grants a save only when aimed at a creature; aimed at a
point there is no save and no dice. Casters need the option to pick a point.

**Answers:** (1) aimed at a creature, only that creature saves; a made save
negates the whole Spell (no Area), a failed one silences it and the Area
follows it; nobody else in the Area saves. (2) Mana is always paid; a Spell
needing no roll spends the minimum Combat Pool dice; creatures caught in or
entering the Area get no save. (3) A data option, not Silence by name; other
Spells may offer an object instead of a point, handled the same way. (4) On
the website, the DM tablet and the players' tablets.

**Done:** `alt_target: point | object` (abilities_design.md); Silence has
`point`. Such a Spell is listed twice: aimed at a creature (Target: the
creatures, Wisdom save; no Zone when it saves) and *Silence (at a point)*,
key `Silence@point`: no roll, Action Minimum spent, placed on the map, no save
rolls (`claim_alt_aim!` on the server; the builder skips the area save rolls).
Phone: the second entry with `target: point`. Spec `spec/encounter/alt_target_spec.rb`;
encounter_design.md and android_app.md updated.

**Open:** Silenced still stops nothing, and creatures entering a Zone still
get its on-enter Effect only by hand (open_items.md; encounter_design.md →
Area Spells place a Zone).
