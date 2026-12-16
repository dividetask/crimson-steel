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
