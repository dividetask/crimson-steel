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
- **Endurance by Class:**
  - **Aligned:** Barbarian (its Archetypes take it from it), Fighter, Warrior, Feral, Ranger, Paladin, Serf, Paragon.
  - **Unaligned:** Druid, Cleric, Bard, Rogue.
  - **Opposed:** Wizard, Sorcerer.
- **Cheating at a game is the Game's**, as spotting it is.
- **Evocation covers scrolls**, with wands, potions and other items.
- **Auras:** any creature of Tier 1 or higher senses them, a sixth Use of Perception. Stealth has a Use to hide an aura and Disguise one to falsify it, as [magical_tier_design.md](../common/magical_tier/magical_tier_design.md) already says can be learned.

- **Training and Focus follow what the bonus covers:** the whole Skill is Training, part of it (a Use, a weapon group, a school) is Focus, whoever gives it. The Rogue's Trapfinding is so Focus, on Perception and Investigation against traps and secret doors (`talents.yaml`, held back), and does not add to a Skill Specialization in the same Use.
- **A weapon or shield without proficiency stays a Competency (Training) penalty**, the one exception to that rule, so only the worse of it and the untrained penalty counts.
- **A Skill-bonus Prerequisite counts Competency (Prowess) alone**, never a bonus from a Feat or an Ability.
- **Held does not weigh on a Break Free**, with either Skill. It penalizes every other Strength and Dexterity check.
- **Profession** has one list of three Uses for every profession.
- **The added Uses stand:** Evocation's *potions*; Healing's *wounds* and *diagnosis*; Stealth's *concealing*; Intimidate's *facing down*; Investigation's *research*.
- **A trade that makes goods is a Craft, never a Profession.** A Profession's *plying the trade* never makes an item a Craft makes, so a Skill Specialization in it cannot stand in for one in a Craft.
- **Knock Back and a Trip are defended with Athletics**, a Knock Back as a Bull Rush is. A free Trip after a bite (`trip_bite`) is a Trip like any other.
- **Tying up a pinned creature is Athletics**, under *grappling*, as Pathfinder 1e did with its maneuver bonus. Slipping the ropes is Acrobatics' *escaping*.

## Held-back YAML

Done on `claude/temp-main`: `skills.yaml` has `endurance` (`attribute: con`), Lore (Linguistics) reads "Languages.", Investigation's description has traps, ciphers and forgeries, and Athletics' has no raw force; `creatures_advancement.yaml` makes `endurance` Aligned for `barbarian`, `fighter` and `ranger`, and for `warrior` and `feral`, which share the Fighter's list (the Druid leaves it Unaligned). Skill Specialization offers the Skill's Uses from `skill_uses.yaml` (`Proficiencies::SkillUses`), or a named Use where the Skill is open. Point 6 is not applied: Bard and Rogue list their Unaligned Skills, so Endurance is Aligned for them until it is ruled.

Still to change, as ruled (check each against the line above):

- `skills.yaml`: add `endurance` (`attribute: con`); Lore (Linguistics) reads "Languages." only; Investigation's description gains ciphers and forgeries.
- `conditions_effect_names.yaml`: Held's description names Athletics or Acrobatics, and its penalty leaves Break Free out.
- `modifier_abilities.yaml`: `trip_bite` is a free Trip after a bite that hits, defended with Athletics; its text says "Strength save".
- `skills.yaml`: no entry under `profession_ > defined` may be a trade that makes goods.
- `talents.yaml`: Trapfinding is Focus, on Perception and Investigation.
- `creatures_advancement.yaml`, `endurance` added to:
  - `aligned_proficiencies` of `barbarian`, `fighter`, `warrior`, `feral`, `serf`, `paragon`, and of the Archetypes `ranger` (its parent the Druid is Unaligned) and `paladin` (its parent the Cleric is Unaligned);
  - `unaligned_proficiencies` of `bard` and `rogue`, which list their Unaligned Skills and hold every other Skill Aligned;
  - `opposed_proficiencies` of `wizard` and `sorcerer`.
  - `druid` and `cleric` need nothing: a Skill they do not list is Unaligned.
  - `wizard` and `arcane_trickster` hold the Feat Ritual Casting, bound to `arcana`, from level 1, and `wizard` one bound to `craft_` as well ([feats_design.md](../common/feats/feats_design.md) → *Earning Feats*).
