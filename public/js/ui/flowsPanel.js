// Player actions panel (views/_action_flows.erb, docs/project/action_flow.md).
//
//  - Refreshes itself when the server says something changed, so players'
//    requests appear without a page reload (skipped while the DM is using one of its menus).
//  - When the DM approves a player's request (data-open-now), or presses
//    "Open in … builder": opens the acting Combatant's Attack / Cast / Item
//    pane (or presses the Ability's button) exactly as if the DM had pressed
//    it, and replays the player's choices (the same buttons the DM would
//    press). From there the builder runs as usual, with the other players'
//    choices and dice coming from their phones (liveSync.js). The builder's
//    payload carries the flow id so the commit closes the flow.
import { ActionBuilder } from './actionBuilder.js';

const PANEL = '#action-flows';
const REFRESH_MS = 30000;

function refresh() {
  const panel = document.querySelector(PANEL);
  if (!panel) return;
  if (panel.contains(document.activeElement) && document.activeElement !== document.body) return;
  // The DM page out of combat opens anyone's builder (T-08).
  const url = '/encounter/flows_panel' + (document.getElementById('dm-actor-panel') ? '?anyone=1' : '');
  fetch(url, { headers: { Accept: 'text/html' } })
    .then((r) => (r.ok ? r.text() : null))
    .then((html) => {
      if (html == null) return;
      const cur = document.querySelector(PANEL);
      if (!cur || cur.contains(document.activeElement) && document.activeElement !== document.body) return;
      const tmp = document.createElement('div');
      tmp.innerHTML = html;
      const next = tmp.querySelector(PANEL);
      if (next && next.innerHTML !== cur.innerHTML) cur.innerHTML = next.innerHTML;
      openApproved();
    })
    .catch(() => { /* try again next tick */ });
}

// A request the DM just approved opens in the builder by itself, once.
const opened = new Set();
function openApproved() {
  document.querySelectorAll(PANEL + ' [data-open-now]').forEach((el) => {
    const id = el.dataset.flowId;
    // Opened again when the DM tablet asks (data-open-now counts the asks).
    const key = id + ':' + el.dataset.openNow;
    if (!id || opened.has(key)) return;
    opened.add(key);
    lastFail = null;
    openBuilder(id)
      .then((ok) => { if (ok === false) reportFail(id, lastFail || 'no reason given'); })
      .catch((e) => reportFail(id, 'error: ' + (e && e.stack || e)));
  });
}

// Why the last openBuilder gave up, for the server's console: an approved
// request whose builder never opens leaves the player waiting.
let lastFail = null;
function fail(msg, quiet) {
  lastFail = msg;
  if (!quiet) alert(msg);
  return false;
}
function reportFail(flowId, why) {
  console.warn('Builder did not open for', flowId, why);
  fetch('/encounter/flows/' + encodeURIComponent(flowId) + '/open_failed', {
    method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ why: String(why).slice(0, 2000) }),
  }).catch(() => {});
}

// +failed+: stop waiting as soon as it says so (a pane whose load failed).
function waitFor(fn, timeoutMs = 15000, failed = null) {
  return new Promise((resolve, reject) => {
    const started = Date.now();
    const tick = () => {
      const v = fn();
      if (v) return resolve(v);
      if (failed && failed()) return reject(new Error('failed'));
      if (Date.now() - started > timeoutMs) return reject(new Error('timed out'));
      setTimeout(tick, 100);
    };
    tick();
  });
}

function note(container, text, warn) {
  let el = container.querySelector('.af-prefill-note');
  if (!el) {
    el = document.createElement('p');
    el.className = 'af-prefill-note';
    container.prepend(el);
  }
  el.textContent = text;
  el.classList.toggle('af-prefill-warn', !!warn);
}

// Where each kind of action lives on the turn panel.
const PANES = {
  attack: { action: 'attack', container: '.ta-pane[data-ta-pane="attack"] .ta-attack' },
  cast:   { action: 'cast',   container: '.ta-pane[data-ta-pane="cast"] .ta-cast' },
  item:   { action: 'item',   container: '.ta-item' },
  special: { container: '.ta-special' },
  break_free: { action: 'break_free', container: '.ta-break-free' },
};

// The DM page out of combat (T-08): load the actor's panel into its slot by
// pressing its picker button, then wait for the panel to appear.
async function mountActor(actorId) {
  const btn = document.querySelector('.dm-actor-btn[data-actor-id="' + actorId + '"]');
  if (!btn || !document.getElementById('dm-actor-panel')) return null;
  btn.click();
  for (let i = 0; i < 50; i++) {
    await new Promise((r) => setTimeout(r, 100));
    const panel = document.querySelector('#dm-actor-panel .turn-action[data-combatant-id="' + actorId + '"]');
    if (panel) return panel;
  }
  return null;
}

