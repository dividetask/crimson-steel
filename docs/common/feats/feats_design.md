@chapter 8 Feats

# Feats — Design

@player
A **feat** is a permanent benefit you choose. You gain feats from your race, from your class, and one more for every {{Skill Ranks Per Feat}} ranks in a skill.

@implementation
A Feat is a permanent benefit a Creature chooses when it earns a Feat Slot. This document defines how Slots are earned, which Feats a Slot may choose from, what a Feat may require, and how a choice is recorded. It does not list the Feats themselves; the catalog is written after the first Feats are play-tested.

Sibling concepts:
- **Creatures** owns Race and Class; it reads the Feat Grants they give.
- **Proficiencies** owns Skills and ranks; a Skill's rank thresholds produce Feat Slots here.
- **Abilities** owns what a Feat does once taken (Modifiers, Talents, Spells).

## Feat slots

@player
Each feat you gain is a **feat slot**, which you fill with one of the feats it offers.

- **Race.** Your race names the feats its slot offers (Chapter 5). A feat from it has no bound skill.
- **Class.** Your class table shows its slots (Chapter 6). A combat feat slot is a slot of martial. A magic class’s slot is one more slot of its casting skill, offering the feats that skill offers; a Bard picks one trained perform skill for it.
- **Skill.** Every {{Skill Ranks Per Feat}} ranks in a skill, martial included, earn a slot of that skill. Each member of a set skill counts its own ranks. Saves earn no slots.

A feat taken from a skill’s slot is bound to that skill, its **bound skill**, and works only with it.

*Example.* A Cleric earns a slot from invocation and another from arcana. She takes Silent Spell with the first and Still Spell with the second. She casts invocation spells without speaking and arcana spells without gestures, never the other way round.

## Prerequisites

@player
You must meet every prerequisite of a feat to take it.

- **Attribute.** Your effective attribute must be at least {{Default Attribute Prerequisite}}, unless the feat gives another number.
- **Skill bonus.** Your competency (prowess) bonus in the feat’s bound skill must be at least the number given. To use the feat on a spell, the skill you cast the spell with must give that bonus too.

If you stop meeting a prerequisite, the feat is **inactive**: it keeps its slot and does nothing until you meet the prerequisite again. A feat that requires an inactive feat is inactive too.

@implementation
Prerequisites are checked when the Feat is taken and again whenever the Creature's Attributes or Feats change. A Feat whose Prerequisites are no longer met is **inactive**: it stays on the Creature, with its Slot spent, but grants nothing until the Prerequisites are met again. An Attribute Prerequisite without its own value uses `Default Attribute Prerequisite`. Attribute scores include Racial, Tier and Inherent bonuses. All of a Feat's Prerequisites are required. A Feat that requires another Feat is inactive while that Feat is.

A Feat with `minimum_skill_bonus` has a Skill-bonus Prerequisite: the Skill that offers it must give at least that Competency (Prowess) bonus when the Feat is taken; Training and Focus never count, and a Slot stays unspent until it does. When applied to a Spell, the Feat is inactive for that Spell if the casting Skill gives less than the minimum.

## Taking a feat again

@player
You may take a feat once for each bound skill, and a **repeatable** feat as often as you like. A repeatable feat that asks for a choice, such as a weapon group or a spell school, needs a different choice each time, unless its entry says otherwise.

## Spells from feats

@player
A feat that teaches you a spell gives it as a spell-like ability (Chapter 12). Unless the feat says otherwise, it costs its normal mana and uses none of your spell points or arcane study points. A familiar’s spells cost twice their normal mana.

@implementation
A Spell granted by a Feat is a spell-like ability, defined in Abilities ([abilities_design.md](../abilities/abilities_design.md), *Spell-like abilities*). Its Feat Choice records the Spell. Where the Feat says the Spell is known without spending Arcane Study points (Elven Study), Creatures does not charge it against the Class's budget.

## The feat list

@player
In the Group column, an active feat is something you choose to do, and a passive feat is always on.

The Offered by column names the slots a feat can fill: those of one skill, or of any skill; combat is a class’s combat feat slot, magical the slots of any magical skill, and ritual the slots of any magical skill or of healing.

{{table: feats.yaml | columns: skill=Offered by, race=Race, category=Group, prerequisites=Prerequisites, minimum_skill_bonus=Skill bonus, description=What it does | label: Feat | note: repeatable=Repeatable.}}

