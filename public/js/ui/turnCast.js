import { ActionBuilder } from './actionBuilder.js';
import { ActionResult } from './actionResult.js';
import { placeCommitProxy, mountActionRow } from './turnCommit.js';
import { loadFragment, loadFailed } from './builderLoad.js';

// Turn Action panel — Cast (turn_action_stub.md → Cast).
//
// Thin host for the shared Action Builder, exactly like the Attack
// pane (turnAttack.js). The server precomputes the builder blob
// (GET /encounter/cast_builder) with Target / Spell+dice / Defense steps; this
// host mounts the builder and, on `action:confirmed`, POSTs the choices +
// rolled Successes to /encounter/resolve_cast. Confirm is two-stage:
//   1st Confirm -> non-mutating PREVIEW (commit:false); the outcome renders
//       beneath the still-present builder with a Commit button.
//   2nd Confirm -> "Commit cast" applies it for real (Combat Pool, Mana,
//       Magic Toxicity, Effects, sustain), then reloads.
export class TurnCast {
  static ensureLoaded(container) {
    if (!container) return;
    // Set up already: only a load that failed is fetched again (builderLoad.js).
    if (container.dataset.tcLoaded) {
      if (container._loadFailed) TurnCast._load(container); else TurnCast._pickSpell(container);
      return;
    }
    container.dataset.tcLoaded = '1';
    container._casterId = parseInt(container.getAttribute('data-caster-id'), 10);

    container.addEventListener('action:confirmed', (e) => TurnCast._preview(container, e.detail));
    container.addEventListener('click', (e) => {
      if (e.target.closest && e.target.closest('.ta-retry')) { TurnCast._load(container); return; }
      if (e.target.closest && e.target.closest('.ar-commit')) { e.preventDefault(); TurnCast._commit(container); }
    });
    // Capture an area placement (re-placement re-fires via the Target step's
    // own Change button, which re-arms the "Place on the map" option).
    document.addEventListener('cast:area-placed', (e) => { if (TurnCast.open(container)) TurnCast._areaPlaced(container, e.detail || {}); });
    document.addEventListener('cast:targets-selected', (e) => { if (TurnCast.open(container)) TurnCast._targetsSelected(container, e.detail || {}); });
    TurnCast.bindBurst(container);

    TurnCast._load(container);
  }

  // Several builders share a turn panel (Cast, Item, each reactor's): what is
  // placed or picked on the map belongs to the one whose pane is open.
  static open(container) {
    const pane = container.closest('.ta-pane');
    return !pane || pane.classList.contains('ta-pane-active');
  }

  static _load(container) {
    container.innerHTML = '<p class="ta-attack-loading">Loading spells…</p>';
    // A reactor's pane lists the Spells it casts as a Reaction (turn_action_stub.md → Reaction).
    loadFragment(container, '/encounter/cast_builder?caster_id=' + encodeURIComponent(container._casterId) +
                            (container.dataset.reaction ? '&reaction=1' : ''))
      .then((html) => {
        container.innerHTML = html + '<div class="ta-result tc-result" hidden></div>';
        const builder = container.querySelector('.action-builder');
        if (builder) {
          ActionBuilder.ensureLoaded(builder);
          container._builder = builder;
          const panel = container.closest && container.closest('.turn-action');
          mountActionRow(builder, (panel && panel.dataset.actionLabel) || 'Cast');
          TurnCast._pickSpell(container);
        } else { container.innerHTML = '<p class="ta-warn">This Combatant knows no castable spells.</p>'; }
      })
      .catch((err) => loadFailed(container, container, 'the cast', err));
  }

  // Opened on one Spell (Aim, from its Active Spells pane): pick it.
  static _pickSpell(container) {
    const want = container.dataset.pickSpell;
    if (!want || !container._builder) return;
    delete container.dataset.pickSpell;
    const opt = Array.from(container._builder.querySelectorAll('.cb-opt[data-step="spell"]'))
      .find((b) => b.dataset.value === want && !b.disabled);
    if (opt) opt.click();
  }

