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

## 3. Sample charges by crafter Tier (2026-12-31)

**Asked:** roll numbers for generated Tier 1, 2 and 3 crafters: how many
charges. Tier 3 is an exceptional crafter who charges premiums.

**Done:** the check of 2, rolled 60,000 times for each of the bestiary's human
Wizards: Court Mage (Tier 1, level 4), Battle Mage (Tier 2, level 7), Archmage
(Tier 3, level 10), all with arcana. Median charges, with the middle 80%:

| Crafter | Tier 1 wand | Tier 2 wand | Tier 3 wand |
|---|---|---|---|
| Tier 1 | 3 (1–6) | 1 (1–4) | 1 (1–1) |
| Tier 2 | 8 (5–10) | 5 (2–8) | 2 (1–5) |
| Tier 3 | 13 (10–16) | 10 (7–13) | 7 (4–10) |

**Open:** whether one charge per net success stays, and whether there is a cap.

## 4. Cap, the two old wands, and what a wand is worth (2026-12-31)

**Asked:** "Cap it at 10. Make it 3. We should determine values of these wands
based upon charges and tier of spell. Pathfinder grants 50 charges but no
refills. Their staves are the closest anology but they are super expensive.
What do you recommend".

**Done:** no wand holds more than 10 charges, by check or by hand
(`Maximum Wand Charges`). A wand with no recorded check holds 3 instead of 5,
which is what Cottonballs' two wands are; `data/` was not changed. One charge
per net success stays. Pending issue 005 follows the new numbers.

**Recommended, not built:** price = Base Price 25 + maximum charges × the
price of a potion of the spell's Tier (the Tier Surcharge ÷ 5). 5 charges
costs what every wand costs today; Cottonballs' wands are 175 gold each. No
separate premium for the crafter's Tier, since a better crafter's wand has
more charges. Pathfinder for comparison, per spell level × caster level:
wand 750 (50 charges, 15 a charge), staff 400 (10 charges, 40 a charge,
one regained a day, caster level at least 8).

**Open:** whether the author agrees with the price formula.

## 5. Wand prices: rejected, priced again as a mana battery (2026-12-31)

**Asked:** on the price of 4, "That's way too low. This allows him to cast
spells he can't normally. If he has recharge he can fill it up himself. This
is kinda like the pearl in DND granting spellcasters additional spell slots.
They can store up mana in it like a battery during downtime".

**Rejected:** 25 gold + one potion's price per charge.

**Recommended, not built:** 25 gold + access to the spell + stored mana.
Access is 4 × the Tier Surcharge, Pathfinder's Page of Spell Knowledge and
Pearl of Power at 1st and 2nd level (1,000 and 4,000). Each charge is
2 × the Tier Surcharge, half a pearl, because a pearl gives its spell back
free every day and a wand is filled with the caster's own mana. Cottonballs'
wands come to 2,525 gold each.

**Open:** whether the author agrees; the alternative is a full pearl a charge
(4,025 each).

## 6. Crafting by Tier, prices set from 3 charges (2026-12-31)

**Asked:** "Pearl of power is any spell where this is restricted to a certain
spell. Pearl of power doesn't take up a slot where this takes up a hand / A
wand with only 1 charge is a crappy wand and should be heavily discounted due
to shoddy craftsmanship. I think we should set the price for 3 charges and
adjust from there. / I also think you should adjust the crafting rules so the
charges have a different formula for each tier. T1 isn't making T3 wands, so
having T3 crafters have 7 charges on average for a T3 wands where T1 crafters
are getting 3 is not balanced".

**Done:** a wand's Tier takes some net successes before it gains charges
(Tier 1: 0, 2: 2, 3: 4, 4: 6, 5: 8). A crafter below the wand's Tier cannot
make it. The crafters of 3, rolled 60,000 times, median and middle 80%:

| Crafter | Tier 1 wand | Tier 2 wand | Tier 3 wand |
|---|---|---|---|
| Tier 1 | 3 (1–6) | cannot | cannot |
| Tier 2 | 8 (5–10) | 3 (1–6) | cannot |
| Tier 3 | 10 (10–10) | 8 (5–10) | 3 (1–6) |

Lysander (Tier 2, level 4): Tier 1 wand 5 (2–7), Tier 2 wand 1 (1–4). Nobody
in the campaign's data is a Tier 4 or 5 crafter, so those two are unrolled.

**Recommended, not built:** a 3-charge wand is 5 × the Tier Surcharge
(1,250 at Tier 1). 1 charge is 1 ×, 2 charges 3 ×, each charge past 3 adds
1 ×. Half a Page of Spell Knowledge for the spell (it takes a hand), and a
quarter Pearl of Power a charge (own mana, one fixed spell). Cottonballs'
wands: 1,250 each.

**Open:** whether the author agrees with these prices.

## 7. Wand prices go in (2026-12-31)

**Asked:** "Ten charges should be a higher premium but we are getting close
with these numbers", then, to a table where each charge past 3 costs more than
the last, "This is good."

**Done:** a wand costs its Tier Surcharge × 5 × a share for its maximum
charges: 20, 60, 100, 120, 150, 190, 240, 300, 370 and 450% for 1 to 10,
rounded to the nearest 5 gold. At Tier 1: 1,250 for 3 charges, 5,625 for 10.
Cottonballs' wands are 1,250 each. The DM sees the price on the wand's card.
The store still sells no wands of a spell. A pull request to
`claude/temp-main` is open for the wand work; merging is the author's.

**Open:** testing both wands (pending issue 005).
