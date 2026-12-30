# Thread log

- **Branch:** `claude/project-thread-y7ug8k` (from `claude/temp-main`)
- **Session:** `session_013XLu2btqdELCksLHEP1kq6`

## 2026-12-30 — Free saves rolled with the Afflictions

Asked: "adjust the code so that free saves are treated like afflictions that must be rolled and at the same time as the afflictions".

The same message answered "Good" to three area proposals, which the thread *Finalize spells for next version* carries out:

- Grace, Insight, Might, Presence, Vigor, Wit, Resistance and Magic Vestments: Tier 2 affects the caster and every ally in an area around them; Tier 3 uses a larger area.
- Standard Command, Wrath of Kali Ma and Grand Rending Chord: each gets an area, the way Fear did.
- Benign and Forced Transposition stay at two targets, because they swap two creatures.

Done:

- A `target_escape_save` with `action: free` is now due before each of its Creature's turns, listed and rolled with the Affliction Saves: DM page, DM tablet and the player's tablet. Success ends what the Spell laid. Covers Lingering Confusion, Confusion, Call of Kali Ma and Wrath of Kali Ma. Rules: encounter_design.md → *Free Saves*.
- Chosen here, not by the author: the Roll takes an Affliction Save's modifiers (own Inherent Bonus, less the caster's), with no Potency.
- Lingering Confusion and Confusion now say "at the start of each of its turns" instead of the end.

Left open: the damage Grip, Call and Wrath of Kali Ma repeat each turn is still dealt by the DM; Grip lays no Condition, so it has no save to roll.

Pushed as a505f12 and built as v0.200. Not tried on a tablet. Asked the author whether to merge into `claude/temp-main`; not answered yet.

## 2026-12-30 — Notes for every conversation

Asked, in the project chat: every session keeps its own notes file of what is being said, as CLAUDE.md describes, for project conversations and for every thread the author responds in.

Done: this file already existed; the author's area answers, the build result and the open merge question were added. It is kept current with each further instruction.

## 2026-12-30 — Merging into `claude/temp-main`

The author, in another thread: "When things are approved, you can merge them into temp-main. Once temp-main is good i will start merging it into main". This answers the merge question above.

Not merged from here: the free saves commit (a505f12) is already on `claude/project-thread-13xxim`, which the thread *Finalize spells for next version* merges into `claude/temp-main`.
