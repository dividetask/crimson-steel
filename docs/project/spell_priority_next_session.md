# Spell Priority — Next Session

Branch `claude/wizardly-allen-y2tj56`. Ride's trackers are copied beside this file ([spell_rework_context.md](spell_rework_context.md), [spell_rework_handoff.md](spell_rework_handoff.md), [spell_rework_other_threads.md](spell_rework_other_threads.md), [spell_review/](spell_review/)). Every spell is shown exactly as it appears in the YAML, in Appendix A.

Contents: 1 Decided so far · 2 Applied to the catalog this round · 3 Repo checks · 4 Bonus guidelines · 5 Arcane Trickster abilities · 6 Bard, Wizard and Sorcerer by level · 7 Cottonballs · 8 Caelian · 9 Stumpy's book · 10 Notes for implementing branches · 11 Questions · Appendix A YAML

---

## 1. Decided so far

- **Rituals:** a caster can cast any spell in their spell book as a ritual if its Tier is no higher than theirs. Class-learned spells are cheaper, faster, easier to cast covertly, and save gold.
- **Carry capacity:** each point of Strength is 10 lb of maximum carry. (Not defined anywhere else in the repo; no encumbrance steps exist.)
- **Mage Hand:** approved. Directing the hand is a Main Action; a free action from Tier 3; multiple hands at Tier 4 (advanced) and Tier 5 (advanced). Strength is 1 / 3 / 10 / 20 / 30 / 40, Dexterity 1 / 3 / 6 / 10 / 15 / 20.
- **Mage Hand Legerdemain:** the rogue manipulates objects with their own skill ranks and Dexterity at a −1 Circumstance penalty instead of the hand's Dexterity, and may make the hand invisible.
- **`advanced: true`:** only classes that focus on magic (Wizard, Sorcerer) learn it. Mage Hand Tiers 4–5 and Hold Person are advanced.
- **`distracted`:** one Main Action per turn instead of two, no reactions.
- **Hideous Laughter:** Giggles gives `distracted` for 1 turn; Tier 1 lasts rank turns with a new save each turn for a full round action; Tier 2 is a 10-foot square; Tier 3 a 30-foot square, `distracted` on a successful save; Tier 4 deals emotional damage at Quarter Mod each turn spent laughing. Tier 5 is out of scope this session.
- **Silent Portal:** Tier 0–3 only for now (Silent Entry targets self, 10 feet).
- **Descriptions** never name the save type; they say "save". The save field names it.
- **No spell is excluded individually.** The Arcane Trickster pool is: enchantment and illusion spells that use Arcana, plus a listed set of exceptions; advanced spells cannot be learned. Doom no longer uses Arcana; Hold Person is advanced.
- **Spontaneous casters** (Sorcerer, Bard) need no lower versions. Taking all the lower versions, a Sorcerer must end with far fewer spells than a Wizard of their level; a Bard has one half to three quarters of a Sorcerer's.
- **Cottonballs:** Mockery Tier 0 and 1, Illusionary Image, Vacuous Vessel (Tier 1 stand-in), Ears of the City Tier 1. A level 4 Bard has no Tier 2.
- **Stumpy's spell book:** "Apprentice Guide to Healing" (§9). Purify is dropped (Cleanse covers it); Stabilize is obsolete (merged into Heal); Diagnose is in the book but not in the Healing domain.
- **Mockery and Ears of the City:** trimmed to Tier 0–2 for now.

---

## 2. Applied to the catalog this round

| File | Change |
|---|---|
| `docs/common/abilities/spells.yaml` | **Mage Hand** replaced by the approved version. **Resistance**: save bonus is `tier * 2` (Tier 0 counts as 0.5), so +1 / +2 / +4 / +6 / +8 / +10. **Doom**: no longer uses Arcana. **Hold Person**: `advanced: true`. |
| `docs/common/abilities/talents.yaml` | **Mage Hand Legerdemain** reworded. |
| `docs/common/creatures/creatures_advancement.yaml` | Arcane Trickster: the individual exclusion list is removed. |
| `docs/common/creatures/creatures_data_pcs.example.yaml` | New sorcerer test character **Vessa Thornbridge** (id 11, level 4) beside Ash (bard 3), Lira (wizard 3), Thora (cleric 4) and Garroth (barbarian 4). |

