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
