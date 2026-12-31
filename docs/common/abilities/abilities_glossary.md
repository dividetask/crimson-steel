# Abilities — Glossary

Defines the vocabulary used by `abilities_design.md` and `abilities_tests.md`. The Abilities domain is a strict **reference**: it exposes data about Spells, Talents, and granted features for other modules to consume. It does not track active effects on Creatures — that lives in Conditions. *(configurable)* values come from `abilities_config.yaml`. Schemas, field names, and operation details are defined in `abilities_design.md`; this file restricts itself to vocabulary.

## Abilities

**Ability Type**: An Ability's broad category — Spell or Talent.

**Passive Ability**: An Ability that does not require activation.

**Active Ability**: An Ability that requires a creature to take an action to activate.

**Stateful Ability**: An Ability whose behavior includes per-Creature mutable state — a counter, timer, or pool.

## Variants

**Spell-Like Ability**: A Spell gained through a Feat, Race or Class rather than learned from the Creature's own spell list. It costs mana as the Spell normally does unless its source says otherwise.

**Ability Rank**: The Proficiency Ranks the Creature acts with in the Skill used by the specified Ability: its own, or the ranks an ability such as Jack of All Trades lets it act with when those are higher. (See Proficiencies)

**Ability Skill**: The skill used with and associated with an Ability. Some Abilities may allow a Creature to choose from multiple Skills when using the Ability.

**Spell School**: The magical discipline a Spell belongs to.

**Spell Subschool**: A narrower discipline inside a Spell School, written after it: resonance (illusion), convergence (calling).

**Variant Axis**: The dimension along which an Ability has multiple Variants.

**Variant**: One form of an Ability along its Variant Axis.

**Aspect**: A label on the Aspect axis (for example Fire or Acid).

## Activation Time

**Activation Time**: How long it takes to use an Ability.

**Action Alias**: A categorical activation time tied to the Combat action economy — Free, Bonus, Reaction, Main, or Full Turn.

**Real-Time Alias**: An activation time measured in wall-clock minutes — 1 minute, 10 minutes, 1 hour, 1 day. *(configurable)*

**Turn-Count Activation**: A multi-turn activation expressed directly as a turn count (e.g., a two-turn cast).

## Target

**Ability Target**: Who or what the Ability affects.

**Willing Target**: An Ability that only affects targets that consent.

**Personal Aura**: The magic that surrounds a creature, reaching about a foot past its body. It stops any spell not made to pass through it. Resisting a spell with it is a Charisma save.

**Attended Object**: An object a creature wears, holds or carries. The creature's Personal Aura covers it.

**Unattended Object**: An object no creature wears, holds or carries, unless a spell makes it count as attended (Tether).

## Range

**Ability Range**: The distance over which the Ability reaches its target.

**Ability Range Category**: A short description of an Ability's range that can be used to calculate the maximum distance a Creature can target with the specified Ability. *(configurable)*

**Reach**: Distance in feet a Creature can touch without moving.

## Area

**Area**: The area-of-effect of an Ability. Carries shape, size, and an Area Anchor.

**Bonus Damage**: All your bonuses on the casting roll: a Spell's default damage, with no mod and no successes. A splash deals it (abilities_design.md → *Elemental Ladder*), and it is the N of the Burning a Spell that deals no damage inflicts (Grease Fire).

**Aid the Outcome**: Your casting roll joins a creature's check. It is an assisting roll on a check the creature makes, and a hindering roll on an attack the creature defends against.

**Area Anchor**: Where an Area is centered.

**Light Level**: How lit a place is, on the scale Magical Darkness, Darkness, Dim, Normal, Bright, Magically Illuminated. A *step* is one place on that scale. Only an effect of Tier 3 or higher can create, lighten or darken Magical Darkness or Magical Illumination. *Magical Darkness:* complete and total darkness. Light is magically suppressed in the area. Every creature inside has full concealment against all creatures, including those with darkvision. *Darkness:* complete and total darkness. Every creature inside has full concealment against all creatures without darkvision. *Dim:* every creature inside has partial concealment against all creatures further than 10 feet away, unless they have darkvision. *Normal:* normal light. *Bright:* sunlight. Creatures with light sensitivity are dazzled. *Magically Illuminated:* completely illuminated through a magical effect. There are no shadows. Creatures with light sensitivity are blinded.