Nothing else is loaded; the drafts stay in `spell_review/spells_proposed_next_session.yaml`.

---

## 3. Repo checks

| Question | Finding |
|---|---|
| Carry capacity | Not defined. `creatures_design.md`: "Encumbrance: carry capacity from Strength has no consumer yet." |
| Rituals | Gold per Tier 25 / 50 / 200 / 800 / 3,000 / 12,000 and minutes 1 / 10 / 60 / 360 / 1,440 / 10,080 exist in `abilities_config.yaml`. The "Tier no higher than yours" limit is new. |
| Bonus guidelines | Written in §4 (new). |
| `distracted` | New condition (YAML at the end of Appendix A). |

---

## 4. Bonus guidelines (proposed; needs testing)

| Bonus to | Rule | Tier 0 | 1 | 2 | 3 | 4 | 5 |
|---|---|---|---|---|---|---|---|
| Weapon or armor | Guidance bonus equal to the Tier; Tier 0 grants +1 | +1 | +1 | +2 | +3 | +4 | +5 |
| Attribute | Guidance, Tier × 2 (Tier 0 = 0.5) | +1 | +2 | +4 | +6 | +8 | +10 |
| Skill | same as attribute | +1 | +2 | +4 | +6 | +8 | +10 |
| Saves | same as attribute (Resistance) | +1 | +2 | +4 | +6 | +8 | +10 |

Weapon and armor bonuses are +1 at Tier 0 and Tier 1, so the Tiers must differ a lot in duration. Duration ladder already used by Resistance: 1 minute, rank minutes, rank × 10 minutes, rank hours, 1 day, rank days.

Other save-bonus spells to check against this rule: Cleanse Tier 0 (+1 to saves against afflictions), Divine Favor, Ward.

---

## 5. Arcane Trickster abilities (as players see them)

Today: **Arcane Spellcasting** "Cast arcane spells." · **Combat Trickery** "Your Arcane Study also covers roguish spells outside enchantment and illusion: Message, Silent Portal, Mage Hand, Sift, Grease, Obscuring Mist, Darkness, Dimensional Space and Grace." · Arcane Study and the pool have no ability text (glossary and class data only).

Proposed merged ability (replaces Arcane Spellcasting, Arcane Study, the pool and Combat Trickery for the Arcane Trickster):

```yaml
Arcane Study:
  type: talent
  description: "You learn arcane spells by studying them. You have Arcane Study points equal to your Intelligence / 4 + 2 x your level + 2. Studying a version of a spell costs 1, 2, 4, 8, 16 or 32 points at Tier 0 to 5, and you must already know every lower version of that spell. You may study enchantment spells and illusion spells that use Arcana, and also these spells: Message, Silent Portal, Mage Hand, Sift, Grease, Obscuring Mist, Darkness, Dimensional Space, Grace and Latchwork. You cannot study Advanced spells. You can also cast any spell in your spell book as a ritual if its Tier is no higher than yours."
```

Wizard version: the same without the Arcana exception list and without the Advanced restriction; the budget is Intelligence / 2 + level squared + 5. Mage Hand Legerdemain is in Appendix A.

---

## 6. Bard, Wizard and Sorcerer by level (levels 1–4)

Wizard: Intelligence 16, so points = 8 + level² + 5. Series = a Tier 0 and Tier 1 version, 3 points (1 + 2). Sorcerer: 4 × level versions, no prerequisite. Bard: the existing table.

| Level | Bard (T0 / T1 / T2) | Bard total | Sorcerer versions | Bard ÷ Sorcerer | Sorcerer if it needs lower versions (Tier 0–1 series) | Wizard points | Wizard Tier 0–1 series |
|---|---|---|---|---|---|---|---|
| 1 | 4 / 2 / 0 | 6 | 4 | 150% | 2 | 14 | 4 |
| 2 | 5 / 3 / 0 | 8 | 8 | 100% | 4 | 17 | 5 |
| 3 | 6 / 4 / 0 | 10 | 12 | 83% | 6 | 22 | 7 |
| 4 | 6 / 5 / 0 | 11 | 16 | 69% | 8 | 29 | 9 |

