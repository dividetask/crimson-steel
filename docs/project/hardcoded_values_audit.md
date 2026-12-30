# Hard-coded values audit (2026-12-18)

A search of `lib/`, `views/`, `public/`, `android/` and `docs/` for rule tunables
written as literals instead of read from a `*_config.yaml` (code) or written as
`{{Config Key}}` (docs, see [file_conventions.md](../common/file_conventions.md)).
**NEW** marks a proposed config key.

**Status (2026-12-19):** fixed, except these, left on purpose: the Half/Quarter
Mod divisors (the names are the rule), Power Attack's `[min_dice, 2]`, Affliction
Relief's channels per round and default max rounds, `rounds_per_day / 24`,
day/night shading, red HP under half, pool colours, and the app's stand-in dice
values before its first `/api/hello`. Tier 6 stays in the compendium only; code
handles `{{Tiers}}`.

## 1. Wrong today (the literal disagrees with the YAML)

| Where | What | YAML says |
|---|---|---|
| `docs/common/dice_resolution/dice_resolution_tests.md:7`, `docs/common/check_resolution/check_resolution_tests.md:7` | Test config Base Target Number 6; every TN in both files is worked from 6 | `Base Target Number: 8` |
| `docs/project/status_tests.md:89` | "Base Target Number (6 by default)" | 8 |
| `android/.../dice/DiceRules.kt:192` | DM "Critical" fudge needs `crits >= 1` | `Critical Ace Threshold: 3`, so the server may not score the fudged roll as a Critical |
| `public/js/ui/liveSync.js:471` | Channel check rendered with die size `10` | `Die Size` |
| `public/js/ui/turnAttack.js:539` | fallback `dieSize = 6` | `Die Size: 10` |
| `docs/common/conditions/conditions_design.md:194` | Bleeding example assumes `potency_decay = 0` (Bleeding survives at 1) | `Default Potency Decay: "tier"`, so it is removed |
| `docs/project/android_app.md:170` | "6 martial prowess × 2 … 4 (free) + 4 …" | multiplier 4, Step 5 |
| `views/_creature_minimal.erb:96` | comment "3 martial x 2 + 18 WIS = 24" | multiplier 4 |
| `docs/common/magical_tier/magical_tier_design.md:6` | Tier "0 to 6" | `Tiers: [0..5]` (maybe intended: Tier 6 reserved for gods) |
| `lib/creatures/config.rb:48` | fallback `Archetype Required Count` 3 | 1 |
| `encounter_glossary.md:69`, `encounter_tests.md:12` | key "Free Action Cost" | key is `Free Action Minimum` |
| `creatures_design.md:360, 522`, `creatures_tests.md:7, 13, 213` | keys `Default Base Speed`, `Default Save Rate`, `Default Skill Rate` | not defined in any config |

## 2. An existing key is ignored

- **Toxicity Threshold → Attribute (`cha`)**: every caller hard-codes `:cha`:
  `lib/encounter/state.rb:3219, 4140`, `lib/creature_sheet.rb:185`,
  `lib/routes/chronicle.rb:147`, `lib/routes/encounter.rb:397, 649`,
  `lib/conditions/instance.rb:171`, and the text in `lib/sheet_math.rb:73, 76-77`.
- **Proficiency Advancement Rates**: `lib/proficiencies/ranks.rb:50-52` hard-codes
  `5·level/3`, `level`, `2·level/3`. The same values are written into
  `docs/common/ui/class_list_stub.md:42-43`.
- **Skill Pick Formula** (`floor(int / 4) + bonus_skills`) re-implemented in
  `lib/creatures/random_encounter.rb:159`, `public/js/ui/characterCreation.js:145`,
  text in `lib/class_list.rb:137`, `android/.../CreationScreen.kt:810`, and docs
  `creatures_design.md:321`, `creatures_glossary.md:67`, `ui/character_creation_stub.md:42`.
- **Reaction Action Minimum (2)** written as `2` in `lib/routes/encounter_attack_ui.rb:384, 454, 551-554, 602, 607`
  and `lib/routes/encounter_cast_ui.rb:1028-1031`.
- **Archetype Level (3)**: text in `lib/class_list.rb:351`.
- **Glory multiplier (2)**: `lib/routes/encounter_attack_ui.rb:211` instead of Weapon Properties → Glory.
- **Karthak's Resolve (+5)**: text in `lib/action_flow.rb:574` instead of the talent's `modifiers.add`.
- **Attribute Baseline (10)**: `lib/monster_creation.rb:24`.
- **Cone Angle (90)**: `public/js/coneArea.js:3`.
- **Potency Decay / Per Success / Per Failure**: `public/js/ui/savePreview.js:38-40`.
- **Tiers (0..5)**: `views/_spell_list.erb:33`, `views/_initiative_stub.erb:126`,
  `lib/routes/compendium_api.rb:18`, `lib/store_magic_weapons.rb:35`, `lib/store_magical_armor.rb:21`.
