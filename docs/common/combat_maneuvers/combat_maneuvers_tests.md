# Combat Maneuvers — Tests

## Test config

Tests use the values in `combat_maneuvers_config.yaml`:

- Maneuver Reach: 5
- Bull Rush Push Distance: 5
- Bull Rush Charge Distance: 10, Bull Rush Charge Bonus: 1

**Bull Rush distance.** A success with an Ace Count of 2 moves the target 15 feet (5 × (1 + 2)). A failure moves it 0.

**Charge bonus.** An attacker who ran 30 feet in a straight line to the target gains +3 Circumstance. One who ran 25 feet gains +2.

**Disarm.** The attacker's Athletics check carries no modifier of the Maneuver's. On success the item lands in the target's square.

**Steal.** The attacker rolls Larceny with no modifier of the Maneuver's, the target Athletics. On a success that is not a Critical the item lands in the target's square. On a Critical the attacker with a free hand chooses: caught, the item is in that hand; not caught, it lands in the target's square. With both hands full the attacker can still Steal, and the item always falls.

**Whose Check.** Attacker DoIS +3, target DoIS +2: Degree of Success +1, the Maneuver fails. Attacker +4, target +2: it succeeds. Both Rolls keep their Starting Values.

**Adjacency.** Target 10 feet away: the Maneuver cannot be attempted.
