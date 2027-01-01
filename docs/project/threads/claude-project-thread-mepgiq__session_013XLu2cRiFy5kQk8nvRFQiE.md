# Thread log

- **Branch:** `claude/project-thread-mepgiq` (started from `claude/temp-main` at v0.237)
- **Session:** `session_013XLu2cRiFy5kQk8nvRFQiE`

## 1. Rate the damaging spells by power (2026-12-31)

**Asked:** "Let's make a list of each damaging spell and rate them based upon potency. Is any overpowered or underpowered?" "Potency" was read as overall strength for the tier, not affliction potency.

**Done:** every damaging spell simulated at Tiers 0 to 3 against the campaign's and bestiary's enemies of its own tier, and rated against Fire. The list, numbers and assumptions are in the project's files: `spells/damage_spell_ratings.md`. No spell was changed.
- Overpowered: Spiritual Weapon (T2, T3), Acid, Cold (T1 to T3), Fear (T2, T3), Spark Shower (T2, T3).
- Underpowered: Call of Kali Ma, Harm, Poisonous Vapors, Poisonous Cloud, Overwhelming Grief.

**Open (with the author):** which of the suggested fixes to make. Rending Chord was rated on its unbuilt draft; armor and afflictions are still being discussed in the project chat.

## 2. Major damage and Call of Kali Ma's paralysis (2026-12-31)

**Said (in the project chat):** "Major damage reduces combat pool and is impossible to heal during combat. / Why wouldn't the paralysis cost a turn?"

**Done:** rated again with each point of major damage costing one combat die for the rest of the fight. The list is revised.
- Call of Kali Ma: T0 and T1 stay underpowered, T2 is a little weak, T3 is on par. The fix first suggested (more damage and a later save) is too strong at T2 and T3.
- The later save is passed more often because nothing is rolled against it. The paralysis still leaves the target helpless until its next turn.
- Vines' strikes have a threshold of 0, so about half their damage is major: now "strong". The Rending Chord draft names no threshold; at 0 it would be overpowered. Radiant damage is major against undead.

**Open (with the author):** neither the book nor the app lowers the combat pool for major damage. How many dice a point costs, and whether to write and build it.

## 3. Call of Kali Ma: the later save (2026-12-31)

**Said (in the project chat):** "Move the save to the end of turn", replaced before it was pushed by "Actually instead of moving it to the end of turn keep it where it is and just make the paralysis last till next turn on a failed save but remain for the turn on success".

**Done, on `claude/temp-main`:** the save stays at the start of the target's turn. Made, the paralysis ends when that turn does; failed, the target takes the damage and stays paralyzed until its next turn. New value `on_success: end_of_turn` for a free `target_escape_save`, used by Tiers 2 and 3. Tier 1 has no paralysis, so it is unchanged. Damage is still dealt by the DM.

Rated again: T2 on par at 2 major damage (a failed first save now always costs a turn, 0.8 turns a cast). T3 strong (0.65 turns for each enemy in the area). T0 and T1 stay underpowered.

**Open (with the author):** the damage. Suggested: T0 and T1 a quarter of the attribute plus bonuses, T2 stays 2, T3 its tier (3) instead of tier + competency. What major damage does to the combat pool is still unanswered.

## 4. How deadly paralysis is (2026-12-31)

**Said (in the project chat):** "Remember though, paralysis is far more then loosing a turn. Any ally can one shot a paralyzed monster. So even if it doesn't last more then a few creatures turn it is dangerous", then "23 damage would be how much major damage? Even if he survives can he fight?"

**Done (no spell changed):**
- The rules have no finishing blow: a helpless creature has no defense, and attacks gain +3. With the party's weapons one hit drops an average T2 enemy only for Olga (28%). One ally's whole turn does it 46% of the time, two allies 93%. At T1 one hit from Olga is enough (89%). Death Knell slays a helpless creature on a failed Charisma save.
- 23 damage on an unarmored T2 enemy is 9 major from slashing, 11 from piercing, 13 from bludgeoning. As the rules stand it fights on at full dice.
- Rated again: Call of Kali Ma T2 strong, T3 overpowered (suggested: 10-foot radius, 3 major damage). Mass Paralyze and the T3 lightning storm are also overpowered. The suggestion for Overwhelming Grief (save at the end of the turn) is withdrawn.

**Open (with the author):** what major damage does to the combat pool; whether the rules should have a finishing blow; which balance fixes to make.

## 5. Major damage costs 2 combat dice a point (2026-12-31)

**Said (in the project chat):** "Each point reduces max combat pool by 2. 9 major is 18 combat dice lost until the major damage is healed". Another thread builds the rule.

