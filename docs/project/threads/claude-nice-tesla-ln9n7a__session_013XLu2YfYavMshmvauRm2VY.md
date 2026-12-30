# Thread log

- **Branch:** `claude/nice-tesla-ln9n7a`
- **Session:** `session_013XLu2YfYavMshmvauRm2VY`

## 1. Character creation in the app (2026-12-10)

**Asked:** a **New character** option on the Status page's device table. The
device then shows a character creation flow instead of the sheet: the
player's name; race (Attributes shown at 9 with +1 Tier and the race's
+/−X, not yet adjustable, with the race's description); class (Attributes now
adjustable, good saves bolded and tinted, the class's description and every
ability by level); skills (HP, Mana, Initiative, Combat Dice, Magic Toxicity
shown; *5 Remaining (3 Class + 2 Intelligence)*; aligned/unaligned/opposed in
three close shades, aligned bold, opposed smaller; a toggle per Skill; may go
over; Confirm only with every point and pick spent); feats if any; spells if
any; equipment (armor, melee, ranged, an instrument for Bards; proficient and
non-magical only) and starting gear; the character's name; the finished sheet.
Back and Confirm float at the bottom left in a box, keep every earlier choice,
and stay until the last Confirm, which creates the character and assigns the
device to it.

**Decided:** a new flow, separate from the DM's wizard (it may replace it
later). New Player Characters are level 1, Tier 1. Point buy: start 9, 15
points, 7–16, cost table shifted down one. One YAML of starting gear for
level-1 characters, not by level. Class armor and weapon proficiencies become
lists the code reads. Race descriptions drafted by Claude. Built in the app
only, plus the one Status page option. Choices are kept in the app's memory
only. No DM approval. Versatile Performance is not a level-1 choice; the
Cleric's deity and domains are. Racial feat data is in the docs but not yet in
the code (another thread is building it): build the rest first, then check
this branch for it.

**Done:** `lib/player_creation.rb`, `/api/creation` routes, the device's
`new_character` mark and the Status page option, `CreationScreen` in the app,
[player_creation.md](../player_creation.md). Shields were added as an
Equipment pick for classes proficient with them. Lore and Perform subjects come
from their `defined` lists.

**Later the same day:** Feat Grants landed on the branch (`lib/feats.rb`);
the Feats step was added: each Slot's list, Prerequisites checked against the
other picks, a Feat's choice asked under it, empty lists (Halfling) skipped.

**Open:** the Cleric's
deity's favored weapon (deities name none). A Wizard's spellbook in the
starting gear.

## 2. Narrower race column, one line per Attribute (2026-12-10)

**Asked:** widen the Attributes column and narrow the race list beside it, so
no Attribute wraps onto a second line when the race changes.

**Done:** each Attribute is one line in fixed cells (− / score / + /
*+1 Tier* / *+X Race* / *= total*); the Attributes column is as wide as that
line needs and the race or class list takes the rest.

## 3. Bonus colours, the score with its bonuses (2026-12-10)

**Asked:** Tier and racial bonuses green, penalties red; no equals sign: show
the new score, e.g. *Dex 11 (+1 tier +1 race)*.

**Done:** each Attribute shows its score with every bonus in it, then the
bonuses in brackets, coloured.

## 4. Feat Slot names (2026-12-10)

**Asked:** call the Slots *Halfling Bonus Feat*, not *Bonus Feat Halfling*;
every Slot in that form.

**Done:** each Slot on the Feats step is named for what gave it, then
*Bonus Feat* (*Human Bonus Feat*, *Fighter Bonus Feat*).

## 5. Skills in a box as tall as the Attributes (2026-12-10)

**Asked:** the Skill list a fixed size, as tall as the Attributes, scrolling
on its own, with the Remaining line pinned, so the Skill description below can
always be seen.

**Done:** as asked; the list keeps its scroll position as Skills are toggled.

## 6. Skill count at 13 Intelligence; race and class on later steps (2026-12-10)

**Asked:** why Intelligence 13 raised the Skill count, not 12 (`int / 4`).
Screenshots in commit `db359b5`, app v0.181 b, Forest Gnome Sorcerer. Also:
show the chosen race and class on the steps after them.

**Answered:** v0.181 showed the base point-buy score; 13 base + 1 Tier + 2
Race = 16, and floor(16 / 4) = 4, so the count was right. From v0.182 the
score shown includes the bonuses.

**Done:** the steps after Race show the race under the title, and those after
Class the race and class.

## 7. Name fields: Shift on the first letter, trailing spaces trimmed (2026-12-10)

**Asked:** the player's and character's name fields should start with Shift
pressed, and a trailing space should be trimmed.

**Done:** both fields open the keyboard as a person's name with Shift on for
the first letter. The names were already trimmed when stored (app and server);
that stays.

## 8. "Next" instead of "Confirm" before the last step (2026-12-10)

**Asked:** the Confirm button should say Next on every step but the last.

**Done:** it reads Next until Review, where it reads Confirm.

## 9. Sheet-like builder (asked, open) (2026-12-10)

**Asked:** the builder should look more like the character sheet with every
choice; the race, then the class, shown on each later step.

