# Docs Review, 2026-12-19

What a read of every document found when the docs were brought from `claude/temp-main` to `main`. Nothing here is decided; each line is for the author to rule on, fix or drop. Line numbers are as of that date. "The code" is `claude/temp-main` (`ce97cca3`), which `main` does not have yet.

What the same pass fixed is not listed: typos, dead paths, old names (a die's *Critical* is an *Ace*; *phone* is *tablet*), literals that have a config key, and the "(author, date)" stamps, which the thread logs make unnecessary.

The tablet layout's own gaps are in [app_layout.md](app_layout.md) → *Not built yet*.

## Work that is on no branch `main` will get

| Commit | Branch | What | Its docs |
|---|---|---|---|
| `cd2f8bba` | `claude/hopeful-gauss-q09eqb` | **Security:** the inventory routes refuse a device that does not play the Character (`spec/inventory_ownership_spec.rb`). `claude/temp-main` does not have it. | Brought over. The code is to be ported. |
| `368994ee` | `claude/nice-tesla-ln9n7a` | Rulings after review, and input cleaning (`lib/input_cleaning.rb`). | Brought over ([input_cleaning.md](input_cleaning.md)). The code is to be ported. |
| `e78e9809` | `claude/practical-hypatia-9ewapj` | Nine Spells added to the Healing domain's list in `deities.yaml`. | Not applied as written: a domain opens whole Spell series to pick and grants none, and `deities.yaml` has no Spell lists. To do with `spells.yaml`: [open_items.md](open_items.md) → *Spells awaiting the author*. |
| — | `claude/friendly-mendel-yarzhf` | The scenario test harness (`test/scenarios/`, `lib/test_dice.rb`). | Brought over ([scenarios/](scenarios/README.md)). The code is to be ported. |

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

## Changed in this pass without a ruling

Each follows the code. Say if the other reading was meant.

- **A Creature that cannot act keeps its turn** (encounter_design.md → *Conditions on a turn*; it said both).
- **An Action is Main, Bonus, Free or Reaction** (encounter_glossary.md; it listed three).
- **A weapon without proficiency costs a Competency (Training) penalty** (equipment_glossary.md → Proficient; it said Focus).
- **The Potency Save Penalty is a Focus entry** (conditions_design.md, conditions_tests.md; they said Competency in one place and Focus in another).
- **Dazzled** applies to attack checks and Wisdom Skill Checks (conditions_tests.md:292).
- **Nature → Druidic** where proficiencies_design.md speaks of casting (lines 73, 120).
- **Test arithmetic:** check_resolution_tests.md:32 (TN 11, Starting Value −2); creatures_tests.md:68, 303, 377 (a repeated pick is `2 + floor(2 / 2)`).
- **feats_tests.md:** the healing Slot offers five Feats; Ritual Magic Feats has two.
- **Throwing an item at a creature runs as an Attack** ([app_actions.md](app_actions.md); the old text had the DM finish it in the builder).

## Rulings needed

### The tablet

- **Start Turn.** encounter_design.md:621–656 has the DM start every turn; [action_flow.md](action_flow.md) overrides it (only when a save is due). The common document was never changed.
- **Healing Word.** encounter_design.md:262, 1092 (the DM enters it; one answers both) against action_flow.md (the caster rolls on their own tablet; several stack). The code takes a list.
- **Main Action limit.** Enforced for a player (`No Main Actions left`), tracked and not enforced for the DM. encounter_design.md says both "a limit" (95, 135) and "not enforced" (414, 1299).
- **Requests.** [device_assignment.md](device_assignment.md) still describes a list of requests and "Being resolved"; the Active Box shows one Approval Request at a time.
- **Player-drawn arrows and owner-moved Tokens** (atlas_design.md:39, 93; atlas_stub.md:62, 121): every `/atlas` route is the DM's and the app has no call for either.

### Combat

- **End Combat:** the roster stays (encounter_design.md:523, the code) or is cleared (encounter_tests.md:43, 75). The code also refills every Combat Pool; the design does not say so.
- **Channeling and the Dice Cap:** does not apply (encounter_design.md:832, 1402) or does (1081). Line 1404's "up to `combat_pool_spent` dice" reads as the remaining pool.
- **Order inside a turn:** the player text has the Acid Counter before the refill and Shock at it; the implementer text and the code have both after.
- **A newcomer's Initiative:** rolled when the Round ends (encounter_design.md:542) or at once (encounter_tests.md:51).
- **Area Spells:** one Check at one Target Number (check_resolution_design.md:315, abilities_design.md:192, the code) or a Check per creature (check_resolution_design.md:60, player text).
- **Ascendancy at Tier 0:** check_resolution_tests.md:60 against the design and the code (a lone Inherent Bonus derives nothing; Tier 0 emits a `0` entry). encounter_tests.md:223 expects `[]` where the code emits `['Inherent', 0]`.
- **Set-Value Spend** is dead (`#DELETE ME` in the config, no caller): encounter_design.md:1249–1257, 1452; encounter_tests.md:22, 601–612.
- **Hidden** (encounter_design.md:217, 1451) is not built; the Unaware Bonus is given in Round 1 on *No defense* only.
- **Combat Maneuvers** name no action type and no Combat Pool cost, are in no code, and print as chapter 5, before Combat (10). Not in [domain_index.md](../domain_index.md).
- **Dodge:** rolls martial ranks (feats_design.md:188, feats_tests.md:92, [feats.md](feats.md):69) or gives proficiency and still rolls `dex_save` (`feats.yaml`, the spec).

### Magic

- **Oversaturated:** above the Threshold (abilities_design.md:264, conditions_design.md:128) or at it (equipment_design.md:214, 637); "no effect of any kind" or a Ward's Temporary HP still lands.
- **A save against harmful magic takes none of its toxicity** (abilities_design.md:264, player text); `forced` toxicity "always applies" (:366, glossary:89).
- **What adds magic toxicity:** "healing, potions, and oils" (magical_tier_design.md:12, common_glossary.md) or healing Spells, potions, scrolls (conditions_design.md:109); a buff adds none (:111) or is a `positive` source (:394). feats_design.md:183 and feats.md:71 still say "Spells impose no toxicity yet"; the code applies it.
- **Reservoirs.** "No Spell keeps a Reservoir" (abilities_design.md:216); lines 445–486 and encounter_design.md:440, 826, 1045–1083 still specify them with Shield of Faith, which is not in the catalog.
- **Implicit attack-spell damage:** abilities_design.md:718 against :141–146 and `lib/encounter/cast.rb`.
- **Elemental Ladder Tier 5:** "every enemy in range" (abilities_design.md:164, 668); Fire's is a lingering circle.
- **Ritual casting:** four Skills let a non-caster cast (proficiencies_design.md:73) or anyone with a Ritual book may (abilities_design.md:238, 760).
- **Signature Spell** halves the Mana cost: with `floor()` a Tier 0 Spell is free. Not in the mana code.
- **A Wand's toxicity** and **Scroll and Tier 0 prices:** equipment_design.md:551 against :194, 992; :258 (defined) against :600 ("not yet defined") and the Unit Price table.
- **spells_conventions.md** disagrees with the catalog on Tier words, `name` per Tier, Bonus Types, schools and durations (lines 26, 55, 63, 78–91, 103). It is a standing guide filed under `docs/review/`.

### Characters, Feats and Items

- **An Archetype re-picks Skills** (creatures_design.md:152, 890) or does not ([level_up.md](level_up.md):78, the code).
- **Versatile Performance:** keep or swap each Skill (creatures_design.md:891, [rebuild_characters.md](rebuild_characters.md):57) or pick the whole list anew (level_up.md:81, the code).
- **Which Skills earn Feat Slots:** Martial, Healing or a Magical Skill (proficiencies_design.md:120) or every trained Skill (feats_design.md:36, `feat_lists.yaml`). Healing earns Ritual Magic Feats "alone" (feats_design.md:109, 122) or Skill Feats too (:36).
- **A second enchantment on a weapon:** supersedes the first (equipment_design.md:140, 862) or is refused (:1064, equipment_tests.md:471).
- **Who owns the Slot rules and inventories:** Creatures (equipment_design.md:15, 1218) or Equipment (creatures_design.md:17, the code).
- **Spawn names:** numbered ([encounter_naming.md](encounter_naming.md), creatures_design.md:266) or all the same (creatures_tests.md:451, 511).
- **Owner ID:** `creature:<id>` (equipment_design.md:382) or `character:<id>` (:714, the data; the code takes both).
- **Caster terms:** Spontaneous is Sorcerer and Bard (creatures_design.md:122) or also Bloodrager (glossary:77, [player_creation.md](player_creation.md):172); an Attuned Caster "knows every spell" (glossary:81) or nothing yet (the YAML).
- **Merged Skill:** the glossary (proficiencies_glossary.md:17) and creatures_design.md:347 still describe a table that is gone.
- **Loot Economy** is printed to players as live rules (equipment_design.md:50, 136, 1042–1179); no code reads it. Its Spells are still named Sunder Enchantment, Condense Essence, Reap Essence there.

### The website and the Compendium

- **The config table for players:** never (compendium.md:90, the code) or on both pages ([file_conventions.md](../common/file_conventions.md):31, 88; [menu_layout.md](menu_layout.md):81).
- **Player prose with no `@player` marker:** proficiencies_design.md:100–149 is written to the player and is absent from chapter 8.
- **"For the DM — Adjudicating Magic"** (abilities_design.md:307) is marked `@player`.
- **check_resolution_glossary.md and combat_maneuvers_glossary.md are never shown:** they are not in the `**Term**: definition` form `lib/glossary_docs.rb` reads. `{{…}}` is not substituted in any glossary.
- **Chronicle:** a *Scene* is the Active Entries (glossary:39) and an Entry type (design:105, [scenes.md](scenes.md)); an Entry's chapter is "fixed at creation" (glossary:19) and refiled (design:28).
- **Turn start** in website_design/combat/combat_encounter_stub.md:26–41 against turn_action_stub.md:29–38 and the code.
- **Luck:** one net source (common/ui/action_builder_stub.md:68, the code) or the largest of each (website_design/combat/action_builder_stub.md:126, required_interfaces.md:38).
- **The Target Number tooltip's signs:** ui_conventions.md:32 against dice_resolution_roll_tooltip.md:27 and the view.
- **The website's stubs still describe a `player` viewer** in 17 files; [ui_conventions.md](../common/ui/ui_conventions.md) → *Viewer role* now says it is unused where players have no pages.

## Documents behind the code

- **creatures_tests.md** uses abilities, levels and counts the shipped YAML no longer has (lines 122, 142–152, 189–205, 371, 407). *Prune Empty Classes* (creatures_design.md:659) is defined nowhere.
- **equipment_tests.md** names a `Keen` Property, `Potion of Cure Light Wounds`, `damage_rider` and a d2 shop roll (32, 263, 371, 397, 489–519); the design names `loot.yaml` overlays that do not exist and never mentions `equipment_data.yaml`.
- **abilities_tests.md:72–96** uses action aliases the config does not have; the schema table in abilities_design.md omits fields the catalogs use (`domains`, `reaction_trigger`, `saturation`, `scale_dice` and others) and documents `threshold` and `reservoir`, which nothing uses.
- **[feats.md](feats.md)** says casting has no components or Concentration (99–102), Envoy's Spell is not in the catalog (105), and no Ritual Magic Feat is written (142); its Computed table omits Methodical and Multidisciplinary.
- **[status_tests.md](status_tests.md)** says three test files; the page shows four.
- **Website stubs with no page:** creatures_enemy_sidebar, creatures_random_encounter_banner, encounter_active_effects, encounter_dm_social (and its tooltip), equipment_add_item. **Exact copies under an old name:** creatures_encounter_roll_result_stub.md, creatures_encounter_template_stub.md. **Describe a panel that was replaced:** conditions_bulk_affliction_stub.md, equipment_store_stub.md, chronicle_scene_staging_stub.md; encounter_initiative_stub.md:70–76, 119–126.
- **[domain_index.md](../domain_index.md)** lists Abilities, Equipment, Encounter and Atlas as planned, lacks Combat Maneuvers and Magical Tier, and describes an `orphan_data/` folder that does not exist.
- **[rulebook_index.md](../rulebook_index.md)** → *Review notes on chapters 1–4* is dated 2026-11-26 and partly resolved; *Rules to settle* items 9 and 41 are done.
- **Glossary gaps:** Prowess, Dice Cap, Ranks, Dying, Helpless, Break Free, Reservoir, Discharge, Channeling, Concentration Check; and the list in [open_items.md](open_items.md) → *Glossary terms*.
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
