# Rulebook Index

The chapters of the Crimson Steel rulebook — the book a table needs to play the game with real dice — and what that book still lacks. [domain_index.md](domain_index.md) lists the *concepts*; this lists the *book* assembled from them. How a chapter is written and marked up is in [common/file_conventions.md](common/file_conventions.md); how the site shows it is in [project/compendium.md](project/compendium.md).

## Chapters

Each chapter is the `@player` half of one concept's design document.

| # | Chapter | Concept folder | Covers |
|---|---|---|---|
| 1 | Magical Tier | `magical_tier` | The world's magic, Tier, magic toxicity, what each Attribute does. |
| 2 | Dice Resolution | `dice_resolution` | One Roll: dice, Target Number, Bonuses and Penalties, Rerolls, Nudges, the outcome. |
| 3 | Check Resolution | `check_resolution` | Several Rolls at once: opposed Checks, Ascendancy, Degree of Success. |
| 4 | Conditions | `conditions` | What persists: damage by Severity, healing, Mana, magic toxicity, Afflictions, effects, recovery, death. |
| 5 | Combat Maneuvers | `combat_maneuvers` | Special attacks made in place of a strike. |
| 6 | Feats | `feats` | Feat Slots from Race, Class and Skill ranks; what a Feat needs and does. |
| 7 | Characters | `creatures` | Making a character, Races, Classes and levels, Tier, ranks, Hit Points and Mana; NPCs and monsters for the DM. |
| 8 | Skills | `proficiencies` | Ranks to Prowess to dice, untrained use, saves and Martial, making and opposing a Skill Check. |
| 9 | Equipment | `equipment` | Money, weapons, armor, proficiency, magical items, consumables, prices; shops, loot and the loot economy for the DM. |
| 10 | Combat | `encounter` | Rounds and turns, Initiative, the Combat Pool, actions, attacking and defending, damage, being taken out. |
| 11 | Magic and Abilities | `abilities` | Reading and casting a Spell, areas, channeling, Rituals, Talents, Bonus Types. |
| 12 | Time and the Calendar | `timekeeping` | The Round, the calendar, keeping the clock. |
| 13 | The Map | `atlas` | Maps and grids, Tokens, Zones, fog of war. |
| 14 | The Chronicle | `chronicle` | The campaign record: Chapters, notes, who sees what, the Scene. |
| — | Spells, Classes, Glossary | catalogs | Reference lists the site builds from the catalogs. |

Chapters 7–14 were written in one pass on 2026-11-26 from the implementer rules, as chapters 5–12, and brought up to the rules of 2026-12-15. They have not been play-tested as prose.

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
| Ability scores | PHB 1 | 1 | ch. 1, ch. 7 | Written |
| Races | PHB 2 | 2 | ch. 7 | Written |
| Classes | PHB 3 | 3 | ch. 7, Class list | Written — Monk and Druid await approval |
| Prestige classes | DMG 6 | 11 | Archetypes, ch. 7, Class list | Written |
| Skills | PHB 4 | 4 | ch. 8 | Partly — one line per Skill; no per-Skill uses, no retry or time-taken rules |
| Feats | PHB 5 | 5 | ch. 6; Talents, ch. 11; Class list | Partly — Slots, lists and prerequisites written; the 71 Feats are not printed, only some effects are computed, weapon-group Feats wait on the groups |
| Alignment | PHB 6 | 7 | — | Not designed |
| Religion | PHB 6 | 3 | Deities and domains, ch. 7 | Written |
| Age, height, weight, languages | PHB 6 | 7 | — | Not designed |
| Wealth and money | PHB 7 | 6 | ch. 9; starting Gold, ch. 7 | Written — selling is left to the DM |
| Weapons, armor | PHB 7 | 6 | ch. 9 | Partly — proficiency and drawing ammunition written; no weapon ranges, ammunition is not counted |
| Goods and services, mounts, lodging | PHB 7 | 6 | Goods and starting gear, ch. 7, ch. 9 | Partly — no services, mounts or lodging |
| Carrying capacity | PHB 9 | 7 | — | Not designed |
| How combat works: round, initiative, surprise | PHB 8 | 8 | ch. 10 | Written |
| Attack, defence, damage, saves | PHB 8 | 8 | ch. 10 | Written |
| Actions in combat | PHB 8 | 8 | ch. 10 | Written |
| Injury and death, healing | PHB 8 | 8 | ch. 4, ch. 10 | Partly — Dying has no written rule, no way to stabilise |
| Movement, position and distance | PHB 8 | 8 | Speed (ch. 7), Move (ch. 10), ch. 13 | Partly — a Move has a cost and no distance |
| Cover, concealment, flanking | PHB 8 | 8 | Concealment and blindness, ch. 10 | Partly — no cover, no flanking |
| Special attacks: grapple, trip, disarm, charge, mounted | PHB 8 | 8 | ch. 5; held and Break Free, ch. 10 | Partly — Bull Rush and Steal designed, not built; no grapple, trip, charge or mounted rules |
| Delay and ready | PHB 8 | 8 | — | Not designed |
| Overland movement, travel | PHB 9 | 7 | "Traveling" phase named, ch. 10 | Not designed |
| Vision and light | PHB 9 | 7 | Light Level scale and abilities named, no rules | Not designed |
| Casting spells, spell descriptions | PHB 10 | 9 | ch. 11 | Written — no counterspelling, dispelling, or line of sight |
| Spell lists | PHB 11 | 10 | Spell list | Written — what is special about a Tier 4 or 5 version is left to the DM |

