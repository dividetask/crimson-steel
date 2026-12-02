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
| **Thora** (example) | War, Healing | healing, sense_motive, invocation, survival, intimidate, perception | Command, Spiritual Shield, Spiritual Weapon, Divine Favor, Heal, Healing Word, Ward, Restoration |

## Spells (Tiers 0–2 in full)

### Sacred Flame

School: pneumancy · Skills: invocation

**Picked by:** Stumpy

- **T0 Sacred Dart** — Range Close · Target 1 · Duration instant · DEX save, fail: full, success: halved · Attack roll · Quarter Mod damage  
  Fires a dart of radiant energy.
- **T1 Sacred Bolt** — Range Close · Target 1 · Duration instant · DEX save, fail: full, success: halved · Attack roll · Half Mod damage  
  Fires a bolt of radiant energy.
- **T2 Sacred Burst** — Range Medium · Target 1 · Area circle 1 sq @ target · Duration instant · DEX save, fail: full, success: halved · Attack roll · Half Mod damage  
  Radiant energy bursts on a creature and the squares around it.
- Higher Tiers: T3 Sacred Pyre, T4 Sacred Storm, T5 Judgment

### Spiritual Shield

School: convergence · Skills: invocation

**Picked by:** Stumpy + Thora

_Conjure an incorporeal floating shield that you control to block attacks against its bearer._

- **T0 Trivial Spiritual Shield** — Range Self · Target 1 · Duration rank minutes · Activation bonus  
  Conjure an incorporeal floating +0 shield beside yourself. The target gains the shield, but you control it: spend Combat Pool dice as a reaction to interpose it and block an attack made against the target as though it were made against you.
- **T1 Lesser Spiritual Shield** — Range Close · Target 1 · Duration rank minutes · Activation bonus  
  Conjure an incorporeal floating +1 shield beside a creature within range. The target gains the shield, but you control it: spend Combat Pool dice as a reaction to interpose it and block an attack made against the target as though it were made against you.
- **T2 Standard Spiritual Shield** — Range Medium · Target 1 · Duration rank minutes · Activation bonus  
  Conjure an incorporeal floating +2 shield beside a creature within range. The target gains the shield, but you control it: spend Combat Pool dice as a reaction to interpose it and block an attack made against the target as though it were made against you. Once per round it blocks for free with 2 dice. You may add Combat Pool dice to a free block.
- Higher Tiers: T3 Improved Spiritual Shield, T4 Advanced Spiritual Shield, T5 Superior Spiritual Shield

### Spiritual Weapon

School: convergence · Skills: invocation · Domains: War

**Picked by:** Stumpy + Thora

_Conjures a floating +N one-handed weapon of force. Casting it costs 4 dice and does nothing on its own; while it lasts the caster may spend a Main Action to channel it, attacking with 4 dice up to the casting skill's Dice Cap. Its attacks roll the casting skill instead of Martial and add the casting stat instead of Strength to damage. The weapon takes the form of the weapon you are holding or one favored by your deity. If it goes beyond the spell's range or out of the caster's sight, it returns to the caster and hovers._

- **T0 Trivial Spiritual Weapon** — Range Medium · Target 1 · Duration rank turns  
  Conjures a floating +0 one-handed weapon of force. Casting it costs 4 dice and does nothing on its own; while it lasts the caster may spend a Main Action to channel it, attacking with 4 dice up to the casting skill's Dice Cap. Its attacks roll the casting skill instead of Martial and add the casting stat instead of Strength to damage.
- **T1 Lesser Spiritual Weapon** — Range Medium · Target 1 · Duration rank turns  
  Conjures a floating +1 one-handed weapon of force. Casting it costs 4 dice and does nothing on its own; while it lasts the caster may spend a Main Action to channel it, attacking with 4 dice up to the casting skill's Dice Cap. Its attacks roll the casting skill instead of Martial and add the casting stat instead of Strength to damage.
- **T2 Standard Spiritual Weapon** — Range Medium · Target 1 · Duration rank turns  
  Conjures a floating +2 one-handed weapon of force. Casting it costs 4 dice and does nothing on its own; while it lasts the caster may spend a Main Action to channel it, attacking with 4 dice up to the casting skill's Dice Cap. Its attacks roll the casting skill instead of Martial and add the casting stat instead of Strength to damage. Each round it also makes one free attack with the minimum dice (4). The caster may add Combat Pool dice to a free attack. It may change targets as a Move Action.
- Higher Tiers: T3 Improved Spiritual Weapon, T4 Advanced Spiritual Weapon, T5 Superior Spiritual Weapon

### Silence

School: resonance · Skills: perform_ · Domains: War

**Picked by:** Stumpy

_Complete silence fills an area centered on a creature or point within range. No sound is made, enters or passes through the area, so no one inside can speak or cast spells that need a voice. Centered on a creature, the area moves with it, and the creature makes a Wisdom save to negate the spell; creatures inside an area centered on a point get no save._