  // A burst's target (the builder asks for the Save Rolls of the creatures
  // around it), and a Target step re-opened (the placement is let go). Shared
  // with the Item pane.
  static bindBurst(container) {
    container.addEventListener('cast:burst-target', (e) => {
      container._placement = null;
      if (container._builder) ActionBuilder.burstTargeted(container._builder, container._casterId, e.detail.target);
    });
    container.addEventListener('cast:burst-near', (e) => {
      if (container._builder && e.detail.target != null) {
        ActionBuilder.burstTargeted(container._builder, container._casterId, e.detail.target, e.detail.near);
      }
    });
    container.addEventListener('cast:targets-cleared', () => { container._placement = null; });
  }

  // The resolve_cast targets of a confirmed builder. An area or a multi-target
  // selection sends each caught creature's Save; a single target sends its
  // Save or its Defensive Action — and, for a burst, the Saves of the
  // creatures around it after it.
  static targetsFor(container, choices, rolls) {
    const saves = rolls
      .filter((r) => String(r.id).indexOf('save-') === 0)
      .map((r) => ({ id: parseInt(String(r.id).replace('save-', ''), 10), save: { successes: r.successes, aces: r.crits || 0 } }))
      .concat(((container._builder && container._builder._cb.caught) || []).map((id) => ({ id: parseInt(id, 10) })));
    const picked = choices.target == null ? '' : String(choices.target);
    if (container._placement || picked === 'multi' || picked === 'place' || picked === 'around') return saves;
    // No target picked, or a Spell that has none (Hearsay).
    if (picked === '' || picked === 'none') return saves;

    const tgtRoll = rolls.find((r) => r.id === 'target');
    const defType = String(choices.defense == null ? '' : choices.defense).split('|')[0];
    const target = { id: choices.target };
    if (defType.indexOf('save') === 0) {
      // Save Spell: the target's Saving Throw nets against the casting check.
      target.save = { successes: tgtRoll ? tgtRoll.successes : 0, aces: tgtRoll ? (tgtRoll.crits || 0) : 0 };
    } else if (defType === 'dodge' || defType === 'block') {
      // Attack-roll Spell with a declared Defensive Action.
      target.defense = { choice: defType, successes: tgtRoll ? tgtRoll.successes : 0,
                         aces: tgtRoll ? (tgtRoll.crits || 0) : 0, dice: tgtRoll ? tgtRoll.dice_count : 0, speed: tgtRoll ? (tgtRoll.speed || 0) : 0 };
    } else if (defType === 'none') {
      // Attack-roll Spell, no defense declared (net vs zero).
      target.defense = { choice: 'none' };
    }
    return [target].concat(saves);
  }

  // Record an area placement: stash it for the payload and hand it to the
  // builder, which lists the affected creatures as the Target and gives each a
  // Save (Opposed) Roll. No separate "placed" box.
  // A multi-target selection (toggled creatures, no footprint) reuses the area
  // machinery: list the chosen creatures as targets, each with a Save Roll, and
  // skip the single-target Defense step. No placement point.
  static _targetsSelected(container, detail) {
    container._placement = null;
    container._spread = true;
    if (container._builder) ActionBuilder.areaPlaced(container._builder, container._casterId, detail);
  }

  static _areaPlaced(container, detail) {
    container._placement = detail;
    container._spread = false;
    if (container._builder) ActionBuilder.areaPlaced(container._builder, container._casterId, detail);
  }

  // Translate the builder's confirmed choices + rolls into a resolve_cast payload.
  static _payload(container, detail, commit) {
    const choices = detail.choices || {};
    const rolls = detail.rolls || [];
    const spellName = choices.spell;
    const caster = rolls.find((r) => r.id === 'caster') || {};
    // The Skill picked rides the Dice option's value ("<spell>|<skill>|<n>"):
    // a Bard's own Perform Skill. The server keeps it only where the caster
    // has a choice.
    const dice = String(choices.dice || '').split('|');
    const skill = dice.length >= 3 ? dice[dice.length - 2] : null;

    const out = {
      commit: commit,
      spell_name: spellName,
      spell: { name: spellName, cast_skill: skill },
      // Luck spent on this cast (one entry per source; source_id null = DM).
      luck: ActionBuilder.luckSpends(choices),
      caster: { id: container._casterId, dice: caster.dice_count, speed: caster.speed || 0, successes: caster.successes, aces: caster.crits || 0 },
      targets: TurnCast.targetsFor(container, choices, rolls)
    };
    // An area Spell's placement point (where its Zone goes).
    if (container._placement) out.placement = { x: container._placement.x, y: container._placement.y };
    return out;
  }

