@chapter 11 Conditions

# Conditions

@implementation
Owns per-Creature mutable state that isn't part of the Creature's base definition: HP damage counters, Ability Damage, Temporary Hit Points, Mana Spent, Magic Toxicity, Shock, the Acid Counter, Active Afflictions, and Active Effects. Conditions is deliberately ignorant of who or what produces those effects — sources are identified by opaque Source IDs and Tier values, never by spell or item identity.

Sibling domains:

- **Combat** runs Severity Calculation, then hands Conditions a per-Severity damage map and routes Damage Type side-effects (Acid Counter, Shock) through Conditions' APIs.
- **Dice Resolution** owns Roll mechanics. Conditions builds save Rolls and invokes Dice Resolution; the per-Bonus-Type stacking rule used at Modifier Lookup matches Dice Resolution's.
- **Creatures** owns Mana Max, attribute scores, max HP, and the Charisma / Tier values that feed the Toxicity Threshold. Conditions exposes inputs; the caller folds them into derived values.
- **Abilities** declares Effect Names. Conditions is the validation seam — unknown Effect Names raise at apply time.

## Damage

@player
Every point of damage has a **severity**: **minor**, **moderate** or **major**. The more severe it is, the slower it heals. Your hit points are your maximum (Chapter 6) less all the damage you carry.

Physical damage is split by severity. One share is the threshold of the weapon or of the damage type, plus the target’s damage resilience (Chapter 9). The first share is minor damage, the next share is moderate, and the rest is major.

*Example.* A hit deals you 6 physical damage. The weapon’s threshold is 3 and your damage resilience is 1, so a share is 4: you take 4 minor and 2 moderate damage.

Each point of major damage you carry lowers your maximum combat pool (Chapter 10) by {{Combat Pool Loss Per Major Damage}} dice, to no less than 0, until it is healed. The dice are gone at once, from what you have left this turn too.

*Example.* Your combat pool is 14 dice and you have 9 left when you take 3 major damage. Your combat pool is now 8, with 3 left. It refills to 8 each turn until the major damage heals.

**Temporary hit points** take damage before you do, the most severe damage first. You hold one grant at a time, and a new grant replaces it only if it is larger. They end with the effect that granted them.

## Healing

@player
A heal names an amount for each severity. Apply the most severe first. What an amount cannot use flows down to the next severity, never up, and what is left after minor damage is lost.

*Example.* A spell heals 1 major, 1 moderate and 1 minor damage, and you carry 3 moderate damage. The major point flows down, so you heal 2 moderate damage. The minor point is lost.

**Regeneration.** A creature that regenerates heals its tier + {{Regeneration Minor Per Turn Bonus}} minor damage at the start of each of its turns, 1 moderate damage every {{Regeneration Moderate Interval Turns}} turns and 1 major damage every hour. At the end of each hour any lost limbs regrow and any blindness is cured. None of this happens while it carries an unhealed acid or fire wound. It always has a Morale bonus to saves against bleeding and poison of twice its tier.

## Ability damage

@player
**Ability damage** harms an attribute instead of your hit points. It has the same severities as other damage and heals the same way. Each point lowers the attribute by 1 until it heals.

- Within one severity, a heal mends the attribute that was damaged first.
- When your maximum mana falls below the mana you have, you lose the difference, and it does not return when the damage heals.

An attribute reaching zero from damage or spell effects leaves you prone and paralyzed if it is Strength or Dexterity, dead if it is Constitution, or unconscious otherwise. Any attribute receiving more than {{Death Multiplier}} times its undamaged score in damage instantly kills a creature.

## Magic toxicity

@player
**Magic toxicity** is the residue magic leaves in a body. Healing spells, recharge spells and the Harm spell inflict toxicity, as do potions and oils.

A spell or item’s **minimum toxicity** is the least it can inflict. Nothing reduces its toxicity below that.

Your **toxicity threshold** is your Charisma × ({{Toxicity Threshold > Added To Tier}} + your tier), and never less than {{Toxicity Threshold > Minimum}}.

- At or over your threshold you are **oversaturated**: magic that heals you or restores your mana has no beneficial effect, but still adds its toxicity.
- While you are oversaturated, magic toxicity inflicts 1 {{Toxicity Damage Severity}} Charisma damage for each point you gain, whatever its source, which lowers your threshold.
- Effects bringing you past your threshold work as normal and inflict no damage, provided you were not oversaturated when they were cast.

*Example.* With Charisma 12 at tier 2, your threshold is 36. At 34 magic toxicity you drink a healing potion that adds 4. It heals you in full, and your magic toxicity rises to 38: you are now oversaturated. A second potion heals nothing, raises your magic toxicity to 42 and inflicts 4 Charisma damage: your Charisma is now 8 and your threshold 24.

@implementation
**Oversaturated.** `magic_toxicity ≥ threshold`, read before a cast's own toxicity lands. *Apply Magic Toxicity* never refuses: the caller asks *Oversaturated?* first and withholds the healing and the restored mana. Magic that does neither lands as usual.

**Toxicity Damage.** All of an increase on an Oversaturated Creature is dealt to it as Charisma Ability Damage at the `Toxicity Damage Severity`, whatever added it. An increase that takes it to or past the threshold deals none.

A Creature whose Save negates a Spell takes none of its toxicity: the caller does not make the call. One whose Save halves it (Harm) takes all of its toxicity.

## Afflictions

@player
An **affliction** is an ongoing harm such as bleeding, a poison, a disease or a curse. Each has a **potency**, its strength. An affliction you already carry adds the new potency to its own.

A spell’s affliction has potency equal to the spell’s damage + double its tier. Saves do not lower it.

An affliction that enters through a wound uses the damage after armor; no damage, no affliction. Any other ignores armor.

An affliction resolves once every round or once every day, as its entry says. In combat, one that is due resolves at the start of your first turn of the round. If time is skipped, it resolves once for each interval that passed. When it resolves:

1. **Save.** Make the save it names, at a competency (focus) penalty of 1 for every {{Potency Divisor}} potency. The creature that inflicted it counts for ascendancy (Chapter 3); of several, the one of the highest tier.
2. **Harm.** Its **magnitude** is {{Base Affliction Magnitude}}, plus 1 for every {{Potency Divisor}} potency, less 1 for each net success above 0 on the save. You take that many points of the damage it names. An affliction that causes a condition causes it if any magnitude is left.
3. **Potency.** The potency falls by your tier, and by {{Default Potency Per Success}} more for each net success. Each net success below 0 raises it by {{Default Potency Per Failure}}. At potency 0 the affliction ends.

*Example.* You are tier 1 and bleeding at potency 11. The save takes a −1 penalty and the magnitude is 2. You roll 1 net success, so you take 1 minor damage. The potency falls by 1 for your tier and by 1 more for the success: it is now 9.

| Affliction | Kind | Save | Resolves | Harm |
| --- | --- | --- | --- | --- |
| bleeding | bleed | Constitution | every round | Minor damage. Each net success takes your tier off its potency, and a failed save does not raise it. |
| common venom | poison | Constitution | every round | Minor damage. |
| spider venom, Krithrak spider venom | poison | Constitution | every round | Minor Dexterity damage. |
| sleep venom | poison | Constitution | every round | Minor Wisdom damage. |
| choking death | poison | Constitution | every round | Minor Constitution damage. |
| ghoul paralysis | curse | Wisdom | every round | Paralyzed for {{conditions_afflictions.yaml > Afflictions > ghoul_paralysis > effect > duration_rounds}} round. |
| sleeping sickness | disease | Constitution | every day | Moderate Charisma damage. Net successes do not lower its potency. |
| ghoul fever | disease | Constitution | every day | Moderate Constitution damage. |

## Shock, acid and burning

@player
**Shock.** At the start of your turn, after your combat pool refills, each point of shock you carry takes one die out of it and is gone. Shock the pool cannot cover waits for your next turn.

**Acid.** Acid damage adds to your **acid counter**. At the start of each of your turns, halve the counter; you and your armor take that much minor damage. Washing ends it.

*Example.* An acid hit deals you 7 damage, so your acid counter is 7. On your next turn it falls to 3 and you take 3 minor damage. The turn after, it falls to 1 and you take 1. Then it ends.

**Burning N.** N + 1 fire damage at the start of each of your turns. N is a tenth of the damage that set you alight (minimum effect tier). A Dexterity save as a main action, or water, ends it.

## Conditions

@player
A **condition** is a named state. It lasts as long as its cause says.

A condition's effects never apply to saves against that condition.

@implementation
**A Save against a Condition** is one that ends it or steps it down, or the Save of a cast that may lay it on a Creature that has it already. The Modifiers that Condition gives the save are left out (*Get Modifiers*, `except`); those of every other Condition count.


