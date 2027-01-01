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
- **Slick and Wisp:** approved and in the catalog. Slick is Grease at Tier 0 lasting 1 turn. Wisp gives line of sight into or through its square partial concealment (reroll criticals); full concealment rerolls every success.
- **Approved and added this round:** Scry (revised Tier 1–3 text), Lull, Daze, Glamour, Grasp, Surface Thoughts, Locate and Omen. Removed: Echo, Dissonance, Benediction, Whisper, Hurl, Script, Sigil, Lore. Rally and Jeer are revised drafts awaiting approval.
- **Hearsay:** answers are about "what it knows"; the spirits are not compelled to speak honestly or accurately; for each spirit drawn, roll Town Spirits, then Spirit Interests (§14).
- **Mockery:** approved, Tier 0–2 (Vicious Mockery, Biting Words, Cutting Words). Not a concentration spell: it attacks once per cast. **Hearsay replaces Ears of the City** and is in the catalog.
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
| `spells.yaml` (this round) | **Mockery** is one series, no channel. **Hearsay** writes its shared opening once in `description_prefix`. |
| `combat_maneuvers/` (new) | Bull Rush and Steal (§13). |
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
Slick:
  type: spell
  tier: 0
  aspects: [object, area]
  school: transmutation
  range: Close
  target: ["1", null]
  area:
    - null
    - shape: square
      size: 2
      texture: grease.png
      on_enter:
        - attribute: dex
          fail: prone
          success: "0"
      on_end_of_turn:
        - attribute: dex
          fail: prone
          success: "0"
  save:
    - attribute: dex
      fail: prone
      success: "0"
  duration: "1 turn"
  skills: [arcana, perform_]
  items: [oil]
  description: "Cast on an object (a single creature or held item), the target is coated in slick grease — they suffer a -2 situational penalty on Athletics checks, gain a +2 situational bonus on Escape Artist checks for the duration, and must make a save on cast or fall prone. Cast on an area (a 10-foot square), the area is greased — creatures in the area when the spell is cast, ending their turn in the area, or moving through it must make a save or fall prone."

Wisp:
  type: spell
  tier: 0
  school: transmutation
  range: Close
  area: { shape: square, size: 1, anchor: point }
  duration: rank turns
  skills: [arcana]
  description: "A 5-foot puff of mist within range fills the square. Line of sight into or through the square suffers partial concealment."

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
      description: "See a remote location as though the light level was one step higher. Requires an unobstructed path. Darkvision and other senses do not function through the scry. The line can make small bends around trees, but cannot change direction more than 10 degrees from the direct path."
    - range: "200*rank"
      save:
        - attribute: cha
          save_target: target
          fail: "0"
          success: "0"
      description: "See a remote location as though the light level was Magically Illuminated. May target a creature or a location within range. A targeted creature gets a save to negate the spell unless the caster has a piece of the target's body (hair, blood, etc.). Targeting a creature out of range fails, and the caster cannot tell a successful save from an out-of-range target."
    - range: "1000*rank"
      save:
        - attribute: cha
          save_target: target
          fail: "0"
          success: "0"
      description: "See a remote location as though the light level was Magically Illuminated. May target a creature or a location within range. A targeted creature gets a save to negate the spell unless the caster has a piece of the target's body (hair, blood, etc.). Caster knows if target made a successful save. All senses can see through the scry as though the creature was in the target location as do any other detection spells."