**Open:** asked whether v0.184's race/class line under the title was seen,
whether to pin the sheet's header instead, and whether to build up sheet
sections step by step. No answer yet.

## 10. No "1 of 1" on single picks; Deity and Domains side by side (2026-12-10)

**Asked:** "Wood Elf Bonus Feat", not "Wood Elf Bonus Feat — 1 of 1"; Deity
and Domains seen together, each half the width.

**Done:** feat Slot, feat choice, Domains and Spells headers show "N of M"
only when more than one is picked. Deity and Domains sit side by side, half
the width each; Domains show before a deity is chosen, and choosing one drops
the Domains it forbids. Spells follow below the pair.

## 11. Skill list scroll cue; Deity gets its own step (2026-12-10)

**Asked:** it isn't obvious the Skill list scrolls; show it. Spells should
not be picked with the deity and domains: give them their own step.

**Done:** the Skill list keeps its scroll bar shown, fades at its bottom edge,
and shows a **▼ More** tab while more lies below (tapping scrolls on). A new
**Deity** step (Cleric only) holds the deity and domains; **Spells** follows
with the series alone.

## 12. Equipment in columns (2026-12-10)

**Asked:** be space efficient; the Equipment choices waste the space to their
right, so use multiple columns.

**Done:** each Equipment slot's options, and the starting gear, are laid out
three to a row.

## 13. Defined Craft and Game skills; one row per Set Skill (2026-12-10)

**Asked:** generate at least 5 Craft and 5 Game skills. Tapping a skill
category lists its defined skills plus a custom option, so the Lore versions
don't each take a row and common Crafts needn't be typed.

**Done:** `skills.yaml` defines Craft (Alchemy, Armorsmithing,
Weaponsmithing, Bowyer, Carpentry, Leatherworking, Tailoring, Jewelry) and
Game (Cards, Dice, Chess, Draughts, Tafl, Knucklebones). The New Character
Skills list has one row per Set Skill; its toggle lists the Defined Skills not
yet taken plus **Custom…** (Profession, with none defined, asks for the
subject straight away). The Defined Craft and Game skills now also appear
wherever the Defined Skills are listed (DM skill lists, monster creation).

## 14. Smithing; Professions; one optional free skill (2026-12-10)

**Asked:** merge Armorsmithing and Weaponsmithing into Smithing; add at least
5 Professions. Each character may take one Game, Craft or Profession skill
that does not count against the total; taking one adds "+1 optional" to the
Remaining line.

**Done:** Craft (Smithing) replaces the two; Professions Farmer, Fisher,
Merchant, Innkeeper, Miner, Sailor, Scribe. `character_creation.yaml` →
`Optional Skill` (`families: [craft_, game_, profession_]`, `count: 1`); the
server adds it to the skill budget and the app to Remaining, with
"+1 optional" in the line. Applies to New Character only; Level Up and the
DM's wizard are unchanged.

## 15. Trained Skills beside the Attributes; every Skill below in columns (2026-12-10)

**Asked:** the box beside the Attributes should show only the Skills chosen,
looking as before; the full list goes below in several columns, all shown
without scrolling, with the description under it. The description shows the
Skill's Attribute under its name.

**Done:** the box beside the Attributes keeps the Remaining line and lists the
trained Skills (toggle untrains). Below, every Skill the class can train in
three columns, Aligned first; then the description card, with the Attribute
under the Skill's name. A Defined Skill (Lore (History)) now takes its Set
Skill's category shade.

## 16. Greyed Next on Skills flashes what is left (2026-12-10)

**Asked:** tapping the greyed-out Next on the Skills step should briefly turn
the "points remaining" or "Remaining" text red, showing which is left to do.

**Done:** on Skills a greyed Next (dimmed) still takes a tap; each of the two
lines not yet at 0 turns red for 0.7 s.

## 17. Deity step: deities above domains, columns, descriptions (2026-12-11)

**Asked (screenshot in `da0d1c8`):** deities above domains, not beside them;
both in columns like the Skills. Domains favored by the deity first and bold,
then the unaligned, then the opposed in red (not pickable, but shown). Below
both, the description of whichever was tapped last.

**Done:** as asked, three columns each. The server now sends each deity's and
domain's description from `deities.yaml` (`domains_blob` / `deities_blob`).
The description card shows a deity's favored / forbidden domains and lore, or
a domain's definition, spells and (if favored) its Channel Divinity.

## 18. Columns; spell descriptions; Review as the sheet (2026-12-11)

**Asked:** "three rows" meant three columns (already so in v0.192). Spells
should show the spell's description in the description area while picking.
Review should look exactly like the character sheet, item icons included.

