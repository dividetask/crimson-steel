# Check Resolution — Glossary

Defines the vocabulary used by `check_resolution_design.md` and `check_resolution_tests.md`. Single-Roll terms live in the dice resolution glossary and are not redefined here.

- **Check** — Two ordered lists of Rolls (Supporting and Opposing) resolved together into a single Check Outcome (or, for a Spread Check, one Outcome per Opposer).
- **Supporting Roll** — A Roll on the side trying to make the action succeed. The list is required and non-empty.
- **Opposing Roll** — A Roll on the side trying to make the action fail. The list may be empty.
- **Initiating Roll** — The first Supporting Roll: the creature actually attempting the action.
- **Defending Roll** — The first Opposing Roll, when one exists: the primary target. A null first entry means the Check has Opposing Rolls but no Defender.
- **Cross-side propagation** — The operation that inverts each side's Bonuses/Penalties (Bonus ↔ Penalty, names kept) onto specific Rolls of the other side before any dice are rolled.
- **Ascendancy** — The derived modifier that amplifies an Inherent imbalance, derived per Roll during TN computation (Roll Resolution), **not** by Check Resolution. Gated on a present Inherent **Penalty** (value ≤ 0, a 0 counts): a lone Inherent Bonus, or no Inherent entries at all, derives nothing. On a combat Check, propagation supplies the opponent's Inherent as the Penalty; a one-sided Roll (an Affliction save) carries it directly. See `../dice_resolution/dice_resolution_design.md` → *Ascendancy*.
- **`no_propagate`** — An optional per-Roll list of Bonus Type names whose entries stay on the Roll's own side and never cross to the opponent (e.g. a Dodge's Competency).
- **Degree of Success** — Sum of Supporting DoIS minus sum of Opposing DoIS. Its negative magnitude is the **Degree of Failure**.
- **Check Outcome** — `success`, `failure`, or `fumble`, classified from the Degree of Success against the dice resolution thresholds. A Check can always Fumble.
- **Spread Check** — An area-effect Check (`spread: true`): prepared like any other, but the Supporting total nets against **each** Opposing Roll independently — one Outcome per caught creature.
- **Primary roller** — A Roll whose creature the Check is about: the only Rolls that keep a Starting Value. See `check_resolution_design.md` → *Kinds of Check and the primary roller*.
- **Helper** — Any Roll in a Check that is not a primary roller. It rolls at its own TN but takes no Starting Value.
- **Individual Check** — A Check with one Roll; its creature is the primary roller.
- **Assisted Check** — One creature attempts and allies add Supporting Rolls; the creature attempting is the primary roller.
- **Saving Throw (Check kind)** — A save, alone or against an opposing Roll (a casting check, a Combat Maneuver, a trap); the creature saving is the primary roller.
- **Attack Roll (Check kind)** — An attack against a target's defense; the attacker is the primary roller.
- **Opposed Skill Check** — Two creatures each working against the other; the first Roll on each side is a primary roller.