### Senses

@player
| Condition | Effect |
| --- | --- |
| dazzled | {{conditions_effect_names.yaml > Effect Names > dazzled > mechanics > 0 > amount}} circumstance on attack rolls and Wisdom-based skill checks. |
| clouded vision | Every creature has partial concealment against you. |
| blind | You cannot see: every creature has full concealment against you, and sight-based perception fails. |
| ringing ears | Initiative dice multiplied by {{conditions_effect_names.yaml > Effect Names > ringing_ears > mechanics > 0 > factor}}; {{conditions_effect_names.yaml > Effect Names > ringing_ears > mechanics > 1 > amount}} circumstance on casting checks for spells with verbal components. |
| muffled hearing | Initiative dice multiplied by {{conditions_effect_names.yaml > Effect Names > muffled_hearing > mechanics > 0 > factor}}; {{conditions_effect_names.yaml > Effect Names > muffled_hearing > mechanics > 1 > amount}} circumstance on casting checks for spells with verbal components. |
| deafened | You cannot hear. Initiative dice multiplied by {{conditions_effect_names.yaml > Effect Names > deafened > mechanics > 0 > factor}}; {{conditions_effect_names.yaml > Effect Names > deafened > mechanics > 1 > amount}} circumstance on casting checks for spells with verbal components. |
| silenced | You cannot speak or cast spells with verbal components. |
| partial concealment | Every ace on an attack or sight-based check against you, or made through the concealment, is rerolled. |
| full concealment | Every success on an attack or sight-based check against you, or made through the concealment, is rerolled. |
| unseen | Observers who cannot see you give you full concealment and are flatfooted against you. |

Dazzled, clouded vision and blind are one ladder, from least to most severe; so are ringing ears, muffled hearing and deafened, and partial and full concealment.

### Fear and the mind

@player
| Condition | Effect |
| --- | --- |
| shaken | {{conditions_effect_names.yaml > Effect Names > shaken > mechanics > 0 > amount}} morale on every check. |
| frightened | {{conditions_effect_names.yaml > Effect Names > frightened > mechanics > 0 > amount}} morale on every check. You must flee from the source. |
| panicked | {{conditions_effect_names.yaml > Effect Names > panicked > mechanics > 0 > amount}} morale on every check. You must flee from the source and drop what you hold. |
| flustered | {{conditions_effect_names.yaml > Effect Names > flustered > mechanics > 0 > amount}} morale on your actions, not on saves. |
| rattled | {{conditions_effect_names.yaml > Effect Names > rattled > mechanics > 0 > amount}} morale on your actions, not on saves. |
| humiliated | {{conditions_effect_names.yaml > Effect Names > humiliated > mechanics > 0 > amount}} morale on your actions, not on saves. |
| guileless | {{conditions_effect_names.yaml > Effect Names > guileless > mechanics > 0 > amount}} circumstance on every check, and your bonuses to deception do not count. A lie prepared beforehand and told unchanged is rolled as if you were not guileless. |
| confused | {{conditions_effect_names.yaml > Effect Names > confused > mechanics > 0 > text}} |
| won over | You act one step friendlier toward the creature that won you over. |
| charmed | You treat the creature that charmed you as a trusted ally. |
| enthralled | You want to do whatever the creature that enthralled you requests. |
| compelled | You are forced to obey a command. |
| covetous | You must have the object. You spend your turns taking it, by force if someone else holds it. While you hold it, you attack only those who try to take it. |
| dominated | You obey the commands of the creature that dominates you. |
| lulled | You take no aggressive action. It ends when a hostile action is aimed at you or an ally. |
| despondent | You cannot move, and you have no reactions. |
| dispassionate | You have no morale bonuses or penalties. Fear and other emotion effects on you are suppressed. Raging creatures immediately end their rage. |
| challenged | You may attack only your challenger, who deals you extra damage. It ends if the challenger is out of range. |
| hyped | +{{conditions_effect_names.yaml > Effect Names > hyped > mechanics > 0 > amount}} competency (focus) on damage; {{conditions_effect_names.yaml > Effect Names > hyped > mechanics > 1 > amount}} on attacks. |
| frenzied | +{{conditions_effect_names.yaml > Effect Names > frenzied > mechanics > 0 > amount}} competency (focus) on damage; {{conditions_effect_names.yaml > Effect Names > frenzied > mechanics > 1 > amount}} on attacks. |
| berserk | +{{conditions_effect_names.yaml > Effect Names > berserk > mechanics > 0 > amount}} competency (focus) on damage; {{conditions_effect_names.yaml > Effect Names > berserk > mechanics > 1 > amount}} on attacks. |

Ladders, from least to most severe: shaken, frightened, panicked; flustered, rattled, humiliated; won over, charmed, enthralled; compelled, dominated; hyped, frenzied, berserk. Fear escalates, as fatigue does: becoming shaken or frightened again while already under it moves you one step up. The other ladders do not escalate.

### Body and action

@player
| Condition | Effect |
| --- | --- |
| distracted | One main action a turn instead of {{Main Actions Per Turn}}, and no reactions. |
| sickened | {{conditions_effect_names.yaml > Effect Names > sickened > mechanics > 0 > amount}} circumstance on every check. You cannot eat, drink or use potions. |
| nauseated | You may only take a single move action each turn. No reactions. |
| stunned | No main actions, no reactions, and an empty combat pool. |
| paralyzed | You cannot move or act. |
| unconscious | You cannot act and are unaware. Your Strength, Dexterity, Intelligence, Wisdom and combat pool are {{conditions_effect_names.yaml > Effect Names > unconscious > mechanics > 3 > value}}. |
| asleep | You are helpless and unaware until you wake. |
| prone | Melee attacks against you gain +{{conditions_effect_names.yaml > Effect Names > prone > mechanics > 1 > amount}} circumstance; ranged attacks against you take {{conditions_effect_names.yaml > Effect Names > prone > mechanics > 0 > amount}}. |
| hampered | Your speed is multiplied by {{conditions_effect_names.yaml > Effect Names > hampered > mechanics > 0 > factor}}, and you cannot run. In difficult terrain you move at a quarter of your speed. |
| held | You cannot move. {{conditions_effect_names.yaml > Effect Names > held > mechanics > 1 > amount}} circumstance on Strength and Dexterity checks; attacks against you gain +{{conditions_effect_names.yaml > Effect Names > held > mechanics > 2 > amount}} circumstance. |
| pinned | You can do nothing but break free. |
| chilled | Hampered by extreme cold. |
| partially frozen | Partly encased in ice: held by extreme cold. |
| frozen | Encased in ice: helpless and held. You can do nothing but break free. |

Chilled, partially frozen and frozen are one ladder, from least to most severe. So are sickened and nauseated.

**Breaking free.** A held, pinned or frozen creature may spend a main action on an athletics or acrobatics check, whichever is better for it, without held’s own penalty. It needs {{Break Free Successes}} net successes. Breaking free of held ends it. Breaking free of frozen ends it. Breaking free of pinned leaves you {{conditions_effect_names.yaml > Effect Names > pinned > break_free > leaves}}, for as long as the condition had left to run. A condition whose `break_free` names a `check` attribute is broken by that attribute's check instead, with no skill: partially frozen by a Strength check.

### Fatigue

@player
**Fatigue** has three stages. Gaining fatigue moves you up one stage, or to the stage named if that is higher. Gaining fatigue while exhausted knocks you unconscious.

| Stage | Effect |
| --- | --- |
| winded | Strength, combat pool and speed × {{conditions_effect_names.yaml > Effect Names > winded > mechanics > 0 > factor}}. |
| tired | Strength, combat pool and speed × {{conditions_effect_names.yaml > Effect Names > tired > mechanics > 0 > factor}}. |
| exhausted | Strength, combat pool and speed × {{conditions_effect_names.yaml > Effect Names > exhausted > mechanics > 0 > factor}}. |

When a condition multiplies a value, round the loss down, not the result.

*Example.* Winded, with Strength 15 and a factor of 0.75, you lose 3.75 Strength, rounded down to 3: your Strength is 12.

### Suffocation

@player
A creature that can’t breathe makes an endurance check each round to hold its breath, at a circumstance penalty of 1 for each round it has already gone without air. Each failure adds a stage of fatigue: winded, tired, exhausted, then unconscious. An unconscious creature that still can’t breathe takes major damage equal to a quarter of its maximum hit points each round. Once it can breathe again, this fatigue ends after a minute.

## Rest and recovery

@player
Without magic you heal by **natural recovery**: **slow recovery** while you travel or stay active, **fast recovery** with bed rest and a healer’s care. Each day of recovery:

