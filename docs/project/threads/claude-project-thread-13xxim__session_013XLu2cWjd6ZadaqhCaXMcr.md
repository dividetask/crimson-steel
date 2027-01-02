# Thread log

- **Branch:** `claude/project-thread-13xxim` (started from `claude/temp-main` at v0.199)
- **Session:** `session_013XLu2cWjd6ZadaqhCaXMcr`

## 1. Take over the four spell sessions (2026-12-30)

**Asked:** finish the spells for the next version of the app: Tiers 0–3, a group description and icons for every spell, and effects that follow the rules. Start with the four earlier sessions (`…2ZTZ47MoKHYD6apW1L`, `…2Z27c28DVKoL3a3Gqv`, `…2ZzyRJWupJUEoWEh7i`, `…2YRjsm6D4EDLb2qnxx`).

**Done:** took stock of the catalog. 26 of 86 groups missed a Tier and Repair's Tiers 1–3 read "TBD"; every group had a description and an icon. The drafts for the missing Tiers, kept only in the old chat, were gathered in the project file `spells/missing_tier_drafts.md` and corrected to the later rules. The author archived the old sessions.

**Open:** approval of those drafts and of the 16 new series (`spells_not_approved.yaml`, Part 5); one icon per group or per version; which branch the work goes to.

## 2. Areas for the Spells with 2 or 4 targets (2026-12-30)

**Asked:** the attribute Spells, Resistance and Magic Vestments: Tier 2 on you and every ally in an area around you, Tier 3 a larger area. Standard Command, Wrath of Kali Ma and Grand Rending Chord: an area, as Fear. Benign and Forced Transposition stay at two targets.

**Done:**
- Buffs: 10-foot radius at Tier 2, 20-foot at Tier 3. Standard Command: 10-foot square. Wrath of Kali Ma and Grand Rending Chord: 20-foot radius. The set-aside copies in `spells_pending_tiers.yaml` follow.
- A blessing around its caster now reaches the allies in the area (encounter_design.md → *A blessing around its caster*). Before, it was laid on the caster alone, so Divine Favor's Tiers 2–3 are mended too.
- Grand Rending Chord asks a Dexterity save for half in place of an attack roll, and its channel places the area again.
- The channels of Lesser and Steady Rending Chord did nothing; they attack again, as their text says.

**Open:** the pending Tiers 4–5 of Call of Kali Ma still name rank/2 targets.

## 3. Repair to pending; Darkvision (2026-12-30)

**Asked:** Repair is not ready: move it to pending. Darkvision: Tier 0 low-light vision on yourself for rank minutes; Tier 1 low-light vision on a touched creature, under a new name; Greater Darkvision shared by several creatures and not seeing through magical darkness. Always show a group's existing versions beside new ones.

**Done:** Repair left the catalog; its entry is in `spells_pending_tiers.yaml`. The Darkvision draft is updated, not yet in the catalog.

**Open:** the feat Tinker's Touch casts Repair, so it does nothing for now.

## 4. Darkvision keeps its text (2026-12-30)

**Said:** Tier 0 is Fleeting Low Light Vision, Tier 1 Low Light Vision. Darkvision's description was defined on purpose and must not be rewritten.

**Done:** the draft keeps Tier 2 and the group description as they are in the catalog, with the author's names; Tier 3 reads "You and every ally in the area can see as in Darkvision."

**Open:** approval of Tier 3's text and area.

## 5. Darkvision's final text (2026-12-30)

**Said:** group description "Grants low light vision or darkvision"; Tier 2 "Target creature gains darkvision"; Tier 3 Greater Darkvision "Creatures gain darkvision". The former Tier 2 text becomes the glossary's definition of darkvision, with only its opening trimmed (agreed).

**Done:** the four Tiers are in the catalog. **Darkvision** is in abilities_glossary.md and shown above every Spell that names it (`Spell Screen Terms`). Greater Darkvision's 10-foot Area says `allies: true`: it is laid on the caster and the allies in it, and leaves no Zone. A race trait's own key (`low_light_vision`, `darkvision`, `surface_thoughts`) no longer resolves to the Spell of the same name, so an Elf does not cast Low Light Vision and a Doppelganger's trait is not the Spell Surface Thoughts.

**Open:** low-light vision has no glossary entry; the racial `darkvision` (modifier_abilities.yaml) still says "as if it were dim light, up to 60 feet", which differs from the glossary.

## 6. Daze's names (2026-12-30)

**Said:** the Tiers should name the effect, not an adjective: Distract, Stun, Mass Stun. Tier 3 must be a bigger step than a larger area.

**Done:** nothing in the catalog yet.

**Open:** "Distract" is already the Tier 0 Spell of the Distract group, so Tier 0 needs another name ("Daze" suggested); Tier 3's effect.

## 7. Daze approved; racial abilities stop redefining terms (2026-12-30)

**Said:** Tier 0 is Daze; the rest of the series is good (Stun, Mass Stun, Mass Paralyze). A group description must not name a condition some Tiers don't inflict. Dwarves don't gain darkvision. Remove redefinitions from racial feats and abilities.

**Done:**
- Daze's four Tiers are in the catalog. Mass Paralyze's Area says `foes: true`: an ally of the caster that it catches is left out. Its group description reads "Briefly leave creatures unable to act normally." until the author says otherwise.
- No Dwarf had darkvision, only low-light vision; the example in creatures_tests.md said otherwise and is corrected. The Cloaker is the only race with darkvision.
- `darkvision`, `low_light_vision`, `light_sensitivity`, `moan` and `regeneration` now name their term. Low-light vision's old text moved to the glossary. No Racial Feat redefined one.
- Correction to entry 5: only the always-on senses (`passive: true`) stop being Spells. A Doppelganger casts Surface Thoughts again, as abilities_design.md has it (a race's spell-like ability).

**Open:** the glossary's darkvision reaches 5 feet per rank, and a Cloaker has no rank for it (its trait said 60 feet). Group descriptions of Blind, Fear and Hideous Laughter name what some Tiers don't inflict.

## 8. No darkvision for player characters; Death Knell's rules (2026-12-30)

**Said:** Darkvision should grant only low-light vision; higher Tiers also grant bonuses against effects with the light descriptor. Spells never heal damage equal to successes: all healing is capped by the values Heal uses. Death Knell heals only from a creature of sufficient Tier, as Heal does but without magic toxicity; its higher Tiers grant no save.

**Done:** both series redrafted in the project file `spells/missing_tier_drafts.md` for approval; the catalog still holds the older Tiers.

**Open:** no light descriptor exists in the rules yet, so which Spells carry it is the author's to say; the Tier at which Death Knell stops granting a save (Tier 2 proposed); four Potions of Darkvision in `data/equipment_data.yaml`.

## 9. Low Light Vision approved; helpless and sleeping; Death Knell's saves (2026-12-30)

**Said:** Low Light Vision is approved. Helpless includes sleeping. Death Harvest should grant the same bonus as Death Toll. Only dying creatures are denied a save, in every Tier.

**Done:**
- The Darkvision series is now Low Light Vision (Fleeting Low Light Vision, Low Light Vision, Guarded Sight, Mass Guarded Sight). An Item of its old name works as one of the new series (`former_names`), so `data/` is untouched.
- Spells carry `descriptors`; Light, Dazzle, Spark Shower and Sacred Flame have `light`, shown after the school.
- A Spell's bonus on saves was laid but no save counted it. Resistance, Protection from Poison and Guarded Sight now count, and a save in an Area counts every save bonus a creature has (its Items' too).
- New condition `asleep`: helpless and unaware until it wakes.

**Open:** Death Knell awaits approval. "No save for a dying creature" needs a new field on a Save Spec; none can say it today.

## 10. Death Knell approved (2026-12-30)

**Said:** approved as shown, and a slain creature's soul is destroyed, in every Tier.

**Done:** Death Rattle, Death Knell, Death Toll and Death Harvest are in the catalog. The server now does what they say (abilities_design.md → *Slay Block*): they work only on helpless (Death Rattle: dying) creatures, the dying get no Save, and the caster is healed by Heal's caps, without toxicity, when a creature of the Spell's Tier or higher was slain.

**Open:** no Spell raises the dead or speaks with them. One monster trait does (killed creatures rise as undead); whether a destroyed soul stops it is the author's to say.

## 11. Diagnose's bonuses and Tier 3 (2026-12-30)

**Said:** Diagnose's bonuses are +1 at Tiers 0 and 1, then + the Tier. Greater Diagnose was too weak: it lasts rank days, and identifying an affliction shows the caster an image of the creature that inflicted it, an estimate drawn from its blood and worded as fantasy.

**Done:** compared every other bonus with that scale and reported the ones that differ; none changed.

## 12. Diagnose approved (2026-12-30)

**Said:** "Perfect" to the revised Diagnose.

**Done:** Tiers 0-3 are in the catalog, with bonuses of +1, +1, +2 and +3. Greater Diagnose is Long, a 20-foot radius and rank days, and shows a likeness of the creature that inflicted the affliction. Removed from the drafts.

**Open:** whether the bonus scale applies to other spells, and what a destroyed soul prevents. Entangle is the next group.

## 13. Entangle's wording, sleeping poison and spell potency (2026-12-30)

**Said:**
- Grasping Weeds and Entangle: every creature in the area is hampered with no save, and saves or is held. Strangling Vines adds pinned on a fumble and a light attack against held creatures; its text needs rewording.
- Tier 3 is Poisonous Vines: a light attack that inflicts sleeping poison.
- Sleeping poison deals Wisdom damage.
- A Spell that inflicts an affliction gives it potency equal to its bonuses plus successes.

**Done:** checked the afflictions. `sleep_venom` already exists as Charisma damage; proposed changing it to Wisdom. No Spell in the catalog inflicts an affliction today, so none breaks the potency rule, and the server has no way for a Spell to inflict one yet. Nothing changed.

**Open:** Entangle's Tiers 2 and 3, and the sleeping poison, wait for approval.

## 14. Entangle needs plants; Tiers 0-2 in the catalog (2026-12-30)

**Said:** the plants are already there: the Spell makes them grow and change, and fails without them, so nothing bursts from the ground. Group description: "Existing plant life grows and animates to slow, hold or strangle creatures." No line about failing is needed.

**Done:**
- Grasping Weeds, Entangle and Strangling Vines are in the catalog. Every creature in the area is hampered, saved or not.
- New Strike Block: Strangling Vines makes one free light attack a turn against each held or pinned creature in its area, for default Spell damage, with the caster's casting skill. It needs no Concentration.
- Scrolls of Entangle in the loot tables say Tier 1, so they don't become Grasping Weeds.

**Open:** Poisonous Vines (Tier 3) waits for two answers: whether sleep venom changes to Wisdom damage everywhere, and whether every damaging hit adds poison.

## 15. Poisonous Vines and sleep venom (2026-12-30)

**Said:** "Yes" to sleep venom dealing Wisdom damage everywhere and to every damaging hit adding poison. Many more afflictions need defining, and other creatures will use this one.

**Done:**
- `sleep_venom` deals minor Wisdom damage.
- Poisonous Vines (Tier 3) is in the catalog, which completes Entangle.
- A Strike Block may name any affliction. Each hit that deals damage inflicts it at the caster's bonuses plus net successes. The Spell's screen describes the affliction from its rule.

**Open:** whether bleeding from Spell attacks keeps the weapon rule. The other afflictions are not defined yet. Expeditious Excavation is the next group.

## 16. Expeditious Excavation (2026-12-30)

**Said:** Dig moves earth, dust or sand; creatures in the square may move to an adjacent one as a free action, and adjacent squares gain partial concealment for 1 turn. It is Tier 1 without the save and without digging yourself out, so creatures can also land on their feet. "Good" to Tiers 2 and 3.

**Done:** Dig, Expeditious Excavation, Tunnel and Earth Shaping are in the catalog. The old text's 5-foot depth, limit to Medium or smaller creatures and ban on tunneling are gone. The concealment on adjacent squares is text only.

**Open:** Expeditious Retreat is the next group.

## 17. Expeditious Retreat (2026-12-30)

**Said:** +10 for one turn is meaningless: Tier 0 gives +30 for rank turns. Tier 2 covers allies within 10 feet, without the difficult terrain. Tier 3 covers allies in Close range. Names: Quick Step, Personal Retreat, Rapid Escape, Wind Runners.

**Done:** all four are in the catalog. The existing Tier 1 spell is now Personal Retreat; the group keeps its name, and Tier 1 potions and scrolls of Expeditious Retreat work and show as Personal Retreat. An area around its caster may be a named range (Wind Runners). Ignoring difficult terrain is text only.

## 18. Glamour's area (2026-12-30)

**Said:** Glamour changes your appearance, so its area is on you, not placed at a distance.

**Done:** checked every catalog Spell with an area for the same mistake; only Lesser Glamour has it. Not changed: the group is not approved yet.

## 19. Glamour (2026-12-30)

**Said:**
- Tier 0 has one target in Close range. Tier 1 is on you and covers all creatures in Close range. These Spells move with you, and the YAML should say so.
- The descriptions should be clearer and say "creatures in range of you". Then wrote and approved all four: Targeted Glamour, Lesser Glamour, Glamour, Greater Glamour.

**Done:**
- Tiers 0-3 are in the catalog in the author's words. Tiers 2 and 3 are Medium and Long around you for rank hours, as last shown to the author. Appearing as an object is gone.
- `anchor: caster` already marked an area that moves with its caster. New: when such a Spell has a save, every other living creature in the area rolls it, allies too, and the Zone follows the caster.

**Open:** the app asks no save of a creature that comes into range later. No area acts on entry yet.

## 20. Grasp, "aid the outcome" and the size of a bonus (2026-12-30)

**Said:**
- The names were terrible and the text too wordy. Wrote all four tiers: Grasp, Accelerated Climb, Rapid Climb, Mass Climb.
- Adding your casting roll to a check is a common mechanic and is not explained again in each Spell.
- Climbing is typically 1/4 of land speed, or half speed at -2 Circumstance. A creature with a climb speed normally needs no climb check.
- A bonus limited to one specific use of a Skill is double the Tier.

**Done:**
- Tiers 0-3 are in the catalog. The bonus is kept on each target for the duration and counts for climbing only. The climbing speeds and the automatic success are text only.
- "Aid the Outcome" is a glossary term, shown on the screen of each Spell that uses it.
- *How big a bonus is* in abilities_design.md states the bonus rule.

**Open:** shorter text for Timely Inspiration, the only other catalog Spell that explains the mechanic; which existing bonuses change under the rule; and whether half-speed climbing at -2 and climb speeds go into the climbing rules, which state only the quarter. Grease is the next group.

## 21. Climbing rules, bonus changes and Grease's text (2026-12-30)

**Said:**
- Yes to the two climbing rules, the shorter Timely Inspiration text, and the bonus changes to Resistance and Death Harvest.
- Slick (Tier 0): each creature in the area when the Spell is cast, or taking a main action in it, saves or falls prone.
- Grease (Tier 1): only a creature targeted directly is greased, never one that falls in the greased area.
- Oil Spill (Tier 2): coats all creatures, held items and surfaces in the area, with Slick's save.
- Not sure about Burning Grease (Tier 3).

**Done:**
- Half-speed climbing at -2 is in the Athletics description; Climb Speed is a glossary term shown on Spells that name it.
- Resistance is +1, +1, +2, +3. Death Harvest gives +3 to attack rolls. Timely Inspiration reads "Aid the outcome of target ally's defense against an attack."
- Checked Grease. Cast on a creature, it coats that creature, saved or not. Cast at a point, it greases nobody, but no creature in the area is asked for its save either. It cannot be cast on a held item, and no rule says what a greased item does.

**Open:** Grease is not changed: Tiers 1 and 3 wait for the author.

## 22. Grease in the catalog (2026-12-30)

**Said:** In Oil Spill a successful save keeps held items and weapons from being greased, but nothing keeps the creature from it. Keep Burning Grease as Tier 3, named Grease Fire.

**Done:**
- Slick, Grease, Oil Spill and Grease Fire are in the catalog.
- Grease cast at a point now asks each creature in the area for its save, and greases none of them. An `alt_target` Spell's area may carry its own save (`on_create`).
- The DM handles the save for a main action taken in the area, greased items and burning.

**Open:** how much Burning N Grease Fire deals (the rule takes N from damage, and the Spell deals none), whether it is already burning when cast, and what a greased item does. Hearsay is the next group.

## 23. How much Grease Fire burns for (2026-12-30)

**Said:** burning from the grease Spells deals bonus damage. That is a rule, not text in the Spell.

**Done:** Bonus Damage was already defined for Spells as Tier + Competency. The burning rule now says that N is the Spell's Bonus Damage when the Spell deals no damage of its own.

**Open:** when Grease Fire ignites, and what a greased item does. Hearsay's Tier 3 was rejected as too weak: it should allow a conversation with the spirits, which cannot be made to spread a rumor. The group waits for new names.

## 24. Hearsay (2026-12-30)

**Said:** Tier 3 must match a 4th or 5th level Pathfinder spell and allow a conversation. The spirits are not under your control. "Tell them something, true or false" belongs to Tier 0 alone. No objection to the new names or the rebuilt Tier 3 when shown them.

**Done:** Whisper to Spirits, Question Spirits, Spirit Murmurs and Converse with Spirits are in the catalog. Converse with Spirits lasts rank x 10 minutes.

**Open:** Hideous Laughter is the next group.

## 25. Hideous Laughter and free saves (2026-12-30)

**Said:** prone goes back in, and the full round save becomes a free save at the start of the creature's turn. "Good. Approved" to all four tiers, shown with the question whether a creature that saves is still prone (suggested: yes).

**Done:**
- Merged `claude/project-thread-y7ug8k` (free saves rolled with the Afflictions). Its APKs and build log were left out.
- A free save may name the conditions it ends (`ends`). Hideous Laughter's ends the stun and leaves the creature prone.
- Giggles, Hideous Laughter, Uproar and Contagious Laughter are in the catalog. Laughter spreading to a neighbor is the DM's to handle.

**Open:** Hold Person is the next group.

## 26. Hearsay is not finished; Hold Person (2026-12-30)