### The DM's side

| Topic | 3.5 | Pathfinder | Here | Status |
|---|---|---|---|---|
| Running the game, table rules | DMG 1 | 12, GMG 2 | "For the DM" sections, ch. 7, 9, 10, 11 | Not designed — no table rules |
| Adjudicating checks and difficulty | DMG 2 | 4 | ch. 8 | Partly — no table of typical modifiers |
| Experience and levelling | DMG 2 | 12, GMG 5 | Tier breakpoints, ch. 7 | Partly — the DM grants a level and the player takes it; nothing says how one is earned |
| Designing encounters, difficulty | DMG 3 | 12 | Tier guidance (ch. 1), random encounter tables (ch. 7) | Partly — no way to size a fight |
| Placing treasure, wealth by level | DMG 3 | 12 | Loot tables, shops, Loot Economy (ch. 9) | Partly — no guidance on how much |
| Dungeons, doors, traps | DMG 3 | 13 | — | Not designed |
| Wilderness, weather, getting lost | DMG 3 | 13 | — | Not designed |
| Environmental dangers | DMG 8 | 13 | Falling (ch. 10), acid (ch. 4) | Partly — no cold, heat, starvation, suffocation, drowning, darkness |
| NPC classes, creating NPCs | DMG 4 | 14 | ch. 7 | Written |
| NPC attitudes, social encounters | DMG 4 | 4 | Opposed Skills (ch. 8) | Partly |
| Campaigns and world-building | DMG 5 | GMG 6 | Calendar (ch. 12), record (ch. 14) | Not designed — campaign content, not common rules |
| Cohorts, familiars, mounts, animal companions | DMG 6 | 3 | Familiar Feat, text only (`feats.yaml`) | Not designed |
| Magic items: use, slots, kinds, buying | DMG 7 | 15 | ch. 9 | Written — nothing on selling; the Loot Economy is designed and not built |
| Creating magic items | DMG 7 | 15 | Rituals (ch. 11), Essence Shards (ch. 9) | Not designed |
| Condition summary | DMG 8 | appendix | ch. 4; catalog of named conditions | Partly — the named conditions and Afflictions are not printed |
| Monsters | Monster Manual | Bestiary | Monster Races (`creatures_race.yaml`), templates in campaign data | Partly — no bestiary; ch. 7 prints the playable Races only |
| Downtime | — | GMG 8 | "Downtime" phase named, ch. 10; Rituals, ch. 11 | Partly — time passes and Rituals are cast out of combat; no downtime activities |

## Rules to settle

Places where the documents, the config and the engine say different things, and rules a chapter had to leave out because nothing defines them. The chapters state the designed rule; in each case the text or the engine has to move. The list was drawn up on 2026-11-26 and every item re-checked against the engine on 2026-12-15: each now starts with **Settled**, **Partly** or **Open**, and names a section or a method, not a line. Places where two rules documents disagree with each other are in [project/open_items.md](project/open_items.md) → *Rules that disagree with each other*.

### Settled

Rulings given on 2026-11-26; what is still to do was re-checked on 2026-12-15. The book follows them.

- **Every Check needs a Degree of Success of the Default Success Threshold** — attacks, spell attacks and saves included — counted after subtracting the opposing Rolls. *Still to do:* not done for attacks, spell attacks and saves — the engine still applies damage, and fails a save, on any net Success (item 1). The DM tablet's group checks, added since, do use the threshold.
- **One shared book.** There is no DM-only text; what the DM needs sits in sections headed "For the DM — …". A players-only manual may be cut from it later.
- **Every die is a d10**, and a percentage is rolled on two of them. *Still to do:* not done. [loot_tables.yaml](common/equipment/loot_tables.yaml) (30 expressions) and [random_encounter_tables.yaml](common/creatures/random_encounter_tables.yaml) (23) still write their quantities in d2, d3, d4, d6, d8 and d16, and `Equipment::DiceExpression` and `Creatures::DiceExpression` roll whatever die is written.
- **Catalog data is printed live**, with `{{table: …}}` — see [common/file_conventions.md](common/file_conventions.md) → *Paths and tables*.

### Resolution

1. **The engine hits on any net Success.** **Open.** The documents state the ruling ([encounter_design.md](common/encounter/encounter_design.md) → *Making an attack*, *Defensive Actions*; [check_resolution_design.md](common/check_resolution/check_resolution_design.md) → *From Degree of Success to Check Outcome*). In combat the engine does not: `Encounter::State#resolve_attack_payload` applies damage when `net.positive?`, `Encounter::Cast.resolve_save` fails the save the same way, `Encounter::State#cast_attack_target` hits the same way, and [encounter_tests.md](common/encounter/encounter_tests.md) → *Resolve Attack payload* still reads "applies damage when the net DoS is positive". Only the group checks (`group_check_outcome`, `group_check_matches`) read `Default Success Threshold`.
2. **Should more training ever make a Check worse?** **Open.** Each new point of Competency still resets the Dice Cap to its minimum (`DiceResolution.translate_prowess`; [proficiencies_design.md](common/proficiencies/proficiencies_design.md) → *From Prowess to dice* presents it as a trade). Rolling the full Dice Cap, average net Successes fall at every reset — at the shipped values, 3.0 at Prowess 4 and 2.4 at Prowess 5. In a fight the cheaper dice make up for it; outside a fight nothing does. No ruling was found.
3. **Is Set-Value Spend in the game?** **Open.** It is still designed ([encounter_design.md](common/encounter/encounter_design.md) → *Set-Value Spend translation*), tested ([encounter_tests.md](common/encounter/encounter_tests.md) → *Set-Value Spend*) and coded (`Encounter::State#set_value_spend`), but nothing calls it, `Set Value Spend Ratio` is still marked `#DELETE ME` in `encounter_config.yaml`, and Dice Resolution has no "Preroll" — not in its glossary, its Roll fields or its code. No chapter mentions it.

