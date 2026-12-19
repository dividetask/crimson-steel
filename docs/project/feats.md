# Feats

Where Feats are chosen and shown in Crimson Steel. The rules are
[feats_design.md](../common/feats/feats_design.md); the Feats themselves are
[feats.yaml](../common/feats/feats.yaml) and the lists
[feat_lists.yaml](../common/feats/feat_lists.yaml).

## Who chooses

- **The DM** fills the Feat Slots of any Creature the Character Sheets page
  manages, from the **Feats** section below its sheet, and removes a Feat
  there (its Slot opens again).
- **A player** fills the Slots of their own character as they level up in
  the app ([level_up.md](level_up.md)): every open Slot, after each level.

A Slot is there as soon as it is earned: a Race's at creation, a Class's at
its level, a Skill's with its ranks. One the DM's level opens waits in the
Feats section.

## The section

It lists the Feats held, each with where its Slot came from and, when its
Prerequisites are no longer met, what it requires. Then it asks for each open
Slot in turn, one Feat at a time, never which Slot to fill (author,
2026-12-16): which Feat — only the Feats the character could take now, each
with its text below the list — and the Feat's Choice. The question and the
level-up title name the kind of Feat being taken: `Arcana Feat`, `Perform
(Sing) Feat`, a Class Slot with its Class (`Invocation Feat (Cleric)`), a Race
Slot by its list (`Human Bonus Feat`), with `· N Feats left` while more are
open. A Slot whose list has no Feat to take (Gnome, Halfling; healing, until a
Ritual Magic Feat is written) is not shown. The Cleric's level 2 Feat is an
Invocation Feat: Magical and Ritual Magic Feats, bound to Invocation.

## On the sheet

