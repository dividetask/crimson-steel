# Spells — Conventions

How Spells are written. Companion to `abilities_design.md`, which defines the
schema, and `abilities_config.yaml`, which holds tunable rule values. Conventions
live here because nothing computes against them.

## Entry format

Each Spell is a stat block. Fields that repeat are pulled out of the description
so the description only says what the Spell does.

Descriptions describe the Spell, not the rules it uses. General mechanics live in
their own domains and are not restated per Spell. If a Spell is silent on
something — how to escape it, how it is removed, how many dice a block costs —
the general rules cover it. Keep descriptions to a short paragraph.

Name the Skill's use with the Skill where the Skill alone would leave a player
guessing: *a Larceny (sleight of hand) check*, not *a Larceny check*. A bonus
says what it applies to (*+1 Circumstance bonus to Larceny (sleight of hand)
checks with the item*), never *checks involving the item*, which reads as
attacks too.

Not every Spell needs a range, a target, or a rank reference. Don't reach for
`rank` just to have it there.

Write *target creature* or *target creatures*, never *one creature within
range*: a target is always within range. Keep *within range* only where it is a
condition, such as a reaction's trigger or *while within range*.

Don't fix a number of targets (*up to 2 creatures*). Use an area, usually a
radius, or *rank* targets.

## Power

Tier 0 Spells are cantrips. Pathfinder 1e cantrips are the yardstick: around two
points of damage, a +1 buff, one temporary hit point, trivial utility, or one
action denied to a weak creature.

A Tier 0 Spell measured in turns lasts `1 turn`; its Tier 1 version lasts
`rank turns`. A utility cantrip that would be useless in one turn may last
longer.

A version inflicts one Condition, not two at once. A worse result on a fumble
or a lighter one on a success is fine.

Rank must never scale a cost. A higher-ranked caster should not wait longer or
pay more.

Prefer effects that scale with dice spent or successes rolled. Fixed ladders are
better where the progression should be legible — healing amounts are the clear
case, where the amount healed is fixed per Tier and the bleed reduction scales.

**Cantrip dice ratio.** A Tier 0 Spell that converts the caster's spent dice into
dice on another Roll does so at one in three. Higher Tiers may improve the ratio.
A caster may spend between six and ten dice on an action depending on skill, so a
third yields two or three — meaningful at every level of skill, and self-limiting
because the dice come out of the caster's own turn.

Every Spell must be unique. Two Spells that solve the same problem the same way
mean one of them is wrong.

## Schools

The schools are those of `abilities_config.yaml` → `Spell Schools`: pneumancy,
resonance, enchantment, augury, convergence and transmutation, with universal for
what every school may cast. A subschool (`Spell Subschools`: illusion, calling)
is written after its school, `resonance (illusion)`.

Flesh is Transmutation, soul is Pneumancy. Permanent damage is soul damage and
only Pneumancy treats it. Undead cannot heal permanent damage.

Resonance illusions exist in the world; Enchantment illusions exist in a mind. An
illusion that targets a specific number of creatures with a save is Enchantment.

Transmutation is physical transformation, not conferred effects. A Spell that
grants a magical property to a weapon is Resonance.

Augury is fate reading, detection, foresight, and communing.

Convergence summoning and Pneumancy spirit binding are the same act pointed at
different vessels. What separates them is the vessel and its danger — a summoned
beast is dangerous, an animated clock is not.

A bonus from taking on a creature's shape or feature is always Racial, so a
creature that already has the feature gains nothing. A bonus from a change of
mood or body chemistry is always Morale.

## Casting skills

A Spell any Cleric may pick lists `invocation` among its skills. A Spell only
Clerics of certain domains may pick lists those domains in `domains:` instead;
it needs one of them, whatever its skills. Clerics cast every Cleric Spell with
Invocation.

Evocation is never listed on a Spell. Which Spells an innate caster can reach is
determined by their class, not by the Spell.

## Naming

A Spell with versions at other Tiers is one entry, a series, and each Tier's
version is named in one of two ways, never in the key:

- `name:` lists a whole name for each Tier (Fire Dart, Fire Bolt, Fire Burst,
  Fireball, Firestorm, Inferno);
- `prefix:` or `suffix:` lists one word for each Tier, added to the key, with
  `null` where a Tier's version takes none (Faint, Lesser, Steady, Grand, Dire,
  Legendary).

A Spell with no other Tier needs neither. The words belong to the series: none
is fixed to a Tier, and a series picks words that suit it. Tier 0 words in use
are Faint, Trivial, Petty and Fleeting; Tier 1, Lesser, Minor and Temporary.

A duration counted in the caster's ranks is written `rank turns`, `rank
minutes`, `rank hours` or `rank days`.

## Dice effects

A Spell that helps or hinders a Roll has more levers than a bonus.

**Bonus / Penalty** — shifts the Target Number. Must be typed, and the same Type
never stacks with itself. Overflow past the TN limits converts to Starting Value.
All bonus / penalty types are already defined and only those types should ever
be used: those of `abilities_config.yaml` → `Bonus Types List`. They are
Competency's three (Prowess, Training, Focus), Circumstance, Morale, Guidance,
Inherent, Ascendancy and Racial. A Spell that makes a creature better at a whole
Skill gives Training; at part of one (a Use, a weapon group), Focus. No Spell
grants Prowess. Ascendancy cannot be granted by effects, only reduced.

Luck and Providence are the two exceptions. They do not shift the Target Number.
A Luck bonus or penalty grants or forces rerolls, and Providence grants nudges.

**Starting Value** — free Successes or failures before the dice are thrown.

**Dice** — extra or fewer dice in the pool. Ten is the normal maximum; a Spell
that breaks it says so.

**Reroll** — from Luck. Each point of good Luck rerolls your lowest die that is
not a success; each point of bad Luck rerolls your highest success. Minor Luck
rerolls every flop, major Luck every die that is not a success. Never write
*advantage* or *disadvantage*: name the Luck bonus or penalty
([dice_resolution_design.md](../common/dice_resolution/dice_resolution_design.md) → Rerolls and nudges).

**Nudge** — from Providence. A minor nudge shifts one die after it lands; a
major nudge shifts every die.

These never stack — only the highest applies, whatever its source. They fire
after the dice land, which suits a Spell cast as a reaction. Major Luck and
major nudges are strong and belong above Tier 0. No Tier 0 Spell grants a nudge; nudges read as
interference by a spirit rather than as something a caster produces.

## Spirits

Spirits wander and have kinds — elemental, animal, humanoid. Town spirits are
described by what they were in life.

They attend on their own schedule, which is why the Spells that call them have
random casting times. Unless otherwise stated in a spell / ability description,
Spirits are never waiting for a caster's command or compelled to talk about
anything they do not wish to discuss. They may answer questions, or may simply
talk only about what is on their mind. Their knowledge is limited, as is their
understanding about the physical world. Spirits are not always honest.

Summoned creatures are condensed ambient magic that requires a spirit to animate
it. They dissolve into residue rather than leaving a corpse. Summoning never
requires concentration.

## Restricted

Restricted magic must be genuinely evil — bone sigils, soul theft, enslavement,
permanent mutilation — not merely mundane control. They will include mundane
spells that are shared with another school, but their primary focus is on the
spells not accepted in civilized society.
