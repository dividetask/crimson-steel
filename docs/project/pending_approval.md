# Pending approval

Class content kept out of the live catalogs until the DM approves it. The server loads nothing from this file. When a section is approved, its merged version goes into the catalogs it names, and the section is removed from here.

Sources:
- **Live** — `claude/nice-tesla-ln9n7a` as of 2026-12-08.
- **gracious-feynman** — `claude/gracious-feynman-MMfgh` at `0c6681be` (2026-06-01). That branch predates the spell rework, so its spell and class fields follow the older format (see the notes under each section).

---

## Monk

**Status:** removed from the live catalog. Merge the two versions below into one, then add it back to [creatures_advancement.yaml](../common/creatures/creatures_advancement.yaml) and [class_descriptions.yaml](../common/creatures/class_descriptions.yaml).

### Differences

| | Live | gracious-feynman |
|---|---|---|
| Saves | aligned `[]`, opposed `str, con, int, cha` | aligned `dex, str`, opposed `con, int, wis, cha` |
| Level 1 | `stunning_strike`, `ki_pool` | `unarmored_movement`, `unarmed_parry`, `flurry_of_blows`, `mystic_strike` |
| Level 2 | — | `counter_strike`, `evasion`, `danger_sense` |
| Level 4 | — | `imbued_strike` |
| Ability entries | None: `stunning_strike` and `ki_pool` were never written | All written (below); `danger_sense` is the Rogue's existing Talent |
| Everything else | Same: aligned martial, 4 bonus skills, 2 mana per level, same five skills | |

- Live classes now have `aligned: []` saves, except Sorcerer and Paragon; gracious-feynman's monk predates that change.
- `Counter Strike` needs an `on_parry` trigger event, which gracious-feynman added to the `Trigger Events` list in `abilities_config.yaml`. Live has no `on_parry`.
- `Mystic Strike` gives "a Guidance bonus equal to the Monk's Tier (Fast-track rate)". The Fast track is the branch's Spell Tier Tracks, which live does not have.

### Live monk

`creatures_advancement.yaml`:

```yaml
  monk:
    martial_advancement: aligned
    bonus_skills: 4
    mana_per_level: 2
    saves:
      aligned: []
      opposed: [str, con, int, cha]
    ability_progression:
      "1": [stunning_strike, ki_pool]
    aligned_proficiencies:
      - acrobatics
      - athletics
      - perception
      - sense_motive
      - stealth
```

`class_descriptions.yaml`:

```yaml
monk:
  summary: "A martial artist who channels ki into stunning, unarmed precision."
  armor: "None"
  weapons: "Simple weapons, unarmed strikes"
```

### gracious-feynman monk

`creatures_advancement.yaml`:

```yaml
  monk:
    martial_advancement: aligned
    bonus_skills: 4
    mana_per_level: 2
    saves:
      aligned: [dex, str]
      opposed: [con, int, wis, cha]
    ability_progression:
      "1": [unarmored_movement, unarmed_parry, flurry_of_blows, mystic_strike]
      "2": [counter_strike, evasion, danger_sense]
      "4": [imbued_strike]
    aligned_proficiencies:
      - acrobatics
      - athletics
      - perception
      - sense_motive
      - stealth
```

`talents.yaml`:

```yaml
Unarmed Parry:
  type: talent
  description: "The Monk may use the Parry Defensive Action while unarmed, treating their unarmed strikes as the parrying weapon. Without this Talent, Parry requires a held weapon."

Flurry of Blows:
  type: talent
  description: "On the Monk's turn, each strike may be followed by additional strikes at reduced dice. From L1 each strike gains one follow-up at half the dice; at L8 a third strike at quarter dice; at L16 a fourth strike at eighth dice. The Monk may add dice from their Combat Pool to any follow-up strike."

Mystic Strike:
  type: talent
  activation_time: bonus
  range: Self
  target: self
  mana_cost: 1
  duration: "level turns"
  effects:
    - "mystic_strike"
  description: "Spend 1 mana as a bonus action to make the Monk's unarmed strikes magical for a number of turns equal to their Monk level. While active, unarmed strikes gain a Guidance bonus equal to the Monk's Tier (Fast-track rate). Carries the mystic_strike stateful effect."

Imbued Strike:
  type: talent
  inherits_from: Mystic Strike
  mana_cost: 4
  duration: "level / 2 turns"
  description: "Enhanced Mystic Strike. Inherits from Mystic Strike, overriding the mana cost and duration. Adds one chosen weapon property to unarmed strikes in addition to the Guidance bonus."

Counter Strike:
  type: talent
  trigger:
    on: on_parry
    effect:
      kind: ui_reveal
  description: "After a successful Parry (including Unarmed Parry), Combat offers the Monk the option to immediately make one unarmed strike against the parried attacker as part of that same reaction."

Evasion:
  type: talent
  description: "When the Monk succeeds on a Dexterity saving throw against an effect that would deal half damage on a success, they instead take no damage. A failed save still deals normal damage."
```

