# Thread log

- **Branch:** `claude/temp-main`
- **Session:** `session_013XLu2YRjsm6D4EDLb2qnxx`

## 1. Spell selection, and wait for the next APK (2026-12-28)

**Asked:** work on spell selection in New Character, level up and Spot Check:
clearer, prettier, easier to use. First, report when the next APK commit is
pushed; the tasks follow then.

**Done:** watched `claude/temp-main` for the build of `54b0b3a`.

The v0.161 APK landed (from `233641f`).

## 2. Spell screen rows, School pop-up, ritual note, Slick (2026-12-28)

**Asked:** on the spell screen each School gets its own row; Subschools of
one School may share it. A tap on a School or Subschool opens it larger in a
pop-up (bigger type: the School, the Subschool and the spells). Drop the "can
already cast as a ritual" note unless the character has the Ritual Casting
Feat. Slick covers a 5-foot square, not 10. Why does Tier 1 (Grease) show a
Dex save and Tier 0 (Slick) not?

**Done:**
- Spell screen (New Character, level up, Spot Check): each School a full-width
  row; its Subschool boxes packed side by side in it. A tap on a School or
  Subschool box opens it in a pop-up, 1.4× type and icons, three groups across,
  with the spells of the group in view, pickable there.
- Ritual note only when the character holds Ritual Casting for a Skill the
  spell lists. The sheet sends `ritual_skills`: Ritual Casting Feats' Skills,
  plus Arcana for a Wizard or an Arcane Trickster (abilities_design.md →
  Rituals says they hold it from level 1).
- Slick: a 5-foot square (`area.size 1` in its Variant Override). Grease stays
  10 feet.
- The Save: Slick has no target, so its own `save` is null; only its square
  asks a Dex save, and the Save line showed the target's Save only. It now
  also lists the Area's Saves, so Slick shows DEX.

## 3. Schools still sharing a row (2026-12-28)

**Asked:** Augury and Convergence still share a row.

**Done:** nothing changed: v0.162 (from `c920d63`, which has the change) had
only just built; the tablet was on the older APK. Asked which version it shows.

## 4. Pop-up size (2026-12-28)

**Asked:** the pop-ups should never be this big: at least 20% clear between
the pop-up and each edge of the screen.

**Done:** the School pop-up is at most 60% of the screen wide and 60% tall,
and scrolls inside. Other pop-ups of the app are unchanged; asked whether
they should follow.

## 5. No spell descriptions in the pop-up (2026-12-28)

**Asked:** the School pop-up shows no spell descriptions; tapping a spell
closes it and puts that spell in view at the bottom of the screen.

**Done:** the pop-up shows the School, Subschools and group tiles only; a tap
on a tile closes it and puts the group in view below. Still open: whether
every pop-up keeps 20% clear at the edges (entry 4).

The v0.163 APK landed (from `ea5c438`).

## 6. Every pop-up 20% clear; Subschools fill the row (2026-12-28)

**Asked:** every pop-up leaves 20% of the screen clear at each edge.
Subschools take up the unused cells of a School's row: Enchantment's 3
Compulsion spells leave 2 cells, which Delusion could take, its description
in them. Do this for every Subschool, but only into two or more free cells,
never one.

**Done:**
- `Popup.SHARE` (60%): `Popup.present` and every Android alert (`showFit()`)
  stay within 60% of the screen each way and scroll inside. The full-screen
  picture zoom is left as it is. Rule in android_app.md → Pop-ups.
- Spell screen and School pop-up: a Subschool box that doesn't fit takes the
  rest of the row when 2+ cells are free (its groups wrap inside it), else
  starts the next row; the last box of each row stretches to fill it.

The v0.164 APK landed (from `46d2e7f`).

## 7. Uniform tile height (2026-12-28)

**Asked:** a picked spell group's tile is taller, to fit "1 picked"; make
the tiles one height.

**Done:** every group tile keeps the "n picked" line, hidden at 0, so picked
and unpicked tiles are the same height.

## 8. Subschool boxes at least two cells (2026-12-28)

**Asked:** every Subschool box takes at least two cells, even with one spell.

**Done:** `MIN_BOX` = 2 in the row packing; a box never takes a lone free
cell, so with one left it starts the next row (the box before stretches).

The v0.165 APK landed (from `4cd6e75`).

## 9. Wrapping Subschool boxes (2026-12-28)

**Asked (correction of entry 6):** Delusion beside Compulsion shouldn't stay
a square squeezed into the two free cells: it wraps around, taking up the
entire row below.

**Done:** a Subschool box that doesn't fit, with 2+ cells left on the row,
is an L-shaped box (`WrapBox`): name and description in the free cells, its
groups across the full row below. A tap in the notch reaches the boxes there.

The v0.166 APK landed (from `c95f292`).

## 10. Fixed description area; Sift's Tiers (2026-12-28)

