# Sheet Tab

The character sheet, the second tab ([frame.md](frame.md)). Held in portrait.
Notation and styles: [README.md](README.md). Data: `GET /api/sheet` (on the DM
tablet `GET /api/sheet?creature_id=`). Every number, roll and line of math is
the server's ([android_app.md](../project/android_app.md)); the app only draws
it.

## Player's tablet

```
┌────────────────────────────────────────────────┐
│ (title bar and tabs: frame.md)                 │
├────────────────────────────────────────────────┤
│ ┌──────────┐ ▣② Lysander③                      │
│ │          │    Tier 2, Level 6 Halfling       │
│ │ portrait │    Bard 2/Cleric 4④               │
│ │    ①     │ ╭Speed 35 feet╮╭Initiative 6╮╭Perception 8╮⑤
│ │          │ ╭HP    30/40 +3╮╭Damage Reduction    2╮⑥
│ │          │ ╭Mana     5/8 ╮╭Damage Resilience   1╮
│ └──────────┘ ╭Toxicity 2/36╮╭Combat Pool        18╮
│                                                │
│ ATTRIBUTES⑦             CONDITIONS⑧            │
│ ╭─────────────────────╮ ╭─────────────────────╮│
│ │ Strength       18 * │ │ Bleeding          3 ││
│ │ Dexterity      16   │ │ Rage                ││
│ │ …                   │ │   +2 Strength       ││
│ ╰─────────────────────╯ ╰─────────────────────╯│
│ SKILLS⑨                 ABILITIES⑩             │
│ ╭─────────────────────╮ ╭─────────────────────╮│
│ │A  4 Acrobatics 7d B+1│ │ Bardic Inspiration  ││
│ │U  2 Arcana   *5d B+2│ │ 1 Remaining Feats   ││
│ │…                    │ │ …                   ││
│ │      Show all       │ ╰─────────────────────╯│
│ ╰─────────────────────╯                        │
│ SPELLS⑪                     PRAYERS⑫ RITUAL BOOK⑬
│ ╭──────────────────────────╮ ╭──────╮ ╭──────╮ │
│ │Tier 0  Light, Mage Hand  │ │  ▣   │ │  ▣   │ │
│ │Tier 1  Heal, Fire Dart   │ │      │ │  ×2  │ │
│ ╰──────────────────────────╯ ╰──────╯ ╰──────╯ │
│ ITEMS⑭                                         │
│ Equipped                                       │
│ ╭────╮╭────╮╭────╮╭────╮                       │
│ │ ▣  ││ ▣  ││ ▣  ││ ▣ ×20                      │
│ │Axe ││Mail││Ring││Arrow                       │
│ ╰────╯╰────╯╰────╯╰────╯                       │
│ Carried · Tattoos · Sell Pile (same tiles)     │
└────────────────────────────────────────────────┘
```

The whole tab scrolls. Two-column rows split the width in half with an 8 dp gap.

## DM tablet

The same sheet, for any creature. A bar is pinned above it, under the tabs:

```
├────────────────────────────────────────────────┤
│ ( Current turn )⑮  ( Other sheets )⑯           │  pinned
├────────────────────────────────────────────────┤
│ the sheet of the creature shown                │
```

The sheet follows the acting creature until **Other sheets** picks another;
**Current turn** goes back to following. Checks and saves roll from it in that
creature's name, and are never asked of the DM's Approve.

```
╭ Open a sheet ──────────────────────────────╮
│ IN THIS ENCOUNTER                          │   group: Section style, not tappable
│    Banshee                                 │   a sheet: Body, tap opens it
│    Lysander                                │
│ PLAYER CHARACTERS                          │
│    Olga                                    │
│ EVERYONE ELSE                              │
│    Kael                                    │
│                                  { CANCEL }│
╰────────────────────────────────────────────╯
```

`GET /api/dm/sheets` → `groups[{ label, sheets[{ id, name }] }]`; an empty group
is left out.

## Elements