  static _preview(container, detail) {
    container._lastDetail = detail;
    // A no-roll cast surfaces its details automatically (detail.auto); the blue
    // title "Confirm" then commits (a non-auto confirm). A rolled cast previews
    // on the DM's Confirm, then commits from the result's own button.
    if (detail.noRoll && !detail.auto) { TurnCast._commit(container); return; }
    TurnCast._post(container, TurnCast._payload(container, detail, false), (res) => TurnCast._renderResult(container, res, detail));
  }

  static _commit(container) {
    if (!container._lastDetail) return;
    const payload = TurnCast._payload(container, container._lastDetail, true);
    payload.override = TurnCast._gatherOverride(container);
    TurnCast._post(container, payload, () => window.location.reload());
  }

  // Read the editable result fields (Mana, per-participant Combat Pool) into an
  // override the cast resolver applies on commit.
  static _gatherOverride(container) {
    const f = ActionResult.fields(container.querySelector('.tc-result'));
    const o = {};
    if ('mana' in f) o.mana = f.mana;
    const pools = Object.keys(f).filter((k) => k.indexOf('pool:') === 0)
      .map((k) => ({ id: num(k.slice(5)), amount: f[k] }));
    if (pools.length) o.pool_spends = pools;
    // Edited heal Severities: "heal:<targetId>:<severity>" → one override per
    // target with its Severity map.
    const heals = {};
    Object.keys(f).filter((k) => k.indexOf('heal:') === 0).forEach((k) => {
      const parts = k.split(':');
      (heals[parts[1]] = heals[parts[1]] || {})[parts[2]] = f[k];
    });
    const healList = Object.keys(heals).map((id) => ({ target_id: num(id), severity_map: heals[id] }));
    if (healList.length) o.heals = healList;
    // Edited damage amounts: "damage:<targetId>" → one override per target.
    const damages = Object.keys(f).filter((k) => k.indexOf('damage:') === 0)
      .map((k) => ({ target_id: num(k.slice(7)), amount: f[k] }));
    if (damages.length) o.damages = damages;
    return o;
  }

  static _post(container, payload, onOk) {
    if (!payload.spell_name) { TurnCast._warn(container, 'Pick a spell first.'); return; }
    // A player-driven cast pre-filled from the Player actions panel
    // (flowsPanel.js): the commit closes that flow.
    if (container.dataset.flowId) payload.flow_id = container.dataset.flowId;
    fetch('/encounter/resolve_cast', {
      method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify(payload)
    })
      .then((r) => r.json().catch(() => null))
      .then((res) => {
        if (!res || res.ok === false) { TurnCast._warn(container, (res && res.error) || 'Could not resolve the cast.'); return; }
        onOk(res);
      })
      .catch(() => TurnCast._warn(container, 'Could not resolve the cast.'));
  }