## What a Feat is

@implementation
A Feat is a Catalog entry with a name, a description, an optional Prerequisite list, a Repeatable flag, an optional Feat Choice, and the Modifiers, Talents or Spells it grants. The power guideline is a review aid for authors; the engine never evaluates it.

**Feat Competency.** Before a roll's Bonus/Penalty list goes to Dice Resolution, the highest Focus Bonus among the Feats that apply to the roll is added to the roll's own Competency entry (Proficiencies → *Competency Modifier*), and the sum is given as one Competency entry. A Feat's Focus bonus is the sum over every time it is held for the same Choice when it has `stacks: tier` (Weapon, School and Skill Specialization, at most the Creature's Tier, at least 1), its `add` otherwise. A roll with no Competency of its own (damage) carries the Feat's as its Competency entry. No Feat Modifier has a type outside the Bonus Types List.

**Skill Feats in the dice.** Every roll with the Bound Skill applies them wherever it is rolled (a tablet's check, the DM's skill roll, a group check, an opposed check, a combat Roll):

- **Methodical** sets the roll's Fumble Threshold to 3 in place of {{Default Fumble Threshold}}; the outcome label (Success / Failure / Fumble) is read with it.
- A combat Roll checks a Skill as follows: an attack, a Block or a Parry the martial skill; Break Free athletics or acrobatics, whichever it is rolled with; a casting the Skill its dice name; a Performance its Perform skill; Dodging the Skill the Creature dodges with. Saves are not Skills.

## Earning Feats

@implementation
Every Slot has a Source and a Feat List. Sources:

- **Race:** the Race grants a Feat Grant ability. A Race without that ability has no starting Slot; absence is not an error, and a Race never gets a Slot by default.
- **Class level:** the Class advancement table lists a Feat Grant at that level. It gives a Slot of the Skill it names. `combat_feat` also names a list, and from that level on it adds that list to the Feats the martial skill offers the Creature, in every Slot of that Skill (*Skill Feats*). A magic Class's Grant names no Feats: its Slot offers what the casting Skill's own Grant offers (`like`).
- **Skill:** a Skill produces `floor(Ranks / Skill Ranks Per Feat)` Slots in total. Ranks that make the count rise are the only trigger; later ranks never remove a Slot. The martial skill, the Magical Skills, healing, athletics, acrobatics, appraisal, craft and disguise have Feat Grants of their own; the `skill_feat` Grant (`skill: any`) covers every other trained Skill, so each trained Skill produces Slots once. Anyone with the ranks earns the Slot, whatever its Class. A Set Skill (perform) is a category, not a Skill: each instance the Creature has trained is a Skill of its own and earns its own Slots from its own ranks.

A Feat Grant gives `Default Feat Grant Count` Slots unless it names another count. A Slot is spent by choosing one Feat from its list; an empty Slot is kept until spent. The Slot records its Source so the sheet can show where each Feat came from.

## Feat Lists

@implementation
A Feat List is one of:

- **Named list:** an explicit set of Feat names, owned by the Feat Grant that uses it.
- **Any Generic Feat:** every Generic Feat, Racial Feats of every Race included, excluding Skill Feats.
- **Skill list:** the Skill's offered Feats.

A Feat Grant may name several lists; its Slots choose from all of them.

The Feats concept owns every list and every Feat Grant's definition; Race, Class and Skill data refer to a Grant by name. A Feat on the list is selectable only when its Prerequisites are met.

## Repeatable Feats and Choices

@implementation
A Feat Choice is stored with the Feat on the Creature. A Feat that is not Repeatable can be held once for each Bound Skill (*Skill Feats*), and once in total when it is bound to none, whatever Slots offer it. A Feat marked `once` is held once in total, whatever Skill it would be bound to. The same holds for a Repeatable Feat's Choice: a duplicate is one with the same Bound Skill. A Repeatable Feat may be taken from any number of Slots, from the same or different Sources. A Repeatable Feat with a Choice rejects a duplicate Choice. A Repeatable Feat without a Choice stacks according to its Modifiers' own rules; per-Type stacking applies, so equal Bonus Types do not add. A Feat that depends on another Feat's Choice (Weapon Specialization on Weapon Focus) must name the same Choice.

## Skill Feats

