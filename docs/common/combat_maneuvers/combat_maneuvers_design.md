@chapter 5 Combat Maneuvers

# Combat Maneuvers — Design

A Combat Maneuver is a check against an adjacent target that does something other than hurt it: an Athletics check, or a Larceny check for a Steal. The target defends with an Athletics check of its own.

## What a Maneuver is

@player
A Combat Maneuver is an Athletics check, except a Steal, which is a Larceny check. You must be adjacent to the target (within {{Maneuver Reach}} feet), and the target defends with an Athletics check. The Maneuver is your Check: it succeeds when your Successes less the target's reach {{Default Success Threshold}}. The target's Roll is a defense, not a save.

@implementation
Resolve a Maneuver as an Opposed Skill Check (`../check_resolution/check_resolution_design.md` → *Kinds of Check and the primary roller*), the attacker's Roll first: the attacker's check with the Maneuver's Skill (Athletics; Larceny for a Steal) against the target's Athletics check. Each Maneuver is a Skill Use of its own (Proficiencies → *Skill Uses*); the target's defense against a Steal falls under Athletics' `disarm`. The attacker succeeds when its Degree of Success — its DoIS minus the target's — reaches the Default Success Threshold, as in any Check. Adjacency is checked before the roll; if it fails, the Maneuver cannot be attempted. Circumstance bonuses from a Maneuver's own rules stack with other Circumstance bonuses under the usual per-Type stacking rule.

A Spell that performs a Maneuver (Mage Hand) makes the check with the caster's spell check instead of the Maneuver's Skill, and the adjacency is measured from the spell's effect (the hand), not the caster.

## Bull Rush

@player
**Bull Rush.** On a success you move the target {{Bull Rush Push Distance}} feet, plus {{Bull Rush Push Distance}} more feet for every Ace you rolled. You gain a +{{Bull Rush Charge Bonus}} Circumstance bonus to the check for every {{Bull Rush Charge Distance}} feet you moved in a straight line towards the target just before making it.

@implementation
Distance moved by the target = `Bull Rush Push Distance × (1 + Ace Count)` on a success; zero on a failure. The target moves directly away from the attacker. Charge bonus = `floor(feet moved in a straight line towards the target / Bull Rush Charge Distance) × Bull Rush Charge Bonus`. The line must be straight and end adjacent to the target.

## Steal

@player
**Steal.** A Larceny check. On a success the item the target holds falls to the ground. On a Critical you may catch it instead, if you have a free hand.

@implementation
No Circumstance modifier of the Maneuver's. On a success the item falls to the target's square, as for a Disarm. On a Critical (`../dice_resolution/dice_resolution_design.md` → *Critical*; the attacker's Aces and the Maneuver's Degree of Success) the attacker chooses whether to catch it, if it has a free hand: caught, the item is placed in that hand. A Steal can be attempted with no free hand. The item must be held, not worn or fastened.

## Disarm

@player
**Disarm.** An Athletics check. On a success you knock an item out of the target's hand.

@implementation
On a success the item falls to the target's square. The item must be held, not worn or fastened.
