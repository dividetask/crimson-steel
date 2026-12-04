@chapter 6 Feats

# Feats — Design

A Feat is a permanent benefit a Creature chooses when it earns a Feat Slot. This document defines how Slots are earned, which Feats a Slot may choose from, what a Feat may require, and how a choice is recorded. It does not list the Feats themselves; the catalog is written after the first Feats are play-tested.

Sibling concepts:
- **Creatures** owns Race and Class; it reads the Feat Grants they give.
- **Proficiencies** owns Skills and ranks; a Skill's rank thresholds produce Feat Slots here.
- **Abilities** owns what a Feat does once taken (Modifiers, Talents, Spells).

## What a Feat is

@player
A Feat is a permanent choice that makes your character better at something. You take a Feat once, when you earn the chance to, and keep it for good. A Feat is worth about one benefit from raising an Attribute by {{Feat Power Attribute Equivalent}}, or a single benefit of a +{{Feat Power Item Equivalent}} Item. It is meant to be a meaningful choice, not a large one.

@implementation
A Feat is a Catalog entry with a name, a description, an optional Prerequisite list, a Repeatable flag, an optional Feat Choice, and the Modifiers, Talents or Spells it grants. The power guideline is a review aid for authors; the engine never evaluates it.

## Earning Feats

@player
You earn Feat Slots from three places:

- **Race.** Most races give a Feat when you create your character. A race that gives no Feat says so by not granting one.
- **Class.** Some classes give a Feat at set levels.
- **Skills.** You earn one Feat for every {{Skill Ranks Per Feat}} ranks you have in a Skill. Base Attack Bonus counts as a Skill for this, so it earns Feats the same way.

Each Slot is filled from a list that depends on where the Slot came from, described next.

@implementation
Every Slot has a Source and a Feat List. Sources:

- **Race:** the Race grants a Feat Grant ability. A Race without that ability has no starting Slot; absence is not an error, and a Race never gets a Slot by default.
- **Class level:** the Class advancement table lists a Feat Grant at that level.
- **Skill:** a Skill produces `floor(Ranks / Skill Ranks Per Feat)` Slots in total. Ranks that make the count rise are the only trigger; later ranks never remove a Slot. Base Attack Bonus is evaluated as a Skill, with its ranks equal to its value.

A Feat Grant gives `Default Feat Grant Count` Slots unless it names another count. A Slot is spent by choosing one Feat from its list; an empty Slot is kept until spent. The Slot records its Source so the sheet can show where each Feat came from.

## Feat Lists

@player
Each Slot says which Feats you can choose from:

- A **Race** names the Feats its Slot offers. A race that lets you pick "any Generic Feat" lets you take any Feat that is not tied to a Skill, including another race's Feats.
- A **Skill** names the Feats it offers as you gain ranks. Skill Feats only improve that Skill.
- A **Class** names the list for each Feat it grants, such as a combat Feat or a performance Feat.

You must meet a Feat's Prerequisites to take it.

@implementation
A Feat List is one of:

- **Named list:** an explicit set of Feat names, owned by the Feat Grant that uses it.
- **Any Generic Feat:** every Generic Feat, Racial Feats of every Race included, excluding Skill Feats.
- **Skill list:** the Skill's offered Feats.

The Feats concept owns every list and every Feat Grant's definition; Race, Class and Skill data refer to a Grant by name. A Feat on the list is selectable only when its Prerequisites are met.

## Prerequisites

@player
Some Feats have Prerequisites. You must meet them when you take the Feat. There are two kinds:

- **Attribute.** "Requires {{Default Attribute Prerequisite}}+ Dexterity" means your Dexterity must be at least {{Default Attribute Prerequisite}}.
- **Feat.** Another Feat you already have. Weapon Specialization requires Weapon Focus.

@implementation
Prerequisites are evaluated against the Creature at the moment the Feat is taken: its current Attribute scores (Racial, Tier and Inherent bonuses included) and the Feats it already has. An Attribute Prerequisite without its own value uses `Default Attribute Prerequisite`. A Feat's Prerequisites are all required.

## Repeatable Feats and Choices

@player
Most Feats can be taken only once. A Feat that can be taken again says so. Some Feats ask you to make a choice when you take them, such as a weapon group or a spell. A Feat that asks for a choice and can be taken again needs a different choice each time unless its description says otherwise.

@implementation
A Feat Choice is stored with the Feat on the Creature. A Repeatable Feat with a Choice rejects a duplicate Choice. A Repeatable Feat without a Choice stacks according to its Modifiers' own rules; per-Type stacking applies, so equal Bonus Types do not add. A Feat that depends on another Feat's Choice (Weapon Specialization on Weapon Focus) must name the same Choice.

## Skill Feats

@player
Skill Feats belong to one Skill and only affect that Skill. The five Magical Skills — arcana, druidic, healing, magical performance and restricted magic — each earn Feats, and each Feat only affects Spells cast with that Skill. Some Classes give extra Feats that affect all of your Spells.

If an effect lets you act as though you had more ranks in a Skill, you gain any Feat those ranks would give. You choose the Feat when you gain it, and for as long as the effect lasts. If you gain those ranks again, you must make the same choice.

@implementation
A Skill Feat's effects are filtered by the Skill that granted it. For a Magical Skill, a Spell's Skill Feats are those taken through the Skill used to cast it. A Temporary Feat is added for the duration of the granting effect and removed when it ends. Its Feat Choice is stored on the Creature against the effect so a later re-grant reuses it.

## Metamagic Feats

@player
Metamagic Feats change how you cast a Spell. Using one or more Metamagic Feats means spending an extra action concentrating on the Spell before you cast it. The concentration check has a success threshold equal to the number of Metamagic Feats you are using plus the Tier of the Spell. If you fail it, the Spell and its mana cost are lost.

@implementation
Metamagic Feats are Skill Feats of Magical Skills. Threshold = `number of Metamagic Feats applied + Spell Tier`, with Tier 0 treated as 0.5 (the check threshold uses the resulting value). The concentration action is spent before casting. A Metamagic Feat that removes the need for the concentration action does so by its own rules. Casting cost increases are defined per Feat.

## Base Attack Bonus Feats

@player
Base Attack Bonus Feats come in five groups: General, Active Attack, Passive Attack, Active Defense and Passive Defense. Active Feats are things you choose to do; Passive Feats are always on. Bonuses of the same type do not stack, and only the highest applies.

@implementation
The five groups are labels used by the Feat List of the Base Attack Bonus Skill. A Class may grant additional Feats from one group by naming that group as a Feat List (a Class's combat Feat is a Base Attack Bonus Feat Slot).

## Granted abilities

@implementation
Existing Modifier entries named `bonus_feat`, `bonus_racial_feat_halfling`, `bonus_racial_feat_gnome`, `performance_feat` and `combat_feat` are the earlier placeholders for Feat Grants. This concept replaces them: each becomes a Feat Grant with a list, and `casting_feat` (named by the Cleric) becomes one too. Until the catalog exists they remain placeholders.

## Responsibilities

@implementation
**Owned by Feats:** Feat Slots, Feat Grants, Feat Lists, Prerequisites, Repeatable and Choice rules, Temporary Feats.

**Not owned here:** what a Feat does (Abilities and Conditions), Skill ranks (Proficiencies), a Race's or Class's other abilities (Creatures), spending the concentration action (Encounter).