**Done (no spell changed):** every spell that deals major damage rated again with it.
- A paralyzed T2 enemy is out of the fight (dropped, or under 4 dice) after one hit from Olga 95% of the time, and after a random ally's turn 60%.
- Call of Kali Ma: T0 and T1 underpowered (suggested 2 and 3), T2 strong (stays 2), T3 overpowered (suggested 3, 10-foot radius).
- Vines: T2 strong, T3 overpowered (suggested threshold 3). Rending Chord T3 strong. Radiant against undead overpowered at every tier (suggested: half becomes major). Spiritual Weapon deals no major damage.

**Open (with the author):** which balance fixes to make.

## 6. Call of Kali Ma beside the Paralysis spells (2026-12-31)

**Said (in the project chat):** "T0 doing major damage is already very strong. I don't normally want t0 to do any but the evil and restricted aspects is why I allow this exception. / Compare the spell to the other paralysis apell"

**Done (no spell changed):** compared at every tier with the Paralysis group and Mass Paralyze; the tables are in the ratings file.
- T0 about even, T1 Seize Up far better, T2 Kali Ma better, T3 Kali Ma far better than Paralyze.
- The suggestion to raise T0 is dropped. T1: 2 major damage. T2: as it is. T3: 3 major damage and a 10-foot radius.
- Found: Kali Ma lists Invocation beside Restricted Magic, so any cleric can learn and cast it with no restriction. Death Knell lists Restricted Magic alone.

**Open (with the author):** which suggestions to make, and whether Kali Ma should need Restricted Magic.

## 7. Every spell over its full duration (2026-12-31)

**Said (in the project chat):** "If you are going to compare spells you need to take into account duration. How much total damage is each tier doing on average?"

**Done (no spell changed):** the ratings file now counts every damaging spell over its full duration, cut off at an assumed fight of 4 rounds after the cast, for an enemy that leaves the area and one that stays.
- Call of Kali Ma, major damage per cast: 0.9, 0.9, 1.6 and 3.9 (each creature at T3); dice lost 1.7, 1.9, 3.2 and 7.4. The earlier numbers already counted the repeats. Its ratings do not change.
- Changed: Terrifying Phantasm is overpowered (suggested: a save each turn to end it), Rending Chord T3 and Grease Fire on par. Spiritual Weapon's numbers no longer count bleeding.

**Open (with the author):** as before, which suggestions to make.

## 8. Call of Kali Ma is settled (2026-12-31)

**Said (in the project chat):** "Yeah I think Call is fine. You are right the spell won't last more then 2 rounds because it's likely they will be killed before that. These spells are both very powerful."

**Decided:** Call of Kali Ma keeps its damage and area at every tier, and the Paralysis spells stay as they are. The ratings file records it, and the suggestions for them are dropped.

**Open (with the author):** the suggestions for the other spells, Mass Paralyze (Daze group) among them, and whether Call of Kali Ma should need Restricted Magic.

## 9. Walkthrough of every spell to change (2026-12-31)

**Said (in the project chat):** "Walk me through each spell you want to change. Show me each tier of it and when appropriate show me other spells that you are using to justify your reason to change"

**Done (no spell changed):** `spells/balance_walkthrough.md` in the project's files takes twelve cases, strongest first: each tier as it is, the problem, the spells it is compared with, the change with simulated numbers before and after, and its cost.
- Spiritual Weapon T2, T3: no free attacks.
- Cold, all tiers: shock is half the damage.
- Electricity: T3 stuns only on a fumble; shock is half the damage at T2 and T3.
- Fear T1 to T3: a save at the start of each turn, ending the fear when that turn ends.
- Spark Shower T2, T3: blind for 1 turn.
- Radiant against undead: a quarter of it is major; Brilliant Light no longer doubles against undead.
- Strangling and Poisonous Vines: threshold 3.
- Mass Paralyze: 10-foot radius.
- Acid: half the damage goes into the counter.
- Terrifying Phantasm: another save after each later hit.
- Harm T0 to T2: 8 minor; 10 and 4; 12 and 6.
- Overwhelming Grief: half the attribute.

Dropped because the test failed: a Fear save that ends it at once, half of radiant as major, ordinary spell damage for Harm.

**Open (with the author):** which of the twelve to make, and whether 4 rounds is a fair fight length.

## 10. Why Olga did less than Spiritual Weapon (2026-12-31)

**Said (in the project chat):** "Why is Olga doing less. The bonuses should be the same. She gets half mod +2 + successes +bonuses. Spiritual gets half mod without the +2 and the same bonuses"

