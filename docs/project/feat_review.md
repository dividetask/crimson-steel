# Feat Review

Every Feat each Race and each Skill offers, with its details, for review.
Built from [feats.yaml](../common/feats/feats.yaml) and
[feat_lists.yaml](../common/feats/feat_lists.yaml) as of v0.259 a. Rules:
[feats_design.md](../common/feats/feats_design.md).

## Who gets which Feats

### Races

A Race's Slot is taken at character creation.

| Race | Slots | Feats offered |
|---|---|---|
| Human | 1 (*Human Bonus Feats*) | Armor Training, and every Generic Feat — all the Racial Feats below, other races' included: Quarter Blood, Magical Training, Skilled, Prodigy, Dwarven Magic, Superior Low Light, Rock Runner, Fey Magic, Arcane Training, Envoy, Drow Heritage, Fleet of Foot. (Elven Study is listed too, but needs a High Elf; Superior Low Light needs Low Light Vision, which a Human lacks.) |
| Dwarf (Hill, Mountain) | 1 (*Dwarven Feats*) | Dwarven Magic, Armor Training, Superior Low Light, Rock Runner |
| Elf (High, Wood, Eladrin) | 1 (*Elven Feats*) | Fey Magic, Arcane Training, Envoy, Drow Heritage, Fleet of Foot, Elven Study (High Elf only) |
| Gnome (Forest, Rock) | 1 (*Gnomish Feats*) | none yet: the list is empty |
| Halfling | 1 (*Halfling Feats*) | none yet: the list is empty |
| Every other Race | none | — |

### Skills

A Skill gives one Slot per 5 ranks.

| Skill | Feats offered | Bound to |
|---|---|---|
| Martial | Martial Feats (General, Active Attack, Passive Attack, Active Defense, Passive Defense) | weapon and combat use |
| Arcana, Restricted Magic, Evocation, Invocation, Druidic | Magical Feats (Magical, Metamagic) and Ritual Magic Feats | Spells cast with that Skill |
| Each Perform skill (Sing, Dance, …) | Magical Feats and Ritual Magic Feats | Spells cast with that Perform |
| Healing | Ritual Magic Feats only | Rituals cast with Healing |
| Every other Skill | none yet | — |

No Ritual Magic Feat is written yet, so Healing's Slots offer nothing and the
Magical Skills offer only the Magical Feats.

### Classes

| Class | Level | Slot | Feats offered |
|---|---|---|---|
| Barbarian | 2 | Combat Feat | Martial Feats |
| Bard | 2 | Performance Feat | Familiar, Social Spell, Spell Focus (Enchantment), Spell Focus (Illusion); works with every Perform |
| Cleric | 2 | Casting Feat | Magical Feats, bound to Invocation |

## Worth a look

- **Humans can take every other race's Feats** (any Generic Feat), including
  Drow Heritage, Fleet of Foot and Fey Magic. Intended?
- **Gnome and Halfling** have a Slot with nothing in it.
- **Dwarven Magic** says "earth descriptor", but Spells have no descriptors to
  pick by: any Tier 1 spell is offered.
- **Envoy** grants Comprehend Languages, which is not in the spell catalog.
- **Elven Study** says "Detect Magic"; the pick is Detect Overt Magic, the
  Tier 0 version.
- **Fey Magic** and **Arcane Training** say "druid list" and "wizard list";
  they offer the Tier 0 Spells cast with Druidic and with Arcana.
- **Uncanny Concentration** "can only be taken once" — every Feat not marked
  repeatable already is.
- **Weapon Focus, Weapon Specialization, Weapon Training** are pending (no
  weapon groups yet): no Slot offers them.
- **Magical Feats are the same list for every casting Skill**; Invocation and
  Evocation are still to get Feats of their own (author, 2026-12-10).
- **Most Skills earn no Feats** until the first ones are tested.

## The Feats

Unless marked, a Feat is taken once, needs nothing, and asks no choice. An
Attribute prerequisite of 14+ is the default.

## Martial Feats

### General

#### Agile

**Prerequisites:** Dexterity 14+ · **Repeatable**

Increase your Combat Pool by 2.

#### Armor Training

**Repeatable**

Increase your armor proficiency by one step. If you do not have any armor proficiency this grants you light armor training. If you have light armor proficiency you gain medium, and if you already have medium this grants you heavy armor proficiency.

#### Dodge

You gain proficiency in dodging attacks. You may use your martial skill ranks to avoid attacks, but this does not change their modifiers like blocking or parrying does.

#### Extended Health

Temporary hit points you gain last twice as long.

#### Improved Initiative

**Prerequisites:** Wisdom 14+ · **Repeatable**

