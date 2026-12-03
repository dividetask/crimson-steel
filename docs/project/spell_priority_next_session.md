# Spell Priority — Next Session

Branch `claude/wizardly-allen-y2tj56`. Ride's trackers are copied beside this file ([spell_rework_context.md](spell_rework_context.md), [spell_rework_handoff.md](spell_rework_handoff.md), [spell_rework_other_threads.md](spell_rework_other_threads.md), [spell_review/](spell_review/)). Every spell is shown exactly as it appears in the YAML, in Appendix A.

Contents: 1 Decided · 2 Applied · 3 Repo checks · 4 Bonus guidelines · 5 Arcane Study and Combat Trickery · 6 Points by level · 7 Cottonballs · 8 Caelian · 9 Stumpy's book · 10 Notes for implementing branches · 11 What else needs to be done · 12 Condition ladder · Appendix A YAML

---

## 1. Decided so far

- **Rituals:** everyone can cast spells from a ritual book; a spell's Tier may not exceed the caster's. Class-learned spells are cheaper, faster, easier to cast covertly, and save gold. Ability text does not mention rituals.
- **Bonus guidelines (§4):** tentatively accepted; testing happens elsewhere.
- **Sorcerer and Bard points** use no attribute: Sorcerer level² + 5, Bard level² ÷ 2 + 4 (§6), tentatively accepted.
- **Carry capacity:** each point of Strength is 10 lb of maximum carry. (Not defined anywhere else in the repo; no encumbrance steps exist.)
- **Mage Hand:** approved. Directing the hand is a Main Action; a free action from Tier 3; multiple hands at Tier 4 (advanced) and Tier 5 (advanced). Strength is 1 / 3 / 10 / 20 / 30 / 40, Dexterity 1 / 3 / 6 / 10 / 15 / 20.
- **Mage Hand Legerdemain:** the rogue manipulates objects with their own skill ranks and Dexterity at a −1 Circumstance penalty instead of the hand's Dexterity, and may make the hand invisible.
- **`advanced: true`:** only classes that focus on magic (Wizard, Sorcerer) learn it. Mage Hand Tiers 4–5 and Hold Person are advanced.
- **`distracted`:** one Main Action per turn instead of two, no reactions.
- **Hideous Laughter:** Giggles gives `distracted` for 1 turn; Tier 1 lasts rank turns with a new save each turn for a full round action; Tier 2 is a 10-foot square; Tier 3 a 30-foot square, `distracted` on a successful save; Tier 4 deals emotional damage at Quarter Mod each turn spent laughing. Tier 5 is out of scope this session.
- **Muffle:** Tier 0–4. Tier 4 is renamed **Assassin's Hush** (silences a 60-foot cube so an assassin can kill without alerting the building).
- **Descriptions** never name the save type; they say "save". The save field names it.
- **No spell is excluded individually.** The Arcane Trickster pool is: enchantment and illusion spells that use Arcana, plus a listed set of exceptions; advanced spells cannot be learned. Doom no longer uses Arcana; Hold Person is advanced.
- **Spontaneous casters** (Sorcerer, Bard) buy spells with points like the Wizard but need no lower versions, and may upgrade a version at level up by paying the difference. A Sorcerer who bought all lower versions would hold far fewer spells than a Wizard; a Bard has one half to three quarters of a Sorcerer's points (§6).
- **Upgrading** replaces the old version and pays the difference, for Sorcerers and Bards. **Full casters** (Wizard, Sorcerer, Druid, Cleric) learn up to their Tier; Bards and Arcane Tricksters stay at Tier 1 until level 5 or 6.
- **Prepared Caster** is defined in the glossary; **Arcane Study** (Wizard) and **Combat Trickery** (Arcane Trickster) are the approved ability texts (§5). Approved for you to merge.
- **Conditions last several turns**, so Stunned reads "loses its turn". The ladder is distracted, stunned, paralyzed (§12).
- **Rules are explained once:** a term and its rules are defined in one place; ability and spell text does not repeat them.
- **Cottonballs:** final list in §7.
- **Stumpy's spell book:** "Adept Healing Manual" (§9). Purify is dropped (Cleanse covers it); Stabilize is obsolete (merged into Heal); Diagnose is in the book but not in the Healing domain.
- **Mockery:** trimmed to Tier 0–2 for now. **Hearsay replaces Ears of the City** and is in the catalog; random casting times come with it (§10).
- **This round:** no unnecessary comments in YAML. Mage Hand fine work uses half your ranks in the skill; its combat maneuvers (bull rush, steal) use your casting skill check. Resisting a shove is an Athletics check. Resistance targets and durations follow Grace, Tier 5 permanent for one creature. Doom (ride's Tier 0–5 Morale series, the opposite of Bless) moves to the not-approved file. Hideous Laughter Tier 0–2 approved, Tier 2 renamed Uproar. Silent Portal series renamed **Muffle** and approved at Tier 0–4. **Diagnose** approved at Tier 0–2. `distracted` approved.

---

## 2. Applied to the catalog this round

| File | Change |
|---|---|
| `spells.yaml` | **Muffle** Tier 4 renamed Assassin's Hush. **Ears of the City** removed; **Hearsay** (Tier 0–2, `activation_time: 3d10 minutes`) added. Every description says "save" and never the save type. |
| `talents.yaml` | **Combat Trickery** (Arcane Trickster) and new **Arcane Study** (Wizard) carry the approved text. |
| `creatures_advancement.yaml` | Arcane Trickster loses `arcane_spellcasting`; Wizard gets `arcane_study` instead of `arcane_spellcasting`. Budgets were already right. |
| `creatures_glossary.md` | **Prepared Caster** added; Arcane Study trimmed. |
| `conditions_effect_names.yaml` | **stunned**: "The target loses its turn." |
| `abilities_design.md` | Random casting times (`"3d10 minutes"`) documented, copied from ride. |
| Data | Cottonballs (§7), Caelian (§8), Stumpy and Thora's book **Adept Healing Manual** (§9). |
| `spell_review/*.yaml` | Same save sweep. Hearsay moved from the drafts into the catalog. |

---

## 3. Repo checks

| Question | Finding |
|---|---|
| Carry capacity | Not defined. `creatures_design.md`: "Encumbrance: carry capacity from Strength has no consumer yet." |
| Rituals | Gold per Tier 25 / 50 / 200 / 800 / 3,000 / 12,000 and minutes 1 / 10 / 60 / 360 / 1,440 / 10,080 exist in `abilities_config.yaml`. The "Tier no higher than yours" limit is new. |
| Bonus guidelines | Written in §4 (new). |
| `distracted` | New condition (YAML at the end of Appendix A). |

---

## 4. Bonus guidelines (tentatively accepted; testing is done elsewhere)

| Bonus to | Rule | Tier 0 | 1 | 2 | 3 | 4 | 5 |
|---|---|---|---|---|---|---|---|
| Weapon or armor | Guidance bonus equal to the Tier; Tier 0 grants +1 | +1 | +1 | +2 | +3 | +4 | +5 |
| Attribute | Guidance, Tier × 2 (Tier 0 = 0.5) | +1 | +2 | +4 | +6 | +8 | +10 |
| Skill | same as attribute | +1 | +2 | +4 | +6 | +8 | +10 |
| Saves | same as attribute (Resistance) | +1 | +2 | +4 | +6 | +8 | +10 |

Weapon and armor bonuses are +1 at Tier 0 and Tier 1, so the Tiers must differ a lot in duration. Duration ladder already used by Resistance: 1 minute, rank minutes, rank × 10 minutes, rank hours, 1 day, rank days.

Other save-bonus spells to check against this rule: Cleanse Tier 0 (+1 to saves against afflictions), Divine Favor, Ward.

---

## 5. Arcane Study and Combat Trickery (approved)

```yaml
Combat Trickery:
  type: talent
  description: "You become a prepared caster and can cast memorized spells without needing a ritual circle. You start with Quarter Intelligence plus 4 Arcane Study Points and gain an additional 2 Arcane Study Points each level. You are limited to learning simple arcane spells from the enchantment school, illusion subschool, or the following list: Message, Muffle, Mage Hand, Sift, Grease, Obscuring Mist, Darkness, Dimensional Space, Grace and Latchwork."

Arcane Study:
  type: talent
  description: "You become a prepared caster and can cast memorized spells without needing a ritual circle. You start with Half Intelligence plus 5 Arcane Study Points and gain an additional Arcane Study Points equal to your class level squared. You can learn any arcane spell including advanced spells."
```

The Arcane Trickster no longer has Arcane Spellcasting; Combat Trickery replaces it. Sorcerers keep Arcane Spellcasting. The glossary defines **Prepared Caster**, the lower-version rule, the ban on advanced spells and the one-day (8 hour) study swap.

**Check:** Combat Trickery says "Quarter Intelligence plus 4, and 2 more each level". The class budget `int / 4 + 2 * level + 2` equals that (level 3 gives the first 4 + 2 × 1... i.e. +2 per level after the first).

---

## 7. Cottonballs (Bard 4)

12 points: Vicious Mockery (1), Biting Words (2), Lesser Illusion, the Illusionary Image (2), Lesser Dimensional Painting standing in for Vacuous Vessel (2), Modest Hearsay (2), Detect Overt Magic (1), Timely Inspiration (2). Applied to `data/creatures_data_pcs.yaml`; no Tier 2 at level 4.

---

## 8. Caelian di Soliastres (NPC doppelganger, Tier 3, borrowed Wizard 4, 31 points)

Applied to `data/creatures_data_npcs.yaml`; the spell book is in `data/equipment_data.yaml` (id 2025, ritual book, `inscribed_spells`).

| Series | Tiers | Points |
|---|---|---|
| Detect Magic (Detect Overt Magic, Stationary Magic, Magic Signatures) | 0–2 | 7 |
| Charm | 0–2 | 7 |
| Sift | 0 | 1 |
| Message | 0–1 | 3 |
| Hearsay | 0–1 | 3 |
| Disguise | 0–1 | 3 |
| Phantasm | 0–1 | 3 |
| Giggles | 0 | 1 |
| Fire Dart | 0 | 1 |

**29 of 31 points.** Your list said "Search (Sift) 0–1" but Sift has only Tier 0 on this branch (Search with more Tiers exists on ride), so 2 points are unspent. Suggest Light and Mage Hand at Tier 0.

Spell book (ritual only, Tier 3 or lower): Scry 0–3, See Magic, Hearsay 0–2, Diagnose 0–2, Charm 3, Command 0–3, Confusion 0–3, Fear 0–3, Distract 0–3, Beguiling Gift 0–3, Hideous Laughter and Uproar, Phantasm 2–3, Disguise 2–3, Illusion 0–3, Dimensional Space 0–3, Darkness 0–3, Light 0–3, Muffle 0–3, Mage Hand 0–3, Fire 1–3, Dazzle 1–2. Search 2–3 is missing until Search comes over from ride; Surface Thoughts, Locate, Lore and Omen are not approved.

---

## 9. Stumpy's spell book: "Adept Healing Manual"

Replaces the "Book of Surgery" ritual book carried by Stumpy (`data/equipment_data.yaml`) and Thora (`equipment_data.example.yaml`). It holds Surgery, Cleanse, Restoration, Heal and Diagnose at Tier 0–2 (15 versions, ids like `lesser_cleanse`).

---

## 10. Notes for implementing branches (no code written; this branch is documentation only)

1. **Random casting times:** Hearsay uses `activation_time: 3d10 minutes`. Port from ride: the validator regex `/\A\d+d\d+\s+(turns?|minutes?)\z/` in `lib/abilities/catalog.rb` (line ~210) and the resolver that rolls the dice and uses the maximum as the length. Without it the catalog fails to load on this branch.
2. **Spell rename:** `ears_of_the_city` becomes `modest_hearsay` (ride's `lib/data_migrations.rb` line ~99: `rename_known_spells!`). Data here already uses the new id.
3. **Arcane Study and Combat Trickery:** `arcane_study` is a new talent id in the Wizard progression; `arcane_spellcasting` leaves the Arcane Trickster progression. Update `spec/creatures/archetype_resolution_spec.rb:30` and `spec/creatures/granted_abilities_spec.rb:59-60,112` (they expect `arcane_spellcasting` for the Arcane Trickster). The AT pool is still driven by `extra_spells`; the text now also says "simple" spells, i.e. no `advanced: true`.
4. **Prepared Caster:** one day (8 hours) of study to forget one spell and/or learn one; learning needs all lower versions; the spell cannot be forgotten while another depends on it. Character sheets need a way to do this swap.
5. **Carry capacity:** maximum carry = 10 lb × Strength. No encumbrance rules yet.
6. **`distracted`:** in `conditions_effect_names.yaml`; add to the glossary. **Stunned** now means "loses its turn".
7. **`advanced: true`:** on a version; only Wizard and Sorcerer learn it. Mage Hand Tiers 4–5 and Hold Person carry it.
8. **Mage Hand:** the hand has its own Strength, Dexterity and speed; directing is a Main Action (free from Tier 3). **Combat maneuvers** (Bull Rush, Steal) are not defined yet; the hand uses your casting skill check. Steal can take an object or knock it away (easier).
9. **Sorcerer and Bard points:** change both classes' `spell_selection` to a point pool (`points` mode, cost doubling by Tier, no prerequisite, upgrading replaces the old version and pays the difference): Sorcerer `level * level + 5`, Bard `floor(level * level / 2) + 4`. Replace Vessa's and Ash's example lists with §6's.
10. **Resistance:** modifier uses `tier * 2`; check the Modifier Entry `add` supports it.
11. **Spell descriptions:** say "save", never the save type (swept in this branch).
12. **Specs were not run** on this branch (rspec unavailable here).

---

## 11. What else needs to be done

| # | Item | Who |
|---|---|---|
| 1 | Approve Mockery (Tier 0–2) | You |
| 2 | Choose Caelian's last 2 points (Light, Mage Hand?) | You |
| 3 | Search 2–3 for Caelian's book: bring Search over from ride | You decide |
| 4 | Define Bull Rush and Steal maneuvers (Mage Hand uses them) | You, then coding thread |
| 5 | Bard and Arcane Trickster Tier 2 at level 5 or 6 | You decide |
| 6 | Grease and Obscuring Mist have no Tier 0 (Arcane Trickster pool); Slick and Wisp proposed in Appendix C | You approve |
| 7 | Extra bard spells and Tier 0 spells in Appendix C | You review |
| 8 | Port random casting times, Hearsay rename, new abilities, point pools (§10) | Coding thread |
| 9 | Merge this branch; Arcane Study and Prepared Caster are approved | You (never `main` from me) |

Deferred: Tier 5 and higher, Diagnose beyond Tier 2.

---

## 12. Condition ladders

Each condition may carry `ladder: { less_severe, more_severe }` (the fields exist in Appendix B). Ladders: shaken, frightened, panicked · distracted, stunned, paralyzed · charmed, compelled, dominated · winded, tired, exhausted · dazzled, blind. `flustered` stays a separate penalty condition.

**Changed this round:** Regeneration (tier + 1 minor per turn, 1 moderate every 5 turns, 1 major per hour). Dazzled affects only attack rolls (including spell attack rolls) and Wisdom-based skill checks. Burning is now "Burning N" (N typically a quarter of the damage that set it alight; ends on a Dexterity save as a Main Action or submerging in water). Laughing fit is gone: spells now give `[stunned, prone]` and describe it as a laughing fit (a flavored condition, `abilities_design.md`). Every spell has verbal and somatic components unless stated. Each Athletics check to climb, pit included, moves a quarter of your speed.

---

## Appendix A. Spells exactly as they appear in the YAML (applied to the catalog)

```yaml
Mage Hand:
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
    - description: "A glowing incorporeal hand with Strength {hand_strength}, Dexterity {hand_dexterity} and a move speed of {hand_speed} lifts and moves one unattended object within range. It cannot enter another creature's square. It can be directed with a Main Action."
    - range: Medium
      description: "A glowing incorporeal hand with Strength {hand_strength}, Dexterity {hand_dexterity} and a move speed of {hand_speed} lifts and moves one unattended object within range, and can do fine work: open an unlocked container and attempt skill checks using half your ranks in that skill. It cannot enter another creature's square. It can be directed with a Main Action."
    - range: Medium
      description: "A glowing incorporeal hand with Strength {hand_strength}, Dexterity {hand_dexterity} and a move speed of {hand_speed} lifts and moves one unattended object within range, and can do fine work. It cannot enter another creature's square. It can be directed with a Main Action, which can also perform a bull rush or steal combat maneuver using your casting skill check."
    - range: Long
      target: "1"
      save:
        - attribute: str
          fail: "0"
          success: "0"
      description: "A glowing incorporeal hand with Strength {hand_strength}, Dexterity {hand_dexterity} and a move speed of {hand_speed} lifts and moves one object, or one creature that fails a save, within range, and can do fine work. You direct it as a free action, which can also perform a bull rush or steal combat maneuver using your casting skill check."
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
  prefix: [Trivial, Lesser, Simple, Improved, Advanced, Superior]
  school: pneumancy
  range: Touch
  target: "1"
  duration: rank minutes
  skills: [perform_, arcana, healing, nature]
  effect_hash:
    bonus: "tier * 2"
  modifiers:
    - { target: save, type: Guidance, descriptors: [all], add: "tier * 2" }
  variant_overrides:
    - { description: "One touched creature gains a +{bonus} Guidance bonus to all saving throws." }
    - { description: "One touched creature gains a +{bonus} Guidance bonus to all saving throws." }
    - { range: Close, target: "2", description: "Up to 2 creatures within range gain a +{bonus} Guidance bonus to all saving throws." }
    - { range: Close, target: "4", duration: rank hours, description: "Up to 4 creatures within range gain a +{bonus} Guidance bonus to all saving throws." }
    - { range: Close, target: all, duration: rank hours, description: "Every ally within range gains a +{bonus} Guidance bonus to all saving throws." }
    - { range: Close, target: all, duration: 24 hours, description: "Every ally within range gains a +{bonus} Guidance bonus to all saving throws. If you choose only one creature, the bonus is permanent." }
  description: "Grant a Guidance bonus to all saving throws."

Hideous Laughter:
  type: spell
  tier: [0, 1, 2]
  name: [Giggles, Hideous Laughter, Uproar]
  school: enchantment
  range: Medium
  target: "1"
  properties: [language_dependent]
  save:
    - attribute: wis
      fail: [stunned, prone]
      success: "0"
  target_escape_save:
    action: full turn
    attribute: wis
  duration: rank turns
  skills: [arcana, perform_]
  variant_overrides:
    - range: Close
      duration: "1 turn"
      save:
        - attribute: wis
          fail: distracted
          success: "0"
      target_escape_save: null
      description: "One creature within range makes a save or is distracted."
    - description: "One creature within range makes a save or is stunned and prone in a laughing fit. At the start of each of its turns it may spend a full round action to save again and end it."
    - target: null
      area:
        shape: square
        size: 2
        anchor: point
      description: "Every creature in a 10-foot square within range makes a save or is stunned and prone in a laughing fit."
  description: "Laughter that leaves its targets helpless."

Muffle:
  type: spell
  tier: [0, 1, 2, 3, 4]
  name: [Silent Portal, Hushed Steps, Silent Entry, Muffled Room, Assassin's Hush]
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
      description: "Creates a 10-foot-radius bubble around you, moving with you, in which sound cannot escape but can still be heard inside. You can talk and cast spells inside without alerting creatures outside, and doors, locks and floors inside make no sound outside."
    - range: Medium
      target: null
      area:
        shape: square
        size: 8
        anchor: point
      duration: rank hours
      description: "Creates a stationary 40-foot cube bubble within range in which sound cannot escape but can still be heard inside. A spell you cast inside the bubble can have its area reduced so that it remains inside the bubble."
    - range: Medium
      target: null
      area:
        shape: square
        size: 12
        anchor: point
      duration: rank hours
      description: "As Muffled Room in a 60-foot cube, and enemies inside the bubble cannot speak or cast spells with verbal components."
  description: "Keep a break-in quiet: silent doors and steps, then bubbles of silence."

Diagnose:
  type: spell
  tier: [0, 1, 2]
  prefix: [Trivial, Lesser, Standard]
  school: augury
  range: Touch
  target: "1"
  duration: rank minutes
  skills: [healing]
  effect_hash:
    bonus: "tier * 2"
  variant_overrides:
    - description: "Identify any non-magical conditions affecting the touched creature and their severity. Treatments against those conditions gain a +{bonus} Guidance bonus."
    - { range: Close, duration: "rank*10 minutes", description: "Identify any conditions affecting the creature and their severity. Treatments against those conditions gain a +{bonus} Guidance bonus." }
    - { range: Medium, duration: rank hours, description: "Attempt to scry the source of the conditions affecting the creature. You may make a knowledge check to identify its creature type with a +{bonus} Guidance bonus, and treatments against those conditions gain a +{bonus} Guidance bonus." }
  description: "Read the conditions affecting a creature."

Hearsay:
  type: spell
  tier: [0, 1, 2]
  prefix: [Faint, Modest, Full]
  school: augury
  activation_time: 3d10 minutes
  duration: instant
  skills: [perform_woodwind, perform_oratory]
  variant_overrides:
    - description: "Only works in a town or larger settlement. Play and speak aloud, then roll a spell check. One tier 0 spirit per success is drawn to listen. Tell them something, true or false; how it lands depends on each spirit's preferences and what it already knows, and it may improve their attitude toward you or pass among them as a rumor. On a Critical, one spirit also answers one yes-or-no question about what it has seen. Once per month in the same settlement."
    - description: "Only works in a town or larger settlement. Play and speak aloud, then roll a spell check. One spirit of tier 1 or lower per success is drawn to listen. Tell them something, true or false; how it lands depends on each spirit's preferences and what it already knows. Each also answers one yes-or-no question about what it has seen. Once per week in the same settlement."
    - description: "Only works in a town or larger settlement. Play and speak aloud, then roll a spell check. One spirit of tier 2 or lower per success is drawn to listen. Tell them something, true or false; how it lands depends on each spirit's preferences and what it already knows. Each also answers two yes-or-no questions about what it has seen. Once per day in the same settlement."

Combat Trickery:
  type: talent
  description: "You become a prepared caster and can cast memorized spells without needing a ritual circle. You start with Quarter Intelligence plus 4 Arcane Study Points and gain an additional 2 Arcane Study Points each level. You are limited to learning simple arcane spells from the enchantment school, illusion subschool, or the following list: Message, Muffle, Mage Hand, Sift, Grease, Obscuring Mist, Darkness, Dimensional Space, Grace and Latchwork."

Arcane Study:
  type: talent
  description: "You become a prepared caster and can cast memorized spells without needing a ritual circle. You start with Half Intelligence plus 5 Arcane Study Points and gain an additional Arcane Study Points equal to your class level squared. You can learn any arcane spell including advanced spells."

Mage Hand Legerdemain:
  type: talent
  description: "When you cast any Mage Hand spell the hand can be invisible and your hand can enter unwilling creature's square regardless of spell tier. The hand can use your Dexterity score and your skill ranks instead of the spell's but with a -1 Circumstance penalty."

# conditions_effect_names.yaml (under Effect Names)
  distracted:
    description: "The target is distracted: it may take only one Main Action on its turn instead of two, and cannot take reactions."
    mechanics:
      - kind: flag
        flag: single_main_action
      - kind: flag
        flag: cannot_react
```

---

## Appendix B. Every condition (Effect Name), exactly as in the YAML

```yaml
Effect Names:

  regenerating:
    description: "Each turn the creature mends minor damage equal to its tier plus 1, 1 moderate every 5 turns, and 1 major every hour. Suppressed while it carries unhealed acid or fire damage (which still heals normally)."
    mechanics:
      - kind: display
        text: "Regeneration: tier + 1 minor per turn, 1 moderate every 5 turns, 1 major every hour; stops while unhealed acid or fire damage remains."

  blind:
    description: "The target cannot see; all sight-based perception fails."
    ladder: { less_severe: dazzled }
    mechanics:
      - kind: reroll
        scope: successes_and_criticals

  dazzled:
    description: "The target suffers a minor penalty to attack rolls and Wisdom-based skill checks."
    ladder: { more_severe: blind }
    mechanics:
      - kind: modifier
        modifier_type: Circumstance
        amount: -1
        applies_to: [attack_checks, wis_skill_checks]
        notes: "Attack checks include attack rolls made with spells."

  deafened:
    mechanics:
      - kind: reroll
        scope: successes_and_criticals
        applies_to: [initiative]
        amount: -1
      - kind: modifier
        modifier_type: Circumstance
        amount: -2
        applies_to: [verbal_spell_checks]

  stunned:
    description: "The target loses its turn."
    ladder: { less_severe: distracted, more_severe: paralyzed }
    mechanics:
      - kind: set_value
        target: combat_dice
        value: 0

  paralyzed:
    ladder: { less_severe: stunned }
    mechanics:
      - kind: flag
        flag: cannot_act
      - kind: modifier
        modifier_type: Circumstance
        amount: 2
        applies_to: [attacks_against]

  prone:
    mechanics:
      - kind: modifier
        modifier_type: Circumstance
        amount: -2
        applies_to: [ranged_attacks_against]
      - kind: modifier
        modifier_type: Circumstance
        amount: 2
        applies_to: [melee_attacks_against]

  # Fear ladder: (-1) shaken, (-2, must flee) frightened, (-3, must flee, drop held items) panicked
  shaken:
    description: "The target is shaken, suffering a -1 Morale penalty on all checks."
    ladder: { more_severe: frightened }
    mechanics:
      - kind: modifier
        modifier_type: Morale
        amount: -1
        applies_to: [attack_checks, ability_checks, spell_checks]

  frightened:
    description: "The target is frightened, suffering a -2 Morale penalty on all checks and must flee from the source of the effect."
    ladder: { less_severe: shaken, more_severe: panicked }
    mechanics:
      - kind: modifier
        modifier_type: Morale
        amount: -2
        applies_to: [attack_checks, ability_checks, spell_checks]

  panicked:
    description: "The target is panicked, suffering a -3 Morale penalty on all checks, must flee from the source of the effect, and must drop anything held in its hands."
    ladder: { less_severe: frightened }
    mechanics:
      - kind: modifier
        modifier_type: Morale
        amount: -3
        applies_to: [attack_checks, ability_checks, spell_checks]

  flustered:
    description: "The target is rattled and distracted, suffering a penalty to its rolls until the condition ends."
    mechanics:
      - kind: modifier
        modifier_type: Circumstance
        amount: -2
        applies_to: [attack_checks, ability_checks, spell_checks]

  distracted:
    description: "The target is distracted: it may take only one Main Action on its turn instead of two, and cannot take reactions."
    ladder: { more_severe: stunned }
    mechanics:
      - kind: flag
        flag: single_main_action
      - kind: flag
        flag: cannot_react

  confused:
    description: "The target acts unpredictably and cannot take reactions. At the start of its turn it rolls a d10: 1-3 it attacks the nearest creature, 4-5 it attacks itself, 6-7 it moves in a random direction, 8 it does nothing, 9-10 it acts normally."
    mechanics:
      - kind: display
        text: "No reactions. d10 each turn: 1-3 attack nearest, 4-5 attack self, 6-7 move randomly, 8 nothing, 9-10 act normally."

  cursed:
    description: "The target carries a curse (an affliction of the curse category) whose effect the spell that laid it describes."
    mechanics:
      - kind: display
        text: "Cursed; see the spell for its penalty."

  burning:
    description: "The target is on fire and takes N fire damage at the start of each of its turns, written Burning N (Burning 3 deals 3). N is typically one quarter of the damage taken from the effect that set it alight. It ends when the target makes a Dexterity save (a Main Action) or submerges itself in water."
    metadata: { burning: "N, required: the damage per turn" }
    mechanics:
      - kind: display
        text: "Burning N: N fire damage at the start of each turn. Ends on a Dexterity save (Main Action) or submersion in water."

  charmed:
    description: "The target treats the caster as a trusted ally."
    ladder: { more_severe: compelled }
    mechanics:
      - kind: display

  silenced:
    mechanics:
      - kind: flag
        flag: cannot_speak
      - kind: flag
        flag: cannot_cast_verbal

  hampered:
    description: "Half speed and cannot run."
    mechanics:
      - kind: scale_value
        target: movement
        factor: 0.5
      - kind: flag
        flag: cannot_run

  held:
    description: "Cannot move. An Athletics check as a Main Action breaks free."
    mechanics:
      - kind: set_value
        target: movement
        value: 0
      - kind: modifier
        modifier_type: Circumstance
        amount: -2
        applies_to: [str_checks, dex_checks]
      - kind: modifier
        modifier_type: Circumstance
        amount: 2
        applies_to: [melee_attacks_against, ranged_attacks_against]
      - kind: flag
        flag: cannot_run

  frozen:
    description: "Encased in ice: cannot move or act except to break free with an Athletics check as a Main Action; breaking free leaves it hampered."
    mechanics:
      - kind: set_value
        target: movement
        value: 0
      - kind: flag
        flag: cannot_run
      - kind: modifier
        modifier_type: Circumstance
        amount: 4
        applies_to: [melee_attacks_against, ranged_attacks_against]

  pinned:
    description: "Cannot act except to break free with an Athletics check as a Main Action; breaking free leaves it held."
    mechanics:
      - kind: set_value
        target: movement
        value: 0
      - kind: flag
        flag: cannot_run
      - kind: modifier
        modifier_type: Circumstance
        amount: 4
        applies_to: [melee_attacks_against, ranged_attacks_against]

  believes_illusion:
    description: "The target perceives the illusion as real."
    mechanics:
      - kind: display

  dominated:
    description: "Dominated by a caster's Charm: it obeys the caster's commands."
    ladder: { less_severe: compelled }
    mechanics:
      - kind: display
        text: "Obeys its dominator. Resolved by the DM."

  compelled:
    ladder: { less_severe: charmed, more_severe: dominated }
    mechanics:
      - kind: display

  in_pit:
    mechanics:
      - kind: display
        text: "Escape: Main Action Athletics check to climb. Each check moves the target a quarter of its speed up the pit wall. Each Fumble drops the target to the bottom and triggers Combat's *Apply Falling Damage* against the pit's `depth × 5` feet, using the metadata's `falling_modifier`. The check carries a Guidance Penalty (the metadata's `penalty`, typically the spell's tier). On entry, the target also takes falling damage for the full depth. Metadata: `depth` (in 5-foot squares), `penalty` (Athletics Guidance Penalty), `falling_modifier` (per-10-feet damage adjustment — 0 for a normal pit, 1 for spiked, etc.)."

  trapfinding:
    mechanics:
      - kind: flag
        flag: detects_magical_traps_and_illusions

  rage:
    mechanics:
      - kind: modifier
        modifier_type: Circumstance
        amount: "1 + level / 3"
        applies_to: [damage_reduction]
      - kind: modifier
        modifier_type: Circumstance
        amount: "1 + level / 2"
        applies_to: [damage_resilience]
      - kind: flag
        flag: raging

  # Fatigue track (lib/conditions/instance.rb FATIGUE_TRACK): winded → tired →
  # exhausted. Gaining fatigue moves up one stage (or straight to the stage
  # applied, if higher); gaining it while exhausted adds unconscious. Each
  # stage's duration comes from the Effect that grants it.
  winded:
    description: "Fatigue track stage 1 of 3: Strength, Combat Pool and speed reduced by 25%. Gaining fatigue again moves to tired."
    ladder: { more_severe: tired }
    mechanics:
      - kind: scale_value
        target: str
        factor: 0.75
      - kind: scale_value
        target: combat_pool
        factor: 0.75
      - kind: scale_value
        target: speed
        factor: 0.75
      - kind: flag
        flag: fatigued

  tired:
    description: "Fatigue track stage 2 of 3: Strength, Combat Pool and speed reduced by 50%. Gaining fatigue again moves to exhausted."
    ladder: { less_severe: winded, more_severe: exhausted }
    mechanics:
      - kind: scale_value
        target: str
        factor: 0.5
      - kind: scale_value
        target: combat_pool
        factor: 0.5
      - kind: scale_value
        target: speed
        factor: 0.5
      - kind: flag
        flag: fatigued

  exhausted:
    description: "Fatigue track stage 3 of 3: Strength, Combat Pool and speed reduced by 75%. Gaining fatigue again moves to unconscious."
    ladder: { less_severe: tired }
    mechanics:
      - kind: scale_value
        target: str
        factor: 0.25
      - kind: scale_value
        target: combat_pool
        factor: 0.25
      - kind: scale_value
        target: speed
        factor: 0.25
      - kind: flag
        flag: fatigued

  # Not on the fatigue track.
  unconscious:
    description: "Helpless and unaware. Strength, Dexterity, Wisdom, Intelligence and Combat Pool are 0."
    mechanics:
      - kind: flag
        flag: cannot_act
      - kind: flag
        flag: helpless
      - kind: flag
        flag: unaware
      - kind: set_value
        target: str
        value: 0
      - kind: set_value
        target: dex
        value: 0
      - kind: set_value
        target: wis
        value: 0
      - kind: set_value
        target: int
        value: 0
      - kind: set_value
        target: combat_pool
        value: 0

  martial_devotion:
    mechanics:
      - kind: modifier
        modifier_type: Competency
        amount: "1 + level / 4"
        applies_to: [attack]
      - kind: flag
        flag: martial_devotion

  strength_devotion:
    mechanics:
      - kind: modifier
        modifier_type: Morale
        amount: 2
        applies_to: [str]
      - kind: modifier
        modifier_type: Morale
        amount: 2
        applies_to: [con]
      - kind: flag
        flag: strength_devotion


  unaware:
    description: "The target has yet to act in combat."
    mechanics:
      - kind: flag
        flag: unaware

  blindspot:
    description: "The creature is invisible to one or more observers; an affected observer cannot see it and treats it as unseen."
    mechanics:
      - kind: flag
        flag: unseen
      - kind: display
        text: "The creature is unseen by each observer that failed its save. The DM adjudicates the consequences of invisibility (attacks against the unseen creature, the creature's own attacks, Perception to locate it, etc.)."

  blurred:
    description: "The creature's form is blurred; Aces rolled on attacks against it are rerolled, blunting decisive blows."
    mechanics:
      - kind: reroll
        scope: criticals
        applies_to: [attacks_against]
        amount: -1

  shielded:
    description: "An incorporeal floating shield hovers beside the creature. Its caster controls it, spending Reservoir dice as a reaction to interpose it and block an attack made against this creature."
    mechanics:
      - kind: display
        text: "The shielding caster may block attacks against this creature with Reservoir dice (an Ally Defense)."

  ward:
    description: "Protected by a Ward — temporary hit points that absorb damage until the spell expires."
    mechanics:
      - kind: display
        text: "Has temporary hit points from Ward; they and this condition fade together when the spell expires."

  # Advanced / Superior Challenge on a critically failed Wisdom save.
  frenzied:
    description: "Frenzied by a Glory caster's challenge: it deals +4 damage but takes a -2 Competency penalty."
    mechanics:
      - kind: modifier
        modifier_type: Morale
        amount: 4
        applies_to: [damage]
      - kind: modifier
        modifier_type: Competency
        amount: -2
        applies_to: [attack, ability_checks, spell_checks]

  frenzied_superior:
    description: "Frenzied by a Superior Challenge: it deals +5 damage but takes a -3 Competency penalty."
    mechanics:
      - kind: modifier
        modifier_type: Morale
        amount: 5
        applies_to: [damage]
      - kind: modifier
        modifier_type: Competency
        amount: -3
        applies_to: [attack, ability_checks, spell_checks]

  challenged:
    description: "Challenged by a Glory caster: it must attack only that caster, who deals bonus damage to it."
    mechanics:
      - kind: display
        text: "Must attack only its challenger. Ends if the challenger is out of range."

  jingled:
    description: "A tune is stuck in the target's head: a Circumstance penalty to its reactions and Perception checks, and at higher Tiers to Intelligence saves and concentration checks."
    mechanics:
      - kind: display
        text: "Penalty to reactions and Perception (and, by Tier, Intelligence saves and concentration)."

  spiritual_weapon:
    description: "A floating spiritual weapon hovers under the creature's control, ready to strike when the creature channels it."
    mechanics:
      - kind: display
        text: "As a Main Action the creature may channel the weapon to attack, spending its own Combat Pool dice. It fades when its time runs out."
```

---

## Appendix C. Drafts for review: extra bard spells, Tier 0 spells, divination spells

Not loaded by the server. `Hideous Laughter Higher Tiers` is the deferred Tier 3–4. The old Muffle proposals (quiet one creature's footfalls) are superseded by the Muffle series. Scry is the current catalog entry, shown first.

```yaml
Scry:
  type: spell
  tier: [0, 1, 2, 3]
  prefix: [Petty, Lesser, Basic, Improved]
  school: augury
  target: [self, self, "1", "1"]
  duration: rank minutes
  resolution: dm
  area: { shape: circle, size: "rank", anchor: point }
  variant_overrides:
    - range: "50*rank"
      description: "See a remote location. Requires an unobstructed path. The location is not illuminated, and darkvision and other senses do not function through the scry."
    - range: "100*rank"
      description: "See a remote location. Requires an unobstructed path. Provides minor illumination visible only to the scrier; darkvision and other senses do not function through the scry. The line can make small bends around trees, but cannot change direction more than 10 degrees from the direct path."
    - range: "200*rank"
      save:
        - attribute: cha
          save_target: target
          fail: "0"
          success: "0"
      description: "See a remote location regardless of light level as though you had darkvision. May target a creature or a location within range. A targeted creature gets a save to negate the spell unless the caster has a piece of the target's body (hair, blood, etc.). Targeting a creature out of range fails, and the caster cannot tell a successful save from an out-of-range target."
    - range: "1000*rank"
      save:
        - attribute: cha
          save_target: target
          fail: "0"
          success: "0"
      description: "See a remote location regardless of light level as though you had darkvision. May target a creature or a location within range. A targeted creature gets a save to negate the spell unless the caster has a piece of the target's body (hair, blood, etc.). Caster knows if target made a successful save. All senses can see through the scry as though the creature was in the target location as do any other detection spells."

Hideous Laughter Higher Tiers:
  type: spell
  tier: [3, 4]
  name: [Hysterical Laughter, Cruel Laughter]
  school: enchantment
  range: Medium
  properties: [language_dependent]
  save:
    - attribute: wis
      fail: [stunned, prone]
      success: distracted
  duration: rank turns
  skills: [arcana, perform_]
  variant_overrides:
    - target: null
      area: { shape: square, size: 6, anchor: point }
      description: "Every creature in a 30-foot square within range makes a save or falls prone in a laughing fit; one that succeeds is distracted."
    - target: null
      area: { shape: square, size: 6, anchor: point }
      damage_type: emotional
      damage_mod: quarter
      description: "As Hysterical Laughter, and each creature in a laughing fit takes emotional damage at the start of each turn it spends laughing."
  description: "Laughter that leaves its targets helpless."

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

Lull:
  type: spell
  tier: [0, 1, 2]
  prefix: [Trivial, Lesser, Standard]
  school: enchantment
  range: Close
  target: "1"
  properties: [language_dependent]
  save:
    - attribute: wis
      fail: "0"
      success: "0"
  duration: "1 turn"
  skills: [arcana, perform_]
  variant_overrides:
    - description: "One creature within range makes a save or cannot take aggressive actions until the start of its next turn."
    - { duration: rank turns, description: "One creature within range makes a save or cannot take aggressive actions for the duration." }
    - { range: Medium, target: null, area: { shape: square, size: 2, anchor: point }, duration: rank turns, description: "Every creature in a 10-foot square within range makes a save or cannot take aggressive actions for the duration." }
  description: "Calm a creature's hostility."

Daze:
  type: spell
  tier: [0, 1, 2]
  prefix: [Trivial, Lesser, Standard]
  school: enchantment
  range: Close
  target: "1"
  save:
    - attribute: wis
      fail: "0"
      success: "0"
  duration: "1 turn"
  skills: [arcana, perform_]
  variant_overrides:
    - description: "One creature within range makes a save or cannot take reactions until the start of its next turn."
    - description: "One creature within range makes a save or loses its Move Action on its next turn."
    - { range: Medium, target: null, area: { shape: square, size: 2, anchor: point }, description: "Every creature in a 10-foot square within range makes a save or loses its Move Action on its next turn." }
  description: "Leave a creature briefly stunned."

Echo:
  type: spell
  tier: [0, 1, 2]
  prefix: [Faint, Lesser, Standard]
  school: resonance
  range: Close
  target: "1"
  duration: rank turns
  skills: [perform_, arcana]
  variant_overrides:
    - description: "Throw your voice so it seems to come from a point within range."
    - { range: Medium, description: "Throw your voice, or any sound you can make, so it seems to come from a point within range, and it can carry a short phrase." }
    - { range: Long, duration: rank minutes, description: "Throw your voice so it seems to come from a point within range, and it can carry a conversation. Creatures that fail a Perception check against your casting skill check cannot tell where it really comes from." }
  description: "Throw a sound to a place you choose."

Rally:
  type: spell
  tier: [0, 1, 2]
  prefix: [Trivial, Lesser, Standard]
  school: enchantment
  polarity: positive
  range: Close
  target: "1"
  duration: rank turns
  skills: [perform_]
  variant_overrides:
    - description: "One ally within range is no longer shaken."
    - { target: "3", description: "Up to 3 allies within range are no longer shaken or frightened." }
    - { target: all, description: "Every ally within range is no longer shaken, frightened or panicked, and gains a +1 Morale bonus to checks for the duration." }
  description: "Steady allies against fear."

Glamour:
  type: spell
  tier: [0, 1, 2]
  prefix: [Faint, Lesser, Standard]
  school: enchantment
  range: Self
  target: self
  duration: rank hours
  skills: [arcana, perform_act]
  variant_overrides:
    - description: "Change small details of your appearance: hair, scent, voice or the colour of your clothes."
    - description: "Change your apparent age, build or complexion."
    - description: "Change your apparent race or sex, within the same size."
  description: "Subtly reshape how others perceive you."

Dissonance:
  type: spell
  tier: [0, 1, 2]
  prefix: [Trivial, Lesser, Standard]
  school: resonance
  range: Close
  target: "1"
  save:
    - attribute: con
      fail: deafened
      success: "0"
  duration: "1 turn"
  skills: [perform_]
  damage_type: sonic
  variant_overrides:
    - description: "One creature within range makes a save or is deafened until the start of its next turn."
    - { duration: rank turns, description: "One creature within range makes a save or is deafened for the duration." }
    - { range: Medium, target: null, area: { shape: square, size: 2, anchor: point }, duration: rank turns, damage_mod: quarter, description: "Every creature in a 10-foot square within range takes sonic damage and makes a save or is deafened for the duration." }
  description: "A discordant blast of sound."

Benediction:
  type: spell
  tier: [0, 1, 2]
  prefix: [Trivial, Lesser, Standard]
  school: pneumancy
  polarity: positive
  range: Close
  target: "1"
  duration: rank turns
  skills: [perform_, healing]
  variant_overrides:
    - description: "One ally within range gains a +1 Morale bonus to its next check."
    - { target: "3", description: "Up to 3 allies within range gain a +1 minor Providence bonus on all checks." }
    - { target: all, description: "Every ally within range gains a +1 minor Providence bonus on all checks." }
  description: "A blessing delivered in song."

Grasp:
  type: spell
  tier: [0, 1, 2]
  prefix: [Trivial, Lesser, Standard]
  school: transmutation
  range: Touch
  target: "1"
  duration: rank turns
  skills: [perform_]
  effect_hash:
    bonus: "tier * 2"
  variant_overrides:
    - description: "One touched creature gains a +{bonus} Guidance bonus to Climb checks."
    - description: "One touched creature gains a +{bonus} Guidance bonus to Climb and Athletics checks."
    - { range: Close, target: "3", description: "Up to 3 creatures within range gain a +{bonus} Guidance bonus to Climb and Athletics checks." }
  description: "Boost a creature's grip and climbing."

Whisper:
  type: spell
  tier: [0, 1, 2]
  prefix: [Faint, Lesser, Standard]
  school: augury
  range: Self
  target: self
  duration: rank turns
  skills: [arcana, perform_]
  variant_overrides:
    - description: "Hear whispers and quiet conversations within 30 feet as if you stood beside the speakers."
    - { duration: rank minutes, description: "Hear whispers and quiet conversations within 100 feet as if you stood beside the speakers, and pick out one speaker through background noise." }
    - { duration: "rank*10 minutes", description: "Hear whispers and quiet conversations within 300 feet as if you stood beside the speakers, and follow one conversation through walls." }
  description: "Hear what is meant to stay quiet."

Jeer:
  type: spell
  tier: 0
  school: enchantment
  range: Close
  target: "1"
  properties: [language_dependent]
  save:
    - attribute: wis
      fail: "0"
      success: "0"
  duration: "1 turn"
  skills: [arcana, perform_]
  description: "One creature within range makes a save or takes a -1 Circumstance penalty on its next attack."

Hurl:
  type: spell
  tier: 0
  school: transmutation
  range: Close
  target: "1"
  attack_roll: true
  damage_type: physical
  threshold: 1
  damage_mod: quarter
  duration: instant
  skills: [arcana]
  description: "Throw a small unattended object at a creature within range; an attack roll deals physical damage."

Script:
  type: spell
  tier: 0
  school: transmutation
  range: Touch
  target: object
  duration: instant
  skills: [arcana]
  description: "Write or copy a short message on a surface or page you touch, without a quill."

Sigil:
  type: spell
  tier: 0
  school: resonance
  range: Touch
  target: object
  duration: rank hours
  skills: [arcana]
  description: "Place a harmless mark on a surface you touch, visible only to you and creatures you choose."

Slick:
  type: spell
  tier: 0
  school: transmutation
  range: Close
  area: { shape: square, size: 1, anchor: point }
  duration: rank turns
  skills: [arcana, perform_]
  description: "A 5-foot square within range becomes slippery. Creatures in it take a -2 Circumstance penalty to combat checks."

Wisp:
  type: spell
  tier: 0
  school: transmutation
  range: Close
  area: { shape: square, size: 1, anchor: point }
  duration: rank turns
  skills: [arcana]
  description: "A 5-foot puff of mist within range lightly obscures the square."

Surface Thoughts:
  type: spell
  tier: [0, 1, 2, 3]
  prefix: [Trivial, Lesser, Standard, Improved]
  school: augury
  range: Close
  target: "1"
  save:
    - attribute: wis
      fail: "0"
      success: "0"
  duration: instant
  skills: [arcana]
  variant_overrides:
    - description: "Learn the single strongest emotion of one creature within range."
    - description: "Learn the single thought at the front of one creature's mind."
    - { duration: rank minutes, description: "Read the thoughts at the front of one creature's mind for the duration. A creature that succeeds on its save notices the probing." }
    - { range: Medium, target: rank, duration: rank minutes, description: "Read the thoughts at the front of the minds of up to rank creatures within range for the duration." }
  description: "Read what a creature is thinking right now."

Locate:
  type: spell
  tier: [0, 1, 2, 3]
  prefix: [Trivial, Lesser, Standard, Improved]
  school: augury
  range: Self
  target: self
  duration: rank minutes
  skills: [arcana]
  variant_overrides:
    - description: "Sense the direction of a familiar object within 100 feet."
    - description: "Sense the direction of a familiar object or creature within 500 feet."
    - { duration: rank*10 minutes, description: "Sense the direction and distance of a familiar object or creature within a mile." }
    - { duration: rank hours, description: "Sense the direction and distance of any object or creature you can describe within 10 miles." }
  description: "Point the way to something you are looking for."

Lore:
  type: spell
  tier: [0, 1, 2, 3]
  prefix: [Trivial, Lesser, Standard, Improved]
  school: augury
  range: Self
  target: self
  duration: instant
  skills: [arcana]
  variant_overrides:
    - description: "Recall one fact about a subject you can see that a commoner might know."
    - description: "Recall one fact about a subject you can see that a scholar might know."
    - description: "Recall two facts about a subject you can see, including one a specialist might know."
    - description: "Recall everything a specialist would know about a subject you can see."
  description: "Recall what is known about something."

Omen:
  type: spell
  tier: [0, 1, 2, 3]
  prefix: [Trivial, Lesser, Standard, Improved]
  school: augury
  activation_time: 1 minute
  range: Self
  target: self
  duration: instant
  skills: [arcana]
  variant_overrides:
    - description: "Ask whether a course of action in the next hour will go well or ill."
    - description: "Ask whether a course of action in the next day will go well or ill, and learn one reason."
    - description: "Ask about a course of action in the next three days and learn the reason and one danger."
    - description: "Ask about a course of action in the next week and learn the reasons and every danger you would face."
  description: "A brief glimpse of how an action will go."
```