- **Round Length (6 s)**: Advance-time buttons `views/dm.erb:38-43`, `views/encounter.erb:49-54`
  (10 / 100 / 600 / 2400 rounds); `rounds_per_day / 24` in `lib/encounter/state.rb:2225`,
  `lib/routes/chronicle.rb:19`.
- **Mana Per Recovery Tick Divisor**: second fallback `4` in `lib/creature_sheet.rb:349`.
- **Dice config in the Android app**: `android/.../dice/DiceRules.kt:14-27` copies
  Die Size, Base/Min/Max TN, Minimum Dice Count, Dice Count Range, Success/Fumble
  thresholds, Attribute Baseline/Divisor and Non-Proficiency Penalty. The server
  never sends them. The Prowess/TN functions there are only used by tests.

## 3. Cross-cutting: no key yet

| NEW key (file) | Value | Where |
|---|---|---|
| `Tier Zero Value` (creatures) | 0.5 | ~13 code sites: `conditions/instance.rb:179, 1183`, `dice_resolution.rb:136`, `encounter/tier_mismatch.rb:30`, `encounter/cast.rb:69`, `encounter/affliction_relief.rb:52`, `encounter/state.rb:2224`, `routes/encounter_cast_resolution.rb:184`, `abilities/resolver.rb:228, 291`, `equipment/consumption.rb:59`, `store_spell_items.rb:85`, text `sheet_math.rb:76`, `sheet_cards.rb:93`; JS `ascendancy.js:35`, `ui/savePreview.js:32`; many docs |
| `Critical Modifier` / `Failure Modifier` (dice_resolution) | 2 / −1 | `action_flow.rb:850-853`, `encounter/affliction_relief.rb:11-12`, `routes/encounter_afflictions.rb:80-81`, `encounter/severity.rb:98`, `encounter/state.rb:1767`, `item_mechanics.rb:72`, `encounter/cast.rb:75`, `routes/action_flows.rb:146`, `routes/encounter_damage_reactions.rb`; JS `config.js:15-16`, `nudge.js:19`, `scoring.js:17`; Android `DiceRules.kt:22-23`; ~10 doc sites |
| `Main Actions Per Turn` (encounter) | 2 | `encounter/state.rb:29`; Android `InitiativeScreen.kt:1316`; docs `encounter_design.md:95, 135, 144, 414, 1366`, `encounter_glossary.md:53`, `abilities_design.md:228`, `ui/turn_action_stub.md:34, 243` |
| `Ascendancy Per Point` (dice_resolution) | 2 | `dice_resolution.rb:98`, `public/js/ascendancy.js:73`; docs `dice_resolution_design.md:317-323`, `check_resolution_design.md:150-163, 307`, `dice_resolution_glossary.md:47` |
| `Default Base Speed` (creatures) | 30 | `creatures/accessor.rb:164`, `creature_sheet.rb:43` (already named in docs) |

## 4. Other new keys, by concept

- **dice_resolution:** `No TN Reroll Divisor` 4 (`public/js/reroll.js:29`, `dice_resolution_design.md:206, 352`).
- **encounter:** `Falling Damage Distance Step` 10 (`encounter/state.rb:1179`); `Burst Radius Feet` 5
  (`routes/encounter_cast_ui.rb:936`, `encounter_cast_resolution.rb:394`, docs); `Sneak Attack Range` 30
  (`encounter_design.md:246`); `Default Reaction Mana Cost` 4 or drop the fallback
  (`routes/encounter_attack_ui.rb:563, 871, 969, 977`, `routes/encounter_damage_reactions.rb:59, 209`);
  `Rage Exhaustion Minutes` 10 (`encounter/state.rb:2308`, text `routes/api.rb:344`).
- **conditions:** `Acid Counter Decay Divisor` 2 (`conditions/instance.rb:496`, docs);
  `Regeneration Minor Per Turn Bonus` 1 / `Regeneration Moderate Interval Turns` 5
  (`encounter/state.rb:2224`, `conditions/instance.rb:527`); `Base Affliction Magnitude` 1
  (`conditions/instance.rb:314`, `creature_sheet.rb:68`); `Heal Bleed Reduction Per Tier` 2
  (`encounter/affliction_relief.rb:53`, text `views/_conditions_affliction_relief.erb:43`).
