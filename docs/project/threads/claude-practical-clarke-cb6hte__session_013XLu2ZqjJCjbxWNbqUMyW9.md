# Thread log

- **Branch:** `claude/practical-clarke-cb6hte`
- **Session:** `session_013XLu2ZqjJCjbxWNbqUMyW9`

## 1. Bring the docs to `main`, cleaned up and reviewed (2026-12-19)

**Asked:** "Version 0.2." Bring all the work into `main`, in several pieces. Review
the other branches, `TEMP-PRODUCTION` and `claude/temp-main` included, and the
tablet interface rework of `session_013XLu2ZvEAGYP411XQuFFQU` in particular.
First piece: migrate `CLAUDE.md` and the docs, clean them up as far as possible,
and review them for issues and inconsistencies; the author pushes that commit to
`main` by hand. The interface must be written clearly and concisely.

**Found:** `claude/temp-main` (`ce97cca3`) holds everything `PRODUCTION`,
`TEMP-PRODUCTION`, `temp-main` and `testing-prod` hold. Three commits are on no
branch that reaches it: `cd2f8bba` (the inventory routes' ownership check),
`368994ee` (rulings and input cleaning), `e78e9809` (Healing domain Spells).

**Done,** on a branch from `main`, in three commits:

1. Every `.md` under `CLAUDE.md`, `TODO.md` and `docs/` as on `claude/temp-main`,
   unchanged. YAML and JSON stay with the code: `main`'s code reads its own. The
   four `*_explainer.md` that `main`'s `lib/explainer_docs.rb` reads are kept.
2. The documents of `cd2f8bba` and `368994ee`.
3. The clean-up:
   - `CLAUDE.md` reorganized; every rule kept.
   - `android_app.md` (72 KB) split: a short hub, and `app_layout.md` (the
     redesign as one spec, checked against the Kotlin), `app_connecting.md`,
     `app_sheet.md`, `app_actions.md`.
   - `action_flow.md`, `device_assignment.md`, `scenes.md`, `menu_layout.md`
     brought in line with the redesign (*tablet*, Recent Action, the red tab).
   - Every other document read against the code and YAML of `claude/temp-main`;
     typos, dead paths, old names and literals fixed.
   - `open_items.md` and `troubleshooting_issues.md`: entries the code has
     overtaken corrected.
   - `docs_review.md`: what the review found and did not change.

`bundle exec rspec` on `main` with the docs in place: the same 3 failures as
before them (`dm_out_of_combat_spec.rb:213`, `:225`,
`store_recipient_and_sell_delete_spec.rb:56`).

**Open:** everything in [docs_review.md](../docs_review.md): the rulings, the
ten changes made without one, the notes recommended for deletion (nothing was
deleted), and the three commits to port. What "Version 0.2" names. How the code
is to be split into the next pieces. The branch has no `android/`, so no version
was bumped and the build automation has nothing to build.

## 2. Answers: YAML too, notes removed, interface rulings (2026-12-19)

**Decided:**

1. **Version 0.2** is the APK's version number once everything is migrated to
   `main`.
2. The YAML moves with the `.md`, as far as it can without breaking `main`;
   report where it breaks. Consider merging YAML files where it fits.
3. Remove the notes that have served their purpose. The thread logs stay.
4. Bring the stranded work.
5. Vitals come before Skill checks. **Adjust a creature** is in a Social
   Encounter too. Fix the tab title in the *Your move* notice.
6. The "(author, date)" stamps: the author asked what they are. Explained; not
   decided.
7. Still on the docs until the author has them on `main`.

**Done:**

- **YAML.** Each of the 53 changed or new YAML and JSON files was tested on
  `main`'s code, alone and together. 37 came over (`main`: the same 3 failing
  specs, every page answering as before). 16 are held back: they break `main`
  until `lib/` and `spec/` follow. Which, and why:
  [docs_review.md](../docs_review.md) → *YAML and JSON*. Merge candidates are
  listed there; none is merged, since all but two need a code change.
- **Notes.** Removed: `TODO.md`, `hardcoded_values_audit.md`,
  `production_data_todo.md`, `feat_review.md`, `thread_notes.md`,
  `spell_rework_handoff.md`, `spell_rework_other_threads.md`,
  `spell_priority_next_session.md`, `spell_review/spells_review_notes.md` and
  the two generated spell reviews under `docs/review/`. What was still open in
  them is in `open_items.md` (*Questions the author has not answered*, *Spells
  awaiting the author*, *Phone connection and hotspot*).
  `spell_rework_context.md` keeps the author's rulings only.
