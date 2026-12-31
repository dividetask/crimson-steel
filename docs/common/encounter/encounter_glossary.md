# Encounter — Glossary

Defines the vocabulary used by `encounter_design.md` and `encounter_tests.md`. Currently covers Combat — the in-progress fight, its Combatants, Initiative, the Time Tick subdivision of a Round, the Action Economy, Combat Pool, Attacker Bonuses, Concentration, Damage Types and Severity Calculation. *(configurable)* values come from `encounter_config.yaml`. Downtime and Travel vocabulary will be added when those modes are designed.

## Combat

**Combat**: An in-progress fight. At most one Combat is active at a time.

**Combat Anchor**: The point in time at which a Combat began.

**Stale Combat**: A Combat whose view of time disagrees with Chronicle's.

## Combatant

**Combatant**: A Creature taking part in the active Combat.

**Acting Combatant**: The Combatant whose turn it currently is.

**Excluded PC**: A Player Character whose Creature ID appears in the Combat's `excluded_pcs` list. Excluded PCs are *not* Combatants — they are not in the roster, do not roll initiative, and do not receive turns. The exclusion is a scheduling concern (the player is sitting out the session) rather than an in-combat status; the list persists across End/Start cycles and is mutated via *Set PC Exclusions*.

## Time

(Round and Day: see [common_glossary.md](../common_glossary.md).)

**Time Tick**: A subdivision of a Round used during Combat.

**Time Ticks Per Round**: The number of Time Ticks every Round is divided into during this Combat.

**Turns Per Round**: The number of turns a Combatant of a given Tier gets per Round. *(configurable)*

## Time Tick Scheduling

**Time Tick Schedule**: The Time Ticks during a Round on which a Combatant acts. One entry per turn that Combatant gets in the Round.

## Initiative

**Initiative**: An ordering of Combatants that determines who acts first within a Time Tick.

**Initiative Attribute**: The attribute consulted to determine a Combatant's number of initiative dice. *(configurable)*

**Initiative Divisor**: The divisor applied to Initiative Attribute when determining a Combatant's number of initiative dice. *(configurable)*

**Initiative String**: A Combatant's initiative result, recorded in a form that can be compared directly against another Combatant's.

**Initiative Luck**: A modifier applied to a Combatant's initiative roll that rerolls extreme dice.

**Initiative Insight**: A modifier applied to a Combatant's initiative roll that nudges a single die.

## Action Economy

**Action**: Anything a Combatant does during the active Combat. Every Action is categorized as Main, Bonus, Free, Reaction, or Full Turn.

**Main Action**: An Action with a minimum dice cost. A Combatant gets {{Main Actions Per Turn}} Main Actions per turn and may take them only on their own turn. *(configurable: Main Action Minimum)*

**Full Turn Action**: An Action that uses both of a Combatant's Main Actions in one turn, neither spent before. A Spell's entry writes it as `full turn`.

**Light Attack**: An attack (weapon or spell) rolled with the minimum dice its skill allows, never fewer than the Main Action Minimum. *(configurable: Main Action Minimum)*

**Heavy Attack**: An attack (weapon or spell) rolled with the maximum dice its skill allows (its Dice Cap).

**Light Block** / **Heavy Block**: A block rolled with the minimum dice (the Main Action Minimum) / the maximum dice (the Dice Cap), like a Light / Heavy Attack. A spell's free block is one of these; its caster may supplement it with Combat Pool dice. *(configurable: Main Action Minimum)*

**Light Save**: A save rolled with the minimum dice (the Minimum Dice Count) instead of the Dice Cap, like a Light Attack. A spell calls for one, as for an object that nobody attends.

**Direct Control**: A conjured shield or weapon under its caster's direct control blocks or attacks only when the caster spends their own Combat Pool dice, apart from any free blocks or attacks the spell grants.

**Defense**: A target's Roll in someone else's Check. Against an attack, a weapon's or that of a Spell that strikes like one (Sacred Dart, Fire Bolt), it is a Dodge, a Block or a Parry; against a Skill used on it, such as a Combat Maneuver, it is a Skill. It is the attacker's Check, and the defense's Successes come off the attacker's. Never called a save: a save is the saver's own Check, and a Dexterity save for half can only halve the damage.

**Bonus Action**: An Action with a minimum dice cost. Unlimited in count but limited in practice by the Combatant's remaining Combat Pool. *(configurable: Bonus Action Minimum)*

**Free Action**: An Action with a fixed cost. Unlimited in count and timing. *(configurable: Free Action Minimum)*

**Saving Throw**: A Free Action its roller takes against an effect that targets a Save Attribute. It costs nothing and spends no Reaction.

**Reaction**: An action triggered during another Combatant's Main Action in response to that Main Action or another Combatant's Reaction to that Main Action. Each Main Action allows each Combatant only one Reaction during the resolution of that Main Action. A Combatant has none in the resolution of its own action — its Main Action, or a Saving Throw it rolls: it reacts neither to that action nor to a Reaction another Combatant makes to it. Its own turn is open to a Reaction; the chain its own action starts is not.

