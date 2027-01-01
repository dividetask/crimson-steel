@chapter 2 Dice

# Dice and Resolution Mechanics

@player
Every roll in the game works the same way: throw a handful of d10s, count the dice that reach a target number, and read the result. This chapter covers a single creature rolling, as opposed to several creatures rolling together or against each other (Chapter 3).

A roll has these parts:

- **Dice count:** how many d10s you throw, from {{Minimum Dice Count}} to {{Maximum Dice Count}}. It comes from your prowess with the skill you are using (Chapter 7). You may throw fewer, in combat or out of it; in combat, that saves your combat pool (Chapter 10).
- **Target number (TN):** the minimum number a die must reach to count. It starts at {{Base Target Number}}.
- **Bonuses and penalties:** they lower or raise the TN before you throw.
- **Starting successes and starting flops:** especially high bonuses or penalties can add dice to your check that are not thrown but set to a success or a flop.
- **Rerolls:** they allow, or force, a number of dice to be rerolled. A die can only be rerolled once, and the second roll always stands. A reroll can let you reroll a flop, or force you to reroll an ace or a success.
- **Nudges:** they move a die’s value up or down by a set amount. A major nudge, which is exceedingly rare, moves every die.

A roll always runs in this order:

1. Work out the TN from your bonuses and penalties.
2. Throw the dice.
3. Apply any rerolls.
4. Apply any nudges.
5. Count the result.
6. Read the outcome: critical success, success, failure or fumble.

@implementation
Owns single-Roll mechanics: rolling dice, applying reroll and nudge modifiers, computing the Degree of Individual Success, and producing a Dice Result String. Multi-Roll composition (Checks, cross-Roll modifier propagation, ordering across Rolls) lives in `check_resolution_design.md`.

## Reading a die

@player
Each die lands as one of four results:

| The die shows | Result | Counts |
| --- | --- | --- |
| {{Die Size}} | ace | +{{Critical Modifier}} |
| TN to {{Die Size - 1}} | success | +1 |
| 2 to TN − 1 | neutral | 0 |
| 1 | flop | {{Failure Modifier}} |

An ace counts +{{Critical Modifier}} by default; some effects make it count for more.

## Bonuses, penalties and the target number

@player
Each point of bonus lowers the TN by 1, so more dice succeed. Each point of penalty raises it by 1.

**Bonus types.** Every bonus and penalty has a type, and a type never stacks with itself: of each type, only your largest bonus and your largest penalty count. A +1 competency (general) bonus and a +2 competency (general) bonus give +2, not +3. A +2 competency (general) bonus and a +1 guidance bonus give +3, because the types differ.

| Type | Description |
| --- | --- |
| competency (prowess) | Your skill, from your ranks and attributes. |
| competency (general) | Bonuses to your skill from class, abilities and feats that apply to every aspect of the skill. |
| competency (focus) | Bonuses to your skill from class, abilities and feats that apply to a specific part of the skill, such as sight-based perception checks. |
| circumstance | Situational modifiers such as fog, uneven terrain or being distracted. |
| morale | Your emotional state, alchemical substances, or your body’s own chemistry. |
| guidance | Magic directing your actions or adding force. |
| inherent | Bonuses from your tier, allowing your body or mind to do supernatural feats. |
| ascendancy | Bonuses from fighting lower-tier creatures, granting an unfair advantage against them. |
| racial | Bonuses inherent to your race, such as longer legs, tougher skin or natural fortitude. |
| luck | A twist of fortune. It grants or forces rerolls. |
| providence | Fate, foresight or spirits. It grants or forces nudges. |

The three kinds of competency are separate types, so they stack with each other. A circumstance bonus or penalty that applies to one specific thing, such as dodging, is marked (focus) too, but it is still circumstance and stacks as one type with the rest.

