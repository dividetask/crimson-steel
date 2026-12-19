import { ActionBuilder } from './actionBuilder.js';
import { DiceConfig } from '../config.js';
import { ActionResult } from './actionResult.js';
import { RollController } from './rollController.js';
import { RollsWrapper } from './rollsWrapper.js';
import { placeCommitProxy, mountActionRow } from './turnCommit.js';
import { TurnRollTable } from './turnRollTable.js';
import { loadFragment, loadFailed } from './builderLoad.js';

// The chosen action's display name, stashed on the turn panel when the menu
// button was clicked (app.js selectTurnAction), for the in-builder Action row.
function actionLabel(container) {
  const panel = container.closest && container.closest('.turn-action');
  return (panel && panel.dataset.actionLabel) || 'Attack';
}

// Turn Action panel — Attack (turn_action_stub.md → Attack).
//
// Thin host for the Action Builder. Confirm is multi-stage so the DM
// can review before anything is saved:
//   1st Confirm  -> non-mutating PREVIEW (commit:false). When the weapon
//       carries magical Damage Riders, a second Roll Resolution Stub (the 4
//       extra dice per rider, at the attack's Target Number) renders first;
//       the DM rolls + Confirms it and it collapses to its own row (with a
//       Change button). Then the editable Damage / Bleed / Combat-Pool screen
//       appears. With no riders the damage screen shows immediately.
//   Final Confirm -> the "Commit attack" button: applies the (possibly edited)
//       result for real (spends Combat Pool, applies damage + bleed + rider
//       damage), locks.
export class TurnAttack {
  static ensureLoaded(container) {
    if (!container) return;
    // Set up already: only a load that failed is fetched again (builderLoad.js).
    if (container.dataset.taLoaded) { if (container._loadFailed) TurnAttack._load(container); return; }
    container.dataset.taLoaded = '1';
    container._attackerId = container.getAttribute('data-attacker-id');

    container.addEventListener('action:confirmed', (e) => { container._rend = null; TurnAttack._preview(container, e.detail); });
    container.addEventListener('click', (e) => {
      if (e.target.closest && e.target.closest('.ta-rend-second')) { TurnAttack._rendHold(container); return; }
      if (e.target.closest && e.target.closest('.ta-rend-stop')) {
        container._rend = 'decline';
        TurnAttack._preview(container, container._lastDetail);
        return;
      }
      if (e.target.closest && e.target.closest('.ta-retry')) { TurnAttack._load(container); return; }
      if (e.target.closest && e.target.closest('.ar-commit')) { e.preventDefault(); TurnAttack._commit(container); }
      // The rider phase's Roll / Confirm live in the builder's top Rolls
      // header (the same controls slot the attack roll used) with their own
      // classes, so neither app.js's shared wrapper delegation nor the
      // builder's own Confirm reacts to them — turnAttack drives the nested
      // rider stub directly.
      if (e.target.closest && e.target.closest('.ta-rider-roll')) { TurnAttack._riderRoll(container); return; }
      if (e.target.closest && e.target.closest('.ta-rider-confirm')) { TurnAttack._riderConfirm(container); return; }
      // The rider rows' own Change (under their collapsed results): app.js
      // re-expands the nested stub; we re-arm the header controls.
      if (e.target.closest && e.target.closest('.ta-rider-stub .btn-rolls-change')) { TurnAttack._onRiderChange(container); return; }
      // The builder's main Change (re-opening the attack itself) or a step
      // summary's per-step Change leaves the rider phase entirely — restore
      // the builder's own header controls. (No `return`: the builder's own
      // listener still processes the step Change.)
      const mainChange = e.target.closest && e.target.closest('.btn-rolls-change');
      if (mainChange && !mainChange.closest('.ta-rider-stub')) TurnAttack._exitRiderPhase(container);
      const stepChange = e.target.closest && e.target.closest('.cr-step-change');
      if (stepChange && !stepChange.closest('.ta-rider-stub')) TurnAttack._exitRiderPhase(container);
    });
    // Editing the Damage field re-buckets the Minor/Moderate/Major split live.
    container.addEventListener('input', (e) => {
      if (e.target.closest && e.target.closest('.ar-input[data-key="damage"], .ar-input[data-key="threshold"]')) TurnAttack._renderSplit(container);
    });
    // Toggling a post-roll defender Reaction (Danger Sense / Primal Tenacity)
    // adjusts this attack's damage / severity live.
    container.addEventListener('change', (e) => {
      if (e.target.closest && e.target.closest('.ar-reaction-toggle')) TurnAttack._onReactionToggle(container, e.target);
    });

    TurnAttack._load(container);
  }