// +quiet+: reopening on page load — no alerts when it cannot be done here.
async function openBuilder(flowId, quiet) {
  const res = await fetch('/encounter/flows/' + encodeURIComponent(flowId) + '/prefill').then((r) => r.json()).catch(() => null);
  if (!res || res.ok === false) return fail('This action is no longer available.', quiet);
  const kind = res.kind || 'attack';
  const pane = PANES[kind] || PANES.attack;
  const own = document.querySelector('.turn-action[data-combatant-id="' + res.actor_id + '"]') ||
    await mountActor(res.actor_id);
  // A Reaction to another's turn runs on that turn's panel, in its caster's own pane.
  const react = !own && res.reaction
    ? document.querySelector('.turn-action .ta-react[data-caster-id="' + res.actor_id + '"]') : null;
  const panel = own || (react && react.closest('.turn-action'));
  if (!panel) return fail(res.reaction ? 'They cannot react right now.' : 'Open the acting Combatant’s turn first.', quiet);
  // An active Spell's strike (Spiritual Weapon) runs in that Spell's own
  // builder, on its Active Spells pane.
  const strike = kind === 'attack' && res.strike_spell
    ? Array.from(panel.querySelectorAll('.ta-active-spells')).find((c) => c.dataset.strikeSpell === res.strike_spell)
    : null;
  if (kind === 'attack' && res.strike_spell && !strike) {
    return fail(res.strike_spell + ' is not active any more.', quiet);
  }
  const container = react || strike || panel.querySelector(pane.container);
  if (!container) return fail('That action is not available on this turn panel.', quiet);
  const prevFlow = container.dataset.flowId;
  container.dataset.flowId = flowId;

  if (kind === 'special') {
    // An Ability is a button in the action menu: press it. A channeled one
    // (Bardic Performance) then loads its builder; any other shows its summary
    // and Confirm.
    const opt = Array.from(panel.querySelectorAll('.ta-special-opt')).find((b) => b.dataset.ability === res.ability);
    if (!opt || opt.disabled) return fail(res.ability + ' is not available right now.', quiet);
    opt.click();
    container.scrollIntoView({ behavior: 'smooth', block: 'start' });
    if (!res.choices.length) { note(container, res.actor_name ? 'Requested by ' + res.actor_name + '. Check it, then press Confirm.' : 'Check it, then press Confirm.', false); return; }
  } else {
    // A strike: its Spell's menu button, then that pane's Attack.
    const action = react || strike ? (react || strike).closest('.ta-pane').dataset.taPane : pane.action;
    const btn = panel.querySelector('.ta-menu-btn[data-ta-action="' + CSS.escape(action) + '"]');
    const attack = strike && strike.closest('.ta-conc').querySelector('.ta-conc-attack');
    if (!btn || (strike && !attack)) return fail('That action is not available on this turn panel.', quiet);
    const held = [btn, attack].find((b) => b && b.disabled);
    if (held) return fail(held.title || 'That action is not available right now.', quiet);
    btn.click();
    if (attack) attack.click();
  }

  const ready = () => {
    const b = container.querySelector('.action-builder');
    return b && b._cb && b._cb.steps && b._cb.steps.length ? b : null;
  };
  // builderLoad.js marks a pane whose load failed and gives it a Try again button.
  const failed = () => !!container._loadFailed;
  let root;
  try { root = await waitFor(ready, 15000, failed); } catch (e) {
    // Once more by itself: a failed load is fetched again, a slow one gets more time.
    const retry = container.querySelector('.ta-retry');
    if (retry) retry.click();
    try { root = await waitFor(ready, 15000, failed); } catch (e2) {
      return fail('The builder did not load. Press “Try again” where the action is shown; nothing was lost.', quiet);
    }
  }
  container.scrollIntoView({ behavior: 'smooth', block: 'start' });
  // A builder left open from another action starts over, so none of its
  // answers (a target's Dodge) carry into this one.
  if (prevFlow !== flowId && root._cb.choices && Object.keys(root._cb.choices).length) {
    ActionBuilder.reset(root);
  }

  // Replay the choices in builder order. Each press activates the next step,
  // so the following step's buttons exist by the time it is pressed. A step
  // the builder applied by itself (a Saving Throw, a self-target) is skipped.
  const missed = [];
  for (const [step, value] of res.choices) {
    const done = root._cb.choices && root._cb.choices[step];
    if (done && String(done.value) === String(value)) continue;
    // Any number of options (a burst's neighbours): press each, then Done.
    if ((root._cb.steps.find((s) => s.key === step) || {}).pick_many) {
      const end = root.querySelector('.cb-multi-done[data-step="' + CSS.escape(step) + '"]');
      // Not asked this time (the target has a Token now).
      if (!end) continue;
      String(value).split(',').forEach((v) => {
        const t = root.querySelector('.cb-opt[data-step="' + CSS.escape(step) + '"][data-value="' + CSS.escape(v) + '"]');
        if (t && !t.disabled) t.click();
      });
      end.click();
      continue;
    }
    const sel = '.cb-opt[data-step="' + CSS.escape(step) + '"][data-value="' + CSS.escape(String(value)) + '"]';
    const b = Array.from(root.querySelectorAll(sel)).find((x) => !x.disabled);
    if (!b) { missed.push(step); continue; }
    b.click();
    // A multi-target Spell toggles targets; finish the (single) selection.
    const multiDone = root.querySelector('.cb-multi-done[data-step="' + CSS.escape(step) + '"]');
    if (multiDone) multiDone.click();
  }

  if (missed.length) {
    note(container, 'Filled in, except: ' + missed.join(', ') +
      ' (an option changed since — choose it by hand).', true);
  } else if (res.resumed) {
    note(container, 'Picked up where you left off. The players’ answers and dice are kept; roll any of your own dice again.', false);
  } else {
    note(container, 'Requested from the player’s phone. Continue as usual: the other players answer on their phones.', false);
  }
  return true;
}

// liveSync.js reopens the actions in progress when the page loads.
window.openFlowBuilder = openBuilder;

document.addEventListener('click', (e) => {
  const b = e.target.closest && e.target.closest('.af-open-builder');
  if (!b) return;
  e.preventDefault();
  openBuilder(b.dataset.flowId);
});

if (document.querySelector(PANEL)) {
  // Refreshed when the server says something changed (liveSync.js's
  // live-updates connection), with a slow fallback.
  document.addEventListener('live:changed', refresh);
  setInterval(refresh, REFRESH_MS);
  // After the page's own scripts (app.js) have bound the turn panel's buttons.
  if (document.readyState === 'complete') setTimeout(openApproved, 200);
  else window.addEventListener('load', () => setTimeout(openApproved, 200));
}