You gain a +1 minor Providence bonus to initiative: after rolling you may increase the result of one of your dice by 1. This cannot increase a die above 10. Each additional time you take this feat the die's result increases by an additional point, but all benefits from this feat must be used on the same die. This benefit stacks with spells such as Anticipate Peril.

#### Saturation Resistance

**Prerequisites:** Charisma 14+ · **Repeatable**

Magic toxicity inflicted upon you is reduced by 1. This cannot reduce it below its minimum.

#### Toughness

**Prerequisites:** Constitution 14+ · **Repeatable**

Increase your damage resilience by 1.

#### Weapon Focus *(pending)*

**Choice:** weapon group · **Repeatable**

Choose one weapon group and gain a +1 Competency bonus to damage on all attacks made with weapons in that group. You must choose a different weapon group each time you take this feat.

#### Weapon Specialization *(pending)*

**Prerequisites:** Weapon Focus (same choice) · **Choice:** weapon group · **Repeatable**

The +1 Competency bonus granted to damage by Weapon Focus now applies to weapon attacks as well. This bonus only applies to a single weapon group that you have taken Weapon Focus for. Each time you take this feat it applies to a single weapon group.

#### Weapon Training *(pending)*

**Choice:** weapon group or weapon · **Repeatable**

Gain proficiency with all martial weapons from a specific weapon group or weapons from a specific race. If you already have proficiency with all martial weapons, or have taken this feat before, then gain proficiency with a single exotic weapon.

### Active Attack

#### Charged Strike

As a free action you can spend a point of mana as part of your attack to infuse your attack with additional energy. If the attack hits, it ignores 3 points of the target's magical damage reduction (including from being a higher tier).

#### Grab

After hitting a creature with a natural attack you can attempt a grapple check without provoking an attack of opportunity.

#### Feint

You can make a feint check as part of your attack by spending dice as though it were an attack, but using your Deception skill instead of your skill with your weapon. They gain a free Sense Motive or Wisdom check to resist. If you succeed then they will be flatfooted against your next attack. Feinting with ranged attacks is possible by pretending to aim at a different target, but targets may gain bonuses on their Sense Motive if your intentions become too obvious, such as repeatedly feinting towards the same target or feinting against poor choices of targets.

#### Focused Shot

**Prerequisites:** Wisdom 14+

You can spend dice to add damage to your next ranged weapon attack. Each die spent adds 1 damage, up to a maximum of your quarter Wisdom modifier. Dice must be spent before making the attack roll.

#### Follow Up Strike

Once per turn, after an opponent takes a 5 foot step away from you, you can take a 5 foot step towards them.

#### Riposte

Whenever you parry an attack you can interrupt their attack with a riposte. You must spend dice on this attack as normal, but the maximum dice allowed for this roll is the number of successes rolled on the defense plus the failures rolled by the attacker. They are flatfooted against this attack even if they have an ability like uncanny dodge.

#### Knock Back

You can make a melee attack that attempts to shove your target back 5 feet. This melee attack can be made with a shield or natural attack but the base damage is reduced to quarter Strength minus 4. The target gains a Strength save to resist the movement.

#### Mage Slayer

You can take attacks of opportunity against adjacent creatures casting spells even if they are casting defensively. You can spend mana to regain dice for this attack at a 1 to 1 ratio.

#### Power Attack

**Prerequisites:** Strength 14+

When making a melee attack you can choose to increase the damage dealt by reducing the number of dice you roll. Each die that you opt not to roll adds 2 damage. The dice you do not roll are still spent from your Combat Pool.

#### Ranged Mobility

After each ranged attack you can take an additional 5 foot step even if you have already. This movement provokes attacks of opportunity. Each 5 foot step costs 1 die plus an additional die for each square of movement you have made this turn.

#### Sunder

**Prerequisites:** Strength 14+

You can attempt to sunder a creature's armor even if that armor is natural, such as a shell or tough hide. Make an attack as normal but treat their armor as though it were four times as effective. Every four points of damage you do deals 1 point of durability damage to their armor, reducing it by 1. Durability damage to natural armor is healed by 1 for every point of moderate healing the creature receives.

#### Trip

After hitting an enemy with an attack you can attempt to knock them prone. To do so, you must spend dice on an opposed Athletics check. Any dice they spend defending this is free for them, but they cannot spend more dice than they spent dodging the attack, and if they were flatfooted against the triggering attack then the flatfooted bonus applies for this Athletics check.

#### Vicious Stomp

When a creature adjacent to you falls prone it provokes an attack of opportunity.

### Passive Attack

#### Blind Fight

**Prerequisites:** Wisdom 14+

While you are blind, creatures have only partial concealment against your attacks instead of full concealment: each Ace of your attack roll is rerolled, not each Success.

