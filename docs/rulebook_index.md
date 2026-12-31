# Rulebook Index

The chapters of the Crimson Steel rulebook — the book a table needs to play the game with real dice — and what that book still lacks. [domain_index.md](domain_index.md) lists the *concepts*; this lists the *book* assembled from them. How a chapter is written and marked up is in [common/file_conventions.md](common/file_conventions.md); how the site shows it is in [project/compendium.md](project/compendium.md).

## Chapters

Each chapter is the `@player` half of one concept's design document.

| # | Chapter | Concept folder | Covers |
|---|---|---|---|
| 1 | Introduction | `magical_tier` | What the game is, what a table needs, how play runs, and tier. |
| 2 | Dice | `dice_resolution` | One roll: the dice count, the target number, bonus types, starting successes and flops, net successes, the outcome, rerolls and nudges. |
| 3 | Checks | `check_resolution` | Several rolls at once: the primary roller, assisting and hindering rolls, crossing bonuses, ascendancy, skill checks, opposed checks, saves and attack rolls. |
| 4 | Attributes | `creatures` | The six attributes and how they are assigned. |
| 5 | Races | `creatures` | Each playable race. |
| 6 | Classes | `creatures` | Each class with its archetypes, deities, gaining a level, tier, hit points and mana. |
| 7 | Skills | `proficiencies` | Choosing skills, ranks to prowess, untrained use, attribute checks, saves, and every skill with its uses. |
| 8 | Feats | `feats` | Feat slots, prerequisites, repeating a feat, and every feat. |
| 9 | Equipment | `equipment` | Starting equipment, money, weapons, armor, proficiency, magical gear, spell and alchemical items, tattoos, prices. |
| 10 | Combat | `encounter` | Rounds and turns, initiative, the combat pool, actions, attacks, defenses, combat maneuvers, damage, luck points, falling. |
| 11 | Conditions | `conditions` | Damage, healing, ability damage, magic toxicity, afflictions, the named conditions, rest, death. |
| 12 | Magic and Abilities | `abilities` | Reading, learning and casting a spell, areas, channeling, rituals, spells from items, talents. |
| 13 | Spirits | `spirits` | Kinds of spirit, dealing with them, summoned creatures, which spirit comes. |
| 14 | The Map | `atlas` | Maps and grids, tokens, zones, fog of war. |
| 15 | The Chronicle | `chronicle` | The campaign record: chapters, notes, who sees what, the scene. |
| — | Spells, Classes, Glossary | catalogs | Reference lists the site builds from the catalogs. |

One document may hold several chapters (`creatures_design.md` holds 4–6). Chapters 1–13 are the text of the Player's Manual rewrite the author approved: 1–3 on 2026-12-22, 4–12 on 2026-12-23, 13 on 2026-12-26. The Map and the Chronicle describe the app and keep their text of 2026-11-26. The calendar is the DM's (`timekeeping`, on the Common Rules pages).

## Reference books

The chapter list was checked against the tables of contents of four books.

- **D&D 3.5 Player's Handbook** — 1 Abilities · 2 Races · 3 Classes · 4 Skills · 5 Feats · 6 Description · 7 Equipment · 8 Combat · 9 Adventuring · 10 Magic · 11 Spells.
- **D&D 3.5 Dungeon Master's Guide** — 1 Running the Game · 2 Using the Rules · 3 Adventures · 4 Nonplayer Characters · 5 Campaigns · 6 Characters · 7 Magic Items · 8 Glossary.
- **Pathfinder Core Rulebook** — 1 Getting Started · 2 Races · 3 Classes · 4 Skills · 5 Feats · 6 Equipment · 7 Additional Rules · 8 Combat · 9 Magic · 10 Spells · 11 Prestige Classes · 12 Gamemastering · 13 Environment · 14 Creating NPCs · 15 Magic Items · appendices (Special Abilities, Conditions).
- **Pathfinder GameMastery Guide** — 1 Getting Started · 2 Running the Game · 3 Player Characters · 4 Nonplayer Characters · 5 Rewards · 6 Creating a World · 7 Adventures · 8 Advanced Topics · 9 NPC Gallery.

Source of each list: the Pathfinder Core Rulebook's section headings were read from Paizo's reference document; the 3.5 topic list from the System Reference Document index. The printed chapter numbers of the two 3.5 books, and the GameMastery Guide's chapter list, are quoted from memory — those parts are not in the open reference documents.

## Coverage

What the reference books cover, and where it lives here. **Written** means the book has the text. **Partly** means some of the topic has rules and text. **Not designed** means no rule exists in the documents, the config, or the engine.

### The players' side