- **T0 Trivial Silence** — Range Close · Target 1 · Area circle 1 sq @ target · Duration rank turns · WIS save, fail: silenced  
  Complete silence fills a 5-foot radius centered on a creature or point within range. No sound is made, enters or passes through the area, so no one inside can speak or cast spells that need a voice. Centered on a creature, the area moves with it, and the creature makes a Wisdom save to negate the spell; creatures inside an area centered on a point get no save. You must concentrate to keep it.
- **T1 Lesser Silence** — Range Close · Target 1 · Area circle 2 sq @ target · Duration rank turns · WIS save, fail: silenced  
  Complete silence fills a 10-foot radius centered on a creature or point within range. No sound is made, enters or passes through the area, so no one inside can speak or cast spells that need a voice. Centered on a creature, the area moves with it, and the creature makes a Wisdom save to negate the spell; creatures inside an area centered on a point get no save.
- **T2 Standard Silence** — Range Medium · Target 1 · Area circle 4 sq @ target · Duration rank minutes · WIS save, fail: silenced  
  Complete silence fills a 20-foot radius centered on a creature or point within range. No sound is made, enters or passes through the area, so no one inside can speak or cast spells that need a voice. Centered on a creature, the area moves with it, and the creature makes a Wisdom save to negate the spell; creatures inside an area centered on a point get no save.
- Higher Tiers: T3 Improved Silence, T4 Advanced Silence, T5 Superior Silence

### Divine Favor

School: pneumancy · Skills: arcana · Domains: War

**Picked by:** Stumpy + Thora

_Blesses a weapon with radiant power, making it a Radiant weapon of the spell's Tier or of its own bonus, whichever is higher._

- **T0 Trivial Divine Favor** — Range Self · Target object · Duration rank turns · Activation bonus  
  The caster's own weapon becomes a +0 Radiant weapon, or a +X Radiant weapon where X is its existing bonus, for rank turns.
- **T1 Lesser Divine Favor** — Range Self · Target object · Duration rank minutes · Activation bonus  
  The caster's own weapon becomes a +1 Radiant weapon, or a +X Radiant weapon where X is its existing bonus if higher, for rank minutes.
- **T2 Standard Divine Favor** — Range Close · Target object · Duration rank minutes · Activation bonus  
  The weapon of a willing creature within range becomes a +2 Radiant weapon, or a +X Radiant weapon where X is its existing bonus if higher, for rank minutes.
- Higher Tiers: T3 Improved Divine Favor, T4 Advanced Divine Favor, T5 Superior Divine Favor

### Healing Word

School: pneumancy · Skills: healing, nature, perform_brass, perform_dance, invocation

**Picked by:** Stumpy + Thora

_Spoken as a reaction when an ally within range is about to take damage. Make a casting check: each success prevents damage, up to a cap at lower Tiers._

- **T0 Trivial Healing Word** — Range Close · Target 1 · Duration instant · Activation reaction  
  Spoken as a reaction when an ally within range is about to take damage. Make a casting check: each success prevents 1 damage to the ally, up to 4. Any prevention beyond the damage is lost.
- **T1 Lesser Healing Word** — Range Close · Target 1 · Duration instant · Activation reaction  
  Spoken as a reaction when an ally within range is about to take damage. Make a casting check: each success prevents 2 damage to the ally, up to 8. Any prevention beyond the damage is lost.
- **T2 Standard Healing Word** — Range Close · Target 1 · Duration instant · Activation reaction  
  Spoken as a reaction when an ally within range is about to take damage. Make a casting check: each success prevents 3 damage to the ally, up to 16. Any prevention beyond the damage is lost.
- Higher Tiers: T3 Improved Healing Word, T4 Advanced Healing Word, T5 Superior Healing Word

### Ward

School: resonance · Skills: healing, nature, invocation

**Picked by:** Stumpy + Thora

_Grants the target {temp_hp} temporary hit points for the duration. At Advanced and Superior it grants them to every ally within range; Superior also grants a +5 Morale bonus to damage reduction._

- **T0 Trivial Ward** — Range Touch · Target 1 · Duration rank turns  
  Grants the target 3 temporary hit points for the duration. At Advanced and Superior it grants them to every ally within range; Superior also grants a +5 Morale bonus to damage reduction.
- **T1 Lesser Ward** — Range Touch · Target 1 · Duration rank*10 turns  
  Grants the target 5 temporary hit points for the duration. At Advanced and Superior it grants them to every ally within range; Superior also grants a +5 Morale bonus to damage reduction.
- **T2 Standard Ward** — Range Touch · Target 1 · Duration rank*10 minutes  
  Grants the target 8 temporary hit points for the duration. At Advanced and Superior it grants them to every ally within range; Superior also grants a +5 Morale bonus to damage reduction.
- Higher Tiers: T3 Improved Ward, T4 Advanced Ward, T5 Superior Ward

### Heal

School: pneumancy · Skills: healing, nature, perform_ · Domains: Healing

**Picked by:** Stumpy + Thora

_Restores up to {minor_damage} minor damage, {moderate_damage} moderate damage, and {major_damage} major damage to the touched ally (at Advanced and Superior, to every ally within range)._

