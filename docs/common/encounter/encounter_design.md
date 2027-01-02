@chapter 10 Combat

# Encounter — Design

@implementation
Encounter governs what is happening in the present moment of play — combat, downtime, travel, and any other mode that wants a single owner for "what is going on right now." Today the only mode designed is **Combat**, a state machine over the lifetime of one fight; Downtime and Travel are planned but not yet specified. The Encounter domain owns the persisted state of the active Combat (Combatants, Initiative, per-Combatant Time Tick Schedule, Concentration entries, Luck Points), reads canonical time from Chronicle, and computes per-Combatant derived values on demand by looking up the Creature through a `creature_lookup` callback.

Sibling domains:
- **Chronicle** owns the canonical Timestamp. Encounter reads it and notifies Chronicle when a Round elapses.
- **Conditions** owns per-Creature mutable state (HP damage, ability damage, Active Effects, Acid Counter, Shock, Magic Toxicity, etc.) plus the module-level Zone Effects list. Encounter tells Conditions what damage / side-effect to apply but never stores any of it.
- **Atlas** owns spatial state (Tokens and Zones). Encounter compares the Zones a Combatant's Token stands in before and after a move, and asks what they ask (*Area Saves*).
- **Dice Resolution** owns Roll mechanics. Encounter builds Rolls and invokes Dice Resolution; Combat-specific Roll variants for Initiative (no Target Number) live here.
- **Damage Types** is folded into Encounter — the catalog is part of `encounter_config.yaml` and the Severity Calculation pipeline is owned here.

## Rounds and turns

@player
Combat is played in **rounds** of {{Round Length}} seconds. Each round you take the number of **turns** your tier gives you (Chapter 1).

A round is divided into **time ticks**, as many as the most turns any creature in the fight takes. Every creature acting on a tick takes a whole turn, in initiative order, before the next tick begins. Find your tier’s row and the column of the highest tier in the fight:

| Your tier | Highest tier 0 to 2: 1 tick | Highest tier 3: 2 ticks | Highest tier 4: 4 ticks | Highest tier 5: 8 ticks |
| --- | --- | --- | --- | --- |
| 0 to 2 | 1 turn, on tick 1 | 1 turn, on tick 1 | 1 turn, on tick 2 | 1 turn, on tick 4 |
| 3 | — | 2 turns, on ticks 1 and 2 | 2 turns, on ticks 1 and 3 | 2 turns, on ticks 2 and 6 |
| 4 | — | — | 4 turns, on every tick | 4 turns, on ticks 1, 3, 5 and 7 |
| 5 | — | — | — | 8 turns, on every tick |

## Initiative

@player
**Initiative** orders the creatures acting on the same time tick. Roll it once, when the fight starts.

Throw a number of dice equal to your Wisdom divided by {{Initiative Divisor}}, and line them up from highest to lowest. There is no TN. Compare your highest die with the other creature’s, then your next highest, and so on: the first higher die acts first. If every die matches until one creature runs out of dice, the creature with more dice acts first. The DM orders identical rows.

*Example.* Ana rolls 8, 6, 5, 3 and Brak rolls 8, 6, 4, 4. The first two dice match and Ana’s 5 beats Brak’s 4, so Ana acts first. Had Brak rolled only 8 and 6, Ana would still act first, having more dice.

Initiative has no successes, so luck and providence work differently on it:

- **Luck.** Each point of good luck rerolls your lowest die that is not a {{Die Size}}. Each point of bad luck rerolls your highest die that is not a 1.
- **Providence.** A bonus raises one die by its amount: the lowest die it can lift to {{Die Size}}, or failing that your highest die below {{Die Size}}. A penalty lowers your highest die.

A creature that joins a fight rolls initiative when the round it arrived in ends, and takes its first turn in the next round.

## The combat pool

@player
Your **combat pool** is the dice you can spend from the start of one of your turns to the start of your next. It is empty until your first turn of the fight, and it refills at the start of each of your turns.

Your combat pool size is calculated by first calculating your **budget**. Your budget is your martial ranks times {{Combat Pool Martial Multiplier}}, plus your Wisdom, divided by your turns per round. It buys dice in steps of {{Combat Pool Step}}: the first {{Combat Pool Step}} dice are free, each die of the next step costs 1, each die of the step after costs 2, and so on. The dice you can afford are your combat pool, with any remaining budget lost.

*Example.* With 1 rank in martial and Wisdom 10, your budget is 1 × 4 + 10 = 14. The first 5 dice are free, the next 5 cost 5, and the remaining 9 buy 4 dice at 2 each: a combat pool of 14 dice.

Major damage lowers your combat pool until it is healed (Chapter 11). With no dice left you can still take free actions that cost none, and make saves.

## Your turn

@player
At the start of your turn, in this order:

1. Roll the save for each affliction that has come due (Chapter 11).
2. Your combat pool refills.
3. Effects on you that run out this round end.
4. You take what is due: your acid counter, burning, a lingering or poisonous area you stand in, then regeneration and any spell that heals you each turn (Chapters 11 and 12).
5. Shock you carry comes out of your combat pool, one die per point (Chapter 11).

Then you take your actions, in any order.

At the end of your turn, a spell you are channeling ends unless you spent a main action channeling it this turn (Chapter 12). Then each condition on you that lasts a number of turns has one turn less to run, unless you gained it during this turn.

## Actions

@player
| Kind | When | How many | Fewest dice |
| --- | --- | --- | --- |
| main action | Your own turn | {{Main Actions Per Turn}} per turn | {{Main Action Minimum}} |
| bonus action | Your own turn | As many as you can pay for | {{Bonus Action Minimum}} |
| free action | Any time | Any number | {{Free Action Minimum}} |
| reaction | During another creature’s main action | One per such action | {{Reaction Action Minimum}} |

An attack, a move, a combat maneuver and using an item are each a main action. A **full turn action** takes all {{Main Actions Per Turn}} main actions of one turn, none of them spent before. A spell takes the action its casting time names (Chapter 12).

A **reaction** answers another creature’s main action, or a reaction to it. A defense, luck spent on a roll and a spell or ability used as a reaction all draw on the one reaction you have for that main action.

**Cost.** An action costs the dice you roll for it, from the fewest dice of its kind up to your dice cap with the skill (Chapter 7). An action that rolls nothing costs the fewest dice of its kind. An action with a weapon also costs the weapon’s speed (Chapter 9).

**Moving.** A **move** is a main action that costs {{Move Cost}} combat pool dice and takes you up to your speed. A **five-foot step** is a free action that moves you {{Feet Per Square}} feet, once per turn, on a turn in which you do not move. In **difficult terrain**, such as mud or rubble, every square costs double movement. This stacks with a condition that slows you: a hampered creature crosses it at a quarter of its speed.

**Drawing a weapon.** A weapon you carry is **sheathed** or **drawn**, and it starts sheathed. Drawing and sheathing are the same {{Draw Weapon Action}} action, which can draw or sheathe multiple weapons. Outside combat neither takes an action. Natural weapons are never sheathed.

**Drawing ammunition.** A ranged attack needs its ammunition, or the thrown weapon itself, in hand. Drawing it costs {{Draw Cost}} combat pool dice, paid with the attack, or ahead of time as a free action on your turn, one piece at a time.

**Full round attack.** As long as every main action you have taken this turn is a weapon attack, you may keep making weapon attacks past {{Main Actions Per Turn}}, for as long as your combat pool can pay for them. Bonus actions, free actions and reactions do not end a full round attack. A turn that starts with fewer than {{Main Actions Per Turn}} main actions has none.

## Attacks

@player
An attack is an attack roll with martial (Chapter 3). Choose your dice, and pay for them and for the weapon’s speed. The target then declares a defense or none, and anyone spending luck declares it. Then everyone rolls, and the attack hits if the check succeeds.

A spell that makes an attack roll is a **spell attack**: melee at touch range, ranged otherwise.

**Blindness and concealment.** These reroll dice of a weapon attack or a spell attack, before luck does:

- a blind attacker, or a target with **full concealment**: every success is rerolled;
- a target with **partial concealment**: every ace is rerolled.

Only the harsher applies.

## Defenses

@player
A **defense** is a reaction that hinders an attack against you. Roll at least {{Reaction Action Minimum}} dice.

| Defense | You need | Works against | Rolls | Cost |
| --- | --- | --- | --- | --- |
| parry | A melee weapon in hand | Melee attacks | Martial | The weapon’s speed + dice |
| block | A shield | Melee, ranged and spell attacks | Martial | Dice |
| dodge | Nothing | Melee, ranged and spell attacks | Your Dexterity save | Dice |

A dodge is not a save: you choose and pay for its dice. Its competency bonus does not cross to the attacker as a penalty.

A creature that cannot act, or that is distracted, frozen, pinned or in the middle of a long cast, has no reactions and so no defense. Without a defense, the target’s inherent bonus still counts against the attack.

### Attacker advantages

@player
An attack gains a circumstance bonus against a target that is not ready:

| The target is | When | Bonus |
| --- | --- | --- |
| flatfooted | It declares no defense against the attack. | +{{Flatfooted Bonus > amount}} |
| unaware | It is unaware of you. | +{{Unaware Bonus > amount}} |
| helpless | It cannot act, or is asleep, paralyzed, unconscious, frozen or pinned. | +{{Helpless Bonus > amount}} |

A spell resisted by a save gains none of them.

## Combat maneuvers

@player
A **combat maneuver** is a main action against a target within {{Maneuver Reach}} feet. You are the primary roller, with athletics, or larceny for a steal, and you choose and pay for your dice as for an attack. The target may resist with athletics: a hindering roll, made as a reaction and paid for in dice like any other.

- **Bull rush.** You push the target {{Bull Rush Push Distance}} feet straight away from you, plus {{Bull Rush Push Distance}} feet for each ace you rolled. You gain a +{{Bull Rush Charge Bonus}} circumstance bonus for every {{Bull Rush Charge Distance}} feet you moved straight toward the target just before.
- **Disarm.** An item the target holds in hand falls at its feet.
- **Grapple.** The target is held by you. If you already hold it, choose one: it becomes pinned, or you deal it damage equal to a quarter of your Strength and it stays held. If it is already pinned, you deal that damage and it stays pinned. Your hold lasts until the target breaks free (Chapter 11), you let go, or it is out of your reach.
- **Steal.** A disarm rolled with larceny. The item may also be one the target has within easy reach, such as a potion on its belt. On a critical success you may catch the item, if you have a free hand.
- **Trip.** The target falls prone.

@implementation
The rules of each Maneuver are Combat Maneuvers' (`../combat_maneuvers/combat_maneuvers_design.md`). Combat gives a Maneuver its action: a Main Action, its dice chosen from the Main Action Minimum up to the Dice Cap of the Maneuver's Skill and paid from the Combat Pool, with the target's Athletics Roll offered as its Defensive Action, a Reaction like any other. A Maneuver is not a weapon attack: it ends the full round attack. One performed by a Spell (Mage Hand) takes the Spell's action.

## Damage

@player
When a weapon attack hits:

Damage = base damage + all your bonuses on the attack roll + the check’s net successes − damage reduction − inherent damage reduction

- Base damage comes from the weapon, and damage reduction from the target’s armor, spell effects and abilities (Chapter 9).
- Your bonuses are the total you had on the attack roll, penalties included. A magical weapon’s bonus damage is the guidance bonus in that total, so it is not added again.
- **Inherent damage reduction** is {{Inherent Damage Reduction Per Tier}} for each tier the target stands above the source of the damage. Both reductions also come off damage from spells and abilities.

Any hit dealing zero or less damage is considered a miss. A hit that deals physical damage also causes bleeding, at a potency of the weapon’s bleed plus the damage dealt, and delivers any poison the weapon or natural attack carries, at the same potency (Chapter 11). A target that cannot bleed is still poisoned. When a spell deals the physical damage, as Strangling Vines and Rending Chord do, double the spell’s tier takes the place of the weapon’s bleed. Both first resolve at the start of the target’s next turn.

*Example.* You hit with 3 net successes. Your weapon’s base damage is 4, your attack roll had +1 competency (prowess) and +1 inherent, and the target’s armor has damage reduction 2. You deal 4 + 2 + 3 − 2 = 7 damage. If the weapon’s bleed is 5, the target bleeds at potency 12.

### Damage types

@player
Physical damage (bludgeoning, slashing and piercing) is split by severity (Chapter 11). Every other damage type lands whole at one severity:

{{table: damage_type_effects.yaml > Damage Type Effects | columns: severity=Severity, effect=Effect, lighter=Penalty (lighter), heavier=Penalty (heavier) | label: Damage type}}

Chapter 9 says what acid does to armor (*Hardness and durability*).

Fire, cold, acid and electricity are **elemental** damage.

## Saves in combat

@player
A save is a free action: it costs no combat pool dice and no reaction. A creature without reactions fails every Strength and Dexterity save.

## Luck points

@player
Some classes, like Bards, may gain **luck points** that can be spent in combat. A luck point rerolls one die, as good luck or bad luck (Chapter 2). Spending one as bad luck takes an ability that allows it.

- Declare luck before the dice are thrown: how many points, on which roll, and no more points than the roll has dice.
- Spending luck is your reaction, so you never spend it on your own actions, saves included. An item may give luck that says otherwise.
- On each roll only the largest amount of good luck and the largest amount of bad luck count, whoever spends them. The two cancel, and the difference is rerolled.
- Luck points you hold are lost at the start of your next turn.

## Falling

@player
A fall deals {{Falling Damage Per 10 Feet}} physical damage for every full {{Falling Damage Distance Step}} feet fallen, split by severity with a threshold of {{Falling Damage Threshold}}. It also causes bleeding, at a potency of {{Falling Damage Bleed Constant}} plus the damage taken. If the DM allows an acrobatics check to land well, each net success takes 1 off the damage.

## Damage

### Rend

@implementation
- **Offer.** A preview of a Claw hit by a Creature with `Rend` (Encounter::State `rend_ready?`: no claw held, Rend not used this round) returns `rend_available: true`. The route then offers no damage reactions or Healing Word: the builder asks **Second claw** / **Stop at one claw** first. *Stop* previews again with `rend: decline`, an ordinary hit.
- **Hold.** *Second claw* commits with `rend: hold`: the Combat Pool, Main Action and Luck are spent as for any attack, but the damage (after reductions and any DM override) is stored on the attacker's Combatant (`rend_held`: target, damage, Threshold, Damage Type, the weapon's Bleed and its poison) and `rend_round` is set. Nothing lands. The turn panel reopens on Attack, limited to the Claw and the held target, with **Land it alone** (`POST /encounter/rend/land`).
- **Pair.** The next Claw attack by that attacker on that target adds the held damage to its own (`damage_math.rend_first`). A hit adds both; a miss lands the held damage alone (`rend_second_missed`). Either way the commit applies it with one *Apply Damage*, Bleed and poison on the total, and clears `rend_held`.
- **Ending the turn** with a claw still held lands it alone (`land_rend!` in the per-turn cleanup).

## For the DM — running a fight

@implementation
- **Starting.** List everyone in the fight. Player Characters are always in unless their player is sitting out, and a Character who sits out stays out of later fights until you bring them back. Count the Time Ticks from the fastest Creature present, start every Combat Pool empty, and have everyone roll Initiative.
- **Arriving and leaving.** A newcomer has no turn in the Round it arrives in. When that Round's last turn ends it rolls Initiative alone — nobody else rerolls — and takes its place in the order. When a Creature leaves, any Spell it was sustaining or casting ends. If the fastest Creature in the fight changes either way, count the Time Ticks again and work out everyone's ticks afresh.
- **Ending.** Initiative and DM Luck Points are discarded. Sustained Spells are *not* ended just because the fight is over, and the fallen stay where they lie until looted (see **Equipment**).
- **Judging triggers.** A Zone, or an ability that fires "when an attack hits", tells you when it *may* apply. Whether it does is your call.

## For the DM — the phases of play

@implementation
Play is always in one of five **Phases**: Combat, Looting, Traveling, Social, or Downtime. The Phase only names what the table is doing — changing it does not start or end a fight, and a fight starting or ending does not change it. This chapter is the rules of Combat; looting is covered in **Equipment**, and rest in **Conditions**.

## Common types

### Combatant

