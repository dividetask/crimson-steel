# Spell Rework — Handoff to Implementing Threads

For threads that implement what the spell rework changed in the docs and catalog. Context and rulings: [spell_rework_context.md](spell_rework_context.md). Cross-thread backlog: [open_items.md](open_items.md). Scope of this document is `claude/wizardly-ride-tbxz4c` only.

"Not read by the engine" below means a search of `lib/`, `public/js/` and `views/` found no reader when this was written — verify before building.

## 1. Data the catalog already carries but the engine may not read

| Field / term | Meaning | Status |
|---|---|---|
| `damage_mod: quarter \| half` on a spell | Adds Quarter Mod (attr ÷ 4) or Half Mod (attr ÷ 2) of the casting attribute to rolled damage. Absent = Quarter Mod. | Done: `Encounter::Cast.default_spell_damage` reads it. |
| Elemental Ladder (`abilities_design.md`) | Tiers 0–5 fix shape, range, `damage_mod` and what happens after the cast (tier 3 lingers with no roll; tier 4 re-rolls each turn, save only on the first; tier 5 re-attacks every enemy each round). | The cast is resolved by its own Tier (shape, save, burst). Tier 3's lingering damage is dealt at the start of a turn (`encounter_design.md` → *Lingering Areas*); the Tier 4 re-roll and the Tier 5 re-attack are still the DM's. |
| Weapon damage in Quarter/Half Mod | Weapons are described as Quarter Mod / Half Mod ± flat; `equipment_config.yaml` still stores `str / 4`, `str / 2`. | Docs only. |
| **Providence** bonus type | Minor nudges one die; major nudges every die. Used by Bless, Hex options and others. | Not read by the engine. |
| **Light Attack / Heavy Attack** | Dice count at the skill's minimum (never below 4) / maximum. | Named on the web builders' dice (attacks, attack-roll spells, blocks); not on the phone. |
| **Ace / Critical** | Rename done in docs and `public/js`; `Critical` = 3+ Aces and DoS 4+. | Check any remaining "Windfall" or "Critical Success" in code and specs. |
| Conditions **hampered, held, frozen, pinned, burning** | Defined in `conditions_effect_names.yaml`. Held and Pinned are escaped with an Athletics check as a Main Action; breaking free from Pinned leaves Held, from Frozen leaves Hampered. | Burning deals its damage each turn. Held, frozen and pinned cannot Move and are escaped with **Break Free** (one Success); frozen and pinned leave nothing else to do and no Reactions (`encounter_design.md` → *Break Free*). Hampered's half speed is on the sheet only: nothing measures a Move's distance. |
| `domains:` on each spell | Domain spell lists moved out of `deities.yaml`; code reads them from `spells.yaml`. | Done. |
| Random casting times (`3d10 minutes`, `1d10 turns`) | Rolled as part of casting; the caster takes no actions and no Reactions while casting. | Done: rolled as the cast is begun; its check, targets and effects come when the caster finishes it, once the time is up (`encounter_design.md` → *Long Cast*). Limits in [open_items.md](open_items.md). |
| Roll Tables named by a Spell (`roll_table: [Town Spirits, Spirit Interests]`); range keys, `roll` chains and name-only rows in `roll_tables.yaml` | Hearsay draws one spirit per Success; each is rolled on the spirit tables. | Done: rolled once per Success as the cast is committed, `roll` chains followed, and kept for the DM until cleared ([encounter_design.md](../common/encounter/encounter_design.md) → *Roll Tables of a Spell*). The Human, Wild and Druid Agenda tables they send to are not written ([open_items.md](open_items.md)): a draw names them as *(no table yet)*. |
| Per-Variant `range` and `duration` lists; `description_end` | One range or duration per Tier (Glamour, Locate, Surface Thoughts); text shared after every Variant's own (Omen, Hearsay). | Done: read by the resolver. |
| `fumble` Save outcomes | A worse Condition on a fumbled Save (Daze, Entangle). | Done: a Save failed by the Default Fumble Threshold lays it in place of `fail` (`encounter_design.md` → *A fumbled Save*). |
| Casting skills `appraisal`, `perception` | Added to `abilities_config.yaml`. | Done in config; sheet and UI need to list them. |
| Tiered `area` | A cast uses the tier's own area when placing a zone on the map. | Fixed. |

