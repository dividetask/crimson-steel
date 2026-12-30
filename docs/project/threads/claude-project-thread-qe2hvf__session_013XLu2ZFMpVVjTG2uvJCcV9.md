# Thread log

- **Branch:** `claude/project-thread-qe2hvf` (started from `claude/project-thread-13xxim` at v0.233 e)
- **Session:** `session_013XLu2ZFMpVVjTG2uvJCcV9`

## 1. Magic classes grant a Feat of their Skill (2026-12-30)

**Asked:** "Magic classes should grant feats for their skill, rather then specifying which feats they can take. This feat bards get should just be a perform feat for a specific perform skill of their choice". It answers the open question of `claude/project-thread-13xxim`, entry 51 (should the Bard's level 2 Feat allow any school).

**Done:**
- **Bard, level 2:** a Feat of one trained Perform skill, picked when the Feat is taken. It offers all that skill offers, any school of School Specialization included, and works with that Perform skill alone (it worked with every one). The *Bard Performance Feats* list is gone.
- **Cleric, level 2:** the same rule. Its list was Magical and Ritual Magic Feats; it is now exactly Invocation's, so the Skill Feats are added and Ritual Casting is left out, as [feats.md](../feats.md) already said.
- No other magic Class names a Feat Slot. The Barbarian's and the Scoundrel's combat Feats are not magic and are unchanged.
- No creature in `data/` holds a Feat from either Slot. One saved without its Perform skill would keep working with every Perform skill, its Slot spent.

## 2. Ritual Casting for Invocation (2026-12-30)

**Asked:** whether the Cleric's level 2 Feat may stop offering Ritual Casting (question 9 in the project chat).

**Said:** "That is not exactly right. Ritual Casting requires a spell book, whereas the cleric version does not. Obviously the feat would be useless to Clerics as they have the superior version, but the ritual version should still be offered for Invocation skill as non clerics might learn it".

**Done:** Invocation offers Ritual Casting, so the Cleric's level 2 Feat lists it too. The Feat's text already asks for a ritual book. Sacred Rites is unchanged: no book. This replaces the 2026-12-20 ruling that no Ritual Casting is bound to Invocation.
