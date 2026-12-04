# Open Items

Work that other threads own, or that a spell relies on before it is defined.

The spell rework keeps its own tracker: [spell_rework_context.md](spell_rework_context.md) (rulings and status) and [spell_rework_handoff.md](spell_rework_handoff.md) (what to implement, and the open decisions), [spell_rework_other_threads.md](spell_rework_other_threads.md) (rulings and duplicated drafts from the allen branch).

## Data

- **Migrate `PRODUCTION`'s campaign data** for the spell rework when these rules are pushed there: [production_data_todo.md](production_data_todo.md) lists every change. Not done; no `data/` directory has been changed.

## Rules to define elsewhere

- **Durability Damage** — what it does to an Item (Equipment stores the counter; nothing reads it). Rending Chord deals it.
- **Spirit Agenda tables** — Human, Wild and Druid Agenda tables are empty, and the spirit tables are not yet in this repo. Spirits are DM-run NPCs; the tables only help the DM generate one quickly.
- **Mirrored** armor property — not yet defined.
- **`casting_feat`** — referenced by the Cleric class, not defined. Becomes a Feat Grant under [feats_design.md](../common/feats/feats_design.md).
- **`mage_hand_legerdemain`** — modifies Mage Hand; Mage Hand still needs converting to a Tier 0–5 series.

## Feats

Mechanism: [feats_design.md](../common/feats/feats_design.md). No Feat is catalogued yet; the draft's Feats are tested first, and Skills other than the Magical Skills and Base Attack Bonus get no Feats until then.

- **Feat catalog** (`feats.yaml`) — the draft's General, Attack, Defense, Magical Skill and Metamagic Feats, plus each Race's Feat list. Race lists exist only for Human, Dwarf and Elf. Gnome and Halfling grant a Feat but have no list; Satyr grants none.
- **Feat Grants** — replace the `bonus_feat`, `bonus_racial_feat_*`, `performance_feat`, `combat_feat` placeholders in `modifier_abilities.yaml`; define `casting_feat` and the Bard's Performance list (Familiar, Social Spell, Spell Focus Enchantment or Illusion).
- **"Still being considered" Feats** (draft, not in effect) — Elven Magic, Fleet of Foot, Greater Nightvision, Rock Runner, Free Spirit, Quarter Blood, Tribal Tattoos, Natural Skill, Cooperative Nature, Sense Allies, Martial Training. Several duplicate race Feats (Elven Magic vs. Fey Magic and arcane training; Greater Nightvision vs. superior low light). Trapfinding, Cleave, See Injury, Improved Healing and Saturation Resistance duplicate class Feats or General Feats; Saturation Resistance has two versions with different numbers.
- **Terms to translate** — the draft says "magical saturation", "spell level", spell colours and "competency/competence"; the docs use magic toxicity, Tier, and the Competency Bonus Type.
- **Attribute Prerequisite after a drop** — whether a Feat is lost if its Attribute falls below the minimum.
- **Metamagic** — whether the concentration rule belongs to Abilities instead.
- **Taking the same Feat twice from different Slots** — only Repeatable Feats allowed; not stated in the draft.
- **Suggested Feats once the first ones are tested** — a Feat per Magical Skill for rituals; a Feat that adds a Skill's next rank-threshold ability early.

## Engine

- **`damage_mod`** (`quarter` / `half`) on spells and the Quarter/Half Mod weapon damage are documented but not read by the engine yet; default spell damage still uses attribute ÷ 4.
- **Providence** bonuses, **Light Attack / Heavy Attack**, and the conditions hampered, held, frozen, pinned and burning have no engine behavior yet.
- **"At least half damage"** for a Burst's targeted creature (Combat Save rule, Elemental Ladder) is not enforced; the DM applies it.
- **Casting Skills list** — whether to remove the limit on which skills cast spells (handoff decision 8).

- **Player-applied free actions.** Players must be able to apply these from their tablet as a free action, in reaction to the right event, rather than the DM applying them: Spiritual Shield free blocks, Spiritual Weapon free attacks, Portent uses, Bless nudges, and similar banked or triggered effects.
- **Random casting times** (`3d10 minutes`, `1d10 turns`) — the DM rolls them; the engine treats them as their maximum when it needs a fixed length (e.g. to decide the spell is not castable in combat).

## Items

- **Orb** item form (thrown, +1 physical damage on a hit, thrown-weapon rules): the catalog and generated items exist; the store does not sell Orbs yet and the attack flow does not throw them yet.
- **Oil** takes 1 minute to apply: written into the item form; the engine does not enforce the time yet.

## Spells awaiting the author

- **Mage Hand** needs strength values and the arcane trickster interaction; **Silent Portal** (Tier 0 only) and **Illusion of Calm** (tiers 0–1) need expanding; drafts are in [spell_review/spells_not_approved.yaml](spell_review/spells_not_approved.yaml).
- Spells still to convert to Tier 0–5 are listed in [spell_rework_context.md](spell_rework_context.md).

## Creatures

- **Large Recluse Spider** and the **Advanced** and **Dire** creature templates (Web: Spider Den, Regenerating Web, Cocoon) are not defined yet.
- **Ghoul** and **Remnant** creatures (Harvest) are not defined yet.
