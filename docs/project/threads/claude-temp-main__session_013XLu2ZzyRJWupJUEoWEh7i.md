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
