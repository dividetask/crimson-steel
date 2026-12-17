# Thread log

- **Branch:** `claude/nice-tesla-ln9n7a`
- **Session:** `session_013XLu2ZU25uefvm5KrzWQyb`

Entries 1–11 were written on 2026-12-10, when the log rule was added, from the
thread's own record. Entries that caused a commit carry its date; the others
are dated as closely as the record allows.

## 1. Clean up the open branches (2026-12-08)

**Asked:** look through all open branches and merge or delete them, until only
this branch, `main` and `PRODUCTION` remain. List every branch with its last
commit date, the most out of date first; the author decides the order.

**Done:** the list, reported in chat. The author deletes remote branches
themselves (this thread can push only to its own branch) from the commands
given. **Standing:** nothing is merged or deleted without the author's word.

## 2. Review `claude/gracious-feynman-MMfgh` (2026-12-08)

**Asked:** review it for its work on deities; study it and rewrite by hand
what is worth keeping, not merge it.

**Done:** review reported in chat, with four questions (entry 3).

## 3. Deities, Monk, Serf, Druid (2026-12-08)

**Decided:** port the deities; move the current Monk and the branch's Monk to a
pending approval document, to be merged into one later; rename the Commoner
class to Serf; copy Druid and its archetypes into the same document.

**Done:** v0.117. 24 gods with their lore and 34 Domains in `deities.yaml`;
[pending_approval.md](../pending_approval.md); Monk out of the live catalog;
`commoner` read as `serf` in saved data.

**Open:** Druid is copied, not removed: Ranger is a live Druid archetype and
two example creatures use them. Whether to remove them waits on the author.

## 4. Seven merged branches (2026-12-08)

**Told:** `claude/reorganize-character-sheet-0c34B`,
`claude/dm-scene-management-smfJ7`, `claude/refactor-enemy-templates-DH3O8`,
`claude/add-bag-variants-8hCaQ`, `claude/add-multi-roll-example-eHoWp`,
`claude/orange-tier-cloaker-8jf5pe` and `claude/update-character-sheets-S3keF`
were already merged and are deleted; disregard them.

**Done:** only one was gone from the remote at the time; the delete command for
the rest was given.

## 5. Which branches remain (2026-12-08)

**Asked:** the remaining branches, oldest first. **Done:** in chat.

## 6. Ten more branches removed (2026-12-08)

**Told:** `claude/add-bleeding-condition-cjWLY`,
`claude/add-downtime-screen-5HmGm`, `claude/remove-spell-popup-TJ4qx`,
`claude/convert-notes-images-format-78PFr`,
`claude/dummy-data-placeholder-TCxEm`, `claude/add-image-storage-kNWyW`,
`claude/create-character-class-GwAkJ`, `claude/refactor-equipment-class-yw6By`,
`claude/create-ui-dummy-data-8e7Xl` and `claude/write-skills-class-txlvv` can
go. **Asked:** the remaining branches and a delete command.

**Done:** both, in chat.

## 7. Review `claude/combat-death-incapacitation-ijYdh` (2026-12-08)

**Asked:** its thread cannot be found; is anything in it worth merging?

**Done:** review in chat: it is the old app; only its rule for attributes at
zero was worth keeping (entry 8).

## 8. Attributes at zero; review every other branch (2026-12-08)

**Decided:** any mental attribute at zero leaves a creature unconscious; any
physical attribute at zero leaves it prone and paralyzed; Undead have no
Constitution and use Charisma in its place.

**Asked:** implement that, then recommend which branches to delete or merge.

**Done:** v0.119 (`Attributes At Zero` config, `attribute_substitution` on a
Race). Recommendations in chat: delete the old-app and superseded branches;
merge `claude/clever-ptolemy-4ok6x0` and `claude/friendly-mendel-yarzhf` after
review; study and rewrite `claude/gifted-fermi-mazp4k`;
`claude/wizardly-allen-y2tj56` and `claude/keen-dijkstra-cgxzmn` are already
merged.

## 9. Three deletions, clever-ptolemy, a correction (2026-12-09)

**Asked:** the delete command for `claude/combat-death-incapacitation-ijYdh`,
`claude/implement-roll-class-gbLWb` and `claude/dm-skill-check-screen-bdnDe`;
a full explanation of what merging `claude/clever-ptolemy-4ok6x0` would do,
before any code is merged; the last commit dates of
`claude/friendly-mendel-yarzhf` and `claude/gifted-fermi-mazp4k`.

