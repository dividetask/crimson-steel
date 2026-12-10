// The DM's notice in the top bar of every DM page (views/_dm_notices.erb):
// what the players are waiting on, with Approve / Cancel / Dismiss.
//
// The live-updates connection (GET /encounter/events,
// docs/project/live_updates.md) lives here: on every "changed" the notice is
// fetched again, and `live:changed` is fired for the rest of the page (the
// Encounter page's builders and Player actions panel listen for it).
// One tab holds the connection for every DM tab of the browser: a browser
// opens six connections to a server at most, and a held one per tab left
// none to load a page with (troubleshooting_issues.md → 2).
const SEL = '#dm-notices';
let open = false;

function refresh() {
  fetch('/dm/notices', { headers: { Accept: 'text/html' } })
    .then((r) => (r.ok ? r.text() : null))
    .then((html) => {
      const cur = document.querySelector(SEL);
      if (html == null || !cur) return;
      if (cur.contains(document.activeElement) && document.activeElement !== document.body) return;
      const tmp = document.createElement('div');
      tmp.innerHTML = html.trim();
      const next = tmp.querySelector(SEL);
      if (!next || next.outerHTML === cur.outerHTML) return;
      cur.replaceWith(next);
      const list = next.querySelector('.dm-notices-list');
      if (list) list.hidden = !open;
    })
    .catch(() => {});
}

document.addEventListener('click', (e) => {
  const b = e.target.closest && e.target.closest('.dm-notices-btn');
  if (b) {
    open = !open;
    const list = document.querySelector(SEL + ' .dm-notices-list');
    if (list) list.hidden = !open;
    return;
  }
  // Click elsewhere closes it.
  if (open && !(e.target.closest && e.target.closest(SEL))) {
    open = false;
    const list = document.querySelector(SEL + ' .dm-notices-list');
    if (list) list.hidden = true;
  }
});

// The server restarted (another run's id): the Encounter page loads again,
// so its builders run the server's current scripts — the DM tablet presses
// their buttons. Nothing in progress is lost: a restart cleared it already.
// While the DM is typing, it waits until they leave the field.
let boot = null;
function reloadForRestart() {
  if (!document.querySelector('.turn-action')) return;
  const typing = () => document.activeElement && /^(INPUT|TEXTAREA|SELECT)$/.test(document.activeElement.tagName);
  if (!typing()) { window.location.reload(); return; }
  document.addEventListener('focusout', () => setTimeout(() => { if (!typing()) window.location.reload(); }, 0), { once: true });
}

function changed(data) {
  if (data.boot) {
    if (boot && boot !== data.boot) { reloadForRestart(); return; }
    boot = data.boot;
  }
  refresh();
  document.dispatchEvent(new CustomEvent('live:changed'));
}

// Holds the connection and passes each notice on to the other tabs.
function listen(channel) {
  const es = new EventSource('/encounter/events');
  let last = null;
  es.addEventListener('changed', (e) => {
    let data = {}; try { data = JSON.parse(e.data); } catch (err) { /* an older server */ }
    if (data.boot) last = data.boot;
    changed(data);
    if (channel) channel.postMessage({ changed: last ? { ...data, boot: last } : data });
  });
  // A tab that opens later asks where the server stands.
  if (channel) {
    channel.addEventListener('message', (e) => {
      if (e.data && e.data.hello) channel.postMessage({ to: e.data.hello, changed: last ? { boot: last } : {} });
    });
  }
}

if (document.querySelector(SEL) && window.EventSource) {
  if (navigator.locks && window.BroadcastChannel) {
    const channel = new BroadcastChannel('crimson-steel-live');
    const me = Math.random().toString(36).slice(2);
    let holder = false;
    channel.addEventListener('message', (e) => {
      const m = e.data || {};
      if (holder || !m.changed || (m.to && m.to !== me)) return;
      changed(m.changed);
    });
    channel.postMessage({ hello: me });
    // Held until this tab closes; the next tab in line then takes over.
    navigator.locks.request('crimson-steel-live', () => {
      holder = true;
      listen(channel);
      return new Promise(() => {});
    });
  } else {
    listen(null);
  }
}