- **creatures:** `Minimum Attribute Score` 1 (`creatures/accessor.rb:98, 518`, `sheet_math.rb:138`);
  `Maximum Attribute Score` 40 (`public/js/ui/characterCreation.js:182`, `player_creation.rb:393`,
  `CreationScreen.kt:236, 988`); `Deity Channel Divinity Level` 4 (`creatures/accessor.rb:339`,
  `DeityPicker.kt:112`, docs); `Creation Level` 1 (`character_creation.rb:27`); `Maximum Level` 20
  (`level_targets.rb:13`); first chosen-bonus Tier `(2..tier)` should come from
  `Tier Inherent Chosen Bonus Count` (`creatures/level_up.rb:86`, `creatures/config.rb:73`).
- **proficiencies:** `Floor Ability Level Divisor` 2 (`proficiencies/compute.rb:104`, docs).
- **equipment:** `Hardness Per Tier` 2 (`equipment/details.rb:135`, docs); `Scroll Price Fraction` 0.5
  (`store_spell_items.rb:15`); `Max Held Weapons` 2 / finger `Slot Capacity` 2
  (`equipment/equip_rules.rb:12, 15`); `Shop Refresh Keep Chance` 0.5 (`equipment/shops.rb:71`).
- **abilities / talents (put on the catalog entry, not config):** Improved Healing `tier * 2`
  (`routes/encounter_cast_resolution.rb:227`); Heal Potency reduction (`encounter/affliction_relief.rb:53`);
  Half / Quarter Mod divisors (`encounter/cast.rb:72-73`, text `spell_detail.rb:44`); Healing Word
  temp HP at Tier 4 (`routes/encounter_attack_ui.rb:917`); Better Lucky Than Good half dice, min 3
  (`routes/encounter_attack_ui.rb:569`).
- **timekeeping:** `Rest Wake Hour` 8 (`routes/chronicle.rb:153`, text `InitiativeScreen.kt:703`);
  `Sunrise Hour` / `Sunset Hour` 6 / 18 (`views/_timekeeping_stub.erb:13, 21, 24`, maybe cosmetic).

## 5. Docs: literals that should be `{{Key}}` (they match the YAML today)

- `encounter_design.md`: :977, :1109 Inherent Damage Reduction Per Tier; :1111 Tier Minimum Inherent Bonus;
  :1132, :1140-1143 Helpless / Flatfooted / Unaware bonuses; :1087 Main Action Minimum; :1264 Frequency Rounds.
- `abilities_design.md:462` Main Action Minimum; `:480` Reaction Action Minimum.
- `dice_resolution_design.md:126, 133` Die Size; `:323` Tier Minimum Inherent Bonus.
- `proficiencies_design.md:310, 321`; `proficiencies_glossary.md:21, 23, 27`.
- `timekeeping_glossary.md:9` Round Length.
- `creatures_design.md:765` Tier Minimum Inherent Bonus / Tier Inherent Chosen Bonus Count.
- `conditions_design.md:115` Toxicity Threshold; `:914` Natural Recovery; `:272` Death Multiplier.
- `equipment_design.md:871-884` Weapon Properties values.
- UI stubs: `action_builder_stub.md:70`, `turn_action_stub.md:116, 172, 207`, `creatures_minimal_stub.md:44`,
  `abilities_spell_list_stub.md:13`, `ui_conventions.md:58`, `character_creation_stub.md:24`.
- `docs/project/android_app.md:271-278` action costs.

## 6. Tests files: Test config list missing or incomplete

- `encounter_tests.md:9-15`: missing Reaction Action Minimum, Break Free Successes, Inherent Damage
  Reduction Per Tier, Helpless Bonus, Move / Retarget Cost, Falling keys, Turns Kept, Cone Angle.
- `conditions_tests.md`: missing Toxicity Threshold Minimum, Attributes At Zero.
- `creatures_tests.md`: missing Repeated Chosen Bonus Divisor, Skill Pick Formulas, Archetype keys.
- No list at all: `combat_maneuvers_tests.md`, `feats_tests.md`, `chronicle_tests.md`.

## 7. Other stale statements found on the way

- `equipment_design.md:116` says no Weapon Group is defined; `Weapon Groups` exists.
- `encounter_design.md:1427` says `time_tick` resets to 0; :502 and :692 say 1.
- `equipment_design.md:277` and `:761` describe shop restock differently.
- `equipment_design.md:254` says Forms have no price yet; the Scroll price fraction exists in code.
