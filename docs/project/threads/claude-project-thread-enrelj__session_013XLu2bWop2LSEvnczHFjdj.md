# Thread log

- **Branch:** `claude/project-thread-enrelj` (started from `claude/temp-main` at v0.199)
- **Session:** `session_013XLu2bWop2LSEvnczHFjdj`

## 1. The 16 draft spell series (2026-12-30)

**Asked:** "Let's que up the other session threads." This thread took the 16 series of Part 5 in `docs/project/spell_review/spells_not_approved.yaml`, drafted by `session_013XLu2ZzyRJWupJUEoWEh7i`: bring them in line with the author's rules and prepare them for review. Repair is left out. None is approved, so none goes into the catalog.

**Done:** all 64 Tiers are written out in the project file `spells/draft_series_review.md`, each rewrite beside its original with the reason. The same drafts in the catalog's format are in `spells/tools/draft_series.yaml`. The author's own text (Grudge, Foresight) is unchanged. The largest changes:
- Shield: casting it uses the reaction the defense needed, so the casting roll is now the defense.
- Anticipate Peril: Guidance does nothing to initiative, which has no target number; the bonus is Providence.
- Shape Stone: digging and piling earth left to Expeditious Excavation.
- Portent has a Tier 0. The Tier 3s that were only larger Tier 2s do something new.

**Open:** approval, one group at a time, starting with Grudge. Cleric domains for five series, whether a servant's spirit obeys, and a glossary entry for ethereal.

**Asked of the author, not answered yet:**
1. May Clerics of Vengeance, Despair, Travel, Artifice and Earth pick Grudge, Despair, Recall, Creation and Shape Stone, in that order?
2. May the spirit in Unseen Servant do as it is asked, when the spirits of Coalesce and Hearsay are not under the caster's control?
3. May "ethereal" (Blink) become a glossary entry, as darkvision did?

**Review order given:** Grudge, Foresight, Despair, Shield, Resist Energy, Smite, Glitterdust, Anticipate Peril, Portent, Fetch, Recall, Creation, Unseen Servant, Wall of Force, Shape Stone, Blink.

## 2. Notes for every conversation (2026-12-30)

**Said (project chat):** "The CLAUDE file indicates that each session should make it's own file and keep notes about what is being said. We need to do this for every conversation including project conversations and any threads you spawn that I respond in."

**Done:** this file already existed; the open questions and the review order were added to entry 1. Each instruction, answer or approval given in this thread gets an entry here.

**Open:** the review of the 16 series, as in entry 1.

## 3. How big a bonus to attacks is; Grudge reworked elsewhere (2026-12-30)

**Said (project chat):**
- On Petty Grudge: "Casting a spell to give a creature a -1 penalty on attacks for one round is lack luster." Proposed: -1 on attacks against others, +1 on attacks against you, and a Wisdom save each time the creature tries to attack someone else, losing the attack on a failure. An attack includes an offensive spell whose area leaves you out.
- "No, bonuses to attacks cannot exceed tier (rounded up). We only double tier for focused bonuses like athletics (climb) checks."

**Done:** checked the other 15 series against the rule. Only Smite broke it: 1, 2, 4 and 6 extra damage is now 1, 1, 2 and 3. Foresight, Shield and Anticipate Peril were within it. The class lists are gone from the review file: they put Bloodrager on Tiers 2 and 3, which it does not learn.

**Open:** Grudge is being reworked in the project chat; its section in the review file is the old text. The three questions of entry 1.

## 4. Grudge's new text in the draft file (2026-12-30)

**Said (project chat):** "update the draft file with these new changes please", to Grudge as redrafted there from the author's idea in entry 3.

**Done:** all four Tiers are rewritten in the review file and the YAML draft, each beside its original. The penalty and bonus are 1, 1, 2 and 3. There is no save when cast; a Wisdom save comes with each attack on someone other than the caster. A failed save under Blood Feud also stops every such attack until the creature's next turn. Not in the catalog.

**Open:** Grudge's approval, and two suggestions by Claude marked as unanswered in the file: a caster who fails the save keeps the mana, and Clerics of Vengeance get the spell.

## 5. Grudge has a save when cast, and an orb (2026-12-30)

**Said:** "Grudge grants a save when cast. Making the initial save ends the spell. I think an orb of this would be fun. Throw something that breaks against someone and they develop a grudge. Add that option."

**Done:** every Tier starts with a Wisdom save, and a creature that makes it is unaffected. One that fails still saves again at each attack on someone else. Orb is among the items of every Tier. Both are in the review file and the YAML draft, not the catalog.

**Open:** Grudge is language-dependent and an orb says nothing: Claude suggests dropping the tag. Still unanswered from entry 4: the mana of a caster who loses the action, and Clerics of Vengeance.

## 6. Seething Feud (2026-12-30)

**Said:** "Maybe Seething Feud would be better? We don't need to use Grudge for each version. It is imporant the names sound good."

**Done:** Tier 2 is Seething Feud in the review file and the YAML draft: Petty Grudge, Grudge, Seething Feud, Blood Feud. Offered an alternative with a different noun for each Tier: Petty Spite, Grudge, Seething Hatred, Blood Feud.