**Corrected:** a paralyzed creature cannot act and a prone one is not
incapacitated, so a question about "their attack modifiers" made no sense. It
had been worded badly: the modifiers are on attacks made *against* them.

**Done:** all in chat. The trial merge of clever-ptolemy (not kept): three
conflicts, chapters 5–12 to renumber to 7–14, two chapter-order specs to
update, Magic and Combat text behind the current rules.

## 10. Stacking, clever-ptolemy later, keen-dijkstra (2026-12-10)

**Decided:** paralyzed's and prone's +2 do not stack. Merging clever-ptolemy:
not yet, ask again tomorrow (a reminder is set for 2026-12-11).

**Asked:** merge `claude/keen-dijkstra-cgxzmn`.

**Done:** nothing to merge: every commit of it is already on this branch
(merged 2026-12-07). The delete command was given.

## 11. Are the racial Feats implemented? (2026-12-10)

**Asked:** whether the racial Feats are there and implemented.

**Done:** answered in chat: 13 are catalogued for Human, Dwarf and Elf; no code
read them and a creature could not hold one.

## 12. Attacks against, paralyzed is helpless, Feats (2026-12-10)

**Asked:** wire in the "attacks against" modifiers for every condition; adjust
paralyzed, since a paralyzed creature is helpless; implement the Feats.

**Decided:** a creature with a physical attribute at zero is attacked at +3 in
melee and +1 at range: prone takes a little of Helpless away at range.

**Done (attacks against):** the attack builder and attack-roll Spells read each
target's `attacks_against`, `melee_attacks_against` and
`ranged_attacks_against` modifiers
([encounter_design.md](../../common/encounter/encounter_design.md) → *Attacks
against a Condition*). Paralyzed carries the `helpless` flag in place of its
+2. An attack-roll Spell now gains the Helpless bonus too; a Touch Spell counts
as melee, any other as ranged.

**Done (Feats):** v0.167. A creature holds Feats (`feats` on its record); Slots
come from its Race, its Class levels and its Skill ranks; a Feat is taken from
the **Feats** section below the sheet, by the DM or by the player of the
character, with its Prerequisites and Choice checked
([feats.md](../feats.md)). A Feat's granted abilities and Spells are given
(Elven Study, Magical Training, Drow Heritage); the saved `race_choices` pick
of Elven Study is read as the Feat. Human, Dwarf, Elf, Gnome and Halfling name
their Feat Grant in `creatures_race.yaml`; the placeholder abilities are gone.

**Open, asked of the author** ([open_items.md](../open_items.md) → Feats):
Base Attack Bonus read as `martial` ranks; Druidic, Magical Performance,
Invocation and Evocation earn no Skill Feat; non-casters earn Magical Skill
Feats from Arcana, Healing or Restricted Magic ranks; which Feat effects to
code first (none are computed beyond granted abilities); choosing Feats in the
app; whether attack-roll Spells should gain the Helpless bonus (they now do).

## 13. Helpless is the ceiling, Feat Skills, all Feat effects, two branches (2026-12-10)

**Asked:** Helpless is the most severe state for attack bonuses: nothing gives
more. Paralyzed, frozen, pinned and unconscious give no direct bonus, only
Helpless. A Spell that grants a Saving Throw (Mockery, Fireball) is not a
ranged attack and takes neither prone nor Helpless; a Spell with an attack roll
(Fire Bolt) is one. Answers on Feats: (1) Base Attack Bonus is obsolete —
replace it everywhere with the martial skill and its ranks; (2) Druidic is
merged into Nature, Magical Performance is what Bards do with Perform, and
Invocation, Nature and Evocation get the Feats Arcana gets (Invocation and
Evocation will get their own besides); (3) anyone with 5 ranks in Arcana,
Restricted Magic, Evocation, Invocation or Nature earns a Magical Skill Feat,
usable only with the Skill that granted it (a Cleric with Silent Spell from
Invocation and Still Spell from Arcana); (4) implement all Feat effects, in an
order of my choosing. Confirm `claude/wizardly-allen-y2tj56` and
`claude/wizardly-ride-tbxz4c` are merged before the author deletes them.

