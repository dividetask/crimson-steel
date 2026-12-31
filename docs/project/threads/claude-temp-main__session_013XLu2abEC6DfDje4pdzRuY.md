# Thread log

- **Branch:** `claude/temp-main`
- **Session:** `session_013XLu2abEC6DfDje4pdzRuY`

## 1. A tutorial in New Character and Rebuild Character (2026-12-30)

**Asked:** rework the create-character and rebuild-character processes to
include a tutorial / rules introduction. It starts with a very short
explanation of tier. Picking a class gives important information, such as the
differences between instruments. It should take less than 30 minutes to read.

**Done:** nothing built. Seven questions asked: where the tutorial sits in the
steps; which rules it covers beyond the steps; what "instruments" means; who
writes the text; whether it can be skipped and whether a rebuild shows it;
what the 30 minutes counts; whether the DM's browser wizard changes.

## 2. Where the tutorial sits (2026-12-30)

**Answered (question 1 only):** before choosing a race, briefly explain
fundamentals like magical tier. Assume races and classes are obvious. After
the class is picked, a quick rundown of its important aspects. Before spells,
a quick rundown of the spells offered to the class that are similar to D&D's,
and of its iconic spells.

**Done:**
- Draft text in `docs/common/creatures/creation_tutorial.yaml`, for review;
  nothing reads it yet ([player_creation.md](../player_creation.md) → Not
  built). Three parts: **Fundamentals** (five pages: tier, dice, attributes and
  skills, the combat pool, hit points / mana / magic toxicity), a **Class
  Rundown** per class, a **Spell Rundown** for Wizard and Sorcerer (shared),
  Cleric, Bard and Druid: an intro, the series like D&D spells, the iconic
  ones, and those that share a D&D name and differ (Healing Word).
- The Bard's rundown holds a `perform types` chart to be built from the
  catalog (instrument or not, the spells only that type casts, its Versatile
  Performance skills), since those lists change often.
- Every spell named was checked against what the server offers its class.
  Longest path (Bard) about 1,100 words, five to six minutes of reading.

**Open:**
- Is the text right; which spells to list.
- `skills.yaml` marks Perform (Sing) as an instrument.
- A Druid has no Spells step: where its spell rundown shows.
- Skipping the tutorial, and whether a rebuild shows it.
- Whether the DM's browser wizard changes (assumed not).

## 3. The outline, and building it (2026-12-31)

**Asked:** a new outline in place of the draft's.
- **Fundamentals, before Race:** four short pages: tier; magic toxicity; dice; attributes and skill rank in relation to dice.
- **Class rundown, after Class,** four to six points a class. All spellcasters: the Ritual Casting feat; spirits and the Hearsay spell; important spells to consider; wands. Bard: the performance options with descriptions; each performance's Versatile Performance and own spells; Bardic Performance and Unsettling Words. Barbarian: rage mechanics; Uncanny Dodge; Cleave and other worthwhile feats.
- **Each Archetype offered.**
- **Somewhere before the end:** the combat pool and actions; initiative; magic toxicity.
- **Right before Confirm:** the items of note they hold; the guidance bonus on magic weapons and armor.

**Decided by the author:**
- Sing is an instrument.
- Only the four classes played now: Barbarian, Bard, Arcane Trickster (with the Rogue) and Cleric.
- No skipping the tutorial. A rebuild shows it.
- Only the tablet's New Character and Rebuild Character; the DM's browser wizard is unchanged.

**Done:**
- `creation_tutorial.yaml` rewritten to the outline; the Druid, Fighter, Sorcerer and Wizard text is gone.
- Server: `lib/creation_tutorial.rb` renders the pages into the catalog (`GET /api/creation` → `tutorial`); the preview names the Items of note (`notable_items`). Spec: `spec/creation_tutorial_spec.rb`.
- App: four tutorial steps in `CreationScreen.kt` (before Race, after Class, before Equipment, before Review), turned a page at a time by Next and Back.
- Rules in [player_creation.md](../player_creation.md) → The tutorial; the screen in [new_character.md](../../tablet_design/new_character.md) → Tutorial pages.

**My readings, for the author to confirm:**
- Magic toxicity is asked for twice: a short page in Fundamentals on what it is, and the numbers with wounds before Equipment.
- The separate rundown before the Spells step is now the class guide's *Spells to consider* page.
- The Arcane Trickster's caster pages sit in the Rogue's guide, as the Archetype is chosen at level 3.
- The Cleric and Rogue got pages of my choosing (deity and domains, healing; Sneak Attack, skills and senses).
- Items of note are the magical ones. Starting gear is mundane, so a new character sees *You hold nothing magical yet.*
- Which Barbarian feats are worthwhile and which spells are listed are my picks.
