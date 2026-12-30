import { DiceConfig } from './config.js';

// Reroll operation (dice_resolution_design.md → Reroll): four slots applied
// in a single pass. The critical slot rerolls Aces (dice at Die Size) and the
// floor slot rerolls 1s, lowest index first; they claim their dice first.
// The positive slot then rerolls non-Successes lowest-first and the negative
// slot Successes highest-first, from what remains. No die is rerolled twice.
// A slot with max = true expands its count to Maximum Dice Count.
//
// Each slot is { count, max } or null. Returns a changes array the same
// length as `dice`: the new value at each rerolled position, null
// elsewhere.
export class Reroll {
  // With a TN: positive targets value < TN, negative targets value >= TN.
  // `skip` is an optional Set of positions already rerolled this Roll
  // (e.g. by an earlier slot applied separately) which must not reroll
  // again — "no die is rerolled more than once".
  static applyWithTn(dice, { positiveReroll, negativeReroll, criticalReroll, floorReroll } = {}, tn, rng, config = DiceConfig.default(), skip = null) {
    return Reroll._apply(dice, { positiveReroll, negativeReroll, criticalReroll, floorReroll }, rng, config, skip, {
      positiveEligible: (v) => v < tn,
      negativeEligible: (v) => v >= tn,
    });
  }

  // Without a TN: eligibility uses fixed thresholds, q = floor(Die Size / No TN Reroll Divisor).
  //   positive: value < q + 1
  //   negative: value >= Die Size - q
  static applyWithoutTn(dice, { positiveReroll, negativeReroll, criticalReroll, floorReroll } = {}, rng, config = DiceConfig.default(), skip = null) {
    const q = Math.floor(config.dieSize / config.noTnRerollDivisor);
    const lowThreshold = q + 1;
    const highThreshold = config.dieSize - q;
    return Reroll._apply(dice, { positiveReroll, negativeReroll, criticalReroll, floorReroll }, rng, config, skip, {
      positiveEligible: (v) => v < lowThreshold,
      negativeEligible: (v) => v >= highThreshold,
    });
  }

  static _apply(dice, { positiveReroll, negativeReroll, criticalReroll, floorReroll }, rng, config, skip, { positiveEligible, negativeEligible }) {
    const changes = new Array(dice.length).fill(null);
    const blocked = (i) => (skip && skip.has(i)) || changes[i] !== null;
    const run = (slot, eligible, order) => {
      if (!slot) return;
      const candidates = dice
        .map((v, i) => ({ v, i }))
        .filter((d) => eligible(d.v) && !blocked(d.i))
        .sort(order);
      for (const d of candidates.slice(0, Reroll._count(slot, config))) {
        changes[d.i] = rng.rollDie(config.dieSize);
      }
    };
    const byIndex = (a, b) => a.i - b.i;

    // The exact extremes first, so the negative / positive slots only pick
    // from the Successes / non-Successes that remain.
    run(criticalReroll, (v) => v === config.dieSize, byIndex);
    run(floorReroll, (v) => v === 1, byIndex);
    run(positiveReroll, positiveEligible, (a, b) => a.v - b.v || a.i - b.i); // lowest first
    run(negativeReroll, negativeEligible, (a, b) => b.v - a.v || a.i - b.i); // highest first

    return changes;
  }

  static _count(slot, config) {
    return slot.max ? config.maximumDiceCount : slot.count;
  }
}