Hearsay:
  type: spell
  tier: [0, 1, 2]
  prefix: [Faint, Modest, Full]
  school: augury
  activation_time: 3d10 minutes
  duration: instant
  skills: [perform_woodwind, perform_oratory]
  roll_table: [Town Spirits, Spirit Interests]
  description_prefix: "Only works in a town or larger settlement. Play and speak aloud, then roll a spell check."
  variant_overrides:
    - description: "One tier 0 spirit per success is drawn to listen. Tell them something, true or false; how it lands depends on each spirit's preferences and what it already knows, and it may improve their attitude toward you or pass among them as a rumor. On a Critical, one spirit also answers one yes-or-no question about what it knows. Once per month in the same settlement."
    - description: "One spirit of tier 1 or lower per success is drawn to listen. Tell them something, true or false; how it lands depends on each spirit's preferences and what it already knows. Each also answers one yes-or-no question about what it knows. Once per week in the same settlement."
    - description: "One spirit of tier 2 or lower per success is drawn to listen. Tell them something, true or false; how it lands depends on each spirit's preferences and what it already knows. Each answers two questions about what it knows with four or fewer words. Once per day in the same settlement."
  description_end: "Roll the Town Spirits table, then Spirit Interests, for each spirit drawn. The spirits are not compelled to speak honestly or accurately."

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
    - description: "One creature within range makes a save or cannot take aggressive actions until the start of its next turn. A hostile action directed at the target or its allies breaks the spell."
    - { duration: rank turns, description: "One creature within range makes a save or cannot take aggressive actions for the duration, and tries to persuade its allies not to attack. A hostile action directed at the target or its allies breaks the spell." }
    - { range: Medium, target: null, area: { shape: square, size: 2, anchor: point }, duration: rank turns, description: "Every creature in a 10-foot square within range makes a save or cannot take aggressive actions for the duration, and tries to persuade its allies not to attack. A hostile action directed at any target or its allies breaks the spell for that target." }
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
      fail: distracted
      fumble: stunned
      success: "0"
  duration: "1 turn"
  skills: [arcana, perform_]
  variant_overrides:
    - description: "One creature within range makes a save or is distracted until the start of its next turn; on a fumble it is stunned."
    - save:
        - attribute: wis
          fail: stunned
          fumble: paralyzed
          success: "0"
      description: "One creature within range makes a save or is stunned; on a fumble it is paralyzed."
    - range: Medium
      target: null
      area: { shape: square, size: 2, anchor: point }
      save:
        - attribute: wis
          fail: stunned
          fumble: paralyzed
          success: "0"
      description: "Every creature in a 10-foot square within range makes a save or is stunned; on a fumble it is paralyzed."
  description: "Leave a creature briefly stunned."


Glamour:
  type: spell
  tier: [0, 1, 2]
  prefix: [Faint, Lesser, Standard]
  school: enchantment
  activation_time: reaction
  range: [Close, Close, Long]
  target: ["1", null, rank]
  area: [null, { shape: square, size: 2, anchor: point }, null]
  save:
    - attribute: wis
      fail: believes_illusion
      success: "0"
  duration: ["1 minute", "rank*10 minutes", "rank hours"]
  skills: [arcana, perform_act]
  variant_overrides:
    - description: "One creature within range makes a save or sees you with a completely different appearance, that of any creature within one size category of you."
    - description: "Every creature in a 10-foot square within range makes a save or sees you as in Faint Glamour. You can also change your voice, or appear as an object such as a statue."
    - description: "Up to rank creatures within range make a save or see you as in Lesser Glamour. You can use each target's knowledge to shape the illusion, including correcting mannerisms and word choice."
  description: "Make others perceive you as someone else."


Grasp:
  type: spell
  tier: 1
  school: transmutation
  activation_time: reaction
  range: Close
  target: "1"
  duration: rank turns
  skills: [perform_]
  channel:
    mode: reservoir
    apply_on_cast: true
  reservoir:
    fill:
      source: channel_dice
      ratio: 1
    discharge:
      action: reaction
      amount: "2..dice_cap"
      description: "When the target makes a climb check, discharge {amount} Reservoir dice to add the caster's successes to the target's check."
  description: "The caster becomes a supporting roll on the target's climb check, adding their successes to the target's check. The initial cast resolves as a reaction to a climb check and applies the boost immediately; subsequent channels fill the Reservoir for additional boosts."


Surface Thoughts:
  type: spell
  tier: [0, 1, 2, 3]
  prefix: [Trivial, Lesser, Standard, Improved]
  school: augury
  range: Self
  area: { shape: cone, size: 6, anchor: caster }
  save:
    - attribute: wis
      fail: "0"
      success: "0"
  duration: [rank turns, rank turns, rank minutes, rank minutes]
  skills: [arcana]
  channel:
    mode: fire
    apply_on_cast: true
    retarget: true
    description: "Each turn, aim a new 30-foot cone. A creature makes only one save per cast."
  variant_overrides:
    - description: "Feel any strong emotions of creatures who fail their save. Creatures that make their save feel the intrusion."
    - description: "Hear the internal monologue of creatures who fail their saves. Creatures that make their save feel the intrusion."
    - description: "Hear the internal monologue of creatures who fail their saves. You can spend a main action searching their mind for the answer to one question on any creature that fumbled its save. Creatures that critically succeed on their save feel the intrusion."
    - description: "Hear the internal monologue of creatures who fail their saves. You can spend a main action searching their mind for the answer to one question on any creature that failed its save. Creatures of a higher tier than you that critically succeed on their save feel the intrusion."
  description: "Read what creatures are thinking right now."


