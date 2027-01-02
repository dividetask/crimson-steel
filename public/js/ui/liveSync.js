import { ActionBuilder } from './actionBuilder.js';
import { DiceConfig } from '../config.js';
import { DiceRenderer } from './diceRenderer.js';
import { TurnRollTable } from './turnRollTable.js';
import { TurnAttack } from './turnAttack.js';

// The DM's builders, live on the players' phones (docs/project/action_flow.md).
//
// Whenever an Attack / Cast / Item / Ability builder on screen changes, it
// sends the server its state: the step it is on (with its options), its
// choices, and once the dice are up, every Roll (POST /encounter/live/sync).
// The state is compared on the page a few times a second; nothing is sent
// while it stays the same. When a phone answers or rolls, the server says so
// over the page's live-updates connection (GET /encounter/events,
// docs/project/live_updates.md) and the builder fetches it
// (GET /encounter/live/:id). The server turns the builder's state into
// prompts on the phones:
//
//  - A step that is a player's choice (the target's Defense, an ally's
//    Shield, a Bard's Luck) appears on that player's phone. Their answer is
//    picked here by itself; picking it here first makes the phone prompt go
//    away (the builder moves on).
//  - A Roll that belongs to a player with a phone is theirs to roll: its row
//    is locked (Roll All leaves it alone) and shows where it stands, with
//    "Roll for …" (the DM rolls it, seen only here) and "Approve" (shares it
//    with the players). A player's roll replaces a DM roll not yet approved.
//  - Every other Roll is rolled by Roll All as usual; Confirm shares them.
//
// A builder that is hidden (another action picked) tells the server once, so
// its prompts leave the phones.
// How often the page compares each builder's state with what it last sent
// (no request unless it changed), and the slow fallback fetch in case the
// live-updates connection is down.
const CHECK_MS = 500;
const FALLBACK_MS = 30000;
const PANES = { '.ta-attack': 'attack', '.ta-cast': 'cast', '.ta-item': 'item', '.ta-special': 'special',
                '.ta-break-free': 'break_free' };
const ANY_PANE = Object.keys(PANES).join(', ');

// Fudge a phone's roll (lib/action_flow.rb FUDGES).
const FUDGES = [['none', 'No fudge'], ['success', 'Success'], ['failure', 'Failure'], ['crit', 'Critical'], ['fumble', 'Fumble']];

