# History

What has happened, opened by the title bar's **History** on the first tab, in
place of its live view ([action_flow.md](../project/action_flow.md) → History).
Notation: [README.md](README.md). Data: `GET /api/history` → `actions`.

```
┌────────────────────────────────────────────────┐
│ (title bar and tabs: frame.md)                 │
├────────────────────────────────────────────────┤
│ HISTORY①                            ( Back )②  │
│ Round 2③                                       │
│ ╭────────────────────────────────────────────╮ │
│ │ Garroth Vask hit Wolf with Great Sword for │ │
│ │ 7 slashing damage.④                        │ │
│ │ Garroth Vask Athletics +3⑤                 │ │
│ │ 7 dice @ TN 6 · +2 Circumstance Bonus⑥     │ │
│ │ ● ● ● ● ● ● ●⑦                             │ │
│ │ 4 successes · 1 crit⑧                      │ │
│ │ Wolf Dodging +2⑤                           │ │
│ │ …                                          │ │
│ ╰────────────────────────────────────────────╯ │
│ ╭────────────────────────────────────────────╮ │
│ │ Olga: Sense Motive check — Success (3)④    │ │
│ │ ● ● ● ● ●                                  │ │
│ ╰────────────────────────────────────────────╯ │
│ Round 1③                                       │
│ …                                              │
└────────────────────────────────────────────────┘
```

While History is open the first tab's pinned heading and bottom bar are hidden.
Newest first; the list scrolls; 12 dp padding.

| # | Element | Text | Style | Data | Shown when |
|---|---|---|---|---|---|
| ① | Heading | *HISTORY* | Section | — | Always |
| ② | Back | *Back* | Pill | — | Always. Returns to the live view. |
| ③ | Round | *Round \<n\>* | 13 sp Dim bold; 14 dp above (4 dp above the first) | `round` | Once per Round, before its first card |
| ④ | Card's headline | What the action did, or a public roll's line (*Olga: Sense Motive check — Success (3)*) | 19 sp Gold bold, on a Title-bar-coloured card, 10 dp corners, 2 dp Surface-high edge | `text` | Always |
| ⑤ | A Roll's label | `<owner> ` + `✦ ` for a weapon's extra dice + `<what> <±bonus>` | 16 sp Dim bold, 12 dp above | `rolls[]` | Each Roll that was shared |
| ⑥ | Its working | `<n> dice @ TN <tn>` + `, S<±v>` + ` · <±n> Circumstance Bonus/Penalty` + a Condition's reroll + Luck | 12 sp Faint | `rolls[]` | Each Roll |
| ⑦ | Its dice | Eight to a row, coloured by what each counts for ([rolling.md](rolling.md)) | — | `rolls[].dice` | Each Roll |
| ⑧ | Its result, then rerolls | *N successes · K crits*; *Luck rerolled N dice* / *\<Condition\> rerolled …* / *Luck: no dice rerolled (…)* | 13 sp Dim; the reroll line 12 sp Faint | `rolls[]` | Each Roll |

Empty: *Nothing has happened yet.*; while loading *Loading…*; on a failure
*Could not load the history.* No Roll or Repeat buttons, and nothing is thrown
on the dice table. A Lore check shows no TN and no bonus. History closes by
itself when a step starts waiting on this tablet. The server keeps the last 50
actions while it runs.

## App changes needed

- **A Lore check** reads *N dice @ TN 0* and a *+0* bonus: the server sends
  `tn: 0` and the app prints it (`InitiativeScreen.kt:2278-2280`).
- **The Round heading** is drawn again after every public roll, which has no
  Round (`InitiativeScreen.kt:1254-1258`): once per Round.
