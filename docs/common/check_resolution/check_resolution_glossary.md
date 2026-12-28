# Check Resolution — Glossary

Defines the vocabulary used by `check_resolution_design.md` and `check_resolution_tests.md`. Single-Roll terms live in the dice resolution glossary and are not redefined here.

## Checks

**Check**: Two ordered lists of Rolls (Supporting and Hindering) resolved together into a single Check Outcome (or, for a Spread Check, one Outcome per save).

**Supporting Roll**: A Roll on the primary roller's side, the side trying to make the action or the save succeed. The list is required and non-empty.

**Hindering Roll**: A Roll on the side trying to make it fail. The list may be empty. The code calls this side `opposing`. It is not an Opposed Skill Check, where both sides have a primary roller.

**Primary Roll**: The first Supporting Roll, made by the Check's primary roller: the attacker in an attack, the creature saving in a save.

**Lead Hindering Roll**: The first Hindering Roll, when one exists: the Roll that answers the Primary Roll (a defense against an attack, a casting check against a save). A null first entry means the Check has Hindering Rolls but no lead.

**Cross-side propagation**: The operation that inverts each side's Bonuses/Penalties (Bonus ↔ Penalty, names kept) onto specific Rolls of the other side before any dice are rolled.

**Ascendancy**: The derived modifier that amplifies an Inherent imbalance, derived per Roll during TN computation (Roll Resolution), **not** by Check Resolution. Gated on a present Inherent **Penalty** (value ≤ 0, a 0 counts): a lone Inherent Bonus, or no Inherent entries at all, derives nothing. On a combat Check, propagation supplies the opponent's Inherent as the Penalty; a one-sided Roll (an Affliction save) carries it directly. See `../dice_resolution/dice_resolution_design.md` → *Ascendancy*.

**`no_propagate`**: An optional per-Roll list of Bonus Type names whose entries stay on the Roll's own side and never cross to the opponent (e.g. a Dodge's Competency).

**Degree of Success**: Sum of Supporting DoIS minus sum of Hindering DoIS: the primary roller's result. Its negative magnitude is the **Degree of Failure**.

**Check Outcome**: `success`, `failure`, or `fumble`, classified from the Degree of Success against the dice resolution thresholds. A Check can always Fumble, except a Saving Throw with a hindering Roll, which fumbles by its own Roll alone.

**Spread Check**: An area-effect Check (`spread: true`): the caught creatures' saves are the Supporting Rolls and the casting Roll hinders them. Each save is prepared against the casting Roll by itself, so the one set of casting dice is counted at a Target Number of its own for each save, and each save nets against it independently — one Outcome per caught creature.

## Kinds of Check

**Primary roller**: A creature the Check is about, listed first: the only Rolls that keep a Starting Value. See `check_resolution_design.md` → *Kinds of Check and the primary roller*.

**Helper**: Any Roll in a Check that is not a primary roller. It rolls at its own TN but takes no Starting Value.

**Individual Check**: A Check with one Roll; its creature is the primary roller.

**Assisted Check**: One creature attempts and allies add Supporting Rolls; the creature attempting is the primary roller.

**Saving Throw (Check kind)**: A save, alone or against a hindering Roll (a casting check, a trap), always named for an Attribute; the creature saving is the primary roller, and saves when its Successes less the hindering Roll's reach the Default Success Threshold.

**Attack Roll (Check kind)**: An attack against a target's defense; the attacker is the primary roller.

**Defense**: The target's Roll in someone else's Check: a Dodge, Block or Parry against an attack (a helper), or a Skill answering a Skill in an Opposed Skill Check (a primary roller). Never a save.

**Opposed Skill Check**: A Skill against a Skill; the creature attempting rolls first and must reach the Default Success Threshold, and the first Roll on each side is a primary roller.