| # | Element | Text | Style | Data | Tap | Shown when |
|---|---|---|---|---|---|---|
| ① | Portrait | — | Left third, full height of the top block, its shape kept | `portrait` | Full-screen picture ([README.md](README.md)) | Always. With none: a grey disc with the name's first letter, not tappable. |
| ② | Token | — | 48 dp square | `icon` | Full-screen picture | Always; with none, as ① |
| ③ | Name | `<name>` | H1 in its Tier's colour; Text when the Tier is hidden | `name`, `tier` | — | Always |
| ④ | Description line | *Tier 2, Level 6 Halfling Bard 2/Cleric 4*: one Class shows no level; a hidden Tier is left off | Body, Dim | `title` | — | When not blank |
| ⑤ | Quick stats | *Speed* `<n> feet` · *Initiative* `<dice>` · *Perception* `<prowess>`; *—* when missing | Three equal cells, 6 dp apart: label Dim, value 17 sp bold right-aligned | `speed`, `initiative_dice`, `perception_prowess` | — | Always |
| ⑥ | Vitals | Left: *HP* `cur/max` (+ ` +N` temporary HP) · *Mana* `cur/max` · *Toxicity* `current/threshold`. Right: *Damage Reduction* · *Damage Resilience* · *Combat Pool* | Cells as ⑤, three rows of two | `vitals` | The vital's pop-up (*Vital pop-up*) | Always. Not tappable for a hidden Tier. |
| ⑦ | Attributes | One row each: `<name>` · `<score>` (less all Ability Damage) · a mark | Section; a card; name Body, score 16 sp bold; mark: green `*` when raised by a spell, item or ability, red `*` when lowered (both can show) | `attributes[]` (`label`, `score`, `up`, `down`) | The Attribute pop-up | Always |
| ⑧ | Conditions | Each active effect, Affliction, Major and Moderate HP damage, Ability Damage. A number sits at the right of its name; other detail under it. *None* when empty. | Name Body Amber bold; number Body bold; detail 12 sp Dim; *None* Faint | `conditions[]` (`name`, `detail`) | An Affliction: its pop-up. Others: — | Always |
| ⑨ | Skills | One row per trained Skill, A–Z by name. Then **Show all** / **Trained only**. *No trained skills* when none. | See *Skill row* | `skills[]` | A row: the Skill pop-up. The toggle: adds the untrained Skills after the trained, A–Z, greyed. | Always; the toggle when any Skill is untrained |
| ⑩ | Abilities | One row each. A Feat still to choose reads *N Remaining Feats* | Body; *N Remaining Feats* Red bold | `abilities[]` (`name`, `description`, `pending`) | Its description in a pop-up (the name as title) | Always; a row is tappable when it has a description |
| ⑪ | Spells | One row per Tier: *Tier N* then the names, comma-separated. *None* when empty. | Section; card; *Tier N* 14 sp bold in the Tier's colour in a 64 dp column; names Body | `spells[]` | The *All spells* pop-up | When the Character has spells, prayers or Ritual books |
| ⑫ | Prayers | — | Section *PRAYERS*; a 110 dp box, gold edge, holy-symbol picture 72 dp | `prayers` | The Prayers pop-up | A Cleric (Sacred Rites) |
| ⑬ | Ritual Book | *×N* under the picture for several | Section *RITUAL BOOK* (*RITUAL BOOKS* for several); box as ⑫, book picture; *×N* Pill colours | `spellbooks` | The Ritual Book pop-up | One or more Ritual books carried |
| ⑭ | Items | See *Items* | | `inventory` | | When the sheet has an inventory |
| ⑮ | Current turn | *Current turn* | Pill | `following_turn` | Follows the acting creature again | DM tablet, while it shows another creature |
| ⑯ | Other sheets | *Other sheets* | Pill | — | *Open a sheet* | DM tablet |

### Skill row

```
A   4  Acrobatics                 *7d  B+1
①   ②  ③                          ④⑤
```

| # | Part | Style |
|---|---|---|
| ① | Proficiency Category letter: **A**, **U** or **O** — the best among the Classes that train it | 13 sp bold, 14 dp column. A green `#22C55E`, U Amber, O Red; none: Faint |
| ② | Ranks; blank at 0 | 13 sp bold, 26 dp column, the letter's colour lightened |
| ③ | Name | Body; Dim for an untrained Skill |
| ④ | `*` when a spell or item adds to it | Green |
| ⑤ | `<dice>d  B<±bonus>` (two spaces) | Body, bold when trained |