#### Cleave

**Prerequisites:** Strength 14+

After downing an opponent with a slashing or bludgeoning melee attack you can reuse half of the dice to make an additional attack against another target within reach. You cannot add dice to this attack.

#### Duel Wielding

When alternating attacks with two weapons, you only need to pay the speed cost of the slower weapon. If the speed cost of one weapon is zero then gain a +1 Competency bonus to damage instead.

#### Longshot

The range of your bows and crossbows is increased by half its base range.

#### Multiattack

When alternating attacks with natural weapons you gain a +1 Competency bonus to damage. While alternating attacks against the same creature the bonus increases by 1 after every consecutive hit, up to a maximum of +5. This bonus resets to 1 at the end of the round, and whenever an attack misses.

#### Precise Throw

**Repeatable**

The range of thrown weapons is increased by 20 feet. Each additional time you take this feat the range is only increased by 5 feet.

#### Rapid Shot

You can draw ammunition as a free action.

#### Reach Mastery

Whenever you hit a creature with an attack of opportunity provoked by entering inside your reach, you have a chance to halt their movement. If your attack succeeded by 4 or more successes then they are prevented from moving inside your reach. If they have another main action remaining then they can attempt to move closer again but will provoke another attack of opportunity.

#### Trap Weapon

When parrying an attack you will sometimes trap their weapon, slowing down their next attack. This triggers whenever you beat their attack by 2, and increases the cost of using that weapon again by the number of successes you rolled. Whichever weapon you used to parry the attack is also trapped, and cannot be used to attack or parry unless you spend a free action releasing their weapon.

### Active Defense

#### Close Quarters Archery

Despite the name this feat affects all ranged weapons. You do not provoke attacks of opportunity when making ranged weapon attacks.

#### Defensive Fighting

You can choose to spend a main action entering a defensive stance granting you a +2 Circumstance bonus to any reaction you take dodging, parrying, or blocking attacks. This bonus lasts until the start of your next turn and, as a Circumstance bonus, it will stack with any Competency bonuses you gain from other feats or abilities. This bonus is increased to +3 if you use a full round action to enter this defensive stance.

#### Parry Allies

You can use your reaction to parry attacks made against your allies, but you take a -1 Circumstance penalty when doing so.

#### Shield Ally

You can spend two dice to jump in the way of an attack against an adjacent ally. This can be any type of attack including an area of effect. This does not count as a reaction, so you may attempt to block the attack as normal, but not parry or dodge it. If the attack hits then you take 2 more damage. Area of effect attacks will still hit your ally but do two points less damage to them.

### Passive Defense

#### Deflect Arrow

**Prerequisites:** Dodge

You can deflect arrows or bolts with your hands as long as you have at least one hand free. You can use your reaction to make an unarmed attack roll to deflect an arrow or bolt aimed at you and gain a +1 Competency bonus when doing so. Any successes, or failures, reduces the successes of the ranged attack as normal. If you beat their attack roll by 4 then you can catch the arrow.

#### Shield Focus

Shields under your control gain a +1 Competency bonus and grant a +1 Circumstance bonus to damage resilience against attack damage they failed to block.

## Magical Feats

### Magical

#### Familiar

**Repeatable**

You gain a familiar. This can be almost any natural creature no larger than small. The creature becomes a magical beast with an Intelligence score of half your primary casting stat, and the same Tier as you (minimum 1). You can never have more than one familiar, but taking this feat multiple times grants a spell-like ability to your familiar from the appropriate spell list. These spell-like abilities are always cantrips, use your mana, and cost twice the typical mana cost.

#### Spell Focus

**Choice:** school · **Repeatable**

You gain a +1 Competency bonus when casting spells of the chosen school.

#### Spirit Trapper

**Applies to:** school convergence, subschool calling

*You have learned to trap a spirit and keep it ready. A trapped spirit can inhabit a summoned creature, so the summoning is answered at once instead of waiting for a wild spirit to appear.*

Capturing a spirit takes 1d10 days. You can search for one while travelling, and no skill check is needed. The DM randomly determines what type of spirit you capture and keeps that secret. You can only trap Tier 0 spirits, and a trapped spirit is hostile towards you. Spirits can occasionally escape, and then you must trap a new one. The spirit limits the mental attributes of a creature it inhabits to 1 or 2. When you cast a Convergence (Calling) spell that has a variable casting time, it takes a full turn instead. Spells that call spirits for information, such as Hearsay, are not affected. The summoned creature prefers to attack you over other creatures when both are the same distance from it.

#### Bridled Spirit

**Prerequisites:** Spirit Trapper · **Modifies:** Spirit Trapper · **Applies to:** school convergence, subschool calling

