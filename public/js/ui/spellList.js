// The Compendium's Spells view (docs/project/compendium.md → The Spells view):
// a tap on a group opens its spells in a pop-up; on a School or Subschool,
// opens it larger. A spell's own popup is app.js's (.cs-spell-link).

const root = document.querySelector('[data-spell-screen]');
if (root) initSpellScreen(root);

function initSpellScreen(root) {
  const overlay = root.querySelector('[data-overlay]');
  const body = root.querySelector('[data-popup-body]');

  const template = (attr, key) =>
    Array.from(root.querySelectorAll(`template[${attr}]`)).find((t) => t.getAttribute(attr) === key);

  function show(tpl) {
    if (!tpl) return;
    body.replaceChildren(tpl.content.cloneNode(true));
    overlay.hidden = false;
    overlay.scrollTop = 0;
    document.body.classList.add('ce-modal-open');
  }

  function close() {
    overlay.hidden = true;
    body.replaceChildren();
    document.body.classList.remove('ce-modal-open');
  }

  function openGroup(key) {
    root.querySelectorAll('.sp-groups-box .sp-tile').forEach((t) => t.classList.toggle('is-focused', t.dataset.group === key));
    show(template('data-panel', key));
  }

  root.addEventListener('click', (e) => {
    const tile = e.target.closest('.sp-tile');
    if (tile) { openGroup(tile.dataset.group); return; }
    if (e.target.closest('[data-popup-close]') || e.target === overlay) { close(); return; }
    if (e.target.closest('.sp-popup')) return;
    const box = e.target.closest('[data-open-popup]');
    if (box) show(template('data-popup', box.dataset.openPopup));
  });

  document.addEventListener('keydown', (e) => {
    const card = e.target.closest && e.target.closest('.sp-card');
    if (card && e.key === 'Enter') { card.click(); return; }
    // Esc closes a spell's own popup first, when one is open above this one.
    if (e.key === 'Escape' && !overlay.hidden && !document.querySelector('.ce-modal')) close();
  });
}