**Limits.** The TN never drops below {{Minimum Target Number}} or rises above {{Maximum Target Number}}. A bonus that would push it lower is not lost: each point past the minimum becomes a **starting success**, a die added to the check that is not thrown and counts as a success. Each point of penalty past the maximum becomes a **starting flop** the same way, which counts as a flop.

*Example.* With the base TN of {{Base Target Number}} and a +{{Base Target Number - 1}} bonus, the TN would drop to 1. That is {{Minimum Target Number - 1}} below the minimum, so the TN stops at {{Minimum Target Number}} and you add {{Minimum Target Number - 1}} starting successes.

## Counting the result

@player
Once the dice settle, add up:

- +{{Critical Modifier}} for each ace;
- +1 for each success, starting successes included;
- {{Failure Modifier}} for each flop, starting flops included.

The total is the roll’s **net successes**.

*Example.* You throw five dice at TN 6 and land 7, 6, 3, {{Die Size}}, 1.

| Die | Result | Counts |
| --- | --- | --- |
| 7 | success | +1 |
| 6 | success | +1 |
| 3 | neutral | 0 |
| {{Die Size}} | ace | +{{Critical Modifier}} |
| 1 | flop | {{Failure Modifier}} |

The net successes are the sum of the last column.

## The outcome

@player
The net successes give the roll its outcome:

- **Critical success:** at least {{Critical Ace Threshold}} aces and at least {{Critical Success Threshold}} net successes. Some spells or abilities grant additional effects on a critical success, and the DM can always choose to interpret a critical success as bringing an additional boon.
- **Success:** {{Default Success Threshold}} or more net successes.
- **Fumble:** −{{Default Fumble Threshold}} or fewer net successes. Some spells or abilities grant additional effects on a fumble, and the DM can always choose to interpret a fumble as bringing an additional disaster beyond just failing.
- **Failure:** anything in between, including 0.

Some rolls ignore flops, counting each 1 as 0. This is uncommon, and only happens when a spell or ability says outright that flops are ignored. When creatures roll against each other, Chapter 3 decides the outcome.

## Rerolls and nudges

@player
Some effects change dice after they land.

- **Reroll** comes from luck. Each point of good luck rerolls your lowest die that is not a success; each point of bad luck rerolls your highest success. Major luck rerolls every die that is not a success, and minor luck rerolls every flop.
- **Nudge** comes from providence, or from wandering spirits choosing to interact with your action. A minor nudge shifts one die by its amount, choosing the die where the shift helps most (or, for a penalty, hurts most). A major nudge shifts every die, but is exceedingly rare. No die goes below 1 or above {{Die Size}}.

Rerolls happen before nudges. A die can be rerolled only once, and it keeps the result of the reroll.

## Common types

### Roll

@implementation
The structure consumed by every public entry point. Constructed by the caller from per-creature data (Skill Prowess, Bonuses and Penalties, equipped abilities, etc.).

| Field | Type | Default | Description |
|---|---|---|---|
| `starting_contribution` | signed integer | 0 | Added directly to Starting Value. |
| `bonus_penalty_list` | list of `(type_name, signed_value)` | empty | Each entry's sign determines whether it's a Bonus (positive) or Penalty (negative). Bonus/Penalty Types are opaque. The same Bonus/Penalty Type may appear multiple times. |
| `dice_count` | integer | required | Number of dice to roll. |
| `value_adjustment` | `(value, max)` pair or null | null | The Nudge modifier. `value` is signed; `max` is a boolean that switches between targeted and uniform modes. |
| `positive_reroll` | `(count, max)` pair or null | null | Rerolls non-Successes from lowest first. `max = true` replaces `count` with Maximum Dice Count. |
| `negative_reroll` | `(count, max)` pair or null | null | Rerolls Successes from highest first. `max = true` replaces `count` with Maximum Dice Count. |
| `critical_reroll` | `(count, max)` pair or null | null | Rerolls dice equal to Die Size (Aces), lowest index first. Disadvantageous — strips Aces. `max = true` replaces `count` with Maximum Dice Count. |
| `floor_reroll` | `(count, max)` pair or null | null | Rerolls dice equal to 1, lowest index first. Advantageous — strips natural 1s. `max = true` replaces `count` with Maximum Dice Count. |
| `failure_modifier` | signed integer | {{Failure Modifier}} (`Failure Modifier`) | Each Failure's contribution to DoIS. Set to 0 for Rolls that ignore Failures. |
| `critical_modifier` | signed integer | {{Critical Modifier}} (`Critical Modifier`) | Each Ace's contribution to DoIS. Replaces (does not stack with) the +1 a regular Success would contribute. |

