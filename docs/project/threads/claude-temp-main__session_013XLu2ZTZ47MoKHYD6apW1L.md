# Thread log

- **Branch:** `claude/temp-main`
- **Session:** `session_013XLu2ZTZ47MoKHYD6apW1L`

## 2026-12-28 — Spell description corrections

Asked: reword three spells in `docs/common/abilities/spells.yaml` and paste each spell group's description back for review.

- **Dimensional Space** (Dimensional Painting): Tier 0 needs a picture 5 square feet or larger; Tier 1 works with any picture 5 inches or larger; Tier 2 is a backpack whose space only the caster can reach, suspicious guards and the search save removed, the permanent option kept; Tier 3 loses the two entrances and the scrying line.
- **Hearsay**: each Tier now ends "This can only be cast once per month/week/day in the same settlement."
- **Detect Magic** Tier 2: a spell's aura lingers for days equal to its caster's rank; the caster may attempt to identify the magical signature of any aura seen (lingering aura, active spell, magical object).

Left open: Detect Magic Tier 3 still says signatures are identified "up to 1 week after"; the group description still mentions a tattoo, which no Tier uses.

## 2026-12-28 — Second pass on the same spells

Asked: replace these descriptions with the author's wording.

- **Dimensional Space**: in Tier 0 (and in Tier 1, which shares the sentence) the picture's contents become "Anyone can reach in to take it back out." In Tier 2, only creatures that fit through the backpack's opening can hide inside. "Tattoo" removed from the summary.
- **Detect Magic**: Tier 0 now detects stationary auras only. Tier 1 drops the sentence about moving auras, since "stationary" already covers it. Tier 2 adds that identifying a signature takes a spell check, which feats the caster has may penalize. Tier 3 now detects moving auras too, a caster check finds hidden auras, and lingering auras last a week per rank of the caster.

## 2026-12-28 — Short spell group descriptions

Asked for the group description of every spell group, then gave new one-sentence group descriptions: a group description names what the spell does, without specifics such as radius.

- Acid, Electricity and Cold Dart: "Resolves as a ranged attack" removed; they can no longer be channeled (channel block removed, duration instant).
- New group descriptions: Heal, Detect Magic, Light, Recharge, Muffle, Speak with Plants, Entangle, Hearsay (new `description`; its per-Tier prefix and end kept), Timely Inspiration, Web, Darkvision, Benign Transposition, Repair, Healing Word, Protection from Poison, Obscuring Mist, Expeditious Retreat, Expeditious Excavation, Blindspot, Darkness.
- Groups with no Tier entries (Recharge, Entangle, Web, Darkvision, Speak with Plants, Timely Inspiration, Benign Transposition, Protection from Poison, Obscuring Mist, Expeditious Retreat, Expeditious Excavation) used the group description as their only rules text, so the old detailed text moved into `variant_overrides`.
- Encounter design and a code comment now use Rending Chord, not Acid Dart, as the example of a channel that attacks again.

## 2026-12-28 — Enchantment school; drafts for the remaining groups

Asked: make the Enchantment school's description "Influencing the minds of others" (done in `abilities_config.yaml`), and draft one-sentence group descriptions for the remaining long or missing ones. The drafts were posted in chat for review, not applied.

## 2026-12-28 — Remaining group descriptions applied