`stateful_abilities.yaml`:

```yaml
mystic_strike:
  description: "Tracks the Monk's Mystic Strike: the remaining duration during which unarmed strikes are magical and gain a Guidance bonus equal to the Monk's Tier. The Imbued Strike upgrade also records the chosen weapon property."
```

`modifier_abilities.yaml`:

```yaml
unarmored_movement:
  description: "+5 feet base walking speed, increasing by +5 every 2 levels after L1 (+5 at L1, +10 at L3, +15 at L5, ...). Competency-typed, distinct from the Barbarian's Morale-typed fast_movement."
  modifiers:
    - target: speed
      type: Competency
      add: "5 + 5 * ((level - 1) / 2)"
```

---

## Druid

**Status:** still in the live catalog, copied here. Ranger is a live Druid archetype, and two example creatures use Druid or Ranger, so taking it out waits on a decision.

### Differences

| | Live | gracious-feynman |
|---|---|---|
| Mana per level | 4 | 2 (Domain Druid: 4) |
| Saves | aligned `[]` | aligned `int, wis` |
| Spells | `spell_selection: auto`: every `nature` spell | `granted_spells`: a fixed list of 8 |
| Level 1 | `druidic_spellcasting` | adds `wild_kinship`, `favored_terrain` |
| Archetypes | `ranger` | `domain_druid`, `weredruid` (ranger is its own class there) |

- Wild Kinship, Favored Terrain, Animal Companion and Hybrid Form all read `creatures/druid_animals.yaml`. gracious-feynman says it was "provided separately"; it is on no branch.
- `granted_spells` and `spell_tier_track` are gone from live. Live gives a class its spells through `spell_selection`.
- Domain Druid picks one Cleric domain. Every domain on its list is in live's [deities.yaml](../common/creatures/deities.yaml).
- Of the 8 spells, live has Speak with Plants and Entangle. The other 6 are below. Bark Skin and Regeneration have Tier 0–5 ladders; the other four are single spells, which live's spell format no longer uses.

### Live druid

`creatures_advancement.yaml`:

```yaml
  druid:
    martial_advancement: unaligned
    bonus_skills: 4
    mana_per_level: 4
    saves:
      aligned: []
      opposed: [str, dex, con, cha]
    ability_progression:
      "1": [druidic_spellcasting]
    spell_selection:
      mode: auto
      filter: nature
    aligned_proficiencies:
      - animal_handling
      - healing
      - nature
      - perception
      - religion
      - survival

  ranger:
    parent_class: druid
    martial_advancement: aligned
```

`talents.yaml`:

```yaml
Druidic Spellcasting:
  type: talent
  description: "Cast druidic spells drawn from the bond with nature."
```

`class_descriptions.yaml`:

```yaml
druid:
  summary: "A guardian of the wild who wields the full breadth of Nature magic."
  armor: "Light armor, medium armor (nonmetal), wooden shields"
  weapons: "Simple weapons"
```

### gracious-feynman druid, Domain Druid, WereDruid

`creatures_advancement.yaml`:

