# Cleric Spells — Stumpy and Thora (for review)

Generated from `docs/common/abilities/spells.yaml` on branch `claude/wizardly-allen-y2tj56`.
Both are Tier 2 Clerics of Karthak, so each knows Tiers 0–2 of 8 series: 24 spells.

## The rule

- A Cleric picks **2 domains** and **8 spell series**, and knows every version of each up to their own Tier: (Tier + 1) × 8 spells. Nothing is granted unpicked.
- **Any Cleric** may pick a series cast with `invocation` that lists no domain: Ward, Magic Vestments, Sacred Flame, Command, Healing Word, Spiritual Shield, Harm, Surgery.
- A series with `domains:` needs one of those domains. War: Divine Favor, Spiritual Weapon, Silence. Healing: Heal, Restoration, Cleanse. Strength: Might.
- Drafts and one-Tier spells cannot be picked. Surgery is cast as a ritual with the Healing skill.

## Picks

| | Domains | Skills | Series |
|---|---|---|---|
| **Stumpy** | Healing, War | invocation, sense_motive, arcana, healing, intimidate, perception | Sacred Flame, Spiritual Shield, Spiritual Weapon, Silence, Divine Favor, Healing Word, Ward, Heal |
| **Thora** (example) | War, Healing | healing, sense_motive, invocation, survival, intimidate, perception | Command, Spiritual Shield, Spiritual Weapon, Divine Favor, Heal, Healing Word, Ward, Sacred Flame |

## Spells (Tiers 0–2 in full)

### Sacred Flame

School: pneumancy · Skills: invocation

**Picked by:** Stumpy + Thora

- **T0 Sacred Dart** — Range Close · Target 1 · Duration instant · Main Action · Combat save · Quarter Mod damage  
  Fires a dart of radiant energy. The target makes a combat save.
- **T1 Sacred Bolt** — Range Close · Target 1 · Duration instant · Main Action · Combat save · Half Mod damage  
  Fires a bolt of radiant energy. The target makes a combat save.
- **T2 Sacred Burst** — Range Medium · Target 1 · Area square 3 sq @ target · Duration instant · Main Action · DEX save, fail: full, success: halved · Combat save · Half Mod damage  
  Radiant energy bursts on a creature. It makes a combat save and takes at least half damage; every other creature within 5 feet makes a Dexterity save for half.
- Higher Tiers: T3 Sacred Pyre, T4 Sacred Storm, T5 Judgment

### Spiritual Shield

School: convergence · Skills: invocation

**Picked by:** Stumpy + Thora

_Conjure an incorporeal floating shield under your direct control that blocks attacks against its bearer._

- **T0 Trivial Spiritual Shield** — Range Self · Target 1 · Duration rank minutes · Main Action  
  Conjure an incorporeal floating +0 shield beside yourself under your direct control.
- **T1 Lesser Spiritual Shield** — Range Close · Target 1 · Duration rank minutes · Main Action  
  Conjure an incorporeal floating +1 shield beside an ally under your direct control.
- **T2 Standard Spiritual Shield** — Range Medium · Target 1 · Duration rank minutes · Main Action  
  Conjure an incorporeal floating +2 shield beside an ally under your direct control. Once per round it can make a light block that you can supplement.
- Higher Tiers: T3 Improved Spiritual Shield, T4 Advanced Spiritual Shield, T5 Superior Spiritual Shield

### Spiritual Weapon

School: convergence · Skills: invocation · Domains: War

**Picked by:** Stumpy + Thora

_Conjure a floating weapon of force under your direct control._

- **T0 Trivial Spiritual Weapon** — Range Medium · Target 1 · Duration rank turns · Main Action  
  Conjure a floating +0 one-handed weapon of force under your direct control. It attacks with your casting skill and adds your casting stat to damage in place of Martial and Strength.
- **T1 Lesser Spiritual Weapon** — Range Medium · Target 1 · Duration rank turns · Main Action  
  Conjure a floating +1 one-handed weapon of force under your direct control. It attacks with your casting skill and adds your casting stat to damage in place of Martial and Strength.