@implementation
Every held Feat has a **Bound Skill**, or none. A Feat taken from a Skill Grant's Slot is bound to that Grant's Skill. A Class Grant's Slot is a Slot of the Skill the Grant names: `martial` for a combat Feat, the casting Skill for a magic Class's. It offers that Skill's list, and a list of the Grant's own is offered by every Slot of that Skill the Creature has. A Feat taken from it is bound to that Skill. When that Skill is a Set Skill (a Bard's: `perform_`), the player picks one instance the Creature has trained as the Feat is taken, and the Feat is bound to that instance alone. A Feat from a Race Slot is bound to none. A Feat's effects apply only to rolls made, and Spells and Rituals cast, with its Bound Skill. A Bard's Class Feat saved before the instance was picked is bound to `perform_`, which stands for every instance.

A Creature has a row of Slots for each Skill one Skill Grant binds to: a Set Skill's Grant has one for each instance trained. The Skill is recorded with the held Feat whenever the Grant alone does not say it.

The Magical Skills all offer the Magical Feats and the Ritual Magic Feats; of the two, healing offers the Ritual Magic Feats alone. Each offers the Skill Feats as every Skill does. A Ritual Magic Feat (`skill: ritual`) works only on Spells cast as Rituals with its Bound Skill. `invocation_feat` leaves Ritual Casting out (`except`). A Feat a Class gives outright is held from that Class Level with the Bound Skill the Class names, and takes no Slot. A Skill's own Feats are added to its list as they are written (invocation and evocation are to have some).

A Temporary Feat is added for the duration of the granting effect and removed when it ends. Its Feat Choice is stored on the Creature against the effect so a later re-grant reuses it.

## Metamagic Feats

@implementation
Metamagic Feats are Magical Feats. The Concentration Check they require, its threshold and what a failure costs are owned by Abilities ([abilities_design.md](../abilities/abilities_design.md), *Concentration checks*); each Metamagic Feat defines only its own effect and cost change.

## Martial Feats

@implementation
The five groups are category labels. Martial Feats are `skill: martial`; Combat Feats are `skill: combat` and no Skill Grant offers them. A Class's `combat_feat` Slot chooses from the Combat Feats and the Martial Feats, bound to the martial skill.

## The catalog

@implementation
`feats.yaml` holds one entry per Feat, keyed by name:

| Field | Meaning |
|---|---|
| `skill` | The Skill whose ranks offer it: `martial`, `combat` (a Combat Feat: Class Slots only), `magical` (a Magical Feat), `ritual` (a Ritual Magic Feat), `any_skill` (a Skill Feat), a Skill's key (`athletics`, `craft_`: that Skill's own list), or `unassigned` (offered by no list until it is placed). Absent for a Generic Feat. A Race's list may still name a Skill Feat. |
| `race` | The Race it is a Racial Feat of. |
| `category` | A grouping inside its Skill's list (General, Active Attack, Passive Attack, Active Defense, Passive Defense, Magical, Metamagic, Ritual, Skill). |
| `prerequisites` | List, all required: `{attribute: <abbr>, minimum: n}` (minimum defaults to `Default Attribute Prerequisite`) or `{feat: <name>, same_choice: bool}` or `{race: <name>}` (a Race or subrace) or `{ability: <key>}` (an Ability from the Race, or from another held Feat's `grants`). |
| `minimum_skill_bonus` | Minimum total Competency bonus (Prowess + Training + Focus) in the Skill, to take the Feat and to use it on a Spell. |
| `repeatable` | Default false. |
| `once` | Default false. Held once in total, whatever Skill it would be bound to (Familiar). |
| `choice` | What is chosen when taking it, if anything. `spell`, `school`, `skill`, `attributes`, `racial_trait`, `weapon_group` and `weapon_group_or_weapon` are picked from a list (the Spell versions `choice_filter` allows; the Spell schools and subschools; the Skills the Creature has not trained; the six Attributes; the abilities of the other playable Races; the weapon groups; the weapon groups and every weapon that is not natural). Any other value is written in. |
| `choice_count` | How many are chosen. Default 1. |
| `choice_filter` | For `choice: spell`, the Spell versions offered: `tier`, `max_tier`, `skill` (a casting Skill the Spell lists), `school` and `names`. All optional; without it every Spell is offered. `skill: grant` is the Bound Skill of the Slot the Feat is taken from; `max_tier: half_competency` is `floor(Competency bonus / 2)` of that Skill, or of the Creature's best Magical Skill when the Slot has no Skill; `school: school_specialization` is the Spells of a school or subschool the Creature holds School Specialization for at least once per Tier of the Spell (at least once), counted for one Bound Skill. `next_tier: true` adds, to what the rest of the filter offers, the version one Tier above the highest version this Feat has already given the Creature of a Spell, for the same Bound Skill; that version takes the place of the lower one's Choice as the Spell's highest, and the lower versions stay castable. A Feat whose Choice has nothing to choose (no Spell passes the filter, say) is not offered until it has. |
| `grants` | Abilities the Feat gives while it is active. |
| `grants_choice` | True if the Feat Choice itself is given as an Ability: a Spell as a spell-like ability, a racial trait. |
| `effects` | Optional. What the Feat does to its Creature's numbers while it is active (*Effects*). |
| `status` | Optional. `pending`: the Feat is written but not yet in play. No list offers it, and one held is inactive. |
| `flavor` | Optional in-world text, shown before the description. |
| `modifies` | Optional. A Feat whose rules this one changes. Both apply; this Feat's text wins where they differ. |
| `applies_to` | Optional. The Spells the Feat affects, by `school` and `subschool`, so a Feat names its Spells instead of listing them. |
| `description` | The rule as the player reads it. |

`feat_lists.yaml` holds the Feat Lists and the Feat Grants. A list is explicit (`feats`, where `{feat, choice}` fixes the Choice), by Skill and category, or `any_generic`. A Grant names its Source (`skill`, `class` or `race`), its Skill (the Skill whose ranks earn a Skill Grant's Slots; the Bound Skill of a Class Grant's), and its list or lists; or, with `like`, the Grant whose Skill and lists it shares. A list may combine explicit `feats` with `any_generic`. Race Grants exist for Human (`bonus_feat`), Dwarf and Elf; Gnome and Halfling have Grants with empty lists. Satyr has none.

Feat descriptions use the Spell vocabulary: durations and distances scale with `rank` (Ability Rank), as in "rank minutes", so a Feat reads like a Spell.

The weapon groups Weapon Specialization and Weapon Proficiency choose from are in [equipment_design.md](../equipment/equipment_design.md) → *Weapon groups*. The catalogued Feats are the Martial and Combat Feats, the Magical Feats (Metamagic Feats among them) and the Human, Dwarf and Elf Racial Feats.

## Effects

@implementation
A Feat's `effects` list says what it changes. Each entry names a `target`; only an active Feat counts, and a Feat bound to a Skill counts only for a roll made with that Skill. A Feat without `effects` is applied from its `description`.

| `target` | Fields | What it does |
|---|---|---|
| `combat_pool` | `add` | Added to the Combat Pool size, each time the Feat is held (Agile). |
| `damage_resilience` | `add` | Added to Damage Resilience, each time held (Toughness). |
| `toxicity_reduction` | `add` | Taken off the magic toxicity an Item Form imposes, never below its minimum (Saturation Resistance). |
| `initiative` | `raise` | After the Initiative roll and its Luck rerolls, one die is raised by the total of the Creature's `raise`, never above the Die Size. The die is the one that leaves the highest roll, dice compared from the highest down. No Feat has it now. |
| `speed` | `set` | Speed is at least this (Fleet of Foot). |
| `chosen_attributes` | `add` | Added to each Attribute of the Feat Choice. It is part of the Creature's own score: Prerequisites read it, and such a Feat has no Prerequisite itself (Prodigy). |
| `trained_skill` | | The Feat Choice is a trained Skill of the Creature, advancing with every one of its Classes at the rate that Class gives the Skill (Skilled). |
| `dodge` | `skill` | A Dodge is rolled with this Skill's ranks when they exceed the Creature's Dexterity save ranks. It stays a Dodge: its Competency does not cross to the attacker (Dodge). |
| `temp_hp_duration` | `multiply` | The time temporary hit points last on the Creature is multiplied (Extended Health). |
| `draw` | `pieces`, `set` | The Draw Cost of those pieces (`ammunition`, `thrown`) is at most `set` (Rapid Shot). |
| `spell_check` | `type`, `add`, `school` | A Bonus on the casting roll, and on the Competency the Spell's damage reads, for a Spell of the `school` (a school or subschool; `choice` is the Feat Choice) (School Specialization). |
| `block` | `type`, `add` | A Bonus on the Creature's Block roll (Shield Focus). |
| `attack_reroll` | `condition`, `scope` | The reroll that Condition lays on the Creature's own attack rolls takes `scope` instead: `criticals` is each Ace, the reroll of partial concealment (Blind Fight). |
| `power_attack` | `damage_per_die` | On a melee attack the Creature may hold dice back: paid for like the others, not rolled, each adding this much to the weapon's base damage. Dice held back and dice rolled together stay within the Dice Cap (Power Attack). |
| `weapon_damage` | `type`, `add`, `weapon_group` | A Bonus on the damage of a weapon of the group (`choice` is the Feat Choice). No Feat uses it now. |
| `weapon_attack` | `type`, `add`, `weapon_group` | A Bonus on every check made with a weapon of the group, its attacks and parries (Weapon Specialization). |
| `weapon_proficiency` | | The Creature is proficient with the weapons of the Feat Choice: a weapon group, or one weapon (Weapon Proficiency). |
| `armor_proficiency` | `add` | The Creature is proficient with that many more Armor categories, in the order light, medium, heavy, starting after the last one its Classes give it in full (Armor Proficiency). |
| `failed_block_resilience` | `type`, `add` | Damage Resilience against a hit the Creature's Block did not stop. As a typed Bonus it adds only what it exceeds the same Type the Creature's Conditions already give (Shield Focus). |

An untyped `add` sums over every time the Feat is held. A `type: Focus` effect follows *Feat Competency*: the highest among the Feats that apply is added to the roll's own Competency entry.

## Granted abilities

@implementation
A Feat Grant is named as an ability in a Race's `abilities` or at a level of a Class's `ability_progression`; `feat_lists.yaml` defines every one. Each time a Class's progression names a Grant up to the Creature's level in that Class, the Grant gives its Slots again.

A Skill Grant names its Skill by its key in the Skill catalog: `martial`, `arcana`, `restricted_magic`, `evocation`, `invocation`, `druidic`, `healing`, `athletics`, `acrobatics`, `appraisal`, `disguise`, and the Set Skills `perform_` and `craft_`.

## What is computed

@implementation
- **Slots** — for a Creature, one row for each Feat Grant it has, and for a Set Skill's Skill Grant one for each instance trained: the Grant, its Source, what gave it, its Bound Skill, its lists and how many Slots it gives. A Slot is open while fewer Feats are held from its Grant with its Bound Skill than it gives.
- **Selectable Feats** — the Feats of a Grant's list the Creature could take now: Prerequisites met, and not held already for the Slot's Bound Skill unless Repeatable.
- **Take a Feat** — refused, with the reason, when the Grant has no open Slot, the Feat is not on its list, the list fixes another Choice, the Feat is held for the Slot's Bound Skill and not Repeatable, a Repeatable Feat is held for it with the same Choice, the Choice is missing or not among its options, the Skill bonus is short, or a Prerequisite is not met. Otherwise the Feat, its Grant, its Choice and — where the Grant alone does not say it — its Bound Skill are added to the Creature's `feats`.
- **Unmet Prerequisite** — the first Prerequisite of a held Feat that no longer holds; the Feat is inactive while there is one.
- **Granted abilities** — what the active Feats give (`grants`, `grants_choice`), read by Creatures' *Get Granted Abilities*.
- **Effects** — the totals, the Feat Competency of a roll, and the other values of *Effects*, from the Creature's active Feats.
- **Bound Skill** — the Skill a held Feat works with (*Skill Feats*); none for a Race Slot. A Feat saved without its Skill reads as bound to the Skill its Grant names.

A Feat with no `effects` and no granted ability is its `description`: nothing computes it. The Skill-bonus Prerequisite is checked against the Slot's Bound Skill; a Race Slot has none to check. Temporary Feats are not computed.

## Responsibilities

@implementation
**Owned by Feats:** Feat Slots, Feat Grants, Feat Lists, Prerequisites, Repeatable and Choice rules, Temporary Feats.

**Not owned here:** what a Feat does (Abilities and Conditions), Skill ranks (Proficiencies), a Race's or Class's other abilities (Creatures), spending the concentration action (Encounter).