  static _load(container) {
    container.innerHTML = '<p class="ta-attack-loading">Loading attack…</p><div class="ta-result" hidden></div>';
    // The Active Spells pane reuses this host but loads a different builder (its
    // weapon list is the conjured Spell strikes); resolution is identical, so it
    // still posts to /encounter/resolve_attack.
    const builderUrl = container.getAttribute('data-builder-url') || '/encounter/attack_builder';
    // Active Spells panes name the specific channelled strike to build (by
    // Spell name); the plain Attack pane has none.
    const params = new URLSearchParams({ attacker_id: container._attackerId });
    const strikeSpell = container.getAttribute('data-strike-spell');
    if (strikeSpell != null && strikeSpell !== '') params.set('strike_spell', strikeSpell);
    loadFragment(container, builderUrl + '?' + params.toString())
      .then((html) => {
        container.innerHTML = html + '<div class="ta-result" hidden></div>';
        const builder = container.querySelector('.action-builder');
        if (!builder) throw new Error('no attack came back');
        ActionBuilder.ensureLoaded(builder);
        mountActionRow(builder, actionLabel(container));
        // A Roll Table Reaction (Kesser's Gambit) a bystander may answer this
        // attack with rides alongside the builder in the same fragment.
        TurnRollTable.mount(container);
      })
      .catch((err) => loadFailed(container, container, 'the attack', err));
  }

  // Translate the builder's confirmed choices into a resolve payload.
  static _payload(container, detail, commit) {
    const choices = detail.choices || {};
    const rolls = detail.rolls || [];
    const weaponType = String(choices.action || '').split('|')[0];
    // Defence values are "<type>|<dice>" where <type> may be "parry:<weapon>";
    // the server's defence kind is the base before ':'.
    const defFull = String(choices.defense || 'none');
    const defenseName = defFull.split('|')[0].split(':')[0];
    const atk = rolls.find((r) => r.id === 'attacker') || {};
    const base = {
      target_id: choices.target,
      weapon_type: weaponType,
      commit: commit,
      // Luck spent on this attack (one entry per source; source_id null = DM).
      // The rerolls are already on the chosen Rolls; the server only debits
      // each source's Reservoir / DM pool on commit.
      luck: ActionBuilder.luckSpends(choices),
      attacker: { id: parseInt(container._attackerId, 10), dice: atk.dice_count, speed: atk.speed, successes: atk.successes,
                  faces: atk.dice || null }
    };
    // Power Attack: dice paid for and held back ("power|<n>").
    if (choices.power) base.power_attack = parseInt(String(choices.power).split('|')[1], 10) || 0;
    // The weapon's +X extra dice (plain or flavored), rolled with the attack.
    const ench = rolls.find((r) => r.id === 'enchant');
    if (ench) base.enchant = { dice: ench.dice_count, successes: ench.successes, tn: ench.tn, faces: ench.dice || null };
    // An Active Spells strike names its Spell so a committed strike can remember
    // the target it hit (the weapon then stops re-asking on later strikes).
    const strikeSpell = container.getAttribute('data-strike-spell');
    if (strikeSpell) base.active_spell_name = strikeSpell;
    // A player-driven attack pre-filled from the Player actions panel
    // (flowsPanel.js): the commit closes that flow.
    if (container.dataset.flowId) base.flow_id = container.dataset.flowId;
    // Rend: 'hold' keeps this claw's damage for the second claw; 'decline' stops at one.
    if (container._rend) base.rend = container._rend;

    // Target's own defense (Dodge / Block / Parry / none).
    const def = rolls.find((r) => r.id === 'defender');
    const declared = def && defenseName !== 'none';
    Object.assign(base, {
      defense: declared
        ? { choice: defenseName, id: choices.target, dice: def.dice_count, speed: def.speed || 0, successes: def.successes }
        : { choice: 'none' }
    });

    // Ally Defense: a shielding caster interposing their shield as an additional
    // Opposing Roll (its own step, independent of the target's defense). The
    // value is "shield:<casterId>|<dice>"; the server resolves the spell name.
    const allyFull = String(choices.ally_defense || 'none');
    if (allyFull.split('|')[0].indexOf('shield:') === 0) {
      const sh = rolls.find((r) => r.id === 'shield') || {};
      base.shield = { id: parseInt(allyFull.split('|')[0].split(':')[1], 10),
                      dice: parseInt(allyFull.split('|')[1], 10) || 0, successes: sh.successes || 0 };
    }
    // Timely Inspiration: value "inspire:<casterId>|<dice>", rolled as "inspire-<casterId>".
    const inspiration = Object.keys(choices).filter((k) => k.indexOf('inspire:') === 0).map((k) => {
      const v = String(choices[k] || 'none').split('|');
      if (v[0].indexOf('inspire:') !== 0) return null;
      const id = parseInt(v[0].split(':')[1], 10);
      const r = rolls.find((x) => x.id === `inspire-${id}`) || {};
      return { id, dice: parseInt(v[1], 10) || 0, successes: r.successes || 0 };
    }).filter((x) => x && x.dice > 0);
    if (inspiration.length) base.inspiration = inspiration;
    return base;
  }