**Done:** tapping a spell (also one that can't be taken now) shows its Tier,
school, range, duration, action, save and text below the list, fetched from
the Compendium's spell popup. The preview's sheet now carries an Items section
built from the picks (equipment equipped, starting gear carried, with icons
and descriptions, not manageable); the app's sheet draws Items on a preview
too. Review drops its own name line and equipment card, leaving the sheet
and any missing-step messages.

## 19. Prowess beside each chosen Skill (2026-12-11)

**Asked:** on the Skills step, write each added Skill's Prowess next to it,
followed by its rank total and Attribute modifier in parentheses with a plus
between.

**Done:** the chosen Skills read *Athletics 4 (1 + 3)* — Prowess, then ranks
+ Attribute modifier — in gold, taken from the preview sheet's `prowess_value`
and `ranks` (modifier = Prowess − ranks).

## 20. Required Skills by Class (2026-12-11)

**Asked:** Wizards require Arcana, Sorcerers Evocation, Bards at least one
Perform, Druids Nature, Clerics Invocation. Select them automatically and
don't let the player remove them. A Bard's Perform shows in the added list as
"Perform (choose one)"; tapping it picks one. With two Performs either can be
removed; with one it can't.

**Done:** `character_creation.yaml` → `Required Skills`; the catalog sends
`required_skills` per class and the server refuses a character missing one
("Perform is required."). The app trains the plain ones on reaching Skills
(greyed toggle, can't untrain), shows the "choose one" place for a required
Set Skill (counted in Remaining; Next stays greyed until filled), and locks
the last Perform. Changing Class drops the Skills the old Class added.
Decided myself: required Skills count against the Skill Picks.

## 21. Skill description layout; Invocation text (2026-12-11)

**Asked:** the Skill description reads: H1 Skill name; H2 Attribute; H2
"Aligned / Unaligned / Opposed Skill" with the category text after a tab
(new wording given); then the description. Invocation's description becomes
"Channel your gods power through you allowing Clerics to cast divine spells,
or pray for divine intervention."

**Done:** as asked; the category texts in `character_creation.yaml` →
`Skill Category Descriptions` and Invocation's in `skills.yaml` (written
"god's power", with the comma moved after "through you").

## 22. Four columns; Cleric spell list; Review as the live sheet (2026-12-11)

**Asked:** gods and domains in 4 columns. The Cleric's spell list offers
Surgery, Command and Healing Word without a domain granting them. The Review
step must show the character sheet exactly, in its current format, following
any later sheet change with no extra code.

**Done:** 4 columns for deities and domains.

**Open (asked):** Surgery, Command and Healing Word list no domain and are cast
with Invocation, so `deities.yaml`'s rule ("any Cleric may pick a series cast
with Invocation that lists no domain") offers them to every Cleric: change the
rule or give the spells domains? Review already draws the live Sheet tab's
own code (SheetScreen) from the same server data (`api_sheet`), so it follows
sheet changes; asked for a screenshot of what differs.

## 23. Cleric spells: Surgery, Prayer, rituals, every version (2026-12-11)

**Answered:** the rule offering every Invocation series with no domain to
every Cleric stays; the author was mistaken.

**Asked:** remove Invocation from Surgery. A new Invocation spell, Prayer:
5-minute casting time, gives the effects of any one Healing spell of the same
Tier. A new Cleric ability: draw Rituals with Invocation without a Ritual
book, only for spells castable with Invocation. A Cleric choosing spells sees
the description of every version, since it gets each.

**Done:** Surgery is cast with Healing only (spec updated: it is no longer a
Cleric candidate). New `GET /api/creation/spell_versions`; a Cleric's spell
description lists every version with its facts and text.

**Open (asked):** Prayer's Tiers, names, school, range and Mana; the ritual
ability's name, level, and whether it covers spells the Cleric doesn't know.
The example campaign's Clerics still list Surgery in their picks.

**Later (same instruction thread):** long spells' descriptions warn that they
are not ideal choices and can be cast as a Ritual without picking them. Done
for the Cleric's series: shown when every version's casting time is in minutes
or hours (my threshold).

## 24. Prayer and Sacred Rites (2026-12-11)

**Answered:** Prayer is Tier 0–5, names my choice on a divine theme; Mana by
Tier as usual; range Touch; it copies any spell listing Healing as a casting
skill at that Tier, known or not. The ritual ability comes at Cleric level 1,
covers every spell castable with Invocation at or below the Cleric's Tier
(picked or not), and otherwise follows the normal Ritual rules, minus the book.

**Done:** `spells.yaml` → Prayer (Whispered, Humble, Devout, Fervent, Exalted,
Miraculous Prayer; pneumancy; 5 minutes; Touch; Invocation; no domain, so any
Cleric may pick it). `talents.yaml` → Sacred Rites (name mine), on the Cleric
at level 1 (`creatures_advancement.yaml`); `abilities_design.md` → Rituals
names it. The sheet's Rituals list adds those spells for a creature with
Sacred Rites (`CreatureSheet.sacred_rites_keys`). "Castable with Invocation"
reads a series' `skills`; domain series that don't list Invocation are not
included. School pneumancy is my choice.

## 25. Sacred Rites wording (2026-12-11)

**Asked:** Drop "picked or not" from Sacred Rites: Rituals never need the
spell to be picked, so saying it implies they do.

**Done:** `talents.yaml` → Sacred Rites reads "…without needing a Ritual
book." No rule change.

## 26. Spell schools; Prayer to Augury (2026-12-11)

**Asked:** List the schools and their descriptions. Then: Prayer is Augury,
not Pneumancy — the god's agent heals, the Cleric only calls on it.

**Done:** Listed the schools from `abilities_config.yaml`. `spells.yaml` →
Prayer's school is `augury`.

## 27. Builder: base, feats, archetypes, recommended skills, skill changes (2026-12-11)

**Asked:** "9 Base" before "+1 Tier" on the Attributes, neutral colour, wider
column. Race step lists the Feats a racial Feat Slot offers; the Class step
lists them under any ability that gives Feats, and shows the Archetypes (a
column each, a simple description; a tap shows their abilities, nothing is
chosen). A Recommended Skills area above the Skills: per-class lists in YAML
(given), plus the highest Attribute's Skills, less the lowest's. Alignment
changes: Cleric Healing aligned; Bard Healing no longer aligned; Fighter
Handle Animal aligned, Nature not; Wizard Evocation, Appraisal, Craft, Healing,
Nature, Restricted Magic aligned; Sorcerer Sense Motive aligned. Rogue requires
Perception. A Slot of one swaps Feats on a tap; Feats on the left half, the
choice on the right, the description (a Feat's, or a tapped Spell's) at the
bottom. Domains show their ability, struck through if not granted; the domain
description starts with the chosen deity's name, domains, forbidden domains
and unique ability. The Review sheet still differs: reserve the portrait and
token areas, showing what the map uses when there is no token.

**Answered:** Handle Animal is its own Skill again (Charisma), taking the
animal part from Nature and riding from Athletics; Barbarians get it as
recommended and aligned. My attribute rule is fine (add every Skill of the
highest Attribute, drop recommended Skills of the lowest unless required;
ties count). Tapping a recommended Skill trains it. Every required Skill is
marked "(required)". The regular sheet reserves the areas too.

**Done:** `skills.yaml` (Handle Animal; `ride` and `animal_handling` merge
into it), `creatures_advancement.yaml` (the alignments, Barbarian Handle
Animal), `character_creation.yaml` (Recommended Skills, Rogue Perception),
`class_descriptions.yaml` (Archetype summaries, mine; `ClassList.content_for`
now layers an Archetype's own entry over its parent's). Server: catalog races'
and classes' abilities carry `feats`, classes carry `archetypes` and
`recommended_skills`, deities their `channel`, a Spell Feat question
`spells: true`. App: all of the above; the sheet draws `TokenStandIn` (the
map's grey disc and letter) for a missing portrait or token. With every
Attribute equal there is no highest or lowest (my call). The portrait slot
uses the same stand-in as the token (my call). Warrior and Feral (the NPC
copies of the Fighter, a spec keeps them equal) got the same Handle Animal
swap. `open_items.md` notes
Cottonballs gets Handle Animal back.

## 28. No player name; Review items; logs rule; sheet-shaped builder asked (2026-12-11)

**Asked:** Skip the player's name (players would enter their character's
name; the DM is to add it later). Items don't show on the Review page (commit
2c8f14d, screenshot). Note in CLAUDE.md to delete logs and screenshots once
no longer needed. Then: make the Race, Class and Skills steps look like the
top and middle of the character sheet (details in the next entry once
answered).

