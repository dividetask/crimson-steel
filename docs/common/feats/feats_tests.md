# Feats — Tests

Canonical cases for `feats_design.md`. Fixtures are those of `creatures_tests.md`: Korth (hill dwarf Cleric 4), Brenna (human Barbarian 4), Vex (high elf Arcane Trickster 4), Birch (satyr Bard 4).

## Test config

Tests use the values in `feats_config.yaml`:

- Skill Ranks Per Feat: 5
- Feat Power Attribute Equivalent: 4, Feat Power Item Equivalent: 1
- Default Attribute Prerequisite: 14
- Default Feat Grant Count: 1

## Feat Lists

**Any Generic Feat.** `Human Bonus Feats` offers every Feat without a `skill`, the Racial Feats of every Race included, and Armor Proficiency, which it names. It does not offer Weapon Specialization, School Specialization or Saturation Resistance (`skill: unassigned`).

**A Skill list.** `Magical Feats` offers every Feat whose `skill` is `magical`, `Martial Feats` every Feat whose `skill` is `martial`. `Ritual Magic Feats` offers Spend Thrift, Ritual Casting and Memorized Rituals.

**Several lists.** Each Magical Skill Grant (`arcana_feat`, `restricted_magic_feat`, `evocation_feat`, `invocation_feat`, `druidic_feat`, `perform_feat`) names `Magical Feats`, `Ritual Magic Feats` and `Skill Feats`; `healing_feat` names `Ritual Magic Feats` and `Skill Feats`. A Wizard trained in `invocation` takes Ritual Casting from `invocation_feat`.

**A magic Class's Feat.** `performance_feat` offers exactly what `perform_feat` offers, `casting_feat` exactly what `invocation_feat` offers: Skill Feats and Ritual Casting included. Birch takes School Specialization for any school.

## Slots

**Race.** Brenna has one Slot from `bonus_feat`, Korth one from `bonus_racial_feat_dwarf`, Vex one from `bonus_racial_feat_elf`. Birch has none from a Race: a satyr has no Feat Grant.

**Class.** Brenna has one Slot from `combat_feat` (Barbarian 2), Birch one from `performance_feat`, Korth one from `casting_feat`. A Barbarian 1 has none.

**Skill.** With `Skill Ranks Per Feat = 5`, Brenna's 6 ranks in `martial` give one Slot from `martial_feat`. A Wizard 1 has none. Korth's ranks in `invocation` give Slots from `invocation_feat`.

**A Set Skill.** A Bard 6 trained in `perform_sing` and `perform_dance` has two rows of Slots from `perform_feat`, one for each, counted from that Skill's ranks and bound to it. Silent Spell taken from the `perform_sing` row applies with `perform_sing` and not with `perform_dance`; it is refused a second time for `perform_sing` and taken for `perform_dance`.

**A Bard's Class Feat.** Birch, trained in `perform_sing` and `perform_dance`, has one Slot from `performance_feat` and picks which of the two it is for. Without a pick, or for an untrained Perform skill, the Feat is refused: "Choose a trained Perform skill." Silent Spell taken for `perform_sing` applies with it and not with `perform_dance`, and the Slot is spent for both. A Bard with one trained Perform skill is not asked. A Feat saved without its instance applies with every Perform skill and keeps the Slot spent.

**A Class Feat is a Skill Feat.** Brenna (Barbarian 2, 6 ranks in `martial`) has two Slots of `martial`, one from her ranks and one from `combat_feat`. Each offers the martial skill's Feats and the `combat_feat` list. A Fighter 1 with 6 ranks in `martial` and no `combat_feat` Grant is not offered that list.

**Skill-bonus Prerequisite.** A Feat with `minimum_skill_bonus: 2`: a Creature whose Prowess bonus with the Skill is +1 and who holds a +1 Focus bonus with it is refused; with a Prowess bonus of +2 it takes the Feat.

**Pending.** With Weapon Specialization marked `pending`, `Martial Feats` does not offer it and a held Weapon Specialization is inactive.

**Except.** `martial_feat` offers the Skill Feats but Skill Specialization.

**Healing.** A Cleric 6 trained in `healing` has an open Slot from `healing_feat` offering Spend Thrift, Ritual Casting, Memorized Rituals, Skill Specialization, Methodical and Multidisciplinary.

**A Feat given outright.** A Wizard 1 holds Ritual Casting bound to `arcana` and to every `craft_` Skill, and has spent no Slot on it.

**A Class Slot's Skill.** Brenna's `combat_feat` Slot is bound to `martial`, Korth's `casting_feat` Slot to `invocation`, Birch's `performance_feat` Slot to the Perform skill picked. Brenna's `bonus_feat` Slot is bound to none.

**An empty list.** A halfling has an open Slot from `bonus_racial_feat_halfling`, and no Feat to spend it on: the Slot is not offered.

**Spent.** Vex with Envoy taken from `bonus_racial_feat_elf` has no open Slot from it.

## Taking a Feat

**On the list.** Vex takes Envoy from `bonus_racial_feat_elf`. Rock Runner is refused: not on the Elven Feats list. Birch is refused any Feat from `bonus_feat`: no open Slot.

**Race Prerequisite.** Vex (high elf) takes Elven Study. The same Creature as a wood elf is refused: "Elven Study requires the High Elf race."

**Attribute Prerequisite.** With `Default Attribute Prerequisite = 14`, a Fighter 6 with Dexterity 10 is refused Agile ("requires 14+ Dexterity"); with Dexterity 14 it takes it.

**Stacks to Tier.** A Fighter 12 holding Weapon Specialization (Light Blades) as many times as its Tier is refused it again for Light Blades ("… times already, the most at Tier …") and takes it for Axes; its `weapon_attack` Competency for Light Blades is its Tier, however many more it holds. Held once: 1.

