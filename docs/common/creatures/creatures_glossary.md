# Creatures — Glossary

Defines the vocabulary used by the Creatures design and tests. Creatures owns identity, base attributes, the Aspect mechanism, the Advancement schema, and composition of derived values across Aspects, Classes, and other domains.

## Identity

**Creature**: A single playable or non-playable being the rules apply to.

**Player**: The person controlling a Creature. Empty for Creatures the Game Master runs.

**Tag**: A free-form label classifying a Creature. Tags drive Tier auto-computation and may be referenced by other domains.

## Attributes

**Attribute**: A category of physical or mental characteristics that is quantified by a single number. *(configurable)*

**Base Attribute**: A number representing a Creature's raw physical or mental ability in a specific Attribute before accounting for magical effects, racial bonuses, or benefits from their Tier.

**Effective Attribute**: A number representing a Creature's raw physical or mental ability in a specific Attribute after accounting for magical effects, racial bonuses, or benefits from their Tier.

**Save Attribute**: One of the six Attributes, used when a Creature rolls to resist an effect targeting that Attribute. Every Attribute has a corresponding Saving Throw.

## Race

**Race**: A Creature's biological or metaphysical heritage. Stored as a single key on the Creature; the catalog resolves the key through a `parent:` chain to assemble the effective Race.

**Race Entry**: A single named entry in `creatures_race.yaml`. May have a `parent:` reference to another Race Entry. The chain ends at an entry whose `parent` is null.

**Race Chain**: The ordered sequence of Race Entries reached by following an entry's `parent:` reference back to the root. A child Race inherits and extends its parent's contributions.

**Race Chain Walk**: The resolution that consumes a Race Chain to produce the effective Race — first-in-chain wins for `size` and `speed`, accumulated for `attribute_adjustments`, concatenated with child-wins dedup for `abilities`.

## Advancement and Tier

(See `common_glossary.md` Advancement section, which points here.)

**Tier Breakpoints**: The Total Class Levels at which a Creature reaches each Tier.

**Inherent Bonus**: A bonus that stacks into the Effective Attribute.

**Tier Attribute Advancement**: The per-Creature flat list of which Attributes received the Tier Inherent Chosen Bonus, in pick order across Tiers. Chunked by `Tier Inherent Chosen Bonus Count` to recover each Tier's picks.

## Classes

**Class**: A definition in the Advancement configuration. A Creature can hold levels in one or more Classes.

**Class Level**: A Creature's level in a specific Class.

**Total Class Level**: The sum of a Creature's levels across every Class.

**Level Up**: Gaining one Class Level — one more in a Class the Creature has, or the first in a new one — with the picks that level asks for: an Archetype, the chosen attribute bonuses of the Tier it reaches, the Skills it trains, a deity with its domains and spell series, and the spells its Class picks or buys.

**Archetype**: A Class that is taken in place of its Parent Class, with a level, once the Creature's Class Entry has the Archetype Level. When a Creature adopts an Archetype, all of their levels in the Parent Class convert to levels in the Archetype, and they cannot subsequently hold levels in the Parent Class. Archetypes inherit absent fields from their Parent Class and additively adjust proficiency categorizations.

**Archetype Level**: The Class Level at which a Class Entry may take one of its Class's Archetypes. *(configurable)*

**Archetype Required Count**: The number of Archetypes a Class must offer before a Class Entry at the Archetype Level has to take one with its level. A Class that offers fewer leaves the choice open. *(configurable)*

**Parent Class**: A Class that offers one or more Archetypes. The Archetype's `parent_class:` field names this Class.

**Archetype Exclusivity**: The rule that a Creature's `advancement.classes` map must not contain both a Parent Class and one of its Archetypes, nor two Archetypes of the same Parent Class.

**Class Ability Progression**: A per-Class map from Class Level to the Abilities granted at that Level.

**Trained Skill**: A Skill the Creature has chosen to invest in under a given Class. Stored in that Class Entry's `skills:` list.

**Skill Pick Budget**: The number of Skill choices a Creature is *expected* to have in a Class, computed from `Skill Pick Formula` (`{{Skill Pick Formula}}`) against the Creature's Intelligence and the chosen Class's `bonus_skills` field. The count is fixed for the Class — it does *not* scale with Class Level (a higher-level Creature advances the same Skills further rather than training more of them) — and rises only with Intelligence: *Level Up* then asks for one new Skill for each point it rose, counting Intelligence without items, Abilities or Conditions. Nothing else enforces the count. *(configurable)*

**Multiclass Skill Pick Formula**: The count of Skills the first level in a further Class trains, read like the `Skill Pick Formula`. *(configurable)*

**Prepared Caster**: A caster (Wizard, Arcane Trickster) who memorizes spells from a fixed budget instead of choosing freely each cast. To learn a spell version, the caster must first know every lower version of that spell. Advanced spells cannot be learned unless the ability says so. One day of study (8 hours) lets the caster forget one spell and/or learn one new spell, provided the memorized spells stay within the budget and no remaining spell depends on the forgotten one.

**Arcane Study**: The way Wizards and Arcane Tricksters prepare spells: by spending Arcane Study points on individual spell versions, as a Prepared Caster.

**Arcane Study Points (AP)**: The budget for Arcane Study, set per Class from Effective Intelligence and Class Level. A version costs 1 AP at Tier 0, doubling each Tier (2, 4, 8, 16, 32). *(configurable)*

**Spontaneous Caster**: A caster who casts without preparing, with Charisma, through Evocation or Perform (Sorcerer, Bard, Bloodrager). The Sorcerer and the Bard buy spell versions with Spell Points; a version needs no lower version of its spell, and advanced spells cannot be learned unless the Class says so. The Bloodrager picks a number of spell versions of each Tier.

**Divine Caster**: A caster who knows every version of each spell series it picks (Cleric). Its series come from its Class and the domains of its deity.

**Attuned Caster**: A caster who knows every spell of its Class's list without picking any (Druid).

**Spell Points**: The budget a Spontaneous Caster spends on spell versions, set per Class from Class Level. A version costs the same as it does in Arcane Study Points. Points spent always equal the cost of the versions held, so swapping a version for a higher version of the same spell costs the difference; a caster who wants both pays for both. *(configurable)*

**Spell Tier Limit**: The highest Tier of spell version a Class learns: the Creature's Tier, or lower for a Class that declares a limit until a set Class Level (Bard, Arcane Trickster). *(configurable)*

## Random Encounter Tables and Spawns

**Random Encounter Table**: A named table the DM rolls to populate an upcoming Combat. Reuses Equipment's Loot Roll Row shape — Guaranteed / Independent Chance / Weighted Choice / Gated Weighted Choice rows with `when` and `as` semantics — but resolves each row to Spawn Refs rather than Item Stacks.

**Spawn Ref**: One instruction inside a Random Encounter Row payload. Names a template Creature and a count; each evaluation produces that many fresh Creature records via Spawn Creature From Template.

**Spell Loadout**: A named pool of spells a template points at. Rolled once when the template is spawned, it gives the spawn the spells of its caster Class, bought or picked under the same rules a player follows.

**Spawned Creature**: A Creature record created by Spawn Creature From Template or Roll Random Encounter. Persistent — round-tripped by Save Creatures — but typically deleted after combat resolves, via Equipment's post-combat loot stub.

**Enemy Template**: A long-lived Creature record tagged `enemy_template`, kept as a source-of-truth for cloning. Templates are never themselves added to a Combat; Spawned Creatures (instances cloned from a template) are.
