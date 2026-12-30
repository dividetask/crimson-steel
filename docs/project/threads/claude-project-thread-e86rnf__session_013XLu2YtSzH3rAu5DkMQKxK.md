# Thread log

- **Branch:** `claude/project-thread-e86rnf` (started from `claude/project-thread-13xxim` at v0.240 b)
- **Session:** `session_013XLu2YtSzH3rAu5DkMQKxK`

## 1. Personal auras (2026-12-30)

**Said (project chat):** "Fetch brings up a concept that needs to be explained in the documents. Specifically why attended objects can't be targeted by some spells. Each character has an aura that surrounds them roughly 1 foot or so past their body. This defence simply blocks spells that aren't designed to pentrate it. Some spells that can penetrate cannot do so unnoticed. This isn't something that should be described in fetch but is worth mentioning now. Resisting with your aura is a charisma save". The rest of the message (Snatch, Call to Hand, Fetch's scaling) is handled in the project chat.

**Done:** drafted *Personal auras* in Chapter 12 (`abilities_design.md`, after *Saves and spell attacks*) and three glossary entries: Personal Aura, Attended Object, Unattended Object. On this branch only.

**Chosen in the draft, for the author to confirm:** it is the same aura whose color shows a creature's tier; every creature has one, tier 0 included; attended means worn, held or carried, not merely within a foot; a creature can let a spell through; a hidden aura still protects.

**Found, not changed:**
- Say "unattended": Mage Hand Tiers 0 to 2; Fetch Tier 0 (draft).
- Reach attended objects: Grease Tier 1 (no save for a held item) and Tier 2 (Dexterity), Snatch (draft, Dexterity), Call to Hand and Instant Summons (drafts, no save), Rending Chord (armor's durability), Mage Hand Tiers 2 and 3 (the steal maneuver).
- Don't say whether an attended object counts: Mage Hand Tier 3, Improved Silence (object target, no save), Latchwork.
- Teleport an unwilling creature with a Wisdom save, where `skills.yaml` gives that to Charisma: Benign Transposition Tiers 2 and 3.
- Sense carried objects with no save: Locate, Sift.

**Open:** approval of the wording before it goes to `claude/temp-main`; whether an aura blocks Locate and Sift; the spells above.

## 2. The aura rule and its spells approved (2026-12-30, in the project chat)

**Said:** "Yes to all. And approver fetter and your other changes regarding light saved attending and such". The questions answered: the wording of *Personal auras*, whether auras block Locate and Sift (suggested: no), and whether Grease, Improved Silence and Benign Transposition follow the Charisma rule (suggested: yes).

**Done:**
- *Personal auras* stands as drafted, with a new line: an aura does not stop a spell that only finds or senses objects. Because of Tether, an object nobody holds is unattended "unless a spell says otherwise".
- Grease: the owner of a targeted held item makes a Charisma save. Oil Spill: held items are kept from the grease by a Charisma save of their own, no longer by the Dexterity save; Grease Fire follows it. The Dexterity saves against falling stay.
- Improved Silence: the owner of an attended object makes a Charisma save to negate it.
- Forced and Grand Transposition: an unwilling creature makes a Charisma save, no longer Wisdom.
- Merged `claude/project-thread-13xxim`, without its builds and logs. Fetch and Fetter fit the section.

**Left as they are:** Mage Hand, Latchwork, Rending Chord. The app doesn't roll the item saves; the Game Master does (developers_guide.md → *Combat and magic*).

**Open:** `claude/temp-main`, through the thread "Finalize spells for next version".

## 3. Oil Spill keeps one Dexterity save (2026-12-30, in the project chat)

**Said:** "Oil spill doesn't need a charisma save but one dexterity save. It's a dexterity save to protect an item from a wave of grease. It would be charisma if we were creating the grease on the item, but the grease is created from points outside of the aura"

**Done:**
- Oil Spill has its earlier text back: the Dexterity save made when it is cast also keeps held items from the grease. Grease Fire follows it.
- *Personal auras* gives the reason: an aura resists only magic created on or in what it covers.
- Checked against the reason, and keep their Charisma save: Grease on a held item (the grease is created on it), Improved Silence on an attended object (the silence is created on it), Forced and Grand Transposition (they act on the creature itself), Fetch and Fetter.
- Merged `claude/project-thread-13xxim`, without its builds and logs.

**Open:** `claude/temp-main`, through the thread "Finalize spells for next version".
