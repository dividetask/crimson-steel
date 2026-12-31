# New Character (app)

A player builds their own level-1 Player Character on the app. The DM's
browser wizard ([character_creation_stub.md](../common/ui/character_creation_stub.md))
is separate and unchanged.

## Starting it

On the Status page's device table the DM picks **New character** for a device
([device_assignment.md](device_assignment.md)). The device's record carries
`new_character: true` and no Character; `/api/hello` answers
`new_character: true`, and the app shows the New Character screen in place of
its tabs. Picking anything else for the device ends it.

## The steps

What each step looks like: [new_character.md](../tablet_design/new_character.md). The rules:

- **Order:** Race, Class, Skills (with the Attributes), Feats, Deity, Spells, Levels, Equipment, Name, Review, with the [tutorial](#the-tutorial)'s pages between them. Feats only when the choices give a Feat Slot, Deity for the Cleric, Spells for a class that picks them at level 1, Levels when the character starts above level 1, Equipment never on a rebuild.
- **Every choice is kept** when going back, in the app's memory only: closing the app's process or restarting the tablet loses it.
- **The player's name is not asked for** (author, 2026-12-11: players would enter their character's name); the DM is to add it later, which is not built yet.
- **The numbers** on the sheet (Race, Class, Skills, every level question) are worked out by the server from the choices so far (`POST /api/creation/preview`). Until a race and a class are both chosen, each is the lowest any race or class not chosen yet could give.
- **Attributes** are bought with the point buy from the first step on.

