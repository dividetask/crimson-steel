package com.dividetask.crimsonsteel.ui

import android.app.AlertDialog
import android.app.Dialog
import android.content.Context
import android.text.TextUtils
import android.view.Gravity
import android.view.View
import android.view.ViewGroup
import android.view.Window
import android.widget.Button
import android.widget.HorizontalScrollView
import android.widget.LinearLayout
import android.widget.ScrollView
import android.widget.TableLayout
import android.widget.TableRow
import android.widget.TextView
import com.dividetask.crimsonsteel.data.ClassInfo
import com.dividetask.crimsonsteel.data.Compendium
import com.dividetask.crimsonsteel.data.CompendiumPage
import com.dividetask.crimsonsteel.data.DocSpan
import com.dividetask.crimsonsteel.data.SpellInfo
import com.dividetask.crimsonsteel.data.SpellRow
import com.dividetask.crimsonsteel.net.Session

/**
 * The Compendium: the web page's views, drawn natively
 * (docs/project/compendium.md → The tablet's Compendium tab). The server
 * picks what this device may read — a DM tablet gets the DM groups.
 */
class CompendiumScreen(ctx: Context, onError: (Throwable) -> Unit) : LiveScreen<Compendium>(ctx, onError) {

    override fun fetch(done: (Result<Pair<Compendium, String>>) -> Unit) = Session.compendium(state.view, done)

    /** The rules change only when the DM edits a doc: re-read on opening the tab or a page, not on every live update. */
    override fun refresh(force: Boolean) {
        if (force || data == null) super.refresh(force)
    }

    private fun open(key: String, remember: Boolean = true) {
        data?.view?.let { if (remember && it != key) state.back.add(it) }
        state.view = key
        startAtTop()
        super.refresh(true)
    }

    private fun goBack() {
        if (state.back.isEmpty()) return
        open(state.back.removeAt(state.back.size - 1), remember = false)
    }

    override fun buildHeader(d: Compendium): View {
        val bar = Ui.horizontal(ctx).apply {
            setBackgroundColor(Ui.SURFACE)
            setPadding(Ui.dp(ctx, 4), 0, Ui.dp(ctx, 8), 0)
        }
        val pad = Ui.dp(ctx, 12)
        if (state.back.isNotEmpty()) {
            val back = Ui.text(ctx, "‹ Back", 15f, Ui.TEXT, bold = true).apply { setPadding(pad, pad, pad, pad) }
            Ui.makeTappable(back, ctx) { goBack() }
            bar.addView(back)
        }
        val group = d.nav.find { g -> g.items.any { it.key == d.view } }?.title
        val label = listOfNotNull(group, d.current?.let { (it.chapter?.let { n -> "$n. " } ?: "") + it.label })
            .joinToString(" · ").ifEmpty { "Compendium" }
        val contents = Ui.text(ctx, "☰  $label  ▾", 16f, Ui.TEXT, bold = true).apply {
            maxLines = 1
            ellipsize = TextUtils.TruncateAt.END
            setPadding(pad, pad, pad, pad)
        }
        Ui.makeTappable(contents, ctx) { showNav(d) }
        bar.addView(contents, Ui.weighted())
        return bar
    }

    /** The page's left-hand nav, as a list to pick from. */
    private fun showNav(d: Compendium) {
        CompendiumPopups.show(ctx) { root, dialog ->
            d.nav.forEach { g ->
                g.title?.let { root.addView(Ui.sectionHeader(ctx, it)) }
                g.items.forEach { item ->
                    val on = item.key == d.view
                    val text = (item.chapter?.let { "$it. " } ?: "") + item.label + if (item.dupe) "  !" else ""
                    val row = Ui.text(ctx, text, 16f, if (on) Ui.TEXT else Ui.TEXT_DIM, bold = on).apply {
                        setPadding(Ui.dp(ctx, 10), Ui.dp(ctx, 10), Ui.dp(ctx, 10), Ui.dp(ctx, 10))
                        if (on) background = Ui.rounded(Ui.SURFACE_HI, Ui.dpf(ctx, 6f))
                        if (item.dupe) setTextColor(Ui.DIE_FAIL)
                    }
                    Ui.makeTappable(row, ctx) {
                        dialog.dismiss()
                        if (!on) open(item.key)
                    }
                    root.addView(row, Ui.matchWidth())
                }
            }
        }
    }

    override fun build(d: Compendium): View {
        val col = Ui.vertical(ctx, 16)
        when (val p = d.page) {
            is CompendiumPage.Doc -> col.addView(DocViews.blocks(ctx, p.blocks) { open(it) }, Ui.matchWidth())
            is CompendiumPage.Spells -> spells(col, p)
            is CompendiumPage.Classes -> classes(col, p)
        }
        return col
    }

