# Feat Review

Every Feat each Race and each Skill offers, with its details, for review.
Built from [feats.yaml](../common/feats/feats.yaml) and
[feat_lists.yaml](../common/feats/feat_lists.yaml) as of v0.274 a. Rules:
[feats_design.md](../common/feats/feats_design.md).

## Who gets which Feats

### Races

A Race's Slot is taken at character creation.

| Race | Slots | Feats offered |
|---|---|---|
| Human | 1 (*Human Bonus Feats*) | Armor Proficiency, and every Generic Feat — all the Racial Feats below, other races' included: Quarter Blood, Magical Training, Skilled, Prodigy, Dwarven Magic, Rock Runner, Fey Magic, Arcane Training, Envoy, Drow Heritage, Fleet of Foot. (Superior Low Light and Elven Study are listed too, but need low light vision and a High Elf.) |
| Dwarf (Hill, Mountain) | 1 (*Dwarven Feats*) | Dwarven Magic, Armor Proficiency, Superior Low Light, Rock Runner |
| Elf (High, Wood, Eladrin) | 1 (*Elven Feats*) | Fey Magic, Arcane Training, Envoy, Drow Heritage, Fleet of Foot, Elven Study (High Elf only) |
| Gnome (Forest, Rock) | 1 (*Gnomish Feats*) | none yet: the list is empty |
| Halfling | 1 (*Halfling Feats*) | none yet: the list is empty |
| Every other Race | none | — |

### Skills

A Skill gives one Slot per 5 ranks.

| Skill | Feats offered | Bound to |
|---|---|---|
| Martial | Martial Feats (Agile, Armor Proficiency, Toughness, Weapon Specialization, Weapon Proficiency); Skill Feats but Skill Specialization | weapon and combat use |
| Athletics | Trip, Knock Back, Grab, Swift Climber | Athletics |
| Acrobatics | Sure-Footed | Acrobatics |
| Appraisal | Arcane Touch | Appraisal |
| Each Craft | Thrifty | that Craft |
| Disguise | Quick Change, Mimic | Disguise |
| Arcana, Restricted Magic, Evocation, Invocation, Druidic | Magical Feats (Magical, Metamagic) and Ritual Magic Feats | Spells cast with that Skill |
| Each Perform skill (Sing, Dance, …) | Magical Feats and Ritual Magic Feats | Spells cast with that Perform |
| Healing | Ritual Magic Feats | Rituals cast with Healing |
| Every Skill | Skill Feats: Skill Specialization, Methodical, Multidisciplinary | that Skill |

The Ritual Magic Feats are Spend Thrift and Memorized Rituals. Combat Feats (Dodge and every Feat under *Martial Feats* below but the six above) come only from a Class's Combat Feat. Saturation Resistance is on no list yet.

### Classes

| Class | Level | Slot | Feats offered |
|---|---|---|---|
| Barbarian | 2 | Combat Feat | Combat Feats and Martial Feats |
| Bard | 2 | Performance Feat | Familiar, Social Spell, School Specialization (Enchantment), School Specialization (Illusion); works with every Perform |
| Cleric | 2 | Casting Feat | Magical Feats, bound to Invocation |

## Decisions (2026-12-16)

- **Humans may take every other race's Feats** (any Generic Feat): yes.
- **Superior Low Light** needs low light vision, from the Race or from Drow
  Heritage, so a Human cannot take it.
- **Dwarven Magic:** Tier 1 spells with the earth descriptor. Spells carry no
  descriptors yet, so the pick offers every Tier 1 spell.
- **Envoy** grants Emergency Languages, Tier 1 of the Languages spell
  ([spells.yaml](../common/abilities/spells.yaml)).
- **Elven Study** names Detect Overt Magic.
- **Uncanny Concentration** lost "can only be taken once".
- **Weapon Focus, Weapon Specialization, Weapon Training** are in play
  (2026-12-17). Weapon Focus and Fortune's Favor removed; Armor Training and
  Weapon Training renamed Armor and Weapon Proficiency; Weapon Specialization
  stacks to Tier on every check with the group (2026-12-19).
- **Feat text rewritten** (2026-12-16): Dodge, Improved Initiative, Saturation
  Resistance, Toughness, Grab, Feint, Riposte, Trip, Blind Fight, Familiar,
  Spirit Trapper, Bridled Spirit, Fey Magic, Arcane Training.
- **Dodge** gives proficiency (no −2 Circumstance penalty to dodge); the
  penalty is not built yet ([open_items.md](open_items.md)).
