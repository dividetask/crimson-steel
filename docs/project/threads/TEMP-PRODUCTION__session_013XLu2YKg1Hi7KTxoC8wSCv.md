# Thread log

- **Branch:** `TEMP-PRODUCTION`
- **Session:** `session_013XLu2YKg1Hi7KTxoC8wSCv`

## 1. Spiritual Weapon strike; Special replaces Spells (2026-12-17)

**Asked:** pull and merge `temp-main`. Spiritual Weapon's channel should open an
attack roll against its target, like any attack but with the Spell's dice, the
caster's skill and the Spell's magic. Remove the Special button in combat, move
its actions into the Spells area and rename that area Special.

**Done:**
- Merged `temp-main` (no conflicts).
- Website: an aimed weapon's Target step (a single forced option) was left as a
  button, so the strike stalled before the roll. The action builder now applies
  a forced first step (`public/js/ui/actionBuilder.js`); the strike opens on
  Weapon & dice, then the target's defense. The dice, casting skill and Guidance
  were already right.
- Phone: an aimed strike offers only its own target (`not_targets`) and picks it.
- Phone: no Special group; its actions are tiles beside the Spell tiles under a
  **Special** header (Reactions off-turn when only Spells are left).
- Spec in `spec/api_strike_spec.rb`; `android_app.md` updated.

## 2. Special tiles out of combat too (2026-12-17)

**Asked:** confirm whether the Special tiles also replace the Actions cards out
of combat. **Answer:** yes. Already so since entry 1; no code change.