```yaml
  druid:
    martial_advancement: unaligned
    bonus_skills: 4
    mana_per_level: 2
    spell_tier_track: fast
    saves:
      aligned: [int, wis]
      opposed: [str, dex, con, cha]
    ability_progression:
      "1": [druidic_spellcasting, wild_kinship, favored_terrain]
    # Wild Kinship is the umbrella animal-bond system: the Druid picks an
    # animal at Class Levels 1, 2, 4, 8, and 16 (order matters — unlock
    # cadence and speed advancement walk the list). The animal catalog
    # (`creatures/druid_animals.yaml`) is provided separately.
    granted_spells:
      - Speak with Plants
      - Speak with Animals
      - Command Animal
      - Call Animal
      - Animal Eyes
      - Bark Skin
      - Regeneration
      - Entangle
    aligned_proficiencies:
      - animal_handling
      - healing
      - nature
      - perception
      - religion
      - survival

  # Archetype of Druid. Inherits the Druid's progression and adds an
  # Animal Companion at Class Level 4; overrides mana_per_level up to 4.
  # Picks a single Cleric domain via `choices.domain` from this
  # restricted list: Light, Darkness, Life, Death, Chaos, Healing,
  # Plague, Nature, Tempest, Travel, Strength, Harmony, Protection,
  # Vengeance, Truth, Trickery, Madness, Ruin.
  domain_druid:
    parent_class: druid
    mana_per_level: 4
    ability_progression:
      "4": [animal_companion]

  # Archetype of Druid. Inherits the Druid's progression and adds the
  # Hybrid Form extension to Wild Kinship at Class Level 4; overrides
  # martial_advancement to aligned.
  weredruid:
    parent_class: druid
    martial_advancement: aligned
    ability_progression:
      "4": [hybrid_form]
```

`talents.yaml`:

```yaml
Wild Kinship:
  type: talent
  activation_time: main
  range: Self
  target: self
  mana_cost: 4
  description: "The umbrella ability for the Druid's animal-bond system. The Druid picks one animal at Class Levels 1, 2, 4, 8, and 16; each picked key is appended to choices.wild_shape_animals (order matters — unlock cadence and speed advancement walk the list). The level-1 pick also fixes the Druid's Favored Terrain from the chosen animal's terrain. Passive: each picked animal grants a +1 Racial bonus to a stat, a +1 Racial bonus to a skill (or save, for horse), an affinity tag (consumed by Speak with Animals / Animal Eyes saves), and — only if native to the Druid's Favored Terrain — the animal's 'halfway-to-animal' granted_abilities perk package. Active: spend 4 mana to shift into a previously unlocked animal form, replacing racial bonuses with the animal's wild_shape_racial_adjustment (shifting does NOT re-grant the perk package — it is already in effect from picking). Cast time starts at 1 turn + 1 turn per size difference; each later pick advances unlocked animals one step (multiple turns → 1 full → 1 main → 1 bonus). Newly picked animals unlock at the next pick (or the one after, if off Favored Terrain). Reverting takes 1 full turn at no mana cost. The animal catalog lives in creatures/druid_animals.yaml (provided separately)."

Favored Terrain:
  type: talent
  description: "Set by the Druid's first Wild Kinship pick at Class Level 1; names a terrain from the druid_animals catalog. Picked animals native to this terrain confer their full granted_abilities perk package and unlock for wild-shape on the next pick. Off-Favored-Terrain picks suppress the perk package and delay the wild-shape unlock by one extra pick."

Animal Companion:
  type: talent
  description: "Granted to Domain Druids. A separate Creature record is spawned for the companion, with a stat block derived from a chosen entry in creatures/druid_animals.yaml. The companion's key is stored under choices.animal_companion (single animal key). The companion is a standalone Creature the Druid controls; level scaling, lifecycle, and command rules are handled by the consuming project."

Hybrid Form:
  type: talent
  inherits_from: Wild Kinship
  description: "WereDruid extension to Wild Kinship. The WereDruid may shift into a humanoid-animal hybrid of any form they can already shift into. The hybrid uses the same wild_shape_racial_adjustment as the full form; cast-time treats the hybrid as Medium regardless of source size. Natural attacks in hybrid or full form gain a Guidance bonus equal to the WereDruid's Fast-track Spell Tier."
```

`spells.yaml`:

