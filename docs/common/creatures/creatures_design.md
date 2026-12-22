@chapter 6 Characters

# Creatures — Design

@player
The first four chapters were the engine: Tier, dice, Checks, and the state a Creature carries from moment to moment. This chapter is about the Creature itself — what it was born as, what it has trained to be, and how those choices become the numbers every other chapter reads. A **Creature** is anything the rules can act on: your character, the innkeeper, the ogre in the cave. All are built from the same parts and obey the same rules; a monster is simply a Creature the DM runs.

@implementation
Owns the Creature record: identity, Race + Aspect, Classes + Levels + Trained Skills + per-Class Choices, Tier Override, Tier Attribute Advancements, Group, Tags. Computes Tier, Effective Attributes, Speed, ranks for any proficiency key, Granted Abilities, and aggregated `modifiers:` from those Abilities. Produces a Creature Accessor that other domains read through.

Sibling domains:

- **Proficiencies** consumes the Creature Accessor (`ranks_for`, `attribute_value`, `has_ability`, `level_for_ability`) to compute Prowess. Creatures does not compute Prowess itself.
- **Combat** receives a Creature Lookup Callback wired to *Look up Creature* and reads per-Combatant data through it.
- **Conditions** holds per-Creature mutable state (HP damage, Ability Damage, Effects, etc.). The Creatures record is the *baseline*; Conditions' state layers on top at the consuming domain. Death checks read Creatures' attribute scores and max HP through the Accessor.
- **Abilities** is the source of truth for what each Granted Ability does. Creatures hands ability names back to callers; mechanical detail is looked up through Abilities.
- **Equipment** does not appear in this design — equipment is associated with a Creature through Creature ID at the Equipment level, not stored on the Creature record.

## What a Creature is

@player
Every Creature is described by six things:

- a **Name** and a **Player** — a Creature with no Player is run by the DM;
- a **Race** — what it was born as;
- six **Attributes** — the scores introduced in the Magical Tier chapter;
- its **Classes** — what it has trained as, with a level in each;
- its **Feats** — the permanent benefits it has chosen along the way (the **Feats** chapter);
- its **Tags** — short labels for the kind of Creature it is (player character, hero, noble, commoner, animal), which decide how quickly its levels become Tier.

Everything else on a character sheet — Tier, Hit Points, Mana, Speed, ranks, abilities — is worked out from those six. This chapter gives the baseline; wounds, spent Mana and passing effects (the Conditions chapter) and gear (the Equipment chapter) are layered on top.

## Creating a character

@player
A new Player Character begins with one level in one Class, at the Tier that level gives a player character (see *Tier*) — so it carries that Tier's Inherent bonus on every Attribute from the start. Take these steps in order — later steps read the results of earlier ones.

1. **Choose a Race** from the **Playable Races** (see *Races*).
2. **Choose a Class** from the Class list. An Archetype is not chosen yet (see *Taking an Archetype*).
3. **Buy your Attributes and train your Skills.** The two are settled together, because Intelligence decides how many Skills you train.
   - **Attributes.** All six start at {{character_creation.yaml > Player Attribute Allocation > starting_value}} and are raised or lowered from one shared pool of {{character_creation.yaml > Player Attribute Allocation > point_buy}} points, every one of which must be spent. Each score has a total price — negative below the starting value, so lowering one can pay for raising another — and none may be bought below {{character_creation.yaml > Player Attribute Allocation > minimum}} or above {{character_creation.yaml > Player Attribute Allocation > maximum}}. Your Race's adjustments and your Tier's Inherent bonus go on top of the scores you buy.
   - **Skills.** Your **Skill Pick Budget** is `{{Skill Pick Formula}}`, where *int* is your Effective Intelligence and the bonus-skills term comes from your Class. Train exactly that many Skills — any Skill, though your Class decides how fast each grows. A Skill that is really a family (a craft, a profession, a kind of performance) is trained one member at a time. Some Classes must train certain Skills, which count against the budget like any other. On top of the budget, you may train from the free families at no cost — {{character_creation.yaml > Optional Skill > count}} Skill in all.
4. **Choose your Feats.** Fill every **Feat Slot** you have earned. Most Races give one, some Classes give them at set levels, and every {{Skill Ranks Per Feat}} ranks in Martial, in a Magical Skill or in Healing earn one more (the **Feats** chapter).
5. **Choose a deity and domains**, if you are a Cleric (see *Deities and domains*).
6. **Choose your spells**, if your Class chooses any at its first level, spending every point or pick it gives you (see *Classes and levels*).
7. **Equip yourself.** Take one suit of Armor, one shield, one melee weapon and one ranged weapon — or go without any of them — from the non-magical items your Class is proficient with (the **Equipment** chapter). A ranged weapon that uses ammunition comes with {{character_creation.yaml > Starting Gear > ammunition}} of it. Classes given an instrument ({{character_creation.yaml > Instruments > classes}}) also take one of these: {{character_creation.yaml > Instruments > items}}. You also receive the starting gear listed below.
8. **Name your character.**
9. **Work out the rest** — Tier, Effective Attributes, Hit Points, Mana, Speed, ranks and Granted Abilities — as the remainder of this chapter describes.

The total price of each score:

{{table: character_creation.yaml > Player Attribute Allocation > cost | label: Score | value: Total price}}

The Skills a Class must train. An entry ending in an underscore is a family: train at least one of its members.

{{table: character_creation.yaml > Required Skills | label: Class | value: Must train}}

The free families:

{{table: skills.yaml > Skills | rows: character_creation.yaml > Optional Skill > families | columns: description=Covers | label: Family}}

The starting gear of every new Player Character — a dash means one — and what certain Classes receive besides:

{{table: character_creation.yaml > Starting Gear > everyone | columns: item=Item, quantity=Quantity}}

{{table: character_creation.yaml > Starting Gear > by_class | label: Class | value: Also receives}}

## Attributes, from base to Effective

@player
The scores you bought are your **Base Attributes**. The rules use the **Effective Attribute** — wherever this book names an Attribute, that is what it means. Build it in order:

1. Start from the Base Attribute.
2. Add your Race's adjustment, if any.
3. Add the **Inherent bonus** for your Tier, which every Attribute receives.
4. Add your **chosen bonuses** in that Attribute: {{Per-Tier Inherent Chosen Bonus Amount}} for each Tier at which you picked it, and a smaller amount for a second pick at the same Tier (both bonuses are explained under *Tier*).
5. Add what any Feat that raises Attributes of your choice gives to that one (the **Feats** chapter).
6. A total below {{Minimum Attribute Score}} becomes {{Minimum Attribute Score}}.

A base Strength of 14, a Race that adds 2, and Strength picked once as a chosen bonus make an Effective Strength of 14 + 2 + the Tier's Inherent bonus + {{Per-Tier Inherent Chosen Bonus Amount}}.

Magic items and passing conditions that change an Attribute act on the Effective Attribute while they last (the Equipment and Conditions chapters).

## Races

@player
A **Race** is what a Creature was born as. It gives four things:

- **Size** — its size category.
- **Speed** — how far it moves, in feet.
- **Attribute adjustments** — bonuses and penalties to particular Attributes.
- **Abilities** — inborn traits, from resistance to poison to natural weapons. An ability may name a Tier; the Creature has it once its own Tier is that high. An ability named as a bonus feat gives the Race its starting Feat Slot (the **Feats** chapter).

Races come in families: a sub-race **inherits** from its parent, which may inherit in turn — a Hill Dwarf is a Dwarf, and a Dwarf is a Humanoid. Size and Speed come from the most specific Race in the line that states one. Attribute adjustments add up along the line. Abilities are gathered from the whole line, and where a sub-race and an ancestor name the same ability the sub-race's version counts.

A Player Character's Race must be one of the **Playable Races**, listed here with everything their line gives them. The broad parents only carry what their sub-races share: you play a Hill Dwarf or a Mountain Dwarf, never simply "a Dwarf". An adjustment to `all` applies to every Attribute.

{{table: creatures_race.yaml | rows: character_creation.yaml > Playable Races | inherit: parent | columns: size, speed, attribute_adjustments=Attribute adjustments, abilities.name=Abilities | label: Race}}

Every other Race — orcs, wolves, trolls — is for the DM's Creatures and is made of the same four parts. A few of them have no score in one Attribute and use another in its place: the Undead have no Constitution, and use Charisma wherever a rule calls for Constitution — their Hit Points and their Constitution save among them.

## Classes and levels

@player
A **Class** is a path of training. A Creature holds a **Class Level** in each of its Classes; their sum is its **Total Class Level**. A Class sets:

| A Class sets | Meaning |
|---|---|
| **Martial advancement** | How quickly its levels build general combat training. |
| **Saves** | How quickly its levels build each of the six Saving Throws. |
| **Skills** | Which trained Skills it advances quickly or slowly, and how many bonus Skills it adds to the Skill Pick Budget. |
| **Mana per level** | Mana added for every level held in the Class. |
| **Armor and weapon proficiencies** | The Armor categories and weapons its members use without penalty (the **Equipment** chapter). |
| **Abilities by level** | The class features gained at each Class Level, the Feat Slots it gives among them. |
| **Spell selection** | For a casting Class, how its spells are chosen. |
| **Casting Skill** | For a casting Class, the one Skill it casts its own spells with. |

The Class list gives all of this for every Class, level by level.

A casting Class chooses its spells in one of these ways. A spell comes in versions, one for each Spell Tier it exists at, and the two ways that use points buy one version at a time, each costing points by its Spell Tier.

- **Spell Points** — the way of the Sorcerer and the Bard, two of the **Spontaneous Casters**. The third, the Bloodrager, picks a number of spells of each Tier instead. The budget grows with Class Level. A version needs no lower version of the same spell, and trading one for a higher version of that spell costs only the difference. A Spontaneous Caster buys only when it gains a level and never forgets what it bought; points left unspent wait in the budget.
- **Arcane Study** — the way of a **Prepared Caster** (Wizard, Arcane Trickster). The budget of **Arcane Study Points** comes from Intelligence and Class Level. A version may be learned only by a caster who holds every lower version of that spell. Its first spells are bought with the level that first gives it points. From then on it changes them by study: a day of study forgets one version, learns one, or both, as long as what it holds still fits the budget and no version is left without the lower ones it rests on.
- **A number of spells** — a fixed count, or a count of each Spell Tier read from the Class's table and filled up at each new level.
- **A deity and domains** — the Cleric's way (see *Deities and domains*).
- **Everything of a kind** — every spell cast with the Class's own casting Skill, with nothing to choose.

A Class that buys with points learns no version above its own Tier — some are held lower still until a set Class Level — and learns an advanced spell only if the Class says it can. A Class may also limit its choices to spells cast with a particular Skill.

