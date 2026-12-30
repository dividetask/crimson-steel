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

## 7. Initiative board, map at Start Combat, DM steps in, one fudge ask (2026-12-16)

**Asked:** (1) while players roll Initiative, show the rolls so far first to
last (name, then dice), re-ordered as each rolls, and under them who has not
rolled with greyed dice, one per die; (2) Start Combat asks for the Map, with
*No map*; (3) approving a no-roll cast's Mana / dice reads *Approve Changes*,
not *Approve rolls*; (4) Standard Spiritual Weapon's free attack was not
offered in the round it was cast; (5) the DM tablet may act on the current
player's turn with the player's options; (6) Lysander's Bow attack: the DM was
asked approve + fudge, then fudge again (with the Wrathful dice), Lysander
could roll before the DM answered, Approve after a Circumstance did nothing,
and after Cancel the target's Dodge 2 stuck; (7) Initiative and whose turn
always on top, the rolls under it.

**Answers:** (1) the tablets only; the rolls are public, so every tablet
shows them; (2) the DM tablet only; (3) yes; (5) the player's tablet can still
act, the DM only steps in when needed; (6) keep the request's Approve, but
with no fudge when it is not approving a roll; ask the fudge once; no rolling
until fudge and Circumstance are answered; Cancel must clean up.

**Done:**
- `initiative_board` in `GET /api/initiative` (player and DM): rolled first
  to last, then the rest with `dice_count`; drawn under the *Waiting for:* line.
- Start Combat pop-up: **Map** (every Map, *No map*); `map_id` in
  `POST /api/dm/phase`.
- *Approve Changes* when the action has no Roll.
- The DM tablet plays the acting Combatant on a player's turn too
  (`dm_actor`), and answers that player's steps (`dm_prompt_ids`).
- The tablet's Approve of an action sends `hold`: the requester's Roll stays
  locked; fudge and Circumstance are asked only on a locked Roll, with its
  Approve. A cancelled flow tells the DM's page, which closes the pane
  (Change) instead of starting a new action from the old builder; a builder
  reused for a new request starts over.
- Initiative section moved to the top of the Initiative screen.
- Specs in `spec/dm_tablet_spec.rb` and `spec/initiative_rolling_spec.rb`;
  android_app.md, device_assignment.md and action_flow.md updated.

**Open:** (4) not reproduced: a committed Standard Spiritual Weapon cast offers
its free strike at once on the server; asked the author how it was cast and on
which tablet it was missing.

## 8. Spiritual Weapon's strike activated like a channeled Spell (2026-12-17)

**Asked:** the free attack of Spiritual Weapon should be an option like a
channeled Spell: used once per turn (or as many as the Spell offers), but
activated like any other channel.

**Answers:** (1) move it into the Spell group; (2) the Main Action strike too;
(3) once per turn, not per round; (4) the tablets and the website.

**Done:**
- Tablets: the strike reads *Standard Spiritual Weapon (channel)* and is in
  the Spell group, under its Tier (a Free action while a free attack is left,
  a Main Action after).
- Website: the Cast builder lists it with the Spells (*(channel) (free)*);
  picking it opens the Spell's Active Spells pane and presses Attack.
- Free attacks are counted per the caster's turn (`free_attacks: { per_turn: }`
  in spells.yaml, descriptions say *per turn*); free blocks stay per round.
- Specs in `spec/encounter/spiritual_free_uses_spec.rb` and
  `spec/api_strike_spec.rb`; encounter_design.md, abilities_design.md,
  turn_action_stub.md, action_flow.md and android_app.md updated.

Settles the open item of entry 7 (4): the strike was in the Melee group,
not with the Spells.