**Done (no spell changed):** the author is right for each hit: 26 for Olga against 20 for Stumpy's Spiritual Weapon at Tier 2. The spell led a single turn only through its free attack (three attacks to two), and the comparison left out Olga's bleeding and major damage, used a stronger caster than the party has, and gave the spell 1 damage too many on a dodged attack.
- Over the fight with bleeding, Tier 2: Olga 221, a good caster 203, Stumpy 177. The Tier 2 change is withdrawn.
- Tier 3: 854 against 656 for a greataxe with the same attribute and bonuses. The suggestion is now one free attack a turn (646), not none (438).

**Open (with the author):** which of the twelve to make, and whether 4 rounds is a fair fight length.

## 11. Olga's full attack rebuilt (2026-12-31)

**Said (in the project chat):** "Look man, your math looks funny. Olga gets her level in free dice on a full attack. She gets +2 from the weapon enhancement and +2 for a two handed weapon. She also has two additional dice from the weapon enhancement. She has tons of feats that she hasn't picked that could enhance further. Furthermore she didnt spend a spell on this nor mana. / Your math on this I suspect is way off"

**Done (no spell changed):** Olga's and Stumpy's turns were rebuilt from the live data, the server's builders and exact dice odds, and each hit was checked through the server's own attack resolution.
- Wrong before: her dice were split into two large attacks, where a full attack allows three of 4 dice (51 a turn, not 42); the Berserker's free dice were missing; Tier 3 was a guess. The two +2s and the 2 extra dice were already counted.
- Over a fight at Tier 2: Olga 271, as a raging Berserker 300, Stumpy's Spiritual Weapon 182. At Tier 3 (both level 8): 1142 raging, 595 without rage, 752 for the spell.
- **Spiritual Weapon needs no change at any tier.** Entry 10's Tier 3 suggestion is withdrawn.
- Olga's record is a plain barbarian at level 4 with no archetype and 5 open feat slots, so the app gives her no free dice. They come from the Berserker's Reckless Attacks, while raging.
- Rechecked the other cases: only Mass Paralyze used the party's attacks in its argument. Its case is weaker and now optional.

**Open (with the author):** Olga's archetype and feats, and which of the other eleven to make.

## 12. Major damage is split hit by hit (2026-12-31)

**Said (in the project chat):** "Come on man! She isn't doing 12 major damage per turn. You don't add all the damage from the round together when calculating major"

**Done (no spell changed):** each hit had been split on its own and only the major parts added, as the book and the server do. But 12 was still too high: the enemies were read from their templates, which carry no armor, because gear is rolled from loot tables when they are placed.
- With their real gear, Olga's landed hit does 3 to 5 major against the average Tier 2 enemy, 10 over three attacks. Against +2 medium or heavy armor it does almost none.
- Every simulated damage number was 5 to 12% too high. The walkthrough has the corrected ones. No suggestion changes: Spiritual Weapon still needs none (Olga 260 over a Tier 2 fight, the spell 173), and Mass Paralyze is weaker still.

**Open (with the author):** as in entry 11.

## 13. Enemies defend every attack, Olga uses maximum dice (2026-12-31)

**Said (in the project chat):**
- "Are the enemies dodging? Is she always hitting?"
- "Why is she only using 4? She typically uses max dice on each attack except the last uses the remaining"
- "4 dice against 2 Dodge is probably going to miss often. Each attack has 3 speed right? So she is wasting half the dice on speed by using 4"

**Done (no spell changed):** only the first attack of a turn had been defended, which was my assumption. The rules allow one defense per attack, limited only by dice. The walkthrough now has every attack defended, maximum dice first, from half the enemy's dice, and Olga at maximum dice: 10 and 5, or 10 and 9 as a raging Berserker.
- Over a Tier 2 fight: Olga 179, Berserker 198, Spiritual Weapon 153. At Tier 3 the spell is ahead on plain damage (698 against 584), but the Berserker ends an enemy sooner. Still no change suggested.
- A 4-dice attack lands 78% against a 2-dice dodge, a 10-dice one 95%. Small attacks still average more, because each hit brings 12 + bonuses. Maximum dice is the standard because it is how she is played.
- Strangling and Poisonous Vines are now optional. Harm's suggested numbers at Tiers 0 and 1 are lower.

**Open (with the author):** Olga's archetype and feats, and which of the other eleven to make.

## 14. Fire's +1 and moderate damage against cold (2026-12-31)

**Said (in the project chat):** "The rules for fire is all damage is increased by 1 and it's moderate. Is that being applied? Cold is minor right, which is easier to heal"

**Done (no rule changed):** the simulation matches the book and the app. Fire is moderate and gets +1 on every hit, splash and made save. Rain of Fire's later turns and burning do not get it: the book calls them no hit. Cold is minor. Rounding had hidden the +1.
- A Heal mends 2, 6, 12 or 24 minor damage but only 0, 2, 4 or 8 moderate. That matters for a party member, rarely for an enemy in one fight.
- Corrected in the walkthrough: Ice Storm stops 92% of enemies on their first turn, not 55%, because the zone hits again before they act. With half the dice it is 12%, not 0%. Halving is still the suggestion.