| Field | Type | Description |
|---|---|---|
| `id` | integer | Combat ID. Unique within the active Combat. |
| `creature_id` | string | Identity passed to `creature_lookup`. |
| `name` | string | Display name. |
| `initiative_string` | string | Per *Initiative String* in the glossary. Empty until first Reroll Initiative. |
| `combat_pool_spent` | integer | Combat Pool dice spent so far in this turn. At *Start Combat* it is set to the full pool size so every Combatant begins with an **empty** pool; the pool refills (reset to 0, then raised by the Shock consumed) when the Combatant's turn is started (*Start Turn*), **not** at end of turn and not when the turn comes round. Remaining is derived as `Get Combat Pool − combat_pool_spent`. |
| `turn_started` | boolean | False while a turn that has passed to the Combatant waits on its Affliction Saves, until the Game Master starts it (*Start Turn*). A turn with no Save due is started as it passes. A Combatant stored without it counts as started. |
| `turn_ending` | boolean | True while a turn that is over waits on its end of turn Saves (*Saves at the end of a turn*). |
| `upkeep_done` | boolean | True when the turn upkeep has run already for a turn that waits to be started. *Start Turn* then does not run it again. |
| `turn_saves` | map | The Affliction Saves rolled, and the players' Rolls the Game Master approved, for a turn that waits to be started (*Saves at the start of a turn*), by Affliction name: `approved`, `fudge`, `circumstance`, `dois`, `amount`, `potency`. Emptied when the turn starts and when it passes to someone else — not while a turn given back goes on (*Back A Turn*). |
| `started_tick` / `upkeep_tick` / `ended_tick` | integer or null | The Time Tick (counted from the start of Combat, `elapsed_time_ticks`) in which the Combatant's turn was last started, its turn upkeep last ran, and its turn was last ended. What the start and the end of a turn do happens once a Time Tick (*Start Turn* → Once a turn). Cleared at *Start Combat*. |
| `main_actions_remaining` | integer | Main Actions the Combatant has left this turn. `-1` before the Combatant's first turn; set to `Main Actions Per Turn` ({{Main Actions Per Turn}}) when the turn begins, or to fewer while a Condition limits them (*Conditions on a turn*); decremented by a committed Attack / Move / Cast / Item, and by a Special whose activation is a Main Action (Bardic Inspiration); set to 0 by *Maintain Long Cast*. The cap is enforced for every Combatant, the Game Master's included: a Main Action with none left is refused (`No Main Actions left`), the full round attack aside. The Game Master grants more by hand (*Set Main Actions Remaining*). *Maintain Long Cast* alone asks for them. |
| `weapon_attacks_only` | boolean | Full round attack: `true` when the Combatant's turn begins with all its Main Actions (a Condition that limits them leaves no full round attack — *Conditions on a turn*); set `false` by any committed Main Action other than a weapon attack — a Move (except by a Creature with Pounce), a Main-action Cast, an Item, a Main-action Special, a spell's strike (Spiritual Weapon), End Rage. Bonus, Reaction and Free actions leave it, a spell's free attack among them. While `true`, weapon attacks may continue past the two Main Actions, limited only by the Combat Pool. Abilities marked `requires_weapon_attacks_only` (Reckless Attacks) add their Combat Pool dice only while it is `true`; once those extra dice are spent, only weapon attacks are left that turn. |
| `rend_held` | object or null | Rend: a first Claw hit waiting for the second — `target_id`, `damage` (after its reductions), `threshold`, `dtype`, `bleed` (the weapon's constant) and `poison_name`, `extra_resilience`. Cleared when it lands (*Rend*). |
| `rend_round` | integer or null | The Round Rend was last used in: once per Round. |
| `time_tick_schedule` | list of integer | Time Ticks within a Round on which this Combatant acts. Recomputed when Time Ticks Per Round changes. |
| `ready_draw` | string or null | The piece the Combatant holds ready — ammunition, or a thrown weapon, drawn in advance (*Draw*). Kept across turns until an attack uses it. Cleared at *Start Combat*. |
| `thrown` | list of string | The thrown weapons that have left the Combatant's hand in this Combat (*Draw*). Emptied at *Start Combat*. |
| `luck_points` | integer | Per-Combatant Luck Points. Cleared when this Combatant's next turn starts — or comes round, for the Dead, whose turn is passed over (*Apply Per-Turn Setup*). |
| `concentration` | list of Concentration Entry | Channeled spells the Combatant is currently holding. |
| `casting` | list of Casting Entry | Long Casts the Combatant is currently performing. |
| `drawn` | list of `{ spell_name, lines, critical }` | What the Combatant's Spells drew on their Roll Tables, one entry per Spell, each line one draw as it reads (*Roll Tables of a Spell*); `critical` is true when the casting check was a Critical (*A Critical*), and absent otherwise. Kept until the Game Master clears it. |

### Concentration Entry

One entry per cast of a Channeled spell a Combatant currently holds. A Spell channeled by hand (`fire` / `maintain`) may be held more than once: each cast has an entry of its own (*Channel a held Spell*).

| Field | Type | Description |
|---|---|---|
| `id` | integer | The cast's own number: unique in the Encounter and never used again (the State keeps the next one as `next_cast_id`). A channel is asked for by it. |
| `spell_name` | string | Display name. Combat does not interpret it. |
| `source` | string | Opaque domain reference handed back when Combat needs the source domain to tear down the effect. For a Spell channeled by hand it names the cast as well as the Spell and its caster (`…@<caster>#<id>`), so one cast's Effects are told from another's. |
| `targets` | list of Combat IDs | The Combatants the cast acted on: whom a channel that rolls a check acts on again (*Channel a held Spell*). Absent on an entry begun without them. |
| `zones` | list of strings | The Source IDs of the Zones this cast placed (*Area Spells place a Zone*), kept as they are placed (*Note Cast Zone*): the ones *End Concentration* removes. Absent on an entry that keeps none (a Special), which takes every Zone of its Spell by its caster. |
| `spell_tier` | integer | The cast spell's tier. Used in the Concentration Save penalty formula. |
| `cast_skill` | string | The skill the spell was cast with. The Concentration Saving Throw uses this skill. |
| `mode` | enum | Channel Mode mirrored from the Ability — `fire`, `maintain`, or `auto`. |
| `channeled_this_turn` | boolean | True once the Combatant has spent a Main Action channeling this entry on their current turn. Reset to false at the start of each of the Combatant's turns. End-of-turn check ends any entry where this is still false (auto-mode is exempt). |
| `saves` | list of `{ id, outcome, margin, fumbled, critical }` | An aimed cone only (*An aimed cone*): the Save each creature has rolled against this cast — its Combat ID, the Save's outcome, the margin, the Save's Successes less the casting check's (saved when it reaches the Default Success Threshold), `fumbled`, true on a failed Save whose own Roll fumbled and absent otherwise, and `critical`, true on a Save that was a Critical (*A Critical*) and absent otherwise. Absent on any other Spell. |

### Casting Entry

One entry per Long Cast a Combatant is currently performing (*Long Cast*, under Operations). Tracked separately from Concentration Entries (which are for Channeled spells already in effect). An entry is counted in the caster's own turns (`turns_remaining`) or on the clock (`ends_on_round`), never both. Once its time is up the entry is **ready**. Ready or not, it lasts only while its caster keeps the cast up (*Long Cast → Maintaining*).

| Field | Type | Description |
|---|---|---|
| `spell_name` | string | Display name. Combat does not interpret it. |
| `source` | string | Opaque domain reference handed back when Combat needs the source domain to resolve or cancel the cast. |
| `spell_tier` | integer | The cast spell's tier. Used in the Concentration Save penalty formula. |
| `cast_skill` | string | The skill the spell is being cast with. Used by the Concentration Saving Throw. |
| `turns_remaining` | integer | A cast counted in turns: how many of the caster's turns, the one it is in among them, still have to end before the cast is ready. At 0 it is ready. |
| `ends_on_round` | integer | A cast on the clock: the absolute Round (`day_index × Rounds Per Day + round_of_day`) from which it is ready. |
| `time` | map | The casting time as it was settled at the cast: `unit` (`turns` / `minutes`), `amount`, and for a random time its `dice` and the values `rolled`. For the panels; Combat counts by the two fields above. |
| `committed_this_turn` | boolean | True once the Combatant's turn is given to the cast: *Begin Long Cast* sets it for the turn the cast is begun in, *Maintain Long Cast* for a turn after it. *Start Turn* and per-turn cleanup clear it. The End-of-turn cast check cancels a cast for which it is false. |

### Granted Action

| Field | Type | Description |
|---|---|---|
| `combatant_id` | integer | The Combatant the action is granted to. |
| `name` | string | Display name. |
| `source` | string | Display label for the source — e.g. the granting spell's name. Used for UI surfacing. |
| `category` | enum | `main` \| `bonus` \| `free` \| `reaction`. |
| `eligible_targets` | list of Combat ID | Restricts which Combatants may be targeted. Empty list means no restriction (Combat presents the full Combatant roster). |
| `reaction_to` | (Combat ID, action name) or null | For `reaction` category only. Identifies the Main Action that granted this Reaction allowance. |
| `callback` | opaque | Invoked by Combat when the action is chosen. Combat does not interpret the callback's payload. |

### Combat State

| Field | Type | Description |
|---|---|---|
| `time_ticks_per_round` | integer or null | `null` when no Combat is active. |
| `time_tick` | integer or null | Current Time Tick within the Round, in the range `1..time_ticks_per_round`. `null` when no Combat is active. |
| `combat_anchor` | Chronicle Timestamp or null | The Timestamp captured at *Start Combat*. `null` when no Combat is active. |
| `elapsed_time_ticks` | integer | Cumulative Time Ticks completed since *Start Combat*. Used for the Stale Combat check. Reset to 0 at *Start Combat*. |
| `acting_combatant_id` | integer or null | Combat ID of the Combatant whose turn it currently is. `null` when no Combat is active. Storing the Combat ID rather than a list index keeps the pointer stable across mid-Time Tick list reorderings (add/remove Combatant). |
| `ended_turns` | list of Combat ID | The Combatants whose turns have ended, oldest first: the last {{Turns Kept}} (*Back A Turn*). Emptied at *Start Combat* and *End Combat*. |
| `turn_returns` | list of `{ id, started }` | Who waits while a turn given back goes on (*Back A Turn*), the last to wait at the end: the Combat ID that was acting, null when nobody was, and whether its turn was started. Emptied at *Start Combat* and *End Combat*. |
| `combatants` | list of Combatant | |
| `granted_actions` | list of Granted Action | |
| `area_saves` | list of `{ id, combatant_id, zone, trigger, approved, fudge, circumstance, result }` | The Saves Zones have asked (*Area Saves*); `result`, in words, once one has landed. |
| `dm_luck_points` | integer | Cleared only at *End Combat*. |
| `excluded_pcs` | list of Creature ID | PCs the consuming project should **not** auto-add to this Combat at render time. See *Player Characters always belong in active Combat* under *Start Combat*. Persisted across End/Start cycles so "Pippin is sitting this session out" survives between fights. Mutated via *Set PC Exclusions*. Excluded PCs are absent from `combatants` entirely (they are not Combatants — the list is the source of truth for "currently in this fight"). |
| `phase` | one of `combat`, `looting`, `traveling`, `social`, `downtime` | The Encounter Phase — a DM-set view selector for the consuming project's Encounter page. It is **independent of the Combat state machine**: setting the Phase does not start or stop Combat, and *Start Combat* / *End Combat* do not change the Phase. Mutated via *Set Phase*. Defaults to `downtime`. |

## Public entry points

These are the operations other domains call. Function names below are conceptual labels; implementations choose the actual symbols.

### Start Combat

Inputs: a list of Creature IDs (and optional name overrides).

Behavior:
1. Read the current Timestamp from Chronicle and store as Combat Anchor.
2. Allocate Combat IDs and create one Combatant per input. Each Combatant starts with empty `initiative_string`.
3. Compute Time Ticks Per Round = `max(Turns Per Round[tier])` across the Combatants (read each Tier through `creature_lookup`).
4. Compute each Combatant's Time Tick Schedule.
5. Reset `time_tick` to 1; `elapsed_time_ticks` to 0; `acting_combatant_id` to null; `ended_turns` and `turn_returns` to empty; `dm_luck_points` to 0; per-Combatant `luck_points` to 0, `concentration` to empty. `casting` is left as it is: a Long Cast goes on into the fight. Each Combatant's Combat Pool starts **empty** (`combat_pool_spent` is set to the full pool size); the pool refills when the Combatant's turn is started (*Start Turn*).
6. Persist.

#### Player Characters always belong in active Combat

Player Characters — Creatures whose `tags` include `player_character` — are part of every active Combat by rule, **except** PCs whose Creature ID appears in `excluded_pcs`. The consuming project enforces this at Combat-page render time: any PC missing from the Combatant roster and absent from `excluded_pcs` is added via *Add Combatant* before the page renders. The DM does not have to add PCs manually; the only PCs left out are those the DM has explicitly excluded (typically because the player is sitting out the session). This means the Encounter domain itself doesn't gate or filter PCs at *Start Combat* time; the rule lives in the consuming page layer so the Encounter module stays group-agnostic.

`excluded_pcs` persists across End/Start cycles — a player sitting out one fight is presumed to be sitting out the next fight as well, until the DM toggles them back on. Mutate the list with *Set PC Exclusions*.

A future variant of *Start Combat* may take this rule directly. Until then, callers either pass PC IDs explicitly or rely on the consuming project's render-time reconciliation.

Rolling Initiative is not part of *Start Combat*. The caller follows up with *Seed Initiative* (below), or with *Reroll Initiative* to set the strings at once.

Returns: the resulting Combat State.

### End Combat

Inputs: none.

Behavior:
1. Clear the Combat-mode fields — `time_ticks_per_round`, `time_tick`, `combat_anchor`, `elapsed_time_ticks`, `acting_combatant_id`, `ended_turns`, `turn_returns`, `granted_actions`, `area_saves`, `dm_luck_points` — and reset each Combatant's `initiative_string`: the Initiative order is gone (Initiative is per-fight).
2. **Refill every Combat Pool**: each Combatant's `combat_pool_spent` becomes 0.
3. **Leave the Combatant roster in place.** The defeated enemies remain as Combatants so the consuming project can loot and clear them afterward (Crimson Steel does this through the *Looting* Phase and the post-combat creatures stub — see `../ui/equipment_post_combat_creatures_stub.md`). Combat itself neither removes nor loots Creatures.
4. Persist.

Concentration Entries are **not** terminated by End Combat — a caster may continue holding a spell into the post-combat window. They become subject to the wider system's out-of-combat handling, which is out of scope here. A Casting Entry on the clock goes on as well; one counted in turns is ready at once (`turns_remaining` 0), since no turn is left to count it by — its caster finishes it out of Combat.

### Set Phase

Inputs: a Phase — one of `combat`, `looting`, `traveling`, `social`, `downtime`.

Behavior: set the Encounter `phase` (ignoring an unrecognized value, leaving the current Phase in place) and persist. The Phase is a pure view selector for the consuming project's Encounter page — it does **not** start or stop Combat, touch the roster, or change any other state. Likewise *Start Combat* / *End Combat* leave the Phase untouched; the two concerns are independent.

Returns: the Phase in effect after the call.

### Add Combatant

Inputs: Creature ID, optional name override.

Behavior: Allocate a Combat ID one past the current maximum, create the Combatant with empty `initiative_string`, recompute Time Ticks Per Round (the new Combatant's Tier may raise it). If Time Ticks Per Round changed, recompute every Combatant's Time Tick Schedule. Persist.

A Combatant added while Combat is active is **joining**: it has no turn (it is left out of the Acting Combatants) until the current Round ends. When the last Combatant of the Round ends their turn (*Advance Time Tick* wraps to Time Tick 1), every joining Combatant rolls Initiative, unseen (*Reroll Initiative* in `missing_only` mode), and takes its place in the order. Outside Combat a new Combatant simply waits for the next fight's roll.

### Remove Combatant

Inputs: Combat ID.

Behavior: Drop the Combatant from the list. Recompute Time Ticks Per Round; if it dropped, recompute every remaining Combatant's Time Tick Schedule and clamp `time_tick` to the new range if needed. Clear any Granted Actions that referenced the removed Combatant as actor or eligible target. Notify each of the removed Combatant's Concentration sources that the spell has ended; notify each of their Casting sources via *Cancel Long Cast* with `reason: caller`. If `acting_combatant_id` matched the removed Combatant, set it to null (the caller is expected to call *Advance Turn* to find the next one). Take the Combatant off `ended_turns` (*Back A Turn*). Persist.

*Remove Combatant* only removes the Combatant from this Combat — the underlying Creature record is untouched. Deleting the Creature itself (e.g., when cleaning up a spawned enemy after looting) is Creatures' *Delete Creature*; the consuming loot stub composes the two in sequence.

### Set PC Exclusions

Inputs: a list of PC Creature IDs (the new exclusion set; replaces any existing list).

Behavior:
1. Validate every supplied ID resolves to a PC (`tags` includes `player_character`) via `creature_lookup`. Reject the call if any ID does not.
2. Replace `excluded_pcs` with the supplied list.
3. If a Combat is currently active: for every newly-excluded PC that has a Combatant in the current roster, call *Remove Combatant* on it. The consuming project's render-time reconciliation handles re-adding newly-unexcluded PCs on the next render.
4. Persist.

Returns: nothing.

The DM typically calls this through the Initiative stub's per-PC inclusion toggle. The list survives *End Combat* — it represents an out-of-combat scheduling concern (which players are present this session), not an in-combat state.

### Reroll Initiative

Inputs:
- `luck_insight` — optional map from Combat ID to `(luck, insight)`. Combat IDs not present in the map roll with no Luck or Insight applied.
- `prerolled_initiatives` — optional map from Combat ID to Initiative String. Combat IDs present in the map skip the random roll entirely; their `initiative_string` is set to the supplied value. The map may include any subset of Combatants — including none, in which case every Combatant rolls normally.
- `missing_only` — optional boolean, default false. When true, only Combatants whose `initiative_string` is currently empty are considered for rolling. Combatants with an existing `initiative_string` are left untouched (unless they appear in `prerolled_initiatives`, which always takes precedence).

Behavior: For each Combatant selected by the parameters above:
1. If the Combat ID is in `prerolled_initiatives`, set `initiative_string` to the supplied value and skip the roll.
2. Otherwise compute initiative dice count = `floor(Initiative Attribute / Initiative Divisor)` (read through `creature_lookup`).
3. Call Dice Resolution's *Resolve a Roll without a Target Number* with `dice_count` set; apply this Combatant's Initiative Luck and Initiative Insight from the `luck_insight` map (see Operations); store the resulting Dice Result String as `initiative_string`. A Feat's raise (Feats' *Effects*, `initiative`) is applied to the rolled dice before Luck and Insight.
4. Persist.

Common call patterns:
- Bulk roll at encounter start: no `prerolled_initiatives`, `missing_only = false` — every Combatant rolls.
- After *Add Combatant*: no `prerolled_initiatives`, `missing_only = true` — only the new Combatants (whose `initiative_string` is empty) roll.
- DM-set initiative: pass `prerolled_initiatives` mapping the relevant Combat IDs to the desired strings.

### Seed Initiative

Inputs: `places` — optional map from Combat ID to a place in the turn order (1 = first), the Game Master's fudge.

Behavior:
1. Roll every Combatant's Initiative dice as *Reroll Initiative* does (a Feat's raise included), but **hold it back**: store it as `initiative_preroll` and leave `initiative_string` empty.
2. With `places`, change the rolls first (*Fudged Initiative*, below).
3. Persist.

While any held-back roll is not shown, Initiative is **pending** and there is no Acting Combatant. *Show Initiative* (for some Combat IDs, or all) copies each one's `initiative_preroll` into `initiative_string` and returns the die values, so a tablet throws exactly those dice. Luck, Insight and anything else that changes Initiative apply after, and may move a fudged Combatant from its place.

#### Rolling Initiative

At Start Combat the consuming project seeds Initiative, then asks each player who plays a Player Character on a tablet to roll (a **Roll Initiative** card). Their own roll is shown on their tablet only. Once every one of them has rolled, the rest are shown at once. The Game Master may show all the rest at any time (**Roll All**). With no tablet player, everything is shown at Start Combat. Every roll then stays on every screen until the Game Master starts the fight (**Start Combat**): only then is there a first Acting Combatant, whose turn waits for *Start Turn*.

#### Fudged Initiative

The Game Master may pick a place in the turn order for any Combatant before Combat starts. Every Combatant is rolled, fudged ones included. Then the target order is built: each fudged Combatant at its place (two asking for the same place: the second takes the nearest free one), the others in the order they rolled. Each fudged Combatant's dice are changed, fewest dice first (then the smallest change in total), until its Initiative String falls strictly between its neighbours'. The others' rolls are not changed.

### Advance Turn

Inputs: none.

Behavior:
1. If the outgoing Combatant's turn was never started, *Start Turn* runs for it first: a turn ended before it was started still happens to its Creature. Then apply Per-Turn Cleanup to the Combatant identified by `acting_combatant_id` (the Combatant whose turn just ended) — unless its turn was ended already in this Time Tick (`ended_tick`): a turn the Game Master stepped back to is not ended twice. Nor is a turn that was given back (*Back A Turn* → Ending a turn given back), which also takes the place of steps 2–5. Either way the outgoing Combatant is added to `ended_turns`.
2. Compute the Acting Combatants for the current Time Tick — every Combatant whose `time_tick_schedule` contains the current Time Tick (a joining Combatant excepted: *Add Combatant*), sorted by `initiative_string` ASCII-descending (a string that another one starts with comes after it: `865` before `86`; `Initiative.sort_string`), then by Combat ID. Combatants who have not rolled Initiative (empty `initiative_string`) sort **last**, so the turn order matches the Combat Tracker's display order — the bottom row is the last to act, and ending its turn rolls the Round over.
3. Find the outgoing Acting Combatant's position in that list and pick the next entry as the new `acting_combatant_id`. If the move falls off the end of the list, call *Advance Time Tick* and pick the first Acting Combatant of the new Time Tick.
4. **Pass over the Dead.** Before settling on a new `acting_combatant_id`, query *Creature Is Dead?*. If it returns true, *Apply Per-Turn Setup* runs for that Combatant — what lasts until the start of its next turn (its Luck Points) ends there — and steps 2–3 repeat to find the next one. A Combatant that cannot act (Dying, paralyzed, unconscious) is **skipped**: its turn is started and ended in one step, as *Automate Turn* does, and steps 2–3 repeat to find the next one. It is not skipped, and the turn stops on it, when it owes an Affliction Save this Round, when a Condition it carries offers a Target Escape Save (`../abilities/abilities_design.md`), or when the upkeep of that start leaves it able to act. Every other Combatant keeps its turn.
5. The turn passes to the new Acting Combatant as *Start Turn* → Once a turn says: *Start Turn* runs for it at once when it owes no Affliction Save this Round, and it waits for *Start Turn* otherwise, unless it was started already in this Time Tick.
6. Persist.

