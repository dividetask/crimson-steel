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

## 3. NPCs tablets (2026-12-17)

**Asked:** a new Status-page choice for tablets, **NPCs**: the tablet controls
every NPC / monster in combat, without DM information.

**Answers:** (1) every non-player Combatant; (2) everything as for a player
Character: its actions go to the DM for approval; (3) it sees its NPC as a
player sees their Character (full status, Sheet); (4) with a DM tablet,
whichever answers first; (5) the DM starts each NPC's turn (read from "yes"
to an either/or: as for a player Character); (6) a waiting screen out of combat.

**Done:**
- `npcs` mark on a device record (`DeviceRegistry#assign_npcs`), the **NPCs**
  choice and *NPCs* label in the Status page's device table.
- It plays every non-player Combatant's Creature while combat lasts, with the
  Shared tablet's picker (`shared` in `/api/hello`, by tracker name), so the
  app needs no change. Its own row is not redacted.
- `claimed_combatant?` gives the NPCs to it while it was heard from in the last
  90 seconds; the DM tablet still answers them too. Initiative rolls on it.
- `spec/npcs_tablet_spec.rb`; `device_assignment.md` → *NPCs tablets*.

## 4. Spot check Skills for Cottonballs (2026-12-17)

**Asked:** flag Cottonballs to spot check Skills.

**Done:** `skills` added to Cottonballs' `metadata.spot_check` in
`data/creatures_data_pcs.yaml`, beside the pending `spells`.

## 5. Spiritual Weapon's free attack held back by Main Actions (2026-12-17)

**Asked:** Standard Spiritual Weapon's free attack needs no Main Action, but
the concentration entry shown said Main Action and refused once none were left.

**Found:** the phone's strike, *Standard Spiritual Weapon (channel)*, was
already a Free action while the free attack is left. The separate
*Standard Spiritual Weapon (conc)* tile (ask the DM to end it) was a Main
Action, so it was blocked, and it read like the attack.

**Done:** that entry now reads *End: Standard Spiritual Weapon* for a Spell
that strikes, and is a Free action (ending a Spell takes no action); a
Reservoir Spell's *(conc)* stays Main (a Refill is). Own turn only.
Spec in `spec/api_strike_spec.rb`; android_app.md, action_flow.md updated.
