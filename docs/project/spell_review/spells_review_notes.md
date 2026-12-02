# Spells Review — Notes and Reference (v8)

Branches `claude/wizardly-ride-tbxz4c` (catalog v0.123) and `claude/wizardly-allen-y2tj56`.
Files: `spells_approved.yaml` (56) · `spells_not_approved.yaml` (68 entries: Part A duplicate drafts side by side, Part B alternate wording of approved spells side by side, Part C allen-only trickster drafts, Part D ride drafts and unapproved catalog spells).

---

## 1. Questions

### A. Two versions of the same spell (Part A of the not-approved file)

1. **Mage Hand.** Version A (ride): Mage Hand with Strength 2/6/10/16/24/32, growing range, free control from tier 2. Version B (allen): Mage Hand, Deft Hand, Telekinetic Hand, Telekinesis, Greater Telekinesis, Supreme Telekinesis. Which one? Also: no Strength value exists in any branch or in `crimson-steel-rules`; confirm the A values if A wins. For the Arcane Trickster, should Mage Hand Legerdemain grant Sleight of Hand and thieves' tools at range plus extra Strength, instead of just an invisible hand?
2. **Hideous Laughter.** A (ride, from your tier notes): Giggle, Hideous Laughter, Contagious Laughter, Uproar, Cruel Laughter, Mad Laughter. B (allen): Giggles, Hideous Laughter, Uncontrollable Laughter, Hysterical Laughter, Mass Hysteria, Endless Laughter. Which? Allen's Tier 0 is a prerequisite for Hideous Laughter under Arcane Study.
3. **Silent Portal.** A (ride): Tier 0 only, waiting for ideas. B (allen): a full series (Silent Portal, Hushed Steps, Silent Entry, Muffled Room, Silent Company, Soundless Hall). Take B, or keep A and use the ideas in decision 7?

### B. Two wordings of the same approved spell (Part B)

4. For **Spiritual Shield, Spiritual Weapon, Silence, Divine Favor, Healing Word, Ward, Heal, Command, Sacred Flame, Fire**: allen rewrote the text after your notes in that thread (free light/heavy blocks, Combat Save, shorter descriptions). Approve the allen wording, keep the ride wording, or mix? Allen's tree predates some ride changes (Providence, Quarter/Half Mod, Hampered/Held), so any allen text taken needs those applied.
5. **Light Block / Heavy Block.** You wrote "weak block" for the minimum-dice block. Allen used Light Block and Heavy Block to match Light Attack and Heavy Attack. Confirm?

### C. Rules awaiting your answer

