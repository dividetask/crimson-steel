# Thread log

- **Branch:** `TEMP-PRODUCTION`
- **Session:** `session_013XLu2ZMXtzyRpmBWogAnWY`

## 1. Spell screen by spell group (2026-12-18)

**Asked:** redo spell selection for New Character, level up and the Spot Check.
Every class gets the same view: the remaining count at the top, then a box of
spell groups (tapping one only changes the spells shown), then that group's
spells. A Cleric's tap picks or drops every version of the group; a Wizard's
picks or drops it and the tiers below; a Sorcerer's just that spell. A red note
on any spell taking a minute or longer to cast: *You can already cast this
spell using a ritual. Choosing this spell will allow you to cast it without
spending gold*.

**Answers:** a Wizard's drop takes that version and every **higher** one (as
before). The spells below the groups each show their full description. Bards
(and the other spontaneous casters) use the Sorcerer rule. A Mystic Theurge
picks twice: as a Cleric, then as a Wizard. A Feat's spell choice stays as is.

**Done:**
- `SpellPicker.groups`: group tiles (gold-framed once picked, *N picked* for
  one-by-one groups), the group in view shaded; below, every version with Tier,
  unlock note, cost, facts, the red ritual note and its description, fetched
  with `GET /api/creation/spell_versions` (any version's name gives the whole
  series; spec added).
- New Character (`CreationScreen`) and level up / Spot Check (`LevelUpScreen`)
  build their groups: `buy` / points / Arcane Study by series, a Cleric's
  series and a Bloodrager's spell as one-pick groups. The old amber
  "long time to cast" warning is replaced by the red note.
- Docs: player_creation.md → Spells, level_up.md.
- The website's DM New Character page is unchanged.

## 2. Caster types; Druid; a Beguiler-like Rogue Archetype (2026-12-18)

**Asked:** never call casters "wizard-like" etc.: there are three caster
types, **Divine** (Cleric), **Spontaneous** (Sorcerer, Bard) and **Prepared**
(Wizard, Arcane Trickster), and docs and code use those terms. Druid is
undecided (Wisdom-based, so maybe Divine, though it picks no deity; untested).
Also asked for thoughts on a new Rogue Archetype modelled on D&D 3.5's
beguiler: a Spontaneous Caster with a fixed spell list, how to build it and
what to call it.

**Done:**
- Glossary: added **Divine Caster**; Prepared Caster names its Classes.
- Replaced wording that used a Class to mean a caster type: player_creation.md
  → Spells (the tap rules), the spell screen's code comments, level_up_wizard.rb,
  the Mystic Theurge's comment in creatures_advancement.yaml and its Mystic
  Theurgy description in talents.yaml.

**Open:** Druid's caster type (it is `mode: auto` today: it knows every
druidic spell and picks none); whether to rename the `spell_selection` mode
keys (`domain` / `points` / `arcane_study`); the Rogue Archetype's design and
name.