- **T2 Standard Spiritual Weapon** — Range Medium · Target 1 · Duration rank turns · Main Action  
  Conjure a floating +2 one-handed weapon of force under your direct control. It attacks with your casting skill and adds your casting stat to damage in place of Martial and Strength. Once per round it can make a light attack that you can supplement, and it changes targets as a Move Action.
- Higher Tiers: T3 Improved Spiritual Weapon, T4 Advanced Spiritual Weapon, T5 Superior Spiritual Weapon

### Silence

School: resonance · Skills: perform_ · Domains: War

**Picked by:** Stumpy

_Silence an area around a creature or point; spells requiring verbal components cannot be cast inside._

- **T0 Trivial Silence** — Range Close · Target 1 · Area circle 1 sq @ target · Duration rank turns · Main Action · WIS save, fail: silenced  
  No sound is made in or passes through a 5-foot radius around a creature or point, and spells requiring verbal components cannot be cast inside. Centered on a creature, it moves with it, and the creature makes a save to negate it.
- **T1 Lesser Silence** — Range Close · Target 1 · Area circle 2 sq @ target · Duration rank turns · Main Action · WIS save, fail: silenced  
  No sound is made in or passes through a 10-foot radius around a creature or point, and spells requiring verbal components cannot be cast inside. Centered on a creature, it moves with it, and the creature makes a save to negate it.
- **T2 Standard Silence** — Range Medium · Target 1 · Area circle 4 sq @ target · Duration rank minutes · Main Action · WIS save, fail: silenced  
  No sound is made in or passes through a 20-foot radius around a creature or point, and spells requiring verbal components cannot be cast inside. Centered on a creature, it moves with it, and the creature makes a save to negate it.
- Higher Tiers: T3 Improved Silence, T4 Advanced Silence, T5 Superior Silence

### Divine Favor

School: pneumancy · Skills: arcana · Domains: War

**Picked by:** Stumpy + Thora

_Make weapons Radiant weapons of the spell's Tier, or of their own bonus if higher._

- **T0 Trivial Divine Favor** — Range Self · Target object · Duration rank turns · Bonus Action  
  Your weapon becomes a +0 Radiant weapon, or +X where X is its own bonus. The spell ends if anyone else holds it.
- **T1 Lesser Divine Favor** — Range Self · Target object · Duration rank minutes · Bonus Action  
  Your weapon becomes a +1 Radiant weapon, or +X where X is its own bonus if higher.
- **T2 Standard Divine Favor** — Range Self · Area circle 2 sq @ caster · Duration rank minutes · Bonus Action  
  The weapons of you and every ally within 10 feet become +2 Radiant weapons, or +X where X is a weapon's own bonus if higher.
- Higher Tiers: T3 Improved Divine Favor, T4 Advanced Divine Favor, T5 Superior Divine Favor

### Healing Word

School: pneumancy · Skills: healing, nature, perform_brass, perform_dance, invocation

**Picked by:** Stumpy + Thora

_A reaction after damage is rolled: prevent damage to an ally._

- **T0 Trivial Healing Word** — Range Close · Target 1 · Duration instant · Reaction  
  Prevent 1 damage per success after damage is rolled, up to 4.
- **T1 Lesser Healing Word** — Range Close · Target 1 · Duration instant · Reaction  
  Prevent 2 damage per success after damage is rolled, up to 8.
- **T2 Standard Healing Word** — Range Close · Target 1 · Duration instant · Reaction  
  Prevent 3 damage per success after damage is rolled, up to 16.
- Higher Tiers: T3 Improved Healing Word, T4 Advanced Healing Word, T5 Superior Healing Word

### Ward

School: resonance · Skills: healing, nature, invocation

**Picked by:** Stumpy + Thora

_Grants temporary hit points._

- **T0 Trivial Ward** — Range Touch · Target 1 · Duration rank turns · Main Action  
  Grants the target 3 temporary hit points.
