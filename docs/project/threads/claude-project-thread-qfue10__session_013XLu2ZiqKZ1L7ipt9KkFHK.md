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

The v0.228 APK landed (from `4b5cc7c2`).

## 5. What Light and Darkness dispel (2026-12-30)

**Said:** the wording is confusing. The spells were never meant to dispel the Magical Darkness light level, but darkness made by magic: a Tier 0 spell that turns normal light dim is dispelled; a wall that blocks the light leaves nothing to dispel.

**Done:** Light and Darkness, Tier 1 and up, now "dispel any lower-Tier magic" they touch that lowers (Light) or raises (Darkness) the light level, in the catalog and in the pending Tiers 4 and 5. Darkness mirrors Light, as before.

The v0.229 APK landed (from `60e54c9a`). Merged `claude/project-thread-13xxim` (v0.236) in.

## 6. Descriptors, Starfall's damage, Thorough Search (2026-12-30, answered in the project chat)

**Said:** (1) Light has the light descriptor, Darkness gets the darkness descriptor, and each dispels lower-Tier magic with the other's descriptor ("It dispels any Tier 0 magic it touches with the darkness descriptor."). With that the wording is approved. (2) Brilliant Light and Pitch Darkness deal no fixed damage: Starfall's amount. (3) Thorough Search keeps working in magical darkness, as one can search by touch.

**Done:** the `darkness` descriptor, its glossary entry and the new wording, also in the pending Tiers. Tier 3 of both is now a 60-foot Area placed on the map that deals a quarter of the casting stat + Tier + Competency at the start of a turn, sparing its caster; Brilliant Light doubles it for the undead. An Area takes `damage_type`, `spares_caster` and `double` for this. Thorough Search is unchanged.

**Open:** no Race is a demon, so only the undead are doubled by the app. The pending Tiers 4 and 5 still state 4 and 8 damage.