Acting Combatants is an internal computation, not a public entry point — callers don't need to enumerate the list; they query the Acting Combatant directly via `acting_combatant_id`.

### Start Turn

Inputs: a Combat ID.

A turn starts by itself as it passes to a Combatant — at the top of the order when Combat starts, through *Advance Turn*, or when the Game Master names the Acting Combatant by hand — unless the Combatant owes an Affliction Save this Round or a Free Save. Then the turn waits: its Combat Pool is left as it was, it has no Main Actions, and nothing is offered to it until every Save is handled (*Saves at the start of a turn*). No Save is rolled before the Game Master has set its modifiers. The Game Master then starts the turn. Naming the Combatant that is already acting changes nothing.

**Once a turn.** What the start of a turn does happens once for each turn. When the Game Master steps back to a Combatant that has already acted in this Time Tick (`started_tick`), its turn goes on as it was left — its Combat Pool and Main Actions as they stood — and nothing asks for *Start Turn*. A Combatant that has not acted yet in this Time Tick has its turn started, by itself or after its Saves as above, however the turn reached it. So has one that was passed over in this Time Tick and is then given the turn, but its upkeep is not run again (`upkeep_tick`). The same holds for the end of a turn (*Advance Turn*, step 1).

Behavior, for the Acting Combatant whose turn has not been started (anyone else: nothing happens):
1. Land each Affliction Save and Free Save the Combatant owes this Round (*Saves at the start of a turn*): the ones rolled beforehand as the Game Master left them, the rest rolled now. Empty `turn_saves`. Set `turn_started = true` and `started_tick`.
2. Refill the Combat Pool (`combat_pool_spent = 0`).
3. *Apply Per-Turn Setup*: the Luck Points end here.
4. Reset `committed_this_turn` on its Casting Entries.
5. Run the turn upkeep (*Conditions on a turn*), unless it has run already for this turn (`upkeep_done`).
6. **Shock.** Call Conditions' *Consume Shock* with the size of the pool (*Get Combat Pool*) and add what it returns to `combat_pool_spent`: the turn starts that many dice short, and Shock the pool could not cover stays for the next turn. It comes after the upkeep, so an Effect that has just run out no longer shrinks the pool it is measured against.
7. Grant the Main Actions.
8. Run *End Channels And Casts Of Those Who Cannot Act*: the upkeep can drop the Combatant whose turn it is.
9. Persist.

**Saves are rolled at the start of the turn.** The Affliction Saves the Combatant owes this Round (*Affliction scheduling*) — a Bleeding save — are rolled while the turn waits to be started, and land when it starts. Only a Free Save that says so is made at the end of the turn (*Saves at the end of a turn*). A Save that takes an action to make (*Break Free*) is the Combatant's own, on its turn.

### Saves at the start of a turn

While a turn waits to be started, the Game Master is shown each Affliction Save its Combatant owes this Round: the Affliction, the Save, its dice and Target Number, and the Affliction's Potency.

- **Each Save is rolled by its own Creature.** The Game Master rolls a Non-Player Character's Saves, and those of a Player Character with no tablet, one at a time or all at once. These are rolled without dice on anyone's screen and are never shown to the players.
- **A player rolls their own.** A Player Character's Saves go to that player's tablet. They are rolled like any other check: the Game Master approves each Roll first, with a fudge and the Roll's Circumstance if they want either, and the dice are thrown for every player to see. The player may instead have all of them rolled without dice, for nobody to watch; so may the Game Master, for them.
- **A rolled Save lands when the turn starts.** Rolling works out what the Save does — the Magnitude of the Affliction's effect (its damage) and the Potency the Affliction is left at — and keeps it on the Combatant (`turn_saves`). The Game Master may change either number until the turn starts. *Start Turn* then applies each Save with the numbers as they stand, through Conditions' *Resolve Affliction*: an effect of 0 does nothing, a Potency of 0 ends the Affliction. A Save nobody rolled is rolled then.
- **Once every Save is rolled the turn can be started.** Until then the Game Master is offered to roll them, or to automate the turn (*Automate Turn*), which needs nothing more from anyone.
- A roll is forgotten when the turn passes to another Combatant before it was started. A turn given back meanwhile (*Back A Turn*) is not that: the rolls are kept.

**Old states.** A Combat saved before this rule has no `turn_started`: its turns count as started.

#### Free Saves

A Condition laid by a Spell whose `target_escape_save` is a free action is saved against at the start of each of its Creature's turns, along with the Afflictions and under the same rules: who rolls it, the Game Master's approval, and landing when the turn starts.

- **Due** at the start of every turn the Creature takes while the Condition lasts, the first being its next turn after the cast. Each is made once a turn. Outside Combat none is rolled.
- **One Save per Spell**, however many Conditions the Spell laid.
- **The Roll** is the named Save at its Dice Cap, with the modifiers of an Affliction's Save: the Creature's own and its Inherent Bonus, less the caster's Inherent Bonus. Those of the Conditions the Save ends are left out (`../conditions/conditions_design.md` → *Conditions*); a Turn Save is against its damage, so it keeps them. The casting check does not oppose it, and there is no Potency.
- **A made Save** reaches the Default Success Threshold and ends every Condition the Spell laid, or those its `ends` names (`on_success: step_down`: moves each one step down its ladder; `end_of_turn`: each lasts until the end of this turn, and is not saved against again). Otherwise they stay. The Game Master may change which of the two it is until the turn starts.
- It is kept in `turn_saves` under `free_save_<source>`: `amount` 1 when the Conditions stay, 0 when they end, and no `potency`.
- **A Turn Save** (`../abilities/abilities_design.md` → *Turn Save*) is rolled the same way, beside them. It ends nothing: a failed one costs its Creature the damage, less its damage reduction and Tier Mismatch. `amount` is 1 when the damage is taken, 0 when not.
- Any other damage a Spell repeats until the Save is made is dealt by the Game Master.

#### Saves at the end of a turn

A Free Save whose `target_escape_save` has `when: end of turn` (Fear) is made at the end of each of its Creature's turns instead, the turn the Condition was laid in included when it is the Creature's own.

- **The turn waits to end.** Ending the turn of a Combatant that owes one sets `turn_ending`: the turn is over and offers no action, but has not passed on. The Saves are rolled, approved and changed as those at the start of a turn are, and kept in `turn_saves`. They land when the Game Master ends the turn, before *Advance Turn* and so before its Per-Turn Cleanup counts a turn off.
- A Condition stepped down keeps the turns it had left and is saved against again at the end of the next turn.
- *Automate Turn* rolls them too, and waits for nothing.
- A turn given back (*Back A Turn*) or stepped back to has had its end: it owes none a second time.

### Automate Turn

Inputs: none.

For a Combatant that does nothing with its turn — one that is incapacitated, most often. In one step the Acting Combatant's turn, not yet started, is started as *Start Turn* does (its Saves rolled, or landed as they were left; its upkeep run) and ended as *Advance Turn* does. Nothing is rolled in the open, and nothing more is asked of the Game Master. *Advance Turn* passes a Combatant that cannot act this way by itself (step 4); the Game Master uses it for one whose turn stopped, such as a Combatant with Saves due and nothing else to do. A turn that has been started is not automated: it is ended.

**Ending a turn.** A turn is ended only once it has been started: until then the Game Master is offered *Start Turn* and *Automate Turn*, and no way to end the turn.

### Back A Turn

Inputs: none.

For an *Advance Turn* made by mistake. The Game Master gives the turn back to the Combatant whose turn ended last, with its Main Actions, so it can go on acting. Whose turn it is and those Main Actions are all that changes: nothing is undone, neither what any Creature has done nor what the *Advance Turn* did, however soon it is pressed.

**Whose turn.** `ended_turns` lists the Combatants whose turns have ended, oldest first: each *Advance Turn* adds the outgoing Combatant, and only the last {{Turns Kept}} are held. *Back A Turn* gives the turn to the last one listed and takes it off the list, so doing it again goes back one turn more. With the list empty there is no turn to give back.

**Giving it back.** There is no turn to give back to a Combatant that is dead (*Creature Is Dead?*), nor to one whose next turn is under way already — it is the Acting Combatant with its turn started, or it waits in `turn_returns` with its turn started — since it is acting as it is. Otherwise:
1. Take the Combatant off `ended_turns`.
2. Add the Acting Combatant to the end of `turn_returns`, with whether its turn was started (null when nobody was acting).
3. `acting_combatant_id` = the Combatant given the turn; its `turn_started` = true. Its Main Actions are granted anew: as many as a turn gives it now (*Conditions on a turn*), whatever it had spent. Its Combat Pool and everything else stand as they are: no dice are refilled, a full round attack it had ended stays ended, and no *Start Turn* is asked.
4. Persist.

What that turn's *Advance Turn* ended stays ended — a Concentration that was not channeled, a cast that was not kept up — and a Time Tick or Round that passed with it has passed.

**Ending a turn given back.** While `turn_returns` is not empty the Acting Combatant's turn is one given back, and *Advance Turn* does not end it a second time: no Per-Turn Cleanup runs, so nothing ends or counts down again, and no Time Tick passes. A Rend held since then lands (*Rend*), and `channeled_this_turn` and `committed_this_turn` are cleared. The Combatant goes on `ended_turns` again. The turn then returns to the last entry of `turn_returns`, taken off it, with its turn as it was left: under way if it had been started; waiting for *Start Turn* if not, the Saves already rolled for it kept (`turn_saves`). One that has left the Combat is skipped. One that has died is passed over for the entry before it, and *Apply Per-Turn Setup* runs for it as in *Advance Turn* step 4 when its turn had not been started. When no entry is left, steps 2–5 of *Advance Turn* find the next Combatant, counting from the last one passed over — or, when none was, from the Combatant whose turn just ended.

**Forgotten.** *Start Combat* and *End Combat* empty `ended_turns` and `turn_returns`. The Game Master naming another Acting Combatant by hand (*Start Turn* → Once a turn) empties `turn_returns`: the turn order carries on from the Combatant named. *Remove Combatant* takes the Combatant off `ended_turns`.

### Turns Before

Input: Combat ID.

Returns: the Combat IDs whose turns come before that Combatant's next one, in order, starting with the Acting Combatant. These are the turns *Advance Turn* would step through: the rest of the current Time Tick's Acting Combatants, then each following Time Tick's, on into the next Round. While a turn given back goes on (*Back A Turn*), the Combatants waiting in `turn_returns` come right after the Acting Combatant, the last to wait first, and the order carries on from the last of them. The Dead are left out, as *Advance Turn* passes over them. A Combatant with more than one turn in that stretch appears once per turn. Empty on the Combatant's own turn. Null when there is no Acting Combatant, or the Combatant has no turn scheduled.

A read: nothing changes.

### Advance Time Tick

Inputs: none.

Behavior: Increment `time_tick` by 1 and `elapsed_time_ticks` by 1. If the new `time_tick` exceeds Time Ticks Per Round, reset `time_tick` to 1 and call Chronicle's *Advance current Timestamp* with `rounds = 1` — Chronicle handles Day rollover. When `time_tick` resets to 1, also apply *Apply Per-Round Cleanup*. Set `acting_combatant_id` to the first Acting Combatant of the new Time Tick (highest Initiative String, Combat ID tie-breaker). Persist.

### Is Stale?

Inputs: none.

Returns: boolean. True iff `combat_anchor` is non-null and Chronicle's Current Round ≠ `combat_anchor.round_of_day + floor(elapsed_time_ticks / Time Ticks Per Round)` (mod Rounds Per Day, with Day rollover handled). Used by stub-layer UIs to flag drift; takes no corrective action.

### Get Combat Pool

Input: Combat ID.

Returns: the Combatant's Combat Pool size (computed on demand from the underlying Creature's stats — never persisted). See *Combat Pool Computation* in Operations.

### Spend Combat Pool

Inputs: Combat ID, integer `amount`.

Behavior: Increment the Combatant's `combat_pool_spent` by `amount`. Refuses negative amounts and amounts that would push `combat_pool_spent` above *Get Combat Pool* (returns an error sentinel; persistence does not happen). The pool **remaining** value the UI shows is computed on demand as `Get Combat Pool − combat_pool_spent`, never below 0: Major damage can shrink the pool under what was already spent. An `amount` of 0 is always accepted.

Returns: the new remaining value, or an error sentinel.

### Reset Combat Pool

Input: Combat ID.

Behavior: Set the Combatant's `combat_pool_spent` to 0 — refilling the pool. Invoked when a Combatant's turn is started (*Start Turn*); also exposed for explicit calls. Implementations that need to report the resulting "remaining" value compute it as *Get Combat Pool*.

### Set Combat Pool Remaining

Inputs: a Combat ID, the dice that are left.

Behavior: The Game Master sets what is left of a Combat Pool by hand. The value is held between 0 and *Get Combat Pool*; `combat_pool_spent` becomes the pool less that value. Persist.

### Set Main Actions Remaining

Inputs: a Combat ID, the Main Actions that are left.

Behavior: The Game Master sets by hand the Main Actions a Combatant has left in the turn under way: `main_actions_remaining` becomes that value, never below 0. It may be more than a turn gives. The full round attack (`weapon_attacks_only`) is left as it stands. Persist.

Offered only for the Acting Combatant once its turn has been started: nobody else has Main Actions to set, and *Start Turn* sets them afresh.

### Draw

A ranged weapon attacks with something in hand: its **ammunition** (an arrow, a bolt, a sling stone) or, for a thrown weapon, the weapon itself. Taking it in hand is a Draw and costs the `Draw Cost` ({{Draw Cost}}) in Combat Pool dice.

- **Which weapons draw.** Every weapon of the Ranged Category. One with the `thrown` Tag draws itself; any other draws its ammunition (its `ammo_type`), and weapons that take the same ammunition share it — an arrow drawn suits either bow. Melee weapons (one with the `thrown` Tag included) and natural weapons draw nothing.
- **With the attack.** An attack with a weapon whose piece is not in hand draws it as part of the attack: the Draw Cost is added to the weapon's Speed, so the attack costs `Speed + Draw Cost + dice`.
- **Dice held back.** A Feat may let a melee attack hold dice back for damage (Feats' *Effects*, `power_attack`). They are added to the attack's Speed, so the attack costs what it would have with every die rolled: `Speed + dice held back + dice rolled`.
- **A Feat** may lower the Draw Cost of a kind of piece for its Creature (Feats' *Effects*, `draw`); a cost of 0 spends nothing.
- **In advance.** Draw is also a Free Action, on the Combatant's own turn only, at the same Draw Cost. The piece is then **held ready** and stays so across turns until an attack uses it. Only one piece is held ready: drawing another puts the first away.
- **A thrown weapon begins in hand.** From *Start Combat* until it is first thrown it needs no Draw. After that each throw needs one.
- **An attack uses the piece.** A committed attack with a weapon that draws leaves nothing held ready — the piece held ready was used, or the one drawn for the attack replaced it. The one exception is a thrown weapon thrown from the hand it began in: nothing was drawn, so a piece held ready stays.

Combat does not count ammunition or thrown weapons; the GM tracks what is left.

Inputs: Combat ID, the piece to draw.

Behavior: refuses a piece that is already in hand, and a Combatant whose Combat Pool cannot pay the Draw Cost; neither spends anything. Otherwise spends the Draw Cost and records the piece as the one held ready (`ready_draw`).

Returns: the dice spent and the Combat Pool remaining, or an error.

### Sheathed and drawn weapons

A carried weapon is **sheathed** or **drawn**, each weapon on its own; a sheathed weapon is still equipped. Nothing changes it but the Creature: the start of a Combat does not.

- **A sheathed weapon cannot attack** (nor parry): it is drawn first. Natural weapons and Unarmed are never sheathed.
- **Draw** one weapon: the `Draw Weapon Action` ({{Draw Weapon Action}}). **Sheathe weapons** puts every drawn weapon away at once: the `Sheathe Weapons Action` ({{Sheathe Weapons Action}}). A Feat or Ability may change either for its Creature. Out of combat neither takes an action.
- **Weapons start sheathed**, and unequipping one sheathes it.
- **Ammunition is separate.** A drawn bow still draws its arrow (*Draw*); a sheathed bow cannot shoot.
- **As the phase leaves combat** each Creature with a drawn weapon is asked *Sheathe your weapons?*: **Sheathe** puts them all away, **Keep drawn** leaves them. The question stays until answered, and a new Combat drops it.

Stored on the inventory Stack (`drawn: true`). The asked Creatures are kept on the Encounter (`sheathe_asked`).

### Break Free

A Creature that is held, frozen or pinned may spend a Main Action on an Athletics or Acrobatics check, whichever is better, to break free: `Break Free Successes` ({{Break Free Successes}}) Successes free it. The Effect Names it applies to are those the Conditions catalog marks `break_free`; the mark also says what breaking free leaves behind — held leaves nothing, pinned leaves held, frozen leaves hampered.

- **The check** is the better of the Creature's Athletics and Acrobatics Rolls, each with the Creature's own Condition Modifiers on checks of that Skill's Attribute and on ability checks, held's left out: held penalizes every other Strength and Dexterity check, never a Break Free. Better is the higher bonus on the Roll, then the higher Prowess, then Athletics.
- **Its dice** are chosen like any Main Action's — from the Main Action Minimum ({{Main Action Minimum}}) up to that Skill's Dice Cap — and paid from the Combat Pool: a die each, and never less than the Main Action Minimum. Luck may be spent on the check as on any other.
- **Which Condition.** One Break Free ends one Condition: the one that leaves the Creature no other action first (*Conditions on a turn → Break free only*), then by name.
- **What is left** takes the turn count the Condition still had; a Condition with no turn count leaves one without.
- **A Main Action either way.** Freed or not, the Break Free spends a Main Action and ends the full round attack.

Inputs: Combat ID, the dice the check was rolled with, its Successes; optionally the Combat Pool figure to spend instead of the dice's cost (the Game Master's own), and the Luck spent on the check.

Behavior: refuses a Combatant that carries nothing to break free of, and one whose Combat Pool cannot pay the cost; neither spends anything. Otherwise spends the cost (*Spend Combat Pool*), the Luck spent on the check (from its giver's Luck Points, or the DM Luck Points) and the Main Action; when the Successes reach `Break Free Successes`, removes the Condition (Conditions' *Remove Effects Named*) and lays what it leaves (*Apply Named Effect*, Source ID `break_free:<name>`).

Returns: whether it was freed, the Condition, what was left in its place, the dice spent and the Combat Pool remaining; or an error.

#### Save Again

A Condition laid by a Spell whose `target_escape_save` has a full turn action (Blinding Flash, Gag) or a Main Action is broken free of by a save instead (`../abilities/abilities_design.md` → *Target Escape Save*). The Condition carries the escape save in its metadata (`escape`), so the Creature can still save after the cast is over.

- **The option** is *Save Again (<Condition>)*, in Break Free's place.
- **The roll** is the named Saving Throw at its Dice Cap, with the Creature's own save Modifiers, less the Condition's own (`../conditions/conditions_design.md` → *Conditions*). It costs no Combat Pool, and Luck may be spent on it.
- **Once a turn.** A Creature saves again once on each of its turns, whatever it is saving against.
- **A Main Action** (`action: main`) spends one of the turn's Main Actions and ends the full round attack, whether or not the save is made.
- **A full turn action.** It is refused unless every Main Action of the turn is still unspent. It spends all of them and ends the full round attack, whether or not the save is made.
- **A made save** reaches the Default Success Threshold. It ends the Condition, or, with `on_success: step_down`, lays the next less severe step of the Condition's ladder for the turns it had left (blind → clouded vision → dazzled → none). The step keeps the escape save, so the Creature can save against it on a later turn.

A free action escape save (`action: free`) is not offered here: it is a Free Save, rolled before the turn starts or ends (*Free Saves*).

### Can Move?

Input: Combat ID.

Returns: boolean. False while a Condition sets the Creature's movement to nothing (held, frozen, pinned — Conditions' *Adjust Value* on `speed`). *Move* refuses such a Combatant and spends nothing. A hampered Creature moves: its halved speed is on its sheet.