### Characters

4. **What Tier is a new character?** **Settled.** Tier 1: `CharacterCreation.creation_tier` reads the `player_character` `Tier Breakpoints` for level 1, and [project/player_creation.md](project/player_creation.md) says so. Left over, all stale: the unused constant `CharacterCreation::CREATION_TIER = 0`, its comment, and the header of `character_creation.yaml` ("level-1 (Tier 0)").
5. **May one Attribute be picked twice as a chosen bonus at the same Tier?** **Settled** (author, 2026-12-11). Yes, and the second pick gains half: `Repeated Chosen Bonus Divisor` in `creatures_config.yaml`, `Creatures::Config.chosen_bonuses`, [creatures_design.md](common/creatures/creatures_design.md) → *Effective Attribute Computation* and *Tier Attribute Advancement Validation*.
6. **At what level is an Archetype taken?** **Partly.** Settled: at `Archetype Level` (3, `creatures_config.yaml`), with a level, and it must be taken when the Class offers `Archetype Required Count` or more ([creatures_design.md](common/creatures/creatures_design.md) → *Level Up*; `Creatures::LevelUp`). Open: `ranger` still has no features of its own ([project/pending_approval.md](project/pending_approval.md) → *Druid*), and a character already at the Archetype Level cannot take one without a level ([project/open_items.md](project/open_items.md) → *Level up*).
7. **Is the Skill Pick Budget per Class Level or fixed?** **Settled.** Fixed for the Class; it rises only with Intelligence, and Level Up then trains one Skill for each point it rose. A further Class trains what the `Multiclass Skill Pick Formula` counts ([creatures_design.md](common/creatures/creatures_design.md) → *Level Up*; `Creatures::LevelUp.skill_budget`). Left over: the comment above `Skill Pick Formula` in `creatures_config.yaml` still says "per-Class-Level".
8. **Ability bonuses to Speed, Hit Points and Mana are not applied.** **Open.** `Creatures::Accessor#aggregated_modifiers` still returns an empty list, so a Barbarian's Fast Movement adds no Speed (30 with it), and the spell Expeditious Retreat adds none either. No ability in the catalogs targets `hp_bonus` or `mana_bonus` today. Only the Feat Fleet of Foot changes Speed, through `Feats.speed`.
9. **Two config keys are out of step with the engine.** **Open.** `Proficiency Advancement Rates` is printed in chapter 7 and on the sheet (`SheetMath.rate_text`), but the rates that count are hard-coded in `Proficiencies::Ranks.apply_rate`. `Default Base Speed` is cited by [creatures_design.md](common/creatures/creatures_design.md) → *Get Speed* and is still missing from `creatures_config.yaml`; `Creatures::Accessor#speed` falls back to 30.
10. **Spells that are never granted.** **Open.** `Creatures::Accessor#granted_abilities` adds a Class's picked spells only behind the abilities in `SPELLCASTING_ABILITIES`. `bloodrager_spellcasting` is not one of them, so a Bloodrager's picks are stored and never granted; and nothing reads `spell_selection.mode: auto`, so a Druid is granted no Nature spell. The Druid is awaiting a merge ([project/pending_approval.md](project/pending_approval.md) → *Druid*).
11. **Which domains may a Cleric choose?** **Partly.** Settled: two, any domain not anathema to the deity; Channel Divinity only for the deity's own (`deities.yaml` header; [creatures_design.md](common/creatures/creatures_design.md) → *Level Up*; `Creatures::LevelUp`, `PlayerCreation`). Open: the DM's New Character save (`CharacterCreation.build_choices`), `Creatures.set_class_choices` and the data loader accept an anathema domain, and *Class Entry* in the design still says "up to three domains".
12. **Class abilities that are named but not defined.** **Partly.** Every ability in a live Class's `ability_progression` now has an entry; `casting_feat` is a Feat Grant ([feat_lists.yaml](common/feats/feat_lists.yaml)), and the "background skill" is `Optional Skill` in `character_creation.yaml`. Open: the Monk is out of the catalog until approved, its `stunning_strike` and `ki_pool` still unwritten ([project/pending_approval.md](project/pending_approval.md) → *Monk*), and [abilities_tests.md](common/abilities/abilities_tests.md) still cites `ki_pool`.
13. **Do item bonuses change the Effective Attribute?** **Open.** No, says [creatures_design.md](common/creatures/creatures_design.md) → *Cross-domain interactions* and *Effective Attribute Computation*; yes, does the engine (`Creatures::Accessor#effective_attributes` adds `CreatureModifiers.attribute_bonus`, Feats and Conditions), and [proficiencies_design.md](common/proficiencies/proficiencies_design.md) and [equipment_design.md](common/equipment/equipment_design.md) → *Attribute and save items* agree with the engine. Chapters 7 and 8 follow the engine.
14. **Random encounter rows.** **Open.** Four row kinds are designed ([creatures_design.md](common/creatures/creatures_design.md) → *Random Encounter Row*); `Creatures::RandomEncounter.roll_random_encounter` rolls three — Guaranteed, Chance and gated Chance — and a row with `options` spawns nothing, without an error. No shipped table uses the fourth.

