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
