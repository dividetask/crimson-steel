# Developer's Guide

The Player's Manual (chapters 1–13 of the [rulebook](../rulebook_index.md)) states the rules. This guide holds what the code needs besides: where a value lives, the order things are computed in, what the server and the app each do, and which rules have no code yet.

## How it fits together

| Piece | Does |
| --- | --- |
| Server (`app.rb`, `lib/`) | Holds the rules and the campaign. Computes every dice count, TN and starting value. |
| App (`android/`) | Shows the server's values, throws the dice and scores them. Gets its rule values from `/api/hello`. |
| Website (`views/`, `public/js/`) | The DM's. A player's browser reaches the Status page only (`lib/routes/devices.rb`). |

### Where values live

| Kind | Where | Note |
| --- | --- | --- |
| Rule values and catalogs | `docs/common/<concept>/*.yaml` | Read once: restart after a change. `public/js/configData.js` is rewritten at start; never edit it. |
| Campaign | `data/`, or `CRIMSON_DATA_DIR` | Written on each change. One-time changes go in `lib/data_migrations.rb`. |
| Memory only | Actions in progress, history, check requests, player requests, turn undo | Lost on restart. |

### Who is asking

- `dm?` (`lib/helpers.rb`) is true for the server's own machine (`REMOTE_ADDR`) and for the DM device. Never use `request.ip`, which trusts a header the caller can set.
- `assigned_character_id` is the character a request acts for.
- `Encounter::Visibility` removes what players may not see. Send nothing to a player's tablet that it should hide.

### How a change reaches the app

- Change the game only through a POST. Each successful POST bumps `ChangeFeed` (`lib/routes/live_events.rb`). A POST that changes nothing sets `@reads_only`.
- `GET /api/events` only says that something changed; the app then fetches again. It also refreshes every 30 seconds.

### Finding a rule

- The `@implementation` half of a concept's design document is the contract. `docs/project/` wins over `docs/common/`.
- `{{Key}}` and `{{file.yaml > path}}` print live values in the documents (`lib/common_docs.rb`). Never write the number itself.

## Dice and checks

| Step | Ruby (the app) | JavaScript (the website) |
| --- | --- | --- |
| TN, starting value, stacking, ascendancy | `lib/dice_resolution.rb` | `tnComputation.js`, `ascendancy.js` |
| Bonuses crossing between rolls | `ServerBuilder#propagate` | `propagation.js` |
| Prowess to dice cap and bonus | `lib/proficiencies/compute.rb` | `prowess.js` |
| Rerolls and scoring | `ActionFlow.apply_rerolls`, `.dois` | `reroll.js`, `scoring.js` |

Change the Ruby and the JavaScript together. The app itself only rerolls and scores (`DiceRules.kt`). The values are in `dice_resolution_config.yaml`.

The code calls the primary roller's side `supporting` and the hindering side `opposing`.

### Order for one roll

1. Add the bonuses and penalties that cross from the other side.
2. A circumstance set by the DM replaces every circumstance entry.
3. Derive ascendancy.
4. For each bonus type, keep the highest bonus and the largest penalty, then add everything up.
5. TN = base TN − sum, held to its limits. What is over the limit becomes the starting value: starting successes or starting flops.
6. Throw, then apply the DM's fudge.
7. Reroll. A die rerolls once.
8. Score.

### Edge cases

