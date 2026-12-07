# Open Items

Work that other threads own, or that a spell relies on before it is defined.

The spell rework keeps its own tracker: [spell_rework_context.md](spell_rework_context.md) (rulings and status) and [spell_rework_handoff.md](spell_rework_handoff.md) (what to implement, and the open decisions), [spell_rework_other_threads.md](spell_rework_other_threads.md) (rulings and duplicated drafts from the allen branch).

## Data

- **Migrate `PRODUCTION`'s campaign data** for the spell rework when these rules are pushed there: [production_data_todo.md](production_data_todo.md) lists every change. Not done; no `data/` directory has been changed.

## Rules to define elsewhere

- **Durability Damage** — what it does to an Item (Equipment stores the counter; nothing reads it). Rending Chord deals it.
- **Spirit Agenda tables** — Human, Wild and Druid Agenda tables are empty, and the spirit tables are not yet in this repo. Spirits are DM-run NPCs; the tables only help the DM generate one quickly.
- **Mirrored** armor property — not yet defined.
- **`mage_hand_legerdemain`** — modifies Mage Hand; Mage Hand still needs converting to a Tier 0–5 series.

## Feats

Mechanism: [feats_design.md](../common/feats/feats_design.md). The first Feats are catalogued; the rest wait for testing, and Skills other than the Magical Skills and Base Attack Bonus get no Feats until then.

- **Gnome and Halfling Feats** — both Races grant a Feat but their lists are empty ([feat_lists.yaml](../common/feats/feat_lists.yaml)). Added after the first Feats are tested.
- **Tier assumption** — "1st level" spells read as Tier 1 and cantrips as Tier 0 in the racial Feats.
- **Remove unused race-choice code** — Elven Study is now a Feat, so no Race offers a pick. To do in code: remove `race_choices` (`lib/creatures/record.rb`, `accessor.rb`), `spell_choice` (`lib/creatures/races.rb`), and the `race_choices` row in `creatures_design.md`. The only spec of that mechanism was removed with the Elven Study grant.
- **Feats on a Creature** — Creatures has no field yet for chosen Feats, their Choices or Slots.
- **Trapped spirit** — Creatures or Conditions has no state for a held spirit (its type, rolled in secret by the DM, and whether it has escaped). The 1d10-day capture and the summoned creature's "prefers the summoner" targeting (Encounter) are not modelled, and Bridled Spirit's opposed Charisma check uses the spirit's Charisma, which has no stat block yet.
- **"Still being considered" Feats** (draft, not in effect) — Elven Magic, Fleet of Foot, Greater Nightvision, Rock Runner, Free Spirit, Quarter Blood, Tribal Tattoos, Natural Skill, Cooperative Nature, Sense Allies, Martial Training. Fleet of Foot, Rock Runner and Quarter Blood are catalogued from the Race lists. Several duplicate race Feats (Elven Magic vs. Fey Magic and arcane training; Greater Nightvision vs. superior low light). Trapfinding, Cleave, See Injury, Improved Healing and Saturation Resistance duplicate class Feats or General Feats; Saturation Resistance has two versions with different numbers.
- **Terms to translate** — the draft says "magical saturation", "spell level", spell colours and "competency/competence"; the docs use magic toxicity, Tier, and the Competency Bonus Type.
- **Concentration Check wording** — Abilities now defines the Concentration Check ([abilities_design.md](../common/abilities/abilities_design.md)); Encounter still calls the damage one a Concentration Save and could cross-refer.
- **Practiced Caster** — the draft says "a skill check"; assumed to mean the checks made with the Magical Skill that offers it, as other Magical Skill Feats do.
- **Full Round Action** is defined (two Main Actions) but no spell has a one-round casting time yet.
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
