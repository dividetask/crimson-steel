# Thread log

- **Branch:** `claude/nice-tesla-ln9n7a`
- **Session:** `session_013XLu2c4Ju4Lx1mGsj9ZpCH`

Entries 1–17 were written on 2026-12-10, when the log rule was added, from the
thread's own record; their dates are the UTC dates of the commits they caused.

## 1. Review the other threads' work (2026-12-07)

**Asked:** several threads work on this branch; review what they push and offer
to fix what is wrong. The branch must be a working app before it is merged to
`main`. Priorities: combat first, then sheet tables and how values are
calculated, notes, a reliable wifi hotspot. New commits come first.

**Done:** reviews of each batch of commits, reported in chat; an hourly review
was scheduled (stopped by entry 9).

## 2. Darkvision tests, store spec, merge a branch (2026-12-07)

**Asked:** delete the Darkvision potion tests and the store recipient and sell
delete spec; pull and merge `claude/keen-dijkstra-cgxzmn`, whose documentation
changes then need coding.

**Done:** v0.111 (both deletions, the merge). **Standing:** no Darkvision potion
tests are added again.

## 3. Five rulings on potions, casts and channels (2026-12-08)

**Decided:** a cast is always a cast, never a channel; each cast of a held Spell
gets its own channel; a Potion's rank is at least its Tier + 1; timed Effects
end outside combat too; Potions and Scrolls use the best Skill.

**Done:** v0.115.

## 4. Best Skill, Spiritual Weapon, Resistance, Guidance, casting Skills (2026-12-08)

**Decided:** the best Skill is the one with the highest bonus, then the highest
Prowess; Wands and Rings use it and do not ask the DM; Spiritual Weapon's
strikes are melee and can be parried; Trivial Resistance gives +1 for a shorter
time; Grace, Vigor, Wit, Insight and Presence lay a Guidance bonus; each class
casts with its own casting Skill; Regeneration is caught up by a wait and by a
night's rest.

**Done:** v0.118, with the branch's v0.116 and v0.117 merged in.

## 5. Sorcerer, Bard Luck, inspiring anyone (2026-12-08)

**Asked (to start at 2 pm Pacific):** Evocation aligned for Sorcerers; a Bard's
Luck is cleared at their next turn whatever their condition; Inspire and
Unsettling Words work on any creature; review the other commits as usual.

**Done:** v0.127.

## 6. Three answers on reactions and channels (2026-12-08)

**Decided:** nobody reacts to their own action; Vessa swaps Arcana for
Evocation; a caster who cannot act loses every Spell and Effect it channels.

**Done:** v0.128.

## 7. Reaction Spells and Long Casts (2026-12-09)

**Decided:** a Long Cast takes both Main Actions each turn to maintain, with a
Maintain button, and ends when its caster cannot act.

**Done:** v0.131. **Open:** Reaction Spells on a caster's own turn list.

## 8. Review at 5:45 pm (2026-12-09)

**Asked:** review the recent commits at 5:45 pm Pacific. **Done:** reviewed the
native DM tablet commits; findings in chat.

## 9. Stop scheduled work (2026-12-09)

**Asked:** stop all scheduled work and wait to be asked. **Done:** the hourly
review is paused. **Standing:** nothing is scheduled unless asked.

## 10. Saving throws, dice colours, the reloading page (2026-12-09)

**Asked:** whether saving throws count as reactions (to be made clear in the
docs); explanations of two review findings: the tablet's dice colours and the
encounter page reloading while the DM types.

**Done:** explained in chat; settled by entry 11.

## 11. Saves are Free Actions (2026-12-09)

**Decided:** a Saving Throw is a Free Action; nobody reacts to their own action
nor to a reaction to it; a creature that cannot react makes no Strength or
Dexterity save; saves during a Long Cast are a to-do. The combat builder is too
buggy on a tablet and needs another approach; fix the dice colours as seen fit.

**Done:** v0.143 (the rule in the docs, the DM tablet sets the DM's dice
colour). **Open:** enforcing the Strength and Dexterity save rule in code; the
tablet combat builder (five questions asked, not answered).

## 12. Review the troubleshooting log (2026-12-09)