The author approved the drafted group descriptions, with these changes: Blind "Permanently blind a creature", Death Knell "Slay a helpless creature and absorb its life force", Call of Kali Ma "Crush a target's heart", Harm "Wound a creature", Surgery "Perform surgery on a creature to heal debilitating injuries", Charm "Beguile a creature", Prayer "Call upon your deity to heal a creature". All 23 applied. Groups whose description was their only rules text kept it in `variant_overrides` (Restoration's empty overrides replaced). Checked: every Tier's resolved text is unchanged.

## 2026-12-28 — Delusion subschool

Delusion does not make a target act; that is Compulsion. Its description is now "Making a mind believe or notice the wrong thing."

## 2026-12-28 — Harm skills; Delusion again; spell review list

- Harm is not a Bard spell: its skills are now `invocation` and `restricted_magic` only (was healing, druidic, perform_, invocation).
- Delusion subschool now reads "Altering perception, awareness, or mental acuity."
- Asked for every spell, ordered by spell group, with its name and description, 20 at a time in chat for review.

## 2026-12-28 — Review of spells 1–20

The author reviewed the first 20 spells:

- **Rule:** a spell description never says how long the spell lasts; that is `duration`. Recorded in abilities_design.md (the `description` field), along with the short group description rule.
- **Beguiling Gift:** T0 the target takes the object and examines it; T1 it is compelled to use the object if it can; T2 Close, rank×10 minutes, and T3 Medium, rank days, offer objects to all targets in range, who are forced to use them.
- **Benign Transposition** is now Tiers 0–3: T0 teleports one target 15 feet within sight; T1 swaps two willing creatures; T2 unwilling ones save; T3 rearranges up to rank creatures, and the caster picks who lands in which square. Tier names drafted.
- **Blind** is now Tiers 0–3: T0 lasts 1 turn; T1 partially blinds (new `partially_blind` condition: partial concealment against it); T2 is the old permanent Blind; T3 is a 10-foot square. Tier names drafted.
- **Blindspot:** Fade, Unnoticed, Blindspot and Greater Blindspot in the author's wording (pronouns fixed to "it" where the target is another creature).
- **Blur** is now Tiers 0–3: rank turns; rank minutes (the old Blur); allies within 30 feet; four blurred copies (a d10 roll of 9–10 picks the real creature). Tier names drafted.
- **Charm:** durations taken out of the descriptions; Improved Charm now enthralls (new `enthralled` condition) instead of dominating, since domination is Compulsion.
- **Clatter** removed (loadout, icon, the set-aside Tier 4–5 entry; a spec now uses Dazzle).
- Open: dart ladders for every element (Tiers 0–5) and further Call of Kali Ma versions: drafts asked for.

## 2026-12-28 — Distract, Latchwork, attribute spells

- **Distract** rewritten as Distract, Quick Distraction, Persistent Distraction and Deadly Distraction: T0 the target is flatfooted against the next attack (no Perception penalty); T1 the same as a bonus action; T2 flatfooted for rank turns, with a Full Round Action to save again; T3 as T2, and sneak attack damage against it is doubled while it is flatfooted.
- **Latchwork** is a bonus action at every Tier.
- **Wit, Insight and Presence** are now Transmutation (Enhancement), like Might, Grace and Vigor (they were Enchantment, Emotion).

## 2026-12-29 — Existing versions, not drafts; Beguiling Gift deleted

- The author wants the already-written higher Tiers of the darts (every element) and of Call of Kali Ma ported, not new drafts: Tiers 1–3 live, Tiers 4–5 in `spells_pending_tiers.yaml`.
- Searched: this repo's history on every branch, every branch of `crimson-steel-rules` and `crimson-steel-online`. The darts were only ever Tier 0 (`Elemental Dart`, split on 2026-12-26), and Call of Kali Ma only ever Tier 2. `old_thread_project_summary.md` names `spells_backlog.yaml` (with a Call of Kali Ma ladder), which was never committed to any of them. Asked the author where it is.
- **Beguiling Gift** deleted (catalog, icon, cleric loadouts, set-aside and not-approved entries): it does not work at higher Tiers.

## 2026-12-29 — Element ladders, Call of Kali Ma, area sizes by Range

- `spells_backlog.yaml` was not found anywhere, so the author asked for drafts based on what was found.
- **Acid, Cold, Electricity** are now full series on the Elemental Ladder, like Fire: Tiers 0–3 live, 4–5 in `spells_pending_tiers.yaml`. Element effects follow the old rules (`crimson-steel-online` DAMAGE_AND_RECOVERY.md): acid keeps eating (half the damage again each turn until 0); cold hampers and makes difficult terrain; electricity penalizes creatures in metal armor. Tier names drafted.
- **Call of Kali Ma** is a series: Touch (T0, distracted), Grip (T1, moderate damage), Call (T2, unchanged), Wrath (T3, 2 targets); Embrace and Judgment (T4–5) in the pending file. Drafted.
- **Area sizes:** an Area `size` may be a named Range (Close, Medium, Long), read as that distance in squares (abilities_design.md, Area). Blindspot uses it: Fade and Unnoticed are self-cast with a Medium area around the caster; Blindspot and Greater Blindspot have range Close and a Long area around the target. Descriptions say "in the area" instead of naming a range.
- **Greater Dimensional Pocket:** "Attacks from outside cannot reach in." removed.

## 2026-12-29 — Splash, frozen in place, shock, Call of Kali Ma rebuilt

Asked: the Tier 1 splash deals Bonus Damage alone (Tier + Competency, no mod, no successes), under a more accurate name than "minimum damage"; cold's stronger condition is frozen's version of held, broken by a pure Strength check; electricity applies shock equal to the damage in place of hampered; the same ladder for Fire and Sacred Flame, with the Elemental Ladder updated; Call of Kali Ma rebuilt: T0 1 major on a failed save; T1 Close, concentration, 1 major on a failed save, ends on a successful save; T2 Medium, 2 major and paralyzed on a failed save; T3 Long, 2 targets, no concentration, each turn a full round action save to end it or major damage equal to the caster's Bonus Damage.

Done:
- Fire, Acid, Cold, Electricity and Sacred Flame on one ladder: Dart (T0), Burst (T1, attack plus splash), Ball (T2, 10-foot radius), Rain/Storm (T3); T4–5 in `spells_pending_tiers.yaml`. Names: Fire Dart / Fire Burst / Fireball / Rain of Fire; Acid Dart / Acid Burst / Acid Ball / Acid Rain; Cold Dart / Frost Burst / Ice Ball / Ice Storm; Electricity Dart / Lightning Burst / Ball Lightning / Thunderstorm; Sacred Dart / Sacred Burst / Sacred Orb / Sacred Pyre. Descriptions carry no saves, conditions or durations.
- Area `splash: bonus` (code and docs); **Bonus Damage** defined in the abilities glossary.
- `frozen_in_place` condition; a catalog `break_free: { check: str }` makes Break Free roll that attribute alone.
- Save outcome `shock`: shock equal to the damage the cast dealt.
- Call of Kali Ma: Pang / Grip / Call / Wrath of Kali Ma, `skills: [invocation, restricted_magic]`; T4–5 drafts pending.

Open: how long cold's hampered lasts from an instant Spell; electricity's "stronger" shock; Kali Ma T2's damage per round and T3's duration.

## 2026-12-29 — Lull renamed

Asked: Trivial Lull → Fleeting Lull, Lesser Lull → Lull Creature, Standard Lull → Lull Group. Done; Creatures holding the old keys read them as the new ones (`RENAMED_SPELLS`), so `data/` is unchanged.

## 2026-12-29 — Phantasm renamed; answers on cold, electricity and Kali Ma; stunned

Asked: Phantasm's Tiers become Fleeting Sound, Phantasmal Speech, Phantasm and Terrifying Phantasm, with the author's descriptions and the group description "Create imaginary experiences in the minds of other creatures". Answers: cold's conditions last 1 round; electricity's stronger effect is stunned; Call of Kali Ma Tier 2 deals its damage on the cast and every round; Wrath of Kali Ma lasts rank turns, its targets are paralyzed and save at the end of their turn. Stunned says it allows no reactions.

Done:
- Phantasm renamed with the author's text (typos fixed: "chieftain", "make", "are"). Old keys read as the new ones (`RENAMED_SPELLS`).
- Save Spec `duration`: how long the Save's Conditions last. Cold and Electricity Tiers 1–3 use 1 turn. Electricity: T2 fumble shock + stunned, T3 fail shock + stunned and success shock.
- Kali Ma T2 description says each round; T3 fail is Bonus Damage + paralyzed, free save at the end of its turn, rank turns. T4–5 pending drafts follow.
- Stunned carries `cannot_react`.

## 2026-12-29 — Illusion of Calm concentration; Hidden Presence; Illusion reworded

Asked: Calm Draw, Illusion of Calm and Hidden Presence become concentration, with the author's descriptions. Then: the Illusion Tiers' "Create real light in a 10 foot cube" reads like a light spell; reword them as illusions without repeating that they make real light.

Done:
- Illusion of Calm group: `channel: maintain` on every Tier; the author's texts; Illusion of Calm lays `partial_concealment`; Hidden Presence added as Tier 2 (draft fields: rank minutes, observers' Intelligence save, fail `[believes_illusion, unseen]`).
- Illusion Tiers 0–3 reworded as illusory sound / image / scene / illusion that can be felt; sizes and ranges left to the fields.

