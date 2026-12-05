// Level Up stub (docs/common/ui/creatures_level_up_stub.md): a question that
// takes several picks takes exactly its count. The other boxes close once it
// is reached, and Next opens only then.
export class LevelUp {
  static sync(form) {
    const box = form.querySelector('.level-up-many');
    if (!box) return;
    const want = Number(box.dataset.count);
    const boxes = Array.from(box.querySelectorAll('input[type="checkbox"]'));
    const have = boxes.filter((b) => b.checked).length;
    boxes.forEach((b) => { b.disabled = !b.checked && have >= want; });
    const next = form.querySelector('button[type="submit"]');
    if (next) next.disabled = have !== want;
    const count = form.querySelector('.level-up-count');
    if (count) count.textContent = `${have} of ${want}`;
  }
}