6. **Sacred Bolt (Sacred Flame tier 1)** needs an effect of its own: A) outlined in light, can't hide or be invisible until its next turn; B) dazzled until the end of its next turn; C) an adjacent ally heals minor damage equal to your net successes; D) an undead or demon hit can't take reactions until its next turn.
7. **Silent Portal ideas** (if not taking allen's series): silence a whole building's doors; doors and windows lock as well as close silently; the portal shows the door as a wall to those you choose; one-way passage; a portal only you can open, permanent at tier 5.
8. **Visibility ladder** (Blizzard): Lightly Obscured (−2 Circumstance to sight-based Perception and attacks against creatures inside), Heavily Obscured (nothing seen beyond 5 feet; −4 on attacks), Opaque (nothing seen at all). Names and numbers?
9. **Frozen ladder:** Hampered = partly iced; Frozen = encased, escape with Athletics as a Main Action → Hampered; Deep Freeze: fail = Hampered, fumble = Frozen. Keep, or another word for the partly iced step?
10. **Attribute-spell riders** (to match Might): Grace (+10/+20 ft speed and ignore difficult terrain, or move through enemy spaces), Vigor (temporary hit points, or bleeding doesn't worsen), Wit (recall a fact a scholar of the Tier would know, or +1 die on Knowledge), Insight (can't be surprised; sense lies), Presence (allies in Close range gain +1/+2 Morale to saves vs fear and charm). Which?
11. **Casting-skill limit:** drop the Casting Skills list so any skill can cast a spell? (`appraisal` and `perception` already added.)
12. **Search tier 3:** an 80 ft × 80 ft room (assumed) or 80 square feet?
13. **Lightning** departs from the ladder at tiers 3–4 (storm cloud rolls each turn; save to halve and avoid deafened). Keep?
14. **Harvest** uses concentration from tier 1. OK?
15. **Tier 0 and nudges.** Your old notes say no Tier 0 spell grants a nudge; the draft Bless gives +1 minor Providence at tier 0. Is the old rule still in force?

### D. Rules from the other thread that need your confirmation

16. **Arcane Study costs.** You wrote "Tier 0 = 1 AP, Tier 1 = 2, Tier 3 = 4". The other thread read it as 1, 2, 4, 8, 16, 32 by tier (so Tier 2 = 4, Tier 3 = 8). Right?
17. **Lysander's AP:** Intelligence ÷ 4 uses *effective* Intelligence (13 AP, keeps all spells) or *base* Intelligence (12 AP, drops one Tier 0 spell)?
18. **Illusion subschool name.** You said glamour (a false appearance on the viewer's mind) sounds like Enchantment. The other thread kept `resonance (illusion)`. Keep it, or rename?
19. **Grease and Obscuring Mist** exist only at Tier 1, so Arcane Study's "learn lower versions first" can't apply. Draft Tier 0 versions? (Hold Person, Blur and Blindspot have the same gap below Tier 2.)
20. **Heal lists the Healing domain**, so a Cleric without it can't pick it under the new rule. Drop the domain from Heal, or leave Heal domain-only?
21. **Naming rule** (`spells_conventions.md`): allow named tiers and the `tier_words.yaml` list, in place of only tier adjectives? (Allen's proposal.)
22. **Trickster pool suggestions** in Part C (Latchwork, Distract, Dazzle, Clatter): bring any of them? Also from ride: the Charm, Disguise and Confusion series fit the trickster. And the old one-Tier spells in the pool (Friends, Charm Person, Suggestion, Cause Fear, Doom, Beguiling Gift, Hold Person): keep until they become series, or remove?
23. **Old principles** (from your earlier project; none are in `docs/common/` yet) — which still hold? Do not worldbuild; every spell is unique and solves a problem; rank never scales a cost; no Tier 0 Bonus Action; a Tier 0 spell that turns spent dice into another roll's dice does it 1 in 3; a damage rider lasts 1 round, a condition-only spell lasts rank turns; invocation and evocation are never listed on a spell.

### Settled

- **Saves against the Elemental Ladder** (now in `abilities_design.md`): Combat Save for tiers 0–1 and the Burst's target (at least half damage); Dexterity saves for half for everyone within 5 feet and for tiers 3–5.

## 2. Answers

- **Concentration:** the elemental spells never need it. A single cast runs its course; tiers 3–5 linger or repeat on their own for rank turns.
- **"Will save"** in your Message notes became a **Wisdom save**, per the project's terms.

## 3. What changed (v0.119 a – v0.120 b)

- **Approved and in the catalog:**
  - **Elements:** Sacred Flame, Fire, Frost, Acid and Lightning, with your changes. They replace Elemental Dart, Fireball and the old Sacred Flame.
  - **Search:** a bonus action; skims writing; Detect Magic benefits at tiers 3–5; remote traps and looting.
  - **Pit**, **Entangle** (Snare … Devouring Vines, one roll a turn), **Web** (Web Bolt … Cocoon, with spiders), **Harvest** (restricted; damage at every tier; ghouls and remnants).
  - **Grace, Vigor, Wit, Insight and Presence.**
  - **Message** (Telepathy … Hive Mind) and **Illusion of Calm** (Calm Draw at tier 0; needs expanding later).
- **Data:** known spells migrate on restart:
  - Sift and Detect Traps → Search;
  - Create Pit → Pit;
  - Web → Great Web;
  - Sacred Flame → Sacred Dart;
  - Cold Dart → Frost Dart;
  - Electricity Dart → Shock Dart.
- **Conditions:** **Frozen** added.
- **Weapons:** described with **Quarter Mod / Half Mod**.
- **Bug fixed:** casting a spell now uses its tier's own area when placing a zone on the map. Before, it only read the base entry's area.
- **Logged in `open_items.md`:** Large Recluse Spider, the Advanced and Dire templates, Ghoul and Remnant.

## 4. Drafts in `spells_not_approved.yaml` Part D (Mage Hand and Hideous Laughter now sit in Part A)

| Draft | Notes |
|---|---|
| Mage Hand | Strength 2–32 and growing range; free control from tier 2 (question 1). |
| Grease | Circumstance penalties; −2 to combat checks in or coated by grease; a coated item is easier to disarm or steal and needs a Dexterity check each round to keep hold of. Tiers: Petty, Grease, Slick, Greater, Spreading, Burning. |
| Blindspot | Faint (invisible while still) up to Legendary (every ally, rank hours, hidden from lower-tier detection). |
| Spark Shower | Spark Shower, Shooting Stars, Starburst, Falling Stars, Starfall, Meteor Swarm: dazzled, then blinded. |
| Hideous Laughter | Your spec: Giggle (loses a turn, keeps reactions), then a laughing fit, 10-foot and 30-foot squares, emotional damage (Half Mod), then two saves in a row. |
| Unravel, Distill, Reap | Sunder Enchantment, Condense Essence and Reap Essence with tier 0 added, renamed to one word, using standard tier words; Unravel and Distill list appraisal. |
| Pyre, Coalesce | Unchanged. |

---

## 5. Conditions

| Condition | Effect |
|---|---|
| regenerating | Each turn the creature mends minor damage equal to its tier plus 1 moderate, and 1 major each hour. Suppressed while it carries unhealed acid or fire damage (which still  |
| blind | The target cannot see; all sight-based perception fails. |
| dazzled | The target suffers a minor penalty to sight-based checks. |
| deafened | reroll -1 initiative; modifier -2 verbal_spell_checks |
| stunned | The target loses its next turn. |
| paralyzed | flag cannot_act ; modifier 2 attacks_against |
| prone | modifier -2 ranged_attacks_against; modifier 2 melee_attacks_against |
| shaken | The target is shaken, suffering a -1 Morale penalty on all checks. |
| frightened | The target is frightened, suffering a -2 Morale penalty on all checks and must flee from the source of the effect. |
| panicked | The target is panicked, suffering a -3 Morale penalty on all checks, must flee from the source of the effect, and must drop anything held in its hands. |
| flustered | The target is rattled and distracted, suffering a penalty to its rolls until the condition ends. |
| confused | The target acts unpredictably and cannot take reactions. At the start of its turn it rolls a d10: 1-3 it attacks the nearest creature, 4-5 it attacks itself, 6-7 it moves |
| cursed | The target carries a curse (an affliction of the curse category) whose effect the spell that laid it describes. |
| burning | The target is on fire: at the start of its turn it takes 3 fire damage, reduced by a Dexterity save. |
| charmed | The target treats the caster as a trusted ally. |
| silenced | flag cannot_speak ; flag cannot_cast_verbal  |
| hampered | Half speed and cannot run. |
| held | Cannot move. An Athletics check as a Main Action breaks free. |
| frozen | Encased in ice: cannot move or act except to break free with an Athletics check as a Main Action; breaking free leaves it hampered. |
| pinned | Cannot act except to break free with an Athletics check as a Main Action; breaking free leaves it held. |
| believes_illusion | The target perceives the illusion as real. |
| dominated | Dominated by a caster's Charm: it obeys the caster's commands. |
| compelled | display  |
| laughing_fit | The target convulses with helpless laughter — prone and unable to act on their next turn. |
| in_pit | Escape: Main Action Athletics check. Each Success moves the target one 5-foot square up the pit wall. Each Fumble drops the target to the bottom and triggers Combat's *Ap |
| trapfinding | flag detects_magical_traps_and_illusions  |
| rage | modifier 1 + level / 3 damage_reduction; modifier 1 + level / 2 damage_resilience; flag raging  |
| winded | Fatigue track stage 1 of 3: Strength, Combat Pool and speed reduced by 25%. Gaining fatigue again moves to tired. |
| tired | Fatigue track stage 2 of 3: Strength, Combat Pool and speed reduced by 50%. Gaining fatigue again moves to exhausted. |
| exhausted | Fatigue track stage 3 of 3: Strength, Combat Pool and speed reduced by 75%. Gaining fatigue again moves to unconscious. |
| unconscious | Helpless and unaware. Strength, Dexterity, Wisdom, Intelligence and Combat Pool are 0. |
| martial_devotion | modifier 1 + level / 4 attack; flag martial_devotion  |
| strength_devotion | modifier 2 str; modifier 2 con; flag strength_devotion  |
| unaware | The target has yet to act in combat. |
| blindspot | The creature is invisible to one or more observers; an affected observer cannot see it and treats it as unseen. |
| blurred | The creature's form is blurred; Aces rolled on attacks against it are rerolled, blunting decisive blows. |
| shielded | An incorporeal floating shield hovers beside the creature. Its caster controls it, spending Reservoir dice as a reaction to interpose it and block an attack made against  |
| ward | Protected by a Ward — temporary hit points that absorb damage until the spell expires. |
| frenzied | Frenzied by a Glory caster's challenge: it deals +4 damage but takes a -2 Competency penalty. |
| frenzied_superior | Frenzied by a Superior Challenge: it deals +5 damage but takes a -3 Competency penalty. |
| challenged | Challenged by a Glory caster: it must attack only that caster, who deals bonus damage to it. |
| jingled | A tune is stuck in the target's head: a Circumstance penalty to its reactions and Perception checks, and at higher Tiers to Intelligence saves and concentration checks. |
| spiritual_weapon | A floating spiritual weapon hovers under the creature's control, ready to strike when the creature channels it. |

---

## 6. Reference

### Tier adjectives

| Tier | Allowed words |
|---|---|
| 0 | Trivial, Petty, Faint, Fleeting, Minor, Simple, Small, Slight, Humble, Cantrip |
| 1 | Lesser, Weak, Modest, Light, Common, Basic, Lower, Novice |
| 2 | Standard, Moderate, True, Full, Sound, Proper, Steady, Adept |
| 3 | Improved, Greater, Strong, Potent, Major, Heightened, Expert, Grand |
| 4 | Advanced, Mighty, Dire, Mass, Exalted, Masterful, Profound, Vast |
| 5 | Superior, Supreme, Legendary, Ultimate, Sovereign |

### Spell schools

| School | Description |
|---|---|
| Pneumancy | Soul magic. Healing, necromancy, and spirit binding. |
| Resonance | Creation magic. Illusions, warding, and evocation. |
| Enchantment | Mind-affecting magic. |
| Augury | Fate reading, detection, foresight, and communing. |
| Convergence | Dimensional pulling — summoning and translocation, temporary by nature. |
| Transmutation | Physical transformation magic. |

### Bonus and penalty types

**Target Number types:** Competency, Circumstance (also curses), Morale, Guidance, Inherent, Ascendancy, Racial.

**Dice types:**
- **Luck:** rerolls.
- **Providence:** nudges. A +X **minor** bonus nudges one die; a +X **major** bonus nudges every die.

### Terms

- **Ace:** a die that rolled 10. **Critical:** 3+ Aces and a Degree of Success of 4+.
- **Light Attack / Heavy Attack:** the skill's minimum dice (never below 4) / its maximum dice.
- **Quarter Mod / Half Mod:** attribute ÷ 4 / ÷ 2, rounded down (`damage_mod` on spells; weapons too).
- **Hampered / Held / Pinned / Frozen:** see the conditions.
- **Oversaturated:** past the Toxicity Threshold.
- **Light Level:** Magical Darkness · Darkness · Dim · Normal · Bright · Fully Illuminated.
- **Elemental Ladder:** in the abilities design.

---

## 7. Domains (cleric)

**Default cleric spells:** Sacred Flame, Spiritual Shield, Bless, Hex, Ward or Harm.

| Domain | Approved | Drafts |
|---|---|---|
| War | Spiritual Weapon, Silence, Divine Favor | Frenzy, Battle Cry |
| Glory | Glory, Challenge, Last Stand | — |
| Healing | Heal, Restoration, Cleanse | — |
| Strength | Might | — |
| Chaos | Confusion | — |
| Death | Harvest | Fear, Doom, Death Knell, Murderous Command |
| Fire | — | Pyre |
| Knowledge | — | Detect Magic |
| Secrets | Dimensional Space | Detect Magic |
| Greed | — | Beguiling Gift, Covet, Golden Touch |

## 8. Bard spells (instrument + performance)

| Instrument | Spells |
|---|---|
| Sing | Mockery (comedy) ★, Jingle (oratory), Blur (dance), Lullaby/Sleep ★ (not in catalog) |
| String | Charm (oratory) ★, Dimensional Space (act) ★, Command (oratory), Rending Chord (dance) |
| Woodwind | Illusion (act) ★, Hearsay (oratory) ★, Disguise (act) |
| Percussion | Phantasm (ventriloquism) ★, Grease (comedy) ★, Dread Drums (ventriloquism, draft) |
| Brass/Drone | Timely Inspiration (dance) ★, Healing Word (dance) ★, Resistance (comedy) |

## 9. Still to convert to tiers 0–5

Silent Portal (tier 0 on purpose), Repair, Murderous Command, Speak with Plants, Summon Mount, Grasp, Timely Inspiration, Benign Transposition, Obscuring Mist, Expeditious Retreat, Expeditious Excavation, Hold Person, Darkvision, Blind, Protection from Poison, Magic Weapon, Blur, Trailsense (0–2), Illusion of Calm (0–1, to expand).

## 10. Logged for other threads (`docs/project/open_items.md`)

Durability Damage · spirit Agenda tables · Mirrored armor property · `casting_feat` · `mage_hand_legerdemain` · player-applied free actions · random casting times · Orb store and thrown attacks · Oil 1-minute timing · spiders, templates, ghouls and remnants.