Open: the Illusion group description still says "Create real light, sound … Concentration up to Greater."

## 2026-12-29 — Illusion attacks: light / heavy attack, concentrate action

Asked: descriptions name a light or heavy attack, not a number of dice; Greater Illusion attacks through a concentrate action instead of granting free attacks.

Done:
- Greater Illusion: `channel: { mode: fire, attack_roll: true, retarget: true }`; each concentrate action is an attack, 5 force or emotional damage plus net successes.
- True Illusion: "a light attack" in place of "one attack with 4 dice"; "foes defend normally" dropped.
- Pending Tiers 4–5: heavy attacks, damage worked out (8 and 11), sizes and durations left to the fields.

Open: whether True Illusion's attack should also take a concentrate action.

## 2026-12-29 — Illusion force and damage; Improved Omen

Asked: an Illusion's force has Strength equal to the casting attribute; its attacks deal the usual Spell damage (bonuses and successes), not a set amount (set amounts are for major damage only, as in Call of Kali Ma). Improved Omen gets the author's text.

Done:
- Illusion Tiers 2–5: Strength is the casting attribute; damage numbers removed; `effect_hash.force_strength` dropped.
- Improved Omen: the author's text after Omen's shared "Ask about a course of action."

## 2026-12-29 — Illusion deals no emotional damage; Compendium vs Spot Check text