### Per-die contribution to DoIS

@implementation
| Die value | Contribution |
|---|---|
| Die Size | `critical_modifier` |
| 1 | `failure_modifier` |
| ≥ TN (and not Die Size) | +1 |
| Otherwise | 0 |

### Roll Outcome

@implementation
One of three string values:
- `success` — DoIS ≥ Default Success Threshold.
- `fumble` — DoIS ≤ −Default Fumble Threshold *and* `failure_modifier ≠ 0`. Rolls that ignore Failures cannot Fumble.
- `failure` — anything else.

## Public entry points

@implementation
These are the operations other domains call. Internal helpers exist but are not part of the contract.

### Resolve a Roll with a Target Number (Full Roll Outcome)

@implementation
The full pipeline for a single Check participant. Input: a Roll. The pipeline:

1. Compute the Roll's TN and Starting Value from its `bonus_penalty_list` and `starting_contribution`. See **TN Computation** below.
2. Roll `dice_count` dice using the configured Die Size.
3. Apply the Roll's Reroll modifiers. See **Reroll** below.
4. Apply the Roll's Nudge. See **Nudge** below.
5. Score each die's contribution to DoIS, count Aces, classify the Roll Outcome. See **Scoring** below.

Returns:

| Field | Type | Description |
|---|---|---|
| `tn` | integer | The TN used for resolution (after clamping). |
| `starting_value` | signed integer | The Starting Value used for resolution. |
| `initial_dice` | list of integers | The dice as rolled, before any modifier. |
| `reroll_changes` | list (same length as dice) | Per-position rerolled values, or null where unchanged. |
| `nudge_changes` | list (same length as dice) | In standard mode, the targeted die's post-shift value (recorded even when clamping left it unchanged), null elsewhere; in max mode, every die's post-shift value (no nulls). |
| `final_dice` | list of integers | The dice after rerolls and nudges have been applied. |
| `dois` | signed integer | Degree of Individual Success. |
| `critical_count` | integer | Number of dice equal to Die Size in `final_dice`. |
| `outcome` | Roll Outcome | See common types. |

The intermediate fields (`initial_dice`, `reroll_changes`, `nudge_changes`, `final_dice`) are for callers that render per-step state (a UI showing dice before and after each modifier). Callers that only need the result read `dois` and/or `outcome`.

### Resolve a Roll without a Target Number (Full Roll Ordered)

@implementation
Used when a Roll only needs to be ordered against other Rolls — no Successes, no DoIS, no Roll Outcome. Input: a Roll. Only `dice_count`, `value_adjustment`, `positive_reroll`, `negative_reroll`, `critical_reroll`, and `floor_reroll` are read; other fields are ignored.

The pipeline matches the with-TN case but with TN-dependent steps removed:

1. Roll `dice_count` dice.
2. Apply Rerolls. Eligibility uses fixed thresholds rather than a TN: positive rerolls dice with `value < floor(Die Size / No TN Reroll Divisor) + 1`, negative rerolls dice with `value ≥ Die Size - floor(Die Size / No TN Reroll Divisor)` (No TN Reroll Divisor = {{No TN Reroll Divisor}}).
3. Apply the Nudge. Standard-mode targeting differs: the target is the die whose post-shift value lands closest to Die Size (positive nudge) or closest to 1 (negative nudge); among dice that tie on closeness, the one that started furthest from that extreme wins. Max mode behaves the same as in the with-TN case.
4. Compute the Dice Result String for the final dice.