**Open (with the author):** whether fire's +1 should also count on Rain of Fire's later turns and on burning; which of the eleven suggestions to make; Olga's archetype and feats.

## 15. Cold's shock at a quarter of the damage (2026-12-31)

**Said (in the project chat):**
- "All fire damage is always +1"
- "I think you should move the shock from cold spells and move them into the cold damage type, so all cold damage inflicts shock. Make it 1/4 the damage though. How does that change things"

**Decided:** all fire damage gets +1, later turns and burning included. It is being built in the thread "Finalize spells for next version".

**Done (analysis only, nothing changed):**
- The shock is already on the cold damage type, in the book and the app. The Cold spells do not mention it. Only the amount would change.
- A quarter costs 2, 3 and 3 dice at Tiers 0 to 2, and 6 on Ice Storm's first turn (today 9, 13, 14 and 20). Nobody loses a turn to it. Cold is then on par with Fire.
- Rounded down, a +1 Freezing weapon would never cause shock, so the suggestion is a quarter, at least 1.
- Electricity's shock sits in its spells. The suggestion is the same quarter, left there. Thunderstorm still needs its stun limited to a fumble.

**Open (with the author):** at least 1 or rounded down; electricity; the other suggestions; Olga's archetype and feats.

## 16. Freezing weapons, and an effect of its own for cold (2026-12-31)

**Said (in the project chat):**
- "What do you mean a +1 frost would never inflict shock? That's obviously incorrect"; "Crap I don't want them to do the same thing"; "Hold on,"
- "+1 cold weapon converts most of the physical damage to cold. Reread the rules on these weapons"; "Shock makes more sense for electricity though. Cold would need something else if electric keeps shock"

**Decided:** the elements must differ. Shock goes with electricity, and cold gets another effect. Entry 15's "a quarter of cold damage as shock" is dropped.

**Done (analysis only, nothing changed):**
- The author was right about Freezing weapons: every bonus on the attack becomes cold damage. Olga's hit with a +1, +2 or +3 one deals about 6, 8 or 13 cold, beside 16 to 19 physical. The app follows the book.
- Three options for cold: Stiff (chilled, main actions cost 1 or 2 more dice), Numb (−1 or −2 on attacks), Freezing over (a chill that builds up to partially frozen). Suggested: Stiff.
- Suggested for electricity: shock at a quarter of the damage. Half is too strong.

**Open (with the author):** which effect cold gets; how much shock electricity gives; Thunderstorm (on hold); the other suggestions; Olga's archetype and feats.

## 17. List of damage types and their effects (2026-12-31)

**Said (in the project chat):** "Please list the damage types and their effects. We should also include the common additional effects for them that spells apply"

**Done (nothing changed):** the list is in the project's files as `spells/damage_types.md`: severity, what each type does, what its spells add, its weapon property, what several spells or two types share, and what is undecided.
- The book has the types in one table (Encounter, *Damage types*). It leaves out demonic damage and the spells' effects.
- Found on the way: the app makes radiant damage major only for creatures tagged "undead". Undead by race, such as the Skeleton and the Wight, take moderate damage. Emotional spells count an ace as 2, where the book says 3. Electricity's +2 against metal armor is only a reminder.

**Open (with the author):** whether to fix those app gaps; cold's effect; electricity's shock; Thunderstorm (on hold).

## 18. The author's version of the damage types (2026-12-31)

**Said (in the project chat):** "Let's ignore physical for this line of thought. Each physical damage should have a default bleed and threshold. Don't forget beneficial effects for these types such as reducing bleeding. Force deals full to ethereal. The damage severity is worth mentioning too. Ok. Plus 1 for fire isn't exciting but it's still something. Hampering enemies for 1 round but only if 5 damage is dealt could be good for cold. 1/4 damage to shock and +2 successes against metal armor is extremely strong. Maybe +1 circumstance would be better and the shock. Acid is crazy good, but I think we should also have it damage armor. 1/4 damage to armor. That makes it sound better but it's actually a drawback as it destroys loot"

**Done (nothing built):** drafted and tested in `spells/damage_types.md`, part 1.
- Cold is the weakest but usable. +1 circumstance against metal is worth nearly the +2 successes, except that it does not stack with the +1 for a target that does not defend.
- Acid at a quarter to armor matches the Sunder feat's durability damage. Nothing in the app writes or reads durability, and there is no Repair spell. One hit ruins light armor, three or four ruin plate. A short durability rule is drafted.
- Force against ethereal creatures is already in the Abilities glossary. The three physical types have default threshold and bleed, but the vines do not use them.