### Apply Damage

Inputs: defender Combat ID, raw damage integer, Damage Type name, optional `threshold` (used only for Damage Types that Runtime-Bucket; without one, the Damage Type's own).

Behavior: Run the *Severity Calculation* pipeline (see Operations) and call Conditions' `APPLY_HIT_POINT_DAMAGE` with the resulting `{minor, moderate, major}` map. Apply Damage Type Mechanic side effects (e.g. Acid → call Conditions' `APPLY_ACID_DAMAGE`; Cold → call Conditions' Shock apply). If the defender has any Concentration entries or Casting entries, trigger one Concentration Save per entry (see *Concentration Damage Save* in Operations); on a failed save, call *End Concentration* for the matching Concentration entry, or *Cancel Long Cast* with `reason: damage` for the matching Casting entry.

Returns: a struct with the per-Severity damage, the Concentration save results, and any Damage Type Mechanic outputs (e.g. residual acid).

### Apply Falling Damage

Inputs: defender Combat ID, fall distance in feet (integer), optional `modifier` (per-10-feet adjustment, default 0), optional `acrobatics_successes` (integer, default 0).

Behavior:

1. Compute the per-10-feet figure: `Falling Damage Per 10 Feet + modifier`. Clamp at zero.
2. Compute raw damage: `floor(fall_distance / Falling Damage Distance Step) × per-10-feet figure`. A fall of {{Falling Damage Distance Step + 4}} feet is one increment.
3. Subtract `acrobatics_successes`. Clamp at zero.
4. Call *Apply Damage* with the raw damage, Damage Type `physical` (treated as Runtime-Bucketed using `Falling Damage Threshold`), and the appropriate side-effect for Bleed.
5. Bleed amount applied to Conditions = `Falling Damage Bleed Constant + raw_damage` (the same convention used for weapon Bleed). Bleed is applied via Conditions' bleed channel.

Returns: the *Apply Damage* return struct.

The Acrobatics Roll itself is built and resolved by the caller (typically Combat surfaces the option to the GM, who decides whether the fall allows the check; if so, the falling Creature builds an Acrobatics Roll through Proficiencies the standard way). Combat does not roll the Acrobatics check inside *Apply Falling Damage* — it consumes the successes the caller supplies.

### Grant Action

Inputs: Granted Action.

Behavior: Append to `granted_actions`. Persist. No interpretation of the action itself.

### Revoke Action

Inputs: a predicate over Granted Actions (e.g. matching `source` and `combatant_id`).

Behavior: Remove every Granted Action that matches. Persist.

### List Granted Actions

Input: Combat ID.

Returns: the Granted Actions targeting that Combatant as actor. The caller filters by category as needed.

### Begin Concentration

Inputs: Combat ID, spell name, source, spell tier (integer), cast skill (string), Channel Mode (`fire` / `maintain` / `auto`); optionally the entry's `id` (when the cast took one beforehand, to name it in its `source`), its `targets` and its `zones`.

Behavior: Append a Concentration Entry to the Combatant — never in place of another, whatever the Combatant already holds — with an `id` of its own, `channeled_this_turn` set to true (the cast itself counts as that turn's channel). Persist. Returns the entry. The caller — typically a Spell domain casting routine — is responsible for ensuring the casting itself paid the appropriate dice through *Spend Combat Pool*, and that the on-target effect was added to Conditions. Combat only owns the channel and breakage flags from this point on.

### Channel

Inputs: Combat ID, the entry's `id` or its spell name, dice spent (integer).

Behavior: Validate that the Combatant holds that Concentration Entry: the one with that `id`, or the first it holds by that name (a strike and a Special are held one at a time). *End Concentration* and the other operations that name an entry find it the same way. Refuse if the dice spent is below Main Action Minimum, or — for `maintain` mode — anything other than Main Action Minimum. For `fire` mode the caller is responsible for using the dice spent as the Roll's dice count (Dice Cap does not apply to channeling). Set `channeled_this_turn` to true. Combat does not itself debit `combat_pool_spent` — the caller is expected to call *Spend Combat Pool* for the dice cost in coordination.

### End Concentration

Inputs: Combat ID, the entry's `id` or its spell name.

Behavior: Remove the matching Concentration Entry from the Combatant, remove every Active Effect the cast laid on any Combatant (those whose `source_id` starts with the entry's `source`), and remove the Zones the entry kept (`zones`) — for an entry that keeps none, every Zone the caster's Spell placed. Another cast of the same Spell, by the same caster or anyone else, keeps what it laid. Persist. Returns the entry's `id`, `spell_name` and `source`. The same clearing happens when the End-of-turn channel check ends an entry, and when the clock passes a timed channel outside a fight (*End Expired Channels*).

### Note Cast Zone

Inputs: Combat ID, entry `id`, the Zone's Source ID.

Behavior: Add the Source ID to the entry's `zones`. Called as a committed cast places its Zone.

### End Expired Channels

Behavior: End every Concentration Entry whose `expires_on_round` the clock has reached, as *End Concentration* does. In a fight the End-of-turn channel check does this on the caster's own turn; this is for the clock moving outside one (`../conditions/conditions_design.md` → *Pass Time*). Returns the entries ended.

### End Channels And Casts Of Those Who Cannot Act

Behavior: For every Combatant for which *Creature Can Act?* is false, end every Concentration Entry it holds, as *End Concentration* does, and drop every Casting Entry it holds, lifting the `casting` they laid (*Concentration enforcement → Cannot act*). Returns what ended: the Concentration Entries, then the Casting Entries.

### Begin Long Cast

Inputs: Combat ID, spell name, source, spell tier (integer), cast skill (string), and either turns required (integer ≥ 1) or the absolute Round the cast is over in; optionally the casting time as it was settled (the entry's `time`).

Behavior: Append a Casting Entry to the Combatant with `committed_this_turn = true` — counted in turns, with `turns_remaining` set to `turns_required - 1` (since the call itself begins the cast, and that turn's commitment is implied), or on the clock, with `ends_on_round`. An entry of the same Spell is dropped first: a recast takes the place of the cast before it. Persist. What the cast does to the caster's turns is *Long Cast → While casting*. Concentration Saves apply per the normal damage handling.

When `turns_required` is 1 (a Full-Turn cast that completes in one turn), Combat does not need to add a Casting Entry — the caller resolves the cast at once. The Casting Entry is only required when the cast spans multiple turns; one begun with 1 is ready from the start.

### Finish Long Cast

Inputs: Combat ID, spell name.

Behavior: Only for a Casting Entry that is ready (*Long Cast → Ready*; *Long Cast Ready?* answers for a Combatant and a Spell): remove it and return it. The caller resolves the Spell through *Cast*. Persist. An entry that is not ready is left alone, and nothing is returned.

### Maintain Long Cast

Inputs: Combat ID, spell name.

Behavior: The caster gives its turn to the cast (*Long Cast → Maintaining*). Set the Combatant's `main_actions_remaining` to 0, end its full round attack and set the entry's `committed_this_turn = true`. No Combat Pool dice are spent. Persist. Refused, with nothing changed, when *Maintain Refusal* gives a reason.

### Maintain Refusal

Inputs: Combat ID, spell name.

Returns: why the Combatant cannot maintain that cast now, null when it can. In this order: the Combatant holds no Casting Entry by that name; Combat is not active, or it is not the Combatant's turn; the entry's `committed_this_turn` is already true; the Combatant has fewer than `MAIN_ACTIONS_PER_TURN` Main Actions left.

A read: nothing changes.

### Cancel Long Cast

Inputs: Combat ID, spell name, reason (`damage` / `incomplete_commit` / `caller`).

Behavior: Remove the Casting Entry. Notify the source domain that the cast was cancelled (no mana refund, no spell effect). Persist.

### Sync Casting Conditions

Inputs: none.

Behavior: For each Creature in the roster, lay the `casting` Condition (Source ID `long_cast`) if one of its Combatants holds a Casting Entry, and lift what was laid under that Source ID otherwise. A `casting` laid by hand is left alone. Called when the Combat State is loaded; *Begin Long Cast*, *Finish Long Cast*, *Cancel Long Cast*, the end-of-turn cast check, *End Channels And Casts Of Those Who Cannot Act* and *Remove Combatant* do the same for the one Creature they touch (*Long Cast → While casting*).

### Area Saves

The Saves a Spell's Zone asks after the cast (`../abilities/abilities_design.md` → *Area*): `on_enter` of a Combatant that enters it, `on_end_of_turn` of one that ends its turn in it. The Saves of the cast itself are the cast's (*Cast*).

**Asked.**
- *Entering*: the Combatant's Token is moved, its centre is inside the Zone where it stops, and was not where it started. How it got there is not read: for a Token dragged through a Zone and out again, and for a Zone moved over a Token, the Game Master calls for the Save.
- *Ending a turn*: *Apply Per-Turn Cleanup* asks the outgoing Combatant whose Token is inside. A turn given back is not ended twice, so asks nothing (*Back A Turn*).
- *A failed Save that enters*: a cast whose Save has `fail_enters` asks the `on_enter` Save of each creature that failed it, and lays nothing before that (Quicksand). With no active Map there is no Zone, and the cast lays the Zone's `fail` itself.
- Not asked: of the dead, nor when no result would lay a Condition the Spell has not already laid on the Combatant. One pinned by a Web counts as held by it.
- One waits at a time for each Combatant, Zone and trigger. It is kept in the state's `area_saves` until it lands or is dismissed, and is forgotten when its Zone or Combatant is gone, or the Combat ends.

**Rolled.** Nothing waits for it: the next turn starts. The Game Master approves each one, with a fudge and the Roll's Circumstance if they want either, or dismisses it. A player with a tablet then rolls it there, with the dice shown to every player. Anyone else's is rolled at the Approve, and the players' tablets never list it.
- The Roll is the named Save at its Dice Cap, with the modifiers of a Free Save (*Free Saves*). Nothing is rolled against it (*Saving Throws*).
- A Combatant that cannot react fails a Strength or Dexterity Save without a roll.

**Landed.** Its result's Conditions are laid under the cast's own source, so they end with the Spell. They last the Save Spec's `duration`, or else the Spell's, and never longer than the Zone has left. `deepens` lays the step past the last one the Combatant carries (`../abilities/abilities_design.md` → *Save Spec*); a step that is no Condition (buried) is only named, for the Game Master to handle. The result stays in the Game Master's notice until it is dismissed or the turn ends.

### Creature Can Act?

Input: Combat ID.

Returns: boolean. Delegates to Conditions: false if the Combatant is Dying or Dead, has an attribute at zero (unconscious, or prone and paralyzed: `../conditions/conditions_design.md` → *Attributes at zero*), or carries a "cannot act" Active Effect (Paralyzed, Unconscious, etc.). Combat does not enumerate the list — it asks Conditions. Stunned is not one of them: its turn comes up with nothing to spend (*Conditions on a turn*).

### Creature Can React?

Input: Combat ID.

Returns: boolean. False when *Creature Can Act?* is false, when one of the Creature's Conditions carries the `cannot_react` flag (distracted, frozen, pinned, casting), and while the Combatant is in the middle of a Long Cast (*Long Cast → While casting*). See *Defensive Actions → No reactions*.

### Cast Only?

Input: Combat ID.

Returns: boolean. True while the Combatant holds a Casting Entry, or one of its Creature's Conditions carries the `cast_only` flag (casting): its turn offers nothing but what belongs to the cast (*Long Cast → While casting*).

### Add Condition

Inputs: Combat ID, Effect Name, optional `turns` (integer), optional `amount` (integer).

Behavior: Lay the named Condition on the Combatant's Creature through Conditions' *Apply Named Effect*, under the Source ID `dm:<name>` — so laying it again replaces it. `turns` is a count of the Creature's own turns (*Conditions on a turn → Timed in the Creature's own turns*); absent, the Condition stays until it is removed. `amount` is the N of Burning N.

Returns: boolean — false for an unknown Combatant or an Effect Name the catalog does not hold.

### Remove Condition

Inputs: Combat ID, Effect Name.

Behavior: Remove every Mechanic of the named Condition from the Combatant's Creature (Conditions' *Remove Effects Named*), whatever laid it. Removing `casting` first cancels every Long Cast of the Combatant (*Cancel Long Cast*, `reason: caller`): the Condition stands for them.

### Clear Counter

Inputs: Combat ID, `kind` (`shock` | `pain` | `affliction` | `major` | `casting` | `drawn`), and a name: the Affliction's for `affliction`, the Spell's for `casting` and `drawn`.

Behavior: Empty one of the Creature's counters through Conditions, whatever its value:

- `shock` — *Consume Shock*, the whole counter.
- `pain` — *Clear Acid Counter*.
- `affliction` — *Reduce Affliction Potency* by its whole Potency, which removes it.
- `major` — *Apply Heal* of the whole Major damage counter.
- `casting` — not a counter: *Cancel Long Cast* of the named Spell with `reason: caller`.
- `drawn` — not a counter: drop what the named Spell drew on its Roll Tables (*Roll Tables of a Spell*).

Returns: boolean — false for an unknown Combatant or `kind`, for an Affliction that is not active, for a Spell the Combatant is not casting, and for a Spell with no draws kept.

### Creature Is Dying?

Input: Combat ID. Returns: boolean. Delegates to Conditions.

### Creature Is Dead?

Input: Combat ID. Returns: boolean. Delegates to Conditions.

### Critical Modifier For

Input: Damage Type name.

Returns: the integer `critical_modifier` to put on the attacker's Roll for a Roll resolving an attack of that Damage Type. Reads the Type's `critical_value` Mechanic from `encounter_config.yaml`. When the Type has no `critical_value` Mechanic, returns the Roll struct default (`critical_modifier = 2`). Used at Roll-construction time, not in the damage pipeline.

**Emotional effects.** An Ace counts the `emotional` Type's `critical_value` on these Rolls (`critical_modifier`), for success and damage alike:

- the casting Roll of a Spell with the `emotional` descriptor;
- the extra dice of an emotional weapon.

Saving Throws, defenses (Dodge, Parry, Block) and the weapon's own attack dice count an Ace as usual. Every Spell that deals emotional damage carries the descriptor.

### Tier Mismatch modifiers

When two Creatures of different Tiers oppose each other, the higher-Tier Creature gains advantages scaled by the Tier difference `Δ = higher.tier − lower.tier` (Tier 0 counts as {{Tier Zero Value}}). The two Bonus Types involved — **Inherent** and **Ascendancy** — are defined in `../abilities/abilities_config.yaml`'s `Bonus Types List`.

- **Inherent damage reduction.** Against the lower-Tier Creature's attacks, the higher-Tier Creature gains `Inherent Damage Reduction Per Tier × Δ` damage reduction (`encounter_config.yaml`, default {{Inherent Damage Reduction Per Tier}}, the product floored) — an Inherent Bonus reflecting its own elevated Tier.
- **Ascendancy on checks.** On an opposed **combat** check between the two — a weapon attack or a spell cast (the attacker/caster Roll versus the defender's Defensive Action or Saving Throw; for an area Spell, the caster versus **each** caught creature's Saving Throw) — each Roll carries its Inherent Bonus, the opponent's Inherent crosses onto it as an Inherent Penalty via propagation, and **TN computation** (Roll Resolution) amplifies the imbalance into an **Ascendancy** entry of `floor(2 × gap)` — a Bonus for the side whose Inherent is stronger, a Penalty for the weaker. Because the Inherent Bonus comes straight from the per-Tier table, the gap *is* the Tier difference: the higher-Tier Creature ends with `+2 × Δ` and the lower with `−2 × Δ`. Ascendancy fires wherever a Roll carries an Inherent **Penalty** — combat Rolls, and the one-sided Affliction save (saver Inherent vs inflicter Inherent); opposed *skill* check Rolls carry no Inherent entries, so they derive none.

These modifiers are computed from the two Combatants' Tiers at resolution time; they are not stored on the Creature. The two halves resolve in two different places, because Rolls resolve client-side while damage is applied server-side:

- **Ascendancy (the Check half) is owned by Roll Resolution (TN computation)**, not by Combat or Check Resolution. It is a dice-resolution operation — see `../dice_resolution/dice_resolution_design.md` → *Ascendancy* — derived per Roll from its Inherent imbalance, after Check Resolution's cross-side Propagation has supplied the opponent's crossed Inherent. Combat's only role is to supply the input: an `Inherent` entry on each combat Roll's `bonus_penalty_list` (the attacker's and each defender's Tier Inherent from the attack builder; the caster's and the target's Tier Inherents from the cast builder — the Spell's Tier rides separately as a Guidance Bonus and stays out of the Ascendancy; and, for an area Spell, each caught creature's Tier Inherent on its Save Roll from `GET /encounter/cast_area_rolls`). These Inherent entries are emitted even at Tier 0 (a `0`), so a Tier-0 Creature's Inherent still crosses and the gate (which needs a present Inherent Penalty, `0` included) fires. No Tier is passed anywhere — Rolls carry no `tier` field; the skill-check builders put no Inherent entries on their Rolls, so they derive no Ascendancy.
- **Inherent damage reduction (the damage half) stays server-side**, since damage is applied server-side. `Encounter::TierMismatch.inherent_damage_reduction` is subtracted from the dealt damage of both weapon attacks (`Encounter::State#resolve_attack_payload`, reported as `inherent_dr`) and damaging spells (`#resolve_cast_payload`, subtracted from each resolved damage Effect after Save halving so preview and commit agree).

**Effective Tier overrides.** An Ability may raise a Creature's *effective* Tier for a single resolution, shrinking `Δ`. The Glory domain Channel Divinity **Glorious Charge** (`../abilities/talents.yaml`) raises the channeler's effective Tier by 1 for one attack: against a foe exactly one Tier higher this drives `Δ` to 0 — fully negating both that attack's Ascendancy Penalty and the foe's Inherent damage reduction against it — and against a foe more than one Tier higher it reduces both by one step. On the damage side the bump is plumbed through the attack payload's `attacker.tier_bonus`; on the Check side it is applied by lifting the attacker Roll's Inherent Bonus to the raised Tier's table value before resolution.

A weapon's **Glory** Property no longer shifts the Tier gap: a Glorious weapon instead rolls its +X flavored dice only against a higher-Tier target and doubles their damage (`../equipment/equipment_design.md` → *Enhancement and Enchantment*).

### Attack / Cast / Use Item *(partially implemented)*

Inputs: actor Combat ID, target spec, the action data (weapon, spell name, item, etc.).

Behavior: resolution is client-side (the JS Dice/Check engine) and comes back to Combat as a *resolved payload* that Combat applies. **Attack** is implemented via `resolve_attack_payload`; **Cast** via `resolve_cast_payload` (with the pure helpers in `Encounter::Cast`) — it spends Combat Pool (`Speed + dice`), debits Mana, lands the cast's Magic Toxicity on each target — never the caster — (the Spell's `effect_hash.saturation`, never below its `minimum_saturation`; a Potion's or Oil's own added; Improved Healing takes the Tier × 2, Tier 0 as ½, off a beneficial Spell its holder casts; the target's Saturation Resistance comes off; a Spell that heals or restores mana lands nothing but its damage and its toxicity on an Oversaturated target, read before the cast's own toxicity lands; a channel goes by what the target was when its Spell was cast, kept as `oversaturated` on the Concentration Entry), nets the casting check against each target's Save, routes the resolved Effects (damage through *Apply Damage*; heal / mana / Temporary HP / named Active Effect through Conditions; and a buff Spell's `modifiers:` — Magic Weapon, Magic Vestments, Expeditious Retreat, Resistance, Protection from Poison — evaluated against the caster and applied as timed modifier Active Effects via Conditions' *Apply Effect*, a turns-based `duration` setting expiry), and registers a Concentration / Long Cast Entry for a sustained spell. A Spell whose casting time is longer than its turn is only begun here — its Mana paid and its time settled — and comes back through *Cast* to be finished when the time is up: *Long Cast*, under Operations. The spell's Effects are produced by the Abilities domain (`Abilities.resolve_spell`); Combat never reads spell data, it only routes the resolved Effects, exactly as the Attack flow routes an already-evaluated weapon. **Use Item** is still future work (it needs the Equipment-consumable wiring).

**Area Spells place a Zone.** A committed area Spell (Obscuring Mist, Darkness, Web, Create Pit, Silence) drops its footprint on the active Map: Combat anchors an Atlas Zone at the target's Token and pairs it with a Conditions Zone Effect carrying the area's triggers, with `ends_on_round` computed from the Spell's `duration` (turns count as Rounds; minutes/hours convert via Timekeeping's Round Length). The Zone **auto-expires at the caster's start of turn** — the turn-start side effects (`begin_turn_side_effects!`, run when the turn is started — *Start Turn*) remove the caster's elapsed Zone Effects via Conditions' *Expire Zone Effects For* and drop the paired Atlas Zones. A Zone a Round past its end, whose caster took no turn to end it (dead, or gone from Combat), goes the same way at the next turn to begin, whoever's it is. The Saves the Zone asks later are *Area Saves*, under Operations.

**A cast uses its own Tier's Variant.** The cast builder, the roll for an Area's Saves and the route that feeds `resolve_cast_payload` all read the Variant of the Tier the Spell is cast at (`../abilities/abilities_design.md` → *Variant resolution* → *A cast is its own Variant*): its casting skill, the Save or attack roll it calls for, its Area, and who it is aimed at. The first row that fits decides the aim:

| The Variant has | The cast is aimed at |
|---|---|
| a Save and a cone anchored on its caster | the creatures its cone catches — *An aimed cone*, below |
| a Save its targets roll and any other Area anchored on its caster | every other creature in the Area — *A Save around its caster*, below |
| `target: self`, or an Area anchored on its caster | the caster, without asking; an Area's Zone is anchored on the caster's Token — but one that lays `modifiers` is on its allies too: *A blessing around its caster*, below |
| an attack roll and an Area anchored on its target | one creature — *A burst*, below |
| `alt_target` and an Area anchored on its target | one creature, which rolls the Save; a failed Save lays its Effects and the Zone follows that creature, a made Save negates the Spell and no Zone is placed — *Aimed at a creature or a point*, below |
| any other Area | a point on the Map; the creatures its footprint catches roll the Save |
| `target: object` | an object: nobody defends |
| Roll Tables its caster rolls, and no `target`, Save, attack roll or Area | nobody: the cast has no target (*Roll Tables of a Spell*) |
| `target: all` | any number of creatures — the Game Master picks the ones in range |
| a `target` count above one, with a Save or an attack roll | up to that many creatures |
| anything else | one creature |

An Area Spell whose `duration` is `instant` is over when it resolves and leaves no Zone.

**Aimed at a creature or a point.** A Spell with `alt_target` (`../abilities/abilities_design.md` → Ability Schema; Silence) is offered twice in the Cast list: as itself, aimed at a creature (the table above), and as *\<Spell\> (at a point)* — or *(on an object)* — keyed `<Spell>@point` / `<Spell>@object`. That second cast has no Save and rolls nothing: its caster pays its Mana and the Action Minimum in Combat Pool dice; at a point its Area is placed on the Map and the creatures it catches roll nothing. An Area with a Save of its own (`on_create`: Grease) is the exception: its caster rolls the casting check, and each creature it catches rolls that Save. On an object a Spell with an Area is placed the same way, where the object is, and the DM drags that Zone by its center handle to follow the object (`POST /atlas/move_zone`, DM only, a point-anchored Zone only); one with no Area places no Zone. A Spell whose `alt_target` lists both is offered three times. *Cast* reads the key itself (`claim_alt_aim!`) and refuses it for a Spell without that `alt_target`.

**A blessing around its caster.** A Variant with `modifiers`, an Area anchored on its caster and no Save or attack roll (Proper Might, Simple Resistance, Magic Vestments, Standard Divine Favor, Mass Guarded Sight) lays them, as it is cast, on the caster and on every living ally whose Token's centre is in the Area. An ally is a Combatant of the caster's side: the Player Characters, or everyone else. The bonus rides those creatures for the Spell's `duration` wherever they go, one that comes near later gains nothing, and no Zone stays on the Map. With no Token on the active Map, the caster alone is blessed. A Potion or an Oil of it works on the one creature it is used on.

**A Save around its caster.** A Variant with an Area anchored on its caster (not a cone) and a Save its targets roll (Lesser Glamour) catches every other living creature whose Token's centre is in the Area as it is cast, allies too. Each rolls the Save; the caster never does. Nobody is picked: with a Token on the active Map the builder offers the creatures it catches as one choice, `around`, which a player's own cast declares by itself. When the caster has no Token there, the Game Master names them. The Area's Zone is anchored on the caster's Token and moves with it. A creature that comes into it later is asked for no Save yet (*Handle Movement Notification* is not built).

**Suppressed magic.** A Zone whose Area carries `suppress` (`../abilities/abilities_design.md` → Area; the Silence series) holds the magic of every creature whose Token stands in it, read from where the Token is **now**: walking in holds it, walking out frees it, and a Zone that follows a creature holds it wherever it goes. The `silenced` Condition (Trivial Gag, Gag) holds like `silence`, wherever the creature stands. The strongest Zone a creature is in counts (`Encounter::MagicSuppression`):

| Level | Spell | Holds |
|---|---|---|
| `silence` | Silence | Spells it knows (and casts it holds, and Long Casts it finishes), unless it holds Silent Spell for the Skill it casts with. Items still work. |
| `items` | Improved Silence | As `silence`, and scrolls and wands. |
| `spells` | Suppress Magic | Every Spell, from anything, Silent Spell or not. Potions and oils still work. |
| `magic` | Nullify Magic | Every Spell and Item cast, potions and oils too, and every Special that costs Mana. Its magic items are mundane while it is inside: no Tier, Properties, Guidance, granted Spells or granted Abilities, so its weapons and armor count as +0 (`Equipment.magic_suppressed?`, `Stack#mundane`). |

A held cast is greyed out in the Cast and Item lists with why ("Silence: silenced"), on the page and on the tablet, and *Cast* refuses it (422). **Nullify Magic ends magic**: whenever a cast lands or a Token or Zone moves, every Spell a creature inside holds or is casting ends with what it laid, every spell Effect on it and every Effect of a Special that cost Mana ends, and the Zone of any other Spell centered inside it ends with the cast that keeps it — all but Nullify Magic's own.

**A burst.** A Variant that makes an attack roll and carries an Area anchored on its target is aimed at one creature and catches the creatures around it.

- **The creature it is aimed at** makes a defense: it defends as against any attack-roll Spell (no defense, Dodge or Block), and its Successes are subtracted from the caster's. Whatever it rolls, it takes **at least half damage**: half, rounded down, of what the cast would have dealt it undefended — the default Spell damage on all of the caster's Successes. A hit that nets less is raised to that half. An attack that is stopped, or a cast that rolls no Successes, deals exactly that half and reports the outcome `half_damage`; it carries the damage alone, none of the Spell's other Effects. The half is taken before the Tier Mismatch and armor reductions, which then apply as to any damage.
- **Every other creature within {{Burst Radius Feet}} feet** — a Token whose square touches the aimed-at creature's Token, diagonals included — rolls the Variant's Save against the caster's Successes: full damage when it fails, half when it saves. The Save costs no Combat Pool. The Dead are passed over. When the aimed-at creature has no Token on the active Map there is nothing to read them from: the Game Master names the creatures within {{Burst Radius Feet}} feet of it, any of the other living Combatants or none.

**A splash** (an Area with `splash: bonus`, the Elemental Ladder's Tier 1) is a burst whose aimed-at creature takes a plain hit, with no half to fall back on, and whose other creatures take Bonus Damage alone (`../abilities/abilities_glossary.md`), full when they fail the Save, half when they make it. The Spell carries `splash: "bonus"` beside `burst: true`.

In `resolve_cast_payload` the Spell carries `burst: true`; a target sent with a `defense` is the creature the burst is aimed at, and a target sent with a `save` is one of the others. `GET /encounter/cast_area_rolls` with `around` (the aimed-at creature) returns the others' Save Rolls; the creatures named by hand are sent as `near[]` and are read only when that creature has no Token.

**The Skill a Spell is cast with.** Where its caster has the Spell from decides it (`../creatures/creatures_design.md` → *Casting Skill*): a Spell a Class gave is cast with that Class's Skill, any other with the one its caster is best at of the Skills the Spell lists and the Universal Spell Casting Skills. *Cast* sets the Skill itself as the cast is resolved. A Skill sent with the cast is kept in two cases only: it is one of the choices the caster's Class gives for that Spell, or the caster has the Spell from neither a Class nor an Item (a cast the Game Master makes for it by hand). A channel keeps its entry's Skill, and a Long Cast being finished its own.

**A Bard's casting Skill.** A Class that casts with a family of Skills (the Bard, `perform_`) casts a Spell that names Skills of that family with one of those, trained or not, and any other of its Spells with any Skill of the family the caster has trained (`../creatures/creatures_design.md` → *Casting Skill*). The Skill is picked at the cast: the builder's Dice step on the DM's page lists each Skill's dice, **Which skill?** on the phone. The Skill the caster is best at comes first and is the one used when none is picked. Each may carry its own bonus (an instrument that helps one Perform Skill).

**Channel a held Spell.** A cast is never a channel. Casting a Spell does what the Spell does, at once, whatever else its caster holds: Heal heals at every cast. Each cast of a Spell whose channel is `fire` or `maintain` (`../abilities/abilities_design.md` → *Channel Block*) — of a Spell the caster knows, from a Potion or from a Scroll — begins a Concentration Entry of its own, and the cast counts as that entry's channel for the turn.

- **Its own channel.** While the entry is held, the caster's Cast list offers it as a channel beside the Spell: a Main Action, for no Mana, which keeps that cast going for the turn. Several casts of one Spell are several channels, each kept up or let go on its own. A caster who knows no Spell (the drinker of a Potion) has the Cast list for its channels alone.
- **What it does** depends on the Spell: a cone is aimed again (*An aimed cone*); an `attack_roll` channel attacks again, at a target picked anew; a channel whose effect scales with the casting check rolls it and applies only that effect, to the creatures its cast acted on (`targets`) that are still Combatants and nobody else — with none of them left it acts on nobody, and still keeps the cast going: Heal reduces their bleeding and heals nothing again, and the drinker of a Potion of Heal channels it on themselves; a channel that attacks where its cast did not strikes one creature and leaves the Area where it is (Greater Illusion); any other is upkeep, which rolls nothing and touches nobody (Mage Hand, Illusion, Phantasm), but for the damage of its `linger` (Terrifying Phantasm).
- **Its Skill** is the one its cast was made with (`cast_skill`).
- **Not channeled.** A turn that ends without an entry's channel ends that cast (*End-of-turn channel check*), and with it everything it laid (*End Concentration*) — and nothing of another cast of the same Spell.

A channel is asked for by its entry's `id`, as the Spell key `channel:<id>`, and never by casting the Spell again. *Cast* takes the entry as `channel_id`; the server sets it from that key alone, with the entry's Spell, Tier and Skill, and whatever the page sent in its place is dropped. A key whose entry is gone is refused: `that Spell is no longer held`. An `auto` Spell (Spiritual Weapon) has no channel of this kind: its entry is found by its Spell's name.

**An aimed cone.** A Variant with a Save and a cone anchored on its caster (Surface Thoughts) is aimed by its caster: at the cast, and again on each of its turns after.

- **Who it catches.** The cone opens from the caster's Token toward the point it is aimed at (`../atlas/atlas_design.md` → *An aimed cone*). Every creature whose Token it catches rolls the Variant's Save against the casting check; the caster never does. The Save costs no Combat Pool. When the caster has no Token on the active Map there is nothing to read them from: the Game Master names the creatures the cone catches, any of the other living Combatants.
- **One Save per cast.** What each creature rolled is kept on the Spell's Concentration Entry (`saves`). A creature that has rolled its Save against this cast rolls no other, however often the cone passes over it: it is left out of the Saves a later aim asks for, and a Save sent for it is dropped. One that leaves the cone and comes back into it is no exception: its first Save stands, with its outcome, its margin and whether it was a Critical, whatever the later casting checks come to.
- **Aiming again.** While its caster holds the cast, its channel aims it again (*Channel a held Spell*). It is a Main Action and a new casting check, paid in Combat Pool dice as the first was. It costs no Mana, adds no Magic Toxicity and begins no second Concentration. The creatures the new cone catches that have not rolled yet roll their Save against the new check.
- **Cast again.** Casting the Spell again is a new cast, with its Mana, its own Concentration Entry and nobody's Save rolled yet: a creature that saved against the first rolls against the second.
- **Not aimed.** A turn that ends with the cone not aimed ends the Spell, as any Concentration not channeled that turn (*Concentration enforcement*).
- **No Zone.** A cone aimed anew each turn leaves no Zone on the Map.

In `resolve_cast_payload` the Spell carries `aimed: true`. A channel (`channel_id`) reports `channeled: true` and no Mana spent; one that aims a cone again also reports `aimed: true` and the Saves rolled before as `rolled_before`.

**A Critical.** *Cast* tells a Critical (`../dice_resolution/dice_resolution_design.md` → *Tell a Critical*) from the Ace Counts sent with the Rolls — `caster.aces`, and `save.aces` on a target. A Roll sent with none has no Aces.

- **A Save.** A Save that was made is the saver's Check, with the casting check rolled against it: its Ace Count is the Save Roll's, and its Degree of Success is what the Save was made by. A Save that is a Critical comes back on its target as `critical: true`, and an aimed cone keeps it with the Save (`saves`). A Save that failed is never one.
- **The casting check.** When no target rolls a Save or a Defensive Action against it, the casting check's Degree of Success is its Successes. One that is a Critical comes back on the cast as `critical: true`, and is kept with what the Spell drew on its Roll Tables (`drawn`). A Long Cast that is only begun has no check yet.

What a Critical adds is the Spell's to say and the Game Master's to apply: who feels Surface Thoughts' intrusion, the extra answer of Hearsay's spirit.

**A Spell's action.** A cast takes the action its Spell's `activation_time` names (`../abilities/abilities_design.md`). A Main-action Spell, a Long Cast as it is begun and as it is finished, and an Item (a Potion or a Scroll, whatever its Spell's own action) each spend one of the caster's Main Actions and end its full round attack. A Bonus, Free or Reaction Spell spends none and leaves a full round attack as it is. The dice of a rolled cast start at the Action Minimum of its action — {{Main Action Minimum}}, {{Bonus Action Minimum}}, {{Reaction Action Minimum}} — and a cast that rolls nothing costs exactly that minimum.

**An Item's action.** A Potion is always a Main Action. A Scroll is never less than one, and takes its Spell's casting time when that is longer (*Long Cast → From a Scroll*). Either way its dice start at the Main Action Minimum, {{Main Action Minimum}}, whatever action its Spell is cast with — a Bonus-action or a Reaction Spell is a Main Action from a Potion or a Scroll.

**A Reaction Spell.** A Spell whose `activation_time` is `reaction` (Glamour, Grasp, Timely Inspiration) is cast as a Reaction (`encounter_glossary.md` → *Reaction*): in answer to something — an attack on an ally, a failed climb, a stranger at the door — on any Combatant's turn, the caster's own or another's.

- **Who.** A Combatant that knows the Spell, or has it from an equipped Item, and for whom *Creature Can React?* is true. A cast sent on another Combatant's turn for a caster who cannot react is refused, and nothing is spent.
- **Cost.** Its Mana, and its dice from the caster's own Combat Pool as that turn finds it (a Combat Pool refills on its owner's turn only). The dice follow *A Spell's action*. It spends no Main Action: not the caster's, and not the Acting Combatant's.
- **Never in the caster's own action**. A Reaction answers nothing its caster set off: not the caster's own Main Action, not a Saving Throw the caster rolls (*Saving Throws*), and not a Reaction another Combatant makes to either. The caster's own turn is not closed to it — only the chain of Reactions its own Main Action starts.
- **On the caster's own turn.** It is cast from the caster's own list of Spells, where it is marked as a Reaction, at the same cost. Nobody is expected to want to (a Reaction Spell is made to answer something, and Timely Inspiration does nothing cast otherwise), so nothing more is made of it, and that list is not checked against the rule above. A Reaction that is offered inside an action (*Timely Inspiration*, under *Defensive Actions*) is never offered to the Combatant whose action it is.
- **Left to the Game Master.** What the Spell reacts to, and the one Reaction a Combatant has in each Main Action: Combat checks neither.
- **Its own trigger.** A Reaction Spell that names a `reaction_trigger` (Healing Word, Timely Inspiration) is offered where that trigger is resolved — *Healing Word answers a hit after its damage is rolled*, Timely Inspiration joins the defense of an attacked ally (*Defensive Actions*) — and not among these.
- **From a Potion or a Scroll.** Used as an Item: a Main Action on its user's own turn.

**Light and Heavy.** The two ends of a dice choice carry their glossary names (`encounter_glossary.md` → *Light Attack*, *Heavy Attack*, *Light Block* / *Heavy Block*). The builders label the count that makes a Light Attack or a Light Block `Light N` and the Dice Cap `Heavy N` on a weapon's dice, an attack-roll Spell's dice, a Block's dice and the dice of an ally's shield Spell. A Light Attack is the fewest dice the attack allows and never fewer than the Main Action Minimum; a Light Block is the Main Action Minimum, though a Block may still be rolled with fewer dice, down to the Reaction Action Minimum. When the fewest dice are also the most, neither name is shown. A Dodge, a Parry and a Spell that makes no attack roll carry no names.

**No-roll casts skip the roll and Luck.** The cast builder only asks the caster to roll a casting check when its Successes matter — a Save, attack-roll, damage or Affliction Spell, or one whose caster rolls its Roll Tables once per Success (*Roll Tables of a Spell*). The Dice step adapts to the Spell: a Spell with a **variable** dice count — a rolled cast — asks for a count from the Spell's **Action Minimum** (*A Spell's action*) up to the casting-skill Dice Cap. A Spell with a **known** dice count — a no-roll buff (Ward, Bless, Cure Wounds) costs exactly its Action Minimum — **skips the Dice step entirely**: its option is auto-applied with no button, so the DM never picks a count it can't change. For any no-roll Spell the builder also skips the Luck steps and hides *Roll All*, so the DM just confirms. The builder **hides Spells that take a minute or longer to cast** — they aren't cast in the heat of combat.

**A Spiritual Shield guards an ally.** A Spell with `defends` (Spiritual Shield) grants the caster, on cast, a reaction tied to the chosen ally (`grant_action` with `defends: <ally combatant id>`). Nothing is charged at cast. When that ally is attacked, the attack builder offers the **caster's block as a second Hindering Roll** (the alternative is simply not defending), which leaves the target's own Defense Roll out. The block rolls up to the **caster's Dice Cap in the casting skill** (stored on the grant), paid from the caster's Combat Pool apart from its free blocks (*Free attacks and blocks are used first*) — **Direct Control**. `resolve_attack_payload` adds the shield's Successes to the attack's Hindering total (`p.shield = { id: caster, successes, dice }`) and, on commit, spends the dice from the caster's Combat Pool.

**A Roll Table Reaction answers an attack from the table.** A Reaction Ability that fires on a provided table (talents.yaml `roll_table:`, e.g. Kesser's Gambit → the Kesser Reversal Table) is offered, during an attack, to a Combatant **other than the attacker** — in the same place as the Spiritual Shield's ally block. The channeler spends Combat Pool dice (rolled for **Channel Successes** in its Evocation or Invocation skill — Kesser's Ring channels with Evocation, a Cleric's Channel Divinity with Invocation) plus the Ability's Mana; a die is rolled on the table (`Encounter::State#use_roll_table_payload`) and the matched entry reported for the DM. Combat does **not** apply the entry — the DM adjudicates it. See `../ui/encounter_roll_table_stub.md`.

**Spiritual Weapon strikes with the caster's own dice.** An `auto`-channel Spell (Spiritual Weapon) costs {{Main Action Minimum}} dice to cast (a Main Action) and does nothing on its own. While it lasts, the caster may spend a Main Action to strike: the attack builder offers a virtual **+N one-handed force weapon** (N = the Spell's Tier) whose dice run from {{Main Action Minimum}} (Main Action Minimum) up to the **casting skill's Dice Cap**, paid from the caster's Combat Pool like any attack. The strike rolls the casting skill (never Martial) with its casting bonuses and a Guidance Bonus of N, the weapon's own; its base damage is the default Spell damage: the casting stat's **Quarter Mod** at Tiers 0 and 1, its **Half Mod** from Tier 2 (the version's `damage_mod: half`), + every bonus on the strike's roll. It deals force damage, so it causes no bleeding. Standard and higher add free attacks each round (spells.yaml). The strike is a **melee** attack whatever is sent with it: its target may Parry it, as well as Dodge or Block it (*Defensive Actions*). It is a timed channel that also needs **Concentration**: a failed damage-break Save ends it, as does its `duration` running out.

**A ranged weapon draws before it attacks.** `enrich_attack_payload!` adds the Draw Cost to the attacker's Speed when the weapon's piece is not in hand, and the commit uses the piece up (`Encounter::State#use_draw`). See *Draw*.

**Free attacks and blocks are used first.** A Spell version with `free_attacks` / `free_blocks` (Standard Spiritual Weapon and up, Standard Spiritual Shield and up) gives that many: free attacks per its caster's turn (reset when the caster's next turn begins), free blocks per round (reset when the round changes), counted on the Spell's concentration entry or defend-action. When its caster strikes or blocks with it and one is left, the builder uses it: its dice (light = Main Action Minimum, heavy = the Dice Cap) cost no Combat Pool, dice added on top do, and a free attack takes no Main Action — it is a Free action, so a full round attack carries on after it. Past its free ones the conjured weapon or shield acts only on its caster's own Combat Pool dice — **Direct Control** (`encounter_glossary.md`). The count shows on the Spell's button and its Conditions badge (`Standard Spiritual Weapon (conc · 1 free)`). A Spell with a Strike Block (Strangling Vines) has one free light attack for each creature it may strike and no other attack: `../abilities/abilities_design.md` → *Strike Block*. A conjured weapon's strike is activated like any channeled Spell: it is listed with the caster's Spells as *Standard Spiritual Weapon (channel)* — in the Cast builder, and as a button of its own on the tablets — a Free action while a free attack is left, a Main Action after. A free attack asked for on a tablet and not resolved yet counts as used when the next strike is offered.

**Healing Word answers a hit after its damage is rolled.** Healing Word is a Reaction, cast after the damage is announced and before it is recorded. Once the Game Master has approved an attack's or a Spell's damage, it is offered to every Combatant on the target's side (the target included) who knows a Healing Word version, still has its Reaction, and can pay its Mana and dice; while anyone is being asked, the damage is not recorded. Nobody casts it: the damage is recorded as approved, with nothing more asked of the Game Master. Someone casts it: the Game Master approves the casting Roll's modifiers as for any Roll, the caster rolls it, and the Game Master approves the damage again before it is recorded. Several may cast it on one hit, and their Healing Words stack. Each prevents its version's damage per Success, up to its cap, before Bleed and the Severity split (`Encounter::State#apply_healing_word`). Advanced and Superior turn what the hit did not use into temporary hit points. The caster pays the dice from their Combat Pool and the Mana for the version's Tier.

**A weapon's +X and enchantment ride the attack.** The Attack builder adds an `enchant` Roll beside the attacker's: the weapon's X extra dice (plain, or flavored for an enchanted weapon) at the attacker's TN — its Bonus Types never cross to the defender and it never takes the Starting Value. Its Successes add to the attack's. On a hit `resolve_attack_payload` splits the damage: physical = base + the non-flavored net Successes (+ the bonus damage for an untyped weapon); the enchantment's typed damage (converted bonus + flavored dice, from the rolled faces) lands as its own Severity Calculation via `apply_enchantment_damage`, with Merciful's Shock and Vicious's wielder damage. The DM may edit each in the result screen (`override.enchant_damage` / `shock` / `self_damage`). See `../equipment/equipment_design.md` → *Enhancement and Enchantment*.

**Casting bonuses and damage.** A casting check rolls with the casting skill's Competency, the caster's own Tier Inherent, the skill's bonuses from Items, and what the caster's Conditions do to it (`spell_checks`, and `attack_checks` for a spell attack): `casting_bonuses`. The Spell's Tier is no part of it. A damage-dealing Spell that states no damage formula of its own deals the **default Spell damage**: `casting stat mod + all of those bonuses + Successes rolled`. The bonuses are their net as Dice Resolution stacks them, penalties included. A spell attack adds what its target's state gives the roll (Flatfooted, Helpless, *Attacks against a Condition*), and a Circumstance the Game Master sets on the roll replaces the roll's own. The casting stat is the attribute backing the casting skill; its mod is Half Mod when the Spell declares `damage_mod: half`, none under `none`, otherwise Quarter Mod. `set_cast_bonus!` works the total out and `Encounter::Cast.default_spell_damage` adds it up.

**Spell Tier in a Formula.** Wherever a Formula of the Spell's own reads `tier` as it is cast — the amount of a `modifiers:` entry, a `duration` — a Tier 0 Spell's Tier counts as {{Tier Zero Value}}, as in its Effect Hash (`../abilities/abilities_design.md` → *Effect Hash resolution*). `caster_tier` is the caster's own Tier as it stands, `level` its total level, and `rank` its ranks in the Skill the Spell is cast with.

**Weapon attacks.** A weapon attack's damage counts the net of every bonus and penalty on its attack Roll: the martial Competency (Weapon Specialization and a missing proficiency included), the weapon's Guidance, the attacker's own Tier Inherent, what the attacker's Conditions do to it (`attack_checks`), and the target's state (Flatfooted, Unaware, Helpless, *Attacks against a Condition*). A Circumstance the Game Master sets on the Roll replaces the Roll's own. Ascendancy is no part of it. Sneak Attack is added to the damage alone. `weapon_damage_parts` adds it up by Bonus Type in `enrich_attack_payload!`. A **Spiritual Weapon** strike is an attack-roll Spell resolved through the Attack path: its base damage is the default Spell damage on the strike roll's own bonuses, with the net Successes added downstream. The target usually either rolls a **Save for half** (the Cast path's `on_success: halved`) or takes a Defensive Action — **Dodge / Block**:

