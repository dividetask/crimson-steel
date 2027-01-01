# Notes Tab

The Chronicle notes this Character can see ([chronicle_design.md](../common/chronicle/chronicle_design.md);
who sees what: [android_app.md](../project/android_app.md) → Player visibility).
Notation: [README.md](README.md). Data: `GET /api/notes`.

```
┌────────────────────────────────────────────────┐
│ (title bar and tabs: frame.md)                 │
├────────────────────────────────────────────────┤
│ CHAPTER 3: THE FEY GLADE (CURRENT)①            │
│ ╭────────────────────────────────────────────╮ │
│ │ The Fox②                                   │ │
│ │ Character of interest③                     │ │
│ │ A red fox watches from the ferns. It does  │ │
│ │ not run when you come near …④              │ │
│ │ ┌──────┐ ┌──────┐                          │ │
│ │ │  ▣   │ │  ▣   │⑤                         │ │
│ │ └──────┘ └──────┘                          │ │
│ ╰────────────────────────────────────────────╯ │
│ ╭────────────────────────────────────────────╮ │
│ │ Cottonball's Dream                         │ │
│ │ …                                          │ │
│ ╰────────────────────────────────────────────╯ │
│ CHAPTER 2: THE ROAD NORTH①                     │
│ …                                              │
└────────────────────────────────────────────────┘
```

Newest first: the latest chapter, and its last note, on top. The tab scrolls;
12 dp padding; cards 8 dp apart.

| # | Element | Text | Style | Data | Tap | Shown when |
|---|---|---|---|---|---|---|
| ① | Chapter heading | *Chapter \<n\>: \<name\>*, *Chapter \<n\>* with no name, or *Unfiled*; + * (current)* on the current chapter | Section | `chapter`, `chapter_name`, `current_chapter` | — | Before the first note of each chapter |
| ② | Title | `<title>`, or *(untitled)* | 16 sp Text bold | `title` | The note panel | Always |
| ③ | Kind | *Character of interest* | 12 sp Gold | `type` = `creature` | — | A creature's note |
| ④ | Text | The public text, two lines at most, cut with … | 14 sp Dim | `body` | The note panel | When it has text |
| ⑤ | Pictures | Each 96 dp square, 8 dp apart, in one row | — | `images`: the note's own; on a creature's note its portrait, or its token without one | Full-screen picture | When it has any |

Empty: *No notes yet.* (Body, Dim).

## The note panel

A tap on a note opens it in a Panel ([README.md](README.md) → *Windows over
the screen*):

```
┌────────────────────────────────────────────────┐
│░╔════════════════════════════════════════════╗░│
│░║ The Fox①                            [ ✕ ]  ║░│
│░║                                            ║░│
│░║ A red fox watches from the ferns.②         ║░│
│░║ It does not run when you come near …       ║░│
│░║                                            ║░│
│░║ DM③                                        ║░│
│░║ The fox is Orin, the dryad's familiar.④    ║░│
│░║                                            ║░│
│░║ ┌────────────────────────────────────────┐ ║░│
│░║ │                  ▣⑤                    │ ║░│
│░║ └────────────────────────────────────────┘ ║░│
│░╚════════════════════════════════════════════╝░│
└────────────────────────────────────────────────┘
```

| # | Element | Style | Shown when |
|---|---|---|---|
| ① | Title and ✕ | Panel head row; stays at the top | Always |
| ② | The public text | 21 sp Text, line spacing 1.2 | Always |
| ③ | *DM* | 15 sp Gold bold, 16 dp above | DM tablet, when the note has DM text |
| ④ | The DM text (`dm_body`, read only) | as ② | as ③ |
| ⑤ | Each picture, full width, 16 dp apart | — | When it has any |

Drag to scroll, pinch to zoom, double-tap back to full size; ✕ or a tap outside
closes it. A Scene, once public, is listed here like any other note
([scenes.md](../project/scenes.md)).

## App changes needed

None known.
