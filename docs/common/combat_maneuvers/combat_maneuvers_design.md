@chapter 5 Combat Maneuvers

# Combat Maneuvers — Design

A Combat Maneuver is an Athletics check against an adjacent target that does something other than hurt it. The target resists with an Athletics check of its own.

## What a Maneuver is

@player
A Combat Maneuver is an Athletics check. You must be adjacent to the target (within {{Maneuver Reach}} feet), and the target resists with an Athletics check.

@implementation
Resolve a Maneuver as an opposed check: the attacker's Athletics check against the target's Athletics check. The attacker succeeds when its Degree of Success — its DoIS minus the target's — reaches the Default Success Threshold, as in any Check. Adjacency is checked before the roll; if it fails, the Maneuver cannot be attempted. Circumstance bonuses from a Maneuver's own rules stack with other Circumstance bonuses under the usual per-Type stacking rule.

A Spell that performs a Maneuver (Mage Hand) makes the check with the caster's spell check instead of Athletics, and the adjacency is measured from the spell's effect (the hand), not the caster.

## Bull Rush

@player
**Bull Rush.** On a success you move the target {{Bull Rush Push Distance}} feet, plus {{Bull Rush Push Distance}} more feet for every Ace you rolled. You gain a +{{Bull Rush Charge Bonus}} Circumstance bonus to the check for every {{Bull Rush Charge Distance}} feet you moved in a straight line towards the target just before making it.

@implementation
Distance moved by the target = `Bull Rush Push Distance × (1 + Ace Count)` on a success; zero on a failure. The target moves directly away from the attacker. Charge bonus = `floor(feet moved in a straight line towards the target / Bull Rush Charge Distance) × Bull Rush Charge Bonus`. The line must be straight and end adjacent to the target.

## Steal

@player
**Steal.** On a success you either put an item the target holds into your own hand, or knock it out of the target's hand. Knocking the item away is easier: you gain a +{{Steal Knock Bonus}} Circumstance bonus to the check.

@implementation
The attacker declares "take" or "knock" before rolling. Knock adds the Steal Knock Bonus to the attacker's check; on a success the item falls to the target's square. Take places the item in the attacker's free hand, and fails if the attacker has none free. The item must be held, not worn or fastened.