- **Stranded work.** The scenario documents of `claude/friendly-mendel-yarzhf`
  are in `docs/project/scenarios/`, marked as describing a harness `main` does
  not have. `e78e9809` (nine Spells for the Healing domain) could not be
  applied: `deities.yaml` no longer has a Spell list on a domain.
- **Interface.** `app_layout.md` and `device_assignment.md` state the two
  rulings; both are under *Not built yet*, since the app is not on this branch.
- `CLAUDE.md` → *Build versioning* names Version 0.2.

**Open:** whether domains grant Spells again (for `e78e9809`); the stamps;
whether 0.2 is written `v0.200`; the 16 YAML files and the three code ports wait
for the code pieces; the two app fixes wait for the app piece.

## 3. Domains, the version, the merges (2026-12-19)

**Decided:**

1. The stamps: the author still does not know what they are. Explained again.
2. **A domain grants Spell options, not Spells:** it lets Spells be picked and
   grants none.
3. The APK's number is not this task's: the docs do not carry it.
4. Merge the YAML files.

**Done:**

- The rules already said this of domains (creatures_design.md → *Deities and
  domains*); one stale sentence in the same document now agrees. `e78e9809`
  is not applied as written: its Spells are to take `Healing` in their
  `domains` when `spells.yaml` reaches `main` (`open_items.md` → *Spells
  awaiting the author*).
- `spell_review/spells_proposed_next_session.yaml` is Part 4 of
  `spell_review/spells_not_approved.yaml`.
- **Not merged, and a correction:** the eight creature example files. Entry 2
  called that merge free of code. It is not: the campaign's
  `data/creatures_data_general_red_tier.yaml` stands in for the example of the
  same name, so a merged example would load beside it and double every Red
  Tier creature. `creatures_data.example.json` is read by no code, but the
  campaign's `data/` holds a copy of it, so it is the author's to drop. Both
  stay as they are.

**Open:** the stamps; Surgery for the Healing domain (the whole series, or the
Standard version alone, as the commit had it); the other merges, with the code.

## 4. Stamps out, whole series, the creature files (2026-12-19)

**Decided:**

1. Remove the stamps.
2. A domain always opens the entire Spell series, never single versions.
3. The creature YAML files may be fixed as needed.

**Done:**

- The 90 "(author, date)" stamps are out of 16 documents (the thread logs keep
  theirs). Where a stamp carried words of its own, the words stay.
- `open_items.md` → *Spells awaiting the author* says whole series for the
  Healing domain; the rules already spoke of series.
- The four General and four Bestiary template files are
  `creatures_data_general.example.yaml` and
  `creatures_data_bestiary.example.yaml`, the 63 records unchanged. `main`: the
  same 3 failing specs. On `claude/temp-main`'s loader with the campaign's
  `data/`: the same 157 creatures before and after, with a warning for each of
  the eight Red Tier templates the campaign holds a copy of.

**Open:** fold `data/creatures_data_general_red_tier.yaml` into
`data/creatures_data_general.yaml`, in `data/` and in `pending_issues/*/data/`,
when those are brought (`open_items.md` → *Data*).

## 5. The branch is `main` plus docs, nothing else (2026-12-19)

**Asked:** why the reports spoke of other branches not being broken; this
branch is not to modify `main` or `claude/temp-main`, and holds `main` plus the
docs only.

**Answered:** neither branch was pushed to. The specs ran on this branch, to
show `main` still works once the docs are merged in; the newer loader ran in a
scratch copy of `claude/temp-main`, since discarded. This branch differs from
`main` in `CLAUDE.md`, `docs/` and `android/build-logs/build.log` (the build
automation's, to be left out of `main`).

**Open:** `claude/temp-main` moved after the import (to `87c8046f`; 7 files
under `docs/` and `CLAUDE.md` changed). Whether to bring them was asked, not
answered.

## 6. A diff to review (2026-12-19)

**Asked:** a diff of `main` and this branch.

**Done:** the diff and a file list were made outside the repo and sent; the
compare page on GitHub shows the same.

## 7. Define each Skill's action categories (2026-12-19)

**Asked:** define each Skill's action categories globally (Survival: tracking,
making shelter…), so the Skill Specialization work of the `claude/temp-main`
thread is one definition and later rules can use it. Draw on D&D 3.5 and 5e and
Pathfinder 1e and 2e for the common checks; the 3.5 skills that the later games
folded together simplify the work.