- **T0 Heal Petty Wounds** — Range Touch · Target 1 · Duration rank turns  
  Restores up to 2 minor damage, 0 moderate damage, and 0 major damage to the touched ally (at Advanced and Superior, to every ally within range).
- **T1 Heal Lesser Wounds** — Range Touch · Target 1 · Duration rank turns  
  Restores up to 4 minor damage, 2 moderate damage, and 0 major damage to the touched ally (at Advanced and Superior, to every ally within range).
- **T2 Heal Simple Wounds** — Range Touch · Target 1 · Duration rank turns  
  Restores up to 8 minor damage, 4 moderate damage, and 0 major damage to the touched ally (at Advanced and Superior, to every ally within range).
- Higher Tiers: T3 Heal Moderate Wounds, T4 Heal Advanced Wounds, T5 Heal Extreme Wounds

### Command

School: enchantment · Skills: arcana, perform_string, perform_oratory, invocation

**Picked by:** Thora

_Speak a one-word command that creatures must obey on a failed Wisdom save._

- **T0 Trivial Command** — Range Close · Target 1 · Duration 1 turn · WIS save, fail: compelled  
  One creature within range makes a Wisdom save or stays where it is on its next turn.
- **T1 Lesser Command** — Range Close · Target 1 · Duration 1 turn · WIS save, fail: compelled  
  One creature within range makes a Wisdom save or obeys one command on its next turn: drop, approach, flee or stay.
- **T2 Standard Command** — Range Close · Target 2 · Duration 2 turns · WIS save, fail: compelled  
  Up to 2 creatures within range make a Wisdom save or obey one command for 2 turns: drop, approach, flee, stay or grovel (fall prone).
- Higher Tiers: T3 Improved Command, T4 Advanced Command, T5 Superior Command

### Restoration

School: pneumancy · Skills: healing, nature, perform_ · Domains: Healing

**Picked by:** Thora

_Restores up to {minor_ability_damage} minor and {moderate_ability_damage} moderate ability damage to the touched ally. It does not restore major ability damage below Superior._

- **T0 Trivial Restoration** — Range Touch · Target 1  
  Restores up to 2 minor and 0 moderate ability damage to the touched ally. It does not restore major ability damage below Superior.
- **T1 Lesser Restoration** — Range Touch · Target 1  
  Restores up to 4 minor and 2 moderate ability damage to the touched ally. It does not restore major ability damage below Superior.
- **T2 Standard Restoration** — Range Touch · Target 1  
  Restores up to 8 minor and 4 moderate ability damage to the touched ally. It does not restore major ability damage below Superior.
- Higher Tiers: T3 Improved Restoration, T4 Advanced Restoration, T5 Superior Restoration

## Questions, issues and concerns

1. **Thora's eighth spell.** Moving her from Strength to Healing removed Might (Strength only). I put **Restoration** in its place. The other options are Cleanse (Healing), Sacred Flame, Silence, Magic Vestments, Harm or Surgery.
2. **No Channel Divinity from Healing.** Karthak's domains are Strength, Glory, Chaos, War and Fire, so Healing grants neither Cleric a Channel Divinity. Stumpy lost Glorious Charge (Glory), and Thora lost Strength Devotion. Both keep Martial Devotion (War) and Karthak's Resolve. Is a Healing pick meant to cost them that?
3. **Cleric picks are not checked.** The sheet shows Arcane Study points for Arcane Tricksters but nothing for Clerics. A pick outside the candidates, or a ninth pick, is granted silently. Should the sheet show "8 / 8 series" and flag an invalid pick the same way?
4. **Surgery as a ritual.** Rituals in the app come only from spells written in a carried Ritual book. A Cleric with the Healing skill has no way to cast Surgery as a ritual unless Surgery is in such a book. How should that work?
5. **Free blocks and free attacks are the DM's.** Spiritual Shield (Standard and up) and Spiritual Weapon (Standard and up) give free blocks or attacks each round. The engine does not offer them yet; the DM applies them. *(Open item in wizardly-ride: player-applied free actions.)*
6. **Divine Favor** makes the wielder's weapon a +N Radiant weapon through the new weapon enchantment rules (+X extra dice and typed damage). Worth checking at the table, because it changed how every magic weapon works.
7. **Healing Word** is a reaction that prevents damage, so in practice it is a block. Both Clerics take it: Tier 0–2 prevent 1 / 2 / 3 damage per success, capped at 4 / 8 / 16. Is it right that both of them rely on it?
8. **Six NPC Clerics** in `data/` (Cleric Slaver, Cultist, Cult Fanatic, Witch-Doctor Guliyet, Shaman Adhu Nazaryet, Wildman Witch Doctor Kotto) have no spell picks, so they know no Cleric spells, and several still list 3 domains.
9. **Draft conventions vs these spells.** The spell-conventions draft wants no `invocation` on spells and Tier adjectives in names; we have chosen otherwise (invocation marks Cleric-wide spells; named Tiers are allowed). Several Tier 0 durations are flat ("1 turn", "instant") where the conventions draft asks for rank rounds.
