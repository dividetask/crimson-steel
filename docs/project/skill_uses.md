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
| Investigation | Search | D&D 5e Investigation (deduction, research) |
| Lore | Every Knowledge; Decipher Script; Speak Language; Forgery (Linguistics); Spellcraft's naming of a Spell (Arcana) | Pathfinder 2e Recall Knowledge |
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
- **Endurance:** a forced march, holding your breath. No Skill is driven by Constitution; whether one should be is under *To rule*.
- **Mounted combat** is not designed.

## Ruled

- **Combat Maneuvers are Athletics, never Martial**, and not a Skill of their own. Each is a Use of its own: grappling, Bull Rush, Disarm, Trip.
- **Steal is Larceny.** It only takes the item; knocking it away is the new **Disarm**, on Athletics. Combat Maneuvers and the rules that named Athletics for them are changed to match.
- **Athletics has no Use for raw force.** Break Free, an Athletics Check in the rules, is under *grappling*.
- **No Feat improves an Attribute Check.**
- **Disarm has no bonus; a Steal takes a −2 penalty** (`Steal Penalty`), taking being harder than knocking away.
- **A Steal is defended with Athletics**, as every Maneuver is.

- **Break Free is Athletics or Acrobatics, whichever is better.** It is under Athletics' *grappling* and Acrobatics' *escaping*.
- **Traps and secret doors.** Perception notices a plain one passively and never works it out. Investigation finds plain and difficult ones and works out how one works, and is never passive. Larceny disables a trap whether or not it is understood.
- **Getting answers.** Persuasion and Intimidate get someone to talk; Investigation's *interrogation* is knowing what to ask and reading more from the answers.
- **Naming a Spell as it is cast** is Lore (Arcana), or the Skill that casts it (*reading magic*).
- **Concentration is a Use**, so Skill Specialization can be taken for it.
- **Forgery is Lore (Linguistics)**, making and spotting. `skills.yaml` (held back) says only *detecting*. Appraisal's *fakes* keeps coin, gems and copied works. Ciphers are Linguistics' too, so Investigation's *deduction* no longer lists them.
- **Cheating at a game is the Game's**, as spotting it is.
- **Evocation covers scrolls**, with wands, potions and other items.
- **Auras:** any creature of Tier 1 or higher senses them, a sixth Use of Perception. Stealth has a Use to hide an aura and Disguise one to falsify it, as [magical_tier_design.md](../common/magical_tier/magical_tier_design.md) already says can be learned.

## To rule

1. **Bonus type by scope, not by source.** Proposed by the author: a bonus on part of a Skill is Focus and one on a whole Skill is Training, whoever gives it. Today Training is what an Ability gives and Focus what a Feat gives. Under it the Rogue's Trapfinding is Focus, and is to read that it counts on Perception and Investigation against traps and secret doors (`talents.yaml`, held back). Two same-type bonuses do not stack, so Trapfinding would no longer add to a Skill Specialization in *sight* or *searching*.
2. **Held's penalty on a Break Free.** Held penalizes Strength checks, so it weighs on Athletics and not on Acrobatics: a held creature good at both would slip free with Acrobatics unpenalized.
3. **Profession** has one list of three Uses for every profession, in place of a list each.
4. **Added Uses:** Evocation's *potions*; Healing's *wounds* and *diagnosis*; Stealth's *concealing*; Intimidate's *facing down*; Investigation's *research*.
5. **Tying up and knots** have no Skill.
6. **A Constitution Skill.** None exists. Options put to the author:
   - **Endurance:** forced marches, holding breath, going without food or sleep, heat and cold, long labor. It takes *Enduring heat or cold* from Survival's *shelter*. Poison, disease and pain stay Constitution saves.
   - **Resilience:** Endurance, and bearing pain as well (torture, working while wounded, holding a drink). Wider, and nearer the save.
   - **No Skill:** endurance is a Constitution Attribute Check, as raw force is a Strength one.
   - The risk in the first two is the one Athletics ran with Strength: a trained Skill doing the work of the Constitution save. The line would be that a save answers something done to you and the Skill is effort you choose to keep up.