The sheet's rows say *B+1*; every full-size screen writes *Bonus +1*.

Every Skill is listed under **Show all**: a Lore, a Perform or another Set Skill
only when the Character has it, and one *Lore (Untrained)* row for every Lore it
has not.

## Pop-ups

All drawn as [README.md](README.md) → *Windows over the screen* (Pop-up), at most 520 dp wide. A line in
**Gold** opens the math behind it (*Math pop-up*).

### Attribute pop-up

```
╭────────────────────────────────────────────╮
│ Strength 18①                               │
│ (19 base + 2 inherent + 1 Enhancement      │
│  - 4 damage)②                              │
│ Raw physical power. Defines attack damage, │
│ …③                                         │
│                                            │
│ Attribute Check④                           │
│ 10 dice, Bonus +0⑤                         │
│ { TEST ROLL } { PUBLIC ROLL }⑥            │
│                                            │
│ Saving Throw④                              │
│ Good Save⑦  9 dice, Bonus +1⑤              │
│ { TEST ROLL } { PUBLIC ROLL }⑥            │
│                                  { CLOSE } │
╰────────────────────────────────────────────╯
```

| # | Text | Style | Tap |
|---|---|---|---|
| ① | `<Attribute> <score>` | H1; Gold when it has math | Its math |
| ② | `(<parts>)` | Dim | — |
| ③ | The player's manual's description | Body | — |
| ④ | *Attribute Check*, *Saving Throw* | 15 sp Gold bold | — |
| ⑤ | `<n> dice, Bonus <±X>` (*+0* shown) | 16 sp; Gold when it has math | Its math |
| ⑥ | **Test Roll**, **Public Roll** (gold text) | System button | Closes the pop-up and opens the roll window with that roll started ([rolling.md](rolling.md)) |
| ⑦ | *Good Save* (green) unless every Class lists the Attribute as Opposed: *Bad Save* (Yellow `#FDE68A`) | bold | — |

### Skill pop-up

```
╭────────────────────────────────────────────╮
│ Stealth①                                   │
│ Aligned Skill (fast progression)②          │
│ Prowess 8 (4 Dexterity + 4 ranks)③         │
│ 7 dice, Bonus +2  (+1 Competency           │
│  +1 Guidance)④                             │
│ { TEST ROLL } { PUBLIC ROLL }             │
│                                  { CLOSE } │
╰────────────────────────────────────────────╯
```

| # | Text | Style |
|---|---|---|
| ① | Name | H1 |
| ② | *Aligned Skill (fast progression)*, *Unaligned Skill (medium progression)* or *Opposed Skill (slow progression)*; none for an untrained Skill | 15 sp bold in its letter's colour |
| ③ | `Prowess <n> (<parts>)` | 15 sp Gold bold; opens nothing |
| ④ | `<n> dice, Bonus <±X>  (<parts>)` | 16 sp; Gold and tappable when it has math |

### Vital pop-up

Tapping a vital (⑥) opens its sections (`vitals.cards[key].sections`):

```
╭────────────────────────────────────────────╮
│ Hit Points①                            (?)②│
│ How much damage you can take…③             │
│ 34 maximum hp (17 Con × 2 [Tier 2])④       │
│                                            │
│ Death Threshold①                           │
│ 68 (34 maximum hp × 2)④                    │
│                                            │
│ Wounds①                                    │
│ 18 Remaining Hit Points④                   │
│ 6 Minor④ · 4 Moderate④ · 2 Major④           │
│                                  { CLOSE } │
╰────────────────────────────────────────────╯
```

| # | Element | Style |
|---|---|---|
| ① | Section heading | Level 1: H1. Level 2: H2. |
| ② | **?** — the player's manual's passage it rests on, in a pop-up of its own | 36 dp circle, gold edge, 18 sp Gold bold. On the first section only. Not for a hidden Tier. |
| ③ | What it is | Body, Dim |
| ④ | A figure, by its `style` | `highlight` 17 sp bold Yellow; `minor` pink `#F9A8D4`; `moderate` orange `#FB923C`; `major` Red; `small` 14 sp Dim; else 17 sp bold Dim |