  // Render the cast outcome through the shared Action Result renderer — the same
  // markup the Attack result uses. Mana and per-participant Combat Pool are the
  // editable fields; the spell line, per-target outcomes, and sustain are
  // read-only notes.
  static _renderResult(container, res, detail) {
    const slot = container.querySelector('.tc-result');
    if (!slot) return;
    // A no-roll cast commits from the blue title "Confirm" — so the result block
    // shows only the details (no separate Commit button / proxy). A rolled cast
    // keeps its own Commit button.
    const noRoll = !!(detail && detail.noRoll);
    const tox = res.toxicity || {};
    const nameOf = TurnCast._namer(container);
    // A consumable Item cast (Potion / Scroll) costs no Mana — the Item supplies
    // the spell — so it shows no Mana row on the confirm page.
    const fields = res.consumable ? [] : [{ key: 'mana', label: 'Mana', value: num(res.mana_spent), editable: true }];
    (res.pool_spends || []).filter((s) => s.amount > 0).forEach((s) => {
      fields.push({ key: `pool:${s.id}`, label: `Combat Pool — ${nameOf(s.id)}`, value: num(s.amount), editable: true });
    });
    // A heal Effect cures Minor / Moderate / (sometimes) Major damage — surface
    // one editable box per Severity so the DM sets exactly how much it restores.
    // The boxes replace the read-only heal note for that target.
    const healTargets = (res.targets || []).filter((t) => (t.applied || []).some((a) => a.kind === 'heal'));
    healTargets.forEach((t) => {
      (t.applied || []).filter((a) => a.kind === 'heal').forEach((a) => {
        const sev = a.severity_map || a.healed || {};
        ['minor', 'moderate', 'major'].forEach((k) => {
          if (num(sev[k]) <= 0) return;
          const who = healTargets.length > 1 ? `${nameOf(t.id)} — ` : '';
          fields.push({ key: `heal:${t.id}:${k}`, label: `Heal ${who}${k}`, value: num(sev[k]), editable: true });
        });
      });
    });
    // A damage Effect surfaces one editable box per damaged target so the DM can
    // adjust the amount before commit (the Severity split is recomputed on the
    // server from what is entered). The box replaces the read-only damage note.
    const dmgTargets = (res.targets || []).filter((t) => (t.applied || []).some((a) => a.kind === 'damage'));
    dmgTargets.forEach((t) => {
      const a = (t.applied || []).find((x) => x.kind === 'damage');
      const who = dmgTargets.length > 1 ? `${nameOf(t.id)} — ` : '';
      fields.push({ key: `damage:${t.id}`, label: `Damage ${who}`.trim(), value: num(a.amount),
                    editable: true, suffix: `${a.damage_type || ''} (${splitText(a.severity_map)})` });
    });
    const notes = [{
      label: res.spell || 'Spell',
      value: (res.cast_skill || '') +
        (tox.requested ? ` · Toxicity ${num(tox.requested)}` : '') +
        (tox.charisma_damage ? `, ${num(tox.charisma_damage)} Charisma damage` : '')
    }];
    (res.targets || []).forEach((t) => {
      if (t.oversaturated) notes.push({ label: nameOf(t.id), value: 'Nothing restored: too much magic toxicity' });
      // Heal Severities and damage amounts show as editable fields above, so
      // drop them from the read-only outcome note here.
      const fx = (t.applied || []).filter((a) => a.kind !== 'heal' && a.kind !== 'damage')
        .map((a) => TurnCast._fxText(a)).filter(Boolean).join(', ');
      notes.push({ label: `#${t.id}`, value: `${t.outcome || ''}${t.critical ? ', critical' : ''}${fx ? ' — ' + fx : ''}` });
    });
    if (res.wand) notes.push(res.wand);
    // The casting check, nothing rolled against it, is a Critical.
    if (res.critical) notes.push({ label: 'Casting check', value: 'Critical' });
    // A Long Cast: its casting time is rolled as the cast is committed.
    const time = res.sustain && res.sustain.time;
    if (time) notes.push({ label: 'Casting time', value: `${time.dice || num(time.amount)} ${esc(time.unit)}${time.dice ? ', rolled on commit' : ''}` });
    else if (res.sustain) notes.push({ label: 'Sustain', value: res.sustain.kind });
    // An aimed Spell cast again: who rolled their one Save for this cast already.
    if (res.rolled_before) {
      notes.push({ label: 'Rolled before', value: res.rolled_before
        .map((s) => `${s.name || nameOf(s.id)} ${String(s.outcome).indexOf('saved') === 0 ? 'saved' : 'failed'}${s.critical ? ' (critical)' : ''}`).join(', ') });
    }
    // Roll Tables the caster rolls, once per Success (Hearsay's spirits).
    const rt = res.roll_tables;
    if (rt) {
      notes.push({ label: 'Roll tables', value: rt.times > 0
        ? `${num(rt.times)} × ${rt.tables.join(', ')}, rolled on commit`
        : 'no Success: nothing is rolled' });
    }
    // A hostile action ends the Conditions that say so (lulled), on its targets' side.
    (res.ends_conditions || []).forEach((e) => notes.push({ label: `Ends ${e.label}`, value: e.names.join(', ') }));
    ActionResult.render(slot, { fields, notes, commitLabel: noRoll ? null : 'Commit cast' });
    slot.hidden = false;
    // A rolled cast surfaces a Commit proxy at the top; a no-roll cast commits
    // from the blue title "Confirm", so it needs neither a result Commit nor a
    // proxy.
    if (!noRoll) placeCommitProxy(container, 'Commit cast');
  }