Locate:
  type: spell
  tier: [0, 1, 2, 3]
  prefix: [Trivial, Lesser, Standard, Improved]
  school: augury
  range: [100, 500, 5280, 52800]
  target: self
  duration: [rank minutes, rank minutes, "rank*10 minutes", rank hours]
  skills: [arcana]
  variant_overrides:
    - description: "Sense the direction of an object. You can search for a generic object, or a specific object you have previously held or touched. A container made with 1 inch of lead will block the spell. The direction sensed does not account for changes in elevation."
    - description: "Sense the direction and distance of an object. You can search for a generic object, or a specific object you have previously held or touched. A container made with 1 inch of lead will block the spell. The direction sensed does not account for changes in elevation."
    - description: "Sense the direction and distance of an object, and its height relative to the ground. You can search for a generic object, or a specific object you have previously held or touched. Non-magical lead does not block the spell. You can also see the object and inspect its condition, but not anything around it."
    - description: "As Standard Locate, and you can search for any object you can describe."
  description: "Point the way to something you are looking for."


Omen:
  type: spell
  tier: [0, 1, 2, 3]
  prefix: [Trivial, Lesser, Standard, Improved]
  school: augury
  activation_time: main
  range: Self
  target: self
  duration: instant
  skills: [invocation]
  variant_overrides:
    - description: "The answer is \"good\", \"bad\" or \"unknown\"."
    - description: "The answer is a single word."
    - description: "The answer is a single sentence."
    - description: "The answer can be longer."
  description_prefix: "Ask about a course of action."
  description_end: "The answer comes from the perspective of your deity, or a deity of your choice. Casting this too often may draw the deity's ire."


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

## 6. Points for Wizard, Sorcerer and Bard, with example progressions

**Why the Bard had more spells than the Sorcerer:** the two were never tied together. The Sorcerer's "4 × level" and the Bard's per-Tier table (4/2, 5/3, 6/4, 6/5) were written separately, so at levels 1 and 2 the Bard's table (6 and 8 spells) equalled or beat the Sorcerer's (4 and 8). The point system below replaces both counts.

**Proposed system (tentative).** All three classes spend points on spell versions. A version costs 1 / 2 / 4 / 8 / 16 / 32 points at Tier 0 to 5.

| Class | Points | Lower versions needed? |
|---|---|---|
| Wizard | Intelligence ÷ 2 + level² + 5 | Yes, every lower version is bought |
| Sorcerer | level² + 5 | No |
| Bard | level² ÷ 2 (rounded down) + 4 | No; only spells that use a Perform skill |

The Sorcerer and Bard formulas use no attribute. They reproduce the earlier Charisma-based values for Charisma 16–19 exactly. **Upgrading** (author-confirmed, Bards too): at level up a Sorcerer or Bard may swap a version they know for a higher version of the same spell by paying the difference in cost (Tier 0 to 1 costs 1, 1 to 2 costs 2, 2 to 3 costs 4). The old version is replaced, so a character's points spent always equal the cost of the versions they hold. **Spell Tier limit:** full casters (Wizard, Sorcerer, Druid, Cleric) learn versions up to their Tier (levels 1–3 Tier 1, level 4 Tier 2). Bards and Arcane Tricksters stay at Tier 1 until level 5 or 6 (undecided which). I read the author's "start at tier till 5 or 6" this way; correct me if it means something else.

**Points by level**

| Level | Wizard, Intelligence 16 | Wizard, Intelligence 20 | Sorcerer | Bard | Bard ÷ Sorcerer |
|---|---|---|---|---|---|
| 1 | 14 | 16 | 6 | 4 | 67% |
| 2 | 17 | 19 | 9 | 6 | 67% |
| 3 | 22 | 24 | 14 | 8 | 57% |
| 4 | 29 | 31 | 21 | 12 | 57% |
| 5 | 38 | 40 | 30 | 16 | 53% |
| 6 | 49 | 51 | 41 | 22 | 54% |

A Sorcerer who bought every lower version would hold fewer spells than a Wizard of the same level, as required.

### Example progressions

Counts are spell versions known at each Tier (Tier 0 / Tier 1 / Tier 2). A name followed by `+` means the character also knows the lower version (one `+` per lower version).

**Lira Duskmoor, Wizard** (Intelligence 20; points 16 / 19 / 24 / 31; every lower version bought)

| Level | Points | Tier 0 / 1 / 2 | Spells known | Bought this level |
|---|---|---|---|---|
| 1 | 16 | 8 / 4 / 0 | Fire Bolt+, Telepathy+, Lesser Illusion+, Detect Stationary Magic+, Light, Mage Hand, Trivial Charm, Sift | all of these (16) |
| 2 | 19 | 9 / 5 / 0 | Fire Bolt+, Telepathy+, Lesser Illusion+, Detect Stationary Magic+, Lesser Charm+, Light, Mage Hand, Giggles, Sift | Lesser Charm (2), Giggles (1) |
| 3 | 24 | 10 / 7 / 0 | Fire Bolt+, Telepathy+, Lesser Illusion+, Detect Stationary Magic+, Lesser Charm+, Deft Hand+, Lesser Disguise+, Light, Giggles, Sift | Deft Hand (2), Faint Disguise (1), Lesser Disguise (2) |
| 4 | 31 | 11 / 8 / 1 | Fire Bolt+, Telepathy+, Lesser Illusion+, Detect Stationary Magic+, Standard Charm++, Bright Light+, Deft Hand+, Lesser Disguise+, Giggles, Darkness, Sift | Standard Charm (4), Bright Light (2), Darkness (1) |