A Class casts its own spells with its **casting Skill**, whatever Skills a spell itself lists; with no ranks in it you still cast with it, untrained. Where the casting Skill is a family (a Bard's performances), a spell that names particular members is cast with one of those, and any other spell with any member you have trained — your choice at each cast. A spell that reaches you another way, from an item or as a Race's spell-like ability, is cast with whichever you are best at of the Skills the spell lists and the universal casting Skills (`{{Universal Spell Casting Skills}}`). Spells and casting are the subject of the **Magic and Abilities** chapter.

### Gaining levels and multiclassing

@player
A new level goes into one of your Classes — one you hold, or a new one, which starts at level 1. The level asks for these choices, in this order:

1. **An Archetype**, if the Class has come far enough for one (see *Taking an Archetype*).
2. **Chosen bonuses**, if the level brings you to a new Tier (see *Tier*), along with any earlier ones you never picked.
3. **Skills.** The Skill Pick Budget does not grow with Class Level — trained Skills advance further instead — but it does grow with Intelligence. In each Class you already hold, train one new Skill for every point the level raised that Class's budget, as a new Tier's bonuses to Intelligence can. The first level in a new Class trains `{{Multiclass Skill Pick Formula}}` Skills, read like the Skill Pick Budget; they may be Skills another of your Classes trains, since each Class adds its own ranks. Intelligence here is your own score: items, abilities and passing effects do not count.
4. **A deity, domains and Spell series**, at a Cleric's first level (see *Deities and domains*).
5. **Spells**, as your Class's way of choosing allows at the new level: the spells its table adds, or versions bought with its points.

A level may also open Feat Slots — from a class feature, or from ranks that have reached another {{Skill Ranks Per Feat}} in a Skill that earns them — to fill as the **Feats** chapter describes.

Everything else follows without a choice: your ranks, your Mana, the class features listed at the new level, and your Tier if your Total Class Level has reached a breakpoint. Hit Points rise with Tier and Constitution, never with level. A level, once taken, is not taken back.

A Creature with several Classes keeps a separate level, trained Skills and spell choices for each, and adds their contributions together: ranks and Mana sum across Classes, and it has every feature each Class grants at the level held in that Class. Tier reads the Total Class Level; a feature that grows with level reads the level of the Class that granted it.

### Taking an Archetype

@player
An **Archetype** is a specialised form of a Class, its **Parent Class**. A Creature takes an Archetype in place of its Parent Class with a level that leaves it at Class Level {{Archetype Level}} or higher in that Class, and in no other way. A Class that offers {{Archetype Required Count}} or more Archetypes must take one with that level; a Class that offers fewer may wait, or never take one. Every level held in the Parent Class becomes a level in the Archetype, and new levels are taken there from then on: an Archetype is not given back. The Creature keeps the Skills that Class trained, and each gains ranks at the Archetype's rate for every level held.

An Archetype keeps whatever its Parent Class sets unless it states its own value. Its class features are added to the parent's at each level, and any Skills it names adjust the parent's lists; neither replaces them.

An Archetype may add a second spell list to its parent's (the Mystic Theurge's arcane spells). It is bought as its own `spell_selection` would be, with every level the Creature holds in the Class, and kept apart from the parent's spells.

@implementation
The second list is the Archetype's `arcane_selection` block (`creatures_advancement.yaml`), with its own `casting_skill`. Its picks are kept in the Class Entry's `choices['arcane_spellcasting']` and granted with source `class:<key>@arcane`; `Creatures::Advancement.spell_list('<key>@arcane')` reads the block, `class_of` gives back the Class. A level up asks it after the parent's spells (`extra_spells`), and so does taking the Archetype on a Spot Check.

@player

- A Creature cannot hold levels in both a Class and one of its Archetypes, nor in two Archetypes of the same Parent Class.
- An Archetype may be combined freely with any Class that is not its parent.

## Tier

@player
Tier — the magical density of the Magical Tier chapter — is not chosen; it follows from Total Class Level. Each kind of Creature has a list of **Tier Breakpoints**: the Total Class Level at which it reaches each Tier. A Creature's Tier is the highest Tier whose breakpoint its Total Class Level has reached.

Its tags decide which list it reads; player characters, heroes, bosses, nobles, commoners and animals each have one. Tags that match several lists use whichever gives the highest Tier; tags that match none use whichever gives the lowest. The DM may instead simply set a Creature's Tier — a **Tier Override** — and the breakpoints are ignored.

The Total Class Level at which each kind of Creature reaches each Tier:

{{table: creatures_advancement.yaml > Tier Breakpoints | index: Tier | label: Tag}}

| | Tier by Tier |
|---|---|
| Tier | {{Tiers}} |
| Inherent bonus to every Attribute | {{Tier Minimum Inherent Bonus}} |
| Chosen bonuses picked on reaching the Tier | {{Tier Inherent Chosen Bonus Count}} |

A new Tier changes a great deal at once:

- **Inherent bonus.** Every Attribute carries the bonus for your current Tier, which replaces the previous Tier's rather than adding to it.
- **Chosen bonuses.** On reaching a Tier that grants them, make that many picks; each raises one Attribute by a further {{Per-Tier Inherent Chosen Bonus Amount}} for good. You may give two picks of one Tier to the same Attribute, but the second is worth less: {{Per-Tier Inherent Chosen Bonus Amount}} divided by {{Repeated Chosen Bonus Divisor}}, rounded down. So two picks buy either +{{Per-Tier Inherent Chosen Bonus Amount}} in each of two Attributes, or +{{Per-Tier Inherent Chosen Bonus Amount}} and then that smaller amount in one. An Attribute picked again at a later Tier gains the full amount again. A pick not yet made simply does not apply.
- **Hit Points and Mana** follow formulas that change with Tier (below).
- **Turns.** At the higher Tiers a Creature acts more than once in a Round (the Combat chapter).
- **Everything else that reads Tier** — Toxicity Threshold, natural healing, the gap against an opponent of another Tier — moves with it.

## Ranks: Skills, Saves and Martial

@player
**Ranks** measure training. The Skills chapter turns them into dice; here is where they come from. Class Levels give ranks at one of three speeds, the **Proficiency Categories**: **Aligned** (fast — what the Class specialises in), **Unaligned** (ordinary) and **Opposed** (slow — what it neglects). The **Proficiency Advancement Rates** give the ranks each one is worth at a Class Level, and the Class list prints the result level by level:

{{table: Proficiency Advancement Rates | label: Category | value: Ranks at a Class Level}}

For each of your Classes, find the category it gives, read off the ranks for your level in that Class, and add the results across Classes.

- **Skills.** A Skill gains ranks from a Class only if you trained it in that Class, at the category that Class gives it. Some Classes name the few Skills they advance fast and treat the rest as ordinary; others name the few they treat as ordinary and advance all the rest fast.
- **Saves.** Every Class trains every Save: each of the six Saving Throws gains ranks from every Class you hold, at the category that Class gives that Save.
- **Martial.** General combat training gains ranks from every Class you hold, at that Class's Martial advancement.

## Hit Points, Mana and Speed

@player
**Maximum Hit Points** depend on Constitution and Tier alone. Each Tier has its own **HP Formula**, written in terms of your Effective Constitution (`con`); work it out for your Tier and round down.

{{table: creatures_advancement.yaml > HP Formula | index: Tier | value: Maximum Hit Points}}

**Maximum Mana** is two parts added together: the **Mana Base Formula** for your Tier, written in terms of your Effective Intelligence (`int`) and rounded down; and, for each of your Classes, its Mana per level multiplied by your level in it.

{{table: creatures_advancement.yaml > Mana Base Formula | index: Tier | value: Base Mana}}

**Speed** is your Race's Speed; a line that states none uses the default base Speed. Speed is never less than zero.

Abilities that add to one of these numbers say so, and follow the stacking rule of the Dice Resolution chapter: of several of the same Type, only the largest bonus and the largest penalty count. How much of your Hit Points and Mana is *left* is the Conditions chapter's subject.

## What your Race and Classes grant

@player
A Creature's **Granted Abilities** are everything it can do beyond the basic rules. Gather them from:

- **its Race** — every racial ability whose Tier it has reached;
- **its Class Levels** — every class feature listed at or below its level in each Class, an Archetype's included;
- **its Classes themselves** — the spells a Class teaches all its members;
- **its chosen spells** — once the Class has granted its spellcasting feature;
- **its deity and domains**, for a Cleric — their Channel Divinity;
- **its Feats** — whatever each Feat it holds grants, such as a spell held as a spell-like ability. A Feat whose Prerequisites are no longer met grants nothing (the **Feats** chapter).

An ability gained twice is still one ability. One that grows with level reads the level of the Class that granted it; a racial ability reads Tier, and in any formula Tier 0 counts as {{Tier Zero Value}}. What each ability does is on the Class and Spell lists and in the Magic and Abilities chapter.

### Deities and domains

@player
A Cleric draws power from a deity. Every deity favours certain **domains**, and holds certain others **anathema**. A Cleric chooses one deity and {{creatures_advancement.yaml > Classes > cleric > spell_selection > domains}} domains:

- Any domain may be chosen except one that is anathema to the deity.
- A domain grants no spells of its own. It widens what the Cleric may choose from. A **Spell series** is one spell in all its versions, Spell Tier by Spell Tier; the Cleric picks {{creatures_advancement.yaml > Classes > cleric > spell_selection > series_picks}} series from those cast with Invocation that belong to no domain and those that belong to a chosen domain — or all of them, where fewer are on offer — and knows each at every Spell Tier up to the Cleric's own Tier.
- A chosen domain that the deity favours also grants that domain's **Channel Divinity**.
- At Cleric level {{Deity Channel Divinity Level}}, the Cleric also gains the deity's own Channel Divinity.

The deities:

{{table: deities.yaml > Deities | columns: domains=Favoured domains, anathema, channel_divinity=Channel Divinity | label: Deity}}

The domains. One with no Channel Divinity beside it has none yet; the Spell list says which series belong to each domain:

{{table: deities.yaml > Domains | columns: description=Covers, channel_divinity=Channel Divinity | label: Domain}}

## For the DM — NPCs and monsters

@implementation
Everything above applies unchanged to the Creatures you run. What differs is the setting up.

- **Tags set the pace.** Tag a Creature for what it is — hero, boss, noble, commoner, animal — and its levels become Tier on that list, so the same levels can mean a different Tier for a commoner than for a hero.
- **Or set the Tier outright** with a Tier Override, for a Creature whose power does not come from training.
- **NPC classes** exist only for your Creatures. They work like any other Class but are never offered to players.
- **Any Race** may be used, not only the playable ones. A beast is a Race whose natural weapons are among its racial abilities.
- **Hidden Tier.** You may keep a Creature's Tier secret; it still drives every number.
- **A quick monster** needs only a name, a Race and six Attributes — plus, if wanted, a Class and level, a Tier Override and a few trained Skills.

## For the DM — Templates and spawning

@implementation
Keep a Creature you expect to reuse as a **template**: a complete Creature that never enters play itself. When you need one, **spawn** a copy. Each copy is its own Creature with its own wounds and gear; copies are numbered so no two share a name, and are discarded once the fight and its looting are over.

A template may leave some facts open, to be rolled once for each copy:

- **Race** — a list of Races, each with a chance.
- **Class** — a list of Classes, each with a chance and a level; a cleric's entry may name pools from which its domains are drawn without repeats.
- **Trained Skills** — a list of candidates: shuffle it and train as many, from the top, as the copy's Skill Pick Budget allows.
- **Chosen bonuses** — picks drawn at random from a list of Attributes. The same Attribute may come up more than once, and a repeat within one Tier's picks gains the smaller amount, as it does for anyone.
- **Spells** — a **spell loadout**: the spells the copy always takes, then a weighted list it draws the rest from. A copy buys or picks them as a character of its Class and level would, and can never know more than such a character could. A cleric's loadout may also name its deity and the domains it favors.
- **Gear** — one table for the copy's weapons, armour and pocket change, another for what it drops when it falls (the Equipment chapter).

