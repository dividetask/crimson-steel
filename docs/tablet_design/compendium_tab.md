# Compendium Tab

The rules, as the web Compendium shows them, drawn natively
([compendium.md](../project/compendium.md) → The tablet's Compendium tab: access,
routes and how the text is shared). Notation: [README.md](README.md). Data:
`GET /api/compendium?view=<key>`.

```
┌────────────────────────────────────────────────┐
│ (title bar and tabs: frame.md)                 │
├────────────────────────────────────────────────┤
│ ‹ Back①  ☰  Rules · 3. Check Resolution  ▾②    │  pinned
├────────────────────────────────────────────────┤
│ Check Resolution③                              │
│ …                                              │
└────────────────────────────────────────────────┘
```

| # | Element | Text | Style | Tap | Shown when |
|---|---|---|---|---|---|
| ① | Back | *‹ Back* | 15 sp Text bold | The page before | After a link or a pick |
| ② | Nav | *☰  \<group\> · \<n\>. \<page\>  ▾*, or *☰  Compendium  ▾* | 16 sp Text bold, one line, cut with … | The nav pop-up | Always |
| ③ | The page | below | — | — | Always |

The pinned row is on Surface. The page scrolls, 16 dp padding. The tab is read
when it or one of its pages is opened, never on a live update; the page, the
Back list and the filters are kept while the app runs.

**Nav pop-up** (Pop-up, 640 dp wide at most): each group's title (Section),
then its pages *\<n\>. \<label\>* (16 sp, 10 dp padding). The page shown: Text
bold on Surface high; the others Dim; a duplicate chapter number adds *  !* in
Red. A tap opens the page.

## Text pages

Glossary, chapters, Common Rules (DM), Coverage (DM):

| Block | Style |
|---|---|
| Heading 1 / 2 | 24 / 20 sp Text bold, 20 dp above |
| Heading 3 / 4 | 17 / 15 sp Gold bold, 14 dp above |
| Paragraph | Body, line spacing 1.15, 8 dp above |
| Player box | A 3 dp Gold bar down its left; its tag 11 sp Gold bold capitals |
| Lead | 16 sp Dim |
| Note, cross-link | 13 sp Dim |
| Missing config value | 14 sp Red |
| List | *•* or *n.* in Dim before each item |
| Table | Scrolls sideways. Head row on Surface, 14 sp Dim bold; cells 14 sp Text, at most 340 dp wide; 1 dp Surface-high lines |
| Code | 13 sp monospace on Surface, scrolls sideways |
| Definition list | Term Body bold; definition 14 sp Dim, 14 dp in |
| Quote | A 3 dp Faint bar down its left |
| Link to another page | Gold underlined; opens it |
| Config value | Gold bold, 0.8× size |
| Mermaid diagram | Its text, as code |

## Spells

```
│ Spells                                         │   24 sp Text bold
│ Every spell in the game…                       │   16 sp Dim
│ < School: All ▾ > < Tier: 1 ▾ > < Skill: All ▾ > Clear │   scrolls sideways
│ Tier 1                                         │   17 sp bold, Tier colour
│ ╭────────────────────────────────────────────╮ │
│ │ Fire Dart  ( Evocation )                   │ │   name 16 sp bold Tier colour; School badge 12 sp
│ │ Skills Evocation · Save — · Range 60 ft ·  │ │   13 sp Dim, labels italic
│ │ Duration — · Activation Main               │ │
│ ╰────────────────────────────────────────────╯ │
```

A filter chip (14 sp; Dim while *All*, Text bold when set) opens a list of
*All* and its choices. **Clear** (14 sp Dim bold) resets the three. No match:
*No spells match those filters.* A card opens the Spell pop-up; its School
badge opens the School pop-up.

**Spell pop-up:** the name (22 sp bold, Tier colour of its lowest Tier); *School
· Tier X · Advanced* (13 sp Gold bold); Range, Duration, Activation, Save,
Damage as label (14 sp Dim bold) and value (14 sp Text); *Casting Skills: …*;
the description (Body); *Channeled: …*; *Available as: …*. With no reference:
*No reference is on file for this spell.*

**School pop-up:** the School (20 sp Gold bold) and its description, or *No
description is on file for this school.*

## Classes

Each Class a card: its name (17 sp Text bold) and summary (14 sp Dim). A tap
opens its pop-up: the name (22 sp bold); *\<parent\> archetype* (14 sp Dim) for
an Archetype; **Proficiencies** (16 sp Gold bold) — Armor, Weapons, Saving
Throws; the Skills and *Aligned Skills: …*; *▸ All Skills* (opens to *▾ All
Skills* and the list); the level table (scrolls sideways); the Tier note (13 sp
Dim); **Class Features**, by *Level N*, each *•  Name — description*;
**Archetypes**, its lead and a chip per Archetype (15 sp bold on Surface high),
each opening its own pop-up.

A pop-up whose request fails shows the notice *Could not reach the server*.

## App changes needed

None known.
