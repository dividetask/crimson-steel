# Thread log

- **Branch:** `claude/temp-main`
- **Session:** `session_013XLu2YW93xwrFib2tBNn7v`

## 1. Review the Compendium chapter by chapter (2026-12-20)

**Asked:** review the Compendium chapter by chapter; it should read like a
tabletop game Player's Manual.

**Done:** rendered each chapter's player text; reviewed the book's order and
Chapter 1 (Magical Tier). No edits yet.

**Open:** the author decides the book's order, what leaves the player's manual
(the "For the DM" sections, the app-feature chapters), and how Chapter 1 is
rewritten.

## 2. Draft the rewrite in a document: Contents and Chapter 1 (2026-12-20)

**Asked:** make a "compendium rewrite" document to rewrite the Compendium in,
to be moved into the Compendium when done; start with the Table of Contents
and the first chapter, pasted in chat for review.

**Done:** made the Claude Doc *Compendium Rewrite*
(https://claude.ai/artifact/LKEaG8xEZpNAB7cJgVsZ82) with:
- **Contents:** 11 chapters (Introduction, Dice, Checks, Characters, Skills,
  Feats, Equipment, Combat with Maneuvers folded in, Conditions, Magic and
  Abilities, Time), then Spells, Classes and Glossary, then an appendix
  "Using the App" (Map, Chronicle). The "For the DM" sections are left out.
- **Chapter 1: Introduction:** what the game is, what you need, how play works,
  Tier (auras via Perception and Stealth, a Tier/level/turns table), how to
  read the book. Magic Toxicity and Attributes leave Chapter 1 (to Conditions
  and Characters).

**Open:** the author's review of both; where Map/Chronicle and the DM sections
go; whether Scrolls add Magic Toxicity (Ch 4 says yes, Ch 11 says no).

## 3. A Dungeon Master's Guide document; Chapter 1 edits (2026-12-20)

**Asked:** make a second document, the Dungeon Master's Guide, for the DM-only
material (overlap with the Player's Manual is expected); keep working on the
Player's Manual first. The author won't review the Contents: update it when a
chapter's content calls for it. Chapter 1 edits: is "Character" capitalized;
the DM "decides how the rules apply" (cut "when a moment is unusual"); new
text on followers and familiars, no win or loss but character death and party
wipes, cooperative storytelling and the DM's role; d10s optional, playable
with paper sheets; "How play works" steps reworded (combat turn order, the
tablet works out success); Tier 0 explained as an average of 0.5.

**Done:**
- Claude Doc *Dungeon Master's Guide*
  (https://claude.ai/artifact/Swvb35p4hKaYuPbPeUbKUn), with a Contents of the
  DM material the Compendium already holds (running the game, Creatures,
  running a fight, adjudicating magic, treasure and trade).
- Chapter 1 edited as asked, lightly reworded for grammar. "character" is
  lower case (an ordinary word, not a Glossary term); "Creature" stays
  capitalized (a Glossary term). The DM's Roll approval line and the separate
  combat paragraph are gone (step 2 now covers Rounds and Initiative).

**Open:** the author confirms the capitalization rule.

## 4. Terms in colour, not capitals (2026-12-20)

**Asked:** don't capitalize game terms; colour them to mark them as terms.
Show Chapter 1 with the changes.

**Done:** Chapter 1 in *Compendium Rewrite* rewritten with lower-case terms,
each coloured teal (dungeon master, party wipe, roll, d10s, rounds, creature,
initiative, check, tier, aura, perception, stealth, attributes, hit points,
mana, magic toxicity). "How to read this book" now says a word in this colour
is a game term. Sentences that used "round" or "roll" as ordinary words were
reworded ("at one table", "throw the dice", "drop the fraction").

**Open:** the Compendium has no term colour yet; moving the text in needs a
way to mark a term in the markdown and a style for it on the page and the app.

## 5. Chapter 1: worlds, aura disguise, what tier gives (2026-12-20)

**Asked:** "The worlds of the game are saturated with magic" (Crimson Steel is
the game, not the world); an aura is hidden with stealth and disguised as
another tier with disguise; tier also gives less damage from lower-tier
attackers and more effective attacks and spells against lower-tier creatures;
"Other creatures advance at different rates."

**Done:** all four in Chapter 1 of *Compendium Rewrite*, terms coloured.

**Open:** disguise has no aura use in `skill_uses.yaml` yet (only stealth
lists one); add it when Skills (Chapter 5) is rewritten.

## 6. Chapter 2: Dice (2026-12-20)

**Asked:** "worlds" (plural) is intended; write the next chapter.

**Done:** Chapter 2 (Dice) in *Compendium Rewrite*, from
`dice_resolution_design.md` and the Bonus Types table of
`abilities_design.md`: a roll's parts and order (a numbered list instead of
the Mermaid chart), reading a die (with the tablet's die colours), bonuses
and penalties with the bonus-type table (moved here from Magic), the TN
limits and starting value, counting the DoIS, success/failure/fumble, rerolls
(luck) and nudges (providence). Terms lower case and teal. Criticals move to
Chapter 3 (they need a check's degree of success); Contents updated.

**Open:** a die's "success"/"failure" and a roll's success/failure share
words; the author decides whether to rename one.

## 7. Chapter 2 edits (2026-12-21)

**Asked:** Chapter 2 edits: the intro says it covers one creature rolling
(not several together or against each other); the dice count also comes from
how much attention the character can spare; the TN is the minimum a die must
reach, starting at the base; the outcome list names critical success,
success, failure and fumble (criticals back in Chapter 2); drop the
"each step sees only" paragraph, the tablet die-colour paragraph and the
neutral/success fluff; an ace is +2 by default but sometimes more. The
documents must not write config numbers (6, 10): they reference the YAML as
`{{Config Key}}`. "There is no training bonus; it's circumstance (training)".
From now on, apply the changes, restate open questions and share the draft
without asking whether to go on.

**Done:** Chapter 2 rewritten in *Compendium Rewrite* with every config
number as a `{{Config Key}}` (Chapter 1's tier table too); terms recoloured;
Contents updated ("The outcome", Criticals removed from Chapter 3).

**Open:** the rule files call it competency (training), so the draft says
that, not circumstance (training): the author decides. The worked examples
still need literal numbers ("six dice", "TN 6"). Whether "attention your
character can spare" points to a chapter (combat pool).

## 8. Chapter 2 parts, net successes; merge practical-clarke (2026-12-21)

**Asked:** drop the "A roll, start to finish" heading; the parts list gains
starting successes and starting failures (dice not thrown, set to a success
or a failure), rerolls (once per die, the second roll stands; can let you
reroll a failure or force an ace or success to be rerolled) and nudges (move
a single die by a set amount). Remove where competency (training) and
(focus) come from: training covers every check of a type, focus part of one
(e.g. sight-based perception). The total is the roll's net successes; the
author thinks the DoIS term may go. Answers: it is competency (training);
the example's literal numbers are fine; "attention to spare" is the combat
pool (throwing fewer dice); not "botch"; pull the other branch's changes;
Scrolls add no toxicity; finish the Player's Manual before the DM's Guide.

**Done:** Chapter 2 edited and recoloured in *Compendium Rewrite* (starting
successes/failures replace the starting value; net successes replace DoIS in
the chapter; Contents updated). Merged `claude/practical-clarke-cb6hte`:
Steal keeps this branch's rule (falls to the ground, caught on a Critical),
its player text now in the Combat chapter; `conditions_explainer.md` stays
deleted; open items and skill uses keep both sides. Compendium and feat specs
updated for the renumbered chapters and the Ritual Casting Feat. Scrolls
already add no toxicity in the docs.

**Open:** a major nudge shifts every die, but the parts list says a single
die. The die result "failure" still shares its name with a failed roll.

## 9. Chapter 2 wording, flops (2026-12-21)

**Asked:** "in combat you may choose to throw fewer dice"; new bonus-type
descriptions (training: every aspect of a skill; focus: a specific part,
such as sight-based perception; circumstance: fog, uneven terrain, being
distracted; inherent: tier lets body or mind do supernatural feats;
ascendancy: an unfair advantage against lower-tier creatures; racial:
longer legs, tougher skin, natural fortitude); drop the guidance sentence;
a critical success or fumble may carry extra effects from spells or
abilities, and the DM may add a boon or a disaster; ignoring failures is
uncommon and only when a spell or ability says so; major good luck rerolls
all non-successes and "minor good luck" rerolls all failures (names to be
checked); a nudge can also come from wandering spirits; a die's 1 is a
**flop**; a major nudge shifts every die and is exceedingly rare.

**Done:** all of it in Chapter 2 of *Compendium Rewrite*, recoloured. A die's
failure is now a flop everywhere in the chapter (a roll still fails).

**Open:** the docs name neither "major" nor "minor" good luck: the engine has
a max good-luck reroll (every non-success) and a separate reroll of 1s,
written for now as "a rarer effect rerolls every flop". Whether "starting
failures" become "starting flops".

## 10. Major and minor luck, starting flops (2026-12-21)

**Asked:** rerolls are always luck: the reroll of every flop is **minor
luck**, beside **major luck** (every non-success). Starting failures are
**starting flops**. Asked whether die successes should be renamed too.

**Done:** Chapter 2 of *Compendium Rewrite* says major luck, minor luck and
starting flops.

**Open:** whether a die's success gets its own name (answered in chat with a
recommendation; the author decides). The engine keeps the reroll of 1s apart
from luck (`floor_reroll`) and can reroll only some of them.

## 11. Keep successes; Chapter 3, Checks (2026-12-21)

**Asked:** keep "success" as a die's name, and go on to the next chapter.

**Done:** Chapter 3 (Checks) written in *Compendium Rewrite*, terms
coloured: sides and the primary roller, kinds of check, bonuses crossing
sides, ascendancy, degree of success, who goes first. Contents updated.

**Open:** whether "degree of success" / "degree of failure" keep their
names; that opposed skill checks get no ascendancy; the "who goes first"
order; the save-fumble exception. The engine's reroll of 1s is not luck and
can be partial; the code and docs still say DoIS.

## 12. Chapter 3 restructured (2026-12-21)

**Asked:** a check is made of one or more rolls; cut the "most checks" lines,
the "Sides and the primary roller" heading and the opposing-side line. The
primary roller is the creature making the check, and success is judged from
their side; drop "comes first" and the lead opposing roll. Every other roll
is an assisting or opposing roll: its own TN, never starting successes or
flops, its net successes added to (or taken from) the primary roll's;
opposing rolls also put their bonuses and penalties, inverted, on the primary
roll. Kinds of check as one section per roll, not a table; attack rolls can
be individual. Remove "degree of success" as a term.

**Done:** Chapter 3 of *Compendium Rewrite* rewritten that way: the result,
bonuses from opposing rolls, ascendancy, skill checks, saving throws, attack
rolls, who goes first. Terms recoloured; Contents updated.

**Open:** whether the primary roll's bonuses still invert onto opposing rolls
(the engine does both ways, and ascendancy reads it); opposing rolls in
opposed skill checks losing starting successes (the engine keeps them);
whether "Who goes first" stays; what replaces "degree of failure" where damage
grows with it.

## 13. Chapter 3 answers; Chapters 4–11 drafted (2026-12-21)

**Asked:** (1) bonuses cross both ways: the primary roll affects every other
roll and every other roll affects it. (2) Opposed checks have two primary
rolls, both with starting successes and flops; one succeeds on a net of two
successes, otherwise a tie with no result; critical successes and fumbles still
happen and are largely the DM's call. (3) There is no "who goes first"; dice
are often all rolled at once. (4) No degree of success or failure, only net
successes. (5) A fumble comes from the check's net successes, not the count of
1s, so a creature can roll well and still fumble. Then: generate every
remaining chapter for one review.

**Done:** Chapter 3 rewritten to match (sections: the result, bonuses cross
over, ascendancy, skill checks, opposed checks, saving throws, attack rolls);
the save-fumble exception and "Who goes first" removed. Chapters 4–11
(characters, skills, feats, equipment, combat, conditions, magic and
abilities, time and the calendar) drafted from the design docs and added to
*Compendium Rewrite*, terms coloured, Contents updated. DM-only material was
noted for the *Dungeon Master's Guide*.

**Open:** each chapter's questions, sent in chat for the author's review:
among them the dodge exception to crossing bonuses, maneuvers as opposed
checks, the save-fumble code (`save_fumbled?`) disagreeing with Chapter 3,
scroll toxicity, weapon "speed" vs movement speed, the toxicity spiral, and
feat texts still using retired terms.

## 14. Chapters 1–4 review (2026-12-21)

**Asked:** the author chose to edit the Claude Doc directly rather than a repo
file. Chapter 1: their own "What you need", "How the game works" and "Seeing
tier" text; drop "How to read this book". Chapter 2: competency (training) →
competency (general); the counting example showed flop twice; rerolls come
before nudges, once per die, keeping the reroll. Chapter 3: assisting rolls
keep their bonuses and penalties; "a check with only one creature rolling is
an individual check"; the new fumble sentence; no rolling door; the
crossing example with final TNs; inherent bonuses count on every check, and
ascendancy never on an individual check; the ascendancy example with Carol
casting a deflecting spell and every TN shown; a maneuver has one primary
roll, unlike a bluff's two; skills can stand in for saves (a bull rush allows
an athletics save); the save paragraph reworded; attack rolls reworded.
Chapter 4: rebuild it in the tablet's order (race, class, attributes,
skills), one section per class with an advancement table and its archetypes,
the author's text for gaining a level, tier and skill ranks, no fluff, hit
points apart from speed, organized like Pathfinder and D&D.

**Done:** all of it in *Compendium Rewrite*. The term-colour and fraction
notes moved to the Contents intro. The ascendancy example uses literal TNs
(base TN 8, ascendancy 2), since the config substitution can't combine two
keys. Chapter 4 rewritten from scratch; its step list was dropped as asked.

**Open:** the code lets an assisting roll's bonuses cross to the lead
opposing roll and applies ascendancy to an affliction save (an individual
check); Chapter 8 still writes maneuvers as opposed checks; Chapter 4's data
questions (Fighter perception, arcana, the tier example, hand-written table
numbers, tables to level 20, the Druid's one archetype, deities shown).

## 15. Answers on Chapters 3–4 (2026-12-21)

**Asked:** documents only for now; another thread implements the changes
afterwards. Ascendancy applies to every check where there is an inherent
penalty. Combat maneuvers have the attacker as the primary roller, unlike
opposed checks, which have two. The tier example should label its bonuses:
at tier 2 every attribute's inherent bonus is at least +2 (one more than at
tier 1), and +4 or +5 on chosen attributes; don't say every attribute rises
by 1. The server generates the class tables; they stop at level 5. The Druid
has more archetypes from a recent push. List only the two selectable gods.

**Done:** Chapter 3: ascendancy now applies wherever another creature's
inherent bonus counts against you, including a save against its poison or
affliction when nothing rolls; a creature that only resists is not a primary
roller; against a combat maneuver the save is an opposing roll. Chapter 8's
combat maneuvers rewritten the same way (the target's athletics is a
reaction from its combat pool). Chapter 4: the tier example relabelled; the
eight class tables replaced by `{{class table: <class> | levels: 1-5}}`;
Domain Druid and Weredruid (from `docs/project/pending_approval.md`) added
beside Ranger.

**For the implementing thread:** the `{{class table: …}}` directive (Level,
martial ranks, good and poor save ranks, features, spell points); an
assisting roll's bonuses must not cross to the lead opposing roll; the
Fighter's (and Barbarian's) perception should not be aligned.

**Open:** whether the rest of the pending Druid (saves, mana, Wild Kinship,
Ranger as its own class) replaces the live one in Chapter 4.

## 16. Druid: the pending design, in part (2026-12-21)

**Asked:** first, to give both values in the Druid comparison, not only the
pending ones. Then: 2 mana per level, 4 for the Domain Druid; the Druid knows
every druidic spell; it gains the new features as descriptions only, not
implemented; it keeps all the archetypes (Ranger, Domain Druid, Weredruid).

**Done:** the live and pending Druid compared value by value in chat (good
saves were already Intelligence and Wisdom in both). In Chapter 4: Wild
Kinship and Favored Terrain described under the Druid's features; handle
animal added to its aligned skills; the Domain Druid's mana now a
`{{… domain_druid > mana_per_level}}` reference.

**For the implementing thread:** `druid > mana_per_level` becomes 2 and
`domain_druid` (4 mana, one Cleric domain, animal companion at class level
4) and `weredruid` (aligned martial, Hybrid Form at class level 4) are
added; Ranger stays a Druid archetype; handle animal becomes aligned for
the Druid. Wild Kinship, Favored Terrain, the companion and Hybrid Form are
described only and need no code yet.

## 17. Handle animal confirmed (2026-12-21)

**Asked:** handle animal is aligned for the Druid. **Done:** nothing to
change; Chapter 4 already lists it. The implementing thread adds it to the
Druid's `aligned_proficiencies`.

## 18. Chapter 4 edits; Chapters 1–4 approved (2026-12-21)

**Asked:** after a last round of Chapter 4 edits, Chapters 1–4 are approved;
move them to the live Compendium. The edits: each race as its own section
(an italic description, then bullets: size and speed, attribute
adjustments, its feat list, each racial ability with its description, its
subraces); class skills referenced from the YAML, as they change; base and
effective attributes reworded, no minimum attribute score; a simpler skills
example (a magic item's extra skills come after a week); feats come from
race, class and every 5 skill ranks; the Cleric's series must be invocation
or domain spells; drop "Only Karthak and Kesser…", Kesser's nickname, the
full domain list and the channel divinity list; "Also grants" renamed;
replace "If your class picks spells at level 1…" and "Starting above level
1" with the rules and formulas for picking spells.

**Done in the doc:** all of the above. Races now read Human, Dwarves (Hill,
Mountain), Elves (High, Wood), Gnomes (Forest, Rock), Halfling, Satyr; feat
lists and racial ability text are `{{feat_lists.yaml …}}` and
`{{modifier_abilities.yaml … > description}}` references. Spells has a
table of each point-buying class's points formula and cost per spell tier,
and the rules for spell points, arcane study, the Cleric's series and the
Druid. "Starting above level 1" removed from the Contents.

**Not done yet:** the move to the live Compendium. Asked how the chapters
map onto the concept design files, whether to renumber the live chapters,
and what to do with the references the server cannot resolve yet (eight
`{{class table: …}}`, `domain_druid`), which fail the Compendium specs.

## 19. Chapters 1–4 moved to the live Compendium (2026-12-22)

**Asked:** to move the approved Chapters 1–4 into the live Compendium. The
answers to my four questions: each chapter goes in as the player half of its
concept's design file (Introduction in `magical_tier`, Dice in
`dice_resolution`, Checks in `check_resolution`, Characters in `creatures`),
the old player text is deleted and the implementer text left as it is;
every live chapter is renumbered to the new order now, chapters 5–13
keeping their old text; "You can do some coding if it is necessary to
change the docs"; raw skill keys (`lore_history`) are acceptable for now.

**Done:**

- **The four design files.** New player chapters from the doc at rev 4040.
  Every implementer block is kept, in its old order (checked block by
  block: dice 19, checks 12, creatures 60). The old player prose and
  diagrams of those files are gone.
- **Order.** 1 Introduction, 2 Dice, 3 Checks, 4 Characters, 5 Skills,
  6 Feats, 7 Equipment, 8 Combat, 9 Conditions, 10–13 unchanged.
- **Code.** `{{chart: class table | class: <key> | levels: a-b}}`
  (`lib/rule_charts.rb`, `lib/common_docs.rb`): a Class's ranks per level
  from `Proficiency Advancement Rates`, spell points for a spontaneous
  caster, and its features from `ability_progression`, with "Archetype" at
  `Archetype Level` and "Deity's Channel Divinity" for a divine caster.
  `SheetLayout.attribute_description`, which the app's sheet shows, reads
  the Attributes table of chapter 4; the lines it read in `magical_tier`
  are gone.
- **Data.** `domain_druid` in `creatures_advancement.yaml` (parent
  `druid`, 4 mana, nothing else) and its summary in
  `class_descriptions.yaml`, so the chapter's reference resolves. It is now
  offered as a Druid archetype at level 3.
- **Docs.** `rulebook_index.md` (chapter table, the chapter numbers in
  Coverage and the notes, the review notes on the three replaced chapters
  dropped), `menu_layout.md`, `file_conventions.md` (the chart),
  `pending_approval.md` (the Druid decisions), and the pointers to sections
  the new chapters renamed.
- **Specs.** The chapter order and wording; new ones for the class table
  and the attribute descriptions. Full suite: 3049 examples, 0 failures.
- **The doc.** The eight class table lines now read
  `{{chart: class table | class: <key> | levels: 1-5}}`, as the server
  takes them.

**Left for the implementing thread or a later chapter:**

- The Druid prints the data: 4 mana per level and no handle animal among
  its aligned skills, against the decided 2 and aligned. Asked whether to
  change the data now.
- Wild Kinship and Favored Terrain are in the Druid's text and not in its
  table, which lists the data's features. The Weredruid is in the book and
  not in the data.
- The table's feature names come from the data keys ("Domain", "Thieves
  Cant"), where the text says "Domains", "Thieves' Cant".
- Formulas print raw (`floor(int / 4) + bonus_skills`), as do skill keys.
- The live page has no colour for game terms; the Glossary and the
  implementer halves keep the old capitalized vocabulary.
- Chapters 5–13 still name the old titles and order ("Dice Resolution",
  "the previous two chapters" in Conditions).

## 20. Races and Classes split; the pending book refactored (2026-12-22)

**Asked:** "I think we should replace chapter 4 with two chapters: first
race then class and move the information in chapter 4 to the appropriate
chapter", and to go through the chat history and refactor the pending
Compendium (the "Compendium Rewrite" doc), making it concise and clear,
without unnecessary or confusing language.

**Done in the doc (rev 4048 → 5589):**

- **Order.** 1 Introduction, 2 Dice, 3 Checks, 4 Races, 5 Classes,
  6 Attributes and Skills, 7 Feats, 8 Equipment, 9 Combat, 10 Conditions,
  11 Magic and Abilities, 12 Time and the Calendar. The Contents and every
  chapter pointer follow it.
- **Where Chapter 4 went**, its approved wording unchanged: Races → 4.
  The classes, Deity (now under Cleric), Gaining a level, Multiclassing,
  Tier, Hit points and Mana → 5. Attributes, Skills (now "Choosing
  skills") and Skill ranks → 6. Starting equipment → 8. Spells (now
  "Learning spells") → 11. The one feats sentence was dropped: Chapter 7
  opens with it.
- **Chapters 6–12 rewritten.** The book went from about 30,400 words to
  about 19,000, markup not counted. One home per rule (the save build in
  6, fight-only save rules in 9; penalties for missing proficiency and
  magical gear in 8; named conditions and breaking free in 10;
  channeling, concentration, zones, long casts, rituals and spell items
  in 11). Lists the YAML holds are generated tables (skills, skill uses,
  feats, weapons, armor, items, prices, schools, ranges, tier words,
  mana, rituals, recovery rates, time spans), so the hand-copied ones are
  gone. No app text, no exposition, no order that does not matter.
- **Small wording fixes in the approved chapters:** "flat-footed" is now
  "flatfooted", as in Chapter 9; the Bard's and Rogue's weapons read
  "long sword" and "short sword", as the weapon table names them; the
  Tier example opens with the elf's bought Intelligence, since Attributes
  now come a chapter later.
- **Checked** at the final rev. Every `{{…}}` of each chapter resolves in
  the concept it will live in (412 references, 0 missing). Every chapter
  pointer names the right chapter.
- **Terms** in the rewritten text are teal again, by whole word. Headings
  and table header cells are left plain, as in the approved Chapter 4.
  Colour slips in the approved chapters are fixed too: 23 plurals coloured
  only up to their stem, and the one table with teal header cells.
- **Rulings from other threads** that postdate the drafts are now in the
  book: an archetype never makes its casting skill aligned (Bloodrager,
  Mystic Theurge); fire lowers bleeding and a fire weapon causes none;
  weapons are sheathed or drawn.
- **Literals replaced by references:** feet per square, the confused
  table, fire against bleeding, the draw and sheathe actions, and each
  damage type’s severity.
- **Coverage review.** Five read-only reviewers compared the live player
  text of every rules file with the rewritten chapters. Each finding was
  checked against the live text or the code, and about fifty lost or
  narrowed rules went back in. Among them: armor’s damage reduction also
  comes off spell damage; ordinary armor adds no resilience; the armor
  penalty reaches the dodge; secondary properties (with their generated
  table); an attribute item raises the attribute; what an item’s name
  shows; poison vials; a full round attack and a long cast need every
  main action; retargeting a channeled spell; a firing channel is
  limited by the combat pool; a spell that only counts successes is
  still rolled; a long cast timed in minutes; a potion’s rank, target
  and toxicity floor; a reaction talent that rolls nothing costs no
  dice; the highest inflicter’s tier; mana when its maximum falls; the
  feat table’s skill bonus and repeatable columns.
- **Approved text changed** (each flagged in the reply): Jack of All
  Trades gives “at least” its ranks, as `proficiencies_design.md` and
  its tests say (the approved line read “skills you have no ranks in”);
  Versatile Performance is used when its prowess is higher; a failed
  Magical Performance gives the DM luck; Chapter 3’s Skill checks says
  the DM sets difficulty with a circumstance bonus or penalty.

**Done in the repo:** `creatures_design.md` (the live Chapter 4): the
Bloodrager’s evocation and the Mystic Theurge’s arcana are no longer
called aligned, as the class data and the ruling above have it. Nothing
else in the live Compendium changed: it keeps “Chapter 4: Characters” and
the old Chapters 5–13 until the new chapters are approved.

**Left for the DM’s Guide:** the DM’s own luck pool, the unique items
table, and “a creature with no class is proficient with everything”.

**For the implementing thread.** Where the book follows the author’s
rulings, the code and the old implementer text still differ: an inherent
bonus counts on skill checks (`check_resolution_design.md` says opposed
skill checks carry none); the Cleric’s series pool (the server offers
only invocation series of no domain, plus the chosen domains’); a save’s
fumble (the code reads the save’s own roll); the Druid’s mana and handle
animal (entry 19).

**Left open** (in the reply): the placement of Attributes after Races and
Classes, the Druid data decision from entry 19, the Cleric’s series pool,
and the rule questions on Chapters 6–12, restated with their context.

## 21. Review of the whole Compendium Rewrite (2026-12-22)

**Asked.** The author reviewed all chapters at once: answers to the 29 open
questions, and replacement text for most chapters.

**Done in the doc** ("Compendium Rewrite", rev 5753):

- **Order.** Attributes is Chapter 4, before Races; every later chapter
  moved up by one, pointers included.
- **Introduction, Checks.** The author's text on the DM, death, the worlds
  and seeing tier. The front-matter note about the book's making is gone.
- **Classes.** The author's archetype, new-skill, multiclass and NPC text.
  Every archetype is laid out like a class: what it changes, its table,
  its features. Jack of All Trades gives no ranks and no feats, only the
  prowess's dice and TN, and no untrained penalty. Casting Training is
  new for the Cleric, Druid and Wizard.
- **Skills, Feats.** Skill uses are grouped by attribute, then by name.
  "Which skill?", "Temporary feats" and "Kinds of feat" are gone; a line
  above the feat list says what its Offered by column means.
- **Equipment.** The author's text on weapon and armor figures. Orbs and
  oils are priced as potions. Glory throws twice the extra dice.
- **Combat.** A table of ticks by tier replaces the formula. All bonuses
  on the attack roll add to damage. Zero damage is a miss. Drawing and
  sheathing are one action. Electricity adds 2 successes against metal
  armor. Resisting a combat maneuver costs dice.
- **Conditions.** The author's text on toxicity, oversaturation and an
  attribute at zero. Recovery days count down while travelling. Dying is
  unconscious. Rest ends shock and acid.
- **Magic.** "Series", "version" and "aspect" are gone: a spell has a
  variant for each tier. Learning is defined by spontaneous, prepared,
  divine and attuned caster. "The casting skill" is one sentence. A
  "concentration check" is a casting check; "activation time" is casting
  time. A spell's own toxicity always applies.

**Done in the repo:** Cleric and Druid mana per level 4 → 2 (Domain Druid
keeps 4); handle animal aligned for the Druid; Casting Training as a
class feature, by its description only; class skill lists, Charisma
skills and skill uses in alphabetical order; electricity's config and
its two text renderers; the deception and persuasion descriptions say
what opposes them.

**Read by me, to confirm** (asked in the reply): the Charisma damage of an
oversaturated dose is 1 point per point of toxicity; every bonus counts in
damage, penalties included; the name Casting Training.

**For the implementing thread:**

- Casting Training's bonus is not applied by any code.
- The Cleric's spells: any invocation spell, plus the chosen domains'.
- A save's fumble comes from the check's net successes.
- Jack of All Trades must not count as ranks for feats or a cast's rank.
- Spell aspects become separate spells.
- Glory's doubled dice; electricity's 2 successes; damage from all
  bonuses; drawing and sheathing several weapons at once.
- Toxicity and oversaturation; an attribute at zero; dying = unconscious;
  afflictions once a round; shock and acid end with rest.
- The Weredruid is in no YAML, so its table has no data. The Domain
  Druid's domain and companion are in no class table.
- Orbs have no price in the code.
- The tick table is written out; generate it from `Turns Per Round`.

## 22. Five answers; the filled-in Player's Manual (2026-12-22)

**Asked.** Answers to the five open questions:

1. An oversaturated dose deals 1 Charisma damage per point of toxicity:
   yes.
2. Every bonus on the attack roll, penalties included, counts in damage,
   and spell damage works the same way: yes.
3. Not "multiclassing": each class grants a number of skills of its own,
   whether it is the only class or one of several.
4. Grapple and Trip become combat maneuvers.
5. Leaving bed rest early loses the days counted; travel starts a new
   count at the travel pace.

And a new file that shows the player's manual with the formulas filled in,
generated from the Compendium Rewrite, which stays the one we edit.

**Done, in the Compendium Rewrite (rev 5759).**

- Chapter 7: each class trains its own skill picks. Chapter 6:
  *Multiclassing* is now *Taking a new class*.
- Chapter 10: Grapple (held; pinned when already held; lasts until broken,
  let go or out of reach) and Trip (prone). Both are drafts written from
  the athletics skill uses, for the author to confirm.
- Chapter 11: leaving bed rest early restarts the count at slow recovery.
- Chapter 12: default spell damage and lingering damage add all the
  bonuses on the casting roll. The spell's tier is no longer a line of its
  own: it is already the guidance bonus. Lingering damage follows from
  answer 2 and was not asked for by name.
- Raw names dropped from the text around formulas (con, int).

**Done, in the repo.** `bin/players_manual.rb` (template
`bin/players_manual.html`) builds the manual from the doc's exported pages
and the live rule data. The page:
https://claude.ai/artifact/WjfYhd9Pf6pN2EkFBq1AQy

**For the thread that implements the book.**

- Spell and lingering damage from all casting bonuses.
- Bed rest left early loses its days.
- Grapple and Trip as maneuvers; the Trip and Grab feats refer to them.
- Skill picks per class.

**Left open.** Data the filled-in manual shows as missing: the Weredruid's
table, Gnomish and Halfling racial feats, and the skill that offers
Saturation Resistance.

## 23. Grapple damage; unfinished parts are fine (2026-12-22)

**Asked.** Answers to the four questions of entry 22:

1. Grapple and Trip are right, with one addition: you can choose to deal
   quarter Strength damage to a held or pinned creature. A held creature
   you damage stays held instead of becoming pinned.
2. The Weredruid's table does not matter. Some archetypes will be
   unfinished: the basic concept is enough, the rest is filled in later.
3. The gnome and halfling feat lists do not matter. Say that they get a
   feat; the lists are filled in later.
4. Saturation Resistance is unassigned, so it is not in this version of
   the manual. Do not ask about unassigned entries again.

**Done.** Compendium Rewrite (rev 5760): Grapple's damage choice; the
Weredruid keeps its concept and loses the empty table; gnomes and halflings
each get one racial feat, with no list. `bin/players_manual.rb` leaves out
feats whose skill is `unassigned`. The filled-in manual is rebuilt.

**For the thread that implements the book.** Grapple's damage choice;
unassigned feats stay out of the live feat list.

## 24. Last review edits; the whole book goes live (2026-12-23)

**Asked.** About 45 edits across Chapters 3 to 9, then: "Otherwise this
looks good. Please move these changes to the Compendium." The larger ones:

- Attributes: assigned, never bought. The base range drops by 5 (2 to 11)
  and every race gives +5 to all attributes on top of what it gave. No
  mechanical effect yet; it is for the polymorph rules.
- Classes: Pending Abilities on every archetype and on Fighter, Druid and
  Wizard. Prophet becomes Evangelist, with Inspire Allies. Paladin gains
  Holy Aura and Lay on Hands. Scoundrel gains the Lesser trainings and a
  feat at level 8. New Bard archetype, Magician. Gravewarden and
  Inquisitor removed. Mystic Theurge, Evangelist and Magician gain 4 mana
  per level. New numbers for Bardic Knowledge and Identify Weakness.
- Skills: one compact skill list, with the uses under each skill; magical
  skills described; a use for each spell school.
- Feats: Dodge, Improved Initiative, Deflect Arrow, Practiced Caster,
  Spell Perfection and Uncanny Concentration removed; Greater Cleave
  added; Extended Health, Charged Strike, Blind Fight and Duel Wielding
  changed; "Repeatable." follows the description.
- Equipment: robes are not armor; Fortification gives 3 damage resilience
  and takes 3 off sneak attack damage; bonuses shown as a range.
- A defense is an opposing roll, never an opposed one.

Also asked: should another document hold what was left out that matters to
the app?

**Done.** All edits are in the Compendium Rewrite, and Chapters 1 to 13 are
live. `creatures_design.md` holds three chapters (Attributes, Races,
Classes), so the live book numbers them 1 to 13, then the Map (14) and the
Chronicle (15). Every implementer passage was kept. The "?" help on the
character sheet reads the new sections. `docs/rulebook_index.md` is brought
up to date.

**Decided here, for the author to correct.**

- Lay on Hands: tier 0 at level 4, then one tier every 4 levels; the fifth
  version, tier 4, is at level 20.
- "Intimidated" in Holy Aura is the shaken condition.
- The level 8 Scoundrel feat may be a combat or a martial feat.
- The Magician's and Mystic Theurge's casting ability is named Arcane
  Initiate.

**In effect in play at once.** Jack of All Trades no longer covers druidic;
robes are ordinary gear; the removed feats cannot be picked; mana per level
of the three archetypes.

**For the thread that implements the book.**

- Text only so far: Bardic Knowledge, Identify Weakness, the Lesser
  trainings, Inspire Allies, Holy Aura, Lay on Hands, Winning Smile,
  Greater Cleave, Charged Strike, Duel Wielding at zero speed,
  Fortification's sneak attack reduction.
- The attribute shift is in the text only (`- 5`, `+ 5` in
  `creatures_design.md`). When the YAML moves, drop those offsets and lower
  every stored base attribute by 5.
- Unused since Improved Initiative went: `Feats.raise_initiative` and its
  callers in `lib/encounter/`.

## 25. A chapter for spirits (2026-12-23)

**Asked.** "Oh and we need a chapter for spirits."

**Done.** Drafted as Chapter 14 of the Compendium Rewrite: kinds of spirit,
dealing with spirits, summoned creatures, and the tables for which spirit
comes. It is written from Hearsay, Coalesce, the spirit feats and
`roll_tables.yaml`. It is not live.

**Left open.** The author's approval.

## 26. Spirits corrected; no time chapter (2026-12-23)

**Asked.**

- Trees and fungus are not elemental: should they have a category?
- The spirit always controls the summoned creature. "Unless the spell says
  otherwise" is false; a feat that controls the spirit is another matter.
- Only Spirit Trapper keeps a captured spirit. Bridled Spirit modifies
  Spirit Trapper.
- Remove *Passing time*, the first day of the year 4710 (the app's default
  year, not a rule), and *Rounds* with its table. Time and the calendar
  needs no chapter; the DM's manual can hold it.
- Remove the definition of harmful and beneficial spells.

**Done.** In the Compendium Rewrite (rev 5814) and, where it was live, in
the Compendium. The kinds of spirit are now elemental (fire, water, wind),
forest (trees, fungus), animal and humanoid; the roll tables are unchanged.
The calendar's months, weekdays and leap year stay on the DM's Common Rules
page, and the Dungeon Master's Guide lists "Time and the calendar". The live
chapters are 1 to 12, then the Map (13) and the Chronicle (14). Spirits is
Chapter 13 of the rewrite and still not live.

**Left open.** The name "forest", and the questions of entries 24 and 25.

## 27. Spirits live, hindering rolls, the Developer's Guide (2026-12-26)

**Asked.** Answers to the open questions:

1. The Spirits chapter goes live, and "forest" is the kind's name.
2. Lay on Hands is tier 0 to 4 only, never 5.
3. Shaken is right.
4. Steal takes items in hand and easily accessible ones.
5. "Hindering roll" replaces "opposing roll".
6. No guide to using the app. A document for the coders instead: clear and
   concise, with technical terms and what is specific to the app.

**Done.**

- Compendium: Spirits is Chapter 13 (`docs/common/spirits/`), the Map 14,
  the Chronicle 15.
- "Hindering roll" in the Compendium Rewrite, the live chapters, the
  glossaries, the test documents and the UI stubs. The code still calls that
  side `opposing`; the glossary says so.
- Steal's text in Chapter 10, `skill_uses.yaml` and the combat maneuvers
  documents.
- Lay on Hands and Shaken already read that way.
- The filled-in Player's Manual was regenerated.
- The Developer's Guide, a Claude document:
  https://claude.ai/artifact/5fr1oETqfDjxJLjYiCydKZ. It holds where values
  live, the order things are computed in, what the server and the app each
  do, and every rule with no code yet.

**For the thread that implements the book.** Start from *Rules not built
yet* in the Developer's Guide. Its first table lists where the code
contradicts the manual.

**Left open.** Whether the Developer's Guide moves into the repo.

## 28. Initiative ties, Constitution at zero, healing while oversaturated (2026-12-28)

**Asked.**

- On an initiative tie the one with more dice acts first. Does the code do
  the opposite? Check that the rule is clear and fix the code if needed.
- Fix the code so Constitution at zero is death.
- Correct the code so healing while oversaturated is allowed and works as
  written.

**Done.**

- Initiative: the code did the opposite, in the turn order and in the DM's
  fudge. Both now use `Initiative.sort_string`. The rule in Chapter 10 says
  "more dice" plainly, with an example.
- Constitution: `Attributes At Zero` lists `con: [dead]`, read by *Dead?*.
  Undead have no Constitution score and are not affected.
- Oversaturated: at or over the threshold a healing or mana-restoring spell
  or potion goes through, restores nothing, adds its toxicity and deals 1
  Charisma damage a point. Going past the threshold deals none. Other magic,
  such as Ward, works. A channel goes by what its target was at the cast.
- The five rows these settle are out of the Developer's Guide, which gained
  two gaps found on the way: Restoration and Surgery heal nothing, and Harm
  does not double its damage on an oversaturated creature.

**Left open.** Any toxicity on an oversaturated creature deals the Charisma
damage, a Ward potion's or Harm's included; the manual says it of healing
magic only. Whether the Developer's Guide moves into the repo.

## 29. Any toxicity costs an oversaturated creature Charisma; the Developer's Guide in the repo (2026-12-28)

**Asked.** Answers to entry 28's two questions:

1. Gaining toxicity while oversaturated has the same effect whether it came
   from healing magic, a potion or the Harm spell.
2. Yes, put the Developer's Guide in the repo.

**Done.**

- Chapter 11 says it: each point gained while oversaturated, whatever its
  source, inflicts 1 Charisma damage. The code already did; a test now
  covers a harmful and a protective spell.
- `docs/project/developers_guide.md`, linked from `CLAUDE.md`. The repo copy
  is the one to keep current.

**Left open.** Nothing.