**Done (conditions):** frozen and pinned carry the `helpless` flag in place of
their +4; paralyzed and unconscious already gave nothing of their own. The
save-spell rule was already how the cast builder worked; it is now written in
[encounter_design.md](../../common/encounter/encounter_design.md) and pinned by
a spec (Mockery and Fireball against a prone, paralyzed target).

**Done (Feat Skills):** `base_attack_bonus` is `martial` in the catalog, the
list is *Martial Feats*, the Grant `martial_feat` (a Feat saved under the old
Grant name is read as the new one). Skill Grants: `martial`, `arcana`,
`restricted_magic`, `evocation`, `invocation`, `nature`; the Druidic, Healing
and Magical Performance Grants are gone. A held Feat has a Bound Skill, shown
on the sheet for a Magical Skill Feat ("Invocation spells only."). The sheet
header's unused `bab` value is `martial_ranks`.

**Branches:** `claude/wizardly-allen-y2tj56` is fully merged (0 commits
missing). `claude/wizardly-ride-tbxz4c` was never merged: 154 of its commits
are not on this branch. Its content was brought over by hand where wanted
([thread_notes.md](../thread_notes.md): "Nothing more is to be brought from
it", author, 2026-12-04).

**Open:** Healing and Perform earn no Feats (not on the author's list);
whether a non-Repeatable Feat may be taken once per Magical Skill.

**Done (Feat effects, first part):** a Feat's `effects` in `feats.yaml` are
computed ([feats_design.md](../../common/feats/feats_design.md) → *Effects*):
Agile, Toughness, Prodigy, Skilled, Fleet of Foot, Dodge, Improved Initiative,
Saturation Resistance, Extended Health, Rapid Shot, Spell Focus, Shield Focus;
Intuitive Caster and Spell Specialization offer only the Spells their text
allows. Every other Feat, and what it waits on, is listed in
[feats.md](../feats.md) → *What a Feat does*.

**Open (Feat effects):** the Feats that are an option on an attack, those that
need attacks of opportunity, reach or range, Metamagic, familiars. Asked of
the author: weapon groups; whether proficiency costs anything in combat; Blind
Fight's numbers; Rapid Shot read as "the draw costs no dice".

## 14. Magical and Ritual Magic Feats, Class Feats bound to the Class's Skill, proficiency penalties, Blind Fight (2026-12-10)

**Asked / decided by the author:**

- Healing casts no Class's Spells but casts some as Rituals (Surgery, Heal),
  so it earns **Ritual Magic Feats**. Perform was left out by mistake: it
  earns Magical Feats like Arcana, Restricted Magic, Evocation, Invocation and
  Nature. Those six also offer Ritual Magic Feats. The list is to be called
  **Magical Feats**, as Classes grant them too. No Ritual Magic Feat exists
  yet; lay the groundwork.
- A Feat granted by a Class is restricted to that Class's Skill, as a Skill's
  Feat is to its Skill.
- 1. Weapon groups should already be defined (short, long and heavy blades,
  axes, bows, crossbows, thrown, natural): look for them.
- 2. −2 Competency for a weapon without proficiency. Armor without
  proficiency: −2 Competency on every save, the Dodge included, and on any
  check made while wearing it.
- 3. Blind Fight: attacking blind is total concealment; the Feat makes it the
  lesser concealment.
- 4. Rapid Shot: yes, drawing ammunition costs 0 dice instead of 1.
- 5. Power Attack: the author assumes the dice held back still cost Combat
  Pool, and asked for the Feat's wording to check.
- 6. Yes: Silent Spell can be taken once per Skill.

**Done:**

- Lists: `Magical Feats` (was Magical Skill Feats; the catalog category is
  `Magical`), `Ritual Magic Feats` (`skill: ritual`, empty). Grants:
  `perform_feat` (Set Skill `perform_`), `healing_feat`; a Grant may name
  several lists.
- Every held Feat has a Bound Skill: a Skill Slot's Skill, a Class Slot's
  (`martial` for a combat Feat, the Class's casting Skill for a casting or
  performance Feat), none for a Race Slot. A Feat is held once per Bound
  Skill; the sheet says "Invocation spells only." for a Class's Magical Feat
  too.
- Blind Fight rewritten and computed (`attack_reroll`).
- Proficiency: [equipment_design.md](../../common/equipment/equipment_design.md)
  → *Armor and Weapon Proficiency*; `lib/equipment_training.rb`. Armor
  Training and Weapon Training lift the penalties.
- Weapon groups: searched the working tree, every remote branch and the whole
  history — no definition exists. Added `Weapon Groups` to
  `equipment_config.yaml` with the author's group names and a first
  assignment; Weapon Focus (+1 Competency damage) and Weapon Specialization
  (+1 Competency attack) are computed from it.

**Agent's readings, to confirm:** Perform is one Skill for Feats (Slots from
the performance art with the most ranks; the Feat works with all of them). A
Creature whose Class lists no proficiencies (monsters, NPC Classes) is
proficient with everything. The weapon penalty lowers that weapon's bonus
damage too. The penalties do not add to the untrained −2.

**Open:** which weapon belongs to which group (seven weapons are in none);
Weapon Training's race weapons and exotic weapons; Power Attack (wording
quoted to the author); the attack-option Feats and those waiting on unbuilt
engine parts ([feats.md](../feats.md)).