**Asked:** the spell description area keeps one height whatever the number
of spells. Why does Sift have only a Tier 0 version? It should have one per
Tier.

**Done:** the description area is always 40% of the screen tall (scrolls
when longer). Sift: the catalog has it as a single Tier 0 spell
(`spells.yaml`); arcane_trickster_spells_review.md left "single spell or a
series?" open, and spells_review_notes.md proposes merging it with Detect
Traps into Search. Asked the author what each Tier changes before writing it.

The v0.167 APK landed (from `81a77b0`, with this thread's `255ab8b`).

## 11. Sift's earlier series (2026-12-28)

**Asked:** "merge with Detect Traps" was not what was meant: Sift had been
written at Tiers 0–5, the highest searching a whole building and looting from
a distance. Find the earlier thread.

**Done:** found in spell_priority_next_session.md §13 (merge proposal: Sift,
Quick, Careful, Thorough, Exhaustive, Flawless Search), never added to the
catalog. Added as written, Tiers 1–5 cast with Perception, it took Sift away
from Wizards, Sorcerers and Bards; asked whether to cast it with Arcana or
Perform, or with Perception. Not committed until answered.

## 12. Sift a Perception spell; wrapping boxes hold spells (2026-12-28)

**Asked:** Sift is a Perception spell, Tier 0 too; Arcane Tricksters and
Bards can pick it. And what is the point of a wrapping Subschool taking the
last two cells of a row without spells in them?

**Done:**
- Sift (`spells.yaml`): Tiers 0–5 as in §13, every Tier cast with
  Perception; Tier 0 keeps its 10-foot square, rank turns and channel. Bards
  get it as an extra spell (`extra_spells: [Sift]`, and the Bardic
  Spellcasting text); Arcane Tricksters already had it. Wizards and Sorcerers
  no longer learn it: the example Wizard and Sorcerer (Lira, Vessa) hold Wisp
  in its place, with the specs and creatures_tests.md to match. No character
  in `data/` held it.
- A wrapping Subschool box puts its name, description and first groups in the
  free cells, and the rest of its groups across the row below.

The v0.168 APK landed (from `c35a2cd`, with this thread's `3eb64b4`).

## 13. Six columns (2026-12-28)

**Asked:** make the spell screen six columns.

**Done:** `COLUMNS` 6 (was 5); the School pop-up stays three across.

The v0.169 APK landed (from `c7d70cf`, with this thread's `0735ddb`).

## 14. Stumpy's Prayer ritual note (2026-12-28)

**Asked:** Stumpy, choosing his spells, doesn't see the warning that he can
already cast Prayer as a ritual.

**Done:** `ritual_skills` gave only Ritual Casting's Skills and a Wizard's or
Arcane Trickster's Arcana; a Cleric draws Invocation Rituals through Sacred
Rites, not the Feat. It now adds Invocation with Sacred Rites. Spec:
`spec/ritual_skills_spec.rb`. Server only: the APK reads the list as it is.

## 15. Even halves for two Subschools (2026-12-29)

**Asked:** a Subschool box takes three columns when the next Subschool needs
three or fewer but would take up the rest of the row.

**Done:** a box under three cells widens to three when the next box (three
cells or fewer) would otherwise end the row stretched and still fits beside
it: 2 + 3 on six columns is now 3 + 3. Rows that already fill exactly
(2 + 2 + 2) are left alone.

The v0.173 APK landed (from `eed529c`).

## 16. Condition definitions above the spells (2026-12-29)

**Asked:** define the conditions a spell group uses above its spells: if
only the Tier 3 version inflicts confusion, confusion is still defined above
the Tier 0 version.

**Done:** `SpellDetail.view` gives each version its `conditions` (name and
the Effect Names description): those its data names (a Save's or an Area's
result) and those its description names, but for *casting*, *spiritual
weapon*, *held*, *compelled* and *blind* in text (plain-English uses). The
spell screen shows every condition of the group's versions in one box above
the first version. Spec: `spec/spell_detail_conditions_spec.rb`.

The v0.175 APK landed (from `581e577`).

## 17. Casting Skill on the spell screen (2026-12-29)

**Asked:** say which Skill a spell is cast with when it isn't the expected
one; for rituals, give the full Skill list.

**Done:** the creation catalog gives each Class's casting Skill
(`casting_skills`). A spell none of whose Skills is the Class's says
"Cast with …" in amber under its facts (Sift for a Bard: Perception). The
ritual warning now names every Skill the spell lists ("…using a ritual, with
Invocation or Healing").

The v0.176 APK landed (from `2d18189`); v0.177 from another thread's commit.

## 18. Lysander's Sift shows no "Cast with" (2026-12-29)

**Asked:** redoing Lysander's spells (v0.177), Sift doesn't say it is cast
with Perception.

**Done:** Lysander is a Rogue with the Arcane Trickster Archetype; the spell
questions named only the base Class (`rogue`, no casting Skill). Level up's
and the Spot Check's spell questions now carry the Archetype too
(`skill_class`), and the app takes the Archetype's casting Skill first.

## 19. The greased condition (2026-12-29)

**Asked:** add a greased condition saying what being greased does, and take
those details out of Grease.

**Done:** `greased` in conditions_effect_names.yaml: -2 Circumstance on
Athletics checks, +2 on Acrobatics (display only: no Effect Mechanic is
scoped to one Skill). Grease (Tier 1): a coated creature is greased whether
it saves or not (`fail: [prone, greased]`, `success: greased`); its text says
"is greased for the duration". The spell screen defines Greased above Slick.

The v0.178 APK landed (from `92753b9`); v0.179–v0.181 from other threads' commits.

## 20. "Bonus Action", not "Bonus" (2026-12-29)

**Asked:** bonus-action spells said "Bonus" where main-action ones say "Main
Action"; say "Bonus Action".

**Done:** `SpellDetail` gives `bonus` as "Bonus Action" and `free` as "Free
Action".

## 21. Mage Hand for the Arcane Trickster (2026-12-29)

**Asked:** Mage Hand is required for Arcane Tricksters and should say so;
show Mage Hand Legerdemain above the spell descriptions, as a condition is.

**Done:** Mage Hand Legerdemain gets `spells: [Mage Hand]` in talents.yaml;
the creation catalog gives each Class's such talents by series
(`spell_talents`), and the spell screen shows them above the series'
versions, before its conditions. Spec: `spec/spell_talents_catalog_spec.rb`.

**Open:** what "required" means for Mage Hand (asked the author).

The v0.182 APK landed (from `4bef32a`); v0.183–v0.184 from other threads' commits.

## 22. Ritual note once; Stumpy's note; Mage Hand required (2026-12-29)

**Asked:** show the ritual note once at the top, not on every Tier; why does
Stumpy still see it; Arcane Tricksters pay for Mage Hand, but it is picked
automatically, can't be unselected, and says Required.

**Answers:** Stumpy (Cleric 4) holds Sacred Rites, which reaches Invocation
spells up to his own Tier only; the note ignored the Tier, so it showed on
Prayer's Tier 3 version too.

**Done:** the note shows once above the group, naming the versions the
character can already cast as a ritual (Tier no higher than its own, from
the sheet's `tier`) and their Skills. `required_spells: [Mage Hand]` on the
Arcane Trickster's spell selection; `SpellPoints.study_offer` marks it
`required`, the level-up and Spot Check buy steps refuse picks without it,
and the app ticks it from the start, labels it Required and won't untick it.
Spec: `spec/spell_talents_catalog_spec.rb`.

The v0.186 APK landed (from `de784c3`); v0.187–v0.192 from other threads' commits.

## 23. Light level steps on light and darkness spells (2026-12-29)

**Asked:** define the light level steps above any spell that uses them
(Darkness, Light), as conditions are.

**Done:** `Spell Screen Terms` in abilities_config.yaml lists glossary terms
and the words that name them; `SpellDetail` adds a term to a version's
`conditions` when its description uses one, with the abilities glossary's
text. Light Level (the six-step scale) now shows above Light, Darkness,
Darkvision, Sift and Scry. Server only: the app already shows `conditions`.

**Open:** the glossary names the steps but no rule says what each step does
(Dim, Darkness…); asked the author whether to write that.

The v0.193 APK landed (from `c87f591`); v0.194–v0.196 from other threads' commits.

## 24. Drafting what each light level does (2026-12-30)

**Asked:** why draft the light level steps, weren't they written? If not,
draft them.

**Answer:** they were never written: the six-step scale came from the spell
review (v0.112, `99c4ca83`), and no doc, catalog or code says what a step
does in play.

**Done:** a draft in the abilities glossary's Light Level entry, built on
rules already there (concealment, darkvision, low-light vision, light
sensitivity): Magical Darkness (no sight, darkvision included; full
concealment; only higher-Tier magical light lifts it), Darkness (full
concealment without darkvision; darkvision sees Dim), Dim (partial
concealment, -2 Circumstance on sight-based Perception; low-light sees twice
as far), Normal (no effect), Bright (light sensitivity dazzles), Fully
Illuminated (no shadows: no concealment from the light, only cover hides).
The spell screen and Compendium show it.

**Open:** the author reviews the draft.

The draft shipped in the v0.197 APK (built from `95dc3d4`, which holds `44a9e3b`).

## 25. The author's light level wording (2026-12-30)

**Asked:** the author gave each step's text: Magical Darkness (light
magically suppressed; full concealment against all, darkvision included),
Darkness (full concealment against those without darkvision), Dim (partial
concealment against creatures further than 10 feet away, unless they have
darkvision), Normal (normal light), Bright (sunlight; light sensitivity
dazzles), Fully Illuminated (magical; no shadows).

**Done:** the Light Level glossary entry now says exactly that, in place of
the draft ("further then" written "further than").