| Topic | 3.5 | Pathfinder | Here | Status |
|---|---|---|---|---|
| The core mechanic | PHB intro | 1 | ch. 2, 3, Glossary | Written |
| Ability scores | PHB 1 | 1 | ch. 4 | Written |
| Races | PHB 2 | 2 | ch. 4 | Written |
| Classes | PHB 3 | 3 | ch. 6, Class list | Written — many features are described and not built |
| Prestige classes | DMG 6 | 11 | Archetypes, ch. 6, Class list | Written |
| Skills | PHB 4 | 4 | ch. 7 | Partly — no retry or time-taken rules |
| Feats | PHB 5 | 5 | ch. 8; Talents, ch. 12; Class list | Written — only some effects are computed |
| Alignment | PHB 6 | 7 | — | Not designed |
| Religion | PHB 6 | 3 | Deity, ch. 6 | Partly — domains have no rules of their own |
| Age, height, weight, languages | PHB 6 | 7 | — | Not designed |
| Wealth and money | PHB 7 | 6 | ch. 9; starting Gold | Written — selling is left to the DM |
| Weapons, armor | PHB 7 | 6 | ch. 9 | Partly — proficiency and drawing ammunition written; no weapon ranges, ammunition is not counted |
| Goods and services, mounts, lodging | PHB 7 | 6 | Goods and starting gear, ch. 9 | Partly — no services, mounts or lodging |
| Carrying capacity | PHB 9 | 7 | — | Not designed |
| How combat works: round, initiative, surprise | PHB 8 | 8 | ch. 10 | Written |
| Attack, defence, damage, saves | PHB 8 | 8 | ch. 10 | Written |
| Actions in combat | PHB 8 | 8 | ch. 10 | Written |
| Injury and death, healing | PHB 8 | 8 | ch. 10, ch. 11 | Written — no way to stabilise |
| Movement, position and distance | PHB 8 | 8 | Speed (ch. 5), Move (ch. 10), ch. 14 | Partly — a Move has a cost and no distance |
| Cover, concealment, flanking | PHB 8 | 8 | Concealment and blindness, ch. 10 | Partly — no cover, no flanking |
| Special attacks: grapple, trip, disarm, charge, mounted | PHB 8 | 8 | Combat Maneuvers, held and Break Free, ch. 10 | Partly — Bull Rush, Steal and Disarm designed, not built; no grapple, trip, charge or mounted rules |
| Delay and ready | PHB 8 | 8 | — | Not designed |
| Overland movement, travel | PHB 9 | 7 | "Traveling" phase named, ch. 10 | Not designed |
| Vision and light | PHB 9 | 7 | Light Level scale and abilities named, no rules | Not designed |
| Casting spells, spell descriptions | PHB 10 | 9 | ch. 12 | Written — no counterspelling, dispelling, or line of sight |
| Spell lists | PHB 11 | 10 | Spell list | Written — what is special about a Tier 4 or 5 version is left to the DM |

### The DM's side