**Open (with the author):** half the damage into the acid counter; armor ruined or destroyed at 0; which armor counts as metal; Thunderstorm (on hold); the app gaps of entry 17.

## 19. Armor durability, and one extra effect for each damage type (2026-12-31)

**Said (in the project chat):** "Essentially armor has hardness and durability based upon material and thickness. Hardness is damage reduction. Less then Quarter damage is fine, then it's damaged -1 penalty, half damage is broken -2. At 0 durability it's destroyed. We will eventually need craft checks to fix. Let's make one additional effect for each type that is a common additional effect for spells rather then automatically applied"

**Decided:** armor has hardness and durability; damaged (−1) at a quarter lost, broken (−2) at half, destroyed at 0. Craft checks to repair come later. This replaces the durability rule of entry 18. Each damage type gets one extra effect that its spells add.

**Done (nothing built):** both drafted and tested in `spells/damage_types.md`, part 1.
- The book already has hardness and durability by material and thickness, unused. With hardness, a quarter of acid damage never harms metal, so the suggestion is that acid ignores it. Leather is then destroyed in about 2 hits, chain mail in 16 to 20, plate in 29 to 39.
- Extra effects suggested: fire burning, cold partially frozen, electricity stunned (on a fumble), acid corroded (half the damage to armor), radiant dazzled, emotional flustered, force pushed, demonic none.
- Sunder needs new wording to work with durability.

**Open (with the author):** whether acid ignores hardness; what the penalties apply to; the extra effects; half the damage into the acid counter; which armor counts as metal; the app gaps of entry 17.

## 20. Burning at a tenth, nauseated, and acid against hardness (2026-12-31)

**Said (in the project chat):**
- "Burning should require some description involving oil or something. Typically 1/10 damage as burning damage I think with a reflex save as a main action to put out / Do we have the nautiated condition? / If acid ignores hardness then the initial hit would probably destroy it"
- "Acid counter ignores hardness though....that might work"

**Decided:** burning needs something in the spell's text that keeps burning, at about a tenth of the damage. The rest is a leaning, not a decision.

**Done (nothing built):** `spells/damage_types.md`, part 1.
- Burning at a tenth is 2 to 3 a turn. The Dexterity save as a main action is already the rule. Only Grease Fire fits today; Rain of Fire would with "burning oil" in its text.
- The game has no nauseated or sickened condition. Nauseated is drafted as acid's extra effect: one main action, no eating, drinking or potions. This replaces "corroded" of entry 19.
- The author is right about leather: the first hit breaks it about 80% of the time at Tier 2 and destroys it 53% of the time at Tier 3, if acid ignores hardness.
- Recommended: his version. The hit is reduced by hardness, then a quarter goes to the armor; the counter ignores hardness and a quarter of its damage goes to the armor; half the damage goes into the counter. This replaces the suggestion in entry 19 that all acid ignores hardness.

**Open (with the author):** that version of acid; nauseated as drafted; Rain of Fire's text and Grease Fire's amount; what the armor penalties apply to; the other extra effects; which armor counts as metal; the app gaps of entry 17.

## 21. The acid counter is the creature's, not the armor's (2026-12-31)

**Said (in the project chat):** "No no no. The armor doesn't have an acid counter. The player does."

**Decided:** the acid counter belongs to the creature and does nothing to its armor. This corrects entry 20, which had the counter wear the armor down.

**Done (nothing built):** `spells/damage_types.md`, part 1. Only the hit damages armor: hardness comes off first, then a quarter of the rest comes off durability. Leather is destroyed in about 2 hits, hide in 4, a chain shirt in 17 to 29, chain mail in 39 to 85. Plate is practically immune below Tier 3.

**Open (with the author):** whether metal armor should be practically immune; half or all of the damage in the counter; the rest of entry 20's list.

## 22. The acid rule, spelled out (2026-12-31)

**Said (in the project chat):** "You are confusing me here. Acid damage is dealt. If it's greater then 10 then armor takes damage. Next round half damage is dealt to player and armor (even if none hit armor first turn"

**Decided:** the hit damages the creature, and its armor takes what is above the hardness. Next round half is dealt to the creature and its armor, whether or not the hit got through. This replaces the readings in entries 20 and 21.

**Done (nothing built):** `spells/damage_types.md`, part 1, with an example for plate and one for leather. Read as: it keeps halving each round as today, and the armor takes the full amount. At that, one hit destroys leather and usually hide, chain mail goes in about 5 hits at Tier 2 and plate in about 9. A table at a quarter stands beside it. The suggestion to halve the counter is dropped.

**Open (with the author):** the full amount or a quarter; nauseated; Rain of Fire and Grease Fire; what the armor penalties apply to; the other extra effects; which armor counts as metal; the app gaps of entry 17.

## 23. Magic raises hardness and durability (2026-12-31)

