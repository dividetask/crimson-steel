# Thread log

- **Branch:** `claude/project-thread-vubrs8` (started from `claude/temp-main` at v0.289)
- **Session:** `session_013XLu2YQFqCs91m82AjYkcB`

## 1. Druids get all druid spells (2027-01-02)

**Asked** (Brett, project chat, 05:36, after being asked whether to add druid spells to the app next): "Druids should always get all druid spells"

**Done:** an Attuned Caster's Class (`spell_selection.mode: attuned`, the Druid) now grants every variant of every spell that lists Druidic, at every tier up to the creature's own. Nothing is picked or stored: the list is read from the catalog, so existing druids have them and later spells follow.

- The Ranger and the Domain Druid inherit it, as Druid archetypes.
- "All" is read as including advanced spells, which no druidic spell is today. Drafts are left out.
- The level-up summary says "every druidic spell of Tier 0 to 1" in place of dozens of names.
- No creature's data changed.

This closes the wait recorded in `claude-temp-main__session_013XLu2ZMXtzyRpmBWogAnWY.md`, entry 6.

**Open:** not tried on a tablet.