**Light Descriptor**: Marks an effect that works through light. Some bonuses count only against such effects.

**Energy Descriptor**: Acid, cold, electricity or fire: marks an effect that works through that energy. Heat counts as fire. Some bonuses count only against such effects.

**Darkness Descriptor**: Marks an effect that works through darkness.

**Language-Dependent**: The spell has no effect on a creature that does not share a language with the caster.

**Mind-Affecting**: The spell works on the mind, as every enchantment spell does. It has its full effect on an ethereal creature.

**Climb Speed**: You climb at this speed, and only need a climb check when the climb is especially hard.

**Low-Light Vision**: See twice as far as a human in dim light: creatures in it have partial concealment against you only when further than 20 feet away.

**Darkvision**: Can see in non-magical darkness as though there were bright light covering an area 5 feet per rank around them. This new sight is limited to black and white shapes and is unable to read flat text. Bright lights within the range of this spell can blind anyone using this spell.

**Ethereal**: You are in an adjacent dimension to the material plane, where physics are slightly different. You see the material plane faintly, pass through solid non-magical matter, and are a spirit while in this place, subject to their limitations. You are unaffected by non-magical attacks, and magical weapons and damaging spells do half damage. Force damage and effects, and mind-affecting spells, take full effect. Other spells, such as Web and Grease, do nothing to you. You can affect the material plane only with force. Two ethereal creatures affect each other normally. As a spirit you are stopped by a ward of your Tier or higher; walls whose ward has no charge are ordinary matter to you. If you return inside something solid, you appear in the nearest open space.

**Destroyed Soul**: A creature whose soul is destroyed cannot rise as undead or be brought back to life. Destroying a soul is a profoundly evil act.

**Suffocation**: A creature that cannot breathe makes an Endurance check each round or gains a stage of fatigue. Once it is unconscious it takes major damage every round (conditions_design.md → *Suffocation*).

## Channeling

(Channeled Ability and Channeling: see common glossary.)

## Saves

**Save Attribute**: One of the six attributes, or "no save" when an Ability does not allow one.

**Save Effect**: An Effect associated with a Save outcome.

## Spellcasting without an Ability

**Ritual**: The act of drawing out a ritual circle that will allow a creature to cast a single Spell. The Ritual is consumed and destroyed after the Spell is cast.

**Item Form**: A physical form a Spell may be packaged in. *(configurable)*

## Effects

**Effect**: A single effect produced by an Ability.

**Effect Duration**: How long an Ability's effect persists.

**Unconditional Effect**: An Effect that applies regardless of the results of a save or attack roll.

**Polarity**: Whether a Spell is `positive` (beneficial) or `forced` (harmful or involuntary). It signs the Spell's restorative and damaging Effects.

(Damage Type: see [encounter_glossary.md](../encounter/encounter_glossary.md).)

## Roll Tables

**Roll Table**: A named table of results an Ability rolls a die on. A row may send on to further tables.

**Roll Table Draw**: One roll of each Roll Table a Spell names, and of the tables their rows send to. A Spell makes one per Success of its casting check.

**Roll Table Draw Name**: What one Roll Table Draw is called when the players are told how many were made — a spirit, for *Town Spirits*. *(configurable)*

## Triggers

**Trigger**: A circumstance that allows an Ability to take Effect.

**Trigger Condition**: The action or occurrence that the Trigger fires during.

## Modifiers

**Modifier**: A named numeric adjustment to some target value on a Creature — attack, save, speed, damage reduction, a skill, etc.

**Bonus Type Name**: The category a Modifier belongs to.

**Bonus Types List**: The canonical set of valid Bonus Type Names.

**Modifier Direction**: The sign-flavor a Modifier appears as — Bonus, Penalty, or Starting.

**Modifier Entry**: The structured form a Modifier appears in on an Ability.