To roll on a list of chances, roll a percentage with two d{{Die Size}}s — tens and ones, reading a {{Die Size}} as zero and a double zero as one hundred — and read down the list, adding the chances as you go. The first entry whose running total reaches your roll is the result; the last entry takes whatever is left of the hundred.

## For the DM — Random encounter tables

@implementation
A **Random Encounter Table** builds a group of Creatures for you. Read its rows from top to bottom. Each row names templates and how many copies of each to spawn, and is one of these kinds:

- **Guaranteed** — it always happens.
- **Chance** — roll a percentage; it happens if the roll is no higher than its chance.
- **Weighted choice** — several results, each with a chance, rolled like the lists above; a roll past the last entry means nothing happens.

A row may be made conditional on an earlier row, and is skipped without rolling unless that row happened.

The number of copies is a plain number or a dice expression — so many dice of a stated size, plus or minus a fixed amount, such as two four-sided dice plus one — rolled when the row happens. A row may also give its copies a different name or a different table of drops. Nothing joins a fight until you put it there (the Combat chapter).

## What lives in the next chapter

@player
This chapter ends with a Creature and its ranks. The next chapter, **Skills**, turns ranks and Attributes into dice: what a Skill is, Prowess, the Dice Cap, and what it costs to attempt something you never trained.

## Common types

### Creature Record

The on-disk shape persisted in the `creatures_data_*.example.{json,yaml}` files (and the consuming project's runtime equivalent). See the note at the end of this common type for the multi-file pattern.

| Field | Type | Default on load | Description |
|---|---|---|---|
| `id` | integer | required | Creature ID. Unique across the dataset. |
| `name` | string | required | Display name. |
| `player` | string or null | null | Name of the player running this Creature. Empty for Creatures the DM runs. Stored as metadata; Creatures does not interpret. |
| `group` | string | `""` | Group classification (`pc`, `npc`, `enemy`, etc.). |
| `tags` | list of string | `[]` | Free-form tags. Tags drive Tier auto-computation via `Tier Breakpoints` and may be referenced by other domains. |
| `race` | string | required | Key into `creatures_race.yaml`. Names a single Race entry. Multi-level inheritance is expressed through that entry's `parent:` chain — there is no separate `race_aspect` field. |
| `feats` | list of `{feat, grant, choice}` | `[]` | The Feats the Creature holds ([feats_design.md](../feats/feats_design.md)): the Feat, the Feat Grant whose Slot it spent, and its Feat Choice where it has one (a list where it chose several). A pick saved under the earlier `race_choices.elven_study` is read as the Elven Study Feat, and written back as one. |
| `attributes` | map of attribute key → integer | required | The six raw scores (`str`, `dex`, `con`, `int`, `wis`, `cha`). Every key is required; default zero is *not* assumed. |
| `tier` | integer or null | null | Tier Override. When non-null, *Get Tier* returns this verbatim and Tier Breakpoints are ignored. When null, Tier is auto-computed from Total Class Level against the breakpoint list selected by the Creature's `tags`. |
| `hide_tier` | boolean | false | Display-only flag. When true, the Creature's Tier is withheld from the rendered sheet (the real Tier is still stored and still drives HP/Mana/Toxicity and every other formula). For Creatures whose power level is meant to be hidden from players. |
| `advancement` | Advancement Block | `{}` | Holds the Creature's classes and tier attribute advancement picks. See *Advancement Block* below. |
| `loot_table` | string or null | null | Optional Loot Table ID (defined in Equipment). When set, Equipment's *Collect Combat Loot* rolls this table for the Creature on top of moving its Inventory. |
| `equipment_table` | string or null | null | Optional Equipment Loot Table ID rolled **once at spawn time** to generate the Creature's starting loadout — equipped gear, ammunition, and pocket change. Distinct from `loot_table` (death drops). The consuming project rolls it immediately after *Spawn Creature From Template* (see that entry point). |
| `spell_loadout` | string or null | null | Optional Spell Loadout ID (`spell_loadouts.yaml`) rolled **once at spawn time** into the spells of the spawn's caster Class Entry; see *Roll Spell Loadout*. The spawn does not keep the field. |
| `race_table` | list of `{race, chance}` | `[]` | Optional weighted race list rolled **once at spawn time** to choose the spawn's `race` (e.g. a Slaver that is 50% orc, else human/elf/dwarf). `chance` values are absolute and conventionally sum to 1; leftover probability falls through to the last entry. Every `race` must resolve in `creatures_race.yaml`. The template's own `race` field is the default shown before any spawn. *Spawn Creature From Template* resolves the table to a concrete `race` and clears it on the spawn. |
| `class_table` | list of `{class, chance, level?, skills?, choices?, domain_picks?}` | `[]` | Optional weighted class list rolled **once at spawn time** to choose the spawn's class (e.g. a Slaver that is 50% warrior, else fighter/cleric/rogue). The chosen entry **replaces** `advancement.classes` with a single Class Entry (`level` defaults to 1; `skills`/`choices` optional). `chance` semantics match `race_table`. Every `class` must resolve in `creatures_advancement.yaml`. The template's own `advancement.classes` is the default shown before any spawn. An optional `domain_picks` (list of `{count, from}`) rolls that many **distinct** Cleric domains from each pool (never repeating across draws) and writes them to the spawn's `choices.domains` — used to give a cleric spawn a randomized domain spread. |
| `skill_table` | list of skill keys | `[]` | Optional candidate skill list. At spawn the list is shuffled and the first **N** are assigned to the spawn's (single) class, where N is the Skill Pick Budget — `Skill Pick Formula` (`{{Skill Pick Formula}}`) evaluated against the spawn's resolved Effective Intelligence and the rolled class's `bonus_skills`. The count does **not** scale with Class Level (higher level advances the chosen skills, it does not grant more of them). Entries may be Set Instances (`perform_percussion`) but not bare Set Skill keys. |
| `tier_advancement_table` | `{count, from}` or null | null | Optional spec rolled **once at spawn time** to fill Tier Attribute Advancement: `count` picks, each chosen uniformly (repeats allowed) from the `from` attribute list, appended to `tier_attribute_advancement`. Used to randomize a tiered creature's chosen attribute bonuses (e.g. a Tier-2 Lieutenant's two picks across Str/Con/Cha/Dex). |
| `metadata` | dict | `{}` | Caller-supplied free-form data. Creatures does not interpret. Used by consuming projects for portrait paths, custom flags, etc.: `creature_token` is the map token image, `portrait` the picture at the top of the sheet (both web paths). |

`mana_spent`, `hp_damage`, equipped items, active Conditions, and similar runtime state are **not** stored on the Creature record — they live in Conditions, Equipment, and elsewhere, keyed by Creature ID.

The persisted dataset is split across multiple files using the pattern `creatures_data_<suffix>.example.{json,yaml}` — by project convention, one each for PCs (ids 1..99), enemies and templates (100..1999), and NPCs (2000+). The loader concatenates every matching file into one dataset; the `id` field must be unique across every file. Creatures itself is indifferent to which file a record lives in.

A campaign's own copy of a file (`data/creatures_data_<suffix>.yaml`) replaces the `.example` file of the same name. Once the campaign has any creature file of its own, every example file it still reads is copied into `data/` and the examples are not read again, so a later change to an example never reaches a running campaign. Should an example ever share an id with one of the campaign's own records (a Creature spawned there first), the campaign's record wins and the example's is dropped, with a warning; two of the campaign's own files sharing an id is an error. A load that fails keeps nothing.

### Advancement Block

The `advancement` field of a Creature Record.

| Field | Type | Default | Description |
|---|---|---|---|
| `classes` | map of class key → Class Entry-or-int | `{}` | One key per Class the Creature has levels in. The value is either an integer (shorthand for `{ level: N }` with no trained skills and no choices) or a full Class Entry (see below). |
| `tier_attribute_advancement` | list of attribute keys | `[]` | Flat list of focused-bonus picks made at each Tier-Up, in order. The list is chunked by `Tier Inherent Chosen Bonus Count[tier]`: the first `count[2]` entries are Tier 2's picks, the next `count[3]` entries are Tier 3's picks, etc. A list shorter than the cumulative count up to the Creature's current Tier means the trailing Tiers' chosen bonuses simply don't apply (the Creature has forgone those picks). |

### Class Entry

The value under a key in `advancement.classes`.

