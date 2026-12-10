# Feats

Where Feats are chosen and shown in Crimson Steel. The rules are
[feats_design.md](../common/feats/feats_design.md); the Feats themselves are
[feats.yaml](../common/feats/feats.yaml) and the lists
[feat_lists.yaml](../common/feats/feat_lists.yaml).

## Who chooses

- **The DM** fills the Feat Slots of any Creature the Character Sheets page
  manages, from the **Feats** section below its sheet, and removes a Feat
  there (its Slot opens again).
- **A player** fills the Slots of their own character — the one their device
  is assigned — in a browser. The section stands open below their sheet
  while a Slot is left to fill, and is gone once none is.

A Slot is there as soon as it is earned: a Race's at creation, a Class's at
its level, a Skill's with its ranks. Level Up does not ask for a Feat; the
Slot waits in the Feats section.

## The section

It lists the Feats held, each with where its Slot came from and, when its
Prerequisites are no longer met, what it requires. Then it asks, one question
at a time: which Slot (when several are open), which Feat — only the Feats the
character could take now, each with its text below the list — and the Feat's
Choice. A Slot whose list has no Feat to take (Gnome, Halfling) is not shown.

## On the sheet

A Feat is listed among the Abilities as `Feat: <name> (<choice>)` with its
text; a Spell it teaches is listed with the character's Spells and cast as any
spell-like ability. A Player Character with a Slot to fill has a
**Feat to choose** line saying where from. The app shows the same lines on its
Sheet tab, as it reads the same Abilities.

## Routes

| Route | Who | Does |
|---|---|---|
| `GET /character-sheets` with `creature_id` and `ft[]` | The DM; the player, for their character | Asks the next question. |
| `POST /character-sheets/feat` | The same | Takes the Feat the answers add up to. |
| `POST /character-sheets/feat/remove` | The DM | `creature_id` and `index`: takes that Feat off. |

## Not built

- **What a Feat does**, beyond the abilities and Spells it grants. A Feat's
  bonus, extra Combat Pool, speed, Skill or Attribute is its text: the DM and
  the player apply it. The *Feat Competency* rule waits on that.
- **Choosing a Feat in the app.** The app shows Feats; they are chosen in a
  browser.
- **Envoy** teaches Comprehend Languages, which is not in the spell catalog.
- **Dwarven Magic** offers every Tier 1 Spell: Spells carry no earth
  descriptor.
- **Intuitive Caster, Spell Specialization** offer every Spell; their limits
  (the Skill's list and half the Competency bonus; a school with Spell Focus)
  are the DM's to hold.
- **Druidic and Magical Performance** are not Skills in the catalog, so
  neither gives a Slot; Invocation and Evocation have no Feat Grant.
- **Temporary Feats**, and the Skill-bonus check when a Feat is used on a
  Spell.