**Vessa Thornbridge, Sorcerer** (points 6 / 9 / 14 / 21; no lower versions needed)

| Level | Points | Tier 0 / 1 / 2 | Spells known | Change this level |
|---|---|---|---|---|
| 1 | 6 | 2 / 2 / 0 | Fire Bolt, Lesser Charm, Message, Light | all of these (6) |
| 2 | 9 | 3 / 3 / 0 | Fire Bolt, Lesser Charm, Lesser Illusion, Message, Light, Mage Hand | Lesser Illusion (2), Mage Hand (1) |
| 3 | 14 | 4 / 5 / 0 | Fire Bolt, Lesser Charm, Lesser Illusion, Lesser Disguise, Detect Stationary Magic, Message, Light, Mage Hand, Sift | Lesser Disguise (2), Detect Stationary Magic (2), Sift (1) |
| 4 | 21 | 5 / 4 / 2 | Fire Burst, Standard Charm, Hideous Laughter+, Lesser Illusion, Lesser Disguise, Detect Stationary Magic, Message, Light, Mage Hand, Sift | Upgrade Fire Bolt to Fire Burst (+2), Lesser Charm to Standard Charm (+2); add Hideous Laughter (2) and Giggles (1) |

**Ash Windmere, Bard** (points 4 / 6 / 8 / 12; Perform-skill spells only)

| Level | Points | Tier 0 / 1 / 2 | Spells known | Change this level |
|---|---|---|---|---|
| 1 | 4 | 4 / 0 / 0 | Vicious Mockery, Trivial Charm, Light, Detect Overt Magic | all of these (4) |
| 2 | 6 | 4 / 1 / 0 | Vicious Mockery, Lesser Charm, Light, Detect Overt Magic, Sift | Trivial Charm to Lesser Charm (+1), Sift (1) |
| 3 | 8 | 4 / 2 / 0 | Biting Words, Lesser Charm, Light, Detect Overt Magic, Sift, Faint Illusion | Vicious Mockery to Biting Words (+1), Faint Illusion (1) |
| 4 | 12 | 4 / 4 / 0 | Biting Words, Lesser Charm, Modest Hearsay, Timely Inspiration, Light, Detect Overt Magic, Sift, Faint Illusion | Modest Hearsay (2), Timely Inspiration (2) |

**Comparison at level 4:** Bard 8 spells (12 points), Sorcerer 11 spells (21 points), Wizard 20 versions (31 points). Bard ÷ Sorcerer is 73% by spells and 57% by points. At levels 1–2 the Bard has as many spells as the Sorcerer because Tier 0 spells cost only 1 point, so spell count is a poorer yardstick than points. Cottonballs keeps both Vicious Mockery and Biting Words by paying for both (1 + 2) instead of upgrading.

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

**31 of 31 points** with Light and Mage Hand at Tier 0. Your list said "Search (Sift) 0–1"; Sift has only Tier 0 here, so Caelian has Sift 0 until you approve Search (§13).

Spell book (ritual only, Tier 3 or lower): Scry 0–3, See Magic, Hearsay 0–2, Diagnose 0–2, Charm 3, Command 0–3, Confusion 0–3, Fear 0–3, Distract 0–3, Beguiling Gift 0–3, Hideous Laughter and Uproar, Phantasm 2–3, Disguise 2–3, Illusion 0–3, Dimensional Space 0–3, Darkness 0–3, Light 0–3, Muffle 0–3, Mage Hand 0–3, Fire 1–3, Dazzle 1–2. Search 2–3 is missing until Search comes over from ride; Surface Thoughts, Locate, Lore and Omen are not approved.

---

## 9. Stumpy's spell book: "Adept Healing Manual"

Replaces the "Book of Surgery" ritual book carried by Stumpy (`data/equipment_data.yaml`) and Thora (`equipment_data.example.yaml`). It holds Surgery, Cleanse, Restoration, Heal and Diagnose at Tier 0–2 (15 versions, ids like `lesser_cleanse`).

---

## 10. Notes for implementing branches (no code written; this branch is documentation only)

