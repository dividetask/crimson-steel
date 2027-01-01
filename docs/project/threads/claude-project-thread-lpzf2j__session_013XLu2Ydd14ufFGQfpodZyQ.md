# Thread log

- **Branch:** `claude/project-thread-lpzf2j` (started from `claude/temp-main` at v0.239)
- **Session:** `session_013XLu2Ydd14ufFGQfpodZyQ`

## 1. Major damage lowers the combat pool (2026-12-31)

**Said:** "Each point reduces max combat pool by 2. 9 major is 18 combat dice lost until the major damage is healed". Before it, in the project chat: "Major damage reduces combat pool and is impossible to heal during combat."

**Done:** built for characters and creatures alike.
- `Combat Pool Loss Per Major Damage: 2` in `conditions_config.yaml`; the rule is in Conditions → Damage, and the combat pool section points to it.
- It comes off last, after fatigue, so a point always costs 2 dice. It stops at 0.
- It takes effect at once: the dice left this turn drop too.
- Only major hit point damage counts, not major ability damage.
- The sheet's Combat Pool shows the lowered figure, and its popup names the loss.
- Nothing had to change for "impossible to heal during combat": Heal restores no major damage, Surgery takes hours, and Regeneration heals 1 an hour.

**Read as mine, open to correction:** the 0 floor, the loss counting at once, and ability damage left out.
