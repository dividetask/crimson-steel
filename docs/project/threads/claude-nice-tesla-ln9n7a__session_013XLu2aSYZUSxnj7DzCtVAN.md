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