| Field | Type | Default | Description |
|---|---|---|---|
| `level` | integer | required | Class Level (≥ 0). |
| `skills` | list of string | `[]` | Skill keys the Creature has chosen to train in this Class. Set Instances are valid (e.g. `perform_dance`); bare Set Skill keys (ending in `_`) are not. A key that is no Skill of the catalog is ignored, never read as another Skill; the same holds for a `class_table` entry's `skills` and for `skill_table`. |
| `choices` | dict | `{}` | Per-Class catalog choices. Free-form keys; the consuming Class entry interprets each one. Common keys include `versatile_performance: [<Perform suffix or key>, ...]` (the Perform Skill a Bard chose for Versatile Performance: `[sing]`), `spellcasting: [<spell_name>, ...]` (the spells chosen for the Class's Spellcasting-type ability — Bardic Spellcasting, Arcane Spellcasting, Druidic Spellcasting, or the Cleric's `domain` resolution), `deity: <name>` and `domains: [<name>, ...]` (Cleric — as many domains as the Class's `spell_selection.domains`; the legacy single `domain: <name>` is still accepted), Bard's Versatile Performance subject, etc. Creatures stores and round-trips the dict opaquely; spells listed under `choices.spellcasting` are surfaced as Granted Abilities by *Get Granted Abilities*. |

A bare integer in place of a Class Entry is shorthand: `fighter: 1` is equivalent to `fighter: { level: 1 }`.

### Race Entry (catalog)

The schema for entries in `creatures_race.yaml`. Looked up by the `race` key. Race entries form a chain via `parent:` — a child race inherits and extends its parent. A `race:` field on a Creature names a single (typically leaf) entry; *Look up Race* walks the chain to assemble the effective Race.

| Field | Type | Default | Description |
|---|---|---|---|
| `parent` | string or null | null | Key of the parent Race entry. The chain ends at an entry whose `parent` is null. |
| `size` | string | from parent (first-in-chain wins) | Creature size category (`small`, `medium`, etc.). |
| `speed` | integer | `Default Base Speed` config ({{Default Base Speed}}; first-in-chain wins) | Base speed in feet. |
| `attribute_adjustments` | map of attribute key → integer | `{}` | Adjustments to attributes contributed by this Race entry. `all: N` is shorthand for `+N` to every attribute and is mutually exclusive with per-attribute entries on the same entry. Adjustments accumulate down the chain (root + intermediate + leaf). |
| `attribute_substitution` | map of attribute key → attribute key | `{}` (first-in-chain wins) | An attribute the Race has no score in, mapped to the attribute used everywhere in its place. Undead: `{ con: cha }`. See *Attribute substitution*. |
| `abilities` | list of Race Ability Entry | `[]` | Race Granted Abilities. Concatenates down the chain with child-wins dedup on ability name. |
| `weapon_proficiencies` | list of string | `[]` | Weapons the Race is proficient with, as in a Class's list: a `proficiency` or one weapon's name. Concatenates down the chain. Elf: `[Longbow, Rapier]`. |

#### Race Ability Entry

| Field | Type | Default | Description |
|---|---|---|---|
| `name` | string | required (unless context entry) | Ability name. |
| `min_level` | integer | rolling default | Minimum Tier at which the ability becomes active. |

A bare `{ min_level: N }` (no `name`) entry inside `abilities` is a **context entry** — it becomes the rolling default `min_level` for following ability entries until the next context entry. Context entries are flattened at config-load time; the runtime catalog contains only resolved ability entries with explicit `min_level`.

#### Race Chain Walk

When resolving a Race key:

1. Start at the named entry.
2. Walk `parent` chain to the root, collecting entries in leaf-first order.
3. **Size and Speed**: take the first non-null value encountered (leaf wins).
4. **Attribute Adjustments**: accumulate per-attribute amounts across the entire chain.
5. **Abilities**: concatenate from root to leaf; when a leaf ability shares a `name` with an ancestor's, the leaf entry overrides the ancestor's (child wins).

### Class Catalog Entry

The schema for entries in `creatures_advancement.yaml`'s `Classes:` map. Looked up by class key.

| Field | Type | Default | Description |
|---|---|---|---|
| `parent_class` | string or null | null | When non-null, this Class is an **Archetype** of the named parent Class. See *Archetype* below. |
| `npc_class` | boolean | false | When true, this is an NPC/enemy-only Class (e.g. `warrior`, `serf`) excluded from the player-character class picker (*pc_class_keys*). Otherwise a normal Class in every mechanical respect. |
| `martial_advancement` | enum | required | One of `aligned`, `unaligned`, `opposed`. The rate at which each Class Level adds Martial ranks. (Martial is computed from this field, not from any proficiency list.) |
| `bonus_skills` | integer | 0 | Bonus Skill picks of the Class, read by the `Skill Pick Formula` and the `Multiclass Skill Pick Formula`. *Level Up* asks for the Skills those formulas count; nothing else enforces trained-skill counts. |
| `mana_per_level` | integer | 0 | Mana per Class Level contributed by this Class. Folds into Max Mana on top of the per-Tier `Mana Base Formula`. |
| `saves` | map | required | Save Attribute categorization. Has two sub-keys: `aligned` (the Save Attributes that advance at the fast `aligned` rate) and `opposed` (Save Attributes that advance at the slow `opposed` rate). A Save Attribute in **neither** list advances at the medium **`unaligned`** rate. The two lists must be disjoint. (Every shipped Class lists two Saves in `saves.aligned` and the other four in `saves.opposed`.) |
| `aligned_proficiencies` | list of string | none | Skills that advance at the `aligned` rate. Mutually exclusive with `unaligned_proficiencies` *at the top level of a non-Archetype Class*. Set Skill keys (ending `_`) are valid; any Set Instance whose prefix appears here is treated the same way. |
| `unaligned_proficiencies` | list of string | none | Inverse form. Skills that advance at the `unaligned` rate; every Skill *not* listed advances at the `aligned` rate. Use when most Skills are aligned (e.g. Bard). Mutually exclusive with `aligned_proficiencies` at the top level of a non-Archetype Class. |
| `opposed_proficiencies` | list of string | `[]` | Skills that advance at the `opposed` rate. Combines with either `aligned_proficiencies` or `unaligned_proficiencies`; takes precedence over the default for the Skills listed here. |
| `ability_progression` | map of integer (Class Level) → list of string | `{}` | Class Ability Progression. |
| `granted_spells` | list of Catalog Ability name | `[]` | Spells every Creature of this Class learns regardless of their `choices`. Choice-dependent spells live elsewhere: a Cleric's chosen domains grant no Spell, they add the series whose `domains` name them (`../abilities/spells.yaml`) to those the Cleric may pick (*Level Up*). |
| `casting_skill` | Skill key | none | The Skill the Class casts its own Spells with, whatever Skills a Spell lists. A bare Set Skill key (`perform_`) stands for any Skill of the set its caster has trained. Absent on a Class that casts nothing. See *Casting Skill*. |

A non-Archetype Class that declares neither `aligned_proficiencies` nor `unaligned_proficiencies` has no inclusion / exclusion declaration: every trained Skill advances at the `unaligned` rate unless it appears in `opposed_proficiencies`. Declaring both `aligned_proficiencies` and `unaligned_proficiencies` on a non-Archetype Class is a configuration error.

A Class entry that omits `mana_per_level` is treated as `mana_per_level: 0`.

### Archetype

A Class with a non-null `parent_class` is an **Archetype** of that parent. Archetypes do not extend their parent's skill / save / ability rules transparently the way Sub-Classes would — they form a separate progression that *replaces* the parent's at the Creature level.

Rules:

- A Creature cannot hold levels in both a Class and one of its Archetypes simultaneously. The validator rejects records that violate this rule.
- A Creature may multi-class across unrelated Classes (e.g. Rogue + Fighter), and may multi-class across an Archetype and any Class that is *not* its parent (e.g. Arcane Trickster + Fighter, Arcane Trickster + Cleric).
- An Archetype Class Entry inherits absent top-level fields from its parent: `martial_advancement`, `saves`, `bonus_skills`, `mana_per_level`, `granted_spells`, `spell_selection`, `casting_skill`, `aligned_proficiencies`, `unaligned_proficiencies`, `opposed_proficiencies`. When the Archetype declares one of those fields, it replaces the parent's.
- An Archetype's `ability_progression` extends the parent's: at each Class Level, the Archetype's list is appended to the parent's. The parent and Archetype must not name the same Ability at the same Level (validator rejects).
- For proficiency-list inheritance: the parent's lists are taken as the baseline, and the parent's form (inclusion or inverse) is kept. The Archetype's lists, if present, move each named Skill to that rate and out of the others: an `aligned_proficiencies` entry leaves `opposed_proficiencies` and, for an inverse-form parent, leaves `unaligned_proficiencies` (so it falls to the inverse-form default, Aligned) — it does *not* turn the parent into an inclusion-form Class; an `unaligned_proficiencies` entry leaves `opposed_proficiencies` and the Aligned set; an `opposed_proficiencies` entry joins `opposed_proficiencies` and leaves the Aligned set.

This means a Creature with `arcane_trickster: 4` (and no explicit rogue entry) gets the merged level-1 / level-2 progressions of both Rogue and Arcane Trickster at Class Level 1 and 2 respectively — the Archetype's level count is what drives the lookup, not the parent's.

A Creature takes an Archetype with a level, once its Class Entry has `Archetype Level` levels: see *Level Up* in Operations.

### Effective Attribute Map

The output of *Get Effective Attributes*. A map from attribute key to integer. Always carries every Attribute key the project defines, even when the Creature has no specific bonus on that attribute (the value is just the Base Attribute plus Per-Tier Inherent Bonus in that case).

### Aggregated Modifier Entry

| Field | Type | Description |
|---|---|---|
| `target` | string | Verbatim from the Modifier Entry returned by Abilities. |
| `type` | string | Bonus Type Name. |
| `descriptors` | list of string | Verbatim. |
| `amount` | signed integer | The result of evaluating the Modifier Entry's `add`. Formulas are resolved against `level` — the level the Ability is held at: the Class Level for a Class's Ability, the Tier for a Race's or a Feat's — and `tier`. |
| `source` | string | The Ability name the entry came from. |

The output of *Get Aggregated Modifiers* is a list of these entries. Per-Bonus-Type stacking is the consumer's responsibility — Creatures does not collapse entries.

### Random Encounter Table Entry

The schema for entries in `random_encounter_tables.yaml`. Looked up by table key (the YAML map key — typically a snake_case identifier like `slave_lords_caravan`).

| Field | Type | Default | Description |
|---|---|---|---|
| `name` | string | the table key | Display name. |
| `rolls` | list of Random Encounter Row | required | Rows evaluated in order at *Roll Random Encounter* time. |

### Random Encounter Row

Shares Equipment's Loot Roll Row shape — the same Guaranteed / Independent Chance / Weighted Choice / Gated Weighted Choice variants, the same `when` filter, the same `as` publishing of a Roll Variable. The only difference is the row payload: a Random Encounter Row produces a list of Spawn Refs instead of Item Stacks. A Roll Variable published by a Random Encounter Row may be referenced in later rows' `when` filters identically to Equipment's behavior.

### Spawn Ref

One instruction inside a Random Encounter Row payload. Each Spawn Ref expands into one or more new Creature records via *Spawn Creature From Template*.

| Field | Type | Default | Description |
|---|---|---|---|
| `template_id` | integer | required | Creature ID of an existing Creature record (typically tagged `enemy_template`) to clone. |
| `count` | string or integer | `1` | Number of spawns to produce. May be a dice expression (e.g. `2d4`) evaluated at roll time. |
| `name_override` | string | optional | Display name applied to every spawn produced by this Ref. When omitted, spawns inherit the template's `name`. |
| `loot_table` | string | optional | Loot Table ID stored on each spawn's Creature record, overriding the template's `loot_table`. |

## Public entry points

Function names are conceptual labels; implementations choose their own symbols. Where another domain's documentation cites a name (e.g. `creature_lookup` in Combat), the parenthetical here matches that name for traceability.

### Look up Creature (`creature_lookup`)

Inputs: Creature ID.

Behavior: Find the Creature record by ID. Construct a Creature Accessor wrapping it. Subsequent calls on the Accessor read fresh from the same record.

Returns: a Creature Accessor, or null when no Creature has that ID.

### List Creatures

Inputs: optional `group` filter (string), optional `tags` filter (list of string — entries must all be present).

Behavior: Walk every loaded Creature record and emit those that match.

Returns: a list of `(Creature ID, name)` pairs in load order. Used by stub UIs that present a roster.

### Find Creature by Name

Input: a display name (string).

Behavior: Linear scan for the first Creature whose `name` matches exactly. Case-sensitive.

Returns: a Creature Accessor, or null.

The exact-match contract keeps this entry point deterministic. Callers wanting fuzzy or prefix lookup do their own normalization on the result of *List Creatures*.

### Get Tier

Input: Creature ID (or Accessor).

Behavior:

1. If the Creature's `tier` field is non-null, return it (the Tier Override).
2. Otherwise resolve Tier from `tags`:
   - For each tag that matches a key in `Tier Breakpoints`, compute the largest index `i` such that `breakpoints[i] ≤ Total Class Level`. Index 0 of every list must be 0, so a Total Level of zero produces Tier 0 on that list.
   - If at least one tag matched, the Tier is the **maximum** across those per-list Tiers.
   - If no tag matched, the Tier is the **minimum** Tier across every list in `Tier Breakpoints` — the cautious fallback for an unclassified Creature.

Returns: integer ≥ 0.

### Get Effective Attributes

Input: Creature ID (or Accessor).

Behavior: Run the *Effective Attribute Computation* pipeline (see Operations). Returns the full attribute map.

Returns: Effective Attribute Map.

### Get Speed

Input: Creature ID (or Accessor).

Behavior:

1. Walk the Creature's Race chain. The Speed is the first non-null `speed` value encountered (leaf wins), or `Default Base Speed` if no entry in the chain declares one.
2. Add aggregated Speed-targeted Modifier amounts, together with what the Creature's Active Effects add to `speed` (Conditions' *Get Modifiers*) — see *Aggregated Modifier Application to Speed* in Operations.

