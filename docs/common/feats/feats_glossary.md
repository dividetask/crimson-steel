# Feats — Glossary

Defines the vocabulary used by `feats_design.md`. *(configurable)* values come from `feats_config.yaml`. Terms shared with other concepts ([Tier](../common_glossary.md), Skill, Prowess, Combat Pool) are defined there, not here.

## Feats

**Feat**: A permanent benefit a Creature chooses once, when a Feat Slot is filled. A Feat is roughly as strong as a single benefit from raising an Attribute by {{Feat Power Attribute Equivalent}}, or a single benefit of a +{{Feat Power Item Equivalent}} Item. *(configurable: Feat Power Attribute Equivalent, Feat Power Item Equivalent)*

**Feat Slot**: One empty choice a Creature has earned and not yet spent. Each Slot records where it came from (its Source) and which Feat List it chooses from.

**Feat Grant**: An ability granted by a Race, Class level or Skill that gives a Creature one or more Feat Slots. A Race that gets no starting Feat has no Feat Grant. *(configurable: Default Feat Grant Count)*

**Source**: What gave a Feat Slot: a Race, a Class level, or a Skill threshold.

**Feat List**: The set of Feats a Slot may choose from. Each Source names its own.

## Kinds of Feat

**Generic Feat**: A Feat that is not tied to a Skill. Racial Feats are Generic Feats.

**Racial Feat**: A Generic Feat belonging to a Race. A Slot that allows any Generic Feat may take another Race's Racial Feat. A Race's list may also name a Skill Feat, such as Armor Proficiency.

**Skill Feat**: A Feat tied to a Skill. A Skill's threshold offers it, and a Feat taken from that Slot is used only with that Skill.

**Rank**: In Feat text, as in Spell text, the Ability Rank: your ranks in the Skill used (see Ability Rank in [abilities_glossary.md](../abilities/abilities_glossary.md)). "Rank minutes" is your rank in minutes.

**Magical Feat**: A Feat that changes Spells. A Magical Skill offers it, and so does a magic Class's Feat Slot, which is one more Slot of its casting Skill.

**Metamagic Feat**: A Magical Feat that changes how a Spell is cast, at the price of a concentration check.

**Ritual Magic Feat**: A Feat for Spells cast as Rituals. The Magical Skills and healing offer them.

**Ritual Casting**: The Ritual Magic Feat that lets its holder cast its Bound Skill's Spells as Rituals. A Cleric's Sacred Rites does the same for Invocation without a book.

**Magical Skill**: A Skill that casts Spells and earns Magical Feats and Ritual Magic Feats: arcana, restricted magic, evocation, invocation, druidic and each perform skill.

**Bound Skill**: The Skill a held Feat is used with: the Skill whose Slot it was taken from. A Bard's Class Slot is bound to one trained perform skill, picked when the Feat is taken. A Feat from a Race Slot has none.

**Pending Feat**: A Feat that is written but not yet in play. No Slot offers it.

**Martial Feat**: A Feat offered by ranks in the martial skill.

## Choosing

**Prerequisite**: A condition a Creature must meet to take a Feat: an Attribute minimum, or another Feat. Checked when the Feat is taken. *(configurable: Default Attribute Prerequisite)*

**Repeatable Feat**: A Feat that may be taken more than once for the same Bound Skill. Some require a different Choice each time.

**Skill Bonus Prerequisite**: A Feat's minimum Competency (Prowess) bonus in a Skill (Training and Focus never count), needed to take the Feat and to use it on a Spell.

**Inactive Feat**: A held Feat whose Prerequisites are no longer met. It keeps its Slot and gives nothing until they are met again.

**Feat Choice**: A selection made when taking a Feat (a weapon group, a spell, a school). Recorded with the Feat.

**Temporary Feat**: A Feat gained because an effect lets a Creature act as though it had more ranks in a Skill. Its Feat Choice is locked in; the same Choice is made every time the ranks are regained.

**Feat Category**: A grouping inside a Skill's Feat List (for the martial skill: General, Active Attack, Passive Attack, Active Defense, Passive Defense).

**Concentration Check**: Defined in Abilities. Metamagic Feats require one.

**Skill Ranks Per Feat**: Ranks in a Skill for each Feat that Skill grants. *(configurable)*