The sections, worded by `lib/sheet_cards.rb`:

| Vital | Sections and lines |
|---|---|
| HP | **Hit Points** — *34 maximum hp (17 Con × 2 [Tier 2])*; **Death Threshold** — *68 (34 maximum hp × 2)*; **Wounds** — *18 Remaining Hit Points*, then the damage at each Severity (Minor pink, Moderate orange, Major red). |
| Mana | **Mana** — *15 maximum mana (11 Int [Tier 2] + 4 Berserker)*; **Remaining** — *15 Remaining Mana*, and what is spent. |
| Toxicity | **Magic Toxicity** — *0 Magic Toxicity*; level 2: **Magic Toxicity Threshold** — *36 Threshold (18 Cha × 2 Tier)* in orange; **Death Threshold** — *72 Threshold (18 Cha × 2 Tier × 2)* in red. |
| Damage Reduction / Resilience | *2 Points of Damage Reduction (+ 1 Armor + 1 Rage)*: each source; equipped Armor named *Armor*. |
| Combat Pool | *18 Dice*; *Budget 25 (3 martial ranks × 4 + 13 Wisdom)*; *18 dice = 5 (free) + 5 (costs 5) + 5 (costs 10) + 3 (costs 9)*; *1 Remaining with the next die costing 3*. |

The **?** opens: Hit Points and Damage Severity, Mana, Magic Toxicity (in
Conditions); Damage Reduction, Damage Resilience, Combat Pool (Glossary).

### Math pop-up

```
╭────────────────────────────────────────────╮
│ Strength 18①                               │
│ 19 base②                                   │
│ + 2 inherent                               │
│ Class      Rate      Ranks③                │
│ Bard       Aligned       4                 │
│ Total                    4                 │
│ The TN is 7.④                              │
│                                  { CLOSE } │
╰────────────────────────────────────────────╯
```

| # | Element | Style |
|---|---|---|
| ① | `math.title` | 20 sp Gold bold |
| ② | Each of `lines` | Body |
| ③ | `table`: head Faint 14 sp; rows Text 14 sp; foot bold. First column left, the others 56 dp right-aligned | |
| ④ | `note` | Small |

What each opens: an Attribute's score — its base, racial, inherent and item
parts; a Check's, Save's or Skill's dice — for each Class the rate and the
ranks it gives, then the Prowess, bonus, dice and TN. The server writes every
line (`lib/sheet_math.rb`). A hidden Tier gets no math.

### Affliction pop-up

```
╭ Bleeding — Potency 9 ──────────────────────╮
│ Constitution save, TN 6                    │   save
│ A failed save: 3 minor damage              │   effect
│ Next at Round 4                            │   next_round
│                                   { CLOSE }│
╰────────────────────────────────────────────╯
```

### All spells

Title *Spells*. For each Tier, *Tier N* (15 sp bold, Tier colour), then each
known Spell:

```
│ Heal①                                      │   17 sp bold, Tier colour
│ Invocation②                                │   14 sp Dim bold
│ Touch · Instant · Main · No save③          │   Small
│ Cast with Invocation④                      │   Small
│ Restores …⑤                                │   Body
```

### Ritual Book and Prayers