**Said (in the project chat):** "Mostly right. Magic plays a role and I believe I outlined it somewhere based upon Pathfinder rules but those rules are weaker then they should be. +1 should be equivalent to Pathfinder, but +2 is closer to +3 or 4, +3 is about 5 or 6, 4 is about 7 or 8 / Essentially both hardness and durability take a big step up when magical"

**Decided:** the acid rule of entry 22 stands, with the armor taking the full amount (the question of a quarter is read as settled by "mostly right"). Magic raises both hardness and durability, on the scale above.

**Done (nothing built):** `spells/damage_types.md`, part 1.
- Pathfinder adds 2 hardness and 10 hit points for each +1. The repository has only the hardness half (`Hardness Per Tier: 2` in the equipment config). Nothing on durability was found.
- Drafted at the lower end of each range: +1, +3, +5 and +7, which gives +2/+6/+10/+14 hardness and +10/+30/+50/+70 durability. Tables for every armor and shield from plain to +4, and acid hits at each Tier.
- One Tier 2 acid hit still usually destroys +1 leather; Stumpy's +1 plate takes about 11.

**Open (with the author):** the lower or upper end; nauseated; Rain of Fire and Grease Fire; what the armor penalties apply to; the other extra effects; which armor counts as metal; the app gaps of entry 17.

## 24. The higher magic scale, and leather too fragile (2026-12-31)

**Said (in the project chat):** "Your numbers work using the higher ones. / One hit destroying +1 leather armor is rough. / What dealt 14? Which tier was that amount based upon"

**Decided:** magic counts as Pathfinder's +1, +4, +6 and +8, so +2/+8/+12/+16 hardness and +10/+40/+60/+80 durability. One hit should not so easily destroy +1 leather.

**Done (nothing built):** `spells/damage_types.md`, part 1: tables redone at the higher scale.
- 14 was the average of the Tier 2 acid spell, after an enemy's usual armor, with made saves counted.
- Tested for leather and hide: durability 15 and 20, 20 and 40, and the armor taking half. Recommended 20 and 40 (20 for each point of thickness): one Tier 2 hit then destroys +1 leather 18% of the time instead of 87%.

**Open (with the author):** the durability of leather and hide; nauseated; Rain of Fire and Grease Fire; what the armor penalties apply to; the other extra effects; which armor counts as metal; the app gaps of entry 17.

## 25. Magic doubles hardness and durability (2026-12-31)

**Said (in the project chat):** "Let's do +5/+10/+20/+40 hardness for tier, doubling each time.  Then 20/40/80 also doubling for durability / Having mundane leather getting one shotted is fine. It's thin and not really designed to take an acid bath"

**Decided:** +1 to +4 add 5, 10, 20 and 40 hardness, and 20, 40 and 80 durability. The fourth durability, 160, is read from "doubling". This replaces the Pathfinder scale of entries 23 and 24. Plain leather and hide keep the book's durability; the proposal of 20 and 40 in entry 24 is dropped.

**Done (nothing built):** `spells/damage_types.md`, part 1: every table redone.
- One Tier 2 acid hit destroys +1 leather 31% of the time and breaks it 85%. It never destroys +2 leather.
- From +3, one hit hardly ever damages any armor. No armor is fully immune, because the rounds after the hit ignore hardness.
- Sunder stops working against metal at +3. Suggested: it ignores as much magic hardness as its own weapon's bonus gives.

**Open (with the author):** Sunder against magic armor; nauseated; Rain of Fire and Grease Fire; what the armor penalties apply to; the other extra effects; which armor counts as metal; the app gaps of entry 17.

## 26. The Tier 0 to 2 elemental spells (2026-12-31)

**Said (in the project chat):** "Great now that that's settled. Let's revisit the T0-2 elemental spells. / I want to write out the secondary effects in a YAML so they are defined. These secondary effects are just a suggestion or guide but one that should be defined"

**Decided:** the damage types and the armor rule are settled. The secondary effects go into a YAML, as a guide. That and the rules are built in the thread "Finalize spells for next version"; this thread reviews the spells.

**Done (nothing changed):** `spells/elemental_t0_t2.md`: Fire, Cold, Acid, Electricity and Sacred Flame at Tiers 0 to 2, as they are and as they would be.
- Hampered and shock leave the spells, because the types give them.
- A first version tied the secondary effects to tiers and aces. The author rejected that before it was sent (entry 27).
- Flagged: acid does 1.6 to 1.7 times Fire's damage at every one of these Tiers.

**Open:** see entry 27.

## 27. Secondary effects are not tied to tiers (2026-12-31)

**Said (in the project chat):** "No no no. We aren't defining which tier grants secondary effects. Simply saying what a more severe penalty for this damage is typically"