  // First Confirm: non-mutating preview. Keep the builder; show the editable
  // result underneath so the DM can still go back.
  static _preview(container, detail) {
    container._lastDetail = detail;
    const payload = TurnAttack._payload(container, detail, false);
    TurnAttack._post(container, payload, (res) => TurnAttack._renderResult(container, res, false));
  }

  // Second Confirm: apply the attack for real, carrying any DM edits.
  static _commit(container) {
    if (!container._lastDetail) return;
    const payload = TurnAttack._payload(container, container._lastDetail, true);
    payload.override = TurnAttack._gatherOverride(container);
    payload.defender_reactions = TurnAttack._reactionsChosen(container);
    const hw = TurnAttack._healingWordChosen(container);
    if (hw) payload.healing_word = hw;
    TurnAttack._post(container, payload, (res) => TurnAttack._renderResult(container, res, true));
  }

  // Rend's second claw: commit this claw with its damage held (the server
  // lands it with the next claw), then the page reopens on the second claw.
  static _rendHold(container) {
    if (!container._lastDetail) return;
    container._rend = 'hold';
    const payload = TurnAttack._payload(container, container._lastDetail, true);
    TurnAttack._post(container, payload, (res) => TurnAttack._renderResult(container, res, true));
  }

  // Read the editable result fields into an override the server applies.
  static _gatherOverride(container) {
    const f = ActionResult.fields(TurnAttack._screen(container));
    const o = {};
    if ('damage' in f) o.damage = f.damage;
    const res = container._lastRes || {};
    if ('threshold' in f && f.threshold !== num(res.threshold) + num(res.damage_resilience)) o.threshold = f.threshold;
    if ('bleed' in f) o.bleed = f.bleed;
    if ('poison' in f) o.poison = f.poison;
    ['enchant_damage', 'shock', 'self_damage'].forEach((k) => { if (k in f) o[k] = f[k]; });
    const pools = Object.keys(f).filter((k) => k.indexOf('pool:') === 0)
      .map((k) => ({ id: num(k.slice(5)), amount: f[k] }));
    if (pools.length) o.pool_spends = pools;
    return o;
  }

  static _post(container, payload, onOk) {
    fetch('/encounter/resolve_attack', {
      method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify(payload)
    })
      .then((r) => r.json().catch(() => null))
      .then((res) => {
        const slot = container.querySelector('.ta-result');
        if (!res || res.ok === false) {
          if (slot) { slot.hidden = false; slot.innerHTML = `<p class="ta-warn">${(res && res.error) || 'Could not resolve the attack.'}</p>`; }
          return;
        }
        onOk(res);
      })
      .catch(() => {
        const slot = container.querySelector('.ta-result');
        if (slot) { slot.hidden = false; slot.innerHTML = '<p class="ta-warn">Could not resolve the attack.</p>'; }
      });
  }

  static _renderResult(container, res, committed) {
    const slot = container.querySelector('.ta-result');
    if (!slot) return;
    container._lastRes = res;

    if (committed) {
      // Attack applied — the panel's work is done. Reload so the tracker
      // reflects the new HP / Combat Pool and the Attack pane resets; no
      // intermediate result screen.
      window.location.reload();
      return;
    }

    container._riders = res.riders || [];
    container._riderRolls = {};

    // Re-render: drop any rider phase from a previous preview (a Change may
    // have swapped to a rider-less weapon).
    TurnAttack._exitRiderPhase(container);

    // When the weapon has Damage Riders, the rider rows are injected into the
    // attack builder's own results block — directly under the Net Degree of
    // Success line — as a continuation of the same attack table. Their Roll /
    // Confirm controls mount into the builder's TOP Rolls header (the same
    // slot the attack roll's controls used), not a second mid-panel header.
    // The DM rolls + Confirms; the rows collapse beneath Net Degree of
    // Success, and only then is the editable damage screen (in .ta-result
    // below) revealed. With no riders the damage screen shows straight away.
    if (container._riders.length) {
      const { tn, dieSize } = TurnAttack._attackerTn(container);
      const results = container.querySelector('.action-builder .rolls-results');
      const stubHtml = `<div class="ta-rider-stub">${TurnAttack._riderStubHtml(container._riders, tn, dieSize)}</div>`;
      const changeBtn = results && results.querySelector(':scope > .btn-rolls-change');
      if (changeBtn) changeBtn.insertAdjacentHTML('beforebegin', stubHtml);
      else if (results) results.insertAdjacentHTML('beforeend', stubHtml);
      TurnAttack._enterRiderPhase(container);
      slot.hidden = false;
      slot.innerHTML = '<div class="ta-damage-screen" hidden></div>';
    } else {
      slot.hidden = false;
      slot.innerHTML = '<div class="ta-damage-screen"></div>';
      TurnAttack._renderDamageScreen(container, res);
    }
  }

