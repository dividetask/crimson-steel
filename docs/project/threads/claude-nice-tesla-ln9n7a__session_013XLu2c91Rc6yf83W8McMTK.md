# Thread log

- **Branch:** `claude/nice-tesla-ln9n7a`
- **Session:** `session_013XLu2c91Rc6yf83W8McMTK`

Entries before 2026-12-11 were written from the thread's summary when this log
was started; the work they name is in the commits up to v0.120 a.

## 1. Spells: make each PC's spells work as described (2026-12-08)

**Asked:** review every Player Character's spells so they work as their text
says and the text makes sense; then put in the author's rulings.

**Decided:**
- Mockery: every bonus counts toward its damage; at Tier 0 only Aces add
  damage, 2 each; from Tier 1 Successes add damage. Renamed Petty Mockery
  (`petty_mockery`).
- Grasp: a reaction adding to an ally's climb (Athletics) check; it keeps the
  lasting climb bonus.
- Timely Inspiration: adds the caster as an opposed check against an attack on
  an ally (Checks rules).
- Keep "combat save" in the text.
- Detect Magic: 10-turn activation for now; 60 ft at the higher Tiers.
- Every "As X" reference written out.
- Spiritual Weapon keeps no Reservoir.

**Done:** v0.112–v0.116 (`damage_successes`, `damage_bonus: skill_total`,
the `inspire:` step, the spell text in `spells.yaml`); outcomes in
[pc_spells_review.md](../spell_review/pc_spells_review.md) and
[spell_rework_context.md](../spell_rework_context.md).

## 2. Bardic Inspiration: Luck instead of a Reservoir (2026-12-08)

**Asked:** first, Luck given to one ally at cast (v0.116); then corrected by
the author.

**Decided (final):**
- Bardic Inspiration (a Performance check) puts 1 Luck per Success in the
  **Bard's own Luck pool**, until the start of the Bard's next turn. One Luck
  pool per creature; only Bards make Luck for now.
- The Bard spends it as a **Reaction on one roll** of any creature: 1 up to
  that roll's dice. Inspire aids; Unsettling Words (an upgrade) hampers.
- One inspirer and one unsettler per roll; they cancel (3 − 1 = 2 Luck).
- Luck is applied the optimal way (Luck rerolls 1s, then failures; unluck the
  reverse); the player picks only how much. **The Luck prompt stays.**
- DM Luck lasts until the end of combat.

**Done:** v0.120 a (`fill_luck_pool`, netting in `actionBuilder.js`,
`talents.yaml`, the turn-action and action-builder docs, specs). The two
review notes in [thread_notes.md](../thread_notes.md) were marked settled.

## 3. Cleric spells: which are open to every cleric (2026-12-11)

**Asked:** read an attached earlier conversation on which cleric spells are
standard and which need a domain, suspecting a bad merge; and confirm Surgery
and the healing spells list the Healing skill.

**Answered:** no merge undid it. A series with Invocation and no domain is
open to any cleric; one with a domain needs it (`lib/creatures/deities.rb`).
Surgery, Heal, Healing Word, Restoration, Cleanse, Harm and Ward all list
Healing. Left open: Glory, Challenge and Last Stand never came over (the Glory
domain offers nothing); `creatures_design.md` still says "up to three
domains".

## 4. Prayer and cleric rituals — sent to the wrong thread (2026-12-11)

**Asked:** remove Invocation from Surgery; a new Prayer spell; book-free
Invocation rituals for Clerics; a warning on long spells; every version shown
when a Cleric picks. The author then said it was meant for the character
creation thread and handed it off there: **disregarded here**, nothing changed.
Noted for that thread: one name at every Tier of Prayer will not resolve, as
spells are found by name ([creature_sheet.rb](../../../lib/creature_sheet.rb)
→ `spell_index`).