    private fun title(col: LinearLayout, title: String, lead: String) {
        col.addView(Ui.text(ctx, title, 24f, Ui.TEXT, bold = true))
        col.addView(Ui.text(ctx, lead, 16f, Ui.TEXT_DIM).apply { setLineSpacing(0f, 1.15f) }, Ui.matchWidth(Ui.dp(ctx, 8)))
    }

    // --- Spells ------------------------------------------------------------------------------

    private fun spells(col: LinearLayout, p: CompendiumPage.Spells) {
        title(col, p.title, p.lead)
        val f = state
        val filters = Ui.horizontal(ctx)
        filters.addView(filterChip("School", p.schools.find { it.key == f.school }?.label, p.schools.map { it.key to it.label }) { f.school = it })
        filters.addView(filterChip("Tier", f.tier, p.tiers.map { "$it" to "$it" }) { f.tier = it }, gap())
        filters.addView(filterChip("Skill", p.skills.find { it.key == f.skill }?.label, p.skills.map { it.key to it.label }) { f.skill = it }, gap())
        val clear = Ui.text(ctx, "Clear", 14f, Ui.TEXT_DIM, bold = true).apply { setPadding(Ui.dp(ctx, 12), Ui.dp(ctx, 8), Ui.dp(ctx, 12), Ui.dp(ctx, 8)) }
        Ui.makeTappable(clear, ctx) {
            f.school = null; f.tier = null; f.skill = null
            render()
        }
        filters.addView(clear, gap())
        col.addView(HorizontalScrollView(ctx).apply { addView(filters) }, Ui.matchWidth(Ui.dp(ctx, 14)))

        val shown = p.spells.filter {
            (f.school == null || it.school == f.school) && (f.tier == null || "${it.tier}" == f.tier) &&
                (f.skill == null || f.skill in it.skills)
        }
        if (shown.isEmpty()) {
            col.addView(Ui.text(ctx, "No spells match those filters.", 15f, Ui.TEXT_DIM), Ui.matchWidth(Ui.dp(ctx, 16)))
            return
        }
        var tier: Int? = null
        for (s in shown) {
            if (s.tier != tier) {
                tier = s.tier
                col.addView(Ui.text(ctx, "Tier ${s.tier}", 17f, Ui.tierColor(s.tier), bold = true).apply {
                    setPadding(Ui.dp(ctx, 4), Ui.dp(ctx, 18), 0, Ui.dp(ctx, 4))
                })
            }
            col.addView(spellRow(s), Ui.matchWidth(Ui.dp(ctx, 6)))
        }
    }

    private fun gap() = LinearLayout.LayoutParams(ViewGroup.LayoutParams.WRAP_CONTENT, ViewGroup.LayoutParams.WRAP_CONTENT)
        .apply { marginStart = Ui.dp(ctx, 8) }

    /** "School: All ▾"; a tap lists the choices. [pick] gets the key, or null for All. */
    private fun filterChip(label: String, current: String?, options: List<Pair<String, String>>, pick: (String?) -> Unit): View {
        val chip = Ui.text(ctx, "$label: ${current ?: "All"}  ▾", 14f, if (current == null) Ui.TEXT_DIM else Ui.TEXT, bold = current != null).apply {
            background = Ui.rounded(Ui.SURFACE_HI, Ui.dpf(ctx, 8f))
            setPadding(Ui.dp(ctx, 12), Ui.dp(ctx, 8), Ui.dp(ctx, 12), Ui.dp(ctx, 8))
        }
        Ui.makeTappable(chip, ctx) {
            AlertDialog.Builder(ctx)
                .setTitle(label)
                .setItems((listOf("All") + options.map { it.second }).toTypedArray()) { _, i ->
                    pick(if (i == 0) null else options[i - 1].first)
                    render()
                }
                .show()
        }
        return chip
    }