- Still open: **Gnome and Halfling** have a Slot with nothing in it.
- **Dwarves, Elves and Gnomes** have low light vision
  ([creatures_race.yaml](../common/creatures/creatures_race.yaml)).

## The Feats

Unless marked, a Feat is taken once, needs nothing, and asks no choice. An
Attribute prerequisite of 14+ is the default.

## Martial Feats

### General

#### Agile

**Prerequisites:** Dexterity 14+ · **Repeatable**

Increase your Combat Pool by 2.

#### Armor Proficiency

**Repeatable**

Increase your armor proficiency by one step. If you do not have any armor proficiency this grants you light armor proficiency. If you have light armor proficiency you gain medium, and if you already have medium this grants you heavy armor proficiency.

#### Dodge

You gain proficiency with dodging attacks, no longer suffering the -2 Circumstance penalty when doing so. This does not change their modifiers like blocking or parrying does.

#### Extended Health

Temporary hit points you gain last twice as long.

#### Improved Initiative

**Prerequisites:** Wisdom 14+ · **Repeatable**

You gain a +1 minor Providence bonus to all initiative checks. You may take this feat multiple times, each time improving your Providence bonus by another point. This benefit stacks with spells such as Anticipate Peril.

#### Saturation Resistance

**Prerequisites:** Charisma 14+ · **Repeatable**

Magic toxicity inflicted upon you is reduced by 1, down to the spell's or effect's minimum.

#### Toughness

**Prerequisites:** Constitution 14+ · **Repeatable**

Increase your racial damage resilience by 1.

#### Weapon Specialization

**Choice:** weapon group · **Repeatable** (to Tier per group)

Choose a weapon group and gain a +1 Competency (Focus) bonus on all checks made with those weapons. Taking this feat again for the same group increases the bonus by 1, up to a maximum of your Tier.

#### Weapon Proficiency

**Choice:** weapon group or weapon · **Repeatable**

Gain proficiency with all martial weapons from a specific weapon group or weapons from a specific race. If you already have proficiency with all martial weapons, or have taken this feat before, then gain proficiency with a single exotic weapon.

### Active Attack

#### Charged Strike

As a free action you can spend a point of mana as part of your attack to infuse your attack with additional energy. If the attack hits, it ignores 3 points of the target's magical damage reduction (including from being a higher tier).

#### Grab

After hitting a creature with a natural attack you can reuse the same dice to make a free grapple check against that creature without provoking an attack of opportunity.

#### Feint

You may make an attack roll with your weapon using your Deception skill rather than your martial skill for the check. They gain a free Sense Motive check against this check. If you succeed they are flatfooted against your next attack. This can be made as part of a full round attack. Feinting with ranged attacks is possible by pretending to aim at a different target, but targets may gain bonuses on their Sense Motive if your intentions become too obvious, such as repeatedly feinting towards the same target or feinting against poor choices of targets.

#### Focused Shot

**Prerequisites:** Wisdom 14+

You can spend dice to add damage to your next ranged weapon attack. Each die spent adds 1 damage, up to a maximum of your quarter Wisdom modifier. Dice must be spent before making the attack roll.

#### Follow Up Strike

Once per turn, after an opponent takes a 5 foot step away from you, you can take a 5 foot step towards them.

#### Riposte

Whenever you parry an attack you can interrupt their attack with a riposte. In order to use this ability you must have at least 2 net successes on your parry check. You must spend dice as normal on your riposte but the target is unable to defend against it. Other creatures still get their reactions to the attack.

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

After hitting an enemy with an attack you can attempt to knock them prone. To do so, you must spend dice on an Athletics check. They gain a free Athletics check to oppose you using the same number of dice they used to defend the attack, if any.

#### Vicious Stomp

When a creature adjacent to you falls prone it provokes an attack of opportunity.

### Passive Attack

#### Blind Fight

**Prerequisites:** Wisdom 14+

While you are blind, creatures have only partial concealment against your attacks instead of full concealment.

#### Cleave

**Prerequisites:** Strength 14+

After downing an opponent with a slashing or bludgeoning melee attack you can reuse half of the dice to make an additional attack against another target within reach. You cannot add dice to this attack.

#### Duel Wielding

When alternating attacks with two weapons, you only need to pay the speed cost of the slower weapon. If the speed cost of one weapon is zero then gain a +1 Competency (Focus) bonus to damage instead.

#### Longshot