- heals damage and ability damage at the rates below;
- restores mana equal to your maximum mana ÷ {{Natural Recovery > Mana Per Recovery Tick Divisor}}, rounded down;
- clears magic toxicity equal to your Charisma ÷ {{Natural Recovery > Magic Toxicity Per Recovery Tick Divisor}}, rounded down.

Each rate is a number of points, then the number of days they take.

Minor damage:

{{table: Natural Recovery > Heal Rate > minor | columns: slow=Slow recovery, fast=Fast recovery | index: Tier}}

Moderate damage:

{{table: Natural Recovery > Heal Rate > moderate | columns: slow=Slow recovery, fast=Fast recovery | index: Tier}}

Major damage:

{{table: Natural Recovery > Heal Rate > major | columns: slow=Slow recovery, fast=Fast recovery | index: Tier}}

A rate heals its points only when its days have run out. If you leave bed rest early, the days you have rested are lost: the count starts over at the slow recovery rate. Rest ends shock and acid, but not afflictions.

## Death

@player
When the damage you carry reaches your maximum hit points you are **dying**: you are unconscious, and your afflictions still resolve. You wake when healing brings your damage below your maximum.

You are **dead** when any one of these reaches its limit:

| Track | You die when |
| --- | --- |
| Hit points | The damage you carry reaches {{Death Multiplier}} × your maximum hit points. |
| An attribute | The ability damage to one attribute is more than {{Death Multiplier}} × its undamaged score, or your Constitution reaches zero. |
| Magic toxicity | Your magic toxicity reaches {{Death Multiplier}} × your toxicity threshold. |

*Example.* With 20 maximum hit points, you are dying at 20 damage and dead at 40.

## Common types

### Conditions State

The full per-Creature state, sufficient to round-trip through serialization.

| Field | Type | Default on load | Description |
|---|---|---|---|
| `hp_damage` | map of Severity → integer | empty (all zeros) | Accumulated HP damage per Severity. Each counter ≥ 0. Severity keys match the canonical Severity list owned by Combat (see `encounter_glossary.md`). Missing Severity keys default to 0. |
| `ability_damage` | map of Severity → ordered map of attribute → integer | empty | Ability Damage per attribute per Severity. Insertion order across attributes is preserved so the Heal Cascade can pop FIFO. Entries with zero damage are pruned. |
| `temporary_hit_points` | Temporary HP Grant or null | null | At most one grant. Null when no grant is active. |
| `mana_spent` | integer | 0 | Mana the Creature has consumed since last at full. Non-negative; never exceeds the Creature's Mana Max (supplied by the caller). Current Mana is derived as `mana_max − mana_spent`. |
| `mana_max_lost` | integer | 0 | How far Ability Damage had lowered Mana Max when *Follow Mana Max* last ran. |
| `magic_toxicity` | integer | 0 | Magic Toxicity counter. Non-negative. |
| `shock` | integer | 0 | Shock counter. Non-negative. |
| `acid_counter` | integer | 0 | Acid Counter. Non-negative; zero means the counter is absent. |
| `afflictions` | ordered map of name → Active Affliction | empty | Insertion order preserved. |
| `effects` | list of Active Effect | empty | Append order preserved. Replace-by-Source-ID is in-place. |
| `named_effect_mechanics` | list of Named Effect Mechanic | empty | The Mechanics of applied Effect Names that are not Modifiers (flags, value adjustments, rerolls, display rules). Same replace-by-Source-ID rule as `effects`. |
| `regen_turns` | integer | 0 | Turns counted toward the next Moderate mended by Regeneration (see *Regeneration*). |
| `regen_major_round` | integer or null | null | The Round the next Major mended by Regeneration is due (see *Regeneration*). Null until the count first starts. |

Every field has a documented default, so a freshly-spawned Creature can be persisted as `{}` and Load State fills in the rest. The defaults are equivalent to "no state of that kind" — zero counters and spend, no grants, no Afflictions, no Effects.

### Module-level State

In addition to per-Creature Conditions State, Conditions tracks one module-level collection: the Zone Effects list. Zone Effects are not associated with any single Creature; they are spatial objects affecting any Creature whose Token enters their footprint. The list lives alongside the per-Creature records in the same persisted state file.

| Field | Type | Default | Description |
|---|---|---|---|
| `zone_effects` | list of Zone Effect | empty | All currently active Zone Effects across the Campaign. See *Zone Effect* below. |

### Temporary HP Grant

| Field | Type | Default | Description |
|---|---|---|---|
| `amount` | integer | required | Pool size remaining. Decreases as damage is absorbed. |
| `source_id` | string | required | Opaque caller-supplied identifier. |
| `ends_on_round` | integer or null | null | When non-null, expiry sweeps clear the grant once `Current Round ≥ ends_on_round`. Null means permanent until explicitly removed. |

### Active Affliction

| Field | Type | Default | Description |
|---|---|---|---|
| `potency` | integer | required | Current Potency. Always ≥ 1 while the entry exists. Named distinctly from Damage Severity to avoid confusion — the two concepts have no relationship. |
| `inflicting_tier` | integer | required | Highest Tier among inflicters since this entry was last absent. Accumulated as `max(existing, new)`. |
| `next_resolution_round` | integer or null | null | The absolute round count at which this Affliction next becomes due for resolution. Set when the Affliction is inflicted (`current_round + Frequency Rounds[save_frequency]`). Null when the caller chose not to schedule. |

### Active Effect

| Field | Type | Default | Description |
|---|---|---|---|
| `target_key` | string | required | Opaque key naming what the Effect adjusts. |
| `bonus_type` | string | required | Drawn from the Abilities domain's Bonus Types List. Opaque to Conditions. |
| `amount` | signed integer | required | Magnitude of the modifier. A positive value is a Bonus; a negative value is a Penalty; zero is legal but has no mechanical effect. |
| `ends_on_round` | integer or null | null | Expiry sweep clears the entry when `Current Round ≥ ends_on_round`. Null means permanent until explicitly removed. |
| `source_id` | string | required | Opaque caller-supplied identifier. Re-applying the same `source_id` overwrites in place. |
| `metadata` | dict | `{}` | Caller-supplied. Conditions does not interpret. |
| `turns_left` | integer or absent | absent | Present on an Effect timed in the Creature's own turns: the turns it still lasts. *End Turn* counts it down. |

### Named Effect Mechanic

One non-Modifier Mechanic of an applied Effect Name.