**Asked:** review the newest commits, above all
[troubleshooting_issues.md](../troubleshooting_issues.md). **Done:** reviewed;
findings in chat.

## 13. Circumstance box, merged skills, Lore (2026-12-09)

**Decided:** the DM's box shows the roll's current Circumstance (bonuses and
penalties combined); a typed value replaces them all; no Untyped bonus is left.
There is no Survival skill: it is part of Nature. Escape Artist merges into
Acrobatics, Sleight of Hand into Larceny, Ride into Athletics. A Set Skill
`lore_` takes Local Lore, Religion, Nobility, Linguistics, History,
Dungeoneering and Planes. This thread may edit `open_items.md` and
`thread_notes.md`.

**Done:** v0.156. Old keys are mapped when a creature is read; `data/` is not
edited.

## 14. Bard skills, Lore (Arcana), Lore (Nature) (2026-12-09)

**Decided:** Arcana and Nature are unaligned for a Bard; Lore (Arcana) and Lore
(Nature) are added: what Arcana and Nature know, without casting and without
survival skills. A sheet lists a Set Skill's instances only where the creature
has ranks. Perform's skills are defined. No bonus is untyped: list the feats
that give one.

**Done:** v0.157; the feats listed in chat.

## 15. Lore aligned, feat bonus types, knowledge checks, Perform (2026-12-09)

**Asked:** Lore aligned for Wizards and Bards; suggest bonus types for the
feats; buttons to roll knowledge (Lore) checks; suggest fixes to the Perform
skills and Versatile Performance.

**Done:** v0.158 (Wizard: every Lore aligned); suggestions in chat.

## 16. Feats, Perform, wording for the manual (2026-12-09)

**Decided:** in chat, describe a log entry in plain words, never by its number.
A sheet lists the Lores a creature has ranks in, plus one row for untrained
Lore. A Feat's Competency bonus raises the roll's own. Wind is removed; Use
Magic Device is Evocation; Handle Animal is Nature. Rules text is written for
the tabletop manual: nothing is removed because the app does not do it yet
(retraining for free stays, as a to-do for Level Up). A Bard must cast with the
Perform a Spell names.

**Done:** v0.159.

## 17. Jack of All Trades, Animal Handling, skill categories (2026-12-10)

**Decided:** Jack of All Trades (half the Bard's level as ranks in untrained
skills) applies to Perform checks; Animal Handling merges into Nature;
Versatile Performance is one chosen Perform, not all of them; build the skill
category buttons for the out-of-combat view.

**Done:** v0.160. **Open:** the rest of the out-of-combat view; Level Up does
not ask for the Versatile Performance pick.

## 18. Fewer comments, Keyboard, Mockery (2026-12-10)

**Asked:** stop adding unnecessary comments to YAML and code (three cited in
`creatures_advancement.yaml`); remove Keyboard; no two Versatile Performance
skills may offer the same two skills; advice on balancing them; Mockery was
meant to be under Comedy and Sing, perhaps documented in a notes file.

**Done:** v0.162. The cited comments and those this thread added that restated
YAML or code are removed. Perform (Keyboard) is gone; the ten remaining pairs
differ and a spec guards that. Mockery lists Sing and Comedy, as
[spells_review_notes.md](../spell_review/spells_review_notes.md) §8 has it.
Balancing advice given in chat; no pair changed.

**Open:** the other Bard spells that still list bare Perform
([open_items.md](../open_items.md) → *Bard spells still on bare Perform*).

## 19. Where the Versatile Performance pairs came from (2026-12-10)

**Asked:** look at `claude/wizardly-ride-tbxz4c` and
`claude/wizardly-allen-y2tj56`: the Versatile Performance pairs should have come
from there.

**Found:** `wizardly-allen` is fully merged here. `wizardly-ride` (the old spell
thread) has 154 commits that never reached this branch. Its pairs match this
branch's except two: Dance is Acrobatics and Athletics there (Evocation here),
and Ventriloquism has Sing's pair there (Deception and Stealth here). Its
ability text still lists the nine original types. It also gives Grease, Timely
Inspiration, Resistance and Blur an instrument and a performance, has the Jingle
and Rending Chord series, and describes each Perform as an instrument or a
performance ("Brass/Drone").