    private fun spellRow(s: SpellRow): View {
        val card = Ui.card(ctx)
        val top = Ui.horizontal(ctx)
        val name = Ui.text(ctx, s.name, 16f, Ui.tierColor(s.tier), bold = true)
        Ui.makeTappable(name, ctx) { CompendiumPopups.spell(ctx, s.name) }
        top.addView(name, Ui.weighted())
        if (s.school.isNotEmpty()) {
            val badge = Ui.text(ctx, s.schoolLabel, 12f, Ui.TEXT).apply {
                background = Ui.rounded(Ui.SURFACE_HI, Ui.dpf(ctx, 10f))
                setPadding(Ui.dp(ctx, 10), Ui.dp(ctx, 4), Ui.dp(ctx, 10), Ui.dp(ctx, 4))
            }
            Ui.makeTappable(badge, ctx) { CompendiumPopups.school(ctx, s.school) }
            top.addView(badge)
        }
        card.addView(top, Ui.matchWidth())
        val facts = listOf(
            "Skills" to s.skillsLabel, "Save" to (s.save ?: "—"), "Range" to s.range,
            "Duration" to s.duration.ifEmpty { "—" }, "Activation" to s.activation,
        )
        val spans = facts.flatMapIndexed { i, (k, v) ->
            listOf(DocSpan((if (i == 0) "" else "   ") + "$k ", italic = true), DocSpan(v))
        }
        card.addView(DocViews.spanText(ctx, spans, null, 13f, Ui.TEXT_DIM), Ui.matchWidth(Ui.dp(ctx, 4)))
        Ui.makeTappable(card, ctx) { CompendiumPopups.spell(ctx, s.name) }
        return card
    }

    // --- Classes -----------------------------------------------------------------------------

    private fun classes(col: LinearLayout, p: CompendiumPage.Classes) {
        title(col, p.title, p.lead)
        p.classes.forEachIndexed { i, c ->
            val card = Ui.card(ctx)
            card.addView(Ui.text(ctx, c.name, 17f, Ui.TEXT, bold = true))
            if (c.summary.isNotEmpty()) card.addView(Ui.text(ctx, c.summary, 14f, Ui.TEXT_DIM).apply { setLineSpacing(0f, 1.15f) },
                Ui.matchWidth(Ui.dp(ctx, 4)))
            Ui.makeTappable(card, ctx) { CompendiumPopups.klass(ctx, c.key) }
            col.addView(card, Ui.matchWidth(Ui.dp(ctx, if (i == 0) 16 else 8)))
        }
    }

    /** Where the reader was, kept while the app runs: the tab is rebuilt each time it is opened. */
    private class State {
        /** Empty: the server opens the book at its first chapter. */
        var view = ""
        val back = mutableListOf<String>()
        var school: String? = null
        var tier: String? = null
        var skill: String? = null
    }

    private companion object {
        val state = State()
    }
}

/** The Compendium's pop-ups: a Spell, a School, a Class — what the web page's modals show. */
object CompendiumPopups {

    fun show(ctx: Context, fill: (LinearLayout, Dialog) -> Unit) {
        val dialog = Dialog(ctx, android.R.style.Theme_DeviceDefault_Dialog_NoActionBar)
        dialog.requestWindowFeature(Window.FEATURE_NO_TITLE)
        val root = Ui.vertical(ctx, 18).apply {
            background = Ui.rounded(Ui.BG, Ui.dpf(ctx, 14f), Ui.SURFACE_HI, Ui.dp(ctx, 1))
        }
        fill(root, dialog)
        root.addView(Button(ctx).apply {
            text = "Close"
            setOnClickListener { dialog.dismiss() }
        }, LinearLayout.LayoutParams(ViewGroup.LayoutParams.WRAP_CONTENT, ViewGroup.LayoutParams.WRAP_CONTENT).apply {
            gravity = Gravity.END
            topMargin = Ui.dp(ctx, 14)
        })
        dialog.setContentView(ScrollView(ctx).apply { addView(root) })
        dialog.setCanceledOnTouchOutside(true)
        val width = minOf((ctx.resources.displayMetrics.widthPixels * 0.94f).toInt(), Ui.dp(ctx, 640))
        dialog.window?.setLayout(width, ViewGroup.LayoutParams.WRAP_CONTENT)
        dialog.window?.setBackgroundDrawableResource(android.R.color.transparent)
        dialog.show()
    }

    private fun failed(ctx: Context) =
        android.widget.Toast.makeText(ctx, "Could not reach the server", android.widget.Toast.LENGTH_SHORT).show()

    private fun heading(ctx: Context, s: String): TextView = Ui.text(ctx, s, 16f, Ui.GOLD, bold = true).apply {
        setPadding(0, Ui.dp(ctx, 14), 0, Ui.dp(ctx, 4))
    }

    /** "Label: value", the label bold. */
    private fun line(ctx: Context, label: String, value: String): TextView =
        DocViews.spanText(ctx, listOf(DocSpan("$label: ", bold = true), DocSpan(value)), null, 15f, Ui.TEXT)

    private fun body(ctx: Context, s: String, color: Int = Ui.TEXT): TextView =
        Ui.text(ctx, s, 15f, color).apply { setLineSpacing(0f, 1.15f) }

