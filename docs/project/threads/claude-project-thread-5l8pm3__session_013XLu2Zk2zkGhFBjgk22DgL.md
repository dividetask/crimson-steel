# Thread log

- **Branch:** `claude/project-thread-5l8pm3`
- **Session:** `session_013XLu2Zk2zkGhFBjgk22DgL`

## 1. Wand charges and recharging: options (2026-12-30)

**Asked:** wands hold one spell and let it be cast freely. Give them charges,
one per use, refilled with the Recharge spell, with a limit on the number of
charges and the spell's mana cost taken into account. Discuss options first.

**Done:** no code or rules changed. Read the current rules on
`claude/temp-main` and proposed three models: the wand stores mana, flat
charges by Tier, or charges with the wielder's own mana as a fallback.
Recommended stored mana, 5 charges.

**Open:** the author's choice of model, limit, what an empty wand does, and
whether a Wand of Recharge may charge wands.

## 2. Build wand charges (2026-12-30)

**Asked:** wands have charges. A charge costs mana equal to the stored spell's
mana cost. How many a wand can store comes from a check its crafter makes
against the item, by their proficiency, with the item's inherent bonus as a
penalty on the check. Both existing wands are to be tested, as the rules are
changing.

**Not answered, so chosen here:** an empty wand cannot be cast from, and a
wand cannot recharge a wand (both as recommended in 1). The crafter rolls all
their dice in the skill they are best at for the wand's spell, their own
inherent bonus counting too; the net successes are the maximum, at least 1, and
the wand is made full. A wand nobody rolled for (both of Cottonballs') holds 5
and starts full.

**Done:** `lib/wands.rb`; the cast takes the charge, Recharge is offered on each
wand that is not full, and the DM sets charges or rolls the crafter's check on
the character sheet's Inventory. Rules: equipment_design.md → *Wand charges*. A
wand of a tiered spell now casts it at the wand's own Tier. The branch was
brought up to `claude/temp-main`. Test data: `pending_issues/005-wand-charges`.
No file in `data/` was changed.

**Open:** testing both wands. A spell the wielder also knows from a class is
cast for their own mana, never from the wand. Scrolls of Recharge cannot be
used on a wand.