- **Save-based Spells** net the target's Save against the casting check, and the target saves at the Default Success Threshold; on a successful Save the `on_success` directive (`halved` / `none`) reduces or negates the Effects.
- **Attack-roll Spells** (`attack_roll: true`, e.g. Acid Dart) resolve as a spell attack: `resolve_cast_payload` nets the casting check against the target's Defensive Action (Block / Dodge, eligibility + Combat-Pool cost reused from `Encounter::Attack`) and computes damage from the *net* Successes. The cast still debits Mana / Magic Toxicity and registers any sustain, so a spell attack is one unified action rather than a separate Attack.

A Spell that declares its own damage formula overrides the default (the Abilities engine evaluates it).

**Weapon damage reduction (Tier Mismatch).** A weapon attack on a higher-Tier defender is reduced by the same **Inherent damage reduction** as every other damaging effect — `Inherent Damage Reduction Per Tier × Δ` (`encounter_config.yaml`, default {{Inherent Damage Reduction Per Tier}}), `Δ = defender Tier − attacker effective Tier` (Tier 0 counts as {{Tier Zero Value}}, the result floored), clamped at a zero gap — computed by `resolve_attack_payload` and reported as `inherent_dr`. So at the default rate a Tier 0 attacker hitting a Tier 2 defender deals `floor(5 × 1.5) = 7` less; a Tier 1 hitting a Tier 4 deals `15` less; an attacker of equal or higher Tier deals full damage. The reduction applies to the base weapon damage (the editable Damage box already shows the reduced figure); a weapon enchantment's typed damage is not reduced here.