**Said:** "You are going to go back to the Hearsay spell right? I did say I wasn't done with it." Hold Person is to be compared with Daze for balance. Stiffen (its Tier 0) is too weak and should probably stun on a failed save.

**Done:** nothing changed. Hearsay stays in the catalog as entry 24 left it, but that entry took it for approved and it is not.

**Open:** the author's changes to Hearsay, and Hold Person's tiers.

## 27. Daze, Hideous Laughter and Paralysis (2026-12-30)

**Said:** the three groups are to be balanced against each other.
- Stun alone is underwhelming for Tier 1.
- Hideous Laughter only distracts at Tier 1, under another name. Tier 2 is Hideous Laughter, and Tier 3 is the same with the laughter spreading to adjacent creatures. It is language-dependent.
- Hold Person is too potent to have no limit, so its lower paralyzing tiers depend on Wisdom: a creature above 10 is stunned on a failed save and hampered on a made one. Tier 3 works on any creature. "Hold Person" and "Total Paralysis" are not good names: "Maybe Lesser Paralyze and then Paralyze."
- "All 3 spell groups are approved."

**Done:**
- Daze: Stun and Mass Stun distract on a made save.
- Hideous Laughter: Giggles (prone on a fumble), Laughing Fit, Hideous Laughter, Contagious Laughter. Uproar is gone.
- Paralysis, formerly Hold Person: Stiffen, Seize Up, Lesser Paralyze, Paralyze. Items of the old name still work.
- A save may give other results to a target above a score (`above`).
- A spell's properties show after its school, and Language-Dependent is defined with its conditions.

**Decided by Claude, for the author to change:** Wisdom damage counts toward the cutoff; at Tier 2 the stun and the hamper last rank turns with the free save each turn; no other spell gained the language-dependent tag.

**Open:** Lysander and The Fey Host know `hideous_laughter`, which was Tier 1 and is now Tier 2. Whether they keep it or get Laughing Fit is the author's (`data/` is not changed). Hearsay is the next group.

## 28. Who learns Paralysis (2026-12-30)

**Said:** all of the Paralysis line is advanced. Some clerics, if not all, should be offered it: is there a domain that fits? In Hearsay, 3d10 minutes is the time the spirits take to show up, not the spell's duration, and the text uses a duration it does not define.

**Done:**
- Paralysis is advanced at every tier: Wizards and Sorcerers learn it.
- Feats and the Bloodrager's spell list no longer offer advanced spells. The rule already said so.

**Open:** cleric access (Order suggested, then Vengeance), and Hearsay's new wording.

## 29. Clerics get Paralysis; Hearsay's duration (2026-12-30)

**Said:** advanced spells can be common to every cleric. Paralysis is common to all clerics. Hearsay's description was fine as it was: it only needs a duration. Do not add "When the casting time ends".

