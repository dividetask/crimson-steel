# Thread log

- **Branch:** `claude/temp-main` (was `temp-main` until entry 7)
- **Session:** `session_013XLu2ZMXtzyRpmBWogAnWY`

Entries 1–2 of this thread were on `TEMP-PRODUCTION`:
[TEMP-PRODUCTION__session_013XLu2ZMXtzyRpmBWogAnWY.md](TEMP-PRODUCTION__session_013XLu2ZMXtzyRpmBWogAnWY.md).

## 3. Move to temp-main; new mode keys; the Beguiler (2026-12-19)

**Asked:** work on `temp-main` from now on, not `TEMP-PRODUCTION`. Answers to
entry 2's questions:
1. Druid stays as is for now; the class needs more thought.
2. Use the new mode keys.
3. The Beguiler knows its whole list.
4. Name: Beguiler (but look for other options).
5. Claude drafts the spell list.
6. Charisma.

A Spontaneous Caster always casts with Charisma, through Evocation or Perform.
Arcane Trickster leans to theft and spells that aid theft, ranged; the Beguiler
to sneak attack with spells and charming, melee: a wizard-rogue against a
sorcerer-rogue, meant to feel very different. Beguiler abilities: casting
covertly, and spells harder to resist when the target is Flatfooted or feinted.
Asked for thoughts on further differences.

**Done:**
- Switched to `temp-main` (it already held entries 1–2).
- `spell_selection.mode` keys renamed: `points` → `spontaneous`,
  `arcane_study` → `prepared`, `domain` → `divine` (data, server, website,
  app, specs, docs). `choices['domain']` and the `arcane_study` talent keep
  their names.
- Beguiler, a Rogue Archetype (`creatures_advancement.yaml`): Evocation,
  2 Mana per level, 4 bonus Skills, `beguiler_spellcasting` at level 3, and
  `mode: auto` with a `spells` list. Each listed spell is known at every
  version up to the Tier (no higher than Tier 1 before level 6, as the Arcane
  Trickster). Drafted list: Beguiling Gift, Charm, Command, Confusion, Daze,
  Distract, Fear, Hideous Laughter, Hold Person, Lull, Phantasm, Blindspot,
  Blur, Dazzle, Disguise, Glamour, Illusion of Calm. Talent text, class
  summary, glossary (Spontaneous Caster), Class List note, specs.
- With three Archetypes the Rogue now reaches the Archetype Required Count:
  a Rogue reaching level 3 must take one. No player character is affected
  (Lysander is already an Arcane Trickster).

**Found:** a Druid (`auto` with only `filter`) is granted no spells at all:
`auto` granted nothing before this change.

**Open:** Beguiler abilities (proposed in chat, not built); other names;
whether the Arcane Trickster's pool should narrow so the two differ.

## 4. Questions on entry 3's proposals (2026-12-19)

**Asked:** what "Flatfooted, Unaware and Helpless never affect a saved-against
spell" means; whether Deception and Sense Motive are not already Aligned;
whether *Cloaked Spell* does anything if it copies Sneak Attack's save penalty.

**Answers given:** those bonuses only help attack rolls, so a saved-against
spell gains nothing from a Flatfooted target (the target is not immune).
Deception and Sense Motive are already Aligned for the Rogue (it aligns every
Skill it does not list); the proposal is dropped. Cloaked Spell reuses Sneak
Attack's *kind* of penalty on a new roll, the spell's save, which nothing
penalises today.

**Done:** the Beguiler's `unaligned_proficiencies: [evocation]` lowered
Evocation from the Rogue's Aligned to Unaligned; removed, spec added.

## 5. Beguiler discarded; Bloodrager is Spontaneous (2026-12-19)

**Asked:** discard the Beguiler: Evocation Aligned would make it stronger
than the Arcane Trickster, whose Arcana is Unaligned. The Bloodrager is a
Spontaneous Caster. Asked for a name for the Druid's casting type, if it
simply gets every spell.

**Done:** removed the Beguiler (class, talent, summary, the `auto` `spells`
list support it needed, its specs) and restored the Rogue's two-Archetype
specs. Glossary: Spontaneous Caster now names the Sorcerer, the Bard and the
Bloodrager, without the Beguiler.

**Open:** the Druid's casting type name (suggestions in chat); the Druid
still gets no spells (entry 3).

## 6. Attuned Caster (2026-12-19)

**Asked:** the Druid's casting type is **Attuned Caster**. Granting the Druid
its spells waits until the author is ready.

**Done:** `spell_selection.mode: auto` → `attuned` (Druid; server, class page,
spec, docs); glossary entry **Attuned Caster**. The `auto` of a spell's
`channel` and of concentration is unrelated and unchanged.

**Open:** an attuned Class still knows no spell (waiting on the author).

## 7. Branch renamed to claude/temp-main (2026-12-19)

**Asked:** the branch is renamed to `claude/temp-main`; use the new name.

**Done:** switched to `claude/temp-main` (it held all of this thread's work);
this log moved from `temp-main__…` to `claude-temp-main__…`.
