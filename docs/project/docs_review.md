# Docs Review, 2026-12-19

What a read of every document found when the docs were brought from `claude/temp-main` to `main`. Nothing here is decided; each line is for the author to rule on, fix or drop. Line numbers are as of that date. "The code" is `claude/temp-main` (`ce97cca3`), which `main` does not have yet. The docs were last brought up to `claude/temp-main` on 2026-12-26 (`443035e0`).

What the same pass fixed is not listed: typos, dead paths, old names (a die's *Critical* is an *Ace*; *phone* is *tablet*), literals that have a config key, and the "(author, date)" stamps, which the thread logs make unnecessary.

The tablet's own gaps are in each [docs/tablet_design/](../tablet_design/README.md) file's *App changes needed*.

## Work that is on no branch `main` will get

| Commit | Branch | What | Its docs |
|---|---|---|---|
| `cd2f8bba` | `claude/hopeful-gauss-q09eqb` | **Security:** the inventory routes refuse a device that does not play the Character (`spec/inventory_ownership_spec.rb`). | Ported to `claude/temp-main`. |
| `368994ee` | `claude/nice-tesla-ln9n7a` | Rulings after review, and input cleaning (`lib/input_cleaning.rb`). | Brought over ([input_cleaning.md](input_cleaning.md)) and ported. |
| `e78e9809` | `claude/practical-hypatia-9ewapj` | Nine Spells added to the Healing domain's list in `deities.yaml`. | Not applied as written: a domain opens whole Spell series to pick and grants none, and `deities.yaml` has no Spell lists. To do with `spells.yaml`: [open_items.md](open_items.md) → *Spells awaiting the author*. |
| — | `claude/friendly-mendel-yarzhf` | The scenario test harness (`test/scenarios/`, `lib/test_dice.rb`). | Brought over ([scenarios/](scenarios/README.md)) and ported; `simple_combat` waits on a rewrite. |

## YAML and JSON: what `main` can take now

Tested on `main`'s code with `bundle exec rspec` (1235 examples; 3 fail on `main` as it is) and a request to every page: each changed file alone, then the safe ones together.

**Brought over, 37 files.** With all of them in place `main` gives the same 3 failures and every page answers as before.

- The 16 new files: `spell_icons.yaml`, `tier_words.yaml`, `combat_maneuvers_config.yaml`, the four `creatures_data_bestiary_tier_*.example.yaml` (since merged into one), `race_descriptions.yaml`, `spell_loadouts.yaml`, `template_categories.yaml`, `feat_lists.yaml`, `feats.yaml`, `feats_config.yaml`, `hotspot.example.json`, and the two draft files in `spell_review/`.
- 21 changed files: `stateful_abilities.yaml`; `atlas_config.yaml`, `atlas_data.example.json`; `conditions_afflictions.yaml`, `conditions_config.yaml`; `character_creation.yaml`, `class_descriptions.yaml`, `creatures_config.yaml`, `creatures_race.yaml`, and the `combat_example`, four `general_*_tier`, `humanoids` and `pcs` example files; `dice_resolution_config.yaml`; `equipment_data.example.yaml`, `item_icons.yaml`, `loot_tables.yaml`; `timekeeping_config.yaml`.

**Held back, 16 files.** Each breaks `main` until its code and specs come with it.

| File | New failures alone | What breaks |
|---|---|---|
| `abilities_config.yaml`, `modifier_abilities.yaml`, `spells.yaml`, `talents.yaml`, `roll_tables.yaml` | 124 each | They are one set: the Casting Skill `druidic`, the Bonus Type `Training` and the Item Form `orb` are each named in one file and defined in another, so any one alone stops the Abilities catalog loading, and every page that reads a Spell fails. Together, `main`'s validator still refuses two things: **Hearsay**'s `activation_time: "3d10 minutes"` and its list of roll tables, and the shape of the new spirit tables in `roll_tables.yaml`. |
| `creatures_advancement.yaml` | 67 | Example creatures name Classes the new file no longer has; 44 are crashes. |
| `creatures_data_enemies.example.yaml`, `creatures_data_npcs.example.yaml` | 49 each | They name Classes `main`'s `creatures_advancement.yaml` does not have (*unknown class*). They go with it. |
| `creatures_data_rise_of_the_slavelords.example.yaml` | 2 | Slaver spawns: trained Skills and the number of domains. |
| `deities.yaml` | 3 | `main`'s code reads a Spell list on each domain; the new file has none. |
| `skills.yaml` | 3 | One crash: `main` needs `attribute_override` for a Skill the new file adds (`history`). |
| `proficiencies_config.yaml` | 2 | Substituted Prowess (Versatile Performance) values. |
| `conditions_effect_names.yaml` | 3 | A spec expects the old `dazzled` targets and the Condition `blurred`. |
| `encounter_config.yaml`, `encounter_data.example.json` | 5, 1 | Combat Pool sizes (the new multiplier and step); the example encounter's roster. |
| `equipment_config.yaml` | 5 | Two crashes in weapon details (Damage Riders are gone). |

With all 53 files but Hearsay and the new roll tables in place, `main` has 80 new failures: 12 crashes, and 68 specs that expect the old catalog (Shield of Faith, a Monk, the old Combat Pool). So the 16 are rules data that `main`'s `lib/` and `spec/` have to follow, not files that can go ahead of them.

**Pulled again on 2026-12-22** (`claude/temp-main` at `4dff6d12`). What the two branches still hold differently, on purpose:

- The 16 held-back files stay as `main` has them. The docs now name things only `claude/temp-main`'s copies have: `Draw Weapon Action`, `Sheathe Weapons Action` and the Fire Damage Type's `reduce_bleeding` / `no_weapon_bleed` (`encounter_config.yaml`), and a deity's `weapon_proficiencies` (`deities.yaml`).
- The four `*_explainer.md` files are deleted on `claude/temp-main` and kept here: `main`'s `lib/explainer_docs.rb` reads them. They go with that code.
- `app_layout.md` and `app_sheet.md` are gone on both: [docs/tablet_design/](../tablet_design/README.md) replaces them.
- The notes removed on 2026-12-19 (*Removed*, below) and the four bestiary Tier files (merged into one here) are still on `claude/temp-main`; they were not brought back.
- Steal follows the newer ruling (2026-12-21, given on `claude/temp-main`): no penalty, the item falls, and a Critical lets a free hand catch it. It replaces the −2 penalty ruled here on 2026-12-20.

**Pulled again on 2026-12-26** (`claude/temp-main` at `443035e0`): the approved Player's Manual chapters, the Class, Feat and Skill Use changes that came with them, and the thread logs. The list above still holds. The docs and the YAML brought over now also name things only the held-back files have: the Magician, the Evangelist (once Prophet), `domain_druid` and the new Subschools.

### Files that could be merged

The first and the last are done. Each of the others needs a change in the code that reads it, or in the campaign's `data/`, so it belongs with the code.

| Merge | Into | Lines | Read by |
|---|---|---|---|
| `spell_review/spells_proposed_next_session.yaml` | **Done:** it is Part 4 of `spell_review/spells_not_approved.yaml`. | 59 + 717 | Nothing. |
| `creatures/creatures_data.example.json` | Delete, with the campaign's copy `data/creatures_data.json`: six stub creatures no code reads. | 11 | Nothing. |
| `abilities/tier_words.yaml` | `abilities_config.yaml` → `Tier Words` | 13 | One `{{table:}}` in abilities_design.md. |
| `creatures/template_categories.yaml` | `creatures_config.yaml` → `Template Categories` | 12 | 1 file. |
| `feats/feats_config.yaml` | Keep; or fold `feat_lists.yaml` into it | 18 + 166 | 1 file each. |
| `abilities/stateful_abilities.yaml` | `talents.yaml` | 22 | 2 files. |
| `creatures/class_descriptions.yaml`, `race_descriptions.yaml` | `creatures_advancement.yaml`, `creatures_race.yaml` (a `description` on each entry) | 124, 60 | 1 file each. |
| `abilities/spell_icons.yaml`, `equipment/item_icons.yaml` | One `icons.yaml`, or a field on each Spell and Item | 115, 101 | 3 and 2 files. |
| The four `creatures_data_general_*_tier` and four `creatures_data_bestiary_tier_*` example files | **Done:** `creatures_data_general.example.yaml` and `creatures_data_bestiary.example.yaml`, the records unchanged. The campaign's `data/creatures_data_general_red_tier.yaml` still holds the eight Red Tier templates: the new loader lets the campaign's copy win, with a warning for each. Fold it into `data/creatures_data_general.yaml` when `data/` is brought. | 230, 827 | Loaded by pattern. |

## Changed in this pass to follow the code

Confirmed by the author on 2026-12-20, two with changes:

- **A Creature that cannot act** is skipped, unless it owes an Affliction Save or its Condition allows it an action (Hideous Laughter's Full Turn check). A skipped turn still handles its Conditions: they are handled every turn unless the Creature is dead. It was written as keeping its turn, which is what the code does.
- **An Action is Main, Bonus, Free, Reaction or Full Turn** (two Main Actions). The name is Full Turn Action, as the catalog's `full turn`.
- A weapon without proficiency costs a Competency (Training) penalty.
- The Potency Save Penalty is a Focus entry.
- Dazzled applies to attack checks and Wisdom Skill Checks.
- Nature → Druidic where proficiencies_design.md speaks of casting.
- Throwing an item at a creature runs as an Attack ([app_actions.md](app_actions.md)).

Not answered:

- **Test arithmetic:** check_resolution_tests.md:32 (TN 11, Starting Value −2); creatures_tests.md:68, 303, 377 (a repeated pick is `2 + floor(2 / 2)`).

## Rulings needed

Still open. The rest were ruled on 2026-12-20 (below).

- **Chronicle:** a *Scene* is a type of Entry (ruled); the glossary and *The Scene* still use the word for the Active Entries, and whether an Entry's chapter is fixed or refiled is open. Left for the notes rework.

### Ruled on 2026-12-20

On 2026-12-21:

- **A healing Ritual needs Ritual Casting** for the healing Skill, like any other.
- **The healing Slot's six Feats stand** (Skill Specialization, Methodical, Multidisciplinary, Ritual Casting, Spend Thrift, Memorized Rituals).
- **Intuitive Caster is the common spell Feat** of every Magical Skill: repeatable, a Tier 0 Spell of the Skill each time, or the next Tier's version of a Spell it already gave. The old cap of half the Competency bonus is removed (ruled after first being kept).
- **A line that works out a Target Number signs a Bonus `-` and a Penalty `+`**, by what each does to the Target Number. Everywhere else a Bonus is `+`.
- **The page specs describe the DM's page only.** No spec takes a viewer role; what the tablets are sent (fog, hidden Tokens, redacted Initiative rows) is still said where it applies (ui_conventions.md → *Viewer role*).
- **`docs/website_design/` is to be deleted, with the code that reads it.** `main`'s Compendium loads its four pages (`lib/design_docs.rb`) and a spec expects their text, so deleting the folder alone breaks `main`. It stays until the code piece ([open_items.md](open_items.md) → *Engine*).
- **The nine "For the DM" sections are the DM's alone** (Characters, Equipment, Combat), marked `@implementation` like *Adjudicating Magic*.
- **Chapters are renumbered 1–13**: Feats is 5, The Chronicle 13.
- **Reservoirs and Shield of Faith are removed** from the rules, their tests and the page specs. A Spiritual Shield's block is its caster's Direct Control.
- **Full Turn Action** is the name of the two-Main-Action kind, as the catalog's `full turn`.

Later the same day:

- **Craft against Profession:** a trade that makes goods is a Craft, never a Profession ([skill_uses.md](skill_uses.md)).
- **Knock Back and a Trip** are defended with Athletics. There is no "Trip Bite": `trip_bite` is a free Trip after a bite (`modifier_abilities.yaml`, held back, still says "Strength save").
- **Set-Value Spend is deleted** from the Combat design and tests. The code, its spec and `Set Value Spend Ratio` (`encounter_config.yaml`, held back) remain.
- **Tier 5 need not be coded yet.** The Elemental Ladder's "every enemy in range" against Inferno's lingering circle is left as written.
- **Ritual casting takes the Feat Ritual Casting**, one for each casting Skill and healing, none for Invocation. A Wizard and an Arcane Trickster hold it for Arcana from level 1; a Cleric's Invocation Rituals come from Sacred Rites, an Ability.
- **Prices of Item Forms:** Potion and Oil by the consumable formula, a Scroll half of that, a Wand its Base Price plus the Tier Surcharge, Tier 0 at the Tier 1 surcharge × Tier Zero Value, rounded down (equipment_design.md → *Unit Price formula by Category*; the table is in equipment_tests.md). `Scroll Price Fraction` is not in this branch's `equipment_config.yaml` (held back).
- **The Loot Economy is hidden from players until built** ([loot_economy.md](loot_economy.md) → *Hidden from players*). Its Spells are still named Sunder Enchantment, Condense Essence and Reap Essence, and equipment_glossary.md → *Loot Economy* still lists its terms.

The tablet and combat:

- Turns start themselves; a Creature that owes an Affliction Save acts only once its Saves are handled, and the DM sets a Save's modifiers before it is rolled.
- Healing Word is a Reaction cast after the damage is approved and before it is recorded; the DM approves the cast's modifiers and then the damage again. Declined, the damage is recorded with no second approval.
- The Main Action limit holds for the DM's Creatures too; the DM grants more by hand.
- One Approval Request at a time.
- Player-drawn arrows and owner-moved Tokens stay planned; the Map is pending ([open_items.md](open_items.md)).
- End Combat clears the Initiative order and refills every Combat Pool. The roster stays, for looting.
- The Dice Cap does not limit channeling. A channeled Spell not channeled on a turn ends, the turn it was cast aside.
- The Acid Counter and Shock come after the refill.
- A newcomer rolls Initiative when the Round ends.
- An area Spell is a Saving Throw for each creature: one set of casting dice, counted at a Target Number of its own for each save.
- A Tier 0 creature shows no Inherent entry.
- Hidden stays planned, to be built before the docs go to `main`.
- Combat Maneuvers are part of the Combat chapter: a Main Action of at least the Main Action Minimum, otherwise an attack.
- Dodge rolls Martial ranks, as a defense.

Magic:

- Oversaturated, at the Threshold or over it, stops magical healing, Potions and Oils; other magic lands.
- A save against harmful magic takes none of its toxicity.
- Potions, Oils and healing Spells add toxicity; a Scroll or a Wand adds none of its own.
- Reservoirs and Shield of Faith are removed from the docs (2026-12-21). Magical Performance fills the performer's Luck Points. The code and the held-back data still have them ([open_items.md](open_items.md)).
- An attack Spell with no damage formula deals Quarter Mod + Tier + Competency + net Successes.
- Signature Spell: a Tier 0 Spell is free; the Feat is taken once.
- A Wand imposes no toxicity; its Spell may.
- `docs/review/spells_conventions.md` is rewritten to follow the catalog: schools, a series' names, durations, Bonus Types.

Characters, Feats and Items:

- An Archetype does not re-pick Skills.
- Versatile Performance: each trained Skill the Perform covers is kept or replaced; nothing else is picked again.
- Every Skill earns a Feat Slot at every {{Skill Ranks Per Feat}} ranks.
- A Feat a Class grants is a Skill Feat: the Class adds its list to that Skill's and gives a Slot of that Skill.
- A Skill-bonus Prerequisite counts Competency (Prowess) alone.
- A weapon holds one enchantment, and one secondary enchantment beside it; never a third.
- Equipment owns the Slot rules and the inventories.
- Spawns are numbered.
- The Owner ID is `creature:<id>`.
- The Bloodrager is a Spontaneous Caster; an Attuned Caster knows every Spell of its list.
- *Merged Skill* is deleted.

The website and the Compendium:

- Players see only the APK download on the website; the config table is the DM's.
- The unmarked player sections of the Skills chapter are marked.
- *For the DM — Adjudicating Magic* is no longer shown to players.
- The Check Resolution and Combat Maneuvers glossaries are in the form the site reads. `{{…}}` is still not substituted in any glossary (code).
- Luck: the largest good luck less the largest bad luck on each Roll.

## Documents behind the code

- **creatures_tests.md** uses abilities, levels and counts the shipped YAML no longer has (lines 122, 142–152, 189–205, 371, 407). *Prune Empty Classes* (creatures_design.md:659) is defined nowhere.
- **equipment_tests.md** names a `Keen` Property, `Potion of Cure Light Wounds`, `damage_rider` and a d2 shop roll (32, 263, 371, 397, 489–519); the design names `loot.yaml` overlays that do not exist and never mentions `equipment_data.yaml`.
- **abilities_tests.md:72–96** uses action aliases the config does not have; the schema table in abilities_design.md omits fields the catalogs use (`domains`, `reaction_trigger`, `saturation`, `scale_dice` and others) and documents `threshold` and `reservoir`, which nothing uses.
- **[feats.md](feats.md)** says casting has no components or Concentration (99–102), Envoy's Spell is not in the catalog (105), and no Ritual Magic Feat is written (142); its Computed table omits Methodical and Multidisciplinary.
- **[status_tests.md](status_tests.md)** says three test files; the page shows four.
- **Website stubs with no page:** creatures_enemy_sidebar, creatures_random_encounter_banner, encounter_active_effects, encounter_dm_social (and its tooltip), equipment_add_item. **Exact copies under an old name:** creatures_encounter_roll_result_stub.md, creatures_encounter_template_stub.md. **Describe a panel that was replaced:** conditions_bulk_affliction_stub.md, equipment_store_stub.md, chronicle_scene_staging_stub.md; encounter_initiative_stub.md:70–76, 119–126.
- **[domain_index.md](../domain_index.md)** lists Abilities, Equipment, Encounter and Atlas as planned, lacks Combat Maneuvers and Magical Tier, and describes an `orphan_data/` folder that does not exist.
- **[rulebook_index.md](../rulebook_index.md)** → *Review notes on chapters 1–4* is dated 2026-11-26 and partly resolved; *Rules to settle* items 9 and 41 are done.
- **Glossary gaps:** Prowess, Dice Cap, Ranks, Dying, Helpless, Break Free, Channeling, Concentration Check; and the list in [open_items.md](open_items.md) → *Glossary terms*.
- **Names for one thing:** Roll Resolution / Dice Resolution; Combat / Encounter; DM / GM / Game Master (334 / 44 / 75 in `docs/common`); Concentration Save / Check.
- **The portability rule** ("no routes, pages or UI" in a design document) is broken throughout the implementer half of encounter_design.md and by most stubs. Either the rule or the text should give.
- **Cross-references** in `docs/common` are backticked file names, not the relative links `CLAUDE.md` asks for: about 215 against 22. The Compendium does not rewrite `.md` links, so this may be deliberate.

## Notes removed and notes kept

Removed on the author's word (2026-12-19), after what was still open in them went to [open_items.md](open_items.md): `TODO.md`, `hardcoded_values_audit.md`, `production_data_todo.md`, `feat_review.md`, `thread_notes.md`, `spell_rework_handoff.md`, `spell_rework_other_threads.md`, `spell_priority_next_session.md`, `spell_review/spells_review_notes.md`, `docs/review/arcane_trickster_spells_review.md`, `docs/review/cleric_spells_review.md`. [spell_rework_context.md](spell_rework_context.md) keeps the author's rulings only. They remain in the history of `claude/temp-main`.

| Kept | Why |
|---|---|
| `threads/` | The author's word. |
| [pending_approval.md](pending_approval.md) | The only copy of the Monk and Druid drafts from `claude/gracious-feynman-MMfgh`. Its two "Live" snapshots are wrong against the catalog. |
| [spell_review/old_thread_project_summary.md](spell_review/old_thread_project_summary.md) | The author asked for it to be kept; it calls itself outdated. |
| [spell_review/pc_spells_review.md](spell_review/pc_spells_review.md) | 21 questions in it are not answered. |
| [spell_feat_ability_review.md](../review/spell_feat_ability_review.md) | 11 of 13 sampled findings still stand. |
| [troubleshooting_issues.md](troubleshooting_issues.md) | 18 entries are "fix pushed, awaiting test". |

Still to do, not notes:

- [level_up.md](level_up.md):49–115 is a dated changelog with three struck-through rules; it should state the current rule once.
- common/ui/action_builder_stub.md and website_design/combat/action_builder_stub.md overlap almost entirely; merge them.

## Not checked

- Whether any "awaiting test" fix works on a tablet; nothing was run on a device.
- The 50 items of rulebook_index.md → *Rules to settle*, beyond five.
- Spell names and totals in the test documents against `spells.yaml`, row by row.
- turn_action_stub.md's rules against encounter_design.md.