  static _fxText(a) {
    if (!a) return '';
    if (a.kind === 'damage') return `${num(a.amount)} ${a.damage_type || ''} (${splitText(a.severity_map)})`;
    if (a.kind === 'heal') return `heal ${splitText(a.severity_map || a.healed)}`;
    if (a.kind === 'mana') return `mana +${a.restored != null ? a.restored : a.amount}`;
    if (a.kind === 'slay') return 'slain';
    if (a.kind === 'affliction') return `${esc(String(a.name).replace(/_/g, ' '))} ${num(a.amount)}${a.on_turn ? ' as its turn starts' : ''}`;
    if (a.kind === 'poison_relief') return `each poison −${num(a.amount)}`;
    if (a.kind === 'mending') return `heals over ${num(a.turns)} turns`;
    if (a.kind === 'temp_hp') return `temp HP ${num(a.amount)}`;
    if (a.kind === 'effect') return esc(a.name) + (a.turns ? ` (${num(a.turns)} ${a.turns === 1 ? 'turn' : 'turns'})` : '');
    if (a.kind === 'bleed_reduction') return `bleeding −${num(a.removed != null ? a.removed : a.requested)}`;
    return a.error ? `error: ${esc(a.error)}` : '';
  }

  static _warn(container, msg) {
    const slot = container.querySelector('.tc-result');
    if (slot) { slot.hidden = false; slot.innerHTML = `<p class="ta-warn">${esc(msg)}</p>`; }
  }

  // Resolve a Combatant id to a display name from the builder's roll groups (the
  // caster and any target), so the Combat-Pool rows read by name like Attack's.
  static _namer(container) {
    const map = {};
    container.querySelectorAll('.roll-group').forEach((g) => {
      const nm = g.querySelector('.creature-name');
      if (nm) map[g.dataset.rollId] = nameText(nm);
    });
    const choices = (container._lastDetail || {}).choices || {};
    const byId = {};
    byId[container._casterId] = map.caster || ('#' + container._casterId);
    if (choices.target != null) byId[choices.target] = map.target || ('#' + choices.target);
    // The creatures an area, a burst or a multi-target selection caught.
    Object.keys(map).filter((k) => k.indexOf('save-') === 0).forEach((k) => { byId[k.slice(5)] = map[k]; });
    return (id) => byId[id] || ('#' + id);
  }
}

// Read only the creature-name cell's own text nodes (excluding the .tn-tip
// tooltip span) so the TN computation text doesn't leak into the name.
function nameText(el) {
  let t = '';
  el.childNodes.forEach((n) => { if (n.nodeType === 3) t += n.textContent; });
  return t.trim() || el.textContent.trim();
}

function num(v) { const n = parseInt(v, 10); return Number.isNaN(n) ? 0 : n; }
function esc(s) {
  return String(s == null ? '' : s).replace(/[&<>"]/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;' }[c]));
}
function splitText(sev) {
  sev = sev || {};
  const parts = ['minor', 'moderate', 'major'].filter((k) => sev[k]).map((k) => `${sev[k]} ${k}`);
  return parts.length ? parts.join(', ') : 'none';
}
