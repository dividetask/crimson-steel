@chapter 7 Skills

# Proficiencies — Design

@implementation
Owns the Skill catalog, the Prowess formula, and the ability-driven substitutions (Floor Ability, Substitution Ability) that may produce a higher Prowess than the queried key alone. Pure calculation — Proficiencies holds no state. Per-Creature ranks, attributes, and ability membership are read through a Creature accessor the caller supplies.

Rank accumulation across class levels, Class skill lists, and the rule that every Class trains every Save are not Proficiencies concerns; those live in `../creatures/creatures_design.md` (see *Ranks Computation* under that domain's Operations).

## Choosing skills

@player
Each class you take trains a number of skills, its **skill picks**: {{Skill Pick Formula}}, from your effective Intelligence and the class’s bonus skills. You may train any skill; the class decides how fast each one advances. A skill the class requires counts against its skill picks; martial and the six saves do not.

Craft, game, lore, perform and profession are set skills: you train one member at a time, such as craft (smithing) or perform (sing) (The skill list).

On top of your skill picks, you may train {{character_creation.yaml > Optional Skill > count}} craft, game or profession skill for free.

*Example.* A character has an effective Intelligence of 9. A quarter of 9 (always rounded down) is 2, and a Fighter has 2 bonus skills, so the character trains 4 skills, plus optionally one free craft, game or profession. If a magic item raises the character’s Intelligence enough to give more skills, they are gained only after a week with the bonus.

## Skill ranks

@player
**Ranks** measure how much training you have in a specific skill or save. Your class levels give ranks at one of three speeds: **aligned**, **unaligned** and **opposed**. Aligned is for skills that suit your class, such as arcana for a Wizard, the Dexterity save for a Rogue, and martial for a Fighter. Opposed is for skills that do not suit your class, such as druidic for a Fighter or martial for a Wizard. Every other skill is unaligned. Each time you gain a level, your skills advance at the speed your class gives each one. Not every skill advances: only the skills you chose to train in that class, and martial and the six saves, which every class advances.

| Speed | Ranks at a class level |
| --- | --- |
| aligned | {{Proficiency Advancement Rates > Aligned}} |
| unaligned | {{Proficiency Advancement Rates > Unaligned}} |
| opposed | {{Proficiency Advancement Rates > Opposed}} |

With several classes, add the ranks each one gives.

*Example.* A Fighter 3 / Rogue 2 trained athletics in both classes. Both advance it at the aligned speed: 5 ranks from three Fighter levels and 3 from two Rogue levels, 8 in all. The Dexterity save is opposed for the Fighter (2 ranks) and aligned for the Rogue (3 ranks): 5 ranks. Martial is aligned for the Fighter (5 ranks) and unaligned for the Rogue (2 ranks): 7 ranks.

## Prowess

@player
**Prowess** is your ranks in a skill plus the **contribution** of its attribute: your effective attribute minus {{Attribute Baseline}}, divided by {{Attribute Contribution Divisor}} and rounded down.

Every full {{Dice Count Range}} points of prowess give a +1 competency (prowess) bonus. The points left over, added to {{Minimum Dice Count}}, are your **dice cap**: the most dice you can throw with the skill.

| Prowess | Competency (prowess) | Dice cap |
| --- | --- | --- |
| −1 | −1 | {{Maximum Dice Count}} |
| 0 | +0 | {{Minimum Dice Count}} |
| 1 | +0 | {{Minimum Dice Count + 1}} |
| {{Dice Count Range - 1}} | +0 | {{Maximum Dice Count}} |
| {{Dice Count Range}} | +1 | {{Minimum Dice Count}} |
| {{Dice Count Range + 1}} | +1 | {{Minimum Dice Count + 1}} |

*Example.* Dexterity 14 contributes +2, and Dexterity 7 contributes −2. With 4 ranks in stealth and Dexterity 14, your prowess is 6: a +1 competency (prowess) bonus and 7 dice.

@implementation
Prowess uses the Attribute's *Effective* value — after Race, Tier, anything worn, and any effect currently raising or lowering it. Nothing else goes into Prowess: a Bonus or Penalty on a Roll never changes it, so an item that raises an *Attribute* can give more dice, while a Bonus to the *Roll* only moves the Target Number.

## Untrained skills

@player
A skill you have no ranks in is **untrained**. Its prowess is the attribute’s contribution alone, and you take a {{Non-Proficiency Penalty Value}} competency (general) penalty.

## Attribute checks

@player
An **attribute check** covers a task that no skill does, such as forcing a stuck door with a Strength check. Its prowess is the attribute’s contribution alone. It is not considered untrained.

@implementation
`Prowess = Attribute Contribution` of the Effective Attribute, translated like any Prowess (*From Prowess to dice*). No ranks, no Non-Proficiency Penalty, no Floor Ability, no substitution, no Skill Use. Modifiers on the Attribute's own checks count as on any Roll. An Attribute Check is not a Saving Throw: a save has ranks of its own.

## Saving throws

@player
A save’s prowess is your ranks in the save plus the contribution of its attribute. A save is never untrained, and you always throw its whole dice cap, unless a rule calls for a **light save**: a save thrown with only {{Minimum Dice Count}} dice. It is not a skill: it has no skill uses and earns no feats.

{{chart: saving throws}}

## The skill list

@player
{{chart: skill list | columns: 4}}

Each kind of task a skill covers is a **skill use**, and every skill check falls under one. A skill use matters only to a rule that names it, such as Skill Specialization (Chapter 8). A skill use of a craft, game, lore or perform skill is one thing within it, which you name: a kind of item, a game, a subject, or an instrument, song, story or act.

The set skills below name their members. With the DM’s approval you may train another, such as craft (glassblowing).

### Magical skills

@player
The **magical skills** cast spells (Chapter 12).

**Arcana.** {{skills.yaml > Skills > arcana > description}}

**Druidic.** {{skills.yaml > Skills > druidic > description}}

**Evocation.** {{skills.yaml > Skills > evocation > description}}

**Healing.** Casting healing spells or using items with healing effects. The mundane uses of this skill are described below.

**Invocation.** {{skills.yaml > Skills > invocation > description}}

**Perform (any).** Each perform skill can be used by bards to cast spells or activate magical abilities. The mundane uses of this skill are described below.

**Restricted magic.** {{skills.yaml > Skills > restricted_magic > description}}

Each magical skill has these skill uses:

{{chart: magical uses}}

Evocation also has these:

{{table: skill_uses.yaml > Skill Uses > evocation > uses | columns: description=Covers, checks=Common checks | label: Skill use}}

Invocation also has these:

{{table: skill_uses.yaml > Skill Uses > invocation > uses | columns: description=Covers, checks=Common checks | label: Skill use}}

### Mundane skills

@player
**Acrobatics.** {{skills.yaml > Skills > acrobatics > description}}

{{table: skill_uses.yaml > Skill Uses > acrobatics > uses | columns: description=Covers, checks=Common checks | label: Skill use}}

**Appraisal.** {{skills.yaml > Skills > appraisal > description}}

{{table: skill_uses.yaml > Skill Uses > appraisal > uses | columns: description=Covers, checks=Common checks | label: Skill use}}

**Athletics.** {{skills.yaml > Skills > athletics > description}}

{{table: skill_uses.yaml > Skill Uses > athletics > uses | columns: description=Covers, checks=Common checks | label: Skill use}}

**Craft (any).** {{skills.yaml > Skills > craft_ > description}}

{{table: skills.yaml > Skills > craft_ > defined | label: Craft | value: Covers}}

**Deception.** {{skills.yaml > Skills > deception > description}}

{{table: skill_uses.yaml > Skill Uses > deception > uses | columns: description=Covers, checks=Common checks | label: Skill use}}

**Disguise.** {{skills.yaml > Skills > disguise > description}}

{{table: skill_uses.yaml > Skill Uses > disguise > uses | columns: description=Covers, checks=Common checks | label: Skill use}}

**Endurance.** {{skills.yaml > Skills > endurance > description}}

{{table: skill_uses.yaml > Skill Uses > endurance > uses | columns: description=Covers, checks=Common checks | label: Skill use}}

**Game (any).** {{skills.yaml > Skills > game_ > description}}

{{table: skills.yaml > Skills > game_ > defined | label: Game | value: Covers}}

**Handle animal.** {{skills.yaml > Skills > handle_animal > description}}

{{table: skill_uses.yaml > Skill Uses > handle_animal > uses | columns: description=Covers, checks=Common checks | label: Skill use}}

**Healing.** {{skills.yaml > Skills > healing > description}}

{{table: skill_uses.yaml > Skill Uses > healing > uses | columns: description=Covers, checks=Common checks | label: Skill use}}

**Intimidate.** {{skills.yaml > Skills > intimidate > description}}

{{table: skill_uses.yaml > Skill Uses > intimidate > uses | columns: description=Covers, checks=Common checks | label: Skill use}}

**Investigation.** {{skills.yaml > Skills > investigation > description}}

{{table: skill_uses.yaml > Skill Uses > investigation > uses | columns: description=Covers, checks=Common checks | label: Skill use}}

**Larceny.** {{skills.yaml > Skills > larceny > description}}

{{table: skill_uses.yaml > Skill Uses > larceny > uses | columns: description=Covers, checks=Common checks | label: Skill use}}

**Lore (any).** {{skills.yaml > Skills > lore_ > description}}

{{table: skills.yaml > Skills > lore_ > defined | label: Lore | value: Covers}}

Lore (arcana) also has these skill uses:

{{table: skill_uses.yaml > Skill Uses > lore_ > defined > arcana > uses | columns: description=Covers, checks=Common checks | label: Skill use}}

**Martial.** {{skills.yaml > Skills > martial > description}}

**Perception.** {{skills.yaml > Skills > perception > description}}

{{table: skill_uses.yaml > Skill Uses > perception > uses | columns: description=Covers, checks=Common checks | label: Skill use}}

**Perform (any).** {{skills.yaml > Skills > perform_ > description}}

{{table: skills.yaml > Skills > perform_ > defined | columns: description=Covers | label: Perform}}

**Persuasion.** {{skills.yaml > Skills > persuasion > description}}

{{table: skill_uses.yaml > Skill Uses > persuasion > uses | columns: description=Covers, checks=Common checks | label: Skill use}}

**Profession (any).** {{skills.yaml > Skills > profession_ > description}}

{{table: skills.yaml > Skills > profession_ > defined | label: Profession | value: Covers}}

{{table: skill_uses.yaml > Skill Uses > profession_ > uses | columns: description=Covers, checks=Common checks | label: Skill use}}

**Sense motive.** {{skills.yaml > Skills > sense_motive > description}}

{{table: skill_uses.yaml > Skill Uses > sense_motive > uses | columns: description=Covers, checks=Common checks | label: Skill use}}

**Stealth.** {{skills.yaml > Skills > stealth > description}}

{{table: skill_uses.yaml > Skill Uses > stealth > uses | columns: description=Covers, checks=Common checks | label: Skill use}}

**Survival.** {{skills.yaml > Skills > survival > description}}

{{table: skill_uses.yaml > Skill Uses > survival > uses | columns: description=Covers, checks=Common checks | label: Skill use}}

## Acting untrained

@implementation
The penalty moves the Target Number only, never the dice, and Saving Throws never take it. Armor without proficiency (`../equipment/equipment_design.md`) is a Circumstance penalty on every Check and Saving Throw, the Dodge included, and adds to the untrained penalty. Of the untrained and weapon penalties (both Training) only the worst counts. All are added to the Prowess bonus in the Competency Modifier.

## Skill List

### Set Skills

@implementation
A rule that names a family applies to every member of it. The members the catalog names and describes are a family's **Defined Skills**; a family takes any other member as well. A Class casts its own Spells with the one casting Skill the Class names; only a Spell that reaches a Creature another way — an item, a Race's spell-like ability — is cast with one of the Skills the Spell lists. Martial is rolled for weapon attacks, parries and blocks; it is never picked as a trained Skill — Classes give its ranks automatically.

## Skill Uses

@implementation
The catalog is `skill_uses.yaml` (*Common types → Skill Use catalog entry*). A Use is named by its Skill and its key (`survival` · `tracking`). A Set Skill's entry holds for each of its Skills: `profession_sailor` has `plying`.

- **One Use per Check.** A Check with a Skill names one Use of it. A rule bound to a Use (a Competency (Focus) bonus or penalty) counts only on Checks that name that Use.
- **Open Uses.** A Skill whose entry has `open` takes any Use the player names; the DM rules whether a Check falls under it. A Check falls under no more than one.
- **Magical Skills** (`magical: true`) have the `Magical Uses` as well as their own. `spellcasting` cannot be chosen as a Use: a spell school narrows it.
- **Martial** has no Use: a weapon group narrows it.
- **Defined Skills.** A Set Skill's `defined` gives one of its Defined Skills Uses besides the Set Skill's: `lore_arcana` has `identifying_spells` and any subject named.
- **Passive Checks.** Investigation's `searching` is never rolled passively. A passive Perception Check notices a plain trap or secret door and no other.
- **Not built.** No Roll names its Use yet, so nothing bound to a Use changes a Roll.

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