**Done:** nothing changed. **Open:** the author's answers on Dance,
Ventriloquism, the four spells' pairs and that branch's Perform descriptions.

## 20. Answers on the pairs, the Perform spells and the old branch (2026-12-10)

**Decided:** Evocation does not let a Bard cast any Spell: it lets anyone use any
Scroll, as Use Magic Device does, and only a Sorcerer casts with it; a Bard's
own Spells are cast with Perform. Dance keeps Acrobatics and Evocation;
Ventriloquism keeps Deception and Stealth. New pairs: Act (Disguise, Stealth),
Comedy (Deception, Larceny), String (Persuasion, Perception), Brass (Intimidate,
Athletics). Timely Inspiration stays a general Bard Spell; a Spell held to
certain performances should never be a Bard-only Spell. Bring over the old
branch's Perform descriptions and instrument marking. Move Jingle and Rending
Chord.

**Done:** v0.164. The four pairs, in the config and the ability's text. Perform's
Skills carry the old branch's descriptions, the instrument or performance mark
and the "Brass/Drone" name, shown wherever a Skill is named. Jingle and Rending
Chord are in the catalog as the old branch had them. Grease, Resistance and Blur
list their pair beside their other skills.

**Open:** Mockery, Hearsay, Jingle and Rending Chord are held to a pair and list
no other skill, against the rule above: asked whether each goes back to any
Perform or gains another skill ([open_items.md](../open_items.md) → *Bard spells
and their Perform*).

## 21. Timely Inspiration back on its pair (2026-12-10)

**Decided:** disregard "a Spell held to certain performances should never be a
Bard-only Spell" (entry 20). Timely Inspiration is a specific performance Spell
again.

**Done:** v0.168. Timely Inspiration lists Brass and Dance. Mockery, Hearsay,
Jingle and Rending Chord keep their pairs; the question on them is closed.

## 22. Troubleshooting issues 2 and 3 (2026-12-10)

**Asked:** look at [troubleshooting_issues.md](../troubleshooting_issues.md),
address issue 2 (the website took a minute or more to load a sheet) and issue 3
(combat control from the website is slow; set what is left of a creature's
Combat Pool, Mana and magic toxicity from the website as initiative is set; a
Start Turn button replaces the automatic start of a turn), then record the
commit and notes in that file.

**Found:**

- Issue 2. Every DM page held one live-update connection, and a browser opens
  six connections to a server at most. Measured on the author's server state
  (commit `1142aa3`): a sheet loads in 0.1–0.2 s in a clean browser and with two
  other DM tabs open; with five other DM tabs open it did not load in 120 s.
- Issue 3, slowness. After Set, Start Turn or End Turn the Encounter page loaded
  twice: the notice of its own change arrived while the new page was loading,
  the page loaded itself again, and the first load was thrown away. Measured:
  1.4–1.5 s from click to page; 0.5 s once fixed. The initiative editor also
  rendered the page once on the server before loading it.

**Done:** v0.181.

- One tab of a DM browser holds the live-update connection and passes each
  notice to the others; the next tab takes over when it closes.
- The Encounter page no longer loads itself again for its own click; the
  tracker's editors no longer follow the server's redirect.
- A double-click on a creature's Mana, Tox or Pool cell in the Combat Tracker
  sets what is left (magic toxicity: the counter itself).
- Start Turn: a turn handed over by Start Combat, End Turn or Set waits. The
  builder shows the saves that are due and a Start Turn button, and nothing
  else; the button fills the Combat Pool, ends the Luck, runs the upkeep and
  grants the Main Actions, and the saves are then hidden. The DM tablet has the
  same button on anyone's turn; the phone of the player whose turn it is reads
  *Waiting for the DM to start your turn.* and offers nothing.

**Decided by me, not by the author** (each is asked in the reply):

- "Until the start of turn button is shown" is read as "pushed".
- Set on the creature that is already acting changes nothing; Set on another
  always hands over an unstarted turn.
- A creature that cannot act is still passed over by End Turn, with its upkeep
  and the end of its Luck, without a Start Turn.
- End Turn on a turn that was never started starts it first, so its upkeep and
  Effect durations are not lost.