  // ---- Damage Rider phase ------------------------------------------------
  //
  // The rider roll is a real phase of the attack builder's flow: its Roll /
  // Confirm buttons live in the builder's top Rolls header (the `__dice`
  // controls step aside), and the rider rows render under the collapsed
  // attack results. The buttons carry their own classes so the shared
  // wrapper delegation (app.js) and the builder's Confirm ignore them.

  static _riderWrapper(container) {
    const stub = container.querySelector('.ta-rider-stub');
    return stub && stub.querySelector('.rolls-wrapper');
  }

  static _enterRiderPhase(container) {
    const actions = container.querySelector('.action-builder .rolls-header .rolls-actions');
    if (!actions) return;
    const dice = actions.querySelector('.step-controls[data-step="__dice"]');
    if (dice) dice.dataset.state = 'complete';
    let ctrl = actions.querySelector('.ta-rider-controls');
    if (!ctrl) {
      ctrl = document.createElement('div');
      ctrl.className = 'step-controls ta-rider-controls';
      ctrl.dataset.step = '__riders';
      const label = (container._riders || []).length > 1 ? 'Roll All' : 'Roll';
      ctrl.innerHTML = '<span class="step-kind-label">Damage Riders</span>' +
        `<button type="button" class="ta-rider-roll">${label}</button>` +
        '<button type="button" class="ta-rider-confirm">Confirm</button>';
      actions.appendChild(ctrl);
    }
    ctrl.dataset.state = 'active';
    actions.hidden = false;
  }

  // Leave the rider phase (the builder's main Change, or a re-preview):
  // remove the header controls, hand the slot back to the builder's own
  // Roll All / Confirm, and drop the rider rows + damage screen.
  static _exitRiderPhase(container) {
    const actions = container.querySelector('.action-builder .rolls-header .rolls-actions');
    const ctrl = actions && actions.querySelector('.ta-rider-controls');
    if (!ctrl) return;
    ctrl.remove();
    // Hand the slot back only from the state we put it in: a per-step Change
    // runs the builder's own rewind first (setting __dice to 'pending'), and
    // that state must survive until the steps re-complete.
    const dice = actions.querySelector('.step-controls[data-step="__dice"]');
    if (dice && dice.dataset.state === 'complete') dice.dataset.state = 'active';
    const stub = container.querySelector('.ta-rider-stub');
    if (stub) stub.remove();
    container._riderRolls = {};
    const screen = container.querySelector('.ta-damage-screen');
    if (screen) { screen.hidden = true; screen.innerHTML = ''; }
  }

  // Top-header Roll: roll only the rider rows (the nested wrapper), never
  // the already-confirmed attack rolls.
  static _riderRoll(container) {
    const w = TurnAttack._riderWrapper(container);
    if (w) RollController.rollAll(w);
  }

  // Build the editable damage screen via the shared Action Result renderer.
  // The weapon's base Damage, each magical rider's bonus Damage, any Vicious-
  // style self-inflicted Damage, Bleed, Poison, and per-participant Combat Pool
  // are all editable fields; the rider boxes are prefilled from the rider roll.
  static _renderDamageScreen(container, res) {
    const screen = TurnAttack._screen(container);
    if (!screen) return;
    if (res.rend_available) { TurnAttack._renderRendChoice(container, screen, res); return; }
    const nameOf = TurnAttack._namer(container);
    const spends = (res.pool_spends || []).filter((s) => s.amount > 0);
    const fields = [];
    fields.push({ key: 'damage', label: 'Damage', value: res.damage, editable: true,
                  suffix: res.damage_type || '', split: true, math: TurnAttack._mathText(res, res.damage) });
    // Threshold + Damage Resilience: one Severity bucket. Changing it re-splits the damage.
    fields.push({ key: 'threshold', label: 'Threshold', value: num(res.threshold) + num(res.damage_resilience), editable: true,
                  after: TurnAttack._thresholdText(res) });
    // A typed weapon's enchantment: its converted bonus + flavored-dice damage
    // (or Merciful Shock), and Vicious's damage to the wielder.
    const ench = res.enchantment;
    if (ench) {
      if ('shock' in ench) {
        fields.push({ key: 'shock', label: `${ench.label} shock`, value: ench.shock, editable: true });
      } else {
        fields.push({ key: 'enchant_damage', label: `${ench.label} damage`, value: ench.damage,
                      editable: true, suffix: ench.damage_type || '' });
      }
      // Only a weapon that hurts its wielder (Vicious) sends this, and only an
      // attack that rolled a 1 has any: no empty box on every other hit.
      if (ench.self_damage && num(ench.self_damage.amount) > 0) {
        fields.push({ key: 'self_damage', label: 'Self damage (wielder)', value: ench.self_damage.amount,
                      editable: true, suffix: ench.self_damage.severity });
      }
    }
    fields.push({ key: 'bleed', label: 'Bleed', value: res.bleed, editable: true });
    // Poison — only weapons that inject an Affliction (a spider's venom) return
    // a poison_name; its potency is editable like Bleed.
    if (res.poison_name) {
      fields.push({ key: 'poison', label: 'Poison', value: res.poison || 0, editable: true, suffix: res.poison_name });
    }
    spends.forEach((s) => {
      fields.push({ key: `pool:${s.id}`, label: `Combat Pool — ${nameOf(s.id)}`, value: s.amount, editable: true });
    });
    // Post-roll defender Reactions (Danger Sense / Primal Tenacity) the target
    // may use against this hit — offered only when it declared no defense.
    const reactions = (container._lastRes && container._lastRes.defender_reactions_available) || [];
    // A hostile action ends the Conditions that say so (lulled), on its target's side.
    const notes = ((container._lastRes && container._lastRes.ends_conditions) || [])
      .map((e) => ({ label: `Ends ${e.label}`, value: e.names.join(', ') }));
    ActionResult.render(screen, { fields, notes, reactions, commitLabel: 'Commit attack' });
    TurnAttack._renderHealingWord(screen, (container._lastRes && container._lastRes.healing_word_available) || []);
    // Surface a Commit button at the top of the Turn Action stub (the action
    // menu's confirm slot) so the DM commits without reaching down to the result.
    placeCommitProxy(container, 'Commit attack');
    TurnAttack._renderSplit(container);
  }

