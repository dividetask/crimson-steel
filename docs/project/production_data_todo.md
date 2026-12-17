# TODO — migrate PRODUCTION's `data/` for the spell rework

**Status: done on `claude/nice-tesla-ln9n7a` (2026-12-09).** `PRODUCTION`'s `data/` (at `ecdd9b01`) was brought into that branch with every change below applied, the ids under *Check before applying* corrected, and Cottonballs' renames made (`detect_magic` → `detect_overt_magic` also in Lysander's ritual book). Still open: Lysander's Elven Study stays in `race_choices` until Creatures stores Feats.

The rework renamed and regrouped spells, changed how Clerics, Wizards, Arcane Tricksters and Bards choose them, and added ritual books. The campaign data on `PRODUCTION` still uses the old names and choices. The `claude/wizardly-allen-y2tj56` branch carries a copy of the campaign data with those edits made; this file lists every difference between the two, so the edits can be repeated on `PRODUCTION`.

- Compared: `data/` on `claude/wizardly-allen-y2tj56` at `2d30c968` (2026-12-04) against `data/` on `PRODUCTION` at `ecdd9b01` (2026-11-18).
- To see the differences as a patch:

  ```bash
  git diff origin/PRODUCTION origin/claude/wizardly-allen-y2tj56 -- data ':!data/devices.json'
  ```

- Eight campaign files differ, and every difference is listed below. `PRODUCTION`'s data has had other changes since 2026-11-18 only if someone made them after this comparison: compare again before applying.
- **Not to migrate:** `data/devices.json` and `data/dice_colors.json` exist only on `claude/wizardly-allen-y2tj56`. They are that checkout's own device list and dice colours, not campaign data.

- **New, nothing to migrate:** `data/level_grants.json` holds the levels the DM has granted and the players have not taken ([level_up.md](level_up.md)). The server writes it the first time a level is granted.

## Until this is done

With the data as it is on `PRODUCTION`, the new catalog does not know these names, so the sheets list them as unknown and they cannot be cast:

| Who | Names the catalog no longer has |
|---|---|
| Caelian di Soliastres (spells) | Ears of the City, Disguise Self, Charm Person, Visual Illusion, Friends, Suggestion |
| Lysander (spells) | `create_illusionary_sound`, `auditory_hallucination` |
| Cottonballs (spells) | `friends`, `create_illusionary_sound`, `vacuous_vessel`, `ears_of_the_city`, `create_illusionary_image` |
| Lysander (ritual book) | `charm_person`, `disguise_self`, `create_illusionary_image`, `greater_disguise` |

Clerics also keep a third domain, where the rules now give two. The NPC Clerics listed below have no series picked, and nothing is granted unpicked, so they know no spells.

Two Creatures still carry the invisibility Condition under its old name, `blindspot` (now `unseen`): it keeps working and reads *Blindspot* on their badge until it is renamed or removed.

## Check before applying

The data on `claude/wizardly-allen-y2tj56` has four ids the catalog does not know. Do not copy them as they are:

| File | Id there | The catalog has |
|---|---|---|
| `equipment_data.yaml`, Stumpy's Adept Healing Manual | `trivial_heal`, `lesser_heal`, `standard_heal` | `heal_petty_wounds`, `heal_lesser_wounds`, `heal_simple_wounds` |
| `equipment_data.yaml`, Lysander's ritual book | `shock_dart` (was `electricity_dart` on `PRODUCTION`) | `electricity_dart`: keep it |

## The changes

Each entry reads `PRODUCTION` → `claude/wizardly-allen-y2tj56`.

### `data/conditions_data.json`

The Condition `blindspot` is renamed `unseen` (the Blindspot spell keeps its name).

**Lysander** (id 3) and **Caelian di Soliastres** (id 2025)

- `named_effect_mechanics`, the two rows from `encounter:cast:Blindspot` (the `flag` row and the `display` row) — `effect_name`
  - PRODUCTION: blindspot
  - wizardly-allen: unseen

### `data/creatures_data_enemies.yaml`

**Cleric Slaver** (id 107)

- `advancement.classes.cleric.choices.domains`
  - PRODUCTION: Death, Greed, Ruin
  - wizardly-allen: Death, Greed
- `advancement.classes.cleric.choices.spellcasting` added: Fear, Beguiling Gift, Command, Harm, Sacred Flame, Spiritual Shield, Ward, Healing Word

### `data/creatures_data_general_red_tier.yaml`

**Cultist** (id 304)

- `advancement.classes.cleric.choices.deity` added: "Mortheth"
- `advancement.classes.cleric.choices.domains` added: Death, Greed
- `advancement.classes.cleric.choices.spellcasting` added: Fear, Beguiling Gift, Command, Harm, Sacred Flame, Spiritual Shield, Ward, Healing Word

**Cult Fanatic** (id 305)

- `advancement.classes.cleric.choices.deity` added: "Mortheth"
- `advancement.classes.cleric.choices.domains` added: Death, Greed
- `advancement.classes.cleric.choices.spellcasting` added: Fear, Beguiling Gift, Command, Harm, Sacred Flame, Spiritual Shield, Ward, Healing Word

### `data/creatures_data_npcs.yaml`

**Caelian di Soliastres** (id 2025)

- `advancement.classes.wizard.choices.spellcasting`
  - PRODUCTION: Detect Magic, Sift, Ears of the City, Message, Mage Hand, Light, Disguise Self, Charm Person, Hideous Laughter, Visual Illusion, Friends, Suggestion, Grease, Fire Dart
  - wizardly-allen: Detect Overt Magic, Detect Stationary Magic, Detect Magic Signatures, Trivial Charm, Lesser Charm, Standard Charm, Sift, Message, Telepathy, Faint Hearsay, Modest Hearsay, Faint Disguise, Lesser Disguise, Faint Phantasm, Lesser Phantasm, Giggles, Fire Dart, Light, Mage Hand

### `data/creatures_data_pcs.yaml`

**Stumpy** (id 1)

- `advancement.classes.cleric.skills`
  - PRODUCTION: invocation, sense_motive, arcana, nature, intimidate, perception
  - wizardly-allen: invocation, sense_motive, arcana, healing, intimidate, perception
- `advancement.classes.cleric.choices.domains`
  - PRODUCTION: War, Healing, Glory
  - wizardly-allen: Healing, War
- `advancement.classes.cleric.choices.spellcasting`
  - PRODUCTION: sacred_flame, magic_vestments, healing_word, command, divine_favor, magic_weapon, spiritual_weapon, hold_person, silence, blind, protection_from_poison, standard_surgery
  - wizardly-allen: Sacred Flame, Spiritual Shield, Spiritual Weapon, Silence, Divine Favor, Healing Word, Ward, Heal

**Lysander** (id 3)

- `advancement.classes.arcane_trickster.choices.spellcasting`
  - PRODUCTION: fire_dart, message, silent_portal, create_illusionary_sound, mage_hand, hideous_laughter, illusion_of_calm, auditory_hallucination
  - wizardly-allen: Message, Silent Portal, Faint Illusion, Mage Hand, Giggles, Hideous Laughter, Calm Draw, Illusion of Calm, Faint Phantasm, Lesser Phantasm
- Elven Study is now a Feat ([feats](../common/feats/feat_lists.yaml)), not `race_choices`: read as the Feat with "Fire Dart" as its Feat Choice since v0.167; the next save writes it under `feats`

**Cottonballs** (id 4)

- `advancement.classes.bard.choices.spellcasting`
  - PRODUCTION: detect_magic, friends, create_illusionary_sound, sift, vacuous_vessel, vicious_mockery, biting_words, ears_of_the_city, create_illusionary_image, timely_inspiration
  - wizardly-allen: vicious_mockery, biting_words, lesser_illusion, lesser_dimensional_painting, modest_hearsay, detect_magic, timely_inspiration
- Rename the spell id `detect_magic` to `detect_overt_magic` wherever it is listed (2026-12-07).
- Rename the spell id `vicious_mockery` to `petty_mockery` wherever it is listed (2026-12-07).

### `data/creatures_data_rise_of_the_slavelords.yaml`

**Slaver** (id 355)

- `class_table.[cleric].domain_picks.[1].count` removed (was: 1)
- `class_table.[cleric].domain_picks.[1].from` removed (was: Plague, Travel, Vengeance, Secrets, Tempest, Cunning, Despair, Knowledge)
- `class_table.[cleric].choices.spellcasting` added: Ward, Magic Vestments, Sacred Flame, Command, Healing Word, Spiritual Shield, Harm, Surgery

**Slaver Lieutenant** (id 356)

- `class_table.[cleric].domain_picks.[1].count` removed (was: 1)
- `class_table.[cleric].domain_picks.[1].from` removed (was: Plague, Travel, Vengeance, Secrets, Tempest, Cunning, Despair, Knowledge)
- `class_table.[cleric].choices.spellcasting` added: Ward, Magic Vestments, Sacred Flame, Command, Healing Word, Spiritual Shield, Harm, Surgery

### `data/creatures_data_rise_of_the_slavelords_fort.yaml`

**Witch-Doctor Guliyet** (id 363)

- `advancement.classes.cleric.choices.domains`
  - PRODUCTION: Death, Greed, Healing
  - wizardly-allen: Death, Healing
- `advancement.classes.cleric.choices.spellcasting` added: Fear, Heal, Restoration, Harm, Command, Healing Word, Ward, Sacred Flame

**Shaman Adhu Nazaryet** (id 364)

- `advancement.classes.cleric.choices.domains`
  - PRODUCTION: Death, Knowledge, Healing
  - wizardly-allen: Death, Healing
- `advancement.classes.cleric.choices.spellcasting` added: Fear, Heal, Cleanse, Harm, Command, Spiritual Shield, Ward, Healing Word

**Wildman Witch Doctor Kotto** (id 373)

- `advancement.classes.cleric.choices.domains`
  - PRODUCTION: Nature, Healing, Trickery
  - wizardly-allen: Nature, Healing
- `advancement.classes.cleric.choices.spellcasting` added: Heal, Restoration, Cleanse, Harm, Ward, Healing Word, Command, Sacred Flame

**Wildman Crone** (id 374)

- `advancement.classes.cleric.choices.domains` added: Nature, Healing
- `advancement.classes.cleric.choices.spellcasting` added: Heal, Restoration, Cleanse, Harm, Ward, Healing Word, Command, Sacred Flame

### `data/equipment_data.yaml`

**Inventory of Stumpy** (id 1)

- added: Ritual book / Adept Healing Manual
  - `inscribed_spells`: trivial_surgery, lesser_surgery, standard_surgery, trivial_cleanse, lesser_cleanse, standard_cleanse, trivial_restoration, lesser_restoration, standard_restoration, trivial_heal, lesser_heal, standard_heal, trivial_diagnose, lesser_diagnose, standard_diagnose

**Inventory of Lysander** (id 3)

- Ritual book — `inscribed_spells`
  - removed: electricity_dart, charm_person, disguise_self, create_illusionary_image, greater_disguise
  - added: shock_dart, lesser_charm, lesser_disguise, lesser_illusion, disguise

**Inventory of Caelian di Soliastres** (id 2025)

- Ritual book / Caelian's Spellbook — `inscribed_spells`
  - added: petty_scry, lesser_scry, basic_scry, improved_scry, see_magic, faint_hearsay, modest_hearsay, full_hearsay, trivial_diagnose, lesser_diagnose, standard_diagnose, improved_charm, trivial_command, lesser_command, standard_command, improved_command, fleeting_confusion, lingering_confusion, confusion, deep_confusion, trivial_fear, lesser_fear, standard_fear, improved_fear, distract, misdirect, blindside, lose_track, trivial_beguiling_gift, lesser_beguiling_gift, standard_beguiling_gift, improved_beguiling_gift, hideous_laughter, uproar, true_phantasm, greater_phantasm, disguise, mass_disguise, faint_illusion, lesser_illusion, true_illusion, greater_illusion, faint_dimensional_painting, lesser_dimensional_painting, standard_dimensional_bag, greater_dimensional_pocket, darkness, deep_darkness, greater_darkness, pitch_darkness, light, bright_light, greater_light, brilliant_light, silent_portal, hushed_steps, silent_entry, muffled_room, mage_hand, deft_hand, telekinetic_hand, telekinesis, fire_bolt, fire_burst, fireball, flash, blinding_flash