**Done:**
- Paralysis is also cast with Invocation, so every cleric may pick it. It stays advanced.
- Rule recorded: an advanced spell can be common to clerics.
- Hearsay Tiers 0-2 last rank minutes instead of instant (the length is Claude's pick). Tier 3 keeps rank x 10 minutes, the casting time 3d10 minutes, and no text changed.

**Open:** Illusion of Calm is the next group.

## 30. Illusion of Calm, and concentration in the duration (2026-12-30)

**Said:** why does Hidden Presence have a save and Calm Draw none? The app does not roll these Intelligence saves, so when observers roll need not be stated. Tier 3 needed a bigger step. In it, spells only appear to come from the illusion, and nothing is said about attacking and invisibility. "Approved." Arcana is the right skill, probably with a cleric domain too. Show concentration wherever a duration shows, "Duration concentration (max rank/rounds) maybe?". Hearsay is good.

**Done:**
- Calm Draw has the observers' Intelligence save. False Presence is Tier 3. Arcana is listed.
- Trickery clerics may pick it (the domain is Claude's pick).
- A concentration spell's duration reads "Concentration (max rank turns)", in its own unit, on the website and the tablet. One with no maximum reads "Concentration".
- The drafts file lists every field of every Tier, with what looks missing.

**Open:** Lysander's and The Fey Host's Hideous Laughter. Lull is the next group.

## 31. Lull becomes Calm; Laughing Fit for two characters (2026-12-30)

**Said:** call Lull Calm: Fleeting Calm, Calm Creature, Calm Group, Calm Crowd. Calm Group is a 20' radius. Calm Crowd affects all enemies in Medium range. "Approved." Switch Lysander and The Fey Host to Laughing Fit.

**Done:**
- Calm's four tiers are in the catalog, with the texts shown. The condition keeps its name, lulled.
- Calm Crowd ends for a creature only when that creature is attacked, not its allies. It leaves no area on the map.
- Characters and items with the old names still work (Hold Person too).
- `data/`: `hideous_laughter` is `laughing_fit` for Lysander and The Fey Host.

**Open:** Magic Weapon is the next group.

## 32. Magic Weapon, and the two Grease questions (2026-12-30)

**Said:** Magic Weapon belongs to a cleric domain, and Artifice is perfect for it. A Guidance bonus on a weapon always covers attack and damage, so Tiers 0 and 1 differ only in duration. Names: Fleeting Enchantment, Minor Enchantment, Potent Enchantment, Enhance Arsenal. Tier 3 gives +3, not your Tier. Wording: "Imbues the target weapon with a guidance enhancement"; group description "Temporarily imbue your weapon with a guidance enhancement". "Approved." Grease Fire ignites immediately. A greased item: "Its holder takes a -2 Circumstance penalty on checks to keep hold of it, and each action using the item requires a dexterity save to avoid dropping it."

**Done:**
- Magic Weapon's four tiers are in the catalog. Tier 2 was the caster's Tier and is now +2, as shown to the author.
- Its bonus never reached combat: the cast was aimed at an object, so nobody received it, and the attack roll did not read it. It is now cast on whoever holds the weapon, and counts on attacks, damage and thrown objects. The weapon's own +X still wins when higher.
- Grease Fire lays burning on everyone in it, saved or not, for the spell's Bonus Damage, until put out.
- The greased condition has the item rule. The app does not ask for the save; the DM does.

**Open:** whether the spell also gives a +X weapon's extra dice (left out for now). The bonus is on every weapon the creature holds, not one chosen weapon, as with Divine Favor. Mockery is the next group.

## 33. Magic Weapon gives the extra dice too (2026-12-30)

**Said:** "Yes Magic Weapon temporarily gives the bonuses of a regular magic weapon which includes throwing additional dice."

**Done:** a weapon it imbues is a +N weapon in every way. It throws N extra dice, of its own enchantment's type if it has one. Its own +X still wins when higher.

## 34. Mockery and the flustered ladder (2026-12-30)

**Said:** Tier 0 should use a quarter of Charisma where Tier 1 uses half. Flustered is -1 and becomes a ladder, with higher versions inflicting up to -3. Of the four tiers shown: "Mostly Approved." Biting Words and Cutting Words sound about equally strong, so better names are wanted.

**Done:**
- Flustered, rattled and humiliated are a Morale -1, -2 and -3 on all rolls. The step comes from the spell's tier; it does not escalate. Flustered was a Circumstance -2.
- Mockery's four tiers are in the catalog. Tier 0 lasts 1 turn and adds a quarter of Charisma; Tier 2 lays rattled; Tier 3 (enemies only) lays humiliated, or flustered on a made save.

**Open:** the names. The author later kept Petty Mockery and wants Tiers 1 and 2 to sound clearly different in strength; the current names stay until that is settled.

## 35. Mockery's names (2026-12-30)

**Said:** "Drop Cruel and just make it Ridicule. Approve the Mockery line." So: Petty Mockery, Biting Words, Ridicule, Scathing Satire.

**Done:** Cutting Words is Ridicule; a character that knows it under the old name keeps it.

**Open:** Obscuring Mist is being revised: its Tier 3 drops the cold for smoke that is hard to breathe. Whether penalties on all rolls reach saves and defenses is unanswered.

## 36. Obscuring Mist; flustered is for actions (2026-12-30)

**Said:** Fog Cloud gives partial concealment to adjacent creatures. The group is a domain spell and should "absolutely go to druids". Tier 3 is choking smoke, not cold: its effects are approved, its name is not. A Cloudkill-like spell is wanted as a series of its own, not in this one. "Flustered doesn't affect saves, just actions."

**Done:**
- Wisp and Obscuring Mist are one series: Wisp, Obscuring Mist, Fog Cloud, Smothering Fog. Arcana and Druidic; clerics of Tempest.
- Smothering Fog's save at the start of a turn is in the data and on the spell's screen (`on_start_of_turn`). The DM calls for it. The DM also rules on the concealment, as before.
- Flustered, rattled and humiliated are worded as a penalty on actions.

**Open:** the author's word on the name Smothering Fog and on Tempest, both suggested by Claude. The Cloudkill series is a draft.

## 37. Smoke Cloud (2026-12-30)

**Said:** "Tempest is right for Obscuring Mist. Smothering isn't good either. Smoke Cloud maybe." Of the schools: "Resonance isn't right. This should be conjuration. Resonance should be restricted to simple elements such as fire, water, or electricity", perhaps not acid; it shouldn't make air, but can move it.

**Done:** Obscuring Mist's Tier 3 is Smoke Cloud.

**Open:** the new wording of Resonance, and which spells move to conjuration (Obscuring Mist, Acid). The Deadly Cloud series is a draft: advanced, clerics of Plague, not Druids, potency rising each round in the cloud.

## 38. Acid moves to conjuration; no save against being poisoned (2026-12-30)

**Said:** "You don't make saves to avoid being poisoned. You just get poisoned. Poison saves are made after you get poisoned to resist it's effects and lower it's potency." A spell's text doesn't explain how potency rises; that is how poisons work. The acid spells move to conjuration. Obscuring Mist and the fire spells stay in Resonance, which may draw fog from the air but not make gallons of water.

**Done:**
- Acid is Convergence (conjuration).
- The rule on afflictions is in [conditions_design.md](../../common/conditions/conditions_design.md). Spells are written to it: "is inflicted with", not "makes a save or is poisoned".

**Open:** the new wording of Resonance (elemental), which still names acid. The Deadly Cloud series: Tiers 1 and 2 have the author's text; how deadly a new dose each round is is a question to the author.

## 39. A poison's potency (2026-12-30)

**Said:** "Let's define poisons to inflict bonus+quarter stat affliction potency", "plus successes". Also: creatures don't take poison damage, since poison is an affliction; a poison bite would add to a poison's potency. A bonus of +10 is far above what the characters have.

Then: "Bonuses include spell tier bonus as guidance, all competency including from class or feats", and "I forgot the bonus from creature tier, and ascendancy bonus".

**Done:** a poison given by a spell has potency = the spell's tier + all Competency + the caster's inherent bonus + ascendancy over the target + Quarter Mod of the casting attribute + net successes. Poisonous Vines, the only one, follows it (it was the spell's tier + Competency + successes). Other afflictions keep their rule.

**Open:** whether the rule also covers natural weapons, which today add a listed amount to the damage dealt. The Deadly Cloud series, the Resonance text, Poison Bite and Ghoul Fever are unapproved.

## 40. How deadly Deadly Cloud is; Illusion's group description (2026-12-30)

**Said:** Tier 0 creatures should die within a turn; then "That is ok if it doesn't kill them within a turn, as long as death is extremely likely after being exposed to the cloud". Minor and moderate Constitution damage are equally deadly; they differ in recovery time. "Tier 2 creatures can have aligned saves, or opposed saves. That greatly changes the numbers." On the Illusion group description "Create illusions that can be seen, heard and felt.": "Yes that is much better".

**Done:**
- Simulated the draft poison (Constitution save every round, Constitution damage) against the campaign's creatures, Tier 3 caster, no cure, counting that lost Constitution weakens the saves. Dead after 1 / 2 rounds in the cloud: Tier 0 100%; Tier 2 (level 6, Constitution 17) aligned 75 / 100%, opposed 98 / 100%; Tier 3 (level 10, Constitution 19) aligned 0 / 21%, opposed 0 / 81%.
- Illusion's group description is the approved one, in the catalog and in the pending tiers.
- Merged the light level answers from `claude/project-thread-qfue10`.

**Open:** approval of the Deadly Cloud series. No line that kills Tier 0 creatures outright is needed.

## 41. Poison rule and the Deadly Cloud series approved (2026-12-30)

**Said:** the 11 successes assumed for the caster were wrong: the casting roll is made against each target's save, and the net successes add to the potency. "Later rounds won't add the casters successes but won't add the save's successes either." After the average damage of each tier against its own tier and one lower: "Ok. Let's approve this for now. I will need to battle test it myself later. Please make a note that all poison rules need heavy testing". Improved Omen's new text: "Use your suggestion"; Illusion's: "Yes put it in".

**Done:**
- A poison a spell gives: tier + all Competency + inherent bonus + Quarter Mod + net successes against the save or defense, at least 0. Ascendancy is no longer added again; Poisonous Vines follows it. This replaces the potency of entry 39.
- The Deadly Cloud series (Nauseating Vapors, Poisonous Vapors, Poisonous Cloud, Deadly Cloud): Convergence (conjuration), advanced, Arcana, domain Plague. New poison, choking death. Combat inflicts it, and doses whoever starts a turn in the cloud.
- The note is issue 11 in [troubleshooting_issues.md](../troubleshooting_issues.md).
- Improved Omen's description. Illusion's was in already (entry 40).

**Open:** whether spider bites follow the spells' rule. A dose is given after the turn's saves, in the order the turn already has.

## 42. Poison from weapon and natural attacks (2026-12-30)

**Said:** "Weapon attacks, including natural attacks, inflict an equal amount of poison as bleed", answering whether spider bites follow the spells' rule.

**Done:** a weapon or natural attack that carries a poison inflicts it at the weapon's bleed plus the damage dealt, a held claw (Rend) included. It replaces the listed amount of 5 on Bite (Fangs), whose bleed is 3. A hit that deals no damage gives no poison. Spells keep the rule of entry 41.

**Read as:** the target is poisoned by the same amount even where it cannot bleed, or a fire weapon stops the bleeding.

## 43. Protection from Poison (2026-12-30)

**Said:** on the draft: "Give this arcana too and a domain. No immunity from poison from T3. It can reduce any potency from existing poisons though". On the revision: "T3 poison would be +6". Also "The YAML doesn't say bloodrager right? Bloodragers can learn any non advanced spell a sorcerer can": no spell names a class, and the class's own rule gives Bloodragers those spells at Tiers 0 and 1.

**Done:**
- Resist Poison, Ward Poison, Protection from Poison and Purge Poison: +1, +2, +4 and +6 Guidance to saves against poison. Arcana, Druidic, Healing; domain Protection. Purge Poison covers the caster and allies within 10 feet and takes 10 potency off each poison they carry (`poison_relief`).
- A bonus against poison also counts on the save against a spell that poisons, a race's poison resistance included. It counted only on the poison's own saves.
- Drafts no longer list classes, only skills, domain and the advanced flag.

## 44. Spark Shower (2026-12-30)

**Said:** Tier 0 is Close, not Touch, with a lesser blindness; Tiers 2 and 3 were underwhelming. On the revision: "T3 should dazzle on later attacks, still blinding on initial attack", then the wording of Tiers 1 to 3, with "The duration is for the blinded condition" on Tier 2.

**Done:** Spark Shower, Shooting Stars, Falling Stars and Starfall, in the author's words with slips fixed. Radiant damage at Quarter Mod, Dexterity save for half. Tier 0 dazzles, the rest blind; the longer blindness on a fumble is gone. Starfall's Area lingers for Quarter Mod + Bonus Damage each round. Moved from elemental to illusion, where the other spells of real light are, so Arcane Tricksters can learn it.

**Open:** the Dexterity save against Starfall's later dazzle is called by the Game Master, as Smoke Cloud's is. The app does not roll it.

## 45. Resonance's subschools; radiant is light (2026-12-30)

**Said:** "Wait reasonance shouldn't have a light sub school. Tell me the sub school list and spells in them for resonance". Then, on whether Spark Shower goes back to elemental: "Radiant is light damage, not fire."

**Done:** listed the four subschools (illusion, dampening, elemental, warding) and their spells. Spark Shower stays in illusion with Light and Dazzle; elemental's text stays. No rule treats radiant as fire. Two texts of Sacred Flame read like it.

**Open:** new wording for those two: "Holy fire rains down on the area." (Sacred Pyre) and "Radiant energy, from a single dart to a burning pyre." (the group).

## 46. Illusion split: the amplification subschool (2026-12-30)

**Said:** break illusion in two, since it holds twice the spells of the others: "there is a difference in finesse and severity between actual illusions and attack spells". On the proposal: "Amplification is perfect. No, don't give them access. They aren't attack mages, but tricksters" (Arcane Tricksters). On Sacred Pyre: "'Holy light rains down on the area.' is good".

**Done:**
- Resonance (amplification), "Raw light and sound, turned up until they overwhelm.": Light, Dazzle, Spark Shower, Rending Chord. Illusion, now "Fine control of light and sound to deceive the senses.": Illusion, Illusion of Calm, Disguise, Blur. This replaces where entries 44 and 45 put Spark Shower.
- Arcane Tricksters learn none of the four. No Arcane Trickster in the campaign knew one.
- Sacred Pyre's new text.

**Open:** a Bard's School Specialization (illusion) no longer covers Rending Chord; no one in the campaign has the feat. The group description of Sacred Flame.

## 47. Sacred Flame's group description (2026-12-30)

**Said:** "Change Sacred Flame as you suggest". Speak with Plants goes to the Nature domain and is being redesigned in the project chat: each Tier must be worth its mana, and each step up a real gain in power.

**Done:** Sacred Flame's group description is "Radiant energy, from a single dart to a rain of holy light."

**Open:** Speak with Plants. A Bard's School Specialization in amplification.

## 48. This log checked against the thread (2026-12-30)

**Said:** "The CLAUDE file indicates that each session should make it's own file and keep notes about what is being said. We need to do this for every conversation including project conversations and any threads you spawn that I respond in".

**Done:** compared every message the author wrote in this thread with the entries above. Missing were the steps that led to entry 41, all 2026-12-30:
- A round by round account of one turn in the cloud, and of staying until dead, for four creatures with 15 Constitution: two of Tier 2 and two of Tier 3, an aligned and an opposed save of each. For each round, the potency and how it is reckoned, and the save's successes.
- "this cloud will not add it's successes to the potency on any round except the first as the caster isn't rolling each turn".
- "How the hell are they rolling 11 successes?", then a worked example. A caster at +3 Competency, +3 inherent and +3 Guidance is at TN 8 against Tier 3 creatures at +3 across the board, and TN 3 against Tier 2 ones at +2 across the board. The saves reduce the successes to a net 0 and 4. That gives potency 9 + 5 (quarter stat) against Tier 3, and 9 + 5 + 4 against Tier 2.
- Each version but Tier 0 against a creature of its own Tier and one Tier lower: the average damage after one round of exposure. The answer is what was approved in entry 41.

The project chat's notes are kept by another thread.

## 49. Speak with Plants (2026-12-30)

**Said:** on the draft with 30', 100', 300' and 1 mile: Tiers 2 and 3 may attempt to restrain. Entangle restrains only because its plants grow; a tree's branches aren't flexible and grass would hardly be effective. So no line says plants cannot restrain. "The current text is fine, except we should indicate that these spells do not compel the plants to answer or help, simply enables them to. Worded better then I did though". Earlier: "Definitely nature domain for clerics".

**Done:** Plant Memory, Speak with Plants, Plant Witness and Forest Whispers in the catalog: around the caster, Druidic, domain Nature, augury (telepathy). The wording on not compelling is Claude's. The area leaves no Zone on the Map, since a mile would cover it.

**Open:** what plants know and do is the Game Master's; the app rolls nothing. No spell page shows the size of a spell's area, for any spell.

## 50. Bards and amplification (2026-12-30)

**Said:** "Why wouldn't bards be able to pick amplification? [...] bards are not restricted by school but rather by skill, so I am unsure why you are asking this". (The question was about the School Specialization feat's own list, not the spells Bards learn.)

**Done:** a Bard's Performance feat offers School Specialization in amplification beside enchantment and illusion.

## 51. Why the Bard's School Specialization is limited (2026-12-30)

**Asked:** "Why is their school specialation feat only allow enchantent or illusion? They couldn't take damepening?"

**Answered:** the limit is in the class's level 2 Performance Feat alone, and is as old as the first abilities docs (commit ab6edf60, 2026-05-27, the author's): "Gain Familiar, Social Spell, Spell Focus (Enchantment), or Spell Focus (Illusion) as a bonus feat." Spell Focus became School Specialization on 2026-12-19. The feat itself takes any school or subschool, and a feat slot earned by Perform ranks already allows dampening.

**Open:** whether the Performance Feat should allow any school (suggested: yes).

Also in this commit, asked by the author in the project chat: CLAUDE.md's *Thread log* covers a project's main chat (from `claude/project-thread-hyr79n`), and that thread's two logs are refreshed.

## 52. Approved work goes to temp-main (2026-12-30)

**Said (in another thread):** "When things are approved, you can merge them into temp-main. Once temp-main is good i will start merging it into main".

**Done:** merged this branch into `claude/temp-main` (v0.200 c there), keeping that branch's own APKs and build log. Everything on this branch was approved or asked for. The free saves and the light level wording come with it.

**Open:** the four groups still in drafts (Summon Mount, Timely Inspiration, Trailsense, Web) and the 16 new series are on no branch's catalog.

## 53. Light and Darkness dispel magic, not natural shade (2026-12-30)

**Said (in the light levels thread):** "That wording is confusing. I didn't intend for it to dispel Magical Darkness light levels, but rather darkness effects created magically. So if a tier 0 spell turns normal light to dim, that would be dispelled, but if a wall is blocking light and turning it dim then there is nothing to dispel".

**Done:** merged that thread's new wording for Light and Darkness, Tiers 1 to 3 (and 4 to 5 in the pending tiers).

**Open:** the exact wording is in front of the author in that thread. It goes to `claude/temp-main` once approved.

## 54. Grudge (2026-12-30)

**Said (in the draft series thread):** "Make T3 a 30' radius and only affect enemies. This spell is approved".

**Done:** merged Grudge (Petty Grudge, Grudge, Seething Feud, Blood Feud) from `claude/project-thread-enrelj` into this branch, and Grudge alone into `claude/temp-main`. Its details are in that thread's notes.

**Open:** Light and Darkness's new wording (entry 53) is still not on `claude/temp-main`, waiting for the author's approval.

## 55. Area sizes, Healing domain, Simple Combat's spells (2026-12-30)

**Asked (in the project chat's numbered list) and answered:**
- 10, show each spell's area size on its page, as "Self · 30' radius": "yes".
- 11, Protection from Poison in the Healing domain as well as Protection: "Yes".
- 17, Standard Spiritual Shield and Lesser Spiritual Weapon in steps 13 and 14 of the Simple Combat test: "Yes".

**Done:** the size follows the Range everywhere a spell's Range is shown. An area as wide as a named Range reads "Long radius"; one that grows reads "rank*10' radius". The other two as asked. The Simple Combat test itself still waits to be rewritten from step 11.

**Also answered there, done in other threads:** Light and Darkness's descriptors and damage, Foresight, Resist Energy, dropping Shield and Smite, Fear for Bards, and the class feats.

## 56. Foresight, Resist Energy and the class feats (2026-12-30)

**Said (in the project chat's numbered list):** Foresight "Yes approved"; Resist Energy "approved"; Fear for Bards "Yes"; Ritual Casting "should still be offered for Invocation skill as non clerics might learn it". Earlier: "Magic classes should grant feats for their skill, rather then specifying which feats they can take."

**Done:** merged both threads' work into this branch and `claude/temp-main`: Foresight, Resist Energy, Healing Word as a warding spell, the energy descriptors and Fear for Bards from `claude/project-thread-enrelj`; the class feats from `claude/project-thread-qe2hvf`. The details are in those threads' notes.

**Open:** Light and Darkness with their new descriptors, coming from the light levels thread. Despair is not approved yet.

## 57. Light and Darkness approved (2026-12-30)

**Said (same list):** "Give this spell the light descriptor. Give the darkness spells the darkness descriptor then change the text to something like this "Raise the light level by 2 steps. It dispels any Tier 0 magic it touches with the darkness descriptor.". Then it is approved." Brilliant Light and Pitch Darkness deal Starfall's amount.

**Done:** merged from `claude/project-thread-qfue10` into this branch and `claude/temp-main`. Their pages show their radius after the Range, like every other spell's area size.

## 58. Back a Turn (2026-12-30)

**Said (same list):** "Back a turn only changes whose turn it is, gives them their main actions back and nothing else."

**Done:** merged from `claude/project-thread-bpmc0h` into this branch and `claude/temp-main`.

## 59. Cleanse's Tiers 2 and 3 (2026-12-30)

**Said (in the project chat):** "Yes Cleanse should be concentration for each tier. Let's make T2 clense heal allies in 10'. Let's make T3 allow multiple afflictions. Perhaps each known sickness, poison, or disease affliction". On the wording written from it: "Cleanse is good. Approved".

**Done:** Standard and Improved Cleanse work on the caster and its allies within 10 feet; Improved works against every such affliction the caster knows of. Tiers 0 and 1 are unchanged. The app doesn't apply Cleanse's bonus or its lowering of potency at any Tier: the DM does.

## 60. The attribute spells are druidic (2026-12-30)

**Said (in the project chat):** "Vigor, Wit, and the other related spells are druid spells too".

**Done:** Might, Grace, Vigor, Wit, Insight and Presence are cast with Arcana or Druidic. Not changed, though in the same subschool: Grasp, Low Light Vision and Expeditious Retreat, which raise no attribute.

**Found and fixed:** giving Bards Fear (entry 56) had taken it from Arcana casters, because Fear named no skill and so was Arcana by default. It now names both.

## 61. Despair (2026-12-30)

**Said (in the project chat):** "Let's add another detail to T3 Overwhelming Grief. Do some emotional damage on a failed save. Approved".

**Done:** merged Despair and its despondent condition from `claude/project-thread-enrelj` into this branch and `claude/temp-main`.

## 62. Sift detects magic (2026-12-30)

**Said (in the project chat):** "Sift should give the benefits of detect overt magic for T1 and T2, then T3 should allow them to see hidden auras and detect signatures as T2 Detect magic, but not the other aspects of T2 Detect Magic".

**Done:** on this branch only, Quick Search and Careful Search detect stationary auras that are not hidden, and Thorough Search also hidden ones, with a caster check, and signatures, with a spell check. Left out of Tier 3: auras that linger where a spell was cast.

**Open:** the author's approval of the wording; `claude/temp-main` waits for it. Hidden auras are in Detect Magic's Tier 3 (See Magic), not its Tier 2, and there they need a caster check, so Thorough Search asks for one too.

## 63. Sift detects magic on items only (2026-12-30)

**Said (in the project chat):** "Note that This detect magic benefit for sift is for items only".

**Done:** Tiers 1 to 3 now read "every magical aura on items there", on this branch.

**Open:** approval of the wording, as in entry 62.

## 64. Sift's final text (2026-12-30)

**Said (in the project chat):** sent the full text of Tiers 1 to 3, now with "overt" auras and weight limits: items up to 10 pounds at Tier 1, 20 at Tier 2, none at Tier 3. The caster check for hidden auras stays.

**Done:** used word for word on this branch and `claude/temp-main`. Tier 0 is unchanged.

## 65. The spell choice screen (2026-12-30)

**Said (in the project chat):** "The level up/spot check screen for choosing spells shouldn't list each version of the spell, and instead simply say 'these spells '. Listing the spells is verbose and confusing".

**Done:** merged from `claude/project-thread-ba79lo` into this branch and `claude/temp-main`, with that thread's light levels on their own lines, each name in color.

**Open:** the author's look at the colors.

## 66. Fetch (2026-12-30)

**Said (in the project chat):** gave Snatch's and Plunder's text, and settled that Plunder takes one object in all: "One object is still pretty good as it allows you a look inside. So no, not one per creature".

**Done:** merged Fetch (Fetch, Snatch, Sleight of Space, Plunder) from `claude/project-thread-enrelj` into this branch and `claude/temp-main`. The messages in full are in that thread's notes.

## 67. Fetter (2026-12-30)

**Said (in the project chat), about Fetter:** "T3 should be one creature/object per rank. Make T1 a day. Otherwise looks good / Tethered object, the object should make the save using casters bonus and minimum dice. We could call it a light save or something similar to a light attack".

**Done:** merged Fetter (Tether, Fetter, Shackle, Unbreakable Bond) and the light save rule from `claude/project-thread-enrelj` into this branch and `claude/temp-main`. Warded Walls comes along only as a pending draft.

**Open:** whether a light save is 6 dice, asked in the project chat.

## 68. Warded Walls (2026-12-30)

**Said (in the project chat):** to "Is Warded Walls approved? Masonry and glasswork aren't defined as crafts yet, so I'd add both with it unless you object": "Yes to all / And approver fetter and your other changes regarding light saved attending and such".

**Done:** merged Warded Walls (Spirit Ward, Warded Walls, Warded Hall, Sanctum) and the crafts masonry and glasswork from `claude/project-thread-enrelj` into this branch and `claude/temp-main`. The light save stays at 6 dice, which settles entry 67's open question.

## 69. Personal auras (2026-12-30)

**Said (in the project chat):** "And approver fetter and your other changes regarding light saved attending and such".

**Done:** merged the Personal auras rule from `claude/project-thread-e86rnf` into this branch and `claude/temp-main`, with the Charisma saves it gives Grease and Oil Spill (held items), Improved Silence (attended objects), and Forced and Grand Transposition.

## 70. Recall (2026-12-30)

**Said (in the project chat):** each Tier's range, duration and who comes along, and "It should stun you. Travel clerics should get it".

**Done:** merged Recall (Step Back, Recall, Waypoint, Word of Recall) from `claude/project-thread-enrelj` into this branch and `claude/temp-main`, with the project chat's notes up to 21:57 UTC.

## 71. Oil Spill keeps one Dexterity save (2026-12-30)

**Said (in the project chat):** "Oil spill doesn't need a charisma save but one dexterity save … It would be charisma if we were creating the grease on the item, but the grease is created from points outside of the aura".

**Done:** merged the correction from `claude/project-thread-e86rnf` into this branch and `claude/temp-main`. It replaces Oil Spill's part of entry 69.

## 72. Recharge as an oil (2026-12-30)

**Said (in the project chat):** "Recharging a wall needs oil not a potion. How does a wall drink a potion?"

**Done:** merged from `claude/project-thread-enrelj` into this branch and `claude/temp-main`: Recharge comes as an oil as well as a potion, which still restores a creature's mana.

## 73. Wizards get craft spells (2026-12-30)

**Said (in the project chat), about Creation:** "Creation sounds like craft not arcana. We should indicate wizards get craft and arcana spells."

**Done:** merged from `claude/project-thread-enrelj` into this branch and `claude/temp-main`: a Wizard studies arcana and craft spells and casts them all with arcana. Creation itself is still being settled.

## 74. Sorcerers get craft spells (2026-12-30)

**Said (in the project chat), to "Should Sorcerers and the others get Creation?":** "Yes Sorcerers are cheaters. They can cast without craft as they just will stuff without actually understanding."

**Done:** merged from `claude/project-thread-enrelj` into this branch and `claude/temp-main`: Sorcerers and Bloodragers learn arcana and craft spells and cast them all with evocation.

## 75. Creation, and Sorcerers learn what Wizards can (2026-12-30)

**Said (in the project chat):**
- On Creation: "I don't want T3 to use additional weight for objects. That's a lot of weight. Let's just remove that bit and require an additional casting of the lower tier if they want to furnish".
- "Sorcerers can learn whatever wizards can. Yes wizards get craft ritual casting".
- On Unseen Servant: "No throw out that unseen helper spell. It's the wrong school and spirits aren't willingly going to be your maid. Calling creates creatures this spell seems to describes manifesting force which is a different school".

**Done:** merged from `claude/project-thread-enrelj` into this branch and `claude/temp-main`: Creation at Tiers 0 to 3 (craft, Artifice domain), the Sorcerer's spell list tied to the Wizard's, a Wizard's free Ritual Casting for every craft, and Unseen Servant out of the drafts. The project chat told Brett it took the rest of Creation as approved, and Brett raised nothing.

## 76. Wall of Force (2026-12-30)

**Said (in the project chat):** "Group description: Conjures a wall of force blocking passage. Ranged attacks should be double tier. +1 for 0, +2 for 1. Approved".

**Done:** merged from `claude/project-thread-enrelj` into this branch and `claude/temp-main`: Wall of Force at Tiers 0 to 3, and the rule for the dice a spell's own Strength rolls. Checked against the text Brett was shown.

**Open:** after the approval the project chat corrected its odds for two full tries in a turn (67% to 74% for the strongest foes) and asked whether the Strengths still suit Brett. If not, they change here.

## 77. Shape Stone and difficult terrain (2026-12-30)

**Said (in the project chat):**
- "This is circumstances focus as it is very specific. There should be a dex save to jump out … T1 Soften Earth (Close, 20' cubic square … This isnt a dimensional space like create pit and this no one is lifted out when the spell ends".
- "Difficult terrain is double movement. This spell is awesome. You forgot clerics, I'm sure there is an appropriate domain . Approved".

**Done:** merged from `claude/project-thread-enrelj` into this branch and `claude/temp-main`: Shape Stone at Tiers 0 to 3 (arcana, druidic, Earth domain), difficult terrain at double movement, and "Circumstance (Focus)" for the penalty to dodge and Wall of Force's ranged penalty. Checked against the text Brett was shown.

**Open:** no rule says what happens to a creature that cannot breathe, which Quicksand's last step needs.

## 78. Blink and ethereal (2026-12-30)

**Said (in the project chat):** Brett wrote the text of Flicker, Blink, Mass Blink and the Ethereal rules entry, quoted in full in entry 33 of `claude/project-thread-enrelj`'s log. "Do explain ethereal in spell descriptions" was read there as "Don't", and the project chat told Brett so.

**Done:** merged from `claude/project-thread-enrelj` into this branch and `claude/temp-main`: Blink at Tiers 0 to 3 (arcana, woodwind, Travel domain), the Ethereal entry, and `no_scroll` for a version with no Scroll. Checked against Brett's text and the Phase Brett was shown. It was the last of the 16 draft series.

**Open:** a spirit's limitations, spells other than force against an ethereal creature, acting while ethereal, two ethereal creatures, and enchanted walls are with Brett in the project chat.

## 79. Summon Mount (2026-12-30)

**Said (in the project chat):** Brett wrote all four Tiers, quoted in full in entry 35 of `claude/project-thread-enrelj`'s log.

**Done:** merged from `claude/project-thread-enrelj` into this branch and `claude/temp-main`: Summon Mount at Tiers 0 to 3 (arcana, druidic, Travel and Nature domains), and Bloodragers picking single spell versions instead of whole groups, on the server and in the app. Checked against Brett's text.

**Open:** which spirit table "a passing nature spirit" means.

## 80. Timely Inspiration (2026-12-30)

**Said (in the project chat):** Brett wrote Tier 2, and set the bonus by Tier, its use after the roll and what each Tier adds: quoted in full in entry 36 of `claude/project-thread-enrelj`'s log. "Don't give this to clerics. This is just bards".

**Done:** merged from `claude/project-thread-enrelj` into this branch and `claude/temp-main`: Timely Inspiration at Tiers 0 to 3 for brass, dance and singing, with no domain and no Scroll. Checked against Brett's text and the text Brett was shown.

**Open:** the app offers the aid only before an attack is rolled, and leaves the Morale bonus and penalty to the Game Master ([open_items.md](../open_items.md)).

## 81. Trailsense and Trackless Step (2026-12-30)

**Said (in the project chat):** Brett wrote Trailsense's Tiers 0, 2 and 3 and Trackless Step ("You leave no trail on natural ground and cannot be directly tracked by spells or mundane methods …"), quoted in full in entry 37 of `claude/project-thread-enrelj`'s log.

**Done:** merged from `claude/project-thread-enrelj` into this branch and `claude/temp-main`: Trailsense at Tiers 0 to 3 (arcana, druidic, Nature domain), and Trackless Step for Druids at class level 2, which Rangers inherit. Checked against Brett's text. `claude/temp-main` also holds another session's draft of the creation tutorial, which stays.

## 82. Suffocation, ethereal and difficult terrain (2026-12-30)

**Said (in the project chat):** "should Summon Mount say wild animal spirit, and are my five ethereal suggestions and the suffocation rule approved?" "Yes". "Note hampered and difficult terrain should stack meaning quarter movement".

**Done:** merged from `claude/project-thread-enrelj` into this branch and `claude/temp-main`: the Suffocation rule, the five additions to Ethereal, a quarter of the speed for a hampered creature in difficult terrain, and wild animal spirits in Summon Mount. Checked against the suggestions Brett was shown. This settles the open points of entries 77, 78 and 79.

**Open:** Web, the last spell group.

## 83. Web, the last spell group (2026-12-31)

**Said (in the project chat):** "Cunning is perfect, and trickery as well actually. Web is approved. Let's keep ethereal unaffected by web and grease, but mind effecting still affects it. That would be interesting having that tag actually be beneficial."

**Done:** merged from `claude/project-thread-enrelj` into this branch and `claude/temp-main`: Web at Tiers 0 to 3 (arcana, druidic, Cunning and Trickery domains), a mind-affecting tag on every enchantment spell, and its use in Ethereal. The project chat's notes were refreshed. Every spell group now has Tiers 0 to 3, a description and an icon; the check of the whole catalog follows.

## 84. The whole catalog checked for the next version (2026-12-31)

**Asked (by the project chat, for Brett's goal of finishing the spells):** check every group on `claude/temp-main` for Tiers 0 to 3, a description, an icon and effects that follow the rules, and say whether the branch is ready for `main`.

**Done:** all 97 groups have Tiers 0 to 3, a description and an icon. The report, `spells/catalog_check.md` in the project's files, lists nine wording and data fixes and six group descriptions, none of which changes what a spell does, and nine questions for Brett with the full spell text. Nothing was changed.

**Open:** the nine questions, and leave to make the fixes.

## 85. The nine wording and data fixes (2026-12-31)

**Asked (by the project chat, which told Brett and said he can reverse any of them):** make the nine fixes from entry 84 that don't change what a spell does, and put them on `claude/temp-main`. Hold the six group descriptions and the nine questions for Brett's answers.

**Done:**
- "One creature", "single target" and "target foe" read "target creature".
- Save types, durations, casting times and "you can see" are out of the version texts. The save each spell uses is still in its data. Improved Silence keeps the Charisma save of an attended object's owner, which differs from its own.
- Blind, Clouded Sight, Blinding Flash and Starburst name the current conditions (blinded, clouded vision).
- Gag no longer explains what silenced means.
- Harm and Trivial Restoration no longer list damage they never deal or restore.
- Restoration and Faint Rending Chord are instant; the other Rending Chords last as long as concentration.
- Languages has its own icon (`whisper.png`).

**Open:** the nine questions and six group descriptions; whether the Test Scene goes.

## 86. Six group descriptions, and what is left before the branch closes (2026-12-31)

**Said (in the project chat):** "You are not merging anything into main. Do not worry about merging into main. Just worry about when we have completed our task and can close out our current branch. Stop asking about the Test Scene. It concerns topics outside the scope of this task / Silence: Smother sound, and make casting more difficult / otherwise your descriptions are good"

**Done:**
- New group descriptions for Blind, Silence (the author's text), Muffle, Dimensional Space, Latchwork and Expeditious Excavation.
- All ten branches of this project's threads compared with `claude/temp-main`. Only `claude/project-thread-8stsn1` had something missing, the last two entries of its notes; they are merged. The notes of `hyr79n` and `y7ug8k` were already there in full.

**Open:** the nine questions of entry 84. Merging into `main` and the Test Scene are outside this task.

## 87. Answers to the nine questions (2026-12-31)

**Said (in the project chat):**
1. "Trivial Fear and Faint jingle grant very minor penalties. They don't prevent certain actions like reactions. Making them last 1 round would make them next to worthless. Do you think these spells would be equivelent to the other spells if they only lasted one round? Is there any spells you think should be increased to ranks per turn"
2. "Yes they should be -1 for T1 and T0 for penalties to a skill or save. Only specific uses can be double. That being said we should make sure the spell remains a step up from t0. Light Descriptor is narrow enough for double tier"
3. "Hmm.. It requires the course of action is reasonable, which means they aren't being compelled but rather convinced. The spell is helping things along by muddying the mind but it is still doing this action freely"
4. "Yes" (Healing Word has no Scroll)
5. "There is no mechanic difference between bright and magically illuminated for sight, so there is no reason or benefit to grant magically illuminated here. Make it just bright"
6. "Hmm. If a domain mentions it then it shouldn't be invocation. Otherwise what is the point of granting it through a domain?Please correct the rules so wizards require arcana or craft to be mentioned"
7. "yes to both."
8. "Save"
9. "can't rise as undead or be brought back to life. And is super evil. this part was mostly added so that players have a reason not to use this spell"

"Yup no healing ethreal allies. / I don't know if I am happy with the values. I am very curious. Let's approve them and if I need to revisit later i will. WHen I say revisit I do not mean in this thread" (Wall of Force's Strengths)

**Done:**
- 2: Trivial Charm -1 Circumstance, Lesser Jingle -1, Guarded Sight +4, Mass Guarded Sight +6.
- 3: Standard Charm lays charmed.
- 4: Healing Word has no Scroll, and none turns up in a bard's loot.
- 5: Basic and Improved Scry show Bright.
- 6: a spell that names no skill no longer counts as Arcana. Twelve that relied on that now name Arcana (Message, Create Pit, Low Light Vision, Benign Transposition, Blind, Expeditious Retreat, Blindspot, Scry, Confusion, Latchwork, Distract, Dazzle). Divine Favor names none, so only War clerics learn it. No creature in `data/` loses a spell.
- 7: Message and Surface Thoughts are mind-affecting.
- 8: Disguise is seen through with an Intelligence save at every Tier.
- 9: *Destroyed Soul* is a glossary term, shown beside the Death Knell spells.
- 1: Trivial Fear and Faint Jingle stay at rank turns.

**Open:** whether Stiffen goes to rank turns; what makes Lesser Jingle a step up now that it is also -1 (it lasts longer); Spiritual Weapon, which lists Invocation and the War domain; Confusion, which had a domain and no skill and was kept as Arcana.

## 88. Spiritual Weapon without Invocation, Stiffen, and Scry in Magical Darkness (2026-12-31)

**Said (in the project chat):** answering "should Stiffen last rank turns", "is the Jingle ladder approved, with Intelligence saves at Tier 1 and concentration checks at Tier 2" and "should Wizards and Sorcerers keep Confusion": "Shit. Make sure Scry does not make magically dark places illuminated. / 1. Good / 2. Intelligence saves are rare and softening someone up for an illusion is pretty weak compared to softening them up for a debilitating spell. Adding them isn't a big step up. Rank rounds to rank minutes for an offensive spell also is very minor as it is unlikely combat will last much longer then rounds/rank. I am wondering if this spell is worth it at any rank." Then: "I mean magical darkness, not magically dark"

**Done:**
- Spiritual Weapon no longer lists Invocation, by the answer to question 6 in entry 87. A spell with a domain may never list Invocation; the catalog refuses it, and abilities_design.md says why. Such a spell is still cast with Invocation, from an item too (a Scroll of Spiritual Weapon).
- Stiffen lasts rank turns. A fumble also stuns, for 1 turn; the target stays hampered, so a fumble is never milder than a failure.
- Lesser, Basic and Improved Scry: "Magical Darkness still looks dark."

**Open:**
- Whether Jingle stays. The Fey Host in the campaign knows it, and the minstrel bard's spell loadout can draw it.
- Whether Wizards and Sorcerers keep Confusion (it names Arcana for now).
- Light of Tiers 0 to 2 raises the light level by 1 to 3 steps, which read literally lifts Magical Darkness. Reported, not changed.

## 89. The light rule, Confusion, and what a reaction covers (2026-12-31)

**Said (in the project chat):** "(A) why not reactions and all saves. I think a save is a reaction though so that might be redundant. Is it redundant? We could make them all  bonus actions thus justifying T0 being a single round. Actually....it is weak enough where removing the save wouldn't be terrible. T0 no save. T1 successful save lasts 1 turn, otherwise rank/turns / Wizards and Sorcerers should keep confusion. / I don't think I answered your stiffen question. Please reask itwith context. / Yes to light change"

**Done:**
- *Light Level* in the glossary: "Only an effect of Tier 3 or higher can create, lighten or darken Magical Darkness or Magical Illumination." It covers both levels, so the two sentences that only spoke of creating them are gone. Brilliant Light and Pitch Darkness are Tier 3 and work as before.
- Confusion stays on Arcana.
- Looked up for Jingle: a save is a Free Action, not a reaction, so "reactions and all saves" is not redundant. The jingled condition is only shown; the app applies no penalty for it.

**Open:** Stiffen is at rank turns on the branch, but the author does not count it as answered. Jingle is being reworked as a bonus action, with no save at Tier 0 and a made save shortening it to 1 turn at Tier 1.

## 90. Stiffen and Seize Up; how strong Grand Jingle is (2026-12-31)

**Said (in the project chat):** "Make T3 jingle a main action and allow them to make a save as a full round action to end it. Good Catch on that. How about it's power now? Still too much? / If we are adjusting T0 then we need to do T1 too / T0 Stiffen (rank turns): Target creature makes a save or is hampered; on a fumble it is also stunned for 1 turn. / T1 Seize Up (rank turns): Target creature makes a save or is paralyzed for one round and hampered for the remaining duration. A creature with a Wisdom higher than 10 is stunned on a failed save." Then: "Uhh.. maybe clarify it is stunned for 1 round instead of paralyzed for 1 round"

**Done:**
- Stiffen stands as entry 88 left it. Seize Up lasts rank turns, with the author's text and clarification: paralyzed, or stunned for a Wisdom above 10, for one round, and hampered for the rest. A made save now does nothing; it used to hamper a creature with a Wisdom above 10.
- Grand Jingle simulated beside Improved Fear, Overwhelming Grief and Deadly Cloud (`spells/grand_jingle_power.md` in the project's files). It is still too strong: one Main Action nearly always kills lower-tier enemies anywhere in Long range. Suggested: it deals damage only while the caster concentrates.

**Open:** Jingle, all four Tiers; nothing of it has changed yet.

## 91. Jingle, all four Tiers (2026-12-31)

**Said (in the project chat):** "They only have to end it once, not once per turn." Then, told that the tune's own penalty applied to the save that ends it: "Lol. It gives a penalty to saves including it's own. That is funny. Yes they shouldn't be affected by the spell for the save / Is that good now?" Then: "How are you calculating damage. This spell should be less damage then purely offensive spells of the same tier"

**Done:**
- Simulated with the ending save free of the -3: a same-tier enemy ends the tune in 1.3 tries (77% each), one a Tier lower in 3.2 (31%). No concentration needed. One success had always ended it for good; the penalty was what made that rare.
- Damage lowered from a quarter of the attribute + Tier + Competency (12 for the caster tested, a storm's damage per turn) to Bonus Damage, Tier + Competency (6). The coordinator settled the amount to fit the author's rule and told the author the numbers.
- The catalog: Faint (bonus action, 1 turn, no save), Lesser (bonus action, rank turns, 1 turn on a made save), Steady (every enemy in Close range, -2, concentration checks), Grand (Main Action, every enemy in Long range, -3, damage each turn, a Full Turn save to end it).
- The app now applies the penalty to saves, shortens a made save to 1 turn, rolls Grand's save each turn and deals its damage, and leaves the -3 out of the save that ends it. The penalty to reactions and concentration checks is shown, not applied.
- The project chat's notes to 01:26 UTC taken in (1d7ca68).

**Open:** the author may still want another damage amount. Blur's partial concealment is not laid by a cast in Combat, only by its Potion out of it; seen on the way, not changed.

## 92. Shaking off the lower Jingles; what spell damage adds up to (2026-12-31)

**Said (in the project chat):** "That means spell damage is either no casting mod, quarter casting mod, or half casting mod. Correct? Otherwise the bonus are added the same?" Then: "Let's also allow lower tier versions to be shrugged of in the same manner"

**Done:**
- Lesser and Steady Jingle can be ended with a Full Turn save free of the tune's penalty, as Grand Jingle can. The sentence stands in Lesser Jingle; the others take it over through "As". Faint Jingle lasts 1 turn and has no such save.
- Answered: yes, for spells on the default formula. Successes count only where the damage comes from the casting roll, not in damage dealt each turn or by a splash. Off the formula: Harm, Call of Kali Ma, Surgery, Create Pit's fall. Mockery adds the whole skill bonus; Rending Chord adds +0/+2/+4/+6, which the app does not add yet.

**Open:** Terrifying Phantasm says it inflicts emotional damage and names no amount.

## 93. Damage for Terrifying Phantasm and Greater Illusion; one damage rule asked for (2026-12-31)

**Said (in the project chat):** "+1 drums should affect the damage for all spells. What else is mockery adding? Morale? The rules for it should be the same for others" Then: "Yes to phantasm and illusion suggested changes"

**Done:**
- Terrifying Phantasm deals Quarter damage on a failed save. Each later turn the caster concentrates, whoever still believes it takes Lingering damage (a quarter + Tier + Competency). A fumble stuns and is believed too, so the damage goes on.
- Greater Illusion's attack is now a channel the app rolls: a spell attack for Quarter force damage at one creature; the illusion stays where it is.
- Answered on Mockery: it adds the instrument's bonus, not Morale. The book already counts every bonus on the casting roll for every spell; the app counts only Competency and Tier for the others. A spell's Tier and an instrument are both Guidance, so by the book they do not stack.

**Open (with the author):** whether Tier and an instrument stack, whether Morale and Circumstance count, whether Petty Mockery keeps 2 per ace, and whether weapons follow the same rule in the app. The shared damage rule is unchanged until then.

## 94. One damage rule, items above your tier, stronger afflictions (2026-12-31)

**Said (in the project chat):** "Why don't we remove spell tier instead so the drums always help" Then, asked whether Tier stays in the damage: "I don't know. If tier grants a bonus to damage then that should probably be typed damage right? / Tier 1 and 3 should never deal the same damage as the higher tier will either increase duration, step up attribute, or increase number of targets" Then: "1. Yes / 2. Take it a step further and prevent them from using higher tier items / 3. Why not just say all bonuses? Specifying which bonuses is just confusing / 4. Poison from weapons adds damage plus something, so spell afflictions should at minimum be equal to the damage they would otherwise do" Then: "Make afflictions do double tier plus whatever damage would be. I think that's about par with bite attacks and poisoned blades / Everything higher tier is banned and does not function. May cause damage trying to weld at DM descrition"

**Decided:**
- The spell's Tier adds nothing to the casting roll or the damage.
- Damage counts all the bonuses on the casting roll: Competency, the caster's Inherent, items, Morale, Circumstance, penalties, and what the Game Master sets on the roll. Lingering and Bonus Damage too. Petty Mockery follows it and no longer counts 2 per ace.
- No item of a higher Tier than its user works, of any kind.
- A spell's affliction has a potency of the damage the spell would deal + double the spell's Tier.

**Done:**
- The roll and the damage read one list (`casting_bonuses`), so they cannot differ. An instrument's bonus now reaches the casting roll in Combat as well; before, only Mockery's damage counted it.
- A spell attack's damage also counts a flat-footed, helpless or held target's bonus, as part of the roll. Spiritual Weapon keeps its +N on the strike and in its damage, as the weapon's own bonus; vines get none.
- Items above the user's Tier cannot be equipped, count as not equipped if they are, and are refused when used. Read as covering potions and scrolls too.
- Nobody's gear was changed. What stops working in the campaign: Lysander's +3 Heart Seeker Arrows (Tier 3, he is Tier 2), Witch-Doctor Guliyet's Scroll of Spiritual Weapon and Potion of Heal (Tier 2, Guliyet is Tier 1). The app does not track what an arrow does, so the arrows are for the table to refuse.
- Simulated, a same-tier caster and enemy, half-attribute spell with a save, average damage before, after with no item, after with a matching item: Tier 1 14/12/15, Tier 2 16/14/18, Tier 3 26/23/29. Chance to save: 6/16/6%, 3/21/3%, 0/4/0%. Grand Jingle 6, 6, 9; a storm's lingering 12, 12, 15.
- First dose of poison, a cloud before and after with no item: Tier 1 11/10, Tier 2 14/14, Tier 3 25/23. A spider's bite gives about 12, 14, 15 and a poisoned blade with no plus about 17, 20, 21.

**Open:** weapons count Competency and the weapon's plus in the app, not Inherent, Morale or Circumstance, though the book says all bonuses. Call of Kali Ma keeps its own formula with Tier, and Rending Chord's +0/+2/+4/+6 is still not added.

## 95. Save chances for enemies, bosses and player characters (2026-12-31)

**Said (in the project chat):** "4% chance for tier 3 creature to save sounds wrong. I'm very dubious about your math. This is average between aligned and opposed? I don't think the average of those is helpful. T3 should be assumed to have at least +1 cloak and potentially a +3" Then: "Let's be clear. I don't care about townfolk. I only care about average enemies, boss enemies, and player characters"

**Decided:** balance numbers cover only average enemies, boss enemies and player characters, each shown apart, with aligned and opposed saves apart. Tier 3 is assumed to have a +1 to +3 cloak.

**Done:** worked out exactly, no code changed. The save chances and affliction figures in entry 94 averaged aligned and opposed saves, included townsfolk and gave nobody a cloak; these replace the save chances. Current rule, aligned / opposed:
- Average Tier 2 enemies save 44/15% against Stumpy, 28/6% against Cottonballs with the +1 Drums, 56/26% against Lysander. Bosses 52/15, 33/6, 62/26.
- Average Tier 3 enemies with a +1 cloak save 93/80, 89/71, 96/84; bosses 83/73, 76/64, 87/78.
- The party (Tier 2, its own gear) saves 64–74 / 59–73% against average Tier 1 casters, 13–25 / 4–13% against average Tier 2 casters, and almost never against Tier 3 casters.
- Nothing is tagged as a boss: the fort's leaders and the named figures of the Witch-Doctor's dream were used. No Tier 2 boss casts, and there is no Tier 1 or Tier 3 player character, so those were built.

**Open (with the author):** whether a casting item should stop raising the target's save number. Recommended only together with cloaks no longer raising the caster's number: a +2 item then takes average Tier 2 enemies from 44% to 31% instead of 15%, and equal gear stays near today's result.

## 96. Potions above your tier, and weapon damage counts all bonuses (2026-12-31)

**Said (in the project chat):** On how items affect saves: "Right now the only characters with casting items are bards. We will see if they become common. I think wizards and sorcerers might get a bonded item granting it. Maybe clerics too. They will have to give something up for it" Then, on whether a low-tier character may drink a higher-tier potion, whether weapon damage in the app counts all bonuses, and whether it is fine that the Tier 2 party almost never saves against Tier 3 casters: "1. Yes. The magic toxicity should be severe / 2. Yes / 3. Yeah, T3 should be crazy dangerous and hard"

**Decided:**
- A potion above its drinker's Tier works, with severe magic toxicity. Scrolls and everything else stay banned.
- Weapon damage counts every bonus on the attack roll.
- Saves against Tier 3 casters stay as they are. How items and cloaks affect the other side's roll stays too, until the bonded item is designed.

**Done:**
- Potions are exempt from the ban. The older rule for a drinker below the potion's Tier still stood and was kept: the potion's own toxicity is doubled. A Potion of Heal gives a Tier 1 drinker 22 at Tier 2 (16 to a Tier 2 drinker) and 31 at Tier 3.
- That is lethal from nothing to a Tier 1 drinker with Charisma 11 or less (Tier 2 potion) or 15 or less (Tier 3), as death comes at twice the threshold.
- Weapon damage now adds the Inherent bonus, Conditions, the target being flat-footed, unaware, helpless or held, and the Game Master's Circumstance to the Competency and the weapon's plus. The damage card names each. A throw at an object counts its roll's bonuses.
- Every weapon hit deals 1, 2 or 3 more by the attacker's Tier, and 1 more against a target that does not defend. Bleeding and weapon poison rise with it.

**Open (with the author):** whether the doubled toxicity should be able to kill a Tier 1 drinker outright.

## 97. Potions add half as much toxicity of their own (2026-12-31)

**Said (in the project chat):** On a Tier 1 character dying of a Tier 2 potion: "That's too much toxicity. We need to revisit these rules. Yes too high should kill but too high should be at least 2 steps" On the proposal that a potion costs only the higher of its own and its spell's toxicity: "Nope. Absolutely not. Spells are always better and potions always add their toxicity to spell toxicity" On no doubling one tier above: "Nope" On a potion one tier above never killing: "That's not a rule but a goal" Then, offered (A) halving the potion's own toxicity or (B) death at three times the limit: "(A) / Please include tier 0 creatures. I'm curious how NPCs townfolk are affected"

**Decided:** a potion always adds its own toxicity to its spell's, and its own is doubled for a drinker below its tier. Its own is halved, from 2/4/6/8 to 1/2/3/4 at Tiers 0 to 3. That a potion one tier up should not kill by itself is a goal for the numbers, never an exception in the rules. For this question townsfolk count.

**Done:**
- Built for potions and oils at every Tier (5 and 6 at Tiers 4 and 5). The least a reducer can bring the potion's own part to is about half: 1/1/1/2/2/3.
- One Potion of Heal of Tier 0/1/2/3 now gives a Tier 0 drinker 3/9/16/23, a Tier 1 drinker 3/7/16/23, a Tier 2 drinker 3/7/13/23.
- The author was first told a Tier 3 drinker took 25 from a Tier 3 potion; it was 23, and is 19 now.
- Of the campaign's 14 ordinary Tier 0 people (Charisma 10 to 15), a Tier 1 Potion of Heal takes all over their limit and kills none; a Tier 2 one kills all. Of the 17 other Tier 0 humanoids (mostly goblins, kobolds and orcs, Charisma 4 to 16), a Tier 1 one kills 12.

**Open (with the author):** whether death uses Charisma before toxicity's own damage, and whether it comes at twice the limit or only above it.

## 98. Toxicity limit (1 + tier) × Charisma, potions back to their old amounts (2026-12-31)

**Said (in the project chat):** On a Tier 0 townsperson with Charisma 9 having a limit of 4.5 and dying at 9: "Huh. 4.5 and dies at 9. huh? That's way too low" On giving Tier 0 the same limit as Tier 1: "Naw. / Toxicity is charisma and increase at each tier up / (1+tier) * Charisma" On whether the death limit should ignore the Charisma damage toxicity causes: "Absolutely not" On the potions' amounts: "Put old amounts back in and show me some numbers from townfolk, and PCs of each tier up to 3" Then: "Give me non heal potions too"

**Decided:**
- The toxicity threshold is (1 + tier) × Charisma; Tier 0 counts as 0 here, not 0.5. Death stays at twice the threshold, and toxicity's Charisma damage keeps lowering both.
- Potions and oils add 2/4/6/8 of their own again (entry 97's halving is undone), doubled for a drinker below their tier, plus their spell's.

**Done:**
- Built in the config, the server, the sheet's math and the rules. The old question whether Charisma alone was meant is closed.
- One Potion of Heal from nothing: a Tier 1 potion takes most of the 14 ordinary Tier 0 people over their limit and kills none; a Tier 2 one kills 13 of them. No player character of Tier 1 to 3 dies of one potion up to Tier 3, by the Charisma each would have at that Tier.

**Open (with the author):** a potion two tiers up no longer kills most Tier 1 drinkers (31 against a death limit of 4 × Charisma), though "too high should be at least 2 steps" was the goal.

## 99. Toxicity approved (2026-12-31)

**Said (in the project chat):** On a Tier 1 character surviving one Tier 3 healing potion, with the full numbers for townsfolk and player characters: "Yes / This looks good"

**Decided:** the toxicity limit and the potions' amounts of entry 98 stand. That entry's open question is settled: the survival is fine.

**Left for later:** heavy testing of all poison rules, and the bonded item that may give Wizards, Sorcerers and maybe Clerics a casting item, with how items and cloaks then affect saves.

## 100. Bloodrager spells progress as the Arcane Trickster's (2026-12-31)

**Said (in the project chat):** "Bloodragers follow the rules for arcane Trickster for spell progression. I think 3 is as high as they will go but that is beyond what we will code anytime soon"

**Found:** a Bloodrager knew a fixed number of spells: 3/4/5 of Tier 0 and 1 of Tier 1 at levels 3/4/5, then 6 and 2 at level 6, and never one of Tier 2. The Arcane Trickster spends points and opens Tier 2 at level 6. The server also never gave a Bloodrager the spells it picked.

**Done:**
- A Bloodrager spends points from level 3 at the Arcane Trickster's costs, holds to Tier 1 before level 6, and gets the spells it picks.
- Its budget is 2 × level + 6: the Arcane Trickster's Intelligence ÷ 4 + 2 × level + 2 at an Intelligence of 16 to 19. My reading: a Spontaneous Caster's points use no attribute, as for the Sorcerer and Bard.
- It stays a Spontaneous Caster of arcana and craft spells with evocation: no lower versions needed, no Mage Hand required, no advanced spells.
- No Character or Creature in the campaign is a Bloodrager. No Class counts spells by Tier (`tiered_count`) any more; its code is still there.

**Open (with the author):** whether the points should use Charisma ÷ 4 instead of the fixed 4. The Tier 3 ceiling is not built: by the Arcane Trickster's rule, Tier 3 opens at level 8 and Tier 4 at level 16.

## 101. Bloodragers share only the levels a Tier opens at (2026-12-31)

**Said (in the project chat):** "Wait let me be more clear. Bloodragers and arcane Tricksters get the next tier of spells at the same rate. They follow different rules for number of spells as one is spontaneous and the other prepared" Then: "Look man. Our characters are level 4 and we don't have any bloodragers yet. What happens at 6 isn't of concern in this thread, and we don't need to hammer out the specifics for bloodragers."

**Decided:** Bloodragers open new Tiers at the same levels as Arcane Tricksters and keep their own number of spells, for whenever it is built. Entry 100's points are undone and its open questions dropped.

**Done:** the Bloodrager's own table is back as it was. It still gets the spells it picks, and its pick list no longer offers Divine Favor and Spiritual Weapon, which name no skill and are a Cleric's alone.

## 102. The leftover list (2026-12-31)

**Said (in the project chat), to seven leftovers:** "1. Sure / 2. Yes there isn't a save to resist increases to affliction potency including initial dose / 3. Yes / 4. This is an activsted ability it has? That sounds like evocation to me, unless you have a better skill / 5. Bleeding is an affliction so it follows the same rules as other afflictions / 6. Sounds like the spell needs to be revised. Let's review it / 7. Yes"

**Done:**
- 1: Fear's group description is "Fill creatures with fear."
- 2: Poison Bite is "The bite inflicts the creature's poison." and Ghoul Fever "The bite inflicts ghoul fever."; neither names a save any more.
- 3: Resonance (elemental) is "Creating fire, cold and electricity, and drawing mist from the air. It can move air and water, but not make them."
- 5: only a spell's strike causes bleeding: Spiritual Weapon at every Tier, Strangling Vines and Poisonous Vines. Its potency is now the strike's damage before the target's reductions + twice the spell's Tier, as Poisonous Vines' sleep venom is. It was the damage left after them. A strike that deals no damage still causes none.

**Not changed:**
- 4: the Cloaker's darkvision is not activated: it is a racial trait, always on, and the Cloaker has no Evocation.
- 6: Rending Chord's rules, numbers and a proposed revision went to the author. Its +0/+2/+4/+6 were a Claude session's draft.
- 7: saves on entering a spell's area go to a separate thread.

**Open (with the author):**
- Rending Chord's revision, and how far the Cloaker sees.
- Against 2: the save against Poisonous Vapors, Poisonous Cloud, Deadly Cloud and Great Web lowers the potency their poison starts at (entry 41), and Sneak Attack's extra bleeding allows a Constitution save.

## 103. Cloaker darkvision; Rending Chord once per cast (2026-12-31)

**Said (in the project chat):** "Yeah make cloaker 60' / I don't think ending chord should do damage each turn and should follow similar pattern to other spells"

**Decided:** the Cloaker's darkvision reaches a flat 60 feet, whatever the glossary's 5 feet per rank. Rending Chord deals its damage once per cast.

**Done:** the trait says "You have darkvision out to 60 feet."; the Cloaker is the only race with it. The app shows the text and works out no sight from it. A new Rending Chord draft, not built, went to the author: the elemental spells' ladder, without damage on later turns, and with the hearing conditions (ringing ears, muffled hearing, deafened) as its own effect.

**Open (with the author):** the Rending Chord draft; entry 102's questions on the save against a spell's first dose of poison, and on Sneak Attack's bleeding.

## 104. No save lowers a spell's poison; Sneak Attack's bleeding; armor and afflictions (2026-12-31)

**Said (in the project chat):** "1. Yes / 2. Yes / 3. Yes // Now I want to talk about armor and afflictions. Armor normally reduces affliction potency as potency is based on damage. Cloud kill though wouldn't be affected by armor. So it really depends on the spell"

**Decided:** 1: the poison clouds and Great Web lose the save that lowered their first dose. 2: Sneak Attack's extra bleeding has no save; the slowed movement keeps its Constitution save. (3 is another thread's: saves in a spell's area.)

**Done:** this replaces the save part of entry 41.
- Poisonous Vapors, Poisonous Cloud and Deadly Cloud ask for no save. The first dose is the damage + double the Tier + all the caster's successes; later doses are as before.
- Great Web keeps its Dexterity save against being held or pinned, and it no longer lowers the spider venom.
- Bonuses on saves against poison count on the poison's own saves only.
- Sneak Attack's text gives the Constitution save to the decreased speed alone. The app doesn't run either effect.

**Open (with the author):** which afflictions armor lowers, spell by spell. A list went to him; nothing is changed yet.

## 105. Rending Chord bleeds; Force typically doesn't (2026-12-31)

**Said (in the project chat):** "Rending chord needs a damage type. Slashing is probably appropriate and that means it would inflict bleeding / Force effects typically don't inflict bleeding", then "Keep the hearing effects".

**Decided:** Rending Chord deals slashing damage, causes bleeding and keeps its hearing effects.

**Open (with the author):** the revised Rending Chord draft, not built. Spiritual Weapon deals force damage and causes bleeding today, the only Force effect that does; I recommend it stops.

## 106. Armor lowers damage, never potency (2026-12-31)

**Said (in the project chat), to the armor and affliction list:** "1. Perfect / 2. Yes / 3. Yes. Armor doesn't reduce potency, it reduces damage. If potency is based on damage then armor only indirectly reduces it not directly"

**Decided:**
- 1: an affliction that enters through the wound takes its potency from the damage dealt, after armor; one that gets in another way is not touched by armor. Poisonous Vines' sleep venom counts as a wound; Great Web's spider venom doesn't.
- 2: Spiritual Weapon stops causing bleeding: no force effect does.
- 3: the +10 per point of sneak damage (Sneak Attack, Precise Poisoner) counts in full if the hit deals any damage.

**Done:** Strangling Vines' and Poisonous Vines' bleeding and venom start from the damage dealt + double the Tier. This replaces entry 102's "before the target's reductions". A force hit causes no bleeding. The rule is in conditions_design.md → Afflictions. Sneak damage's +10s are written there only: the app doesn't run them.

**Open (with the author):** the revised Rending Chord draft (entry 105).

## 107. Rending Chord approved (2026-12-31)

**Said (in the project chat), to the revised draft:** "Yes to rending chord"

**Done:** built as drafted. Slashing damage once per cast, on the elemental spells' ladder.
- Tier 0 strikes one creature; Tier 1 strikes one and splashes those around it.
- Tier 2 is a 10-foot radius: ringing ears on a failed save, muffled hearing on a fumble.
- Tier 3 is a 20-foot radius on enemies only: deafened on a failed save, muffled hearing on a made one. The hearing effects last rank turns.
- Gone: repeating it each turn, and its Durability Damage. No spell places its area again by channel any more, so that code is removed.

New rule: a spell that deals bludgeoning, slashing or piercing damage causes bleeding, at the damage dealt after armor + double the Tier. Rending Chord is the only spell it adds bleeding to; the vines' strikes already bled.

**Picked by the project chat's Claude, not by the author:** Rending Chord's damage threshold is 5, a slashing weapon's. The draft named none, and at 0 most of its damage would have been major. The vines' strikes keep their 0.

## 108. Call of Kali Ma is no longer Invocation (2026-12-31)

**Said (in the project chat):** "Kali Ma shouldn't be invocation but should have one or more domains". Before it, on its damage: "T0 doing major damage is already very strong. I don't normally want t0 to do any but the evil and restricted aspects is why I allow this exception. / Compare the spell to the other paralysis apell" (the comparison is with the thread "Rate damaging spells by power").

**Done:** Call of Kali Ma lists Restricted Magic alone, at every Tier. No class learns it until it has a domain, and Clerics can't draw it as a ritual through Sacred Rites. No creature or character had picked it.

**Open (with the author):** which domains. The list of domains and their spells went to him, with Death recommended and Ruin as a second.

## 109. Wording of later saves (2026-12-31)

**Said (in the project chat):** "Let's adjust the wording of some spells / Saves are always beginning of round, but some saves take up a full round action to save. Essentially they lose their turn regardless. Kali ma is one of those spells". Earlier, on Kali Ma, built by another thread in v0.239: "Actually instead of moving it to the end of turn keep it where it is and just make the paralysis last till next turn on a failed save but remain for the turn on success".

**Done:** nothing changed. A list of every spell with a later save, a general rule, new text and what the app needs went to the author for review.

**Open (with the author):**
- Which later saves are free and which take a Full Round Action. Recommended: Call and Wrath of Kali Ma, Paralyze and Lesser Paralyze take one. Hideous Laughter, Overwhelming Grief and Grip of Kali Ma could go either way.
- Moving the end-of-turn saves (webs, Entangle, Quicksand, Contagious Laughter's spread) to the beginning of the turn.
- One save a turn or one a round for Tier 3 creatures. Recommended: one a turn, as now.
- Entry 108's domains, and whether Harm should lose Invocation too.

## 110. Call of Kali Ma in the Death domain (2026-12-31)

**Said (in the project chat):** "I mean death is an obvious choice. Maybe other ones are good too"

**Done:** Call of Kali Ma has the domain Death, so a Cleric of Death can pick it.

**Open (with the author):** more domains for it; Ruin and Vengeance were suggested.

## 111. Death and Ruin; Harm keeps Invocation (2026-12-31)

**Said (in the project chat):** "(1)Yeah death and ruin / (2)No, that's a classic cleric spell"

**Done:** Call of Kali Ma has the domains Death and Ruin, and not Vengeance. Harm keeps Invocation beside Restricted Magic. This closes the domain questions of entries 108 to 110.

**Open:** the later saves of entry 109.

## 112. Fire damage is always +1 (2026-12-31)

**Said (in the project chat):** "1. All fire damage is always +1 / 2. I think you should move the shock from cold spells and move them into the cold damage type, so all cold damage inflicts shock. Make it 1/4 the damage though. How does that change things"

**Done (point 1):** Fire's +1 was only for hits, splashes and made saves. It now goes on all fire damage. New: Burning (Burning 3 deals 4), each later turn in Rain of Fire, and a throw of Alchemist's fire at an object. The Damage Type mechanic `damage_per_hit` is now `damage_bonus`, and Apply Damage no longer asks whether the damage was a hit.

**Read this way, not said:** the 1 is added after reductions, so fire damage reduced to 0 still deals 1. Hits by fire spells already worked so; burning areas and the fire part of a Flaming weapon now do too. A 0 the DM types for a Flaming weapon's fire deals none.

**Also:** a Flaming weapon's damage card showed the Bleeding it takes off 1 too low; it now matches what is taken off. A turn panel test passed on an error page; it now reads the panel.

**Point 2 (cold's shock):** not touched here; another thread is working out what it changes.

## 113. Damage types, armor durability, secondary effects (2026-12-31)

**Asked** (Brett, project chat, 22:12 to 22:47):
- Physical is left out. Beneficial effects, such as less bleeding, count too. Force deals full damage to ethereal. Name each severity.
- Cold: hampers for 1 round when it deals 5 or more. Electricity: a quarter of the damage as shock, and +1 circumstance against metal armor in place of +2 successes.
- Acid also damages armor: the hit's damage when it is over the armor's hardness; the round after, half the damage goes to the creature and its armor, even if the hit did not get through. "That makes it sound better but it's actually a drawback as it destroys loot".
- "Essentially armor has hardness and durability based upon material and thickness. Hardness is damage reduction. Less then Quarter damage is fine, then it's damaged -1 penalty, half damage is broken -2. At 0 durability it's destroyed. We will eventually need craft checks to fix".
- Magic: "+5/+10/+20/+40 hardness for tier, doubling each time. Then 20/40/80 also doubling for durability". Mundane leather destroyed by one acid hit is fine.
- One more effect for each type, common in spells but never automatic; written in a YAML, "just a suggestion or guide but one that should be defined".
- Burning: a tenth of the damage, with something like oil in the text.

**Done:** the damage types in config, book and app; *Hardness and durability* in the Equipment chapter; acid on worn body armor; damaged, broken and destroyed armor and shields; the DM's *Durability lost* field on the website's Inventory; Burning a tenth of the damage, or the Tier of a spell that deals none (Grease Fire: 4 a turn); Sunder reworded. Lightning and cold spells no longer name shock or hampered in their saves; Thunderstorm stuns only on a fumble. `demonic` now says major, as Vicious already forced.

**Sunder tested first:** with a weapon's own bonus ignoring that much magic hardness, equal bonuses destroy armor in 2 to 16 swings at every bonus; without it, a +3 weapon never destroys +3 chain or plate. Its old text: "Make an attack as normal but treat their armor as though it were four times as effective. Every four points of damage you do deals 1 point of durability damage to their armor, reducing it by 1. Durability damage to natural armor is healed by 1 for every point of moderate healing the creature receives."

**Read this way, not said:** a tenth is at least Burning 1. 160 durability at +4. The penalty comes off damage reduction, then resilience; a shield's comes off blocks. With one casting roll against many, a metal wearer takes the +1 as a penalty on its own save.

**Left to the DM:** Sunder's damage, repairs, natural armor, full force damage to ethereal creatures, burning from a spell's text. Weapons, rings and cloaks have no durability.

## 114. No tiers in the secondary effects (2026-12-31)

**Asked** (Brett, project chat, 22:48): "No no no. We aren't defining which tier grants secondary effects. Simply saying what a more severe penalty for this damage is typically".

**Done:** drafted without tiers, saves or fumbles; then held, see 115.

## 115. Severe penalties as ladders of two (2026-12-31)

**Asked** (Brett, project chat, 22:55): nauseated only allows a move, as in Pathfinder; sickened, the lighter step, could limit to one main action; the two are a ladder. His list: fire burning a tenth; acid sickened, nauseated; cold partially frozen, encased; electric lesser stun, stunned; emotional shaken, despondent; radiant "Major vs demons", dazzled, blind; necrotic and demonic open.

**Done:** held until the list was checked; see 116.

## 116. Sickened and nauseated approved (2026-12-31)

**Asked** (Brett, project chat, 22:58): "Approved sickened and nauseated". "My last message wasn't meant to change anything I was attempting to remember the rules". He is considering making distracted allow only reactions, and wants a name for the lesser stun.

**Done:** both conditions, as one ladder that does not climb by itself; nauseated leaves only a move and no reactions, in the app too. `docs/common/encounter/damage_type_effects.yaml` holds each type's severity, effect, and lighter and heavier penalty; the book prints it, and nothing applies it. Radiant is now major against creatures whose race is undead; before, only an `undead` tag counted, and the bestiary's undead have none.

**Open:** electricity's lighter penalty; distracted stays as it is; necrotic and demonic penalties are left out. That a creature does not breathe is for the DM: no creature says so.

## 117. Distracted stays (2026-12-31)

**Asked** (Brett, project chat, 23:11): "Ok let's keep distracted as it is". "I don't like the overlap with sickened though".

**Done:** electricity's lighter penalty is now distracted, in the YAML and so in the book. That is a reading of his answer (the lesser stun is distracted), not his words.

**Open:** a sickened that is less like distracted. Its text is unchanged until he settles it.

## 118. Sickened no longer limits main actions (2026-12-31)

**Asked** (Brett, project chat, 23:14): "Keep sickened so acid has a lesser type bringing it inline with the others".

**Done:** sickened is now -1 circumstance on all checks, and no eating, drinking or potions; creatures that do not breathe are still not affected. This replaces the one main action approved in 116, because of the overlap with distracted (117). Nauseated is unchanged.

**Not confirmed:** Brett has not approved this wording. The coordinator proposed it to him and told him it is going in.

**Left to the DM:** the app applies the -1 but does not stop a sickened creature from using a potion.

## 119. Demonic damage (2026-12-31)

**Asked** (Brett, project chat, 23:36): "Demonic looks right, but shouldn't necrotic be major?" What looked right: always major, nothing else automatic; compelled and dominated as its typical penalties; Call of Kali Ma deals it, numbers unchanged.

**Done:** all of that. The spell's card now shows its damage and type ("2 major demonic"); before, it showed none. Vicious weapons are unchanged.

**As before:** the app does not deal the damage Call of Kali Ma writes in its save; the DM does.

**Open:** necrotic, not added.

## 120. Necrotic damage (2026-12-31)

**Asked** (Brett, project chat, 23:39): "Necrotic could heal undead". "Harm can remain untyped as we can't have it major". "Necrotic looks good as is, but obviously is too powerful outside of restricted spells and some clerical domains".

**Done:** necrotic is always major; winded and tired are its typical penalties; undead are healed by it instead of hurt. The penalties file says it is only for restricted spells and some clerical domains. Harm is unchanged, and no spell deals necrotic yet.

**Read this way, not said:** undead heal what it would have dealt, major wounds first, then moderate, then minor.

## 121. No design notes in descriptions (2026-12-31)

**Asked** (Brett, project chat, 23:40): "Don't write "Only for restricted spells and some clerical domains" in the description. That can be noted somewhere for our use but the description isn't for gaje design notes".

**Done:** the damage type table in the book has no Note column any more. The notes (necrotic's, fire's fuel, force's distance, shaken's next step) stay in `damage_type_effects.yaml` as `design_note`, which nothing prints. The line under the table no longer speaks to spell writers. The condition, armor and Sunder texts of today had none.

## 122. Elemental spells keep only their own effects (2026-12-31)

**Asked** (Brett, project chat): 23:42 "Ball lightning should have shock as additional effect. The damage adds that effect not the spell". "It sounds like T3 is just area effect plus higher damage?". 23:45 "1. Yes 2. Yes" to: Ice Storm freezes only on a fumble; Sacred Orb dazzles.

**Done:** Ice Storm partially freezes on a fumble only. Sacred Orb dazzles for 1 turn on a fumble. Ice Ball, Ice Storm, Ball Lightning, Thunderstorm and Sacred Orb now name their effect in their text. No elemental spell of Tiers 0 to 3 names shock or hampered: those come from the damage.

**Read this way, not said:** the question about Sacred Orb said a failed save and the recommendation a fumble; fumble was taken.

## 123. Fear deals less damage (2026-12-31)

**Asked** (Brett, project chat): 23:47 "Spells focused on debilitation, rather then damage, should do significantly less damage compared to damage spells of the same tier". 23:51 "Agree" to leaving the casting attribute out, "so it's only your bonuses and successes".

**Done:** Standard Fear and Improved Fear deal successes + casting roll bonuses, half on a made save. Their cards say so.

**Open:** a new save each turn for the fleeing; he asked to see the wording. Fear's text and duration are unchanged.

## 124. Fear's text and its save at the end of each turn (2026-12-31)

**Asked** (Brett, project chat, 23:58): "Is death the best domain? Surely there is a second or third option". "I don't like the description. Change it as follows: Target creature makes a save or is frightened; on a fumble it is panicked, on a success it is shaken. At the end of each of its turns it gains a save to reduce the severity by one step." "I guess I'll just have to accept spells having end of turn saves". "Is this too weak?"

**Done:** Lesser Fear has his text word for word. Standard and Improved Fear keep their area and damage wording and end with the same sentence. Trivial Fear is unchanged: shaken, no later save. The app now has saves at the end of a turn (`when: end of turn` in `target_escape_save`): End Turn holds the turn until the save is rolled, by the player on their tablet or by the DM, and a made save steps panicked to frightened to shaken to nothing. Only Fear uses it.

**Read this way, not said:** the last sentence on Standard and Improved, and Trivial's lack of a save, follow the project chat's reading of his message. The step-down keeps the turns the spell had left.

**Open:** Fear's other domains, which he has not picked. The other spells with later saves still save at the start of a turn.

## 125. Fear's domains; a condition never counts against its own save (2027-01-01)

**Asked** (Brett, project chat, 00:08): "1. Yes to both" (Fear's domains also Madness and Darkness). "2. Let's make a rule that q conditions effects never apply to saves against it". Also: "Emotional deals 3 damage on an Ace. So the dice have two different results, one for whether it is successful and one for damage. I don't like that. I think we should consider saying all spells/effects involving the emotional descriptor treats aces as 3 successes. Then we make sure to put the emotional descriptor on any spell that deals emotional damage, and this would apply to emotional weapons".

**Done:** Fear's domains are Death, Madness and Darkness. The rule is in the book under Conditions. Only jingled changes saves by a number, so only it changed: its penalty is now also left out when a new Jingle is cast on a creature that is jingled already. The fear conditions, sickened and the rest give no penalty on saves in the app. The `unpenalized` field is gone, the rule having taken its place. Breaking free of held now leaves out held's own penalty, as the book already said and the app did not.

**Read this way, not said:** Grand Jingle's save each turn is against its damage, not against being jingled, so the penalty still counts there.

**Open:** emotional aces counting as 3 successes is being weighed first, not built. Poisons and diseases that damage Constitution still lower the Constitution saves against them: they are afflictions, not conditions.

## 126. Emotional: each ace counts as 3 successes (2027-01-01)

**Asked** (Brett, project chat): 00:11 "Jesus fuck dude. What's with the wordy descriptions? Keep them concise. I think your training data had too many people who liked to hear themselves talk. Emotional. Each ace counts as 3 successes". 00:12 "Hmm... No I think saves gain the benefit too. It goes both ways". 00:14 "Oh wait ....hmm... No I don't want people dodging an emotional weapon count their aces as 3". 00:14 "That's too confusing. Saves don't get the 3 per ace".

**Done:** the damage table's emotional line is "Each ace counts as 3 successes." The app counts it so on the casting roll of every spell with the new `emotional` descriptor and on a Wrathful weapon's extra dice, for success and damage alike. Saves and defenses count aces as usual. The descriptor is on every emotion spell (Mockery, Grudge, Despair, Timely Inspiration, Fear), on Terrifying Phantasm, Grand Jingle and Pitch Darkness.

**Read this way, not said:** a Wrathful weapon's ordinary attack dice count aces as usual.

**Open:** shorter versions of today's long rule texts, sent to him before anything is changed.

## 127. Mockery's save at the end of each turn (2027-01-01)

**Asked** (Brett, project chat, 00:18): "Yes. Please also review spells to see if any need their saves moved to the end of turn". His yes was to one added sentence on Mockery's Tiers 1 to 3.

**Done:** Biting Words, Ridicule and Scathing Satire end with "At the end of each of its turns, a save ends the penalty." A made save ends it outright. Petty Mockery and all damage are unchanged.

**Open:** the review of the other spells' saves is done in another thread of the project; no other spell was changed.

## 128. Nauseated: a single move action each turn (2027-01-01)

**Asked** (Brett, project chat, 01:11): "Nauseated. Your may only take a single move action each turn. No reactions."

**Done:** the book and the app say "You may only take a single move action each turn. No reactions. Affects only creatures that breathe." The app used to leave a nauseated creature its bonus and free actions; now it offers only the move and End Turn. Gone are drawing and sheathing, the Five-Foot Step, special abilities such as Rage, and a conjured weapon's free attack.

**Read this way, not said:** "Your" is a typo for "You". Ending a spell or stopping a long cast takes no action, so both stay. A nauseated creature that is held cannot try to break free.

**Open:** whether the line about breathing stays; the other shorter rule texts sent with this one.

## 129. Burning in Brett's words, never below the effect's tier (2027-01-01)

**Asked** (Brett, project chat, 01:13): "Burning N. N + 1 fire damage at the start of each of your turns. N is a tenth of the damage that set you alight (minimum effect tier). A Dexterity save as a main action, or water, ends it."

**Done:** the book and the app carry his text. The app's N is now never below the tier of the spell that set the creature alight, also when that spell deals damage; before, the minimum was then 1.

**Read this way, not said:** a Tier 0 spell keeps a minimum of 1. Grease Fire (Tier 3, no damage) is the only spell that lays burning by itself today, so nothing at the table changes yet; the DM still types N for a fire laid by hand.

**Open:** whether several fires add up. His text leaves the old line out; the app still burns as the highest N only.

## 130. Burning's minimum is the effect's tier, nothing else (2027-01-01)

**Asked** (Brett, project chat, 02:30): "No, minimum tier is fine. It's not like T0 is going to inflict burning anyway".

**Done:** the separate minimum of 1 for Tier 0 is gone from the app and the design doc. The book's text never had it.

## 131. Fires don't stack; nauseated affects every creature (2027-01-01)

**Asked** (Brett, project chat, 02:34): "1. No. 2. Yes", answering "Should several fires stack, or does only the highest N count, as now?" and "Should nauseated affect creatures that don't breathe?"

**Done:** nauseated's text no longer ends with "Affects only creatures that breathe." The app never checked for breathing, so only the text changed. Several fires keep burning as the highest N.

**Open:** whether sickened keeps its line about breathing; the other shorter rule texts.

## 132. Sickened affects every creature (2027-01-01)

**Asked** (Brett, project chat, 04:40): "1. Yes remove it", about sickened's line on creatures that do not breathe.

**Done:** the line is gone from the book and the app. The app never checked for breathing, so only the text changed.

**Open:** the other shorter rule texts; he asked to be reminded of them.

## 133. The shorter rules, and armor penalties (2027-01-01)

**Asked** (Brett, project chat, 04:47), on the shorter versions sent to him: "All types. Penalties apply only when a spell says so. Why do we need to say that?" "Remove this: 'A poison cloud adds its potency each turn. Only the first adds your successes.' There is no reason to specify this. Every round adds successes, just most spells only roll on the first round." "Hardness. Damage to items is reduced by its hardness. The rest comes off its durability." "Mechanically shields and weapons are the same thing. Each penalty lowers both damage reduction and damage resilance." "Remove this: Sunder. Attack a creature's armor instead of the creature. […]" "Otherwise good".

**Done:** the other shorter texts are in the book and the app as sent: sickened, acid, fire, cold, electricity, necrotic, afflictions from spells, acid on armor. The lines he rejected are out, with the longer ones they were to replace. Hardness and penalties read as he wrote them. In the app a penalty on armor now comes off both its damage reduction and its resilience; before, it came off the resilience only once the reduction was gone. Neither goes below 0.

**Sunder:** its only text was the Sunder feat, so the feat is out of the list; nobody in the campaign data holds it. The DM can still set the durability an item has lost.

**Open:** whether attacking armor goes from the game altogether. Weapons have no hardness or durability numbers, so only armor and shields can be damaged.

## 134. Penalties: no line about being destroyed (2027-01-01)

**Asked** (Brett, project chat, 04:48): "Wait. Remove this last line. Penalties. Each penalty lowers both damage reduction and damage resilience. At 0 durability the armor is destroyed. The item is destroyed based upon durability not penalities. I don't know why you put that in".

**Done:** the rule reads only "Each penalty lowers both damage reduction and damage resilience." Items are still destroyed at 0 durability in the app.

## 135. Sunder stays out; destroyed items, damaged shields and the vapors (2027-01-01)

**Asked** (Brett, project chat, 04:58): "1. Yes leave it. 2. Yes. 3. Yes. 4. Yes", to four questions: leave the Sunder feat out; say by hardness that an item at 0 durability is destroyed; say that a damaged shield takes its penalty on blocks; have the four vapor spells spare creatures that do not breathe.

**Done:** the durability rule says "At 0 durability the item is destroyed." The penalties say "A damaged shield takes its penalty on blocks." Nauseating Vapors, Poisonous Vapors, Poisonous Cloud and Deadly Cloud say "Affects only creatures that breathe." The DM leaves those creatures out by hand, as with Smoke Cloud.

## 136. Despair's save at the end of the turn (2027-01-01)

**Asked** (Brett, project chat, 05:40): "Yes", to this version of Despair: at Tiers 1 to 3 the repeat save moves from the start to the end of the turn, worded "At the end of each of its turns, a save ends the grief."; Overwhelming Grief's damage leaves out the casting attribute, as Fear's does.

**Done:** both. A made save ends the grief outright. Overwhelming Grief deals bonuses plus successes, where a quarter of the attribute was added before. Pang of Despair is unchanged.

**Open:** the other spells with repeat saves, which he is taking one at a time in the project chat.

## 137. Hideous Laughter keeps its saves at the start of the turn (2027-01-01)

**Asked** (Brett, project chat, 06:00): "Why did you write needs a shared language? The term is language dependent. We are using those terms correct? No this one is actually fine. Remember they fall prone. So even if they save they must stand back up. One save per turn is fine".

**Done:** the repeat saves stay at the start of the turn. Contagious Laughter's text ends with "A creature makes only one save a turn." The app has no rolls for the spreading laughter, so the DM keeps to this by hand.

**Open:** Laughing Fit, which does not knock its target prone.

## 138. Laughing Fit's save at the end of the turn (2027-01-01)

**Asked** (Brett, project chat, 06:01): "Ok move that one to the end", about Laughing Fit, which does not knock its target prone.

**Done:** its repeat save comes at the end of the target's turn, and its text says "At the end of each of its turns, a save ends the fit." Hideous Laughter and Contagious Laughter keep theirs at the start.

## 139. All of Hideous Laughter saves at the end of the turn (2027-01-01)

**Asked** (Brett, project chat, 06:02): "Actually. No it's T2. Most spells are doing area effect at 2. Move all to the end of turn".

**Done:** the repeat saves of Laughing Fit, Hideous Laughter and Contagious Laughter all come at the end of the turn, in place of his earlier answer to leave Tiers 2 and 3 at the start. Hideous Laughter still hits one creature. A made save ends the stun or distraction, and the creature stays prone.

**Open:** Confusion's repeat saves.

## 140. Confusion's save at the end of the turn, and Madness (2027-01-01)

**Asked** (Brett, project chat, 06:04): "Is there another better domain for confusion? Madness also works. I approve your changes to confusion".

**Done:** the repeat save of Lingering Confusion and Confusion comes at the end of the turn, and Deep Confusion has it too, where it had none. A made save ends the confusion. Madness joins Chaos as its domain. Fleeting Confusion, the ranges and the areas are unchanged.

**Open:** the other spells that save at the start of the turn: Lesser Paralyze, Paralyze, the Call of Kali Ma group and Grand Jingle's damage.

## 141. Paralysis's save at the end of the turn (2027-01-01)

**Asked** (Brett, project chat, 07:47): "Yes", to this version of Paralysis: Lesser Paralyze and Paralyze make their repeat save at the end of the turn, worded "At the end of each of its turns, a save ends the effect."

**Done:** both. A success ends the effect, the hampered of Lesser Paralyze's made save included. Stiffen and Seize Up are unchanged.

**Open:** the Call of Kali Ma group and Grand Jingle's damage still save at the start of the turn. His question about domains is answered in the project chat.

## 142. More spells for the cleric domains (2027-01-01)

**Asked** (Brett, project chat), on a list of a spell for each domain: 08:16 "Knowledge needs detect magic. Order maybe paralyze. Message for Harmony is a bit of a stretch. Recharge should go to artifice. No more for healing. Otherwise these are good suggestions". 08:16, told that Paralysis is cast with Invocation: "No, I forgot it was invocation".

**Done:** the spells offered, each keeping its skills: Artifice Recharge, Chaos Hideous Laughter, Cunning Distract, Darkness Darkness, Death Death Knell, Earth Expeditious Excavation, Fire Fire, Glory and Hope Timely Inspiration, Greed Fetch, Harmony Calm, Hearth Warded Walls, Humility Blindspot, Knowledge Languages and Detect Magic, Life Vigor, Light Light, Madness Phantasm, Nature Entangle, Ruin Acid, Secrets Scry, Strength Grasp, Tempest Electricity, Travel Expeditious Retreat, Trickery Disguise, Truth Surface Thoughts, Water Cold, Wisdom Insight. Paralysis keeps Invocation and gets no domain.

**Open:** Order has no spell of its own. Timely Inspiration was for Bards alone until now; Clerics of Glory and Hope can now pick it.

## 143. Calm for Order (2027-01-01)

**Asked** (Brett, project chat, 08:41): "Calm would be order right?"

**Done:** Calm has the domains Harmony and Order. Every domain now has at least one spell.

**Read this way, not said:** Calm keeps Harmony.

## 144. Call of Kali Ma's save at the end of the turn (2027-01-01)

**Asked** (Brett, project chat, 19:00): "1. Yes. 2. Yes", to two questions: that Clerics of Glory and Hope may have Timely Inspiration, and that the version of Call of Kali Ma he was shown goes in.

**Done:** Grip, Call and Wrath of Kali Ma save at the end of each of the target's turns. A failure deals the damage again, and a success ends the spell. Pang of Kali Ma is unchanged. On `claude/temp-main` a made save no longer leaves the paralysis until the turn ends, since it is now made as the turn ends.

**Open:** the app deals none of this spell's damage, first or repeated, and has no save to roll for Grip of Kali Ma, which lays no condition. The DM does both by hand, as before.

## 145. A draft spell for the Order domain (2027-01-01)

**Asked** (Brett, project chat, 19:00): "I am trying to think of what would be appropriate for order and a spell suppressing morale bonuses and penalties sounds appropriate. This would stop raging barbarians and likely end fear effects. Calm prevents people from fighting, this wouldn't do that but rather turn all creatures (allies and enemies) into emotionless creatures. Thoughts? Want to try to draft something like that?" and "Look at Pathfinder and DND for ideas here". At 19:01: "Order will keep calm by the way".

**Done:** drafted Dispassion (Detachment, Dispassion, Cold Order, Perfect Order), an enchantment of the emotion subschool, with a new condition: "You have no morale bonuses or penalties. Rage, fear and other emotion effects on you are suppressed." Rage and fear are named because a rage's bonuses are circumstance bonuses and a fear's fleeing is no penalty. Tier 3 ends fear and other emotion effects, but not a rage, since a rage that ends leaves the creature exhausted. Drawn from Calm Emotions (Pathfinder, D&D 5e) and Unbreakable Heart (Pathfinder). The draft is `spells/order_spell_draft.md` in the project files. Calm keeps its Order domain.

**Open:** Brett's review. Two questions went with it: whether a creature may choose to fail a save, and whether Fast Movement should stop being a morale bonus. Nothing is in the catalog.

## 146. A draft to bring Beguiling Gift back (2027-01-01)

**Asked** (Brett, project chat, 19:01): "Additionally I'm thinking of adding beguiling gift back. I'm thinking of lysanders coin and how he has used it to start fights".

**Done:** the old spell was deleted on 2026-12-29 because it did not work at higher Tiers, which needed an object for every target. Lysander's Tempting Gold Coin is in his gear; the campaign notes do not record a fight started with it. Drafted Curious Trinket and Beguiling Gift (the old Tiers 0 and 1), then Bone of Contention and Apple of Discord, where every creature in an area covets one object. The draft is `spells/beguiling_gift_draft.md` in the project files.

**Open:** Brett's review, with two questions: whether damage to the holder should end its desire for the object, and what Lysander's coin should do. Nothing is in the catalog.

## 147. Resist Energy for Fire, Tempest and Water, and a draft for Glory (2027-01-01)

**Asked** (Brett, project chat, 19:08): "Fire domain should get protection from energy (fire only). Tempest too for electricity. Cold for cold. Glory would benefit from a spell causing creatures to attack you. Greed obviously wants beguiling gift. Truth might want hearsay. Nature or life might want the druid version of that spell. What is vigor?"

**Done:**

- **Resist Energy** is offered to Fire, Tempest and Water, each for its own energy. There is no Cold domain; Water is read as the one meant, since it holds the Cold spell. A domain can only offer a whole spell, so the limit is a sentence in the spell's text. The app does not ask which energy is chosen for any caster, so it does not check the limit.
- **Glory:** drafted Challenge (Taunt, Challenge, Call to Glory, Legendary Challenge), which gives the `challenged` condition no spell used. Grudge, of Vengeance, comes closest. The draft is `spells/glory_spell_draft.md` in the project files.
- **Vigor** is the Constitution spell of the attribute series, already in the Life domain.

**Open:** Brett's review of Challenge. Beguiling Gift's draft (entry 146) already names Greed. Not added, since he said "might": Hearsay for Truth (its spirits may lie, and Tier 0 spreads rumors true or false, so Secrets or Knowledge fits better) and the druid version, read as Speak with Plants, which Nature already has, for Life.

## 148. Dispassion goes in and ends rage; rage is morale; a save can be failed by choice (2027-01-01)

**Asked** (Brett, project chat, 19:13): "Calm should go to hearth. Hearth has a strong peace component. Rage should not be giving circumstance bonuses. It's morale." On Tier 3 of the draft not ending a rage: "That's the point. This spell is the bane of barbarians. They get a save." To the draft's two questions: "1. Yes, creatures can choose to fail. Willingly drinking a potion means any save is intentional failed. 2. No. It's a morale bonus. Stop trying to gimp the spell." At 19:14: "Dude. It's ends rage. Every version does. The barbarian becomes exhausted when rage ends. There is a tier 0 Pathfinder spell that does the same thing".

**Rejected:** the draft's suppressed rage, and changing Fast Movement's type.

**Done:**

- **Dispassion** is in the spell list for Order, Wizards, Sorcerers and Bards, as drafted in entry 145, with every Tier ending a rage. New condition, dispassionate: "You have no morale bonuses or penalties. Your rage ends. Fear and other emotion effects on you are suppressed." The app does all of it: the rage ends and leaves its creature exhausted, none can begin while the condition lasts, morale counts for nothing (Fast Movement included), and the held-off effects come back if they have time left. Tier 3 ends them.
- **Rage's** damage reduction and resilience are morale bonuses. Primal Tenacity and Reckless Attacks keep their circumstance bonuses.
- **Choosing to fail a save** is a rule in Saving throws. The app asks a Potion's drinker no save; before, a drinker of a Potion of Recharge could save against its mana.
- **Calm** is offered to Hearth, beside Harmony and Order.

**Open:** the app still rolls the save of a creature that wants to fail for any reason but a Potion; the DM sets the result.

## 149. Brett's wording for dispassionate, and for Beguiling Gift (2027-01-01)

**Asked** (Brett, project chat, 19:19): "Dispassionate. You have no morale bonuses or penalties. Fear and other emotion effects on you are suppressed. Raging creatures immediately end their rage". For Beguiling Gift's Tier 1: "Offer an object to target creature. It makes a save or is compelled to use the object if it is able to. Objects not made for combat are covered and defended." For Tier 2, the same, then: "Every creature in the area makes a save or covets the object. At the end of each of its turns, a save ends the desire." And: "This is what I'm thinking. It could be worded better".

**Done:** the condition carries his wording, in place of the one in entry 148.

**Open:** Beguiling Gift waits until he settles its wording. Nothing of it is in the catalog.

## 150. Beguiling Gift goes in (2027-01-01)

**Asked** (Brett, project chat): at 19:21, for Tier 0, "Offer an object to target creature, or choose an unattended object within reach of target creature. It makes a save or takes the object and examines it." At 19:43: "Higher tiers can do attended objects and objects further away". At 19:44, correcting the version he was shown: "If the object isn't made for combat, the creature covets it and defends it. not covers. I think you write this condition already". The rest of that version was read as accepted, since he corrected only that line.

**Done:** Curious Trinket, Beguiling Gift, Bone of Contention and Apple of Discord, for Greed, Wizards, Sorcerers and Bards, with the covetous condition of entry 146's draft. Tier 2 acts on the one the object is offered to and on the area. The app rolls the saves, lays compelled (Tiers 0 and 1) or covetous, and asks for the save at the end of each turn.

**Open:** the DM runs the object: who takes it, its use, when a Tier 1 creature covets it, and the save of an enemy that enters Apple of Discord's area. What Lysander's Tempting Gold Coin should do has not been asked.

## 151. Grudge for Glory, and no new spell (2027-01-01)

**Asked** (Brett, project chat, 19:48): "This (beguiling gift) might be a madness canidate? What do you recommend domain wise? I didn't want you to draft a spell for glory but find what we have already".

**Rejected:** Challenge, the spell drafted for Glory in entry 147.

**Done:** Grudge, the spell in the list that turns attacks on its caster, is offered to Glory beside Vengeance. It was picked for him from the comparison in entry 147. The draft file is deleted.

**Open:** whether Beguiling Gift also goes to Madness. That was recommended to him; it stays with Greed until he answers.

## 152. Beguiling Gift for two enemy clerics, and Lysander's coin (2027-01-01)

**Asked** (Brett, project chat, 20:01): "1. Yes. 2. Kinda. The coin is under the effects", to two questions: whether the cultist cleric and the dread priest get Beguiling Gift back, and whether Lysander's coin should cast Bone of Contention.

**Done:** both spell lists offer Beguiling Gift as before it was deleted. The Tempting Gold Coin in `data/equipment_data.yaml` read "Anyone who sees the coin feels compelled to possess it. Mind effecting, range 30 feet, and effect lasts 1 minute." It now reads "The coin is under the effects of Bone of Contention. Anyone within 30 feet who sees it makes a Wisdom save or covets it for 1 minute. At the end of each of its turns, a save ends the effect. Mind-affecting."

**Open:** the coin has no Tier, so nothing says what its saves roll against; whether its owner saves too; and whether a creature that saved must save again while the coin is in sight.

## 153. The coin's saves, and Beguiling Gift for Madness (2027-01-01)

**Asked** (Brett, project chat, 20:08): "1. Tier 2. Use lysanders arcane roll if he intentionally uses it. 2. No. 3. No. Madness gets beguiling gift", to three questions: what the coin's saves roll against, whether Lysander saves too, and whether a creature that saved must save again.

**Done:** the Tempting Gold Coin is Tier 2, leaves Lysander out, does not affect again a creature that saved, and its saves are against Lysander's Arcana roll when Lysander uses it on purpose. Beguiling Gift is offered to Madness beside Greed. Phantasm was prepared for the repeat-save review (`spells/phantasm_review.md` in the project files).

**Open:** Brett's review of Phantasm.

## 154. Terrifying Phantasm saves each turn and stuns nobody (2027-01-01)

**Asked** (Brett, project chat, 20:20): "Phantasm shouldn't stun. Give it the new save each round".

**Done:** Terrifying Phantasm no longer stuns on a fumble, and a creature that believes it saves at the end of each of its turns. Its text is now "As Phantasm, but it inflicts emotional damage. At the end of each of its turns, a save ends the illusion. Concentrating damages those who still believe it." Tiers 0 to 2 are unchanged. Gag was prepared next for the repeat-save review (`spells/gag_review.md` in the project files).

**Open:** Brett's review of Gag.

## 155. Silenced names verbal components (2027-01-01)

**Asked** (Brett, project chat, 20:26): "Silenced: can't speak or cast spells with verbal components."

**Done:** the `silenced` condition reads "Cannot speak or cast spells with verbal components." The player's conditions table said "need words" for silenced and the three hearing conditions, and the book's *Components* line said "needs words and gestures"; all now say verbal (and somatic) components. No spell in the catalog is marked as lacking verbal components, so every spell has them unless cast with Silent Spell.

**Open:** whether Gag gets a save at the end of each turn.

## 156. Gag: a main action to save again (2027-01-01)

**Asked** (Brett, project chat, 20:29): "Casters can take the silent spell feat, so silence doesn't fully prevent spells. They also can use wands / Still though save each round is good. Let's cost them an action though to save". "An action" was read as a main action, and Brett was told so.

**Done:** Gag reads "Target creature makes a save or is silenced. Once on each of its turns, it can spend a main action to make another save, ending the silence on a success." The app and the website offer it as *Save Again (Silenced)*, as they do for Blinding Flash: one Main Action, no Combat Pool, once a turn. Trivial Gag, Silence and Improved Silence are unchanged.

**Prepared for review, not built:** Falling Stars and Starfall (`spells/falling_stars_review.md`) and, in another series, Starburst (`spells/starburst_review.md`).

## 157. Gag costs a full round action; Falling Stars and Starfall save each turn (2027-01-01)

**Asked** (Brett, project chat, 20:38): "Let's make gag cost a full round action to save / As T2's text, including the new save, then: Additional smaller motes continue to rain down, dealing damage and dazzling creatures, or increasing dazzled by one step for already dazzled creatures, for 1 round on a failed save."

**Done:**
- Gag: "Once on each of its turns, it can spend a full round action to make another save, ending the silence on a success." Offered as *Save Again (Silenced)*, as Blinding Flash's is.
- Falling Stars and Starfall: "At the end of each of its turns, a save reduces a creature's blindness by one step." The save is free: the coordinator read that from Brett building on the shown text, and told me it is not an explicit yes.
- Starfall's last sentence is Brett's. "One step" is read as the same ladder upward: dazzled to clouded vision, clouded vision to blind.

**Open:** the app doesn't roll Starfall's motes' save or raise the step; the Game Master calls for it and lays the Condition, as before. The raised step is a Condition of its own, so the save against the blindness doesn't end it. Starburst waits for Brett's review.

## 158. Starburst: a full round action to save again (2027-01-01)

**Asked** (Brett, project chat, 20:43): "I approve changes to starburst".

**Done:** Starburst reads "Every creature in the area makes a save or is blinded; on a success it has clouded vision. They can spend a full round action to make a new save to reduce the severity of this condition by one step." It is offered as *Save Again*, as Blinding Flash's is.

**Prepared for review, not built:** Blind and Mass Blind, which are permanent (`spells/blind_review.md`).

## 159. Blind: a milder Tier 0, a larger Mass Blind (2027-01-01)

**Asked** (Brett, project chat, 21:07): "Blind needs a domain or needs to be invocation / T0 should never be more severe then T0. Make t0 clouded for rank turns / Never use an area of 2 squares." On nothing curing blindness: "That's a short term problem. We will make a spell for it". The second rule was read as Tier 0 never being more severe than Tier 1.

**Done:**
- Tier 0 clouds vision for rank turns. Its name, Fleeting Blindness, no longer fit: it is now Hazy Sight (my pick).
- Mass Blind covers a 20-foot radius instead of a 10-foot square (the coordinator's pick; Brett named no size).
- Blind and Mass Blind stay permanent with no repeat save.
- The coordinator first picked the Darkness domain; entry 160 replaced that before it was pushed.
- The catalog was checked against both rules; the spells that break them are in `spells/t0_and_area_check.md` in the project files. None was changed.

**Open:** whether the area rule covers 10-foot-radius circles; what to do with the spells listed.

## 160. Blind is restricted, and evil (2027-01-01)

**Asked** (Brett, project chat, 21:09): "Blind isn't arcana. It's restricted. It also should have the evil tag / If Darkness is the only domain that matches well then I'd rather invocation / Let's look at restoration and consider adding curing blindness."

**Done:** Blind is cast with Invocation or Restricted Magic, has no domain, and carries a new descriptor, evil ("Marks an effect that draws on evil."). No rule reads it yet. No creature in `data/` knew Blind. It left the illusionist wizard's and the enchanter sorcerer's spell loadouts, since neither can learn it now.

**Prepared for review, not built:** Restoration curing blindness (`spells/restoration_review.md`). This sets aside the separate cure spell of entry 159.

## 161. Areas are said in feet (2027-01-01)

**Asked** (Brett, project chat, 21:20): "10' square is fine. Saying 2 squares is not". This corrects how entry 159 read the rule: it is about wording, not size.

**Done:** Mass Blind is back to its 10-foot square. The book, the app and the website were checked: every spell's area is already shown in feet ("10' square", "20' radius") or by a named range ("Long radius"), and no text gives an area in squares. The stored data keeps its own units. My reviews in the project files now give areas in feet.

**Open:** Giggles knocks prone on a fumble when Laughing Fit doesn't (entry 159's other rule). Restoration waits for Brett.

## 162. Restoration stays; is there a regeneration spell for druids? (2027-01-01)

**Asked** (Brett, project chat, 21:24): "I don't think I want blindness cured so easily. Keep restoration as is. Is there a regeneration druid spell? Relying on druids to cure this would be interesting as they are less common then clerics"

**Answered:** no spell is called that, in use, set aside or deleted. Regeneration exists only as a racial ability (trolls). The nearest text is Surgery's Tier 5, set aside: "lost limbs regrow"; it is cast with Healing. Only Entangle and Speak with Plants are druid-only, and neither heals. Every healing spell druids have is shared with Healing and Perform. Nothing was changed or drafted.

**Open:** what cures blindness.

## 163. A draft of a slow healing spell that cures blindness (2027-01-02)

**Asked** (Brett, project chat, 02:30): "Life domain could get it too. / Draft a regeneration like spell, that doesn't have to be the name / This spell should be more efficient then heal in regards to magic toxicity, but less efficient in mana and time / Something like dnds spell that heals over a minute / It needs to have toxicity. It should heal blindness at one step above the tier causing blindness. It will eventually regenerate limbs but not necessarily tier 3, which means we can draft 4 or 5 but keep it where the other 4 and 5 ones are". Then (02:31), correcting the coordinator's reading of the blindness rule: "No that is not what I said. I said make sure the spell doesn't cure bliness until 1 tier above the spell making it permanent". Blindness becomes permanent at Tier 2, so the cure starts at Tier 3.

**Done:** drafted Regrowth, Tiers 0 to 5, for Druidic and the Life domain, in `spells/regrowth_draft.md` in the project files. It is not in the catalog.

**Open:** Brett's review: the name, the numbers, whether Improved Healing lowers its toxicity, whether scrolls and wands of it exist.

## 164. Regrowth heals half of what Heal does (2027-01-02)

**Asked** (Brett, project chat, 03:25): "It needs to heal less then heal, maybe half as much / T0 Knit Skin / Target creature heals 1 minor damage minor damage at the start of every tenth turn. / 1 toxicity, minimum 1 / You can't compare them without showing heals minimum toxicity as well as default"

**Done:** the draft (`spells/regrowth_draft.md` in the project files) now heals about half of Heal at every tier: 1, 3, 6, 12, 25 and 50. Toxicity is 1, 1, 2, 4, 6 and 7, minimum 1, 1, 1, 2, 3 and 4. The comparison shows Heal's default, its cost with Improved Healing, and its minimum. Regrowth still doesn't beat Heal at Tier 0, and ties it at the minimum at Tier 1. It is not in the catalog.

**Open:** Brett's review of the draft; whether Improved Healing should stop at a spell's minimum; whether scrolls and wands of Regrowth exist.

## 165. Everything stops at the minimum toxicity (2027-01-02)

**Asked** (Brett, project chat, 03:38): "1. Show me regrowths full details / 2. Everything stops at the minimum. That's what minimum means". The coordinator answered point 1 in the project chat.

**Done:** Improved Healing stops at the spell's own minimum toxicity, where it used to stop only at 1. It still stops at 1 for a spell with no minimum. Its text now ends "down to the spell's minimum." instead of "but never less than 1." Saturation Resistance and potions already stopped at the minimum. No spell the app casts costs anything different. Surgery does by the rules (Tiers 3 to 5, at one point of major damage cured: 5 instead of 4, 2 and 1), but the app doesn't count Surgery's toxicity yet. The Regrowth draft is updated to match.

**Open:** approval of Regrowth; whether scrolls, wands and potions of it exist.

## 166. Regrowth gets items, priced by rarity (2027-01-02)

**Asked** (Brett, project chat, 03:46): "Arcana and healing items are normal price. Invocation items cost double, and 4x for druid. This is due to wizards and healers often being crafters, whereas Druids often spend large amounts of time away from civilization / Essentially if arcane can make it, it is normal price. If only druid can make it there is 4x the price due to rarity"

**Done:** the Regrowth draft no longer suggests leaving out its scrolls, wands and potions. They exist, at a higher price. The pricing rule itself is done in the thread "Price magic items by rarity".

**Open:** whether Regrowth's items cost 4 times or double, since Life clerics can make it too; approval of Regrowth.

## 167. The minimum toxicity is defined once, under magic toxicity (2027-01-02)

**Asked** (Brett, project chat, 03:48), about Improved Healing's corrected text: "No. That definition belongs in the section describing mana toxicity". The coordinator asked that no feat or ability restate it, and that the app keep stopping at the minimum.

**Done:** the Magic toxicity section now says "A spell or item’s **minimum toxicity** is the least it can inflict. Nothing reduces its toxicity below that." Improved Healing, Saturation Resistance and the potion rule no longer restate it. Improved Healing's separate floor of 1 is gone; every healing spell has its own minimum. No spell's toxicity changes.

## 168. Regrowth against the Regeneration ability (2027-01-02)

**Asked** (Brett, project chat, 03:50): "Compare T3 to actual regenerate ability / Don't say it's blindness is cured as it might not be blind."

**Done:** the Regrowth draft compares Tier 3 with the trolls' Regeneration over 10 turns: 10 minor and 2 moderate, against 40 and 2 for a Tier 3 troll. Tiers 3 to 5 now say "it is also cured of any blindness", and "any" severed or lost limbs.

**Open:** approval of Regrowth; whether its items cost 4 times or double.

## 169. Regrowth goes in (2027-01-02)

**Asked** (Brett, project chat, 03:54): "Items where clerics with a domain granting a spell would cost 4x as much because there would be few of them. […] Please just define regenerate for me, then give me the full details of regrowth please". Then, at 03:58, on the full draft: "Looks good. No need to bring it closer to regeneration. T5 should just grant regeneration for an hour / I think also you should grant a double tier bonus to bleeding and poison saves for the duration"

**Done:** Regrowth's Tiers 0 to 3 are in the catalog and the app: Druidic, the Life domain, potions and oils. The app heals on the target's own turns, or by the clock outside a fight; it adds the Guidance bonus (+1, +2, +4, +6) to bleeding and poison saves, and takes blindness off on Tier 3's last turn. Tiers 4 and 5 are in `spells_pending_tiers.yaml`; Tier 5 grants regeneration for an hour. Its items cost 4 times the normal price through the rule on `claude/temp-main`.

**Left to the DM:** druids get no spells in the app, so only Life clerics and items cast it there. A Creature with two turns a Round gets one turn of healing for each Round the clock moves outside a fight, as every effect timed in turns does.

## 170. Regeneration regrows limbs and cures blindness (2027-01-02)

**Asked** (Brett, project chat, 03:59), after being told that Tier 5 would keep limbs and blindness because regeneration does neither: "Grant regeneration limb regrowth and blindness cured."

**Done:** read as a change to the regeneration ability itself. At the end of each hour any lost limbs regrow and any blindness is cured, unless an acid or fire wound is unhealed. The hour is the coordinator's suggestion. The app cures the blindness; the DM regrows limbs. Tier 5 of Regrowth doesn't repeat either.

The rule was: "A creature that regenerates heals its tier + 1 minor damage at the start of each of its turns, 1 moderate damage every 5 turns and 1 major damage every hour. It heals nothing while it carries an unhealed acid or fire wound."

**Open:** whether Brett meant the ability or only Tier 5, and whether an hour is right.

## 171. Regeneration itself regrows limbs and cures blindness (2027-01-02)

**Asked** (Brett, project chat, 04:09), on being asked whether trolls should do it too or only Tier 5 of Regrowth: "Didn't I say the regeneration ability does that?"

**Done:** nothing to change. The ability does it for everyone who has it, trolls included, as built in entry 170.

## 172. The bleeding and poison bonus moves to regeneration (2027-01-02)

**Asked** (Brett, project chat, 04:38): "Actually let's move this guidance bonus for poisons and bleeding to regeneration. It should be morale"

**Done:** no Tier of Regrowth gives the bonus now. Every creature that regenerates has it, as a Morale bonus of twice its own tier (+1 at Tier 0): +4 for a Troll and a Rock Troll, +6 for a Troll Elder. Tier 5 of Regrowth is only "Target creature gains regeneration." Brett named no size; twice the tier is kept from before, and it stays on while an acid or fire wound stops the healing, as the coordinator suggested.

## 173. Regrowth keeps its save bonus; descriptions don't restate general rules (2027-01-02)

**Asked** (Brett, project chat, 04:55): "No regrowth doesn't lose it. Obviously it isn't necessary for T5 / Don't say tier 0 counts as .5. ability descriptions aren't for general rules"

**Done:** Regrowth's Tiers 0 to 4 give +1, +2, +4, +6 and +8 to saves against bleeding and poison again, as a Morale bonus. Tier 5 has none of its own: regeneration gives it. "Tier 0 counts as ½" is gone from Regeneration and Improved Healing, the only two descriptions that said it. The rule stands once for players, in the magical tier chapter: "wherever a rule calculates with tier, tier 0 is 0.5". No number changes.

## 174. What is left for the spells (2027-01-02)

**Asked** (Brett, project chat, 04:56): "What's next"

**Done:** a list went to the project chat (`spells/whats_next.md` in the project files). All 100 groups have Tiers 0 to 3, a description and an icon.

**Open:** Laughing Fit's fumble; how much radiant damage is major against undead; Harm's weak Tiers 0 to 2; the evil tag on Death Knell, Call of Kali Ma and Harm; and, optional, Mass Paralyze's radius and the vines' damage threshold.

## 175. Laughing Fit also knocks prone on a fumble (2027-01-02)

**Asked** (Brett, project chat, 04:59): "Yes", to giving Laughing Fit the fumble Giggles has, so that Tier 0 is no longer the more severe.

**Done:** "Target creature makes a save or is distracted by a laughing fit; on a fumble it also falls prone. At the end of each of its turns, a save ends the fit." The save ends the distraction; the creature stays on the ground, as with Hideous Laughter. It was: "Target creature makes a save or is distracted by a laughing fit. At the end of each of its turns, a save ends the fit." Giggles is unchanged.

## 176. Radiant damage: a quarter major against undead, shadow creatures and demons (2027-01-02)

**Asked** (Brett, project chat, 05:02): "Ok. Quarter major but against undead, shadow creatures, and demons. / Keep the double against undead."

**Done:** radiant damage stays moderate; against undead, shadow creatures and demons, 1 in every 4 (rounded down) is major. It was all major against undead. It holds for spells and weapons alike. Brilliant Light still deals double to undead and demons. `demon` and `shadow_creature` are now Races; a tag of the same name does as well, for Brilliant Light too. Harm was sent to the project chat in full, with its numbers.

**Open:** no creature is a demon or a shadow creature yet. Which should be is Brett's to say: the Oni, Oni Warlord and Dungeon Warden (demons?), and the Cloaker (shadow creature?). None was changed.

## 177. Harm keeps its numbers (2027-01-02)

**Asked** (Brett, project chat, 05:04), about the comparison of Harm with Sacred Flame: "Are you forgetting the mana toxicity? That's the real damage"

**Done:** no change to what Harm does at any Tier. Only its text is shorter, and it now says what a save does to the toxicity, as the app has always done it: "Target creature takes up to 4 minor and 2 moderate damage and magic toxicity. An oversaturated creature takes double damage. A save halves the damage and negates the toxicity." It was: "Deals up to 4 minor and 2 moderate damage to the target and inflicts magic toxicity on it. An Oversaturated creature takes double damage. A save halves the damage."

## 178. Harm, Call of Kali Ma and Death Knell are evil (2027-01-02)

**Asked** (Brett, project chat, 05:05): "Harm should get the evil tag / So should call and death knell"

**Done:** all three carry the evil tag, as Blind does. It changes the spell's entry only: who learns them is the same, and their items already cost 8 times as restricted spells.

**Open:** Mass Paralyze's radius and the vines' damage threshold, both optional. The two spells went to the project chat in full.

## 179. Heal's and Harm's toxicity (2027-01-02)

**Asked** (Brett, project chat, 05:07): "What's heal/harm toxicity? Including minimum"

**Answered:** both 2 / 5 / 10 / 15 at Tiers 0 to 3. Heal's minimum was 1 / 2 / 4 / 6 and Harm had none. A save against Harm stopped all of its toxicity in the app.

## 180. Daze is a compulsion and spares nobody; Harm's save leaves its toxicity (2027-01-02)

**Asked** (Brett, project chat, 05:12): "Daze is compulsion. They are confused but unable to move themselves / Make the spell hit allies and enemies / What's the duration of this spell?"; then "Are not confused I mean". "Harm uses the same minimum as heal, but obviously the caster isn't going to intentionally reduce it / Let's remove the part where a save removes toxicity / What are your thoughts on harm now?"

**Done:**
- Daze is enchantment (compulsion) at every Tier; it was delusion. Mass Paralyze catches allies as well: "Every creature in the area makes a save or is paralyzed; on a success it is distracted." It was "Every enemy in the area…". Its area stays a 20' radius.
- Every Tier of Daze lasts 1 turn.
- Harm's minimum toxicity is Heal's, 1 / 2 / 4 / 6. A save halves its damage and none of its toxicity, in the app too: "A save halves only the damage." A save that negates a spell still keeps its toxicity off.

## 181. This work is about spells (2027-01-02)

**Asked** (Brett, project chat, 05:13), about which creatures are demons or shadow creatures: "We aren't here to fix creatures. We are here for spells, let's not get side tracked"

**Done:** the question is dropped and no creature changes.

## 182. Daze becomes the hold spell (2027-01-02)

**Asked** (Brett, project chat, 05:13 to 05:22): "1 turn at every tier is terrible. Compare it to Pathfinders hold person"; then "Target creature makes a save or is stunned; on a fumble it is paralyzed, and on a success it is distracted. Creatures with 10 or more wisdom have their condition reduced one step. At the end of each of its turns, a save reduces the condition one step. / Try to improve the wording / Then make T2 still single target but paralyzed on a failed rather then fumble and paralyzed on a fumble if wisdom is 10 or higher / Show me the new version". The version was shown to him with Tier 3 as Tier 2 on an area. To the suggestion that one save should end Tier 3: "T3 is just distracted if they make their first save. That's the one that really matters"

**Done:** built as shown; Tier 3 steps down as Tier 2 does.
- T0 Daze: unchanged, 1 turn.
- T1 Stun, Close, rank turns: "Target creature makes a save or is stunned; on a fumble it is paralyzed, and on a success it is distracted. If its Wisdom is 10 or higher, the condition is one step milder. At the end of each of its turns, a save reduces the condition by one step."
- T2 Hold Creature (was Mass Stun, a 10' square), Medium, one creature, rank turns: "Target creature makes a save or is paralyzed; on a success it is distracted. If its Wisdom is 10 or higher, it is stunned on a failure, paralyzed only on a fumble, and unaffected on a success. At the end of each of its turns, a save reduces the condition by one step."
- T3 Mass Paralyze, Long, 20' radius, rank turns: the same on every creature in the area.

The app reads the Wisdom and steps the condition from paralyzed to stunned to distracted to nothing.

**Open:** whether Paralysis merges into Daze (suggested to him, not answered; `spells/paralysis.md` in the project files has it in full, and nobody in the campaign knows or carries it). If so, whether Daze gains Invocation. A new group description, "Take away a creature's will to act.", instead of "Briefly leave creatures unable to act normally." The vines' threshold of 3.

## 183. Damage never has a threshold of 0 (2027-01-02)

**Asked** (Brett, project chat, 05:26): "Damage never has a threshold of zero. Just because we didn't set it doesn't mean it's zero. Vines are doing bludgeoning damage right? That has a threshold"

**Done:** physical damage that names no threshold now uses its damage type's own, in the app and the book: slashing 5, piercing 4, bludgeoning 3. Untyped physical damage uses the lowest, 3. It holds for every spell, item and attack.
- Strangling Vines and Poisonous Vines: 3, from 0.
- Rending Chord: 5 as before, now from the type and not a number of its own.
- Harm: the app dealt its damage as physical with a threshold of 0, so most of it became major and it caused bleeding. It now lands as written (16 minor and 8 moderate at Tier 3), with no bleeding.
- A Whip and a Net name no threshold: 5 and 3, from 0.
- Call of Kali Ma is demonic, so always major. A fall keeps its threshold of 5, Create Pit's falls included.

## 184. Paralysis merges into Daze (2027-01-02)

**Asked** (Brett, project chat, 05:28), to the suggestion to merge them: "Ok merge them. Is there a domain or is this invocation?" Answered in the chat: Invocation, no domain.

**Done:** Stiffen, Seize Up, Lesser Paralyze and Paralyze are gone. Daze has Arcana, Invocation and Perform, no domain, and is not advanced, so every cleric has it in their common pool and bards, bloodragers and arcane tricksters can learn it. Its description is "Take away a creature's will to act."; it was "Briefly leave creatures unable to act normally." The enemies' spell lists, the loot tables and the character creation guide name Daze. A Scroll of Paralysis or of Hold Person is a Scroll of Daze. Paralysis as it was: `spells/paralysis.md` in the project files.

**Open:** Brett may still want a domain in place of Invocation.
