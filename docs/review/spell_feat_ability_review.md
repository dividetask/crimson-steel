# Spell, Feat and Ability review (2026-12-17)

A read of the spell, feat and ability changes that came in with
`claude/nice-tesla-ln9n7a`. Each catalog entry was checked by script (every
entry) unless marked *read*, which means sampled by reading.

**Fixed** means fixed in the commit that added this file. Everything else is
left for the author: it needs a rule decided or text written. Paths are from
the repo root; `spells.yaml` is `docs/common/abilities/spells.yaml`.

Not checked: `lib/creature_modifiers.rb` and `lib/abilities/resolver.rb` line
by line; spell balance, beyond a spell that is plainly dominated or duplicated.

## Fixed

| What | Where |
|---|---|
| Harm's save negated the damage: `success: half` is not a directive, only `halved` is, and the text says a save halves it. | `spells.yaml` → Harm |
| True Disguise and Perfect Disguise (Tiers 4, 5) are `school: transmutation` but kept the series' `subschool: illusion`, which belongs to resonance. The catalog validates a series' base entry only. | `spells.yaml` → Disguise; `spec/abilities/spell_variants_spec.rb` now checks every version |
| A Bard could not take Spell Focus (illusion), though `Bard Performance Feats` offers it: the school choice listed schools only, so the entry was silently dropped. | `lib/feats.rb` → `choice_question` |

## Spells

### Errors

1. **Text promises a save, but there is no `save:`, so the spell just works.**
   Fear (all six Tiers), Beguiling Gift (all six), Clatter Tiers 2 to 5 (*make
   a save or follow them*). Each needs its attribute and what a failed save
   applies.
2. **Create Pit has no description.** Create Spiked Pit reads *Identical to
   Create Pit*.
3. **Murderous Command** inherits from Command with no `tier`, so it is one
   Tier 0 spell with Command's Tier 0 numbers, and has no `domains` though it
   sits under the Death domain. Older than this change set.
4. **Restoration applies nothing**: no effects at any Tier. A Potion or Oil of
   Restoration heals nothing and still lands 5 to 50 magic toxicity. Tier 5
   promises *1 major ability damage* with no key for it.

### Inconsistencies

5. **Save outcomes that are not defined.** `fail: guidance_effect` (Trivial
   Charm) is not an Effect Name, so its −2 penalty never applies. `fail: full`
   (Harm, Sacred Flame, Fire) is not a documented outcome either; it works
   because the cast ignores it.
6. **Tier words naming the wrong Tier** (`docs/common/abilities/tier_words.yaml`;
   `abilities_design.md`: *The tier word tells you the Tier*).
   - Heal: *Simple Wounds* at Tier 2, *Moderate Wounds* at Tier 3, *Extreme
     Wounds* at Tier 5.
   - Recharge (`Faint, Minor, Basic, Moderate, Improved, Greater`): one Tier
     low from Tier 1 up.
   - Resistance *Simple* at Tier 2; Scry *Basic* at Tier 2; Prayer *Humble* at
     Tier 1.
   - *Greater* at Tier 2 in Light, Darkness and Trailsense.
   - Disguise has *Mass Disguise* at Tier 3 and *True Disguise* at Tier 4.
   - Light, Darkness, Magic Vestments, Confusion and Prayer use words that are
     not in the list.
   - `docs/review/spells_conventions.md` lists different Tier 0 and Tier 1
     words (Meagre, Rough, Crude, Passable, Coarse; Minor as Tier 1).
7. **`docs/review/spells_conventions.md` is not followed** (*read*).
   - A weapon-property spell is Resonance there; Magic Weapon is
     `school: transmutation`.
   - Tier 0 durations are *rank rounds, not a flat count* there; nine Tier 0
     versions say `1 turn` (Command, Lull, Daze, Hideous Laughter, Slick,
     Beguiling Gift, Confusion, Spark Shower, Detect Traps).
   - It names the schools *Shapecraft* and *Humours*, which do not exist.
8. **Missing fields.** No duration: Rending Chord, Restoration, Cleanse Tiers 1
   to 5. No range: Hearsay. Harm has no `minimum_saturation`; Heal has
   `tier*2`.
9. **Slick and Grease are the same spell twice** (*read*): identical text at
   Tier 0 and Tier 1. Both say *−2 situational penalty / +2 situational bonus*;
   *situational* is not a Bonus Type (Circumstance is).
