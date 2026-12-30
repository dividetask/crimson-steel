# Thread log

- **Branch:** `claude/project-thread-qfue10` (started from `claude/project-thread-13xxim` at v0.225)
- **Session:** `session_013XLu2ZiqKZ1L7ipt9KkFHK`

## 1. Finish the light level effects (2026-12-30)

**Asked:** take over the light levels from the old sessions; check them against the later decisions on low-light vision, darkvision and the light descriptor.

**Done:** the author's own wording of all six steps was already in the glossary (v0.199, `501ea1bc`), which settled the draft's two questions: no -2 to Perception in Dim, no bonus in Bright. Four gaps went to the author.

## 2. The four answers (2026-12-30)

**Said:** low-light vision doubles Dim's 10 feet, without changing Dim's definition. Fully Illuminated blinds creatures with light sensitivity. The caster of Pitch Darkness sees through it: a player character may see through their own darkness, but no racial ability or spell may negate all darkness. Nothing of Tier 2 or lower creates Magical Darkness or Fully Illuminated.

**Done:** the glossary's Light Level and Low-Light Vision entries and the `light_sensitivity` trait. The Tier limit is one rule in Light Level, shown above Light and Darkness, so no Spell's text changed.

**Open:** Light and Darkness say they end "magical darkness" and "magical light" of a lower Tier, meaning the other Spell's area; lower Tiers no longer make Magical Darkness, so the author is asked about rewording.

The v0.226 APK landed (from `686d171a`).

## 3. Magically Illuminated; the Tier limit moves (2026-12-30)

**Said:** Fully Illuminated becomes Magically Illuminated. Remove the separate sentence on the Tier 3 limit and put that detail in the light levels themselves.

**Done:** renamed in the glossary, the light sensitivity trait, Scry's Tiers 2 and 3, the config terms, docs and spec. Magical Darkness and Magically Illuminated each say "Only an effect of Tier 3 or higher creates it."

**Open:** the rewording of how Light and Darkness end each other (entry 2) is still unanswered.

The v0.227 APK landed (from `c2529cf6`). Merged into `claude/project-thread-13xxim` as `bf25f63c`.

## 4. Notes for every conversation (2026-12-30)

**Said:** in the project chat: every conversation keeps its own notes file as CLAUDE.md describes, project conversations and spawned threads the author responds in included.

**Done:** this file already held entries 1–3; brought up to date.

**Open:** whether Light and Darkness (Tiers 1–3) may say they end "Darkness spells" and "Light spells" in place of "magical darkness" and "magical light". Suggested yes; not answered.
<<<<<<< HEAD
=======

The v0.228 APK landed (from `4b5cc7c2`).

## 5. What Light and Darkness dispel (2026-12-30)

**Said:** the wording is confusing. The spells were never meant to dispel the Magical Darkness light level, but darkness made by magic: a Tier 0 spell that turns normal light dim is dispelled; a wall that blocks the light leaves nothing to dispel.

**Done:** Light and Darkness, Tier 1 and up, now "dispel any lower-Tier magic" they touch that lowers (Light) or raises (Darkness) the light level, in the catalog and in the pending Tiers 4 and 5. Darkness mirrors Light, as before.
>>>>>>> 60e54c9a
