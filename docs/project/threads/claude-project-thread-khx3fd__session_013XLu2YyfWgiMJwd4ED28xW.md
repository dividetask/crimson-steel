# Thread log

- **Branch:** `claude/project-thread-khx3fd` (started from `claude/temp-main` at v0.234)
- **Session:** `session_013XLu2YyfWgiMJwd4ED28xW`

## 1. Ask for a spell area's saves after the cast (2026-12-31)

**Asked:** in the project chat, item 7 of a list of leftovers: "the app only asks for saves when the spell is cast, not when a creature walks in later. Automate that as separate work, after this branch?" The author: "Yes". The coordinator added the save at the end of a turn there, where the spell's text says so (Lesser Web, Quicksand), and to work from `claude/temp-main`.

**Done:**
- A creature moved into a zone, or ending its turn in one, is asked the save its spell names: Web, Strangling Vines and their series, the Create Pit series (entering only) and Quicksand. Rules: encounter_design.md → *Area Saves*.
- The save waits in the DM's notice on the website and in the DM tablet's requests: Approve (with a fudge and Circumstance), or Deny. A player with a tablet then rolls it there; anyone else's is rolled at the Approve and kept off the players' tablets. The app needed no change.
- What a save lays ends with the zone at the latest. A creature is not asked when no result could do anything new to it.
- A creature that cannot react fails a Strength or Dexterity save of this kind without a roll, by the rule already written.
- Quicksand follows its text: failing the Dexterity save of the cast now asks the Strength save (before, it was held at once), and each failure goes one step deeper: held, pinned, buried. Buried is no condition, so the DM handles it.

**My readings, not ruled by the author:** the DM approves each of these saves, as for the saves at the start of a turn. Only where a token stops counts, so one dragged through an area and out is the DM's call; so is an area moved over a creature.

**Left out:** the saves at the start of a turn (Smoke Cloud, the smaller motes of Shooting Stars) are still called for by the DM.

## 2. Merge into temp-main (2026-12-31)

**Asked:** whether the area saves should be merged into `claude/temp-main`. The author, in the project chat: "Yes".

**Done:** merged into `claude/temp-main` (v0.236 a). v0.235 of this branch had built. Not tried on a tablet yet.