Asked: Illusions never deal emotional damage (that is Enchantment). Why do spell descriptions differ between the website's Compendium and the Spot Check?

Done:
- Greater Illusion deals force damage; pending Tiers 4–5 force, fire or cold. True Illusion's terrifying-display attack removed: light and sound have nothing to deal damage with.
- Compared every catalog spell (291): the Compendium popup (`/spell-detail`) and the tablet's spot check (`/api/creation/spell_versions`) both build the text from `Abilities.lookup` + `SpellDetail.view`, and all 291 match. The tablet keeps the versions it fetched for as long as the screen is open, so it can show older text after a change; it also shows the condition definitions in a separate card and a shorter facts line.

Open: whether True Illusion keeps any attack; an example of a mismatch.

## 2026-12-29 — Call of Kali Ma descriptions; review batch 2

Asked: the author's descriptions for Call of Kali Ma Tiers 0–3; show the next 20 spells not yet reviewed.

Done: Kali Ma Tiers 0–3 take the author's text (Tiers 4–5 drafts follow Tier 3's). Batch 2 (spells 21–40: Cleanse, Coalesce, Command, Confusion, Create Pit, Darkness) shown in chat, picking up after Clatter; Cold was skipped as it was just reworked.

## 2026-12-29 — Batch 2 feedback; description rules swept across the catalog

Asked: Cleanse, Coalesce, Command, Confusion and Create Pit get the author's texts (Create Pit gains Create Hole at Tier 0 and Create Acid Pit at Tier 3). New rules: no "while channeled" on a concentration spell; no "touched creature"; every bonus names its type; no "target creatures" for one target; no turn counts or durations; no area sizes; no "needs no concentration"; the residue rule belongs to the subschool. Always show every Tier of a group. Fix every description that breaks these rules, then show the Darkness spells again and another 20.