## 15. gallant-heisenberg merge; weapon-group Feats pending; Power Attack; Perform skills (2026-12-10)

**Asked / decided by the author:**

- Pull and merge `claude/gallant-heisenberg-w7id8c`, and say when it is safe
  to delete.
- The Feats that need weapon groups are pending (not yet implemented); they
  come back once the author finds the weapon groups.
- Power Attack: choose a number of dice not to roll; they are still spent
  from the Combat Pool. Speed 3 and 8 dice: 11 dice spent; rolling 6 instead
  of 8 gives +4 damage and still costs 11.
- Perform is a skill category, not a Skill. Each Perform skill (sing, dance,
  comedy) earns its own Feats, used only with that skill. Feats the Bard
  Class grants work with any Perform skill.
- Monsters and NPC Classes proficient with everything: fine for now, to be
  fixed later. The other readings of entry 14 are fine.

**Done:**

- Weapon Focus, Weapon Specialization and Weapon Training carry
  `status: pending`: no list offers them, one held is inactive. The proposed
  `Weapon Groups` assignment is removed (the key is empty); the code that
  reads groups stays for when the list is found.
- Power Attack: a step in the DM's Attack builder after the weapon and dice;
  dice held back ride the attack's Speed, so the cost is unchanged, and add
  2 damage each to the weapon's base damage. Melee only.
- Each trained Perform skill has its own row of `perform_feat` Slots, bound
  to that skill and saved with the Feat. A Bard's Class Feat stays bound to
  `perform_` (every Perform skill).

**Not done — the merge.** `gallant-heisenberg` ends at v0.114 (2026-11-30)
and has 130 commits this branch lacks. Every one of them is also on
`claude/wizardly-ride-tbxz4c`, about which the author ruled on 2026-12-04
"Nothing more is to be brought from it"
([thread_notes.md](../thread_notes.md)) and which is already deleted. A merge
conflicts in 102 files: 56 APKs, 9 `data/` files, and 37 files of rules, code
and specs (29 places in `spells.yaml` alone), where its side is the older
text of rules this branch has since rewritten. The merge was tried and
aborted; nothing of it is on this branch. Asked the author how to proceed.

**Open:** the merge question; Power Attack in the app; the weapon groups.

## 16. Port the loot economy from gallant-heisenberg (2026-12-11)

**Asked:** the author answered the merge question of entry 15 with "2":
bring over only the loot-economy pieces and the few other items found only on
`claude/gallant-heisenberg-w7id8c`, then delete the branch.

**Done:** its two loot-economy commits (`f1f5b1f4`, `668a2cfc`, docs and
catalog data only) applied onto this branch:

- `equipment_config.yaml`: the Loot Economy keys, `Secondary Properties`
  (Oathbound, Death Shatter), the `Essence shard` Item and the two Charge
  Tattoos (Ember Brand, Ironhide Glyph).
- `equipment_design.md`: the *Loot Economy* section, Charge Tattoos, the new
  Stack fields, Unit Price rows and *Generate Magical Item* steps.
- `equipment_tests.md`: the *Loot Economy* tests.
- [loot_economy.md](../loot_economy.md): the lore and the code work list.
- The glossary entries were already here.

**Not brought, and why:**

- The three spells (Sunder Enchantment, Condense Essence, Reap Essence) and
  the Detect Magic change stay out of `spells.yaml`: they are already drafts
  awaiting approval in `spell_review/spells_not_approved.yaml` (Unravel,
  Distill, Reap). `loot_economy.md` says so.
