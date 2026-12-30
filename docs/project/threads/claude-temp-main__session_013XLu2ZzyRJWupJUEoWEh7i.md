# Thread log

- **Branch:** `claude/temp-main`
- **Session:** `session_013XLu2ZzyRJWupJUEoWEh7i`

## 1. Shore up the light Subschools; two more emotion spells for the Arcane Trickster (2026-12-29)

**Asked:** add a few spells to every Subschool that is light on spells. The
Arcane Trickster shows only one emotion spell (Fear): make or find two more
for it, drawing on D&D 3.5, 5e and Pathfinder 1e / 2e.

**Found:** the Trickster's pool is Arcana spells of enchantment or
resonance (illusion). Emotion had Mockery and Timely Inspiration too, but
both are Perform-only. Of the earlier drafts in `spell_review/`, Doom is
barred from the Trickster and Rally is Perform-only, so new spells were
written instead.

**Done:** 17 new series (Tiers 0–3, Portent 1–3) in `spells.yaml`, each
commented with the spells it draws on and marked for review. Every
Subschool with fewer than three spells now has three:

- emotion (Arcana, for the Trickster): Despair, Grudge
- foresight (was empty): Foresight, Portent, Anticipate Peril
- conjuration: Creation, Glitterdust
- translocation: Fetch, Recall
- warding: Shield, Resist Energy
- calling: Servant · force: Wall of Force · planar: Blink
- blessing: Bless · smiting: Smite · alteration: Shape Stone

No icons yet. Resist Energy lists acid, cold, electricity and fire (there is
no sonic damage).

The v0.177 APK landed (from `158b1ff`).

## 2. The new spells were not approved (2026-12-29)

**Said:** none of the new spells was approved, so they should not have been
added.

**Done:** took all 17 out of `spells.yaml`, which is back as it was. They
are now Part 5 of `docs/project/spell_review/spells_not_approved.yaml`,
each `status: draft`. The proposed Bless was dropped from Part 5: Part 1
already has a Bless draft (Providence bonus on all checks), which stays the
blessing proposal. New spells go to that file for approval, never straight
into the catalog.

## 3. Paste the drafts into the chat (2026-12-29)

**Asked:** put the drafted spells in the chat, to read without pulling.

**Done:** pasted all 16 from Part 5, formatted per Tier.

## 4. Despair, Grudge and Foresight rewritten; wording rules (2026-12-29)

**Asked:**
- Despair: drop the lost Combat Pool dice; use one of our conditions.
- We don't use the term *advantage*: follow our documentation.
- Spells don't say *one creature within range*: write *target creature(s)*,
  and drop that wording from the other spells too.
- No fixed number of targets, only rank targets; use a radius instead.
- Grudge and Foresight (Glimpse, Quick Glimpse, Precognition, Foresight):
  the author wrote the text of every Tier.

**Done:**
- Despair: distracted for rank turns with a save at the end of each turn
  (Daze distracts for one turn); shaken too from Tier 1; Tier 2 a 10-foot
  radius, Tier 3 enemies in a 20-foot radius, stunned on a fumble.
- Grudge and Foresight take the author's text (spelling and grammar only);
  Seething Grudge and Blood Feud are 10- and 20-foot radii, with no number
  of targets.
- Standard Anticipate Peril is a 10-foot radius instead of 4 targets.
- *Within range* dropped where it names the spell's target or area, in
  `spells.yaml` and the `spell_review/` files. It stays where it is a
  condition (reaction triggers, *while within range*, *every ally within
  range* on spells that target all allies) and for points and places.
- `docs/review/spells_conventions.md`: rerolls are Luck (never advantage),
  nudges Providence, per `dice_resolution_design.md`; the *target creature*
  and radius rules added.

All still drafts in `spells_not_approved.yaml`, Part 5.

The v0.187 APK landed (from `d2826d1`).

## 5. Conditions the drafts use (2026-12-29)

**Asked:** list the conditions the drafted spells use, with descriptions.

**Done:** listed distracted, shaken, stunned, frightened, dazzled, blind
and held, and the effects that are not conditions (ethereal, surprised,
outlined, difficult terrain, banished).

## 6. All conditions, grouped by ladder (2026-12-29)

**Asked:** list every condition, grouping ladders.

**Done:** listed them: six ladders (fear, losing actions, sight,
concealment, mind control, fatigue) and the rest.

## 7. Restructure the conditions (2026-12-30)

**Asked:** sight ladder dazzled → clouded vision (was partially_blind) →
blind; charm off the mind-control ladder, compelled is "Forced to obey a
command"; descriptions in one format, no ladder text ("Fatigue track
stage 1 of 3"); ladders don't escalate unless the author says so (shaken
and fatigue do); a hearing ladder like sight, each step cutting initiative
dice 25 / 50 / 75% and giving -1 / -2 / -3 Circumstance on spells with
verbal components, no reroll; unseen redefined (the author's text);
frozen_in_place becomes a cold ladder chilled → partially frozen → frozen
(the author's text); things the app tracks are not conditions (Trackers);
cursed is an affliction and trapfinding an ability, in neither; no new
conditions made up (none were in this thread; greased and frozen_in_place
came from other threads: greased stays, frozen_in_place is reworked);
charm ladder won over → charmed → enthralled; mind control compelled →
dominated; flustered and confused stay apart; conditions name no spell or
ability; frenzy ladder hyped / frenzied / berserk, +2 / +4 / +6 damage and
-1 / -2 / -3 on attacks, all Competency (Focus).

**Done:**
- `conditions_effect_names.yaml`: Effect Names (43 conditions) and a new
  Trackers section (regenerating, unaware, casting, believes_illusion,
  in_pit, rage, martial_devotion, strength_devotion, shielded, ward,
  spiritual_weapon). `escalates: true` on fear and fatigue. Cursed and
  trapfinding removed; the Trapfinding talent and Detect Traps no longer
  apply a trapfinding effect (nothing read its flag).
- Hearing ladder named ringing ears → muffled hearing → deafened.
  Initiative dice now read it (`Initiative.dice_count_for`); the verbal
  spell penalty is data only, listed in developers_guide.md → Rules not
  built yet, as is fear escalating.
- frozen_in_place → partially_frozen in the cold spells (same effect: held
  by ice, Strength check to break free). Frozen keeps "break free only, no
  reactions"; breaking free now ends it instead of leaving it hampered.
- The DM's condition list and the spell screen's definitions leave out
  Trackers (`Catalog#condition_names`).
- conditions_design.md player tables follow the new ladders and names.

The v0.194 APK landed (from `b2f3781`).

## 8. List the unapproved spells, written out (2026-12-30)

**Asked:** list every new spell not approved; then, written out in full,
not summarized and not in a table.

**Done:** listed the 16 Part 5 series, then wrote every version out.

## 9. Group descriptions, one condition, Tier 0 durations (2026-12-30)

**Asked:** spell groups need a description; avoid imposing two conditions
at once; show each condition's description above the spells that inflict
it; Tier 0 lasts a round, Tier 1 rank rounds; show the spells again.

**Done:**
- Every Part 5 group description rewritten to say what the series does
  across its Tiers.
- Despair inflicts distracted only (no longer shaken too); Overwhelming
  Grief stuns instead on a fumble.
- Tier 0 durations: Pang of Despair, Petty Grudge and Glitter last 1 turn.
  Petty Creation and Return keep rank turns (useless in one turn); minutes
  and hours stay.
- `docs/review/spells_conventions.md`: Tier 0 lasts 1 turn and Tier 1
  rank turns (replacing "Tier 0 is rank turns"); one condition per
  version.
- Part 5 header restored.
