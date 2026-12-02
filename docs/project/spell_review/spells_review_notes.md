# Spells Review — Notes and Reference (v7)

Branch `claude/wizardly-ride-tbxz4c` (crimson-steel), catalog as of **v0.120 b**.
Files: `spells_approved.yaml` (56) · `spells_not_approved.yaml` (Mage Hand first, then 10 more drafts, Detect Magic, and 30 catalog spells).

---

## 1. Decisions needed

1. **Saves against area spells** (proposal):
   - **Dart and Bolt** (single target): an opposed save. Its successes are subtracted from yours.
   - **Burst:** the creature you target makes an opposed save, but takes at least half damage, as though it had saved against the area. Creatures in the surrounding squares save to halve the damage.
   - **Tiers 3–5:** every creature saves to halve the damage and avoid the spell's conditions.

   Approve? I'd write it into the Elemental Ladder.
2. **Sacred Flame tier 1** (Sacred Bolt) needs its own effect. Options:
   - **A.** A target hit is outlined in light, so it can't hide or be invisible until its next turn.
   - **B.** A target hit is dazzled until the end of its next turn.
   - **C.** One ally next to the target heals minor damage equal to your net successes.
   - **D.** An undead or demon hit can't take reactions until its next turn.
3. **Visibility ladder** (needed by Blizzard). Pathfinder uses concealment (Obscuring Mist: 20% miss within 5 feet, total concealment beyond) and Fog Cloud. A proposal:
   - **Lightly Obscured:** a −2 Circumstance penalty to sight-based Perception, and to attacks against creatures inside.
   - **Heavily Obscured:** creatures more than 5 feet away can't be seen (as Darkness for sight); attacks against them take a −4 Circumstance penalty.
   - **Opaque:** nothing can be seen through it at all, even adjacent.

   Names and numbers?
4. **Frozen ladder:** I used **Hampered** for "partly iced" and added **Frozen**: encased, can't move or act except to break free with Athletics as a Main Action, which leaves it Hampered. Deep Freeze: fail = Hampered, fumble = Frozen. Approve, or do you want a separate word for the partly iced step?
5. **Riders for the attribute spells** (to match Might's "hit as one or two sizes larger"):
   - **Grace (Dexterity):** +10 / +20 feet of speed and ignore difficult terrain; or move through enemies' spaces.
   - **Vigor (Constitution):** temporary hit points equal to the bonus; or bleeding doesn't worsen.
   - **Wit (Intelligence):** recall any one fact a scholar of your Tier would know; or +1 die on Knowledge checks.
   - **Insight (Wisdom):** you can't be surprised, and you sense lies (a Sense Motive check with no action).
   - **Presence (Charisma):** allies within Close range gain a +1 / +2 Morale bonus to saves against fear and charm.
6. **Silent Portal** ideas for tiers 1–5:
   - silence a whole building's doors;
   - doors and windows lock as well as close silently;
   - the portal shows the door as a wall to those you choose;
   - one-way passage;
   - a portal only you can open, permanent at tier 5.

   Keep tier 0 only for now as you said; pick any to develop?
7. **Mage Hand:**
   - **No strength value was found on any branch**, nor in `crimson-steel-rules`; every copy has the same "propel the object 15 feet" text.
   - **The draft proposes** Strength 2 / 6 / 10 / 16 / 24 / 32, and range Close, Medium, Medium, Long, Long, Long.
   - **Free control from tier 2:** you move it without an action.
   - **Arcane trickster:** the rules repo's talent "Mage Hand Legermain" reads: *"When you cast Mage Hand the hand can be invisible. Use it to stow or retrieve an item from a container worn or carried by another creature, or to use thieves' tools to pick locks and disarm traps at range."* The draft hand is invisible by default. Should the trickster instead get Sleight of Hand and thieves' tools at range, plus a higher Strength?
8. **Casting-skill limit:** should the Casting Skills list go, so any skill can cast a spell? I added **perception** (for Search) beside **appraisal**; more single-spell skills will follow.
9. **Search tier 3:** I read "a room up to 80 square feet" as **80 feet square** (an 80 ft × 80 ft room), since 80 square feet would be smaller than tier 2's 10-foot cube. Correct?
10. **Lightning** departs from the ladder at tiers 3–4: the storm cloud rolls each turn, with a save to halve and avoid deafened. Keep it?
11. **Harvest** uses concentration from tier 1 (it repeats each turn). OK?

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

## 4. Drafts (top of `spells_not_approved.yaml`)

| Draft | Notes |
|---|---|
| Mage Hand | Strength 2–32 and growing range; free control from tier 2 (decision 7). |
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