10. **`anchor: target` with `target: null`** in 11 versions: Sacred Flame (2),
    Fire (3), Confusion (2), Distract (1), Dazzle (3). The code places them by
    the caster, so they work, but `abilities_design.md` says otherwise;
    `anchor: point` is what they do.
11. **Text against its own fields** (*read*).
    - Hushed Steps (Muffle Tier 1) says *touched creature* at range Close.
    - Entangle says *athletics checks* against a Strength save; Web says
      *grappled* against `held`.
    - Trailsense says *rank* where Tier is meant.
    - Illusion's `force_strength` gives Tier 2 a Strength of 12; its text says
      Tier 2 has no physical force.
    - Languages Tier 0 and 1 (*After 1d10 minutes*) and Illusion of Calm Tier 1
      (*as a reaction*) have no `activation_time`.
12. **Skill and domain gaps.**
    - Divine Favor has `domains: [War]` and no `skills`, so it defaults to
      arcana and any Wizard can learn it.
    - Call of Kali Ma has neither skills nor a domain.
    - No class can reach Death Knell (`restricted_magic` only) or Repair
      (`craft_` only).
13. **Untyped bonuses and unused text** (*read*).
    - Untyped: Trivial Cleanse *+1 bonus*, Message *+1 minor Luck bonus*,
      Improved Initiative *+1 minor Providence bonus*.
    - A series' base `description` is never shown, and is a stale copy of one
      Tier in Beguiling Gift, Fear, Surgery, Light and Darkness. Charm's base
      text holds the only mention of its hostile penalty.
14. **Fields the schema table in `abilities_design.md` does not list:**
    `domains`, `effect_range`, `reaction_trigger`, `resolution`, `defends`,
    `shield_bonus`, `free_blocks`, `hostile_penalty`, an area's `texture`.

### Questions

15. Prayer copies any Healing-skill spell *with Prayer's range and casting
    time*, so Surgery (360 minutes) can be cast in 5. Intended?
16. Protection from Poison (Tier 2, +1 Guidance against poison) is weaker than
    Trivial Resistance (Tier 0, +1 Guidance to all saves) and does not stack
    with it. Keep it?
17. Summon Mount is the only `calling` spell and has a fixed casting time, so
    Spirit Trapper and Bridled Spirit change nothing today. Acceptable for now?

### Clean

Tier lists, schools, skills, item forms, damage types, save attributes and area
shapes; no duplicate names across the 353 versions; every series has an icon
and every icon file exists; all 15 spell loadouts and every roll-table
reference resolve; Tier 0 = 0.5 is honoured in formulas; no *will save*,
*reflex save* or *mana saturation* in docs, YAML, `data/` or `lib/`.

## Feats

### Inconsistencies

18. **Dodge is described two ways** (*read*). The Feat's text
    (`feats.yaml`), `feat_review.md` and `spec/feats/feat_effects_spec.rb` say
    Dodge gives proficiency. `feats_design.md`, `docs/project/feats.md` (*roll
    with martial ranks*) and `feats_tests.md` (*Holding Dodge: `martial`*)
    describe the rule it replaced. Dodge has no effect until the −2 penalty is
    built (`open_items.md`).
19. **The docs say no Ritual Magic Feat exists; two do.** Spend Thrift and
    Memorized Rituals are in the catalog and Stumpy's `healing_feat` offers
    both. Stale: `feats_tests.md` (twice), `docs/project/feats.md`.
20. **Other stale lines** (*read*).
    - `feats_tests.md` names `nature_feat`; it is `druidic_feat`.
    - `docs/project/feats.md` says Envoy's spell is not in the catalog; it
      grants Emergency Languages, which is.
    - A comment in `feats.yaml` says more than one metamagic *requires a
      Concentration Check*, against the design docs.
    - `feat_review.md` leaves Ritual Magic Feats out of the Cleric's Casting
      Feat.
21. **Spear and Spears collide.** `Feats.normal` strips a trailing *s*, so
    Weapon Training in the single weapon Spear grants the whole Spears group
    (`lib/equipment_training.rb`).
22. **Duplicates and name clashes.**
    - Magical Training and Arcane Training offer the same 50 spells.
    - *universal* is offered as a Spell Focus school; only Recharge is
      universal.
    - The Fighter abilities `weapon_training` and `armor_training`
      (`modifier_abilities.yaml`) share names with the new Feats.
    - The modifier `fleet_of_foot` (+5 speed, used by nothing) clashes with
      the Feat Fleet of Foot (sets 35).

### Questions

23. Gnome and Halfling have a Feat Slot with an empty list. Hide the Slot until
    the lists exist?
