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
spell-like ability. A Feat taken with a Magical Skill starts its text with that
Skill: `Invocation spells only.` A Player Character with a Slot to fill has a
**Feat to choose** line saying where from. The app shows the same lines on its
Sheet tab, as it reads the same Abilities.

## Routes

| Route | Who | Does |
|---|---|---|
| `GET /character-sheets` with `creature_id` and `ft[]` | The DM; the player, for their character | Asks the next question. |
| `POST /character-sheets/feat` | The same | Takes the Feat the answers add up to. |
| `POST /character-sheets/feat/remove` | The DM | `creature_id` and `index`: takes that Feat off. |

## What a Feat does

A Feat is computed when its entry in [feats.yaml](../common/feats/feats.yaml)
carries `effects`, `grants` or `grants_choice`
([feats_design.md](../common/feats/feats_design.md) → *Effects*). Every other
Feat is its text: the DM and the player apply it.

**Computed** (author, 2026-12-10):

| Feat | Where it shows |
|---|---|
| Agile | Combat Pool, on the sheet (with its line in the pool's math) and in combat. |
| Toughness | Damage Resilience, on the sheet and against every hit. |
| Prodigy | The two Attributes, everywhere they are read. |
| Skilled | The Skill is trained: it gains ranks and is listed with the Skills. |
| Fleet of Foot | Speed 35. |
| Dodge | The Dodge row of the sheet and the Dodge a target is offered roll with martial ranks when those are the higher. |
| Improved Initiative | Applied when Initiative is rolled. A typed-in Initiative is left as typed. |
| Saturation Resistance | The toxicity of a potion or oil, where it is shown and when it is drunk. Spells impose no toxicity yet. |
| Extended Health | Temporary hit points from a Spell last twice as long on the holder. |
| Rapid Shot | Drawing ammunition costs no Combat Pool dice. |
| Spell Focus | +1 Competency on the casting roll and the Spell's damage, for the school or subschool chosen. |
| Shield Focus | +1 Competency on a Block; +1 Damage Resilience against a hit the Block did not stop. |
| Intuitive Caster | Offers the Spells of the Skill it is taken with, up to half its Competency bonus; the Spell is cast as a spell-like ability. |
| Spell Specialization | Offers only Spells of a school held with Spell Focus. Its three benefits are still its text. |
| Quarter Blood, Magical Training, Dwarven Magic, Fey Magic, Arcane Training, Elven Study, Drow Heritage | The trait or Spell they give. |

**Its text only**, with what each waits on:

- **Weapon groups** — Weapon Focus, Weapon Specialization, Weapon Training:
  weapons carry no group, so the Choice is written in and matches nothing.
- **Proficiency with armor and weapons** — Armor Training, Weapon Training:
  nothing in combat checks proficiency, so there is nothing for them to lift.
- **An option on the attack** — Power Attack, Focused Shot, Charged Strike,
  Feint, Knock Back, Trip, Sunder, Grab, Cleave, Riposte, Trap Weapon,
  Defensive Fighting, Parry Allies, Shield Ally, Deflect Arrow, Duel Wielding,
  Multiattack: each needs its own step in the attack, on the page and in the
  app.
- **Attacks of opportunity, reach, 5-foot steps and range** — Follow Up
  Strike, Mage Slayer, Ranged Mobility, Vicious Stomp, Reach Mastery, Close
  Quarters Archery, Longshot, Precise Throw: a Move has no distance and
  nothing provokes.
- **Blind Fight** — its text halves a −2 flatfooted penalty; here Flatfooted
  is +1 to the attacker.
- **Metamagic and the Concentration Check** — Delayed, Enlarge, Elemental,
  Extend, Selective, Social, Silent, Still and Quicken Spell, Spell
  Perfection, Uncanny Concentration, Hidden Spell, Spell Bluff: casting has no
  components, no concentration action and no Concentration Check.
- **Practiced Caster** — removing a failure from a skill check.
- **Familiars and spirits** — Familiar, Spirit Trapper, Bridled Spirit.
- **Envoy** teaches Comprehend Languages, which is not in the spell catalog.
- **Dwarven Magic** offers every Tier 1 Spell: Spells carry no earth
  descriptor.
- **Superior Low Light, Rock Runner** — sight and terrain are the DM's.

## Not built

- **Choosing a Feat in the app.** The app shows Feats; they are chosen in a
  browser.
- **Temporary Feats**, and the Skill-bonus check when a Feat is used on a
  Spell.
- **One Feat, two Skills.** A Feat that is not Repeatable is held once, so
  Silent Spell cannot be taken for both Invocation and Arcana.
