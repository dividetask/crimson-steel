# Thread log

- **Branch:** `claude/temp-main`
- **Session:** `session_013XLu2az5s1Vtc5Gw82M4bv`

## 1. Why Tier 5 spells in the Compendium (2026-12-30)

**Asked:** why the website's Compendium shows Tier 5 versions of spells, when
all Tier 4–5 versions had been moved to pending.

**Answer:** only Sift had them (Exhaustive Search, Tier 4; Flawless Search,
Tier 5). Its Tier 0–5 series was added on 2026-12-28 by thread
`session_013XLu2YRjsm6D4EDLb2qnxx` (entries 11–12), after the 2026-12-26 move.

## 2. Move Sift's Tiers 4–5 to pending (2026-12-30)

**Asked:** move them to pending.

**Done:** Sift's whole entry, as it stood, appended to
`docs/project/spell_review/spells_pending_tiers.yaml`; the live entry keeps
Tiers 0–3 (Sift, Quick, Careful, Thorough Search). The Compendium now lists no
Tier 4–5 spell. `spell_study_spec` no longer expects Tiers 4–5 to open at
levels 16 and 30; listed in the pending file's restore notes.
