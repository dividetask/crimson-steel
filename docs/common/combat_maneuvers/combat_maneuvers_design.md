# Combat Maneuvers — Design

A Combat Maneuver is a check against an adjacent target that does something other than hurt it: an Athletics check, or a Larceny check for a Steal. The target defends with an Athletics check of its own.

The player text is in the Combat chapter (`../encounter/encounter_design.md` → *Combat Maneuvers*), which also gives a Maneuver its action: a Main Action, paid for and defended against as an attack is. This document holds the rules of each Maneuver.

## What a Maneuver is

@implementation
Resolve a Maneuver as an Opposed Skill Check (`../check_resolution/check_resolution_design.md` → *Kinds of Check and the primary roller*), the attacker's Roll first: the attacker's check with the Maneuver's Skill (Athletics; Larceny for a Steal) against the target's Athletics check. Each Maneuver is a Skill Use of its own (Proficiencies → *Skill Uses*); the target's defense against a Steal falls under Athletics' `disarm`. The attacker succeeds when its Degree of Success — its DoIS minus the target's — reaches the Default Success Threshold, as in any Check. Adjacency is checked before the roll; if it fails, the Maneuver cannot be attempted. Circumstance bonuses from a Maneuver's own rules stack with other Circumstance bonuses under the usual per-Type stacking rule.

A Spell that performs a Maneuver (Mage Hand) makes the check with the caster's spell check instead of the Maneuver's Skill, and the adjacency is measured from the spell's effect (the hand), not the caster.

## Bull Rush

@implementation
Distance moved by the target = `Bull Rush Push Distance × (1 + Ace Count)` on a success; zero on a failure. The target moves directly away from the attacker. Charge bonus = `floor(feet moved in a straight line towards the target / Bull Rush Charge Distance) × Bull Rush Charge Bonus`. The line must be straight and end adjacent to the target.

## Steal

@implementation
No Circumstance modifier of the Maneuver's. On a success the item falls to the target's square, as for a Disarm. On a Critical (`../dice_resolution/dice_resolution_design.md` → *Tell a Critical*; the attacker's Aces and the Maneuver's Degree of Success) the attacker chooses whether to catch it, if it has a free hand: caught, the item is placed in that hand. A Steal can be attempted with no free hand. The item must be held or within easy reach, such as a potion on a belt; it cannot be worn, fastened or packed away. The code offers held items only (`CombatManeuvers.held_items`): Equipment does not record what is within easy reach.

## Disarm

@implementation
On a success the item falls to the target's square. The item must be held, not worn or fastened.
