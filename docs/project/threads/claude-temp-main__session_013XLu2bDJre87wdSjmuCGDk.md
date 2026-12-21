# Thread log

- **Branch:** `claude/temp-main`
- **Session:** `session_013XLu2bDJre87wdSjmuCGDk`

## 1. Skills screen space and recommended Skills (2026-12-21)

**Asked:** the Spot Check Skills screen (screenshot
`device-logs/20261221-135524-lysander.png`) leaves empty space between the
Skill description and Confirm: bring it down and lengthen the Skill lists.
Drop picked Skills from Recommended (back when unpicked). Investigation
recommended for Rogues, Arcana for Arcane Tricksters; Appraisal should not be
recommended to Rogues. List each Class's and Archetype's recommended Skills.
Before an Archetype is chosen, its Skills show in the Class's list as
*Skill (Archetype)*.

**Done:**
- Skills screens (New Character, level up, Spot Check): the description box is
  as tall as its text (at most 30% of the screen); the lists take the rest.
- Recommended drops a trained Skill (a Set Skill stays, for another subject).
- Appraisal off the Rogue list (Investigation was already on it).
- `Recommended Skills` takes Archetype keys too; first lists, proposed from
  each Archetype's aligned Skills and summary: Berserker / Weretouched
  Barbarian / Ranger Endurance, Bloodrager Evocation, Scoundrel and Paladin
  Athletics + Intimidate, Mountebank Disguise, Loremaster Investigation,
  Mystic Theurge Arcana + Lore, Prophet Perform (Oratory), Inquisitor
  Intimidate + Investigation, Gravewarden Perception, Arcane Trickster Arcana,
  Poisoner Craft (Alchemy).
- The Skills question names the character's Archetype (`archetype`); with one,
  its list joins the Class's; without, each Archetype's Skill the Class
  doesn't recommend shows tagged with its name.

**Open:** the author to review the Archetype lists, and Evocation on the Rogue
list.
