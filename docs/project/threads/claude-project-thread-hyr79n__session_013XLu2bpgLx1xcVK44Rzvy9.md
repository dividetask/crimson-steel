# Thread log: the project chat

- **Conversation:** the main chat of the project "Spell Effects and Descriptions"
- **Session:** `session_013XLu2bpgLx1xcVK44Rzvy9`
- **Branch:** the chat has none. The thread "Keep notes on project conversations" writes this file, on `claude/project-thread-hyr79n`.

Times are UTC. This file records what was said in the chat: what the author asked and decided, what was rejected, and why. What was built for the spells is in the log of the thread "Finalize spells for next version", [claude-project-thread-13xxim__session_013XLu2cWjd6ZadaqhCaXMcr.md](https://github.com/dividetask/crimson-steel/blob/claude/project-thread-13xxim/docs/project/threads/claude-project-thread-13xxim__session_013XLu2cWjd6ZadaqhCaXMcr.md), called *the spell log* below. "Suggested" marks a proposal of Claude's; it is a decision only where the entry says the author accepted it.

## 1. Start from the four old sessions (2026-12-30, 00:42)

**Asked:** start with `session_013XLu2ZTZ47MoKHYD6apW1L`, `session_013XLu2Z27c28DVKoL3a3Gqv`, `session_013XLu2ZzyRJWupJUEoWEh7i` and `session_013XLu2YRjsm6D4EDLb2qnxx`. The project's goal: every spell has Tiers 0-3, a group description, icons, and effects that follow the rules.

**Done:** thread "Finalize spells for next version" started. It found 59 of 86 groups complete and 27 missing a Tier, with drafts for all 27.

**Open, never answered here:** whether one icon per group is enough (suggested: yes), and new art for Detect Magic or Languages, which share a picture.

## 2. Old sessions archived; one at a time (00:52)

**Said:** "I have archived them. Please remind me where each left off, one at a time, so we can continue their work."

**Done:** began with Spell descriptions corrections. The 16 draft series and the light levels were left for later (entry 26).

## 3. Free saves, and areas for the 2- and 4-target spells (00:54)

**Asked:** free saves are treated like afflictions: they must be rolled, at the same time as the afflictions.

**Said "Good" to:**
- Grace, Insight, Might, Presence, Vigor, Wit, Resistance and Magic Vestments: Tier 2 affects you and every ally in an area around you, Tier 3 a larger area.
- Standard Command, Wrath of Kali Ma and Grand Rending Chord: an area each, as Fear has.
- Benign and Forced Transposition stay at two targets, because they swap two creatures.

**Done:** thread "Roll free saves with afflictions" started. The areas went to the spell thread.

## 4. How to show new Tiers; Repair to pending; Darkvision (00:58 to 01:04)

**Said:**
- "Always show me the versions that already exist when giving me new tiers of them."
- Repair is removed for now and moved to pending: "I am not ready for that spell."
- Darkvision's Tier 1 grants low-light vision, under another name. Tier 0 lasts minutes per rank and affects only yourself; Tier 1 affects a touched creature. Greater Darkvision is shared by several creatures and does not see through magical darkness: "I am tempted to say nothing does."
- Names: Fleeting Low Light Vision, Low Light Vision.
- "Why are you changing the description for darkness after I specifically defined it." A definition the author wrote is not replaced.
- Then: group description "Grants low light vision or darkvision", Tier 2 "Target creature gains darkvision", Tier 3 "Creatures gain darkvision".
- Agreed that the old Tier 2 text becomes the glossary's definition of darkvision.

**Superseded by:** entry 6.

## 5. Daze (01:06 to 02:53)

**Said:**
- The names are poor: Tier 2 affects several targets, so why isn't it called mass daze? Names should say the effect, not an adjective: Distract, Stun, Mass Stun.
- Tier 3 "needs to be a bigger step up then just a slightly larger area".
- Tier 0 is Daze, since another group already has a Distract; "Otherwise the spells are good."
- A group description must not name a condition that some Tiers don't inflict.
- Dwarves don't gain darkvision. Racial feats and abilities must not redefine terms.

**Revised by:** entry 14.

**Open, never answered here:** how far the Cloaker's darkvision reaches (suggested: 60 feet), and a new group description for Fear. Blind's was settled in entry 60. Hideous Laughter's was accepted in entry 13.

## 6. No darkvision for player characters; Death Knell (03:01 to 03:11)

**Said:**
- "The more I think about it, the more I don't want player characters to gain dark vision." The Darkvision group grants only low-light vision, and its higher Tiers also a bonus against effects with the light descriptor. The redraft was approved: Fleeting Low Light Vision, Low Light Vision, Guarded Sight, Mass Guarded Sight, with the descriptor suggested for Dazzle, Spark Shower, Light and Sacred Flame.
- "Spells never heal damage equal to successes. All healing is capped per the YAML used in Heal."
- Death Knell heals only from a creature of sufficient Tier, as Heal does but without the magic toxicity.
- First "Higher tiers don't grant a save", then changed to: only dying creatures are denied a save.
- Helpless includes sleeping.
- Death Harvest grants the same bonus as Death Toll; there was no reason for it not to.
- A slain creature's soul is destroyed, in every Tier. Approved.
- On order of work (03:02): first no next spell until these were approved, then the next may be shown while these are redrafted, "Just make sure to come back to these other spells."

**Settled in entry 61:** whether a destroyed soul stops a creature from rising as undead or being brought back.

## 7. Diagnose (03:19 to 03:20)

**Said:**
- +4 at Tier 2 is inappropriate: +1 for Tiers 0 and 1, then + the Tier.
- The blood comes from the patient, not from the creature that caused the affliction, so "without needing its blood" is wrong.
- Tier 3 was not strong enough for the step. It lasts days per rank, and identifying the affliction lets the caster picture the creature: an estimate from its bloodline, worded as fantasy.
- "Perfect" to the revision.

## 8. Entangle and sleeping poison (03:33 to 03:54)

**Said:**
- Wrote the texts of Grasping Weeds, Entangle and Strangling Vines: every creature is hampered and saves or is held. Tier 3 is Poisonous Vines, a light attack with a sleeping poison.
- Sleeping poison is Wisdom damage. A spell that inflicts an affliction gives it potency equal to bonuses plus successes. (For poisons, entry 25 replaces this.)
- **Rejected:** vines that "burst from the ground". "The biggest drawback to this spell is the fact that it requires plant life to cast."
- Group description: "Existing plant life grows and animates to slow, hold or strangle creatures." "This is sufficient": no line about failing without plants.
- "Yes" to sleep venom dealing Wisdom damage everywhere and to every damaging hit adding poison. "We need to define many different afflictions and this is an affliction that will be used by other creatures."

**Open, never answered here:** whether bleeding from spells keeps the weapon rule (suggested: yes), and when to define the other afflictions.

## 9. Expeditious Excavation and Expeditious Retreat (03:58 to 04:20)

**Said:**
- Dig: creatures in the square can move to an adjacent one as a free action or land on their feet, and adjacent squares gain partial concealment for 1 turn. It is Tier 1 without the save and without digging yourself out. "Good" to Tiers 2 and 3.
- Expeditious Retreat: "+10 bonus for one turn is really meaningless", so Tier 0 gives +30 for rank turns. Tier 2 affects allies within 10 feet, without ignoring difficult terrain. Tier 3 affects allies in Close range.
- Names: Quick Step, Personal Retreat, Rapid Escape, Wind Runners.

## 10. Glamour and Grasp (04:22 to 05:09)

**Said:**
- Glamour changes your appearance, so its area is on you, not placed at a distance. Tier 0 is one target in Close range; Tier 1 is on you and covers all creatures in Close range. These spells move with you, and the YAML should say so.
- The descriptions should be clearer and say creatures in range of you. The author then wrote and approved Targeted Glamour, Lesser Glamour, Glamour and Greater Glamour.
- Grasp's names are terrible: "How is this effect trivial?" Its text is too wordy: "This is a common mechanic and thus should not be reexplained for each spell." The author wrote Grasp, Accelerated Climb, Rapid Climb and Mass Climb.
- Climbing is typically 1/4 of land speed, or half speed at -2 Circumstance. A creature with a climb speed needs a climb check only when the climb is especially hard.
- A bonus limited to one specific use of a skill is double the Tier; a general bonus is not.

**Open, never answered here:** saves when a creature enters a spell's area are not automated (suggested: automate them).

## 11. Grease, and three approvals (05:17 to 05:26; 07:34)

**Said:**
- The save is for creatures in the area when the spell is cast, or taking a main action in it. At Tier 1 only a creature targeted directly is greased, never one falling in the grease.
- Oil Spill coats creatures, held items and surfaces. A successful save keeps held items and weapons from being greased, but nothing keeps the creature from it.
- Unsure about Burning Grease at first, then kept it as "pretty potent" and renamed it Grease Fire. **Rejected:** the two replacements offered.
- "Yes" to adding the climbing rules, to Timely Inspiration's shorter text, and to the new bonuses of Resistance and Death Harvest.
- Burning from the grease spells is Bonus Damage: "I don't want you to write that in the spell, but it should be a rule."
- 07:34: Grease Fire ignites immediately. A greased item: "Its holder takes a -2 Circumstance penalty on checks to keep hold of it, and each action using the item requires a dexterity save to avoid dropping it."

## 12. Hearsay (05:26 to 07:13)

**Said:**
- **Rejected:** the first Tier 3, as not a good enough upgrade. It should equal a 4th or 5th level Pathfinder spell and allow a conversation. The spirits are not under your control, so you cannot make them spread a rumor.
- Tier 0 shares information, and gets some on a critical. Tier 1 gets yes or no answers. Tier 2 is good as it is. "Tell them something, true or false" belongs to Tier 0 alone.
- 05:36: "You are going to go back to the Hearsay spell right? I did say I wasn't done with it." Claude had taken it for approved and added it.
- 3d10 minutes is the time the spirits take to show up, not the spell's duration, and the text used a duration it did not define.
- **Rejected:** a rewrite adding "When the casting time ends". "The description was fine, you just need to put a duration in there."
- 07:13: "Hearsay is good."

**Decided by Claude, not objected to:** Tiers 0-2 last rank minutes.

## 13. Hideous Laughter, first version (05:33 to 05:34)

**Said:** prone goes back into the spell, and the full round save becomes a free save at the start of the turn. "Good. Approved", with the new group description as shown.

**Superseded by:** entry 14 for its Tiers.

## 14. Daze, Hideous Laughter and Hold Person balanced together (05:36 to 05:59)

**Said:**
- Compare Hold Person with Daze, then with Hideous Laughter too, since the effects are similar. Stunning for a single turn is underwhelming for Tier 1.
- Hideous Laughter: Tier 1 only distracts, under another name. Tier 2 is called Hideous Laughter and has the old Tier 1 effects. Tier 3 is Tier 2 on one creature, and adjacent creatures must save or be affected. It has the language-dependent tag.
- Stiffen: hampered on a failed save, stunned on a fumble.
- Compare groups by showing every Tier 0, then every Tier 1, and so on.
- In D&D, Hold Person was limited to humanoids because it is potent. Here the limit is low Wisdom. Stunning allows no coup de grace, as paralysis does, so Daze needs no limit. Tier 3 allows the Tier 2 effect on any creature. **Rejected:** Hold Group.
- A creature with Wisdom above 10 is stunned on a failed save and hampered on a successful one, because Tier 0 must not be better than Tier 1. The cutoff stayed at 10; 12 was suggested.
- **Rejected names:** Hold Person, Total Paralysis. "Maybe Lesser Paralyze and then Paralyze."
- "All 3 spell groups are approved."

## 15. Who learns Paralysis (06:02 to 07:10)

**Said:** the whole line is advanced. It should be offered to some clerics if not all. Then: "Advanced spells can be common to every cleric. It is a spell that every cleric can cast in pathfinder. Let's make it common to all clerics."

**Rejected:** Claude's view that a common cleric spell doesn't fit an advanced spell, and the domains Order and Vengeance.

## 16. Illusion of Calm; showing concentration (07:13 to 07:21)

**Said:**
- Why does Hidden Presence have an Intelligence save and Calm Draw none? (Calm Draw gained it.)
- Concentration should be shown on every spell that has it, in the duration, on the tablet and elsewhere: "Duration concentration (max rank/rounds) maybe?"
- **Rejected:** the first Tier 3, as not a good enough step. In the final one, spells only appear to come from the illusion.
- No text on when observers roll, since the app won't roll those saves, and none on attacking while invisible, since the earlier versions don't mention it.
- "Approved." Arcana is the right skill, "but probably a Cleric Domain too".

**Decided by Claude, not objected to:** the domain is Trickery.

## 17. Lull becomes Calm (07:23)

**Said:** Fleeting Calm, Calm Creature, Calm Group, Calm Crowd. Calm Group has a 20' radius. Calm Crowd affects all enemies in Medium range. "Approved." Lysander and The Fey Host switch to Laughing Fit.

## 18. Magic Weapon (07:27 to 07:41)

**Said:**
- It must be a cleric domain spell. Not War: "I think there is something better", then "Artifice is perfect for magic weapon."
- "There is no such thing as a +1 guidance bonus to attack rolls that doesn't also grant a bonus to damage." Tiers 0 and 1 differ only in duration.
- Tier 3 gives +3, not a bonus equal to your Tier.
- Wording: "Imbues the target weapon with a guidance enhancement". Group description: "Temporarily imbue your weapon with a guidance enhancement".
- Names: Fleeting Enchantment, Minor Enchantment, Enhance Arsenal; Tier 2 is "Something Enchantment". "Approved" with Potent Enchantment, as suggested.
- It gives everything a regular magic weapon does, the additional dice included.

## 19. Mockery (07:41 to 07:48)

**Said:**
- Tier 0 uses a quarter of Charisma where Tier 1 uses half.
- Flustered is -1 and becomes a ladder, up to -3.
- "Mostly Approved": Biting Words and Cutting Words sound about equally strong. **Rejected:** Jeer, Insult, Ridicule, Public Humiliation as a set. "I like the other names. Petty Mockery is good."
- "Drop Cruel and just make it Ridicule. Approve the Mockery line." So: Petty Mockery, Biting Words, Ridicule, Scathing Satire.
- 07:51: "Flustered doesn't affect saves, just actions."

## 20. Obscuring Mist (07:46 to 08:00)

**Said:**
- Fog Cloud gives partial concealment to adjacent creatures. It is a domain spell too, and "should absolutely go to druids".
- "Drop the freezing": Tier 3 is more like smoke, where breathing is difficult. Its effects are approved.
- **Rejected names:** Choking Smoke, Smothering Fog. "Smoke Cloud maybe", which was used.
- "I really like Cloudkill": it becomes a series of its own. **Rejected:** putting it into Obscuring Mist.
- "Tempest is right for Obscuring Mist."

## 21. The Deadly Cloud series: names and access (07:57 to 08:00)

**Said:** creatures are not poisoned only once; the potency goes up each round they are in the cloud. Names: Nauseating Vapors, Poisonous Vapors, Poisonous Cloud, Deadly Cloud. Not a Druid spell; "Plague is perfect"; advanced. It is conjuration, not Resonance.

## 22. What Resonance is (08:00 to 08:08)

**Said:**
- First: Resonance is restricted to simple elements such as fire, water or electricity, perhaps not acid; it can move air but not make it.
- Then rethought: fog needs little water, since the air contains it, and electricity comes from rubbing air together. A spell making gallons of water is conjuration.
- The acid spells move to conjuration. Obscuring Mist and the fire spells stay.

**Open:** the new elemental text ("Creating fire, cold and electricity, and drawing mist from the air. It can move air and water, but not make them.") was shown and never answered here.

## 23. Poison needs no save to land (08:08)

**Said:** "You don't make saves to avoid being poisoned. You just get poisoned. Poison saves are made after you get poisoned to resist it's effects and lower it's potency." A spell does not explain that potency rises: "That is how poisons work and shouldn't be explained here." The author wrote the texts of Poisonous Vapors and Poisonous Cloud.

## 24. Deadly Cloud's numbers questioned (08:13 to 08:16)

**Said:**
- A Tier 3 creature almost certainly has more than 12 Constitution; 10 is the minimum if they dumped the stat.
- Assume 1 or 2 rounds in the cloud. A creature would be an idiot to stay 3.
- How is the potency calculated for each round?
- "Creatures don't take poison damage. Poison is an affliction." A poison bite raises the potency of a poison.
- "+10 in bonuses is insane": the characters have +2 in total at level 4, which is Tier 2. The save was skipped: with 2 successes a creature takes no damage.

**Open, never answered here:** the new texts of Poison Bite and Ghoul Fever.

## 25. A poison's potency; how deadly the cloud is (08:18 to 08:30)

**Said:**
- A poison's potency is bonus + a quarter of the stat + successes. Bonuses include the spell's Tier as Guidance and all Competency, class and feats included; then also the creature's Tier bonus and the ascendancy bonus.
- "redo the numbers and check the spell to see how deadily it is", with a full breakdown for Tier 2 and 3 creatures and every assumption.
- Minor and moderate Constitution damage are just as deadly. They differ in recovery time.
- Deadly Cloud "absolutely should kill tier 0 creatures within a turn", then: not within a turn is fine "as long as death is extremely likely after being exposed to the cloud". The line killing Tier 0 creatures outright was dropped.
- Aligned and opposed saves greatly change the numbers; which was assumed? (Neither: they had been averaged. The numbers were redone for each.)

**Done:** the series and the final poison rule were approved in the spell thread (the spell log, entry 41). That rule replaces the formula above in part: ascendancy is not added again.

## 26. The other sessions, and a review of all of them (08:21 to 08:22)

**Asked:** "Let's que up the other session threads." Then: "After you are done with that, please review all of the other session threads to see if there is anything else that we haven't completed."

**Done:** threads "Finish the 16 draft spell series", "Finish the light level effects" and "Find unfinished work in old sessions" started. Each keeps its own log.

## 27. Poison from weapon attacks (16:32 to 16:33)

**Said:** "Weapon attacks, including natural attacks, inflict an equal amount of poison as bleed". "Obviously this is only for attacks with poison."

**Decided by Claude, for the author to change:** creatures that can't bleed are poisoned by the same amount.

## 28. Protection from Poison (16:37 to 16:44)

**Said:**
- It gets Arcana too, and a domain.
- **Rejected:** immunity to poison at Tier 3. It may reduce the potency of existing poisons.
- "The YAML doesn't say bloodrager right? Bloodragers can learn any non advanced spell a sorcerer can." No spell names a class. Drafts stop listing classes.
- Tier 3 is +6.

**Settled in entry 73:** whether Bloodragers stay limited to Tiers 0 and 1. Healing and Protection both offer it (entry 39).

## 29. Spark Shower (16:44 to 16:52)

**Said:**
- Tier 0 is Close, not Touch, and does not blind; "Maybe a lesser blindness". Tiers 2 and 3 were underwhelming.
- Tier 3 blinds on the first attack and dazzles on later ones. Its description was lackluster.
- **Rejected:** a longer rewrite ("I didn't mean longer. The length was fine"). The great star the caster aims was not in the author's text and was dropped.
- Wrote Tiers 1 to 3. Tier 2's duration is for the blinded condition. "Perfect" to how the durations were read.

## 30. Resonance's subschools; Amplification (17:44 to 18:12)

**Said:**
- Resonance should have no light subschool, and asked for the list of subschools and their spells.
- "Radiant is light damage, not fire."
- Illusion should be split in two, since it holds twice the spells of the others. The justification is finesse and severity: Rending Chord uses loud, inelegant sound, illusion fine control and softer sounds.
- "Amplification is perfect." Arcane Tricksters get none of it: "They aren't attack mages, but tricksters". **Rejected:** letting them keep Light and Dazzle.
- Sacred Pyre: "Holy light rains down on the area." At 18:24, Sacred Flame's group description as suggested.

**Asked of the author:** whether Bards can pick Amplification for School Specialization; answered in entry 34.

## 31. Speak with Plants (18:12 to 18:29)

**Said:**
- Asked for each variant in full. It is a Nature domain spell for clerics, and "a druid and ranger spell".
- "What is the point of moving leaves and branches slightly?"
- "Each tier needs to be useful enough to spend mana on", and each step must gain enough power to justify the extra mana and advanced level. The D&D version is too vague: "essentially super powerful or completely useless depending upon the DM".
- On the draft: an hour of memory sounds like tracking someone. One plant probably knows nothing; a 30' radius is likelier to include one that was stepped on, but still tells less than footprints. 24 hours can justify Tier 1. A week is a good start for Tier 2 but not enough. Tier 3 needs a precise radius; 1 mile might be right.
- **Rejected:** a version that names the creatures that passed. Druids and rangers have Survival and are good at it, so the spell must not replace what they can already do. It should be flavored as talking with plants, which is why what they perceive is limited; anything they know needs a justification.
- **Rejected:** remaking it into a tracking spell. The tracking remark was an observation, not a request: "I think the higher versions should allow more flexibility then tracking."

**Shown:** a third version at 18:29, answered in entry 33. Plants answer from what they have felt, and from Tier 2 they grant favors.

## 32. Notes for every conversation (18:30)

**Asked:** "The CLAUDE file indicates that each session should make it's own file and keep notes about what is being said. We need to do this for every conversation including project conversations and any threads you spawn that I respond in."

**Done:** this file. The rule is in the project's instructions, so new threads follow it from the start. Each existing thread was asked to bring its own log up to date.

## 33. Speak with Plants approved (18:35)

**Said:**
- Tiers 2 and 3 may attempt to restrain. Entangle can restrain only because its text says the plants grow: a tree's branches aren't flexible, and grass would hardly be effective. **Rejected:** any line saying the plants cannot restrain.
- "The current text is fine", except that it should say these spells enable the plants to answer or help and do not compel them, "Worded better then I did though".

**Decided by Claude, not objected to so far:** the wording of the plants' free will ("a voice, not a master"), and keeping the name Plant Witness for Tier 2, since Plant Allies suggests a loyalty the spell doesn't give.

**Settled in entries 54 to 57:** Summon Mount, Timely Inspiration, Trailsense and Web, the last groups.

## 34. Bards and Amplification; CLAUDE.md covers projects (18:37)

**Said:**
- "Why wouldn't bards be able to pick amplification?" The question made sense for Arcane Tricksters, who are restricted to specific schools and were losing spells. Bards are restricted by skill, not by school.
- "Please make sure the CLAUDE file is updated so that projects take notes as well as sessions."

**Done:**
- Claude explained that the question was only about the School Specialization feat, which has Bards choose enchantment or illusion. The answer was taken as yes: Amplification joins the feat's choices.
- CLAUDE.md's *Thread log* section now covers a project's main chat and its threads.

## 35. Bards' School Specialization; Speak with Plants' names (18:38 to 18:40)

**Asked:** "Why is their school specialation feat only allow enchantent or illusion? They couldn't take damepening?"

**Said:** after asking for Speak with Plants' names again (Plant Memory, Speak with Plants, Plant Witness, Forest Whispers): "oh, i misread and thought you changed them. That is good." This settles the name Plant Witness, left to the author in entry 33.

**Answered:** Dampening was missing only from the level 2 feat; entry 37 settles it.

## 36. Approved work goes to `claude/temp-main` (18:41)

**Said,** in the thread "Keep notes on project conversations": "When things are approved, you can merge them into temp-main. Once temp-main is good i will start merging it into main." This covers every thread of the project.

## 37. Magic classes grant feats by skill (18:43)

**Said:** "Magic classes should grant feats for their skill, rather then specifying which feats they can take. This feat bards get should just be a perform feat for a specific perform skill of their choice." This answers entry 35.

**Done:** thread "Grant magic class feats by skill" started. The Cleric's level 2 feat follows the same rule with Invocation (entry 39, question 9).

## 38. Grudge (18:48 to 19:07)

**Asked:** why can't Bloodragers learn Grudge, which isn't advanced and which Sorcerers can learn? (They can, at Tiers 0 and 1. It was not in the catalog yet.)

**Said:**
- **Rejected:** the draft. "Casting a spell to give a creature a -1 penalty on attacks for one round is lack luster."
- Instead: a penalty on attacks against creatures other than you and a bonus on attacks against you, and a save every time the creature tries to attack someone else, losing the attack on a failure. That sets it apart from compulsion spells. An offensive spell that does not include you counts as such an attack.
- "Bonuses to attacks cannot exceed tier (rounded up). We only double tier for focused bonuses like athletics (climb) checks." So the scale is 1, 1, 2, 3.
- "update the draft file with these new changes please."

**Done:** the final version, with Blood Feud at 30' and enemies only, was settled in the thread "Finish the 16 draft spell series" and is in the catalog.

**Decided by Claude, not objected to here:** a caster who fails the save keeps the mana, and Vengeance clerics get the spell.

## 39. Eighteen pending questions (19:33 to 19:51)

**Asked:** "Can you give me a list of pending questions with context from each of your threads?" The author had been asked to approve the Light and Darkness wording without being given its text. On question 14: "Context please. Always give me context."

**Answered:**
1. Light spells get the light descriptor and Darkness spells the darkness descriptor. The text becomes "It dispels any Tier 0 magic it touches with the darkness descriptor", and the like. With that, approved.
2. Pitch Darkness and Brilliant Light deal no fixed damage. They use Starfall's amount.
3. Thorough Search works in magical darkness: "you can search by touch, so darkness wouldn't neccesarily hinder it".
4. Foresight is approved.
5. Despair: asked how stunned and despondent differ (despondent: cannot move or take reactions, but still acts). "That sounds pretty cool." Approved, with emotional damage added to Overwhelming Grief on a failed save.
6. Resist Energy is approved.
7. Yes: Shield and Smite are dropped from the drafts, since Healing Word, Spiritual Shield and Divine Favor cover them.
8. Yes: Bards get Fear.
9. "That is not exactly right." Ritual Casting needs a spell book and the cleric's version does not, so it is useless to Clerics, but it is still offered for the Invocation skill, because others might learn it.
10. Yes: a spell's page shows the size of its area.
11. Yes: Healing clerics get Protection from Poison too.
12. Cleanse is concentration at every Tier. Tier 2 affects allies within 10'. Tier 3 covers each known sickness, poison and disease affliction. The new text was approved.
13. Yes: Portent is dropped, since it overlaps Foresight.
14. Spell text that read differently in Spot Check and the Compendium: "Keep this open, and ask me again tomorrow."
15. "Back a turn only changes whose turn it is, gives them their main actions back and nothing else."
16. Asked what a refused heal is. It is healing beyond the magic toxicity limit, already settled on December 28: the mana or potion is spent.
17. Yes: the Simple Combat test uses Standard Spiritual Shield and Lesser Spiritual Weapon.
18. "Aren't those spells higher then tier 3?" Yes: Suppress Magic and Nullify Magic are Tiers 4 and 5 of Silence, set aside with the other high Tiers.

**Done:** thread "Fix Back a Turn behavior" started.

**Open:** question 14, to be asked again on December 31, the author's time.

## 40. Druids get the attribute spells; Glitterdust and Anticipate Peril (19:51 to 20:55)

**Said:**
- "Vigor, Wit, and the other related spells are druid spells too." Done for Might, Grace, Vigor, Wit, Insight and Presence.
- **Rejected:** Glitterdust. "No, throw out glitter dust."
- "I'm not sure I like anticipate peril. Let's move it to pending for now."

## 41. The screen for choosing spells (19:57 to 20:55)

**Said:**
- At level up and in Spot Check, the screen says "these spells" and does not list each version: "Listing the spells is verbose and confusing."
- The light level description there "is terrible": new lines, and each light level's name in color.
- The ritual note should mention that this saves gold. (It already did; only its first half had been quoted.)

**Done:** thread "Simplify the spell choice screen" started.

## 42. Sift detects magic (20:03 to 20:07)

**Said:** Tiers 1 and 2 give the benefits of Detect Overt Magic; Tier 3 also finds hidden auras and detects signatures, but none of the other aspects of Tier 2 Detect Magic. For items only. The author then wrote the final text: items up to 10 pounds at Tier 1 and 20 pounds at Tier 2. At Tier 3 hidden auras need a caster check.

## 43. Personal auras (21:12 to 21:49)

**Said:**
- Why some spells can't target attended objects must be explained in the documents, not in Fetch. Each character has an aura reaching about 1 foot past the body, which blocks spells not designed to penetrate it. Some spells that penetrate it cannot do so unnoticed. Resisting with your aura is a Charisma save.
- 21:49, to Claude's wording and additions: "Yes to all", and approval of "your other changes regarding light saved attending and such".

**Settled with that approval:**
- It is the same aura that shows a creature's Tier; Tier 0 creatures have one, and a creature can let a spell through.
- An aura does not stop a spell that only finds or senses objects, such as Locate and Sift.
- Grease on a held item, Improved Silence on someone's belongings and Benign Transposition on an unwilling creature use Charisma saves.

**Done:** thread "Explain personal auras in the rules" started; the rule is in the magic chapter.

## 44. Fetch (21:12 to 21:25)

**Said:**
- On the draft: it does not scale well, lacks flexibility, has a very niche use, and changes theme from stealing to recovering something stolen. Call to Hand was vague: must it be cast to mark, then again to retrieve?
- Not "worn armor" but attached items, so weapons can be included, since mundane protections against disarming exist. Attached items cannot be taken at any Tier: "Are you breaking the chain holding it? Unscrewing the sword from the gauntlet?"
- **Rejected:** Long range. "I imagine a rogue could just sit on a hill 100 meters from a city and rob caravans with impunity."
- Tier 3 can take items inside bags or crates; earlier Tiers cannot.
- "The word target implies you can see it", so a spell need not mention line of sight.
- Plunder: 50 pounds is too much, so 25. A failed save gives a brief glimpse into the container and lets you pick one item. One object in total, not one per creature: "One object is still pretty good as it allows you a look inside."

**Done:** Fetch, Snatch, Sleight of Space and Plunder are in the catalog. Calling back your own marked items is kept with the pending spells as an idea.

## 45. Warded Walls and Fetter (21:22 to 21:49)

**Asked:** the warding subschool is nearly empty. Find the earlier NPC spell that wards against teleportation, since NPCs need a defense against Fetch. (It was Warded Walls, approved on November 30 on another branch.) Add it and Fetter to pending and show both for review.

**Said:**
- Lower Tier spells should **not** block higher Tier spells. ("should block" was a slip, corrected at 21:36.)
- Warded Walls: Tier 1 stops spirits and teleportation spells of Tier 1 or lower. What protects chimneys? (Tier 2 now covers small openings, Tier 3 any.) Coverage grows with the Tier. The magic goes dormant when not recharged, and the text says how long before it unravels. The spell relies on Recharge.
- **Rejected:** the old cost. "1600 mana is not feasible. Holy moly."
- Tether: the object counts as attended and cannot be teleported by a spell of Tier 0.
- Fetter had started to merge with Warded Walls. **Rejected:** Anchored Ground. "Let's keep this spell focused on protecting cargo and restraining prisoners."
- Fetter's Tier 1 lasts a day. Tier 3 affects one creature or object per rank. "Otherwise looks good."
- A Tethered object makes the save itself, with the caster's bonus and the minimum dice: "We could call it a light save or something similar to a light attack."
- 21:49: "Yes to all" for Warded Walls, with masonry and glasswork as crafts, and approval of Fetter.

**Settled with those approvals:**
- Fetter: Tether, Fetter, Shackle, Unbreakable Bond.
- Warded Walls: Spirit Ward, Warded Walls, Warded Hall, Sanctum. A full charge costs 1 mana per 100 square feet, at every Tier.
- A light save is 6 dice.

**Open:** Warded Walls' Tiers 4 and 5 stay pending; their coverage and cost need new numbers.

## 46. Recall (21:49 to 21:55)

**Said:**
- "I'm not a big fan of this marked terminology? Do I have to cast it twice?" (No: one casting marks the place, and returning is part of it.) After a version without "mark": "Ok, we can keep the marked. The original descriptions were fine."
- Returning costs more than a move action: a move action that stuns everyone teleported. Use the term "willing".
- **Rejected:** a permanent Tier 3. "T3 spells typically aren't permanent. There are exceptions like the dimensional space spell but this shouldn't be an exception."

**Settled in entry 47:** approval, with rank weeks suggested for Tier 3; whether Step Back distracts instead of stunning (suggested: yes); whether Travel clerics get it (suggested: yes).

## 47. Recall approved (22:00)

**Said:** shorter reach than the draft, wider areas. Step Back: Close, rank turns, you only. Recall: Medium, rank minutes, you only. Waypoint: Long, rank hours, you and willing creatures within 10'. Word of Recall: rank miles, rank days, you and willing creatures within 20'. "It should stun you", at every Tier. Travel clerics get it.

**Rejected:** return from anywhere on the plane, and Step Back only distracting.

## 48. Recharge is an oil; Oil Spill's one save (22:03)

**Said:**
- "Recharging a wall needs oil not a potion. How does a wall drink a potion?"
- Oil Spill needs one Dexterity save and no Charisma save. You shield an item from a wave of grease. It would be Charisma if the grease were created on the item, "but the grease is created from points outside of the aura". This corrects entry 43 for Oil Spill; Tier 1 Grease on a held item keeps its Charisma save.

**Decided by Claude, for the author to change:** Recharge also stays a potion, because it restores a creature's mana and the campaign has some.

## 49. Creation; Craft spells for Wizards and Sorcerers (22:07 to 22:15)

**Said:**
- "Creation sounds like craft not arcana." Wizards get Craft and Arcana spells, and it should be stated.
- **Rejected:** a Tier for furniture, "which isn't very useful". Several items up to a combined weight instead, which still allows furniture and also plates, knives and cooking pots.
- **Rejected:** "They are plain and crude unless you are trained in the craft that makes them", since the spell already needs Craft.
- Conjure Structure: wrote its text, first with objects inside up to the remaining weight, then dropped that: "That's a lot of weight." Furnishing takes another casting of a lower Tier.
- "Yes Sorcerers are cheaters." They cast without Craft, because they "just will stuff without actually understanding". "Sorcerers can learn whatever wizards can."
- "Yes wizards get craft ritual casting."

**Done:** Conjure Trinkets, Conjure Tools, Conjure Equipment and Conjure Structure are in the catalog.

**Decided by Claude, not objected to:** metal starts at Tier 2, no precious metals or gems, Artifice clerics get it, and Wizards and Sorcerers can learn Warded Walls.

## 50. Unseen Servant dropped (22:18)

**Rejected:** the whole group. "It's the wrong school and spirits aren't willingly going to be your maid." Calling creates creatures; the spell describes manifesting force, which is a different school.

## 51. Wall of Force (22:20 to 22:30)

**Said:**
- **Rejected:** "Nothing physical passes through it." "That's not how force works." It has a Strength score: it is a pushing effect. You can push through, and doing so doesn't break the spell.
- Advanced. Protection domain. Tier 0 has concentration and lasts rank turns, since 1 turn is lackluster, and is 10', since 5' limits it too much. No concentration from Tier 1 is a good upgrade.
- "You'll need to run numbers" on the Strength scores. They were changed from 8, 12, 16 and 24 to 12, 16, 20 and 24.
- First asked to remove the penalty to ranged attacks, not knowing what it was, then: "I think a penalty to ranged attacks is right." It is double the Tier. Pushing through costs a Main Action.
- Group description: "Conjures a wall of force blocking passage". "Approved."

**Settled in entry 61:** after the approval Claude corrected its odds: a very strong foe that spends its whole turn gets through 67% to 74% of the time, not 49% to 62%. The author kept the Strengths.

## 52. Shape Stone; difficult terrain (22:40 to 22:49)

**Said:**
- The sizes should be consistent, which also shortens the text.
- **Rejected:** the first Tier 3, as underwhelming and a "really missed opportunity for a quicksand like effects".
- Mud imposes a penalty to dodge, because moving through it is so slow. It is a focused circumstance penalty, "as it is very specific".
- Soften Earth should not last hours, and 10' is a bit small. It is a 20' cube, and any stone in it turns to clay.
- Quicksand has a Dexterity save to jump out. No one is lifted out when it ends: "This isnt a dimensional space like create pit."
- "Difficult terrain is double movement." The rules had never said.
- "This spell is awesome. You forgot clerics, I'm sure there is an appropriate domain. Approved." (Earth.)

**Done:** Muddy Ground, Soften Earth, Stone Shape and Quicksand are in the catalog.

## 53. Blink and ethereal (22:53 to 23:04)

**Said:**
- **Rejected:** "this once in the duration nonsense". Phase lasts a single round, and each move action in it can pass through the 6" wall.
- It feels like a bard spell, "maybe only a specific instrument though". (Woodwind.)
- **Rejected:** the draft's wording, as terrible. Flicker turns you ethereal as a reaction, for about a second.
- Wrote the final texts of Flicker, Blink and Mass Blink. **Rejected:** Ethereal Jaunt.
- "Do explain ethereal in spell descriptions", read as "Don't", since the author kept Flicker short and wrote one rules entry.
- Wrote the entry **Ethereal**: an adjacent dimension where physics are slightly different. You see the material plane faintly, pass through solid non-magical matter, and are a spirit subject to their limitations. Non-magical attacks do nothing, magical weapons do half damage, force takes full effect. Returning inside something solid puts you in the nearest open space.

**Decided by Claude, not objected to:** Travel clerics get it, and Flicker comes on no scroll.

**Settled later:** the gaps in the entry, in entry 58. With this the 16 drafts are done.

## 54. Summon Mount (23:05 to 23:16)

**Said:**
- **Rejected:** a mount that serves "willingly and well". "You know these mounts are inhabited by spirits and thus may not serve willingly."
- Wrote all four Tiers: Summon Pack Animal, Summon Mount, Summon Warhorse, Summon Exotic Mount. The spirit controls the beast. A Handle Animal check wins it over; at Tier 0 a failure may make later attempts fail, at the DM's discretion. From Tier 1, one check per rank, and a failure means waiting for another spirit.
- 23:59: the spirit is a wild animal spirit, not a nature spirit, since that table holds fire and tree spirits.

**Decided by Claude, not objected to:** Travel and Nature clerics get it, and there is no limit on the number of mounts.

## 55. Timely Inspiration (23:21 to 23:26)

**Said:**
- **Rejected:** "add your successes". "This what aid a check means."
- Every Tier gives a bonus of the Tier on the check, and can be used after the roll. Tier 1 also aids the check. Tier 2 helps every ally affected by the same effect, and is a penalty to that effect's caster. Tier 3 is the same, and the bonus persists for rank turns.
- **Rejected:** an area at Tier 2. It targets an enemy attack or other hostile effect, and helps any ally saving against or reacting to it.
- The creature that caused the effect takes -2. Claude had left this out, thinking it would add up to -4: "How would the enemy take -4. Penalties don't stack."
- **Rejected:** War clerics. "Don't give this to clerics. This is just bards."

**Done:** Encouraging Word, Timely Inspiration, Rallying Cry and Heroic Inspiration are in the catalog, with Perform (Sing) added and no scrolls.

## 56. Trailsense and Trackless Step (23:48 to 23:54)

**Said:**
- **Rejected:** a Tier 3 that "includes creatures of your own Tier". It implies the earlier Tiers can't see higher ones, which they don't say. Every Tier sees them.
- What benefit is there in the spell lasting longer? (The area moves with you, so it lasts as long as you follow the trail.)
- Final text: a trail shows the outline of vehicles, not "any large object". Tier 2 gives only vague emotions. Tier 3 watches what each creature did, as a rough outline and without sound. **Rejected:** seeing creatures clearly.
- Druids need an ability that hides them from such effects, like D&D's leave no trail. **Trackless Step** (Druid, level 2), in the author's words: you leave no trail on natural ground and can't be directly tracked by spells or mundane methods. Spells can track you indirectly, such as by speaking with plants or spirits. You can suppress it as a free action. **Rejected:** Claude's draft, a penalty to trackers that stopped only magic of your Tier or lower.

**Decided by Claude, not objected to:** Nature clerics get Trailsense.

## 57. Web (23:59 to 00:12)

**Said:**
- Wrote Sticky Bolt (its webs come off with a full round action) and Lesser Web.
- Great Web has poison: tiny spiders nip anyone starting a turn in the webs.
- Conjuration is the right school.
- Hampered and difficult terrain stack, for quarter movement.
- "Nothing fits cleric domains? What are the domains again?" After the list: "Cunning is perfect, and trickery as well actually. Web is approved."

**Decided by Claude, not objected to:** the poison is the Giant Spiders' spider venom. Either the target or someone beside it can pull off a Sticky Bolt.

**Done:** every spell group has been reviewed.

## 58. Suffocation; the gaps in ethereal (23:59 to 00:12)

**Said:** "Yes" to the suffocation rule and to the five suggestions on ethereal. Then: ethereal creatures are unaffected by Web and Grease, "but mind effecting still affects it. That would be interesting having that tag actually be beneficial."

**Settled with that approval:**
- **Suffocation:** a creature that can't breathe makes an Endurance check each round, at -1 for each round already without air. Each failure adds a stage of fatigue, up to unconscious. An unconscious creature without air takes major damage equal to a quarter of its maximum hit points each round. It covers drowning and Quicksand.
- **Ethereal:** damaging spells do half. You can do nothing to the material world except with force. Two ethereal creatures affect each other normally. As a spirit, you are limited by wards only. A ward's Tier decides whether it stops you, and an uncharged wall is ordinary stone.
- Other spells do nothing to an ethereal creature unless they are force or tagged mind-affecting.

**Then:** Claude checked the whole catalog against the project's goal (entries 59 to 61).

## 59. Outside this task: merging into `main`, and the Test Scene (December 31, 00:19 to 00:35)

**Asked by Claude:** whether to remove the "Test Scene" from the campaign notes before the author merges `claude/temp-main` into `main`, which Claude reported as ready.

**Said:** "You are not merging anything into main. Do not worry about merging into main. Just worry about when we have completed our task and can close out our current branch. Stop asking about the Test Scene. It concerns topics outside the scope of this task."

**Done:** the check of the whole catalog found that all 97 groups have Tiers 0 to 3, a description and an icon. It left six descriptions (entry 60) and nine rules questions (entry 61).

## 60. Six group descriptions (00:19 to 00:35)

**Said:** Silence is "Smother sound, and make casting more difficult"; "otherwise your descriptions are good". **Rejected:** Claude's Silence, "Smother sound, and the spells that need it."

**Settled with that approval:**
- **Blind:** Take away a creature's sight.
- **Muffle:** Keep your noise from reaching other ears.
- **Dimensional Space:** Open a space outside the world to keep your belongings in.
- **Latchwork:** Open and close things without touching them.
- **Expeditious Excavation:** Dig and move earth in moments.

## 61. Nine questions from the catalog check (00:19 to 00:58)

**Said, by question:**
1. Should Trivial Fear and Faint Jingle last 1 turn? **Rejected:** their penalties are very minor and prevent no action, so one round would make them "next to worthless". Asked instead which spells should go up to rank turns. (Only Stiffen: entry 63.)
2. Penalties to a skill or save are -1 at Tiers 0 and 1. "Only specific uses can be double." The light descriptor is narrow enough for double the Tier, so Guarded Sight gives +4 and Mass Guarded Sight +6. Lesser Jingle must still be a step up from Tier 0 (entry 64).
3. Standard Charm charms and does not compel. The course of action has to be reasonable, so the target is convinced: the spell muddies the mind, but it still acts freely.
4. Healing Word loses its scroll.
5. Basic Scry shows a place as Bright. For sight, nothing separates Bright from Magically Illuminated, so there is no reason to grant the latter.
6. Divine Favor: **Rejected:** listing Invocation. "If a domain mentions it then it shouldn't be invocation. Otherwise what is the point of granting it through a domain?" Wizards can learn only spells that mention Arcana or Craft, and the rules are to say so.
7. Message and Surface Thoughts are mind-affecting.
8. Seeing through a Disguise is a save.
9. A creature whose soul is destroyed can't rise as undead or be brought back to life, "and is super evil". This was mostly added "so that players have a reason not to use this spell".

**Also said:**
- "Yup no healing ethreal allies."
- Wall of Force's Strengths: "I don't know if I am happy with the values. I am very curious. Let's approve them and if I need to revisit later i will." Not in this thread.
- Wizards and Sorcerers keep Confusion, which had named no skill.

**Done:** Arcana is written into the spells that named neither a skill nor a domain, so that no one loses one by accident. By the same rule on domains, Spiritual Weapon lost Invocation, so only War clerics have it.

## 62. Scry and the light rule (00:53 to 00:58)

**Said:** "Make sure Scry does not make magically dark places illuminated", corrected to "magical darkness, not magically dark".

**Done:** Scry says that Magical Darkness still looks dark. The same fault turned up in Light: even Tier 0 could lighten Magical Darkness.

**Settled:** "Yes to light change." Only an effect of Tier 3 or higher can create, lighten or darken Magical Darkness or Magical Illumination.

## 63. Stiffen and Seize Up (00:49 to 01:15)

**Asked by Claude:** should Stiffen last rank turns? Of the 17 Tier 0 spells that last one turn, it was the only one Claude would raise.

**Said:**
- Asked for the question again with its context, then for Stiffen and Trivial Fear beside their Tier 1s.
- **Rejected:** a stun that could last. "We absolutely don't want them stunned for rounds from T0."
- "If we are adjusting T0 then we need to do T1 too."
- **T0 Stiffen** (rank turns): hampered on a failed save; on a fumble also stunned for 1 turn.
- **T1 Seize Up** (rank turns): paralyzed for one round, and hampered for the remaining duration. A creature with a Wisdom higher than 10 is stunned for one round instead of paralyzed.

**Told to the author, no answer:** with this text, a creature with a Wisdom above 10 that makes its save against Seize Up suffers nothing. It used to be hampered.

## 64. Jingle reworked (00:48 to 01:26)

**Said:**
- **Rejected:** a ladder that adds Intelligence saves at Tier 1 and concentration checks at Tier 2. Intelligence saves are rare, and softening someone up for an illusion is weak beside softening them up for a debilitating spell. Going from rank rounds to rank minutes is also minor for an offensive spell, since combat rarely lasts longer. "I am wondering if this spell is worth it at any rank."
- Offered a setup spell for bards (A) or dropping it (B), chose A, with changes: the penalty is on reactions and all saves. Asked whether a save is a reaction. (It is not, by the rules.) It is a bonus action, which justifies one round at Tier 0. It is weak enough for Tier 0 to have no save. At Tier 1 a successful save still leaves it for 1 turn.
- **Rejected:** Tier 2 on one creature, as not a big enough step up. It affects all enemies in Close range, and Tier 3 all in Long range, with emotional damage each round on a failed save. "Is that too powerful now?"
- Tier 3 is a Main Action, and a full round action allows a save to end it. Asked again about its power.
- "how do 4 enemies lose 11 turns?" "They only have to end it once, not once per turn." (It was the group's total. The tune's own -3 made the save to end it fail two times in three.)
- "Lol. It gives a penalty to saves including it's own. That is funny. Yes they shouldn't be affected by the spell for the save."

**Rejected on the way:** Claude's fix of paying a Main Action each round to deal the damage. The author did not take it up, and the one above replaced it.

**The numbers**, over 5 rounds with a strong Tier 3 caster, as totals for the group, assuming 12 damage per failed save:

| Tier 3 spell | 4 enemies of the same tier | 8 enemies one tier lower |
|---|---|---|
| Grand Jingle, final | 43 damage, 5 turns lost | 202 damage, 25 turns lost, 45% dead |
| Grand Jingle, before the last fix | 89 damage, 11 turns lost | 274 damage, 38 turns lost, 91% dead |
| Improved Fear | 108 damage, 20 turns lost | 216 damage, 40 turns lost |
| Overwhelming Grief | 84 damage, 1 turn lost | 168 damage, 15 turns lost |

**Settled:**
- **T0 Faint Jingle** (bonus action, Close, 1 turn, no save): -1 to reactions and saves.
- **T1 Lesser Jingle** (bonus action, Close, rank turns, Wisdom save): the same, but longer; 1 turn on a successful save.
- **T2 Steady Jingle** (bonus action, rank turns, Wisdom save): every enemy in Close range; -2, and concentration checks too.
- **T3 Grand Jingle** (Main Action, rank turns, Wisdom save): every enemy in Long range; -3. At the start of each of its turns, an affected creature saves or takes emotional damage. A Full Turn allows another save, without the penalty, that ends the tune.

**Decided by Claude, not objected to:** the old penalty to Perception is gone. The -3 still counts on the save against each round's damage.

**Revised by:** entry 65, for the damage and for ending Tiers 1 and 2 early. Entry 69 withdraws the save chances behind these numbers.

## 65. Grand Jingle's damage; shaking off the lower Tiers (01:27 to 01:34)

**Said:**
- "How are you calculating damage. This spell should be less damage then purely offensive spells of the same tier." **Rejected:** 12 per failed save, taken from the storm spells. It is halved to Tier + Competency, 6 for the same caster, which is below every offensive Tier 3 spell.
- "Let's also allow lower tier versions to be shrugged of in the same manner." From Tier 1, a Full Turn allows another save, without the tune's penalty, that ends it. Tier 0 lasts one turn anyway.

This revises the damage and Tiers 1 and 2 in entry 64.

## 66. The damage steps; Terrifying Phantasm and Greater Illusion (01:31 to 01:47)

**Asked:** is spell damage always none, a quarter or a half of the casting modifier, with the bonuses added the same way?

**Answered:** yes. Half, Quarter, Lingering (a quarter, each round) and Bonus (none). Successes count only when the damage comes from the casting roll itself. Harm, Call of Kali Ma, Mockery and Rending Chord worked differently.

**Said:** "Yes to phantasm and illusion suggested changes." Both dealt damage without saying how much:
- **Terrifying Phantasm:** Quarter on a failed save, then Lingering on each later round of concentration.
- **Greater Illusion:** Quarter.

## 67. Spell Tier comes off the roll and the damage; all bonuses count (01:46 to 02:43)

**Said:**
- "+1 drums should affect the damage for all spells." Only Mockery counted them, and its rule should be the same as the others'.
- "Only bards use instruments", though a wizard might find a wand or rod that acts like one. Do the drums and the spell's Tier cancel each other out? (Yes: both are Guidance bonuses, and only the higher counts.)
- "Why don't we remove spell tier instead so the drums always help."
- **Rejected:** taking Tier off the roll but keeping it in the damage. A bonus to damage should be typed, which would make it cancel out with the drums again. Claude's reason for keeping it was also wrong: "Tier 1 and 3 should never deal the same damage as the higher tier will either increase duration, step up attribute, or increase number of targets."
- "Yes" to removing it from both.
- **Rejected:** a rule that lists the bonuses that count. "Why not just say all bonuses? Specifying which bonuses is just confusing."

**Rejected on the way:** Claude's three first options: drums that add to damage only, drums added on top of Tier, or no change.

**Done:** both are on `claude/temp-main`. "All bonuses" also brings in the caster's own Tier bonus, so Grand Jingle stays at 6 and storms at 12 without an item. Petty Mockery lost its 2 damage per ace, as part of the one rule for every spell.

## 68. Afflictions; items of a higher Tier (02:30 to 02:43)

**Said:**
- **Rejected:** leaving poison potency alone until the poisons are tested. Poison from weapons adds damage plus something, so a spell's affliction should at least equal the damage the spell would otherwise do.
- "Make afflictions do double tier plus whatever damage would be. I think that's about par with bite attacks and poisoned blades."
- **Rejected:** only capping an item's bonus at the caster's Tier. "Take it a step further and prevent them from using higher tier items."
- **Rejected:** a ban on casting items only. "Everything higher tier is banned and does not function." Trying to wield it may cause damage, at the DM's discretion.

**Done:** both are on `claude/temp-main`. Potency compares with bites at Tiers 1 and 2 and is ahead at Tier 3; it is behind poisoned blades at Tiers 1 and 2. The rule covers the three poison clouds, Poisonous Vines and Great Web. The ban stops Lysander's +3 Heart Seeker Arrows, and Witch-Doctor Guliyet's Scroll of Spiritual Weapon and Potion of Heal. No one's gear was changed.

**Settled in entry 71:** whether potions are exempt from the ban (suggested: yes, with their extra magic toxicity as before).

## 69. The save numbers corrected; who balance is for (02:47 to 02:52)

**Said:**
- **Rejected:** Claude's table of saves. "4% chance for tier 3 creature to save sounds wrong. I'm very dubious about your math." The average of aligned and opposed saves isn't helpful, and a Tier 3 creature should be assumed to have at least a +1 cloak, potentially a +3.
- "Let's be clear. I don't care about townfolk. I only care about average enemies, boss enemies, and player characters."

**Withdrawn by Claude:** every earlier save table. They averaged aligned and opposed saves, counted townsfolk, gave no one a cloak and used a strong caster. This includes the 77% behind Grand Jingle (entry 64): with a +1 cloak, a Full Turn ends the tune 97% of the time on an aligned save and 89% on an opposed one.

**The numbers since,** by the rule now in place, as aligned / opposed:

| Saving | Against | Chance |
|---|---|---|
| Average Tier 2 enemy | Stumpy; Cottonballs with +1 Drums; Lysander | 44 / 15%; 28 / 6%; 56 / 26% |
| Boss, Tier 2 | the same three | 52 / 15%; 33 / 6%; 62 / 26% |
| Average Tier 3 enemy, +1 cloak | the same three | 93 / 80%; 89 / 71%; 96 / 84% |
| Boss, Tier 3, +1 cloak | the same three | 83 / 73%; 76 / 64%; 87 / 78% |
| The four player characters | average Tier 2 caster | 13 to 25% / 4 to 13% |
| The four player characters | boss Tier 2 caster | 8 to 16% / 2 to 8% |
| The four player characters | Tier 3 caster, average or boss | 0 to 2% / 0 to 1% |

Claude picked the bosses itself, since none are tagged, and made up the Tier 2 boss that casts.

**Open:**
- Whether casting items and cloaks each help only their owner's roll. Today an item also makes the other side's roll harder. (Suggested: yes, for both. Claude first suggested it for casting items only, then withdrew that because it would make cloaks worth twice as much. After entry 70 Claude put it off until the bonded item is designed; the author has not answered.)

**Settled in entry 71:** that the party almost never saves against Tier 3 casters, and that weapon damage in the app counts all bonuses.

## 70. An idea for later: bonded items (02:52)

**Said, as a thought and not a decision:** only bards have casting items now. "We will see if they become common. I think wizards and sorcerers might get a bonded item granting it. Maybe clerics too. They will have to give something up for it."

Nothing is being built. It also decides when to take up how items affect saves (entry 69).

## 71. Potions, weapon damage and Tier 3 casters (02:54 to 03:01)

**Said:**
- Potions are exempt from the ban on higher-tier items (entry 68). "The magic toxicity should be severe."
- Weapon damage in the app counts all bonuses, as the rulebook says.
- The party almost never saves against Tier 3 casters, and that is right: "T3 should be crazy dangerous and hard."

**Done:** each weapon hit deals 1, 2 or 3 more by the attacker's Tier. Bleeding and weapon poison start from the damage dealt, so they rise with it. Scrolls and all other items stay banned.

## 72. Magic toxicity reworked (03:01 to 04:02)

**Before:** a potion cost its own toxicity (2 / 4 / 6 / 8 by Tier) plus its spell's, and its own part doubled for a drinker below its Tier. The limit was Charisma × Tier, with Tier 0 as a half, and twice the limit was death.

**Said:**
- "That's too much toxicity. We need to revisit these rules. Yes too high should kill but too high should be at least 2 steps."
- **Rejected:** a potion costing only the higher of its own or its spell's toxicity. "Nope. Absolutely not. Spells are always better and potions always add their toxicity to spell toxicity."
- **Rejected:** no doubling for a drinker one Tier below. "Nope."
- **Rejected:** a rule that such a potion can't kill unless you were already over the limit. "That's not a rule but a goal." The numbers have to reach it.
- Of two ways to reach it, chose halving the potion's own toxicity to 1 / 2 / 3 / 4 over moving death to three times the limit. It was built, then undone below.
- Asked for Tier 0 creatures in the numbers, curious how townsfolk fare. This is an exception to entry 69. On a limit of 4½ and death at 9: "That's way too low."
- **Rejected:** giving Tier 0 the same limit as Tier 1. "Naw." Toxicity is Charisma and increases at each Tier: "(1+tier) * Charisma".
- "Put old amounts back in", since the higher limit made the halved ones tame. Asked for numbers for townsfolk and player characters at each Tier up to 3, and for potions that don't heal.
- **Rejected:** a death limit that ignores the Charisma damage toxicity causes. "Absolutely not."
- A Tier 1 character surviving one Tier 3 healing potion is fine: "Yes. This looks good."

**Settled:**
- **Limit:** (1 + Tier) × Charisma. At Tier 0 that is Charisma itself, so here Tier 0 counts as 0 and not as a half.
- **Death:** at twice the limit. Toxicity's Charisma damage lowers both.
- **A potion:** its own 2 / 4 / 6 / 8 plus its spell's. Its own part doubles for a drinker below its Tier.

**The numbers,** starting from zero. "2nd / 3rd" means the 2nd potion in a row goes over the limit and the 3rd kills; "1st" alone means one kills:

| Potion of Heal, drinker | Tier 0 | Tier 1 | Tier 2 | Tier 3 |
|---|---|---|---|---|
| Townsfolk (Charisma 10) | 3rd / 4th | 1st / 2nd | 1st | 1st |
| Olga as Tier 0 | 2nd / 3rd | 1st / 2nd | 1st | 1st |
| Olga as Tier 1 | 5th / 6th | 2nd / 3rd | 1st / 2nd | 1st / 2nd |
| Olga, Tier 2 | 8th / 9th | 4th / 5th | 2nd / 3rd | 1st / 2nd |
| Olga as Tier 3 | 11th / 13th | 5th / 6th | 3rd / 4th | 2nd / 3rd |

Olga has the party's lowest Charisma. Potions that don't heal, such as Ward, are milder. Recharge and Restoration are harsher: one Tier 3 potion kills Olga as Tier 1. A single Heal spell of any Tier no longer kills a townsperson or a party member.

**Rejected on the way:** Claude's offers to stop a potion one point short of death, and to have death come only above twice the limit. The first was answered with "Yes too high should kill"; Claude dropped the second.

**Done:** all of it is on `claude/temp-main`. With this the author has answered every question that held up closing the branch.

## 73. Bloodragers; is everything finished? (04:12 to 06:43)

**Told to the author:** the spells are finished, and the branch `claude/project-thread-13xxim` can be closed. Saved for later: the author's testing of the poisons, the bonded item, and a few older questions.

**Said:**
- "Bloodragers follow the rules for arcane Trickster for spell progression. I think 3 is as high as they will go but that is beyond what we will code anytime soon."
- **Rejected:** Claude's reading, which gave Bloodragers the Trickster's points as well. "Bloodragers and arcane Tricksters get the next tier of spells at the same rate. They follow different rules for number of spells as one is spontaneous and the other prepared."
- **Rejected:** working out level 6. "Our characters are level 4 and we don't have any bloodragers yet. What happens at 6 isn't of concern in this thread, and we don't need to hammer out the specifics for bloodragers."
- "All of your threads are finished and our work is pushed to temp main? You have no additional questions?"

**Settled:** Bloodragers open a new Tier at the same levels as Arcane Tricksters and keep their own number of spells. Nothing more is built for them now.

**Done:** the points were taken out again. The open questions below were checked against the catalog on `claude/temp-main` (b13656d) and sent to the chat for the author.

## Open across entries

Checked on December 31, 06:50, against `claude/temp-main` (b13656d). Where finished work goes was settled in entry 36.

**Needs the author's answer:**
- Entry 39, question 14: which spell's text read differently in Spot Check and the Compendium. The author asked to be asked again on December 31. A comparison on December 29 found all 291 spell texts the same in both. The tablet keeps the text it fetched while its screen is open, so it can show an older one after a change. It needs an example.
- Entry 10: whether to automate the saves of a creature that enters a spell's area. (Suggested: yes, as separate work.) Today the app asks only at the cast.
- Entry 8: whether bleeding from spells follows the weapon rule. (Suggested: yes.) Today it does: the potency is the damage dealt. Entry 68's rule for afflictions came later and did not mention bleeding.
- Entries 23 and 24: the texts of Poison Bite and Ghoul Fever. Both still ask for a save before the poison or disease lands, against the ruling in entry 23. (Suggested: "The bite inflicts the creature's poison." and "The bite inflicts ghoul fever.") No creature in the campaign has either.
- Entry 22: the elemental text. It still says "Creating fire, acid, cold, electricity and vapor", though the acid spells moved to conjuration. (Suggested: "Creating fire, cold and electricity, and drawing mist from the air. It can move air and water, but not make them.")
- Entry 5: Fear's group description, now "Frighten creatures." (Suggested: "Fill creatures with fear.")
- Entry 5: how far a Cloaker's darkvision reaches. The rules give 5 feet per rank, and a Cloaker has no rank for it. (Suggested: 60 feet.)

**Put off:**
- Entry 45: Warded Walls' Tiers 4 and 5, with every other spell above Tier 3.
- Entry 8: defining more afflictions.
- Entries 69 and 70: the bonded item, and whether casting items and cloaks help only their owner's roll.
- The author's testing of the poisons (told in entry 73 as saved for later).

**Never answered, but the app already does what was suggested:**
- Entry 1: one icon per group. Detect Magic and Languages now have different pictures.
- Entry 63: Seize Up does nothing to a creature with a Wisdom above 10 that saves, as the author's text reads.