  static _screen(container) { return container.querySelector('.ta-damage-screen'); }

  // Rend (talents.yaml → Rend): asked before the damage settles, so its
  // reactions answer the whole wound.
  static _renderRendChoice(container, screen, res) {
    const slot = container.querySelector('.ta-confirm-slot');
    if (slot) slot.innerHTML = '';
    screen.innerHTML = '<div class="ta-rend-choice">' +
      `<p>Claw hits for <strong>${num(res.damage)}</strong> damage. <strong>Rend:</strong> a second claw lands with it as one wound.</p>` +
      '<button type="button" class="ce-btn ta-rend-second">Second claw</button> ' +
      '<button type="button" class="ce-btn ta-rend-stop">Stop at one claw</button>' +
      '</div>';
  }

  // Markup for the rider Roll Resolution Stub — the standard `.rolls-wrapper`
  // the dice engine + app.js delegation already drive (Roll All / Confirm /
  // Change). One Roll per rider: `rider.dice` dice at the attack's TN.
  static _riderStubHtml(riders, tn, dieSize) {
    // failure_modifier 0: rider (bonus) damage counts Successes and Crits but
    // never lets a rolled 1 subtract from the total. Crits still count double
    // (the Dice Resolution default critical_modifier), so the Result column is
    // the bonus damage the rider deals.
    const cfgFor = (r) => esc(JSON.stringify({ dice_count: r.dice, tn: tn, die_size: dieSize, starting_value: 0, failure_modifier: 0 }));
    const bodies = riders.map((r, i) => (
      `<tbody class="roll-group" data-roll-idx="${i}" data-rider-id="${r.id}" data-roll-id="rider-${r.id}" data-config='${cfgFor(r)}'>` +
        '<tr class="roll-row row-initial">' +
          `<td rowspan="1" class="character-cell">` +
            `<span class="stub-line creature-name">${esc(r.label)}</span>` +
            `<span class="stub-line params">${r.dice} dice @ TN ${tn}</span>` +
            `<span class="stub-line roll-name"><em>(${esc(TurnAttack._riderTypeNote(r))})</em></span>` +
          '</td>' +
          '<td class="mod-cell"></td><td class="mod-cell"></td>' +
          '<td class="dice-cell"><span class="dice-placeholder">[ &mdash; ]</span></td>' +
          '<td rowspan="1" class="result-cell"><input class="result-input" type="text" value=""></td>' +
          '<td rowspan="1" class="result-cell"><input class="result-input" type="text" value=""></td>' +
          '<td rowspan="1" class="lock-cell"><button type="button" class="lock-btn" aria-label="Toggle lock"></button></td>' +
        '</tr>' +
      '</tbody>'
    )).join('');
    const resultRows = riders.map((r, i) => (
      `<div class="rolls-result-row" data-roll-idx="${i}">` +
        `<span class="rolls-result-name">${esc(r.label)}:</span>` +
        '<span class="rolls-result-value"></span>' +
      '</div>'
    )).join('');
    // No header of its own: the rider phase's Roll / Confirm live in the
    // builder's top Rolls header (see _enterRiderPhase); only a slim title
    // line marks the rows.
    return '<div class="rolls-wrapper" data-stub="roll" data-state="active">' +
      '<div class="ta-rider-title">Damage Riders</div>' +
      '<table class="stub-table roll-table">' +
        '<colgroup><col class="col-character"><col class="col-mod"><col class="col-mod"><col class="col-dice"><col class="col-result"><col class="col-result"><col class="col-lock"></colgroup>' +
        '<thead><tr><th>Rider</th><th>Reroll</th><th>Nudge</th><th>Dice</th><th>Result</th><th>Crits</th><th></th></tr></thead>' +
        bodies +
      '</table>' +
      '<div class="rolls-results" hidden>' + resultRows +
        '<button type="button" class="btn-rolls-change"><span class="cr-change-icon">↶</span> Change</button>' +
      '</div>' +
    '</div>';
  }