## 2. Migrations on restart

Known spells are renamed by `lib/data_migrations.rb`: Sift and Detect Traps → Search; Create Pit → Pit; Web → Great Web; Sacred Flame → Sacred Dart; Cold Dart → Frost Dart; Electricity Dart → Shock Dart; Mockery spells to the new tier names. Any thread that adds a rename must extend that file and its spec.

## 3. Engine and UI work not yet done

1. **Save resolution for area spells** — done (decision 1 below; `encounter_design.md` → *A burst*, *A cast uses its own Tier's Variant*).
2. **Read `damage_mod`** in default spell damage; keep the Tier 0 = 0.5 rule. — done.
3. **After-cast behavior** for the Elemental Ladder: the Tier 3 linger is done (`encounter_design.md` → *Lingering Areas*). Not done: the Tier 4 re-roll without concentration and the Tier 5 re-attack of every enemy ([open_items.md](open_items.md): only spells up to Tier 3 are coded).
4. **Providence** nudges in the roll builder. (**Light/Heavy** are named on the dice — done.)
5. **Condition mechanics** for hampered, held, frozen, pinned (and the break-free actions). — done, with burning, distracted and stunned (`encounter_design.md` → *Conditions on a turn*, *Break Free*); hampered's half speed is not enforced on a Move.
6. **Player-applied free actions** — Portent uses, Bless nudges, Grace-type banked effects ([open_items.md](open_items.md)). Spiritual Shield free blocks and Spiritual Weapon free attacks are done ([action_flow.md](action_flow.md)).
7. **Random casting time** — done: rolled as the cast is begun, the caster is held for it, and the Spell is resolved when the caster finishes it (`encounter_design.md` → *Long Cast*).
8. **Spell damage to armor** — spells damage armor for a quarter or half of the damage dealt (never reduce armor's damage reduction).
9. **Orb** items (store, thrown attack) and **Oil** one-minute application.
10. **Search** is a Bonus Action; skims writing, remote traps and looting at higher tiers (uses `perception`).
11. **Creatures** needed by approved spells: Large Recluse Spider, Advanced and Dire templates (Web), Ghoul and Remnant (Harvest).
12. **Lull, Daze, Glamour, Grasp, Surface Thoughts, Locate, Omen** load and cast. Surface Thoughts' cone is aimed by the app, one Save per creature per cast. Glamour and Grasp are cast as Reactions, on anyone's turn. Lull lays `lulled`: no attack and no aggressive Spell, until its side is attacked. What is left to the DM (what a Reaction answers, a critical Save against Surface Thoughts) is in [open_items.md](open_items.md).

## 4. Open decisions (the author has not answered; do not implement around them)

1. **Saves against area spells — SETTLED 2026-12-02** (author's ruling on `claude/wizardly-allen-y2tj56`; now in the Elemental Ladder in `abilities_design.md`): Tiers 0–1 use a Combat Save; Burst's target makes a Combat Save but takes at least half damage, and everyone within 5 feet (diagonals included) makes a Dexterity save for half; Tiers 3–5 Dexterity save to halve and avoid conditions. Original proposal, kept for the record: Dart and Bolt use an opposed save; Burst — the targeted creature makes an opposed save but takes at least half damage, creatures in the surrounding squares save to halve; tiers 3–5 — every creature saves to halve and avoid the spell's conditions. To be written into the Elemental Ladder if approved.
2. **Sacred Bolt (Sacred Flame tier 1) effect:** A) outlined in light, can't hide or be invisible until its next turn; B) dazzled until the end of its next turn; C) an adjacent ally heals minor damage equal to your net successes; D) an undead or demon hit can't take reactions until its next turn.
3. **Visibility ladder** for Blizzard: Lightly Obscured (−2 Circumstance to sight-based Perception and to attacks against creatures inside), Heavily Obscured (not visible beyond 5 feet; −4 Circumstance on attacks), Opaque. Names and numbers?
4. **Frozen ladder:** Hampered = partly iced; Frozen = encased, escape with Athletics as a Main Action → Hampered. Deep Freeze: fail = Hampered, fumble = Frozen. Keep, or a separate word for the partly iced step?
5. **Riders for the attribute spells:** Grace (+10/+20 ft speed, ignore difficult terrain, or move through enemy spaces), Vigor (temporary hit points, or bleeding doesn't worsen), Wit (recall a fact a scholar of the Tier would know, or +1 die on Knowledge), Insight (can't be surprised, sense lies), Presence (allies in Close range gain +1/+2 Morale to saves vs fear and charm).
6. **Silent Portal** tiers 1–5: whole-building doors, lock as well as close silently, door looks like a wall to chosen creatures, one-way passage, a portal only you can open (permanent at tier 5). Stays Tier 0 until chosen.
7. **Mage Hand:** the allen branch drafted a different series (see [spell_rework_other_threads.md](spell_rework_other_threads.md)); pick one. No strength value exists on any branch or in the rules repo. Draft: Strength 2/6/10/16/24/32, range Close/Medium/Medium/Long/Long/Long, free control from tier 2. Arcane trickster: should it get Sleight of Hand and thieves' tools at range plus higher Strength instead of the invisible hand?
8. **Casting-skill limit:** drop the Casting Skills list so any skill can cast? (More single-spell skills are coming.)
9. **Search tier 3:** an 80 ft × 80 ft room (assumed) or 80 square feet?
10. **Lightning** departs from the ladder at tiers 3–4 (storm cloud rolls each turn; save to halve and avoid deafened). Keep?
11. **Harvest** uses concentration from tier 1. OK?

Also open: Illusion of Calm needs expansion beyond tier 1; Spirit Agenda tables and spirit tiers are undefined; Durability Damage, Mirrored armor property and `casting_feat` are undefined ([open_items.md](open_items.md)).

## 5. Not approved — do not load into the catalog

The drafts in [spell_review/spells_not_approved.yaml](spell_review/spells_not_approved.yaml). Their `status: draft` marks them. [spell_review/spells_review_notes.md](spell_review/spells_review_notes.md) is the author's review sheet (v7) and includes the full conditions list.

## 6. Other threads and older material

- **Allen branch rulings** (Clerics, Arcane Study, Combat Save, text style) and the duplicated drafts: [spell_rework_other_threads.md](spell_rework_other_threads.md).
- **The author's earlier project record** (outdated, kept in full): [spell_review/old_thread_project_summary.md](spell_review/old_thread_project_summary.md).
- **Principles in that record that may still stand — author to confirm** (they are not yet in `docs/common/`): do not worldbuild; every spell is unique and solves a problem; rank never scales a cost; no Tier 0 spell is a Bonus Action; Tier 0 spells grant no nudges (conflicts with the draft Bless, whose Tier 0 grants a +1 minor Providence bonus); a Tier 0 spell that converts spent dice into another roll's dice does so 1 in 3; a damage rider lasts 1 round while a condition-only spell lasts rank turns; Restricted magic is atrocity and `restricted` is its only listed skill; permanent damage has no threshold or scale yet; invocation and evocation access come from the god and class; organise spells by school, never by function.
- **Undefined things the old record flags:** fear/despair/confusion condition tracks, what makes a soul stay, Soulcatch's circle and stone, spirit tiers/memory/disposition scale, Draw the Watcher and other spirit spells above Tier 1, and the Noble, Guard Captain and Ruler NPC spells.