**Done:** The Player step is gone from the app and the server no longer
requires a player's name (an older app's is still stored). Items: the sheet's
item grid gave a part-filled row zero height (its filler cells were
wrap-content among match-parent tiles), so a row with fewer items than fit
across vanished, on the regular sheet too; fillers now match the row height.
CLAUDE.md → Device logs: delete a log once unneeded. Deleted the Review
screenshot and log, and the sheet screenshot of entry 20 (79a8c12).

**Open:** The sheet-shaped builder waits on my questions.

## 29. Race, Class and Skills drawn on the character sheet (2026-12-11)

**Asked (entry 28):** Show the top and middle of an empty sheet from the first
step: name "Unnamed", tapped to rename (the Name step keeps it filled in);
HP, Mana, Toxicity, Damage Reduction, Damage Resilience and the rest at the
lowest values for the attributes; Attributes where the sheet has them, with
their math, editable at once; the race and class lists where Conditions is;
the description where Skills and Abilities are. On Skills: the sheet's Skills
list of the trained (and required) Skills with A / U / O and the Prowess math
instead of the dice, the Remaining line above them, and the description in
the Abilities place. From Feats on, the current pages.

**Answered:** The lowest values are the lowest any race or class not chosen
yet can give. The Recommended and All Skills lists go in the Conditions place,
and − / + stays. Short attribute names (STR) are fine. Build it from the
sheet's own code.

**Done:** `SheetScreen` takes `SheetSlots` (Attributes, the Conditions place,
the Skills and Abilities places or one full-width area, a tap on the name) and
`showPreview` redraws it in place; with slots, Spells and Items are left out.
`CreationScreen` draws Race, Class and Skills on it and keeps one per step.
Server: `POST /api/creation/preview` answers before a race and class are both
chosen with `lowest_sheet`: each top number the lowest a race or class could
give (`PlayerCreation.lowest`: per number the worst race with one class and
the worst class with one race, then those pairs; about a second with neither
chosen), the title naming only what is chosen, no pop-ups. A blank name
drafts as "Unnamed". Player step removal and the Items fix are entry 28's.

