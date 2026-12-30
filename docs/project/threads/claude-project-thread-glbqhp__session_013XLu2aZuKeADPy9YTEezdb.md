# Thread log

- **Branch:** `claude/project-thread-glbqhp`
- **Session:** `session_013XLu2aZuKeADPy9YTEezdb`

## 2026-12-30 — List each player character's abilities and which are implemented

**Asked:** a full list of each player character's abilities and which ones are implemented. (The same message asked about wand charges and Temp production's items of interest; other threads have those.)

**Done:** no code or data changed. Stumpy, Olga, Lysander and Cottonballs were loaded in the game code on `TEMP-PRODUCTION` and `claude/temp-main`, with the campaign's data, and each ability and named item was checked for whether the game applies it. The full list is in the Claude Doc *Player character abilities: what works*.

**Found, all still open:**

- **Primal Tenacity, Danger Sense and Better Lucky Than Good are never offered.** Class abilities are granted in snake_case (`primal_tenacity`); `encounter_attack_ui.rb` and `encounter_damage_reactions.rb` look for the display name (`Primal Tenacity`).
- **Casting Training, Silver Tongue and Trapfinding** never reach a roll: nothing applies an ability's `skill` modifiers.
- **Martial Devotion**'s +2 shows on the sheet but not in the attack roll (its `attack` modifier is read only by the sheet).
- **Martha (Footwraps)** is a description only.
- **Lysander's picks** `create_illusionary_sound` and `auditory_hallucination`, and `repair` in the ritual book, are not in the spell catalog and are ignored.

## 2026-12-30 — Fix the names that hid three abilities

**Asked:** by the project's coordinator, not the author: fix the naming bug only, and open a pull request for the author to review and merge.

**Done:** `claude/temp-main` merged in, as the fix belongs to its code. Primal Tenacity, Danger Sense and Better Lucky Than Good are now found by their catalog names (`granted_ability_names`) and offered, to monsters that have them too. `spec/api_strike_spec.rb` aimed at the example Bard, who can now answer with Better Lucky Than Good without Combat Pool; it aims at another creature.

**Open:** Better Lucky Than Good is offered against weapon attacks only, though its text says "an attack or spell". The other findings above wait for the author.