- With lower versions the Sorcerer has fewer series than the Wizard at every level, as required.
- Bard is inside one half to three quarters of the Sorcerer only at level 4 (levels 5 and 6 are 60% and 58%). Target counts for 50–75%: level 1 about 2–3, level 2 about 4–6, level 3 about 6–9, level 4 about 8–12.
- Unknown: which Tier each class may cast at each level. A level 4 Bard has no Tier 2.

**Example characters (docs):** Ash Windmere (bard 3) lists 14 spells where the table allows 10. Lira Duskmoor (wizard 3, Intelligence 20) has 24 points and lists 26 versions. Vessa Thornbridge (sorcerer 4) has 16 versions, including Tier 2 without lower versions. Ash and Lira predate these rules and exceed them.

---

## 7. Cottonballs (Bard 4; production list, mapped to the catalog)

No Tier 2 at level 4. Spontaneous; no lower versions needed. Fixed by you: Vicious Mockery (Tier 0), Biting Words (Tier 1), Illusionary Image (Lesser Illusion), Vacuous Vessel (Lesser Dimensional Painting at Tier 1), Ears of the City (Tier 1). The rest is open; proposed:

- **Tier 0 (6):** Vicious Mockery, Detect Magic, Search (Sift), Faint Illusion (sound), Charm (Friends), Faint Dimensional Painting.
- **Tier 1 (5):** Biting Words, Lesser Illusion (image), Ears of the City, Timely Inspiration, Lesser Dimensional Painting.

The new bard rules will probably change the counts.

---

## 8. Caelian di Soliastres (NPC doppelganger, Tier 3, borrowed Wizard 4, 31 points)

Any spell in his spell book of Tier 3 or lower can be cast as a ritual (gold 25 / 50 / 200 / 800; 1 / 10 / 60 / 360 minutes). Class-learned spells (31 points) are for speed and covert casting:

| Series | Tiers | Points |
|---|---|---|
| Detect Magic | 0–2 | 7 |
| Charm | 0–2 | 7 |
| Search (Sift) | 0–1 | 3 |
| Message | 0–1 | 3 |
| Ears of the City | 0–1 | 3 |
| Disguise | 0–1 | 3 |
| Phantasm | 0–1 | 3 |
| Hideous Laughter (Giggles) | 0 | 1 |
| Fire | 0 | 1 |

Spell book (ritual-only): divination first (Scry 0–3, Detect Magic 3, Search 2–3, Ears of the City 2–3, Diagnose 0–2), a good dose of enchantment (Charm 3, Command, Confusion, Fear, Distract, Beguiling Gift, Hideous Laughter 1–3, Phantasm 2–3), illusion and utility (Disguise 2–3, Illusion 0–3, Dimensional Space 0–3, Darkness, Light, Silent Portal 0–3, Mage Hand 0–3), and a few offensive spells (Fire 1–3, Dazzle 1–2). Not yet drafted: Surface Thoughts, Locate, Lore, Omen.

---

## 9. Stumpy's spell book: "Apprentice Guide to Healing"

Replaces the "Book of Surgery" ritual book carried by Stumpy and Thora (`data/equipment_data.yaml`, `equipment_data.example.yaml`). A ritual book (`item: Ritual book`, `inscribed_spells`) for a non-combatant. A domain grants no spells, so Stumpy never had Surgery, Cleanse or Restoration through his class; the book is his only access to them. Heal is also a class pick of his.

| Series | Tier 0 | Tier 1 | Tier 2 |
|---|---|---|---|
| Surgery | Trivial Surgery | Lesser Surgery | Standard Surgery |
| Cleanse | Trivial Cleanse | Lesser Cleanse | Standard Cleanse |
| Restoration | Trivial Restoration | Lesser Restoration | Standard Restoration |
| Heal | Trivial Heal | Lesser Heal | Standard Heal |
| Diagnose (draft, no domain) | Trivial Diagnose | Lesser Diagnose | Standard Diagnose |

Ritual cost to cast the whole set once at Tier 2: 5 × 200 = 1,000 gold and 5 hours. Diagnose is added only once approved; the author says it needs much more work.

---

## 10. Notes for implementing branches (no code written)

