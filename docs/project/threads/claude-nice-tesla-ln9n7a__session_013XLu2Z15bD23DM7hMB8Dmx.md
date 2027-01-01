# Thread log

- **Branch:** `claude/nice-tesla-ln9n7a`
- **Session:** `session_013XLu2Z15bD23DM7hMB8Dmx`

## 1. Character sheet: Ability Damage (2026-12-16)

**Asked:** an Attribute with Ability Damage gets a red asterisk on the
character sheet and shows its value less the damage. With the *Conditions
Display* pending issue (`pending_issues/001-conditions-display/`), Olga has 5
Strength damage but still showed Strength 20, and her Conditions list showed
the 3 Moderate Strength damage but not the 2 Minor. Only Minor HP damage is
left off the Conditions list, not Minor Ability Damage.

**Done:** `CreatureSheet.build` carries `attribute_damage` (all Severities
summed). The app's sheet (`GET /api/sheet`) sends the score less it, so the
existing red `*` and the `- N damage` part show (Olga: Strength 15, Charisma
9). The website sheet's grid shows the value less the damage with a red `*`,
and the popup breakdown ends `− N damage`. The Conditions list adds Minor
Ability Damage. Docs: `android_app.md` → Sheet, `creatures_minimal_stub.md`
(v0.274 c).

**Open:** the damage changes the shown score only; Checks, Saves, HP and Mana
still use the undamaged Attribute (asked).

**Note:** this checkout's local branch had 7 commits the remote had replaced
(the Issue 7 hotspot work under other commits); merged the remote keeping its
tree.

## 2. Ability Damage lowers the score everywhere (2026-12-16)

**Asked:** Ability Damage lowers the Attribute itself, so Checks and Saves
follow, and can lower Mana Max, cutting Current Mana when it is above the new
max.

**Answers:** Constitution damage lowers max HP; HP is stored as damage, so
remaining HP drops with it and comes back when healed. Mana cut by a lowered
Mana Max does not come back when the damage heals (option b). Charisma damage
lowers the Toxicity Threshold; Toxicity Damage comes only from gaining
toxicity while above it, so there is no spiral (the existing formula already
works that way).

**Done:** the Accessor takes Ability Damage off every Effective Attribute
(floor 0); `undamaged_attributes` / `scored_attributes` keep the undamaged
scores for the at-zero and death checks. New Conditions state
`mana_max_lost` and *Follow Mana Max*, run whenever Mana Max is read: Current
Mana is kept, capped at the new max. The sheet now shows the score as is,
with the red `*`. Docs: `creatures_design.md` → *Effective Attribute
Computation* step 5a, `conditions_design.md` → Ability Damage, Mana,
*Follow Mana Max*, Death Threshold; `creatures_minimal_stub.md` (v0.276 a).

**Note:** a lowered max HP also lowers the HP death limit
(Death Multiplier × max HP).
