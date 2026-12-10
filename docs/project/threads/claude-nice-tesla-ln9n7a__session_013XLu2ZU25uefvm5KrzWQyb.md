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