**Move**: A Main Action where a Combatant moves to another square.

**Difficult Terrain**: Ground that is hard to cross, such as mud or rubble. Every square of it costs double movement, on top of any condition that slows you.

**Draw**: Taking a ranged weapon's ammunition, or a thrown weapon, in hand. Done as part of the attack, where its cost is added to the weapon's Speed, or in advance as a Free Action on the Combatant's own turn. *(configurable: Draw Cost)*

**Held Ready**: Ammunition, or a thrown weapon, drawn in advance and not yet used. It stays ready across turns; a Combatant holds only one piece ready.

**Five-Foot Step**: A Free Action a Combatant can take during their turn to move 5 feet (one square). It does not provoke, can only be taken once per Turn and only on Turns where they did not Move, and no Move can follow it that Turn.

**Granted Action**: An Action made available to a Combatant by another domain (Spells, Abilities, Equipment), to be presented as part of that Combatant's action options.

**Ended Concentration**: A maintained Ability that the Combatant stopped maintaining — either by a failed Concentration Save, by skipping the Channel Action on the Combatant's turn, or by direct end-of-ability.

**Long Cast**: A Spell whose casting time is longer than the turn it is cast in. It is begun on one turn and finished once its time is up; its caster is casting in between, and maintains the cast on each turn.

**Maintain**: Giving a turn to a Long Cast: every Main Action of the turn. A Long Cast that is not maintained ends with the turn.

**Casting**: The Condition of a Combatant in the middle of a cast: it takes no action but to maintain the cast, to finish it or to stop it, and has no Reactions. A Long Cast lays it on its caster; the Game Master may lay it by hand.

## Attacker Bonuses

Modifiers granted to the attacker based on the defender's state. Despite the defender-side trigger, the modifier accrues to the attacker.

**Flatfooted**: The condition a Creature is in when they are unable to respond to an attack.

**Unaware**: A combatant that has yet to act in combat.

**Flatfooted Bonus**: An Attacker Bonus that applies when the defender is Flatfooted against the incoming attack. *(configurable)*

**Unaware Bonus**: An Attacker Bonus that applies when the defender is Unaware against the incoming attack. *(configurable)*

**Hidden**: A relationship between an attacker and a defender that exists when the defender cannot perceive the attacker.

## Defensive Actions

**Defensive Action**: A Reaction declared by a defender on the attacker's turn — Parry, Block, or Dodge.

**Parry**: A Defensive Action involving swinging a weapon to deflect an Attack.

**Block**: A Defensive Action involving interposing a shield to defend against an Attack.

**Dodge**: A Defensive Action involving moving out of the way of an Attack.

## Falling Damage

**Falling Damage**: Damage taken when a Creature falls. *(configurable)*

## Zones

**Zone Event**: A trigger that may occur when a Combatant enters, exits, or ends a turn in a Zone.

## Combat Pool

**Combat Pool Attribute**: The Attribute used to calculate a Creature's Combat Pool. *(configurable)*

**Combat Pool**: A Combatant's maximum spendable dice on one of their turns.

**Remaining Combat Pool**: The unused portion of a Combatant's Combat Pool still available.

## Luck Points

**Luck Points**: A per-Combatant pool of bonuses generated by certain abilities, spendable for single-die rerolls.

**DM Luck Points**: A Combat-level pool symmetric to Luck Points but for DM-aligned use.

## Damage Types

**Damage Type**: A category of damage. Each Damage Type determines how its damage maps to Severity and what side effects, if any, it produces.

**Damage Type Parent**: A Damage Type referenced by another. The referencing Damage Type inherits the parent's rules, or — when the parent has no rules of its own — simply belongs to the parent's group.

**Damage Type Mechanic**: A side-effect or modification specific to one Damage Type.

**Severity**: A category that determines which Hit Point pool a damage point fills. Three values, ordered least to most serious: Minor, Moderate, Major.

**Severity Calculation**: The process by which Combat routes a damage total through its Severity buckets before handing the result to Conditions.

**Runtime Bucketing**: A Severity Calculation rule used for physical damage; it spreads incoming damage across Severity categories using Threshold and Damage Resilience.

**Threshold**: A value used by Runtime Bucketing.

**Bleed Value**: A weapon property that drives bleed effects on physical damage.

**Damage Reduction**: A flat amount taken off every hit's damage before its Severity is worked out. It comes from the Creature's equipped Armor and any active Damage Reduction Modifiers (Rage, for one); unlike Damage Resilience it does not include the Tier.

**Damage Resilience**: A Creature property added to Threshold during Runtime Bucketing. It is the sum of the Creature's **Tier** (Tier 0 contributes 0), the Damage Resilience of its equipped Armor (`tier × increment`, so mundane Tier-0 Armor adds 0), and any active Damage Resilience Modifiers. (Distinct from **Damage Reduction**, which is a flat per-Armor value subtracted from incoming damage and does *not* include the Tier.)

**Metal Armor**: Armor or a shield the Armor table marks as metal. Electricity has a Circumstance Bonus against its wearer.
