// Renders dice (and Starting Successes/Failures) as the colored .die
// boxes the stubs use. Pure string production — no DOM mutation.
export class DiceRenderer {
  static dieClass(value, tn, dieSize) {
    if (value === null || value === undefined) return 'empty';
    if (value === 1) return 'fail';
    if (value === dieSize) return 'crit';
    if (value >= tn) return 'success';
    return 'neutral';
  }

  // Starting Successes / Failures render as small filled squares before
  // the rolled dice on the initial row. Modifier rows reserve the same
  // width via invisible spacers ('spacer' mode) so each die column stays
  // aligned with the initial row above it.
  static renderStartingSquares(startingValue, mode) {
    if (!startingValue) return '';
    const abs = Math.abs(startingValue);
    const cls = startingValue > 0 ? 'success' : 'fail';
    const spacer = mode === 'spacer' ? ' starting-spacer' : '';
    let out = '';
    for (let i = 0; i < abs; i++) {
      out += '<span class="die ' + cls + ' starting-die' + spacer + '">&nbsp;</span>';
    }
    return out + ' ';
  }

  // `mode` is 'shown' on the initial row (squares render in color) and
  // 'spacer' on modifier rows (squares take width but are invisible).
  // `replaced` (optional, one entry per die): the dice a reroll replaced are
  // struck out, so the new values in the row below read as theirs.
  static renderDice(values, tn, dieSize, startingValue, mode, replaced) {
    const starting = DiceRenderer.renderStartingSquares(startingValue, mode || 'shown');
    if (!values || values.length === 0) {
      return '<span class="dice-placeholder">[ ' + starting + '&mdash; ]</span>';
    }
    const inner = values
      .map((v, i) => {
        if (v === null || v === undefined) {
          return '<span class="die empty">&nbsp;</span>';
        }
        const gone = replaced && replaced[i] !== null && replaced[i] !== undefined;
        return '<span class="die ' + DiceRenderer.dieClass(v, tn, dieSize) + (gone ? ' die-replaced' : '') + '"' +
          (gone ? ' title="Rerolled"' : '') + '>' + v + '</span>';
      })
      .join(', ');
    return '[ ' + starting + inner + ' ]';
  }

  // A reroll's row: the new values under the dice they replaced — or, when
  // no die qualified, a line saying so (`why`: e.g. "none below the TN").
  static renderRerolls(changes, tn, dieSize, startingValue, why) {
    if (!changes || !changes.some((c) => c !== null && c !== undefined)) {
      return '<span class="dice-note">No dice rerolled' + (why ? ' (' + why + ')' : '') + '</span>';
    }
    return DiceRenderer.renderDice(changes, tn, dieSize, startingValue, 'spacer');
  }

  // Why a reroll with these slots may find nothing: a bonus rerolls dice that
  // are not Successes, a penalty rerolls Successes, a Condition may reroll
  // only Aces.
  static rerollWhy(positive, negative, critical) {
    if (positive && !negative && !critical) return 'none below the TN';
    if (negative && !positive) return 'no Successes';
    if (critical && !positive && !negative) return 'no Aces';
    return '';
  }
}