- Arcane Shield: neither the spell nor its Reaction code is on this branch,
  so its spec cannot run here. The spell is saved as a draft in
  `spells_not_approved.yaml`.
- The "Windfall" glossary line: the term was replaced by Critical.
- `data/devices.json`, the APKs and the build logs.

**Open:** no code reads the loot economy yet (work list in
`loot_economy.md`); Arcane Shield waits on the author.

## 17. Review clever-ptolemy before merging (2026-12-11)

**Asked:** "Yes pull ptolemy and review it for merging. Tell me what will
change before doing the merge."

**Done:** `claude/clever-ptolemy-4ok6x0` (3 commits of 2026-11-26, tip
`def894c0`) merged on trial, reviewed and the trial undone. Nothing of it is
on this branch.

- **What it brings:** eight player chapters written into the design
  documents (Characters, Skills, Equipment, Combat, Magic and Abilities, Time
  and the Calendar, The Map, The Chronicle), `docs/rulebook_index.md`, the
  `{{table: …}}` directive and `>` paths (`lib/catalog_tables.rb`,
  `lib/common_docs.rb`), and three Combat config keys written out at the
  values the code already used.
- **Conflicts:** `encounter_config.yaml` (keep both sides), the Compendium
  spec's chapter list, `build.gradle` and the APKs (keep ours). Its chapters
  5–12 become 7–14 behind Combat Maneuvers (5) and Feats (6).
- **On trial:** every chapter rendered with no unknown key or table; the
  Compendium specs passed (85 examples).
- **Stale text:** Characters, Skills, Equipment, Combat and Magic describe
  rules as they stood on 2026-11-26 (deities and domains, creation steps,
  Prowess, Competency penalties, enchantments, proficiency, Luck, Glory,
  Reservoirs, Long Casts, casting Skill; Feats are absent). Time, The Map and
  The Chronicle need small fixes only. The index's "Rules to settle" list is
  of the same date.

**Open:** asked the author whether to bring the five stale chapters up to
date as part of the merge, and what to do with the "Rules to settle" list.

## 18. A second pick of one attribute at a Tier gains half (2026-12-11)

**Asked:** "Please wait until 9pm to run this task. Let's change the rules
so that the same attribute can be picked twice at the same tier, but the
second increase is half as much. So if the tier bonus is 2, then you can
increase two attributes by 2, or one by 3." With it, the answers to the two
questions of entry 17: rewrite the stale passages to the current rules, and
re-check all 50 "Rules to settle" against the current engine (entries 19
and 20).

**Done**, at 9pm Pacific as asked:

- New config key `Repeated Chosen Bonus Divisor: 2`. An attribute's first
  pick on a Tier-Up adds the `Per-Tier Inherent Chosen Bonus Amount`; each
  further pick of it on the same Tier-Up adds that amount divided by the
  divisor, rounded down. Picks at different Tiers stay full.
- `Creatures::Config.chosen_bonuses` computes it for the sheet and for Level
  Up, which lists an attribute given already with its smaller gain
  (`Charisma +1`) and sums the gains the same way.
- `creatures_design.md` (Effective Attribute step 4, Validation),
  `creatures_config.yaml`, `creatures_tests.md`, the Level Up stub, specs.
- No creature in the campaign data has one attribute twice at a Tier, so no
  score changes.

## 19. Merge clever-ptolemy and bring its chapters up to date (2026-12-11, done 2026-12-15)

**Asked** (answer 1 to entry 17): "Rewrite the stale passages to the current
rules."

**Done:**

- `claude/clever-ptolemy-4ok6x0` merged (`3ed1554f`): its chapters 5–12 are
  7–14 behind Combat Maneuvers and Feats; `encounter_config.yaml` keeps both
  sides; APKs, build logs and `build.gradle` stay this branch's. With it come
  `{{table: …}}` and `>` paths (`lib/catalog_tables.rb`,
  `lib/common_docs.rb`) and `docs/rulebook_index.md`.
- The player passages of Characters, Skills, Equipment, Combat and Magic and
  Abilities rewritten to the rules as they stand, from the findings of entry
  17, each re-verified first; small fixes to Time, The Map and The Chronicle.
  Only player text and five new headings changed: no implementer rule, config
  or catalog was touched (checked block by block).
- Places where two rules documents disagree, and glossary terms the chapters
  use that no glossary defines, are listed in
  [open_items.md](../open_items.md) → *Rules that disagree with each other*.
  None is decided.

