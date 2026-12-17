# Thread log

- **Branch:** `claude/nice-tesla-ln9n7a`
- **Session:** `session_013XLu2caohgoBf5gUG72ArE`

## 1. Find the weapon groups (2026-12-16)

**Asked:** search the other branches and the crimson-steel-rules repo for a
commit that listed the weapon groups and which weapon is in each.

**Done:** the only list the author wrote is in crimson-steel-rules
`docs/core-rules/SKILLS.md` (commit `8849486`, 2026-03-20, branch
`temp-branch`): eleven weapon-skill groups, with no weapons assigned. Its
`weapon_skill_list` in `game-rules.json` exists in no commit. The list on
`tesla-f177023d` was the agent's own proposal of 2026-12-10, not the
author's. crimson-steel-online was not searched.

## 2. Migrate the groups and assign the weapons (2026-12-16)

**Asked:** bring the groups into this project and assign the weapons as
makes most sense.

**Done:** `Weapon Groups` in `equipment_config.yaml` holds the eleven
groups (Axes, Heavy Blades, Light Blades, Bows, Flails, Hammers, Monk
Weapons, Natural, Polearms, Spears, Thrown Weapons); every catalog weapon is
in at least one. Crossbows are in Bows (no crossbow group); Sling and the
`thrown` tag are Thrown Weapons; Unarmed and Quarterstaff are Monk Weapons.
The table is in `equipment_design.md` → *Weapon groups*. The specs use the
real groups.

**Open:** Polearms has no weapon in the catalog. Weapon Focus, Weapon
Specialization and Weapon Training stay pending until the author approves
them (feat_review.md). The rules repo also makes each group a weapon skill
that Fighters gain ranks in; not built.

## 3. Long sword is a Light Blade; the weapon Feats go live (2026-12-17)

**Asked:** move Long sword to Light Blades (the rest of the assignment is
approved) and implement the Feats that waited on the weapon groups.

**Done:** Long sword is in Light Blades. Weapon Focus, Weapon
Specialization and Weapon Training are no longer pending: the Martial Feats
Slots offer them, and the Attack builder already applied them. The sheet's
Actions rows now add them and the proficiency penalty too, as the Attack
builder does. The specs use the real groups.

**Open:** Weapon Training's "weapons of a race" and "one exotic weapon" are
not defined; it offers a group or any one weapon. Polearms has no weapon.