| Field | Type | Default | Description |
|---|---|---|---|
| `source_id` | string | required | `<source_id>:<index>`, per *Apply Named Effect*. |
| `effect_name` | string | required | The Effect Name it belongs to. |
| `kind` | string | required | The Mechanic kind (`flag`, `set_value`, `scale_value`, `reroll`, `nudge`, `display`). |
| `data` | dict | required | The Mechanic as the catalog wrote it. |
| `ends_on_round` | integer or null | null | As on an Active Effect. |
| `turns_left` | integer or absent | absent | As on an Active Effect. |
| `metadata` | dict or absent | absent | The numbers the Effect was applied with (Burning's N under `burning`). |

### Zone Effect

A Zone Effect lives at the Conditions module level, not on any single Creature's Conditions State. The paired spatial record lives in Atlas (see `../atlas/atlas_design.md`).

| Field | Type | Default | Description |
|---|---|---|---|
| `source_id` | string | required | Opaque identifier shared with the paired Atlas Zone. Acts as the key for lookup, replacement, and removal. |
| `atlas_zone_id` | Zone ID | required | The Atlas Zone this Effect is paired with. Populated when Conditions calls Atlas's *Place Zone* during *Create Zone Effect*. |
| `triggers` | Zone Triggers | `{}` | Per-trigger Save Block. See below. |
| `ends_on_round` | integer or null | null | Same semantics as Active Effect. Null means the source domain controls removal. |
| `metadata` | dict | `{}` | Caller-supplied. Conditions does not interpret. |

**Zone Triggers**:

| Field | Type | Default | Description |
|---|---|---|---|
| `on_create` | Save Block or null | null | Surfaced for every Creature whose Token is already inside the Zone when the Zone is created. |
| `on_enter` | Save Block or null | null | Surfaced for a Creature whose Token enters the Zone via *Move Token*. |
| `on_start_of_turn` | Save Block or null | null | For a Creature that starts its turn inside the Zone. The Game Master calls for it. |
| `on_end_of_turn` | Save Block or null | null | Surfaced when a Creature's turn ends while inside the Zone (Combat queries Conditions during end-of-turn cleanup). |

The Save Block shape is the same as the Save Spec in Abilities — a list of `{attribute, fail, success, fumble?}` entries — but Conditions treats it opaquely; Combat is the consumer that builds the Saving Throw.

### Severity Map

A `{minor: int, moderate: int, major: int}` dict using the canonical Severity keys. Used as input by *Apply Hit Point Damage* and *Apply Heal*, and as output by the damage-absorption result.

### Save Input

The Dice-Resolution-bound data Conditions needs to roll a save on the caller's behalf. Caller-supplied at every Affliction-resolution entry point.

| Field | Type | Description |
|---|---|---|
| `dice_count` | integer | Number of dice to roll. |
| `modifiers` | list of `(type_name, signed_value)` | Bonuses and Penalties to fold into the Roll. Conditions appends the Potency Save Penalty before invoking Dice Resolution. |
| any other Roll fields | as defined in `dice_resolution_design.md` | Passed through to the Roll struct as-is. |

## Public entry points

Function names below are conceptual labels for cross-domain reference; implementations choose the actual symbols. Where another domain's documentation already cites a name (e.g. `APPLY_HIT_POINT_DAMAGE` in `encounter_design.md`), the parenthetical here matches that name for traceability.

### Apply Hit Point Damage (`APPLY_HIT_POINT_DAMAGE`)

Inputs: a Severity Map of incoming damage.

Behavior: Run *Damage Absorption* — see Operations. Mutate `hp_damage` and `temporary_hit_points` in place.

Returns: a struct with the per-Severity amount absorbed by Temporary HP, the per-Severity amount that reached the counters, and the Source ID of any Temporary HP grant that was cleared.

The incoming amounts are trusted — Damage Reduction, Damage Resilience, runtime bucketing, and Damage Type Mechanics all run in the caller before per-Severity counts reach Conditions.

### Apply Heal (`APPLY_HEAL`)

Inputs: a Severity Map of healing.

Behavior: Run the *Heal Cascade* over `hp_damage` — see Operations. Mutate counters in place. The Temporary HP grant is unaffected. *Apply Heal* never imposes Magic Toxicity — healing potions or magical healing that produce toxicity do so by calling *Apply Magic Toxicity* separately in the caller.

Returns: a Severity Map of the amount actually healed at each Severity (post-cap, post-cascade).

### Follow Mana Max

Input: `mana_max` (with Ability Damage), `lost` (how far that is below the undamaged Mana Max).

Behavior: When `lost` differs from `mana_max_lost`, or `mana_spent` is above `mana_max` (Mana Max was lowered some other way): `current = clamp(mana_max + lost − mana_max_lost − mana_spent, 0, mana_max)`; `mana_spent = mana_max − current`; `mana_max_lost = lost`. Current Mana is kept, capped at the new Mana Max. The caller runs it whenever it reads Mana Max.

### Apply Ability Damage (`APPLY_ABILITY_DAMAGE`)

Inputs: an attribute key and a Severity Map of incoming damage.

Behavior: For each (Severity, amount > 0) pair, add to `ability_damage[severity][attribute]`. If the attribute had no prior damage at that Severity, append it to the end of the ordered map for that Severity (preserving FIFO).

Returns: nothing.

### Apply Ability Heal (`APPLY_ABILITY_HEAL`)

Inputs: a Severity Map of healing.

Behavior: Run the *Ability Heal Cascade* over `ability_damage` — see Operations. Within each Severity, attributes pop FIFO until the pool is drained. Entries that reach zero are pruned, preserving the order of survivors.

Returns: a per-Severity map of the amount actually healed at each Severity.

### Apply Temporary Hit Points (`APPLY_TEMP_HP`)

Inputs: an amount (integer), a Source ID, an optional Ends on Round (defaults to null — permanent until explicitly removed).

Behavior: Apply the *Single-Grant Replacement* rule — see Operations.

Returns: `{accepted: bool, displaced_source_id: string or null}`. `displaced_source_id` carries the Source ID of the previous grant when a new grant strictly replaces it, so the caller can cancel any logging on the old grant. Null when no previous grant existed, when the new grant was rejected, or when the new grant cleared an unset slot.

### Consume Shock (`CONSUME_SHOCK`)

Input: `max_consume` (non-negative integer).

Behavior: Compute `consumed = min(shock, max_consume)`. Decrement `shock` by `consumed`.

Returns: `consumed`.

The caller's typical pattern is `pool = max_pool − CONSUME_SHOCK(max_pool)`. Excess Shock persists across rounds — Conditions does not decay it on its own. The "Shock may take multiple turns to clear" rule falls out of `min` plus persistence.

### Apply Magic Toxicity (`APPLY_MAGIC_TOXICITY`)

Inputs: `amount` (non-negative integer), `charisma` (integer attribute value), `tier` (integer). The charisma and tier values are read by the caller from the Creatures domain and passed in.

Behavior: Run the *Magic Toxicity Update* pipeline — see Operations. The pipeline adds `amount` to `magic_toxicity` and, when the Creature was already Oversaturated, dispatches *Apply Ability Damage* against Charisma.

Returns: the Charisma Ability Damage inflicted, zero in most cases. *Toxicity Damage* gives the same number without applying anything, for a preview.

### Oversaturated?

Inputs: `charisma`, `tier`, as above.

Returns: whether `magic_toxicity` is at or above the Toxicity Threshold.

### Inflict Affliction (`INFLICT_AFFLICTION`)

Inputs: Affliction name, inflicter Tier (integer), optional Potency delta (default 1), optional `current_round` (integer).

Behavior:

1. Validate that the Affliction name exists in `conditions_afflictions.yaml`. Unknown names raise.
2. If no entry exists for this name, create one at `potency = max(1, delta)` with `inflicting_tier = inflicter_tier` and append at the end of the order. When `current_round` is supplied, schedule the new entry's `next_resolution_round` to `current_round + Frequency Rounds[save_frequency]`. When omitted, leave `next_resolution_round = null` and the caller is responsible for any scheduling.
3. Otherwise (entry exists), add `delta` to `potency` (clamped at ≥ 1) and raise `inflicting_tier` to `max(existing, inflicter_tier)`. `next_resolution_round` is left untouched — re-inflicting does not reset the schedule.

Returns: the updated Active Affliction record.

A Potency that decays to zero in a later resolution removes the entry; re-inflicting then re-inserts at the end, not in its previous position, with `next_resolution_round` set fresh from the new inflict call's `current_round`.

### Reduce Affliction Potency (`REDUCE_AFFLICTION_POTENCY`)

Inputs: Affliction name, `amount` (integer).

Behavior: drain an active Affliction's Potency by `amount` — a magical cure rather than a Saving Throw (e.g. a Heal spell clears bleeding by `spell_tier × 2` per casting success). Floor the Potency at zero; when it reaches zero, remove the entry. Unlike *Resolve Affliction*, this neither rolls a save nor applies the Affliction's per-Severity effect — it only lowers the Potency. The Affliction's catalog rule is not consulted, so the caller may cure an Affliction by name without the catalog.

Returns: the Potency actually removed (`min(amount, potency_before)`); zero when the Affliction is not active or `amount` is not positive.

### Resolve Affliction (`RESOLVE_AFFLICTION`)

Inputs: Affliction name, a Save Input, optional `current_round` (integer).

Behavior: Run the *Affliction Resolution* pipeline — see Operations. When `current_round` is supplied and the Affliction survives the resolution, reschedule its `next_resolution_round` by advancing the **previous** `next_resolution_round` by `Frequency Rounds[save_frequency]` (falling back to `current_round + Frequency Rounds[save_frequency]` only when there was no prior schedule). Advancing from the previous due round rather than from "now" means a time jump leaves the Affliction owing one resolution per missed interval — it stays due until each is resolved — instead of skipping straight to the current round. When `current_round` is omitted, leave `next_resolution_round` untouched.

Returns: a struct with the resolved save's Roll Outcome, the realized Net Magnitude, the applied effect's payload (if any), the new Potency (or zero / removed if the entry was deleted), and the rescheduled `next_resolution_round` (when applicable).

### List Pending Afflictions (`LIST_PENDING_AFFLICTIONS`)

Inputs: `current_round` (integer).

Behavior: Walk `afflictions` in insertion order. Return the names of every Active Affliction whose `next_resolution_round` is non-null and at or before `current_round`.

Returns: ordered list of Affliction names.

Used by callers that want to resolve due Afflictions one by one — typically Combat at the start of a Creature's turn. The caller iterates the returned list and invokes *Resolve Affliction* for each entry, supplying a fresh Save Input each time.

### Resolve Due Afflictions (`RESOLVE_DUE_AFFLICTIONS`)

Inputs: `current_round` (integer), a `save_input_provider` callable that takes an Affliction name and returns the Save Input for that Affliction's save.

Behavior: For each name returned by *List Pending Afflictions* with the same `current_round`, in order: call `save_input_provider(name)`, then run *Resolve Affliction* with that Save Input and the same `current_round` (so each resolution reschedules). Continue until the list is drained, including any Afflictions newly added during this call (the loop reads the current list at each step rather than a snapshot — this keeps the behavior identical to a manual one-by-one loop).

Returns: an ordered list of *Resolve Affliction* result structs, one per resolution performed.

Callers that prefer fine-grained control use *List Pending Afflictions* + per-Affliction *Resolve Affliction* directly. *Resolve Due Afflictions* is a convenience for the common case where the same provider applies to every due entry.

### Apply Effect (`APPLY_EFFECT`)

Inputs: an Active Effect.

Behavior: If an existing entry in `effects` has the same `source_id`, overwrite it in place (preserving its list position). Otherwise append.

Returns: nothing.

The single stacking rule enforced here is *replace by Source ID*. The "largest positive amount and most-negative amount per Bonus Type wins" rule is **not** enforced at store time — `effects` may legitimately contain two positive entries of the same Bonus Type for the same `target_key`. That rule is applied at lookup time by *Get Modifiers*.

### Remove Effects by Prefix (`REMOVE_EFFECTS_BY_PREFIX`)

Input: `prefix` (string).

Behavior: Remove every Active Effect whose `source_id` starts with the literal prefix (no globbing). Return the removed entries in their original order.

The motivating pattern is equip/unequip: when a Creature's equipment changes, the Equipment domain calls this with `equipment:<creature_id>:` to clear every Effect it had previously applied, then re-applies the current loadout fresh. Combined with *Apply Effect*'s idempotent replace-by-Source-ID, this gives the caller "post the effect, idempotent" plus "drop everything in our namespace" — enough to reliably reconcile state from a stateful upstream.

A caller wanting per-segment matches builds prefixes that include the segment delimiter (`equipment:char_42:`, not `equipment:char_42`).

### Get Modifiers (`GET_MODIFIERS`)

Input: `target_key` (string), optional `current_round` (integer; defaults to "no expiry filter").

Behavior: Scan `effects` for entries whose `target_key` matches. Group surviving entries by Bonus Type, and within each Bonus Type pick the largest positive `amount` and the most-negative `amount` (each appearing only if at least one entry of that sign exists). Skip entries whose `ends_on_round` is non-null and `≤ current_round` when `current_round` is supplied.

Returns: a list of `(bonus_type, signed_amount)` pairs — at most two entries per Bonus Type (one positive, one negative). The shape matches what Dice Resolution's per-type stacking expects when passed in as the Roll's `bonus_penalty_list`.

Removing a stronger Effect does not quietly promote a weaker one — the next *Get Modifiers* call just picks up whichever entry is now largest in magnitude on its sign.

### Suppressed Effects

An Effect Name with `suppresses:` (dispassionate) holds off, while it is on the Creature: every Modifier of its `modifier_types`, every Effect in its `effects`, and with `emotion_spells` every Effect laid by a Spell of the emotion subschool (`metadata.emotion`, set by the cast). It never holds off another Effect that itself suppresses.

- **Held off** means the Modifiers and Mechanics count for nothing. The entries stay, run out and are saved against as before, are still named on the Creature, and count again when the suppressing Effect is gone.
- The Creature's own Ability Modifiers of those types are held off too: a Barbarian's Fast Movement, Morale, adds no Speed.
- *End Suppressed Effects* removes the held-off Effects, and leaves the Modifiers of the named types that belong to none (`ends_suppressed`, `../abilities/abilities_design.md` → *Save Spec*).
- `ends_rage: true`: Encounter ends the Creature's rage as the Effect lands, and it is exhausted as after any rage. It cannot enter one while the Effect lasts.

### Create Zone Effect (`CREATE_ZONE_EFFECT`)

Inputs: `source_id` (string), `map_id` (integer), `shape` (Zone Shape), `size` (integer), `anchor` (Atlas Anchor specification), `triggers` (Zone Triggers), optional `ends_on_round`, optional `metadata`.

Behavior:
1. Call Atlas's *Place Zone* with the shape, size, anchor, and `source_id`; record the assigned `atlas_zone_id`.
2. Add a Zone Effect to the module-level Zone Effects list. If a Zone Effect with the same `source_id` already exists, this is a configuration error — callers must *Remove Zone Effect* first.
3. The on_create trigger is **not** auto-fired by Conditions. Combat queries the Zone's `triggers.on_create` and surfaces it to the GM for each Creature whose Token is already inside the Zone (Atlas's *Zones In Position* helper supplies the membership).

