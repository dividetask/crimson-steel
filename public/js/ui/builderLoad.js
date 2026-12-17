// Fetching a turn pane's Action Builder fragment (turnAttack.js, turnCast.js,
// turnItem.js, turnSpecial.js).
//
// A load that fails (the server was busy, the request was cut off) is marked
// on the pane (`_loadFailed`) with a Try again button. Opening the pane again,
// that button, or a player's request opening the builder (flowsPanel.js) then
// fetches it again — the pane is never dead until the page is refreshed.

function esc(s) {
  return String(s == null ? '' : s).replace(/[&<>"]/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;' }[c]));
}

export function loadFragment(container, url) {
  container._loadFailed = false;
  return fetch(url, { headers: { Accept: 'text/html' } }).then((r) => {
    if (!r.ok) throw new Error('the server answered ' + r.status);
    return r.text();
  });
}

// +slot+: where the message goes (the pane, or the part of it the builder fills).
export function loadFailed(container, slot, what, err) {
  container._loadFailed = true;
  const why = err && err.message ? ' (' + esc(err.message) + ')' : '';
  slot.innerHTML = '<p class="ta-warn">Could not load ' + esc(what) + why +
    '. <button type="button" class="ce-btn ta-retry">Try again</button></p>';
}