A Feat is listed among the Abilities as `Feat: <name> (<choice>)` with its
text; a Spell it teaches is listed with the character's Spells and cast as any
spell-like ability. A Magical Feat starts its text with the Skill it works
with — the Skill whose Slot it came from, or its Class's: `Invocation spells
only.` A Player Character with a Slot to fill has a
**N Remaining Feats** line (*1 Remaining Feat*) saying where from. The app shows
the same lines on its Sheet tab, as it reads the same Abilities, with that one
in red.

## Routes

| Route | Who | Does |
|---|---|---|
| `GET /character-sheets` with `creature_id` and `ft[]` | The DM | Asks the next question. |
| `POST /character-sheets/feat` | The DM | Takes the Feat the answers add up to. |
| `POST /character-sheets/feat/remove` | The DM | `creature_id` and `index`: takes that Feat off. |

## What a Feat does

A Feat is computed when its entry in [feats.yaml](../common/feats/feats.yaml)
carries `effects`, `grants` or `grants_choice`
([feats_design.md](../common/feats/feats_design.md) → *Effects*). Every other
Feat is its text: the DM and the player apply it.

**Computed** (author, 2026-12-10):

| Feat | Where it shows |
|---|---|
| Agile | Combat Pool, on the sheet (with its line in the pool's math) and in combat. |
| Toughness | Damage Resilience, on the sheet and against every hit. |
| Prodigy | The two Attributes, everywhere they are read. |
| Skilled | The Skill is trained: it gains ranks and is listed with the Skills. |
| Fleet of Foot | Speed 35. |
| Dodge | The Dodge row of the sheet and the Dodge a target is offered roll with martial ranks when those are the higher. |
| Improved Initiative | Applied when Initiative is rolled. A typed-in Initiative is left as typed. |
| Saturation Resistance | The toxicity of a potion or oil, where it is shown and when it is drunk. Spells impose no toxicity yet. |
| Extended Health | Temporary hit points from a Spell last twice as long on the holder. |
| Rapid Shot | Drawing ammunition costs no Combat Pool dice. |
| School Specialization | +1 Competency (Focus) on the casting roll and the Spell's damage, for the school or subschool chosen; +1 more for each copy of the same school, up to the Tier (at least 1). |
| Shield Focus | +1 Competency on a Block; +1 Damage Resilience against a hit the Block did not stop. |
| Intuitive Caster | Offers the Spells of the Skill it is taken with, up to half its Competency bonus; the Spell is cast as a spell-like ability. |
| Signature Spell | Offers only Spells of a school held with School Specialization once per Tier of the Spell (at least once), for one Bound Skill. The halved mana cost is its text: the cost shown is not halved yet. |
| Blind Fight | A blind attacker rerolls each Ace of its attack roll instead of each Success. |
| Armor Proficiency | One more Armor category worn without its penalty (below). |
| Power Attack | A **Power Attack** step in the DM's Attack builder, after the weapon and dice: hold back 1 or more of the dice paid for, +2 damage each. The attack costs the same. Melee only. |
| Quarter Blood, Magical Training, Dwarven Magic, Fey Magic, Arcane Training, Elven Study, Drow Heritage | The trait or Spell they give. |

**Weapon Feats** (author, 2026-12-19) — Weapon Specialization: +1 Focus on
every check with the group (attacks and parries), +1 more per copy up to the
Tier. Weapon Proficiency: proficiency with a group or one weapon. Its "weapons of a race"
and "one exotic weapon" are not defined yet.

**Its text only**, with what each waits on:

- **An option on the attack** — Focused Shot, Charged Strike,
  Feint, Knock Back, Trip, Sunder, Grab, Cleave, Riposte, Trap Weapon,
  Defensive Fighting, Parry Allies, Shield Ally, Deflect Arrow, Duel Wielding,
  Multiattack: each needs its own step in the attack, on the page and in the
  app.
- **Attacks of opportunity, reach, 5-foot steps and range** — Follow Up
  Strike, Mage Slayer, Ranged Mobility, Vicious Stomp, Reach Mastery, Close
  Quarters Archery, Longshot, Precise Throw: a Move has no distance and
  nothing provokes.
- **Metamagic and the Concentration Check** — Delayed, Enlarge, Elemental,
  Extend, Selective, Social, Silent, Still and Quicken Spell, Spell
  Perfection, Uncanny Concentration, Hidden Spell, Spell Bluff: casting has no
  components, no concentration action and no Concentration Check.
- **Practiced Caster** — removing a failure from a skill check.
- **Familiars and spirits** — Familiar, Spirit Trapper, Bridled Spirit.
- **Envoy** teaches Comprehend Languages, which is not in the spell catalog.
- **Dwarven Magic** offers every Tier 1 Spell: Spells carry no earth
  descriptor.
- **Superior Low Light, Rock Runner** — sight and terrain are the DM's.

## Proficiency with Armor and weapons

The rule is [equipment_design.md](../common/equipment/equipment_design.md) →
*Armor and Weapon Proficiency* (author, 2026-12-10):

- **Armor worn without proficiency** (author, 2026-12-19): a Circumstance
  penalty by its category — Light −1, Medium −2, Heavy −4
  (`equipment_config.yaml` → `Non-Proficient Armor Penalty`) — on every check
  and every Saving Throw, the Dodge included. It is part of the roll's
  Competency wherever that is shown; the sheet's math names it `Armor without
  proficiency`.
- **A weapon wielded without proficiency:** −2 Competency (Training) on its attacks and
  parries, and — as the martial Competency is also the weapon's bonus damage —
  on its damage.
- **A shield** is treated as a weapon (author, 2026-12-19): without
  proficiency, −2 Competency (Training) on its Blocks and nothing else.
- What a Creature is proficient with is what its Classes list in
  [class_descriptions.yaml](../common/creatures/class_descriptions.yaml). A
  Creature with no Class, or with a Class that lists nothing (a monster, an
  NPC Class), is proficient with everything.

**Weapon groups** (2026-12-16): the eleven weapon skills of the rules repo's
`SKILLS.md`, with weapons assigned, in
[equipment_config.yaml](../common/equipment/equipment_config.yaml) → `Weapon
Groups`.

## Not built

- **Choosing a Feat in the app**, outside a level-up. The app shows Feats;
  the DM chooses one on the sheet.
- **Temporary Feats**, and the Skill-bonus check when a Feat is used on a
  Spell.
- **Ritual Magic Feats.** The list, the healing Slot and `skill: ritual`
  are there; no such Feat is written.
- **Power Attack in the app.** A player says how many dice to hold back; the
  DM picks it in the Attack builder.
- **Weapon Proficiency's other choices.** Its text also offers the weapons of a
  Race and a single exotic weapon; neither is defined.
- **A Skill's Feat applied to its Spells.** A Magical Feat that is computed
  (School Specialization) counts only for Spells cast with its Skill. The Feats that
  are their text are the DM's to hold to their Skill.

## Skill Specialization (planned, author 2026-12-19)

**Skill Specialization** (was Skill Focus): each copy names one part of its
Skill and is to give a +1 Competency (Focus) bonus on checks with that part,
as Weapon Specialization does for a weapon group. Martial has none (Weapon
Specialization is its own). Competency (Focus) bonuses and penalties apply to
a part of a Skill only: an Affliction's penalty is Focus, as it counts only
against that Affliction; a penalty on a whole Skill (untrained, a weapon or
shield without proficiency) is Training.

For now it can be taken, with its part typed in, and changes no roll. Like
Weapon Specialization it is held up to the Tier (at least once) for one part.

| Skill | Parts |
|---|---|
| Athletics | Jumping · Swimming · Climbing · Grappling · each combat maneuver |
| Acrobatics | Balancing · Tumbling · Escaping bonds and grapples · Falling · Flying |
| Larceny | Locks · Traps · Sleight of hand · Sabotage (rigging something to fail) |
| Appraisal | Each Craft's goods · Forgeries |
| Perception | Sight · Hearing · Smell · Taste · Feeling |
| Sense Motive | Spotting lies · Reading mood · Spotting charm or compulsion · Anticipating feints · Sizing people up |
| Survival | Tracking · Foraging and hunting · Navigation · Shelter and weather |
| Deception | Lying · Feinting in combat · Hidden messages · Distraction and feigning weakness or strength |
| Disguise | Impersonating a person · Hiding your identity · Posing as another race · Posing as another station or trade |
| Handle Animal | Riding · Training · Calming wild animals |
| Healing | First aid and stabilizing · Poisons · Diseases · Long-term care · Healing rituals and drinking potions |
| Craft | One item, chosen: longswords, arrows, wagons, acid flasks… |
| Game (dice, cards, board, verbal) | One game, chosen: poker, chess, draughts, tafl, knucklebones, riddles… |
| Arcana, Restricted Magic, Druidic, Invocation | One spell school (School Specialization) · Rituals |
| Evocation | One spell school · Wands · Scrolls · Other magic items |

Proposed, not yet confirmed: Stealth (Hiding · Moving silently · Shadowing
someone · Staying hidden after an attack), Investigation (Searching a place ·
Bodies and causes of death · Research · Codes and ciphers · Deduction),
Intimidate (Interrogation · Demoralizing foes · Coercion · Cowing crowds),
Persuasion (Haggling and negotiation · Diplomacy · Rallying and inspiring ·
Courtly etiquette), Lore (one subject within the field), Profession (one
task of the trade), Perform (one style or repertoire · Spellcasting through
it · Crowds).
