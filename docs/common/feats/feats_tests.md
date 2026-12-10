# Feats — Tests

Canonical cases for `feats_design.md`. Fixtures are those of `creatures_tests.md`: Korth (hill dwarf Cleric 4), Brenna (human Barbarian 4), Vex (high elf Arcane Trickster 4), Birch (satyr Bard 4).

## Feat Lists

**Any Generic Feat.** `Human Bonus Feats` offers every Feat without a `skill`, the Racial Feats of every Race included, and Armor Training, which it names. It does not offer Weapon Focus or Spell Focus.

**A Skill list.** `Magical Skill Feats` offers the Feats whose `skill` is `magical` in its two categories. `Martial Feats` offers every Feat whose `skill` is `martial`.

**A fixed Choice.** `Bard Performance Feats` offers Spell Focus twice, for enchantment and for illusion, and for no other school.

## Slots

**Race.** Brenna has one Slot from `bonus_feat`, Korth one from `bonus_racial_feat_dwarf`, Vex one from `bonus_racial_feat_elf`. Birch has none from a Race: a satyr has no Feat Grant.

**Class.** Brenna has one Slot from `combat_feat` (Barbarian 2), Birch one from `performance_feat`, Korth one from `casting_feat`. A Barbarian 1 has none.

**Skill.** With `Skill Ranks Per Feat = 5`, Brenna's 6 ranks in `martial` give one Slot from `martial_feat`. A Wizard 1 has none. Korth's ranks in `invocation` give Slots from `invocation_feat`; no ranks in `healing` or in a Perform Skill give one.

**An empty list.** A halfling has an open Slot from `bonus_racial_feat_halfling`, and no Feat to spend it on: the Slot is not offered.

**Spent.** Vex with Envoy taken from `bonus_racial_feat_elf` has no open Slot from it.

## Taking a Feat

**On the list.** Vex takes Envoy from `bonus_racial_feat_elf`. Rock Runner is refused: not on the Elven Feats list. Birch is refused any Feat from `bonus_feat`: no open Slot.

**Race Prerequisite.** Vex (high elf) takes Elven Study. The same Creature as a wood elf is refused: "Elven Study requires the High Elf race."

**Attribute Prerequisite.** With `Default Attribute Prerequisite = 14`, a Fighter 6 with Dexterity 10 is refused Agile ("requires 14+ Dexterity"); with Dexterity 14 it takes it.

**Feat Prerequisite, same Choice.** A Fighter 12 is refused Weapon Specialization (Swords) without Weapon Focus (Swords). Holding Weapon Focus (swords) it takes it, and is refused Weapon Specialization (Axes).

**Repeatable.** Dodge is held once. Weapon Focus (Swords) is refused a second time and taken for Axes.

**Choice.** Elven Study without a spell is refused; with Fireball it is refused; with Light it is taken. Envoy with a Choice is refused. Prodigy takes exactly two attributes.

**Spell filter.** Elven Study offers Detect Overt Magic, Fire Dart, Light, Mage Hand and Message. Magical Training offers Tier 0 versions only; Dwarven Magic Tier 1 only.

## A held Feat

**Grants.** Vex with Elven Study (Light) has `Light` among its Granted Abilities, source `feat:Elven Study`. With Drow Heritage it has `low_light_vision`.

**Inactive.** A wood elf holding Elven Study (Light) does not have `Light`; the Slot stays spent.

**Inactive through another Feat.** A Creature holding Deflect Arrow without Dodge: its unmet Prerequisite is Dodge. Holding both: none.

**Bound Skill.** Silent Spell held from `invocation_feat` is bound to `invocation`: it applies with `invocation` and not with `arcana`. Held from `casting_feat` it is bound to no Skill and applies with both.

## Effects

Brenna is a human Barbarian 4 with 6 ranks in `martial` and 2 in `dex_save`.

**Combat Pool.** Brenna holding Agile twice: `combat_pool` total 4, her Combat Pool 4 larger. With Dexterity 8 the Feat is inactive: total 0.

**Damage Resilience.** Holding Toughness: Damage Resilience 1 higher.

**Attributes.** Holding Prodigy (str, wis): Strength and Wisdom 1 higher, Dexterity unchanged; the Attribute Prerequisites read the raised scores.

**Trained Skill.** Holding Skilled (stealth): `stealth` is trained and has ranks; without it, 0 ranks.

**Speed.** Vex holding Fleet of Foot: speed 35. A base speed of 40 stays 40.

**Dodge.** Brenna: `dex_save`. Holding Dodge: `martial`, as 6 ranks exceed 2.

**Initiative.** One Improved Initiative on dice `[9, 7, 3]`: `[10, 7, 3]`; on `[10, 7, 3]`: `[10, 8, 3]`. Two on `[9, 7, 3]`: `[10, 7, 3]` (both on one die, capped at 10). Two on `[10, 10]`: unchanged.

**Temporary hit points.** Holding Extended Health: factor 2; temporary hit points due to end in 5 rounds end in 10.

**Draw.** Holding Rapid Shot with `Draw Cost = 1`: ammunition costs 0, a thrown weapon 1.

**Feat Competency.** Korth holding Spell Focus (convergence) from `invocation_feat`: +1 for a convergence Spell cast with `invocation`; 0 for a resonance Spell; 0 cast with `arcana`. Birch holding Spell Focus (illusion) from `performance_feat`: +1 for a Spell of subschool illusion cast with any Skill. A roll's Competency `+2` raised by 1 is one entry `+3`; a roll with none carries `+1`.

**Failed Block.** Holding Shield Focus: +1 Damage Resilience against a hit a Block did not stop; +0 while a Condition already gives a Circumstance +1 or more to Damage Resilience.

**Spell choices.** Intuitive Caster taken from `invocation_feat` offers only Spells `invocation` casts, of a Tier up to half its Competency bonus. Spell Specialization with Spell Focus (illusion) offers Faint Illusion and not Fire Dart.

## The record

**Round trip.** `feats: [{feat: Elven Study, grant: bonus_racial_feat_elf, choice: Light}, {feat: Prodigy, grant: bonus_feat, choice: [str, con]}]` reads and writes back unchanged.

**Earlier race pick.** A record with `race_choices: {elven_study: Fire Dart}` reads as holding Elven Study (Fire Dart) from `bonus_racial_feat_elf`, and writes back with `feats` and no `race_choices`.

**Renamed Grant.** A Feat saved with the Grant `base_attack_bonus_feat` reads as held from `martial_feat`.
