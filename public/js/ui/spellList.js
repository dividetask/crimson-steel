// The Compendium's Spells view (docs/project/compendium.md → The Spells view):
// a tap on a group puts its spells in view below; on a School or Subschool,
// opens it larger in a pop-up. A spell's own popup is app.js's (.cs-spell-link).

const root = document.querySelector('[data-spell-screen]');
if (root) initSpellScreen(root);

function initSpellScreen(root) {
  const panels = Array.from(root.querySelectorAll('[data-panel]'));
  const panelBox = root.querySelector('[data-panel-box]');
  const dialog = root.querySelector('[data-popup-dialog]');
  const body = root.querySelector('[data-popup-body]');
  const KEY = 'compendium-spell-group';

  function focus(key) {
    const first = root.querySelector('.sp-groups-box .sp-tile');
    const panel = panels.find((p) => p.dataset.panel === key) ||
      panels.find((p) => first && p.dataset.panel === first.dataset.group);
    if (!panel) return;
    panels.forEach((p) => { p.hidden = p !== panel; });
    root.querySelectorAll('.sp-tile').forEach((t) => {
      t.classList.toggle('is-focused', t.dataset.group === panel.dataset.panel);
    });
    panelBox.scrollTop = 0;
    try { sessionStorage.setItem(KEY, panel.dataset.panel); } catch (_) { /* private mode */ }
  }

  function openPopup(key) {
    const tpl = Array.from(root.querySelectorAll('template[data-popup]')).find((t) => t.dataset.popup === key);
    if (!tpl) return;
    body.replaceChildren(tpl.content.cloneNode(true));
    const shown = root.querySelector('.sp-tile.is-focused');
    if (shown) body.querySelectorAll('.sp-tile').forEach((t) => t.classList.toggle('is-focused', t.dataset.group === shown.dataset.group));
    dialog.showModal();
  }

  root.addEventListener('click', (e) => {
    const tile = e.target.closest('.sp-tile');
    if (tile) {
      if (dialog.open) dialog.close();
      focus(tile.dataset.group);
      return;
    }
    if (e.target.closest('[data-popup-close]')) { dialog.close(); return; }
    if (e.target === dialog) { dialog.close(); return; }
    const box = e.target.closest('[data-open-popup]');
    if (box) openPopup(box.dataset.openPopup);
  });

  // The cards are divs: Enter opens a spell's popup as a click would.
  root.addEventListener('keydown', (e) => {
    const card = e.target.closest && e.target.closest('.sp-card');
    if (card && e.key === 'Enter') card.click();
  });

  let saved = null;
  try { saved = sessionStorage.getItem(KEY); } catch (_) { /* private mode */ }
  focus(saved);
}