Each book under its name (H1), a line between books; *Empty* (Faint) for an
empty book. Its Spells as Spell-group tiles, three across
([action_panel.md](action_panel.md) → *Tile*): the catalog Spell whose versions
they are (Lesser Ward, Ward → *Ward*; a group of one goes by that version's
name), with its icon (a lone version's own, else the catalog Spell's, else its
first version's) and its description. A tap on a tile lists its versions:

```
╭────────────────────────────────────────────╮
│ Ward                                       │   H1, Tier colour of the lowest
│ A shimmering barrier…                      │   Dim; only with several versions
│ Lesser Ward  ·  Tier 1                     │   17 sp bold, Tier colour
│ Abjuration · Self · 1 hour · …             │   as All spells
│ …                                          │
╰────────────────────────────────────────────╯
```

**Prayers** is the same, titled *Prayers*: the Invocation rituals a Cleric
casts without a book, by Spell group.

## Items

```
│ ITEMS                                          │
│ Equipped①                                      │
│ ╔════╗╔════╗╔════╗╔════╗                       │
│ ║ ▣② ║║ ▣  ║║ ▣  ║║ ▣×20║③                     │
│ ║Great║║Chain║║Ring║║Arrow║④                   │
│ ║axe ║║mail║║    ║║     ║                      │
│ ╚════╝╚════╝╚════╝╚════╝                       │
│ Carried①                                       │
│ ╭────╮╭────╮                                   │
│ Tattoos①                                       │
│ Sell Pile①                                     │
```

| # | Element | Style | Shown when |
|---|---|---|---|
| ① | Group: **Equipped**, **Carried**, **Tattoos**, **Sell Pile**, in that order | 13 sp Dim bold | The group holds anything. Tattoos are never under Equipped or Carried. *Nothing carried.* (Faint) when Equipped and Carried are both empty. |
| ② | Tile: the item's picture (40 dp) over its name | Surface, 8 dp corners, 6 dp padding; an equipped item (a Tattoo too) has a 1 dp Gold edge. A magic item has a blue glow behind its picture (`ItemMechanics.magic?`). | Always |
| ③ | *×N* over the picture's bottom right | 12 sp Gold bold | More than one |
| ④ | Name, at most two lines | 12 sp Text, centred | Always |

Tiles are as many across as fit at 120 dp each, at least four; every tile in a
row is as tall as its tallest. A named item can have its own picture in the
Item Icon Map, ahead of its Type's.

### Item card

```
╭────────────────────────────────────────────╮
│ ┌──────┐ Wyrd Bow of Myrth ×2①             │
│ │  ▣   │ +1 Wrathful Longbow②              │
│ │ 96dp │ Weapon③                           │
│ └──────┘                                   │
│ A bow of black yew…④                       │
│ +1 Guidance on the attack, +1 bonus        │
│ damage, and 1 extra die rolled free⑤       │
│ Wrathful: …⑤                               │
│ { UNEQUIP }⑥                               │
│                                  { CLOSE } │
╰────────────────────────────────────────────╯
```

| # | Text | Style | Data |
|---|---|---|---|
| ① | `<name>`, `<name> ×N` for several | H1 | `name`, `quantity` |
| ② | What a named item is | 15 sp Gold bold | `kind` |
| ③ | Category | 14 sp Dim | `category` |
| ④ | Description | Body | `description` |
| ⑤ | What it does by the rules, one line each | Body | `mechanics[]` (`lib/item_mechanics.rb`) |
| ⑥ | The group's buttons, equal widths; **Equip** gold text. Each closes the card first. | System button | `manageable` |

| Group | Buttons |
|---|---|
| Equipped | **Unequip** |
| Carried | **Equip** (equippable items) · **Discard** (not a Tattoo) |
| Sell Pile | **Claim** · **Equip** (claims one and equips it) |

No buttons on a preview (New Character's Review) or when the sheet is not
`manageable`. The Sell Pile's Delete is the website's only.

**Asked first:**

| Action | Asks |
|---|---|
| Discard, one | *Discard \<name\>?* — **Discard** / **Cancel** |
| Discard, several | *Discard how many \<name\>?* with a number wheel from 1 to all (starting at all) — **Discard** / **Cancel** |
| Claim, several | *Claim how many \<name\>?* as above — **Claim** / **Cancel** |
| Equip that breaks a rule (`equip_block`) | *Equip \<name\>?* and the rule (`message`). When everything in the way must go: **Unequip and equip**. When any one is enough (a third weapon, a third ring): one **Unequip \<item\>** per item. Then **Cancel**. |

The equip rules: [app_actions.md](../project/app_actions.md) → *Equip rules*.
A refusal shows *Could not equip: something is in the way*, or *Could not
\<action\>: connection problem*, at the bottom for 3 seconds; the sheet then
refreshes.

## App changes needed

- **Equip conflict:** one **Unequip \<item\>** button per item in the way. The
  app shows at most two (`SheetScreen.kt:830`).
- **Circumstance in a check:** see [rolling.md](rolling.md) → *App changes
  needed*.