**Answered back:** five questions (what "combined" means, how deep, whether
every check must fall in one category, whether the confirmed parts stand, the
Set Skills).

## 8. The answers; Skill Uses written (2026-12-19)

**Decided:**

- Base attack bonus of the other games is the Martial skill here.
- One Skill Specialization for most Skills and one School Specialization for
  the magic Skills; a magic Skill, Perform among them, may offer both.
- A name, a line and the common checks for each category; no rules per check
  yet.
- Every check in exactly one category where possible; report the outliers.
- Redraw the confirmed parts freely.
- The Set Skills keep a freely named choice; the author asked for an opinion.

**Done:**

- `docs/common/proficiencies/skill_uses.yaml`: the **Skill Uses** of all 26
  Skills, each with a description and its common checks. Four Magical Uses
  (spellcasting, concentration, rituals, reading magic) for every Magical
  Skill. Craft, Game, Lore and Perform take a Use the player names. Every
  Profession shares three (the opinion given). Martial has none: a weapon
  group narrows it.
- `proficiencies_design.md` → *Skill Uses* (player text, a table per Skill,
  the rules, the catalog's shape); glossary and tests.
- `docs/project/feats.md` → *Skill Specialization (planned)*: the parts table
  gives way to the catalog. `feats.yaml`: the Feat's text says Use, and no
  longer offers a spell school.
- `docs/project/skill_uses.md`: which skills of the four games each Skill takes
  in, what no Skill covers, and ten points to rule.
- The category is called a **Use**: "Skill Category" and "Action" already
  mean other things.

**Open:** the rulings in `skill_uses.md`, the first being whether Combat
Maneuvers are Athletics (as the rules have it) or Martial. Nothing reads the
catalog; a Roll does not name its Use yet.

## 9. Maneuvers, Steal, Disarm, raw force (2026-12-19)

**Asked:** what "keep Athletics" meant (nothing removes the Skill; the question
was which Skill a Maneuver is rolled with). What a feat of strength would be,
and whether Athletics is overloaded and Maneuvers should be a Skill of their
own; Steal might be Larceny.

**Answered back:** a feat of strength is the plain Strength check; Maneuvers
are better left in Athletics (everyone must resist them, Trip and Grab are
Feats already, Athletics is thin without them); taking fits Larceny, knocking
away fits Athletics as Disarm.

**Decided:**

- Maneuvers stay in Athletics, except Steal. Never Martial.
- Steal is Larceny. Disarm is added to Athletics.
- Athletics is encroaching on Strength checks: scale it back, no *feats of
  strength*.

**Asked, open:** whether one Skill per Attribute should let Skill
Specialization improve the Attribute Check instead of the Skill check.

**Done:**

- `skill_uses.yaml`: Athletics loses *feats of strength* and *steal*, gains
  *disarm*; Break Free is under *grappling*. Larceny gains *steal*.
- Combat Maneuvers (design, config, glossary, tests): Steal is a Larceny
  check that takes the item; Disarm is an Athletics check that knocks it away,
  with the +2 knocking had (`Steal Knock Bonus` → `Disarm Bonus`). The target
  resists either with Athletics.
- `encounter_design.md`, `check_resolution_design.md` ("Athletics or Martial"
  is gone), `rulebook_index.md`, `proficiencies_design.md` aligned.
- `skill_uses.md`: a *Ruled* section; the open rulings renumbered.

## 10. No attribute Feat; the Attribute Check; "Initiating Roll" retired (2026-12-19)

**Decided:**

- Forget the Feat that would improve an Attribute Check.
- "Initiating Roll" is retired for the primary roller. Casting a Spell usually
  makes its target the primary roller; a Spell cast like a weapon attack makes
  the caster primary.

**Asked:** how to fix the gap that the Attribute Check has no rule text.

**Done:**

- `proficiencies_design.md` → *Attribute Checks*, written from what the code
  does (Prowess is the Attribute Contribution alone; no ranks, no untrained
  penalty, no Floor Ability); glossary and two tests.
- The retired wording is out of `abilities_design.md` (the cast), three
  passages of `encounter_design.md` and the closing line of Dice Resolution
  (design and explainer).

**Asked back, open:** in the Check Resolution chapter "Initiating Roll" also
names the first Roll of the Supporting side, which is not always primary (a
casting check a save answers). 60 uses there, and "Defending Roll", wait for
the author's ruling on what replaces the position's name.

## 11. Primary roller first; the saver must net two (2026-12-19 and 20)

**Decided:**

- The primary roller is listed first in a Check (not a rename of the position).
- When a Spell is cast, the target rolls its save and the caster the spell
  check. The target must net two Successes (the Default Success Threshold) to
  save; anything less and the Spell takes effect. The author noted this differs
  from what `main` says.

**Done:**

- Check Resolution (design, explainer, tests, glossary) and the common
  glossary: "Initiating Roll" is the **Primary Roll**, the first Roll of the
  Check, made by its primary roller; "Defending Roll" is the **lead Opposing
  Roll**. A save answered by a cast lists the save first and the casting check
  opposing. A Spread Check holds the saves as its Supporting Rolls and the
  caster's Roll opposing; a burst is an Attack Roll and a Spread Check sharing
  one casting Roll.
- Kept: a save answered by a Roll fumbles by its own Roll alone, not by losing
  to the cast; Spell damage still reads the casting Roll's own Successes.
- `abilities_design.md` (the cast's steps, *Saves and spell attacks*),
  `encounter_design.md` (the kept `margin`, save-based Spells, a fumbled Save,
  building a Saving Throw) and the tests whose results turned
  (`encounter_tests.md`: saves for half, the aimed cone's margins, a fumbled
  Save).

**Open:** the code on every branch still makes the cast net the Threshold
(`open_items.md` → *Engine*). Whether a Combat Maneuver is the target's Check
or the attacker's (`open_items.md` → *Rules that disagree with each other*).

## 12. Save, defense, resist (2026-12-20)

**Asked:** if the attacker is the Primary Roll, the target's Roll cannot be
called a saving throw; is there a clear, unambiguous way to handle it?

**Answered back:** let the word say whose Check it is. A **save** is the
target's own Check (the target must net the Threshold). A **defense** answers
an attack (the attacker must). A **resist** Roll answers a Skill with a Skill
(the one attempting must; both are primary).

**Decided:** apply the naming rule. Combat Maneuvers are the attacker's Check.

**Done:**

- Check Resolution: the three words in a table; Combat Maneuvers out of the
  Saving Throws and under Opposed Skill Checks; a save is always named for an
  Attribute, a Roll with a Skill is never one. Glossary: Defense, Resist Roll.
- Combat Maneuvers: the attacker's Check, the target's Roll a resist Roll; a
  test. Proficiencies: the same for Opposed Skill Checks.
- "Combat Save" is **defense** in Magic, Combat, their glossary and tests, and
  the Spell rulings. `spell_review/pc_spells_review.md` keeps the old word: it
  records what was found then.
- `open_items.md`: the maneuver contradiction is settled and removed; the
  held-back `modifier_abilities.yaml` wording is noted.

## 13. Two words, not three (2026-12-20)

**Asked:** call it a defense roll, not a resist roll, to have fewer terms.

**Done:** "resist Roll" is gone. The target's Roll is a **save** (its own
Check) or a **defense** (someone else's Check: a Dodge, Block or Parry against
an attack, or a Skill answering a Skill). Check Resolution, Proficiencies,
Combat Maneuvers, the glossaries and `skill_uses.yaml` say "defends". A
defense in an Opposed Skill Check still keeps its Starting Value; one against
an attack does not.

## 14. The open questions; three answered (2026-12-20)

**Asked:** a reminder of every open question. Sixteen were listed.

**Decided:**

1. Disarm has no bonus. A Steal takes a −2 penalty instead, taking being harder
   than forcing a drop.
2. A Steal is defended with Athletics.
3. `claude/temp-main` pulls this branch's work periodically (it merged it on
   2026-12-20, up to `5ea93e72`). This branch pulls theirs before its changes
   are moved to `main`, not now.