**Decided:** a type's secondary effect only names what a more severe penalty for that damage typically is. No tier grants it.

**Done (nothing changed in the rules):** `spells/damage_types.md` lists one per type with no tiers. `spells/elemental_t0_t2.md` proposes only to take out hampered and shock, which the types now give. Ice Ball keeps partially frozen and Ball Lightning keeps stunned, both on a fumble as today. No spell gains anything; a few options are listed for single spells.

**Open (with the author):** that proposal; whether any of these spells gets a new secondary effect; acid's strength. From before: Sunder against magic armor.

## 28. The author's list of damage types, with severe penalties in two steps (2026-12-31)

**Said (in the project chat):** "Nauseated, in Pathfinder, only allows a move. I like that. Sickened I think is just minuses, but could limit to one main action. These would be on a ladder. Do we already have something limiting you to one main action? / So / Fire +1 damage and reduce bleed, Severe: 1/10 burning / Acid Half Acid Counter plus durability damage, Severe Sickened/nauseated / Cold Hampered, Severe partially frozen/encased / Electric 1/4 shock, +1 circumstance against metal, Severe: lesser stun/stunned / Emotional +3 ace damage, Severe: shaken/despondent / Radiant Major vs demons, Severe: dazzled/blind / Necrotic? / Demonic?"

**Decided:** the list above. It replaces the secondary effects of entry 27. Nauseated allows only a move; sickened limits to one main action.

**Done (nothing changed):** `spells/damage_type_ladders.md`.
- Only distracted limits a creature to one main action today, and it also stops reactions. Sickened is drafted as the same with reactions kept.
- Missing: sickened and nauseated, both drafted. "Encased" is the game's frozen, "lesser stun" its distracted.
- Only fear and fatigue climb when repeated, and the app does not do it by itself.
- Radiant is major to undead in the book. Demons appear only in Brilliant Light. The app misses undead whose race is undead but who lack the tag.
- Suggested: necrotic stops magical healing for a turn, then winded and tired; demonic stays all major, then compelled and dominated.

**Open (with the author):** what "half acid counter" means; undead, demons or both; the two drafts; necrotic and demonic. From before: Sunder against magic armor; taking the four automatic effects out of the Tier 0 to 2 spells.

## 29. Sickened and nauseated approved; distracted and "lesser stun" (2026-12-31)

**Said (in the project chat):** "I want to consider making distracted only take reactions. What's its ladder? / Approved sickened and nauseated / What is lesser stun? I was hoping you would figure out the name of the condition I meant / My last message wasn't meant to change anything I was attempting to remember the rules"

**Decided:** sickened and nauseated as drafted in entry 28. The list in entry 28 changes no rule: acid keeps the full counter and radiant stays with undead.

**Considering:** distracted takes away only reactions. Its ladder today: distracted, stunned, paralyzed.

**Done (nothing changed):** `spells/distracted.md`: the eight spells that lay distracted; no feat, race, class, creature or item does. If it changes, a new step "staggered" would take today's text (one main action, no reactions). Suggested: Daze, Laughing Fit and Smoke Cloud move to staggered, Nauseating Vapors to sickened, and the other four keep distracted. The Distract spell could then lay distracted at Tiers 2 and 3.

**Open (with the author):** distracted and staggered; necrotic and demonic. From before: Sunder against magic armor; taking the four automatic effects out of the Tier 0 to 2 spells.

## 30. Distracted stays, no staggered (2026-12-31)

**Said (in the project chat):**
- "Hmm. Ok let's keep distracted as it is / I don't like the overlap with sickened though"
- "I don't want staggered. We shouldn't try to add conditions we don't need"

**Decided:** distracted stays as it is, staggered is not added, and no spell moves. This rejects the proposal of entry 29. No condition is added unless it is needed.

**Done:** the notes in `spells/distracted.md` and `spells/damage_type_ladders.md` say so.

**Open (with the author):** sickened overlaps with distracted (a way out: drop sickened, and let acid use distracted, then nauseated); necrotic and demonic. From before: Sunder against magic armor; taking the four automatic effects out of the Tier 0 to 2 spells.

## 31. Spells focused on debilitation deal much less damage (2026-12-31)

**Said (in the project chat):** "Walk me through it. Spells focused on debilitation, rather then damage, should do significantly less damage compared to damage spells of the same tier"

**Decided:** the rule as said. It applies to every spell whose main point is debilitation.

**Done (nothing changed):** `spells/debilitation_damage.md`.
- Fear with no attribute in its damage does 7.0 at Tier 2 and 7.7 at Tier 3, against 15.0 and 17.3 for Fire. Today it does 15.7 and 18.7.
- Also breaking the rule: Mockery at Tiers 1 to 3, Terrifying Phantasm, Pitch Darkness, and Starfall's later turns. A fix is suggested for each.
- The earlier suggestion to raise Overwhelming Grief's damage is withdrawn.