### Combat

15. **Which Attribute drives Martial?** **Open.** Dexterity, by [skills.yaml](common/proficiencies/skills.yaml) (`martial`) and [creatures_design.md](common/creatures/creatures_design.md) → *Ranks Computation*. The engine overrides it: Strength for a melee attack and for the target's Parry and Block, Dexterity for a ranged attack (`weapon_roll_inputs` and `attack_builder_blob` in `lib/routes/encounter_attack_ui.rb`, `build_cast_blob` in `lib/routes/encounter_cast_ui.rb`, `CreatureSheet.actions`). [encounter_design.md](common/encounter/encounter_design.md) → *Defensive Actions* names no Attribute, and no ruling records the Strength override.
16. **Fewest dice on an attack.** **Settled.** An attack is a Main Action and never rolls fewer than `Main Action Minimum` (4): the Attack builder offers that count up to the Dice Cap (`attack_builder_blob`), and so does the phone (`api_turn_options` in `lib/routes/api.rb`). The documents agree: [encounter_glossary.md](common/encounter/encounter_glossary.md) → *Light Attack*, and [encounter_design.md](common/encounter/encounter_design.md) → *Attack / Cast / Use Item* → *Light and Heavy*. A Defensive Action starts at `Reaction Action Minimum` (2).
17. **Two Main Actions per turn.** **Partly.** The documents now say what the engine does: the count is tracked for the DM and not enforced ([encounter_design.md](common/encounter/encounter_design.md) → *Combatant*, `main_actions_remaining`; `Encounter::State#spend_main_action`). Built since: the full round attack (`weapon_attacks_only`) and the fewer Main Actions of stunned and distracted (`main_actions_for`). Still nothing refuses a third Main Action; only *Maintain Long Cast* and the phone's conjured-weapon strike ask for one.
18. **Shock never shrinks the Combat Pool.** **Open.** `Conditions::Instance#consume_shock` is called only when the DM clears the badge (`Encounter::State#clear_counter`). *Start Turn* refills the whole pool (`begin_turn_for`), and the turn upkeep has no Shock step ([encounter_design.md](common/encounter/encounter_design.md) → *Conditions on a turn* → *Turn upkeep*), though [conditions_design.md](common/conditions/conditions_design.md) → *Consume Shock* expects the caller to subtract it. Cold damage and Merciful weapons still add Shock.
19. **The Acid Counter never ticks.** **Open.** `Conditions::Instance#resolve_acid_turn_start` still has no caller: `Encounter::State#turn_start_upkeep` runs expiry, Burning, lingering Areas and Regeneration only. Acid deals its Moderate damage and adds the same amount to the counter (`Encounter::State#apply_damage`; [encounter_design.md](common/encounter/encounter_design.md) → *Severity Calculation*, step 5), which then sits as a "Pain" badge until the DM clears it. Chapter 4's "rather than dealing damage immediately" is still to reconcile.
20. **Electricity against metal armor does nothing.** **Open.** `Encounter::Severity.compute` has no branch for `bonus_successes_from`, and `condition_met?` answers no to `target_has_metal_armor`. Equipment now marks each Armor as metal (`Equipment::Details`, `is_metal_armor`), and nothing in Combat reads it. `Metal Armor Categories` in [encounter_config.yaml](common/encounter/encounter_config.yaml) is a second definition, also unread (`Encounter::Config.metal_armor_categories` has no caller).
21. **Concentration saves are never rolled.** **Open.** No caller passes `save_resolver` to `Encounter::State#apply_damage`, so every save passes, and `trigger_concentration_saves` skips a timed channel other than Spiritual Weapon. The author has put it off ([project/open_items.md](project/open_items.md) → *Concentration broken by damage*). Built since: a caster who cannot act loses every channel and Long Cast ([encounter_design.md](common/encounter/encounter_design.md) → *Concentration enforcement* → *Cannot act*). The save's dice and Combat Pool cost are still unstated ([abilities_design.md](common/abilities/abilities_design.md) → *Concentration checks*).
22. **Hidden.** **Open.** Still design text only: [encounter_glossary.md](common/encounter/encounter_glossary.md) → *Hidden*, and [encounter_design.md](common/encounter/encounter_design.md) → *Owned by the encounter domain* gives a Hidden attacker the Unaware Bonus. `Encounter::State#unaware?` reads the first Round and nothing else. Built beside it: `partial_concealment`, `full_concealment` and `blind`, laid by the DM, reroll an attack's Aces or its Successes (*Conditions on a turn* → *Rerolls from Conditions*).
23. **May an Unaware Creature defend?** **Partly.** In practice no: every Combat Pool starts empty and refills on the first turn ([encounter_design.md](common/encounter/encounter_design.md) → *Start Combat*; `Encounter::State#start_combat`), so it can pay for no Dodge, Block or Parry. Still unstated: whether its Reactions are closed. `creature_can_react?` ignores Unaware, a free defense (Ring of Parry) is offered, and `attack_builder_blob` drops the Unaware Bonus on any declared defense. Danger Sense and Better Lucky Than Good still say "even when unaware" ([talents.yaml](common/abilities/talents.yaml)).
24. **When do Luck Points clear?** **Settled.** At the start of the holder's next turn — or when that turn comes round, for the Dead. [encounter_design.md](common/encounter/encounter_design.md) → *Combatant* (`luck_points`) and *Per-turn / per-round cleanup* → *Apply Per-Turn Setup* agree, and `Encounter::State#apply_per_turn_setup` does it (`spec/encounter/luck_pool_turn_spec.rb`). DM Luck Points clear at *End Combat*.
25. **Initiative Insight above 1.** **Open.** [encounter_design.md](common/encounter/encounter_design.md) → *Initiative Insight* still ends "Magnitudes greater than 1 repeat the operation". `Encounter::Initiative.apply_insight` makes one shift of the whole amount, as [encounter_tests.md](common/encounter/encounter_tests.md) and `spec/encounter/combat_mode_spec.rb` expect. The same document lists the repeated form as unresolved (*Unassigned* → *Initiative reroll edge cases*).
26. **Falling.** **Open.** `Encounter::State#apply_falling_damage` applies the damage and no Bleed, though [encounter_design.md](common/encounter/encounter_design.md) → *Apply Falling Damage*, step 5, gives one. Nothing calls the method: no route, no button, no spec. Whether Damage Reduction applies to a fall is still not stated; the method subtracts none.
27. **Dying.** **Partly.** Its turn is no longer skipped: *Advance Turn* passes over the Dead alone, and *Start Turn* or *Automate Turn* rolls a Dying Creature's Affliction Saves and runs its upkeep, so Bleeding resolves ([encounter_design.md](common/encounter/encounter_design.md) → *Conditions on a turn*). Still missing: the threshold is written only in `Conditions::Instance#dying?` ("first-pass interpretation") — [conditions_design.md](common/conditions/conditions_design.md) has *Dead?* and no *Dying?* — and nothing says how a Dying Creature stabilises or recovers.
28. **How far does a Move take you?** **Open.** A Move is a Main Action costing `Move Cost` (4) dice, refused while held, frozen or pinned ([encounter_design.md](common/encounter/encounter_design.md) → *Can Move?*; `Encounter::State#apply_move`). It still has no distance: nothing reads Speed, so hampered's half speed is on the sheet only ([project/open_items.md](project/open_items.md) → *Engine*). Small Step is in [encounter_glossary.md](common/encounter/encounter_glossary.md) and nowhere in the engine.
29. **Not designed at all** — **Partly.** Now ruled: concealment and blindness, as Conditions that reroll attacks ([encounter_design.md](common/encounter/encounter_design.md) → *Conditions on a turn* → *Rerolls from Conditions*); attacking a prone, held or pinned target and breaking a hold (*Defensive Actions* → *Attacks against a Condition*; *Break Free*); disarming, as Steal's knock, and a charge bonus for Bull Rush alone ([combat_maneuvers_design.md](common/combat_maneuvers/combat_maneuvers_design.md), neither built); which weapons may be held together (`EquipRules`, [project/android_app.md](project/android_app.md) → *Equip rules*). Still no rule: delaying and readying; cover; flanking; reach, weapon range and range penalties; charging in general; starting a grapple; tripping, outside the Trip Feat; attacking with two weapons, outside the Duel Wielding Feat; attacks of opportunity; standing up from prone; mounted combat; size in combat; difficult terrain and diagonal movement; Travel and Downtime, which are Phase names only (*Set Phase*). [feats.yaml](common/feats/feats.yaml) already cites attacks of opportunity, reach, grapple checks and the 5-foot step.