function esc(s) { return String(s).replace(/&/g, '&amp;').replace(/"/g, '&quot;').replace(/</g, '&lt;'); }
function stripTags(s) { return String(s == null ? '' : s).replace(/<[^>]*>/g, '').replace(/&amp;/g, '&').trim(); }
function textOnly(el) {
  if (!el) return '';
  let t = '';
  el.childNodes.forEach((n) => { if (n.nodeType === 3) t += n.textContent; });
  return (t.trim() || el.textContent.trim());
}
function cfgOf(g) { try { return JSON.parse(g.dataset.config); } catch (e) { return {}; } }

function containerOf(root) { return root.closest(ANY_PANE); }
function kindOf(container) {
  for (const sel of Object.keys(PANES)) if (container.matches(sel)) return PANES[sel];
  return 'attack';
}
function visible(root) { return !!(root.offsetParent && root._cb && root._cb.steps && root._cb.steps.length); }

// The builder's own Rolls (a Damage Rider's nested table is not part of it).
function rollGroups(root) {
  return Array.from(root.querySelectorAll('tbody.roll-group'))
    .filter((g) => !g.closest('.ta-rider-stub'));
}
// A weapon's Damage Rider rows (after the attack lands): the attacker's dice.
function riderGroups(root) {
  return Array.from(root.querySelectorAll('.ta-rider-stub tbody.roll-group'));
}
function allGroups(root) { return rollGroups(root).concat(riderGroups(root)); }

function inPlay(g) { return !g.classList.contains('roll-group-excluded') && !g.hidden; }

function activeStep(root) {
  return root._cb.steps.find((s) => root.querySelector('.step-controls[data-step="' + CSS.escape(s.key) + '"][data-state="active"], .step-body[data-step="' + CSS.escape(s.key) + '"][data-state="active"]'));
}
// The dice are up — and stay up after Confirm, while the Damage Riders are
// rolled (turnAttack.js marks the dice step complete then).
function diceUp(root) {
  return !!root.querySelector('.step-controls[data-step="__dice"][data-state="active"], .step-controls[data-step="__dice"][data-state="complete"]');
}

function stepState(root, step) {
  if (step.dynamic === 'luck') {
    const src = (step.luck || {}).source || {};
    const targets = ((step.luck || {}).targets || []).map((t) => {
      const g = root.querySelector('.roll-group[data-roll-id="' + CSS.escape(t.roll_id) + '"]');
      const dice = g && inPlay(g) ? (cfgOf(g).dice_count || 0) : 0;
      // "Garroth Vask's Attack", "Wolf's Dodge".
      const who = g ? textOnly(g.querySelector('.creature-name')) : '';
      const what = g && g.querySelector('.roll-name') ? g.querySelector('.roll-name').textContent.replace(/[()]/g, '').trim() : '';
      const label = who && who !== '—' && what ? who + '’s ' + what : (ActionBuilder._rollLabel(root, t.roll_id) || t.label || t.roll_id);
      return { roll_id: t.roll_id, label, cap: Math.min(src.amount || 0, dice) };
    });
    return { key: step.key, luck: { source: src, targets } };
  }
  let header = step.header_options || [];
  if (step.header_options_by && step.header_options_map) {
    const k = step.header_options_by.map((s) => (root._cb.choices[s] ? root._cb.choices[s].key : '')).join('|');
    header = step.header_options_map[k] || [];
  }
  const body = ActionBuilder._optionsFor(root, step).filter((o) => !o.header_only && o.kind !== 'info');
  const options = header.concat(body).map((o) => ({
    value: o.value, label: stripTags(o.label), summary: stripTags(o.summary || o.label),
    group: o.group, disabled: !!o.disabled, speed: o.speed || 0, fixed: !!o.fixed,
  }));
  return { key: step.key, options };
}

function rollsState(root) {
  return allGroups(root).filter(inPlay).map((g) => {
    const c = cfgOf(g);
    return {
      id: g.dataset.rollId, side: g.dataset.side,
      creature_name: textOnly(g.querySelector('.creature-name')),
      roll_name: (g.querySelector('.roll-name') ? g.querySelector('.roll-name').textContent : '').replace(/[()]/g, '').trim(),
      dice_count: c.dice_count, tn: c.tn, starting_value: c.starting_value || 0, speed: c.speed,
      positive_reroll: c.positive_reroll ? c.positive_reroll.count : 0,
      negative_reroll: c.negative_reroll ? c.negative_reroll.count : 0,
      condition_reroll: c.condition_reroll ? c.condition_reroll.scope : null,
      condition_reroll_label: c.condition_reroll ? c.condition_reroll.label : null,
      bonus_penalty_list: c.bonus_penalty_list || [],
      circumstance: c.circumstance || 0,
      failure_modifier: c.failure_modifier != null ? c.failure_modifier : null,
      critical_modifier: c.critical_modifier != null ? c.critical_modifier : null,
    };
  });
}

function actionLabel(container, kind, choices) {
  if (kind === 'special') return container._ability || '';
  if (kind === 'break_free') return container.getAttribute('data-label') || 'Break Free (' + container.getAttribute('data-condition') + ')';
  const c = kind === 'attack' ? choices.action : choices.spell;
  return c ? stripTags(c.label).split(' — ')[0] : '';
}

function state(root, container) {
  const kind = kindOf(container);
  const panel = container.closest('.turn-action');
  const choices = {};
  Object.keys(root._cb.choices || {}).forEach((k) => { choices[k] = root._cb.choices[k].value; });
  const step = activeStep(root);
  const tgt = String(choices.target || '');
  return {
    flow_id: container.dataset.flowId || null, kind,
    // A Reaction is its caster's action, on the acting Combatant's panel.
    actor_id: parseInt(container.dataset.reaction ? container.dataset.casterId : (panel ? panel.dataset.combatantId : ''), 10) || null,
    reaction: !!container.dataset.reaction,
    choices, target_id: /^\d+$/.test(tgt) ? parseInt(tgt, 10) : null,
    action_label: actionLabel(container, kind, root._cb.choices || {}),
    // An active Spell's strike: which Spell, so the page reopens its builder.
    strike_spell: container.dataset.strikeSpell || null,
    step: step ? stepState(root, step) : null,
    // A no-roll action (a buff Cast such as Standard Spiritual Shield) has no Rolls for the phones.
    rolls: diceUp(root) && !root._cb.noRoll ? rollsState(root) : null,
    ui: uiState(root, container),
  };
}

// --- The DM tablet (docs/project/device_assignment.md → DM devices) -----------
//
// The tablet shows what the builder can do now and presses its buttons: the
// page reports which of Confirm / the Damage Riders' Confirm / Commit is on
// screen, with the damage screen's lines, and presses the one the tablet asks for.

function shown(el) { return !!(el && el.offsetParent && !el.disabled); }
function confirmBtn(root) {
  return Array.from(root.querySelectorAll('.btn-confirm')).find((b) => !b.closest('.ta-rider-stub') && shown(b));
}
function riderConfirmBtn(container) {
  return Array.from(container.querySelectorAll('.ta-rider-confirm')).find(shown);
}
function commitBtn(container) {
  return Array.from(container.querySelectorAll('.ar-commit')).find(shown);
}

function uiState(root, container) {
  const result = Array.from(container.querySelectorAll('.ar-field')).filter((f) => f.offsetParent).map((f) => {
    const label = f.querySelector('label');
    const input = f.querySelector('.ar-input');
    const val = f.querySelector('.ar-value');
    const suffix = f.querySelector('.ar-dim');
    const name = label ? Array.from(label.childNodes).filter((n) => n.nodeType === 3).map((n) => n.textContent).join('').trim() : '';
    const value = (input ? input.value : (val ? val.textContent : '')) + (suffix && suffix.textContent ? ' ' + suffix.textContent.trim() : '');
    return { label: name, value: value.trim(), key: f.dataset.key || null, editable: !!input };
  });
  const commit = !!commitBtn(container);
  const card = commit && kindOf(container) === 'attack' ? TurnAttack._card(container) : null;
  return { confirm: !!confirmBtn(root), rider_confirm: !!riderConfirmBtn(container), commit, result, card };
}

// Run the tablet's command once (a command older than this page is not run).
const pageLoaded = Date.now() / 1000;
function runCommand(root, container, cmd) {
  if (!cmd || cmd.at < pageLoaded) return;
  if (root._lrCmd && root._lrCmd >= cmd.seq) return;
  root._lrCmd = cmd.seq;
  if (cmd.action === 'commit') {
    const btn = commitBtn(container);
    if (btn) btn.click();
    return;
  }
  if (cmd.action !== 'confirm') return;
  pressConfirm(root, container);
}

function pressConfirm(root, container) {
  const rider = riderConfirmBtn(container);
  if (rider) { rider.click(); return; }
  // Rolls nobody is asked for (no owner) are the page's own: Roll All first,
  // then Confirm once their dice are in.
  const unrolled = () => rollGroups(root).filter((g) => inPlay(g) && !g.dataset.lrSig && !g.dataset.rolledDice);
  const all = root.querySelector('.btn-roll-all');
  if (shown(all) && unrolled().length) all.click();
  let tries = 0;
  const press = () => {
    if (unrolled().length && tries++ < 25) { setTimeout(press, 200); return; }
    const btn = confirmBtn(root);
    if (btn) btn.click();
  };
  press();
}

// The DM approved each player's Roll before it was made, so once every
// player Roll in play has dice the builder shares them and moves on by
// itself (troubleshooting_issues.md → 4). Only builders with a player Roll:
// the DM's own Rolls still wait for Confirm.
function autoConfirm(root, container) {
  const rider = riderConfirmBtn(container);
  const groups = (rider ? riderGroups(root) : rollGroups(root)).filter(inPlay);
  if (!rider && !confirmBtn(root)) return;
  const claimed = groups.filter((g) => g.dataset.lrSig);
  if (!claimed.length || claimed.some((g) => g.dataset.lrStatus === 'waiting')) return;
  const sig = (rider ? 'r' : 'c') + claimed.map((g) => g.dataset.lrSig).join('|');
  if (root._autoSig === sig) return;
  root._autoSig = sig;
  pressConfirm(root, container);
}

function post(url, body) {
  return fetch(url, { method: 'POST', headers: { 'Content-Type': 'application/json', Accept: 'application/json' },
                      body: JSON.stringify(body || {}) }).then((r) => r.json()).catch(() => null);
}

// --- Applying the server's answer --------------------------------------------

function applyAnswer(root, answer) {
  if (!answer) return;
  const step = activeStep(root);
  if (!step || step.key !== answer.step) return;
  const sel = '.cb-opt[data-step="' + CSS.escape(answer.step) + '"][data-value="' + CSS.escape(String(answer.value)) + '"]';
  const btn = Array.from(root.querySelectorAll(sel)).find((b) => !b.disabled);
  if (btn) btn.click();
}

function lrRow(g) {
  let row = g.querySelector('tr.lr-row:not(.lr-modrow)');
  if (!row) {
    row = document.createElement('tr');
    row.className = 'lr-row';
    // Exactly the table's own columns: a wider colspan adds phantom columns
    // that (with the table's fixed layout) squeeze the dice column.
    const table = g.closest('table');
    const cols = (table && (table.querySelectorAll('colgroup col').length ||
                  (table.querySelector('thead tr') || { children: [] }).children.length)) || 7;
    row.innerHTML = '<td colspan="' + cols + '" class="lr-cell"></td>';
    g.appendChild(row);
  }
  return row.querySelector('.lr-cell');
}

function fillDice(g, r) {
  const c = cfgOf(g);
  const tn = c.tn;
  const sv = c.starting_value || 0;
  const size = c.die_size || DiceConfig.default().dieSize;
  const initial = g.querySelector('.row-initial .dice-cell');
  const reroll = g.querySelector('.row-reroll .dice-cell');
  const inputs = g.querySelectorAll('.result-input');
  if (r.final) {
    // The dice Luck rerolled are struck out, their new values under them; a
    // Luck reroll that found nothing to reroll says so.
    const pos = c.positive_reroll ? c.positive_reroll.count : 0;
    const cond = c.condition_reroll ? c.condition_reroll.scope : null;
    const neg = cond === 'successes' ? 1 : (c.negative_reroll ? c.negative_reroll.count : 0);
    const crit = cond === 'criticals';
    const any = !!(r.rerolled && r.rerolled.some((x) => x != null));
    if (initial) initial.innerHTML = DiceRenderer.renderDice(r.dice || r.final, tn, size, sv, 'shown', r.rerolled);
    if (reroll) reroll.innerHTML = any || pos || neg || crit
      ? DiceRenderer.renderRerolls(r.rerolled, tn, size, sv, DiceRenderer.rerollWhy(pos, neg, crit)) : '';
    if (inputs[0]) inputs[0].value = r.successes;
    if (inputs[1]) inputs[1].value = r.crits;
    g.dataset.rolledDice = JSON.stringify(r.final);
    g.dataset.lrFilled = '1';
  } else if (g.dataset.lrFilled) {
    if (initial) initial.innerHTML = '';
    if (reroll) reroll.innerHTML = '';
    if (inputs[0]) inputs[0].value = '';
    if (inputs[1]) inputs[1].value = '';
    delete g.dataset.rolledDice;
    delete g.dataset.lrFilled;
  }
}

function modInput(flowId, r) {
  return ' <input type="number" step="1" class="lr-mod" value="' + (r.circumstance || 0) + '" data-flow-id="' + esc(flowId) +
    '" data-task-id="' + esc(r.task_id) + '" title="Circumstance: this roll\'s Bonus (+) or Penalty (−). A new value replaces every Circumstance the roll has.">';
}

// The DM's own Roll: only its Circumstance, on a line of its own.
function modRow(g, flowId, r) {
  let row = g.querySelector('tr.lr-modrow');
  // A Damage Rider's TN is its own builder's: not moved from here.
  const want = r && r.status !== 'approved' && !r.with && !g.dataset.rollId.startsWith('rider-');
  if (!want) { if (row) row.remove(); return; }
  const sig = String(r.circumstance || 0) + '|' + r.task_id;
  if (row && row.dataset.sig === sig) return;
  if (!row) {
    row = document.createElement('tr');
    row.className = 'lr-row lr-modrow';
    const table = g.closest('table');
    const cols = (table && (table.querySelectorAll('colgroup col').length ||
                  (table.querySelector('thead tr') || { children: [] }).children.length)) || 7;
    row.innerHTML = '<td colspan="' + cols + '" class="lr-cell"></td>';
    g.appendChild(row);
  }
  row.dataset.sig = sig;
  row.querySelector('.lr-cell').innerHTML = 'Circumstance' + modInput(flowId, r);
}

function applyRolls(root, flowId, rolls) {
  // The Circumstance the DM set on a Roll (here or on the DM tablet) moves its TN.
  const set = {};
  Object.keys(rolls || {}).forEach((id) => { if (rolls[id].circumstance_set != null) set[id] = rolls[id].circumstance_set; });
  if (JSON.stringify(set) !== JSON.stringify(root._lrCirc || {})) {
    root._lrCirc = set;
    ActionBuilder._previewTns(root);
  }
  allGroups(root).forEach((g) => {
    const r = rolls && rolls[g.dataset.rollId];
    if (!r || !r.claimed) {
      const row = g.querySelector('tr.lr-row:not(.lr-modrow)');
      if (row) row.remove();
      delete g.dataset.lrSig;
      delete g.dataset.lrStatus;
      delete g.dataset.lrOwner;
      modRow(g, flowId, r);
      return;
    }
    modRow(g, flowId, null);
    g.dataset.lrStatus = r.status;
    g.dataset.lrOwner = r.owner;
    const sig = JSON.stringify(r);
    if (g.dataset.lrSig === sig) return;
    g.dataset.lrSig = sig;
    // A player's Roll: Roll All leaves it to them (or to "Roll for …").
    const lock = g.querySelector('.lock-btn');
    if (lock) lock.classList.add('locked');
    fillDice(g, r);
    const who = esc(r.owner);
    let status;
    if (r.status === 'approved') status = 'Shared with the players.';
    else if (r.status === 'submitted' && r.by === 'player') status = who + ' rolled on their phone.';
    else if (r.status === 'submitted') status = 'You rolled for ' + who + '. ' + who + ' may still roll on their phone instead.';
    else if (r.locked) status = who + ' rolls once you approve.';
    else status = 'Waiting for ' + who + ' to roll on their phone.';
    if (r.with && r.status !== 'approved') status += ' Rolled with the attack.';
    // One button per Roll: the DM rolls it (again). Confirm is what shares it.
    // A weapon's extra dice are rolled by the attack's button.
    const buttons = r.status === 'approved' || r.with ? '' :
      '<button type="button" class="af-btn lr-roll" data-flow-id="' + esc(flowId) + '" data-task-id="' + esc(r.task_id) + '">' +
        (r.status === 'submitted' ? 'Roll again' : 'Roll for ' + who) + '</button>';
    // Fudge (DM only, never shown to the players): until the player has rolled.
    const canFudge = r.status === 'waiting' || (r.status === 'submitted' && r.by === 'dm');
    const fudge = canFudge
      ? ' <select class="lr-fudge" data-flow-id="' + esc(flowId) + '" data-task-id="' + esc(r.task_id) + '" title="Fudge the player’s roll (they never see it)">' +
        FUDGES.map(([k, label]) => '<option value="' + k + '"' + (r.fudge === k ? ' selected' : '') + '>' + label + '</option>').join('') +
        '</select>'
      : '';
    const approve = r.locked && r.status === 'waiting'
      ? ' <button type="button" class="af-btn af-primary lr-release" data-flow-id="' + esc(flowId) + '" data-task-id="' + esc(r.task_id) + '">Approve</button>'
      : '';
    const mod = canFudge && !r.with && !g.dataset.rollId.startsWith('rider-') ? modInput(flowId, r) : '';
    lrRow(g).innerHTML = '<span class="lr-phone">📱</span> <span class="lr-status">' + status + '</span> ' + buttons + fudge + mod + approve;
  });
}

function stepNote(root, res) {
  // "Waiting on <player>'s phone" under a step the player may answer.
  root.querySelectorAll('.lr-step-note').forEach((n) => n.remove());
  const step = activeStep(root);
  if (!step || !res.waiting_on) return;
  const body = root.querySelector('.step-body[data-step="' + CSS.escape(step.key) + '"]') ||
               root.querySelector('.step-controls[data-step="' + CSS.escape(step.key) + '"]');
  if (!body) return;
  const p = document.createElement('p');
  p.className = 'lr-step-note';
  p.textContent = '📱 Waiting on ' + res.waiting_on + '’s phone, or choose for them here.';
  body.prepend(p);
}

// --- The loop -------------------------------------------------------------------

function apply(root, container, res) {
  if (!res || res.ok === false) return;
  if (res.cancelled) { clearCancelled(root, container); return; }
  if (res.flow_id) container.dataset.flowId = res.flow_id;
  applyRolls(root, res.flow_id, res.rolls);
  applyReactions(root, res.reactions);
  stepNote(root, res);
  applyAnswer(root, res.answer);
  runCommand(root, container, res.command);
  autoConfirm(root, container);
  applyEdits(container, res.edits);
}

// The action was cancelled: close its pane (the turn panel's Change, which
// restarts every builder) so nothing chosen for it carries into the next one.
function clearCancelled(root, container) {
  delete container.dataset.flowId;
  root._lrFlow = null;
  root._lrSent = null;
  const panel = container.closest('.turn-action');
  const change = panel && panel.querySelector('.ta-change');
  if (change) change.click();
  else ActionBuilder.reset(root);
}

// Numbers the DM changed on the tablet's damage screen: into the same fields here.
function applyEdits(container, edits) {
  const done = container._lrEdits || (container._lrEdits = {});
  (edits || []).forEach((e) => {
    if (e.at < pageLoaded || (done[e.key] || 0) >= e.seq) return;
    const input = Array.from(container.querySelectorAll('.ar-input')).find((i) => i.dataset.key === e.key && i.offsetParent);
    if (!input) return;
    done[e.key] = e.seq;
    input.value = e.value;
    input.dispatchEvent(new Event('input', { bubbles: true }));
    input.dispatchEvent(new Event('change', { bubbles: true }));
  });
}

// Kesser's Gambit from a phone: the player rolls the Channel check; the DM
// rolls the d10 on the table here (the existing Roll Table stub does the
// rolling, Reroll and Confirm) and adjusts the outcome by hand.
function applyReactions(root, list) {
  let box = root.querySelector(':scope > .lr-reactions');
  if (!list || !list.length) { if (box) box.remove(); return; }
  if (!box) {
    box = document.createElement('div');
    box.className = 'lr-reactions';
    root.appendChild(box);
  }
  list.forEach((r) => {
    let stub = box.querySelector('.ta-roll-table[data-combatant-id="' + r.combatant_id + '"]');
    if (!stub) {
      stub = document.createElement('section');
      stub.className = 'ta-roll-table';
      stub.dataset.combatantId = r.combatant_id;
      stub.innerHTML = '<p class="lr-react-line"></p><div class="ta-rt-result" hidden></div>';
      box.appendChild(stub);
      TurnRollTable._wire(stub);
    }
    const sig = JSON.stringify(r);
    if (stub.dataset.sig === sig) return;
    stub.dataset.sig = sig;
    stub._combatantId = r.combatant_id;
    stub._ability = r.ability;
    stub._dice = r.dice;
    stub._successes = r.successes || 0;
    const line = stub.querySelector('.lr-react-line');
    const who = esc(r.owner) + ' uses ' + esc(r.ability) + ' (' + r.dice + ' dice, their reaction): ';
    line.innerHTML = '<span class="lr-phone">📱</span> ' + who + (r.rolled
      ? 'Channel check ' + DiceRenderer.renderDice(r.final, r.tn, r.die_size || DiceConfig.default().dieSize, r.starting_value || 0) + ' → ' + r.successes + ' successes. ' +
        '<button type="button" class="af-btn af-primary lr-react-roll">Roll the table</button>'
      : 'waiting for their Channel check.');
  });
}
document.addEventListener('click', (e) => {
  const b = e.target.closest && e.target.closest('.lr-react-roll');
  if (!b) return;
  e.preventDefault();
  const stub = b.closest('.ta-roll-table');
  b.remove();
  TurnRollTable._fire(stub, { commit: false });
});

// Send the builder's state if it changed since it was last sent (or +force+).
function syncOne(root, force) {
  const container = containerOf(root);
  if (!container || root._lrBusy) return;
  const shown = visible(root);
  if (!shown) {
    // Hidden: tell the server once, so its prompts leave the phones.
    if (container.dataset.flowId && !root._lrIdle) {
      root._lrIdle = true;
      root._lrSent = null;
      post('/encounter/live/sync', { flow_id: container.dataset.flowId, idle: true }).then((res) => {
        if (res && res.status && res.status !== 'active') delete container.dataset.flowId;
      });
    }
    return;
  }
  root._lrIdle = false;
  // The builder was reused for another action: the old one is not on screen.
  if (root._lrFlow && root._lrFlow !== container.dataset.flowId) post('/encounter/live/left', { flow_ids: [root._lrFlow] });
  root._lrFlow = container.dataset.flowId;
  const s = state(root, container);
  const sig = JSON.stringify(s);
  if (!force && sig === root._lrSent) return;
  root._lrBusy = true;
  post('/encounter/live/sync', s).then((res) => {
    root._lrBusy = false;
    if (res && res.ok !== false) root._lrSent = JSON.stringify(Object.assign({}, s, { flow_id: res.flow_id || s.flow_id }));
    if (res && res.flow_id) root._lrFlow = res.flow_id;
    apply(root, container, res);
  });
}

// Something changed on the server (a phone answered or rolled): fetch each
// open builder's answers and Rolls.
function fetchOne(root) {
  const container = containerOf(root);
  if (!container || !container.dataset.flowId || !visible(root) || root._lrBusy) return;
  fetch('/encounter/live/' + encodeURIComponent(container.dataset.flowId), { headers: { Accept: 'application/json' } })
    .then((r) => r.json()).catch(() => null)
    .then((res) => apply(root, container, res));
}

function builders() { return document.querySelectorAll('.turn-action .action-builder'); }
function tick() { builders().forEach((r) => syncOne(r, false)); }
function refreshAll() { builders().forEach(fetchOne); }

document.addEventListener('click', (e) => {
  const b = e.target.closest && e.target.closest('.lr-roll');
  if (!b) return;
  e.preventDefault();
  b.disabled = true;
  post('/encounter/live/' + encodeURIComponent(b.dataset.flowId) + '/rolls/' + encodeURIComponent(b.dataset.taskId) + '/roll')
    .then((res) => {
      const root = b.closest('.action-builder');
      if (res && res.ok !== false && root) applyRolls(root, res.flow_id, res.rolls);
      else b.disabled = false;
    });
});

// Approve a player's Roll with the fudge chosen beside it: their phone may roll.
document.addEventListener('click', (e) => {
  const b = e.target.closest && e.target.closest('.lr-release');
  if (!b) return;
  e.preventDefault();
  b.disabled = true;
  const s = b.parentNode.querySelector('.lr-fudge');
  post('/encounter/live/' + encodeURIComponent(b.dataset.flowId) + '/rolls/' + encodeURIComponent(b.dataset.taskId) + '/release',
       { fudge: s ? s.value : 'none' })
    .then((res) => {
      const root = b.closest('.action-builder');
      if (res && res.ok !== false && root) applyRolls(root, res.flow_id, res.rolls);
      else b.disabled = false;
    });
});

document.addEventListener('change', (e) => {
  const m = e.target.closest && e.target.closest('.lr-mod');
  if (!m) return;
  post('/encounter/live/' + encodeURIComponent(m.dataset.flowId) + '/rolls/' + encodeURIComponent(m.dataset.taskId) + '/circumstance',
       { circumstance: m.value })
    .then((res) => {
      const root = m.closest('.action-builder');
      if (res && res.ok !== false && root) applyRolls(root, res.flow_id, res.rolls);
    });
});

document.addEventListener('change', (e) => {
  const s = e.target.closest && e.target.closest('.lr-fudge');
  if (!s) return;
  post('/encounter/live/' + encodeURIComponent(s.dataset.flowId) + '/rolls/' + encodeURIComponent(s.dataset.taskId) + '/fudge',
       { fudge: s.value })
    .then((res) => {
      const root = s.closest('.action-builder');
      if (res && res.ok !== false && root) applyRolls(root, res.flow_id, res.rolls);
    });
});

// Confirm (and the Damage Riders' Confirm) waits until every phone Roll in
// play has dice: rolled on the phone, or by "Roll for …". Registered before
// the share listener below so a blocked Confirm shares nothing.
function unrolled(groups) {
  return groups.filter((g) => inPlay(g) && g.dataset.lrStatus === 'waiting');
}
function blockConfirm(e, groups) {
  const waiting = unrolled(groups);
  if (!waiting.length) return false;
  e.preventDefault();
  e.stopImmediatePropagation();
  const names = Array.from(new Set(waiting.map((g) => g.dataset.lrOwner || 'a player')));
  waiting.forEach((g) => {
    const row = g.querySelector('tr.lr-row:not(.lr-modrow)');
    if (!row) return;
    row.classList.remove('lr-flash');
    void row.offsetWidth;
    row.classList.add('lr-flash');
  });
  const box = waiting[0].closest('.action-builder') || document.body;
  let note = box.querySelector('.lr-wait-note');
  if (!note) {
    note = document.createElement('p');
    note.className = 'lr-wait-note';
    const btn = e.target.closest('.btn-confirm, .ta-rider-confirm');
    (btn && btn.parentNode ? btn.parentNode : box).insertBefore(note, btn ? btn.nextSibling : null);
  }
  note.textContent = 'Waiting for ' + names.join(', ') + ' to roll. Use "Roll for" to roll it yourself.';
  clearTimeout(note._t);
  note._t = setTimeout(() => note.remove(), 5000);
  return true;
}
document.addEventListener('click', (e) => {
  const rider = e.target.closest && e.target.closest('.ta-rider-confirm');
  if (rider) {
    const ta = rider.closest('.turn-action');
    const root = ta && ta.querySelector('.ta-attack .action-builder');
    if (root) blockConfirm(e, riderGroups(root));
    return;
  }
  const conf = e.target.closest && e.target.closest('.btn-confirm');
  if (!conf || conf.closest('.ta-rider-stub')) return;
  const root = conf.closest('.action-builder');
  if (root) blockConfirm(e, rollGroups(root));
}, true);

// Confirm shares every Roll with the players: the claimed ones that have
// dice, and those Roll All rolled here. The Damage Riders' own Confirm does
// the same for the rider dice.
function share(root) {
  const container = root && containerOf(root);
  if (!container || !container.dataset.flowId) return;
  const rolls = {};
  allGroups(root).filter(inPlay).forEach((g) => {
    if (g.dataset.lrSig || !g.dataset.rolledDice) return; // claimed: the server has its dice
    let fin; try { fin = JSON.parse(g.dataset.rolledDice); } catch (err) { return; }
    let initial = fin; let rerolled = null;
    try { if (g.dataset.rolledInitial) initial = JSON.parse(g.dataset.rolledInitial); } catch (err) { /* keep */ }
    try { if (g.dataset.rolledRerolled) rerolled = JSON.parse(g.dataset.rolledRerolled); } catch (err) { /* keep */ }
    rolls[g.dataset.rollId] = { dice: initial, rerolled, final: fin };
  });
  post('/encounter/live/' + encodeURIComponent(container.dataset.flowId) + '/share', { rolls })
    .then((res) => { if (res && res.ok !== false) applyRolls(root, res.flow_id, res.rolls); });
}

document.addEventListener('action:confirmed', (e) => {
  if (e.detail && e.detail.auto) return;
  share(e.target.closest && e.target.closest('.action-builder'));
});
// Capture: before turnAttack.js collapses the rider rows.
document.addEventListener('click', (e) => {
  const b = e.target.closest && e.target.closest('.ta-rider-confirm');
  if (b) share(b.closest('.turn-action') && b.closest('.turn-action').querySelector('.ta-attack .action-builder'));
}, true);

// A fresh page: reopen the actions that were in progress in a builder
// (docs/project/action_flow.md → leaving the Encounter page), each where it
// was, then start sending changes. Their phone prompts stayed up meanwhile.
async function resume() {
  const res = await fetch('/encounter/live/open', { headers: { Accept: 'application/json' } }).then((r) => r.json()).catch(() => null);
  for (const f of (res && res.flows) || []) {
    if (!window.openFlowBuilder) break;
    // Not this turn — unless it is a Reaction to it.
    if (!document.querySelector('.turn-action[data-combatant-id="' + f.actor_id + '"], .turn-action .ta-react[data-caster-id="' + f.actor_id + '"]')) continue;
    try { await window.openFlowBuilder(f.flow_id, true); } catch (e) { /* leave it in the panel */ }
  }
}

function startSync() {
  resume().finally(() => {
    setInterval(tick, CHECK_MS);
    setInterval(refreshAll, FALLBACK_MS);
    tick();
    listen();
  });
}
// Leaving the page closes its builders; their actions carry on and reopen
// here when the DM comes back.
window.addEventListener('pagehide', () => {
  if (navigator.sendBeacon) navigator.sendBeacon('/encounter/live/left', new Blob(['{}'], { type: 'application/json' }));
});

// A player ended their own turn from the phone (no approval,
// docs/project/action_flow.md): this page still shows the turn it was drawn
// for, so it loads again — by itself, unless the DM is typing somewhere, when
// a bar offers it instead.
let turnChecking = false;
// A click that is loading the page again already (Set, Start Turn, End Turn)
// brings the new turn with it: a second load here would throw that one away
// and start over (troubleshooting_issues.md → 3).
const LEAVING_MS = 5000;
let leavingAt = 0;
window.addEventListener('beforeunload', () => { leavingAt = Date.now(); });
function typing() {
  const a = document.activeElement;
  return !!a && (a.isContentEditable || /^(INPUT|TEXTAREA|SELECT)$/.test(a.tagName)) && !a.closest('.action-builder');
}
function turnBar(name) {
  let bar = document.querySelector('.lr-turn-bar');
  if (!bar) {
    bar = document.createElement('div');
    bar.className = 'lr-turn-bar';
    document.body.appendChild(bar);
  }
  bar.innerHTML = '<span>The turn moved on' + (name ? ' to <strong>' + esc(name) + '</strong>' : '') +
    '.</span> <button type="button" class="af-btn af-primary">Show it</button>';
  bar.querySelector('button').addEventListener('click', () => window.location.reload());
}
function checkTurn() {
  const stamp = document.getElementById('encounter-turn');
  if (!stamp || turnChecking) return;
  if (Date.now() - leavingAt < LEAVING_MS) { setTimeout(checkTurn, LEAVING_MS); return; }
  turnChecking = true;
  fetch('/encounter/live/turn', { headers: { Accept: 'application/json' } })
    .then((r) => r.json()).catch(() => null)
    .then((res) => {
      turnChecking = false;
      if (!res || res.ok === false || res.turn === stamp.dataset.turn) return;
      if (res.dm_tablet || !typing()) { window.location.reload(); return; }
      turnBar(res.acting_name);
      document.addEventListener('focusout', () => setTimeout(() => { if (!typing()) window.location.reload(); }, 0), { once: true });
    });
}
document.addEventListener('live:changed', checkTurn);

// After the page's own scripts (app.js) have bound the turn panel's buttons.
if (document.readyState === 'complete') setTimeout(startSync, 250);
else window.addEventListener('load', () => setTimeout(startSync, 250));

// The page's live-updates connection lives in dmNotices.js (the notice in the
// top bar of every DM page); it fires `live:changed` on every change.
function listen() {
  document.addEventListener('live:changed', refreshAll);
}

// Back from a background tab (where timers run slowly): catch up at once.
document.addEventListener('visibilitychange', () => { if (!document.hidden) { tick(); refreshAll(); } });