24. Dwarven Magic offers all 72 Tier 1 spells, because the *earth descriptor*
    does not exist. Use a `names` list meanwhile?
25. `Light Blades` contains Long sword
    (`docs/common/equipment/equipment_config.yaml`). Intended?

### Clean

All 73 Feats have a description and only known fields; every prerequisite,
`grants`, effect target, list entry, grant and weapon group resolves; every
Feat is on a list and every grant is used by a race or class.

## Abilities and Talents

No errors: every class and race ability key, every deity and domain Channel
Divinity and every deity domain resolves. The class spell-point formulas match
the Talent text for Wizard, Sorcerer, Bard, Arcane Trickster, Bloodrager and
Cleric.

### Inconsistencies

26. **Effect Names that are not defined:** `sneak_attack` (Precise Poisoner),
    `poison` (Poison Bite), `ghoul_fever` (Ghoul Fever) are not in
    `docs/common/conditions/conditions_effect_names.yaml`.
27. **Spell names that no longer exist, still in code and docs.**
    - `lib/routes/encounter_attack_ui.rb`: `roll_name: 'Shield of Faith'`.
    - `lib/encounter/state.rb` falls back to `'Shield of Faith'`.
    - `lib/status/sample_creatures.rb` names the rituals *Comprehend
      Languages* and *Detect Magic*; neither is a version's name now.
    - `abilities_design.md` cites Create Illusion, and twice cites
      `conditions/effect_names.yaml` (the file is
      `conditions_effect_names.yaml`).
28. **One key in two catalogs:** `darkvision` and `surface_thoughts` are
    modifier abilities and also spell series, with different rules.
29. **Never granted:** the Talents Halfling Luck and *Spell-Like Ability
    (Enchantment/Illusion)*; the modifiers `fey_resistance`, `far_sight`,
    `ghoul_stench`, `armor_proficiency_light`.
30. **Talent wording** (*read*, `docs/common/abilities/talents.yaml`).
    - *circumstantial*, and bonus types in lower case, in Rage, Primal
      Tenacity and Sneak Attack.
    - Danger Sense gives a *+4 luck bonus to damage resilience*, though Luck
      never shifts a number.
    - Lycanthropic Resistance repeats a phrase and says *damage resistance*.
    - Turn Undead says *within 30 feet* against `range: Close`.
    - Kesser's Gambit points to `creatures_design.md` for a table that lives
      in `roll_tables.yaml`.
31. **`docs/project/pending_approval.md`'s "Live" snapshots are wrong**
    (*read*): it says live classes have `aligned: []` saves (each has aligned
    saves), and its *Live druid* block shows `filter: nature` (live is
    `filter: druidic`).
32. **`docs/project/spell_review/` is out of date.**
    - `spells_review_notes.md` cites `spells_approved.yaml`, which is not in
      the repo.
    - `spells_not_approved.yaml` lists 25 series that are now live.
    - `open_items.md` still says Mage Hand needs strength values.
    - `docs/project/spell_priority_next_session.md` still calls Mockery Tier 0
      *Vicious Mockery*; it is *Petty Mockery*.

## Campaign data

Checked with the app's own `Feats` and `SpellPoints` code (156 creatures).

- **Olga's Prodigy (Strength, Dexterity) is legal and recorded correctly.**
  Human Bonus Feats allows any Generic Feat; Prodigy has no prerequisites and
  takes exactly two attributes; the +1s are in her scores. Open Slots:
  `combat_feat`, `martial_feat`.
- **Stumpy's Armor Training is legal and recorded correctly.** It is on
  Dwarven Feats with no prerequisites and adds Heavy to the Cleric's Light,
  Medium and Shield; his plate mail carries no penalty. Open Slots:
  `casting_feat`, `invocation_feat`, `healing_feat`.
- **Lysander and Cottonballs:** every spell pick is allowed and exactly on
  budget (13 of 13, 12 of 12). Cottonballs holds no Feats, with four open
  Slots.

33. **Caelian di Soliastres** (`data/creatures_data_npcs.yaml`) picks Faint
    Hearsay and Modest Hearsay as a Wizard. Hearsay is Perform-only, so
    `SpellPoints.check` reports them not allowed.
34. **Items in `data/equipment_data.yaml` naming spells that are not in the
    catalog:** Potion of Ablative Barrier, Potion of Jump, Potion of Delay
    Poison, Oil of Arcane Mark, Potion of Invigorate, Oil of Goodberry. Also
    Oil of Light, though Light allows only orbs.
