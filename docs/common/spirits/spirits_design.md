@chapter 13 Spirits

# Spirits — Design

@player
**Spirits** wander the world. They carry rumors, meddle in what mortals do, and give life to what magic summons.

## Kinds of spirit

@player
- **Elemental** spirits are fire, water and wind.
- **Forest** spirits are trees and fungus.
- **Animal** spirits are found in the wild and in towns alike.
- **Humanoid** spirits are described by what they were in life, such as a baker or a soldier.

A spirit has a tier. A few of the oldest spirits are worshipped as deities.

## Dealing with spirits

@player
Spirits attend on their own schedule, so the spells that call them have a random casting time.

Unless a spell or ability says otherwise, a spirit does not wait for your commands and cannot be compelled to talk about anything it does not wish to discuss. It may answer your questions, or talk only about what is on its mind. Its knowledge is limited, as is its understanding of the physical world. Spirits are not always honest.

Each spirit has its own attitude toward you, such as hostile or friendly. Some spells and feats can improve it.

A ward, such as Warded Walls, stops spirits up to its tier, and ethereal creatures as well. While it has no charge it stops neither: to them the wall is ordinary stone.

A wandering spirit may also choose to interact with what you are doing, which nudges your roll (Chapter 2).

## Summoned creatures

@player
A **summoned creature** is condensed ambient magic, and it takes a spirit to animate it. When it dies or the spell ends, it dissolves into residue rather than leaving a corpse. Spells that summon never need sustaining.

The spirit always controls the creature, not you. Some spells, such as the higher variants of Coalesce, let you call a specific spirit you have met.

The Spirit Trapper feat (Chapter 8) lets you keep a captured spirit ready, so your summoning is answered at once. The Bridled Spirit feat improves Spirit Trapper, and can make the spirit obey you.

## Which spirit comes

@player
When a spell names one of these tables, roll a d10 on it for each spirit, then on every table its row sends you to.

{{table: roll_tables.yaml > Town Spirits > entries | columns: name=Spirit, roll=Then roll on | label: Town Spirits}}

{{table: roll_tables.yaml > Wilderness Spirits > entries | columns: name=Spirit, roll=Then roll on | label: Wilderness Spirits}}

{{table: roll_tables.yaml > Humanoid Spirits > entries | columns: name=Spirit | label: Humanoid Spirits}}

{{table: roll_tables.yaml > Nature Spirits > entries | columns: name=Spirit | label: Nature Spirits}}

{{table: roll_tables.yaml > Wild Animal Spirits > entries | columns: name=Spirit | label: Wild Animal Spirits}}

{{table: roll_tables.yaml > City Animal Spirits > entries | columns: name=Spirit | label: City Animal Spirits}}

{{table: roll_tables.yaml > Spirit Interests > entries | columns: name=The spirit talks about | label: Spirit Interests}}

@implementation
The tables are in `../abilities/roll_tables.yaml`; an entry's `roll:` names the tables to roll next (*Which spirit comes*). A Spell names its tables with `roll_table` (`../abilities/spells.yaml`: Hearsay). `Wild Agenda`, `Human Agenda` and `Druid Agenda` are named by entries and not written yet.

A spirit has no record of its own: its kind, Tier and attitude are the DM's.