### Magic

30. **What does a cast cost?** **Settled.** Its dice and nothing else: the casting Speed is always 0 (`build_cast_blob`). A rolled cast commits from the Action Minimum of its Spell's action (Main 4, Bonus 2, Reaction 2) up to the casting Skill's Dice Cap; a cast with no Roll costs that minimum; a Potion or Scroll is a Main Action ([encounter_design.md](common/encounter/encounter_design.md) → *Attack / Cast / Use Item* → *A Spell's action*; `Encounter::Special.action_cost`, `castable_descriptor`). Stale: [turn_action_stub.md](common/ui/turn_action_stub.md) still calls Speed "the spell's casting time".
31. **"Rank" means two things.** **Partly.** For a Spell, `rank` is now ranks in the casting Skill everywhere, durations included (`Encounter::State#cast_rank`, `Encounter::Duration`; [encounter_design.md](common/encounter/encounter_design.md) → *Spell Tier in a Formula*; [abilities_glossary.md](common/abilities/abilities_glossary.md) → *Ability Rank*). For a Talent, `Encounter::State#special_formula_binds` binds `rank` to the level of the Class that gave it, which the glossary does not say. Turn Undead (`1+rank` targets, `rank` turns) is the one Talent that writes it.
32. **Halving.** **Open.** [abilities_design.md](common/abilities/abilities_design.md) → *Save Spec* → *Halved Effect* still drops a rounding remainder one Severity; `Encounter::Cast.halve_severity_map` floors each Severity and discards the remainder, and `spec/encounter/cast_spec.rb` holds it there. The gap is narrower than it was: most Spells now deal one amount (`Encounter::Cast.halve_amount`), where both agree. It shows only for damage listed by Severity (Harm).
33. **Fumbled saves.** **Settled.** Built: a fumbled save lays the Spell's `fumble` outcome in place of `fail` (`Encounter::Cast.save_fumbled?`, `Encounter::State#cast_save_target`). The Degree of Failure is the net of the Check: the casting Roll's Successes less the save's ([abilities_design.md](common/abilities/abilities_design.md) → *Conditional saves*; `spec/encounter/save_conditions_spec.rb`, `spec/encounter/cast_spec.rb`).
34. **Reaction Spells.** **Settled.** A Reaction Spell starts at `Reaction Action Minimum` (2), spends no Main Action, and may be cast on any turn, the caster's own included ([encounter_design.md](common/encounter/encounter_design.md) → *Attack / Cast / Use Item* → *A Reaction Spell*; `Encounter::Special.action_cost`; `spec/encounter/reaction_spell_spec.rb`). Left to the DM: what the Spell reacts to. Nothing counts how many Reactions a Creature has made.
35. **Long Casts.** **Settled.** Built ([encounter_design.md](common/encounter/encounter_design.md) → *Long Cast*; `Encounter::State#begin_long_cast`, `#maintain_long_cast`, `#finish_long_cast`; `spec/encounter/long_cast_spec.rb`). Beginning is a Main Action: the Mana is paid, no dice are rolled. Each turn between takes every Main Action to maintain. Finishing is a Main Action with the check's dice. Still open: damage does not interrupt one (item 21), and what a Saving Throw does to a Long Cast (*Saving Throws*).
36. **Spell attacks get no Flatfooted, Unaware or Helpless advantage.** **Settled** by ruling (author, 2026-12-10). A Spell with an attack roll gains the Helpless Bonus and the modifiers of *Attacks against a Condition* (prone, held). Flatfooted and Unaware stay with weapon attacks. A Spell answered by a Saving Throw is not an attack and gains none ([encounter_design.md](common/encounter/encounter_design.md) → *Defensive Actions*; `build_cast_blob`; `spec/encounter/attacks_against_spec.rb`).
37. **Who takes the magic toxicity of a Spell, and does a Spell add any?** **Settled.** Each target takes it, never the caster: the Spell's own amount (Heal, Harm, Recharge, Restoration, Surgery) plus a Potion's, less the target's resistance. A helpful Spell refused by a target above its threshold lays no Effects there (`Encounter::State#cast_toxicity`, `set_cast_toxicity!`; [encounter_design.md](common/encounter/encounter_design.md) → *Attack / Cast / Use Item*; [equipment_design.md](common/equipment/equipment_design.md) → *Item-Form Toxicity*; `spec/encounter/cast_toxicity_spec.rb`).
38. **Unsettling Words.** **Settled.** Luck is applied by rule, never to a die of the player's choice (author, 2026-12-08; [project/spell_rework_context.md](project/spell_rework_context.md)). [talents.yaml](common/abilities/talents.yaml) → *Unsettling Words* now reads "Aces first, then other successes", which is a negative Reroll. Stale: the sample creature text in `lib/status/sample_creatures.rb` still says to pick a die.
39. **May the caster choose among a Spell's casting Skills?** **Settled.** No. A Class's Spell is cast with the Class's one casting Skill. Only a Bard picks, among its Perform Skills, with the best as the default. Any other Spell (an Item's, a spell-like ability) uses the best of the Spell's own Skills ([creatures_design.md](common/creatures/creatures_design.md) → *Casting Skill*; `cast_skill_for`, `cast_skill_choices`, `best_item_skill`; `spec/class_casting_skill_spec.rb`, `spec/encounter/item_cast_skills_spec.rb`).
40. **Not designed at all.** **Partly.** Ruled since: who may perform a Ritual, and with which Skill ([abilities_design.md](common/abilities/abilities_design.md) → *Rituals*; `POST /api/downtime/ritual`); the highest Spell Tier a caster may learn ([creatures_design.md](common/creatures/creatures_design.md) → *Study Spells*; `Creatures::SpellPoints.max_tier`); verbal components (*Spell components*; the engine lets a `silenced` caster cast). Still without a rule: what a save for entering or ending a turn in a lingering Area is rolled against; how a Spell gets into a Ritual book; a Tier cap on casting from an Item; counterspelling and dispelling; line of sight.

