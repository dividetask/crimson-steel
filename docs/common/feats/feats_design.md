@chapter 5 Feats

# Feats — Design

A Feat is a permanent benefit a Creature chooses when it earns a Feat Slot. This document defines how Slots are earned, which Feats a Slot may choose from, what a Feat may require, and how a choice is recorded. It does not list the Feats themselves; the catalog is written after the first Feats are play-tested.

Sibling concepts:
- **Creatures** owns Race and Class; it reads the Feat Grants they give.
- **Proficiencies** owns Skills and ranks; a Skill's rank thresholds produce Feat Slots here.
- **Abilities** owns what a Feat does once taken (Modifiers, Talents, Spells).

## What a Feat is

@player
A Feat is a permanent choice that makes your character better at something. You take a Feat once, when you earn the chance to, and keep it for good. A Feat is worth about one benefit from raising an Attribute by {{Feat Power Attribute Equivalent}}, or a single benefit of a +{{Feat Power Item Equivalent}} Item. It is meant to be a meaningful choice, not a large one.

A Feat's bonus to a roll is a Competency bonus: **Competency (Focus)** when it covers part of a Skill, as most do, **Competency (Training)** when it covers the whole Skill. Either stacks with your Competency (Prowess) and with the other. If several of your Feats give a Competency (Focus) bonus to the same roll, only the highest counts — except the Specializations (Weapon, School and Skill), which add +1 for each time you have taken them for the same choice, up to your Tier (minimum 1). Every other bonus a Feat gives names its type and stacks as that type does. A Feat never gives a bonus without a type: one that adds damage for dice you give up, or changes what an attack does, says so in plain words.

@implementation
A Feat is a Catalog entry with a name, a description, an optional Prerequisite list, a Repeatable flag, an optional Feat Choice, and the Modifiers, Talents or Spells it grants. The power guideline is a review aid for authors; the engine never evaluates it.

**Feat Competency.** Before a roll's Bonus/Penalty list goes to Dice Resolution, the highest Focus Bonus among the Feats that apply to the roll is added to the roll's own Competency entry (Proficiencies → *Competency Modifier*), and the sum is given as one Competency entry. A Feat's Focus bonus is the sum over every time it is held for the same Choice when it has `stacks: tier` (Weapon, School and Skill Specialization, at most the Creature's Tier, at least 1), its `add` otherwise. A roll with no Competency of its own (damage) carries the Feat's as its Competency entry. No Feat Modifier has a type outside the Bonus Types List.

**Skill Feats in the dice.** Every roll with the Bound Skill applies them wherever it is rolled (a tablet's check, the DM's skill roll, a group check, an opposed check, a combat Roll):

- **Methodical** sets the roll's Fumble Threshold to 3 in place of {{Default Fumble Threshold}}; the outcome label (Success / Failure / Fumble) is read with it.
- A combat Roll checks a Skill as follows: an attack, a Block or a Parry the martial skill; Break Free athletics or acrobatics, whichever it is rolled with; a casting the Skill its dice name; a Performance its Perform skill; Dodging the Skill the Creature dodges with. Saves are not Skills.

## Earning Feats

@player
You earn Feat Slots from three places:

- **Race.** Most races give a Feat when you create your character. A race that gives no Feat says so by not granting one.
- **Class.** Some classes give a Feat at set levels. It is a Skill Feat for one of the Class's Skills, with more Feats to choose from (*Feat Lists*).
- **Skills.** You earn one Feat for every {{Skill Ranks Per Feat}} ranks you have in any skill, the martial skill included. Every skill's Slots offer the **Skill Feats** (Skill Specialization, Methodical, Multidisciplinary; the martial skill's leave out Skill Specialization, Weapon Specialization being its own); the martial skill, the Magical Skills, healing, athletics, acrobatics, appraisal, craft and disguise offer their own lists as well.

Each Slot is filled from a list that depends on where the Slot came from, described next.

@implementation
Every Slot has a Source and a Feat List. Sources:

- **Race:** the Race grants a Feat Grant ability. A Race without that ability has no starting Slot; absence is not an error, and a Race never gets a Slot by default.
- **Class level:** the Class advancement table lists a Feat Grant at that level. The Grant names a Skill and a list. It gives a Slot of that Skill, and from that level on it adds its list to the Feats that Skill offers the Creature, in every Slot of that Skill (*Skill Feats*).
- **Skill:** a Skill produces `floor(Ranks / Skill Ranks Per Feat)` Slots in total. Ranks that make the count rise are the only trigger; later ranks never remove a Slot. The martial skill, the Magical Skills, healing, athletics, acrobatics, appraisal, craft and disguise have Feat Grants of their own; the `skill_feat` Grant (`skill: any`) covers every other trained Skill, so each trained Skill produces Slots once. Anyone with the ranks earns the Slot, whatever its Class. A Set Skill (perform) is a category, not a Skill: each instance the Creature has trained is a Skill of its own and earns its own Slots from its own ranks.