**Done:** Combat Maneuvers (design, config, tests): `Disarm Bonus` is gone,
`Steal Penalty: -2` is added. `skill_uses.md`: the three points are under
*Ruled*.

**Open:** points 4 to 16 of the list (the Skill Uses choices, what no Skill
covers, a save's fumble, Knock Back and the bite as saves, area Spells' Target
Number, the 44 rulings of `docs_review.md`). The notes removed here are still
on `claude/temp-main`.

## 15. Break Free, traps and doors, auras (2026-12-20)

**Decided:**

- (4) Break Free is Athletics or Acrobatics, whichever is better.
- (5) Traps and secret doors are split between Perception and Investigation,
  the more difficult or complex being Investigation's. The Rogue's ability
  should say it works on both. Being a focused part of Perception, it should
  probably be Focus; maybe bonus types should follow scope alone, not source.
- (6) Anyone of Tier 1 or higher senses auras. It is a sixth Use of
  Perception, and Stealth and Disguise each get a Use for auras.

**Done:**

- `skill_uses.yaml`: Break Free under Acrobatics' *escaping* too; plain traps
  and secret doors in Perception's *sight*, difficult or complex ones in
  Investigation's *searching*; Perception's *auras* open to Tier 1 and up;
  Stealth and Disguise gain *auras*.
