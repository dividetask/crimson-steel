# Proficiencies — Tests

Tests for the public entry points of the Proficiencies domain.

Unless a test specifies otherwise, all tests use the values in `proficiencies_config.yaml` and `skills.yaml`:
- Attribute Baseline: 10
- Attribute Contribution Divisor: 2
- Non-Proficiency Penalty Value: -2
- Restricted Skills: `[restricted_magic]`
- Floor Ability: `jack_of_all_trades`
- Substitution Ability: `versatile_performance`
- Substitution Map: as configured (`perform_act → [disguise, stealth]`, `perform_dance → [acrobatics, evocation]`, etc.)
- Skill catalog: as configured (`athletics: str`, `martial: dex`, `perform_: cha`, `restricted_magic: int`, etc.)

Dice resolution defaults are used for the prowess translation:
- Minimum Dice Count: 6, Dice Count Range: 5 (so dice resolution's Maximum Dice Count = 10).

Test creatures are described by what their accessor returns. A `creature` named below means an accessor with the listed `ranks_for`, `attribute_value`, `has_ability`, and `level_for_ability` responses.

---

## Skill Uses

**Every Skill has an entry.** Each key under `skills.yaml > Skills` is a key under `skill_uses.yaml > Skill Uses`, and the reverse.

**A fixed list.** `survival` has the Uses `tracking`, `foraging`, `navigation` and `shelter`, each with a `description` and at least one of `checks`.

**A Set Skill's entry holds for its Skills.** `profession_sailor` has `plying`, `earning` and `trade_knowledge`; `craft_smithing` has no fixed Use and takes one that is named ("Longswords").

**A Magical Skill.** `evocation` has `wands`, `scrolls`, `potions` and `other_items`, and the four `Magical Uses`. `arcana` has the four `Magical Uses` only. `spellcasting` is offered to no Skill Specialization.

**Martial.** `martial` has no Use; it names what narrows it.

**Endurance.** `endurance` has `marching`, `breath`, `privation`, `exposure` and `labor`. `survival` · `shelter` lists no Check for bearing heat or cold.

**A Defined Skill's own Use.** `lore_arcana` has `identifying_spells` and takes a named subject; `lore_linguistics` and `lore_history` have no fixed Use. Each key under a `defined` is a Defined Skill of that Set Skill in `skills.yaml`.

**Traps.** A plain trap: a passive Perception Check (`sight`) can notice it, and so can an Investigation search (`searching`). A difficult trap: only the search. Working out how either works is `searching`; disabling it is Larceny's `traps`, and needs no such Check first.

## Attribute Checks

**No ranks, no penalty.** Strength 14: Prowess = `floor((14 − 10) / 2) = 2`, translated to `dice_cap = 8, bonus_penalty = 0`. The same Creature rolling an untrained Strength Skill has the same dice and the `-2` Non-Proficiency Penalty.

**The Floor Ability does not lift it.** A Creature with `jack_of_all_trades` rolls the same Attribute Check as one without.

---

## Compute Roll inputs for a Proficiency

### Catalog lookup and Prowess

**A trained Skill with an attribute above the Attribute Baseline.** Given `key = "athletics"`, `ranks_for("athletics") = 3`, `attribute_value("str") = 14`, no relevant abilities. Direct Prowess = `3 + floor((14 − 10) / 2) = 5`. No Substituted Prowess. Proficiency Prowess = 5. Dice resolution translates Prowess 5 to `dice_cap = 6, bonus_penalty = 1`. Trained, so no Non-Proficiency Penalty. Returned: `{dice_cap: 6, competency_modifier: ("Competency", +1)}`.

**An untrained Skill applies the Non-Proficiency Penalty on the Target Number, not the dice.** Given `key = "stealth"`, `ranks_for("stealth") = 0`, `attribute_value("dex") = 13`, no relevant abilities. Prowess = `0 + floor((13 − 10) / 2) = 1` (ranks + attribute only — the penalty is never folded in). Dice resolution translates Prowess 1 to `dice_cap = 7, bonus_penalty = 0`; the untrained Skill then adds the `-2` Non-Proficiency Penalty to the Competency. Returned: `{dice_cap: 7, competency_modifier: ("Competency", -2)}`.

**An attribute at the Attribute Baseline adds nothing.** Given `key = "athletics"`, `ranks_for("athletics") = 2`, `attribute_value("str") = 10`. Attribute Contribution = `floor((10 − 10) / 2) = 0`, so Direct Prowess = 2. Dice resolution translates Prowess 2 to `dice_cap = 8, bonus_penalty = 0`. Returned: `{dice_cap: 8, competency_modifier: null}`.

**An attribute below the Attribute Baseline takes away.** Given `key = "con_save"`, `attribute_override = "con"`, `ranks_for("con_save") = 0`, so Prowess is the Attribute Contribution alone (a Saving Throw takes no Non-Proficiency Penalty):

| `attribute_value("con")` | Attribute Contribution | `dice_cap` | `bonus_penalty` |
|---|---|---|---|
| 10 | `floor(0 / 2) = 0` | 6 | 0 |
| 9 | `floor(−1 / 2) = −1` | 10 | −1 |
| 6 | `floor(−4 / 2) = −2` | 9 | −1 |
| 0 | `floor(−10 / 2) = −5` | 6 | −1 |

The floor is toward negative infinity, so 9 and 8 both contribute −1.

**Zero Prowess returns a null Competency Modifier.** Given a creature whose Direct Prowess sums to exactly 0: dice resolution translates Prowess 0 to `dice_cap = 6, bonus_penalty = 0`. Returned: `{dice_cap: 6, competency_modifier: null}`.

### Set Skills

**Prefix Match resolves a Set Instance.** Given `key = "craft_blacksmith"`, no exact catalog entry. Prefix Match finds `craft_` (longest matching prefix). Driving attribute is `int` (inherited from `craft_`). The remainder of the pipeline runs against `int`.

**A Set Instance with no ranks gets the Non-Proficiency Penalty.** Given `key = "perform_dance"`, `ranks_for("perform_dance") = 0`, `attribute_value("cha") = 12`. Prefix Match resolves to `perform_`, attribute `cha`. Prowess = `0 + floor((12 − 10) / 2) = 1` → `dice_cap = 7`; the untrained Skill adds `-2` to the Competency (a Target-Number penalty, not dice).

**Bare Set Skill keys are invalid input.** Calling Compute Roll inputs with `key = "perform_"` or `key = "craft_"` is invalid — Creatures do not store ranks under bare Set Skill keys. Validation is the caller's responsibility.

### Attribute override (saves and unknowns)

**A save key with no catalog entry uses the override.** Given `key = "con_save"` (not in the catalog), `attribute_override = "con"`, `ranks_for("con_save") = 4`, `attribute_value("con") = 15`. Catalog lookup yields nothing; the override supplies the attribute. Direct Prowess = `4 + 2 + 0 = 6`.

**An unknown key without an override is invalid.** Given `key = "homebrew_skill"`, no catalog entry, `attribute_override = null`: the call is invalid.

**Override on a key that has a catalog entry uses the override.** Given `key = "athletics"` (catalog attribute `str`), `attribute_override = "dex"`, `attribute_value("dex") = 14`. The override wins for the attribute; Attribute Contribution comes from `dex`. Catalog-derived classification (Restricted, Floor Ability eligibility) still uses the resolved catalog entry.

### Floor Ability

The Floor Ability provides a minimum ranks of `floor(level_for_ability / 2)` on every non-Restricted catalog Skill. The Creature's actual ranks are used when they exceed the floor. The Floor Ability never changes the driving attribute.

**Floor lifts ranks above zero.** Given `key = "lore_history"`, `ranks_for("lore_history") = 0`, the creature has `jack_of_all_trades`, `level_for_ability("jack_of_all_trades") = 5`, `attribute_value("int") = 12`. Floor lift = 2; max(0, 2) = 2. Direct Prowess = `2 + 1 + 0 = 3`.

**Floor lifts low actual ranks up to its minimum.** Given `key = "lore_history"`, `ranks_for("lore_history") = 1`, the creature has `jack_of_all_trades`, `level_for_ability("jack_of_all_trades") = 8`. Floor lift = 4; max(1, 4) = 4. The minimum applies regardless of whether the Creature already has ranks.

**Actual ranks above Floor's minimum stay.** Given `key = "athletics"`, `ranks_for("athletics") = 6`, the creature has `jack_of_all_trades`, `level_for_ability("jack_of_all_trades") = 8`. Floor lift = 4; max(6, 4) = 6.

**Floor uses the granting Class's level, not the total level.** Multi-classed creature with 3 levels in the Class that granted the Floor Ability and 5 levels in another Class. `level_for_ability("jack_of_all_trades") = 3`, so floor lift = 1, regardless of the 8 total levels.

**Floor does not apply to Restricted Skills.** Given `key = "restricted_magic"`, `ranks_for("restricted_magic") = 0`, the creature has `jack_of_all_trades`, `level_for_ability("jack_of_all_trades") = 5`, `attribute_value("int") = 12`. Floor lift = 0 (Skill is Restricted), so effective ranks = 0. Prowess = `0 + floor((12 − 10) / 2) = 1` → `dice_cap = 7`; being an untrained Skill it adds `-2` to the Competency. Returned: `{dice_cap: 7, competency_modifier: ("Competency", -2)}`.

**Floor does not apply to keys without a catalog entry.** Given `key = "con_save"`, `attribute_override = "con"`, `ranks_for("con_save") = 0`, the creature has `jack_of_all_trades`, `level_for_ability("jack_of_all_trades") = 8`, `attribute_value("con") = 18`. Floor lift = 0 (no catalog entry), so effective ranks = 0 — but a Saving Throw **never** takes the Non-Proficiency Penalty. Prowess = `0 + floor((18 − 10) / 2) = 4` → `dice_cap = 10, competency_modifier: null`.

### Substitution

The Substituted Prowess competes with the Direct Prowess. Each is computed from its own ranks and attribute; the higher Prowess wins. The Floor Ability never lifts a substitution source's ranks.

**Substitution wins when its Prowess exceeds Direct Prowess.** Given `key = "disguise"`, `ranks_for("disguise") = 0`, `ranks_for("perform_act") = 4`, the creature has `versatile_performance`, `attribute_value("cha") = 16`. Direct Prowess = `0 + 3 = 3` (untrained). Substituted Prowess from `perform_act`: `4 + 3 = 7` (trained). Substitution wins; Proficiency Prowess = 7, and because the winning source is trained no Non-Proficiency Penalty applies.

**Substitution attribute can differ from the queried key's.** Given `key = "acrobatics"` (target attribute `dex`), `ranks_for("acrobatics") = 0`, `ranks_for("perform_dance") = 4`, the creature has `versatile_performance`, `attribute_value("dex") = 10`, `attribute_value("cha") = 16`. Direct Prowess = `0 + 0 = 0` (untrained). Substituted Prowess: `4 + 3 = 7` (trained). Substitution wins.

**Substitution loses when its Prowess is lower.** Given `key = "acrobatics"`, `ranks_for("acrobatics") = 4`, `ranks_for("perform_dance") = 2`, the creature has `versatile_performance`, `attribute_value("dex") = 14`, `attribute_value("cha") = 10`. Direct Prowess = `4 + 2 + 0 = 6`. Substituted Prowess: `2 + 0 + 0 = 2`. Direct Prowess wins.

**Direct Prowess wins ties.** Given `key = "persuasion"`, `ranks_for("persuasion") = 3`, `ranks_for("perform_string") = 3`, the creature has `versatile_performance`, `attribute_value("cha") = 14`. Both Prowess values are 5. Proficiency Prowess = Direct Prowess = 5.

**Substitution scans only entries whose target list contains the key.** Given `key = "stealth"` (not in any Substitution Map entry), the creature has `versatile_performance` and ranks in various perform Skills: no Substituted Prowess is produced.

**Substitution skips when the ability is absent.** Given the creature has perform ranks but `has_ability("versatile_performance") = false`: no Substituted Prowess is produced.

**Multiple matching sources pick the highest Prowess.** Given `key = "deception"` (targeted by `perform_comedy`, `perform_sing`, `perform_ventriloquism` in the default map). The creature has `versatile_performance`, `ranks_for("perform_comedy") = 1`, `ranks_for("perform_sing") = 4`, others 0, `attribute_value("cha") = 14`. Each source Prowess is computed; `perform_sing` produces the highest (`4 + 2 = 6`). Substituted Prowess = 6.

**Source key may be a non-Set-Instance Skill.** With a homebrew config adding `cooking: [persuasion]` to the Substitution Map and `cooking` to the Skill catalog (attribute `wis`): given `key = "persuasion"`, `ranks_for("cooking") = 5`, `attribute_value("wis") = 14`, the creature has `versatile_performance`. Substituted Prowess from `cooking`: `5 + 2 = 7`. The mechanism does not require the source to be a Set Instance.

### Floor Ability and Substitution together

**Floor cannot lift a substitution source's ranks.** Given `key = "disguise"`, `ranks_for("disguise") = 0`, `ranks_for("perform_act") = 1`, the creature has both `jack_of_all_trades` and `versatile_performance`, `level_for_ability("jack_of_all_trades") = 10`, `attribute_value("cha") = 16`. Direct Prowess: floor lift = 5, ranks = 5, Prowess = `5 + 3 = 8`. Substituted Prowess from `perform_act`: ranks = 1 (no floor lift on the source), Prowess = `1 + 3 = 4`. Direct Prowess wins; Proficiency Prowess = 8.

**Substitution can still beat a Floor-lifted Direct Prowess when the source has high ranks.** Given `key = "acrobatics"`, `ranks_for("acrobatics") = 0`, `ranks_for("perform_dance") = 8`, the creature has both abilities, `level_for_ability("jack_of_all_trades") = 4`, `attribute_value("dex") = 12`, `attribute_value("cha") = 16`. Direct Prowess: floor lift = 2, ranks = 2, Prowess = `2 + 1 = 3`. Substituted Prowess: `8 + 3 = 11`. Substitution wins; Proficiency Prowess = 11.

---

## Look up a Skill

**Exact match returns the entry.** Given `key = "athletics"`: returns `{attribute: str, description: ...}`.

**Set Instance returns the family entry.** Given `key = "perform_juggling"`: returns the `perform_` catalog entry (attribute `cha`, the family description).

**A Defined Skill returns its own description.** Given `key = "lore_history"`: returns attribute `int` (from `lore_`) and the description `lore_` gives `history`.

**List Rollable Skills names Defined Skills, never a Set Skill.** The list holds `athletics`, `lore_history` and `perform_sing`; it holds neither `lore_` nor `craft_`.

**Only a chosen source substitutes.** A Creature with `versatile_performance`, `ranks_for("perform_dance") = 8`, `ranks_for("perform_sing") = 6` and `ability_choices = ["sing"]`: `deception` is rolled through `perform_sing`; `acrobatics` is not substituted. With no choice recorded, `perform_dance` (the most ranks) is its one source: `acrobatics` is substituted and `deception` is not. With ranks in no source, nothing is substituted.

**Effective ranks count the Floor Ability.** A Creature with `jack_of_all_trades` at level 4 and no ranks in `perform_act` has 2; one with 6 ranks has 6; without the ability, 0.

**A Lore is its own Skill.** `lore_arcana` has attribute `int` and its own description; `arcana` has `int` too but casts. `lore_nature` stands alone: there is no `nature` Skill. No Spell's `skills` and no Class's `casting_skill` names a `lore_` key.

**A removed Skill is ignored, not converted.** Given `key = "ride"`: returns null. A Creature Record whose Class Entry lists `ride`, `handle_animal` and `stealth` is read as training `handle_animal` and `stealth`; `ride` is not read as any other Skill.

**Unknown key returns null.** Given `key = "homebrew"`: returns null. No prefix in the catalog matches.

**Longest prefix wins.** With a hypothetical catalog containing both `craft_` and `craft_alchemy_`, and `key = "craft_alchemy_potions"`: returns the `craft_alchemy_` entry, not `craft_`. (The default catalog has no nested set; the rule is asserted for completeness.)

---

## List Skills

**Returns the catalog map.** With the default config: returns the full Skills mapping. `perform_`, `craft_`, `profession_`, `game_` are present (Set Skills are catalog entries). No Set Instances are included.