Returns: the `atlas_zone_id` for the consuming domain's bookkeeping.

### Remove Zone Effect (`REMOVE_ZONE_EFFECT`)

Input: `source_id` (string).

Behavior: Look up the Zone Effect by `source_id`. If found, call Atlas's *Remove Zone* with the paired `atlas_zone_id` and drop the Conditions-side entry. If not found, no-op.

### List Zone Effects (`LIST_ZONE_EFFECTS`)

Inputs: optional `map_id` filter, optional `source_id_prefix` filter.

Returns: the Zone Effects matching the filters. Used by Combat to enumerate active Zones during turn processing, and by UI surfaces that visualize the Map.

### Get Zone Triggers (`GET_ZONE_TRIGGERS`)

Inputs: `source_id`, `trigger_kind` (`on_create` | `on_enter` | `on_start_of_turn` | `on_end_of_turn`).

Returns: the Save Block for the requested trigger, or null when the Zone Effect has no trigger of that kind. Used by Combat when surfacing Zone events to the GM.

### Apply Acid Damage (`APPLY_ACID_DAMAGE`)

Input: `amount` (integer).

Behavior: Add `amount` to `acid_counter`. Amounts ≤ 0 are a no-op.

Returns: the new counter value.

### Resolve Acid Turn Start (`RESOLVE_ACID_TURN_START`)

Inputs: none.

Behavior: At the start of the affected Creature's turn:

1. `acid_counter = floor(acid_counter / Acid Counter Decay Divisor)` ({{Acid Counter Decay Divisor}}).
2. Deal `acid_counter` Minor HP damage to this Creature (via *Apply Hit Point Damage* internally).
3. If `acid_counter == 0`, the field is cleared.

The order matters: halving runs first; the post-halving value is what gets dealt and what persists. So a counter at 7 halves to 3, deals 3 Minor damage, and persists at 3 into the next turn.

Returns: the post-halving Minor damage that was dealt.

### Clear Acid Counter (`CLEAR_ACID_COUNTER`)

Inputs: none.

Behavior: Clear `acid_counter`, dealing no damage — the acid is washed or scraped off.

Returns: the amount cleared.

### Apply Mana Cost (`APPLY_MANA_COST`)

Inputs: `amount` (non-negative integer), `mana_max` (non-negative integer).

Behavior: Increment `mana_spent` by `amount`, capped at `mana_max` (so a Creature cannot spend more Mana than they have available).

Returns: the amount actually spent (`min(amount, mana_max − mana_spent_before)`).

### Restore Mana (`RESTORE_MANA`)

Input: `amount` (non-negative integer).

Behavior: Decrement `mana_spent` by `amount`, floored at zero.

Returns: the amount actually restored (`min(amount, mana_spent_before)`).

`mana_max` is not needed here — a restore can never push current Mana above the cap because `mana_spent` is already bounded below by zero.

### Set Mana Spent (`SET_MANA_SPENT`)

Inputs: `amount` (integer), `mana_max` (non-negative integer).

Behavior: Set `mana_spent` to `clamp(amount, 0, mana_max)`.

Returns: the new `mana_spent`.

Callers wanting to set Mana in terms of current value (e.g. "set Mana to 7") compute `mana_max − desired_current` and pass that.

### Set Magic Toxicity

Inputs: `amount` (integer).

Behavior: The Game Master sets `magic_toxicity` by hand, to `max(amount, 0)`. Nothing of the *Magic Toxicity Update* follows: no Toxicity Damage.

Returns: the new `magic_toxicity`.

### Set Hit Point Damage

Inputs: a Severity, `amount` (integer).

Behavior: The Game Master sets one Severity's `hp_damage` counter by hand, to `max(amount, 0)`. The other Severities are left alone: Temporary Hit Points absorb none of it (*Damage Absorption*) and nothing cascades (*Heal Cascade*). An unknown Severity raises.

Returns: the counter's new value.

### Set Affliction Potency

Inputs: Affliction name, `potency` (integer), inflicter Tier (integer), optional `current_round` (integer).

Behavior: The Game Master sets an Affliction's Potency by hand.

- A `potency` of 0 or less removes the entry.
- An active entry takes the `potency`. Its `inflicting_tier` and `next_resolution_round` are left as they were.
- With no entry, one is created at that `potency` as *Inflict Affliction* does, with the Tier and `current_round` given.

No Saving Throw is rolled and the Affliction's per-Severity effect is not applied.

Returns: the new Potency.