### Conditions

41. **Bleeding's Potency decay.** **Open.** [conditions_design.md](common/conditions/conditions_design.md) → *Worked example — Bleeding ticks down* still assumes a decay of 0 and ends at Potency 1. `Default Potency Decay` is `tier` in the config, and the engine (`Conditions::Instance`) and [conditions_tests.md](common/conditions/conditions_tests.md) follow it: the same Tier 2 Creature ends at Potency 0.

### Equipment

42. **What does a magical weapon's Tier add?** **Partly.** The weapon is settled: +X Guidance on the attack Roll, +X damage, and X free extra dice ([equipment_design.md](common/equipment/equipment_design.md) → *Enhancement and Enchantment*; `attack_weapons`, `enchant_dice`, `apply_enchantment_damage`; `spec/encounter/enchant_dice_builder_spec.rb`). *Reconcile Loadout* still describes the bonus as a posted Active Effect. A shield's Tier still adds nothing to a Block: it raises Hardness and the price only.
43. **When is a helpful potion refused?** **Partly.** In play a Potion or Scroll is a cast: refused strictly above the threshold, and a refused target takes none of its Effects, a Ward included (`Conditions::Instance#apply_magic_toxicity`; [conditions_design.md](common/conditions/conditions_design.md) → *Magic Toxicity Update*). [equipment_design.md](common/equipment/equipment_design.md) → *Consume Item* and `Equipment::Consumption#saturation_gated?` still say at or above, and let a Ward through. Nothing in `lib/` calls `consume_item`.
44. **Oils.** **Open.** An Oil cannot be used in a fight: `consumable_spell_items` offers Potions and Scrolls only, though `enrich_cast_payload!` would add an Oil's magic toxicity. Out of combat an Oil is used up with no effect (`lib/routes/downtime_api.rb`). The documents disagree on what an Oil is: thrown or applied to a target ([equipment_design.md](common/equipment/equipment_design.md) → *Item Forms*), or applied to an object over a minute (`Item Forms` in [abilities_config.yaml](common/abilities/abilities_config.yaml)).
45. **Elemental Resistance.** **Open.** The Armor Property carries `damage_resistance` ([equipment_config.yaml](common/equipment/equipment_config.yaml) → `Armor Properties`; [equipment_design.md](common/equipment/equipment_design.md) → *Property Effects*), and nothing in `lib/` reads it.
46. **Scroll and Tier 0 prices.** **Open.** [equipment_design.md](common/equipment/equipment_design.md) → *Item Forms* still says the price by form "is not yet defined". The shop's rule lives in code only: a Scroll is half the Potion price, and a Tier 0 spell item is half the Tier 1 price (`StoreSpellItems`, `SCROLL_FACTOR` and `full_consumable_price`). By `Equipment::Pricing.tier_surcharge` a Tier 0 Wand has no surcharge at all.
47. **Random magical armor.** **Open.** `Equipment::Magical#category_admitted?` still treats `all_armor` and `all_body` as the same; [equipment_design.md](common/equipment/equipment_design.md) → *Magical Item generation filter* reads them literally, which keeps body-armor Properties such as Fortification off shields. No shipped loot table can show the difference: the only constraint they use is `all_body`.
48. **Block needs a shield.** **Partly.** The glossary, the equipment chapter and both builders agree (`has_shield`, `equipped_shield?`). The table in [encounter_design.md](common/encounter/encounter_design.md) → *Defensive Actions* still lists no requirement, and `Encounter::Attack.defense_eligible?` does not check it. Paying from the Party's purse after your own is in the Money text and in `charge_pc_then_party`, and now covers Ritual gold; [equipment_design.md](common/equipment/equipment_design.md) → *Debit Wealth* does not state it.
49. **Catalog duplicates.** **Open.** [equipment_config.yaml](common/equipment/equipment_config.yaml) → `Weapons` still lists "Short bow" (50) and "Shortbow" (25), and "Great axe" (50) and "Greataxe" (20). Arrow is now `used_by` Longbow and Shortbow, and still not "Short bow".
50. **Not designed at all.** **Partly.** Ruled since: one item per Slot, hands and two rings (`EquipRules.blockers`; [project/android_app.md](project/android_app.md) → *Equip rules* — not yet in the common design, and a shield takes no hand); ammunition ([encounter_design.md](common/encounter/encounter_design.md) → *Draw*; the Stack is not counted down); proficiency ([equipment_design.md](common/equipment/equipment_design.md) → *Armor and Weapon Proficiency*); starting gear and Gold (`Starting Gear` in [character_creation.yaml](common/creatures/character_creation.yaml)). Still without a rule: weapon ranges (only the Bola has one); Alchemist's fire and Acid jar; applying a poison dose; breaking gear; carrying capacity; what a shop pays when you sell.