  static _riderTypeNote(r) {
    return r.kind === 'named_effect' ? cap(String(r.effect || '')) : (r.damage_type || '');
  }

  // Top-header Confirm for the rider phase: read each rider's rolled dice,
  // record the Successes / 1s for the commit payload, collapse the rider rows
  // (relabelled with the damage each deals), retire the header controls, and
  // reveal the damage screen.
  static _riderConfirm(container) {
    const w = TurnAttack._riderWrapper(container);
    if (!w) return;
    TurnAttack._computeRiderResults(container);
    RollsWrapper.collapse(w);
    const stub = container.querySelector('.ta-rider-stub');
    (container._riders || []).forEach((rider) => {
      const r = container._riderRolls[rider.id] || { damage: 0, self_damage: 0 };
      const cell = stub && stub.querySelector(`.rolls-result-row[data-roll-idx="${rider.id}"] .rolls-result-value`);
      if (cell) cell.textContent = TurnAttack._riderOutcomeText(rider, r);
    });
    const ctrl = container.querySelector('.ta-rider-controls');
    if (ctrl) ctrl.dataset.state = 'complete';
    const actions = container.querySelector('.action-builder .rolls-header .rolls-actions');
    if (actions) actions.hidden = true;
    TurnAttack._renderDamageScreen(container, container._lastRes || {});
    const screen = container.querySelector('.ta-damage-screen');
    if (screen) screen.hidden = false;
  }

  // The rider rows' Change re-opens the dice (app.js expands the nested
  // wrapper): re-arm the header Roll / Confirm and hide the damage screen
  // until the DM re-Confirms the riders.
  static _onRiderChange(container) {
    container._riderRolls = {};
    const ctrl = container.querySelector('.ta-rider-controls');
    if (ctrl) ctrl.dataset.state = 'active';
    const actions = container.querySelector('.action-builder .rolls-header .rolls-actions');
    if (actions) actions.hidden = false;
    const screen = container.querySelector('.ta-damage-screen');
    if (screen) { screen.hidden = true; screen.innerHTML = ''; }
  }

  // Read each rider roll's outcome. The bonus damage is the roll's Result
  // (Degrees of Success with failure_modifier 0 — Crits count double, 1s never
  // subtract) times the rider's per-Success amount. A rolled 1 only feeds
  // Vicious-style self-damage (minimum + amount per 1), never the bonus damage.
  static _computeRiderResults(container) {
    const stub = container.querySelector('.ta-rider-stub');
    const rolls = {};
    (container._riders || []).forEach((rider) => {
      const g = stub && stub.querySelector(`tbody.roll-group[data-rider-id="${rider.id}"]`);
      let result = 0; let ones = 0;
      if (g) {
        const input = g.querySelector('.result-input');
        result = input ? num(input.value) : 0;
        ones = g.querySelectorAll('.dice-cell .die.fail').length;
      }
      const damage = Math.max(0, result) * (rider.amount || 1);
      const self = rider.self_damage
        ? (rider.self_damage.minimum || 0) + ones * (rider.self_damage.amount || 0)
        : 0;
      rolls[rider.id] = { result: result, ones: ones, damage: damage, self_damage: self };
    });
    container._riderRolls = rolls;
  }

  // Human-readable summary of a rolled rider, mirroring the server's math.
  static _riderOutcomeText(rider, roll) {
    const parts = [];
    if (rider.kind === 'named_effect') {
      parts.push(`${roll.damage} ${rider.effect}`);
    } else {
      const sev = rider.severity ? ' ' + rider.severity : '';
      parts.push(`${roll.damage}${sev} ${rider.damage_type}`);
    }
    if (rider.self_damage) {
      parts.push(`wielder takes ${roll.self_damage} ${rider.self_damage.severity}`);
    }
    return parts.join('; ');
  }

  // The attacker Roll's Target Number and die size, read from the builder's
  // attacker roll-group config (where the rider dice are rolled).
  static _attackerTn(container) {
    const g = container.querySelector('.roll-group[data-roll-id="attacker"]');
    let tn = 0; let dieSize = DiceConfig.default().dieSize;
    if (g) { try { const c = JSON.parse(g.dataset.config); tn = c.tn; dieSize = c.die_size; } catch (e) { /* defaults */ } }
    return { tn: tn, dieSize: dieSize };
  }