*You have found ways to influence the spirits you cage.*

You can trap spirits up to one Tier below your own. As a free action after casting a calling spell you may make a single Charisma check opposed by the spirit. On a success the summoned creature obeys for the spell's duration. On a failure it stays hostile. Everything else about Spirit Trapper remains the same.

#### Hidden Spell

You can hide the aura of a spell as though the spell had the hidden descriptor. This allows a free skill check opposed by the observer's Perception check to notice the magical aura.

#### Intuitive Caster

**Choice:** spell (Tier up to half Competency; cast with the Slot's Skill)

You gain a single spell-like ability from the skill's spell list. You may only choose spells whose Tier is less than or equal to half your Competency bonus.

#### Practiced Caster

You can remove a single failure whenever you make a skill check.

#### Spell Bluff

You can attempt to disguise your spell casting as though you were casting a different spell. You can disguise the spell as any spell you can cast, even if you can only cast it as a ritual.

#### Spell Perfection

**Choice:** spell

Choose a single spell when taking this feat. Whenever you cast that spell you can apply any Metamagic Feat you possess without requiring a concentration action. If the Metamagic Feat increases the casting cost, that additional cost is reduced by your Competency bonus (minimum 0).

#### Spell Specialization

**Prerequisites:** Spell Focus · **Choice:** spell (a school you have Spell Focus for)

When taking this feat you must choose a single spell from a school that you have Spell Focus for. Whenever you cast that spell you can choose one of the following benefits: halve the mana cost, decrease the casting time as though applying Quicken Spell, or temporarily increase your Competency bonus to +2.

#### Uncanny Concentration

You gain a +2 Competency bonus to Concentration Checks. This feat can only be taken once.

### Metamagic

#### Delayed Spell

The spell does not take effect for up to rank minutes (see Ability Rank). The caster can choose a specific number of rounds for it to activate or take a main action to activate it later. The target must be within range when the spell is cast as well as when it takes effect. All decisions must be made when casting the spell. All spell effects will originate from where the spell was cast and not the caster's current location.

#### Enlarge Spell

The area of effect of the spell is doubled but the mana cost is doubled.

#### Elemental Spell

You can change a spell's damage from one elemental type to another. The elemental damage types are acid, cold, electricity, or fire.

#### Extend Spell

The duration of the spell is doubled but the mana cost is increased by the spell's Tier.

#### Selective Spell

**Minimum Competency:** +2

You can exclude a number of targets from the area of effect equal to your Competency bonus minus 1.

#### Social Spell

You can hide the aura of a spell, and disguise the verbal and somatic components of the spell as conversational hand gestures.

#### Silent Spell

You can cast spells without using verbal components.

#### Still Spell

You can cast spells without using somatic components.

#### Quicken Spell

Quickened spells do not require a concentration action, but do cost twice the normal mana cost. Full round actions (two main actions) become main actions, main actions become bonus actions, and bonus actions become free actions. Additional metamagic feats do not require the concentration action and instead increase the mana cost by 1 per additional metamagic feat.

## Racial Feats

### Human

#### Quarter Blood

**Choice:** racial trait

You share ancestry with another common race. Choose any other racial trait and gain it.

#### Magical Training

**Choice:** spell (Tier 0)

Choose any Tier 0 spell and learn it as a spell-like ability.

#### Skilled

**Choice:** skill

Gain one additional skill.

#### Prodigy

**Choice:** 2 attributes

Choose any two attributes and increase each by an additional 1 point.

### Dwarf

#### Dwarven Magic

**Choice:** spell (Tier 1)

Learn any Tier 1 spell with the earth descriptor as a spell-like ability.

#### Superior Low Light

The benefits of your low light vision are doubled.

#### Rock Runner

You ignore difficult terrain from rocks, and gain a +1 Racial bonus to checks involving rock hazards.

### Elf

#### Fey Magic

**Choice:** spell (Tier 0; cast with Druidic)

Learn any Tier 0 spell from the druid list as a spell-like ability.

#### Arcane Training

**Choice:** spell (Tier 0; cast with Arcana)

Learn any Tier 0 spell from the wizard list as a spell-like ability.

#### Envoy

You learn Comprehend Languages as a spell-like ability.

#### Drow Heritage

**Grants:** low light vision

You gain low light vision.

#### Elven Study

**Prerequisites:** Race: High Elf · **Choice:** spell (one of Fire Dart, Light, Message, Mage Hand, Detect Overt Magic)

Choose one Tier 0 spell from Fire Dart, Light, Message, Mage Hand or Detect Magic. You know it without spending Arcane Study points.

#### Fleet of Foot

Your movement speed is 35 feet.