- A save nobody rolled before Start Turn is hidden, and rolled by the server at
  End Turn, as before.
- A fight saved before this change counts its current turn as started.
- Magic toxicity set by hand applies nothing that crossing the threshold does.

**Open:** issues 4 and 5 in the same file are not part of this instruction.

## 23. Saves at the start of the turn; start-of-turn effects once a turn (2026-12-10)

**Decided:**

- Saves are rolled at the start of the turn, not the end. Some saves take an
  action to make; a Bleeding check is made at the start of the turn.
- When the DM changes whose turn it is by hand, whether Start Turn is asked
  depends on whether that creature's start-of-turn effects have already
  happened: stepping back to Stumpy after he has gone must not do them again.
  A flag records it.

**Done:** v0.184.

- Start Turn rolls every due save nobody rolled, before anything else. End Turn
  rolls none; a phone's End Turn no longer rolls the other creatures' saves. A
  creature that is passed over has its saves rolled as it is passed over.
- Each Combatant records the Time Tick in which its turn was last started, its
  upkeep last ran and its turn was last ended. A turn handed to a creature that
  has already acted in this Time Tick goes on as it was left, with no Start
  Turn; one that has not acted waits for Start Turn.

**Decided by me, not by the author:** a turn stepped back to is not ended
twice either (the second End Turn only moves on), since ending it again would
count its timed Effects down twice and drop a cast or a channel it had kept up.

**Open** ([open_items.md](../open_items.md) → Engine): End Turn on a turn never
started; creatures that cannot act; a save rolled by the server is not shown
anywhere; magic toxicity set by hand.

## 24. Automate Turn; no End Turn before Start Turn; typed toxicity; NPC saves (2026-12-11)

**Asked** (my two open choices explained, then answered):

1. End Turn is not shown until Start Turn has been pressed. A button that
   automates a turn moves through it quickly without public rolls: it does the
   automatic start of turn and also ends the turn. Typically for an
   incapacitated creature, which does nothing but roll saves and take damage.
2. Typing a toxicity value sets the value and does nothing else, unless the
   number is enough to kill the creature.
3. An NPC's saves for bleeding and other afflictions are not shared with the
   players. The DM needs no graphics for them either: showing their effects,
   with the option to change the effects, is sufficient.

**Done:** v0.214.

- End Turn is offered nowhere before Start Turn: the Next Turn control under the
  Combat Tracker is hidden and its route does nothing until the turn has
  started.
- Automate Turn, beside Start Turn on the website and under it on the DM
  tablet.
- A typed toxicity that is enough to kill kills (it already read as dead; what
  the creature was channelling or casting now ends at once too).

**Not built, asked:** point 3. Nothing is shared with players today, and the
server's rolls show no dice. How the DM changes a save's effects, and whether a
Player Character's saves stay rolls, are not settled. Also asked: whether a
creature that cannot act should stop for Automate Turn instead of being passed
over.

## 25. Saves before a turn: listed, rolled, editable; players roll their own (2026-12-11)

**Asked** (answers to my four questions):

1. Each creature rolls its own save. The DM sees a list of the saves to roll,
   each with a button, and under it Roll and Automate Turn. Roll rolls every
   affliction and puts, in place of the list, the damage dealt and the new
   Potency numbers, editable; Roll itself becomes Start Turn. With no
   affliction there is no Roll, only Start Turn. Automate handles everything
   and ends the turn with no more input. Roughly the same on the DM tablet and
   the website. On a player's own turn the phone shows the afflictions for them
   to roll, with *waiting for DM*; the DM may fudge and set the Circumstance,
   and approves as usual.
2. A player's affliction saves are public by default and rolled as any other
   check; an automate button, the player's or the DM's, rolls all of them
   silently, for the player and for the others.
3. Yes: a creature that cannot act stops and waits for Automate Turn.
4. Yes: a turn stepped back to is not ended twice.

**Done:** v0.217.

- Website and DM tablet: the list, a Roll per save, Roll in Start Turn's place
  until every save is rolled, Automate Turn. No dice anywhere on the DM's side.
- A player's saves are roll prompts on their phone, locked until the DM
  approves each (fudge, Circumstance), then thrown on every phone. *Automate
  saves* on the phone and *Roll for <name>* on the DM's side roll them without
  dice.
