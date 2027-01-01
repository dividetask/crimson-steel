# Thread log

- **Branch:** `claude/project-thread-mepgiq` (started from `claude/temp-main` at v0.237)
- **Session:** `session_013XLu2cRiFy5kQk8nvRFQiE`

## 1. Rate the damaging spells by power (2026-12-31)

**Asked:** "Let's make a list of each damaging spell and rate them based upon potency. Is any overpowered or underpowered?" "Potency" was read as overall strength for the tier, not affliction potency.

**Done:** every damaging spell simulated at Tiers 0 to 3 against the campaign's and bestiary's enemies of its own tier, and rated against Fire. The list, numbers and assumptions are in the project's files: `spells/damage_spell_ratings.md`. No spell was changed.
- Overpowered: Spiritual Weapon (T2, T3), Acid, Cold (T1 to T3), Fear (T2, T3), Spark Shower (T2, T3).
- Underpowered: Call of Kali Ma, Harm, Poisonous Vapors, Poisonous Cloud, Overwhelming Grief.

**Open (with the author):** which of the suggested fixes to make. Rending Chord was rated on its unbuilt draft; armor and afflictions are still being discussed in the project chat.

## 2. Major damage and Call of Kali Ma's paralysis (2026-12-31)

**Said (in the project chat):** "Major damage reduces combat pool and is impossible to heal during combat. / Why wouldn't the paralysis cost a turn?"

**Done:** rated again with each point of major damage costing one combat die for the rest of the fight. The list is revised.
- Call of Kali Ma: T0 and T1 stay underpowered, T2 is a little weak, T3 is on par. The fix first suggested (more damage and a later save) is too strong at T2 and T3.
- The later save is passed more often because nothing is rolled against it. The paralysis still leaves the target helpless until its next turn.
- Vines' strikes have a threshold of 0, so about half their damage is major: now "strong". The Rending Chord draft names no threshold; at 0 it would be overpowered. Radiant damage is major against undead.

**Open (with the author):** neither the book nor the app lowers the combat pool for major damage. How many dice a point costs, and whether to write and build it.

## 3. Call of Kali Ma: the later save (2026-12-31)

**Said (in the project chat):** "Move the save to the end of turn", replaced before it was pushed by "Actually instead of moving it to the end of turn keep it where it is and just make the paralysis last till next turn on a failed save but remain for the turn on success".

**Done, on `claude/temp-main`:** the save stays at the start of the target's turn. Made, the paralysis ends when that turn does; failed, the target takes the damage and stays paralyzed until its next turn. New value `on_success: end_of_turn` for a free `target_escape_save`, used by Tiers 2 and 3. Tier 1 has no paralysis, so it is unchanged. Damage is still dealt by the DM.

Rated again: T2 on par at 2 major damage (a failed first save now always costs a turn, 0.8 turns a cast). T3 strong (0.65 turns for each enemy in the area). T0 and T1 stay underpowered.

**Open (with the author):** the damage. Suggested: T0 and T1 a quarter of the attribute plus bonuses, T2 stays 2, T3 its tier (3) instead of tier + competency. What major damage does to the combat pool is still unanswered.