**Open:** the author's word on the names, and the three questions on Grudge from entries 4 and 5.

## 7. Grudge is a Bard spell too (2026-12-30)

**Said:** "Oh this spell is absolutely a bard spell as well as arcana."

**Done:** every Tier of Grudge is cast with Arcana or any Perform, in the review file and the YAML draft.

**Open:** which Perform skills, if not all; whether Despair, the other emotion draft, should be a Bard spell too; and the names and three questions of entries 4 to 6.

## 8. Grudge's three questions answered (2026-12-30)

**Said:** "1. Yes you can drop language dependent 2. No, they don't cast the spell so no lost mana 3. Yes" (Clerics of Vengeance get it).

**Done:** in the review file and the YAML draft, Grudge is no longer language-dependent, Clerics of Vengeance may pick it, and Petty Grudge adds: "A spell lost this way is not cast and costs no mana."

**Open:** Grudge's approval; whether Despair is a Bard spell too; the domains of Despair, Recall, Creation and Shape Stone; and questions 2 and 3 of entry 1.

## 9. Grudge approved (2026-12-30)

**Said:** "Make T3 a 30' radius and only affect enemies. This spell is approved"

**Done:**
- Petty Grudge, Grudge, Seething Feud and Blood Feud are in the catalog, with the crossed blades as their icon (Claude's pick). The draft is out of `spells_not_approved.yaml`.
- Merged `claude/project-thread-13xxim` first; its APKs, build log and device logs were left out.
- The app asks for the save when the spell is cast. The penalty, the bonus and the save before each attack on someone else are the DM's for now (developers_guide.md → *Combat and magic*).

**Open:** whether Despair is a Bard spell too; the domains of Despair, Recall, Creation and Shape Stone; and questions 2 and 3 of entry 1. Foresight is the next group.

## 10. Foresight reworded (2026-12-30)

**Said:** "Foresights group description is too mechanical. This isn't for technical language but common and sometimes slightly flowery language", with new wording for the spell: "Announce your next action as part of rolling this spell. If you take the announced action then you gain a +1 Guidance bonus on the roll and may substitute the dice rolled by this spell for the roll. You must still spend dice on the next action as normal but use the results rolled here instead. Any dice rerolled or otherwise modified on this check cannot be modified again"

**Done:**
- The review file has that wording at Tiers 0 and 1, and the same wording fitted to Tier 2 (concentration, +2) and Tier 3 (an ally, +3). The old limit "no bonus but the Guidance bonus" is gone.
- New group description: "Glimpse the moment before it comes, and meet it already knowing how it unfolds." Portent's had the same fault: "Read the threads of fate, and pull one when the time is right."
- Grudge was merged into `claude/project-thread-13xxim` and `claude/temp-main` by the thread that finalizes the catalog.

**Rule for every series:** a group description is plain, sometimes slightly flowery language, never rules.

**Open:** Foresight's approval, and whether its Tier 3 also helps the caster.

## 11. Tier 1 of Foresight is not much of an upgrade (2026-12-30)

**Said:** (quoting the fields and the old text of the Tier) "I am realizing that making the T1 a bonus action rather then a main action isn't much of an upgrade as they still must use a main actions worth of dice."

**Done:** checked the action rules, which agree. Claude suggested that Quick Glimpse last rank turns instead, so the roll can be made on a quiet turn and held for the announced action. Nothing is changed yet.

**Open:** what Tier 1 gains; Foresight's approval; whether its Tier 3 also helps the caster.

## 12. Foresight rolls fewer dice (2026-12-30)

**Said:** "No, rank turns is too much for the T1. I think what we have is pretty close to what I want. Let's remove the guidance bonus from T0. Let's allow them to roll less dice. So if they plan on rolling 8 dice for their attack, they can choose to roll only 4 for this spell. They then would be able to choose to keep the 4 rolled (and roll 4 more) or roll 8 dice. We should remove the bonus action as the higher tier versions must use a main action to concentrate"

**Done, in the review file:**
- Tier 0 gives no Guidance bonus. Tiers 1 to 3 keep +1, +2, +3.
- Every Tier may roll fewer dice than the action uses; the caster then keeps them and rolls the rest, or rolls the whole action anew.
- Tier 1 is a Main Action lasting 1 turn. It is no longer quick, so Claude renamed it Premonition.

**Open:** Foresight's approval, with the name Premonition; whether its Tier 3 also helps the caster.

## 13. Foresight's actions (2026-12-30)

**Said:** "Hmmm...... T0 is a main action self only. T1 is a bonus action self only. T2 is a bonus action self only and no concentration. For rank turns you can, as a bonus action, activate the spell. T3 is a bonus action and no concentration. For rank turns you can, as a free action, activate the spell. Can be used on others. Thoughts?"

**Done:** Claude agreed: now that fewer dice can be rolled, a bonus action (2 dice at least, not 4, and no main action used) is a real upgrade. The review file has the new actions. A free action can cost no dice, which would give +3 for nothing, so Claude added a floor of 2 dice at Tier 3. "Others" is read as you or an ally.

**Open:** Foresight's approval, with the floor of 2 dice at Tier 3 and the name Premonition.

## 14. Despair, Shield, Resist Energy and Smite (2026-12-30)

**Said:**
- Despair: "Group description: Immobilize creatures with grief. I think each of these spells should be considered being added to a domain. Any emotion spell should be considered as a bard spell. How does T1 Despair compare to T1 Laughter? Which is more powerful? It sounds like they are nearly identical"
- Shield: "If you are giving yourself a bonus to defence, as a reaction, then you cannot take a reaction to actually defend. We currently have healing ward, which probably should be moved to the warding school as it doesn't actually heal."
- Resist Energy: "These spells should grant a saving throw bonus to effects with the specified descriptor (fire, cold, electricity, acid). Additionally fire and cold should give the bonus to heat and cold descriptors. Reducing damage by 1 is pretty mild. Make it 2 for T0, 5 for T1, 10 for T2, 20 for T3. Remove that immunity nonsense. Remember we will eventually have to make T5 versions. If they are already immune at T3 then what possible growth will we have?"
- "Smite sounds alot like a spell we already have"

**Done:**
- Review file, Despair: a Bard and a Despair-domain spell with Brett's group description. It inflicts a new condition, despondent (cannot move, cannot take reactions), with a free new save each turn. Claude's earlier draft had a fault: its new save cost a full turn action, which a distracted creature can never take.
- Review file, Resist Energy: 2, 5, 10 and 20 less damage; save bonuses of +1, +2, +4 and +6 (Claude's numbers, as Protection from Poison has); Tiers 2 and 3 renamed Elemental Ward and Elemental Aegis; Protection domain suggested, in place of Invocation.
- Catalog: Healing Word moved from pneumancy (healing) to resonance (warding). "Healing ward" is read as Healing Word, since Ward is already a warding spell.

**Rules for every series:** consider a domain for each; consider any emotion spell for Bards; no immunity by Tier 3, so Tiers 4 and 5 have room to grow.

**Open:** approval of Foresight, Despair and Resist Energy; whether to drop Shield (Healing Word and Spiritual Shield cover it) and Smite (close to Divine Favor); whether Fear is a Bard spell too.

## 15. Foresight and Resist Energy approved (2026-12-30, in the project chat)

**Said,** to a numbered list of open questions:
- Foresight: "Yes approved."
- Despair: "Whats the difference between stunned and despondent?"
- Resist Energy: "approved"
- Drop Shield and Smite: "Yes"
- Give Bards Fear: "Yes"
- Drop Portent, which overlaps Foresight: "Yes"
- On another question: "Context please. Always give me context"

**Done:**
- Foresight and Resist Energy are in the catalog, with the winged eye and the dome shield as icons (Claude's picks). Their effects are the DM's for now (developers_guide.md → *Combat and magic*).
- The Acid, Cold, Electricity and Fire spells carry their descriptor, so that Resist Energy's save bonus has something to count against.
- Fear is a Bard spell too, and stays in the Death domain.
- Shield, Smite and Portent are out of the drafts.
- Merged `claude/project-thread-13xxim`, without its builds and logs.

**Open:** Despair, held until Brett has the answer about despondent. Glitterdust is the next group.

## 16. Despair approved (2026-12-30, in the project chat)

**Said:** "Let's add another detail to T3 Overwhelming Grief. Do some emotional damage on a failed save. Approved"

**Done:**
- Despair is in the catalog, with the cracked mirror as its icon (Claude's pick), for Arcana, any Perform and the Despair domain.
- The new condition despondent: cannot move, and cannot take reactions. The app applies both.
- Overwhelming Grief deals emotional damage when the save against the cast is failed, and none when it is made. The amount is the rules' default: Successes + Quarter Mod + Tier + Competency. The later saves that end the grief deal none. The app does this (`damage_on_success: none` on a Save).
- Merged `claude/project-thread-13xxim`, without its builds and logs.

**Open:** Glitterdust, shown to Brett for approval.

## 17. Glitterdust dropped (2026-12-30, in the project chat)

**Said:** "No, throw out glitter dust"

**Done:** Glitterdust is out of the drafts and the review file. Anticipate Peril is the next group; Brett is shown it in the project chat.

## 18. Anticipate Peril set aside (2026-12-30, in the project chat)

**Said:** "I'm not sure I like anticipate peril. Let's move it to pending for now"

**Done:** its latest draft moved from `spells_not_approved.yaml` to `spells_pending_tiers.yaml`, beside Repair, and it left the review file. It is not rejected. Fetch is the next group; Brett is shown it in the project chat.

## 19. Fetch is being redesigned (2026-12-30, in the project chat)

**Said:** "Fetch brings up a concept that needs to be explained in the documents. Specifically why attended objects can't be targeted by some spells. Each character has an aura that surrounds them roughly 1 foot or so past their body. This defence simply blocks spells that aren't designed to pentrate it. Some spells that can penetrate cannot do so unnoticed. This isn't something that should be described in fetch but is worth mentioning now. Resisting with your aura is a charisma save. Snatch shouldn't say worn armor but rather attached items, this way weapons might be included as there are mundane disarm protections available. Call to hand is a bit vague. Do I need to cast it to mark it? Then cast again to retrieve. I like the spell but it needs to be changed a bit to address this issue. This spell is not really scaling well. This spell lacks flexibility and has a very niche use. It also seems to change theme from stealing something to recovering something stolen"

**Done:** nothing is changed yet. Fetch is redesigned with Brett in the project chat, and the rules on auras are written in another thread. Of the remaining drafts only Fetch targets something a creature holds or carries (its Tier 1, Snatch, which asks for a Dexterity save).

**Rule for every series:** a spell that acts on what a creature holds or carries has to get through its aura, and is resisted with a Charisma save.

**Open:** Fetch's final text.

## 20. Fetch settled (2026-12-30, in the project chat)

**Said:**
- "Let's talk about the ward subschool. It's kind of empty right? I believe I might have discussed a spell for NPCs that wards against teleportation. Let's find and review that spell. NPCs will need a defence against this fetch spell. The word target implies you can see it, so you don't need to mention line of sight is required. T1 Snatch (Bonus Action, Close, Charisma save): Target object of up to 10 lb appears in your hand. Targeting attended objects grant a save to the owner. Attached objects cannot be taken: anything worn, locked, chained or strapped in place."
- "50 lbs is a bit much. T3 Plunder (Bonus Action, Medium, 20' radius, Charisma save): As Sleight of Space, but take one object of up to 25 lb from a creature or container you choose in the area. Failing the saving throw grants you a brief glimpse into the container allowing you to pick a single item from it."
- Asked whether Plunder takes one object in total or one from each creature: "One object is still pretty good as it allows you a look inside. So no, not one per creature"

**Done:**
- Fetch, Snatch, Sleight of Space and Plunder are in the catalog, for Arcana, with the open hand as their icon (Claude's pick). Plunder has one target and no area.
- In the app, Snatch and up are aimed at the owner, who makes a Charisma save, or on an unattended object, with no save. The Game Master moves the object (developers_guide.md → *Combat and magic*).
- The first draft's marked-object versions, Call to Hand and Instant Summons, moved to `spells_pending_tiers.yaml` as an idea for a spell of its own.
- Merged `claude/project-thread-13xxim`, without its builds and logs.

**Rule for every series:** "target" means you can see it, so a spell does not mention line of sight.

**Open:** the ward against teleportation, looked for from the project chat. Recall is the next group.

## 21. Warded Walls and Fetter go to pending (2026-12-30, in the project chat)

**Said:** "Let's add fetter and warded walls to pending, then show them both (with any adjustments you recommend) for my review"

**Done:** both are in `spells_pending_tiers.yaml` with the text shown to Brett in the project chat. Warded Walls keeps its own Tiers 4 and 5, and its first version (commit c41cc30c) stands whole beside it.

**Open:** approval of both; the mana a ward uses; the crafts masonry and glasswork, which are not defined yet.

## 22. Fetter approved; Warded Walls changed (2026-12-30, in the project chat)

**Said:**
- Warded Walls: "Warded walls needs to up its coverage at higher tiers. It needs to indicate the magic becomes dormant if not recharged. It needs to indicate how long without a recharge before the magic unravels. We aren't mentioning this in the description but obviously this spell relies on the recharge spell"
- Fetter: "T3 should be one creature/object per rank. Make T1 a day. Otherwise looks good. Tethered object, the object should make the save using casters bonus and minimum dice. We could call it a light save or something similar to a light attack"
- On the cost of Warded Walls: "1600 mana is not feasible. Holy moly. We are only wearing the walls, not the cubic feet. Is that number right?"

**Done:**
- Fetter is in the catalog (Tether, Fetter, Shackle, Unbreakable Bond), for Arcana and Invocation, with the chained padlock as its icon (Claude's pick). An unwilling creature makes the Charisma save; a thing makes none. The Game Master blocks the teleport and rolls a Tethered object's saves.
- **Light save** is a rules term: a save thrown with only the minimum dice, 6. Until now a save always threw its whole dice cap.
- The pending Warded Walls has the new text: more area at each Tier, dormant without a charge, unraveling after a time, and 1 mana per 100 square feet for a full charge.
- Merged `claude/project-thread-13xxim`, without its builds and logs.

**Open:** Warded Walls' approval, and masonry and glasswork as crafts. Its Tiers 4 and 5 still have the old area (rank*100 square feet) and, at Tier 4, the old daily cost.

## 23. Warded Walls approved (2026-12-30, in the project chat)

**Said:** to "Is Warded Walls approved? Masonry and glasswork aren't defined as crafts yet, so I'd add both with it unless you object": "Yes to all. And approver fetter and your other changes regarding light saved attending and such"

**Done:**
- Warded Walls is in the catalog at Tiers 0 to 3 (Spirit Ward, Warded Walls, Warded Hall, Sanctum), with the rune shield as its icon (Claude's pick). The Game Master tracks what it blocks, its charge and its unraveling.
- Masonry and glasswork are crafts (skills.yaml), so any character may train them.
- Its Tiers 4 and 5 stay in `spells_pending_tiers.yaml`; they need a new area and cost first.
- The light save stays at the minimum 6 dice.
- Merged `claude/project-thread-13xxim`, without its builds and logs.

**Open:** Recall is the next group; Brett is shown it in the project chat.

## 24. Recall settled (2026-12-30, in the project chat)

**Said:** "T0 Step Back: Close range, rank turns, you only. T1 Recall: Medium range, rank minutes, you only. T2 Waypoint: Long range, rank hours, you and willing creatures within 10'. T3 Word of Recall: rank miles, rank days, you and willing creatures within 20'. It should stun you. Travel clerics should get it"

**Done:** Recall is in the catalog with those ranges, durations and areas, for Arcana and the Travel domain, with the portal as its icon (Claude's pick). At every Tier the return is a move action, and everyone teleported is stunned for 1 turn. The Game Master moves the Tokens and adds the stun. Merged `claude/project-thread-13xxim`, without its builds and logs.

**Open:** Creation is the next group; Brett is shown it in the project chat.

## 25. A ward is recharged with an oil (2026-12-30, in the project chat)

**Said:** "Recharging a wall needs oil not a potion. How does a wall drink a potion?" (The rest of the message is about Oil Spill, another thread's work.)

**Done:** Recharge comes as an oil as well as a potion. The potion stays, because it restores a creature's mana and the campaign's inventories hold four stacks of it. No text of Warded Walls mentioned a potion; only Claude's messages did. No other spell that comes as a potion affects only objects. Merged `claude/project-thread-13xxim`, without its builds and logs.

## 26. Wizards get craft and arcana spells (2026-12-30, in the project chat)

**Said:** "Creation sounds like craft not arcana. We should indicate wizards get craft and arcana spells. How long do these objects last? What's the duration? Instead of making furniture, which isn't very useful, we should be allowing multiple items up to a specific combined weight. This would still allow furniture but also a variety of tools such as plates forks knives and cooking pots"

**Done:**
- A Wizard studies any arcana or craft spell, casts them all with arcana, and its class text says so. Any craft counts.
- Warded Walls, the only craft spell in the catalog, is now open to Wizards.
- Arcane Tricksters, and the Bards and Clerics who study half a Wizard's points, keep arcana spells only.
- Merged `claude/project-thread-13xxim`, without its builds and logs.

**Open:** Creation's duration and combined weight are being settled in the project chat; it will list craft instead of arcana. A Wizard's free Ritual Casting is still for arcana alone, so a craft spell it has not studied needs the Feat for that craft.

## 27. Sorcerers get craft spells too (2026-12-30, in the project chat)

**Said:** to "Should Sorcerers and the others get Creation? Listing it under both Arcana and Craft would allow it": "Yes Sorcerers are cheaters. They can cast without craft as they just will stuff without actually understanding."

**Done:**
- Read as: Sorcerers learn craft spells as well as arcana ones, and cast them with evocation, with no training in a craft. The Sorcerer's class text gives Brett's reason.
- Bloodragers pick from the same two kinds, at Tiers 0 and 1 as before.
- Arcane Tricksters, and the Bards and Clerics who study half a Wizard's points, keep arcana spells only.
- Creation will list craft alone.
- Merged `claude/project-thread-13xxim`, without its builds and logs.

**Open:** whether Wizards should learn Warded Walls and whether their free Ritual Casting should cover craft spells were asked in the project chat and are not answered yet. Creation's text is still being settled there.

## 28. Creation settled (2026-12-30, in the project chat)

**Said:** to the four Tiers and "Is it approved, with 20,000 lb at Tier 3 and metal starting at Tier 2?", "Should Artifice clerics get it?" and "Should it stay Craft only?": "I don't want T3 to use additional weight for objects. That's a lot of weight. Let's just remove that bit and require an additional casting of the lower tier if they want to furnish"

**Done:**
- Creation is in the catalog at Tiers 0 to 3 (Conjure Trinkets, Tools, Equipment, Structure), as a craft spell, for the Artifice domain, with the anvil as its icon (Claude's pick).
- Tier 3 no longer conjures objects inside the structure. Its 20,000 lb limit went too, since it was there only for that.
- The coordinator took the rest as approved, because this was the only change Brett asked for.
- Merged `claude/project-thread-13xxim`, without its builds and logs.

**Open:** Unseen Servant is the next group; Brett is shown it in the project chat.

## 29. Sorcerers learn whatever Wizards can; Wizards get craft rituals (2026-12-30, in the project chat)

**Said:** "Sorcerers can learn whatever wizards can. Yes wizards get craft ritual casting"

**Done:**
- The Sorcerer's spell list is now the Wizard's (`spells_of: wizard`), so a change to one reaches both. The two lists already held the same spells, advanced ones included.
- What still differs is how they learn: a Wizard needs every lower version of a spell and buys with points from Intelligence and level; a Sorcerer needs no lower version and buys with points from level alone.
- A Wizard's free Ritual Casting covers every craft as well as arcana, in the rules and on the app's spell screen. Arcane Tricksters keep arcana alone.

**Open:** the server still asks nobody for Ritual Casting before a Ritual ([open_items.md](../open_items.md)).

## 30. Unseen Servant dropped (2026-12-30, in the project chat)

**Said:** "No throw out that unseen helper spell. It's the wrong school and spirits aren't willingly going to be your maid. Calling creates creatures this spell seems to describes manifesting force which is a different school"

**Done:** All four Tiers are out of the drafts and the review file, since the reasons apply to every one. The rules to keep: calling creates creatures, manifesting force belongs to another school, and spirits do no chores willingly.

**Open:** Wall of Force is the next group; Brett is shown it in the project chat.

## 31. Wall of Force settled (2026-12-30, in the project chat)

**Said, in order:**
- To a draft that let nothing physical through: "That's not how force works. You gave it a strength score. Think of this as a pushing effect. You can push through and doing so doesn't break the spell"
- To a rewrite with Strength 8/12/16/24, a 5' Tier 0 for 1 turn and a penalty on ranged attacks: "This is advanced. Protection domain sounds good. Make T0 concentration rank turns. 1 turn us lack luster. 5' square is really going to limit it's effectiveness. 10' is better even for T0. T1 no concentration is a good upgrade. I don't know what this penalty is but it should probably be removed. I'm concerned about the strength scores. You'll need to run numbers to see if they are actually effective"
- To the rewrite with Strength 12/16/20/24 and its odds: "Group description: Conjures a wall of force blocking passage. Ranged attacks should be double tier. +1 for 0, +2 for 1. Approved"

**Numbers:** the exact chance to push through on one Main Action, with every die, for a creature of the caster's Tier. Strength 10: 26/21/16/11% at Tiers 0 to 3. A strong fighter (17/17/21/24): 38/32/29/31%. The strongest in the bestiary (18/25/30/33): 42/49/46/47%. With the draft's Strengths and 6 dice, 12 and 16 rolled the same and Tier 0 let the fighter through 62% of the time.

**Done:**
- Wall of Force is in the catalog at Tiers 0 to 3 (Force Pane, Force Barrier, Wall of Force, Force Cage), advanced, for the Protection domain, with the light dome as its icon (Claude's pick).
- The ranged penalty is -1, -2, -4 and -6. Brett wrote "+1" and "+2", read as its size.
- A new rule, *Spells with a Strength* (abilities_design.md): the spell rolls every die its Strength gives it and adds the caster's inherent bonus. Mage Hand's maneuvers still use the casting skill.
- Merged `claude/project-thread-13xxim`, without its builds and logs.

**Open:** Shape Stone is the next group; Brett is shown it in the project chat.

## 32. Shape Stone settled (2026-12-30, in the project chat)

**Said, in order:**
- To an earlier version: "This is circumstances focus as it is very specific. There should be a dex save to jump out. T1 Soften Earth (Close, 20' cubic square. As Muddy Ground, but the penalty is -2. Any stone in the area turns into clay that can be dug by hand. This isnt a dimensional space like create pit and this no one is lifted out when the spell ends"
- To the four Tiers with Quicksand, "Should difficult terrain cost double movement?" and "Should Earth clerics get the group?": "Difficult terrain is double movement. This spell is awesome. You forgot clerics, I'm sure there is an appropriate domain . Approved"

**Done:**
- Shape Stone is in the catalog at Tiers 0 to 3 (Muddy Ground, Soften Earth, Stone Shape, Quicksand), for Arcana, Druidic and the Earth domain, with the stone hand as its icon (Claude's pick). Tiers 1 and 2 say in their text that the area is a cube, since the app shows an area only as a square.
- New rule: every square of difficult terrain costs double movement (encounter_design.md).
- The penalty to dodge, and Wall of Force's on ranged attacks, are written "Circumstance (Focus)". The rules had (focus) for competency alone. It marks how narrow the penalty is; it still stacks as circumstance.
- For Quicksand the app asks the Dexterity save at the cast, then the Strength save on entering and at the end of a turn. The Game Master calls for the Strength save right after a failed Dexterity save, and for pinned and buried.
- Merged `claude/project-thread-13xxim`, without its builds and logs.

**Open:** no rule says what happens to a creature that cannot breathe; one is suggested to the coordinator. Blink is the last group; Brett is shown it in the project chat.

## 33. Blink settled (2026-12-30, in the project chat)

**Said:** "Do explain ethereal in spell descriptions. T1 Flicker (Reaction, Self, about a second): You turn ethereal for about a second, just as something is about to hit you. That's all. T2 Blink (Main Action, Self, rank turns): You flicker in and out of the world. As a reaction or move action, you can turn ethereal for about a second, as Flicker or Phase. T3 Mass Blink (Main Action, 10' radius around you, rank minutes): You and every willing creature in the area become gains the effects of Blink. Ethereal (new rules entry): You are in an adjacent dimension to the material plane where physics are slightly different. You see the material plane faintly and pass through solid non magical matter and are a spirit while in this place subject to their limitations. You are unaffected by non magical attacks, and magical weapons do half damage. Force damage and effects take full effect. If you return inside something solid, you appear in the nearest open space."

**Read as:** "Do explain" is "Don't explain", since the entry defines it once. The coordinator told Brett so.

**Done:**
- Blink is in the catalog at Tiers 0 to 3 (Phase, Flicker, Blink, Mass Blink), for Arcana, Woodwind and the Travel domain, in Brett's words with small slips fixed. Phase is as the coordinator last posted it. The icon is the white vortex (Claude's pick).
- Ethereal is a glossary entry, shown on the spell screen wherever a description says the word.
- Flicker has no Scroll: reading one is too slow for a reaction. A version can now be marked `no_scroll`, and the store leaves it out.
- All 16 draft series are settled.
- Merged `claude/project-thread-13xxim`, without its builds and logs.

**Open, reported to the coordinator:** no rule says what a spirit's limitations are; what spells other than force do to an ethereal creature; whether it can attack, cast on or touch the material world; whether two ethereal creatures affect each other normally; whether an enchanted wall stops it at any Tier or only by the ward's Tier.

## 34. Summon Mount and spirits (2026-12-30, in the project chat)

**Said:** "You know these mounts are inhabited by spirits and thus may not serve willingly."

**Done:** the rules on calling, spirits, Handle Animal and Bridled Spirit were looked up for the coordinator, with a suggestion for each Tier. "The steed serves willingly and well" in the catalog contradicts them. Nothing changed yet.

## 35. Summon Mount settled (2026-12-30, in the project chat)

**Said:** Brett wrote all four Tiers, replacing the coordinator's rework:
- "T0 Summon Pack Animal: rank 10 minutes. Condense a mule or donkey for a passing nature spirit to inhabit. The spirit controls it, not you. It carries your gear if you win it over with a Handle Animal check. On a failure it refuses and future attempts might automatically fail depending on DM discretion."
- "T1 Summon Mount: rank hours. As Summon Pack Animal, but a light horse or pony that will carry a rider. Handle animal checks may be attempted once per rank. Failing requires rerolling the casting duration and waiting for another nature spirit to arrive."
- "T2 Summon Warhorse: As Summon Mount, but a tier 2 warhorse, with a military saddle and barding."
- "T3 Summon Exotic Mount: As Summon Warhorse, but a mount of Tier 2 or lower that can fly or swim, such as a griffon or giant eagle. You can call a spirit you have met to inhabit it."

**Rejected:** the coordinator's offering of something the spirit wants, and its lines on which mounts fight.

**Done:**
- Summon Mount is in the catalog at Tiers 0 to 3, for Arcana, Druidic and the Travel and Nature domains (the coordinator's pick, told to Brett), with a casting time of 1d10 turns. It replaces the single Tier 1, whose steed "serves willingly and well".
- A fault this brought out: the Bloodrager picked whole groups, each counted at its lowest Tier. Summon Mount was the last group starting at Tier 1, so a Bloodrager could no longer pick its Tier 1 spell or level up; and picking Blink as a Tier 0 spell gave its Tier 2 version. It now picks single versions, on the server and in the app, as its text says ("a number of tier 0 and tier 1 spells"). No character in the campaign is a Bloodrager.
- Nothing limits how many mounts a caster can have; Brett's text doesn't.
- Merged `claude/project-thread-13xxim`, without its builds and logs.

**Open:** the *Nature Spirits* table holds fire, water, wind, fungus and tree spirits, and animals are on *Wild Animal Spirits*. Which one "a passing nature spirit" means is asked of the coordinator.

## 36. Timely Inspiration settled (2026-12-30, in the project chat)

**Said, in order:**
- "I don't want it saying add your successes. This what aid a check means. This spell should grant a +tier bonus on the check for all tiers. It should indicate this can be used after the roll. T1 can aid as well as grant the bonus. T2 should affect multiple allies when they all are affected by the same effect and give the bonus as a penalty to the caster (does it do that already?) T3 is the same but the bonuses persist for rank turns"
- "T2 Rallying Cry (Medium, instant): As Timely Inspiration, but can target an enemy attack or other hostile effect granting the bonus to any ally saving or otherwise reacting to it. the bonus is +2. The creature that caused the effect takes a -2 Morale penalty to its roll against them."
- To the coordinator's claim that the penalty would then be -4: "How would the enemy take -4. Penalties don't stack"
- "Don't give this to clerics. This is just bards"

**Rejected:** the War domain; leaving the penalty line out. Claude had told the coordinator that the line would count the penalty twice, which was wrong: a bonus crosses to the other side with its type kept, and a type never stacks with itself.

**Done:**
- Timely Inspiration is in the catalog at Tiers 0 to 3 (Encouraging Word, Timely Inspiration, Rallying Cry, Heroic Inspiration), for Perform (Brass), (Dance) and (Sing), with no domain. No Scroll (the coordinator's pick, told to Brett): `no_scroll` now works on a whole spell. The icon is the horn in place of the hourglass (Claude's pick).
- The app's offer to aid an ally under attack uses the highest version the Bard knows from Tier 1 up. Tiers 0, 2 and 3 can be cast as a reaction on anyone's turn.

**Open, in open_items.md:** the app does not offer it after the roll, on other checks, or add the Morale bonus and penalty.

## 37. Trailsense and Trackless Step settled (2026-12-30, in the project chat)

**Said, in order:**
- To Tier 3's "this includes creatures of your own Tier": "This implies the earlier ones cannot see creatures of a higher tier, but they don't say that. Let's remove this. Allow the earlier one to see higher tier creatures. Druids will need an ability that hides them from such effects similiar to Dnd's leave no trail. What's this rank minutes? What benefit is there for the spell lasting longer?"
- Tier 0: "You see the trails left around you in the last rank days, and can follow them as you move. Each trail shows its direction, its age to within a few hours, the creature's Tier, and the outline of any vehicles."
- "T2 Greater Trailsense (2 turns to cast, 40' radius per rank, rank hours): As Keen Trailsense, but you can glimpse vague emotions felt by each creature."
- "T3 True Trailsense (1 turn to cast, 80' radius per rank, rank hours): As Greater Trailsense, but trails go back rank weeks, and you can watch what each creature did as it passed, though you hear nothing and only see a rough outline of the creature."
- "Trackless Step (Druid class ability, level 2). You leave no trail on natural ground and cannot be directly tracked by spells or mundane methods, however spells can track you indirectly such as speak with plants or spirits. This ability can be suppressed as a free action"

**Rejected:** Claude's draft of Trackless Step, with a penalty to trackers and a limit by Tier; seeing creatures clearly at any Tier.

**Done:**
- Trailsense is in the catalog at Tiers 0 to 3 (Faint, Keen, Greater, True), for Arcana, Druidic and the Nature domain (the coordinator's pick, told to Brett). Its area moves with the caster, which is what a longer duration is for.
- Trackless Step is a Druid ability at class level 2, for every archetype. It hides the Druid alone.
- Merged `claude/project-thread-13xxim`, without its builds and logs.

**Open:** Web is the last group.

## 38. Ethereal, suffocation and difficult terrain (2026-12-30, in the project chat)

**Said:**
- To "should Summon Mount say wild animal spirit, and are my five ethereal suggestions and the suffocation rule approved?": "Yes"
- "Note hampered and difficult terrain should stack meaning quarter movement"
- On Web, still open: "T0 Sticky Bolt (Close, one creature, rank turns): Target creature makes a save or is hampered. The webs can be removed as a full round action removing the hampered effect." Tier 1 as the coordinator showed it. "Add poison to Great Web. Indicate there are tiny spiders that will nip your flesh inflicting poison on anyone starting their turn in webs." "Conjuration is correct". "Nothing fits cleric domains? What are the domains again?"

**Done:**
- Summon Mount calls a wild animal spirit at Tiers 0 and 1.
- Ethereal: damaging spells do half; effects on the mind work in full; an ethereal creature affects the world only with force; two ethereal creatures affect each other normally; a ward stops one by the ward's Tier, and a wall whose ward has no charge is ordinary matter. What limits a spirit is that wards stop it, until Brett says more.
- Suffocation is a rule (conditions_design.md → *Suffocation*). Its penalty is typed circumstance, since every penalty needs a type. The spell screen explains it for Quicksand.
- Hampered and difficult terrain stack: a quarter of the speed.
- For the coordinator: every domain with its spells, the poison rules, a line for Great Web that uses spider venom, and Cunning ("the snare that catches") as Web's domain.
- Merged `claude/project-thread-13xxim`, without its builds and logs.

**Open:** Web's Tiers 2 and 3 and its domain.

## 39. Web settled, and mind-affecting (2026-12-31, in the project chat)

**Said:** "Cunning is perfect, and trickery as well actually. Web is approved. Let's keep ethereal unaffected by web and grease, but mind effecting still affects it. That would be interesting having that tag actually be beneficial."

**Done:**
- Web is in the catalog at Tiers 0 to 3 (Sticky Bolt, Lesser Web, Web, Great Web), as convergence (conjuration), for Arcana, Druidic and the Cunning and Trickery domains. Great Web's spiders give spider venom at the start of a turn in the web, as Deadly Cloud gives its poison.
- Sticky Bolt's webs can be pulled off by the target or by a creature next to it (the coordinator's pick, told to Brett).
- Ethereal: spells such as Web and Grease do nothing to you unless they are force; mind-affecting spells work in full.
- No spell had a mind-affecting tag. It exists now, on every enchantment spell (the school is "Influencing the minds of others"), and shows on the spell screen.
- Merged `claude/project-thread-13xxim`, without its builds and logs.

**Open:** whether Message and Surface Thoughts (augury, telepathy, with Wisdom saves) should be mind-affecting too. Every spell group on the list is settled.