- Break Free in `encounter_design.md`, `feats_design.md`, `app_actions.md`.
- `skill_uses.md`: three points ruled; `open_items.md`: the code rolls
  Athletics only.

**Asked back, open:** whether to define Training and Focus by scope (the
stacking consequence is in `skill_uses.md` → *To rule*), and whether Held's
Strength penalty should weigh on an Acrobatics Break Free.

## 16. Traps, getting answers, naming Spells, forgery, cheating (2026-12-20)

**Decided:**

- Perception only notices plain traps and does not work them out.
  Investigation works out how one works and finds plain and difficult ones,
  but is not passive. Larceny can disable a trap without that.
- (7) Persuasion and Intimidate convince someone to talk; Investigation is
  the right questions and the added insight.
- (8) Naming a Spell another creature is casting is Lore (Arcana) or the
  Skill used to cast it.
- (9) Concentration is a Use. (11) Evocation covers scrolls too.
- (12) Making a forgery should be Linguistics. Cheating is the Game skill's.
  Asked for a few options for a Constitution skill.

**Done:**

- `skill_uses.yaml`: Perception's *sight*, Investigation's *searching* and
  *interrogation*, Larceny's *traps*, Persuasion's and Intimidate's talking
  checks reworded; `game_` gains *Cheating*; forged documents leave
  Appraisal's *fakes*; a Set Skill's `defined` gives Lore (Arcana)
  *identifying spells* and Lore (Linguistics) *forgery*.
- `proficiencies_design.md` and `_tests.md`: the traps rule, the two Lores,
  the `defined` field, passive Checks.
- `skill_uses.md`: seven points moved to *Ruled*; the Constitution Skill
  options under *To rule*. Scrolls were already an Evocation Use.

**Open:** which Constitution option; Profession's shared list; the added
Uses; tying up and knots; bonus type by scope; Held's penalty on an
Acrobatics Break Free; points 13 to 16 of the earlier list.

## 17. Ciphers and forgeries to Investigation; Endurance added (2026-12-20)

**Decided (changing entry 16):** ciphers and forgeries are Investigation's,
not Linguistics'. Add Endurance: Barbarian, Ranger and Fighter have it;
Unaligned for Druid. Asked which other Classes.

**Done:**

- `skill_uses.yaml`: Investigation gains the Use *documents* (ciphers and
  forgeries, made and caught); Lore (Linguistics) loses its own Use; new
  Skill `endurance` (marching, breath, privation, exposure, labor), which
  takes *Enduring heat or cold* from Survival's *shelter*.
- `proficiencies_design.md` and `_tests.md` to match, with the line between
  Endurance and the Constitution save.
- `skill_uses.md`: both ruled; the Class proposal under *To rule*; the
  held-back `skills.yaml` and `creatures_advancement.yaml` changes listed.

**Open:** Endurance for Warrior, Feral, Paladin, Serf, Bard, Rogue, Paragon.

## 18. Endurance for the other Classes (2026-12-20)

**Decided:** Wizard and Sorcerer Opposed; Cleric Unaligned; the rest of the
proposal stands (Warrior, Feral, Paladin, Serf and Paragon Aligned; Bard and
Rogue Unaligned).

**Done:** `skill_uses.md`: the full list under *Ruled*, and the exact
`creatures_advancement.yaml` lists to change under *Held-back YAML to change*.

## 19. Rulings on the pending list (2026-12-20)

Asked for everything pending to rule on, with a description of each; given
as a numbered list of 52, plus nine changes made to follow the code. The
author answered 1 to 50 and added a rule on Class Feats.

**Decided:**

- (1) Bonus type by scope. A Prerequisite that needs a competency bonus needs
  Competency (Prowess), unaffected by Feats or Abilities.
- (2) Held affects every Strength check except Break Free.
- (3) Profession's shared list stands. (4) The added Uses stand.
- (5) Leaning to Athletics for tying up. (36) Every Skill gains a Feat at
  every 5 ranks.