1. **Carry capacity:** maximum carry = 10 lb × Strength. No encumbrance rules yet.
2. **`distracted`:** add to `conditions_effect_names.yaml` and the glossary (YAML at the end of Appendix A).
3. **`advanced: true`:** on a version; classes other than Wizard and Sorcerer cannot learn it. Mage Hand Tiers 4–5 and Hold Person carry it. The Arcane Trickster pool excludes it.
4. **Mage Hand:** the hand has its own Strength, Dexterity and move speed; directing is a Main Action (free from Tier 3); with Mage Hand Legerdemain the rogue's own skill ranks and Dexterity apply at −1 Circumstance, and the hand may be invisible.
5. **Arcane Study ability:** replace `arcane_spellcasting` and `combat_trickery` in the Arcane Trickster progression; update `creatures_tests.md` (lines listing them) and the archetype resolution spec.
6. **Sorcerer test character:** Vessa Thornbridge (id 11) is new; check that nothing counts the example PCs.
7. **Resistance:** modifier uses `tier * 2`; check the Modifier Entry formula `add` supports it, and review Cleanse, Divine Favor and Ward against §4.
8. **Spell descriptions:** say "save", never the save type.

---

## 11. Questions

1. **Bard, Wizard, Sorcerer by level (§6):** does the table answer what you wanted to compare? Which Tier may each class cast at each level 1–4?
2. **Diagnose** is only a starting point: what should it cover?
3. **Cottonballs:** do you want the proposed Tier 0 and Tier 1 list in §7?

---

## Appendix A. Spells exactly as they appear in the YAML

### A.1 Applied to the catalog (spells.yaml and talents.yaml)

```yaml
Mage Hand:
  # Approved. Strength is the weight limit: 10 lb per point. Dexterity stays
  # below a rogue's of the same Tier so Mage Hand Legerdemain (talents.yaml)
  # remains potent.
  type: spell
  tier: [0, 1, 2, 3, 4, 5]
  name: [Mage Hand, Deft Hand, Telekinetic Hand, Telekinesis, Greater Telekinesis, Supreme Telekinesis]
  school: transmutation
  range: Close
  target: object
  duration: rank turns
  skills: [arcana]
  channel:
    mode: maintain
  effect_hash:
    hands: [1, 1, 1, 1, rank, rank]
    hand_strength: [1, 3, 10, 20, 30, 40]
    hand_dexterity: [1, 3, 6, 10, 15, 20]
    hand_speed: [5, 10, 15, 20, 30, 40]
  variant_overrides:
    - description: "A glowing incorporeal hand with Strength {hand_strength}, Dexterity {hand_dexterity} and a move speed of {hand_speed} lifts and moves one unattended object within range. It can be directed with a Main Action."
    - range: Medium
      description: "A glowing incorporeal hand with Strength {hand_strength}, Dexterity {hand_dexterity} and a move speed of {hand_speed} lifts and moves one unattended object within range, and does fine work: open an unlocked container, pour a vial, turn a key. It can be directed with a Main Action."
    - range: Medium
      save:
        - attribute: str
          fail: "0"
          success: "0"
      description: "A glowing incorporeal hand with Strength {hand_strength}, Dexterity {hand_dexterity} and a move speed of {hand_speed} lifts and moves one unattended object within range, and does fine work. It can be directed with a Main Action, which can also shove a creature 5 feet or knock an item from its grip; the creature makes a save to resist."
    - range: Long
      target: "1"
      save:
        - attribute: str
          fail: "0"
          success: "0"
      description: "A glowing incorporeal hand with Strength {hand_strength}, Dexterity {hand_dexterity} and a move speed of {hand_speed} lifts and moves one object, or a creature that fails a save, within range. It does fine work and shoves as Telekinetic Hand. You direct it as a free action."
    - range: Long
      target: rank
      advanced: true
      save:
        - attribute: str
          fail: "0"
          success: "0"
      description: "Up to rank glowing incorporeal hands, each with Strength {hand_strength}, Dexterity {hand_dexterity} and a move speed of {hand_speed}, lift and move objects or creatures within range; a creature makes a save to resist. You direct each hand as a free action."
    - range: Long
      target: rank
      advanced: true
      save:
        - attribute: str
          fail: "0"
          success: "0"
      description: "As Greater Telekinesis, with Strength {hand_strength}, Dexterity {hand_dexterity} and a move speed of {hand_speed} for each hand. A creature that fails its save is held in place."
  description: "A glowing incorporeal hand that lifts and moves things at a distance."

Resistance:
  type: spell
  tier: [0, 1, 2, 3, 4, 5]
  prefix:
    - Trivial
    - Lesser
    - Simple
    - Improved
    - Advanced
    - Superior
  school: pneumancy
  range: Close
  target: "1"
  duration: 1 minute
  skills: [perform_, arcana, healing, nature]
  # Save bonuses follow the attribute guideline: Tier * 2, Tier 0 counting as 0.5.
  effect_hash:
    bonus: "tier * 2"
  modifiers:
    - target: save
      type: Guidance
      descriptors: [all]
      add: "tier * 2"
  variant_overrides:
    - null
    - { duration: rank minutes }
    - { duration: rank*10 minutes }
    - { duration: rank hours }
    - { duration: 1 day }
    - { duration: rank days }
  description: "Grants the target a +{bonus} Guidance bonus to all saving throws for the duration."

Doom:
  type: spell
  tier: 1
  school: enchantment
  range: Medium
  area:
    shape: circle
    size: 6
  duration: rank turns
  skills: [perform_]
  effects:
    - shaken
  description: "A pall of doom settles over a 30-foot-radius circle within range. Every creature in the area is afflicted with the shaken effect — a -1 Morale penalty on all checks — for the duration (1 round per rank)."

Hold Person:
  type: spell
  tier: 2
  advanced: true
  school: enchantment
  range: Close
  target: "1"
  save:
    - attribute: wis
      fail: paralyzed
      success: "0"
  target_escape_save:
    action: full turn
    attribute: wis
  duration: "rank turns"
  description: "Paralyzes a single creature on a failed Wisdom save."

Mage Hand Legerdemain:
  type: talent
  description: "When you cast any Mage Hand spell the hand can be invisible. You can manipulate objects with the hand using your own skill ranks and Dexterity instead of the spell's Dexterity, with a -1 Circumstance penalty. Use it to stow or retrieve an item from a container worn or carried by another creature (Sleight of Hand against the creature's Perception), or to use thieves' tools to pick locks and disarm traps at range."
```