### Apply Natural Recovery (`APPLY_NATURAL_RECOVERY`)

Inputs:

- `recovery_ticks` — non-negative integer count of Recovery Ticks elapsed. In the tabletop game one Recovery Tick equals one Day; the consuming project may define a Recovery Tick as any other interval by overriding `Recovery Tick` in `conditions_config.yaml`. A caller that has only a round count can divide by the configured rounds-per-Recovery-Tick to derive this value.
- `mode` — `slow` (traveling, active) or `fast` (bed rest, attended care).
- `character_tier` — integer.
- `mana_max` — non-negative integer.
- `magic_toxicity_attribute_score` — integer (Charisma score by default).

Behavior: Roll every per-Recovery-Tick rule forward — see *Natural Recovery* in Operations.

Returns: a summary of what changed (per-Severity HP healed, per-attribute Ability Damage healed, Mana restored, Magic Toxicity decayed, Temporary HP cleared yes/no).

### Apply Named Effect (`APPLY_NAMED_EFFECT`)

Inputs: Effect Name, `source_id` (string), optional `ends_on_round` (integer), optional `turns` (integer), optional `metadata` (dict).

`turns` times the Effect in the Creature's own turns: every Mechanic is stored with `turns_left = turns` (see *End Turn*). `metadata` carries the numbers the Effect's rule needs — the catalog entry names them under its own `metadata` key (Burning N is applied with `metadata.burning = N`) — and is stored on every Mechanic.

Behavior: Look up `name` in `conditions_effect_names.yaml`. Unknown names raise. For each Mechanic in the entry's `mechanics` list:

- `modifier` kinds dispatch through *Apply Effect*, with a per-Mechanic Source ID built as `<source_id>:<index>`.
- Other kinds (`reroll`, `nudge`, `set_value`, `scale_value`, `flag`, `display`) route to whichever per-kind storage the implementation exposes, using the same `<source_id>:<index>` scheme.

Affliction resolutions whose effect kind is `named_effect` dispatch through this same entry point using the deterministic Source ID `affliction:<name>`.

Returns: the list of Mechanic Source IDs that were applied.

Two consequences of the per-Mechanic Source ID convention:

- Re-applying the same Effect Name with the same `source_id` cleanly overwrites every previous slot.
- Removal requires either iterating each known index or using *Remove Effects by Prefix*.

The catalog is consulted at apply time, not stored on the resulting entries — editing `conditions_effect_names.yaml` and reloading config picks up new Mechanic lists for *future* applications, but already-applied entries keep whatever shape they were created with until they expire or are removed.

### Clear Expired Effects (`CLEAR_EXPIRED_EFFECTS`)

Input: `current_round` (integer).

Behavior: Remove every Active Effect and Temporary HP grant whose `ends_on_round` is non-null and `≤ current_round`. When the Temporary HP grant expires, any absorbed pool is lost (no rebate).

Returns: the list of removed entries.

### End Turn (`END_TURN`)

Inputs: none. Called by the consuming domain when one of the Creature's own turns ends, whether or not the Creature could act in it.

Behavior: Subtract one from `turns_left` on every Active Effect and Named Effect Mechanic that carries it, and remove those that reach zero. Entries without `turns_left` are untouched.

Returns: the list of removed entries.

### Pass Time (`PASS_TIME`)

Inputs: `current_round` (integer), `rounds` (the Rounds the clock moved forward; 0 when it did not), `except` (Creature IDs to leave alone).

A timed Effect ends when its time is up, in a fight or out of one. In a fight the consuming domain ends each Creature's on that Creature's own turns (*Clear Expired Effects* as a turn begins, *End Turn* as it ends). Outside a fight nobody takes a turn, so the consuming domain calls this whenever the game clock moves — by any means: a wait, a set time, a night's rest, a Round counted out of combat — and when a fight ends.

Behavior: For every Creature with recorded Conditions but those in `except`: *Clear Expired Effects* for `current_round`; then, when `rounds` is above zero, count `rounds` turns off every entry that carries `turns_left`, removing those that reach zero — out of a fight each Round is a turn for everyone. An Effect with neither `ends_on_round` nor `turns_left` is untouched. Zone Effects are not a Creature's: outside a fight the consuming domain removes those whose `ends_on_round` has come in the same pass (*Remove Zone Effect*); in one, each ends on its caster's turn.

`except` names the Creatures in a fight that is on: theirs wait for their own turns, so an Effect lasts through the Round it ends in exactly as it would have.

The clock moving is also when Regeneration's hourly Major is caught up (*Regeneration*).

Returns: the removed entries, by Creature ID.

### Has Flag?

Input: a flag name.

Returns: true when any applied Effect Name carries a `flag` Mechanic of that name. The flag names are free-form; the consuming domain decides what each means (`cannot_act`, `cannot_react`, `no_main_actions`, `single_main_action`, `break_free_only`, `cast_only` are read by Combat).

### Break Free Conditions

Returns: one entry per Effect Name on the Creature whose catalog entry carries `break_free`: its `name`, what breaking free `leaves` (an Effect Name, or nothing), the attribute whose `check` breaks it (or nothing, for Athletics or Acrobatics) and the `turns_left` it carries. Those whose Mechanics carry the `break_free_only` flag come first, then by name. What breaking free means is the consuming domain's.

### Rerolls

Inputs: a scope tag (`attack_checks`, `attacks_against`, …).

