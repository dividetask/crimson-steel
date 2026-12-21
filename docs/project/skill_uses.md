# Skill Uses: sources and open rulings

Every Skill's Uses are in `docs/common/proficiencies/skill_uses.yaml`; the rules
are [Proficiencies → Skill Uses](../common/proficiencies/proficiencies_design.md).
This page records where the Uses came from and what the author has still to
rule. Nothing reads the catalog yet.

**Not on `main`.** The catalog follows the newer Skill list (Larceny, Lore,
Handle Animal, Druidic). `main`'s `skills.yaml` is the older list until the
newer one is brought with its code ([docs_review.md](docs_review.md)).

## Where the Uses came from

D&D 3.5 had the most skills; Pathfinder 1e and D&D 5e folded many together, as
this game does. A 3.5 skill folded into one of ours became a Use of it, and
Pathfinder 2e's named skill actions supplied the common checks. All wording is
our own.

| Skill | 3.5 skills it takes in | Also drawn on |
|---|---|---|
| Athletics | Climb, Jump, Swim | Pathfinder 2e Athletics (Grapple, Shove, Trip, Disarm); this game's Combat Maneuvers |
| Acrobatics | Balance, Tumble, Escape Artist | Pathfinder 1e Fly; Pathfinder 2e Squeeze |
| Larceny | Open Lock, Disable Device, Sleight of Hand | Pathfinder 2e Thievery (Steal) |
| Stealth | Hide, Move Silently | Pathfinder 2e Conceal an Object, Avoid Notice |
| Martial | Base attack bonus | — |
| Appraisal | Appraise | This game's sensing of magic in objects |
| Investigation | Search; Forgery; Decipher Script (ciphers) | D&D 5e Investigation (deduction, research) |
| Endurance | Constitution checks; the Endurance feat | D&D 4e Endurance |
| Lore | Every Knowledge; Decipher Script (languages); Speak Language; Spellcraft's naming of a Spell (Arcana) | Pathfinder 2e Recall Knowledge |
| Magical Skills | Spellcraft, Concentration | Pathfinder 2e Identify Magic |
| Evocation | Use Magic Device | — |
| Healing | Heal | Pathfinder 2e Medicine (Treat Wounds); D&D 5e Medicine (diagnosis) |
| Perception | Spot, Listen | One Use per sense |
| Sense Motive | Sense Motive | D&D 5e Insight |
| Survival | Survival, with the Track feat | Pathfinder 2e Sense Direction, Subsist, Cover Tracks |
| Deception | Bluff | Pathfinder 2e Create a Diversion, Feint |
| Disguise | Disguise | Pathfinder 2e Impersonate |
| Intimidate | Intimidate | Pathfinder 2e Coerce, Demoralize |
| Persuasion | Diplomacy, Gather Information | Pathfinder 2e Make an Impression, Request |
| Handle Animal | Handle Animal, Ride | Pathfinder 2e Command an Animal |
| Craft, Perform, Profession | The same | Pathfinder 2e Repair, Earn Income |
| Game | — | D&D 5e gaming sets |

## No Skill covers these

- **Raw force:** forcing a door, lifting a gate, dragging a load. It is a Strength Attribute Check, not Athletics ([Proficiencies → Attribute Checks](../common/proficiencies/proficiencies_design.md)).
- **Tying up and knots** (3.5 Use Rope).
- **Mounted combat** is not designed.

## Ruled

- **Combat Maneuvers are Athletics, never Martial**, and not a Skill of their own. Each is a Use of its own: grappling, Bull Rush, Disarm, Trip.
- **Steal is Larceny.** It only takes the item; knocking it away is the new **Disarm**, on Athletics. Combat Maneuvers and the rules that named Athletics for them are changed to match.
- **Athletics has no Use for raw force.** Break Free, an Athletics Check in the rules, is under *grappling*.
- **No Feat improves an Attribute Check.**
- **Neither Disarm nor Steal has a modifier.** A Steal makes the item fall; on a Critical the attacker may catch it in a free hand (author, 2026-12-21; the −2 Steal Penalty is gone).
- **A Steal is defended with Athletics**, as every Maneuver is.