Done:
- Cleanse: the author's texts with Guidance bonuses; all Tiers concentration (Tiers 1–3 drafted that way); group description "Purge afflictions."
- Coalesce: the author's texts; the Calling subschool says a vessel dissolves into residue when its spell ends.
- Command: the author's texts; Tier 2 (2 targets) "Target creatures", Tier 3 (area) "Creatures in the spell effect".
- Confusion: the author's texts; Lingering Confusion and Confusion save again at the end of each turn (`target_escape_save` free, Wisdom).
- Create Pit: Create Hole, Create Pit, Create Spiked Pit, Create Acid Pit, with depth caps in `effect_hash`.
- Swept every description in the catalog and the pending Tiers: area sizes, "touched", durations, "until the end of its next turn", "Temporarily", "Grants the target" removed or reworded; Thorough Search got an area field.
- Light and Darkness: text without the radius. An area field made the cast wait for the area to be placed, so they keep the radius in `effect_hash` for now.

Open: how Light and Darkness should show their radius; whether Cleanse Tiers 1–3 should be concentration.

## 2026-12-30 — Every spell needs Tiers 0–3; batch 3 texts

Asked: list the spells without a Tier 0, 1, 2 and 3 version and draft the missing Tiers. Blinding Flash (Medium, 20' burst, rank turns: fumble blind, fail partially blinded, success dazzled, a full-round save steps it down) and Starburst (Long, 30' burst: fail blind, success partially blinded). Death Knell loses "Restricted necromancy" (its skill says it). Remove Detect Traps. Diagnose gets the author's texts (Lesser on a 10-foot area; Standard can scry the inflicter from a drop of blood). Pitch Darkness keeps its emotional damage: it is resonance illusions that must not deal it. Adjust See Magic.

Done: all of the above. "Partially blinded" is the `clouded_vision` Condition. `target_escape_save` gained `on_success: step_down`, which moves the Condition one step down its ladder (the DM applies it). See Magic now detects moving auras and identifies signatures as Detect Magic Signatures; its contradictory "a week per rank" is gone. Detect Traps removed from the catalog, its icon and the loadouts. The 25 groups missing Tiers were listed in chat with drafts; none are in the catalog until the author approves them.

## 2026-12-30 — Save Again; drafts shown in full

Asked: make the game resolve Blinding Flash's full-round save that lowers the condition one step. Don't define terms in descriptions ("Target creature gains low-light vision"). Show the drafts again with every Tier's full description, the existing ones included.

Done: a Condition laid by a Spell whose `target_escape_save` is a full turn action now carries the escape save (`escape` metadata). Break Free offers it as **Save Again (<Condition>)**: the named save at its Dice Cap, no Combat Pool, every Main Action spent; a made save ends the Condition or steps it down its ladder, and the step keeps the escape save (encounter_design.md → Break Free → Save Again). Website panel, tablet option and server flow covered; specs added. The drafts were shown again in full in chat, not added to the catalog.

Open: free end-of-turn escape saves (Confusion, Lingering Confusion, Kali Ma Tier 3) are still the DM's.

## 2026-12-30 — Fear on areas; no condition definitions or creature counts in descriptions

Asked: Trivial Fear's "(-1 Morale on all checks)" redefines a condition; descriptions must not. Don't give the number of creatures as a number: rank-based counts are allowed, an area is better. Fear moves to areas like the other spells, and its higher Tiers deal emotional damage too.

Done: Fear now has real save fields (Wisdom: fail frightened, fumble panicked, success shaken; Trivial: fail shaken). Tiers 0–1 one target; Standard a 10-foot square and Improved a 20-foot radius, both Medium, dealing emotional damage (half on a success, as Cutting Words). Pending Tiers 4–5: 30- and 60-foot radius, Long, panicked/frightened with damage. A spec checks Standard Fear's damage and Conditions.

Open: 21 more spell versions give a number of targets (the attribute spells, Resistance, Magic Vestments, Command, Benign Transposition, Kali Ma, Rending Chord); asked the author how to convert them.