- End Turn stops on a creature that cannot act; only the dead are passed over.

**Decided by me, not by the author:**

- A rolled save applies nothing until Start Turn: the numbers shown are what
  it will do, so changing them needs no undo. A roll is forgotten if the turn
  goes to someone else before it starts.
- A player's dice are shown to the other players as soon as they are rolled,
  with no second Confirm: the DM approved the Roll beforehand.
- The phone's *Automate saves* rolls the saves and does not end the turn; the
  DM's *Automate Turn* does both.
- The dead are still passed over.

**Open** ([open_items.md](../open_items.md) → Engine): no damage card for a
save's damage; no Luck on a player's save; the app's new screens are compiled,
not run on a device.

## 26. Review of the other threads' commits of the last two days (2026-12-11)

**Asked (4:33 pm Pacific):** "Wait until 7pm tonight PST and go through each
commit made by the other branches in the last couple of days and check them
for issues or concerns."

**Done at 7 pm:** every commit since 2026-12-09 19:00 Pacific that is not this
thread's and not a build commit was read (about 90, all on this branch; no
other `claude/*` branch had a commit in that time). The full test suites were
run on the tip: 2505 rspec examples and 92 node tests, no failure. No build
failed in that time.

**Fixed here** (this thread's own code): since v0.223 a player's save card
before a turn no longer said it waits on the DM, because the phone now takes
that line from the server and the save prompts did not send it. They do now
(`waiting_for`).

**Reported to the author, not changed** (each still true at `8c2764bb`):

Combat and rules

- The −2 for armour or a weapon a class is not trained in (`d12d428c`) lands
  on Stumpy (Plate mail; Cleric lists Light, Medium, Shield) on every Roll, and
  on Lysander with the Longbow. The sheet still shows the weapon without it.
- A healing Potion adds its Spell's toxicity on top of the item's
  (`1f06a5e6`); the phone and the DM's potion list still name the item's
  alone (6 shown, 16 landed for a Tier 2 Potion of Heal).
- A positive cast refused for toxicity still reduces bleeding and costs its
  Mana, and no screen says which target was refused.
- Toxicity lands on a target that made its Save against a forced Spell. Not
  ruled on. Harm's Save reads `success: half`; the engine knows only
  `halved`, so a made Save negates it.
- A Potion's or Oil's toxicity is scaled by the user's Tier, not the
  target's.
- A Feat's Damage Resilience after a failed Block (`4ac58433`) is shown on
  the damage screen and not used when a weapon attack's damage is split.
- Improved Initiative raises its die before Luck rerolls.
- Intuitive Caster is offered where no Spell fits it: the picker dead-ends.

Players and the DM's pages

- A New Character's name is stored as typed and shown unescaped on the DM's
  pages; no length limit on the server.
- The Skills step shows Aligned for Lore skills the class does not align.
- A slow preview reply can overwrite a newer one on the New Character sheet.
- Two New Characters confirmed at the same moment: the second gets an error
  and must tap again.

Speed

- The app's Glossary takes the server 650–800 ms each time it is opened (the
  page takes 37 ms); the same tablet's other requests wait behind it.
- The tablets' logs show first fetches of 1.1–1.5 s; no issue records it.

Records and data

- `data/devices.json` holds two devices with no name, added by a test run
  (`4ac58433`).
- Issue 1 links four logs that were deleted; issues 5 and 6 have no status;
  the issues file still names v0.171 b as the build under test.
- Two `docs/common` files link into `docs/project`
  (`character_creation.yaml`, `race_descriptions.yaml`).
- `spec/feats/feats_spec.rb` fails when run by itself (a missing require).
- The sheet says "martial prowess" where it means ranks; a classless
  creature's saves all read Good Save on the DM tablet.
- Record-keeping commits without a version bump; three doc comments moved
  onto the wrong method.

## 27. Rulings after the review; sanitize all inputs; the other findings (2026-12-18)