**Repeatable.** Methodical is held once for the martial skill. Dodge and Skill Specialization are not on the `martial_feat` list.

**Once for each Bound Skill.** A Cleric 6 trained in `invocation` and `arcana`, holding Silent Spell from `invocation_feat`, takes it again from `arcana_feat` and is refused it from `casting_feat`: "has Silent Spell for Invocation already." Holding School Specialization (enchantment) from `invocation_feat` it takes School Specialization (enchantment) from `arcana_feat`.

**A weapon group.** Weapon Specialization offers the weapon groups; Weapon Proficiency the weapon groups and every weapon that is not natural.

**Choice.** Elven Study without a spell is refused; with Fireball it is refused; with Light it is taken. Envoy with a Choice is refused. Prodigy takes exactly two attributes.

**Spell filter.** Elven Study offers Detect Overt Magic, Fire Dart, Light, Mage Hand and Message. Magical Training offers Tier 0 versions only; Dwarven Magic Tier 1 only.

## A held Feat

**Grants.** Vex with Elven Study (Light) has `Light` among its Granted Abilities, source `feat:Elven Study`. With Drow Heritage it has `low_light_vision`.

**Inactive.** A wood elf holding Elven Study (Light) does not have `Light`; the Slot stays spent.

**Inactive through another Feat.** A Creature holding Greater Cleave without Cleave: its unmet Prerequisite is Cleave. Holding both: none.

**Bound Skill.** Silent Spell held from `invocation_feat` is bound to `invocation`: it applies with `invocation` and not with `arcana`. Held by Korth from `casting_feat` it is bound to `invocation` as well. Cleave from `combat_feat` is bound to `martial`; Prodigy from `bonus_feat` to none.

## Effects

Brenna is a human Barbarian 4 with 6 ranks in `martial` and 2 in `dex_save`.

**Combat Pool.** Brenna holding Agile twice: `combat_pool` total 4, her Combat Pool 4 larger. With Dexterity 8 the Feat is inactive: total 0.

**Damage Resilience.** Holding Toughness: Damage Resilience 1 higher.

**Attributes.** Holding Prodigy (str, wis): Strength and Wisdom 1 higher, Dexterity unchanged; the Attribute Prerequisites read the raised scores.

**Trained Skill.** Holding Skilled (stealth): `stealth` is trained and has ranks; without it, 0 ranks.

**Speed.** Vex holding Fleet of Foot: speed 35. A base speed of 40 stays 40.

**Blind Fight.** A Fighter with Wisdom 14 holding Blind Fight: its own `blind` reroll of every Success becomes a reroll of every Ace. Without the Feat, with Wisdom 10 (the Feat inactive), or for `full_concealment` on its target, the reroll is unchanged.

**Power Attack.** Without the Feat, dice held back change nothing. Holding it, an Unarmed attack of 4 dice offers holding back 0 to 3; holding back 2 rolls 2 dice at Speed + 2, deals 4 more damage and costs 2 more Combat Pool dice than the same 2 dice rolled alone.

**Weapon groups** (the groups of [equipment_design.md](../equipment/equipment_design.md) → *Weapon groups*). A Fighter 12 holding Weapon Specialization (Axes): `weapon_attack` Competency 1 for a weapon of Axes and Thrown Weapons; 0 for Light Blades.

**Temporary hit points.** Holding Extended Health: factor 2; temporary hit points due to end in 5 rounds end in 10.

**Draw.** Holding Rapid Shot with `Draw Cost = 1`: ammunition costs 0, a thrown weapon 1.

**Feat Competency.** Korth holding School Specialization (convergence) from `invocation_feat`: +1 for a convergence Spell cast with `invocation`; 0 for a resonance Spell; 0 cast with `arcana`. Birch holding School Specialization (illusion) from `performance_feat` for `perform_sing`: +1 for a Spell of subschool illusion cast with `perform_sing`, 0 cast with `perform_dance`. A roll's Competency `+2` raised by 1 is one entry `+3`; a roll with none carries `+1`.

**Failed Block.** Holding Shield Focus: +1 Damage Resilience against a hit a Block did not stop; +0 while a Condition already gives a Circumstance +1 or more to Damage Resilience.

**Spell choices.** Intuitive Caster taken from `invocation_feat` offers only the Tier 0 Spells `invocation` casts. Held once for Trivial Ward, a second take offers the other Tier 0 Spells and Lesser Ward (Tier 1), not Standard Ward, whatever the Competency bonus in `invocation`. Held for Lesser Ward too, a third take offers Standard Ward. The ladder is counted for one Bound Skill: with Trivial Resistance held from `druidic_feat`, a take from `arcana_feat` offers Trivial Resistance and not Lesser Resistance. Signature Spell with School Specialization (illusion) once offers Faint Illusion (Tier 0) and Tier 1 illusions, not Tier 2 ones and not Fire Dart; held twice, it offers Tier 2 illusions too. School Specialization and Skill Specialization are held up to the Tier (at least once) for one Choice.

## The record

**Round trip.** `feats: [{feat: Elven Study, grant: bonus_racial_feat_elf, choice: Light}, {feat: Prodigy, grant: bonus_feat, choice: [str, con]}]` reads and writes back unchanged.

**Earlier race pick.** A record with `race_choices: {elven_study: Fire Dart}` reads as holding Elven Study (Fire Dart) from `bonus_racial_feat_elf`, and writes back with `feats` and no `race_choices`.

**Renamed Grant.** A Feat saved with the Grant `base_attack_bonus_feat` reads as held from `martial_feat`.