A Feat Grant gives `Default Feat Grant Count` Slots unless it names another count. A Slot is spent by choosing one Feat from its list; an empty Slot is kept until spent. The Slot records its Source so the sheet can show where each Feat came from.

## Feat Lists

@player
Each Slot says which Feats you can choose from:

- A **Race** names the Feats its Slot offers. A race that lets you pick "any Generic Feat" lets you take any Feat that is not tied to a Skill, including another race's Feats.
- A **Skill** names the Feats it offers as you gain ranks. Skill Feats only improve that Skill.
- A **Class** that grants a Feat grants a Skill Feat. It adds its own Feats, such as the combat Feats or the performance Feats, to those the Skill offers you, and gives you one more Slot for that Skill. You may take the added Feats from any Slot of that Skill, whether the Class or your ranks gave it.

A Class may also give a Feat outright, with no Slot spent: a Wizard and an Arcane Trickster hold **Ritual Casting** for Arcana from level 1.

You must meet a Feat's Prerequisites to take it.

@implementation
A Feat List is one of:

- **Named list:** an explicit set of Feat names, owned by the Feat Grant that uses it.
- **Any Generic Feat:** every Generic Feat, Racial Feats of every Race included, excluding Skill Feats.
- **Skill list:** the Skill's offered Feats.

A Feat Grant may name several lists; its Slots choose from all of them.

The Feats concept owns every list and every Feat Grant's definition; Race, Class and Skill data refer to a Grant by name. A Feat on the list is selectable only when its Prerequisites are met.

## Prerequisites

@player
Some Feats have Prerequisites. You must meet them to take the Feat. If you later stop meeting one, for example because an Attribute drops, the Feat is inactive until you meet it again. There are four kinds:

- **Attribute.** "Requires {{Default Attribute Prerequisite}}+ Dexterity" means your Dexterity must be at least {{Default Attribute Prerequisite}}.
- **Feat.** Another Feat you already have. Agile requires {{Default Attribute Prerequisite}}+ Dexterity.
- **Race.** Some Feats are only for a subrace, such as Elven Study for high elves.
- **Skill bonus.** Some Feats need a minimum Competency (Prowess) bonus in the Skill, for example +2: what your ranks and Attribute give, never a bonus from a Feat, a Class feature or a Spell. You need it to take the Feat, and again to use the Feat on a Spell: the Skill you cast the Spell with must give that bonus.

@implementation
Prerequisites are checked when the Feat is taken and again whenever the Creature's Attributes or Feats change. A Feat whose Prerequisites are no longer met is **inactive**: it stays on the Creature, with its Slot spent, but grants nothing until the Prerequisites are met again. An Attribute Prerequisite without its own value uses `Default Attribute Prerequisite`. Attribute scores include Racial, Tier and Inherent bonuses. All of a Feat's Prerequisites are required. A Feat that requires another Feat is inactive while that Feat is.

A Feat with `minimum_skill_bonus` has a Skill-bonus Prerequisite: the Skill that offers it must give at least that Competency (Prowess) bonus when the Feat is taken; Training and Focus never count, and a Slot stays unspent until it does. When applied to a Spell, the Feat is inactive for that Spell if the casting Skill gives less than the minimum.

## Repeatable Feats and Choices

@player
Most Feats can be taken only once. A Feat that belongs to a Skill is taken once for that Skill: you may take Silent Spell for invocation and again for arcana, each from a Slot of that Skill. A Feat that can be taken again says so, and you may take it from any Slot that offers it, even from different sources. Some Feats ask you to make a choice when you take them, such as a weapon group or a spell. A Feat that asks for a choice and can be taken again needs a different choice each time unless its description says otherwise.

@implementation
A Feat Choice is stored with the Feat on the Creature. A Feat that is not Repeatable can be held once for each Bound Skill (*Skill Feats*), and once in total when it is bound to none, whatever Slots offer it. A Feat marked `once` is held once in total, whatever Skill it would be bound to. The same holds for a Repeatable Feat's Choice: a duplicate is one with the same Bound Skill. A Repeatable Feat may be taken from any number of Slots, from the same or different Sources. A Repeatable Feat with a Choice rejects a duplicate Choice. A Repeatable Feat without a Choice stacks according to its Modifiers' own rules; per-Type stacking applies, so equal Bonus Types do not add. A Feat that depends on another Feat's Choice (Weapon Specialization on Weapon Focus) must name the same Choice.

## Spells from Feats