**Status on `claude/nice-tesla-ln9n7a`:** done — 1 (the catalog loads and resolves a random time; the DM's roll is not built), 3, 4 (the DM's Spell Study stub below the sheet, [creatures_spell_study_stub.md](../common/ui/creatures_spell_study_stub.md); for Prepared Casters, the day of study left to the DM; a Sorcerer's or Bard's purchases and the swap of item 9 are made in the DM's Level Up stub, [creatures_level_up_stub.md](../common/ui/creatures_level_up_stub.md)), 7 (Classes declare `advanced: true`), 9 (Tier limit set to level 6 until the author picks 5 or 6), 14 (both: the Condition is `unseen`, and Blur lays `partial_concealment` — this branch writes partial and full concealment for minor and major), 15 (the suite runs here). The spirit tables of §14 load; nothing rolls them yet ([open_items.md](open_items.md)).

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
12. **`description_prefix`** (new Catalog Ability field, documented in `abilities_design.md`): Hearsay uses it. Mockery is a single series with no channel; `vicious_mockery` and `biting_words` ids are unchanged.
13. **Combat Maneuvers** are a new concept folder; Mage Hand's maneuvers use the spell check.
14. **`blindspot` the condition is renamed `unseen`** (the Blindspot spell keeps its name). Code and specs that use the effect name `blindspot` (`lib/routes/dm.rb`, `lib/routes/encounter_cast_ui.rb`, `spec/dm_out_of_combat_spec.rb`) need updating; `data/conditions_data.json` is already changed.
14. **`blurred` is removed:** Blur grants `partial_concealment`. `lib/routes/dm.rb` (comments) and `spec/dm_out_of_combat_spec.rb` (lines ~207, 277) still expect `blurred`.
15. **Specs were not run** on this branch (rspec unavailable here).

---

## 11. What else needs to be done on this thread

| # | Item | Who |
|---|---|---|
| 1 | Write the Human, Wild and Druid Agenda tables (§14) | You |
| 2 | Approve the Sift and Search merge (§13), then add it and give Caelian Search 0–1 (class) and 2–3 (book) | You |
| 3 | Approve Rally and Jeer (Appendix C) | You |
| 4 | Approve the Bull Rush and Steal text (§13) | You |
| 5 | Merge this branch | You |

---

## 12. Condition ladders

Each condition may carry `ladder: { less_severe, more_severe }` (the fields exist in Appendix B). Ladders: shaken, frightened, panicked · distracted, stunned, paralyzed · charmed, compelled, dominated · winded, tired, exhausted · dazzled, blind. `flustered` stays a separate penalty condition.

**Changed this round:** Regeneration (tier + 1 minor per turn, 1 moderate every 5 turns, 1 major per hour). Dazzled affects only attack rolls (including spell attack rolls) and Wisdom-based skill checks. Burning is now "Burning N" (N typically a quarter of the damage that set it alight; ends on a Dexterity save as a Main Action or submerging in water). Laughing fit is gone: spells now give `[stunned, prone]` and describe it as a laughing fit (a flavored condition, `abilities_design.md`). Every spell has verbal and somatic components unless stated. Each Athletics check to climb, pit included, moves a quarter of your speed.

**Blind and Blurred (applied).** `blind` now means every creature has full concealment against the blinded creature; the concealment conditions hold the rules. `blurred` is removed and the Blur spell grants partial concealment.

---

## 13. Search and Combat Maneuvers

**Sift** (this branch, Tier 0 only):

```yaml
Sift:
  type: spell
  tier: 0
  school: augury
  range: Close
  area: { shape: square, size: 2 }
  duration: rank turns
  skills: [arcana, perform_]
  channel:
    mode: fire
    apply_on_cast: true
    description: "Continue sifting the area."
  description: "Instantly search a 10-foot cubic area."
```

**Search** (ride branch; Tiers 0–5; not in the catalog here):

```yaml

```

**Suggested merge** (one series, Sift is Tier 0; Tiers 1–5 are ride's Quick to Flawless; ride's Hasty Search is dropped because Sift replaces it):

```yaml
Search:
  type: spell
  tier: [0, 1, 2, 3, 4, 5]
  name: [Sift, Quick Search, Careful Search, Thorough Search, Exhaustive Search, Flawless Search]
  school: augury
  activation_time: bonus
  range: Close
  duration: instant
  skills: [perception]
  variant_overrides:
    - { skills: [arcana, perform_], area: { shape: square, size: 2 }, duration: rank turns, channel: { mode: fire, apply_on_cast: true, description: "Continue sifting the area." }, description: "Instantly search a 10-foot cubic area." }
    - { range: Medium, area: { shape: square, size: 2 }, description: "Search a 10-foot cube within range; darkness does not hinder the search. You skim any notes, papers or books there, learning a one-sentence summary of each." }
    - (Tier 2 to Tier 5 exactly as on ride, shown above)
  description: "Search an area quickly, with your own Perception."
```

The merged Tier 0 keeps Sift's `channel` and `rank turns` duration and its casting-skill check; Tier 1 and up use your own Perception as on ride. Caelian's data keeps `Sift` as his Tier 0.

**Combat Maneuvers** are a new concept folder; Mage Hand's maneuvers use the spell check.
14. **`blindspot` the condition is renamed `unseen`** (the Blindspot spell keeps its name). Code and specs that use the effect name `blindspot` (`lib/routes/dm.rb`, `lib/routes/encounter_cast_ui.rb`, `spec/dm_out_of_combat_spec.rb`) need updating; `data/conditions_data.json` is already changed.
14. **`blurred` is removed:** Blur grants `partial_concealment`. `lib/routes/dm.rb` (comments) and `spec/dm_out_of_combat_spec.rb` (lines ~207, 277) still expect `blurred`.
15. **Specs were not run** on this branch (rspec unavailable here).

---

## 11. What else needs to be done on this thread

| # | Item | Who |
|---|---|---|
| 1 | Write the Human, Wild and Druid Agenda tables (§14) | You |
| 2 | Approve the Sift and Search merge (§13), then add it and give Caelian Search 0–1 (class) and 2–3 (book) | You |
| 3 | Approve Rally and Jeer (Appendix C) | You |
| 4 | Approve the Bull Rush and Steal text (§13) | You |
| 5 | Merge this branch | You |

---

## 12. Condition ladders

Each condition may carry `ladder: { less_severe, more_severe }` (the fields exist in Appendix B). Ladders: shaken, frightened, panicked · distracted, stunned, paralyzed · charmed, compelled, dominated · winded, tired, exhausted · dazzled, blind. `flustered` stays a separate penalty condition.

**Changed this round:** Regeneration (tier + 1 minor per turn, 1 moderate every 5 turns, 1 major per hour). Dazzled affects only attack rolls (including spell attack rolls) and Wisdom-based skill checks. Burning is now "Burning N" (N typically a quarter of the damage that set it alight; ends on a Dexterity save as a Main Action or submerging in water). Laughing fit is gone: spells now give `[stunned, prone]` and describe it as a laughing fit (a flavored condition, `abilities_design.md`). Every spell has verbal and somatic components unless stated. Each Athletics check to climb, pit included, moves a quarter of your speed.

**Blind and Blurred (applied).** `blind` now means every creature has full concealment against the blinded creature; the concealment conditions hold the rules. `blurred` is removed and the Blur spell grants partial concealment.

---

## 13. Search and Combat Maneuvers

**Search** (from the ride branch, not in the catalog here). Sift stays as the Tier 0 spell on this branch, so Search's Tier 0 (Hasty Search) would overlap it. Exactly as on ride:

```yaml
Search:
  type: spell
  tier: [0, 1, 2, 3, 4, 5]
  prefix: [Hasty, Quick, Careful, Thorough, Exhaustive, Flawless]
  school: augury
  activation_time: bonus
  range: Close
  duration: instant
  skills: [perception]
  variant_overrides:
    - { area: { shape: square, size: 2 }, description: "Search a 10-foot cube within range." }
    - { range: Medium, area: { shape: square, size: 2 }, description: "Search a 10-foot cube within range; darkness does not hinder the search. You skim any notes, papers or books there, learning a one-sentence summary of each." }
    - { range: Medium, area: { shape: square, size: 2 }, modifiers: [{ target: perception, type: Guidance, add: 2 }], description: "Search a 10-foot cube within range with a +2 Guidance bonus; darkness does not hinder the search, and you see inside containers and through up to 1 foot of wood or stone. You skim any writing there as Quick Search." }
    - { range: Long, modifiers: [{ target: perception, type: Guidance, add: 3 }], description: "Search one room within range, up to 80 feet square, with a +3 Guidance bonus; darkness and magical darkness do not hinder the search, and you see through up to 5 feet of material. You skim any writing there, and gain the benefits of Detect Overt Magic." }
    - { range: Long, modifiers: [{ target: perception, type: Guidance, add: 4 }], description: "Search one room within range, or a place you are scrying, with a +4 Guidance bonus, seeing through up to 10 feet of material and darkness of any kind. You skim any writing there and gain the benefits of Detect Magic Signatures. You may set off any trap you find from where you stand, and move unattended items you find into your pockets, bags or dimensional spaces." }
    - { activation_time: 10 minutes, range: Long, modifiers: [{ target: perception, type: Guidance, add: 5 }], description: "Search a whole building within range with a +5 Guidance bonus, seeing through any material and darkness of any kind. You skim any writing there and gain the benefits of See Magic. You may set off any trap you find, and move unattended items you find into your pockets, bags or dimensional spaces, even without line of sight, unless the building is warded." }
  description: "Search an area quickly, with your own Perception."
```

**Combat Maneuvers** (new folder `docs/common/combat_maneuvers/`; design, config, glossary and tests files):

```yaml
# Combat Maneuvers Configuration

# Maximum distance, in feet, between you and a target for a Maneuver.
# Adjacent means within this distance.
Maneuver Reach: 5

# Feet a Bull Rush moves the target on a success, and again for each Ace rolled.
Bull Rush Push Distance: 5

# Bull Rush: you gain a Circumstance bonus of Bull Rush Charge Bonus for every
# Bull Rush Charge Distance feet you move in a straight line towards the target
# immediately before the check.
Bull Rush Charge Distance: 10
Bull Rush Charge Bonus: 1

# Steal: Circumstance bonus when you knock the item away instead of taking it.
Steal Knock Bonus: 2
```

### What a Maneuver is

@player
A Combat Maneuver is an Athletics check. You must be adjacent to the target (within {{Maneuver Reach}} feet), and the target resists with an Athletics check.

@implementation
Resolve a Maneuver as an opposed check: the attacker's Athletics check against the target's Athletics check. The attacker succeeds when its result beats the target's. Adjacency is checked before the roll; if it fails, the Maneuver cannot be attempted. Circumstance bonuses from a Maneuver's own rules stack with other Circumstance bonuses under the usual per-Type stacking rule.

A Spell that performs a Maneuver (Mage Hand) makes the check with the caster's spell check instead of Athletics, and the adjacency is measured from the spell's effect (the hand), not the caster.

### Bull Rush

@player
**Bull Rush.** On a success you move the target {{Bull Rush Push Distance}} feet, plus {{Bull Rush Push Distance}} more feet for every Ace you rolled. You gain a +{{Bull Rush Charge Bonus}} Circumstance bonus to the check for every {{Bull Rush Charge Distance}} feet you moved in a straight line towards the target just before making it.

@implementation
Distance moved by the target = `Bull Rush Push Distance × (1 + Ace Count)` on a success; zero on a failure. The target moves directly away from the attacker. Charge bonus = `floor(feet moved in a straight line towards the target / Bull Rush Charge Distance) × Bull Rush Charge Bonus`. The line must be straight and end adjacent to the target.

### Steal

@player
**Steal.** On a success you either put an item the target holds into your own hand, or knock it out of the target's hand. Knocking the item away is easier: you gain a +{{Steal Knock Bonus}} Circumstance bonus to the check.

@implementation
The attacker declares "take" or "knock" before rolling. Knock adds the Steal Knock Bonus to the attacker's check; on a success the item falls to the target's square. Take places the item in the attacker's free hand, and fails if the attacker has none free. The item must be held, not worn or fastened.

---

## 14. Spirit tables (Hearsay)

Hearsay rolls **Town Spirits** for each spirit drawn, follows any `roll` list in the result, then rolls **Spirit Interests**. All tables are d10 (or d100); a key is a face or an inclusive range. **Missing:** Human Agenda, Wild Agenda and Druid Agenda have no entries yet, so the tables that name them point at tables that do not exist. Town Spirits 1 sends you to Wilderness Spirits (with Wild Agenda); I read "Wilderness" in your table as that.

```yaml
Spirit Interests:
  die: 10
  entries:
    1:
      name: Someone who came and went
      effect: "The spirit talks about: someone who came and went."
    2:
      name: A place it will not go
      effect: "The spirit talks about: a place it will not go."
    3:
      name: Something lost or taken
      effect: "The spirit talks about: something lost or taken."
    4:
      name: Something it keeps hidden
      effect: "The spirit talks about: something it keeps hidden."
    5:
      name: A death it witnessed
      effect: "The spirit talks about: a death it witnessed."
    6:
      name: Work begun and abandoned
      effect: "The spirit talks about: work begun and abandoned."
    7:
      name: Something it badly wanted
      effect: "The spirit talks about: something it badly wanted."
    8:
      name: Something that frightened it
      effect: "The spirit talks about: something that frightened it."
    9:
      name: Something out of place
      effect: "The spirit talks about: something out of place."
    10:
      name: Something it could not understand
      effect: "The spirit talks about: something it could not understand."

Town Spirits:
  die: 10
  entries:
    1:
      name: Wilderness
      roll: [Wilderness Spirits, Wild Agenda]
    2-3:
      name: City Animal
      roll: [City Animal Spirits]
    4-8:
      name: Humanoid
      roll: [Humanoid Spirits]
    9-10:
      name: Humanoid
      roll: [Humanoid Spirits, Human Agenda]

Wilderness Spirits:
  die: 10
  entries:
    1-4:
      name: Nature
      roll: [Nature Spirits]
    5-7:
      name: Wild Animal
      roll: [Wild Animal Spirits]
    8:
      name: Wild Animal
      roll: [Wild Animal Spirits, Wild Agenda]
    9:
      name: City Animal
      roll: [City Animal Spirits, Human Agenda]
    10:
      name: Druid
      roll: [Druid Agenda]

Humanoid Spirits:
  die: 10
  entries:
    1:
      name: Child
    2:
      name: Baker
    3:
      name: Smith
    4:
      name: Soldier
    5:
      name: Thief
    6:
      name: Midwife
    7:
      name: Sailor
    8:
      name: Priest
    9:
      name: Merchant
    10:
      name: Noble

Nature Spirits:
  die: 10
  entries:
    1-2:
      name: Fire spirit
    3-5:
      name: Water spirit
    6-8:
      name: Wind spirit
    9:
      name: Fungus spirit
    10:
      name: Tree spirit

Wild Animal Spirits:
  die: 10
  entries:
    1-2:
      name: Bird spirit
    3-4:
      name: Rodent spirit
    5:
      name: Grazing mammal spirit
    6:
      name: Reptile spirit
    7-9:
      name: Carnivore mammal spirit
    10:
      name: DM choice

City Animal Spirits:
  die: 10
  entries:
    1-4:
      name: Dog spirit
    5-7:
      name: Cat spirit
    8:
      name: Rodent spirit
    9:
      name: Bird spirit
    10:
      name: DM choice
```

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
  variant_overrides:
    - description: "Hurl mocking words at a target, demoralizing them with stinging insults. A target failing its save is flustered."
    - attack_roll: true
      damage_mod: half
      prerequisite: Vicious Mockery
      description: "One attack per cast: an attack roll lands the insult and deals emotional damage, and a target failing its save is flustered."
    - range: Medium
      target: null
      area: { shape: square, size: 2, anchor: point }
      damage_mod: half
      description: "Every creature in a 10-foot square within range makes a save or is flustered and takes emotional damage."
  description: "Words that wound."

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
    description: "The target cannot see: every creature has full concealment against it."
    ladder: { less_severe: dazzled }
    mechanics:
      - kind: display
        text: "All creatures have full concealment against the target."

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

  unseen:
    description: "The creature is invisible to one or more observers; an affected observer cannot see it and treats it as unseen."
    mechanics:
      - kind: flag
        flag: unseen
      - kind: display
        text: "The creature is unseen by each observer that failed its save. The DM adjudicates the consequences of invisibility (attacks against the unseen creature, the creature's own attacks, Perception to locate it, etc.)."

  partial_concealment:
    description: "Sight to the target is partly blocked: critical successes on attacks and sight-based checks against it, or made through it, are rerolled."
    ladder: { more_severe: full_concealment }
    mechanics:
      - kind: reroll
        scope: criticals
        applies_to: [attacks_against, sight_checks_against]

  full_concealment:
    description: "Sight to the target is fully blocked: every success on attacks and sight-based checks against it, or made through it, is rerolled."
    ladder: { less_severe: partial_concealment }
    mechanics:
      - kind: reroll
        scope: successes_and_criticals
        applies_to: [attacks_against, sight_checks_against]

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

## Appendix C. Drafts for review

Not loaded by the server. `Hideous Laughter Higher Tiers` is the deferred Tier 3–4. Rally and Jeer are awaiting approval.

```yaml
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
      description: "Every creature in a 30-foot square within range makes a save or is stunned and prone in a laughing fit; one that succeeds is distracted."
    - target: null
      area: { shape: square, size: 6, anchor: point }
      damage_type: emotional
      damage_mod: quarter
      description: "As Hysterical Laughter, and each creature in a laughing fit takes emotional damage at the start of each turn it spends laughing."
  description: "Laughter that leaves its targets helpless."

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
    - description: "One ally within range has its fear condition reduced by one step: shaken ends, frightened becomes shaken, and panicked becomes frightened."
    - { target: null, area: { shape: square, size: 2, anchor: point }, description: "Every ally in a 10-foot square within range has its fear condition reduced by one step, and makes another save to reduce it by a second step." }
    - { target: all, range: Medium, description: "Every ally within range loses its fear condition completely and gains a +1 Morale bonus to checks for the duration." }
  description: "Steady allies against fear."

Jeer:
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
    - description: "One creature within range makes a save or takes a -1 Luck penalty to all checks on its next turn."
    - description: "One creature within range makes a save or rerolls all its successes on its next turn."
    - { range: Medium, target: null, area: { shape: square, size: 2, anchor: point }, duration: rank turns, description: "Every enemy in a 10-foot square within range makes a save or rerolls all its successes for the duration." }
  description: "Curse an enemy's luck with mockery."
```
