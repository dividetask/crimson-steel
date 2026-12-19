# Proficiencies — Glossary

Defines the vocabulary used by `proficiencies_design.md` and `proficiencies_tests.md`. Proficiencies owns the canonical Skill catalog and the rules that translate a Creature's training into the integers dice resolution consumes. *(configurable)* values come from `proficiencies_config.yaml` and `skills.yaml`.

## Skills

**Skill**: A category of training listed in the Skill catalog. Each Skill has an attribute and a description.

**Set Skill**: A group of skills that share an Attribute and common theme.

**Set Skill Prefix**: The first words shared by all Skills in a Set Skill.

**Skill Category**: A named group of Skills a character is offered to roll outside combat, such as Observation or Knowledge.

**Defined Skill**: A Skill of a Set Skill that the catalog names and describes, such as Lore (History). A Set Skill may hold others that it does not name.

**Merged Skill**: A former Skill that is now part of another. Whoever trained it has the other Skill instead.

**Skill Use**: One kind of task a Skill is rolled for, such as Survival's tracking. Every Check with a Skill falls under exactly one of its Uses.

**Open Use**: A Use the player names where a Skill has no fixed list: one kind of item for a Craft, one game, one subject of a Lore, one instrument, song, story or act of a Perform.

**Magical Use**: A Use every Magical Skill has besides its own: spellcasting, concentration, rituals and reading magic.

## Ranks and Prowess

**Attribute Baseline**: The attribute value that adds nothing to Prowess. An attribute's contribution is counted from it: above it adds, below it takes away. *(configurable, default {{Attribute Baseline}})*

**Attribute Contribution Divisor**: Divisor applied to an attribute's distance from the Attribute Baseline before it folds into Prowess. The same divisor applies to every Skill. *(configurable, default {{Attribute Contribution Divisor}})*

**Attribute Contribution**: The contribution the driving attribute makes to Prowess: its distance from the Attribute Baseline, divided by the Attribute Contribution Divisor and rounded down. Negative for an attribute below the Baseline.

**Non-Proficiency Penalty**: Penalty applied to Skill Checks for Skills a Creature has no Proficiency Ranks in. *(configurable, default {{Non-Proficiency Penalty Value}})*

**Attribute Check**: A Check on an Attribute alone, for a task no Skill covers. Its Prowess is the Attribute Contribution, with no ranks and no Non-Proficiency Penalty.

**Direct Prowess**: A Creature's Prowess in a specific Skill which does not account for Prowess in Skills that can be Substituted for the relevant Skill.

**Substituted Prowess**: A Creature's Prowess in a Skill that can be substituted for the relevant Skill.

**Proficiency Prowess**: A Creature's Prowess for a Skill when accounting for Direct Prowess and Substituted Prowess.

**Competency Modifier**: The bonus or penalty a Skill's Roll carries from Prowess, Training and Focus: the Prowess bonus or penalty, the best Focus bonus from Feats, and the worst Training penalty (untrained, or a weapon or shield without proficiency). Training bonuses ride the Roll as their own entries.

**Competency**: The sum of a Creature's Prowess, Training and Focus bonuses with a Skill. Three Bonus Types, so they stack with each other.