Returns: integer Speed in feet.

Negative results are clamped at zero. The Speed value Creatures returns is the Creature's baseline; Combat / Conditions apply terrain and Condition modifiers on top.

Class-level Speed bonuses (Barbarian's Fast Movement, Monk's Unarmored Movement, etc.) are not stored on the Class entry — they live on the Granted Ability that confers them, as a `modifiers:` entry targeting `speed`. The Aggregated Modifier folds them in via step 2.

### Get Granted Abilities

Input: Creature ID (or Accessor), optional `source` filter (`race`, `class`, or absent for all).

Behavior: Concatenate:

- Race chain Abilities whose `min_level` is ≤ the Creature's current Tier. Chain order is root → leaf; child entries override ancestors on name (see *Race Chain Walk*).
- For each Class Entry the Creature holds: when the Class is an Archetype, the merged `ability_progression` is the parent's progression with the Archetype's appended at each Class Level. For non-Archetype Classes, the Class's own progression. Take entries whose Class Level ≤ the Creature's Class Level in that entry.
- For each Class Entry, the resolved Class's `granted_spells` (the parent's, when the Class is an Archetype that does not override; the Archetype's, when it declares its own).
- For each Class Entry, every entry in `choices.spellcasting` (the spells the player picked for the Class's Spellcasting-type ability). Only counted when the Class's progression actually granted a Spellcasting-type ability at or before the Creature's Class Level. A name the spell Catalog no longer has (no spell, and no per-Tier variant of one) is ignored, never converted into another spell; the same holds for a second spell list (a Mystic Theurge's arcane spells). A Cleric's picked spell series is expanded as usual.
- For each Class Entry, choice-driven abilities looked up through external catalogs. A Cleric's `choices.deity` + `choices.domains` resolves, via `deities.yaml`: the Channel Divinity Talent of each chosen domain that is one of the deity's own domains; and, at Cleric Level ≥ `Deity Channel Divinity Level` ({{Deity Channel Divinity Level}}), the deity's own Channel Divinity Talent. (The legacy single `choices.domain` is treated as a one-element domain list.)
- What the Creature's active Feats grant: a Feat's `grants`, and its Feat Choice where the Feat has `grants_choice` (a Spell as a spell-like ability). An inactive Feat grants nothing.

Deduplicate while preserving first-encounter order. Filter by `source` when supplied.

A Race or Class ability that is a Feat Grant stays in the list under its own name; Feats reads the Slots from them.

