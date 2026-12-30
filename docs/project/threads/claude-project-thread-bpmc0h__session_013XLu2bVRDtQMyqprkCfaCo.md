# Thread log

- **Branch:** `claude/project-thread-bpmc0h`
- **Session:** `session_013XLu2bVRDtQMyqprkCfaCo`

Project thread "Fix Back a Turn behavior". Built on
`claude/project-thread-13xxim` at v0.236.

## 1. Back a Turn changes only the turn and the Main Actions (2026-12-30)

**Asked:** answering whether a mistaken End Turn should be undone completely
when nothing has happened since: "Back a turn only changes whose turn it is,
gives them their main actions back and nothing else."

**Done:** the special case is gone, with the copies of the fight it kept
(`lib/turn_undo.rb`, and the `snapshot`/`restore!` only it used).
`Encounter::State#back_turn` now grants the creature its Main Actions anew.
Rules: [encounter_design.md](../../common/encounter/encounter_design.md) →
*Back A Turn*, [encounter_tests.md](../../common/encounter/encounter_tests.md)
→ Back A Turn, [device_assignment.md](../device_assignment.md) → DM tools.

**Read from the answer, not said by the author:**
- "Main actions back" is as many as a turn gives now: two, one while
  `distracted`, none while `stunned`; also when they were already spent.
- The Combat Pool is not refilled, and a full round attack that had ended
  stays ended.
- Kept as it was: ending the turn given back runs no end of turn a second
  time, and returns to the creature that was up, its turn as it left it.

**What follows from it:** a channel or long cast the mistaken End Turn ended
stays ended, a Condition counted in turns has lost one, a Round that passed
stays passed, and a creature that died at its End Turn gets no turn back.

**Checked:** the whole suite, 3196 examples, 0 failures, 1 pending (the Simple
Combat scenario).