Returns: one entry per `reroll` Mechanic on the Creature whose `applies_to` lists that tag: the Effect Name it came from and its reach — `successes` (the catalog's `successes_and_criticals`: every Success, Aces included) or `criticals` (every Ace). A `reroll` Mechanic with no `applies_to` is returned for no tag. Which Rolls it then rerolls is the consuming domain's (`../encounter/encounter_design.md` → *Rerolls from Conditions*).

### Adjust Value

Inputs: a derived value's name, and its unadjusted value.

Returns: the value after the Creature's `set_value` and `scale_value` Mechanics for that name. A `set_value` wins over any `scale_value` (the lowest, when several apply); otherwise the smallest `factor` applies once, its reduction rounded down. Two names have a second spelling in the catalog and are read as one: `movement` is `speed`, and `combat_dice` is `combat_pool`.

A `combat_pool` then loses `Combat Pool Loss Per Major Damage` ({{Combat Pool Loss Per Major Damage}}) for each point on the Major Hit Point Damage counter, never below 0. The loss comes after the Mechanics, so fatigue does not shrink it. Major Ability Damage takes no dice.

### Burning Amount

Returns: the N of Burning N — the highest `metadata.burning` among the Creature's Burning Effects, 0 when it is not burning. Several fires do not add up.

### Active Conditions

Input: optional `current_round`.

Returns: one entry per Effect Name on the Creature, for display: its `name`, the `turns_left` it carries (the highest among its Mechanics; absent when it is not timed in turns) and, for Burning, its N.

### Remove Effects Named

Input: one Effect Name or a list.

Behavior: Remove every Mechanic of the named Effects, whatever Source ID applied them.

### Regenerate Turn

Input: `minor_amount` (integer) — the Minor Damage this turn mends, computed by the caller from the Creature's Tier.

Behavior: see *Regeneration* under Operations.

Returns: whether anything mended, the amounts per Severity, and whether Regeneration was suppressed.

### Regenerate Hourly Majors

Inputs: `now_round` (the game's Round, counted from the start of the calendar), `rounds_per_hour`, and `since` (where the clock stood before it moved; `now_round` when it did not).

Behavior: see *Regeneration* under Operations.

Returns: the Major Damage mended, and whether Regeneration was suppressed.

### Dead?

Inputs: `max_hit_points`, attribute scores (map of attribute key → integer), and the precomputed Toxicity Threshold (all read from the Creatures domain by the caller).

Behavior: Evaluate the *Death Threshold* rules — see Operations.

Returns: boolean.

### Serialization

- **Save State** — produce a Conditions State dict.
- **Load State** — accept a Conditions State dict and replace the current state. Validates field shapes; rejects malformed input.

The on-disk format is the consuming project's responsibility; Conditions provides the in-memory shape.

## Operations

### Damage Absorption (worst-first with Temporary Hit Points)

Walks Severity Categories in **reverse** of the canonical `Severities` order — worst-first. For each category, in order Major → Moderate → Minor:

- `absorbed = min(category_amount, temp_pool_remaining)`.
- `temp_pool_remaining −= absorbed`; the category's counter gains `category_amount − absorbed`.

Two non-obvious rules:

- **Per-category absorption does not redistribute.** With a 3-point Temporary HP pool against `{major: 1, moderate: 5}`, Temporary HP absorbs 1 Major and 2 Moderate — not 3 Major. The pool is a running counter consumed in iteration order, not a per-category cap.
- **Pool depletion clears the grant.** When `temp_pool_remaining` drops to zero or below, `temporary_hit_points` is set to null (rather than left as a zero-amount grant), so a subsequent grant comparison treats "no grant" as 0 rather than as an empty grant. The cleared grant's Source ID is returned to the caller so logging on it can be cancelled.

### Heal Cascade (HP and Ability Damage)

A heal supplies a Severity Map. Iteration follows the canonical Severities in **reverse** (worst-first):

1. The current category's pool plus any leftover from worse categories tries to heal that counter.
2. Whatever remains flows down to the next category.
3. Excess past the lowest category is wasted.

Capping per category is `min(pool, counter)`.

The same machinery runs on Ability Damage with one additional rule: within a Severity, attributes heal **FIFO** by insertion order. Insertion order is preserved by the underlying ordered map; pruning empty entries keeps storage compact without disturbing remaining attributes' positions.

### Single-Grant Replacement (Temporary HP)

At most one Temporary HP grant is active. On a new grant of `amount`:

- `amount > current_amount` → replace. The previous grant's Source ID is reported back. Both `source_id` and `ends_on_round` are taken from the new grant; the absorbed pool is reset to `amount`.
- `amount == current_amount` → reject. Equality is rejection — there is no information gained from swapping the Source ID.
- `0 < amount < current_amount` → reject.
- `amount ≤ 0` → clear the grant unconditionally. The previous grant's Source ID is reported back.

Expiry is handled by *Clear Expired Effects*; when a Temporary HP grant expires the absorbed pool is lost (no fallback to lower grants — there is no list to fall back to).

### Magic Toxicity Update

`Apply Magic Toxicity` computes:

1. **Toxicity Threshold.** `threshold = Toxicity Threshold formula(charisma, tier)` (see *Toxicity Threshold* below).
2. **Toxicity Damage.** `charisma_damage = amount` when `magic_toxicity ≥ threshold`, otherwise 0.
3. **Apply the increase.** `magic_toxicity += amount`. When `charisma_damage` is positive, dispatch *Apply Ability Damage* on `cha` at the configured Toxicity Damage Severity (default Major).
4. **Return** `charisma_damage`.

### Toxicity Threshold

`Threshold(charisma, tier)` is configurable in shape so a consuming project can model "Charisma alone," "Charisma × (1 + Tier)," or any other simple function of those two values without code changes. The default formula is `floor(charisma × (Added To Tier + tier))`. Tier 0 counts as 0 here, not as the 0.5 of other formulas. The config keys `Toxicity Threshold.Attribute` and `Toxicity Threshold.Tier Scaled` toggle this between the two common modes — see `conditions_config.yaml`.

The result is never less than `Toxicity Threshold.Minimum`, which a Creature whose Charisma is at zero falls back on.

### Affliction Resolution

`Resolve Affliction` runs one resolution of one Active Affliction. The order matters:

1. **Potency Save Penalty.** Append a `("Focus", −floor(potency_before / Potency Divisor))` entry to the Save Input's `modifiers` list rather than overwriting any existing Focus entry. Dice Resolution's per-type stacking handles "lowest Penalty of each type wins."
2. **Roll the save** via Dice Resolution. `successes = max(0, dois)`; `failures = max(0, −dois)`.
3. **Compute Magnitude.** `magnitude = Base Affliction Magnitude + floor(potency_before / Potency Divisor)` (Base Affliction Magnitude = {{Base Affliction Magnitude}}). The base makes a fresh Potency-1 Affliction still produce a magnitude.
4. **Apply the effect** at `net_magnitude = max(0, magnitude − successes)`. A fully-saved resolution lands at net magnitude 0, which short-circuits to a no-op. Effect dispatch:
   - `hit_point_damage` → call *Apply Hit Point Damage* with `{severity: net_magnitude}`.
   - `ability_damage` → call *Apply Ability Damage* with the named attribute and `{severity: net_magnitude}`.
   - `named_effect` → call *Apply Named Effect* with `source_id = "affliction:<name>"` and `ends_on_round = current_round + duration_rounds` (where supplied). Magnitude is binary — `net_magnitude > 0` applies the effect; `net_magnitude == 0` does not.
5. **Evolve Potency.** `potency_delta = −floor(potency_decay) − floor(successes × potency_per_success) + floor(failures × potency_per_failure)`. New `potency = potency_before + potency_delta`, clamped at zero. If the new Potency is zero, delete the Affliction entry entirely (Inflicter Tier and `next_resolution_round` are discarded along with it).
6. **Reschedule.** When the caller supplied `current_round` and the Affliction survived, advance `next_resolution_round` by `Frequency Rounds[save_frequency]` from its **previous** value (`next_resolution_round = previous_next_resolution_round + Frequency Rounds[save_frequency]`), falling back to `current_round + Frequency Rounds[save_frequency]` only when there was no prior schedule. This makes missed intervals accumulate: after a time jump the Affliction stays due (its new `next_resolution_round` may still be ≤ `current_round`) until one resolution has been applied for each elapsed interval, rather than skipping straight to "now". The lookup uses the Affliction Rule's `save_frequency`; an Affliction Rule without an explicit value defaults to `"round"`.

Inflicter Tier and Creature Tier modifiers are **caller-supplied** in the Save Input's `modifiers` list. Conditions only injects the Potency Save Penalty.

### Tier Substitution

Potency Per Success / Potency Per Failure / Potency Decay each accept either an integer or the literal `"tier"`. At resolution time, `"tier"` is replaced with the Creature's Tier (Tier 0 → {{Tier Zero Value}}, `Tier Zero Value`). Final Potency deltas always go through `floor()`.

### Effect Storage and Stacking

*Apply Effect* enforces exactly one rule: **replace by Source ID.** When a new Effect's `source_id` matches an existing entry, the existing entry is overwritten in place (preserving its list position). When no match, append.

The "largest positive amount and most-negative amount per Bonus Type wins" rule is applied at **lookup time** by *Get Modifiers*, which scans, picks the maximum positive `amount` and the minimum (most-negative) `amount` per Bonus Type for the queried `target_key`, and returns the surviving pairs in the shape Dice Resolution expects.

This split keeps *Apply Effect* cheap and lets callers compose modifiers by appending freely; it also means removing a stronger Effect does not quietly promote a weaker one — the next *Get Modifiers* call just picks up whichever is now largest in magnitude on its sign.

### Acid Counter

A non-negative integer field with hardcoded behavior — no generic counter framework. Apply increments; *Resolve Acid Turn Start* divides-and-deals at the start of the affected Creature's turn; *Clear Acid Counter* empties it. A counter that drops to zero is removed.

Like Shock, the Acid Counter earns its own top-level field. Adding a future damage-type counter with similarly distinctive behavior means adding another top-level field plus apply/resolve operations — a code change, not a config change.

### Natural Recovery

`Apply Natural Recovery` rolls every per-Recovery-Tick rule forward.

The heal rates are expressed per (Severity, Tier, Mode) in `conditions_config.yaml` as `[amount, tick_length]` pairs — meaning "`amount` points per `tick_length` Recovery Ticks." Both numbers are integers; together they describe a rational rate (e.g. `[1, 7]` = "1 point per 7 Recovery Ticks" = 1/7 per Recovery Tick). Total healed at that Severity is `floor((amount × recovery_ticks_elapsed) / tick_length)`. A `tick_length` greater than `recovery_ticks_elapsed` therefore heals zero — partial progress is not retained between calls.

The pipeline:

1. **HP Damage healing.** For each Severity, look up the Heal Rate row at `tier` (clamped to the configured table's bounds — Tiers beyond the array are an error rather than a clamp). Select `slow` or `fast` per `mode`. Apply `floor((amount × recovery_ticks) / tick_length)` to that Severity's counter, capping at the current counter.
2. **Ability Damage healing.** Same against the Ability Heal Rate table; FIFO across attributes within each Severity per the Heal Cascade's ordering rule.
3. **Mana.** `mana_per_recovery_tick = floor(mana_max / Mana Per Recovery Tick Divisor)`. Decrement `mana_spent` by `mana_per_recovery_tick × recovery_ticks`, floored at zero.
4. **Magic Toxicity.** `tox_per_recovery_tick = floor(magic_toxicity_attribute_score / Magic Toxicity Per Recovery Tick Divisor)`. Decay `magic_toxicity` by `tox_per_recovery_tick × recovery_ticks`, floored at zero.
5. **Temporary HP.** Clears entirely, regardless of `ends_on_round`. Time is the natural enemy of Temporary HP.

The rates are tabular rather than a single divisor because different Severities heal at different cadences. A row of `[1, 7]` at Tier 0 Minor means "1 Minor heals every 7 Recovery Ticks" — short rests over fewer than 7 Recovery Ticks heal nothing at that Severity.

`mode = slow` represents recovery while travelling or otherwise active. `mode = fast` represents bed rest with active care from a healer. The two modes share the same `[amount, tick_length]` shape; the default config sets each Fast rate to exactly twice the corresponding Slow rate, but a consuming project may break that symmetry.

The duration of one Recovery Tick is configurable via `Recovery Tick` in `conditions_config.yaml` — the value is the round count of one Recovery Tick. In the tabletop game one Recovery Tick equals one Day ({{Natural Recovery > Recovery Tick}} rounds at the default Round Length); a real-time game may set the Recovery Tick to a much smaller number of rounds and adjust the `[amount, tick_length]` rates accordingly. Conditions never reads the wall clock; the caller is responsible for converting elapsed time into Recovery Ticks before calling *Apply Natural Recovery*.

### Regeneration

The `regeneration` Ability (`stateful_abilities.yaml`) states the rates; the consuming domain calls *Regenerate Turn* once on each of the Creature's turns.

- Each turn mends `minor_amount` Minor Damage: the consuming domain passes the Creature's Tier + {{Regeneration Minor Per Turn Bonus}} (`Regeneration Minor Per Turn Bonus`). On every turn that completes the Moderate interval of {{Regeneration Moderate Interval Turns}} turns (`Regeneration Moderate Interval Turns`), 1 Moderate Damage mends as well. Major Damage mends by the clock, not by turns (the hourly Regeneration).
- Each Severity mends only its own counter: nothing cascades, and a Moderate is never turned into Minor.
- `regen_turns` counts the turns toward the next Moderate and returns to zero when the interval completes. It counts every turn — also a turn on which nothing mends.
- While the Creature carries an unhealed acid or fire wound, Regeneration is suppressed: nothing mends, and the suppressed turns bank nothing.

**Major Damage mends by the clock.** *Regenerate Hourly Majors* mends 1 Major Damage for each whole hour the game clock has passed since the count started, and takes `blind` off the Creature on each. Limbs are not tracked: the DM regrows them.

- `regen_major_round` is the Round the next Major is due. Each due Round the clock has reached mends 1 Major and moves it on an hour, so asking again in the same Round mends nothing more.
- The count starts the first time it is asked for: an hour after `since`. The wait that starts it mends for the hours it covers.
- An hour that comes due while the Creature is suppressed, or carries no Major Damage, mends nothing and is not owed later.
- A clock set back never leaves the next Major more than an hour off.
- The consuming domain asks on each of the Creature's turns in a fight, and for every regenerating Creature outside one whenever the game clock moves — a wait, a night's rest and a set time alike, the same moments as *Pass Time*. A Creature in a fight that is on is left to its own turns.

### Death Threshold

A Creature is Dead when **any** of these is reached:

- `sum(hp_damage.values()) ≥ floor(Death Multiplier × max_hit_points)`.
- For any single attribute, `sum(ability_damage[severity][attribute] for severity in Severities) ≥ floor(Death Multiplier × attribute_score)`.
- `magic_toxicity ≥ floor(Death Multiplier × toxicity_threshold)`.
- An attribute whose `Attributes At Zero` entry lists `dead` (Constitution) is at zero.

A cap of zero is no cap: an attribute score or a Toxicity Threshold the caller passes as zero (unknown) kills nobody.

`Death Multiplier` is a number (integer or float). `max_hit_points`, attribute scores, and the Toxicity Threshold are read by the caller through the Creatures domain and passed in. The attribute scores are the Undamaged Attributes (`../creatures/creatures_design.md` → *Effective Attribute Computation*); `max_hit_points` and the Toxicity Threshold are read with Ability Damage applied. A fractional `Death Multiplier` lets a consuming project tune lethality without altering any Creature-side maximum.

### Attributes at zero

An attribute is at zero once `sum(ability_damage[severity][attribute] for severity in Severities) ≥ attribute_score`, for a score above zero. *Attributes At Zero* takes the attribute scores and returns those attributes; *Zero Effects* returns, for each, the Named Effects that the `Attributes At Zero` config lists for it: `unconscious` for a mental attribute, `prone` and `paralyzed` for Strength and Dexterity. Constitution lists `dead`, which is no Named Effect: *Dead?* reads it.

The caller passes only the attributes the Creature has a score in: an Undead's Constitution is Charisma (`../creatures/creatures_design.md` → *Attribute substitution*), so its `con` is left out and checked neither here nor on the Ability death track.

*Creature Can Act?* is false while any of those Effects carries `flag: cannot_act` (unconscious and paralyzed both do), as it is for a Creature that is Dead or Dying. The Effects are shown, and stop the Creature acting. Their `helpless` flag and their modifiers to attacks made against the Creature count as if the Effects were applied (*Helpless?*, *Modifiers Against*); unconscious's attribute values are not applied. Nothing is stored — the state follows the damage, and ends as the damage mends below the score.

### Modifiers Against

Inputs: an attack kind (`melee` or `ranged`), the attribute scores.

Returns the `modifier` Mechanics that apply to an attack roll made against the Creature: those scoped `attacks_against` (any attack) and those scoped `melee_attacks_against` or `ranged_attacks_against` for the kind asked, each as `[Bonus Type, amount, Effect Name]`. The Effects an attribute at zero brings are read from the catalog as if applied. The list is not stacked: the attacker's Roll takes it into its own Bonus/Penalty list, where per-Type stacking picks the entries that count.

### Helpless?

Inputs: as *Creature Can Act?*.

True when *Creature Can Act?* is false, or when the Creature carries an Effect flagged `helpless` (asleep, unconscious, paralyzed, frozen, pinned), applied or brought by an attribute at zero. A frozen or pinned Creature is Helpless though it can still act to break free.

## Responsibilities

### Owned by the Conditions domain

- Per-Creature mutable state: HP damage counters, Ability Damage, Temporary HP grant, Mana Spent, Magic Toxicity, Shock, Acid Counter, ordered list of Active Afflictions (each with its own `next_resolution_round`), ordered list of Active Effects.
- Damage absorption with worst-first Temporary HP draining.
- Heal Cascades on HP Damage and Ability Damage, with FIFO ordering of attributes.
- Single-grant Temporary HP replacement rule.
- Shock consumption with overflow persistence.
- Magic Toxicity Update: Toxicity Threshold, Oversaturated?, Toxicity Damage dispatch.
- Affliction inflict / resolve: Potency Save Penalty injection, Magnitude formula, Tier substitution, Potency evolution, removal at zero, Inflicter Tier accumulation, per-Affliction Next Resolution Round scheduling, due-affliction enumeration and bulk resolution.
- Active Effect storage with replace-by-Source-ID; stacking computed at lookup via *Get Modifiers*.
- Bulk removal by Source ID prefix.
- Acid Counter: per-Creature accumulation, divide-and-deal-Minor at turn start, automatic removal at zero.
- Mana operations: cost, restore, set.
- Natural Recovery: rolls HP, Ability Damage, Mana, Magic Toxicity forward by N Recovery Ticks; Temporary HP clears.
- Named Effect dispatch with per-Mechanic Source IDs; raise on unknown names.
- Expiry sweep (*Clear Expired Effects*), and time passing outside a fight (*Pass Time*).
- Death Threshold check.
- Serialization round-trip with validation.

### Explicitly *not* owned here

- **What produces an Effect.** Spells, items, abilities — Conditions sees only opaque Source IDs and Tier values.
- **Damage calculation.** Damage Reduction, Damage Resilience, runtime bucketing, Damage Type Mechanics all run in the caller (Combat) before per-Severity counts reach *Apply Hit Point Damage*.
- **Saving Throw mechanics.** Conditions calls Dice Resolution; how the Creature's resistance translates into `dice_count` and `modifiers` is the caller's job. The Save Input shape is the contract.
- **Maximum HP, Mana Max, Toxicity attribute values.** Owned by Creatures; passed in when needed.
- **Current Hit Points.** Computed by Creatures. Conditions exposes the inputs but never the derived value.
- **Combat Pool size.** *Consume Shock* takes `max_consume` from the caller.
- **Game time.** Round numbers, current Recovery Tick counts, and the wall-clock meaning of one Recovery Tick are all the caller's concern.
- **Classification of an effect as positive vs. forced.** *Apply Magic Toxicity*'s `kind` parameter is caller-supplied; Conditions does not infer it.
- **Validating Bonus Types or Target Keys against any catalog.**

### Unassigned (no current owner)

- **Acid Counter wiring from damage application.** Conditions owns the Acid Counter, but Combat is the natural place to call *Apply Acid Damage* when acid damage lands. The wiring point is documented in `encounter_design.md` but the Damage Type Mechanic catalog entry is the contract.