**Interrupted:** the work began at 9pm Pacific on 2026-12-11 and stopped
within minutes when the account's usage limit ran out; it resumed on
2026-12-15 after the limit reset, on top of the 37 commits other threads had
pushed meanwhile.

**Checks:** every chapter renders with no unknown key or table; Compendium
specs 85 examples, 0 failures; full suite 2550 examples, 1 failure —
`spec/dm_tablet_spec.rb:77`, which fails the same way on the branch without
this work (another thread's group checks added keys the spec does not
expect). Left for that thread.

**Open:** the disagreements and glossary gaps above; the equip rules (two
weapons, two-handed, one shield) are in the Equipment chapter but in no
implementer text.

## 20. Re-check the 50 "Rules to settle" against the engine (2026-12-11, done 2026-12-15)

**Asked** (answer 2 to entry 17): "Re-check all 50 items against the current
engine."

**Done:** [rulebook_index.md](../../rulebook_index.md) rewritten: 14 chapters
in the chapter table, the Coverage tables re-read (eight rows moved up), and
every item under *Rules to settle* opened again in the rules, the config and
`lib/`, and marked **Settled**, **Partly** or **Open** with where it stands
now. References go by section and method name, not line number. The review
notes on chapters 1–4 are kept as written on 2026-11-26, with today's chapter
numbers.

**Result:** 13 Settled, 13 Partly, 24 Open. Neither "Still to do" under the
settled rulings is done: the engine still hits on any net Success, and the
loot and encounter tables still roll d2–d16.

**Open** (nothing fixed here, the task was to check): the 24 open and 13
partly-settled items stay in the index. The heaviest: an attack hits on any
net Success (1); `Accessor#aggregated_modifiers` returns nothing, so Fast
Movement adds no Speed (8); Bloodrager's picked spells are never granted
(10); Shock and the Acid Counter are never applied at the start of a turn
(18, 19); Concentration saves are never rolled (21); a saved Harm is negated
instead of halved (32); nothing reads Elemental Resistance (45).

## 21. Branch list; two net Successes; Fast Movement; Shock and the Acid Counter (2026-12-15)

**Asked:** list each branch with what is merged, what can be deleted and any
notes. "Attacks only hit when there are 2 or more net successes. This is true
for all checks, checks are successful only if they have 2 or more net
successes. Please fix this issues." Fix Speed so that Fast Movement increases
it. Fix Shock and the Acid Counter. "The other open items can stay open for
now and will be fixed later."

**Done (branches):** the list, in chat.

**Done (Successes):** `DiceResolution.success?` is the one test. A weapon
attack and a Spell's attack roll hit, and a cast takes hold against a Save,
only at the Default Success Threshold; one net Success is a miss, or a Save
made. An attack's result carries `hit`, which the DM's damage card and the
outcome line read. `Break Free Successes` goes from 1 to 2, as an Athletics
Check like any other. Group checks already used the threshold. Not changed:
Spells rolled with nobody resisting only count their Successes, and an
Affliction save still takes its Successes off the Potency.

**Done (Speed):** `Creatures::Accessor#aggregated_modifiers` is no longer a
stub: it lists what the always-on Granted Abilities add, and Speed, Hit Points
and Mana stack them by Bonus Type. A Barbarian's Speed is 40, a goblin's 35.
Speed also counts a `speed` Active Effect (a cast Expeditious Retreat). A
Spell with `modifiers` no longer counts as always-on for anyone who merely
knows it (Resistance, Protection from Poison, Magic Vestments, Magic Weapon,
Expeditious Retreat).

**Done (Shock, Acid):** *Start Turn* consumes Shock up to the size of the
refilled Combat Pool; the rest waits for the next turn. The turn upkeep halves
the Acid Counter and deals what is left as Minor damage, which shows on the
damage cards and leaves an elemental wound.

**Open, for the author** ([open_items.md](../open_items.md) → *Rules that
disagree with each other*):

- With the Success and Fumble Thresholds both 2, every failed Save of a Spell
  that names a fumble is fumbled (Daze, Entangle, Spark Shower, Phantasm).
  Where a fumble starts is the author's to say.
- Whether acid also deals its damage when it lands (engine and Combat chapter:
  yes; the Conditions chapter said no and was reworded to match).

**Checks:** full suite 2565 examples, 1 failure, the same
`spec/dm_tablet_spec.rb:77` as in entry 19. [rulebook_index.md](../../rulebook_index.md)
items 1, 8 and 18 are Settled, 19 Partly.

