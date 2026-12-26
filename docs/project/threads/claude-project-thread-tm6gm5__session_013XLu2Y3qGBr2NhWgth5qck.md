# Thread log

- **Branch:** `claude/project-thread-tm6gm5`
- **Session:** `session_013XLu2Y3qGBr2NhWgth5qck`

## 1. Betatest for the next session (2026-12-26)

**Asked:** do not touch `main`; betatest the project so that it runs without issues next session (less than two weeks away, on a Thursday).

**Done:** `claude/temp-main` (v0.152 a, then v0.153 a) tested on a copy of `data/`: the specs, simulated fights with four player tablets and a DM tablet, the out-of-combat routes, and the DM website in a browser. Three bugs found and fixed (v0.154 a), on the project coordinator's go-ahead; the author has not approved them yet, and reviews them in the pull request:

- A Ritual drawn on a tablet failed after taking its gold: the route called a private method (`spend_reaction_mana`).
- Mana spent above Mana Max (Stumpy: 30 of 22) was not capped, so a night's rest showed no Mana back.
- With a first Claw held for Rend, the tablet still offered every attack; only the second Claw, at the same target, is accepted.

**Left open:** nothing was tried on a real tablet (app, hotspot, sound), nor were map drawing, tokens and fog. Asked of the author: correcting Stumpy's Mana and removing Test Scene in `data/`. `device-logs/` was not emptied for this new branch: the pull request would delete `claude/temp-main`'s own.
