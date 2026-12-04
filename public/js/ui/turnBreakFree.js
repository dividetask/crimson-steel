import { ActionResult } from './actionResult.js';
import { actionRowHtml } from './turnCommit.js';
import { logCheckRolls } from './checkRoll.js';

// Turn Action panel — Break Free (turn_action_stub.md → Break Free).
//
// A Main Action: the Athletics check as a Check Resolution Stub, then the
// shared Action Result block saying what its Successes do. Committing sends
// them; the server ends the Condition when they suffice.
export class TurnBreakFree {
  static ensureLoaded(container) {
    if (!container || container.dataset.tbfLoaded) return;
    container.dataset.tbfLoaded = '1';
    container._combatantId = parseInt(container.getAttribute('data-combatant-id'), 10);

    container.addEventListener('click', (e) => {
      const t = e.target;
      if (!t.closest) return;
      // After the wrapper's own Confirm has collapsed the roll.
      if (t.closest('.btn-confirm')) { setTimeout(() => TurnBreakFree._result(container), 0); return; }
      if (t.closest('.btn-rolls-change')) { TurnBreakFree._slot(container).innerHTML = ''; return; }
      if (t.closest('.ar-commit')) { e.preventDefault(); TurnBreakFree._commit(container); }
    });

    container.innerHTML = '<p class="ta-attack-loading">Loading roll…</p>';
    fetch('/encounter/break_free_check?combatant_id=' + encodeURIComponent(container._combatantId),
          { headers: { Accept: 'text/html' } })
      .then((r) => (r.ok ? r.text() : Promise.reject()))
      .then((html) => {
        container.innerHTML = actionRowHtml('Break Free (' + container.getAttribute('data-condition') + ')') +
          '<div class="ta-bf-roll">' + html + '</div><div class="ta-bf-result"></div>';
      })
      .catch(() => { container.innerHTML = '<p class="ta-warn">Could not load the roll.</p>'; });
  }

  static _slot(container) { return container.querySelector('.ta-bf-result'); }

  static _successes(container) {
    const input = container.querySelector('.ta-bf-roll .result-input');
    return input ? (parseInt(input.value, 10) || 0) : 0;
  }

  static _result(container, error) {
    const condition = container.getAttribute('data-condition');
    const leaves = container.getAttribute('data-leaves');
    const successes = TurnBreakFree._successes(container);
    const freed = successes >= (parseInt(container.getAttribute('data-needs'), 10) || 1);
    const outcome = freed ? (leaves ? leaves + ' instead of ' + condition : 'No longer ' + condition) : 'Still ' + condition;
    ActionResult.render(TurnBreakFree._slot(container), {
      fields: [{ key: 'successes', label: 'Successes', value: successes, editable: false }],
      notes: [{ label: 'Result', value: outcome }].concat(error ? [{ label: 'Note', value: error }] : []),
      commitLabel: 'Confirm Break Free'
    });
  }

  static _commit(container) {
    fetch('/encounter/break_free', {
      method: 'POST', headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ combatant_id: container._combatantId, successes: TurnBreakFree._successes(container) })
    })
      .then((r) => r.json().catch(() => null))
      .then((res) => {
        if (!res || res.ok === false) {
          TurnBreakFree._result(container, (res && res.error) || 'Could not break free.');
          return;
        }
        logCheckRolls(container.querySelector('.ta-bf-roll'));
        // The Roll Log posts are under way; the reload shows the turn as it now stands.
        setTimeout(() => window.location.reload(), 150);
      })
      .catch(() => { /* leave the block in place for a retry */ });
  }
}