| Topic | 3.5 | Pathfinder | Here | Status |
|---|---|---|---|---|
| Running the game, table rules | DMG 1 | 12, GMG 2 | "For the DM" sections, ch. 4, 9, 10, 12 | Not designed — no table rules |
| Adjudicating checks and difficulty | DMG 2 | 4 | ch. 7 | Partly — no table of typical modifiers |
| Experience and levelling | DMG 2 | 12, GMG 5 | Tier breakpoints, ch. 1; gaining a level, ch. 6 | Partly — the DM grants a level, usually at a milestone; no experience system |
| Designing encounters, difficulty | DMG 3 | 12 | Tier guidance (ch. 1), random encounter tables (Creatures, DM's page) | Partly — no way to size a fight |
| Placing treasure, wealth by level | DMG 3 | 12 | Loot tables, shops (ch. 9) | Partly — no guidance on how much |
| Dungeons, doors, traps | DMG 3 | 13 | — | Not designed |
| Wilderness, weather, getting lost | DMG 3 | 13 | — | Not designed |
| Environmental dangers | DMG 8 | 13 | Falling (ch. 10), acid (ch. 11) | Partly — no cold, heat, starvation, suffocation, drowning, darkness |
| NPC classes, creating NPCs | DMG 4 | 14 | Creatures, DM's page | Written |
| NPC attitudes, social encounters | DMG 4 | 4 | Opposed Skills (ch. 7) | Partly |
| Campaigns and world-building | DMG 5 | GMG 6 | Calendar (DM's page), record (ch. 15) | Not designed — campaign content, not common rules |
| Cohorts, familiars, mounts, animal companions | DMG 6 | 3 | Familiar Feat, text only (`feats.yaml`) | Not designed |
| Magic items: use, slots, kinds, buying | DMG 7 | 15 | ch. 9 | Written — nothing on selling; the Loot Economy is designed and not built |
| Creating magic items | DMG 7 | 15 | Rituals (ch. 12), Essence Shards (ch. 9) | Not designed |
| Condition summary | DMG 8 | appendix | ch. 11; catalog of named conditions | Written |
| Monsters | Monster Manual | Bestiary | Monster Races (`creatures_race.yaml`), templates in campaign data | Partly — no bestiary; ch. 5 prints the playable Races only |
| Downtime | — | GMG 8 | "Downtime" phase named, ch. 10; Rituals, ch. 12 | Partly — time passes and Rituals are cast out of combat; no downtime activities |

## Rules to settle

Places where the documents, the config and the engine say different things, and rules a chapter had to leave out because nothing defines them. The chapters state the designed rule; in each case the text or the engine has to move. The list was drawn up on 2026-11-26 and every item re-checked against the engine on 2026-12-15: each now starts with **Settled**, **Partly** or **Open**, and names a section or a method, not a line. Places where two rules documents disagree with each other are in [project/open_items.md](project/open_items.md) → *Rules that disagree with each other*.

### Settled

Rulings given on 2026-11-26; what is still to do was re-checked on 2026-12-15. The book follows them.

- **Every Check needs a Degree of Success of the Default Success Threshold** — attacks, spell attacks and saves included — counted after subtracting the Hindering Rolls. Done 2026-12-15 (item 1).
- **The DM's sections are not printed to players.** Overruled on 2026-12-21: what the DM needs still sits in sections headed "For the DM — …", and those are marked `@implementation`, so only the DM's pages show them.
- **Every die is a d10**, and a percentage is rolled on two of them. *Still to do:* not done. [loot_tables.yaml](common/equipment/loot_tables.yaml) (30 expressions) and [random_encounter_tables.yaml](common/creatures/random_encounter_tables.yaml) (23) still write their quantities in d2, d3, d4, d6, d8 and d16, and `Equipment::DiceExpression` and `Creatures::DiceExpression` roll whatever die is written.
- **Catalog data is printed live**, with `{{table: …}}` — see [common/file_conventions.md](common/file_conventions.md) → *Paths and tables*.

### Resolution

1. **The engine hits on any net Success.** **Settled** ("checks are successful only if they have 2 or more net successes. This is true for all checks"). `DiceResolution.success?` is the one test: `Encounter::State#resolve_attack_payload` hits, `#cast_attack_target` hits and `Encounter::Cast.resolve_save` lets the cast take hold only at the Default Success Threshold, and the result of an attack carries `hit`. `Break Free Successes` is raised to match. A Save is fumbled by its own Roll — the Default Fumble Threshold of net failures — whatever the casting check rolled (`Encounter::Cast.save_fumbled?`). Not built: a later save against a lasting Spell, which the engine does not resolve; the rule is written ([abilities_design.md](common/abilities/abilities_design.md) → *Saves and spell attacks*).
2. **Should more training ever make a Check worse?** **Open.** Each new point of Competency still resets the Dice Cap to its minimum (`DiceResolution.translate_prowess`; [proficiencies_design.md](common/proficiencies/proficiencies_design.md) → *Prowess* presents it as a trade). Rolling the full Dice Cap, average net Successes fall at every reset — at the shipped values, 3.0 at Prowess 4 and 2.4 at Prowess 5. In a fight the cheaper dice make up for it; outside a fight nothing does. No ruling was found.
3. **Is Set-Value Spend in the game?** **Settled: no.** It is deleted from the Combat design and tests. `Encounter::State#set_value_spend`, its spec and `Set Value Spend Ratio` in `encounter_config.yaml` are still to go.

### Characters

4. **What Tier is a new character?** **Settled.** Tier 1: `CharacterCreation.creation_tier` reads the `player_character` `Tier Breakpoints` for level 1, and [project/player_creation.md](project/player_creation.md) says so. Left over, all stale: the unused constant `CharacterCreation::CREATION_TIER = 0`, its comment, and the header of `character_creation.yaml` ("level-1 (Tier 0)").
5. **May one Attribute be picked twice as a chosen bonus at the same Tier?** **Settled**. Yes, and the second pick gains half: `Repeated Chosen Bonus Divisor` in `creatures_config.yaml`, `Creatures::Config.chosen_bonuses`, [creatures_design.md](common/creatures/creatures_design.md) → *Effective Attribute Computation* and *Tier Attribute Advancement Validation*.
6. **At what level is an Archetype taken?** **Partly.** Settled: at `Archetype Level` (3, `creatures_config.yaml`), with a level, and it must be taken when the Class offers `Archetype Required Count` or more ([creatures_design.md](common/creatures/creatures_design.md) → *Level Up*; `Creatures::LevelUp`). Open: `ranger` still has no features of its own ([project/pending_approval.md](project/pending_approval.md) → *Druid*), and only a Player Character already at the Archetype Level takes one without a level (**Choose Archetype**, [project/spot_check.md](project/spot_check.md)) ([project/open_items.md](project/open_items.md) → *Level up*).
7. **Is the Skill Pick Budget per Class Level or fixed?** **Settled.** Fixed for the Class; it rises only with Intelligence, and Level Up then trains one Skill for each point it rose. A further Class trains what the `Multiclass Skill Pick Formula` counts ([creatures_design.md](common/creatures/creatures_design.md) → *Level Up*; `Creatures::LevelUp.skill_budget`). Left over: the comment above `Skill Pick Formula` in `creatures_config.yaml` still says "per-Class-Level".
8. **Ability bonuses to Speed, Hit Points and Mana are not applied.** **Settled** (2026-12-15). `Creatures::Accessor#aggregated_modifiers` lists what the always-on Granted Abilities add, and Speed, Hit Points and Mana stack them by Bonus Type: a Barbarian's Fast Movement gives 40, a goblin's 35. Speed also counts what an Active Effect adds, so a cast Expeditious Retreat counts; a Spell that is only known adds nothing. No ability in the catalogs targets `hp_bonus` or `mana_bonus` today.
9. **Two config keys are out of step with the engine.** **Open.** `Proficiency Advancement Rates` is printed in chapter 4 and on the sheet (`SheetMath.rate_text`), but the rates that count are hard-coded in `Proficiencies::Ranks.apply_rate`. `Default Base Speed` is cited by [creatures_design.md](common/creatures/creatures_design.md) → *Get Speed* and is still missing from `creatures_config.yaml`; `Creatures::Accessor#speed` falls back to 30.
10. **Spells that are never granted.** **Open.** A Bloodrager's picks are granted since 2026-12-31. Nothing reads `spell_selection.mode: auto`, so a Druid is granted no Nature spell. The Druid is awaiting a merge ([project/pending_approval.md](project/pending_approval.md) → *Druid*).
11. **Which domains may a Cleric choose?** **Partly.** Settled: two, any domain not anathema to the deity; Channel Divinity only for the deity's own (`deities.yaml` header; [creatures_design.md](common/creatures/creatures_design.md) → *Level Up*; `Creatures::LevelUp`, `PlayerCreation`). Open: the DM's New Character save (`CharacterCreation.build_choices`), `Creatures.set_class_choices` and the data loader accept an anathema domain, and *Class Entry* in the design still says "up to three domains".
12. **Class abilities that are named but not defined.** **Partly.** Every ability in a live Class's `ability_progression` now has an entry; `casting_feat` is a Feat Grant ([feat_lists.yaml](common/feats/feat_lists.yaml)), and the "background skill" is `Optional Skill` in `character_creation.yaml`. Open: the Monk is out of the catalog until approved, its `stunning_strike` and `ki_pool` still unwritten ([project/pending_approval.md](project/pending_approval.md) → *Monk*), and [abilities_tests.md](common/abilities/abilities_tests.md) still cites `ki_pool`.
13. **Do item bonuses change the Effective Attribute?** **Open.** No, says [creatures_design.md](common/creatures/creatures_design.md) → *Cross-domain interactions* and *Effective Attribute Computation*; yes, does the engine (`Creatures::Accessor#effective_attributes` adds `CreatureModifiers.attribute_bonus`, Feats and Conditions), and [proficiencies_design.md](common/proficiencies/proficiencies_design.md) and [equipment_design.md](common/equipment/equipment_design.md) → *Attribute and save items* agree with the engine. Chapters 5 and 7 follow the engine.
14. **Random encounter rows.** **Open.** Four row kinds are designed ([creatures_design.md](common/creatures/creatures_design.md) → *Random Encounter Row*); `Creatures::RandomEncounter.roll_random_encounter` rolls three — Guaranteed, Chance and gated Chance — and a row with `options` spawns nothing, without an error. No shipped table uses the fourth.

### Combat

15. **Which Attribute drives Martial?** **Open.** Dexterity, by [skills.yaml](common/proficiencies/skills.yaml) (`martial`) and [creatures_design.md](common/creatures/creatures_design.md) → *Ranks Computation*. The engine overrides it: Strength for a melee attack and for the target's Parry and Block, Dexterity for a ranged attack (`weapon_roll_inputs` and `attack_builder_blob` in `lib/routes/encounter_attack_ui.rb`, `build_cast_blob` in `lib/routes/encounter_cast_ui.rb`, `CreatureSheet.actions`). [encounter_design.md](common/encounter/encounter_design.md) → *Defensive Actions* names no Attribute, and no ruling records the Strength override.
16. **Fewest dice on an attack.** **Settled.** An attack is a Main Action and never rolls fewer than `Main Action Minimum` (4): the Attack builder offers that count up to the Dice Cap (`attack_builder_blob`), and so does the phone (`api_turn_options` in `lib/routes/api.rb`). The documents agree: [encounter_glossary.md](common/encounter/encounter_glossary.md) → *Light Attack*, and [encounter_design.md](common/encounter/encounter_design.md) → *Attack / Cast / Use Item* → *Light and Heavy*. A Defensive Action starts at `Reaction Action Minimum` (2).
17. **Two Main Actions per turn.** **Partly.** The documents now say what the engine does: the count is tracked for the DM and not enforced ([encounter_design.md](common/encounter/encounter_design.md) → *Combatant*, `main_actions_remaining`; `Encounter::State#spend_main_action`). Built since: the full round attack (`weapon_attacks_only`) and the fewer Main Actions of stunned and distracted (`main_actions_for`). Still nothing refuses a third Main Action; only *Maintain Long Cast* and the phone's conjured-weapon strike ask for one.
18. **Shock never shrinks the Combat Pool.** **Settled** (2026-12-15). *Start Turn* consumes Shock up to the size of the pool it has just refilled (`Encounter::State#consume_shock_into_pool`; [encounter_design.md](common/encounter/encounter_design.md) → *Start Turn*, step 6); what the pool cannot cover waits for the next turn. Cold damage and Merciful weapons add Shock as before.
19. **The Acid Counter never ticks.** **Settled**. Acid deals its damage when it lands and adds the same amount to the Acid Counter; at the start of the Creature's turn the counter is halved, rounded down, and what is left is dealt again as Minor damage, which is not added to the counter (`Encounter::State#apply_acid_counter`; [encounter_design.md](common/encounter/encounter_design.md) → *Turn upkeep*, step 3; [conditions_design.md](common/conditions/conditions_design.md) → *Acid Counter*).
20. **Electricity against metal armor does nothing.** **Open.** `Encounter::Severity.compute` has no branch for `bonus_successes_from`, and `condition_met?` answers no to `target_has_metal_armor`. Equipment now marks each Armor as metal (`Equipment::Details`, `is_metal_armor`), and nothing in Combat reads it. `Metal Armor Categories` in [encounter_config.yaml](common/encounter/encounter_config.yaml) is a second definition, also unread (`Encounter::Config.metal_armor_categories` has no caller).
21. **Concentration saves are never rolled.** **Open.** No caller passes `save_resolver` to `Encounter::State#apply_damage`, so every save passes, and `trigger_concentration_saves` skips a timed channel other than Spiritual Weapon. The author has put it off ([project/open_items.md](project/open_items.md) → *Concentration broken by damage*). Built since: a caster who cannot act loses every channel and Long Cast ([encounter_design.md](common/encounter/encounter_design.md) → *Concentration enforcement* → *Cannot act*). The save's dice and Combat Pool cost are still unstated ([abilities_design.md](common/abilities/abilities_design.md) → *Concentration checks*).
22. **Hidden.** **Open.** Still design text only: [encounter_glossary.md](common/encounter/encounter_glossary.md) → *Hidden*, and [encounter_design.md](common/encounter/encounter_design.md) → *Owned by the encounter domain* gives a Hidden attacker the Unaware Bonus. `Encounter::State#unaware?` reads the first Round and nothing else. Built beside it: `partial_concealment`, `full_concealment` and `blind`, laid by the DM, reroll an attack's Aces or its Successes (*Conditions on a turn* → *Rerolls from Conditions*).
23. **May an Unaware Creature defend?** **Partly.** In practice no: every Combat Pool starts empty and refills on the first turn ([encounter_design.md](common/encounter/encounter_design.md) → *Start Combat*; `Encounter::State#start_combat`), so it can pay for no Dodge, Block or Parry. Still unstated: whether its Reactions are closed. `creature_can_react?` ignores Unaware, a free defense (Ring of Parry) is offered, and `attack_builder_blob` drops the Unaware Bonus on any declared defense. Danger Sense and Better Lucky Than Good still say "even when unaware" ([talents.yaml](common/abilities/talents.yaml)).
24. **When do Luck Points clear?** **Settled.** At the start of the holder's next turn — or when that turn comes round, for the Dead. [encounter_design.md](common/encounter/encounter_design.md) → *Combatant* (`luck_points`) and *Per-turn / per-round cleanup* → *Apply Per-Turn Setup* agree, and `Encounter::State#apply_per_turn_setup` does it (`spec/encounter/luck_pool_turn_spec.rb`). DM Luck Points clear at *End Combat*.
25. **Initiative Insight above 1.** **Open.** [encounter_design.md](common/encounter/encounter_design.md) → *Initiative Insight* still ends "Magnitudes greater than 1 repeat the operation". `Encounter::Initiative.apply_insight` makes one shift of the whole amount, as [encounter_tests.md](common/encounter/encounter_tests.md) and `spec/encounter/combat_mode_spec.rb` expect. The same document lists the repeated form as unresolved (*Unassigned* → *Initiative reroll edge cases*).
26. **Falling.** **Open.** `Encounter::State#apply_falling_damage` applies the damage and no Bleed, though [encounter_design.md](common/encounter/encounter_design.md) → *Apply Falling Damage*, step 5, gives one. Nothing calls the method: no route, no button, no spec. Whether Damage Reduction applies to a fall is still not stated; the method subtracts none.
27. **Dying.** **Partly.** Its turn is no longer skipped: *Advance Turn* passes over the Dead alone, and *Start Turn* or *Automate Turn* rolls a Dying Creature's Affliction Saves and runs its upkeep, so Bleeding resolves ([encounter_design.md](common/encounter/encounter_design.md) → *Conditions on a turn*). Still missing: the threshold is written only in `Conditions::Instance#dying?` ("first-pass interpretation") — [conditions_design.md](common/conditions/conditions_design.md) has *Dead?* and no *Dying?* — and nothing says how a Dying Creature stabilises or recovers.
28. **How far does a Move take you?** **Open.** A Move is a Main Action costing `Move Cost` (4) dice, refused while held, frozen or pinned ([encounter_design.md](common/encounter/encounter_design.md) → *Can Move?*; `Encounter::State#apply_move`). It still has no distance: nothing reads Speed, so hampered's half speed is on the sheet only ([project/open_items.md](project/open_items.md) → *Engine*). Five-Foot Step is in [encounter_glossary.md](common/encounter/encounter_glossary.md) and nowhere in the engine.
29. **Not designed at all** — **Partly.** Now ruled: concealment and blindness, as Conditions that reroll attacks ([encounter_design.md](common/encounter/encounter_design.md) → *Conditions on a turn* → *Rerolls from Conditions*); attacking a prone, held or pinned target and breaking a hold (*Defensive Actions* → *Attacks against a Condition*; *Break Free*); disarming, as Steal's knock, and a charge bonus for Bull Rush alone ([combat_maneuvers_design.md](common/combat_maneuvers/combat_maneuvers_design.md), neither built); which weapons may be held together (`EquipRules`, [project/app_actions.md](project/app_actions.md) → *Equip rules*). Still no rule: delaying and readying; cover; flanking; reach, weapon range and range penalties; charging in general; starting a grapple; tripping, outside the Trip Feat; attacking with two weapons, outside the Duel Wielding Feat; attacks of opportunity; standing up from prone; mounted combat; size in combat; diagonal movement; Travel and Downtime, which are Phase names only (*Set Phase*). [feats.yaml](common/feats/feats.yaml) already cites attacks of opportunity, reach, grapple checks and the 5-foot step.

### Magic

30. **What does a cast cost?** **Settled.** Its dice and nothing else: the casting Speed is always 0 (`build_cast_blob`). A rolled cast commits from the Action Minimum of its Spell's action (Main 4, Bonus 2, Reaction 2) up to the casting Skill's Dice Cap; a cast with no Roll costs that minimum; a Potion or Scroll is a Main Action ([encounter_design.md](common/encounter/encounter_design.md) → *Attack / Cast / Use Item* → *A Spell's action*; `Encounter::Special.action_cost`, `castable_descriptor`). Stale: [turn_action_stub.md](common/ui/turn_action_stub.md) still calls Speed "the spell's casting time".
31. **"Rank" means two things.** **Partly.** For a Spell, `rank` is now ranks in the casting Skill everywhere, durations included (`Encounter::State#cast_rank`, `Encounter::Duration`; [encounter_design.md](common/encounter/encounter_design.md) → *Spell Tier in a Formula*; [abilities_glossary.md](common/abilities/abilities_glossary.md) → *Ability Rank*). For a Talent, `Encounter::State#special_formula_binds` binds `rank` to the level of the Class that gave it, which the glossary does not say. Turn Undead (`1+rank` targets, `rank` turns) is the one Talent that writes it.
32. **Halving.** **Open.** [abilities_design.md](common/abilities/abilities_design.md) → *Save Spec* → *Halved Effect* still drops a rounding remainder one Severity; `Encounter::Cast.halve_severity_map` floors each Severity and discards the remainder, and `spec/encounter/cast_spec.rb` holds it there. The gap is narrower than it was: most Spells now deal one amount (`Encounter::Cast.halve_amount`), where both agree. It shows only for damage listed by Severity (Harm).
33. **Fumbled saves.** **Settled.** Built: a fumbled save lays the Spell's `fumble` outcome in place of `fail` (`Encounter::Cast.save_fumbled?`, `Encounter::State#cast_save_target`). The Degree of Failure is the net of the Check: the casting Roll's Successes less the save's ([abilities_design.md](common/abilities/abilities_design.md) → *Conditional saves*; `spec/encounter/save_conditions_spec.rb`, `spec/encounter/cast_spec.rb`).
34. **Reaction Spells.** **Settled.** A Reaction Spell starts at `Reaction Action Minimum` (2), spends no Main Action, and may be cast on any turn, the caster's own included ([encounter_design.md](common/encounter/encounter_design.md) → *Attack / Cast / Use Item* → *A Reaction Spell*; `Encounter::Special.action_cost`; `spec/encounter/reaction_spell_spec.rb`). Left to the DM: what the Spell reacts to. Nothing counts how many Reactions a Creature has made.
35. **Long Casts.** **Settled.** Built ([encounter_design.md](common/encounter/encounter_design.md) → *Long Cast*; `Encounter::State#begin_long_cast`, `#maintain_long_cast`, `#finish_long_cast`; `spec/encounter/long_cast_spec.rb`). Beginning is a Main Action: the Mana is paid, no dice are rolled. Each turn between takes every Main Action to maintain. Finishing is a Main Action with the check's dice. Still open: damage does not interrupt one (item 21), and what a Saving Throw does to a Long Cast (*Saving Throws*).
36. **Spell attacks get no Flatfooted, Unaware or Helpless advantage.** **Settled** by ruling. A Spell with an attack roll gains the Helpless Bonus and the modifiers of *Attacks against a Condition* (prone, held). Flatfooted and Unaware stay with weapon attacks. A Spell answered by a Saving Throw is not an attack and gains none ([encounter_design.md](common/encounter/encounter_design.md) → *Defensive Actions*; `build_cast_blob`; `spec/encounter/attacks_against_spec.rb`).
37. **Who takes the magic toxicity of a Spell, and does a Spell add any?** **Settled.** Each target takes it, never the caster: the Spell's own amount (Heal, Harm, Recharge, Restoration, Surgery) plus a Potion's, less the target's resistance. A healing Spell restores nothing to a target at or over its threshold, but its toxicity lands (`Encounter::State#cast_toxicity`, `set_cast_toxicity!`; [encounter_design.md](common/encounter/encounter_design.md) → *Attack / Cast / Use Item*; [equipment_design.md](common/equipment/equipment_design.md) → *Item-Form Toxicity*; `spec/encounter/cast_toxicity_spec.rb`).
38. **Unsettling Words.** **Settled.** Luck is applied by rule, never to a die of the player's choice ([project/spell_rework_context.md](project/spell_rework_context.md)). [talents.yaml](common/abilities/talents.yaml) → *Unsettling Words* now reads "Aces first, then other successes", which is a negative Reroll. Stale: the sample creature text in `lib/status/sample_creatures.rb` still says to pick a die.
39. **May the caster choose among a Spell's casting Skills?** **Settled.** No. A Class's Spell is cast with the Class's one casting Skill. Only a Bard picks, among its Perform Skills, with the best as the default. Any other Spell (an Item's, a spell-like ability) uses the best of the Spell's own Skills ([creatures_design.md](common/creatures/creatures_design.md) → *Casting Skill*; `cast_skill_for`, `cast_skill_choices`, `best_item_skill`; `spec/class_casting_skill_spec.rb`, `spec/encounter/item_cast_skills_spec.rb`).
40. **Not designed at all.** **Partly.** Ruled since: who may perform a Ritual, and with which Skill ([abilities_design.md](common/abilities/abilities_design.md) → *Rituals*; `POST /api/downtime/ritual`); the highest Spell Tier a caster may learn ([creatures_design.md](common/creatures/creatures_design.md) → *Study Spells*; `Creatures::SpellPoints.max_tier`); verbal components (*Spell components*; the engine lets a `silenced` caster cast). Still without a rule: what a save for entering or ending a turn in a lingering Area is rolled against; how a Spell gets into a Ritual book; a Tier cap on casting from an Item; counterspelling and dispelling; line of sight.

### Conditions

41. **Bleeding's Potency decay.** **Open.** [conditions_design.md](common/conditions/conditions_design.md) → *Afflictions* still assumes a decay of 0 and ends at Potency 1. `Default Potency Decay` is `tier` in the config, and the engine (`Conditions::Instance`) and [conditions_tests.md](common/conditions/conditions_tests.md) follow it: the same Tier 2 Creature ends at Potency 0.

### Equipment

42. **What does a magical weapon's Tier add?** **Partly.** The weapon is settled: +X Guidance on the attack Roll, +X damage, and X free extra dice ([equipment_design.md](common/equipment/equipment_design.md) → *Enhancement and Enchantment*; `attack_weapons`, `enchant_dice`, `apply_enchantment_damage`; `spec/encounter/enchant_dice_builder_spec.rb`). *Reconcile Loadout* still describes the bonus as a posted Active Effect. A shield's Tier still adds nothing to a Block: it raises Hardness and the price only.
43. **When is a helpful potion refused?** **Settled.** Never. At or over the threshold it heals nothing and restores no mana, its toxicity lands and each point deals 1 Charisma damage; its other Effects work (`Encounter::State#withhold_healing`, `Conditions::Instance#apply_magic_toxicity`; [conditions_design.md](common/conditions/conditions_design.md) → *Magic toxicity*).
44. **Oils.** **Open.** An Oil cannot be used in a fight: `consumable_spell_items` offers Potions and Scrolls only, though `enrich_cast_payload!` would add an Oil's magic toxicity. Out of combat an Oil is used up with no effect (`lib/routes/downtime_api.rb`). The documents disagree on what an Oil is: thrown or applied to a target ([equipment_design.md](common/equipment/equipment_design.md) → *Item Forms*), or applied to an object over a minute (`Item Forms` in [abilities_config.yaml](common/abilities/abilities_config.yaml)).
45. **Elemental Resistance.** **Open.** The Armor Property carries `damage_resistance` ([equipment_config.yaml](common/equipment/equipment_config.yaml) → `Armor Properties`; [equipment_design.md](common/equipment/equipment_design.md) → *Property Effects*), and nothing in `lib/` reads it.
46. **Scroll and Tier 0 prices.** **Open.** [equipment_design.md](common/equipment/equipment_design.md) → *Item Forms* still says the price by form "is not yet defined". The shop's rule lives in code only: a Scroll is half the Potion price, and a Tier 0 spell item is half the Tier 1 price (`StoreSpellItems`, `SCROLL_FACTOR` and `full_consumable_price`). By `Equipment::Pricing.tier_surcharge` a Tier 0 Wand has no surcharge at all.
47. **Random magical armor.** **Open.** `Equipment::Magical#category_admitted?` still treats `all_armor` and `all_body` as the same; [equipment_design.md](common/equipment/equipment_design.md) → *Magical Item generation filter* reads them literally, which keeps body-armor Properties such as Fortification off shields. No shipped loot table can show the difference: the only constraint they use is `all_body`.
48. **Block needs a shield.** **Partly.** The glossary, the equipment chapter and both builders agree (`has_shield`, `equipped_shield?`). The table in [encounter_design.md](common/encounter/encounter_design.md) → *Defensive Actions* still lists no requirement, and `Encounter::Attack.defense_eligible?` does not check it. Paying from the Party's purse after your own is in the Money text and in `charge_pc_then_party`, and now covers Ritual gold; [equipment_design.md](common/equipment/equipment_design.md) → *Debit Wealth* does not state it.
49. **Catalog duplicates.** **Open.** [equipment_config.yaml](common/equipment/equipment_config.yaml) → `Weapons` still lists "Short bow" (50) and "Shortbow" (25), and "Great axe" (50) and "Greataxe" (20). Arrow is now `used_by` Longbow and Shortbow, and still not "Short bow".
50. **Not designed at all.** **Partly.** Ruled since: one item per Slot, hands and two rings (`EquipRules.blockers`; [project/app_actions.md](project/app_actions.md) → *Equip rules* — not yet in the common design, and a shield takes no hand); ammunition ([encounter_design.md](common/encounter/encounter_design.md) → *Draw*; the Stack is not counted down); proficiency ([equipment_design.md](common/equipment/equipment_design.md) → *Armor and Weapon Proficiency*); starting gear and Gold (`Starting Gear` in [character_creation.yaml](common/creatures/character_creation.yaml)). Still without a rule: weapon ranges (only the Bola has one); Alchemist's fire and Acid jar; applying a poison dose; breaking gear; carrying capacity; what a shop pays when you sell.

### Smaller slips in the data and documents

- [spells.yaml](common/abilities/spells.yaml): Sacred Flame, Fire and Harm write `fail: full`, which is not a Save Spec Effect. Harm writes `success: half` where the vocabulary is `halved`, so a saved Harm is negated instead of halved (`lib/routes/encounter_cast_resolution.rb` compares against `halved`). Trivial Charm's `fail: guidance_effect` names no Effect in `conditions_effect_names.yaml` and lays nothing. Charm's `hostile_penalty` is a field the engine does not read.
- "Saturation" is still used for magic toxicity: the `saturation` and `minimum_saturation` keys in `spells.yaml`, `Consumable Saturation` in `equipment_config.yaml`, the Feat "Saturation Resistance" (`feats.yaml`), "Saturation Gate" and `saturation_reducer` in [equipment_design.md](common/equipment/equipment_design.md), and Improved Healing in `talents.yaml` ("magical saturation", and also "spell level" and "Cantrips").
- [abilities_glossary.md](common/abilities/abilities_glossary.md) → *Channeling* sends "Channeled Ability" to the common glossary, which does not define it.
- [creatures_design.md](common/creatures/creatures_design.md) says the shipped Classes leave aligned saves empty (Sorcerer and Paragon set them) and that a Class has exactly two; *Get Max Hit Points* puts `HP Formula` in `creatures_config.yaml` (it is in `creatures_advancement.yaml`, as the Max HP formula in the same file says). [creatures_tests.md](common/creatures/creatures_tests.md) gives Arcane Trickster features at level 2; the catalog starts the Archetype at 3.
- Loot and encounter tables write quantities in d2, d3, d4, d5, d6, d8 and d16 (`loot_tables.yaml`, `random_encounter_tables.yaml`), and `Equipment::DiceExpression` and `Creatures::DiceExpression` accept any `NdM`. Settled above: every die is a d10.

## Data the book does not print

The chapters print their tables straight from the config and the catalogs with `{{table: …}}` and `{{chart: …}}` ([file_conventions.md](common/file_conventions.md) → *Paths and tables*, *Charts*). What is still missing:

- **Talents** not reached through a Class (`talents.yaml`, `modifier_abilities.yaml`, `stateful_abilities.yaml`), and the **NPC classes** (warrior, feral, serf, paragon), which the Class list leaves out.
- **Shops and loot tables** (`shops.yaml`, `loot_tables.yaml`) and the **random encounter tables**: the DM's pages explain how to roll them, and print none.
- **Anything that needs arithmetic.** `{{…}}` takes an integer offset and nothing else, so a product of two values, such as a Tier 2 potion's price, is described, not shown.