**Open:** The 14 older screenshots in `device-logs/` (Dec 1–10, likely other
threads') await the author's word.

## 30. Levelling up (2026-12-14)

**Asked:** Expand Dice Colors into Player options: a party level and a level
for each player (1–20; a player's wins). A player below it is forced to level
up, one level at a time; above it nothing happens (no level is taken away).
Class first, as at creation, with classes already taken marked and their
level counts; the Archetype at level 3; at a new Tier the attributes with a
green "+1 Tier" and the chosen bonuses; new feats. Reuse the creation work.

**Answered:** Remove the grant buttons. Party level may be None, a player's
may be "Party level". NPCs left out, every Player Character listed. Forced
with no way out; the levels are put together one by one and none is applied
until all are done, so Back can undo everything. Reuse the creation sheet
layout. Multiclassing picks Skills afresh, ranks summed over Classes; a Class
levelled again keeps its Skills. An Archetype lets its Class re-pick its
Skills, ranked from the Class. Versatile Performance lets a Bard swap the
Skills its Perform covers. Any Class may be picked. Dice colours move inside
Player options. Delete the older screenshots.

**Done:** `LevelGrants` and the grant buttons are gone; `LevelTargets`
(`data/level_targets.json`) holds the party's and each player's level, and
the Status page's **Player options** sets them beside the dice colours, with
`Owes N levels`. `LevelUpSeries` walks every owed level from one answer list
on a copy, fills the open Feat Slots after each, and applies all together.
Level Up: an Archetype re-picks the entry's Skills (its own ticked), and
Versatile Performance asks the Perform, then a swap for each covered Skill.
`/api/hello` sends `levels_owed`; the app opens `LevelUpScreen` in place of
everything (the sheet with the question in the Conditions place, Classes held
in bold with their levels, the attributes with `+1 Tier` and `+2 Chosen` in
green, Skills in the Skills place); the old Level up button and dialog are
removed. The DM still levels anyone one level at a time on the web. The 11
older screenshots in `device-logs/` are deleted.

**Open:** Versatile Performance is asked only at the level that gives it.

## 31. Rebuild characters (2026-12-15)

**Asked:** A DM button, after the Party level, that makes every player rebuild
their character from scratch, remembering the previous choices (name, skills,
attributes, god…), with a confirm pop-up. No per-character button.

**Answered:** Remake at level 1, then level back up with each level's old picks
filled in. Keep inventory and the rest; skip Equipment. Attributes exactly as
the character has them (less Tier bonuses, items and Tier picks), letting
points remaining go negative. Name what no longer exists. Forced. Tablet only;
must work on Shared tablets. No cancel. Confirm text: "Prompt each player to
rebuild their characters?"

**Done:** `Rebuilds` (`data/rebuilds.json`) keeps each old record; **Rebuild
characters** on the Status page marks every Player Character, rows read
`Rebuilding`. `/api/hello` sends `rebuild`; the app shows **Rebuild character**
(New Character with the old choices from `GET /api/creation/rebuild`, no
Equipment, `No longer exists:` on the Race step). `POST /api/creation` remakes
the same character at level 1; it is then owed its old level, and each
level-up question carries a `suggested` old pick the app starts on. Point-buy
costs extend past 7–16. A Shared tablet shows a character due a rebuild or
level-up first. Doc: [rebuild_characters.md](../rebuild_characters.md).

**Open:** `spec/dm_tablet_spec.rb:77` fails on the branch without this work
(another thread's `group_checks`).

## 32. Rebuild feedback: titles, Skills box, deities, spells, Stumpy (2026-12-15)

**Asked:** The title should name the stage (*Rebuild Character — Choose
Race*), and the same for New Character and levelling. Recommend a Set Skill
once (*Profession (any)*), not every subject. Trained Skills right under the
Attributes: Recommended and All in one scrolling **Skills** box, with the
description always in view. Every deity but Karthak and Kesser struck through,
red, not choosable but tappable for its description. Cleric spell choices in
three columns. Spell names in their Tier colour; a Cleric's Tier 2 spells say
*(Unlocked Cleric Level 4)*, higher ones likewise. Rebuilt Stumpy showed no
pictures on the confirm page and starting gear in place of his items.

**Done:** Step titles in the top bar (creation steps; level-up questions carry
a `stage`). Recommended Skills fold subjects into their Set Skill. The Skills
box is held to the Attributes' height and scrolls on its own, keeping its
place across taps. deities.yaml → `Selectable: [Karthak, Kesser]`: the others
are red, struck through and only shown; the server refuses them at creation and
when a level first takes Cleric, and a rebuild doesn't fill one in. Cleric
series in three columns; spell names and a series' versions in Tier colours,
with the unlock level from the catalog's `tier_levels`. A rebuild's preview
sheet carries its own portrait, token and Items. Stumpy's two screenshots are
deleted.

## 33. Where a rebuild is kept (2026-12-15)

**Asked:** Where is the rebuild saved — `git stash` and a restart didn't undo
it. Then: get rid of the rebuilds file and put the flags in
`creatures_data_pcs`.

**Answered:** `data/rebuilds.json` (git-ignored) kept the stage and old
record, so restoring the PC file alone left everyone mid-rebuild.

**Done:** `Rebuilds` keeps nothing of its own: each character's
`metadata: rebuild: { stage, old }` in its data file holds it, so restoring
that file undoes a rebuild. The old `data/rebuilds.json` is no longer read.

## 34. Costs, Skills layout, levels inside New Character, level-up screens (2026-12-15)

**Asked:** *(cost 1)* / *(cost 2)* beside each attribute's +. Skills: the
description below the trained Skills, more room for the list, and a sign of
more to scroll in a box; *Description* as a heading like *Aligned*. Name and
Confirm last, every level asked before them when remaking a character. On a
level up, a Class held shows only its new abilities; no *No archetype yet*;
every Skills pick on the creation Skills screen; the spell screen like the
level-1 one, without a Confirm per spell; the Wizard's spells in columns with
the description fixed.

**Answered:** Left column Attributes and Trained Skills, right column the
Skills box, description below both. Yes to levels inside New Character for new
characters too, Equipment right before Name and Confirm. The spell list scrolls
in three columns over a fixed description. A replacement is its own *X in place
of Y* line.

**Done:** Server: the archetype is required; a Skills question takes Set Skill
instances and carries rates; buying spells is one `buy` question (points,
costs, replacements, lower-first); spell questions carry `class_key` and
`class_level`; a new or rebuilt character owes levels up to the party level (or
its old one), walked by `POST /api/creation/levels` and taken on Confirm.
App: cost labels; shared `SkillPicker` and `SpellPicker`; boxes that scroll
fade at the edge and keep their scrollbar; a Levels step after Spells running
the level-up screen inside New Character; the level-up screen uses both
pickers and shows only the level being taken for a Class held. The rebuild's
`level` stage is gone.

## 35. Prowess gap, Barbarian Healing, capped lists, Magical Training, Olga's picture, recap, attribute picks (2026-12-16)

**Asked:** Space between a Skill's Prowess and its math (*4      (1+2)*).
Healing recommended for Barbarians. A Feat's spell list (and the Feat list)
held to a fixed size so the description stays on screen; every such box capped
so it scrolls — Olga's second-level Feat list ran off screen. Magical Training
only grants spells with Arcana as their Skill. Olga's picture missing while
picking her second Class in the rebuild. The level-up recap box only on the
recap screen. A Tier-Up's attribute picks chosen together.

**Done:** Prowess then a gap and its parts. `barbarian` recommends `healing`.
`InnerScroll.capTo`: race/class lists, each Slot's Feats and the level-up
option lists stop at 45% of the screen, a Feat's choice list at 30%, each
keeping its place. Magical Training: `choice_filter: {tier: 0, skill: arcana}`.
`POST /api/creation/levels` adds the rebuilt character's portrait, token and
Items to its sheet. The recap shows only when every question is answered. The
attribute picks are one `attributes` question with − / + (the DM's page: one
list per pick).

## 36. Scroll arrows, Skill description, Superior Low Light, spell tiles, fewer Skill prompts, Tier numbers (2026-12-16)

**Asked:** Show whether a box can scroll (an image at its top or bottom). The
*Aligned / Unaligned / Opposed Skill* heading in its letter's colour. A Prowess
line between it and the description, the formula read from the config, with
*rounded down* in place of `floor`. Humans not offered Superior Low Light (no
low light vision). A Feat's spell list as tall as the Feat list. Spell lists
as tiles with the spell's image, three to a row, highlighted when picked. No
Skill prompt on a level up unless the Skill count rises, Intelligence grants a
Skill, or a class feature allows it (the Bard's Versatile Performance, with
*Recommended Dropped Skills* above Recommended). A Tier-Up's attributes show
the whole Tier bonus and the base.

**Answered:** Drop the Archetype Skill re-pick rule. Tiles on every spell
list. "Additional spell" meant Skill. Versatile Performance re-picks every
Skill on the Skills screen, the covered ones listed to drop.

**Done:** ▲ / ▼ on every box that scrolls on its own. Category heading in the
A / U / O colour; *Prowess N   (rate words) + ((Attribute − 10) / 2, rounded
down)* from catalog → `prowess`. Superior Low Light needs the `low_light_vision`
Ability (another thread made the same fix at the same time; its version of the
`ability` prerequisite was kept on merging); dwarves now have Low Light Vision
(creatures_race.yaml) so they keep it. Spell tiles with icons (catalog →
`spell_icons`) on New Character, level-up and Feat spell lists; a Feat's Spell
choice is a spell question (`spells: true`, with Tiers) and its box matches the
Feat list's height. Archetypes no longer re-pick Skills; Versatile Performance
re-picks them (`relearn`, `dropped`). Attribute rows: base, whole Tier bonus,
all chosen bonuses. The Tier example in the request ("tier 3 … +4 tier") was
read as Tier +3 and Chosen +2 shown apart.

## 37. Dwarves keep Low Light Vision (2026-12-16)

**Asked:** "Keep dwarf low light" — the Low Light Vision added to dwarves in
entry 36 stays, so they can take Superior Low Light.

**Done:** Nothing to change in the data; recorded here.

## 38. Healing and Arcana rewritten, skills review, Cleric Feats, Feats one at a time, no page scrolling, Buy Spells columns (2026-12-16)

**Asked:** Healing no longer casts divine magic ("Treating and evaluating
wounds or other ailments as well as the knowledge of how to perform healing
rituals"); Arcana is casting arcane spells and performing arcane rituals,
no longer knowledge of magical traditions; review the spells' descriptions;
Arcana unaligned for Clerics; the Cleric's level 2 Feat an Invocation Feat;
level-up Feats one at a time, each clearly named by kind (nothing showed it
was an Arcana Feat), and Feats offered that should not be (Familiar again);
no page scrolling in New Character and level up, only boxes, the description
at a fixed place; Lysander's rebuild Buy Spells showed one column, not 3.

**Answered:** Healing keeps casting rituals (used by non-casters to heal
after battle); Clerics cast those spells with Invocation, most through the
Healing domain, and Clerics without it use Prayer. Review every skill, as
some were eliminated and others merged: no overlap. Lore (Arcana) is
"Knowledge of magical traditions and arcane beasts". The screenshot was
pushed later (device-logs/20261216-135713-lysander.png).

**Done:** skills.yaml: Healing, Arcana, Lore (Arcana) as asked; overlaps
removed (Appraisal keeps the magic bound into objects, Perception no longer
lists auras; Profession (Merchant) no longer prices goods; Lore (Local) drops
its Pathfinder note; Evocation reworded). Handle Animal, in no Skill
Category, joins Social. Casting Skills List: `restricted` → `restricted_magic`
(Death Knell's skill fixed with it), Healing "Healing rituals.", Arcana adds
arcane rituals. Spell texts: Sleight of Hand → Larceny, Escape Artist →
Acrobatics, "knowledge check" → Lore check. Improved Healing and See Injury
say magic toxicity, by Tier (Tier 0 as ½). Cleric: Arcana unaligned;
`casting_feat` offers Magical and Ritual Magic Feats (an Invocation Feat).
FeatWizard: no "Which Feat Slot?"; each Slot in turn, titled `Arcana Feat`,
`Invocation Feat (Cleric)`, `Human Bonus Feat`, `(N Feats left)`, and the
level-up title "Choose Arcana Feat". App: the sheet, New Character's Feats,
Deity, Equipment and Name steps are held to the screen, boxes scroll, the
description box sits at a fixed place; Buy Spells and New Character's point
spells list by Tier, three to a row. The screenshot is deleted.

**Left open:** Familiar is `repeatable: true` (a second Familiar gives the
familiar a spell-like ability), so it is still offered; asked the author. The
Review (Confirm) step is the full sheet and still scrolls. "-2 of 11 points"
on a rebuild is the old spells ticked to start with, costing more than the
level gives.

## 39. Familiar only once (2026-12-17)

**Asked:** "Familiar only once" — answering entry 38's open question.

**Done:** Familiar is no longer Repeatable and its text drops the second-pick
spell-like ability. A new Feat field `once` holds a Feat once in total,
whatever Skill it would be bound to (a plain non-Repeatable Feat is held once
per Bound Skill); Familiar has it (feats_design.md, feat_review.md). No
character held Familiar twice.

## 40. Spot Check (2026-12-17)

**Asked:** a **Spot Check** button on Status that flags each character's
skills, feats and spells (+ domain); the sheet then shows red **Confirm
Skills / Feats / Spells** buttons under Skills, Abilities and Spells, each
opening the creator for that one part and clearing its flag when done. A
Cleric's spells need the god and domain first; the spells flag only for
classes with spells.

**Answers:** every Player Character (no DM creatures or NPCs); the player on
their own sheet only, app only; one Skills screen per Class; each Feat re-picked
one at a time with the current one selected; the whole spell list on one
screen, class spells only; deity and domains together, as on New Character;
attributes left out; pressing again sets every flag again, no DM clear.

**Done:** [spot_check.md](../spot_check.md). Server: `SpotChecks` (flags in
`metadata: spot_check`), `SpotCheckWizard` (Skills, Feat Slots, spells by
mode, a new `deity` question), `POST /player_spot_check`, `POST
/api/spot_check`, `spot_checks` on the player's own sheet. App: the red
buttons; the level-up screen runs a Spot Check (Back leaves, the last button
confirms); the deity and domains picker is shared with New Character. The Feat
title's count now reads `Elven Feat · 2 Feats left`.

## 41. Archetype button and new archetypes — design (2026-12-17)

**Asked:** a Spot Check–style button under Abilities for a character with no
Archetype (no flag); Archetypes for Clerics (Mystic Theurge, Paladin, Prophet)
and Bards (a martial one, a charmer). Asked to suggest one more of each.

**Answers so far:** every Class picks an Archetype at level 3 (one option per
Class is enough while archetypes are still being written; the games use Rogue,
Bard, Cleric and Barbarian); switching keeps Skills, Feats and spells; Mystic
Theurge buys arcane spells as a Wizard with half the points and keeps its
Cleric spells and abilities, all Lore aligned; Paladin is proficiencies only;
Prophet's luck (class level a day) spends on others' checks like Bardic
Inspiration, never against; Bard archetypes Scoundrel (martial) and Mountebank
(charm: Close, main action, out of combat with a willing talker, 10 minutes);
Inquisitor, Gravewarden and Loremaster wanted, with other abilities than first
suggested.

**Left open:** the new abilities for Inquisitor, Gravewarden and Loremaster,
and the Mountebank ability's name (options offered). Nothing built yet.

## 42. Spot Check screens look like level up (2026-12-17)

**Asked:** the Spot Check must use the level-up and creation displays exactly;
Skills showed no description. Verify every screen matches its level-up step
save the title.

**Done:** the server refused the creation catalog to a phone with a Spot Check
but no level owed, so the descriptions (Skills, Classes, spell icons and
unlock notes) were missing; it is now served while a flag is up. The box beside
Attributes is headed by the Confirm button's name, not `Level up`. Compared
each question with its level-up twin: same kinds, flags and drawing; only the
stage titles differ, and the Skills list offers every Skill (all re-picked).

## 43. Archetype abilities — more answers (2026-12-17)

**Asked / answered:** Inquisitor — Intimidate, Perception, Investigation
aligned; *Unflinching Gaze* (main action, Close, 4 mana, concentration) gives
the **Guileless** condition (defined in the conditions, not the ability: lies
are hard and slow to invent, prepared unadjusted lies are fine, Deception
bonuses suppressed, −2 Circumstance on all checks). Gravewarden — Perception
aligned (not Survival); Turn Undead already exists, and the spell that stops a
corpse rising is **Release the Soul** (pending, old_thread_project_summary.md),
so neither suggestion stands. Loremaster — *Bardic Knowledge* (Circumstance
bonus = Tier on Lore checks, +1 Luck = one reroll) and *Identify Weakness*
(after a successful Lore check identifying a monster, all allies a
Circumstance bonus = Tier on attacks against it for the rest of combat; not
tracked by the app yet). Mountebank's ability: **Winning Smile**.

**Left open:** Gravewarden's ability (Deathsense offered), the Prophet ability's
name, and whether Mystic Theurge's half-Wizard points count all Cleric levels.

## 44. Skills A–Z, Spot Check Confirm/Cancel, Bard advice (2026-12-17)

**Asked:** every Skill list A–Z (Recommended, All, Trained, the sheet); a
Spot Check has no Next but Confirm, which pops up the changes to confirm;
Back reads Cancel; a Bard choosing Skills sees an advice box above the
description, and a Perform type's description adds its spells (general
description only) and its Versatile Performance Skills.

**Answers:** with several questions, Cancel leaves from any of them, Next
moves on and only the last reads Confirm; the pop-up lists changes per class
or "No changes."; plain A–Z (the shade shows the category) and the player's
own sheet too; the Bard details only when choosing Skills (New Character,
level up, Spot Check).

**Done:** [spot_check.md](../spot_check.md), [player_creation.md](../player_creation.md)
→ Skills. Server: `question.last` and `changes` on `/api/spot_check`;
catalog `skill_advice` (config *Skill Choice Advice*) and `perform_details`.
App: A–Z lists and sheet, Cancel / Next / Confirm and the pop-up, the advice
box and Perform details.

## 45. Archetypes for Clerics and Bards; Choose Archetype (2026-12-17)

**Asked:** a button under Abilities for a character without an Archetype —
no flag, otherwise like the Spot Check buttons — and Archetypes for Clerics
and Bards (entries 42–43).

**Answers:** every Class with an Archetype takes one at level 3 (Archetype
Required Count 1; one option is enough, as the games use Rogue, Bard, Cleric
and Barbarian). The Prophet's luck ability is **Foretold**. The Mystic
Theurge counts every Cleric level: once an Archetype is taken its levels and
the Class's are one. The Gravewarden gains no ability for now (TODO).

**Done:** Cleric — Mystic Theurge (Arcana and Lore aligned, a second arcane
list bought as a Wizard with half the points, cast with Arcana, no medium
armour), Paladin (martial aligned, Athletics and Intimidate, heavy armour,
martial weapons), Prophet (Perform (Oratory), Foretold), Inquisitor
(Intimidate, Perception, Investigation; Unflinching Gaze → Guileless),
Gravewarden (Perception). Bard — Scoundrel (martial aligned, medium armour,
martial weapons), Mountebank (Winning Smile), Loremaster (Bardic Knowledge,
Identify Weakness). Conditions `guileless` and `won_over`. Level up and the
red **Choose Archetype** button ask the Archetype, then any second list.
[spot_check.md](../spot_check.md), [creatures_design.md](../../common/creatures/creatures_design.md)
→ Archetypes, [open_items.md](../open_items.md) → Archetypes (Gravewarden's
ability; Identify Weakness not tracked in combat).