1. **Race.** The playable races; the picked one's description, size, speed, adjustments and abilities; an ability that gives a Feat Slot lists the Feats it offers by name.
2. **Class.** Its good saves, summary, armor, weapons and every ability by level; its Archetypes (`class_descriptions.yaml`) can be looked at but none chosen: an Archetype comes at level 3. Changing the class drops the Skills the old one added, the Spells, deity and domains, and any equipment the new class doesn't offer.
3. **Skills.** **Recommended** first: the class's list (character creation config → *Recommended Skills*) and its required Skills, plus every Skill of the character's highest Attribute, less any recommended Skill of the lowest that isn't required (ties count; with every Attribute equal, neither applies). The list follows the Attributes as they change. A Set Skill brought in by the Attribute is listed once (*Profession (any)*), never by each of its subjects. An Archetype adds its own list (same config, by the Archetype's key); until the character has an Archetype, every Archetype's Skill the Class doesn't already recommend is listed with the Archetype's name (*Arcana (Arcane Trickster)*). A trained Skill leaves Recommended and comes back when untrained; a Set Skill stays, for another subject. Then **All**: every Skill the class can train. Every Skill list — Recommended, All, the Trained Skills, and the sheet's own Skills — is A–Z by name (a Set Skill by its own name, *Lore (History)* under L). Each Skill's shade shows its category for the class; a Set Skill's subject has the shade of its own category (the class's `skill_rates`): a Cleric's *Lore (Religion)* is Aligned where its other Lores are not.
   - More may be trained than allowed (Remaining goes negative). Remaining is the Class's picks plus the Intelligence modifier; a trained Skill's Prowess is ranks + Attribute modifier, from the server's preview; its description gives the Prowess worked out in words read from the formulas (catalog → `prowess`).
   - A Class with advice (character creation config → *Skill Choice Advice*: the Bard's on choosing performance types) shows it here, on level up and on a Spot Check — nowhere else. A Bard looking at a Perform type also sees the Skills it stands in for with **Versatile Performance** and its own **Spells** (those that name that performance), each with its general description (catalog → `perform_details`).
   - A Set Skill (Craft, Game, Lore, Perform, Profession) has one row; it lists its Defined Skills not yet taken plus **Custom…**, which asks for any subject.
   - A Class's required Skills (character creation config → *Required Skills*: Wizard Arcana, Sorcerer Evocation, Druid Druidic, Cleric Invocation, Bard any Perform, Rogue Perception) are trained on arrival and can't be untrained. A required Set Skill holds a *Perform (choose one)* place until one is picked; the last Perform left can't be untrained, but with two either may go. They count against the Skill Picks.
   - One Craft, Game or Profession Skill is free (character creation config → *Optional Skill*).
   - Next needs every attribute point spent and Remaining at exactly 0.
4. **Feats**, when the race, class or Skills give a Feat Slot ([feats_design.md](../common/feats/feats_design.md)). A Feat whose Prerequisites are not met can't be taken, with the reason. A Feat that asks for a choice (a Spell, a Skill, an Attribute…) asks once taken. In a Slot of one, taking another Feat swaps it for the one taken. A Slot whose list is empty is left out. Next needs every Slot filled and every choice made.
5. **Deity**, for the Cleric. Only the deities in deities.yaml → `Selectable` (Karthak and Kesser for now) can be chosen. The chosen deity's favored domains come first, then the rest, then the forbidden ones (never picked). A domain's ability (its Channel Divinity) counts only when the chosen deity favors the domain. A deity's unique ability is its level-4 Channel Divinity, when it has one. Next needs a deity and every domain.
6. **Spells**, for a class that picks them at level 1: spell points (Bard, Sorcerer), Arcane Study (Wizard), or spell series from the class and the chosen domains (Cleric). Next needs every point or pick spent. The same screen serves level up and the Spot Check, and, with nothing to pick, the website's Compendium ([compendium.md](compendium.md) → The Spells view). A Tier above the character's is marked with the level that opens it (catalog → `tier_levels`); the versions come from `GET /api/creation/spell_versions?name=`. The spells of the group in view, with their descriptions, fill an area of fixed height (40% of the screen) below the groups, scrolling when longer. Above the group's first version, the Class's talents that change the series come first (a talent's `spells:` list in talents.yaml; catalog → `spell_talents`: Mage Hand Legerdemain above Mage Hand for an Arcane Trickster), then every condition any of its versions inflicts, and every glossary term its description uses from `Spell Screen Terms` in abilities_config.yaml (Light Level, for light and darkness), is defined once (name and what it does; each Light Level on its own line, its name in its own color, as in the website's Compendium; `conditions` in each version from `spell_versions`): those its data names, and those its description names, but for words a description uses as plain English (*casting*, *held*, *compelled*, *blind*). Groups are six across. Each School has a row of its own; its Subschools share that row, side by side, each box as wide as its groups and never under two cells, even with one group. A box under three cells takes three when the next box, of three cells or fewer, would otherwise end the row stretched and still fits beside it, so the two share the row evenly. A box that doesn't fit, with two or more cells left on the row, wraps: its name, description and first groups in those cells, the rest of its groups across the whole row below, in one L-shaped frame; with one cell left it starts the next row. The last box of each row stretches to fill it, so its description has the room. A tap on a School or a Subschool opens it larger in a pop-up (bigger type and icons, three groups across): its groups only; a tap on one closes the pop-up and puts that group in view below. A spell cast with a Skill other than the Class's casting Skill (catalog → `casting_skills`) says *Cast with* and its Skills (Sift: Perception). A required spell (`required_spells` in the Class's spell selection: an Arcane Trickster's Mage Hand) is ticked from the start, says *Required*, costs its points and cannot be unticked; the server refuses picks without it. Once above a group, not on each version, a warning says the character can already cast *these spells*, never listing the versions (a lone one is named), as a ritual (a minute or longer to cast, a Skill it holds Ritual Casting or Sacred Rites for, a Tier no higher than its own) and every Skill they can be cast with, but only when the character holds Ritual Casting for a Skill that casts it (sheet → `ritual_skills`; a Wizard and an Arcane Trickster hold it for Arcana), or Sacred Rites for an Invocation spell (a Cleric). Picking goes by the caster type ([creatures_glossary.md](../common/creatures/creatures_glossary.md)):
   - **Divine Caster** (Cleric): any version picks or drops the whole series.
   - **Prepared Caster** (Wizard, Arcane Trickster): a version and every lower version of its series; dropping one drops it and every higher version.
   - **Spontaneous Caster** (Sorcerer, Bard, and the Bloodrager, which knows a number of each Tier): just that spell.
   - A Mystic Theurge picks twice: as a Divine Caster, then its arcane spells as a Prepared Caster.
7. **Levels**, when the character starts above level 1: the party's level (Status → Player options), or a rebuilt character's own level if higher ([level_up.md](level_up.md), [rebuild_characters.md](rebuild_characters.md)). Each level is asked exactly as a level up asks it. The levels are taken only on Confirm, and Review shows the sheet they leave (`POST /api/creation/levels`).
8. **Equipment.** Armor, shield, melee weapon and ranged weapon, and an instrument for a Bard: only non-magical items the class is proficient with, or none. The starting gear comes too.
9. **Name.** At most 40 characters of letters, numbers, spaces, apostrophes, hyphens and periods; spaces at either end are dropped; the server refuses any other (see *What the server checks*).
10. **Review.** The finished sheet, its Items included (the picked equipment equipped, the starting gear carried), then anything still missing. Confirm creates the character, gives it its items, and assigns the device to it; the app then opens on its tabs.

## The tutorial

A rules introduction read on the way through the steps, on a new character and on a rebuild alike. It cannot be skipped: its pages are steps, so Next and Back turn them one at a time. The DM's browser wizard does not show it.

| Part | Shown | Pages |
|---|---|---|
| **Fundamentals** | Before Race | Tier; magic toxicity; dice; attributes, ranks and dice. |
| **Class guide** | After Class, for a class that has one | The class's key abilities, and its Archetypes. A spellcaster's also has: spells to consider, rituals and the Ritual Casting feat, spirits and Hearsay, wands. |
| **Combat** | Before Equipment (before Name on a rebuild) | The combat pool and actions; initiative. |
| **Gear** | Before Review | Every Item the character holds, with what it does; guidance, magic weapons and magic armor. |

- **Classes with a guide:** Barbarian, Bard, Cleric and Rogue (author, 2026-12-31: the four classes played now). The Rogue's holds the Arcane Trickster's spellcasting pages, since an Archetype is chosen only at level 3. Any other class goes from Class straight to Skills.
- **The text** is `creatures/creation_tutorial.yaml`, served with the catalog (`GET /api/creation` → `tutorial`) as the blocks the Compendium tab draws ([lib/doc_blocks.rb](../../lib/doc_blocks.rb)), so a wording change needs the server only. It takes `{{Config Key}}` substitution as the design documents do.
- **The Bard's performances** are built from the catalogs, never written out: each Perform skill as an instrument or a performance with its description (skills.yaml), and a table of each with its Versatile Performance skills and the spells only it casts (as the Skills step shows them).
- **Spells to consider** name spell series by key in three lists: like a D&D spell, iconic here, and not what its name suggests. A test checks each is still offered to the class.
- **The character's Items** (author, 2026-12-31: a character is to know about all of its items, the mechanics of each, though not each potion or scroll). Every Item it holds has a row, under *Worn and wielded* or *Carried*: on a new character the picked equipment and starting gear, on a rebuild what the character holds (`POST /api/creation/preview` → `gear`). A row says, a line a point:
  - a weapon's damage type, base damage, speed, threshold and bleed;
  - its magic as its card on the sheet has it (`ItemMechanics`): a weapon's +X and enchantment, an armor's damage reduction and resilience, an item's guidance;
  - a wand's rule and its spell's description;
  - an alchemical item's rule and damage type;
  - its own description, which is all an Item the rules do not know (a unique item) has: the DM writes it on the Item;
  - each ability it grants, with its cost and description.
- **Potions, oils, orbs and scrolls** have one row a kind, with the kind's rule (`creation_tutorial.yaml` → `Item Kinds`) and the names of those held.
- **Pictures.** A page can hold one picture, above or below its text, and its rows a small one each.
  - **Diagrams** are drawn by the server from the rule values ([lib/tutorial_diagrams.rb](../../lib/tutorial_diagrams.rb), `GET /api/tutorial/diagram/<name>-<digest>.svg`): the tier ladder, the magic toxicity gauge, a sample roll, prowess to dice, a combat pool spent over a turn, initiative compared, and two guidance bonuses that do not add up.
  - **Pictures on file** are under `public/`: the spell icons beside the spells to consider, each Item's icon, the Perform skills' icons, a portrait token for each Archetype.
  - **A picture not made yet** is named in the file with a `note` of what it is to show. The tablet leaves it out; it appears once its file is in `public/tutorial_images/` under that name, with no other change.
- **What the tablet shows** a character, as text with each picture named where it stands: `bundle exec ruby bin/tutorial_walkthrough.rb <name>` (or `--class <key>`). It reads a copy of `data/`.
- **Nothing is explained twice** (author, 2026-12-31): magic toxicity has the one page, in Fundamentals.
- **Reading time:** the longest path (the Bard's) is about 2,000 words before the character's own Items, some ten minutes.

## Configuration

| File | Provides |
|---|---|
| `creatures/character_creation.yaml` | `Player Attribute Allocation` (starts at 9, 15 points, 7–16), `Required Skills`, `Recommended Skills`, `Optional Skill`, `Skill Category Descriptions`, `Skill Choice Advice`, `Starting Gear`, `Instruments`. |
| `creatures/race_descriptions.yaml` | Each playable race's description. |
| `creatures/class_descriptions.yaml` | `armor_proficiencies`, `weapon_proficiencies`; an Archetype's `summary`. |
| `equipment/equipment_config.yaml` | Each weapon's `proficiency` (simple or martial). |

A new Player Character is Tier 1 at level 1 (the `player_character` Tier
Breakpoints), so every Attribute gets the Tier 1 inherent bonus.

## Routes

Only a device marked New character; any other gets `409 not creating`.

| Route | Does |
|---|---|
| `GET /api/creation` | The catalogs: point buy, races, classes (features, skill groups, spell selection, equipment options, starting gear), skills, and the [tutorial](#the-tutorial). |
| `POST /api/creation/preview` | Body `{ "choices": {…}, "answers": [...]? }`: `{ errors: { step: [...] }, sheet, feat_slots, levels_owed, gear }` — what each step still lacks, the sheet once race and class are chosen (with `answers`, as the levels leave it), the Feat Slots with their options, and the levels past 1 owed. Not a change: live updates are not told. |
| `POST /api/creation/levels` | Body `{ "choices": {…}, "answers": [...] }`: where the levels' answers lead, as `POST /api/level_up` answers. Not a change. |
| `POST /api/creation` | Body `{ "choices": {…}, "answers": [...] }`: creates the character, takes its levels and assigns the device: `{ id }`, or `422` with the first error. |

`choices`: `player`, `name`, `race`, `class`, `attributes` (base scores),
`skills`, `feats` (`[{ feat, grant, choice }]`), `spells`, `deity`, `domains`, `equipment`
(`armor`, `shield`, `melee`, `ranged`, `instrument`).

### What the server checks

Nothing a device sends is used as it comes (`PlayerCreation.clean`): every
value is read as one line of text without control characters, cut to 80
characters, and a list to its first 100 entries.

- **Name:** at most 40 characters; letters, numbers, spaces, apostrophes,
  hyphens and periods only. A name that fails is an error on the Name step, and
  the preview's sheet reads **Unnamed** rather than showing it.
- **Skills:** each a Skill of the catalog, or a subject of a Set Skill written
  `family_subject` in lower-case letters, digits and underscores, and one of
  the family's own subjects when it has any (Lore, Perform). Any other is
  named under *Unknown skills* and left out of the previewed sheet.
- **Domains:** each a domain of the catalog.
- Race, class, deity, spells, Feats and equipment are checked against what the
  catalog offers.

## Not built

- **The Cleric's deity's favored weapon** is not offered: deities name no
  weapon yet.
- **A Wizard's spellbook** is not among the starting gear.
- **The tutorial** has no guide for the Druid, Fighter, Sorcerer or Wizard.

The same steps rebuild an existing character, its old choices filled in: [rebuild_characters.md](rebuild_characters.md).