@player
A Feat that teaches you a spell gives it to you as a spell-like ability. It costs mana to cast, as the spell normally does, unless the Feat says otherwise (a familiar's spells cost twice as much). Learning a spell through a Feat does not spend Arcane Study points unless the Feat says so.

Every Magical Skill offers **Intuitive Caster**, which works as a race's spell Feat does: it gives you one Tier 0 spell of that Skill. You may take it again and again. Each time it gives another Tier 0 spell, or the next Tier's version of a spell it has already given you, one Tier at a time and never above half your Competency bonus in that Skill.

@implementation
A Spell granted by a Feat is a spell-like ability, defined in Abilities ([abilities_design.md](../abilities/abilities_design.md), *Spell-like abilities*). Its Feat Choice records the Spell. Where the Feat says the Spell is known without spending Arcane Study points (Elven Study), Creatures does not charge it against the Class's budget.

## Skill Feats

@player
A Skill Feat belongs to the Skill that gave you its Slot, and you can only use it with that Skill.

The Magical Skills are arcana, restricted magic, evocation, invocation, druidic and each perform skill. Each one earns its own Feats, chosen from the Magical Feats, the Ritual Magic Feats, or the Feats of that Skill alone. A Feat taken with one Magical Skill only works on Spells and Rituals you cast with that Skill. Perform is a category of Skills, not one Skill: singing, dancing and comedy each earn their own Feats, and a Feat earned by singing only works when you cast with singing.

No Class casts Spells with healing, but healing casts some Spells as Rituals. Besides the Skill Feats, healing offers the Ritual Magic Feats and not the Magical Feats.

**Ritual Casting** is the Ritual Magic Feat that lets you cast a Skill's Spells as Rituals at all. Each Magical Skill and healing offers it, for that Skill's Spells alone. Invocation does not: its Rituals are the Cleric's, by Sacred Rites.

A Cleric with {{Skill Ranks Per Feat}} ranks in invocation and {{Skill Ranks Per Feat}} in arcana earns one Feat from each. Taking Silent Spell from invocation and Still Spell from arcana, the Cleric can cast invocation Spells without speaking, and arcana Spells without gestures — never the other way round. A Class limits which Spells you can cast at all: a Cleric casts arcana Spells only as Rituals, so Still Spell would only ever help with those.

Some Classes give extra Feats. A Feat from a Class is a Skill Feat of that Class's Skill: a Cleric's Class Feat is an invocation Feat, and a combat Feat a Feat of the martial skill. The Feats the Class adds join that Skill's list for you. A Bard's Class Feat works with every perform skill.

If an effect lets you act as though you had more ranks in a Skill, you gain any Feat those ranks would give. You choose the Feat when you gain it, and for as long as the effect lasts. If you gain those ranks again, you must make the same choice.

@implementation
Every held Feat has a **Bound Skill**, or none. A Feat taken from a Skill Grant's Slot is bound to that Grant's Skill. A Class Grant's Slot is a Slot of the Skill the Grant names: a fixed Skill (`martial` for a combat Feat), or `casting`, the casting Skill of the Class that gave the Slot. It offers that Skill's list, and the Grant's own list is offered by every Slot of that Skill the Creature has. A Feat taken from it is bound to that Skill. A Feat from a Race Slot is bound to none. A Feat's effects apply only to rolls made, and Spells and Rituals cast, with its Bound Skill; a Set Skill as Bound Skill (a Bard's Class Feat: `perform_`) stands for every instance of it, while a Slot earned by one instance is bound to that instance alone.

A Creature has a row of Slots for each Skill one Grant binds to — a Class Grant its Classes bind to different Skills, a Set Skill's Grant for each instance trained. The Skill is recorded with the held Feat whenever the Grant alone does not say it.

The Magical Skills all offer the Magical Feats and the Ritual Magic Feats; of the two, healing offers the Ritual Magic Feats alone. Each offers the Skill Feats as every Skill does. A Ritual Magic Feat (`skill: ritual`) works only on Spells cast as Rituals with its Bound Skill. `invocation_feat` leaves Ritual Casting out (`except`). A Feat a Class gives outright is held from that Class Level with the Bound Skill the Class names, and takes no Slot. A Skill's own Feats are added to its list as they are written (invocation and evocation are to have some).

A Temporary Feat is added for the duration of the granting effect and removed when it ends. Its Feat Choice is stored on the Creature against the effect so a later re-grant reuses it.

## Metamagic Feats

@player
Metamagic Feats change how you cast a Spell. Using one or more of them means concentrating on the Spell before you cast it; you must pass a Concentration Check first.

@implementation
Metamagic Feats are Magical Feats. The Concentration Check they require, its threshold and what a failure costs are owned by Abilities ([abilities_design.md](../abilities/abilities_design.md), *Concentration checks*); each Metamagic Feat defines only its own effect and cost change.

## Martial Feats

@player
Martial Feats are earned with ranks in the martial skill: Agile, Armor Proficiency, Toughness, Weapon Specialization and Weapon Proficiency. **Combat Feats** come only from a Class's combat Feat, which offers the Martial Feats too. Feats come in five groups: General, Active Attack, Passive Attack, Active Defense and Passive Defense. Active Feats are things you choose to do; Passive Feats are always on. Bonuses of the same type do not stack, and only the highest applies.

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
| `choice_filter` | For `choice: spell`, the Spell versions offered: `tier`, `max_tier`, `skill` (a casting Skill the Spell lists), `school` and `names`. All optional; without it every Spell is offered. `skill: grant` is the Bound Skill of the Slot the Feat is taken from; `max_tier: half_competency` is `floor(Competency bonus / 2)` of that Skill, or of the Creature's best Magical Skill when the Slot has no Skill; `school: school_specialization` is the Spells of a school or subschool the Creature holds School Specialization for at least once per Tier of the Spell (at least once), counted for one Bound Skill. `next_tier: true` adds, to what `tier` offers, the version one Tier above the highest version this Feat has already given the Creature of a Spell, for the same Bound Skill; `max_tier` still bounds it; that version takes the place of the lower one's Choice as the Spell's highest, and the lower versions stay castable. A Feat whose Choice has nothing to choose (no Spell passes the filter, say) is not offered until it has. |
| `grants` | Abilities the Feat gives while it is active. |
| `grants_choice` | True if the Feat Choice itself is given as an Ability: a Spell as a spell-like ability, a racial trait. |
| `effects` | Optional. What the Feat does to its Creature's numbers while it is active (*Effects*). |
| `status` | Optional. `pending`: the Feat is written but not yet in play. No list offers it, and one held is inactive. |
| `flavor` | Optional in-world text, shown before the description. |
| `modifies` | Optional. A Feat whose rules this one changes. Both apply; this Feat's text wins where they differ. |
| `applies_to` | Optional. The Spells the Feat affects, by `school` and `subschool`, so a Feat names its Spells instead of listing them. |
| `description` | The rule as the player reads it. |

`feat_lists.yaml` holds the Feat Lists and the Feat Grants. A list is explicit (`feats`, where `{feat, choice}` fixes the Choice), by Skill and category, or `any_generic`. A Grant names its Source (`skill`, `class` or `race`), its Skill (the Skill whose ranks earn a Skill Grant's Slots; the Bound Skill of a Class Grant's, where `casting` is the Class's casting Skill), and its list or lists. A list may combine explicit `feats` with `any_generic`. Race Grants exist for Human (`bonus_feat`), Dwarf and Elf; Gnome and Halfling have Grants with empty lists. Satyr has none.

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
| `initiative` | `raise` | After the Initiative roll and its Luck rerolls, one die is raised by the total of the Creature's `raise`, never above the Die Size. The die is the one that leaves the highest roll, dice compared from the highest down (Improved Initiative). |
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
- **Slots** — for a Creature, one row for each Feat Grant it has, and for a Class Grant one for each Skill its Classes bind it to: the Grant, its Source, what gave it, its Bound Skill, its lists and how many Slots it gives. A Slot is open while fewer Feats are held from its Grant with its Bound Skill than it gives.
- **Selectable Feats** — the Feats of a Grant's list the Creature could take now: Prerequisites met, and not held already for the Slot's Bound Skill unless Repeatable.
- **Take a Feat** — refused, with the reason, when the Grant has no open Slot, the Feat is not on its list, the list fixes another Choice, the Feat is held for the Slot's Bound Skill and not Repeatable, a Repeatable Feat is held for it with the same Choice, the Choice is missing or not among its options, the Skill bonus is short, or a Prerequisite is not met. Otherwise the Feat, its Grant, its Choice and — where the Grant alone does not say it — its Bound Skill are added to the Creature's `feats`.
- **Unmet Prerequisite** — the first Prerequisite of a held Feat that no longer holds; the Feat is inactive while there is one.
- **Granted abilities** — what the active Feats give (`grants`, `grants_choice`), read by Creatures' *Get Granted Abilities*.
- **Effects** — the totals, the Feat Competency of a roll, and the other values of *Effects*, from the Creature's active Feats.
- **Bound Skill** — the Skill a held Feat works with (*Skill Feats*); none for a Race Slot. A Class Feat saved without its Skill reads as the first Skill its Grant is bound to for the Creature.

A Feat with no `effects` and no granted ability is its `description`: nothing computes it. The Skill-bonus Prerequisite is checked against the Slot's Bound Skill; a Race Slot has none to check. Temporary Feats are not computed.

## Responsibilities

@implementation
**Owned by Feats:** Feat Slots, Feat Grants, Feat Lists, Prerequisites, Repeatable and Choice rules, Temporary Feats.

**Not owned here:** what a Feat does (Abilities and Conditions), Skill ranks (Proficiencies), a Race's or Class's other abilities (Creatures), spending the concentration action (Encounter).