    fun spell(ctx: Context, name: String) = Session.compendiumSpell(name) { r ->
        r.onSuccess { info -> show(ctx) { root, _ -> spellBody(ctx, root, name, info) } }.onFailure { failed(ctx) }
    }

    private fun spellBody(ctx: Context, root: LinearLayout, name: String, s: SpellInfo?) {
        if (s == null) {
            root.addView(Ui.text(ctx, name, 20f, Ui.TEXT, bold = true))
            root.addView(body(ctx, "No reference is on file for this spell."), Ui.matchWidth(Ui.dp(ctx, 8)))
            return
        }
        root.addView(Ui.text(ctx, s.name, 22f, s.tierMin?.let { Ui.tierColor(it) } ?: Ui.TEXT, bold = true))
        val tags = listOfNotNull(s.school, s.tier?.let { "Tier $it" }, if (s.advanced) "Advanced" else null)
        if (tags.isNotEmpty()) root.addView(Ui.text(ctx, tags.joinToString("  ·  "), 13f, Ui.GOLD, bold = true), Ui.matchWidth(Ui.dp(ctx, 4)))

        val stats = listOfNotNull("Range" to s.range, "Duration" to s.duration, "Activation" to s.activation, "Save" to s.save,
            s.damage?.let { "Damage" to it })
        val t = TableLayout(ctx).apply { setColumnShrinkable(1, true) }
        for ((k, v) in stats) {
            t.addView(TableRow(ctx).apply {
                addView(Ui.text(ctx, k, 14f, Ui.TEXT_DIM, bold = true).apply { setPadding(0, Ui.dp(ctx, 3), Ui.dp(ctx, 16), Ui.dp(ctx, 3)) })
                addView(Ui.text(ctx, v, 14f, Ui.TEXT).apply { setPadding(0, Ui.dp(ctx, 3), 0, Ui.dp(ctx, 3)) })
            })
        }
        root.addView(t, Ui.matchWidth(Ui.dp(ctx, 12)))

        if (s.skills.isNotEmpty()) root.addView(line(ctx, "Casting Skills", s.skills.joinToString(", ")), Ui.matchWidth(Ui.dp(ctx, 12)))
        s.description?.let { root.addView(body(ctx, it), Ui.matchWidth(Ui.dp(ctx, 12))) }
        s.channel?.let { root.addView(line(ctx, "Channeled", it), Ui.matchWidth(Ui.dp(ctx, 12))) }
        if (s.items.isNotEmpty()) root.addView(line(ctx, "Available as", s.items.joinToString(", ")), Ui.matchWidth(Ui.dp(ctx, 12)))
    }

    fun school(ctx: Context, key: String) = Session.compendiumSchool(key) { r ->
        r.onSuccess { (title, description) ->
            show(ctx) { root, _ ->
                root.addView(Ui.text(ctx, title, 20f, Ui.GOLD, bold = true))
                root.addView(body(ctx, description?.takeIf { it.isNotBlank() } ?: "No description is on file for this school."),
                    Ui.matchWidth(Ui.dp(ctx, 10)))
            }
        }.onFailure { failed(ctx) }
    }

    fun klass(ctx: Context, key: String) = Session.compendiumClass(key) { r ->
        r.onSuccess { info -> show(ctx) { root, _ -> classBody(ctx, root, info) } }.onFailure { failed(ctx) }
    }