  // Re-bucket the current Damage input into Minor/Moderate/Major using the
  // target's Threshold + Damage Resilience (mirrors the server's bucketing).
  // How the Damage box's number was reached (encounter_design.md → Apply
  // Damage): "6 base + 2 bonus + 3 Successes − 5 tier mismatch − 2 armor = 4".
  // A typed-in value, or Healing Word, shows after it.
  // "3 weapon + 2 Damage Resilience": what the Threshold box starts at.
  static _thresholdText(res) {
    return `${num(res.threshold)} weapon + ${num(res.damage_resilience)} Damage Resilience`;
  }

  static _mathText(res, shown) {
    const m = res && res.damage_math;
    if (!m) return '';
    const terms = [`${num(m.base)} base`];
    if (num(m.bonus)) terms.push(`+ ${num(m.bonus)} bonus`);
    terms.push(`+ ${num(m.successes)} Success${num(m.successes) === 1 ? '' : 'es'}`);
    if (num(m.inherent_dr)) terms.push(`− ${num(m.inherent_dr)} tier mismatch`);
    if (num(m.passive_dr)) terms.push(`− ${num(m.passive_dr)} armor`);
    if (num(m.reaction_dr)) terms.push(`− ${num(m.reaction_dr)} reaction`);
    const raw = num(m.base) + num(m.bonus) + num(m.successes) - num(m.inherent_dr) - num(m.passive_dr) - num(m.reaction_dr);
    let text = `${terms.join(' ')} = ${num(m.computed)}${raw < 0 ? ' (not below 0)' : ''}`;
    // Rend: the held first claw adds to this one (talents.yaml → Rend).
    if (m.rend_first != null) {
      const first = num(m.rend_first);
      text = res.rend_second_missed
        ? `first claw ${first} (second claw missed) = ${num(m.computed)}`
        : `${terms.join(' ')} = ${num(m.computed) - first}${raw < 0 ? ' (not below 0)' : ''} + ${first} first claw = ${num(m.computed)}`;
    }
    const hw = res.healing_word;
    const afterHw = num(m.computed) - (hw ? num(hw.prevented) : 0);
    if (hw && num(hw.prevented)) text += ` − ${num(hw.prevented)} ${hw.spell_name || 'Healing Word'} = ${afterHw}`;
    if (num(shown) !== afterHw) text += ` · set to ${num(shown)}`;
    return text;
  }

  static _renderSplit(container) {
    const res = container._lastRes || {};
    const screen = TurnAttack._screen(container);
    const input = screen && screen.querySelector('.ar-input[data-key="damage"]');
    const out = screen && screen.querySelector('.ar-split');
    const math = screen && screen.querySelector('.ar-field[data-key="damage"] .ar-math');
    if (math && input) math.textContent = TurnAttack._mathText(res, input.value);
    if (!input || !out) return;
    const thr = screen.querySelector('.ar-input[data-key="threshold"]');
    const bucket = thr ? num(thr.value) : num(res.threshold) + num(res.damage_resilience);
    const sev = bucketSeverity(num(input.value), bucket, TurnAttack._reactionResilience(container));
    out.textContent = num(input.value) > 0 ? `(${TurnAttack._splitText(sev)})` : '';
  }

  // A checked post-roll Reaction's Damage Reduction trims the damage field; its
  // Damage Resilience widens the Severity buckets (re-split). Mana is debited
  // on commit, where the chosen keys ride along in the payload.
  static _onReactionToggle(container, el) {
    if (el.dataset.target === 'damage_reduction') {
      const screen = TurnAttack._screen(container);
      const dmg = screen && screen.querySelector('.ar-input[data-key="damage"]');
      if (dmg) {
        const amt = num(el.dataset.amount);
        dmg.value = Math.max(0, num(dmg.value) + (el.checked ? -amt : amt));
      }
    }
    TurnAttack._renderSplit(container);
  }

  // Total Damage Resilience from checked Resilience reactions (Danger Sense).
  static _reactionResilience(container) {
    const screen = TurnAttack._screen(container);
    if (!screen) return 0;
    return Array.from(screen.querySelectorAll('.ar-reaction-toggle'))
      .filter((c) => c.checked && c.dataset.target === 'damage_resilience')
      .reduce((s, c) => s + num(c.dataset.amount), 0);
  }