**Open (with the author):** those fixes; whether Mockery is a damage spell or a debilitation; sickened and distracted; the later save for Fear. From before: Sunder against magic armor.

## 32. Fear with a save at the end of each turn (2026-12-31)

**Said (in the project chat):** "Is death the best domain? Surely there is a second or third option / I don't like the description. Change it as follows / Target creature makes a save or is frightened; on a fumble it is panicked, on a success it is shaken. At the end of each of its turns it gains a save to reduce the severity by one step. / I guess I'll just have to accept spells having end of turn saves / Is this too weak?"

Before that he agreed to Fear's damage without the casting attribute.

**Done (nothing changed here):** ran his version for the project chat, which answers him. It is not too weak: about 1.5 turns fleeing at Tiers 1 and 2 and 1.0 at Tier 3, then about 1 shaken. Numbers in `spells/debilitation_damage.md`. Madness and Darkness suggested as further domains; neither has a spell yet.

**Open (with the author):** the domains; whether the fear penalty counts on the later save.

## 33. Emotional aces count 3 for everything (2027-01-01)

**Said (in the project chat):** "1. Yes to both / 2. Let's make a rule that q conditions effects never apply to saves against it / Here is an issue I see / Emotional deals 3 damage on an Ace / So the dice have two different results, one for whether it is successful and one for damage / I don't like that / I think we should consider saying all spells/effects involving the emotional descriptor treats aces as 3 successes. Then we make sure to put the emotional descriptor on any spell that deals emotional damage, and this would apply to emotional weapons"

Points 1 and 2 are built in another thread.

**Done (nothing changed here):** worked the idea out for the project chat, which answers him. Numbers in `spells/emotional_aces.md`.
- It adds about 1 success to a casting roll and 1 to 4 points to the chance of a failed save. Damage stays what the book says. Nothing becomes too strong.
- Suggested: only the caster's or attacker's roll counts aces as 3, and on a Wrathful weapon only the extra dice.
- Terrifying Phantasm, Grand Jingle, Pitch Darkness and Wrathful weapons would need the descriptor.

**Open (with the author):** whether to adopt it, and those two suggestions.

## 34. Mockery (2027-01-01)

**Said (in the project chat):**
- "Remember emotional is the weakest damage type. It is minor and thus easy to heal and a larger number of creatures are immune like the undead and probably demons will be too"
- "Hmm... No I think saves gain the benefit too. It goes both ways"
- "Ok. Let's do mockery"

**Decided:** emotional aces count 3 on the saves as well. This replaces the suggestion in entry 33 to keep them at 2.

**Done (nothing changed here):** `spells/mockery.md`, for the project chat, which walks him through it.
- Mockery does about Fire's damage. What makes it too strong from Tier 1 up is the penalty, which has no later save: 3 to 6 turns.
- Suggested: leave the damage, and add a save at the end of each turn that ends the penalty.
- Fear still holds with the new saves: about 1.3, 1.3 and 0.9 turns fleeing, and 6.8 and 7.3 damage.

**Open (with the author):** the suggested Mockery.

## 35. Saves don't count emotional aces as 3 (2027-01-01)

**Said (in the project chat):** "That's too confusing. Saves don't get the 3 per ace"

**Decided:** only the caster's roll counts an emotional ace as 3. This takes back the decision in entry 34.

**Done (nothing changed here):** ran Mockery and Fear again that way and corrected `spells/mockery.md`. The suggestion for Mockery stands. Fear still holds: 7.0 and 7.7 damage, and about 1.6, 1.5 and 1.0 turns fleeing.

## 36. Which saves should move to the end of the turn (2027-01-01)

**Said (in the project chat):** "Yes. Please also review spells to see if any need their saves moved to the end of turn"

**Decided:** yes to the suggested Mockery. It is built in another thread.

**Done (nothing changed here):** `spells/end_of_turn_saves.md`. It replaces the earlier advice to put every later save at the beginning of the turn.
- Move: Despair, Crushing Despair, Overwhelming Grief, Laughing Fit, Hideous and Contagious Laughter, Lingering Confusion and Confusion, Lesser Paralyze and Paralyze. Each goes from about 0.1–0.6 turns lost to 0.9–1.5.
- Overwhelming Grief would then be too strong unless its damage leaves the casting attribute out.
- Call of Kali Ma's rule can be said as an end-of-turn save with the same result.
- Without a later save, and should have one: Deep Confusion, Terrifying Phantasm, Falling Stars, Starfall, Starburst and Gag.

**Open (with the author):** all of these, and whether Blind and Mass Blind stay permanent on one failed save.