### Smaller slips in the data and documents

- [spells.yaml](common/abilities/spells.yaml): Sacred Flame, Fire and Harm write `fail: full`, which is not a Save Spec Effect. Harm writes `success: half` where the vocabulary is `halved`, so a saved Harm is negated instead of halved (`lib/routes/encounter_cast_resolution.rb` compares against `halved`). Trivial Charm's `fail: guidance_effect` names no Effect in `conditions_effect_names.yaml` and lays nothing. Charm's `hostile_penalty` is a field the engine does not read.
- "Saturation" is still used for magic toxicity: the `saturation` and `minimum_saturation` keys in `spells.yaml`, `Consumable Saturation` in `equipment_config.yaml`, the Feat "Saturation Resistance" (`feats.yaml`), "Saturation Gate" and `saturation_reducer` in [equipment_design.md](common/equipment/equipment_design.md), and Improved Healing in `talents.yaml` ("magical saturation", and also "spell level" and "Cantrips").
- [abilities_glossary.md](common/abilities/abilities_glossary.md) → *Channeling* sends "Channeled Ability" to the common glossary, which does not define it.
- [creatures_design.md](common/creatures/creatures_design.md) says the shipped Classes leave aligned saves empty (Sorcerer and Paragon set them) and that a Class has exactly two; *Get Max Hit Points* puts `HP Formula` in `creatures_config.yaml` (it is in `creatures_advancement.yaml`, as the Max HP formula in the same file says). [creatures_tests.md](common/creatures/creatures_tests.md) gives Arcane Trickster features at level 2; the catalog starts the Archetype at 3.
- Loot and encounter tables write quantities in d2, d3, d4, d5, d6, d8 and d16 (`loot_tables.yaml`, `random_encounter_tables.yaml`), and `Equipment::DiceExpression` and `Creatures::DiceExpression` accept any `NdM`. Settled above: every die is a d10.