  // The keys of the checked post-roll Reactions, for the commit payload.
  // Healing Word: an ally's reaction once the damage is shown. The DM picks
  // the caster and enters the dice they spend and the Successes rolled; the
  // commit applies the prevention.
  static _renderHealingWord(screen, casters) {
    if (!screen || !casters.length) return;
    const opts = ['<option value="">None</option>']
      .concat(casters.map((c) => `<option value="${c.caster_id}">${esc(c.label)}</option>`)).join('');
    const html = '<div class="ar-reactions ta-healing-word"><div class="ar-reactions-head">Healing Word</div>' +
      `<label>Caster <select class="ta-hw-caster">${opts}</select></label> ` +
      '<label>Dice <input class="ta-hw-dice" type="number" min="0" value="0"></label> ' +
      '<label>Successes <input class="ta-hw-successes" type="number" min="0" value="0"></label></div>';
    const actions = screen.querySelector('.ar-actions');
    if (actions) actions.insertAdjacentHTML('beforebegin', html);
    else screen.insertAdjacentHTML('beforeend', html);
  }

  static _healingWordChosen(container) {
    const box = TurnAttack._screen(container);
    const sel = box && box.querySelector('.ta-hw-caster');
    if (!sel || !sel.value) return null;
    const val = (cls) => parseInt((box.querySelector(cls) || {}).value, 10) || 0;
    return { caster_id: parseInt(sel.value, 10), dice: val('.ta-hw-dice'), successes: val('.ta-hw-successes') };
  }

  static _reactionsChosen(container) {
    return ActionResult.reactionsChosen(TurnAttack._screen(container));
  }

  // The DM tablet's damage card (liveSync.js): the numbers on screen now.
  static _card(container) {
    const res = container._lastRes;
    const screen = TurnAttack._screen(container);
    if (!res || !res.ok || !screen || screen.hidden) return null;
    const f = ActionResult.fields(screen);
    const bucket = 'threshold' in f ? f.threshold : num(res.threshold) + num(res.damage_resilience);
    const damage = 'damage' in f ? f.damage : num(res.damage);
    const ench = res.enchantment || null;
    return {
      hit: !!res.hit, net_dos: num(res.net_dos), damage, damage_type: res.damage_type || '',
      math: res.damage_math || null, threshold: bucket,
      threshold_math: { weapon: num(res.threshold), resilience: num(res.damage_resilience) },
      severity: bucketSeverity(damage, bucket, TurnAttack._reactionResilience(container)),
      enchantment: ench && !('shock' in ench)
        ? { label: ench.label, damage_type: ench.damage_type || '', math: ench.math || null,
            damage: 'enchant_damage' in f ? f.enchant_damage : num(ench.damage), severity: ench.severity_map || {} }
        : null,
    };
  }

  static _splitText(sev) {
    sev = sev || {};
    const parts = ['minor', 'moderate', 'major'].filter((k) => sev[k]).map((k) => `${sev[k]} ${cap(k)}`);
    return parts.length ? parts.join(', ') : 'none';
  }

  // Resolve a Combatant id to a display name from the builder's roll groups,
  // reading ONLY the name text (excluding the TN tooltip span inside it).
  static _namer(container) {
    const map = {};
    container.querySelectorAll('.roll-group').forEach((g) => {
      const nm = g.querySelector('.creature-name');
      if (nm) map[g.dataset.rollId] = nameText(nm);
    });
    const choices = (container._lastDetail || {}).choices || {};
    const byCombatant = {};
    byCombatant[parseInt(container._attackerId, 10)] = map.attacker || ('#' + container._attackerId);
    if (choices.target != null) byCombatant[choices.target] = map.defender || ('#' + choices.target);
    return (id) => byCombatant[id] || ('#' + id);
  }
}

function cap(s) { return String(s).charAt(0).toUpperCase() + String(s).slice(1); }
function num(v) { const n = parseInt(v, 10); return Number.isNaN(n) ? 0 : n; }
function esc(s) { return String(s).replace(/&/g, '&amp;').replace(/'/g, '&#39;').replace(/"/g, '&quot;').replace(/</g, '&lt;').replace(/>/g, '&gt;'); }

// The Roll's creature name has a `.tn-tip` child span; read only its text
// nodes so the tooltip's computation text doesn't leak into the name.
function nameText(el) {
  let t = '';
  el.childNodes.forEach((n) => { if (n.nodeType === 3) t += n.textContent; });
  return t.trim() || el.textContent.trim();
}

// Mirror of Encounter::Severity.runtime_bucket: the bucket width is
// (threshold + damage_resilience), min 1. The first bucket-width of damage is
// Minor, the next bucket-width Moderate, the rest Major.
function bucketSeverity(damage, threshold, resilience) {
  const amount = Math.max(damage, 0);
  if (amount <= 0) return {};
  let bucket = (threshold || 0) + (resilience || 0);
  if (bucket <= 0) bucket = 1;
  const minor = Math.min(amount, bucket);
  const rest = amount - minor;
  const moderate = Math.min(rest, bucket);
  const major = rest - moderate;
  const out = {};
  if (minor > 0) out.minor = minor;
  if (moderate > 0) out.moderate = moderate;
  if (major > 0) out.major = major;
  return out;
}