Returns:

| Field | Type | Description |
|---|---|---|
| `initial_dice` | list of integers | As rolled. |
| `reroll_changes` | list | Per-position rerolled values or null. |
| `nudge_changes` | list | In standard mode, the targeted die's post-shift value (recorded even when clamping left it unchanged), null elsewhere; in max mode, every die's post-shift value (no nulls). |
| `final_dice` | list of integers | After modifiers. |
| `dice_result_string` | string | ASCII encoding of `final_dice`, sorted descending. See **Dice Result String** below. |

### Translate Skill Prowess into Roll inputs

@implementation
Pure conversion. Input: a signed integer `prowess`.

Returns `{dice_cap, bonus_penalty}`:

- `bonus_penalty = floor(prowess / Dice Count Range)` (floor toward negative infinity)
- `remainder = prowess - (bonus_penalty * Dice Count Range)`
- `dice_cap = Minimum Dice Count + remainder`

Each full Dice Count Range of `prowess` produces one point of `bonus_penalty`; the leftover fills `dice_cap` above the Minimum. Negative `prowess` wraps the other direction — `prowess = -1` produces `bonus_penalty = -1` and `dice_cap` at the Maximum.

`dice_cap` is the maximum number of dice the Creature may spend on a Roll for this Proficiency. The caller assigns it to the Roll's `dice_count` field, or a smaller value if the Creature chooses to spend fewer dice.

`bonus_penalty` is a single signed integer:
- Positive when `prowess` exceeded Dice Count Range — the magnitude becomes a Bonus.
- Negative when `prowess` was below zero — the magnitude becomes a Penalty.
- Zero when `prowess` fit within a single Dice Count Range starting from the Minimum.

Bonus/Penalty Types are not assigned or validated by dice resolution.

The `floor` and explicit `remainder` formulation matters: most languages' integer division truncates toward zero rather than toward negative infinity, which would produce wrong results for negative `prowess`. Implementers should use floor division (Python's `//`, or an explicit floor of the float quotient) and compute the remainder by subtraction rather than relying on the language's `%` operator.

### Compute a Dice Result String

@implementation
ASCII encoding of a list of dice, sorted descending. The encoding is monotonic: higher die value → higher ASCII character. Two strings can be compared with a standard library lex compare to determine which list ordered higher.

Input: a list of integer die values.

Returns: a string of length equal to the input list.

Construction:
1. Read `Dice Result String Encoding` from config. If its length is less than `Die Size − 9`, replace it entirely with `'A'` through `'Z'`.
2. For each die value, sorted descending: emit `'1'`–`'9'` for values 1–9, otherwise emit `encoding[value − 10]`.

Used by `Resolve a Roll without a Target Number` internally, and called by other domains for ordering use cases.

### Classify a value against outcome thresholds

@implementation
Pure conversion. Maps a signed integer to a Roll Outcome using the configured Default Success and Default Fumble Thresholds.

Inputs:
- `value` — signed integer.
- `can_fumble` — boolean. When false, the Fumble check is skipped.

Returns: a Roll Outcome (`success`, `failure`, or `fumble`).

Rules:
- `fumble` when `can_fumble` is true and `value ≤ −Default Fumble Threshold`.
- `success` when `value ≥ Default Success Threshold`.
- `failure` otherwise.

Used internally by Scoring (with `can_fumble = (failure_modifier ≠ 0)`) and called by check resolution to derive a Check Outcome from a Degree of Success.

### Tell a Critical

@implementation
Pure predicate over a Check's result.

Inputs:
- `ace_count` — the Ace Count of the Roll whose Check it is.
- `degree_of_success` — the Check's Degree of Success: that Roll's DoIS, less the DoIS of a Roll made against it.

Returns: true when `ace_count ≥ Critical Ace Threshold` and `degree_of_success ≥ Critical Success Threshold`.