- (8) Turns start themselves; no action until Saves are handled; the DM
  sets a Save's modifiers before it is rolled.
- (9) Healing Word: a Reaction after the damage is announced and before it is
  recorded; the DM approves the cast's modifiers, then the damage again. Not
  used: the damage is applied with no further approval.
- (10) The Main Action limit holds for both; the DM grants more by hand.
- (11) One Approval Request at a time. (12) Map arrows and Tokens stay
  planned; the Map goes to pending.
- (13) End Combat clears the Initiative order and refills the Combat Pool.
- (14) No Dice Cap on channeling; a Spell not channeled each turn is lost,
  the turn it is cast aside. (15) After. (16) When the Round ends.
- (17) An area Spell follows the Saving Throw rules: one Check for the
  caster, at a Target Number that may differ for each creature saving.
- (18) None. (20) Hidden is planned, built before the docs go to `main`.
- (21) Maneuvers belong inside Combat: Main Actions of at least 4 dice,
  otherwise an attack. (22) Dodge: Martial ranks, as a defense.
- (23) Oversaturated stops healing and potions only; reaching the Threshold
  does it. (24) No toxicity on a save. (25) Potions, Oils and healing Spells
  (healing Scrolls included), not Scrolls as such.
- (26) Delete Shield of Faith; eliminate Reservoirs if Bardic Performance
  survives it. (27) Quarter Mod + bonuses + net Successes.
- (30) A free Tier 0 Spell is intended; the Feat is not repeatable.
- (31) Wands impose none; their Spells might. (33) Rewrite the guide.
- (34) No. (35) Keep or replace each Skill the Perform affects.
- (37) One enchantment, some as a secondary one, never a third.
- (38) Equipment. (39) Numbered. (40) `creature`. (41) Bloodrager is
  Spontaneous; Attuned gets every Spell. (42) Delete the term.
- (44) Players see only the APK download on the website. (45) Mark it.
  (46) No. (47) Reformat. (48) A Scene is a type of Entry; notes need a
  significant refactor. (50) Largest bonus less largest penalty.
- A Class that grants a Feat grants a Skill Feat: its list is added to the
  Skill's options and a Skill Feat for that Skill is granted.

**Done:** every ruling above is written into the docs it touches, the
Reservoir removal aside. `docs_review.md` → *Ruled on 2026-12-20* lists
them; `open_items.md` → *Engine* lists where the code now differs;
`skill_uses.md` has the Skill rulings. Combat Maneuvers' player text moved
into the Combat chapter, which leaves the book with no chapter 5.

**Read as, and told to the author:** End Combat keeps the roster; a second
enchantment is refused; a Tier 0 Inherent is carried as `0` and not shown;
a Maneuver's defense is a Reaction; Knock Back's defense names no Skill yet.

**Asked back:** (3) Craft against Profession; (6) and (7) explained;
(19) Set-Value Spend, (28) Fire's Tier 5, (43) Loot Economy and (49)
`docs/website_design/` explained; (29) Ritual casting not settled; (32)
prices recommended; 51, 52 and the nine code-following changes unanswered.

**Not done:** removing the Reservoir rules and Shield of Faith from
`abilities_design.md`, `encounter_design.md`, their tests and three page
specs.

## 20. The changes made to follow the code (2026-12-20)

**Decided:**

- A Creature that cannot act: it depends. Hideous Laughter allows a full
  round check to resist, so it keeps its turn with only that action. One
  with Afflictions must still handle them. Otherwise it skips its turn.
- An Action is Main, Bonus, Free or Reaction, or a Full Round action (two
  Main Actions).
- Yes to: the weapon Training penalty, the Potency Save Penalty as Focus,
  Dazzled, Nature → Druidic, a thrown item as an Attack.
- The healing Feat Slot's five Feats and the two Ritual Magic Feats: "Let's
  examine them".

**Done:** `encounter_design.md`, `_tests.md`, `_glossary.md` and
`abilities_design.md` → *Target Escape Save* for the first two;
`docs_review.md` lists the seven as confirmed; `open_items.md` → *Engine*
notes the code still stops on such a Creature. The five Feats were listed
for the author in chat.

**Read as:** a skipped turn still runs its upkeep and counts its timed
Conditions off.

**Open:** the test arithmetic was not answered; the questions of entry 19.

## 21. Seven of the open questions (2026-12-20)

**Decided:**