## 22. A fumbled Save is the Save's own Roll; acid; tesla-f177023d (2026-12-15)

**Decided** (answers to entry 21's questions):

1. "When casting a spell that grants a save we care about two things. Whether
   the spell succeeded and whether or not the save fumbled. If the spell has
   two net successes then the creature is affected. If the save had two net
   failures then the save fumbled. When the spell allows additional saves on
   later rounds, and those saves do not allow the caster another check, then
   those saves require two net successes and fumble on two net failures."
2. Acid damage is applied at once and the Acid Counter raised at once; at the
   start of the creature's turn the counter is halved, rounded down, and that
   damage is dealt again, not added to the counter.
3. The author deletes `tesla-f177023d`; ignore it.

**Done:** `Encounter::Cast.save_fumbled?` reads the Save's own Roll (a DoIS
of minus the Default Fumble Threshold or less), no longer the margin against
the casting check. Daze, Entangle, Spark Shower and Phantasm have their plain
failure back. The Saves kept with an aimed cone carry `fumbled`. The rule for
later saves is written in the Magic chapter and the Encounter design; the
engine resolves no such save yet, so there was no code to change for it.
Acid: the engine already did what was decided; the Conditions chapter says so
now and both open items are removed.
[rulebook_index.md](../../rulebook_index.md) item 19 is Settled.

**Read as** (thread's reading, put to the author): the fumble result lands
only on a Save the cast also beat — it replaces the fail result. A Save that
fumbles against a cast that did not take hold lays nothing.

## 23. gifted-fermi studied and rewritten (2026-12-15)

**Asked:** "Please review gifted fermi. Study and rewrite"

**Found:** `claude/gifted-fermi-mazp4k` split off on 2026-11-25. Its own work
is seven commits; the rest came in through merges of `wizardly-ride`, which the
author already ruled out. The seven: enemy templates regrouped into General
Tier 0–3 and Slave Lords with a category catalog; a template list at the repo
root; an equipment loadout for every humanoid template; gear for undead; scroll
names; Spell Loadouts rolled at spawn, with a Spellbook item; Clerics picking 8
spell series (already on this branch). It is written against the old skill,
class and spell names and the old spell-selection rules, so nothing was merged.

**Done** (rewritten here, on the current rules):

- `docs/common/creatures/template_categories.yaml`: display name and order of
  the template categories. The category keys are unchanged, so the campaign's
  own templates keep their place; `general_red_tier` now reads "General Tier 0
  (Red)" and so on, Tiers first.
- 47 new templates (Tier 0: 12, Tier 1: 13, Tier 2: 11, Tier 3: 13) in four new
  files, `creatures_data_bestiary_tier_<n>.example.yaml`, filed under the
  existing General Tier categories. Skill names converted. New files, because a
  campaign's copy of an example file hides later changes to that example; a new
  file is copied into the campaign by the server the first time it loads.
- 45 equipment loadout tables and two magic-weapon option lists in
  `loot_tables.yaml`; every shipped humanoid template now names one, and the
  older Tier 2 and 3 templates have their Tier Attribute picks.
- Spell Loadouts, rewritten: `spell_loadouts.yaml` with current spell names,
  `Creatures::SpellLoadouts`, the template field `spell_loadout`. A spawn buys
  under Study Spells (Arcane Study or Spell Points) or picks as a Cleric does,
  so it never knows more than a character of its Class and level could. A
  loadout row may read `when: { spell: Fireball }`. The template sheet's Spawn
  Roll Tables show the loadout.
- Design, glossary and test docs for Creatures and Equipment; specs
  `spell_loadouts_spec`, `template_loadouts_spec`, `template_categories_spec`.

**Left out, on purpose:** the file and category renames (they would have left
the campaign with both the old and the new groups); the merging of Half-Orc
Soldier, Stockade Guard, Slaver Lieutenant and Common Goblin into their twins;
the Spellbook item (a Wizard here learns by Arcane Study and the Ritual book is
the only inscribable book); a second Carnivorous Ape (the campaign has one);
the template list at the repo root (it would go stale); Orc Patrol's change of
race. Arcane Shield is a draft here, so no loadout names it.

**Open:** the two Druid templates (Swamp Druid, Archdruid) came across; they go
if Druid leaves the live catalog.