**Inherent & Ascendancy on the attack check.** A Creature's **Inherent Bonus** — the per-Tier value from Creatures' `Tier Minimum Inherent Bonus` (`{{Tier Minimum Inherent Bonus}}`) — applies to its checks, not only its Effective Attributes. `attack_builder_blob` puts an `Inherent` entry on the attacker's Attack Roll *and* on each defender's Defense Roll — emitted even at Tier 0 (a `0`). Against a defended attack, each side's Inherent inverts onto the other's TN through Check Resolution's cross-side propagation (keeping its name), and **TN computation** amplifies any imbalance into the Ascendancy — fighting up hurts twice over. When the defender declares **No defense** it does not roll — nothing propagates — so the attack builder instead injects the un-rolled defender's Inherent, negated (`0` included), onto the attacker's Roll; the imbalance, and therefore the derived Ascendancy, match the defended case. Combat draws every magnitude from the Inherent table; the ×2 amplification lives in TN computation (Roll Resolution). (These ride the combat checks only — opposed skill checks carry no Inherent entries and are unaffected.)

### Defensive Actions

A Defensive Action is a Reaction the defender declares on the attacker's turn against an incoming attack. Three Defensive Actions exist: Parry, Block, and Dodge. Each contributes a hindering Roll to the attack Check; per Check Resolution, the Hindering Roll's Successes subtract from the attack Roll's Successes within a single Check. There is no "defender wins" outcome — the only question Check Resolution answers is whether the attacker succeeds.

| Defense | Skill / Attribute | Applies against |
|---|---|---|
| Parry | Martial | Melee attack rolls only. Not usable against ranged attacks or against spells. |
| Block | Martial | Melee, ranged, and spell attack rolls. |
| Dodge | `dex_save` proficiency (Dice Cap + Modifiers only) | Melee, ranged, and spell attack rolls. |

Weapon-specific bonuses and penalties (Weapon Specialization for the weapon's group, the Non-Proficient Weapon Penalty) apply on top of Martial when the defender is using that weapon for Parry; a shield's Non-Proficient Weapon Penalty applies to its Block. Such bonuses are surfaced via the Abilities domain's Modifier system; Combat does not enumerate them.

**Cost:** All three Defensive Actions consume one Reaction allowance plus dice from the defender's Combat Pool. The defender chooses the dice count from Reaction Action Minimum up to Combat Pool Remaining (Dice Cap still applies as a per-Roll cap).
- Parry costs that weapon's Speed + dice; Block and Dodge are Speed 0 + dice.
- Dodge is **not** a Saving Throw: it merely borrows the `dex_save` proficiency to compute its Dice Cap and Competency Modifier — or the Skill a Feat lets the Creature dodge with, when it has more ranks there (Feats' *Effects*, `dodge`). Mechanically it is a pool-costed Defensive Action like Block, so the defender picks how many dice to spend (it does **not** automatically spend the full Dice Cap, and it is **not** exempt from the Combat Pool cost).
- A Dodge's **Competency does not propagate to the attacker.** It helps the dodger's own defence Roll but is not inverted onto the attacker's Target Number — the attack builder marks the dodger Roll's `Competency` in Check Resolution's `no_propagate` field. (Parry / Block competency still propagates; only Dodge holds its Competency local. The dodger's Tier **Inherent** still crosses, so the Ascendancy still applies.)

**Eligibility:** Combat refuses ineligible Defensive Action declarations up front — e.g., a Parry declared against a ranged attack is rejected before the Reaction allowance or dice are committed. The defender cannot "spend" a Reaction on an ineligible defense.

**Helpless:** A target that **cannot act** — Conditions' *Creature Can Act?* is false (incapacitated, Paralyzed, or Dying) — or that carries a Condition flagged `helpless` (paralyzed, frozen, pinned, unconscious) is **Helpless** (Conditions' *Helpless?*). It is offered **no Defensive Action at all** (only *No defense*; `attack_builder_blob` builds no Dodge / Block / Parry branches for it), and attacks against it gain the **Helpless** attacker advantage: a single Circumstance Bonus (`Helpless Bonus`, `encounter_config.yaml`, default {{Helpless Bonus > amount}}) that is **more severe than, and supersedes,** Flatfooted (+{{Flatfooted Bonus > amount}}) and Unaware (+{{Unaware Bonus > amount}}) — only the one Helpless advantage applies, not also the lesser two. Combat computes Helpless from `creature_helpless?`, and `Encounter::Attack.attacker_bonuses(helpless: true)` returns that single advantage. An attack-roll Spell gains the Helpless advantage too, and the Flatfooted one when its target declares no defense; Unaware stays with weapon attacks. Helpless is the most an attacker gains from its target's state: no Condition carries a larger Bonus of its own, and one that leaves its Creature as exposed as that is flagged `helpless` instead.

**Attacks against a Condition**. A Condition on the target may carry a Bonus or a Penalty for attack rolls made against it (`conditions_effect_names.yaml`: a `modifier` scoped `attacks_against`, `melee_attacks_against` or `ranged_attacks_against`). The attack builder reads them from Conditions' *Modifiers Against* for each target and adds them to the attacker's Bonus/Penalty list, named after their Condition, whatever defense the target declares. A weapon attack is melee or ranged as its weapon is; a Spiritual Weapon strike is melee; an attack-roll Spell is melee when its range is Touch and ranged otherwise. They are all Circumstance, as Flatfooted, Unaware and Helpless are, so per-Type stacking lets only the highest Bonus and the lowest Penalty count.

Only an attack roll is an attack. A Spell that rolls to hit and is answered by a Dodge or a Block (Fire Bolt) is a ranged attack, or a melee one at Touch range, and takes all of the above. A Spell answered by a Saving Throw (Mockery's Wisdom save, Fireball's Dexterity save) is not an attack: neither these Modifiers nor the Helpless advantage touch it.

| Target | Melee | Ranged |
|---|---|---|
| prone | +2 | −2 |
| held | +2 | +2 |
| paralyzed, frozen, pinned, unconscious (Helpless, no Bonus of their own) | +{{Helpless Bonus > amount}} | +{{Helpless Bonus > amount}} |
| prone and Helpless (Strength or Dexterity at zero) | +{{Helpless Bonus > amount}} | +{{Helpless Bonus > amount}} − 2 = +{{Helpless Bonus > amount - 2}} |

**No reactions:** A target for whom *Creature Can React?* is false is offered **no Defensive Action** — only *No defense* — against weapon attacks and attack-roll Spells alike. Unlike a Helpless target it can still act on its own turn, and the attacker gains no Helpless advantage from this alone. The same Combatant is offered no other Reaction either: no Reaction Ability (Better Lucky Than Good, Danger Sense, Primal Tenacity), no Reaction Spell (Healing Word on a wound, a roll-table Reaction, a Spell cast as a Reaction — *A Reaction Spell*), no Luck from the Luck Points it holds, and no block from a shield Spell it is concentrating on for an ally. It rolls no Strength or Dexterity Saving Throw either (*Saving Throws*).