The caller says whose Check it is. A Save rolled against a casting check is the saver's: its Aces, and the DoIS it was made by.

## Operations

@implementation
These are the rules the public entry points compose. Each rule is stated as a contract, not an algorithm.

### TN computation

@implementation
Reads a Roll's `bonus_penalty_list` and `starting_contribution`. Produces final TN and Starting Value.

The **Ascendancy** entry (below) is derived first, from any Inherent imbalance in the list, and folded in before stacking.

Per-Type stacking: for each Bonus/Penalty Type, only the highest-positive entry and the lowest-negative entry contribute. All other entries on that Type are ignored. The contributing entries from all Types sum into the TN Net Modifier.

Final TN = `clamp(Base Target Number - TN Net Modifier, Minimum Target Number, Maximum Target Number)`.

Starting Value = `starting_contribution` + the TN Net Modifier overflow past the TN bounds, signed:
- A Bonus that pushed TN below Minimum contributes positively (Starting Successes).
- A Penalty that pushed TN above Maximum contributes negatively (Starting Failures).

### Ascendancy (Tier-mismatch amplification)

@implementation
Derived as the first step of **TN computation**, from the Roll's own `bonus_penalty_list` — nothing else is read (Rolls carry no Tier). Because it lives in Roll Resolution, it applies to *every* Roll whose list carries an Inherent imbalance: a combat Roll after Check Resolution's cross-side propagation has delivered the opponent's Inherent as a Penalty, or a one-sided Roll such as an Affliction save (which composes the saver's Inherent Bonus and the inflicter's Inherent Penalty directly).

Compare the Roll's strongest **Inherent** Bonus `B` against its strongest **Inherent** Penalty `P` (both as magnitudes — the same per-Type stacking this operation uses). When they differ, fold one derived entry into the list:

- `B > P` — an **Ascendancy Bonus** of `floor(Ascendancy Per Point × (B − P))`.
- `P > B` — an **Ascendancy Penalty** of `floor(Ascendancy Per Point × (P − B))`.
- `B = P` — no entry.

Ascendancy Per Point is {{Ascendancy Per Point}}.

**Gate.** The derivation runs only when the list carries an Inherent **Penalty** — an Inherent entry with value `≤ 0`. A Roll with an Inherent Bonus but no Inherent Penalty involves no other creature and derives nothing; a Roll with no Inherent entries at all (an opposed *skill* check) likewise derives nothing. A Penalty of exactly `0` still fires the gate: a combat builder injects a `+0` Inherent Penalty against a Tier-0 opponent precisely so the gap can be amplified.

The Inherent value stands in for the Tier (the Tier Minimum Inherent Bonus table is `{{Tier Minimum Inherent Bonus}}`), so the **Tier 0 counts as {{Tier Zero Value}}** convention applies: a side of the comparison that is zero reads as `{{Tier Zero Value}}`. A Tier-2 Roll against a Tier-0 opponent (its `+0` Inherent Penalty) gains `floor(2 × (2 − 0.5)) = +3`; `+1` Inherent against `+4` yields `−6`. The amplification multiplies the gap by {{Ascendancy Per Point}}: fighting up hurts twice over (the Inherent Penalty *and* the Ascendancy Penalty), fighting down helps twice over.

This is the Roll-Resolution half of the Tier Mismatch rule defined in `../encounter/encounter_design.md`; the Inherent damage-reduction half is applied server-side at damage time. How combat puts the Inherent entries on its Rolls — own Tier on each Roll, the opponent's crossed by propagation or injected against an undefended / Tier-0 target — is in `../check_resolution/check_resolution_design.md`.

### Scoring

@implementation
Reads final dice (rolled dice after Reroll and Nudge), TN, Starting Value, `failure_modifier`, `critical_modifier`. Produces `dois`, `critical_count`, and `outcome`.

DoIS = Starting Value + sum of per-die contributions across all dice in `final_dice` (see common types).