## Data the book does not print

Chapters 7–12 print their tables straight from the config and the catalogs with `{{table: …}}` ([file_conventions.md](common/file_conventions.md) → *Paths and tables*). Chapters 1–6, 13 and 14 print none. What is still missing:

- **Chapter 4's tables** — the Afflictions (8 in `conditions_afflictions.yaml`), the named conditions such as blind, prone and shaken (46 in `conditions_effect_names.yaml`; 7 still have no description), and the Natural Recovery rates (`Heal Rate`, whose nested shape suits the directive poorly).
- **Chapter 6's Feats** — 71 in `feats.yaml` and the lists in `feat_lists.yaml`. The chapter prints neither, and there is no Feats reference page beside the Spell list and the Class list.
- **Talents** not reached through a Class (`talents.yaml`, `modifier_abilities.yaml`, `stateful_abilities.yaml`), and the **NPC classes** (warrior, feral, serf, paragon), which the Class list leaves out. Archetypes are now listed on their base Class's page.
- **Shops and loot tables** (`shops.yaml`, `loot_tables.yaml`) and the **random encounter tables** — chapters 7 and 9 explain how to roll them, and print none. Their nested rows do not fit the directive.
- **Anything that needs arithmetic.** `{{…}}` takes an integer offset and nothing else, so a product of two values — a Tier 2 potion's price, the ranks a Class Level is worth — is described, not shown.

## Review notes on chapters 1–4

Written on 2026-11-26 and not re-checked since; the chapter numbers are today's.

Read against the config, the catalogs and the engine. **Wrong** contradicts them; **Missing** is something a table needs and the chapter does not say; **Wording** reads as a description of the software rather than a rule.

### 1 — Magical Tier

- **Missing.** Wisdom is credited with Initiative only. It also sets the Combat Pool (`Combat Pool Attribute`), the largest number a fighter has.
- **Missing.** Tier is "0 to 6"; Creatures stop at 5 (`Tiers`). Say that 6 is for gods and has no statistics.
- **Wrong.** Strength "defines … carrying capacity". No carrying rule exists.
- Dexterity "defines attack accuracy with physical weapons". The engine rolls melee attacks on Strength — *Rules to settle* 15.
- See *Rules to settle* 37 for what adds magic toxicity.

### 2 — Dice Resolution

- **Missing.** The chapter never says where a Roll's Dice Count comes from. It needs one line pointing at chapter 8.
- **Missing.** Two of the four Rerolls are implementer-only: rerolling Critical Successes (the `blurred` condition) and rerolling 1s (Halfling Luck).
- **Missing.** Which Rolls "ignore Failures"? The extra dice of a magical weapon do; the chapter names none.
- **Wrong.** The examples use "Skill" and "Equipment" Bonus Types. Neither is in the `Bonus Types List` (Competency, Circumstance, Morale, Guidance, Inherent, Ascendancy, Racial, Luck), and the list itself appears in no chapter before 11.
- **Wording.** A Reroll and a Nudge pick their dice by rule. At a table the roller applies that rule by hand; the text should say so. "The interface renders them like this" names an interface, which [file_conventions.md](common/file_conventions.md) rules out.
- **Wording.** The scoring example shows a 10 as the Critical Success; Die Size is config.

### 3 — Check Resolution

- **Wrong.** The same Bonus Type names: "Skill", "Equipment", "Armor".
- **Missing.** Area effects. One casting Roll is netted against each caught Creature's save separately (the Spread Check); only the implementer half says so. Chapter 11 now covers it from the caster's side.
- **Wording.** "Ordering-only Checks" describes an entry point and a "sorted permutation". The table rule is: sort each Roll high to low and compare die by die. Chapter 10 spells it out for Initiative.
- **Wording.** The Ascendancy passage carries builder language ("a combat builder injects a +0 Inherent Penalty").
- See *Rules to settle* 1.

### 4 — Conditions

- **Wrong.** The Bleeding worked example — *Rules to settle* 41.
- **Wrong.** Bardic Inspiration is given as a source of Temporary Hit Points and of a "+2 Skill Bonus"; it grants Luck. Prone is given as a "−1 Penalty"; the catalog makes it ±2 on attacks against the prone Creature.
- **Missing.** Dying. The engine treats a Creature whose damage has reached its Hit Points, but not yet the death threshold, as Dying: it cannot act and is Helpless (`Conditions::Instance#dying?`, which notes the rule is "pending a formal Dying spec"). The chapter goes straight to Dead. Chapter 8 describes it; chapter 4 should own it.
- **Missing.** Current Hit Points are never defined for the reader: maximum Hit Points less all damage, of every Severity.
- **Missing.** The named conditions and the fatigue track (winded, tired, exhausted, then unconscious).
- **Wording.** Several passages describe stored fields and calls rather than rules: `mana_spent`, "Apply Mana Cost", "Set Mana Spent", "every call to apply Toxicity comes tagged", "Source ID", "the Consume Shock call takes a cap", `recovery_ticks`.
- **Wording.** A heal "cascades down to the next-worse Severity". It flows from Major to Moderate to Minor — to the next *less* severe.
