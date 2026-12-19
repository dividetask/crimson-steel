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
| Appraisal | Appraise; Forgery (spotting one) | This game's sensing of magic in objects |
| Investigation | Search | D&D 5e Investigation (deduction, research) |
| Lore | Every Knowledge; Decipher Script; Speak Language | Pathfinder 2e Recall Knowledge |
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

- **Raw force:** forcing a door, lifting a gate, dragging a load. It is a Strength Attribute Check, not Athletics. The Attribute Check is on the sheet and in the code but has no rule text in `docs/common/`.
- **Tying up and knots** (3.5 Use Rope).
- **Making a forgery** (3.5 Forgery). Spotting one is Appraisal's.
- **Endurance:** a forced march, holding your breath. The other games use Constitution, not a skill.
- **Cheating at a game.** Spotting it is the Game's.
- **Mounted combat** is not designed.

## Ruled

- **Combat Maneuvers are Athletics, never Martial**, and not a Skill of their own. Each is a Use of its own: grappling, Bull Rush, Disarm, Trip.
- **Steal is Larceny.** It only takes the item; knocking it away is the new **Disarm**, on Athletics. Combat Maneuvers and the rules that named Athletics for them are changed to match.
- **Athletics has no Use for raw force.** Break Free, an Athletics Check in the rules, is under *grappling*.

## To rule

1. **Attribute Checks and specialization.** Whether a Feat should improve an Attribute Check, and whether that is Skill Specialization of one Skill per Attribute or a Feat of its own. Constitution has no Skill.
2. **Disarm keeps the +2** that knocking an item away had under Steal (`Disarm Bonus`).
3. **A Steal is resisted with Athletics**, as every Maneuver is: the target keeps its grip.
4. **Breaking a hold.** Break Free is Athletics; Acrobatics keeps bonds, nets and tight spaces. The Skill list still says Acrobatics slips grapples.
5. **Noticing or searching.** Perception notices a trap or a secret door at a glance; Investigation searches by hand and works out how it opens. Which one finds it when both could is the DM's.
6. **Auras** are a sixth Use of Perception, usable only with an ability that senses them (Trapfinding, See Injury).
7. **Getting answers from someone** is three Uses by method: Investigation's interrogation (questions), Intimidate's coercion (threats), Persuasion's gathering information (talk).
8. **Naming a Spell as it is cast** is the casting Skill's *reading magic*; Lore (Arcana) knows magical traditions and beasts.
9. **Concentration** is a Use, so Skill Specialization can be taken for it.
10. **Profession** has one list of three Uses for every profession, in place of a list each.
11. **Evocation** gained *potions*; **Healing** gained *wounds* and *diagnosis*; **Stealth** gained *concealing*; **Intimidate** gained *facing down*; **Investigation** gained *research*.