**Asked** (after entry 26's report):

1. "Stumpy has taken a racial feat granting him heavy armor proficiency. I
   know that isn't recorded, but we need to record it"
2. "Elves gain proficiency with longbows and rapiers. This is a racial trait,
   and as a result he can use them"
3. "Healing potions are supposed to land the toxicity of the potion + the
   toxicity of healing, so that is desired. Please correct the UI so it
   properly displays this"
4. "Please add a message indicating when a heal failed. This message should go
   to both the DM and players"
5. "Please correct harm to be halved not negated"
6. "Making a save should negate the toxicity. I assume you are referring to
   Harm here as Harm is the only spell that inflicts toxicity and requires a
   save"
7. "Please make improved initiative take effect after luck rerolls"
8. "Remind me what Intuitive Caster does?"
9. "Please sanitize all inputs"
10. "Please correct any other issues you found"

Then: "Something went wrong while you were working. Please continue from
where you left off." Nothing had been saved; the work was started again.

**Done** (v0.293 a):

1. Already recorded by another thread (`0e76ed8c`: Armor Training from the
   dwarf's bonus racial Feat). Checked by running: Stumpy's Plate mail gives
   no penalty.
2. `elven_weapon_training`, a racial Ability of every elf
   (`creatures_race.yaml`, `modifier_abilities.yaml` with
   `weapon_proficiencies: [Longbow, Rapier]`), read by
   `EquipmentTraining.weapon_proficient?`. Checked by running: Lysander's
   Longbow gives no penalty.
3. The phone's item card and the DM's item list show the item's toxicity plus
   its Spell's (`item_toxicity_on`); the item's part goes by its target's
   Tier, as equipment_design.md already said, not its user's.
4. The outcome line of an action ends "It failed on <name>: too much magic
   toxicity." (DM's result, every tablet's news, History); the DM's result
   lists the target as *Failed: too much magic toxicity*. A refused target
   gets nothing of the Spell: its bleeding is no longer reduced.
5. Harm's save read `half`, which the cast read as negated: now `halved`, and
   both spellings are accepted.
6. A target that made its Save takes none of the cast's toxicity.
7. `Initiative.resolve` hands the dice to Improved Initiative after Luck.
8. Answered in chat.
9. [input_cleaning.md](../input_cleaning.md): a filter before every route
   cleans what a player's device sends (one line of plain text, no `<` `>` or
   control characters, bounded lengths, a JSON body must be an object, 1 MB);
   New Character name rule (40 characters; letters, numbers, spaces,
   apostrophes, hyphens, periods), Skills and domains checked; the Roll Log
   and roll requests bring every field to its type; log headers, the
   User-Agent, screenshots per upload bounded; another app's id can no longer
   be taken over with `X-Crimson-Previous-Device`; loot forms take a ground
   pile only and only the DM gives more than a pile holds; names and JSON
   attributes escaped in eleven views and one script.
10. Shield Focus's Resilience against a failed Block now widens the weapon
    hit's Severity buckets, as the result already reported. Intuitive Caster
    (any Feat) is not offered while its Choice has nothing to choose. Each
    Creature id is handed out once. The app's Glossary is parsed once (0.94 s,
    then 0.07 s). Four devices with no browser name removed from
    `data/devices.json` (two more had been added since the review). Dead log
    links in the issues file made plain names. `docs/common` no longer points
    into `docs/project` (three files). `feats_spec.rb` runs by itself. "martial
    ranks" on the Combat Pool card. Stray comments moved or removed (two
    Ruby, one Kotlin). App: a Lore subject shows its own rate
    (`skill_rates`), only the newest preview reply is shown, no Good Save tag
    on a Creature without a Class.

**Not changed, reported:**

- Stumpy's Battleaxe takes the −2: a Cleric is trained with simple weapons
  and its deity's favored weapon, and no deity names one.
- A refused heal still costs its Mana, and a refused Potion is still used up.
- Lesser Harm's damage is bucketed like a weapon hit with Threshold 0
  (1 minor / 1 moderate / 4 major of 6), not dealt as minor damage.
- The sheet's Skill rows show the Skill's own ranks, not borrowed ones.
- The tablets' slow first fetches: the logs that showed them are gone.
- The gaps listed in input_cleaning.md → *Known gaps*.

Checks: `bundle exec rspec` 2733 examples, 0 failures; `npm test` 92 pass.
