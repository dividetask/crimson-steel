# Level Up

While a Character is below the level the DM set, its tablet shows **Level up**
in place of everything else, with no way out until the levels are taken. Inside
New Character and Rebuild it is the Levels step
([new_character.md](new_character.md)). The rules (which questions, in what
order, what the server checks): [level_up.md](../project/level_up.md).
Notation: [README.md](README.md).

## Frame

```
┌────────────────────────────────────────────────┐
│ Garroth — Level Up — Level 4: Choose Class①  ⚙ │
├────────────────────────────────────────────────┤
│ (the sheet's top, as New Character's)          │
├───────────────────────┬────────────────────────┤
│ ATTRIBUTES②           │ LEVEL UP③              │
│ Strength      14      │ Which Class gains the  │
│ Dexterity     12      │ level?④                │
│ …                     │ ╭────────────────────╮ │
│                       │ │ Bard 3 → 4         │ │
│                       │ │ A NEW CLASS        │ │
│                       │ │ Fighter 1          │ │
│                       │ ╰────────────────────╯ │
├───────────────────────┴────────────────────────┤
│ (description of the option in view)⑤           │
│╭──────────────────╮                            │
││ { BACK } { NEXT }⑥│                            │
│╰──────────────────╯                            │
└────────────────────────────────────────────────┘
```

| # | Part | Text / looks |
|---|---|---|
| ① | Title | *\<Name\> — Level Up — Level \<N\>: \<stage\>*; *… — Confirm* once nothing is left to ask (*Levels* inside New Character) |
| ② | Attributes | The sheet's own, read only (full names, 15 sp; scores 16 sp bold), except on the attribute question |
| ③ | Level up place | *LEVEL UP* (Section), then, top to bottom: the recap once every question is answered (*Level \<N\>* lines 16 sp Gold bold, the rest 14 sp Dim); a refusal from the server (14 sp Amber bold); the question's title (17 sp bold) and its answer part; *Ready to level up.* (16 sp bold) once nothing is left |
| ④ | Option list | A card capped at 45 % of the screen's height: group headers 12 sp Faint bold caps; rows 16 sp, the picked one Gold on Surface high; a Class the character has bold; where several may be picked, *☑  * / *☐  * before each, ticks stopping at the count |
| ⑤ | Description | The option in view (below), in the fixed box at the bottom |
| ⑥ | Button bar | As New Character's |

The sheet page, its sizes and its scroll boxes are New Character's
([new_character.md](new_character.md) → The sheet page). A spell question
replaces the whole page with the spell screen.

| Button | Greyed when | Tap |
|---|---|---|
| **Back** | No answer given yet (inside New Character: never; it goes to the step before) | Drops the last answer, however many levels back |
| **Next** | The question is not answered (40 %; no flash) | Answers |
| **Level up** (*Next* inside New Character) | — | Shown once nothing is left to ask. Asks first (below). |

**Level up asks:** an Alert titled *Level up* — *Take this level? They cannot
be taken back.* (*Take these \<N\> levels? They cannot be taken back.* for
several) — **Level up** / **Not yet**.

## The questions

| Question | Stage | Title | Answer part | Description box |
|---|---|---|---|---|
| Which Class | *Choose Class* | *Which Class gains the level?* | Option list: *\<Class\> \<n\> → \<n+1\>* for each Class it has (bold), then *A NEW CLASS* and *\<Class\> 1* | The Class: its name (18 sp bold), summary (15 sp Dim); a Class it has shows only the level being taken, as *LEVEL N — THIS LEVEL*; a new Class every level; then *Archetypes: \<a, b\>* (13 sp Highlight) |
| Archetype | *Choose Archetype* | *\<Class\> Archetype* | Option list (one must be chosen) | Its name, summary and levels |
| Attribute picks | *Choose Attributes* | *\<n\> × Attribute +\<bonus\>* | *\<n\> remaining* (15 sp bold; Gold, Dim at 0), and the Attributes place becomes the picks (below) | Empty |
| Skills | *Choose Skills* | *\<Class\>: \<n\> new Skill(s)* | New Character's Skills screen ([new_character.md](new_character.md) → Skills): its Skills box under the title; under the read-only Attributes, *TRAINED SKILLS* with only *\<n\> Remaining* (15 sp bold). Picks past the count are undone. | The Skill in view |
| Versatile Performance | *Versatile Performance* | *Versatile Performance* | Option list: *Perform (Dance) (Acrobatics, Fly)*; then a Skills screen (stage *Choose Skills*, title *\<Class\>: \<n\> Skills*) opening with *RECOMMENDED DROPPED SKILLS*, the Skills trained now ticked | The option in view |
| Deity | *Choose Deity* | *Deity* | Option list | — |
| Domains | *Choose Domains* | *\<n\> domain(s)* | Option list, several: *FAVORED BY \<deity\>*, *OTHER DOMAINS* | — |
| Spells | *Choose Spells* | *\<n\> spell series* or *\<n\> Tier \<T\> spell(s)* | The spell screen ([new_character.md](new_character.md) → Spells): a refusal, the title (17 sp bold), *\<left\> of \<n\> remaining*, the groups and their versions; any version picks its group | (on the screen) |
| Buy Spells | *Buy Spells* | *\<n\> Spell Point(s)* / *\<n\> Arcane Study Point(s)* | The spell screen with *\<left\> of \<points\> points remaining*; each version's cost reads *2 points · in place of \<X\>*. Arcane Study ticks a version's lower versions and unticks its higher. On a rebuild the old spells start ticked and the counter can be below 0; Next waits until it is not. | (on the screen) |
| Feats | *Choose \<Slot\>* (*Choose Arcana Feat*) | *\<Slot\>*, or *\<Slot\> · \<n\> Feats left* | Option list; a Feat's choice follows as its own question | The Feat: name (18 sp bold), text (15 sp Dim) |
| Text | the question's | the question's | A one-line field, at most 40 characters | — |

### Attribute picks

```
╔══════════════════════════════════════════════╗
║ STR①  (−)  15  (+)   (13 +1 Tier +1 Chosen)② ║   picked
╚══════════════════════════════════════════════╝
  DEX   (−)  12  (+)   (11 +1 Tier)
```

| # | Part | Style |
|---|---|---|
| ① | The short name (15 sp bold, 44 dp; Gold once picked), **−** / **+** (40 dp, 20 sp bold; Gold when they can be pressed, Faint when not), the score (16 sp bold) | A picked row: Surface high, 1 dp Gold edge |
| ② | *(\<base\> +N Tier +M Chosen)*: the base without any Tier bonus, the whole Tier bonus after the level, every pick so far | 13 sp Faint, the bonuses green |

**+** is pressable while picks are left; a second pick of one attribute adds
half ([level_up.md](../project/level_up.md)). The rows themselves take no tap.

## Rebuild

On a rebuild the sheet keeps the character's portrait, token and Items on every
question.

## App changes needed

- **Items on a rebuild** are not on the questions' sheet
  (`SheetScreen.kt:185-207`).
- **A Cleric's spell series** (*\<n\> spell series*) have no Tier, so their names
  are Text, not their lowest version's Tier colour (`lib/level_up_wizard.rb:240`,
  `LevelUpScreen.kt:510`).
