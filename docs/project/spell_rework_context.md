# Spell Rework — Working Context

Living tracker for the spell rework on `claude/wizardly-ride-tbxz4c`. Other threads: read this first, then [spell_rework_handoff.md](spell_rework_handoff.md) for what to implement. Update this file whenever a ruling is made or an issue opens or closes.

## Scope

Every Spell becomes a **Tier 0–5 series** (Tier 6 is reserved for gods and is never defined). Each tier is a significant step up, not just more targets. Approved spells live in `docs/common/abilities/spells.yaml`; spells awaiting the author's approval live in [spell_review/spells_not_approved.yaml](spell_review/spells_not_approved.yaml) (not loaded by the server). Open questions are in [spell_review/spells_review_notes.md](spell_review/spells_review_notes.md) §1 and mirrored in the handoff.

## Status (catalog v0.121)

- **Approved, in the catalog:** 56 spells — elemental series (Sacred Flame, Fire, Frost, Acid, Lightning), Search, Pit, Entangle, Web, Harvest, Grace/Vigor/Wit/Insight/Presence, Message, Illusion of Calm (tiers 0–1, to expand), plus the earlier bard, cleric and druid spells.
- **Not approved:** Mage Hand (first), Grease, Blindspot, Spark Shower, Hideous Laughter, Unravel, Distill, Reap, Pyre, Coalesce, Detect Magic, and 30 older catalog spells (see the YAML).
- **Still to convert to Tier 0–5:** Silent Portal (Tier 0 on purpose), Repair, Murderous Command, Speak with Plants, Summon Mount, Grasp, Timely Inspiration, Benign Transposition, Obscuring Mist, Expeditious Retreat, Expeditious Excavation, Hold Person, Darkvision, Blind, Protection from Poison, Magic Weapon, Blur, Trailsense (0–2).
- **Open decisions:** 11, listed in the handoff.

## Rulings so far (the author's decisions)

**Writing spells**
- One-word spell names where possible; the tier adjective is added in front. Never reuse an instrument's name for a spell. Tier words come from `tier_words.yaml`; avoid Transcendent, Perfect and Mythic for Tier 5.
- Descriptions are short. No "As the previous spell…", no restating the save/stacking rules, no cure instructions. Put numbers in fields (`damage_mod`, `range`, `area`), not prose.
- Tier 0 is a small, real effect — never strong. Tier 0 and 1 are usually Close range.
- Use **Wisdom save** / **Dexterity save**. Curses are Circumstance penalties; Providence is for nudges. Areas rather than "up to N creatures" at higher tiers.
- Spells that depend on how well you rolled use successes (e.g. duration "1 minute per success").
- Random casting times (`3d10 minutes`, `1d10 turns`) suit spells whose spirits arrive on their own schedule.

**Terms**
- **Ace** = a die that rolled 10; **Critical** = 3+ Aces and Degree of Success 4+ (replaces Critical Success and Windfall).
- **Light Attack / Heavy Attack** = the skill's minimum / maximum dice (never below 4).
- **Quarter Mod / Half Mod** = attribute ÷ 4 / ÷ 2, rounded down; used for weapons and spells (`damage_mod`).
- **Providence** bonus: a nudge — minor nudges one die, major nudges every die.
- **Hampered / Held / Pinned / Frozen**, **Burning**, **Oversaturated**: conditions and terms added by this rework.

**Mechanics**
- Opposed save: its successes are subtracted from the caster's. Ending save: rolled alone, with a penalty from the caster's attribute (already in `abilities_design.md`).
- Elemental spells never need concentration; one cast runs its course. See the Elemental Ladder in `abilities_design.md`.
- Spells cannot reduce an armor's damage reduction; they damage armor for quarter or half of the damage dealt.
- Clerics pick domains not granted by their god unless anathema to it, at reduced benefit. Each spell lists its own `domains:`.
- Casting skills now include `appraisal` and `perception`.

## Where things live

| What | Where |
|---|---|
| Approved catalog | `docs/common/abilities/spells.yaml` |
| Rules (ladder, saves, schema) | `docs/common/abilities/abilities_design.md` |
| Conditions | `docs/common/conditions/conditions_effect_names.yaml` |
| Cross-thread work | [open_items.md](open_items.md) |
| Handoff for implementers | [spell_rework_handoff.md](spell_rework_handoff.md) |
| Review files (author reads these) | [spell_review/](spell_review/) |

## Rules for other threads

- Do not approve drafts or move spells between files; the author does.
- Do not merge `claude/wizardly-ride-tbxz4c` spell files over your own without checking `status:` — drafts are unapproved.
- Spells another branch creates or changes go to the not-approved file until the author approves them.