```yaml
Speak with Animals:
  type: spell
  tier: 0
  school: augury
  range: Close
  target: self
  duration: "rank minutes"
  skills: [nature]
  description: "Converse with natural animals for the duration. An animal's willingness to answer is gated by the caster's affinity with that animal (the affinity tags from Wild Kinship feed the relevant save)."

Command Animal:
  type: spell
  tier: 1
  school: enchantment
  range: Close
  target: "1"
  save:
    - attribute: wis
      fail: compelled
      success: "0"
  duration: "1 turn"
  skills: [nature]
  description: "Issue a single-sentence command to one animal within range. On a failed Wisdom save the animal carries out the command. Affinity from Wild Kinship gates the save."

Call Animal:
  type: spell
  tier: 1
  school: convergence
  activation_time: full turn
  range: Close
  duration: "rank hours"
  skills: [nature]
  description: "Summon a wild animal native to the local terrain. The animal arrives over the casting time and serves for the duration; the DM picks an appropriate creature for the terrain."

Animal Eyes:
  type: spell
  tier: 1
  school: augury
  range: Touch
  target: "1"
  requires_willing: true
  duration: concentration
  skills: [nature]
  description: "While concentrating, see and hear through a willing beast you touch. Affinity from Wild Kinship gates the save when the beast is not already bonded."

Bark Skin:
  type: spell
  tier: [0, 1, 2, 3, 4, 5]
  school: transmutation
  range: Touch
  target: "1"
  duration: "rank*10 minutes"
  skills: [nature]
  modifiers:
    - target: damage_reduction
      type: Competency
      add: "1 + tier"
  description: "The target's skin hardens like bark, granting a Competency bonus to damage reduction for rank*10 minutes."

Regeneration:
  type: spell
  tier: [0, 1, 2, 3, 4, 5]
  school: pneumancy
  range: Touch
  target: "1"
  duration: "rank hours"
  skills: [healing, nature]
  effects:
    - "regeneration"
  description: "Grants the target the regeneration effect: slow healing over hours. At Tier 2+ a point of moderate damage converts to minor (once minor is zero); at Tier 3+ a point of major converts to moderate (once moderate is zero)."
```

---

## Languages (for Envoy)

**Status:** draft, not in the spell catalog; tiers as the author gave them (2026-12-16). Values marked `# proposed` were not given and are the thread's guess. Open: Envoy says "Comprehend Languages", now the Tier 2 name, while the Tier 1 version was to be granted. On approval it goes into [spells.yaml](../common/abilities/spells.yaml).

```yaml
Languages:
  type: spell
  tier: [0, 1, 2, 3, 4, 5]
  name: [Childish Speech, Emergency Languages, Comprehend Languages, Fluent Languages, Polyglot, Code Breaker]
  school: augury            # proposed
  skills: [arcana]          # proposed
  range: Close              # proposed (Tiers 0-3)
  target: "1"               # proposed (Tiers 0-3): the creature you talk with
  variant_overrides:
    - duration: "rank*10 minutes"   # proposed
      description: "After 1d10 minutes of trying to communicate with a creature, you can speak with it in single one-word sentences and understand only very short sentences, with the fluency of a toddler (a 2 to 3 year old human). Each casting works for a single language."
    - duration: "rank*10 minutes"   # proposed
      description: "After 1d10 minutes of trying to communicate with a creature, you can speak with it in simple short sentences built around phrases common to foreigners and traders, such as 'how much', 'where is' and 'help'. Your fluency is poor: wrong conjugations and the other mistakes of someone learning the language. Each casting works for a single language."
    - duration: rank hours
      description: "After trying to communicate for 1d10 minutes (roll two d10 and use the lower), you speak with more fluency and can telepathically convey mental images to get across harder concepts and less common words. A hostile creature may resist the mental link, which lowers the spell to Emergency Languages for it. Your words are inaccurate, but you convey the meaning of any non-technical concept accurately in about twice the time a native speaker would take. A non-technical concept is one understood by someone with zero ranks in every skill. Each casting works for several languages, but changing language needs the 1d10 minutes again, even to return to an earlier one."
    - duration: rank days
      description: "After 1 minute of trying to communicate with someone you speak their language as Emergency Languages; each further minute improves your fluency until, after five minutes, you speak like a native. You can telepathically convey simple images to willing creatures, and a willing creature can teach you to read the language through this bond with 10 minutes of dedicated tutoring. Switching to another language still takes time spent trying to communicate, but you do not forget the languages you have already learned."
    - range: Medium
      target: area
      duration: rank days   # proposed
      description: "You understand every language except secret languages, written and spoken, with perfect fluency, non-verbal languages included. You can communicate telepathically with every creature within range, willing or not, so you can use languages your body cannot produce, such as pheromones."
    - range: Long
      target: area
      duration: rank days   # proposed
      description: "You understand every language, secret languages included, written and spoken, with perfect fluency, non-verbal languages included. You can communicate telepathically with every creature within range, willing or not, so you can use languages your body cannot produce, such as pheromones. You can make Intelligence checks to decipher coded messages, with a +5 Guidance bonus."
  description: "Speak with those whose language you do not share."
```