### A.2 Drafts for approval (spell_review/spells_proposed_next_session.yaml)

```yaml
# Spells proposed for the next session (docs only; NOT loaded by the server).
# Branch claude/wizardly-allen-y2tj56. Every entry is a draft until the author
# approves it. Mage Hand (approved), Resistance, Doom, Hold Person and the
# Mage Hand Legerdemain talent were applied to the catalog directly; they are
# repeated in the review file, not here.
#   advanced: true   a version only classes that focus on magic (Wizard,
#                    Sorcerer) may learn. Approved name.
#   distracted       NEW condition, approved name; definition at the end.

Hideous Laughter:
  type: spell
  tier: [0, 1, 2, 3, 4]
  name: [Giggles, Hideous Laughter, Contagious Laughter, Uproar, Cruel Laughter]
  school: enchantment
  range: Medium
  target: "1"
  properties: [language_dependent]
  save:
    - attribute: wis
      fail: laughing_fit
      success: "0"
  target_escape_save:
    action: full turn
    attribute: wis
  duration: rank turns
  skills: [arcana, perform_]
  variant_overrides:
    # Tier 0: distracted for 1 turn.
    - range: Close
      duration: "1 turn"
      save:
        - attribute: wis
          fail: distracted
          success: "0"
      target_escape_save: null
      description: "One creature within range makes a save or is distracted."
    # Tier 1: rank turns; a new save each turn for a full round action.
    - description: "One creature within range makes a save or falls prone in a laughing fit and cannot act. At the start of each of its turns it may spend a full round action to save again and end it."
    - target: null
      area:
        shape: square
        size: 2
        anchor: point
      description: "Every creature in a 10-foot square within range makes a save or falls into a laughing fit."
    - target: null
      area:
        shape: square
        size: 6
        anchor: point
      save:
        - attribute: wis
          fail: laughing_fit
          success: distracted
      description: "Every creature in a 30-foot square within range makes a save or falls into a laughing fit; one that succeeds is distracted."
    - target: null
      area:
        shape: square
        size: 6
        anchor: point
      save:
        - attribute: wis
          fail: laughing_fit
          success: distracted
      damage_type: emotional
      damage_mod: quarter
      description: "As Uproar, and each creature in a laughing fit takes emotional damage at the start of each turn it spends laughing."
  description: "Laughter that leaves its targets helpless."

Silent Portal:
  type: spell
  tier: [0, 1, 2, 3]
  name: [Silent Portal, Hushed Steps, Silent Entry, Muffled Room]
  school: resonance
  range: Close
  target: object
  duration: rank turns
  skills: [arcana]
  variant_overrides:
    - description: "Target door or window makes no sound when opened or closed. This does not prevent other sounds such as objects falling from the door frame."
    - target: "1"
      duration: rank minutes
      modifiers:
        - { target: stealth, type: Guidance, descriptors: [moving_quietly], add: 2 }
      description: "The touched creature's movement makes no sound, and it gains a +2 Guidance bonus to Stealth checks to move quietly."
    - range: Self
      target: self
      area:
        shape: circle
        size: 2
        anchor: caster
      duration: "rank*10 minutes"
      description: "Doors, windows, locks and floors within 10 feet of you make no sound when opened, picked or walked on. The area moves with you."
    - range: Medium
      target: null
      area:
        shape: square
        size: 8
        anchor: point
      duration: rank hours
      description: "No sound made inside a 40-foot cube can be heard outside it. Conversation inside is heard normally and spells can still be cast inside."
  description: "Keep a break-in quiet: silent doors, steps and entries, then covert talk and casting."

Diagnose:
  type: spell
  tier: [0, 1, 2]
  prefix: [Trivial, Lesser, Standard]
  school: augury
  range: Touch
  target: "1"
  duration: instant
  # Needs much more work (author): this is only a starting point. No domain.
  skills: [healing]
  variant_overrides:
    - description: "Learn whether the touched creature is wounded, sick, poisoned or cursed."
    - description: "Learn which of its wounds are minor, moderate or major, and which afflictions (sickness, poison, disease or curse) it carries."
    - description: "Learn the potency and source of each affliction, any ability damage it has, and whether its wounds would kill it untreated."
  description: "Read what ails a creature."

Mockery:
  type: spell
  tier: [0, 1, 2]
  name: [Vicious Mockery, Biting Words, Cutting Words]
  school: enchantment
  range: Close
  target: "1"
  properties: [language_dependent]
  damage_type: emotional
  skills: [perform_]
  save:
    - attribute: wis
      fail: flustered
      success: "0"
  duration: rank turns
  channel:
    mode: fire
    apply_on_cast: true
    retarget: true
    description: "Repeat the spell's effects against any valid target within range."
  variant_overrides:
    - description: "Hurl mocking words at a target, demoralizing them with stinging insults. A target failing its save is flustered."
    - attack_roll: true
      damage_mod: half
      prerequisite: Vicious Mockery
      description: "An attack roll lands the insult and deals emotional damage, and a target failing its save is flustered."
    - range: Medium
      target: null
      area: { shape: square, size: 2, anchor: point }
      damage_mod: half
      description: "Every creature in a 10-foot square within range makes a save or is flustered and takes emotional damage."
  description: "Words that wound."

Ears of the City:
  type: spell
  tier: [0, 1, 2]
  name: [Open Ear, Ears of the City, Eyes of the Street]
  school: augury
  activation_time: full turn
  range: Self
  target: self
  duration: "1 turn"
  skills: [arcana, perform_]
  variant_overrides:
    - description: "The caster hears a stream of rumors and pieces of conversations from lower-tier creatures within the room they occupy, maximum 30 feet."
    - description: "The caster sees and hears a stream of past scenes and pieces of conversations from lower-tier creatures within the building they occupy, maximum 100 feet. The caster gains the benefit of a 'gather information' check in a single turn rather than hours using the caster's spell check instead of persuasion."
    - description: "As Ears of the City across a street or city block, maximum 300 feet."
  description: "Listen to what a place is saying."

# Proposed addition to docs/common/conditions/conditions_effect_names.yaml
distracted:
  description: "The target is distracted: it may take only one Main Action on its turn instead of two, and cannot take reactions."
  mechanics:
    - kind: flag
      name: single_main_action
    - kind: flag
      name: cannot_react
```