1. Craft against Profession: yes, a trade that makes goods is a Craft.
2. Knock Back is defended with Athletics. "Trip Bite is not a thing, it's
   just trip", a free Trip after a bite; a Trip is defended with Athletics.
3. Set-Value Spend: delete it.
4. "Anything tier 5 doesn't need to coded yet."
5. Ritual casting: a Feat per casting Skill except Invocation. Cleric,
   Arcane Trickster and Wizard gain it at level 1; Invocation is granted to
   Clerics by an Ability, not a Feat.
6. The price table: yes.
7. Hide the Loot Economy from players until it is built: yes.

**Done:** `skill_uses.yaml`, `proficiencies_design.md`, `skill_uses.md`
(1, 2); `feats.yaml` Knock Back (2) and the new Feat Ritual Casting,
`feat_lists.yaml` (`invocation_feat` leaves it out), `feats_design.md`,
`_glossary.md`, `_tests.md`, `abilities_design.md` → *Rituals*,
`abilities_tests.md` (5); `encounter_design.md` and `_tests.md` lose
Set-Value Spend (3); `equipment_design.md` → *Unit Price formula by
Category* → *Item Forms* and a test with the table (6); the Loot Economy's
player passages marked `@implementation`, the sentences that leaned on it
taken out and listed in `loot_economy.md` → *Hidden from players* (7).
`docs_review.md` and `open_items.md` updated.

**Read as:** healing has the Feat too, since it casts Rituals; the Feat is
one Ritual Magic Feat bound to the Slot's Skill; the Cleric gains nothing
new, Sacred Rites being its level 1 Ability; the Wizard and the Arcane
Trickster hold the Feat without spending a Slot; the Property limit stays
in the player's book as a live rule.

**Open:** questions 8 to 12 of entry 20's reply; the held-back YAML for 2,
3, 5 and 6.

## 22. Questions 8 to 12 (2026-12-21)

**Decided:** (8) delete `docs/website_design/`: yes. (9) Hide the nine other
"For the DM" sections: yes. (10) Renumber the chapters: yes. (11) Remove the
Reservoir rules and Shield of Faith: yes. (12) "Full turn action is more
accurate. Use that term".

**Done:**

- 9: the `@player` markers under the nine "For the DM" headings of
  `creatures_design.md`, `encounter_design.md` and `equipment_design.md` are
  `@implementation`.
- 10: `@chapter` 6–14 are 5–13; `rulebook_index.md` follows.
- 11: `abilities_design.md` (*Reservoirs* is now *Direct Control*; the
  `reservoir` Channel Mode and the Reservoir Block are gone),
  `encounter_design.md` (the Concentration Entry's two fields, *Discharge
  Reservoir*, the Shield of Faith paragraph rewritten for the Spiritual
  Shield), `encounter_tests.md`, `turn_action_stub.md`,
  `action_builder_stub.md`, `encounter_roll_table_stub.md`, `app_actions.md`,
  `action_flow.md`, `scenarios/README.md`.
- 12: Full Round Action is Full Turn Action. The full round attack keeps its
  name.

**Not done:** 8. `main`'s `lib/design_docs.rb` reads the folder's four pages
into the Compendium and `spec/compendium/dm_design_docs_spec.rb` expects
their text, so the folder is left for the code piece and listed in
`open_items.md` → *Engine*.

**Open:** the held-back catalogs and the code still have Reservoirs and
Shield of Faith.

## 23. Questions need their context; skipped turns (2026-12-21)

**Asked:** not to be made to reread the conversation to understand a
question: "If you have a question provide the context along with the
question." The author did not know which healing Feat was meant.

**Decided:** a skipped turn still handles its Conditions. "Conditions must be
handled each turn unless the creature is dead."

**Done:** the rule was already written that way (`encounter_design.md` →
*Your turn, start to finish*); `docs_review.md` records it as confirmed.
`CLAUDE.md` → *Ask questions often* gains the rule on context. The open
questions were asked again, each with its context.

## 24. Five questions answered (2026-12-21)

**Decided:**

1. A healing ritual needs the Ritual Casting Feat for Healing: yes.
2. The healing Slot's six Feats are good. Add a Feat that makes a Spell
   castable, like the racial Feats that grant Spells: repeatable, a Tier 0
   Spell, or the next Tier's version of a Spell this Feat granted; common,
   offered to each casting Class. "I think we might have already written it."
3. `docs/website_design/`: wait until it is safe to delete.
4. Bardic Inspiration grants no Bonus on the Target Number: it grants luck or
   unluck.
5. Strip the player viewer from the page specs: yes.