- **T1 Lesser Ward** — Range Touch · Target 1 · Duration rank*10 turns · Main Action  
  Grants the target 5 temporary hit points.
- **T2 Standard Ward** — Range Touch · Target 1 · Duration rank*10 minutes · Main Action  
  Grants the target 8 temporary hit points.
- Higher Tiers: T3 Improved Ward, T4 Advanced Ward, T5 Superior Ward

### Heal

School: pneumancy · Skills: healing, nature, perform_ · Domains: Healing

**Picked by:** Stumpy + Thora

_Heals damage._

- **T0 Heal Petty Wounds** — Range Touch · Target 1 · Duration rank turns · Main Action  
  Heals up to 2 minor damage.
- **T1 Heal Lesser Wounds** — Range Touch · Target 1 · Duration rank turns · Main Action  
  Heals up to 4 minor and 2 moderate damage.
- **T2 Heal Simple Wounds** — Range Touch · Target 1 · Duration rank turns · Main Action  
  Heals up to 8 minor and 4 moderate damage.
- Higher Tiers: T3 Heal Moderate Wounds, T4 Heal Advanced Wounds, T5 Heal Extreme Wounds

### Command

School: enchantment · Skills: arcana, perform_string, perform_oratory, invocation

**Picked by:** Thora

_Speak a one-word command that creatures failing their save must obey._

- **T0 Trivial Command** — Range Close · Target 1 · Duration 1 turn · Main Action · WIS save, fail: compelled  
  Creatures failing their save are unable to move on their next turn.
- **T1 Lesser Command** — Range Close · Target 1 · Duration 1 turn · Main Action · WIS save, fail: compelled  
  Creatures failing their save must obey one command on their next turn: drop, approach, flee, or stay.
- **T2 Standard Command** — Range Close · Target 2 · Duration 2 turns · Main Action · WIS save, fail: compelled  
  Creatures failing their save must obey one command for 2 turns: drop, approach, flee, stay, or grovel (fall prone).
- Higher Tiers: T3 Improved Command, T4 Advanced Command, T5 Superior Command

## Questions, issues and concerns

1. **"Weak block".** No such term existed, so I used **light block** and **heavy block**, matching the existing Light Attack and Heavy Attack (light = Main Action Minimum dice, heavy = the Dice Cap), and added both to the encounter glossary with **Direct Control** and **Combat Save**. Rename if you meant something else.
2. **Combat save** is the term I chose over "dodge save", since a creature can also block a ranged spell with a shield. Sacred Dart / Bolt and Fire Dart / Bolt now take a combat save instead of a Dexterity save for half.
3. **Sacred Burst / Fire Burst:** the area is now a 15-foot square centred on the target, so every square within 5 feet (diagonals included) is caught. "The target takes at least half damage" is in the text; the engine does not enforce it yet, so the DM applies it.
4. **Divine Favor Tiers 3–4.** Making Standard reach every ally within 10 feet left Improved and Advanced (one willing creature) weaker than it, so I made them reach every ally within 10 / 20 feet too. Superior is unchanged.
5. **Healing Word step.** After an attack's damage is shown, the result screen lists allies who know Healing Word and can pay its Mana. The DM picks the caster and enters the dice spent and Successes rolled; the commit prevents the damage. The damage figure does not update until the commit. Superior's "every ally hit by the same area" is not automated.
6. **Free attacks and blocks** are now used automatically: Standard Spiritual Weapon's light attack costs no pool dice and no Main Action, and a Spiritual Shield's free block costs no pool dice. The count shows on the Spell's button and Conditions badge ("conc · 1 free"). The free *block* path has no automated test yet; please try it at the table.
7. **Spiritual Shield is cast as a Main Action** now (it was a Bonus Action). Blocking with it is still a reaction.
8. **Picking a non-deity domain** costs that domain's Channel Divinity (current behaviour, now confirmed): Stumpy and Thora have no Channel Divinity from Healing.
9. **Surgery** is now in a "Book of Surgery" ritual book (Trivial, Lesser and Standard Surgery) carried by Stumpy and by Thora in the example equipment.
