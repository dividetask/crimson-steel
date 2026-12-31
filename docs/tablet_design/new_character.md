# New Character and Rebuild Character

What a tablet set to **New character** shows in place of its tabs, step by step;
a rebuild is the same steps. The rules (what each step offers, what the server
checks, what a rebuild keeps): [player_creation.md](../project/player_creation.md),
[rebuild_characters.md](../project/rebuild_characters.md). Notation:
[README.md](README.md).

## Steps

| # | Step | Title bar stage | Shown when | Page |
|---|---|---|---|---|
| — | Fundamentals | The page's title | Always | [Tutorial page](#tutorial-pages) |
| 1 | Race | *Choose Race* | Always | [Sheet page](#the-sheet-page) |
| 2 | Class | *Choose Class* | Always | Sheet page |
| — | Class guide | The page's title | The class has one | Tutorial page |
| 3 | Skills | *Choose Attributes and Skills* | Always | Sheet page |
| 4 | Feats | *Choose Feats* | The choices give a Feat Slot | [Fitted page](#the-fitted-page) |
| 5 | Deity | *Choose Deity* | A Cleric | Fitted page |
| 6 | Spells | *Choose Spells* | A class that picks Spells at level 1 | [Spell screen](#spells) |
| 7 | Levels | Each level's own (*Level 2: Choose Class*; *Level 2: Levels* once all are answered) | The character starts above level 1 | [level_up.md](level_up.md) |
| — | Combat | The page's title | Always | Tutorial page |
| 8 | Equipment | *Choose Equipment* | Not on a rebuild | Fitted page, no description |
| 9 | Name | *Choose Name* | Always | Fitted page, no description |
| — | Gear | The page's title | Always | Tutorial page |
| 10 | Review | *Confirm* | Always | The sheet; it scrolls |

## Frame

```
┌────────────────────────────────────────────────┐
│ New Character — Choose Race①      v0.124 a  ⚙② │
├────────────────────────────────────────────────┤
│                                                │
│ (the step's page)                              │
│                                                │
│╭──────────────────╮                            │
││ { BACK } { NEXT }③│                            │
│╰──────────────────╯                            │
└────────────────────────────────────────────────┘
```

| # | Element | Text | Style | Tap |
|---|---|---|---|---|
| ① | Title | *New Character — \<stage\>*; *Rebuild Character — \<stage\>* on a rebuild | Title, one line, cut with … | — |
| ② | Version, gear | As [frame.md](frame.md). No tabs, no Character bar, no History or Phase. | | Settings |
| ③ | Button bar | **Back**, then **Next** (**Confirm** on Review) | System buttons in a Surface box with a 1 dp Surface-high edge, 10 dp corners, 10 dp from the bottom-left corner, over the page | Below |

Every page keeps 66 dp clear at its bottom so nothing sits under the bar. On the
Levels step the bar is hidden: the level-up screen brings its own.

| Button | Greyed when | Tap |
|---|---|---|
| **Back** | On the first page of the first step | The step before. Every choice is kept (in the app's memory only). |
| **Next** | The step is not complete (below), at 40 % | The next step shown. On Skills a greyed Next still takes a tap: it flashes *points remaining* and/or *Remaining*, whichever is not 0, red for 0.7 s. |
| **Confirm** | Review has errors | Creates the character; a refusal shows as a notice |

| Step | Complete when |
|---|---|
| Race, Class | One is picked |
| Skills | *points remaining* 0, *Remaining* 0, no *(choose one)* left |
| Feats | Every Slot full and every choice made |
| Deity | A deity that can be chosen and every domain |
| Spells | Every point or pick spent, exactly |
| Name | Not blank |
| Levels, Equipment, a tutorial page | Always |

**A box that scrolls on its own:** its edges fade over 28 dp, its scrollbar
always shows, and a ▲ / ▼ (Gold, 16 dp, on a black disc) sits at its top /
bottom centre while more is above / below. A drag that starts in it scrolls only
the box. **The page itself never scrolls** from Race to Name, nor on any level
question: it is held to the screen's height.

## Tutorial pages

The rules introduction ([player_creation.md](../project/player_creation.md) → The tutorial). A part is several pages; **Next** and **Back** turn one page at a time and then move to the step after or before. Back from the step after a part opens its last page.

```
┌──────────────────────────────────────────────────────────────┐
│ THE BASICS — 3 OF 4                                    ①     │
│ Dice                                                   ②     │
│                                                              │
│ Every roll is a handful of ten-sided dice: 6 to 10 of        │
│ them. A die that reaches the target number (TN) is a   ③     │
│ success. …                                                   │
│ ┌──────────────────────────────────────────────────┐         │
│ │ Target number 8   [10][9][8][8][6][4][3][1] = 4  │   ④     │
│ └──────────────────────────────────────────────────┘         │
│ WORN AND WIELDED                                       ⑤     │
│ [icon] +1 Corrosive Shortbow                           ⑥     │
│        Piercing damage, base damage Strength ÷ 4, …          │
└──────────────────────────────────────────────────────────────┘
```

| # | Part | Text | Style |
|---|---|---|---|
| ① | Part and place | *THE BASICS*, the class's name on its guide, *IN A FIGHT*, *YOUR GEAR*; then *— \<n\> of \<pages\>* | Section header |
| ② | Title | The page's title | 22 sp bold |
| ③ | Text | Paragraphs, lists and tables | As a Compendium page ([compendium.md](compendium.md)); links do nothing |
| ④ | Picture | A page's one picture: under the title when it is placed at the top, else under the text. A picture not made yet takes no room. | The column's width, its own shape kept; at most 260 dp high, narrowed to fit |
| ⑤ | Group heading | *Like a D&D spell*, *Worn and wielded*, … (a group may have none) | 16 sp bold Gold |
| ⑥ | Row | A 48 dp picture (an empty square without one), then the name, a second line (*Instrument*, *like Charm Person*, the number held) and what it is, a line a point | Name 16 sp bold; second line 13 sp Gold; the rest 14 sp Dim |

Rows follow the text and the picture: the Perform skills, the spells to consider, the Archetypes, and on the first Gear page the character's Items (*Loading…*, 14 sp Faint, until the server has answered).

The column is at most 760 dp wide, at the left, in one box that scrolls on its own. Turning a page starts it at the top.

## The sheet page

Race, Class and Skills (and every level question) are drawn on the character
sheet's own code, the numbers worked out by the server from the choices so far.

```
┌────────────────────────────────────────────────┐
│ ╭──────╮ ◯ Unnamed①                            │
│ │portr.│   Tier 1, Level 1 Hill Dwarf Wizard   │
│ │      │ [Speed 20 feet][Initiative 3][Percep 2]│
│ │      │ [HP 12 ][Damage Reduction 0]          │
│ │      │ [Mana 4][Damage Resilience 0]         │
│ ╰──────╯ [Toxicity 0][Combat Pool 0]           │
├───────────────────────┬────────────────────────┤
│ ATTRIBUTES②           │ RACE③                  │
│ ╭───────────────────╮ │ ╭────────────────────╮ │
│ │ 3 points remaining│ │ │ Hill Dwarf         │ │
│ │ STR (−) 11 (+) (cost 2) (9 Base +2 Race) │ │ │ Forest Gnome     ▼ │ │
│ │ …                 │ │ ╰────────────────────╯ │
│ ╰───────────────────╯ │                        │
├───────────────────────┴────────────────────────┤
│ (the description box)④                         │
└────────────────────────────────────────────────┘
```

| # | Part | What | Style |
|---|---|---|---|
| ① | Top | As the Sheet's top ([sheet.md](sheet.md)): the portrait's third (a grey disc with the first letter without one), the token (48 dp), the name in its Tier's colour, the sheet line, three cells (*Speed* *\<n\> feet*, *Initiative*, *Perception*) and the vitals in two columns (*HP* / *Damage Reduction*, *Mana* / *Damage Resilience*, *Toxicity* / *Combat Pool*). The name reads *Unnamed* until given; a tap asks for it. Until a race and a class are both picked, each number is the lowest any choice left could give, and no pop-up opens. | Name H1 bold; sheet line 15 sp Dim; cells Surface, label 14 sp Dim, value 17 sp bold |
| ② | Left column | One scroll box: *ATTRIBUTES* and the [Attributes panel](#attributes-panel); on Skills also *TRAINED SKILLS* | Section headers |
| ③ | Right column | The step's header (*RACE*, *CLASS*, *SKILLS*, *LEVEL UP*) and its list, filling the column | |
| ④ | Description box | Full width, a fixed place at the bottom, scrolls on its own | |

The upper row (② and ③, half the width each, 8 dp apart) takes 1.4 parts of
the height under the top, the description box 1 part. On Skills the description
box is as tall as its text (at most 30% of the screen) and the upper row takes
the rest. Spells, Items, Skills and
Abilities are not shown.

**The name pop-up:** an Alert titled *Character's name*, a one-line field
(Shift on at the start, at most 40 characters), **OK** / **Cancel**; spaces at
either end are dropped.

### Attributes panel

```
3 points remaining①
STR②  (−) 11 (+)   (cost 2)   (9 Base +1 Tier +1 Race)
DEX   (−) 10 (+)   (cost 1)   (10 Base)
…
```

| # | Part | Text | Style |
|---|---|---|---|
| ① | Points | *\<n\> points remaining* | 14 sp bold; Gold while not 0, Dim at 0. Below 0 on a rebuild whose attributes are outside the point buy. |
| ② | A row | The short name (44 dp; tinted Highlight `#F3D9A4` and bold when it is a good save of the class picked, or the Attribute of the Skill in view); **−**; the score with every bonus in it (16 sp bold, 30 dp); **+**; *(cost N)*, what the next + costs (62 dp, 13 sp; Dim when + can be pressed, Faint when not, blank at the most); then its parts, *(9 Base +1 Tier +1 Race)* (13 sp Faint, a bonus green `#4ADE80`, a penalty red `#F87171`, a 0 left out) | Body |
| — | − / + | 32 dp squares, Surface high, 6 dp corners, 18 sp bold; Faint when they can't be pressed. − while the base is above the least; + while below the most and the next point is affordable. | The server is asked again a quarter-second after a tap. |

## Race

| Place | Shows |
|---|---|
| Right | *RACE*: a list of every playable race, capped at 45 % of the screen's height. Rows 16 sp, Text; the picked one Gold bold on a Surface-high band. A tap picks. |
| Description | On a rebuild, first, when something was dropped: *No longer exists: \<a, b\>* (15 sp Amber bold). Then a card: the race's name (18 sp bold), *\<Size\> · Speed \<n\> ft · STR +2, CON −2* (13 sp Faint), its description (15 sp), then each ability: its name (15 sp bold), its text (14 sp Dim), and for one that gives a Feat Slot *Feats: \<a, b\>* (13 sp Highlight). |

## Class

| Place | Shows |
|---|---|
| Right | *CLASS*: every class, as the race list. Changing it drops the Archetype in view, the Skills the old class added, the Spells, deity and domains, and any equipment the new class doesn't offer. |
| Attributes | The class's good-save Attributes tinted and bold. |
| Description | A card: the class's name (18 sp bold), its summary (15 sp), *Good saves: \<…\>* (13 sp Highlight), *Armor: …*, *Weapons: …* (13 sp Dim), then per level with abilities *LEVEL N* (Section) and each ability as the race's. Then *ARCHETYPES*: a row of equal cards as tall as the tallest, each its name (16 sp bold) and summary (13 sp Dim); the one in view has a Gold name, Surface high and a 1 dp Gold edge. A tap only shows it (none is chosen at level 1): its card, levels and abilities follow under the row. |

## Skills

```
┌───────────────────────┬────────────────────────┐
│ ATTRIBUTES            │ SKILLS                 │
│ (panel)               │ ╭────────────────────╮ │
│ TRAINED SKILLS        │ │ RECOMMENDED①       │ │
│ ╭───────────────────╮ │ │ ◉ Arcana (required)│ │
│ │ 2 Remaining (3 Class + 2 Intelligence)②│ │ ○ Knowledge…       │ │
│ │ A Arcana  4 (1 + 3)  ◉③│ │ ALL                │ │
│ │ ○ Perform (choose one)④│ │ ○ Acrobatics       │ │
│ ╰───────────────────╯ │ ╰────────────────────╯ │
├───────────────────────┴────────────────────────┤
│ (the Skill in view)⑤                           │
└────────────────────────────────────────────────┘
```

| # | Part | Text | Style | Tap |
|---|---|---|---|---|
| ① | Skills box | *RECOMMENDED* (when there is one), then *ALL*, each A–Z. A row: the toggle (40 dp; ◉ Gold trained, ○ Faint not, ◉ Dim locked), then the name in its category's shade (Aligned `#F4EDE0` bold, Unaligned `#DCDFE4`, Opposed `#B4B9C1` at 13.5 sp; others 15 sp); the Skill in view on a Surface-high band. *\<Skill\> (required)*; *\<Skill\> (\<Archetype\>)* for an Archetype's Skill before one is chosen; a trained Skill drops out of Recommended; a Set Skill *Lore (any)* under Recommended, *Lore (…)* under All. | List headers 12 sp Faint bold caps | Toggle: trains / untrains, and shows it. A Set Skill's toggle lists its subjects not yet taken and **Custom…** (a field, 30 characters, **Train** / **Cancel**). The name: shows it. |
| ② | Remaining | *\<n\> Remaining (\<c\> Class + \<i\> Intelligence)*, with * +1 optional* once a free Craft, Game or Profession is trained | 14 sp bold; Amber below 0, Dim at 0, Gold above | — |
| ③ | A trained Skill | Its rate letter *A* / *U* / *O* (13 sp bold, green / Amber / red), its name (15 sp, bold when in view), its Prowess (once the server has it), a gap, its parts *(1 + 3)* (14 sp Dim), its toggle (◉ Gold; Dim when required) | | Name: shows it. Toggle: untrains. |
| ④ | A place to fill | *Perform (choose one)* with ○, for a required Set Skill not yet picked | | Its subjects |
| ⑤ | Description | The class's advice first, when it has some (a card, 14 sp Highlight). Then the Skill tapped last, else the first trained: its name (20 sp bold); its Attribute (16 sp Highlight bold); *\<Rate\> Skill* (16 sp bold, in its rate letter's colour) and the category's text (14 sp Dim); *Prowess* (same heading) *\<n\>   \<how it is worked out\>*; *Description* (same heading) and the Skill's text. A Bard on a Perform: *Versatile Performance* with the Skills it stands in for, then *Spells*, one line each (*\<Name\>* bold, * — \<description\>*). | | — |

## The fitted page

Feats, Deity, Equipment and Name: 12 dp padding, the race and class picked at
the top (*Forest Gnome Sorcerer*, 15 sp Dim bold), then an upper scroll box
(1.4 parts) and the description box (1 part, 8 dp above). Equipment and Name
have no description box.

## Feats

```
WOOD ELF BONUS FEAT — 1 OF 2①
╭──────────────────────╮ ╭──────────────────────╮
│ ◉ Spell Focus②       │ │ Spell — 1 of 1④      │
│ ○ Toughness          │ │ ▣ ▣ ▣                │
│ ○ Power Attack       │ │ ▣ ▣ ▣                │
│   needs STR 13③      │ │                      │
╰──────────────────────╯ ╰──────────────────────╯
(description)⑤
```

| # | Part | Text | Style | Tap |
|---|---|---|---|---|
| ① | Slot header | *\<Slot\>*, with * — n of m* only when it takes more than one | Section | — |
| ② | A Feat | ◉ (Gold) / ○ (Faint), 36 dp; its name (*Name (Choice)* for a fixed choice), Text, bold when taken | 15 sp | Takes / drops it, and shows it. In a Slot of one it replaces the one taken. |
| ③ | Can't be taken | Its name Faint, the reason under it | 12 sp Faint | Shows it only |
| ④ | Its choice | A card per taken Feat that asks: its title (+ * — n of m*), 14 sp Gold bold; then a Spell's tiles three across (icon 56 dp, name 14 sp in its Tier's colour, bold and gold-framed when picked) in a box as tall as the Feat list; a text's *Choose…* row (opens a field, **OK** / **Cancel**); any other choice a list capped at 30 % of the screen | | Picks / drops, and shows it |
| ⑤ | Description | The Feat tapped last (name 17 sp bold, text 14 sp Dim), or the Spell tapped last in a choice: its name (17 sp bold, Tier colour), *Tier N · School · Range … · Duration … · \<activation\> · Save …* (13 sp Highlight), its text (14 sp Dim), *Damage: …*, its channel (13 sp); *Loading…* (14 sp Faint) while it comes | | — |

The Feat list sits in the left half, capped at 45 % of the screen's height; the
choices in the right half. A Slot with an empty list is left out.

## Deity

```
DEITY
╭──────────────────────────────────────────────╮
│ ◉ Karthak   ○ Kesser    A̶s̶h̶r̶a̶   V̶o̶l̶ │
╰──────────────────────────────────────────────╯
DOMAINS — 1 OF 2
╭──────────────────────────────────────────────╮
│ ◉ War        ○ Strength  ○ Fire    T̶r̶i̶c̶k̶e̶r̶y̶ │
│  Battle Cry   Mighty…     B̶u̶r̶n̶…              │
╰──────────────────────────────────────────────╯
(description)
```

| Part | Shows | Tap |
|---|---|---|
| *DEITY* | Every deity in four columns, filled top to bottom: ◉ / ○ (18 sp) and the name (15 sp, `#DCDFE4`, bold when chosen). One that can't be chosen is red, struck through, with no mark. | Shows it; picks one that can be chosen and drops any of its forbidden domains already taken |
| *DOMAINS* (* — n of m* when more than one) | Four columns: the chosen deity's favored first (`#F4EDE0` bold), then the rest, then the forbidden (red, no mark). Under each its Channel Divinity (12 sp Faint), struck through unless the chosen deity favors the domain. | Picks / drops, up to the most |
| Description | A deity: its name (17 sp bold), *Favored: …* (14 sp `#F4EDE0`), *Forbidden: …* (14 sp red), *Unique ability (level N): …* (14 sp Highlight), its lore (14 sp Dim). A domain: the chosen deity's lines, then its name, *Favored by X* / *Forbidden by X*, *Domain ability: …* (struck through the same way), its text, *Spells: …*. | — |

## Spells

Not on the fitted page: the race and class line, then the counter, then two
boxes. The same screen serves level up and the Spot Check.

```
Forest Gnome Sorcerer
3 of 5 spell points remaining①
╭──────────────────────────────────────────────╮
│ ╔══════╗ ┌──────┐ ┌──────┐                   │②
│ ║  ▣   ║ │  ▣   │ │  ▣   │                   │
│ ║Healing║ │Fire  │ │Ward  │                   │
│ ║ Word ║ │ Dart │ │      │                   │
│ ║2 picked║└──────┘ └──────┘                   │
│ ╚══════╝                                     │
╰──────────────────────────────────────────────╯
╔══════════════════════════════════════════════╗
║ Tier 1 — Lesser Healing Word③                ║
║ 2 points                                     ║
║ Invocation · Range … · Duration … · Main · … ║
║ Restores…                                    ║
╚══════════════════════════════════════════════╝
┌──────────────────────────────────────────────┐
│ Tier 2 — Healing Word  (Unlocked Cleric Level 4)│
│ …                                            │
└──────────────────────────────────────────────┘
```

| # | Part | Text | Style | Tap |
|---|---|---|---|---|
| ① | Counter | *\<n\> of \<budget\> spell points remaining*; *\<n\> of \<picks\> spells remaining* (Cleric series, a count) | 15 sp bold; Gold above 0, Dim at 0, Amber below | — |
| ② | Spell groups | Five cells across. Boxed by School (A–Z): a 2 dp Gold frame on Surface, its name in 13 sp Gold bold and what it covers under it (11 sp Dim, catalog → `spell_school_text`); inside, the groups with no Subschool first, then each Subschool (A–Z) in a 1 dp Dim frame named in 12 sp Highlight bold, with what it covers the same way; A–Z by name within (catalog → `spell_schools`). A box is as wide as the tiles it holds, up to a full row, and the next box packs in beside it when it fits. A tile per group (a series), one cell each: icon 56 dp, its name (14 sp, in its lowest version's Tier colour, bold when picked), *\<n\> picked* (11 sp Faint). The group in view on Surface high; a picked group with a 2 dp Gold edge; one in view but not picked a 1 dp Faint edge. At first the first group with a pick is in view, else the first. the height the versions leave. | | Shows the group; picks nothing |
| ③ | Its versions | Once above them, when the character can already cast some as a ritual: *You can already cast these spells using a ritual, with \<Skills\>. Choosing them will allow you to cast them without spending gold* (14 sp red bold; a lone one is named, with *it*). A full-width card each, lowest Tier first, 8 dp apart: *\<Name\>* (15 sp bold, Tier colour) with *  (Unlocked \<Class\> Level L)* (Faint) when it can't be learned yet (L from the server's `unlock_level`, the first class level that allows it, Tier limits included); its cost (*2 points*, 13 sp Faint); *Range … · Duration … · \<activation\> · Save …* (13 sp Highlight); its text (14 sp Dim). Picked: Surface high, 2 dp Gold edge. Half strength when it can't be picked. Every Tier shows: a version the Class learns later is greyed and can't be picked, and a group with nothing to learn yet has a half-strength tile. As tall as its cards, at most 40% of the screen; ② takes the rest. Both boxes keep their scroll place when a spell is picked. | | Picks by the caster type ([player_creation.md](../project/player_creation.md) → Spells) |

Points and picks can be overspent; Next waits for exactly 0.

## Levels

The level-up screen ([level_up.md](level_up.md)) fills the page with its own
Back and Next. Back on its first question goes to the step before; Next after
its last goes to the next step and reads *Next*, never *Level up*. Coming
forward it opens at the first question with the answers given before; coming
back, at the last.

## Equipment

For each slot with options — *ARMOR*, *SHIELD*, *MELEE WEAPON*, *RANGED WEAPON*,
*INSTRUMENT* — a Section header and a card of toggle rows three across: *None*,
then each item (its detail under it, 12 sp Faint). A tap picks. Then *STARTING
GEAR* and a card of lines three across, *\<Item\> ×\<Q\>* (14 sp Dim), with the
ranged weapon's ammunition.

## Name

*Character's name* (15 sp Dim), then a one-line field (18 sp; Shift on at the
start; at most 40 characters), filled in when the name was given on the sheet.

## Review

*Loading…* (15 sp Dim, centred) until the server answers; then the finished
sheet as the Sheet tab draws it ([sheet.md](sheet.md)) — this page scrolls —
with its Items (tapping one shows its card with no actions), then each thing
still missing (14 sp Amber bold), then 90 dp of space.

## Rebuild Character

The same steps with the old choices filled in, no Equipment, and the levels as a
step before Name. On every step the sheet shows the character's own portrait,
token and Items in place of starting gear.

## App changes needed

None known.
