# Thread log

- **Branch:** `claude/project-thread-8stsn1`
- **Session:** `session_013XLu2YDAqproQV9YdZhgnR`

Project thread "Find unfinished work in old sessions".

## 1. Find what the older sessions left unfinished (2026-12-30)

**Asked:** start with four sessions (Spell descriptions corrections, Compendium
spell list popups, Spell subschools expansion, Spell selection UI
improvements), then review all the other sessions for anything not completed.
The coordinator's brief made it reading only: no change to the repo.

**Done:** the sessions and their logs were read and the main items checked
against `claude/project-thread-13xxim` at v0.225. The full list, with what was
not read, is in the Claude Doc
[Unfinished work from the older sessions](https://claude.ai/artifact/CdxE1xf4as2Dg2DMZrtfn2).
Found, among others:
- Improved Omen's text repeated its shared ending (settled in entry 3).
- 25 of the 34 Cleric domains have no spells of their own; Glory and Fire, two
  of Karthak's five, are among them.
- Brilliant Light and Pitch Darkness deal a fixed 2 damage, against the
  author's later rule that Spell damage is not a set number.
- T-01 (NPC names, images, "(NPC)") is still open, and the tracker shows a
  Condition's name and turns left but not the Spell's name.

**Left open:** ten questions the author had not answered. Questions 1 and 2 are
settled in entries 2 and 3. Still open, numbered as in the doc:

3. How the Light and Darkness radii (20, 30, 60, 60 feet) should show.
4. Whether Cleanse Tiers 1 to 3 are concentration, like Tier 0.
5. Whether to drop the Portent draft, which overlaps Foresight.
6. Which spell showed different text in Spot Check and the Compendium.
7. Back a Turn: keep taking a mistaken End Turn back whole when nothing has
   happened since, or never put anything back.
8. Whether a refused heal should still cost its Mana, and a refused potion be
   used up.
9. What replaces Standard Shield and Spiritual Hammer in the Simple Combat
   scenario, steps 13 and 14.
10. Whether Suppress Magic and Nullify Magic last rank minutes or rank hours.

## 2. Illusion's description; more context on Omen (2026-12-30)

**Asked:** more context on the Omen question. Illusion's proposed group
description, "Create illusions that can be seen, heard and felt.", is "much
better".

**Done:** the Illusion text was passed on, to go in on
`claude/project-thread-13xxim`. The author was shown Improved Omen's full text,
where it came from, and a suggested wording.

## 3. Improved Omen's wording (2026-12-30)

**Asked:** use the suggested wording for Improved Omen, and put the Illusion
text in.

**Decided:** the caster can ask up to 1 question per rank, each related to the
course of action. The full text: "Ask about a course of action. You can ask up
to 1 question per rank, but each must be related to the course of action. The
answers are instantly understood. Deities never reveal everything and will
always withhold some details and sometimes intentionally mislead you in a minor
way. The answer comes from the perspective of your deity, or a deity of your
choice. Casting this too often may draw the deity's ire."

**Done:** both texts were sent to the thread "Finalize spells for next
version", and are in `spells.yaml` on `claude/project-thread-13xxim` as of
v0.232.

## 4. Every conversation keeps its notes file (2026-12-30)

**Asked:** (in the project chat) every session keeps its own notes file of what
is said, as CLAUDE.md describes: the project conversations too, and any thread
the author replies in.

**Done:** this file, covering the thread from its start.

## 5. Answers to the open questions; context asked on four (2026-12-30)

**Asked:** (in the project chat, answering a list that held questions 4 to 10
of entry 1) "Context please. Always give me context": a question carries the
full details of what it is about.

**Decided:**
- Question 5: drop Portent.
- Question 7: Back a Turn only changes whose turn it is and gives that creature
  its Main Actions back, nothing else. Nothing is put back.
- Question 9: Standard Spiritual Shield and Lesser Spiritual Weapon replace the
  old spells in the Simple Combat scenario.
- Question 4, Cleanse: "Probably" concentration at Tiers 1 to 3; the author
  asked for the details first.

**Done:** context given on 4 (Cleanse), 6 (Spot Check and Compendium), 8
(refused heals) and 10 (Suppress Magic and Nullify Magic).
- Question 8 was wrongly listed as undecided. Nobody refuses a heal: it is
  magic toxicity stopping one. The manual already says what happens, and the
  code follows it since v0.159 b. Only whether the Mana and the potion are
  spent is not spelled out there.
- Question 10 concerns Tiers 4 and 5 only, which are set aside in
  `spells_pending_tiers.yaml` and are not in this version.

**Left open:** the author's confirmation on Cleanse, and which spell differed
between the two screens, if it still happens. The other decisions are with
other threads.

## 6. Find the NPC spell that wards against teleportation (2026-12-30)

**Asked** (project chat): "Let's talk about the ward subschool. It's kind of
empty right? I believe I might have discussed a spell for NPCs that wards
against teleportation. Let's find and review that spell. NPCs will need a
defence against this fetch spell." A lookup only: no spell was changed.

**Found:**
- **Warded Walls**, designed and approved by the author on 2026-11-30 in
  "Spells and abilities finalization", added in `c41cc30c` (v0.107 a) on
  `claude/wizardly-ride-tbxz4c`. Its teleport block starts at Tier 4 (Dire).
  It never reached the current catalog: `pc_spells_review.md` section 6 lists
  it among ride's approved spells and asks whether to import them.
- **Fetter** (Lesser, Tier 1), known only from its one-line summary in
  `old_thread_project_summary.md`. Its full text is not in the repository.
- Warding on `claude/project-thread-13xxim` (v0.240) holds Resist Energy, Ward
  and Healing Word.

**Left open:** whether Warded Walls comes back, and at which Tier it blocks
teleportation, since the catalog now stops at Tier 3.