**Done:**

- 2: the Feat already written is Intuitive Caster (`feats.yaml`). It is now
  repeatable, with `choice_filter: {skill: grant, tier: 0, next_tier: true}`;
  `feats_design.md`, `feats_tests.md` and `docs/project/feats.md` follow. Its
  old cap (Tier up to half the Competency bonus) is dropped.
- 4: the example label in `ui_conventions.md` → *Modifier presentation* is
  Defensive Stance. The sign question itself was asked with a wrong example
  and is still open.
- 5: 25 files of `docs/common/ui/` no longer take a viewer role;
  `ui_conventions.md` → *Viewer role* says every spec is the DM's page. What
  the tablets are sent stays. "phone" → "tablet" in `turn_action_stub.md`.
- 1, 3: already so; recorded in `docs_review.md`.

**Open:** whether Intuitive Caster keeps a Tier cap; the tooltip's signs.

## 25. Intuitive Caster's cap; the tooltip's signs (2026-12-21)

**Decided:** (A) Intuitive Caster keeps a Tier cap. (B) The Target Number
line uses a negative for a Bonus and a positive for a Penalty. The author did
not know what "Defensive Stance" was.

**Done:** `feats.yaml` → Intuitive Caster has `max_tier: half_competency`
again, beside the ladder; `feats_design.md`, `feats_tests.md` and
`docs/project/feats.md` follow. `ui_conventions.md` → *Modifier
presentation* and `dice_resolution_roll_tooltip.md` state the sign rule.
"Defensive Stance" was a label made up from the Feat Defensive Fighting's
text; the example is now Flatfooted. That Feat's "full round action" is
"full turn action". The header of `feats.yaml` said a Skill-bonus
Prerequisite counts the total Competency bonus; it now says Prowess alone, as
ruled on 2026-12-20.

**Open:** whether the cap counts the total Competency bonus (as it was
written) or Prowess alone; `views/_roll_stub.erb` signs a Bonus `+`
(`open_items.md` → *Engine*).

## 26. Intuitive Caster's cap removed (2026-12-21)

**Said:** Defensive Fighting is probably not a Feat that can be taken today,
and may be removed. Feat prerequisites are always based on Competency
(Prowess), never the other Competencies. The cap of half the Competency bonus
"is quite old and may need revision", would keep the party from most of its
Spells, and should be removed.

**Done:** `max_tier: half_competency` is gone from Intuitive Caster and from
the `choice_filter` rules (`feats.yaml`, `feats_design.md`, `feats_tests.md`,
`docs/project/feats.md`); no Feat used it but this one. `open_items.md` →
*Engine* notes that Defensive Fighting may be removed. The prerequisite rule
was already written as Prowess alone.

## 27. Pull temp-main's docs (2026-12-21, done 2026-12-22)

**Said:** "Please pull temp-main docs in one hour." Before it ran the author
removed *Tell me what to update* from `CLAUDE.md` on this branch
(`a6b2cfbc`), so commits carry no `Update:` line any more.

**Done:** the docs of `claude/temp-main` at `4dff6d12`, by file, not by a
merge: a merge commit would record that branch's code as dropped.

- New: `docs/tablet_design/` (16 files, what every screen of the app looks
  like) and `docs/project/effect_log.md`. `app_layout.md` and `app_sheet.md`
  are deleted; the tablet design files replace them.
- Changed: Five-Foot Step for Small Step; Steal (below); sheathed and drawn
  weapons; Fire reduces Bleeding; a deity's weapon proficiency; an
  Archetype's casting Skill is never Aligned by the Archetype; hidden
  creatures and group checks (`scenes.md`); recommended Skills per Archetype
  (`character_creation.yaml`); the app docs, which now point at the tablet
  design files; the other threads' logs.
- Five "(author, date)" stamps in the incoming text are removed.
- Not taken: the 16 held-back files, the notes removed on 2026-12-19, the
  four bestiary Tier files, and the deletion of the four `*_explainer.md`
  files (`main`'s `lib/explainer_docs.rb` reads them). Listed in
  `docs_review.md` → *Pulled again on 2026-12-22*.
- `bundle exec rspec`: 1235 examples, the same 3 failures as `main`.

**Differs from a ruling given here:** Steal. Ruled here on 2026-12-20: a −2
penalty to take the item. Ruled on `claude/temp-main` on 2026-12-21: no
penalty, the item falls, and on a Critical a free hand may catch it. The
newer ruling is the one in the docs now.
