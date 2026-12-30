package com.dividetask.crimsonsteel.ui

import android.app.Dialog
import android.content.Context
import android.text.SpannableStringBuilder
import android.text.style.ForegroundColorSpan
import android.view.Gravity
import android.view.View
import android.view.ViewGroup
import android.widget.Button
import android.widget.LinearLayout
import android.widget.TextView
import com.dividetask.crimsonsteel.data.SpellInfo
import com.dividetask.crimsonsteel.net.Session
import org.json.JSONArray
import org.json.JSONObject

/** The Skills a sheet holds Ritual Casting for (sheet → ritual_skills). */
fun ritualSkills(sheet: org.json.JSONObject?): List<String> =
    sheet?.optJSONArray("ritual_skills")?.let { a -> (0 until a.length()).map { a.optString(it) } }.orEmpty()

/**
 * The spell screen, for New Character, level up and the Spot Check
 * (docs/project/player_creation.md → Spells): the spell groups in a box that
 * scrolls, and below it every spell of the group in view with its description.
 * Its tiles also serve a Feat's spell choice.
 */
class SpellPicker(
    private val ctx: Context,
    /** The level each Tier opens at (catalog → tier_levels). */
    private val tierLevels: () -> JSONArray?,
    /** "Cleric", for "(Unlocked Cleric Level 4)". */
    private val className: () -> String?,
    private val redraw: () -> Unit,
    /** Each spell's icon by name (catalog → spell_icons). */
    private val icons: () -> org.json.JSONObject? = { null },
    /** Each spell's School and Subschool by its catalog name (catalog → spell_schools). */
    private val schools: () -> org.json.JSONObject? = { null },
    /** What each School and Subschool covers, by name (catalog → spell_school_text). */
    private val schoolTexts: () -> org.json.JSONObject? = { null },
    /** The Skills the character holds Ritual Casting for, by label (sheet → ritual_skills). */
    private val ritualSkills: () -> List<String> = { emptyList() },
    /** The character's Tier: Ritual Casting and Sacred Rites reach no higher (sheet → tier). */
    private val ritualTier: () -> Int? = { null },
    /** The Class's casting Skill, by label (catalog → casting_skills): a spell cast with another says so. */
    private val castingSkill: () -> String? = { null },
    /** The Class's talents that change a spell series, by series name (catalog → spell_talents): name to text. */
    private val spellTalents: () -> JSONObject? = { null },
) {
    /** Fetched once per spell, from the Compendium's spell popup. */
    private val info = mutableMapOf<String, SpellInfo?>()
    /** Every version of a spell group, by the name it was fetched with. */
    private val versions = mutableMapOf<String, List<SpellInfo>>()

    /** Fetches what the description of [name] needs: one version, or every version of a series. */
    fun fetch(name: String, allVersions: Boolean) {
        if (allVersions) {
            if (versions.containsKey(name)) return
            Session.creationSpellVersions(name) { r ->
                versions[name] = r.getOrNull().orEmpty()
                redraw()
            }
            return
        }
        if (info.containsKey(name)) return
        Session.compendiumSpell(name) { r ->
            info[name] = r.getOrNull()
            redraw()
        }
    }

    /** Tiles [n] to a row, left to right. */
    fun grid(cells: List<View>, n: Int): View {
        val col = Ui.vertical(ctx).apply { setPadding(0, Ui.dp(ctx, 4), 0, Ui.dp(ctx, 4)) }
        for (chunk in cells.chunked(n)) {
            val row = Ui.horizontal(ctx).apply { isBaselineAligned = false }
            chunk.forEach { row.addView(it, LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f)) }
            repeat(n - chunk.size) { row.addView(View(ctx), Ui.weighted()) }
            col.addView(row, Ui.matchWidth())
        }
        return col
    }

    fun counter(text: String, left: Int): TextView =
        Ui.text(ctx, text, 15f, if (left < 0) Ui.AMBER else if (left == 0) Ui.TEXT_DIM else Ui.GOLD, bold = true)

    /**
     * A spell as a tile: its icon, if it has one, its name under it in its
     * Tier Color, then [detail]. A picked one is highlighted; a greyed one only
     * shows its description.
     */
    fun row(label: String, detail: String, on: Boolean, tier: Int?, enabled: Boolean = true,
            onInspect: (() -> Unit)? = null, onTap: () -> Unit): View {
        val tile = Ui.vertical(ctx).apply {
            gravity = Gravity.CENTER_HORIZONTAL
            setPadding(Ui.dp(ctx, 4), Ui.dp(ctx, 6), Ui.dp(ctx, 4), Ui.dp(ctx, 6))
            background = if (on) Ui.rounded(Ui.SURFACE_HI, Ui.dpf(ctx, 8f), Ui.GOLD, Ui.dp(ctx, 2))
                         else Ui.rounded(0, Ui.dpf(ctx, 8f))
        }
        icons()?.optString(label)?.takeIf { it.isNotEmpty() }?.let { path ->
            tile.addView(remoteImage(ctx, path).apply { alpha = if (enabled || on) 1f else 0.4f },
                LinearLayout.LayoutParams(Ui.dp(ctx, 56), Ui.dp(ctx, 56)))
        }
        val color = if (enabled || on) tier?.let { Ui.tierColor(it) } ?: Ui.TEXT else Ui.TEXT_FAINT
        tile.addView(Ui.text(ctx, label, 14f, color, bold = on).apply { gravity = Gravity.CENTER }, Ui.matchWidth(Ui.dp(ctx, 4)))
        if (detail.isNotBlank()) tile.addView(Ui.text(ctx, detail, 11f, Ui.TEXT_FAINT).apply { gravity = Gravity.CENTER }, Ui.matchWidth())
        if (enabled || on) Ui.makeTappable(tile, ctx, onTap) else onInspect?.let { Ui.makeTappable(tile, ctx, it) }
        return tile
    }

    /** "(Unlocked Cleric Level 4)" for a Tier the character won't have at [atLevel]. */
    fun unlockNote(tier: Int?, atLevel: Int): String? {
        val level = tierLevels()?.optInt(tier ?: return null, 0) ?: return null
        if (level <= atLevel) return null
        return "(Unlocked ${className() ?: "Class"} Level $level)"
    }

    /** [full] adds the Tier and School, which the spell screen shows by colour and above the group. */
    private fun facts(i: SpellInfo, full: Boolean): String = listOfNotNull(
        i.tier?.takeIf { full }?.let { "Tier $it" }, i.school?.takeIf { full }, "Range ${i.range}",
        "Duration ${i.duration}", i.activation, i.save.takeIf { it != "—" }?.let { "Save $it" },
    ).joinToString(" · ")

    /** A Feat's spell choice: the one version's description. */
    fun card(name: String): View {
        val card = Ui.card(ctx)
        val title = Ui.text(ctx, name, 17f, Ui.TEXT, bold = true)
        card.addView(title)
        if (!info.containsKey(name)) return card.also { para(it, "Loading…", 14f, Ui.TEXT_FAINT, 4) }
        val i = info[name] ?: return card
        i.tierMin?.let { title.setTextColor(Ui.tierColor(it)) }
        para(card, facts(i, full = true), 13f, CreationScreen.HIGHLIGHT, 4)
        i.description?.let { para(card, it, 14f, Ui.TEXT_DIM, 8) }
        i.damage?.let { para(card, "Damage: $it", 13f, Ui.TEXT_DIM, 6) }
        i.channel?.let { para(card, it, 13f, Ui.TEXT_DIM, 6) }
        return card
    }

    private fun para(into: LinearLayout, s: String, size: Float, color: Int, top: Int, bold: Boolean = false) {
        if (s.isNotBlank()) into.addView(Ui.text(ctx, s, size, color, bold), Ui.matchWidth(Ui.dp(ctx, top)))
    }

    // --- The spell screen: spell groups above, the focused group's spells below --------

    /** One spell of a group picked version by version (a Spontaneous or a Prepared Caster's). */
    class Spell(val name: String, val tier: Int?, val detail: String, val on: Boolean,
                val enabled: Boolean,
                /** Learned later: the class level it opens at. */
                val unlock: Int? = null,
                val onTap: () -> Unit)

    /**
     * A spell group (a series). [spells] are its versions the class picks one by
     * one; null when the group is one pick (a Divine Caster's series, a
     * Bloodrager's spell): every version is then fetched and shown, and tapping any of them
     * calls [onTap], [on] and [enabled] being the group's.
     */
    class Group(val key: String, val label: String, val tier: Int?, val picked: Boolean,
                val spells: List<Spell>? = null, val on: Boolean = false, val enabled: Boolean = true,
                /** Nothing of it can be learned yet: the class level it opens at (its tile shows faded). */
                val unlock: Int? = null,
                val onTap: () -> Unit = {})

    private var groupFocus: String? = null
    private var groupY = 0
    private var spellsY = 0
    private var spellsOf: String? = null
    /** What the last [groups] drew, for the School pop-up to redraw from. */
    private var lastSchools: List<Pair<String?, List<Pair<String?, List<Group>>>>> = emptyList()

    /**
     * docs/project/player_creation.md → Spells: [head], then each School on a
     * row of its own in a box that scrolls (a tap on a group only changes the
     * group in view; on a School or Subschool, opens it larger), then every
     * spell of that group with its description; tapping one picks by the class's rule.
     */
    fun groups(head: List<View>, groups: List<Group>, atLevel: Int): View {
        val bySchool = bySchool(groups)
        lastSchools = bySchool
        val ordered = bySchool.flatMap { (_, subs) -> subs.flatMap { it.second } }
        val focus = ordered.find { it.key == groupFocus } ?: ordered.firstOrNull { it.picked } ?: ordered.firstOrNull()
        groupFocus = focus?.key
        if (spellsOf != groupFocus) { spellsOf = groupFocus; spellsY = 0 }
        val col = Ui.vertical(ctx, 12).apply { setPadding(paddingLeft, paddingTop, paddingRight, Ui.dp(ctx, 66)) }
        head.forEach { col.addView(it, Ui.matchWidth()) }
        val gap = Ui.dp(ctx, 6)
        val rows = Ui.vertical(ctx).apply { setPadding(gap, gap, gap, gap) }
        bySchool.forEachIndexed { i, (school, subs) -> rows.addView(schoolRow(school, subs, big = false), Ui.matchWidth(if (i == 0) 0 else gap)) }
        val box = InnerScroll(ctx) { groupY = it }.apply { addView(rows) }
        box.restore(groupY)
        col.addView(Ui.card(ctx).apply {
            setPadding(0, 0, 0, 0)
            addView(box, LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.MATCH_PARENT))
        }, LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, 0, 1f).apply { topMargin = Ui.dp(ctx, 8) })
        val list = Ui.vertical(ctx)
        focus?.let { spellCards(it, atLevel).forEachIndexed { i, c -> list.addView(c, Ui.matchWidth(if (i == 0) 0 else Ui.dp(ctx, 8))) } }
        // One height whatever the group in view holds, so the groups above never jump.
        val below = InnerScroll(ctx) { spellsY = it }.apply { addView(list) }
        below.restore(spellsY)
        col.addView(below, LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT,
            (ctx.resources.displayMetrics.heightPixels * SPELLS_MAX).toInt()).apply { topMargin = Ui.dp(ctx, 8) })
        fillPopup()
        return col
    }

    /**
     * A School's row: its groups with no Subschool, then its Subschools' boxes
     * packed side by side, each as wide as its groups and at least [MIN_BOX]
     * cells. One that doesn't fit, with [MIN_BOX] or more cells left on the row,
     * wraps: its name, text and first groups in those cells, the rest across
     * the whole row below (an L-shaped box). With fewer left it starts the next row, and the
     * last box of a row stretches to fill it. With no School, the groups unboxed.
     */
    private fun schoolRow(school: String?, subs: List<Pair<String?, List<Group>>>, big: Boolean): View {
        val cols = if (big) POPUP_COLUMNS else COLUMNS
        val gap = Ui.dp(ctx, if (big) 10 else 6)
        val loose = subs.filter { it.first == null }.flatMap { it.second }
        val boxed = subs.filter { it.first != null }
        val spans = boxSpans(loose.size, boxed.map { it.second.size }, cols)
        val flow = SpanFlow(ctx, cols, gap)
        loose.forEach { flow.addView(groupTile(it, big), SpanFlow.Params(1)) }
        boxed.forEachIndexed { i, (sub, list) ->
            val (span, wrap) = spans[i]
            fun tiles(n: Int, gs: List<Group>) = SpanFlow(ctx, n, gap).apply { gs.forEach { addView(groupTile(it, big), SpanFlow.Params(1)) } }
            val box: View = if (wrap) {
                WrapBox(ctx, boxTitle(Ui.vertical(ctx), sub!!, false, big), tiles(span, list.take(span)), tiles(cols, list.drop(span)), gap).apply {
                    if (!big && school != null) { isClickable = true; setOnClickListener { openPopup(school, sub) } }
                }
            } else {
                schoolBox(sub!!, false, big).apply {
                    addView(tiles(span, list), Ui.matchWidth(Ui.dp(ctx, 2)))
                    if (!big && school != null) Ui.makeTappable(this, ctx) { openPopup(school, sub) }
                }
            }
            flow.addView(box, SpanFlow.Params(span, wrap))
        }
        if (school == null) return flow
        return schoolBox(school, true, big).apply {
            addView(flow, Ui.matchWidth(Ui.dp(ctx, 2)))
            if (!big) Ui.makeTappable(this, ctx) { openPopup(school, null) }
        }
    }

    /**
     * Each Subschool box's width in cells and whether it wraps, of [sizes]
     * groups each, after [loose] lone tiles, in rows of [cols] (see [schoolRow]).
     */
    private fun boxSpans(loose: Int, sizes: List<Int>, cols: Int): List<Pair<Int, Boolean>> {
        val spans = MutableList(sizes.size) { 1 to false }
        var col = loose % cols
        var last = -1
        fun stretch() { if (last >= 0) spans[last] = (spans[last].first + cols - col) to false }
        sizes.forEachIndexed { i, n ->
            val want = n.coerceIn(MIN_BOX, cols)
            val free = cols - col
            if (want > free) {
                if (free >= MIN_BOX) { spans[i] = free to true; col = 0; last = -1; return@forEachIndexed }
                stretch(); col = 0; last = -1
            }
            spans[i] = widened(want, col, sizes.getOrNull(i + 1)?.coerceIn(MIN_BOX, cols), sizes.getOrNull(i + 2) != null, cols) to false
            col += spans[i].first
            last = i
            if (col == cols) { col = 0; last = -1 }
        }
        stretch()
        return spans
    }

    /**
     * A box narrower than [EVEN_BOX] takes [EVEN_BOX] cells when the next box,
     * of [EVEN_BOX] or fewer, would otherwise end the row stretched and still
     * fits beside it: the two share the row more evenly (author, 2026-12-29).
     * [more]: another box follows the next one.
     */
    private fun widened(want: Int, col: Int, next: Int?, more: Boolean, cols: Int): Int {
        if (want >= EVEN_BOX || next == null || next > EVEN_BOX) return want
        val rest = cols - col - want - next
        val endsRow = rest > 0 && (!more || rest < MIN_BOX)
        return if (endsRow && cols - col - EVEN_BOX - next >= 0) EVEN_BOX else want
    }

    /**
     * The groups by School A–Z, and in each the ones with no Subschool first, then
     * each Subschool A–Z; A–Z by name within. A group with no School comes last, unboxed.
     */
    private fun bySchool(groups: List<Group>): List<Pair<String?, List<Pair<String?, List<Group>>>>> {
        val map = schools()
        fun of(g: Group) = map?.optJSONObject(g.key) ?: map?.optJSONObject(g.label)
        return groups.groupBy { of(it)?.optString("school")?.takeIf { s -> s.isNotEmpty() } }
            .toList().sortedWith(compareBy({ it.first == null }, { it.first }))
            .map { (school, list) ->
                school to list.groupBy { of(it)?.optString("subschool")?.takeIf { s -> s.isNotEmpty() } }
                    .toList().sortedWith(compareBy({ it.first != null }, { it.first }))
                    .map { (sub, gs) -> sub to gs.sortedBy { it.label.lowercase() } }
            }
    }

    /**
     * A framed box named in bold type, gold for a School and lighter for a
     * Subschool, with what it covers under the name.
     */
    private fun schoolBox(name: String, school: Boolean, big: Boolean): LinearLayout = boxTitle(Ui.vertical(ctx).apply {
        setPadding(Ui.dp(ctx, 4), Ui.dp(ctx, 2), Ui.dp(ctx, 4), Ui.dp(ctx, 4))
        background = if (school) Ui.rounded(Ui.SURFACE, Ui.dpf(ctx, 8f), Ui.GOLD, Ui.dp(ctx, 2))
                     else Ui.rounded(0, Ui.dpf(ctx, 8f), Ui.TEXT_DIM, Ui.dp(ctx, 1))
    }, name, school, big)

    /** Adds a School's or Subschool's name, and what it covers, to [into]. */
    private fun boxTitle(into: LinearLayout, name: String, school: Boolean, big: Boolean): LinearLayout = into.apply {
        val k = if (big) BIG else 1f
        addView(Ui.text(ctx, name, (if (school) 13f else 12f) * k, if (school) Ui.GOLD else CreationScreen.HIGHLIGHT, bold = true)
            .apply { setPadding(Ui.dp(ctx, 4), 0, 0, 0) }, Ui.matchWidth())
        schoolTexts()?.optString(name)?.takeIf { it.isNotBlank() }?.let { text ->
            addView(Ui.text(ctx, text, 11f * k, Ui.TEXT_DIM).apply { setPadding(Ui.dp(ctx, 4), 0, Ui.dp(ctx, 2), 0) }, Ui.matchWidth())
        }
    }

    // --- The School pop-up: one School, or one of its Subschools, larger --------

    private var popup: Dialog? = null
    private var popupRoot: LinearLayout? = null
    private var popupScroll: InnerScroll? = null
    /** The School and the Subschool (null: the whole School) open in the pop-up. */
    private var popupOf: Pair<String, String?>? = null
    private var popupY = 0

    private fun openPopup(school: String, sub: String?) {
        val (dialog, root) = Popup.shell(ctx)
        popup = dialog; popupRoot = root; popupOf = school to sub; popupY = 0
        popupScroll = InnerScroll(ctx) { popupY = it }.apply { addView(root) }.capTo(Popup.SHARE)
        dialog.setCanceledOnTouchOutside(true)
        dialog.setOnDismissListener { forgetPopup() }
        fillPopup()
        Popup.present(ctx, dialog, popupScroll!!)
    }

    private fun forgetPopup() { popup = null; popupRoot = null; popupScroll = null; popupOf = null }

    private fun closePopup() { popup?.dismiss(); forgetPopup() }

    /** The open pop-up, drawn again from the last [groups]. */
    private fun fillPopup() {
        val root = popupRoot ?: return
        val (school, sub) = popupOf ?: return
        val subs = lastSchools.find { it.first == school }?.second ?: run { closePopup(); return }
        val shown = if (sub == null) subs else subs.filter { it.first == sub }
        root.removeAllViews()
        root.addView(schoolRow(school, shown, big = true), Ui.matchWidth())
        root.addView(Button(ctx).apply { text = "Close"; setOnClickListener { closePopup() } },
            Ui.wrap(Ui.dp(ctx, 12)).apply { gravity = Gravity.END })
        popupScroll?.restore(popupY)
    }

    /** Lays its children left to right in [columns] equal cells, wrapping to a new row; each spans its [Params.span]. */
    private class SpanFlow(ctx: Context, private val columns: Int, private val gap: Int) : ViewGroup(ctx) {
        /** [wrap]: a [WrapBox] that starts in the row's last [span] cells and takes the whole rows below. */
        class Params(val span: Int, val wrap: Boolean = false) : ViewGroup.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT)

        private val spots = mutableListOf<Pair<Int, Int>>()

        override fun onMeasure(widthMeasureSpec: Int, heightMeasureSpec: Int) {
            val width = View.MeasureSpec.getSize(widthMeasureSpec)
            val cell = (width - paddingLeft - paddingRight - gap * (columns - 1)).toFloat() / columns
            spots.clear()
            var col = 0
            var y = paddingTop
            var rowH = 0
            for (i in 0 until childCount) {
                val c = getChildAt(i)
                val p = c.layoutParams as? Params
                if (p?.wrap == true && c is WrapBox) {
                    if (col == 0) rowH = 0
                    c.notch((col * (cell + gap)).toInt(), rowH)
                    c.measure(View.MeasureSpec.makeMeasureSpec(width - paddingLeft - paddingRight, View.MeasureSpec.EXACTLY),
                        View.MeasureSpec.makeMeasureSpec(0, View.MeasureSpec.UNSPECIFIED))
                    spots.add(paddingLeft to y)
                    rowH = c.measuredHeight
                    col = columns
                    continue
                }
                val span = (p?.span ?: 1).coerceIn(1, columns)
                if (col + span > columns) { col = 0; y += rowH + gap; rowH = 0 }
                val w = (cell * span + gap * (span - 1)).toInt()
                c.measure(View.MeasureSpec.makeMeasureSpec(w, View.MeasureSpec.EXACTLY),
                    View.MeasureSpec.makeMeasureSpec(0, View.MeasureSpec.UNSPECIFIED))
                spots.add(paddingLeft + (col * (cell + gap)).toInt() to y)
                rowH = maxOf(rowH, c.measuredHeight)
                col += span
            }
            setMeasuredDimension(width, y + rowH + paddingBottom)
        }

        override fun onLayout(changed: Boolean, l: Int, t: Int, r: Int, b: Int) {
            for (i in 0 until childCount) {
                val c = getChildAt(i)
                val (x, y) = spots.getOrNull(i) ?: continue
                c.layout(x, y, x + c.measuredWidth, y + c.measuredHeight)
            }
        }
    }

    /**
     * A Subschool box that wraps: [title] and the [top] groups in the row's last
     * cells, beside its earlier boxes (the notch, [notch]), and the [bottom]
     * groups across the whole width below, framed as one L-shaped outline.
     * Taps in the notch go to the boxes there.
     */
    private class WrapBox(ctx: Context, private val title: View, private val top: View, private val bottom: View,
                          private val gap: Int) : ViewGroup(ctx) {
        private var indent = 0
        private var notchH = 0
        private var bodyTop = 0
        private val pad = Ui.dp(ctx, 4)
        private val stroke = Ui.dp(ctx, 1)
        private val paint = android.graphics.Paint(android.graphics.Paint.ANTI_ALIAS_FLAG).apply {
            style = android.graphics.Paint.Style.STROKE
            strokeWidth = stroke.toFloat()
            color = Ui.TEXT_DIM
            pathEffect = android.graphics.CornerPathEffect(Ui.dpf(ctx, 8f))
        }

        init {
            setWillNotDraw(false)
            addView(title)
            addView(top)
            addView(bottom)
        }

        fun notch(indentPx: Int, heightPx: Int) { indent = indentPx; notchH = heightPx }

        override fun onMeasure(widthMeasureSpec: Int, heightMeasureSpec: Int) {
            val w = View.MeasureSpec.getSize(widthMeasureSpec)
            val free = View.MeasureSpec.makeMeasureSpec(0, View.MeasureSpec.UNSPECIFIED)
            val side = View.MeasureSpec.makeMeasureSpec(w - indent - pad * 2, View.MeasureSpec.EXACTLY)
            title.measure(side, free)
            top.measure(side, free)
            bottom.measure(View.MeasureSpec.makeMeasureSpec(w - pad * 2, View.MeasureSpec.EXACTLY), free)
            val topH = maxOf(notchH, title.measuredHeight + top.measuredHeight + pad * 2)
            bodyTop = if (indent > 0) topH + gap else topH
            setMeasuredDimension(w, bodyTop + bottom.measuredHeight + pad * 2)
        }

        override fun onLayout(changed: Boolean, l: Int, t: Int, r: Int, b: Int) {
            title.layout(indent + pad, pad, indent + pad + title.measuredWidth, pad + title.measuredHeight)
            val ty = pad + title.measuredHeight
            top.layout(indent + pad, ty, indent + pad + top.measuredWidth, ty + top.measuredHeight)
            val by = bodyTop + pad
            bottom.layout(pad, by, pad + bottom.measuredWidth, by + bottom.measuredHeight)
        }

        override fun onDraw(canvas: android.graphics.Canvas) {
            val h = stroke / 2f
            val path = android.graphics.Path().apply {
                moveTo(indent + h, h)
                lineTo(width - h, h)
                lineTo(width - h, height - h)
                lineTo(h, height - h)
                lineTo(h, bodyTop.toFloat())
                lineTo(indent + h, bodyTop.toFloat())
                close()
            }
            canvas.drawPath(path, paint)
        }

        override fun dispatchTouchEvent(ev: android.view.MotionEvent): Boolean {
            if (ev.actionMasked == android.view.MotionEvent.ACTION_DOWN && ev.x < indent && ev.y < bodyTop) return false
            return super.dispatchTouchEvent(ev)
        }
    }

    /** A group's tile: gold-framed once any of it is picked, shaded while in view; a tap puts it in view (and closes the pop-up). */
    private fun groupTile(g: Group, big: Boolean): View {
        val k = if (big) BIG else 1f
        val focused = g.key == groupFocus
        val tile = Ui.vertical(ctx).apply {
            gravity = Gravity.CENTER_HORIZONTAL
            setPadding(Ui.dp(ctx, 4), Ui.dp(ctx, 6), Ui.dp(ctx, 4), Ui.dp(ctx, 6))
            background = Ui.rounded(if (focused) Ui.SURFACE_HI else 0, Ui.dpf(ctx, 8f),
                if (g.picked) Ui.GOLD else if (focused) Ui.TEXT_FAINT else null, Ui.dp(ctx, if (g.picked) 2 else 1))
            if (g.unlock != null && !g.picked) alpha = 0.5f
        }
        val iconPx = Ui.dp(ctx, (56 * k).toInt())
        val icon = icons()?.let { i -> i.optString(g.label).ifEmpty { g.spells?.firstOrNull()?.let { i.optString(it.name) }.orEmpty() } }
        icon?.takeIf { it.isNotEmpty() }?.let { tile.addView(remoteImage(ctx, it), LinearLayout.LayoutParams(iconPx, iconPx)) }
        tile.addView(Ui.text(ctx, g.label, 14f * k, g.tier?.let { Ui.tierColor(it) } ?: Ui.TEXT, bold = g.picked).apply {
            gravity = Gravity.CENTER
        }, Ui.matchWidth(Ui.dp(ctx, 4)))
        val count = g.spells?.count { it.on } ?: 0
        // Kept, unseen, at 0 so every tile is as tall as a picked one.
        tile.addView(Ui.text(ctx, "$count picked", 11f * k, Ui.TEXT_FAINT).apply {
            gravity = Gravity.CENTER
            if (count == 0) visibility = View.INVISIBLE
        }, Ui.matchWidth())
        Ui.makeTappable(tile, ctx) { if (big) closePopup(); groupFocus = g.key; redraw() }
        return tile
    }

    /**
     * Every spell of [g], lowest Tier first, each with its description; above
     * them, every condition any version inflicts, defined once (author, 2026-12-29).
     */
    private fun spellCards(g: Group, atLevel: Int): List<View> {
        val fetchName = g.spells?.firstOrNull()?.name ?: g.label
        fetch(fetchName, allVersions = true)
        val known = versions[fetchName]
        val head = listOfNotNull(ritualNote(known.orEmpty()), notesCard(talents(listOf(g.label, fetchName) + known.orEmpty().map { it.name }) +
            known.orEmpty().flatMap { it.conditions }))
        if (g.spells == null) {
            known ?: return listOf(Ui.text(ctx, "Loading…", 14f, Ui.TEXT_FAINT))
            return head + known.map { v -> spellCard(v.name, v.tierMin, "", v, g.on, g.enabled && g.unlock == null, atLevel, g.onTap, g.unlock) }
        }
        return head + g.spells.sortedBy { it.tier ?: 0 }.map { s ->
            spellCard(s.name, s.tier, s.detail, known?.find { it.name == s.name }, s.on, s.enabled, atLevel, s.onTap, s.unlock)
        }
    }

    /** The Class's talents that change the series any of [names] belongs to (Mage Hand Legerdemain). */
    private fun talents(names: List<String>): List<Pair<String, String>> {
        val all = spellTalents() ?: return emptyList()
        return names.distinct().flatMap { n ->
            all.optJSONArray(n)?.let { a -> (0 until a.length()).mapNotNull { a.optJSONObject(it) } }.orEmpty()
                .map { it.optString("name") to it.optString("description") }
        }
    }

    /** Talents, then conditions, each defined once in the order first named; null when none. */
    private fun notesCard(all: List<Pair<String, String>>): View? {
        val conditions = all.distinctBy { it.first }.takeIf { it.isNotEmpty() } ?: return null
        return Ui.vertical(ctx).apply {
            setPadding(Ui.dp(ctx, 12), Ui.dp(ctx, 8), Ui.dp(ctx, 12), Ui.dp(ctx, 8))
            background = Ui.rounded(0, Ui.dpf(ctx, 8f), Ui.TEXT_FAINT, Ui.dp(ctx, 1))
            conditions.forEachIndexed { i, (name, text) ->
                val line = SpannableStringBuilder(name)
                line.setSpan(ForegroundColorSpan(CreationScreen.HIGHLIGHT), 0, line.length, 0)
                line.setSpan(android.text.style.StyleSpan(android.graphics.Typeface.BOLD), 0, line.length, 0)
                line.append("  ").append(text)
                colorLightLevels(line)
                addView(Ui.text(ctx, line, 13f, Ui.TEXT_DIM), Ui.matchWidth(if (i == 0) 0 else Ui.dp(ctx, 4)))
            }
        }
    }

    /** Each Light Level that starts a line ("Dim: …"), bold in its own colour. */
    private fun colorLightLevels(line: SpannableStringBuilder) {
        for ((level, color) in Ui.LIGHT_LEVEL_COLORS) {
            val at = line.indexOf("\n$level:").takeIf { it >= 0 } ?: continue
            val end = at + level.length + 2
            line.setSpan(ForegroundColorSpan(color), at + 1, end, 0)
            line.setSpan(android.text.style.StyleSpan(android.graphics.Typeface.BOLD), at + 1, end, 0)
        }
    }

    private fun spellCard(name: String, tier: Int?, detail: String, i: SpellInfo?, on: Boolean, enabled: Boolean,
                          atLevel: Int, onTap: () -> Unit, unlock: Int? = null): View {
        val card = Ui.vertical(ctx).apply {
            setPadding(Ui.dp(ctx, 12), Ui.dp(ctx, 10), Ui.dp(ctx, 12), Ui.dp(ctx, 10))
            background = if (on) Ui.rounded(Ui.SURFACE_HI, Ui.dpf(ctx, 8f), Ui.GOLD, Ui.dp(ctx, 2))
                         else Ui.rounded(Ui.SURFACE, Ui.dpf(ctx, 8f))
            if (!enabled && !on) alpha = 0.5f
        }
        val line = SpannableStringBuilder(name)
        line.setSpan(ForegroundColorSpan(tier?.let { Ui.tierColor(it) } ?: Ui.TEXT), 0, line.length, 0)
        (unlock?.let { "(Unlocked ${className() ?: "Class"} Level $it)" } ?: unlockNote(tier, atLevel))?.let { note ->
            val start = line.length
            line.append("  $note")
            line.setSpan(ForegroundColorSpan(Ui.TEXT_FAINT), start, line.length, 0)
        }
        card.addView(Ui.text(ctx, line, 15f, Ui.TEXT, bold = true), Ui.matchWidth())
        para(card, detail, 13f, Ui.TEXT_FAINT, 2)
        if (i != null) {
            para(card, facts(i, full = false), 13f, CreationScreen.HIGHLIGHT, 2)
            castingSkill()?.takeIf { e -> i.skills.isNotEmpty() && i.skills.none { skillMatches(it, e) } }
                ?.let { para(card, "Cast with ${i.skills.joinToString(" or ")}", 13f, Ui.AMBER, 2, bold = true) }
            i.description?.let { para(card, it, 14f, Ui.TEXT_DIM, 4) }
        }
        if (enabled || on) Ui.makeTappable(card, ctx, onTap)
        return card
    }

    /**
     * Once, above the group: that the character can already cast versions of
     * [all] as a ritual, named only when it is just one (a minute or longer to cast, a Skill it holds Ritual
     * Casting for, a Tier no higher than its own); null when none.
     */
    private fun ritualNote(all: List<SpellInfo>): View? {
        val tier = ritualTier() ?: return null
        val can = all.filter { LONG_CAST.containsMatchIn(it.activation) && canRitual(it) && (it.tierMin ?: 0) <= tier }
            .takeIf { it.isNotEmpty() } ?: return null
        val (spells, them) = can.singleOrNull()?.let { it.name to "it" } ?: ("these spells" to "them")
        val skills = can.flatMap { it.skills }.distinct().joinToString(" or ")
        return Ui.text(ctx, "You can already cast $spells using a ritual, with $skills. " +
            "Choosing $them will allow you to cast $them without spending gold", 14f, Ui.RED, bold = true)
    }

    /** Whether the character holds Ritual Casting for a Skill [i] lists. */
    private fun canRitual(i: SpellInfo): Boolean = ritualSkills().any { r -> i.skills.any { s -> skillMatches(s, r) } }

    /** [a] and [b] name one Skill, or one is a Set Skill and the other its subject ("Perform", "Perform (Sing)", "Perform Sing"). */
    private fun skillMatches(a: String, b: String): Boolean =
        a == b || a.startsWith("$b ") || b.startsWith("$a ")

    companion object {
        /** A casting time of a minute or longer: with Ritual Casting, it can already be cast as a Ritual. */
        val LONG_CAST = Regex("(?i)minute|hour")
        const val COLUMNS = 6
        /** The spells of the group in view: always this share of the screen, leaving the rest to the groups. */
        const val SPELLS_MAX = 0.4f
        /** The School pop-up: its columns, and how much larger its type and icons are. */
        const val POPUP_COLUMNS = 3
        /** A Subschool box is never narrower than this, even with one group (author, 2026-12-28). */
        const val MIN_BOX = 2
        const val EVEN_BOX = 3
        const val BIG = 1.4f
    }
}