**Outcome:** Defensive Actions are Hindering Rolls within the single attack Check. The Check's resolution uses Check Resolution's standard machinery — Supporting Roll successes (attacker, ally Reactions) minus Hindering Roll successes (defender's defense + ally Defensive Reactions) yields net DoIS. The attack succeeds iff net DoIS clears the Default Success Threshold. There is no special damage-reduction step keyed off the defense type.

**Timely Inspiration:** a Combatant who knows a version of it that aids a check (Tier 1 or higher; the highest counts), can react and can pay its Mana is offered, on each attack on an ally (same side, not themselves), its own builder step `inspire:<id>` with dice from Reaction Action Minimum up to their Perform Dice Cap (bounded by Combat Pool). Their casting Roll (`inspire-<id>`: Competency, the Skill's other bonuses, Tier Inherent) is one more Hindering Roll; on commit it spends those Combat Pool dice and the Spell's Mana. Only weapon and Spiritual Weapon attacks offer it. The Morale bonus every version gives, and the penalty of the higher ones, are the Game Master's.

**Flatfooted interaction:** Declaring an accepted Defensive Action removes the defender's Flatfooted status against this attack regardless of how the Roll resolves — zero or even negative successes still count as "declared a defense." Conditions that force or prevent Flatfooted (Paralyzed forces it; Uncanny Dodge prevents it; Paralyzed overrides Uncanny Dodge) are evaluated first. See the Flatfooted entry in `encounter_glossary.md`.

**Zero-dice Defensive Reactions like Better Lucky Than Good** are *not* Defensive Actions in this sense — they don't go through the Hindering Roll machinery and don't remove Flatfooted. They are Reaction-triggered Talents that modify the attacker's Roll dice before any roll is made (e.g. halving the attacker's dice count). See the Abilities domain for individual Talent specs.

### Saving Throws

A Saving Throw is the defender's response to an effect that targets a Save Attribute (a spell with a `save:` block, an environmental hazard, etc.). Construction:

1. Resolve the Save Attribute (`str`, `dex`, `con`, `int`, `wis`, `cha`) named by the triggering effect.
2. Call Proficiencies' *Compute Roll inputs for a Proficiency* with `key = "<attr>_save"`, `attribute_override = "<attr>"`. Creatures supplies the per-key ranks (every Class trains every Save per `../creatures/creatures_design.md`).
3. Build the Roll with `dice_count = dice_cap` (Saving Throws always spend the defender's full Dice Cap; the defender does not choose a smaller value). Add the returned Competency Modifier and any Modifiers the consuming domain layers on top.
4. Resolve through Dice / Check Resolution as a standalone Roll, or as the Primary Roll of a Check the triggering Roll hinders: the creature saves at the Default Success Threshold (`../check_resolution/check_resolution_design.md` → *Kinds of Check and the primary roller*).

**A Saving Throw with nothing rolled against it** — a later save against a lasting Spell that gives its caster no new casting check, a Zone's end-of-turn save — is an unopposed Check: it succeeds at the Default Success Threshold and fumbles at −Default Fumble Threshold.

**Saving Throws do not cost Combat Pool dice.** This is the standing exception. Filling out a Save's Dice Cap costs nothing; the dice are conjured for the roll. Combat does not call *Spend Combat Pool* for save Rolls.

**A Saving Throw is a Free Action**. It spends no Reaction: a Combatant that rolled one still has its Reaction in that Main Action. It is its roller's own action, so its roller has no Reaction to it, nor to a Reaction another Combatant makes to it (*A Reaction Spell → Never in the caster's own action*). A Combatant rolling a save against bleeding spends no Luck on that save, and answers nobody who reacts to it.

**A Saving Throw its roller chooses to fail** is not rolled: it is a failure, never a fumble. Drinking a Potion is that choice, so its drinker is asked no Save.

**No Strength or Dexterity save without Reactions**. A Combatant for whom *Creature Can React?* is false rolls no Strength or Dexterity Saving Throw: it fails it. Its other Saving Throws are rolled as always — a pinned or paralyzed Combatant does not save against a burst of fire, and does save against bleeding.

**TODO — a Saving Throw in the middle of a Long Cast**. Rolling one may make the cast fail, or ask a Concentration Save of its caster. Undecided: until then the caster follows the two rules above, and the cast is untouched.

A Save's outcome may also lay a Condition on the one who rolled it — see *Conditions on a turn → Conditions from a Save*.

The **Concentration Save** is *not* a Saving Throw in this sense — it uses the spell's casting skill (`cast_skill`), not a save attribute. The two share the term "Save" but are mechanically distinct. See *Concentration enforcement* below.

## Operations

### Time Tick Schedule formula

For a Combatant of Tier `tier` with `T = Turns Per Round[tier]` and the active `Time Ticks Per Round` value `R`, their Time Tick Schedule is the list `[floor((R * (2i - 1) + T) / (2T)) for i = 1..T]` — the floored midpoints of T equal segments of the Round. Example with `R = 4`:

- `T = 1`: `[2]`.
- `T = 2`: `[1, 3]`.
- `T = 4`: `[1, 2, 3, 4]`.

This formula assumes `T` divides cleanly into `R`. Mixes that don't divide cleanly produce unevenly-spaced time ticks; full LCM handling is deferred.

### Initiative Luck (combat-specific Reroll Operation)

Initiative has no Target Number, so Dice Resolution's generic Reroll Operation (which classifies dice against a TN) does not apply. Combat's variant:

- **Positive Luck**: sort dice ascending. Reroll up to `|luck|` of the lowest values, **skipping any die that is already an Ace (`Die Size`)** — rerolling an Ace might produce a worse value, defeating the bonus's intent.
- **Negative Luck**: sort dice descending. Reroll up to `|luck|` of the highest values, **skipping any die already at Failure (1)**.

Each die is rerolled at most once per Luck application.

### Initiative Insight (combat-specific Value Adjustment)

- **Positive Insight**: look for "Ace-capable" dice — non-Ace dice whose value plus `insight` would meet or exceed Die Size. If any qualify, pick the **lowest** of them. If none qualify, fall back to the **highest** non-Ace die.
- **Negative Insight**: pick the **highest** die and lower it (clamped at 1).

Magnitudes greater than 1 repeat the operation; the chosen die may differ between iterations as values change.

### Combat Pool computation

Two stages.

**Stage 1 — Budget**:
```
budget = floor(((martial_proficiency_ranks * {{Combat Pool Martial Multiplier}}) + combat_pool_attribute)
               / Turns Per Round[tier])
```

A Tier beyond the `Turns Per Round` array is an error rather than a clamp.

**Stage 2 — Buy Combat Pool**: Points 1..Step are free (every Combatant therefore guaranteed at least `Combat Pool Step` points); points (k·Step)+1..(k+1)·Step cost `k` each. Combat Pool is the largest count P that fits within the Budget. Closed form: with `T = floor(P / Step)` and `R = P mod Step`, total cost = `Step · T·(T-1)/2 + R · T`.

What the Creature's Feats add to the pool (Feats' *Effects*, `combat_pool`) and its Abilities' `combat_pool` Modifiers are added to P after the Buy; they cost no Budget. The sum then goes through Conditions' *Adjust Value* (`combat_pool`), which applies the Creature's Conditions and takes off the dice its Major damage costs.

### Severity Calculation (Runtime Bucketing)

Combat takes raw damage + Damage Type and turns it into per-Severity Hit Point Damage on the defender, then calls Conditions' `APPLY_HIT_POINT_DAMAGE`. The pipeline:

1. Look up the Damage Type catalog entry. If the entry declares a `parent`, inherit `severity` and `mechanics` from the parent (and recursively up the chain). The entry's own fields override what it inherits. Read the resolved declared Severity (or `runtime_bucketed: true`) and the resolved Mechanic list.
2. Apply pre-bucketing Mechanics:
   - `damage_bonus`: added to all damage of the Type (a hit, a splash, a made
     save, Burning, a lingering Area), after every reduction. Damage reduced
     to 0 still deals it.
   - `damage_multiplier` factors.
   - `upgrade_severity` and other conditional tags
     (`target_has_subtype:undead`, etc.: a tag, or a Race the Creature's own
     descends from; of a list, any one) —
     interpreted here against equipment / Creature state read through
     `creature_lookup`.
