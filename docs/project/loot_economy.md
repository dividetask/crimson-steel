# Loot Economy — Crimson Steel

Why looted magic gear is worth far more to use than to sell, and how the
world keeps the party from getting rich off every guard they kill. The rules
live in [equipment_design.md → Loot Economy](../common/equipment/equipment_design.md);
this page is the Crimson Steel lore and the work still to do.

## Lore

- **Oathbound gear.** Lords and mercenary companies swear their soldiers'
  weapons and armor to the soldier. A dead or deserting guard's sword is just
  steel to anyone else. Only the commissioning house can re-swear it.
- **Vengeful gear.** Elite guards carry Death Shatter. Whoever cuts one down
  up close pays for it; it is why veterans favor bows against a house's
  champions.
- **Tattooed guards.** A governor inks his guards with Charge Tattoos instead
  of handing out potions and magic blades: tattoos can't be stolen, and every
  charge spent is a Free action in the fight. What the party loots is the
  mundane gear left behind.
- **Mana-Bound arms.** Cheap enchantments for garrison troops who never cast
  spells. The daily Mana cost makes them a poor choice for adventurers.
- **Provenance Marks.** Registered gear carries its owner's sigil. Merchants
  refuse it, and returning it pays a finder's fee, not its value. Using it
  openly invites arrest.
- **Semi-Sentient weapons.** From Tier 3 a weapon picks its wielder. A blade
  that turns on its buyer does not sell.
- **Essence Shards.** Sundering gear yields shards, which are useful for
  crafting and worth little at a counter. Condensing new shards takes a Place
  of Power at its Confluence. Reaping them from sentient creatures is the
  forbidden path villains take.
- **Dimensional storage crates.** Merchants keep stock in heavy, limited-use
  dimensional crates. The crates are hard to steal and wear out, so merchants
  never sit on much stock. *(Not yet designed.)*

## Spells

Sunder Enchantment, Condense Essence and Reap Essence are not in the spell
catalog. Their drafts wait for approval in
[spell_review/spells_not_approved.yaml](spell_review/spells_not_approved.yaml)
as Unravel, Distill and Reap, beside the Detect Magic wording that reveals a
Provenance Mark and is cast with `appraisal`.

## TODO — code thread

The rules above are designed in the docs only. Another thread implements the
code. In order:

1. **Equipment loader and Stack schema** — load `Secondary Properties`; add the
   new Stack fields (`sworn_to`, `oath_holder`, `mana_upkeep`,
   `upkeep_paid_day`, `provenance`, `trusted_by`, `charges_used`, `remnant_at`) and the
   identity rules for `mana_upkeep` and `provenance`.
2. **Property limit** — enforce one primary + Max Secondary Properties on
   *Add Item* and every Property edit.
3. **Unit Price** — Magic Portion, Mana-Bound fraction, flat Secondary cost,
   Essence Shard and Charge Tattoo rows.
4. **Dormancy** — `dormant` / `dormant_reasons` in *Get Item Details*; dormant
   items post no Property effects at *Reconcile Loadout* and return no riders.
5. **Semi-Sentient** — sign-flipped effects and suppressed riders for an
   untrusted bearer; DM control to edit `trusted_by`.
6. **Mana-Bound upkeep** — a "Pay upkeep" action on the sheet that spends Mana
   and stamps the Game Day.
7. **Death Shatter** — resolve at a Combatant's death in Combat, before
   *Collect Combat Loot*.
8. **Charge Tattoos** — Free-action activation on the sheet / action flow;
   remove the Tattoo when spent.
9. **Provenance** — the store refuses to buy marked items; DM control to set
   or clear `provenance`; show the mark to the DM and to Detect Magic.
10. **Essence Shards** — Sunder Enchantment and Reap Essence yields;
    remnants of destroyed magic items (Combat writes `remnant_at` when it
    destroys one); corpse targets for Reap Essence Tier 2+.
11. **Generate Magical Item** — `secondary_weighted` and `mana_upkeep_chance`.

**After the code lands, update the equipment tables:**

- `loot_tables.yaml` — give humanoid loot tables `secondary_weighted`,
  `mana_upkeep_chance`, and provenance where it fits (garrison and noble
  house drops).
- Creature data (`creatures_data_*.example.yaml`) — swap guard and soldier
  gear for Oathbound / Mana-Bound versions; give elites Death Shatter and
  Charge Tattoos.
- `shops.yaml` — stock Charge Tattoos and Mana-Bound gear where it fits.
- `data/` campaign files — migrate any existing Stacks that break the new
  Property limit.