`critical_count` = number of dice in `final_dice` equal to Die Size.

`outcome` = result of classifying DoIS against the outcome thresholds, with `can_fumble = (failure_modifier ≠ 0)`.

### Reroll

@implementation
A Roll has four slots: `positive_reroll`, `negative_reroll`, `critical_reroll`, and `floor_reroll`. Any combination (or none) may be present. All present slots apply in a single conceptual pass; no die is rerolled more than once.

- Positive: rerolls non-Successes (`value < TN`), preferring lowest values first.
- Negative: rerolls Successes (`value ≥ TN`), preferring highest values first.
- Critical: rerolls dice equal to Die Size (Aces), preferring lowest index first (all eligible dice share the same value).
- Floor: rerolls dice equal to 1, preferring lowest index first.
- `max = true` on a slot replaces that slot's count with Maximum Dice Count.

The positive/negative slots partition the dice into structurally disjoint sets (non-Successes vs. Successes), so a Roll using both never rerolls the same die twice. The critical/floor slots target exact extremes (`value = Die Size`, `value = 1`), which overlap those sets — an Ace is also a Success, a 1 is also a non-Success. To keep the "no die rerolled twice" guarantee, the extreme-value slots claim their dice first; `negative_reroll` and `positive_reroll` then select only from the Successes / non-Successes that remain.

For Rolls without a TN, the positive/negative eligibility is restricted to the bottom and top `1 / No TN Reroll Divisor` of `[1, Die Size]` (No TN Reroll Divisor = {{No TN Reroll Divisor}}):
- Positive eligible: `value < floor(Die Size / No TN Reroll Divisor) + 1`.
- Negative eligible: `value ≥ Die Size - floor(Die Size / No TN Reroll Divisor)`.

The critical/floor slots are TN-independent — their eligibility (`value = Die Size`, `value = 1`) is the same with or without a TN.

### Nudge

@implementation
Two modes, selected by the `max` flag in `value_adjustment`.

**Standard mode** (`max = false`). One die is shifted by `value`. Targeting:
- With a TN: the die whose nudged DoIS contribution differs most from its current contribution. Largest positive delta for a positive nudge; largest negative delta for a negative nudge. Tied deltas → the die with the larger change in Ace Count wins: a positive nudge prefers the die that becomes an Ace (e.g. a Success → Ace over a Neutral → Success when both raise DoIS by 1), and a negative nudge prefers the die that stops being an Ace. Still tied → the die that started lowest (positive nudge) or highest (negative nudge) wins. Still tied → lowest index wins.
- Without a TN: the die whose post-shift value lands closest to Die Size (positive nudge) or closest to 1 (negative nudge). Tied closeness → the die that started furthest from that extreme wins. Still tied → lowest index wins.
- Post-shift value is clamped to `[1, Die Size]`. The targeting always selects a die and records its post-shift value — even when clamping leaves the value unchanged (a `+1` on a die already at Die Size still records that die at Die Size). Non-targeted dice are null.

**Max mode** (`max = true`). Every die is shifted by `value`. Each post-shift value is independently clamped to `[1, Die Size]`. No targeting, no TN involved. Every position records its post-shift value — there are no nulls, even for dice that clamp in place.

### Order of operations

@implementation
Modifiers apply in this fixed order on each Roll:

1. Reroll (positive, negative, critical, and floor slots, in a single pass).
2. Nudge.

## Cross-domain interactions

@implementation
- Callers in higher-level domains construct Roll objects from per-creature state and invoke the public entry points above. They are responsible for sourcing modifiers, assigning Bonus/Penalty Types, and selecting Dice Counts.
- Check resolution invokes the Full Roll Outcome, Full Roll Ordered and Dice Result String entry points above. It does not invoke the Operations directly.
- Configuration is loaded from `dice_resolution_config.yaml` at boot. The file's keys are referenced throughout this document by their human-readable name.
