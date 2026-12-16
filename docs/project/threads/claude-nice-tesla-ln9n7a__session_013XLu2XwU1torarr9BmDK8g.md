# Thread log

- **Branch:** `claude/nice-tesla-ln9n7a`
- **Session:** `session_013XLu2XwU1torarr9BmDK8g`

## 1. 2026-12-16: find the lost per-Tier Silence

**Asked:** the author remembered Silence having very different text at each Tier, missing from the current version, and asked for a search of the git history.

**Found:** the per-Tier version is `c534d841` (26 Nov, `claude/gifted-fermi-mazp4k`): Trivial was a concentration duel, Lesser a single-target save, Standard to Advanced 20-foot areas (Advanced adding no scrolls or wands), Superior every enemy caster in sight. The same thread replaced it on 30 Nov (`c6d6bd8e`, `43f28990`) with an area at every Tier; `06ffda63` reworded that; it is what the branch had. Nothing changed.

## 2. 2026-12-16: hook: unverified commits

A stop hook asked to rewrite the branch's commits by other authors. Not done: it needs a force-push, which CLAUDE.md forbids on `claude/*` branches.

## 3. 2026-12-16: bring back the 26 Nov Silence, renamed, enforced

**Asked:** restore the 26 Nov version with these Tiers: Trivial Gag (Tier 0), Gag (Tier 1), Silence (Standard: a point or creature, no object), Improved Silence (an object too; no wands or scrolls), Suppress Magic (Advanced: no magical spell can be cast), Nullify Magic (Superior: no Ability that needs Mana; magic items lose their properties inside).

**Answers:** Superior stays an area. Radii are the later 20 / 30 / 40 / 60 feet (the author wrote "20/30/60"; taken as that list). Suppress Magic and Nullify Magic still block sound. Advanced and Superior take an object too. Moving the area as an Action is dropped; the DM moves an object's area with the object. Enforced by the server, read from where each Token stands now. Silence stops the Spells a creature knows, unless it holds Silent Spell for that Skill; Improved Silence also stops scrolls and wands. Potions and oils work under Suppress Magic and do nothing under Nullify Magic. Nullify Magic also ends every spell already running and every effect on creatures inside, except its own.

**Done (v0.278 a):**
- `spells.yaml` Silence: names `[Trivial Gag, Gag, Silence, Improved Silence, Suppress Magic, Nullify Magic]`; Tiers 0 and 1 are the 26 Nov single-target versions; Tiers 2 to 5 are areas of 20 / 30 / 40 / 60 feet with `suppress: silence / items / spells / magic`; `alt_target` is `point` at Tier 2 and `[point, object]` from Tier 3.
- `Encounter::MagicSuppression`: what holds a creature (the `silenced` Condition, or the strongest suppressing Zone its Token stands in). Held casts are greyed out with why in the Cast and Item lists (page and phone), and `resolve_cast` refuses them. Specials that cost Mana are refused under Nullify Magic.
- Nullify Magic: magic items mundane while inside (`Equipment.magic_suppressed?`, `Stack#mundane`; no granted Spells, Abilities or Ring parry); a sweep after each cast and each Token or Zone move ends the spells, effects and other Zones inside, keeping its own.
- Cast on an object: placed like a point; the DM drags a placed area by its center handle on the web map (`POST /atlas/move_zone`).
- Docs: `encounter_design.md` → Suppressed magic, `abilities_design.md` (`alt_target` list, Area `suppress`), `atlas_design.md` (Move Zone). Spec: `spec/encounter/magic_suppression_spec.rb`.

**Open:** the phone map has no zone handle (web only, as agreed). A creature held only by a Zone shows no Condition badge; its greyed-out casts say why.
