# Spot Check

The DM can ask every player to look over one part of their character at a
time — Skills, Feats or Spells — and pick it again, with what they hold now
already picked.

## Asking for it

On the **Status** page, **Player options** has **Spot Check** after Rebuild
characters. It asks *"Ask each player to confirm their Skills, Feats and
Spells?"* and, confirmed, flags every Player Character (no NPC, no DM
creature) for:

- **skills** and **feats**, always;
- **spells**, only with a Class that picks its spells now (Bard, Sorcerer and
  Bloodrager points, Wizard and Arcane Trickster Arcane Study, Cleric domains, a Class
  that knows a number of each Tier). Feat spells are not part of it.

Pressing it again sets every flag again. There is no clear for the DM.

Kept on the character, in its own data file, as `metadata: spot_check:
[skills, feats, spells]` — the aspects still to confirm. The key goes once the
last is confirmed.

## On the tablet

Only in the app, and only on the character's own tablet (not a DM device). Its
sheet shows a red button under each flagged part:

| Flag | Button | Under |
|------|--------|-------|
| skills | Confirm Skills | Skills |
| feats | Confirm Feats | Abilities |
| spells | Confirm Spells | Spells (shown even when empty) |
| *(none)* | Choose Archetype | Abilities |

A button opens the level-up screen ([level_up.md](level_up.md)) for that part
only, titled `<name> — Spot Check`. Each screen is the level-up step's own —
the same lists, description box and layout — save its title and the box beside
Attributes, headed by the button's name in place of `Level up`. While a flag is
up, the phone is served the creation catalog the screens take their text from
(the Skills' descriptions, the Classes', the spell icons). **Cancel** (in place of
Back) returns to the sheet with nothing changed, from any question. **Next**
moves on while more questions follow; the last question's button reads
**Confirm** (the server marks it `last`: answering it with the pick shown first
would end the Spot Check). Confirm opens a pop-up titled after the sheet's
button listing what changes, a line each (*Cleric — Added: Stealth; Removed:
Appraisal*; spells learned and forgotten, a new deity or domains), or *No
changes.* Its Confirm keeps the picks, clears that flag and takes the button
away; its Back returns to the last question.

- **Skills:** one Skills screen per Class, as many Skills as the rules give
  the Class now (its Skill Pick Budget, as on a level up), not as many as it
  holds: a Class holding too many or too few is put right. The trained ones
  are picked (the first so many, when it holds more). The first Class also
  keeps the free Optional Skill (one Craft, Game or Profession, character
  creation config → *Optional Skill*) while it holds one, so it is asked for one
  more; no more than the budget may be other Skills. A borrowed Class trains
  none of its own and is not asked. Attributes are not asked.
- **Feats:** each Feat Slot in turn, one Feat at a time, titled by its type
  (`Elven Feat · 2 Feats left`), the Feat held in that Slot picked — and its
  own choice (a spell, a Skill) with it.
- **Spells:** each Class that picks spells, its whole list on one screen:
  - points or Arcane Study: every point the level gives, the spells known
    ticked; with Arcane Study, a version known without its lower versions
    (picked under older rules) comes with them ticked too, even past the
    points;
  - a Cleric: first the **deity and its domains on one screen**, as on New
    Character ([player_creation.md](player_creation.md) → Deity), then its
    spell series;
  - a Class that knows a number of each Tier: one list, so many of each Tier.

  Picks can go past what the Class allows; the counter goes Amber below 0
  and the screen can't be confirmed until enough are dropped.

- **Archetype:** not a flag. The button is there while a Class of the
  character is at the Archetype Level or higher, has Archetypes, and holds
  none — Ash, Thora and Garroth when it was added. The question is the
  level-up one (`<Class> Archetype`, with its description), then, for a
  Mystic Theurge, its arcane spells bought with half a Wizard's points. Taking
  it renames the Class: levels, Skills, feats and spells are kept, and the
  button goes.

Nothing is kept until the last button. The server checks every pick as on a
level up.

## Server

- `lib/spot_checks.rb` — the flags. `lib/spot_check_wizard.rb` — the
  questions (the level-up wizard's, plus a `deity` question whose answer is
  `deity;domain;domain`).
- `POST /player_spot_check` (DM) — flags everyone.
- `GET /api/sheet` → `spot_checks` — the flags, plus `archetype` while one
  is owed (`SpotChecks.open`), on the player's own sheet only.
- `POST /api/spot_check` `{aspect, answers}` — the next question, in
  `/api/level_up`'s shape, plus `question.last`, and `changes` once nothing is
  left to ask; with `commit: true` it keeps the picks (422 with the
  reason if they don't add up). 403 `nothing to confirm` when the aspect isn't
  flagged.