The range of your bows and crossbows is increased by half its base range.

#### Multiattack

When alternating attacks with natural weapons you gain a +1 Competency (Focus) bonus to damage. While alternating attacks against the same creature the bonus increases by 1 after every consecutive hit, up to a maximum of +5. This bonus resets to 1 at the end of the round, and whenever an attack misses.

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

Shields under your control gain a +1 Competency (Focus) bonus and grant a +1 Circumstance bonus to damage resilience against attack damage they failed to block.

## Magical Feats

### Magical

#### Familiar

**Once** — held once in total, whatever Skill it comes through.

You gain a familiar. This can be almost any natural creature no larger than small. The creature becomes a magical beast with an Intelligence score of half your primary casting stat, and the same Tier as you.

#### School Specialization

**Choice:** school · **Repeatable** (up to your Tier for one school)

You gain a +1 Competency (Focus) bonus when casting spells of the chosen school. Taking this feat again for the same school increases the bonus by 1, up to a maximum of your Tier (minimum 1).

#### Signature Spell

**Prerequisites:** School Specialization · **Choice:** spell (a school you have School Specialization for once per Tier of the spell)

Choose a single spell from a school you have taken School Specialization for at least once per Tier of the spell (minimum 1). Its mana cost is halved.

#### Spirit Trapper

**Applies to:** school convergence, subschool calling

*You have learned to trap a spirit and keep it ready. A trapped spirit can inhabit a summoned creature, so the summoning is answered at once instead of waiting for a wild spirit to appear.*

Capturing a spirit takes 1d10 days. You can search for one while travelling, and no skill check is needed. The DM randomly determines what type of spirit you capture and keeps that secret. You can only trap Tier 0 spirits, and a trapped spirit is hostile towards you. Spirits can occasionally escape, and then you must trap a new one. When you cast a Convergence (Calling) spell that has a variable casting time, it takes the minimum time instead. Due to the spirit's animosity towards you, the summoned creature prefers to attack you over other creatures when both are the same distance from it.

#### Bridled Spirit

**Prerequisites:** Spirit Trapper · **Modifies:** Spirit Trapper · **Applies to:** school convergence, subschool calling

*You have found ways to influence the spirits you cage.*

When using Spirit Trapper to trap spirits you can trap spirits up to one Tier below your own. As a free action after casting a calling spell you may make a single Charisma check opposed by the spirit to improve its attitude towards you for the duration of the spell. If successful it will view you as friendly and will obey your commands.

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

#### Uncanny Concentration

You gain a +2 Competency (Focus) bonus to Concentration Checks.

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

## Ritual Magic Feats

### Ritual

#### Spend Thrift

**Repeatable**

You can create Tier 0 rituals using mundane materials and can ignore the gold cost of the ritual. Doing so doubles the casting time. Each time you take this feat you can use it on rituals up to one Tier higher.

#### Memorized Rituals

**Repeatable**

You have memorized a number of rituals equal to quarter your Intelligence modifier and no longer require a ritual book to perform them. Each time you take this feat it increases the number of rituals memorized by quarter your Intelligence modifier.

## Racial Feats

### Human

#### Quarter Blood

**Choice:** racial trait

You share ancestry with another common race. Choose any other racial trait and gain it.

#### Magical Training

**Choice:** spell (Tier 0; cast with Arcana)

Choose any Tier 0 Arcana spell and learn it as a spell-like ability.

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

**Prerequisites:** Low light vision

The benefits of your low light vision are doubled.

#### Rock Runner

You ignore difficult terrain from rocks, and gain a +1 Racial bonus to checks involving rock hazards.

### Elf

#### Fey Magic

**Choice:** spell (Tier 0; cast with Druidic)

Learn any Tier 0 druidic spell as a spell-like ability.

#### Arcane Training

**Choice:** spell (Tier 0; cast with Arcana)

Learn any Tier 0 arcane spell as a spell-like ability.

#### Envoy

**Grants:** Emergency Languages

You learn Emergency Languages as a spell-like ability.

#### Drow Heritage

**Grants:** low light vision

You gain low light vision.

#### Elven Study

**Prerequisites:** Race: High Elf · **Choice:** spell (one of Fire Dart, Light, Message, Mage Hand, Detect Overt Magic)

Choose one Tier 0 spell from Fire Dart, Light, Message, Mage Hand or Detect Overt Magic. You know it without spending Arcane Study points.

#### Fleet of Foot

Your movement speed is 35 feet.