    private fun classBody(ctx: Context, root: LinearLayout, c: ClassInfo?) {
        if (c == null) {
            root.addView(body(ctx, "That class could not be found."))
            return
        }
        root.addView(Ui.text(ctx, c.name, 22f, Ui.TEXT, bold = true))
        c.parentClass?.let { root.addView(Ui.text(ctx, "$it archetype", 14f, Ui.TEXT_DIM), Ui.matchWidth(Ui.dp(ctx, 2))) }

        root.addView(heading(ctx, "Proficiencies"))
        if (c.armor.isNotEmpty()) root.addView(line(ctx, "Armor", c.armor))
        if (c.weapons.isNotEmpty()) root.addView(line(ctx, "Weapons", c.weapons), Ui.matchWidth(Ui.dp(ctx, 2)))
        root.addView(line(ctx, "Saving Throws", c.savingThrows), Ui.matchWidth(Ui.dp(ctx, 2)))

        root.addView(body(ctx, c.skillsLine, Ui.TEXT_DIM), Ui.matchWidth(Ui.dp(ctx, 12)))
        root.addView(line(ctx, "Aligned Skills", c.alignedSkills.joinToString(", ")), Ui.matchWidth(Ui.dp(ctx, 4)))
        if (c.allSkills.isNotEmpty()) {
            val all = body(ctx, c.allSkills.joinToString(", "), Ui.TEXT_DIM).apply { visibility = View.GONE }
            val toggle = Ui.text(ctx, "▸ All Skills", 15f, Ui.TEXT, bold = true).apply { setPadding(0, Ui.dp(ctx, 8), 0, Ui.dp(ctx, 4)) }
            Ui.makeTappable(toggle, ctx) {
                val open = all.visibility != View.VISIBLE
                all.visibility = if (open) View.VISIBLE else View.GONE
                toggle.text = (if (open) "▾" else "▸") + " All Skills"
            }
            root.addView(toggle, Ui.matchWidth(Ui.dp(ctx, 4)))
            root.addView(all, Ui.matchWidth())
        }

        root.addView(progression(ctx, c), Ui.matchWidth(Ui.dp(ctx, 14)))
        if (c.tierNote.isNotEmpty()) root.addView(Ui.text(ctx, c.tierNote, 13f, Ui.TEXT_DIM), Ui.matchWidth(Ui.dp(ctx, 6)))

        if (c.features.isNotEmpty()) {
            root.addView(heading(ctx, "Class Features"))
            for ((level, abilities) in c.features) {
                root.addView(Ui.text(ctx, "Level $level", 15f, Ui.TEXT, bold = true), Ui.matchWidth(Ui.dp(ctx, 8)))
                for ((name, desc) in abilities) {
                    val spans = listOf(DocSpan("•  "), DocSpan(name, bold = true)) +
                        if (desc.isEmpty()) emptyList() else listOf(DocSpan(" — $desc"))
                    root.addView(DocViews.spanText(ctx, spans, null, 14f, Ui.TEXT), Ui.matchWidth(Ui.dp(ctx, 4)))
                }
            }
        }

        if (c.archetypes.isNotEmpty()) {
            root.addView(heading(ctx, "Archetypes"))
            root.addView(body(ctx, c.archetypesLead, Ui.TEXT_DIM))
            val row = Ui.horizontal(ctx)
            c.archetypes.forEachIndexed { i, a ->
                val chip = Ui.text(ctx, a.label, 15f, Ui.TEXT, bold = true).apply {
                    background = Ui.rounded(Ui.SURFACE_HI, Ui.dpf(ctx, 8f))
                    setPadding(Ui.dp(ctx, 14), Ui.dp(ctx, 8), Ui.dp(ctx, 14), Ui.dp(ctx, 8))
                }
                Ui.makeTappable(chip, ctx) { klass(ctx, a.key) }
                row.addView(chip, LinearLayout.LayoutParams(ViewGroup.LayoutParams.WRAP_CONTENT, ViewGroup.LayoutParams.WRAP_CONTENT)
                    .apply { if (i > 0) marginStart = Ui.dp(ctx, 8) })
            }
            root.addView(HorizontalScrollView(ctx).apply { addView(row) }, Ui.matchWidth(Ui.dp(ctx, 8)))
        }
    }

    /**
     * The level table. Its head may be two rows: a cell with rows = 2 fills
     * both (blank below it), and "Spells Known" spans the Tier columns.
     */
    private fun progression(ctx: Context, c: ClassInfo): View {
        val t = TableLayout(ctx)
        val p = Ui.dp(ctx, 6)
        fun cell(s: String, head: Boolean) = Ui.text(ctx, s, 13f, if (head) Ui.TEXT_DIM else Ui.TEXT, bold = head).apply {
            gravity = Gravity.CENTER_HORIZONTAL
            setPadding(p, p, p, p)
        }
        fun headRow(cells: List<Pair<String, Int>>) = TableRow(ctx).apply {
            setBackgroundColor(Ui.SURFACE)
            for ((s, span) in cells) addView(cell(s, true), TableRow.LayoutParams().apply { this.span = span })
        }
        val first = c.head.firstOrNull() ?: emptyList()
        t.addView(headRow(first.map { it.text to it.span }))
        c.head.getOrNull(1)?.let { below ->
            var next = 0
            val cells = first.flatMap { h ->
                if (h.rows >= 2) listOf("" to 1)
                else below.subList(next, minOf(next + h.span, below.size)).map { it.text to 1 }.also { next += h.span }
            }
            t.addView(headRow(cells))
        }
        for (r in c.rows) t.addView(TableRow(ctx).apply {
            r.forEachIndexed { i, s -> addView(cell(s, false).apply { if (i == r.size - 1) gravity = Gravity.START }) }
        })
        return HorizontalScrollView(ctx).apply { addView(t) }
    }
}