- **Break Free is Athletics or Acrobatics, whichever is better.** It is under Athletics' *grappling* and Acrobatics' *escaping*.
- **Traps and secret doors.** Perception notices a plain one passively and never works it out. Investigation finds plain and difficult ones and works out how one works, and is never passive. Larceny disables a trap whether or not it is understood.
- **Getting answers.** Persuasion and Intimidate get someone to talk; Investigation's *interrogation* is knowing what to ask and reading more from the answers.
- **Naming a Spell as it is cast** is Lore (Arcana), or the Skill that casts it (*reading magic*).
- **Concentration is a Use**, so Skill Specialization can be taken for it.
- **Ciphers and forgeries are Investigation's**, made and caught, under its Use *documents*. Lore (Linguistics) keeps languages; Appraisal's *fakes* keeps coin, gems and copied works.
- **Endurance is a Skill**, driven by Constitution: marching, breath, privation, exposure, labor. *Enduring heat or cold* left Survival's *shelter*. Poison, disease and pain stay Constitution saves.
- **Endurance by Class:** Aligned for Barbarian, Fighter and Ranger; Unaligned for Druid.
- **Cheating at a game is the Game's**, as spotting it is.
- **Evocation covers scrolls**, with wands, potions and other items.
- **Auras:** any creature of Tier 1 or higher senses them, a sixth Use of Perception. Stealth has a Use to hide an aura and Disguise one to falsify it, as [magical_tier_design.md](../common/magical_tier/magical_tier_design.md) already says can be learned.

## To rule

1. **Bonus type by scope, not by source.** Proposed by the author: a bonus on part of a Skill is Focus and one on a whole Skill is Training, whoever gives it. Today Training is what an Ability gives and Focus what a Feat gives. Under it the Rogue's Trapfinding is Focus, and is to read that it counts on Perception and Investigation against traps and secret doors (`talents.yaml`, held back). Two same-type bonuses do not stack, so Trapfinding would no longer add to a Skill Specialization in *sight* or *searching*.
2. **Held's penalty on a Break Free.** Held penalizes Strength checks, so it weighs on Athletics and not on Acrobatics: a held creature good at both would slip free with Acrobatics unpenalized.
3. **Profession** has one list of three Uses for every profession, in place of a list each.
4. **Added Uses:** Evocation's *potions*; Healing's *wounds* and *diagnosis*; Stealth's *concealing*; Intimidate's *facing down*; Investigation's *research*.
5. **Tying up and knots** have no Skill.
6. **Endurance for the other Classes.** Proposed:
   - **Aligned:** Warrior and Feral (they share the Fighter's list), Paladin (marching in armor), Serf (labor), Paragon (its list already has Athletics and Survival).
   - **Unaligned:** Cleric, Wizard and Sorcerer, by not listing it.
   - **Bard and Rogue** list their Unaligned Skills, so Endurance is Aligned for them unless it is added to that list. Proposed: add it.
   - Barbarian's Archetypes take it from the Barbarian. The Ranger is an Archetype of the Druid, so it names Endurance itself.

## Held-back YAML

Done on `claude/temp-main`: `skills.yaml` has `endurance` (`attribute: con`), Lore (Linguistics) reads "Languages.", Investigation's description has traps, ciphers and forgeries, and Athletics' has no raw force; `creatures_advancement.yaml` makes `endurance` Aligned for `barbarian`, `fighter` and `ranger`, and for `warrior` and `feral`, which share the Fighter's list (the Druid leaves it Unaligned). Skill Specialization offers the Skill's Uses from `skill_uses.yaml` (`Proficiencies::SkillUses`), or a named Use where the Skill is open. Point 6 is not applied: Bard and Rogue list their Unaligned Skills, so Endurance is Aligned for them until it is ruled.