Returns: a list of `{ name, source }` records. `source` is one of `race`, `class:<class_key>` or `feat:<Feat name>`. The Class source carries the Class key so consumers (e.g. Floor Ability's `level_for_ability`) can recover the granting Class. Spells contributed via `choices.spellcasting` (and via deity/domain) report the granting Class as their source.

#### Kesser — Reversal Table (d10)

The deity Kesser's level-{{Deity Channel Divinity Level}} Channel Divinity, **Kesser's Gambit** (`talents.yaml`, `roll_table: Kesser Reversal Table`), is a Reaction triggered on an attack or spell roll. The channeler rolls a d10 here; **Channel Successes** scale the entries. The table below is the canonical description; it is provided as data in `../abilities/roll_tables.yaml` and rolled in combat through the Roll Table Stub (`../ui/encounter_roll_table_stub.md`). Kesser's Ring (`../equipment/equipment_config.yaml` → *Unique Items*) grants the same Gambit, rolled with **Evocation** rather than a Cleric's **Invocation**.

| d10 | Effect |
|---|---|
| 1 | **Disaster.** Channel Successes are added or subtracted, whichever is worse for the cleric, to all checks. |
| 2 | **Backfire.** Attack causes a magical explosion. The damage dealt is dealt again to all creatures within 30'. A Charisma check against Channel Successes can reduce the damage taken by half. |
| 3 | **Sympathy.** Both attacker, channeler, and target take the attack's damage in full. Channeler can choose to increase or decrease damage by Channel Successes but must make the same choice for all affected creatures. |
| 4 | **Counter.** The target gets a free weapon attack after this attack resolves with starting successes equal to Channel Successes. |
| 5 | **Wild Deflection.** Attack changes target to a random creature in range instead — channeler picks if ties. |
| 6 | **Reversal.** Attacker and target swap tiers and dice for the attack. |
| 7 | **Surprise.** Target is flatfooted for this attack and all dice spent on defence are lost. Channeler can choose to increase or reduce damage dealt by Channel Successes. |
| 8 | **Naked.** Attacker's sword and target's armor teleport to a random square within 30'. Both gain a Charisma save against Channel Successes to resist. If a weapon teleports, the attack still resolves with a natural attack instead. |
| 9 | **Lucky Break.** All creatures gain a luck bonus or penalty on their roll equal to Channel Successes. |
| 10 | **Crit.** Channel Successes are added or subtracted, whichever is best for the channeler, to all checks. |

### Look up Class

Input: a Class key.

Behavior: Resolve through `creatures_advancement.yaml`'s `Classes:` map. When the entry has `parent_class`, apply the Archetype merge rules described above and return the resolved entry. The resolved entry retains the looked-up key (so `arcane_trickster` is reported as `arcane_trickster`, not `rogue`).

Returns: a Class Catalog Entry (post-merge for Archetypes), or null when the key matches nothing.

### Look up Race

Input: a Race key.

Behavior: Walk the `parent:` chain from the named entry. Apply the *Race Chain Walk* rules to produce a single resolved Race description.

Returns: a resolved Race Entry containing `size`, `speed`, `attribute_adjustments` (the per-attribute accumulated map), `attribute_substitution`, `abilities` (the chain-resolved list, with context entries flattened) and `weapon_proficiencies` (the chain's lists joined), plus the original `race_key` that was queried. Returns null when the key matches nothing.

### Get Aggregated Modifiers

Input: Creature ID (or Accessor), optional `target` filter (string).

Behavior: Walk every always-on Granted Ability via Abilities' *Get an Ability's Modifiers*. A Spell, or any Ability with an activation time, is skipped: its Modifiers come with the Effect its use lays. For each Modifier Entry, evaluate `add` against the level the Ability is held at and the Tier (see *Aggregated Modifier Entry*). Build an Aggregated Modifier Entry tagged with the source Ability name. Skip entries with `add = 0`. Filter by `target` when supplied.

Returns: a list of Aggregated Modifier Entries. Order: by Granted Ability order from *Get Granted Abilities*, then by Modifier Entry index within the Ability.

Per-Bonus-Type stacking is the consumer's concern (Combat folds these into Rolls; Conditions may bucket them with its own Active Effects). This entry point does not collapse.

### Get Max Hit Points

Input: Creature ID (or Accessor).

Behavior: Evaluate `HP Formula[tier]` from `creatures_advancement.yaml` against the Creature's Effective Constitution. Add `hp_bonus` Aggregated Modifier amounts (per-Bonus-Type stacking applied here — see Operations).

Returns: integer ≥ 0.

### Get Max Mana

Input: Creature ID (or Accessor).

Behavior: Evaluate `Mana Base Formula[tier]` from `creatures_advancement.yaml` against the Creature's Effective Intelligence. Add per-Class Mana contributions: each Class Entry contributes `class.mana_per_level × class.level`. Add `mana_bonus` Aggregated Modifier amounts.

Returns: integer ≥ 0.

### Serialization

- **Load Creatures** — accept a dict of `id → Creature Record`. Validate every entry (see *Validation* in Operations). Replace the loaded set.
- **Save Creatures** — produce the same shape.

Creatures does not own when to persist; the consuming project drives that.

## Creature Accessor

The interface returned by *Look up Creature*. Every method reads fresh from the underlying record.

| Method | Returns | Description |
|---|---|---|
| `id` | integer | Creature ID. |
| `name` | string | Display name. |
| `player` | string or null | The Player Name field from the record (null for DM-run Creatures). |
| `group` | string | Group classification. |
| `tags` | list of string | Tags. |
| `race` | string | The Race key stored on the record. The resolved Race chain is accessible via `record` or *Look up Race*. |
| `tier` | integer | Equivalent to *Get Tier*. |
| `total_level` | integer | Sum of Class Levels across the `advancement.classes` map. |
| `class_summary` | list of `(class_key, level)` | One per Class Entry, in stored order. Archetype keys are reported as themselves, not the parent's. |
| `level_for_class(class_key)` | integer | The Class Level the Creature has in the named Class. Zero when the Class is absent. |
| `attribute_value(attr)` | integer | Equivalent to *Get Effective Attributes*`[attr]`. The value Proficiencies and Combat read. |
| `base_attribute_value(attr)` | integer | The raw Base Attribute before Racial Adjustment and Inherent bonuses. UI surfaces consult this for display. |
| `ranks_for(key)` | integer | The Creature's ranks in the given concrete proficiency key. See *Ranks Computation* in Operations. The key must not end in `_`. |
| `rank_sources(key)` | list of `{class_key, level, category, rate, ranks}` | Each Class Entry's part in `ranks_for(key)`; the `ranks` sum to it. `category` is the Proficiency Category the Class gives the key (for a Skill, *Skill Rate Resolution* as if trained). `rate` is the category it advances at: null for a Skill the Class Entry has not trained, which gets no ranks. |
| `has_ability(name)` | boolean | True iff `name` appears in the Granted Abilities list. |
| `level_for_ability(name)` | integer | The level relevant to the granting source — Class Level when granted by a Class (including spells contributed via that Class's `choices.spellcasting` or `choices.deity`/`choices.domain`), the Creature's current Tier when granted by Race. Used by Proficiencies' Floor Ability and similar formulas. Zero when the Creature lacks the Ability. |
| `speed` | integer | Equivalent to *Get Speed*. |
| `max_hit_points` | integer | Equivalent to *Get Max Hit Points*. |
| `max_mana` | integer | Equivalent to *Get Max Mana*. |
| `hit_points_breakdown` | `{tier, formula, vars, base, modifiers, total}` | The parts behind *Get Max Hit Points*: the Tier's `HP Formula` entry, the values it read, its result, and the summed `hp_bonus` Aggregated Modifiers. `total` is `max_hit_points`. |
| `mana_breakdown` | `{tier, formula, vars, base, classes, modifiers, total}` | The parts behind *Get Max Mana*. `classes` lists `{class_key, level, per_level, amount}` for each Class Entry. `total` is `max_mana`. |
| `granted_abilities(source = null)` | list of `{name, source}` | Equivalent to *Get Granted Abilities*. |
| `aggregated_modifiers(target = null)` | list of Aggregated Modifier Entry | Equivalent to *Get Aggregated Modifiers*. |
| `spell_points` | list of `{class_key, mode, budget, spent, missing, not_allowed, over_tier, max_tier}` | One entry per Class Entry whose Class buys spell versions with points (Arcane Study Points or Spell Points): its budget, the points its picks spend, and the picks that break a rule. |
| `spell_study` | list of `{class_key, mode, free, forget, learn}` | One entry per such Class Entry: the points left and the changes *Study Spells* would accept now. See *Study Spells* in Operations. |
| `level_up_options` | list of `{class_key, level, new_class, tier, new_tier, tier_by_level, gains, tier_picks, archetypes, purchases}` | One entry per Class Entry the Creature has levels of its own in: what one more level there would bring. See *Level Up* in Operations. |
| `tier_attribute_advancement` | list of attribute keys | The stored flat list of focused-bonus picks. The chunking by Tier is internal to *Effective Attribute Computation*. |
| `record` | Creature Record | Read-only view of the raw record. Stubs use this for display fields Creatures has no opinion on. |

The Accessor never mutates the record. Mutations go through the *Update* entry points below.

### Update entry points

These mutate the underlying Creature Record and persist on Save Creatures.

- **Set Tier Attribute Advancement** — `(creature_id, [attribute keys])`. Replaces the entire flat list wholesale. Validates that every entry is a recognized attribute key. The validator does *not* enforce that the list length matches the Creature's current Tier — a list shorter than that is treated as forgoing trailing picks.
- **Set Tier Override** — `(creature_id, integer or null)`. Writes the Creature's `tier` field.
- **Set Class Level** — `(creature_id, class_key, level)`. Adds the Class Entry to `advancement.classes` when absent. Removing a Class is `level = 0` with a follow-up *Prune Empty Classes*. Rejects when adding a Class would violate Archetype Exclusivity (the Creature already has the parent or one of the named Class's siblings).
- **Set Trained Skills** — `(creature_id, class_key, [skill_keys])`. Replaces the list under that Class Entry's `skills` field.
- **Set Class Choices** — `(creature_id, class_key, choices_dict)`. Replaces the named Class Entry's `choices` map wholesale. Cleric's `{deity: "...", domain: "..."}`, a spellcaster's `{spellcasting: [<spell_name>, ...]}`, Bard's Versatile Performance choice, etc., all route through this. The dict is stored opaquely; Creatures does not validate the keys or values beyond confirming they're a string-keyed dict.
- **Study Spells** — `(creature_id, class_key, forget, learn, replace)`, the last three each a spell version name or null. Makes one change to that Class Entry's `choices.spellcasting` under *Study Spells* (Operations), keeps the entry's other choices, and saves the Creature's data file. Returns null, or the reason the change was refused — the picks are then left as they were. Rejects a Creature without that Class, and a Class that buys no spell versions with points.
- **Level Up** — `(creature_id, class_key, picks)`, the picks being `archetype` (a class key), `tier_picks` (attribute keys), `skills` (class key → Skill keys), `deity`, `domains`, `spells` (spell series, or spell names) and `purchases` (a list of `{learn, replace}` spell version names); each may be left out when the level does not ask for it. Raises that Class Entry by one level — or adds it at level 1 — under *Level Up* (Operations), stores the picks, and saves the Creature's data file. Returns null, or the reason the level was refused — the record is then left as it was.

*Set Class Level* does not fill `tier_attribute_advancement` when the new level reaches a Tier: until entries are appended to the list, that Tier's chosen bonuses simply don't apply. *Level Up* is the entry point that asks for them.

### Spawn Creature From Template

Inputs: `template_id` (integer Creature ID of an existing record), optional `name_override`, optional `loot_table` override.

Behavior:
1. Read the template's Creature Record. Refuse if not found.
2. Allocate a fresh ID — one past the current maximum across every loaded Creature Record (all `creatures_data_*` files combined).
3. Deep-copy the template's fields into a new Creature Record at the new ID. Apply `name_override` and `loot_table` overrides when provided.
4. Add the new record to the dataset.

Returns: the new Creature ID.

The new record is persistent — it lives in the same dataset as PCs and templates and is round-tripped by Save Creatures. Lifecycle management (deletion after combat resolution) is the caller's responsibility. The post-combat loot stub in Equipment is the conventional caller for cleanup via *Delete Creature*.

When the template carries a `race_table`, the spawn rolls it (weighted by `chance`, using the caller-supplied `rng`) to pick a concrete `race`, writes that onto the spawn, and clears the spawn's `race_table`. The consuming project seeds this resolved `race` as a roll variable when rolling the `equipment_table`, so race-aware loadouts can branch with `when: { race: <race> }`. A `class_table` resolves the same way (same `rng`): the chosen entry replaces the spawn's `advancement.classes` with one Class Entry, and the table is cleared. A `spell_loadout` is rolled after these (see *Roll Spell Loadout*).

The spawn deep-copies the template's `equipment_table` (when present). Creatures itself does not roll it — generating the spawn's loadout is the consuming project's job, performed immediately after this call (and after *Roll Random Encounter*): roll the `equipment_table` via Equipment's *Roll Loot Table*, *Add Item* each produced Stack to the spawn, then *Reconcile Loadout*. Equipped rows in the table become the spawn's combat loadout; non-equipped rows (coins, trophies) are carried and collected by *Collect Combat Loot* on death.

### Roll Spell Loadout

A template's `spell_loadout` names a **Spell Loadout** (`spell_loadouts.yaml`). *Spawn Creature From Template* rolls it last, with the same `rng`, once the spawn's race, Class, skills and Tier picks are settled; the spawn's `spell_loadout` is then cleared. The loadout fills the first Class Entry whose `spell_selection.mode` is `prepared`, `spontaneous` or `divine`. A spawn with no such Class Entry keeps its choices as they are.

| Field | Type | Meaning |
|-------|------|---------|
| `always` | list of entries | Bought first, in the order written. |
| `from` | list of entries | The weighted pool the rest is drawn from. |
| `deity` | list of deity names | Cleric loadouts only: the deities one is drawn from. Absent: any deity. |
| `domains` | list of domain names | Cleric loadouts only: the domains the spawn prefers. |

An entry is a spell series (a bare name, or `{ series:, weight: }`) or one version of a series (`{ spell:, weight: }`). `weight` defaults to 1. An entry the Class cannot learn is ignored.

**Classes that buy versions with points** (`prepared`, `spontaneous`). Every purchase follows *Study Spells*: the Class's pool, its budget at the spawn's Class Level and Effective Intelligence, its costs, the Spell Tier Limit, and for a Prepared Caster the lower versions a version rests on. Picks the Class Entry already holds are kept and count against the budget.

1. An entry's purchase is the highest version it covers that the points left can pay for, above any version of that series already held. A series covers all its versions; a `spell` entry covers that version and the ones below it. A Prepared Caster buys the lower versions it lacks with it, and the whole purchase must fit. A Spontaneous Caster holding a lower version buys the new one in its place, for the difference. Where a series has several versions at one Tier, one of them is drawn.
2. Each `always` entry makes its purchase, in order. One that can buy nothing is skipped.
3. Then, while any `from` entry has a purchase: one of those is drawn by weight and makes it.

Points left over stay unspent.

**A Class that picks a deity** (`divine`).

1. **Deity**: the one the Class Entry already has (a `class_table` row may give one), else one drawn from the loadout's `deity` list.
2. **Domains**, up to the Class's `spell_selection.domains`, none of them anathema to the deity: those the Class Entry already has, then draws from the loadout's `domains`, then draws from every other domain.
3. **Series**, up to the Class's `spell_selection.series_picks`, all of them series a Cleric with those domains may pick: those the Class Entry already has, then the `always` entries in order, then weighted draws from `from`, then draws from the rest.

The consuming project seeds the spells the spawn knows as the roll variable `spell` when it rolls the `equipment_table`: every version name the spawn holds and the name of each one's series, so a loadout row can read `when: { spell: Fireball }`.

### Delete Creature

Inputs: Creature ID.

Behavior: Remove the Creature Record from the dataset. Idempotent — no error if the ID is absent.

Returns: nothing.

Creatures does **not** cascade the delete into other domains. Callers are expected to clean up Conditions state, Equipment inventory owned by `creature:<id>`, and any Combat Combatant pointing at the deleted ID — typically via Equipment's post-combat loot stub, which composes *Collect Combat Loot* + Combat's *Remove Combatant* + *Delete Creature* in sequence.

### Roll Random Encounter

Inputs: Random Encounter Table ID, optional Random Seed (for deterministic testing).

Behavior:
1. Read the Random Encounter Table by ID.
2. Iterate the table's `rolls` in order. For each Random Encounter Row:
   - Evaluate `when` against the current Roll Variables; skip if any pair mismatches.
   - Resolve the Row by its shape (Guaranteed / Independent Chance / Weighted Choice / Gated Weighted Choice).
   - If the Row publishes via `as`, store the resulting `key` in Roll Variables. A skipped Row does not publish.
3. For each Spawn Ref in every resolved row, evaluate `count` (dice expressions roll now) and call *Spawn Creature From Template* that many times with the Ref's overrides. Collect the new Creature IDs in roll order.

Returns: the list of new Creature IDs.

*Roll Random Encounter* does not add the new Creatures to any Combat. The caller follows up with Combat's *Add Combatant* per ID.

### Load Random Encounter Tables / Save Random Encounter Tables

- **Load Random Encounter Tables** — accept a dict of `table_id → Random Encounter Table Entry`. Validate every entry (rows reference real template IDs; `count` parses; `loot_table` overrides reference real tables in Equipment). Replace the loaded set.
- **Save Random Encounter Tables** — produce the same shape.

### Add Random Encounter Table / Remove Random Encounter Table

- **Add Random Encounter Table** — `(table_id, Random Encounter Table Entry)`. Validates and inserts; refuses on duplicate ID.
- **Remove Random Encounter Table** — `(table_id)`. No-op when absent.

## Operations

### Effective Attribute Computation

Reads the Creature Record. For each attribute `a`:

1. `base = attributes[a]`.
2. `racial = racial_adjustment_for(race)[a]` — see *Racial Adjustment Resolution*.
3. `per_tier = Tier Minimum Inherent Bonus[tier]` — read directly from `creatures_config.yaml`'s per-Tier list.
4. `chosen` = the sum, over Tiers `2..tier`, of what that Tier's picks of attribute key `a` add: `Per-Tier Inherent Chosen Bonus Amount` for the first pick of `a` at the Tier, and `floor(Per-Tier Inherent Chosen Bonus Amount / Repeated Chosen Bonus Divisor)` for each further pick of `a` at the same Tier. A Tier's picks are its slice of `tier_attribute_advancement`: the slice is built by walking the Tiers in order, taking `Tier Inherent Chosen Bonus Count[t]` entries from the head of the list for each Tier `t`. Tier 1 grants only the Per-Tier Inherent Bonus, not the Chosen Bonus — the Chosen Bonus begins at Tier 2.
5. `effective = max(Minimum Attribute Score, base + racial + per_tier + chosen)` — every Effective Attribute floors at `Minimum Attribute Score` ({{Minimum Attribute Score}}), so racial penalties (notably beasts' -8 Int) never drive a score below it.
5a. Ability Damage: `effective = max(0, effective − damage)`, `damage` being Conditions' Ability Damage to `a`, all Severities summed. Every reader — Checks, Saves, Hit Points, Mana Max, the Toxicity Threshold — gets the lowered score. The score before this step is the *Undamaged Attribute*.
6. An attribute in the Race's `attribute_substitution` takes the effective value of the attribute it maps to (Undead: Constitution = Charisma). Its own `attributes` value is ignored.

With the default `Tier Minimum Inherent Bonus: {{Tier Minimum Inherent Bonus}}`, step 3 produces +{{Tier Minimum Inherent Bonus > 0}} at Tier 0, +{{Tier Minimum Inherent Bonus > 1}} at Tier 1, +{{Tier Minimum Inherent Bonus > 2}} at Tier 2, and so on. Tier 1 is the first Tier with a non-zero Per-Tier Inherent Bonus; Tier 2 is the first Tier with chosen bonus picks (per `Tier Inherent Chosen Bonus Count: {{Tier Inherent Chosen Bonus Count}}`).

### Attribute substitution

Undead have no Constitution score and use Charisma in its place (`creatures_race.yaml`: `attribute_substitution: { con: cha }`). Every reader of Constitution — Hit Points, saves, the Combat Pool — gets Charisma through step 6 of *Effective Attribute Computation*, and the attribute breakdown reads `base (cha)`.

A substituted attribute has no score of its own, so the Accessor's *Scored Attributes* (the Undamaged Attributes less the substituted ones) is what Conditions is given for its attribute-at-zero and death checks: Ability Damage to an Undead's Constitution never drops or kills it.

### Tier Attribute Advancement Chunking

The `tier_attribute_advancement` list is interpreted Tier-by-Tier. Walking Tiers `t = 2, 3, …, Creature's current Tier`, take `Tier Inherent Chosen Bonus Count[t]` entries from the head of the unconsumed portion of the list. The entries taken on Tier `t` are that Tier's picks.

A list shorter than the cumulative count is allowed and means the trailing Tiers' picks are forgone. A list longer than the cumulative count is also allowed (storing future picks ahead of time); only the chunks up to the Creature's current Tier apply.

### Racial Adjustment Resolution

Resolve the Race chain (root → leaf). Per attribute, sum the contributing entry's `attribute_adjustments[a]` (when present) across every entry in the chain. The `all: N` shorthand on any single entry expands to `+N` on every attribute key the project defines; mixing `all` with per-attribute entries on the same entry is rejected at load time.

### Ranks Computation

Given a proficiency key:

1. **Save key** (`<attr>_save` where `<attr>` is a recognized attribute key, by convention used by callers that build save Rolls): for each Class Entry, the rate is `aligned` if `<attr>` is in the resolved Class's `saves.aligned`, `opposed` if `<attr>` is in `saves.opposed`, otherwise `unaligned` (the medium rate — the rate for a Save Attribute the Class lists in neither set). `ranks = sum over Classes of floor(Class Level × Proficiency Advancement Rates[rate])`. Every Class contributes to every Save Attribute — "every Class trains every Save."
2. **Martial** (literal key `"martial"`): `ranks = sum over Classes of floor(Class Level × Proficiency Advancement Rates[resolved_class.martial_advancement])`. Martial is computed from the Class's `martial_advancement` field, never from `aligned_proficiencies`/`unaligned_proficiencies`/`opposed_proficiencies` — those lists never name `martial`. The `martial` entry in `skills.yaml` exists only to supply the driving attribute (`dex`) for Proficiency Prowess.
3. **Skill key** (any other key): for each Class Entry, run *Skill Rate Resolution* (see below) to obtain a rate of `aligned`, `unaligned`, `opposed`, or null. A null rate means the Creature gains no ranks for that Skill from that Class (untrained-and-not-opposed); the Skill is treated as zero contribution from that Class. `ranks = sum over Classes of floor(Class Level × Proficiency Advancement Rates[rate])` summing only Classes that produced a non-null rate.
4. **Granted-Ability ranks** are not produced here; Abilities don't add ranks, they add Modifiers via `modifiers:`.

The Floor Ability lift is *not* applied here — Proficiencies handles that on top of the ranks Creatures returns. Creatures returns ranks; Proficiencies layers the Floor Ability.

### Skill Rate Resolution

Given a queried Skill key `k` and a resolved Class entry (Archetype-merged when applicable), the rate is determined in this order. A null rate means the Creature gains no ranks from that Class for this Skill.

1. If `k` is not in the Creature's `skills` list for this Class Entry, the rate is null. Untrained Skills accrue no ranks regardless of how the Class categorizes them.
2. Otherwise, if `k` (or `k`'s longest matching Set Skill prefix) appears in the resolved Class's `opposed_proficiencies`, the rate is `opposed` — unless the Class Entry's `choices.deity` lists `k` in its `unaligned_proficiencies` ([deities.yaml](deities.yaml)), which makes it `unaligned`.
3. Otherwise, if the resolved Class effectively declares `aligned_proficiencies` (inclusion form): if `k` (or its prefix) appears in the list, the rate is `aligned`; otherwise `unaligned`.
4. Otherwise, if the resolved Class effectively declares `unaligned_proficiencies` (inverse form): if `k` (or its prefix) appears in the list, the rate is `unaligned`; otherwise `aligned` (the inverse-form default).
5. Otherwise (the resolved Class declares neither inclusion nor inverse form): the rate is `unaligned`.

For an Archetype, the effective proficiency lists are computed per *Archetype* in Common Types: the parent's lists and form are the baseline and the Archetype's lists move the Skills they name. A Skill the Archetype names in `aligned_proficiencies` is Aligned even if the parent did not categorize it; every Skill it does not name keeps the parent's rate.

The Set Skill prefix resolution reuses Proficiencies' *Prefix Match* rule: a bare Set Skill key (e.g. `perform_`) in any of the three lists matches every Set Instance (`perform_sing`) the Creature could train.

### Aggregated Modifier Application to Speed

In step 2 of *Get Speed*, the Creature's unconditional Aggregated Modifiers with `target = "speed"` (those with no `descriptors`) and the `speed` Modifiers of its Active Effects apply together with per-Bonus-Type stacking: within each Bonus Type, the largest positive amount and the most-negative amount (each appearing only if at least one entry of that sign exists) survive; sum the survivors.

This mirrors Conditions' *Get Modifiers* shape so the consuming project's Modifier handling is uniform across "always-on from Granted Abilities" (Creatures) and "active per-Creature Effects" (Conditions). Combat is the natural consumer when both are needed.

### Max Hit Points and Max Mana Formula Composition

`Max HP = floor(HP Formula[tier])` where `HP Formula` is a per-Tier list of expressions in `creatures_advancement.yaml`. The expressions reference `con` — substituted with the Creature's Effective Constitution at evaluation time. The resulting integer is added to the per-Bonus-Type aggregated `hp_bonus` amount.

`Max Mana = floor(Mana Base Formula[tier]) + sum over Classes of (resolved_class.mana_per_level × class.level) + aggregated mana_bonus`. `Mana Base Formula` is a per-Tier list of expressions in `creatures_advancement.yaml`.

Both formulas accept `+`, `-`, `*`, `/`, `()`, integer literals, and the attribute symbols `str` / `dex` / `con` / `int` / `wis` / `cha` (resolved to the Creature's Effective Attribute). Other symbols are a configuration error. Division rounds down, so `floor(…)` may be written around one and changes nothing.

A Tier beyond the configured `HP Formula` or `Mana Base Formula` array is an error rather than a clamp.

### Tier Attribute Advancement Validation

When *Set Tier Attribute Advancement* is called with list `L`:

- Every entry of `L` must be a recognized attribute key.
- The list length is not strictly bounded — entries beyond the cumulative `Tier Inherent Chosen Bonus Count` summed up to the Creature's current Tier are allowed (they store future picks). Entries past the current Tier's reach simply don't apply yet.

Duplicates within `L` are allowed. The same attribute picked again at a later Tier gains the full amount again; picked twice on one Tier-Up, the second pick gains `floor(Per-Tier Inherent Chosen Bonus Amount / Repeated Chosen Bonus Divisor)`.

### Archetype Resolution

Resolve a Class Entry's key against `creatures_advancement.yaml`'s `Classes:` map:

1. If the key matches an entry whose `parent_class` is null, return it verbatim.
2. If the key matches an entry whose `parent_class` is non-null, apply the Archetype merge rules (see *Archetype* in Common Types) against the parent and return the merged entry. The resolved entry retains the looked-up Archetype key.
3. If the key matches nothing, raise a configuration error at load time. Lookups at runtime treat the unknown key as zero contribution and emit a warning.

The Class Entry on the Creature always carries the resolved key — whether top-level Class or Archetype — so reverse lookups (Granted Ability source attribution) name the Archetype when the Creature took the Archetype.

### Casting Skill

The Skill a Creature casts a Spell with is decided by where it has the Spell from, not by the Skills the Spell lists alone:

1. **A Spell a Class gave it** (*Get Granted Abilities*, source `class:<key>`) is cast with that Class's `casting_skill`. Where that is a bare Set Skill key, the Spell decides which Skills of the set serve. A Spell that names Skills of the set (`perform_woodwind`) is cast with one of those, trained or not. A Spell that lists the bare Set Skill key, or no Skill of the set, is cast with any Skill of the set its caster has trained. Among the Skills that serve, the caster picks at each cast; with none picked, the one of them it is best at. A pick outside those Skills is not kept.
2. **Any other Spell** — one an Item grants, a spell-like ability of a Race ([abilities_design.md](../abilities/abilities_design.md) → *Spell-like abilities*) — is cast with the one it is best at of the Skills the Spell lists and the Universal Spell Casting Skills ([equipment_design.md](../equipment/equipment_design.md) → *Item Forms → Casting skill*). So is a Spell of a Class that names no `casting_skill`, and of a caster that has trained no Skill of its Class's set.

Best is the highest bonus, then the highest Prowess, as that section has it. A Spell two of a Creature's Classes give it is cast as the first of them, in the order of its Class Entries; one its Race gives it as well is its Race's.

The Skill decides the casting check, the Spell's `rank` and its Concentration's Skill. A caster with no ranks in its Class's Skill still casts with it: untrained, at a `rank` of 0.

An Archetype's casting Skill is Aligned only when it is the parent Class's. One the Archetype adds — its own `casting_skill`, or that of a second spell list (a Mystic Theurge's Arcana) — is Unaligned: the Archetype's proficiency lists never make it Aligned.

Who may cast at all is Abilities' ([abilities_design.md](../abilities/abilities_design.md) → *Who casts a Spell*).

### Archetype Exclusivity

A Creature's `advancement.classes` map must not contain both a Class and one of its Archetypes. The loader inspects every entry: for each key with `parent_class: X`, the map must not also contain key `X`; conversely, for each top-level Class `X` present in the map, the map must not contain any key whose `parent_class` is `X`. Violations are rejected with an Archetype Exclusivity error naming both keys.

Two Archetypes of the same parent may not coexist either — a Creature cannot be both an Arcane Trickster and any other Rogue Archetype simultaneously. The same rule covers that case (the second Archetype's `parent_class` is `rogue`, which collides with the first's parent chain).

### Study Spells

One change to the spell versions a Class Entry holds, for a Class whose `spell_selection.mode` is `prepared` or `spontaneous`. The budget, costs, pool and Spell Tier Limit are that Class's `spell_selection` (`creatures_advancement.yaml`).

A **Prepared Caster** (`prepared`) studies for a day: it forgets one version, learns one, or both.

- A version can be forgotten only when the Class Entry holds no higher version of the same spell.
- A version can be learned only when the Class Entry holds every lower version of the same spell. The version forgotten that day does not count as held.

A **Spontaneous Caster** (`spontaneous`) buys only when it levels up, and forgets nothing. It learns one version, outright or in place of a lower version of the same spell that it holds; the lower version then leaves its picks.

Either way the version learned must be one the Class can buy: in its pool, not already held, not above its Spell Tier Limit, and not advanced unless the Class learns advanced spells. The points spent afterwards — the cost of every version held — must not exceed the budget. A forgotten or replaced version stops counting first, so a replacement costs the difference between the two versions.

A change that breaks a rule is refused whole, with the reason. A pick the Class's pool does not recognize is neither offered nor touched. The new version is stored under its name in key form (`hideous_laughter`).

**Study options** (the Accessor's `spell_study`) are what would be accepted now: the points left, the versions that could be forgotten, and the versions that could be learned, each with its cost and both lists by Tier, then name. A Spontaneous Caster's version appears once outright and once for each lower version it could replace. A version the points cannot cover is left out — for a Spontaneous Caster against the points left, for a Prepared Caster against the points left plus those of the dearest version it could forget without needing it.

Study Spells does not track time or how often it is used. The day a Prepared Caster's study takes is the caller's to enforce. A Spontaneous Caster's purchases belong to *Level Up*, which makes them through these rules.

### Level Up

One Class Level: one more in a Class the Creature has levels of its own in, or the first in a Class it could add. A Class Entry flagged `borrowed` does not level.

**A new Class** is any Class Catalog Entry that is not an Archetype, that the Creature has no entry for, and that is not the Parent Class of an Archetype it holds — nor, for a Creature tagged `player_character`, an `npc_class`. Its Class Entry is added after the others, at level 1.

The level asks for these picks, in this order. Each is checked against the record as the picks before it left it:

1. **Archetype.** A Class Entry the level leaves at `Archetype Level` or above, whose Class is the Parent Class of at least one Archetype, may take one of them. It must take one when its Class offers `Archetype Required Count` Archetypes or more. The Archetype takes the Class Entry over: the entry keeps its place, level, Skills and choices under the Archetype's key, and every pick below is the Archetype's. An Archetype is taken no other way, and is not given back.
2. **Chosen bonuses.** The count owed is the sum of `Tier Inherent Chosen Bonus Count[t]` over Tiers `2..T`, less the length of `tier_attribute_advancement`, never below zero — `T` being the Tier the Creature has once the level is gained. Exactly that many attribute keys must be given; they are appended to the list. A Creature whose earlier picks were never made is so asked for them at its next level. Under a Tier Override the level reaches no new Tier, and `T` is the override.
3. **Skills.** A new Class trains the Skills the `Multiclass Skill Pick Formula` counts for it. Every other Class Entry of the Creature's own trains one Skill for each point its Skill Pick Budget (`Skill Pick Formula`) rose by with the level. Both formulas read the Class's `bonus_skills` and the Creature's Intelligence as the record alone gives it once the chosen bonuses are in: Base, Racial Adjustment and the per-Tier bonuses — no Aggregated Modifier, no Condition. Exactly the Skills owed must be given for each Class Entry, under its key after the level: catalog Skills or Set Instances (never a bare Set Skill) that the entry does not train already. Taking an Archetype with the level changes nothing here: the Class Entry keeps the Skills it trains.
   **Versatile Performance.** When the level gives the Class the Substitution Ability, and the Creature trains a source of the Substitution Map: one such source, recorded as `choices.versatile_performance`, and for each Skill the entry trains that the source covers, that Skill kept or another the entry does not train in its place.
4. **Deity**, for a Class whose `spell_selection.mode` is `divine` and whose entry holds no deity, domain or spell: a deity of `deities.yaml`, `spell_selection.domains` domains — any but the deity's `anathema` — and `spell_selection.series_picks` of the spell series those domains offer, or all of them when they offer fewer.
5. **Spells**, for a Class that learns a count of each Tier (`spell_selection.mode: tiered_count`): for each Tier, the count its `by_level` row gives the new Class Level, less the spells of that Tier the entry holds. Exactly those must be given, from the Class's pool, none of them held.
6. **Purchases**, for a Spontaneous Caster's Class (`spell_selection.mode: spontaneous`), and for a Prepared Caster's (`prepared`) while its entry holds no spell: any number of versions, each learned under *Study Spells* at the new Class Level, the Tier the level reaches, and the Effective Intelligence the chosen bonuses give. They are bought in the order given, each against the picks the one before left. Points left unspent stay in the budget.

A level that breaks a rule — a Class the Creature neither levels in nor could add, an Archetype not on offer, a Perform not trained or a swap of a Skill it does not cover, an unknown attribute key, the wrong number of chosen bonuses, Skills, domains, series or spells, a purchase *Study Spells* refuses, a pick the level does not ask for — is refused whole, with the reason: nothing of it is kept.

Everything else the level brings is computed from the record and needs no pick: Tier, ranks, Max Hit Points, Max Mana, the Abilities of the Class Ability Progression, and the larger budget of a Prepared Caster that holds spells, which it spends through *Study Spells*.

**Level-up options** (the Accessor's `level_up_options`) are, for each Class Entry of the Creature's own, what a level there would bring now: the Class Level and Tier it has, the Tier it would reach (and, under a Tier Override, the Tier its Total Class Level would give it), the Granted Abilities it would gain, the count of chosen bonuses owed, the Archetypes it may take and whether it must, and — for a Class that buys with the level — the points left at the new level with the versions they could buy, as *Study options* lists them. The Abilities and the purchases are the Class's own: an Archetype taken with the level changes both.

Level Up does not decide when a level is earned, and cannot take one back. It leaves a Tier Override as it is.

### Validation

Every Creature Record is validated at load time:

- `id` is a positive integer, unique across every loaded `creatures_data_*` file.
- `race` resolves to a Race entry in `creatures_race.yaml`. The chain walk terminates (no cycles, root has null `parent`).
- Each `advancement.classes[key]` resolves through *Archetype Resolution*. `level ≥ 0`. `skills` entries do not end in `_`. Set Instances are accepted; the Set Skill prefix is resolved when computing ranks.
- The `advancement.classes` map satisfies *Archetype Exclusivity*.
- A non-Archetype Class Catalog Entry does not declare both `aligned_proficiencies` and `unaligned_proficiencies`. An Archetype Class Catalog Entry may declare any combination — each is an additive adjustment to the parent's effective categorization.
- Every Class Catalog Entry (or its parent, for an Archetype that omits the field) declares `saves.aligned` as a list of recognized attribute keys. Project convention has exactly two entries per Class; the loader does not enforce the count.
- `attributes` has every required attribute key (`str`, `dex`, `con`, `int`, `wis`, `cha`).
- `tier_attribute_advancement` entries are recognized attribute keys. Length is not bounded.
- `tier`, when non-null, is a non-negative integer.
- `choices` entries (notably `choices.spellcasting`) are stored opaquely. Validation that the spell names within resolve in Abilities is deferred to Abilities (warning at load, ignored at runtime).

Malformed records are rejected with a descriptive error naming the file and id; one malformed record does not silently drop other valid records — the loader rejects the whole file.

## Cross-domain interactions

- **Proficiencies.** Creatures provides the Creature Accessor. Proficiencies reads `ranks_for`, `attribute_value`, `has_ability`, `level_for_ability`. Creatures does not call Proficiencies.
- **Combat.** Combat receives a `creature_lookup` callback wired to *Look up Creature* and stores Creature IDs. Combat reads through the Accessor; per-Combatant *Combat Pool* and Initiative dice counts are computed by Combat using the Accessor's `attribute_value` and `ranks_for("martial")`.
- **Conditions.** Conditions stores per-Creature mutable state keyed by Creature ID; Creatures supplies the inputs Conditions' *Dead?* and *Magic Toxicity Update* need (max HP, attribute scores, Tier, Toxicity Threshold Attribute value). Conditions is invoked *by* the consuming project, not by Creatures.
- **Abilities.** Creatures looks up `modifiers:` lists via Abilities' *Get an Ability's Modifiers*. Creatures does not interpret the Modifier `target` keys — they pass through verbatim to consumers.
- **Equipment.** Equipment ties items to Creatures by ID outside the Creature Record. Item-driven attribute or skill bonuses come back as Active Effects through Conditions / Modifier aggregation at the consumer; they do not enter the Creature Record or the Effective Attribute calculation.

## Responsibilities

### Owned by the Creatures domain

- The Creature Record and its persistence shape.
- Tier computation: Total Class Level → tags → Tier Breakpoints → Tier (with the `tier` field as Tier Override).
- Effective Attribute computation: Base + Racial Adjustment chain + Per-Tier Inherent Bonus + Per-Tier Inherent Chosen Bonus (chunked from `tier_attribute_advancement`).
- Tier Attribute Advancement storage and validation.
- Race chain resolution and Granted Ability roll-up.
- Class / Archetype resolution and Granted Ability roll-up, including Archetype Exclusivity enforcement.
- Per-Class `choices` storage (Spellcasting picks, deity/domain, Versatile Performance subject, etc.).
- Level Up: one Class Level, in a Class the Creature has or a new one, with the picks it asks for.
- Ranks Computation for Skill, Save, and Martial keys.
- Speed computation: Race chain base + aggregated Speed Modifiers (Class-driven Speed bonuses come through Granted Ability `modifiers:` entries, not a Class table).
- Max HP and Max Mana formula composition.
- Modifier aggregation: walking Granted Abilities, evaluating `add` Formulas, returning Aggregated Modifier Entries.
- Producing the Creature Accessor consumed by other domains.
- `creatures_advancement.yaml`, `creatures_race.yaml`, `deities.yaml`, and `random_encounter_tables.yaml` catalogs.
- Load-time validation of Creature Records.

### Explicitly *not* owned here

- **Prowess and Dice Cap.** Proficiencies translates ranks to dice counts.
- **HP damage, Mana spent, Active Effects, Active Afflictions.** Conditions owns per-Creature mutable state. Creatures returns max HP and max Mana; current values are computed by Conditions against those maxes.
- **Combat Pool size.** Combat computes from `martial` ranks + Combat Pool Attribute + Turns Per Round[tier].
- **Initiative dice count.** Combat computes from Initiative Attribute + Initiative Divisor.
- **Per-Bonus-Type stacking.** Aggregated Modifiers are returned uncollapsed; consumers (Combat, Conditions) apply stacking.
- **Ability mechanics.** Spells, Talents, Stateful Abilities, Active Effects: Abilities and Conditions own those. Creatures hands names back.
- **Equipment and Currency.** Equipment owns its own state and aggregates by Creature ID.
- **Per-Creature combat state (initiative string, time tick schedule, etc.).** Combat owns those during an active fight.

### Unassigned (no current owner)

- **Languages.** A Creature's spoken / written language list. Useful for Chronicle and stubs but not currently modeled.
- **Encumbrance.** Carry capacity from Strength has no consumer yet; deferred until Equipment lands its weight rules.
- **Aging.** Tier and Level capture mechanical progression; biological aging (chronological age, lifespan) has no design.
- **Heritage events / story facts.** Background narrative belongs in Chronicle when it lands as a richer entity model; Creatures' `metadata` is the temporary home.
- **Companions and minions.** Creatures linked to one another (familiar, animal companion, summoned creature) currently use independent Creature records; a "controlling Creature" relationship is not modeled.
