@chapter 7 Skills

# Proficiencies — Design

@player
A **Skill** is something a Creature has trained to do — pick a lock, read a liar, shape a spell. Each character gains a number of skills based upon their Intelligence and Class, and each skill gains a number of **ranks** per level based upon how well that skill aligns with their Class. Fighters, for example, will not advance as quickly in book learning such as Arcana and Lore skills, and are better suited to physical skills such as Athletics. A Wizard has the opposite experience: Arcana and Lore advance at a rapid pace, while Athletics advances at a sluggish one.

@implementation
Owns the Skill catalog, the Prowess formula, and the ability-driven substitutions (Floor Ability, Substitution Ability) that may produce a higher Prowess than the queried key alone. Pure calculation — Proficiencies holds no state. Per-Creature ranks, attributes, and ability membership are read through a Creature accessor the caller supplies.

Rank accumulation across class levels, Class skill lists, and the rule that every Class trains every Save are not Proficiencies concerns; those live in `../creatures/creatures_design.md` (see *Ranks Computation* under that domain's Operations).

## Advancement Rate

@player
Each Class ranks each skill on a scale of three levels: **aligned**, **unaligned** and **opposed**. The table shows how many ranks a skill has at each level of the Class.

{{chart: advancement | levels: 1-5}}

## Prowess

@player
Each skill has an Attribute associated with it that improves your aptitude with that skill. **Prowess** is the term for your raw aptitude for a skill, and it is affected by both the Attribute associated with the skill and your ranks in it.

```
Prowess = ranks + ((driving Attribute − {{Attribute Baseline}}) ÷ {{Attribute Contribution Divisor}}), rounded down
```

Low Attribute scores subtract from your total Prowess, while high scores add to it:

{{chart: attribute prowess | from: 1 | to: 20 | columns: 4}}

@implementation
Prowess uses the Attribute's *Effective* value — after Race, Tier, anything worn, and any effect currently raising or lowering it. Nothing else goes into Prowess: a Bonus or Penalty on a Roll never changes it, so an item that raises an *Attribute* can give more dice, while a Bonus to the *Roll* only moves the Target Number.

## From Prowess to dice

@player
Prowess is spent in blocks of {{Dice Count Range}} — the **Dice Count Range**. Increases to Prowess increase the number of dice you may roll, up to a maximum of {{Maximum Dice Count}} dice. Increasing it past {{Maximum Dice Count}} dice resets the number of dice back to the minimum of {{Minimum Dice Count}}, but grants a +1 **Prowess bonus** to make up for the decrease. Every {{Dice Count Range}} points of Prowess therefore increase the Prowess bonus by 1.

Your **Competency** with a skill is the sum of three Bonus Types, which stack with each other: **Prowess** (from your ranks and Attribute), **Training** (a bonus or penalty on the whole Skill) and **Focus** (one on part of it: a single Use, a weapon group, a spell school). What it covers decides which, not where it comes from: a Feat, a Class feature or a Spell can give either.

```
Prowess bonus = Prowess ÷ {{Dice Count Range}}, rounded down
Dice Cap   = {{Minimum Dice Count}} + (Prowess mod {{Dice Count Range}})
```

{{chart: prowess dice}}

## Acting untrained

@player
A Skill you have no ranks in is **untrained**. You may still attempt it, but with a {{Non-Proficiency Penalty Value}} Competency (Training) penalty on top of any bonus or penalty from your Prowess. A weapon or shield you are not proficient with gives a Competency (Training) penalty too, and the two do not stack: only the worst counts.

@implementation
The penalty moves the Target Number only, never the dice, and Saving Throws never take it. Armor without proficiency (`../equipment/equipment_design.md`) is a Circumstance penalty on every Check and Saving Throw, the Dodge included, and adds to the untrained penalty. Of the untrained and weapon penalties (both Training) only the worst counts. All are added to the Prowess bonus in the Competency Modifier.

## Attribute Checks

@player
When a task rests on an Attribute alone and no Skill covers it — forcing a stuck door on Strength — the DM calls for an **Attribute Check**. Your Prowess is what the Attribute adds, with no ranks, and gives your Dice Cap and Competency as for a Skill. An Attribute Check is never untrained, so it takes no {{Non-Proficiency Penalty Value}} penalty; and nothing that belongs to a Skill, its Feats among them, counts on it.

@implementation
`Prowess = Attribute Contribution` of the Effective Attribute, translated like any Prowess (*From Prowess to dice*). No ranks, no Non-Proficiency Penalty, no Floor Ability, no substitution, no Skill Use. Modifiers on the Attribute's own checks count as on any Roll. An Attribute Check is not a Saving Throw: a save has ranks of its own.

## Required Skills

@player
Some skills are vital to your Class, or to adventuring in general, and must be taken by every character. The seven skills every player character must take, regardless of Class, are the six Attribute saves and the **Martial** skill. Each Class sets how fast they advance, and these seven do not count against your skill total. Other required skills, such as Arcana for Wizards or Evocation for Sorcerers, do count against it.

## Saving Throws

@player
Each Attribute has a saving throw aligned with it. Saving throws are skills that are used to resist certain spells, environmental effects, and some special attacks. Each Class has two aligned saving throws and the rest are opposed. Unlike other skills, saving throws are never considered untrained, even when they have zero ranks, and thus do not suffer the {{Non-Proficiency Penalty Value}} untrained penalty.

{{chart: saving throws}}

## Magical Skills

@player
Some skills are used for casting spells in combat, or for casting spells as a ritual. Each caster Class has a required skill that its spellcasting runs on. Every casting skill but Invocation, and Healing with them, also lets any Class cast spells using **ritual magic**, once you take that skill's **Ritual Casting** Feat. Ritual magic is slow and not practical in combat, but it does let characters heal outside of combat without a Cleric. It also needs costly resources that casting Classes do not need to worry about.

**Evocation** allows you to activate magical items regardless of Class, and may improve the effects of potions. Most potions' duration is extended when the drinker has training in the magical skill associated with it, and Evocation can always be substituted for that skill. Some potions have additional effects based upon training in the skill. Healing potions, for example, will reduce bleeding more effectively when the drinker has ranks in the Healing skill, as they can concentrate and guide its healing effects. Characters with Evocation can substitute their skill in Evocation for Healing in that example.

## Skill List

@player
{{chart: skills by attribute}}

### Set Skills

@player
**Set Skills** are families rather than single Skills — crafts, games, lore, performances, professions — marked *(any)* in the tables above. You never train the family itself. You train one member of it (a particular craft, a particular instrument), and that member is a Skill in its own right, with the family's driving Attribute.

{{table: skills.yaml > Skills > craft_ > defined | label: Craft | value: Covers}}

{{table: skills.yaml > Skills > game_ > defined | label: Game | value: Covers}}

{{table: skills.yaml > Skills > lore_ > defined | label: Lore | value: Covers}}

{{table: skills.yaml > Skills > perform_ > defined | columns: description=Covers | label: Perform}}

{{table: skills.yaml > Skills > profession_ > defined | label: Profession | value: Covers}}

@implementation
A rule that names a family applies to every member of it. The members the catalog names and describes are a family's **Defined Skills**; a family takes any other member as well. A Class casts its own Spells with the one casting Skill the Class names; only a Spell that reaches a Creature another way — an item, a Race's spell-like ability — is cast with one of the Skills the Spell lists. Martial is rolled for weapon attacks, parries and blocks; it is never picked as a trained Skill — Classes give its ranks automatically.

## Skill Uses

@player
A Skill covers several kinds of task. Each kind is a **Use** of the Skill: Survival's are tracking, foraging, navigation and shelter. Every Check with a Skill falls under exactly one of its Uses. Your dice and Competency are the Skill's, whichever Use you roll: a Use matters only to a rule that names it, such as **Skill Specialization** (see the **Feats** chapter), which makes you better at one Use.

Three kinds of Skill differ:

- **Craft, Game, Lore and Perform** have no fixed list. A Use is one thing within the Skill, which you name: one kind of item a Craft makes, one game, one subject of a Lore, one instrument, song, story or act of a Perform.
- **Magical Skills** have four Uses besides their own. Spellcasting is never narrowed as a whole, only by spell school, through School Specialization.
- **Martial** is narrowed by weapon group, through Weapon Specialization.

Lore (Arcana) has a Use of its own besides: it names a Spell as it is cast, whatever Skill casts it.

**Endurance** is effort you choose to keep up: a march, a held breath, a night without sleep. What is done to you, such as poison, disease or pain, is answered by a Constitution save, never by Endurance.

**Traps and secret doors.** Perception notices a plain one in passing, and tells you nothing of how it works; it never notices a difficult one. Investigation finds both, and works out how one works, but only when you search. Larceny disables a trap, understood or not.

Each **Combat Maneuver** is a Use of its own: of Athletics, or of Larceny for a Steal. Raw force with no technique to it, such as forcing a door, is no Use of any Skill: it is a Strength Attribute Check (*Attribute Checks*).

**Magical Skills**

{{table: skill_uses.yaml > Magical Uses | columns: description=Covers, checks=Common checks | label: Use}}

**Athletics**

{{table: skill_uses.yaml > Skill Uses > athletics > uses | columns: description=Covers, checks=Common checks | label: Use}}

**Acrobatics**

{{table: skill_uses.yaml > Skill Uses > acrobatics > uses | columns: description=Covers, checks=Common checks | label: Use}}

**Larceny**

{{table: skill_uses.yaml > Skill Uses > larceny > uses | columns: description=Covers, checks=Common checks | label: Use}}

**Stealth**

{{table: skill_uses.yaml > Skill Uses > stealth > uses | columns: description=Covers, checks=Common checks | label: Use}}

**Endurance**

{{table: skill_uses.yaml > Skill Uses > endurance > uses | columns: description=Covers, checks=Common checks | label: Use}}

**Appraisal**

{{table: skill_uses.yaml > Skill Uses > appraisal > uses | columns: description=Covers, checks=Common checks | label: Use}}

**Investigation**

{{table: skill_uses.yaml > Skill Uses > investigation > uses | columns: description=Covers, checks=Common checks | label: Use}}

**Lore (Arcana)**

{{table: skill_uses.yaml > Skill Uses > lore_ > defined > arcana > uses | columns: description=Covers, checks=Common checks | label: Use}}

**Healing**

{{table: skill_uses.yaml > Skill Uses > healing > uses | columns: description=Covers, checks=Common checks | label: Use}}

**Invocation**

{{table: skill_uses.yaml > Skill Uses > invocation > uses | columns: description=Covers, checks=Common checks | label: Use}}

**Perception**

{{table: skill_uses.yaml > Skill Uses > perception > uses | columns: description=Covers, checks=Common checks | label: Use}}

**Profession (any)**

A trade that makes goods is a Craft, never a Profession: a blacksmith trains Craft (smithing). A Profession is a trade of service or labor, and plying it never makes an item a Craft makes.

{{table: skill_uses.yaml > Skill Uses > profession_ > uses | columns: description=Covers, checks=Common checks | label: Use}}

**Sense Motive**

{{table: skill_uses.yaml > Skill Uses > sense_motive > uses | columns: description=Covers, checks=Common checks | label: Use}}

**Survival**

{{table: skill_uses.yaml > Skill Uses > survival > uses | columns: description=Covers, checks=Common checks | label: Use}}

**Deception**

{{table: skill_uses.yaml > Skill Uses > deception > uses | columns: description=Covers, checks=Common checks | label: Use}}

**Disguise**

{{table: skill_uses.yaml > Skill Uses > disguise > uses | columns: description=Covers, checks=Common checks | label: Use}}

**Intimidate**

{{table: skill_uses.yaml > Skill Uses > intimidate > uses | columns: description=Covers, checks=Common checks | label: Use}}

**Persuasion**

{{table: skill_uses.yaml > Skill Uses > persuasion > uses | columns: description=Covers, checks=Common checks | label: Use}}

**Handle Animal**

{{table: skill_uses.yaml > Skill Uses > handle_animal > uses | columns: description=Covers, checks=Common checks | label: Use}}

**Evocation**

{{table: skill_uses.yaml > Skill Uses > evocation > uses | columns: description=Covers, checks=Common checks | label: Use}}

@implementation
The catalog is `skill_uses.yaml` (*Common types → Skill Use catalog entry*). A Use is named by its Skill and its key (`survival` · `tracking`). A Set Skill's entry holds for each of its Skills: `profession_sailor` has `plying`.

- **One Use per Check.** A Check with a Skill names one Use of it. A rule bound to a Use (a Competency (Focus) bonus or penalty) counts only on Checks that name that Use.
- **Open Uses.** A Skill whose entry has `open` takes any Use the player names; the DM rules whether a Check falls under it. A Check falls under no more than one.
- **Magical Skills** (`magical: true`) have the `Magical Uses` as well as their own. `spellcasting` cannot be chosen as a Use: a spell school narrows it.
- **Martial** has no Use: a weapon group narrows it.
- **Defined Skills.** A Set Skill's `defined` gives one of its Defined Skills Uses besides the Set Skill's: `lore_arcana` has `identifying_spells` and any subject named.
- **Passive Checks.** Investigation's `searching` is never rolled passively. A passive Perception Check notices a plain trap or secret door and no other.
- **Not built.** No Roll names its Use yet, so nothing bound to a Use changes a Roll.

## Abilities that change your ranks

@player
Two abilities bend the arithmetic above.

**The Floor Ability** (`{{Floor Ability}}`). A Creature with it counts as having at least `floor(level ÷ {{Floor Ability Level Divisor}})` ranks in every Skill, where *level* is its level in the Class that granted the ability. If the Creature's real ranks are higher, the real ranks are used. The floor does not reach the **Restricted Skills** (`{{Restricted Skills}}`), and it never changes a Skill's driving Attribute.

**The Substitution Ability** (`{{Substitution Ability}}`). A Creature with it may answer certain Checks with a different Skill altogether. The **Substitution Map** lists, for each *source* Skill, the Skills it can stand in for. On gaining the ability you choose one source from those you have trained, and only that source ever substitutes — never another, however many ranks you have in it. When a Check calls for one of the Skills your source stands in for, work out your Prowess both ways — the called-for Skill, and the source Skill with *its own* ranks and *its own* driving Attribute — and use the higher. On a tie, use the Skill that was called for.

{{table: Substitution Map | label: Source Skill | value: Stands in for}}

When you make the choice, each Skill you have trained in that Class that your source now covers may be kept, or given up for a Skill the Class has not trained. A Creature whose choice was never made uses the source it has the most ranks in.

## Saves and Martial

@player
**Saving Throws** run on the same arithmetic. Each of the six Attributes has a save; its Prowess is your ranks in that save plus the contribution of that same Attribute, and Competency and Dice Cap follow as above. Every Class trains every save, at a rate the Class sets. Two things set a save apart from a Skill Check: it never takes the Non-Proficiency Penalty — though Armor you are not proficient with penalises a save like any other Roll — and you do not choose its dice: a save always rolls its full Dice Cap, and costs nothing to roll.

**Martial** also runs on the same arithmetic, with Dexterity as its driving Attribute. Its ranks come from each Class's Martial rate rather than from a trained-Skill pick. Martial ranks do double duty: they set the dice and Competency of your attacks, parries and blocks, and they also feed your Combat Pool (see the **Combat** chapter).

## Ranks that earn Feats

@player
Ranks earn **Feat Slots** as well as dice. Every {{Skill Ranks Per Feat}} ranks in any Skill, Martial included, earn one Slot; each Craft, Game, Lore, Perform and Profession Skill is counted on its own. A Feat taken from it belongs to that Skill and works only with it. The **Feats** chapter has the rest.

## Making a Skill Check

@player
When the outcome of something you attempt is in doubt, the DM calls for a Check and names the Skill.

1. **Find your numbers.** Look up the Skill's Dice Cap and Competency. They change only when your ranks or the Attribute change, so write them next to the Skill once and reuse them.
2. **Gather modifiers.** Start with your Competency. Add any Bonus or Penalty in play — a condition you are suffering, an item's magical Guidance, a modifier the DM assigns for the circumstances. Modifiers of the same Type do not stack; see the **Dice Resolution** chapter.
3. **Set the Target Number.** Start from {{Base Target Number}}, subtract the net modifier, and keep the result between {{Minimum Target Number}} and {{Maximum Target Number}}. Anything that would push past those limits becomes Starting Successes or Starting Failures instead.
4. **Roll.** Throw up to your Dice Cap. Apply any Rerolls, then any Nudge, and count your Degree of Individual Success.
5. **Read the result.** With nobody opposing you, {{Default Success Threshold}} or more is a Success, −{{Default Fumble Threshold}} or less is a Fumble, and anything in between is a Failure.

Many effects do not stop at yes or no — they count your Successes, and each one buys a little more. The effect's own text says what a Success is worth.

### How the DM sets difficulty

@player
There is no difficulty number to roll against. The bar never moves: a Check needs {{Default Success Threshold}} net Successes. To make a task easier or harder, the DM gives the Roll a **Circumstance** Bonus or Penalty, and that moves the Target Number. A Roll takes only its largest Circumstance Bonus and its largest Circumstance Penalty, so the DM sizes up the whole situation and assigns one of each at most.

### Opposed Skill Checks

@player
When someone is actively working against you, both sides roll and the Check is resolved as in the **Check Resolution** chapter. The one attempting rolls first and must reach the Default Success Threshold of {{Default Success Threshold}}; the other's Roll is a **defense**, never a save. Both of you are primary rollers and keep your Starting Values: your Bonuses become their Penalties and theirs become yours, and their Degree of Individual Success is subtracted from yours. The DM names the Skill the other side answers with. Two pairings are fixed:

- **Deception** is opposed by the listener's **Sense Motive**.
- **Persuasion** is opposed by the listener's **Persuasion** or **Sense Motive**, whichever serves the listener better.

A Skill Roll carries no Inherent Bonus, so a difference in Tier is *not* amplified in an opposed Skill Check the way it is in an attack. A higher Tier still tells, through the higher Attributes it brings.

### Working together

@player
Allies who can genuinely contribute add their own Rolls to your side as Supporting Rolls, making it an **Assisted Check**. Each helper rolls their own Skill with their own numbers, but takes no Starting Successes or Starting Failures: only you, the one attempting, keep yours (see *Kinds of Check and the primary roller* in **Check Resolution**). Their Degree of Individual Success, good or bad, is added to the side's total. A helper rolling 1s can still cost you, but help is always the better bet.

## Common types

### Skill catalog entry

| Field | Type | Default | Description |
|---|---|---|---|
| `attribute` | one of `str`, `dex`, `con`, `int`, `wis`, `cha` | required | The driving attribute for this Skill. |
| `description` | string | required | Human-readable description, displayed by UI surfaces. |
| `defined` | map of suffix → description, or suffix → `{ description, instrument, label }` | `{}` | Set Skills only. The Set Skill's **Defined Skills**: `lore_` with `history` defines `lore_history`. `instrument` marks a Perform Skill as an instrument (`true`) or a performance (`false`). `label` replaces the suffix in the Skill's displayed name (`perform_brass` reads "Perform (Brass/Drone)"). |

The catalog lives in `skills.yaml`. A Skill is a Set Skill iff its catalog key ends with `_`; there is no separate flag.

A **Defined Skill** is a Set Instance the catalog names. It differs from any other Set Instance in two ways only: it has its own description, and it is offered wherever a Skill is chosen. A Creature's own list of Skills shows a Set Instance, Defined or not, only when the Creature has it. A Set Skill still takes any other suffix.

A Defined Skill may share its name with another Skill (`lore_arcana`, `lore_nature`): it covers that Skill's knowledge and nothing else the Skill does. No `lore_` Skill is a casting skill.

**Skills no longer in the catalog.** A Creature Record that lists a key the catalog no longer has (no Skill, and no Set Skill it is an instance of) is read without it: the key is ignored, never converted into another Skill. When a Skill is removed or merged, the campaign's data is updated by hand, and a Spot Check ([spot_check.md](../../project/spot_check.md)) asks a player to choose again where a count comes out wrong.

### Skill Use catalog entry

`skill_uses.yaml > Skill Uses` maps a Skill catalog key to:

| Field | Type | Default | Description |
|---|---|---|---|
| `uses` | map of Use key → `{ description, checks }` | `{}` | The Skill's Uses. `checks` lists the common Checks the Use covers; it is not exhaustive. |
| `open` | string | none | What one freely named Use of the Skill is. With `examples` (list of string) and `checks`. |
| `magical` | boolean | `false` | The Skill also has every Use under `Magical Uses`. |
| `narrowed_by` | string | none | What narrows the Skill where it has no Use. |
| `defined` | map of Defined Skill key → `{ uses }` | `{}` | Set Skills only. The Uses that Defined Skill has besides the Set Skill's. |

### Creature accessor

The interface the caller supplies so Proficiencies can read per-Creature data. Methods:

| Method | Returns | Description |
|---|---|---|
| `ranks_for(key)` | integer | The Creature's ranks in the given concrete key. Zero when the Creature has no entry. The key must not end in `_`. |
| `attribute_value(attr)` | integer | The Creature's value for the given attribute key. |
| `has_ability(ability_name)` | boolean | Whether the Creature has the named ability. The names Proficiencies passes are the configured Floor Ability and Substitution Ability values. |
| `level_for_ability(ability_name)` | integer | The Creature's level in the Class (or other source) that granted the named ability. Used by the Floor Ability; not the Creature's total level. |
| `ability_choices(ability_name)` | list of string | What the Creature chose for the named ability, when the ability asks for a choice. Optional: an accessor without it has chosen nothing. Used by the Substitution Ability. |

Proficiencies never mutates the accessor and never caches values across calls.

## Public entry points

### Compute Roll inputs for a Proficiency

The main entry point. Computes Direct Prowess and (when applicable) Substituted Prowess, picks the higher Prowess, translates through dice resolution.

Inputs:

| Field | Type | Default | Description |
|---|---|---|---|
| `key` | string | required | The proficiency key being resolved. May be a catalog key, a Set Instance key, or an unknown key. The key must not end in `_`. |
| `creature` | Creature accessor | required | See common types. |
| `attribute_override` | attribute key or null | null | When non-null, used as the driving attribute and the catalog lookup is skipped for attribute purposes. Required when the key has no catalog entry. |

Pipeline:

1. **Resolve the catalog entry.** Look up `key` in the catalog. If no exact entry exists, apply Prefix Match. The result is either a catalog entry or null. If the result is null and `attribute_override` is null, the call is invalid.
2. **Determine the queried key's driving attribute.** `attribute_override` if provided; otherwise the resolved entry's `attribute`.
3. **Compute Direct Prowess.** See **Direct Prowess** below.
4. **Compute Substituted Prowess.** See **Substituted Prowess** below. Skipped entirely when not applicable.
5. **Proficiency Prowess.** `max(Direct Prowess, Substituted Prowess)`. Direct Prowess wins ties. Prowess is built from **ranks + attribute only** — it carries no bonus or penalty, because a bonus/penalty must never change the dice count (only ranks and attribute do).
6. **Translate.** Call dice resolution's *Translate Skill Prowess into Roll inputs* with the Proficiency Prowess, yielding `dice_cap` and a base `bonus_penalty`.
7. **Apply the Non-Proficiency Penalty.** When the winning Prowess source is untrained (its effective ranks are 0) **and** the queried key is **not** a Saving Throw (`*_save`), add the Non-Proficiency Penalty to `bonus_penalty`. This is a Target-Number penalty only — it never changes `dice_cap`. A Saving Throw never takes the penalty, trained or not.
8. **Return.** `{dice_cap, competency_modifier}`. The modifier is `("Competency", bonus_penalty)` when `bonus_penalty != 0`; otherwise null.

Returns:

| Field | Type | Description |
|---|---|---|
| `dice_cap` | integer | The dice count returned by dice resolution's Prowess translator. The maximum dice the Creature can spend on a roll for this proficiency. |
| `competency_modifier` | `(type_name, signed_value)` pair or null | Tagged Competency entry to be added to the Roll's `bonus_penalty_list`. Null when zero. |

### Break down the Roll inputs for a Proficiency

Same inputs and pipeline as *Compute Roll inputs for a Proficiency*, but returns every step, for a caller that shows the math. *Compute Roll inputs* is built from this, so the two cannot disagree.

Returns:

| Field | Type | Description |
|---|---|---|
| `key` | string | The queried key. |
| `source_key` | string | The key whose Prowess won: `key` itself for Direct Prowess, the Substitution Map source for Substituted Prowess. |
| `attribute`, `attribute_value`, `attribute_contribution` | attribute key, integer, integer | The winning source's driving attribute, its value, and its Attribute Contribution: `floor((value − Attribute Baseline) / Attribute Contribution Divisor)`. |
| `base_ranks`, `floor_ranks`, `ranks` | integer | The source's ranks from the Creature accessor, the Floor Ability lift (zero when it does not apply), and the effective ranks — the higher of the two. |
| `prowess` | integer | `ranks + attribute_contribution`. |
| `trained` | boolean | `ranks > 0`. |
| `dice_cap`, `bonus` | integer | The Prowess translated through dice resolution. |
| `penalty` | integer | The worst Competency penalty on the roll (pipeline step 7, *Non-Proficiency Penalty*), otherwise zero. The Competency Modifier's value is `bonus + penalty`. |
| `penalty_source` | string | What that penalty is for: untrained, Armor without proficiency, or the caller's own. Absent when `penalty` is zero. |

### Look up a Skill

Pure conversion. Resolves a key against the catalog using Prefix Match.

Input: `key` — string. Must not end in `_`.

Returns: a Skill catalog entry, or null when the key matches nothing in the catalog. For a Defined Skill the entry carries that Skill's own description in place of its Set Skill's.

Used by callers (e.g., UI sheets) that want a Skill's attribute or description without computing Prowess.

### List Skills

Returns the catalog as a map of key → entry. Set Skills are included, each with its Defined Skills; other Set Instances are not (they aren't enumerated).

### Effective ranks

Returns the ranks a Creature acts with in a Skill: `max(creature.ranks_for(key), floor_ranks)`, as in **Direct Prowess**. Callers that count ranks outside a roll — the `rank` of a cast — read this, so the Floor Ability counts there too.

### List Skill Categories

Returns the `Skill Categories` config: an ordered map of category name → Skill keys, the Skills a Creature is offered to roll outside an Encounter. A Set Skill key stands for each Skill of the set the Creature has; which of those a Creature has is the caller's to resolve. A Skill may be in several categories.

### List Rollable Skills

Returns the keys of every Skill that can be rolled as listed: each Skill that is not a Set Skill, and each Set Skill's Defined Skills. A bare Set Skill key is never among them.

## Operations

### Prefix Match

Reads the Skill catalog and a queried key. Produces a catalog entry or null.

Rules:

- If the catalog has an exact match for `key`, return it.
- Otherwise, find every catalog entry whose key ends in `_` and is a prefix of `key`. Among those, the entry with the longest key wins. Return it.
- If no such entry exists, return null.

### Direct Prowess

Reads the queried key, the resolved catalog entry, the queried key's driving attribute, the Creature accessor, and the Floor Ability configuration.

- `base_ranks = creature.ranks_for(key)`.
- `floor_ranks`: when **all** of the following hold, the floor lift is `floor(creature.level_for_ability(Floor Ability) / Floor Ability Level Divisor)` (Floor Ability Level Divisor = {{Floor Ability Level Divisor}}); otherwise zero.
  - `creature.has_ability(Floor Ability)` is true.
  - The resolved catalog entry is not null (the call did not use `attribute_override` against an unknown key).
  - The resolved entry's key does not appear in `Restricted Skills`.
- `effective_ranks = max(base_ranks, floor_ranks)`.
- `Direct Prowess = effective_ranks + Attribute Contribution`, where `Attribute Contribution = floor((creature.attribute_value(driving_attribute) − Attribute Baseline) / Attribute Contribution Divisor)`, floored toward negative infinity. An attribute at the Attribute Baseline adds nothing; one above it adds; one below it takes away, so Prowess may be negative (dice resolution's translator wraps a negative Prowess into a Penalty). The same contribution is the whole Prowess of a pure Attribute Check, which has no ranks. The Non-Proficiency Penalty is **not** part of Prowess — it is a Target-Number penalty applied after translation (pipeline step 7). The Skill is **trained** when `effective_ranks > 0`; that flag (not the penalty) flows out so the caller can decide the penalty.

The Floor Ability never changes the driving attribute. It is purely a ranks lift on the queried key; the higher of (actual ranks, floor ranks) is used.

### Substituted Prowess

Reads the queried key, the Substitution Map, the Creature accessor, and the catalog.

- Skipped entirely (no Substituted Prowess produced) when **either** of these holds:
  - `creature.has_ability(Substitution Ability)` is false.
  - None of the Creature's **Substitution Sources** lists the queried key as a target.
- The Creature's Substitution Sources are the map's source keys it chose for the ability (`creature.ability_choices(Substitution Ability)`; a pick is a source key, or the suffix of a Set Instance source — `sing` for `perform_sing`). With no pick recorded it has one: the source key it has the most ranks in, the first listed of equals; none when it has ranks in no source.
- Otherwise, for each Substitution Source whose target list contains the queried key:
  - `source_ranks = creature.ranks_for(source_key)`.
  - `source_attribute = the catalog attribute of source_key`. Source keys must resolve to a catalog entry (exact match or via Prefix Match for Set Instances). A source key with no catalog match is a configuration error.
  - `source_prowess = source_ranks + floor((creature.attribute_value(source_attribute) − Attribute Baseline) / Attribute Contribution Divisor)`. As with Direct Prowess, no penalty is folded in; the source is **trained** when `source_ranks > 0`.
- `Substituted Prowess = max(source_prowess across all matching sources)`, carrying the winning source's trained flag.

The Floor Ability never lifts a source's ranks. The substitution operates on the source key's actual stored ranks and its catalog attribute.

The Substitution Map's source keys do not have to be Set Instances. Concrete catalog keys (e.g., `cooking`) are valid, as are Set Instances (e.g., `perform_dance`). The default config uses Set Instances because Versatile Performance is the seed use case.

### Proficiency Prowess

Compares Direct Prowess and (if produced) Substituted Prowess. The higher value is the Proficiency Prowess. Direct Prowess wins ties.

The Proficiency Prowess is fed to dice resolution's translator. *Compute Roll inputs* returns only the translated `dice_cap` and `competency_modifier`; the intermediate ranks and attribute are returned by *Break down the Roll inputs*.

### Non-Proficiency Penalty

A flat penalty (default `{{Non-Proficiency Penalty Value}}`) for acting **untrained** — using a Skill in which the winning Prowess source has zero effective ranks. Two rules govern it:

- **It adjusts the Target Number, never the dice.** The penalty is added to the translated `bonus_penalty` (the Competency Modifier), *after* Prowess has set the dice count. Dice come only from ranks + attribute, so being untrained costs you accuracy, not dice. (This is the general rule for every bonus and penalty: only ranks and attribute move dice. A bonus *to an attribute* — a Belt of Strength, say — does change dice because it raises the attribute; a bonus *to the roll* never does.)
- **It does not add to another Competency (Training) penalty.** It is a Competency (Training) penalty, as is the penalty for a weapon or shield used without proficiency, which the caller of *Compute Roll inputs* may pass (`extra_penalty`: the amount and what it is for); only the worst of the two counts. The Armor penalty ([equipment_design.md](../equipment/equipment_design.md) → *Armor and Weapon Proficiency*) is a Circumstance penalty from the Creature accessor (`armor_penalty`, zero when it has none) and is added as well. It falls on Saving Throws too, and on a pure Attribute Check.
- **Saving Throws never take it.** A Saving Throw key (`*_save`) is exempt regardless of ranks: an untrained Save rolls its full ranks-plus-attribute Prowess with no Competency penalty. The penalty applies only to untrained Skill checks (including the Floor Ability's *untrained Skill* row).

## Cross-domain interactions

- **Dice resolution.** Proficiencies calls *Translate Skill Prowess into Roll inputs* and labels the resulting bonus/penalty `Competency`: the Prowess bonus with the Roll's Focus bonus and penalties and the Armor penalty folded in (one entry, so callers pass one value). Proficiencies never assembles full Rolls; that is the caller's responsibility.
- **Modifiers.** Proficiencies emits exactly one Bonus/Penalty entry — `Competency`. Training bonuses and other Types come from other producers and are aggregated into the Roll's `bonus_penalty_list` outside this domain.
- **Creatures.** Proficiencies depends on the Creature accessor. Concrete rank storage, level-per-class computation, and ability membership are Creatures concerns.
- **Abilities.** Two abilities are referenced by configured name: the Floor Ability (default `{{Floor Ability}}`) and the Substitution Ability (default `{{Substitution Ability}}`). Proficiencies queries `creature.has_ability` rather than parsing ability data directly. When the Abilities domain lands, the Substitution Map may move there; Proficiencies will read it from the new location.
- **Configuration.** Loaded from `proficiencies_config.yaml` and `skills.yaml` at boot.
