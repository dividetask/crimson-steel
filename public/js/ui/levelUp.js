// Level Up stub (docs/common/ui/creatures_level_up_stub.md): a Spontaneous
// Caster's purchases. One select per purchase with a spare one always last.
// An option is closed while the points left do not cover it, or another row
// buys that version already or replaces the same one.
export class LevelUp {
  static sync(form) {
    const box = form.querySelector('.level-up-buys');
    if (!box) return;
    const selects = () => Array.from(box.querySelectorAll('select[name="buy[]"]'));
    let rows = selects();
    if (!rows.length) return;
    rows.slice(0, -1).filter((s) => !s.value).forEach((s) => s.remove());
    rows = selects();
    const last = rows[rows.length - 1];
    if (last.value) {
      const spare = last.cloneNode(true);
      spare.value = '';
      box.appendChild(spare);
      rows.push(spare);
    }
    const chosen = rows.map((s) => (s.value ? s.selectedOptions[0] : null));
    const cost = (o) => (o ? Number(o.dataset.cost) : 0);
    const left = Number(box.dataset.free) - chosen.reduce((n, o) => n + cost(o), 0);
    rows.forEach((sel, i) => {
      const others = chosen.filter((o, j) => o && j !== i);
      for (const opt of sel.options) {
        if (!opt.value) continue;
        const taken = others.some((o) => o.dataset.name === opt.dataset.name ||
          (!!opt.dataset.replaces && o.dataset.replaces === opt.dataset.replaces));
        opt.disabled = taken || cost(opt) > left + cost(chosen[i]);
      }
    });
    const out = box.querySelector('.level-up-left');
    if (out) out.textContent = String(left);
  }
}