3. Determine Severity:
   - Non-Runtime-Bucketed: every point lands at the resolved Severity
     (after any `upgrade_severity` mechanic fired: with a `divisor`, only
     the damage divided by it, rounded down, lands at `to`).
   - Runtime-Bucketed (e.g. Physical and its sub-types): read Threshold
     (caller-supplied — from the weapon for weapon attacks, from the
     ability's `threshold` for ability damage, else the Damage Type's own;
     never 0) and Damage Resilience
     (read from the defender's Creature). Fill Minor up to
     `Threshold + Damage Resilience`, then Moderate up to another
     `Threshold + Damage Resilience`, then everything else into Major.
4. Call Conditions' `APPLY_HIT_POINT_DAMAGE` with the resulting `{minor, moderate, major}` map.
5. Apply post-damage side-effects:
   - Acid → call Conditions' `APPLY_ACID_DAMAGE`.
   - `inflict` → `shock`: Conditions' Shock counter rises by the damage divided
     by `divisor`. Any other Effect Name: *Apply Named Effect* for `turns` of
     the Creature's own turns. Nothing below `at_least` damage.
   - `heal_instead` (when its condition holds: necrotic on undead) → no damage
     and no other side effect. Conditions' *Apply Heal* with the damage as
     major, so it heals major wounds first, then moderate, then minor.
   - `corrode_armor` → Equipment's *Damage Armor* with the damage dealt. What
     the Acid Counter deals at a turn's start does the same, ignoring hardness.

`circumstance_against` is no part of this pipeline: the attack and cast builders
give the Roll its Circumstance Bonus against a wearer of metal armor (the Armor
table's `metal`, shields included), and it counts in the damage as every bonus
does. One casting Roll that meets several saving creatures cannot carry it for
some of them, so each wearer takes it as a penalty on its own Save instead.

### Affliction scheduling (combat)

An Affliction resolves at the start of the afflicted Creature's turn, and a freshly-inflicted Affliction is due on that Creature's **next turn**. Because turns run in initiative order within a Round, "next turn" is **this Round** when the victim still has a turn coming (it sits later in the Round's turn order than the Acting Combatant — *Turn Pending This Round?*) and **next Round** when the victim has already acted (or is the one acting).

Combat owns this timing decision (it is a function of turn order, which Conditions does not know) and hands Conditions' *Inflict Affliction* the `current_round` that lands the first resolution on the right turn. For a Round-frequency Affliction such as weapon Bleed — where *Inflict Affliction* schedules the first resolution at `current_round + {{Frequency Rounds > round}}` — Combat passes `next-turn Round − 1`: when the victim's turn is still pending the next-turn Round is the current Round, otherwise it is the next Round. After the first resolution, *Resolve Affliction* reschedules survivors by the Affliction's own frequency, so a Bleed then ticks on every subsequent turn of the victim.

### Conditions on a turn

Conditions stores a Creature's Conditions and says what each one carries (`conditions_effect_names.yaml`). Combat decides what that does to a turn.

**Turn upkeep.** When a Combatant's turn is started (*Start Turn*), in this order:

1. *Clear Expired Effects* for the current Round.
2. **Burning.** A Creature that is Burning N takes N fire damage through *Apply Damage*, which adds the fire Damage Type's `damage_bonus`: Burning 3 deals 4. N is Conditions' *Burning Amount*: the highest N among its Burning Effects — several fires do not add up. A Spell that lays Burning sets N: the damage it deals the target divided by `Burning Damage Divisor`, never below the Spell's Tier. Fire damage leaves an elemental wound, so a burning Creature does not regenerate.
3. **Acid Counter.** A Creature with an Acid Counter takes what Conditions' *Resolve Acid Turn Start* returns: the counter is divided by {{Acid Counter Decay Divisor}} (rounded down) and the rest dealt as Minor damage, with no Severity Calculation, no reduction and no Damage Type side effect — the tick adds nothing to the counter. Like any acid damage it leaves an elemental wound, so the Creature does not regenerate.
4. **Lingering Areas.** A Creature whose Token stands in an Area that lingers takes that Area's damage — *Lingering Areas*, below.
5. **Regeneration.** A Creature with the `regeneration` Ability mends through Conditions' *Regenerate Turn*, asked for Tier + {{Regeneration Minor Per Turn Bonus}} Minor Damage (Tier 0 counts as {{Tier Zero Value}}, rounded down after the sum), and through *Regenerate Hourly Majors*.
6. **Mending.** A Spell that heals each turn heals what this turn is due (`../abilities/abilities_design.md` → *Mending*).

The upkeep runs before the turn's Main Actions are granted, so an Effect that has just run out limits nothing.

**Outside a fight** nobody takes a turn, so nothing above runs: a timed Effect ends as the clock passes it instead (`../conditions/conditions_design.md` → *Pass Time*), and Regeneration mends its Major for each hour the clock passes (*Regeneration* there). While a fight is on that reaches only the Creatures that are not in it, and when the fight ends, everyone.

**A Creature that cannot act is skipped, not passed over.** *Advance Turn* starts and ends its turn in one step (step 4), unless it owes an Affliction Save or its Condition offers a Target Escape Save: then the turn stops on it, and it is offered its Saves and that action alone. Either way the upkeep above runs for it, and its Effects timed in turns count the turn off when the turn ends. If the upkeep leaves the Combatant able to act — the Effect holding it ran out, or Regeneration brought it back from Dying — the turn is its own to take. A Dead Creature is passed over and gets neither.

**Lingering Areas.** An Area whose `linger` is set (`../abilities/abilities_design.md` → *Area*; the Elemental Ladder's Tier 3) keeps hurting for as long as its Zone stands. When the cast is committed, what it deals is fixed and kept with its Zone Effect (`metadata.linger`): the default Spell damage on no Successes — the `linger` mod of the casting attribute + every bonus on the casting roll — with the Spell's Damage Type and its caster's Tier.

- **Who.** Each Creature that starts its turn with its Token inside the Zone on the active Map: the Token's centre within the circle's radius, or within the square. That is how the Map catches Creatures for the cast itself. The caster is no exception, unless the Area `spares_caster`. A Creature with no Token takes nothing.
- **What.** The kept damage, doubled for a Race the Area's `double` names, with no roll and no save, less the Tier Mismatch reduction (against the caster's Tier at the cast) and the Creature's own damage reduction, through *Apply Damage*. Several Areas each deal their own.
- **How long.** Through the Round the Zone ends in: the caster's turn in that Round takes it off the Map, after the upkeep of that turn (*Area Spells place a Zone*).
- **Shown.** What the upkeep dealt is kept on the Combatant until its next turn begins (`turn_start`) and is named on its turn panel.

A second cast of the same Spell by the same caster places a Zone of its own; the first runs its course.

**Afflicting Areas.** An Area of an Affliction Spell (`../abilities/abilities_design.md` → *Affliction Spells*) gives its Affliction to each Creature that starts its turn inside its Zone, as *Lingering Areas* finds them. The potency without Successes is fixed at the cast and kept with the Zone Effect (`metadata.afflict`), with the casting check's Successes for each Creature it caught.

- **The first dose** of a Creature the cast caught adds those Successes. Every later dose, and any dose of a Creature that walked in after the cast, does not.
- **Order.** The turn's saves are rolled before the upkeep, so a dose is resisted from the Creature's next turn on.
- **Shown** in `turn_start`, as a lingering Area's damage is.

**Main Actions.** A turn grants `MAIN_ACTIONS_PER_TURN` Main Actions unless one of the Creature's Conditions carries a flag that says otherwise:

| Flag | Main Actions granted | Carried by |
|---|---|---|
| `no_main_actions` | none | stunned |
| `single_main_action` | one | distracted, nauseated |

`no_main_actions` wins when both apply. A turn that begins with fewer than `MAIN_ACTIONS_PER_TURN` Main Actions has no full round attack (`weapon_attacks_only` starts `false`).

A stunned Creature keeps its place in the order: its turn comes up with no Main Actions and an empty Combat Pool (the Condition sets its Combat Pool to nothing, which *Get Combat Pool* reads through Conditions' *Adjust Value*). A Target Escape Save is offered whatever the Condition takes away: a stunned Creature still makes a full turn one (*Break Free → Save Again*), and a free one is rolled before the turn starts, so a Creature that makes it has its whole turn, or as the turn ends (Hideous Laughter), so the turn is lost whatever it rolls. A Creature whose Condition carries `cannot_act` (paralyzed, unconscious) is skipped (*A Creature that cannot act is skipped, not passed over*, above); the Dead are passed over.

**Move only.** While one of the Creature's Conditions carries `move_only` (nauseated), the only action it is offered is a Move, and End Turn: no other Main Action, no *Break Free*, and no Bonus or Free Action (a Draw, a Five-Foot Step, a conjured weapon's free attack). Ending a Spell or a Long Cast takes no action, so it stays.

**No reactions.** *Creature Can React?* closes every Reaction to a Combatant that cannot act, whose Condition carries `cannot_react` (distracted, nauseated, frozen, pinned, casting), or that is in the middle of a Long Cast (*Long Cast → While casting*) — see *Defensive Actions → No reactions*.

**Cast only.** While one of the Creature's Conditions carries `cast_only` (casting), its turn is given to a cast: *Cast Only?* is true and the turn offers what *Long Cast → While casting* leaves it, and nothing else.

**Break free only.** While one of the Creature's Conditions carries `break_free_only` (frozen, pinned), the only action its turn offers is *Break Free*, and End Turn. Its Main Actions are granted as usual, so a Creature that breaks free of pinned with its first may try the hold with its second.

**No aggressive actions.** While one of the Creature's Conditions carries `no_aggressive_actions` (lulled), *Attack / Cast / Use Item* refuse it every aggressive action, on a preview as on a commit:

- **An attack**: a weapon attack, and a conjured weapon's strike, free or not.
- **An aggressive Spell**, cast by itself or from an Item: one whose Variant makes an attack roll, deals damage (it names a `damage_type`), or has a Save its targets roll (`save_target` is `target` or `area_creatures`). A Spell whose Save lays nothing but a Condition that itself carries `no_aggressive_actions` (Calm) is not aggressive: it calms.

Everything else stays open to it — a Move, a Defensive Action, Break Free, a Spell that harms nobody. A Long Cast may be begun: it is aimed at nobody until it is finished. Left to the Game Master: Special Abilities and Roll Table Reactions, none of which is sorted into aggressive or not, and whatever else the Condition's Spell asks of the Creature in words.

**Ended by a hostile action.** A Condition that carries `ends_when_attacked` (lulled) ends when a hostile action is aimed at its Creature or at one of its allies. A hostile action is an attack or an aggressive Spell, as above, once it is committed — hit or miss, Save made or failed, whoever makes it. It is aimed at the attack's target, or at every target of the Spell, the creatures its Area catches among them. A Creature's allies are the Combatants on its side: the Player Characters are one side and every other Combatant the other. The preview already names what the commit will end (`ends_conditions`). A Condition laid with `attacked_alone` (Calm Crowd) ends only for the Creature the action is aimed at. Damage that nobody aims — Burning, a Lingering Area — ends nothing.

**Timed in the Creature's own turns.** A Condition laid for a number of turns lasts that many of the affected Creature's **own** turns. Conditions' *End Turn* counts one off at the end of each of that Creature's turns, whether or not it could act in it, and removes the Condition when none are left. A turn the Creature is in the middle of when the Condition lands is not one of them. Counting the Creature's own turns rather than Rounds is what makes a one-turn stun cost exactly one turn, wherever the one who laid it sits in the order.

**Conditions from a Save.** When the targets of a Cast roll its Save (`save_target` is `target` or `area_creatures`), every Effect Name in the Save's `fail` outcome is laid on a target that fails, and every Effect Name in its `success` outcome on a target that saves — besides whatever the outcome does to the Spell's damage. An outcome may list several names; an entry that is not an Effect Name (a damage rule such as `halved`) is not a Condition and is left to the damage. The Condition lasts the Spell's `duration` when that is in turns, minutes or hours, counted in Rounds ({{Round Length}} seconds each); `rank` in a duration is the caster's ranks in the casting Skill. Any other duration (instant, concentration) leaves it until it is removed. A Save rolled by `observers` or by the `caster` lays nothing on the one who rolls: the Condition it names belongs to someone else.

**A fumbled Save.** Two things are read from a cast with a Save: whether the target saved — the Save's Successes less the casting check's reach the Default Success Threshold, and the Spell took hold otherwise — and whether the Save fumbled — the Save's own DoIS is −Default Fumble Threshold or less (`../dice_resolution/dice_resolution_design.md` → a Roll's `fumble`). A Save that failed and fumbled is `fumbled_save`. A Save that was made lays nothing of the two, however it rolled. Where the Save names a `fumble` outcome, that is laid in place of `fail`; where the Spell's Area names one for a creature entering it (`on_enter`), that takes the place of the Area's `fail` Condition too. A Save that names no `fumble` is a plain failure, however badly it is failed.

**Condition modifiers on a casting check.** A caster's Conditions modify its casting Roll like any other check: Modifiers that apply to `spell_checks` always, and those that apply to `attack_checks` when the Spell makes an attack roll (dazzled).

**Rerolls from Conditions.** A Condition's `reroll` Mechanic rerolls dice of an attack roll by itself; nobody asks for it. The Roll rerolls **every Success** when its attacker carries a reroll for `attack_checks` (blind: every creature has full concealment against it), or its target one for `attacks_against` that takes Successes (full concealment). Otherwise it rerolls **every Ace** when its target carries one that takes Aces (partial concealment). Every Success outranks every Ace, and several Conditions of the same reach count once: a die is rerolled at most once. A Feat may ease the attacker's own reroll before they are compared (`attack_reroll`: Blind Fight makes blind's every Success every Ace). In Dice Resolution's terms (`../dice_resolution/dice_resolution_design.md` → *Reroll*) every Success is a max `negative_reroll` and every Ace a max `critical_reroll`. The Condition's reroll claims its dice before Luck does: a Luck penalty then finds only the Successes left, a Luck bonus the dice below the TN as always.

It applies to an attack roll aimed at one creature: a weapon attack and the extra dice thrown with it (the `enchant` Roll), a conjured weapon's strike, and the casting Roll of a Spell that rolls an attack, a burst's included. The attacker's own reroll (blind) applies to every attack-roll Spell, however many creatures it is aimed at. Left to the Game Master: the targets' Conditions when an attack-roll Spell is aimed at several creatures, sight-based checks (`sight_checks_against`, a blind Creature's Perception), and every Roll that is no attack roll — a Save, a Damage Rider, any other casting Roll.

The builders carry it as the Roll's `condition_reroll` — `scope` (`successes` or `criticals`) and the Conditions' names as `label`. `attack_condition_reroll` composes it; an attacker's own is on the Roll from the start, and each option of the Target step sets the Roll's (`set_condition_reroll`), so changing the target changes it. The Reroll column shows `−all` or `−Aces`. Whoever rolls applies it: the Game Master's roll table, the server when the Game Master rolls for a player (`ActionFlow.apply_rerolls`), the player's app. A roll that comes in without it is rerolled where it is scored (`ActionFlow#score_roll`), so the rule holds for an app that does not know it.

**By hand.** *Add Condition* and *Remove Condition* let the Game Master lay or lift any Condition — the only way a Condition with no Save behind it (Burning from a Spell's text, prone from a shove) reaches the Creature, and the only way one without a turn count ends.

### Concentration enforcement

Four enforcement points.

**End-of-turn channel check** (during *Apply Per-Turn Cleanup*): for each of the Combatant's Concentration Entries, if `channeled_this_turn` is false **and** the entry's mode is not `auto`, end the Concentration — remove the entry and notify the source domain via *End Concentration*. Each entry is checked on its own: of two casts of one Spell, the one channeled goes on and the other ends. An aimed cone is channeled by aiming it (*An aimed cone*).

**End-of-turn cast check** (during *Apply Per-Turn Cleanup*): for each of the Combatant's Casting Entries, if `committed_this_turn` is false, cancel the Long Cast — remove the entry and notify the source domain via *Cancel Long Cast* with `reason: incomplete_commit` — whether it is counted in turns or on the clock, ready or not (*Long Cast → Maintaining*). Otherwise, for an entry counted in turns and not yet ready, decrement `turns_remaining` by 1; at 0 the cast is ready, and the source domain is told so (`cast_ready`).

**Concentration Damage Save** (during *Apply Damage*): for each Concentration or Casting Entry on the defender, build a check Roll keyed by the entry's `cast_skill` and add a `Circumstance` Penalty of magnitude `spell_tier + damage_dealt` to `bonus_penalty_list`. Resolve through Dice / Check Resolution; TN clamping and outcome are theirs to compute. On failure: for Concentration Entries, end the Concentration as above; for Casting Entries, *Cancel Long Cast* with `reason: damage`. The penalty is unstacked within the entry — Combat appends a single Penalty entry; Roll Resolution's same-type stacking handles interaction with any other Circumstance Penalties already on the Roll.

**Cannot act**: a Combatant for whom *Creature Can Act?* is false channels nothing and casts nothing. Every Concentration Entry it holds ends at once — whatever its mode, an `auto` strike and a timed channel included — each as *End Concentration* ends it, with what its cast laid. Every Casting Entry it holds is dropped with them, ready or not, and the `casting` they laid is lifted: nothing is resolved and nothing is given back, as when a cast is stopped. It is enforced after every change to the game, whatever made it — damage, a Condition, an attribute at zero — and at the start and the end of *Advance Turn*; outside Combat as in it. A Combatant that can act again gets nothing back. A Condition that leaves the Combatant its turn (stunned, distracted, pinned) ends nothing here: the end-of-turn channel check is what ends a channel it could not keep up, and the end-of-turn cast check a cast it could not maintain. A `casting` laid by hand is the Game Master's to take off.

### Long Cast

A Spell whose casting time is longer than the turn it is cast in is a **Long Cast**: a time in minutes, or of two turns or more, fixed or random (`../abilities/abilities_design.md` → *Resolve a Catalog Ability's activation time*). A Potion is drunk in its Main Action whatever its Spell's casting time, and is never a Long Cast. A Scroll takes its Spell's (*From a Scroll*, below).

**Beginning.** A Long Cast is cast in two steps. *Cast* first **begins** it, as the caster's Main Action: the Spell's Mana is paid, its casting time is settled — a random time is rolled then, each die from 1 to its size, summed; a preview rolls nothing and names the dice — and *Begin Long Cast* holds the caster for it. Nothing else happens yet: no check is rolled, no Combat Pool dice are spent, no target is chosen, no Effect is applied and no Area is placed.

- **Minutes** run on the clock. The cast is ready that many minutes of Rounds after the current Round (Timekeeping's Round Length says how many Rounds a minute is; rounded down), in Combat and out of it, and it goes on through *Start Combat* and *End Combat* — maintained while a fight lasts (*Maintaining*).
- **Turns** are the caster's own: the turn the cast is begun in and the turns after it, the last of which is the turn it is finished on. A cast of two turns is begun on one turn and finished on the caster's next; a longer one is maintained on each turn between. A cast the end of the fight finds unfinished is ready at once.

A casting time that cannot be counted holds nobody — turns out of Combat, minutes where there is no clock: that Spell is cast at once, in one step, as any other.

**While casting.** A Combatant with a Casting Entry carries the **`casting`** Condition (`../conditions/conditions_effect_names.yaml`: the flags `cast_only` and `cannot_react`). Combat lays it on the Creature with its first Casting Entry, under the Source ID `long_cast`, and lifts it with its last — the cast finished, stopped, broken by damage, dropped by the end-of-turn cast check or with a caster that cannot act, or the Combatant removed. Such a Combatant:

- takes **no actions** but the cast's own. Its turn offers to maintain the cast, to stop it and to end the turn — and to finish it, once the cast is ready — and nothing else (*Cast Only?*).
- has **no Reactions**: *Creature Can React?* is false (*Defensive Actions → No reactions*). A Saving Throw is not a Reaction, but a Strength or Dexterity one is not rolled without Reactions, and what a Saving Throw does to the cast is undecided (*Saving Throws*).
- is shown as casting: the Spell, its casting time as it came out, and when it is ready — or that it is.

Conditions are stored apart from the Combat State, so a Combat State that is loaded brings each Creature's `casting` back in step with its Casting Entries (*Sync Casting Conditions*). Where the catalog holds no `casting`, the Casting Entry holds its caster alone.

**Maintaining**. A Long Cast is kept up turn by turn. On each of its own turns in Combat the caster **maintains** it (*Maintain Long Cast*), which takes every Main Action of a full turn — all {{Main Actions Per Turn}}, none of them spent before — or the cast ends with that turn (*End-of-turn cast check*). A cast that ends so is not resolved and gives nothing back, as when it is stopped.

- **The turn it is begun in** is given to it by beginning it, and is not maintained.
- **Once it is ready** the caster finishes it, as its Main Action, and that turn needs no maintaining; or maintains it, to keep it ready. Left alone, it ends with the turn like any other.
- **Fewer Main Actions.** A caster whose turn grants fewer than `MAIN_ACTIONS_PER_TURN` (stunned, distracted — *Conditions on a turn → Main Actions*) cannot maintain, and the cast ends with that turn. One that cannot act at all loses it at once (*Concentration enforcement → Cannot act*).
- **On the clock.** A cast in minutes is maintained like any other while Combat lasts, from its caster's first turn in a fight it was begun before. Outside Combat there are no turns, and nothing is owed.
- **One at a time.** Maintaining takes the whole turn, so of two casts a Combatant holds only one is kept.
- **`casting` laid by hand** is not maintained: it holds its Combatant until it is taken off or its turns run out.

**`casting` laid by hand.** The Game Master may lay `casting` on any Combatant through *Add Condition*, with or without a count of turns — a ritual, a working no Spell stands for, a casting time the app does not count. It holds the Combatant as a Long Cast does — no Reactions, and a turn that offers *Stop casting* and End Turn alone — and is not maintained. *Stop casting* is then *Remove Condition*, the caster's own choice on its turn or the Game Master's at any time; with a count of turns the Condition also ends by itself (*Conditions on a turn → Timed in the Creature's own turns*). Nothing is resolved as it ends: what the casting did is the Game Master's to say. *Remove Condition* with `casting` on a Combatant that does hold Casting Entries stops those casts.

**Ready.** A cast on the clock is ready once the current Round reaches `ends_on_round`; a cast counted in turns, once `turns_remaining` is 0 (*End-of-turn cast check*). A ready cast still holds its caster, and is kept up like any other until it is finished (*Maintaining*).

**Finishing.** The caster finishes a ready cast through *Cast*, as its Main Action. The Spell is then resolved as any Spell is — its check rolled with Combat Pool dice, its targets chosen, their Saves rolled, its Effects applied, its Area placed, its Concentration begun — except that its Mana, paid as the cast began, is not paid again. *Finish Long Cast* drops the entry as the cast is committed. A caster that no longer has the Spell (the Item that granted it put away) still finishes the cast it began.

**Stopping.** *Cancel Long Cast*: the caster's own choice on its turn, or the Game Master's at any time (*Clear Counter* with `casting`). Nothing is given back — the Mana is spent.

**From a Scroll.** A Scroll of a Spell that is a Long Cast begins it as any caster does, as its reader's Main Action: the casting time is settled and the reader is held for it. It costs no Mana, at the beginning or at the end. The Scroll is used up as the cast begins — a cast stopped or broken gives it back no more than it would Mana. The cast is held under the name the Spell has at the Scroll's Tier, with the Skill its reader took for it, and its reader finishes it through *Cast* like any other: it need not know the Spell. A casting time that holds nobody (turns out of Combat, minutes with no clock) leaves the Scroll read at once, in its Main Action.

### Roll Tables of a Spell

A Spell may name Roll Tables its caster rolls (`roll_table`, `../abilities/abilities_design.md` → *Roll Tables*): Hearsay draws its spirits on *Town Spirits*, then *Spirit Interests*.

**The check.** Such a Spell rolls its casting check even when it has no Save, attack roll or damage: its Successes are how many times the tables are rolled. One that names no `target`, Save, attack roll or Area is aimed at nobody.

**A draw.** One draw rolls each of the Spell's tables, in the order the Spell names them. A table is rolled once, on its own die; when the row it lands on names tables to roll next (`roll`), they are rolled the same way, in order, before the Spell's next table. A table that is named but not written yet is not rolled, and is reported as such.

**When.** *Cast* makes **one draw per Success** of the casting check as the cast is committed — for a Long Cast, as it is finished, never as it is begun. A preview rolls nothing: it names the tables and how many times they would be rolled. A check with no Success draws nothing.

**What is kept.** Each draw reads table by table — the table, then the rows landed on from the first to the last it sent to — with the dice as they fell:

`Town Spirits: Humanoid → Baker · Spirit Interests: Something lost or taken (d10: 5, 2, 3)`

The draws are returned with the committed cast and kept on the caster (`drawn`), in place of what the same Spell drew before, until the Game Master clears them (*Clear Counter* with `drawn`). They are the Game Master's to read and to tell: Combat applies nothing from a row. A casting check that was a Critical is kept with them (*A Critical*); what it adds (Hearsay's extra answer) is the Game Master's as well.

**What the players are told.** How many draws the committed cast made, and nothing of what they drew: no table, no row, no die. The count is named in the word the first of the Spell's tables gives a draw (`Roll Table Draw Names` in `../abilities/abilities_config.yaml`), or in draws where it gives none, and a check with no Success is told as none. Nothing is told as a Long Cast is begun, or by a preview.

### Channeling and Dice Cap

Channeling — fueling a fire-mode channel's effect Roll — is an exception to the Dice Cap rule. A Combatant may spend on a channel as many dice as its Combat Pool has left; Dice Cap (from Proficiencies) does not apply. A channeled Spell not channeled on a turn ends with that turn, the turn it was cast aside. An `auto` Spell's strike is an ordinary Roll, and the Dice Cap applies to it.

### Drift detection (Stale Combat)

The expected Round at any moment during Combat is `combat_anchor.round_of_day + floor(elapsed_time_ticks / Time Ticks Per Round)`, mod `Rounds Per Day` (with the appropriate Day rollover into `combat_anchor.day_index`). Combat compares this to Chronicle's canonical Timestamp on every *Is Stale?* call. Mismatch indicates time advanced through a non-Combat path while Combat was still active. No automatic remediation in this design — the stub layer is expected to flag the condition and request a Reroll Initiative to resync.

## Per-turn / per-round cleanup

**Apply Per-Turn Cleanup** (called as part of *Advance Turn* on the outgoing Combatant):
- `luck_points` is **not** cleared here: a Luck pool is spent on the turns that follow, and ends in *Apply Per-Turn Setup*.
- The Combat Pool is **not** refilled here. It refills when the Combatant's next turn is started (*Start Turn*), so a spent pool stays spent until then. (Combat itself starts every Combatant's pool empty — see *Start Combat*.)
- Run the End-of-turn channel check.
- Run the End-of-turn cast check.
- Reset `channeled_this_turn` to false on each of the Combatant's Concentration Entries (ready for next turn).
- Reset `committed_this_turn` to false on each of the Combatant's Casting Entries, as *Start Turn* does again: each turn is the caster's to give (*Long Cast → Maintaining*).
- Ask the outgoing Combatant the `on_end_of_turn` Saves of the Zones it stands in (*Area Saves*).
- Count the turn off the outgoing Combatant's Effects timed in turns (Conditions' *End Turn* — see *Conditions on a turn*).

**Apply Per-Turn Setup** (called by *Start Turn* on the Combatant whose turn is started, and by *Advance Turn* on every Dead Combatant it passes over on the way):
- Clear `luck_points`. No Condition keeps them: a Combatant that cannot act, is Dying or is Dead loses its Luck Points when its turn comes round, like any other. Luck an Item gives lasts its own time (`../equipment/equipment_design.md` → *Named Items*).

**Apply Per-Round Cleanup** (called as part of *Advance Time Tick* when `time_tick` resets to 1):
- No per-Round Concentration bookkeeping is required under the per-turn channel model. Place for future per-Round housekeeping.

DM Luck Points are **not** cleared by either cleanup; they clear only at *End Combat*.

## Atomic state persistence

Mutations write `encounter_data.json` atomically. Reads at startup are tolerant: missing state file → empty Combat (`time_ticks_per_round = null`). The rules file is loaded only at boot; mid-session changes to combat tunables require a restart.

## Responsibilities

### Owned by the encounter domain

- The single in-memory Combat: combatants, per-Combatant Time Tick Schedule, Time Tick, Time Ticks Per Round, Combat Anchor, Acting Combatant ID.
- Combat ID allocation and the two-ID identity scheme.
- Turn ordering via Initiative String compare within a Time Tick.
- Time Tick Schedule computation per Combatant.
- Acting Combatants determination per Time Tick (internal — drives *Advance Turn* / *Advance Time Tick* picks).
- Chronicle notifications: *Advance current Timestamp* on Round wrap.
- Initiative dice count and Combat Pool derivation via `creature_lookup`.
- Initiative reroll: rolling through Dice Resolution, applying combat-specific Luck and Insight.
- Combat Pool computation, Spend, Reset.
- Action Economy rules: Main / Bonus / Free / Reaction categories, minimum costs, Reaction allowances and scoping.
- A Spell's action: which casts spend a Main Action, and the Reaction Spells cast on another Combatant's turn.
- Granted Action registry and dispatch.
- Attacker Bonus eligibility: Flatfooted, Unaware. Unaware ("has not yet acted") is inferred from the Round and initiative order — a Combatant is Unaware only in Round 1, before its turn comes up (it sits later in the Round's turn order than the Acting Combatant); from Round 2 on everyone has acted. It is not a stored flag. Hidden is resolved per attacker-defender pair and grants the Unaware Bonus on that attack. A Creature with one of the `Flatfooted Suppressors` ({{Flatfooted Suppressors}}) is never caught Flatfooted or Unaware.
- Concentration: per-Combatant Concentration entries, per-turn channeling enforcement, damage-triggered saves, end-of-spell notification to the source domain.
- Long Cast: per-Combatant Casting entries, a cast begun and later finished by its caster, the casting time settled as it is begun, casts on the clock and casts counted in turns, no actions and no Reactions while casting, a cast maintained with its caster's Main Actions turn by turn and ended when it is not or when its caster cannot act, a cast ready at zero turns_remaining or at the entry's Round, damage-triggered saves, cancellation notification to the source domain.
- Roll Tables of a Spell: one draw per Success as the cast is committed, each table's `roll` chain followed, the draws kept on the caster until cleared.
- An aimed cone: the Saves rolled against a cast kept on its Concentration Entry, one Save per creature per cast, the cast repeated as the turn's channel for no Mana.
- Telling a Critical on a cast: a Save that was made, by the saver's Aces and what it was made by; the casting check with nothing rolled against it.
- Severity Calculation including Runtime Bucketing, pre-bucketing Damage Type Mechanics, and routing the result to Conditions.
- Damage Type catalog (`encounter_config.yaml`).
- Damage Type side-effect routing (`APPLY_ACID_DAMAGE`, Shock apply, etc.).
- Telling Dice Resolution which Damage Type's `critical_value` applies via *Critical Modifier For*.
- What a Condition does to a turn: the turn upkeep (expiry, Burning, Regeneration), the Main Actions a turn grants, who may react, the aggressive actions a Condition holds back and the Conditions a hostile action ends, and laying the Conditions a Save's outcome names.
- Luck Points (per-Combatant; per-turn clear).
- DM Luck Points (Combat-level; per-Combat clear).
- *Is Stale?* drift detection against Chronicle.
- Atomic state persistence and load.

### Explicitly *not* owned here

- **Round, Day, Time of Day, Game Day** — Chronicle owns the canonical Timestamp; Timekeeping owns calendar arithmetic.
- **Creature attributes, max HP, Tier, equipment, ability lists** — read through `creature_lookup`.
- **Generic Reroll Operation and Value Adjustment semantics** — Dice Resolution. Combat owns the *initiative-specific* variants because initiative has no Target Number.
- **Hit points, conditions, Magic Toxicity, Shock, Acid Counter, Mana, Active Effects** — Conditions owns the storage; Combat invokes the Conditions APIs to mutate it.
- **Spell mechanics** — Spells own how a spell works. Combat presents Granted Actions for spells that surface a combat action; Combat does not interpret what the spell does on resolution.
- **Bonus Type names** — Abilities owns the canonical list. **Per-Bonus-Type stacking** — owned here (Combat).
- **Multiple concurrent Combats** — by design, one fight at a time.
- **Validation of Damage Type names against any external catalog** — the catalog *is* `encounter_config.yaml`'s damage_types section.

### Unassigned (no current owner)

- **Downtime.** The non-Combat activities a Creature performs between Combats — rest, recovery of HP and mana, downtime ritual casting, surgery, medical services, and similar passage-of-time activities. Lives in Combat for now because the action economy and recovery rules grew out of Combat; the domain may be renamed (e.g. *Encounters*) once the scope settles. Timekeeping advances the calendar but does not own downtime activities. Mechanics to be designed.
- **The full attack-resolution pipeline.** *Attack / Cast / Use Item* are declared but the multi-step pipeline (Roll construction → Check Resolution → ally Reactions → Apply Damage) is future work. Pieces exist, the composition does not.
- **Non-divisible Turns Per Round mixes.** When a Combatant's `Turns Per Round[tier]` does not divide cleanly into the active Time Ticks Per Round (e.g., 3 vs 5), the floor-midpoint formula produces unevenly-spaced time ticks. Needs explicit LCM-based handling.
- **Initiative reroll edge cases.** Multiple iterations of Insight on the same dice list may repeatedly pick the same die unless values change.
- **Reserved Defense Dice / ally-block flow** (e.g. Spiritual Shield). Combat's Granted Action registry can carry such an action, but the exact integration with the attack pipeline depends on the pipeline landing first.
