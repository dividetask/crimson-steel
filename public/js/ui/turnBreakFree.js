import { ActionBuilder } from './actionBuilder.js';
import { ActionResult } from './actionResult.js';
import { placeCommitProxy, mountActionRow } from './turnCommit.js';
import { loadFragment, loadFailed } from './builderLoad.js';
import { logCheckRolls } from './checkRoll.js';

// Turn Action panel — Break Free (turn_action_stub.md → Break Free).
//
// A Main Action: the Athletics check in the shared Action Builder (its dice,
// any Luck, then the Roll — rolled on the player's phone when they have one),
// then the shared Action Result block saying what its Successes do. Committing
// spends the dice from the Combat Pool; the server ends the Condition when the
// Successes suffice.
export class TurnBreakFree {
  static ensureLoaded(container) {
    if (!container) return;
    // Set up already: only a load that failed is fetched again (builderLoad.js).
    if (container.dataset.tbfLoaded) {
      if (container._loadFailed) TurnBreakFree._load(container);
      return;
    }
    container.dataset.tbfLoaded = '1';
    container._combatantId = parseInt(container.getAttribute('data-combatant-id'), 10);

    container.addEventListener('action:confirmed', (e) => {
      const roll = (e.detail.rolls || []).find((r) => r.id === 'break_free') || {};
      container._pending = { dice: roll.dice_count || 0, successes: roll.successes || 0,
                             luck: ActionBuilder.luckSpends(e.detail.choices || {}) };
      TurnBreakFree._result(container);
    });
    container.addEventListener('click', (e) => {
      const t = e.target;
      if (!t.closest) return;
      if (t.closest('.ta-retry')) { TurnBreakFree._load(container); return; }
      // The roll is opened again: what it did is no longer known.
      if (t.closest('.btn-rolls-change') || t.closest('.cr-step-change')) { TurnBreakFree._clear(container); return; }
      if (t.closest('.ar-commit')) { e.preventDefault(); TurnBreakFree._commit(container); }
    });

    TurnBreakFree._load(container);
  }

  static _label(container) {
    return container.getAttribute('data-label') || 'Break Free (' + container.getAttribute('data-condition') + ')';
  }

  static _load(container) {
    container.innerHTML = '<p class="ta-attack-loading">Loading roll…</p>';
    loadFragment(container, '/encounter/break_free_builder?combatant_id=' + encodeURIComponent(container._combatantId))
      .then((html) => {
        container.innerHTML = html + '<div class="ta-result ta-bf-result"></div>';
        const builder = container.querySelector('.action-builder');
        if (!builder) throw new Error('no builder came back');
        let blob; try { blob = JSON.parse(builder.dataset.builder); } catch (e) { blob = {}; }
        container._rules = blob.break_free || {};
        container._name = ((blob.rolls || [])[0] || {}).creature_name || '';
        container._builder = builder;
        ActionBuilder.ensureLoaded(builder);
        mountActionRow(builder, TurnBreakFree._label(container));
      })
      .catch((err) => loadFailed(container, container, 'the roll', err));
  }

  static _slot(container) { return container.querySelector('.ta-bf-result'); }

  static _clear(container) {
    container._pending = null;
    const slot = TurnBreakFree._slot(container);
    if (slot) slot.innerHTML = '';
    const proxy = container.querySelector('.ta-confirm-slot');
    if (proxy) proxy.innerHTML = '';
  }

  static _result(container, error) {
    const p = container._pending;
    const slot = TurnBreakFree._slot(container);
    if (!p || !slot) return;
    const condition = container.getAttribute('data-condition');
    const leaves = container.getAttribute('data-leaves');
    const freed = p.successes >= (parseInt(container.getAttribute('data-needs'), 10) || 1);
    const outcome = freed ? (leaves ? leaves + ' instead of ' + condition : 'No longer ' + condition) : 'Still ' + condition;
    // A die each, and never less than the Main Action Minimum (encounter_design.md → Break Free).
    // A Save Again costs no Combat Pool (encounter_design.md → Save Again).
    const save = container.hasAttribute('data-save');
    const cost = p.pool != null ? p.pool : Math.max(p.dice, (container._rules || {}).minimum || 0);
    const confirm = save ? 'Confirm Save' : 'Confirm Break Free';
    ActionResult.render(slot, {
      fields: (save ? [] : [{ key: 'pool', label: 'Combat Pool — ' + (container._name || 'the Combatant'), value: cost, editable: true }])
        .concat([{ key: 'successes', label: 'Successes', value: p.successes, editable: false }]),
      notes: [{ label: 'Result', value: outcome }].concat(error ? [{ label: 'Note', value: error }] : []),
      commitLabel: confirm
    });
    placeCommitProxy(container, confirm);
  }

  static _commit(container) {
    const p = container._pending;
    if (!p) return;
    p.pool = container.hasAttribute('data-save') ? 0 : ActionResult.field(TurnBreakFree._slot(container), 'pool');
    const payload = { combatant_id: container._combatantId, successes: p.successes, dice: p.dice,
                      pool: p.pool, luck: p.luck };
    // A player's request opened from the Player actions panel closes its flow.
    if (container.dataset.flowId) payload.flow_id = container.dataset.flowId;
    fetch('/encounter/break_free', {
      method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify(payload)
    })
      .then((r) => r.json().catch(() => null))
      .then((res) => {
        if (!res || res.ok === false) {
          TurnBreakFree._result(container, (res && res.error) || 'Could not break free.');
          return;
        }
        logCheckRolls(container._builder);
        // The Roll Log posts are under way; the reload shows the turn as it now stands.
        setTimeout(() => window.location.reload(), 150);
      })
      .catch(() => { /* leave the block in place for a retry */ });
  }
}
