// Spell Study stub (docs/common/ui/creatures_spell_study_stub.md): a Prepared
// Caster's Learn list follows its Forget choice. A version is offered when the
// points left, plus those the forgotten version frees, cover it — and it does
// not need the version being forgotten.
export class SpellStudy {
  static sync(form) {
    const forget = form.querySelector('select[name="forget"]');
    const learn = form.querySelector('select[name="learn"]');
    if (!forget || !learn) return;
    const gone = forget.value ? forget.selectedOptions[0] : null;
    const free = Number(form.dataset.free) + (gone ? Number(gone.dataset.cost) : 0);
    for (const opt of learn.options) {
      if (!opt.value) continue;
      const needsGone = !!gone && gone.dataset.series === opt.dataset.series &&
        Number(gone.dataset.tier) < Number(opt.dataset.tier);
      opt.disabled = needsGone || Number(opt.dataset.cost) > free;
    }
    if (learn.selectedOptions[0] && learn.selectedOptions[0].disabled) learn.value = '';
  }
}