- Ascendancy is derived only when the roll carries an inherent entry of 0 or less. Send a tier 0 opponent as `['Inherent', 0]`, not as nothing.
- `no_propagate` keeps a bonus type on its own roll (a dodge's competency). Ascendancy never crosses.
- `primary: true` or `false` on a roll decides whether it keeps its starting value. A weapon's extra dice never do.
- `failure_modifier: 0` ignores flops, and that roll cannot fumble.
- Negative prowess rounds down: −1 gives a −1 penalty.

### Who throws

| Roll | Path | The server |
| --- | --- | --- |
| Action | `GET /api/prompts`, the DM approves, `POST /api/prompts/:flow_id/:task_id` | Scores the dice again and ignores the app's total. |
| Public check | `POST /api/checks`, the DM approves, `POST /dm/roll` | Stores the app's dice and total unchecked. |
| Group check, automated save | Server | Throws and scores. |
| Test roll | Stays on the tablet | Nothing. |

## Attributes, races and classes

### Stored and derived

- **Stored** (`Creatures::Record`): base attributes, race, tags, feats, a tier override, and each class with its level, skills and choices.
- **Derived** (`Creatures::Accessor`): tier, effective attributes, ranks, hit points, mana, speed and abilities. Never store these.
- Damage, spent mana and effects belong to Conditions. Items belong to Equipment.
- An accessor caches effective attributes. Look the creature up again after a change.

### Effective attribute, in order

1. Base + race + tier + the attributes chosen at each tier + feats + items and abilities (stacked by type).
2. Raise to `Minimum Attribute Score`.
3. Subtract ability damage, down to 0.
4. Apply conditions, such as fatigue.
5. Swap attributes for races that do (undead read Charisma for Constitution).

Skill picks read `unmodified_attribute_value(:int)`, so ability damage does not remove a skill.

### Other values

- **Tier.** The override, else the highest tier among the creature's tags in `Tier Breakpoints`.
- **Formulas** for hit points, mana and ranks are YAML strings. Every `/` rounds down at once. Ranks round down per class, then add.
- **Races** (`creatures_race.yaml`). Adjustments add up along the `parent` chain; the nearest size and speed win.
- **Archetypes** (`creatures_advancement.yaml`) replace the parent class's key and keep its level (`Advancement.merge_archetype`).
- **Ability level** is the class level for a class ability, and the tier for a race or feat ability.

### Screens

| Flow | Route | Code |
| --- | --- | --- |
| New character | `/api/creation*` | `PlayerCreation`, `CreationTutorial`, `TutorialDiagrams`, `CreationScreen.kt`; `bin/tutorial_walkthrough.rb` prints what a character is shown. Choices stay in the app until Confirm. |
| Level up | `/api/level_up` | `LevelUpWizard`, `LevelUpScreen.kt`. The levels owed are in `data/level_targets.json`. |

## Skills and feats

### Order of a skill's dice and bonus

`Proficiencies::Compute.breakdown` does every step; `roll_inputs` packs the result for a roll.

1. Prowess: the higher of the ranks and any rank floor (Jack of All Trades), plus the attribute's modifier.
2. A substitute skill replaces it only if strictly higher.
3. Prowess becomes a dice cap and a competency entry.
4. The worst training penalty applies. Saves are never untrained.
5. The penalty for armor worn without proficiency applies.

A set skill needs its full key: `perform_dance`, never `perform_`.

### Skill picks

- The formulas are `Skill Pick Formula` and `Multiclass Skill Pick Formula` in `creatures_config.yaml`. Creation and level up both refuse a wrong count.
- They read Intelligence without items, damage or conditions.

### Feats

- A creature stores `{name, grant, choice, skill}` for each feat. Slots, open slots and effects are derived.
- `Feats.refused` is the check before a feat is saved. Attribute prerequisites leave out items and conditions.
- An `effects` target must be in `EFFECT_TARGETS` (`lib/feats_effects.rb`). Each system reads its own target.
- A feat with no `effects` and no `grants` is text only. The exceptions, coded by name, are Methodical and Multidisciplinary.
- `status: pending` hides a feat and turns off a copy already held. `skill: unassigned` only keeps it out of the lists.
- The app shows feats and asks the server's questions (`FeatWizard`). Legality is the server's.

## Equipment

### Storage

- Every inventory, the sell pile and the piles on the ground are in `data/equipment_data.yaml`.
- Owners are `creature:<id>`, `party` and `ground:map_<id>`.
- Two stacks merge only if `Stack#identity` matches, which includes `equipped`, `drawn`, tier and properties. Equipping one of several splits the stack.
- A property's cost is read from the catalog each time, so a catalog change reprices what is already owned.

### Equipping and drawing

- `equipped` and `drawn` are separate flags. A sheathed weapon cannot attack. A natural weapon is never sheathed.
- `EquipRules.blockers` enforces hands and slots, but only the inventory routes call it. `Instance#equip_stack` does not check.
- Bonuses from worn items are read when needed (`CreatureModifiers.equipped_effects`), not stored in Conditions.

### Weapon and armor figures

Resolved in `lib/equipment/details.rb`, from `equipment_config.yaml`.

| Figure | Read from |
| --- | --- |
| Damage, speed | The weapon, then its first tag with a value, then its category |
| Bleed | The weapon, then the highest of its damage types |
| Threshold | The weapon, then the lowest of its damage types, plus `threshold_delta` |
| Enhancement | Its tier; 0 for a natural weapon |

### Magic items and the store

- A scroll, wand, potion or oil of any spell, and a vial of any poison, are generated item types. A written catalog entry of the same name wins.
- Using one runs the cast flow, and `consume_cast_item!` removes it.
- Scroll discounts and tier 0 prices are applied only in `lib/store_spell_items.rb`, not in `Pricing.unit_price`.
- `POST /store/checkout` reprices on the server. The character pays first, then the party.

### Routes

| Job | Route |
| --- | --- |
| The app's inventory | `GET /api/inventory`; `equip_block` says why an item cannot be equipped |
| Equip, unequip, discard, claim | `POST /inventory/…`; refuses with 409 and a reason |
| Loot in the app | `/api/loot/…`; a vote to sweep a pile is lost on restart |
| Loot for the DM | `/encounter/loot_pile/…` |

## Combat

### State

| State | Kept in | Survives a restart |
| --- | --- | --- |
| `Encounter::State`: combatants, initiative, dice spent, channels, long casts | `data/encounter_data.json` | Yes |
| `ActionFlows` (actions in progress, history), `PlayerRequests` | Memory | No. An action in progress has spent nothing yet. |

`time_tick` says whether combat is running; `phase` only picks the DM's view. Pool size, unaware, helpless and whether a creature can act are derived.

### Start of a turn (`State#begin_turn_for`)

1. Affliction saves resolve.
2. The combat pool refills; the move and the step are given back.
3. Reservoirs and luck points are emptied.
4. Upkeep: expired effects, burning, acid counter, lingering areas, regeneration.
5. Shock comes out of the pool. What the pool cannot pay waits.
6. Main actions are granted.
7. Channels and long casts end if the creature cannot act.
8. The creature's timed zones expire.

A turn starts by itself unless a save is due. Then it waits for the DM.

### End of a turn (`State#advance_turn`)

1. A held Rend lands.
2. Channels end if they expired or were not channeled this turn.
3. Long casts that were not maintained are lost; the others count down.
4. `turns_left` drops by 1 on the creature's conditions.
5. The next creature acts. Only the dead are passed over.
6. At the end of the round the clock moves one round, and creatures waiting to join roll initiative.

### An action, from the tablet to the result

1. The tablet posts to `/api/turn/requests`. Moving, stepping, drawing, retargeting, maintaining and ending the turn apply at once.
2. Anything else becomes an `ActionFlow`, stepped by `lib/routes/server_flows.rb` with a `ServerBuilder`.
3. Each choice waits for its owner: the target's defense, an ally's shield, a luck point, a bard's help. With no tablet, the DM answers.
4. A player's roll is locked until the DM approves it. The app throws; the server scores.
5. With every roll in, the resolver runs with `commit: false`.
6. Reactions to damage are offered. No answer counts as no.
7. Damage waits for the DM's approval. Anything else commits by itself.

Actions opened on the website run in `public/js/ui/actionBuilder.js` and post to the same resolvers. A change to a step or a TN goes in both.

### Damage, in order (`State#resolve_attack_payload`)

1. Base + bonus damage + net successes.
2. Subtract damage reduction, down to 0. Any reduction left comes off the enchantment's damage.
3. Add held Rend damage, then apply the DM's override.
4. Work out bleeding and poison from that damage.
5. Split into severities by threshold + resilience (`Severity.compute`).
6. Take temporary hit points, then hit points.
7. Apply acid counter, shock and elemental wound.
8. Schedule bleeding, then poison, for the target's next round.
9. Resolve the enchantment's damage as a severity split of its own.

### Edge cases

- `spend_combat_pool` refuses to overspend and returns nil. Check for it.
- Main actions are counted in `State` but limited only by the list of options.
- Outside combat, any passing of time refills every pool.
- A creature added during a fight has `joining: true` and no turn until the next round.

## Conditions

### State

One `Conditions::State` per creature, in `data/conditions_data.json`.

| Stored | Shape |
| --- | --- |
| `hp_damage` | Severity to points |
| `ability_damage` | Severity to attribute to points, in the order dealt |
| `temporary_hit_points` | Amount, `source_id`, `ends_on_round` |
| `mana_spent`, `magic_toxicity`, `shock`, `acid_counter`, `elemental_wound` | Whole numbers |
| `afflictions` | Name to `potency`, `inflicting_tier`, `next_resolution_round` |
| `effects`, `named_effect_mechanics` | Bonuses and penalties; flags, set or scaled values, rerolls |

Current hit points, current mana, dying, dead, helpless and the effects of an attribute at zero are derived. Never store them.

`conditions_effect_names.yaml` has two sections. **Effect Names** are the conditions; **Trackers** (an ability running, a pit, a believed illusion) are applied and shown the same way, but `Catalog#condition_names` leaves them out of the DM's condition list and the spell screen's definitions.

### Durations

| Field | Ends |
| --- | --- |
| `ends_on_round` | At the start of the creature's own turn, once that round is reached |
| `turns_left` | Counted at the end of the creature's own turns |
| Neither | When removed |

- An effect counted in turns and laid during the target's own turn gets one more, so that turn does not count.
- Applying an effect again with the same `source_id` replaces it.
- Outside combat, each round the clock moves counts as a turn (`Store#pass_time`).

### Afflictions (`Instance#resolve_affliction`)

1. The save's penalty comes from the potency.
2. The magnitude is reduced by successes, down to 0, and applied.
3. The potency falls by its decay and by successes, and rises by failures. Each part rounds down on its own, so tier 0 gives no decay.
4. At 0 the affliction ends. Otherwise the next one is due one interval after this one was due, so missed intervals are still owed.

Inflicting it again adds potency, keeps the higher tier and does not move the schedule.

### Healing and toxicity

- Magical healing goes from major down, and what is left flows to the next severity. Natural recovery and regeneration do not flow down.
- Regeneration is blocked while `elemental_wound` is above 0.
- Ask `oversaturated?` before landing a spell's own toxicity. `apply_magic_toxicity` never refuses: withholding the healing is the caller's job (`State#withhold_healing`).
- `rest_night!` (`lib/routes/chronicle.rb`) gives each player character one day of fast recovery, and serves both the website and the DM's tablet.

## Magic, abilities and spirits

### The catalog

- `lib/abilities/catalog.rb` loads `spells.yaml` and `talents.yaml`, keyed by name, and stops at the first bad entry. `stateful_abilities.yaml`, `modifier_abilities.yaml` and `roll_tables.yaml` load separately.
- A `tier` or `aspects` list makes the variants. Other listed fields are read by the same position.
- A variant resolves in this order (`lib/abilities/resolver.rb`): inherited fields, listed fields, `variant_overrides` (`null` removes a key), `effect_hash`, defaults, then `{token}` text.
- `polarity` signs a spell's damage or healing, and Improved Healing works on `positive` spells only. Without it, a spell with an attack roll or damage is `forced`, and any other is `positive`.

### What a creature can cast

- Granted abilities are derived. Only the player's picks are stored (`choices.spellcasting`, `choices.arcane_spellcasting`).
- A class spell uses its class's `casting_skill`. An item or a spell-like ability uses the caster's best listed skill.
- An unknown spell name is ignored with no error. Check the spelling against `spells.yaml`.

### Resolving a cast

`resolve_cast_request` (`lib/routes/encounter.rb`) serves the website and the app. `commit: false` previews with the same arithmetic.

1. Refuse a cast that is not allowed: no reaction, no aggression, or magic suppressed.
2. Fill in the skill, tier, mana, area and saves (`enrich_cast_payload!`).
3. Resolve every target before changing any.
4. Commit damage and effects, combat pool, luck, mana and toxicity, then the channel or long cast.
5. Place the zone, use up the item and spend the main action.

- The server does not check mana at commit. The builder only disables the option.
- Default damage applies only when the spell names no damage of its own (`Encounter::Cast.default_spell_damage`), and rounds down once, at the end.
- Lingering damage is the same formula with 0 successes. It is stored on the zone and dealt at the start of a turn.
- Toxicity lands on the target, never on the caster, and not on a target that saved.

### Channeling, long casts and rituals

|  | Channel (Concentration Entry) | Long cast (Casting Entry) |
| --- | --- | --- |
| Holds | Mode, targets, zones, `expires_on_round`, `channeled_this_turn` | Skill, tier, and `turns_remaining` or `ends_on_round` |
| Ends early | A turn ends without channeling it, or the caster cannot act | A turn ends without maintaining it, or the caster cannot act |

- Both live on the combatant. Ending a channel removes its effects and its zones.
- A long cast is paid for when it begins. The server rolls a random casting time then.
- When combat ends, every cast counted in turns is ready.
- A ritual (`POST /api/downtime/ritual`) runs outside combat only, as a casting entry with the source `ritual:<id>`. Its gold comes from the character, then from the party.
- `lib/encounter/duration.rb` reads turns, minutes and hours only. Any other duration, days included, never expires.

### Spirits

- A spirit has no record. Its kind, tier and attitude are the DM's.
- Hearsay rolls its tables once per success, at commit. Only the DM sees what is drawn; players see how many came.
- A row's `roll:` is followed to the next table. A missing table prints "(no table yet)".
- Coalesce and Summon Mount roll their casting time only. The DM adds the creature and calls for the Handle Animal check that wins a mount over.

## Time, map and chronicle

### Time

- One timestamp is stored, `{day_index, round_of_day}`, in `data/chronicle_data.json`. The date, the weekday and the clock are derived (`lib/timekeeping.rb`).
- `Default Starting Year` is an app default, not a rule. It names day 0, so changing it shifts every date shown.
- Effects expire on an absolute round: `day_index × rounds per day + round_of_day`.
- After any POST that moves the clock, `time_passed!` (`lib/routes/chronicle.rb`) ends effects, zones and channels and refills combat pools. During a fight it skips the combatants, whose effects end on their own turns.
- Moving the clock back restores nothing.

| What moves the clock | By |
| --- | --- |
| A combat round ends | 1 round |
| `POST /dm/round/next` | 1 scene round |
| `POST /api/dm/time` (DM tablet, not in combat) | Round, minute, hour or night |
| `/chronicle/rest-night` | To `Rest Wake Hour` the next day |
| `/chronicle/advance-time`, `/chronicle/set-time` | Any amount |

### Map

- One map unit is one grid square. The server neither snaps nor limits positions.
- Players receive only the active map (`atlas_map_snapshot`). The server leaves out hidden tokens, tokens under fog and `dm_only` drawings.
- Fog and terrain are both sent, and the app paints the fog on top. Never treat what is under fog as secret from the device.
- A spell's zone is two records with one `source_id`: its shape in Atlas and its effect in Conditions. Create and remove both.
- A zone's saves on entering and at the end of a turn wait in the state's `area_saves` until the DM approves them (`lib/encounter/area_saves.rb`, `lib/routes/encounter_area_saves.rb`). Move a combatant's token with `move_token_through_areas!`, never with `move_token` alone, or nothing is asked.
- No zone is made for an instant spell, an aimed cone, or when no map is active.

### Chronicle, scenes and checks

- An entry is a `note`, a `creature` or a `scene`. `Store#visible?` checks `hidden_from`, then `shared`, then `owner_id`.
- `GET /api/notes` sends `dm_body` to the DM's tablet only.
- Entering a scene ends combat, shares its entry, replaces every combatant but the player characters and sets the active map (`enter_scene!`).
- A hidden check is a silent group check (`POST /api/dm/group_check`). The server rolls it and shows it to the DM only.
- Group checks are held in memory. A restart or a change of phase drops them.

## Rules not built yet

The Player's Manual is the rule. Where the code differs, change the code. Remove a row in the commit that builds it.

### The code does something else

| The manual says | The code does | Where |
| --- | --- | --- |
| Ability damage kills at more than the death multiple. | Kills at the multiple itself. | `dead?`, `lib/conditions/instance.rb` |
| A hit that deals no damage is a miss. | Stays a hit. | `resolve_attack_payload`, `lib/encounter/state.rb` |
| Halving drops the lost point one severity. | The point is lost. | `halve_severity_map`, `lib/encounter/cast.rb` |
| Nothing crosses to or from an assisting roll. | The lead hindering roll's bonuses cross to it, and its own cross back. | `ServerBuilder#propagate`, `propagation.js` |
| The inherent bonus counts on skill checks. | Skill rolls leave it out. | `skill_roll`, `lib/creature_sheet.rb` |
| Each target's save against an area spell has its own TN on the casting roll. | One TN for all. | `ServerBuilder#propagate`, `check.js` |
| Leaving bed rest early loses the days rested. | No days are counted. Each night rounds down alone, so a rate of 2 points every 7 days never heals anything. | `apply_natural_recovery`, `rest_night!` |
| Rest ends shock and acid. | Neither changes. | Same |

### Classes

| Rule | What exists | Belongs in |
| --- | --- | --- |
| Training bonuses to skills (Silver Tongue, Casting Training) | Computed, but read only for feat prerequisites | `CreatureModifiers.skill_modifiers` |
| Bardic Knowledge | Text | A training bonus on lore skills; needs the row above |
| Identify Weakness | Text | Record the identified creature in `check_requests.rb`; add the bonus in `encounter_attack_ui.rb` |
| Weapon Training, Armor Training | Data in `modifier_abilities.yaml` that no code reads | `encounter_attack_ui.rb`, `accessor.rb` |
| Lesser Weapon and Armor Training | Text | The same, at half the scoundrel's level; needs the row above |
| Inspire Allies | Its action and mana cost | `use_special_payload`, `lib/encounter/state.rb` |
| Holy Aura | Its save, in `talents.yaml` | `encounter_turn_saves.rb` |
| Lay on Hands | Text | Grant the spell in `accessor.rb`, at tier `floor(level / 4) - 1`: 0 at level 4, 4 at level 20, never 5 |
| Winning Smile | Its cost and save; `won_over` only displays | `use_special_payload`; `downtime_api.rb` outside combat |
| Druid spells | `mode: attuned`, read by nothing | `Advancement.spell_pool`, `accessor.rb` |
| Archetypes with `pending_abilities` | Grant nothing | `creatures_advancement.yaml` |

### Skills, feats and equipment

| Rule | What exists | Belongs in |
| --- | --- | --- |
| Skill Specialization | The choice; no roll says which use it is | The three skill rolls, then `Feats.effect_matches?` |
| Cleave, Greater Cleave, Charged Strike, Dual Wielding | Text | `encounter_attack_ui.rb`, beside Power Attack. Track the last weapon used for Dual Wielding, whose YAML key is `Duel Wielding`. |
| Blind Fight against a concealed target | Eases only your own blindness | `lib/routes/encounter.rb` |
| Intuitive Caster above tier 0 | Offers tier 0 only | `spell_options`, `lib/feats.rb` |
| Metamagic, Ritual Casting, Spend Thrift, Spirit Trapper, Bridled Spirit | Text | `enrich_cast_payload!`; `downtime_api.rb`; `register_long_cast` |
| Fortification | Data, not added to damage resilience or sneak attack | `Equipment::Details.defensive_totals`, `encounter_attack_ui.rb` |
| Elemental Resistance | Data, not read | Before the severity split in `state.rb` |
| Weapon range, and Longshot | No ranges in the catalog | `equipment_config.yaml`, then `target_options` |
| Ammunition | Only the cost to draw | The commit in `resolve_attack_payload` |
| Thrown weapons | Leave the hand but not the inventory | Same |

### Combat and magic

| Rule | What exists | Belongs in |
| --- | --- | --- |
| Grapple, Trip | The conditions `held`, `pinned` and `prone`, and Break Free | `lib/combat_maneuvers.rb`, `lib/routes/maneuvers.rb` |
| Steal an item within easy reach | Held items only; equipment does not record what is in reach | Same |
| Limits on movement and charges | The cost, with no distance | `lib/encounter/state.rb` |
| Casting check when hurt | The hook; it always passes | `apply_damage`, `lib/encounter/state.rb` |
| Shaking a spell off | `target_escape_save`, not read | The turn options in `lib/routes/api.rb` |
| Putting out burning | The DM removes it | Same |
| Saves at the start of a turn in a Zone (Smoke Cloud, Shooting Stars), of a Token dragged through a Zone and out, or of one a Zone moves over | Text; the Game Master calls for them | `lib/encounter/area_saves.rb` |
| Damage written in a save's outcome (Call of Kali Ma) | Only named effects apply | `encounter_cast_resolution.rb` |
| Confused | Text; data not read | `lib/encounter/state.rb` |
| Grudge: the penalty and bonus on attacks, and the Wisdom save before each attack on anyone but its caster | The save when cast; the rest is the DM's | `encounter_attack_ui.rb`, `encounter_cast_ui.rb` |
| Foresight: its roll, kept for the announced action, with its Guidance bonus | Text; no roll is asked for | `encounter_cast_ui.rb`, `encounter_attack_ui.rb` |
| Beguiling Gift: the object, its use and who takes it; the save of an enemy that enters Apple of Discord's area | The save when cast, `covetous` and its save each turn; the rest is the DM's | `encounter_cast_resolution.rb` |
| Choosing to fail a save (check_resolution_design.md → *Saving throws*) | Only a Potion's drinker is asked none; every other save is rolled, and the Game Master sets its result | `encounter_cast_ui.rb` |
| Resist Energy: less damage of the chosen energy, and the bonus on saves against it | Text; the energy is not chosen when cast, so the one a Fire, Tempest or Water Cleric is held to is not checked. The Acid, Cold, Electricity and Fire spells carry the descriptor | `encounter_cast_ui.rb`, `lib/encounter/state.rb` |
| Cleanse: its bonus on saves against the afflictions chosen (`affliction_saves`), and each success lowering their potency | Text; no affliction is chosen when cast | `lib/conditions/instance.rb`, `encounter_afflictions.rb` |
| Fetch: the object moving to its new place, its weight limit, and what is attached | The owner's Charisma save; the Game Master moves the object | `encounter_cast_ui.rb`, Equipment |
| Fetter: blocking a teleport by its Tier, and the light saves of a Tethered object | The save of an unwilling creature; the Game Master blocks the spell and rolls for the object | `encounter_cast_ui.rb`, `encounter_cast_resolution.rb` |
| Warded Walls: what the ward blocks, its charge and its unraveling | Text; the Game Master tracks it | Atlas, Timekeeping |
| The Charisma save for an attended object: Grease (a held item), Improved Silence (at an object) | The spell's other saves; the Game Master rolls this one | `encounter_cast_ui.rb`, `encounter_cast_resolution.rb` |
| Recall: the mark, the return to it as a move action, and the stun after it | Text; the Game Master moves the Tokens and adds stunned | Atlas, `lib/encounter/state.rb` |
| Creation: the objects and structures conjured, their weight, and what a structure blocks | Text; the Game Master tracks them. The app marks only the structure's area | Atlas, Equipment |
| Wall of Force: where the wall stands, pushing through it, and the penalty on ranged attacks through it | Text; the Game Master draws the wall and rolls its Strength. The app marks only the cage's area | Atlas, `lib/encounter/` |
| Difficult terrain's double movement, on every spell and Map | Text; the Game Master counts it | Atlas |
| Suffocation | Text: the Game Master calls for each Endurance check and adds the fatigue and the damage | Conditions |
| Shape Stone: the penalty to dodge, Quicksand's Strength save after a failed Dexterity save, sinking past held, and the ground hardening | The app asks the Dexterity save at the cast and lays held. The Strength saves on entering and at the end of a turn are stored and never run; the rest is text | `encounter_cast_ui.rb` (it reads a Spell's first Save), Conditions |
| Blink: passing through things, being ethereal, and the attack Flicker answers | Text; Flicker is cast as a reaction, and the Game Master cancels or halves the hit | `encounter_cast_ui.rb`, Conditions |
| Fear escalating: shaken or frightened again moves one step up (`ladder.escalates`) | Fatigue only (`FATIGUE_TRACK`) | `lib/conditions/instance.rb` |
| The hearing ladder's penalty on spells with verbal components (`verbal_spell_checks`) | Data; initiative dice are cut, the penalty is not read | The casting check |
| Falling damage | A method nothing calls, with no bleeding | Same |
| Slow recovery | The rates | `rest_night!` |
| Nudges and providence on the server | JavaScript only | `ActionFlow.apply_rerolls`, `DiceRules.kt` |
| Restoration and Surgery | Their toxicity or text; no ability damage is healed | `resolver.rb`, `encounter_cast_resolution.rb`, then `withhold_healing` |
| Harm deals double damage to an oversaturated creature | Text | `resolve_cast_payload` |

### Lowering the stored attributes by 5

The manual already shows the new numbers through offsets (`- 5`, `+ 5`) in *Assigning attributes*. Do all of this in one change:

1. Give every race without a parent `attribute_adjustments: { all: 5 }`.
2. Lower both allocations in `character_creation.yaml` by 5, and the fallbacks in `lib/player_creation.rb` and `lib/character_creation.rb`.
3. Lower the attributes already stored by 5, with a migration (`lib/data_migrations.rb`), the example files and `pending_issues/*/data`. Changing `data/` needs the author's approval.
4. Remove the offsets from `creatures_design.md`.

### To clean up

- `Feats.raise_initiative`: no feat raises initiative. Remove it with its callers in `state.rb` and its entry in `EFFECT_TARGETS`.
- Check whether finishing a ritual of a main-action spell charges its mana twice. `finishing` is set only for spells with a long casting time (`encounter_cast_resolution.rb`).
