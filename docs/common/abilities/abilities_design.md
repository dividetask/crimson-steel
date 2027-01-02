@chapter 12 Magic and Abilities

# Abilities — Design

@player
An **ability** is a spell or a talent. A **spell** has a tier and a school, costs mana and is cast with a casting skill. A **talent** is any other ability, such as a class feature or a racial trait.

@implementation
The Abilities module is a strict **reference**: it answers "what does this Ability do?" in a form other modules can consume. It rolls no dice, tracks no active effects, and consumes no resources.

Sibling domains:
- **Conditions** owns the per-Creature state of Stateful Abilities (Rage timer, an inspired creature's Luck, etc.) and the Effect Names catalog. Conditions validates the named-effect strings Abilities emits.
- **Combat** owns the action paths that Triggers fire during, and the geometry of `area`. Combat also computes implicit damage from attack rolls when no damage Effect is declared. Combat reads Bonus Type stacking rules when summing modifier totals on a Combatant.
- **Dice Resolution** owns Roll mechanics; this module's deferred-damage Formulas are evaluated by callers after the relevant Roll.
- **Creatures** aggregates `modifiers:` entries across earned Abilities into the Creature's effective bonus totals.

## Reading a spell

@player
| Entry | What it tells you |
| --- | --- |
| Tier | The spell tier, from 0 to 5. It sets the mana cost. |
| School | Its school of magic, sometimes with a subschool. |
| Casting skills | The skills that can cast it. A spell that names none is learned only by a cleric with its domain. |
| Casting time | The action it takes: a main action unless stated. |
| Range | Self, touch, close, medium, long, or a distance in feet. |
| Target | You, an object, a number of creatures, or every creature in range. |
| Area | A shape and a size, for a spell that fills a space. |
| Duration | Instant, a length of time, permanent, or as long as you channel it. |
| Save | The attribute the target saves with, and what happens on a failed save, a successful one and sometimes a fumbled one. |
| Attack roll | The spell is a spell attack, answered with a defense instead of a save. |
| Damage type | The type of its damage (Chapter 10). |

An **advanced** spell can be learned only from classes that allow it and never from feats; clerics may learn those cast with invocation, and druids know those cast with druidic. A **language-dependent** spell does nothing to a target that cannot understand you. A **mind-affecting** spell works on the mind, as every enchantment spell does, and reaches even an ethereal creature in full. A **willing** spell does nothing to a creature that refuses it.

**Components.** Unless its entry says otherwise, a spell has verbal and somatic components (words and gestures): you cannot cast it if you cannot speak, or cannot move your hands freely.

### Schools

@player
{{table: Spell Schools | label: School | value: What it covers}}

{{table: Spell Subschools | columns: school=School, description=What it covers | label: Subschool}}

Every version of a spell shares its School and Subschool.

### Casting skills

@player
{{table: Casting Skills List | label: Casting skill | value: Tradition}}

### Rank and range

@player
Your **rank** with a spell is your ranks in the skill you cast it with. Entries scale with it: “rank turns” is one turn for each rank. Touch is your reach, {{Default Reach Feet}} feet unless something lengthens it.

{{table: Range Formulas | label: Range | value: Feet}}

## Learning spells

@player
Each spell has a **variant** for each tier. Some classes require you to learn the lower tier variants before learning the higher tier variants, while other classes do not. No caster learns a variant above their own tier.

- **Spontaneous caster.** You buy variants with **spell points** when you gain a level, level 1 included, and you never forget them. Points you leave unspent wait for a later level. A variant needs no lower variant of its spell, and buying a higher variant of a spell you hold replaces it for the difference in cost.
- **Prepared caster.** You buy variants with **arcane study points**, and may hold a variant only if you hold every lower variant of the same spell. A day of study forgets one variant, learns one, or both, as long as what you hold still fits your points and no variant is left without the lower variants it needs.
- **Divine caster.** You pick a set number of spells and know every variant of each.
- **Attuned caster.** You know every variant of every spell cast with your casting skill.

The points you have, and what a variant of each tier costs:

| Class | Points | Tier 0 | Tier 1 | Tier 2 | Tier 3 | Tier 4 | Tier 5 |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Bard | {{creatures_advancement.yaml > Classes > bard > spell_selection > budget}} | {{creatures_advancement.yaml > Classes > bard > spell_selection > costs > 0}} | {{creatures_advancement.yaml > Classes > bard > spell_selection > costs > 1}} | {{creatures_advancement.yaml > Classes > bard > spell_selection > costs > 2}} | {{creatures_advancement.yaml > Classes > bard > spell_selection > costs > 3}} | {{creatures_advancement.yaml > Classes > bard > spell_selection > costs > 4}} | {{creatures_advancement.yaml > Classes > bard > spell_selection > costs > 5}} |
| Sorcerer | {{creatures_advancement.yaml > Classes > sorcerer > spell_selection > budget}} | {{creatures_advancement.yaml > Classes > sorcerer > spell_selection > costs > 0}} | {{creatures_advancement.yaml > Classes > sorcerer > spell_selection > costs > 1}} | {{creatures_advancement.yaml > Classes > sorcerer > spell_selection > costs > 2}} | {{creatures_advancement.yaml > Classes > sorcerer > spell_selection > costs > 3}} | {{creatures_advancement.yaml > Classes > sorcerer > spell_selection > costs > 4}} | {{creatures_advancement.yaml > Classes > sorcerer > spell_selection > costs > 5}} |
| Wizard | {{creatures_advancement.yaml > Classes > wizard > spell_selection > budget}} | {{creatures_advancement.yaml > Classes > wizard > spell_selection > costs > 0}} | {{creatures_advancement.yaml > Classes > wizard > spell_selection > costs > 1}} | {{creatures_advancement.yaml > Classes > wizard > spell_selection > costs > 2}} | {{creatures_advancement.yaml > Classes > wizard > spell_selection > costs > 3}} | {{creatures_advancement.yaml > Classes > wizard > spell_selection > costs > 4}} | {{creatures_advancement.yaml > Classes > wizard > spell_selection > costs > 5}} |

In the formulas, level is your class level and Intelligence is your effective Intelligence.

*Example.* A level 1 Wizard with an effective Intelligence of 17 has 8 (17 / 2, rounded down) + 1 + 5 = 14 points. A level 1 Sorcerer has 1 + 5 = 6 points, and a level 1 Bard has 0 (1 / 2, rounded down) + 4 = 4 points.

A **spell-like ability** is a single spell given by a race, a feat or a class feature. It costs the spell’s normal mana unless its source says otherwise.

## Casting a spell

@player
A spell’s casting time is a main action unless otherwise specified in the spell description.

The casting skill used for a spell is defined by the ability granting it, or is whichever skill is higher: evocation or any of the skills listed for the spell.

1. Pay the spell’s mana. It is spent whether or not the spell works.
2. Choose your dice, from the fewest dice of the spell’s action up to your dice cap with the casting skill (Chapter 10).
3. Roll with the casting skill. The spell’s tier adds nothing to the roll.

{{table: Mana Cost Per Tier | label: Spell tier | value: Mana}}

Some spells are not affected by their roll, and thus the roll is skipped. They still must pay the minimum dice cost for their action.

### Saves and spell attacks

@player
**Save.** The target saves with the attribute the spell names, and your casting roll hinders it (Chapter 3). If the save succeeds, the target takes the spell’s *success* result, and otherwise its *fail* result. If the check fumbles and the spell lists a *fumble* result, the target takes that instead. Effects listed outside the save apply either way.

Some spells let the target **shake them off**: on its turn it spends the action the spell names to save again, as an individual check, and a success ends the effect. When that action is a free action, the save is rolled at the start of the turn, with the saves against afflictions.

**Attack roll.** The spell is a spell attack (Chapter 10). It can be dodged or blocked, but not parried. The strike of a Spiritual Weapon is a melee attack, and can be parried.

*Example.* Mira, a tier 1 Wizard, casts a tier 1 spell that calls for a Wisdom save. She pays {{Mana Cost Per Tier > 1}} mana and throws 8 dice with arcana, with competency +1 and inherent +1. The guard throws his Wisdom save, 7 dice, with competency +1 and inherent +1. The bonuses cross and cancel, so both roll at the base TN of 8. Mira nets 2 successes and the guard 1. The check’s net successes are 1 − 2 = −1, so the guard fails his save.

### Spells with a Strength

@player
Some spells create something with a Strength of its own, such as a wall of force. When a creature sets its Strength against it, the spell rolls a Strength check (Chapter 7) as a hindering roll. It throws every die its Strength gives it, at no cost to your combat pool, and adds your inherent bonus. A spell that names another check for what it does, such as a hand that performs a bull rush with your casting skill, uses that check instead.

*Example.* A tier 2 caster’s wall of force has Strength 20, a prowess of 5. It throws 6 dice with competency +1 and inherent +2.

@implementation
No code rolls it: the DM does.

### Personal auras

@player
Every creature’s magic surrounds it as an **aura**, reaching about a foot past its body. It is the same aura whose color shows the creature’s tier (Chapter 1), and it is a defense: a spell that is not made to pass through it stops there.

- **Creatures.** A spell that targets a creature, or catches it in an area, is made to pass through. The creature resists it as the spell’s entry says.
- **Objects.** An object a creature wears, holds or carries is **attended**, and the creature’s aura covers all of it. Any other object is **unattended**, even one lying at the creature’s feet, unless a spell says otherwise. A spell reaches an attended object only if its entry says so, or if the creature lets it through, as you would for an ally’s spell on your sword.
- **Resisting.** Resisting a spell with your aura is a Charisma save. An aura resists only magic created on or in what it covers. Something a spell creates outside it, such as a wave of grease, can still reach you and what you carry, and you resist it with the save the spell names.
- **Finding.** An aura does not stop a spell that only finds or senses objects.
- **Being noticed.** Some spells can pass through an aura, but not unnoticed. Their entries say when the creature feels the intrusion.

Only a creature’s aura protects. The aura of an object or a spell shows that magic is there and stops nothing. Hiding your aura keeps others from seeing it, and it protects you as before.

@implementation
No code reads whether an object is attended: the DM rules on it.

### Spell damage

@player
A damaging spell uses the formula in its entry. Without one it deals **default spell damage**, the sum of:

- a quarter of the casting skill’s attribute, or half where the entry says so;
- all your bonuses on the casting roll;
- your net successes: the casting roll’s own for a spell with a save, the check’s for a spell attack.

Round the total down. A successful save halves default spell damage, unless the spell says otherwise. What is left is reduced like any other damage (Chapter 10).

**Halving.** Halve each severity separately, rounding down. A point lost to rounding drops one severity instead, and a minor point lost is gone.

*Example.* Halving 1 major, 1 moderate and 3 minor damage leaves 1 moderate (dropped from major) and 2 minor (1 halved, 1 dropped from moderate).

## Area spells

@player
An area’s size is counted in {{Feet Per Square}}-foot squares.

{{table: Area Shapes | label: Shape | value: How its size is counted}}

An area sits on a point you choose, or is centred on a creature and moves with it. A spell with an area and no target affects every creature inside.

**Zones.** An area with a duration stays as a **zone**. Creatures inside it when it appears save at once, and the spell may call for another save when a creature enters the zone or ends its turn there. Leaving the zone ends whatever held only inside it. The zone vanishes at the start of your turn once its duration is up.

**Lingering.** A zone that **lingers** damages each creature that starts its turn inside it, you included, with no roll and no save. The damage is fixed at the cast: a quarter or half of the casting skill’s attribute, as the entry says, plus all your bonuses on the casting roll.

## Channeling

@player
A **channeled** spell lasts only while you channel it, and never past its duration. On each of your turns after the cast you must spend a main action channeling it, or it ends when that turn ends. A channel costs no mana and at least {{Main Action Minimum}} combat pool dice. Each cast of a spell is a channel of its own. Pointing a channeled spell at a new target, where its entry allows one, is a main action of its own costing {{Retarget Cost}} combat pool dice.

| The spell channels by | Each turn’s channel |
| --- | --- |
| firing | Rolls dice for the spell’s channel effect, which is not the spell over again. Your combat pool, not your dice cap, limits the dice. |
| maintaining | Costs exactly {{Main Action Minimum}} dice and does nothing more. |
| sustaining itself | Is not needed: the spell lasts its whole duration. A channel is how you use it, such as striking with a Spiritual Weapon. |

**Direct control.** A conjured weapon or shield acts only when you spend your own combat pool dice on it, apart from the free attacks or blocks its entry gives each round. A free one rolls {{Main Action Minimum}} dice if it is light, and your dice cap if it is heavy, and you may add dice of your own to it.

### Casting checks

@player
A **casting check** is a skill check with the skill the spell was cast with.

- **Damage.** Whenever you take damage, make one for each channeled spell you hold and for a long cast you are in the middle of, at a circumstance penalty equal to the spell’s tier plus the damage taken. On a failure the spell ends, or the cast is lost.
- **Metamagic.** Using metamagic feats on a spell (Chapter 8) takes an extra action before the cast, and a casting check that needs as many net successes as the number of feats plus the spell’s tier. On a failure the spell and its mana are lost.

If you cannot act, you lose every channeled spell and every long cast.

## Long casts

@player
A spell with a casting time longer than one turn is a **long cast**:

1. Begin it with a main action and pay its mana.
2. Maintain it on each of your turns after that, with all {{Main Actions Per Turn}} main actions of the turn and no combat pool dice. A turn with fewer main actions cannot maintain it.
3. Finish it with a main action once its time is up. Only now do you choose dice, pick targets and roll.

A time in turns counts your own turns, the first and the last included. While casting you take no other action and have no reactions. The cast and its mana are lost if one of your turns ends with it neither maintained nor finished. Outside combat a time in turns is not counted and the spell is simply cast. A time in minutes takes that long, in combat or out of it.

## Rituals

@player
A **ritual** is a circle drawn for one cast of a spell you could not otherwise cast. To draw it you must carry a **ritual book** that holds the spell, be of the spell’s tier or higher, and have Ritual Casting for a skill that casts the spell (Chapter 8). A Wizard and an Arcane Trickster have it for arcana from level 1, and a Wizard for every craft too. A Cleric draws invocation rituals without a book, through Sacred Rites (Chapter 6).

Drawing the circle costs gold and minutes by spell tier. The cast then takes the spell’s normal time and mana, and uses up the circle.

{{table: Ritual | index: Tier | label: Drawing the circle}}

## Spells from items

@player
Chapter 9 gives the forms an item can take.

- **Wand.** While it is equipped, its spell is yours to cast for one of the wand’s charges and none of your mana. A charge is the spell’s mana cost, stored in the wand. An empty wand does nothing until someone casts Recharge on it, which stores the mana the spell restores. Its crafter’s check sets how many charges it can hold: the net successes, with the wand’s own inherent bonus as a penalty, less the number a wand of its tier takes before it gains charges, at least {{Minimum Wand Charges}} and at most {{Maximum Wand Charges}}.
- **Potion, oil, orb and scroll.** They cost no mana and are used up. Drinking a potion, throwing an orb or reading a scroll is a main action of at least {{Main Action Minimum}} dice; an oil is applied to a creature or an object. A scroll takes its spell’s casting time if that is longer. A potion works on whoever drinks it, who holds the channel if its spell is channeled.
- **Rank.** A potion’s spell is cast at a rank of at least {{Potion Minimum Rank}}, where *tier* is the potion’s tier. The minimum counts only for what the spell reads rank for, such as how long it lasts; the cast keeps your own dice cap and competency.
- **Magic toxicity.** A potion or an oil adds magic toxicity to the creature it affects, on top of its spell’s: by the item’s tier from 0 up, {{Consumable Saturation > Base}}. Its minimum toxicity is {{Consumable Saturation > Minimum}}, plus the spell’s own; a caster’s reductions do not apply. Both are multiplied by {{Consumable Saturation > Lower Tier Multiplier}} for a creature of a lower tier than the item. A scroll or a wand adds none of its own, but its spell’s toxicity always applies.

## Talents

@player
A talent’s entry reads like a spell’s, without a school, and it costs mana only if its entry says so. Using one costs the fewest dice of its action, or the dice you roll for it.

- A **passive** talent is always on.
- A **triggered** talent takes no action. It takes effect during your own action when its trigger happens, such as when your attack hits.
- A **reaction** talent is used during another creature’s main action (Chapter 10). One that rolls nothing costs no combat pool dice.

Some talents work only while you are in a **required condition**, such as raging.

## For the DM — Adjudicating Magic

@implementation
Most magic resolves by the numbers above; some is left to you.

- **Effects in words.** Charms, compulsions, illusions, magical darkness and mist describe what they do rather than count it. You decide what a failed save means in the scene.
- **Triggers and Areas.** You rule on whether a Trigger's conditions are met, on whether a move counts as entering an Area that stays on the map, and on which creatures a Spell aimed at *all* reaches.
- **Tables.** When an Ability rolls on a table, the die picks the entry and you apply it.

## Common types

### Catalog Ability

The schema for entries in `spells.yaml` and `talents.yaml`. Looked up by display name (the key in the YAML file).

| Field | Type | Required | Description |
|---|---|---|---|
| `type` | enum | yes | `spell` or `talent`. |
| `tier` | int or list of int | conditional | Required for Spells (the Spell's intrinsic magical density). Optional for Talents — when omitted, the using Creature's Tier supplies the value at evaluation time. A list indicates a Tier-axis Variant. Tier 0 → {{Tier Zero Value}} in formulas. |
| `aspects` | list of string | no | An Aspect-axis Variant. Mutually exclusive with a list `tier`. |
| `school` | string | spell only | Key into `Spell Schools`. Rejected on Talents. |
| `subschool` | string | — | Key into `Spell Subschools`; must belong to `school`. Written "resonance (illusion)". |
| `free_attacks` / `free_blocks` | `{ per_turn:, kind: }` / `{ per_round:, kind: }` | — | Free attacks (a conjured weapon) per the caster's turn, or blocks (a conjured shield) per round. `per_turn` / `per_round` is a count or `all`; `kind` is `light` (Main Action Minimum dice) or `heavy` (the Dice Cap). The caster may supplement one with Combat Pool dice. |
| `activation_time` | string | no | Action Alias, Real-Time Alias, `"<N> turns"`, `"<N> minutes"`, or a random time such as `"3d10 minutes"`. **Default `main`** when omitted on a Spell or Talent without a `trigger`. |
| `range` | string or int, or a list of them | no* | A named Range (e.g. `Close`), a bare integer in feet, or an inline per-rank Formula declared on the Spell (e.g. `"50*rank"`). A list is parallel to the Variant Axis: one range per Variant. *Optional when `trigger` is present.* |
| `target` | string | no | `"self"`, `"object"`, an integer string, or a Formula. **Optional.** A Spell with an `area` and no `target` affects every creature in the area. A Spell with both `target` and `area` uses the named target as the area's anchor (when the Area's `anchor` is `target`). A Spell with `target` only and no `area` directly names creatures or an object. |
| `alt_target` | `point` / `object`, or a list of both | no | The Spell may be aimed at a creature (its `target`, with its `save`) **or** at a point (its `area` placed on the Map) or an object. Aimed at a point or an object it has no Save and rolls nothing: its caster pays its Mana and the Action Minimum in Combat Pool dice, and its Area catches whoever is in it with no Save, unless the Area has an `on_create` Save (Grease). On an object, its Area is placed where the object is, and the DM moves it with the object (Improved Silence). `null` on a Variant Override takes it away (Gag). |
| `requires_willing` | bool | no | Default `false`. When `true`, the Ability only affects willing targets; unwilling targets are unaffected even if no save is offered. Implicit `true` for `target: self`. |
| `save` | list of Save Spec | no | **Default `[]`** (no save) when omitted. |
| `attack_roll` | bool | no | Default `false`. |
| `trigger` | Trigger Spec | no | Presence makes the Ability fire during another action; see Triggers below. |
| `damage_type` | string | no | Key into the damage_types catalog. Required when any damage Effect omits explicit Severity. |
| `threshold` | positive int | no | Only when `damage_type` is physical, bludgeoning, slashing or piercing, and only to differ from the type's own ([equipment_design.md](../equipment/equipment_design.md), *Damage Type Defaults*); rejected otherwise. |
| `damage_mod` | `none` / `quarter` / `half` | no | Which mod of the casting attribute the Spell adds to its default damage (none, Quarter Mod or Half Mod). Absent means Quarter Mod. Kept out of the description. |
| `effects` | list of Effect | no | Unconditional Effects — apply regardless of save. In Combat a cast lays the Conditions named here only for a `polarity: forced` Spell without a Save (Faint Jingle). |
| `condition_values` | mapping | no | The number a Condition the Spell lays carries, by Effect Name (Steady Jingle: `{ jingled: 2 }`). |
| `turn_save` | Turn Save | no | A Save against damage at the start of each of the target's turns. See *Turn Save*. |
| `luck_grant` | `check_successes` | talent only | The Ability rolls a check with its `skills` and puts 1 Luck per Success in the user's own Luck pool, held until the start of the user's next turn (Magical Performance). Negative net Successes give the DM that much Luck instead. |
| `effect_hash` | dict | no | Named values referenced from `description` and Effect strings. |
| `channel` | Channel Block | no | Presence makes the Ability a Channeled Ability. |
| `prerequisite` | string | no | Catalog Ability name of a lower-Tier Spell this Spell is based upon. The prerequisite Spell must sometimes be learned before this one can be. |
| `advanced` | bool | spell only | Default `false`. An advanced Spell is learned only by a Class whose `spell_selection` declares `advanced: true` (see `creatures_advancement.yaml`). Set in a Variant Override, it marks that version alone. A Cleric's pool does not read it: an advanced Spell cast with Invocation is common to every Cleric like any other, and one listed for a domain is that domain's. An Attuned Caster does not read it either. |
| `inherits_from` | string | no | Catalog Ability name of a parent Ability whose fields seed this entry's defaults. The Abilities module resolves a child by starting with the parent's resolved Ability, then shallow-overriding with the child's declared fields. Used for talent families. |
| `mana_cost` | integer | no | Default `0`. Mana spent on activation (Talents only — Spells use the per-Tier Mana Cost table in `abilities_config.yaml`). |
| `required_condition` | string | no | Names a Condition the user must currently hold for this Ability to be available. Combat surfaces the Ability only when the Creature has the named Condition active. Example: `rage` for talents that only function while raging. |
| `duration` | string, or a list of strings | no | Free-form. A list is parallel to the Variant Axis: one duration per Variant. |
| `description` | string | no | Free-form; `{name}` and `{aspect}` substitution. On the Spell itself, the group description: one short sentence naming what the spell does, without specifics such as radius. A Variant's description never says how long the spell lasts: that is `duration`. |
| `description_prefix` | string | no | Text shared by every Variant, written once. The resolved description of a Variant is `description_prefix`, a space, then the Variant's `description`. |
| `description_end` | string | no | Text shared by every Variant, written once, appended after the Variant's `description` with a space between. |
| `roll_table` | string or list of string | no | Name, or names, of tables in `roll_tables.yaml`. On a Talent the table is rolled when the Ability fires. On a Spell, its caster rolls the tables once per Success of the casting check as the cast is committed, each table in the order named (Hearsay: for each spirit drawn, *Town Spirits* and then *Spirit Interests*) — `../encounter/encounter_design.md` → *Roll Tables of a Spell*. What one such draw is called when the players are told how many were made is `Roll Table Draw Names`, keyed by the Spell's first table. |
| `skills` | list of string | no | Keys into `Casting Skills List`. **Default `[]`** when omitted: no Class learns the Spell by its casting Skill, only a Cleric through its `domains`. |
| `domains` | list of string | spell only | The cleric domains that offer the Spell. Such a Spell never lists `invocation`: every Cleric could then have it, by Sacred Rites if not by choice, and the domain would grant nothing. A Cleric who learns it still casts it with Invocation. |
| `items` | list of string | spell only | Keys into `Item Forms`. **Default `[]`** when omitted. Rejected on Talents. Universal forms appended at lookup unless `item_only`. |
| `item_only` | bool | spell only | Default `false`. Suppresses universal item form appending. Rejected on Talents. |
| `no_scroll` | bool | spell only | Default `false`. The Spell has no Scroll, in the store or anywhere (Healing Word and Timely Inspiration, reactions no Scroll is quick enough for). In a Variant Override, that version alone (Flicker). |
| `polarity` | enum | spell only | One of `positive` (a beneficial Spell: cure, buff, voluntary attunement) or `forced` (a harmful or involuntary one). It signs the damage magnitudes (*Resolve Spell*), and Improved Healing lowers the Magic Toxicity of `positive` Spells only. **Optional** — when omitted it is inferred at resolution time (`forced` when the Spell has `attack_roll: true`, a `damage_type`, or a damage Effect string; `positive` otherwise). Rejected on Talents. |
| `area` | Area | no | Turns the Ability into AOE. |
| `properties` | list of string | no | Keys into `Properties`. Shown after the school with the `descriptors`, and defined where the Spell's conditions are: *Enchantment (delusion) [language-dependent]*. |
| `descriptors` | list of string | spell only | Keys into `Spell Descriptors`. A save against the Spell counts the bonuses whose Modifier Entry names one of them, or the Spell's school. Shown after the school: *Resonance (amplification) [light]*. |
| `former_names` | list of string | spell only | Names the series had before. An Item of an old name (*Potion of Darkvision*) is an Item of this Spell. |
| `prefix`, `suffix`, `name` | list of string \| null | no | Per-Variant name parts. Parallel to the Variant Axis. |
| `variant_overrides` | list of (dict \| null) | no | Sparse per-Variant overrides. |
| `modifiers` | list of Modifier Entry | no | Always-On Modifier read-through. See Operations. |
| `slay` | Slay Block | no | The Spell kills outright. See *Slay Block*. |
| `strike` | Strike Block | no | The Spell attacks by itself while it lasts. See *Strike Block*. |
| `affliction` | string | no | The Affliction the Spell inflicts. See *Affliction Spells*. |
| `poison_relief` | integer | no | Potency taken off each poison on a target. See *Poison Relief*. |
| `mending` | Mending Block | no | The Spell heals at the start of its target's turns. See *Mending*. |
| `target_escape_save` | Target Escape Save | no | When present, the Ability's target may spend the indicated action on its own turn to attempt a new save; success ends the effect early. |
| `grants_equipment` | list of string | no | Equipment IDs the Ability grants to the Creature. Used by the Natural Attack Talent and similar; the granting Class or Race fills in the list. Schema defined here; aggregation and weapon lookup are deferred to the Equipment domain. |

### Defaults

The loader applies these defaults to a Catalog Ability that does not declare the field:

- `activation_time` → `main`
- `skills` → `[]`
- `items` → `[]`
- `save` → `[]`
- `requires_willing` → `false` (or `true` if `target: self`)

Authors should omit a field when the default applies. The lookup result always carries the resolved (defaulted) value.

**Universal Item Forms are appended automatically.** Spells do not need to list `scroll` and `wand` in their `items` field — they are added at lookup time (unless `item_only: true`). List only non-universal item forms (`potion`, `oil`).

### Modifier Entry

Field on a Catalog Ability or on an entry in `modifier_abilities.yaml`. Shape:

| Field | Type | Description |
|---|---|---|
| `target` | string | What the bonus applies to (`speed`, `attack`, `perception`, etc.). The target vocabulary is owned by the consuming domain (Combat, Equipment, etc.) — Abilities does not police it. |
| `type` | string | Bonus Type Name — must name an entry in the `Bonus Types List` config. Validated by Abilities at load time. |
| `descriptors` | list of string | Optional scope tags. On a `save`: the bonus counts only against an Affliction of that category, or a Spell of that school or with that descriptor. |
| `add` | signed number or Formula | Value to apply. May be a Formula of `level` / `tier` / `caster_tier`. Abilities returns Formulas verbatim; consumers evaluate. |

The Abilities module validates `type` against the `Bonus Types List` and returns the Modifier Entry verbatim. Aggregation across Abilities, type-stacking rules, and Formula evaluation against the Creature's level happen in Creatures and Combat.

A Spell's own `tier` in an `add` Formula is the `tier` its Effect Hash reads (*Effect Hash resolution*): Tier 0 counts as {{Tier Zero Value}}, so a bonus written on `tier` is halved, not lost, at Tier 0.

### Save Spec

| Field | Type | Description |
|---|---|---|
| `attribute` | enum | One of `none`, `str`, `dex`, `con`, `int`, `wis`, `cha`. |
| `condition` | enum or absent | `on_fail` or `on_fumble`. Absent means unconditional. |
| `save_target` | enum | Who rolls the save. Default `target` (the Ability's named target). Other values: `observers` (creatures who perceive the effect), `area_creatures` (every creature in the Ability's `area`), `caster` (the caster rolls). |
| `duration` | Duration or absent | How long the Conditions this Save lays last. Absent: the Ability's own `duration`. |
| `above` | mapping or absent | Other results for a target whose score in `attribute` is higher than `score`: `{ attribute, score, <outcome_key>… }`, `fail` required. They replace every result of the Save Spec for that target. The score is the Effective Attribute, Ability Damage taken off (Hold Creature, `score: 9`: a Creature whose Wisdom is drained to 9 is paralyzed by a plain failure). |
| `attacked_alone` | bool | Default `false`. A Condition this Save lays that ends when its Creature or an ally is attacked (lulled) ends only when the Creature itself is (Calm Crowd). |
| `ends_suppressed` | bool | Default `false`. What the Condition this Save lays suppresses ends, fear and emotion effects alike (Perfect Order; `../conditions/conditions_design.md` → *Suppressed Effects*). |
| `damage_on_success` | `none` | A made save takes none of the Spell's default damage, where it otherwise takes half (Overwhelming Grief). |
| `success_duration` | Duration or absent | How long the Conditions of a made Save last, when that is not as long as a failed one's (Lesser Jingle: 1 turn). |
| `deepens` | list of Effect Names or absent | On an Area's `on_enter` or `on_end_of_turn`: the steps a failed Save takes its creature down, one at a time, from the last it carries. It replaces `fail` and `fumble` there. A last step that is no Condition is the Game Master's (Quicksand: held, pinned, buried). |
| `fail_enters` | bool | Default `false`. On a Spell's own `save`: failing it counts as entering the Area, so the creature then makes the Area's `on_enter` Save (Quicksand). |
| `<outcome_key>` | Effect string | One entry per Save Outcome Key — `fail` (required), `success` (optional), `fumble` (optional). |

An Effect string is one of:

- `"0"` — no effect on that outcome.
- An Effect Name from `../conditions/conditions_effect_names.yaml`.
- A damage Formula (per the rules in *Damage Object*).
- The directive `halved` — the spell's full output is halved per the *Halved Effect* rule below. Useful when a successful save reduces but does not negate the spell's output.
- The directive `slain` — the creature dies (*Slay Block*).

An outcome may list several, e.g. `[halved, hampered]`.

**Halved Effect.** When a Save Outcome's Effect is `halved`, the consuming domain applies a cascading downgrade to the spell's outputs (damage, healing, and named effects whose `amount:` is numeric). The cascade halves each Severity's *original* count separately — downgraded amounts are never halved a second time.

For each Severity from Major down to Minor:
1. Divide the original count by 2, rounded down. Keep the quotient at this Severity.
2. The remainder (if any) downgrades by one Severity step (Major → Moderate → Minor → discarded).
3. Add the downgraded remainder to the next-lower Severity's *added* tally (not its original count, which is halved separately in the next iteration).

**Worked example:** starting 3 Minor, 1 Moderate, 1 Major.
- Major (1): halves to 0 with remainder 1. Remainder downgrades — adds 1 Moderate.
- Moderate (original 1, ignoring the added Moderate from Major): halves to 0 with remainder 1. Remainder downgrades — adds 1 Minor.
- Minor (original 3): halves to 1 with remainder 1. Remainder is below Minor — discarded.
- Combine: Minor = 1 (halved) + 1 (from Moderate downgrade) = 2. Moderate = 0 (halved) + 1 (from Major downgrade) = 1. Major = 0.
- Final: 2 Minor, 1 Moderate, 0 Major.

### Slay Block

| Field | Type | Description |
|---|---|---|
| `target` | enum | Whom the Spell works on: `helpless` or `dying`. Any other creature is left out. |
| `heal_as` | string | A Spell whose `effect_hash` caps what the caster heals, at the cast Tier. |
| `modifiers` | list of Modifier Entry | What the caster gains with the healing, for the Spell's `duration`. |

A creature that fails the Save dies, whatever its hit points, Temporary HP or Damage Reduction; a dying creature is given no Save. The caster gains the healing and the `modifiers` once, when at least one creature slain is of the cast Tier or higher. The healing brings no magic toxicity. An Area leaves no Zone.

### Affliction Spells

A Spell with an `affliction` (`../conditions/conditions_afflictions.yaml`) inflicts it on every target: the outcome is `afflicted`. No Save stops it or lowers its potency; a Spell that also has a Save (Great Web) rolls it for its other effects alone, and one that has none (Poisonous Cloud) asks for no Save. Its potency is the damage the Spell deals, or would deal by *Spell damage*, + twice the Spell's Tier (Tier 0 counts as {{Tier Zero Value}}), with the casting check's Successes, at least 0, in place of net Successes.

With no Area it is inflicted at the cast (Poisonous Vapors). An Area placed on the Map gives it instead to each creature that starts its turn inside (Poisonous Cloud): `../encounter/encounter_design.md` → *Afflicting Areas*. With no active Map the cast inflicts one dose on the creatures it names, and the Game Master gives the later ones.

A Spell that deals bludgeoning, slashing or piercing damage (Rending Chord) also causes bleeding in each creature it damages, at a potency of the damage dealt, after the target's reductions, + twice the Spell's Tier.

A bonus on saves against poison counts on the poison's own saves.

### Poison Relief

A Spell with `poison_relief` takes that much potency off every Affliction of category `poison` its targets carry, once, as it is cast (Purge Poison). A poison at 0 ends.

### Mending

A Spell with `mending` heals at the start of its target's turns while it lasts (Regrowth).

| Field | Type | Description |
|---|---|---|
| `minor`, `moderate`, `major` | [amount, N] | Damage of that severity healed on every Nth turn. |
| `cures` | list of string | Conditions taken off on the last turn. |

Its `duration` counts the target's own turns, from the next one it starts, and its `modifiers` last as long. Outside a fight each Round the clock moves is a turn; the dead heal nothing. Each heal is an ordinary one (`../conditions/conditions_design.md` → *Healing*). An Oversaturated target gains nothing from the cast; once it is cast, later toxicity does not stop it. Cast again on the same creature it starts over, and never runs twice. It shows as the Condition `regrowth`, and ends with it.

### Strike Block

| Field | Type | Description |
|---|---|---|
| `against` | list of string | The Conditions that lay a creature open to it: `[held, pinned]`. |
| `damage_type` | string | What its attacks deal. |
| `affliction` | string, optional | An Affliction (`../conditions/conditions_afflictions.yaml`) that each hit dealing damage inflicts, at a potency of the damage dealt, after the target's reductions, + twice the Spell's Tier. |

A hit that deals damage also causes bleeding, at that same potency, unless its `damage_type` is force.

On each of its caster's turns while the Spell lasts, the turn it is cast on included, it may make one light attack against each creature in its Area under one of those Conditions (Strangling Vines). It rolls the caster's casting skill as a melee attack and deals the default Spell damage. The attack is a Free action and costs no Combat Pool. Nothing keeps it up: neither damage to its caster nor a caster who cannot act ends it.

### Target Escape Save

| Field | Type | Description |
|---|---|---|
| `action` | string | Activation Time string for the action the target spends on its own turn. |
| `when` | enum | Free saves only: `start of turn` (default) or `end of turn` (Fear), the point of each of the target's turns the save is made at. |
| `attribute` | enum | Save attribute the target re-rolls. One of `str`, `dex`, `con`, `int`, `wis`, `cha`. |
| `ends` | list of Effect Name | Free saves only: the Conditions a made save ends, of those the Spell laid; the others stay (Hideous Laughter: `[stunned]`, its target stays prone). All of them when absent. |
| `on_success` | enum | `end` (default): a made save ends the effect. `step_down`: it moves the Spell's Condition one step down its ladder (blind → clouded vision → dazzled → none). `end_of_turn` (free saves only): what the save ends lasts until the end of the turn it was made in. A Main Action or full turn action save is offered as *Save Again* (`../encounter/encounter_design.md` → *Break Free → Save Again*); a free one is rolled with the Affliction Saves before the turn starts, or before it ends (→ *Free Saves*, *Saves at the end of a turn*). |

Resolution is caller-side: Combat presents the option to the target on its turn, whatever the effect takes away from that turn, and it is then the only action the turn offers a target that cannot otherwise act (`../encounter/encounter_design.md` → *A Creature that cannot act is skipped, not passed over*). On success, the effect ends.

### Turn Save

| Field | Type | Description |
|---|---|---|
| `attribute` | enum | Save attribute the target rolls. |
| `damage_type` | Damage Type | The type of the damage a failed Save costs. |

At the start of each of its turns, while a Condition the Spell laid lasts, the target makes the Save or takes the Spell's Bonus Damage, fixed at the cast (Grand Jingle). A made Save ends nothing. It is rolled with the Free Saves (`../encounter/encounter_design.md` → *Free Saves*).

### Channel Block

Presence of a Channel Block makes a Catalog Ability a Channeled Ability. The Combatant spends a Main Action on it each of their turns (the cast itself counts as the first such channel) or the spell ends.

| Field | Type | Default | Description |
|---|---|---|---|
| `mode` | enum | required | One of `fire`, `maintain`, `auto`. See per-mode notes below. |
| `apply_on_cast` | bool | `false` | Controls whether the channel effect fires on the initial cast. When `true` (**fire** mode): the cast fires the channel effect (using the cast's dice). When `false`: the cast applies only the spell's top-level effect (if any); the channel effect waits until the first subsequent channel. Examples: Heal's `apply_on_cast: true` (heal damage from top-level + reduce bleeding from channel — both fire on cast); Create Illusion's `apply_on_cast: false` (cast resolves the save against the illusion; subsequent channels handle DM-adjudicated alterations). |
| `retarget` | bool | `false` | Whether the channel may pick a new target each turn (fire-mode spells with a single target). |
| `description` | string | absent | Free-form description of what the channel does each turn. |
| `attack_roll` | bool | `false` | When `true`, the channel resolves as an attack roll using the channeled dice. (fire-mode only.) Where the cast itself attacks nobody (Greater Illusion), the channel deals the default Spell damage at the Ability's `damage_mod`. |
| `damage_type` | Damage Type | absent | The type of that attack's damage, for a Spell that deals none when cast. |
| `linger` | enum | absent | `quarter` or `half`. Each later turn it is kept up, the channel deals that mod of the casting attribute + Bonus Damage to every target of the cast still under the Condition its failed Save laid (Terrifying Phantasm), with no roll and no save. (maintain-mode only.) |
| `save` | list of Save Spec | empty | Save Specs evaluated against the channel effect. (fire-mode only.) |
| `effect_hash` | dict | empty | Channel-effect values. Namespaced separately from the top-level `effect_hash`. |

**Channel Mode notes:**

- **fire**: each turn's channel fuels the spell's effect directly. The channeled dice serve as the Roll (when `attack_roll` or a Save is involved) or drive the effect formula (e.g. Heal's bleed reduction scales with successes on the casting check). Channel dice are Main Action Minimum to Combat Pool Remaining; the Dice Cap does not apply, because the dice are poured straight into the effect rather than rolled as a skill Check.
- **maintain**: channel is upkeep only, with no fueled effect but its `linger`. Channel always costs exactly Main Action Minimum dice. The spell's text and the DM resolve what the maintained effect looks like.
- **auto**: the cast conjures the effect and it self-sustains — no Main Action channel is required each turn to keep it. On any turn the caster may spend a Main Action to channel it (Spiritual Weapon: an attack spending {{Main Action Minimum}} Combat Pool dice up to the casting skill's Dice Cap). The spell ends when its declared `duration` expires or Concentration breaks.

### Area

| Field | Type | Default | Description |
|---|---|---|---|
| `shape` | enum | required | `line`, `cone`, `square`, `circle`. *(configurable)* |
| `size` | non-neg int, Formula or named Range | required | In 5-foot squares. Never feet. May be a Formula string (e.g. `"rank"`, `"8*rank"`) resolved against `rank` and floored at cast time, the same way `range` and `target` scale. A named Range (`Close`, `Medium`, `Long`) is that Range's distance at the caster's rank, in squares: a Spell cast by touch can reach creatures out to Long with `range: Touch` and an Area of `size: Long`. |
| `anchor` | enum | `point` | Where the area is centered. `point` (caster designates a point at cast time), `target` (centered on and moves with the Ability's named target), `caster` (centered on and moves with the caster). |
| `on_create` | Save Block | null | On an `alt_target` Spell: the Save asked of each Creature in the Area when it is placed at a point, in place of the Spell's own `save`, which is for the creature it is aimed at (Grease coats that creature and nobody in the Area). |
| `on_enter` | Save Block | null | Save Block applied to any Creature that enters the Zone after cast. Its `duration` is how long what it lays lasts. Becomes the `on_enter` trigger of the Conditions Zone Effect when the spell creates a Zone. |
| `on_start_of_turn` | Save Block | null | Save Block for any Creature that starts a turn inside the Zone (Smoke Cloud). The Game Master calls for it. |
| `on_end_of_turn` | Save Block | null | Save Block applied to any Creature that ends a turn inside the Zone. Becomes the `on_end_of_turn` trigger of the Conditions Zone Effect. |
| `suppress` | enum | absent | `silence`, `items`, `spells` or `magic`. The Zone holds the magic of whoever stands in it, each level all the ones before it too (`../encounter/encounter_design.md` → *Suppressed magic*). The Silence series. |
| `splash` | enum | absent | `bonus`, on a burst (an attack-roll Variant whose Area is anchored on its target) only. The creature aimed at takes a plain hit; every other creature the Area catches takes Bonus Damage alone, saved for half (`../encounter/encounter_design.md` → *A burst*). |
| `linger` | enum | absent | `quarter` or `half`. The Area keeps hurting: each Creature that starts its turn inside the Zone takes that mod of the casting attribute + the damage bonus, with no roll and no save (`../encounter/encounter_design.md` → *Lingering Areas*). A circle or a square only. |
| `damage_type` | Damage Type | the Spell's | With `linger`: the type of the lingering damage alone, for a Spell that deals none when cast (Brilliant Light). |
| `spares_caster` | bool | `false` | With `linger`: the caster takes none of it. |
| `double` | list of string | absent | With `linger`: Races, or the parents of Races, that take twice the damage. |
| `foes` | bool | `false` | The Area works only on the caster's foes: a Creature of its side that it catches rolls no Save and nothing is laid on it (Mass Paralyze). |
| `zone` | bool | `true` | `false`: the Area only says whom the cast catches, and leaves no Zone on the Map for its duration (Calm Crowd). |

The top-level `save:` block on a spell with an `area:` doubles as the Zone's `on_create` trigger — fired on cast for every Creature already inside the Zone. The spell-domain casting routine calls Conditions' *Create Zone Effect* with the triggers (on_create from the top-level save, on_enter, on_start_of_turn, on_end_of_turn) and the area geometry; Atlas and Conditions own the Zone's lifecycle from there.

### Trigger Spec

| Field | Type | Required | Description |
|---|---|---|---|
| `on` | enum | yes | Action-name events (`attack_check`, `attack_action`, `on_hit`) fire during the Creature's own action of that name or class. Event-name triggers (`on_kill`, etc.) fire on a specific occurrence. *(configurable)* |
| `condition` | string | no | Scope tag referenced against Combat's `Trigger Conditions` catalog. Unknown values produce a load-time warning and never fire at runtime. |
| `effect` | Trigger Effect | yes | Structured one-shot outcome. |

### Trigger Effect

| Field | Type | Description |
|---|---|---|
| `kind` | string | Outcome shape. Recognized today: `bonus_dice` (adds dice to the triggering Roll), `bonus_damage` (adds damage to the triggering attack after it lands; carried by abilities like Sneak Attack), `scale` (a scaling adjustment to the Roll, e.g. reroll a die), `ui_reveal` (Combat surfaces the option to the DM without auto-firing), `invoke_named_effect` (the consuming domain applies a named effect from `../conditions/conditions_effect_names.yaml`). |
| (kind-specific) | — | Further fields depending on `kind`. The Abilities module does not interpret them. |

### Damage Object (deferred damage)

Returned from Effect classification when an Effect is a damage expression.

```
{
  kind: 'damage',
  formula: '<expr>',
  damage_type: <string|null>,
  severity: <string|null>,
  context: { rank, tier, ...effect_hash }
}
```

`severity` is the explicit per-Effect Severity if the string had one, otherwise `null` — leaving lookup of the default to the consumer, since the damage_types catalog isn't an Abilities-module dependency at evaluation time. The caller later supplies `success`, `critical`, and `attribute` to evaluate.

### Effect Classification Result

One of:
- `{ kind: 'none' }` — for the literal strings `"0"` and `"none"`.
- `{ kind: 'effect', name: '<string>' }` — for any other non-damage string.
- A Damage Object — for damage expressions.

## Public entry points

### Look up a Catalog Ability by name

Input: ability name (display string), optional `axis_index` (default 0).

Returns the resolved Variant at `axis_index`:
- Inheritance resolved (if the Ability declares `inherits_from`, the parent's resolved Ability is the base and the child's declared fields shallow-override it). The parent itself is resolved first, recursively. The parent's name is not inherited: a child that declares no `name` is named by its own key. Circular inheritance is a configuration error.
- Variant Overrides applied.
- Effect Hash resolved against the merged Ability.
- Variant name constructed.
- `{name}` and `{aspect}` substitution performed on `description` and Channel Block `description`.
- Universal Casting Skills appended (Spells only).
- Universal Item Forms appended (Spells, unless `item_only`).

Out-of-range `axis_index` is an error. Looking up a name that doesn't exist returns null.

### Look up a Stateful Ability by name

Returns `{ name, description }` from `stateful_abilities.yaml`, or null. Carries no schema — Conditions owns behavior.

### Look up an Always-On Modifier Ability by name

Returns `{ name, description, modifiers }` from `modifier_abilities.yaml`, or null. Modifier values are returned verbatim; Formulas in `add` are deferred.

### Resolve a Catalog Ability's range

Input: the Catalog Ability and an optional per-cast `reach`.

Returns range in feet:
- A bare integer `range` is returned as-is.
- A named Range is looked up in `Range Formulas` and evaluated against `rank` and the caller's `reach` (defaulting to `Default Reach Feet`).
- Any other string is treated as an inline Formula declared on the Spell and evaluated against `rank` and `reach` (and floored). This is for one-off per-rank ranges (e.g. `"50*rank"`) that don't warrant a shared named Range. A string that is neither a known Range nor an evaluable Formula (a typo'd Range name) is a load-time validation error.

### Resolve a Catalog Ability's activation time

Returns a structured activation result rather than a single number, since Action-aliased and Real-Time-aliased activations are not directly comparable:

```
{ kind: 'action', alias: <name>, value: <number> }      # Action Alias
{ kind: 'real_time', alias: <name>, minutes: <number> } # Real-Time Alias
{ kind: 'turns', turns: <number> }                      # "<N> turns"
{ kind: 'real_time', minutes: <number> }                # "<N> minutes"
{ kind: 'turns', turns: <most>, dice: '<N>d<M>' }       # "<N>d<M> turns"
{ kind: 'real_time', minutes: <most>, dice: '<N>d<M>' } # "<N>d<M> minutes"
```

Aliases are looked up in `Action Aliases` and `Real-Time Aliases`. `"<N> turns"` and `"<N> minutes"` strings are parsed directly. A random time (`"3d10 minutes"`, for Spells whose spirits arrive on their own schedule) carries its dice, and the most they can come to as its length until it is rolled. Combat rolls it as the cast is begun (`../encounter/encounter_design.md` → *Long Cast*). Conversion between turns and wall-clock minutes is owned by Combat / Timekeeping — the Abilities module never converts; callers who need both ask Combat for turn duration when they want one in terms of the other.

The `value` field on an Action result is a categorical label, not a duration. Combat maps it to an action category.

### Resolve a Catalog Ability's target

Returns `'self'` or a non-negative integer count. Formula strings evaluate against `rank` and the Effect Hash. A target count of zero means the Ability has no valid targets and cannot be cast.

### Resolve an Area's size

Input: an Area `size` value and a `rank`. Returns a concrete non-negative integer count of 5-foot squares: a bare integer (or numeric string) is returned as-is; any other string is a Formula evaluated against `rank` and floored. Returns `null` when the value is missing or the Formula references an unbindable name, so the caller can fall back rather than crash. The casting pipeline resolves the size before handing the footprint to Atlas (which requires an integer).

### Resolve a Spell for item consumption

Input: a Spell name and the consumed Item's `tier`.

Returns the consumption view the Equipment domain routes at *Consume Item* time, or null for an unknown name:

```
{ effects: [ { <effect-key> => value }, ... ],
  polarity: 'positive' | 'forced' }
```

`tier` selects the Variant on a Tier-axis Spell (the Variant whose Tier matches the Item, falling back to the nearest in-range index); it is ignored on a single-Variant or Aspect-axis Spell. The Spell is resolved to that Variant, then its consumption-relevant outputs are flattened into the `effects` list. Each entry carries one of these keys:

- `minor_damage` / `moderate_damage` / `major_damage` — Severity-keyed magnitudes drawn from the resolved Effect Hash. The sign follows polarity: a `positive` (cure) Spell emits **negative** magnitudes (Equipment routes them to *Apply Heal*); a `forced` Spell emits **positive** magnitudes (routed to *Apply Damage*). All Severity keys present on one Variant share a single Effect Hash entry.
- `temp_hp` — a Ward magnitude from the Effect Hash.
- `mana` — a Mana-restore magnitude from the Effect Hash.
- `damage` — `{ amount, type }` from an explicit damage Effect string. The amount is the Effect's Formula evaluated with the Effect Hash plus `rank = 0` and the Variant's Tier; the damage-only variables `success` / `critical` / `attribute` default to `0` (a consumed Item rolls no casting check). An Effect string whose Formula still references an unbound name is skipped rather than raising. `type` is the Spell's Damage Type, omitted when it has none.

`polarity` is the Spell's `polarity` field when declared, otherwise the inferred value (see the field table). A Spell with no consumption-relevant Effects — e.g. a pure attack Spell whose damage is computed implicitly by Combat — returns an empty `effects` list and still reports its polarity.

This entry point is a convenience view layered on the standard lookup pipeline; it adds no new resolution rules beyond selecting the Variant and projecting its Effects into the Equipment-facing shape.

### Is a Spell Item-Only?

Input: a Spell name. Returns the Spell's `item_only` flag as a boolean — `false` for an unknown name or a Spell that does not declare it. Equipment's *Is Item-Only?* delegates here so UI surfaces can suppress non-item invocation paths without depending on Abilities directly.

### Get an Ability's Trigger

Input: ability name. Returns the Trigger Spec verbatim, or null if the Ability has no `trigger` field (or isn't a Catalog Ability). The Abilities module does not evaluate the Trigger.

### Get an Ability's Modifiers

Input: ability name, optional `source: 'class' | 'race'`. Returns the `modifiers:` list from the Ability's entry — across Catalog Abilities, `modifier_abilities.yaml`, and any other Ability flavor that carries `modifiers:`. Returns an empty list if none.

### List Catalog Abilities by Type / School

Returns Catalog Abilities matching the given `type` and/or `school` filter. Filters on un-resolved Ability data; does not iterate Variants.

### Classify an Effect string

Input: an Effect string and the context Effect Hash. Returns an Effect Classification Result. For damage expressions, parses the optional inline Severity and constructs a Damage Object with the appropriate context.

### Evaluate a deferred Damage Object

Input: a Damage Object and the caller-supplied `success`, `critical`, `attribute`. Returns the integer damage. Negative values clamp to 0.

The `success` / `critical` semantics are caller-defined: defender's save results inside a Save Outcome, caster's casting-roll results inside an Unconditional Effect.

### Resolve the Channel Block

The Channel Block has its **own Effect Hash, namespaced separately** from the top-level — the two never share variable names at evaluation time. Resolution mirrors the top-level lookup path: apply Variant Overrides to the block's fields, resolve the block's Effect Hash, substitute `{name}` and `{aspect}` in the block's description.

The Channel Block's `attack_roll` and `save` (in fire mode) are **independent** of the Ability's top-level versions.

**Rule: a Channeled Ability ends when channeling stops.** Any Catalog Ability with a Channel Block (fire / maintain modes) terminates at end-of-turn on any turn where the caster did not spend a Main Action channeling it. The `duration` value is the **maximum** time the effect can be sustained, not a guaranteed duration. Auto-mode is the exception: the spell self-sustains for its full `duration` without needing per-turn channeling.

**Rule: a caster who cannot act channels nothing**. Paralyzed, unconscious, Dying or Dead, the caster loses every Channeled Ability it holds at once, auto-mode included, and every Long Cast it is in the middle of, and gets none of them back when it can act again ([encounter_design.md](../encounter/encounter_design.md) → *Concentration enforcement*).

### Elemental Ladder

Every elemental attack Spell (one per damage type) shares this ladder. The ladder fixes shape, range and damage; each Spell adds only its element's own effects. None needs concentration: a Spell cast once runs its course. Rolled damage is the attack's net successes + the casting attribute's mod (`damage_mod`) + every bonus on the casting roll. **Bonus Damage** is those bonuses alone.

| Tier | Shape | Range | `damage_mod` | After the cast |
|---|---|---|---|---|
| 0 | Ranged spell attack against one creature | Close | quarter | — |
| 1 | Ranged spell attack against one creature, splashing the squares around it | Close | half | — |
| 2 | 10-foot radius | Medium | half | — |
| 3 | 20-foot radius | Long | half | For rank turns, each creature that starts its turn in the area takes Quarter Mod + Bonus Damage, with no roll and no save |
| 4 | 40-foot radius | Long | half | For rank turns, at the start of each of your turns roll again against every creature in the area (+ Half Mod + Bonus Damage); only the first roll allows a save |
| 5 | Every enemy in range | Long | half | Attack each enemy in range again every round for rank turns |

**Saves against the ladder.**

- **Tiers 0 and 1 (attack):** the target defends as against any other ranged attack — its Dodge, or a Block with a shield. Its successes are subtracted from the caster's: a defense reduces the damage, where a save for half can only halve it.
- **Tier 1 (splash):** every other creature within {{Burst Radius Feet}} feet of the target, diagonals included, takes Bonus Damage alone and makes a Dexterity save for half.
- **Tiers 2–5:** every creature in the area makes a Dexterity save to halve the damage. A save on the cast does not reappear on later rolls where the table says "only the first roll allows a save".

**Per element.** Each Spell's Save Spec adds its element's effects:

| Element | Tier 1 | Tier 2 | Tier 3 |
|---|---|---|---|
| Cold | nothing | `partially_frozen` on a fumble | `partially_frozen` on a fumble |
| Electricity | nothing | `stunned` on a fumble | `stunned` on a fumble |
| Sacred Flame | nothing | `dazzled` on a fumble | nothing |

Their conditions last 1 round (the Save Spec's `duration`). Fire and Acid add nothing beyond their damage type. What each damage type does by itself, and the penalties it typically brings, is in `../encounter/damage_type_effects.yaml`: a guide for writing a Spell, which nothing applies.

**In the catalog.** A burst is a Variant with `attack_roll: true` and an Area whose `anchor` is `target`; Tier 1's carries `splash: bonus`. A Variant with an Area and no `target` is placed by its caster (Tiers 2 to 4). A Variant with `target: all` reaches every creature in range (Tier 5). Combat resolves the damage and the saves from those fields (`../encounter/encounter_design.md` → *Attack / Cast / Use Item* → *A burst*). Tier 3's *After the cast* is the Area's `linger: quarter`, which Combat applies (`../encounter/encounter_design.md` → *Lingering Areas*); the Tier 4 and Tier 5 rows of that column are applied by the DM.

*Source: the author's rulings on `claude/wizardly-allen-y2tj56`, 2026-12-02, written up on `claude/wizardly-ride-tbxz4c`.*

### How big a bonus is

What a Spell's direct bonus on a roll is worth, for whoever writes one:

| The bonus covers | Tier 0 | Tier 1 and up | Tiers 0 to 3 |
|---|---|---|---|
| Rolls in general: attack rolls, saves, every use of a Skill | 1 | the Tier | +1, +1, +2, +3 |
| One specific use of one Skill (climb checks, moving quietly), or another roll as narrow (dodging, ranged attacks through a wall of force) | 1 | twice the Tier | +1, +2, +4, +6 |

A penalty follows the same scale.

Bonuses to an attribute or to speed are not bonuses on a roll and are not on this scale.

*Source: the author, 2026-12-30.*

## Operations

### Variant resolution

A Catalog Ability's Variants are indexed by exactly one **Variant Axis** — `tier` (a list of integers) or `aspects` (a list of opaque labels). The two are mutually exclusive (validator rejects both). A Catalog Ability that declares neither has a single Variant at index 0.

Resolving a Variant at `axis_index` follows a fixed order:

1. **Apply Variant Overrides.** If `variant_overrides[axis_index]` is a dictionary, shallow-replace each key on a copy of the base Ability. **A `null` override value removes the key entirely** — this is how a higher tier opts out of a Channel Block, or how one aspect of a multi-element Spell drops a save the other aspects retain. List- and dictionary-valued overrides replace the base value wholesale; there is no deep merge.
2. **Resolve the Effect Hash** for `axis_index` against the merged Ability.
3. **Construct the Variant name.** If `name[axis_index]` is a non-empty string, that's the name verbatim and `prefix`/`suffix` at this index are ignored. Otherwise the name is `<prefix> <Ability name> <suffix>` with empty/null parts dropped.
4. **Substitute description tokens.** `{name}` tokens replaced from the resolved Effect Hash. When axis is `aspects`, `{aspect}` is replaced with `aspects[axis_index]`. Substitution applies to `description`, the Channel Block's `description`, and any future display-string field.

Variant Overrides may not change `tier`, `aspects`, `prefix`, `suffix`, `name`, or `variant_overrides` itself — those are structural or have their own parallel-list mechanisms.

**A cast is its own Variant.** Whoever acts on a cast — asking for its targets, rolling its Save, placing its Area, routing its Effects — resolves the Variant of the Tier the Spell is cast at, never the first Variant of its series: Fireball is placed as its own radius against a Dexterity save, where Fire Dart is aimed at one creature that defends. A Variant's own name (Fireball) and a series key with a Tier (`Fire` at Tier 3, as an Item carries it) name the same Variant. Aspects that share one name (Grease: on an object, or as an area) cannot be told apart by name; such a cast keeps the Area that any of its aspects declares.

### Effect Hash resolution

The Effect Hash is a flat dictionary, but its values cross-reference each other through Formulas. Resolution walks entries in declaration order, evaluating each against a context that already contains every previously-resolved name:

- A list-valued entry on a multi-Variant Ability uses the value at `axis_index`.
- A string-valued entry is treated as a Formula and evaluated.
- Any other value is taken verbatim.

`tier` is always present (Tier 0 → {{Tier Zero Value}}, `Tier Zero Value`). `rank` is always present. `caster_tier` — the casting Creature's Tier — is supplied by the casting pipeline at cast time; it differs from `tier` (the Ability's own Tier) and lets an Effect scale with whoever cast it rather than with the affected Creature. An Ability whose `modifiers` must resolve against the caster (e.g. Magic Weapon, whose bonus follows the *caster's* Tier even when the weapon's wielder is someone else) plumbs `caster_tier` into the Active Effect's `metadata` through an Effect Hash entry, the same way `rage` plumbs `level`. Names from the Effect Hash become available as soon as they're resolved, so a later entry's Formula may reference an earlier entry's value.

Damage-expression-only variables (`success`, `critical`, `attribute`) must **not** appear in Effect Hash Formulas, Range Formulas, or Target Formulas — those are resolved before any roll. The validator does not catch this; it surfaces as an unresolved-name error at evaluation time.

### Damage Type, Severity, and Threshold

The Abilities module enforces the rules linking damage Effects to the damage_types catalog:

- A Catalog Ability may declare a `damage_type` matching a name in the catalog.
- A damage Effect's Severity comes from the **explicit per-Effect form** (`"<formula> <severity> damage"`) when present, otherwise from the Ability's `damage_type`'s default Severity.
- A Catalog Ability whose `damage_type` is **`physical`**, `bludgeoning`, `slashing` or `piercing` opts into Runtime Bucketing: Combat decides the Severity as the damage lands, with the Damage Type's own Threshold unless the Ability declares a positive `threshold`. No damage has a Threshold of 0.
- Damage given by Severity (an Effect Hash's `minor_damage`, `moderate_damage`, `major_damage`: Harm) has no Damage Type and lands at the Severities it names.
- A `threshold` field on a non-physical Ability is a validation error.
- Every damage Effect must have a determinable Severity (explicit per-Effect or via the Ability's `damage_type`).
- A Catalog Ability with `attack_roll: true` and **no** declared damage Effects is allowed — Combat computes the default Spell damage: Quarter Mod + every bonus on the casting roll + the hit's Degree of Success (*The Elemental Ladder* names the rungs that use the Half Mod).

Aspect-axis Abilities that vary `damage_type` per aspect declare it as a parallel list (e.g. `damage_type: [fire, acid, electricity, cold]`).

### Effect classification

Every Effect string falls into exactly one of three kinds, by string shape:

- `"0"` or `"none"` → `{ kind: 'none' }`.
- `"<expression> damage"` or `"<expression> <severity> damage"` → Damage Object.
- Otherwise → `{ kind: 'effect', name: <string> }`. The Abilities module does not check that the name exists in any catalog — that's the Conditions module's job at apply time.

### Concentration checks

A **Concentration Check** is a check made with the Spell's casting skill (the skill it was cast with) to hold or complete a casting while something works against it. Whether and when one is required belongs to the rule that asks for it; this section defines how it is built.

A Concentration Check is made as a normal check, with one of two difficulty forms:

- **Success threshold.** The check must reach a Success Threshold of the stated value. Metamagic uses this form.
- **Penalty.** A Circumstance Penalty of the stated size is added to the check. Damage uses this form.

Passing keeps the casting or Concentration; failing loses it, with the consequence stated by the rule that asked.

Instances:

- **Metamagic.** Using one or more Metamagic Feats ([feats_design.md](../feats/feats_design.md)) on a Spell requires an additional action spent concentrating before it is cast. Success threshold = `number of Metamagic Feats applied + Spell Tier` (Tier 0 counts as {{Tier Zero Value}}). Failing loses the Spell and its mana cost. A Feat that removes the concentration action (Quicken Spell) says so in its own entry.
- **Damage.** Taking damage while holding a Concentration or Casting Entry. Penalty = `Spell Tier + damage dealt`. Owned by Encounter ([encounter_design.md](../encounter/encounter_design.md), *Concentration enforcement*), where it is called the Concentration Save.

### Who casts a Spell

A Creature casts a Spell at its `activation_time` only where one of these gives it the Spell:

- **A Class's spellcasting ability.** The Spells its Class gave it, once the Class's progression has granted the ability that casts them and not before ([creatures_design.md](../creatures/creatures_design.md) → *Get Granted Abilities*).
- **A spell-like ability** (below).
- **An Item** that holds the Spell ([equipment_design.md](../equipment/equipment_design.md) → *Item Forms*).

A Creature with none of these for a Spell casts it only as a Ritual (below). Knowing of a Spell lets nobody cast it, and the Spells of a Ritual book are its bearer's Rituals, never its Spells to cast.

The Skill each is cast with is Creatures' ([creatures_design.md](../creatures/creatures_design.md) → *Casting Skill*).

### Rituals

A Ritual is the circle drawn out for one cast of a Spell ([abilities_glossary.md](abilities_glossary.md)). A Creature may draw one for a Spell when all of these hold:

- The Spell is in a Ritual book it carries (or among its Memorized Rituals).
- The Spell's Tier is no higher than its own.
- It holds the Feat **Ritual Casting** bound to a Skill the Spell lists ([feats_design.md](../feats/feats_design.md) → *Skill Feats*). The Ritual is cast with that Skill. A Wizard and an Arcane Trickster hold the Feat for `arcana` from level 1, and a Wizard for every Skill of the `craft_` set as well.

A Cleric's **Sacred Rites** (level 1, an Ability, not a Feat) gives it a Ritual for every Spell that can be cast with Invocation, no book needed, at or below its Tier. Anyone else with Invocation takes Ritual Casting for it and needs the book, as with any other Skill.

- **Drawing it** takes the `Ritual` config's `cast_time` for the Spell's Tier, in minutes, and its `gold` for that Tier. The shortest of them is many Rounds: a Ritual is never the work of a turn.
- **Casting from it** is then one cast of the Spell, at the Spell's own `activation_time`, Mana cost and any other cost it carries. The cast uses the Ritual up.

Nothing keeps track of a Ritual being drawn: the Game Master moves the clock and takes the gold.

### Spell-like abilities

A Spell a Creature gains through a Feat, Race or Class, rather than learning it as a Spell of its own list, is a spell-like ability. It costs mana as the Spell normally does; a granting source may change the cost (a Familiar's spell-like abilities cost twice as much). Whether it also spends Arcane Study points is the granting source's rule.

### Universal forms and skills

`Universal Spell Casting Skills` and `Universal Item Forms` are appended **implicitly** at lookup time, not stored on the Ability. Data files must not list a universal entry in `skills` or `items` (validator rejects). Spells get universal skills/forms appended; Talents do not. Item-Only Spells do **not** receive universal Item Forms — only the explicit list applies, since the universal forms (scroll, wand) wouldn't make sense for them.

### Spell components

Unless the entry says otherwise, every Spell has verbal and somatic components: a creature that cannot speak cannot cast it (see `silenced`), and one that cannot move its hands and arms freely cannot either.

### Flavored conditions

A Save outcome may be a list of Effect Names, and a Spell's description may dress them in flavor. A flavored condition is the named conditions with different narration and no other rules: a laughing fit is `stunned` and `prone`.

### Conditional saves

A Save Spec may carry a `condition` field (`on_fail` or `on_fumble`) that gates whether the save is offered. The Abilities module reports conditional saves verbatim; **dispatch is the caller's job** — the Abilities module never inspects prior save results.

`fumble` outcome dispatch is also caller-side: when the save failed and its own Roll fumbled — a DoIS of −Default Fumble Threshold or less — the `fumble` outcome (if defined) replaces the plain `fail` outcome. The casting check plays no part in whether a save fumbled.

A save made later against a lasting Spell, with no new casting check against it, is an unopposed Check: Success at the Default Success Threshold, Fumble at −Default Fumble Threshold.

### Trigger lookup

Triggers are exposed via two paths:

- **On Catalog Abilities directly.** If a Spell or Talent has a `trigger` field, `GET_TRIGGER(name)` returns it. Procedural class/race features (sneak_attack, halfling_luck, etc.) live as Talents with a `trigger` field and typically omit `activation_time` / `range` / `target`.
- **Trigger is not evaluated here.** The Abilities module returns the Trigger Spec; the consuming module evaluates `condition` and applies `effect`. This keeps the Abilities module ignorant of action semantics, the same way it's ignorant of dice rolls.

A Catalog Ability may have a Trigger, a normal cast pipeline, both (an active Ability that also acts as a rider when the Creature performs the right action), or neither.

### Always-On Modifier read-through

Flat numeric bonuses while the Creature has the Ability are handled by Modifiers via the `modifiers:` field. `GET_ABILITY_MODIFIERS(ability_name)` returns the list across every Ability flavor (Catalog Ability, Always-On Modifier Ability, Stateful Ability that also grants passive modifiers). Actual application — summing across earned Abilities, posting to bonus calculations, evaluating Formulas in `add` against the Creature's level — is the Modifiers / Creatures path.

## Responsibilities

### Owned by the Abilities domain

- Loading and validating `spells.yaml`, `talents.yaml`, `stateful_abilities.yaml`, `modifier_abilities.yaml`, `roll_tables.yaml`, and `abilities_config.yaml`.
- Loading and validating **Roll Tables** (`roll_tables.yaml`): named die-tables an Ability rolls on. A Catalog Ability points at one, or at several in the order they are rolled, through its `roll_table:` field (a Talent like Kesser's Gambit → the *Kesser Reversal Table*; a Spell like Hearsay → *Town Spirits*, then *Spirit Interests*). Each table declares a `die` and its `entries`, keyed by face: a key is a face or an inclusive range of faces such as `2-3`, and together the keys cover `1..die` exactly once. A row carries a `name`, and may carry an `effect` or a `roll` list of tables to roll next; a row may be its `name` alone (the spirit a table lands on). The validator rejects a key that is neither a face nor a range, a face outside `1..die`, a face with no row or with more than one, a row with no `name`, a `roll` that is not a list of table names, and any Ability whose `roll_table` names a table that does not exist. A table named only in a row's `roll` need not exist yet. Exposed through `Abilities.roll_table(name)`, `Abilities.roll_table_row(table, face)` (the row a face lands on), `Abilities.roll_tables_for(ability)` (every table an Ability names, in order) and `Abilities.roll_table_for(ability)` (the one table an Ability fires on as a Reaction; none for a Spell, whose caster rolls its tables). The combat-side roll + resource spend lives in the Encounter domain (`../ui/encounter_roll_table_stub.md` for a Reaction's table; `../encounter/encounter_design.md` → *Roll Tables of a Spell* for the tables a Spell's caster rolls, `roll` chains included); Abilities only stores the table.
- Schema validation: rejecting unknown Types, Schools, Casting Skills, Item Forms, Properties, Save Attributes, Save Outcome Keys, Action Aliases, Real-Time Aliases, Range names, Area Shapes, Damage Type names, Trigger Event names, Bonus Type names, Polarity values; checking Variant parallel-list lengths; rejecting overrides of structural fields; rejecting universal-entry leaks; rejecting Abilities that declare both `tier` (as a list) and `aspects`; rejecting `school`/`items`/`item_only`/`polarity` on Talents.
- Validating Severity rules: every damage Effect has a determinable Severity; `threshold` rejected on non-physical Abilities.
- Resolving Variants: applying Overrides, constructing names, performing `{name}` and `{aspect}` substitution.
- Resolving Effect Hash with axis-indexed picks and cross-reference Formula evaluation.
- Classifying Effects (none / named / damage), parsing optional inline Severity from damage Effect strings.
- Building partial contexts and evaluating damage Formulas when `success` / `critical` / `attribute` are supplied.
- Resolving the Channel Block.
- Implicitly appending Universal Casting Skills and Universal Item Forms.
- Resolving `activation_time` to a structured action / real-time / turns result, `range` to feet, `target` to either `'self'` or a count.
- Resolving a Spell to its Equipment-facing consumption view (routed `effects` list + `polarity`), and reporting a Spell's `item_only` flag.
- Filtering and listing Catalog Abilities by Type and/or School.
- Returning Trigger Specs verbatim from `GET_TRIGGER`.
- Returning `modifiers:` lists verbatim from `GET_ABILITY_MODIFIERS`.
- Returning `{ name, description }` for Stateful Abilities.

### Explicitly *not* owned here

- **Rolling dice and resolving saves.** Dice Resolution and Combat.
- **Damage Type behavior.** Severity defaults, Mechanics, Runtime Bucketing live in damage_types (folded into Combat) and its consumers.
- **Computing implicit damage from attack rolls.** Combat.
- **Applying named effects.** Conditions.
- **Active-effect bookkeeping and channel tracking.** Conditions and Combat.
- **Consuming spell slots, charges, mana.** Creatures and Item modules.
- **Mapping Creatures to known Abilities.** Creatures.
- **Determining who is in an `area`.** Combat computes overlap.
- **Property mechanics.** The keyword list is validated here, but behavior of each property lives elsewhere.
- **Magic Toxicity application.** Conditions reads and applies.
- **Evaluating Trigger conditions or applying Trigger Effects.** The consuming module's job.
- **Aggregating `modifiers:` entries into Creature bonus totals.** Creatures (with type-stacking rules from Combat).
- **Bonus Type stacking semantics** (which Bonus Type stacks with itself, which doesn't). Combat owns this.
- **Stateful Ability behavior.** Conditions.

### Unassigned (no current owner)

- Validating that a passed `rank` is non-negative.
- Tracking which Properties exist purely for display vs. those with mechanical effects.
- Cross-domain validation that every name in named-Effect strings whose `mechanics` are non-empty corresponds to a Condition Mechanic the Conditions module actually understands.
- Cross-domain validation that the `condition` and `condition_name` strings inside damage_types Mechanics resolve to real concepts.
