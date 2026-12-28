package com.dividetask.crimsonsteel.ui

import android.content.Context
import android.text.SpannableStringBuilder
import android.text.style.ForegroundColorSpan
import android.view.Gravity
import android.view.View
import android.view.ViewGroup
import android.widget.LinearLayout
import android.widget.TextView
import com.dividetask.crimsonsteel.data.SpellInfo
import com.dividetask.crimsonsteel.net.Session
import org.json.JSONArray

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

    /**
     * docs/project/player_creation.md → Spells: [head], then the groups as tiles
     * in a box that scrolls (a tap only changes the group in view), then every
     * spell of that group with its description; tapping one picks by the class's rule.
     */
    fun groups(head: List<View>, groups: List<Group>, atLevel: Int): View {
        val bySchool = bySchool(groups)
        val ordered = bySchool.flatMap { (_, subs) -> subs.flatMap { it.second } }
        val focus = ordered.find { it.key == groupFocus } ?: ordered.firstOrNull { it.picked } ?: ordered.firstOrNull()
        groupFocus = focus?.key
        if (spellsOf != groupFocus) { spellsOf = groupFocus; spellsY = 0 }
        val col = Ui.vertical(ctx, 12).apply { setPadding(paddingLeft, paddingTop, paddingRight, Ui.dp(ctx, 66)) }
        head.forEach { col.addView(it, Ui.matchWidth()) }
        val gap = Ui.dp(ctx, 6)
        fun tile(g: Group): Pair<View, Int> = groupTile(g, g.key == groupFocus) { groupFocus = g.key; redraw() } to 1
        // A box spans as many cells as it holds, up to a row, so the next one packs in beside it.
        fun box(name: String, school: Boolean, items: List<Pair<View, Int>>): Pair<View, Int> {
            val span = items.sumOf { it.second }.coerceIn(1, COLUMNS)
            val flow = SpanFlow(ctx, span, gap).apply { items.forEach { (v, n) -> addView(v, SpanFlow.Params(minOf(n, span))) } }
            return schoolBox(name, school).apply { addView(flow, Ui.matchWidth(Ui.dp(ctx, 2))) } to span
        }
        val boxes = SpanFlow(ctx, COLUMNS, gap).apply { setPadding(gap, gap, gap, gap) }
        for ((school, subs) in bySchool) {
            val items = subs.flatMap { (sub, list) ->
                if (sub == null) list.map { tile(it) } else listOf(box(sub, false, list.map { tile(it) }))
            }
            if (school == null) items.forEach { (v, n) -> boxes.addView(v, SpanFlow.Params(n)) }
            else box(school, true, items).let { (v, n) -> boxes.addView(v, SpanFlow.Params(n)) }
        }
        val box = InnerScroll(ctx) { groupY = it }.apply { addView(boxes) }
        box.restore(groupY)
        col.addView(Ui.card(ctx).apply {
            setPadding(0, 0, 0, 0)
            addView(box, LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.MATCH_PARENT))
        }, LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, 0, 1f).apply { topMargin = Ui.dp(ctx, 8) })
        val list = Ui.vertical(ctx)
        focus?.let { spellCards(it, atLevel).forEachIndexed { i, c -> list.addView(c, Ui.matchWidth(if (i == 0) 0 else Ui.dp(ctx, 8))) } }
        // As tall as the spells need, so the groups above take the rest.
        val below = InnerScroll(ctx) { spellsY = it }.apply { addView(list) }.capTo(SPELLS_MAX)
        below.restore(spellsY)
        col.addView(below, LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT)
            .apply { topMargin = Ui.dp(ctx, 8) })
        return col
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

    /** A framed box named in small bold type: gold for a School, lighter for a Subschool. */
    private fun schoolBox(name: String, school: Boolean): LinearLayout = Ui.vertical(ctx).apply {
        setPadding(Ui.dp(ctx, 4), Ui.dp(ctx, 2), Ui.dp(ctx, 4), Ui.dp(ctx, 4))
        background = if (school) Ui.rounded(Ui.SURFACE, Ui.dpf(ctx, 8f), Ui.GOLD, Ui.dp(ctx, 2))
                     else Ui.rounded(0, Ui.dpf(ctx, 8f), Ui.TEXT_DIM, Ui.dp(ctx, 1))
        addView(Ui.text(ctx, name, if (school) 13f else 12f, if (school) Ui.GOLD else CreationScreen.HIGHLIGHT, bold = true)
            .apply { setPadding(Ui.dp(ctx, 4), 0, 0, 0) }, Ui.matchWidth())
    }

    /** Lays its children left to right in [columns] equal cells, wrapping to a new row; each spans its [Params.span]. */
    private class SpanFlow(ctx: Context, private val columns: Int, private val gap: Int) : ViewGroup(ctx) {
        class Params(val span: Int) : ViewGroup.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT)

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
                val span = ((c.layoutParams as? Params)?.span ?: 1).coerceIn(1, columns)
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

    /** A group's tile: gold-framed once any of it is picked, shaded while in view. */
    private fun groupTile(g: Group, focused: Boolean, onTap: () -> Unit): View {
        val tile = Ui.vertical(ctx).apply {
            gravity = Gravity.CENTER_HORIZONTAL
            setPadding(Ui.dp(ctx, 4), Ui.dp(ctx, 6), Ui.dp(ctx, 4), Ui.dp(ctx, 6))
            background = Ui.rounded(if (focused) Ui.SURFACE_HI else 0, Ui.dpf(ctx, 8f),
                if (g.picked) Ui.GOLD else if (focused) Ui.TEXT_FAINT else null, Ui.dp(ctx, if (g.picked) 2 else 1))
            if (g.unlock != null && !g.picked) alpha = 0.5f
        }
        val icon = icons()?.let { i -> i.optString(g.label).ifEmpty { g.spells?.firstOrNull()?.let { i.optString(it.name) }.orEmpty() } }
        icon?.takeIf { it.isNotEmpty() }?.let { tile.addView(remoteImage(ctx, it), LinearLayout.LayoutParams(Ui.dp(ctx, 56), Ui.dp(ctx, 56))) }
        tile.addView(Ui.text(ctx, g.label, 14f, g.tier?.let { Ui.tierColor(it) } ?: Ui.TEXT, bold = g.picked).apply {
            gravity = Gravity.CENTER
        }, Ui.matchWidth(Ui.dp(ctx, 4)))
        val count = g.spells?.count { it.on } ?: 0
        if (count > 0) tile.addView(Ui.text(ctx, "$count picked", 11f, Ui.TEXT_FAINT).apply { gravity = Gravity.CENTER }, Ui.matchWidth())
        Ui.makeTappable(tile, ctx, onTap)
        return tile
    }

    /** Every spell of [g], lowest Tier first, each with its description. */
    private fun spellCards(g: Group, atLevel: Int): List<View> {
        val fetchName = g.spells?.firstOrNull()?.name ?: g.label
        fetch(fetchName, allVersions = true)
        val known = versions[fetchName]
        if (g.spells == null) {
            known ?: return listOf(Ui.text(ctx, "Loading…", 14f, Ui.TEXT_FAINT))
            return listOfNotNull(schoolCard(known)) +
                known.map { v -> spellCard(v.name, v.tierMin, "", v, g.on, g.enabled && g.unlock == null, atLevel, g.onTap, g.unlock) }
        }
        return listOfNotNull(known?.let { schoolCard(it) }) + g.spells.sortedBy { it.tier ?: 0 }.map { s ->
            spellCard(s.name, s.tier, s.detail, known?.find { it.name == s.name }, s.on, s.enabled, atLevel, s.onTap, s.unlock)
        }
    }

    /** The group's School and Subschool, each with what it is. */
    private fun schoolCard(known: List<SpellInfo>): View? {
        val schools = known.firstOrNull()?.schools?.takeIf { it.isNotEmpty() } ?: return null
        val col = Ui.vertical(ctx).apply { setPadding(Ui.dp(ctx, 12), Ui.dp(ctx, 4), Ui.dp(ctx, 12), Ui.dp(ctx, 2)) }
        for ((name, text) in schools) {
            val line = SpannableStringBuilder("$name:")
            line.setSpan(ForegroundColorSpan(CreationScreen.HIGHLIGHT), 0, line.length, 0)
            line.setSpan(android.text.style.StyleSpan(android.graphics.Typeface.BOLD), 0, line.length, 0)
            if (text.isNotBlank()) line.append("  $text")
            col.addView(Ui.text(ctx, line, 14f, Ui.TEXT_DIM), Ui.matchWidth(Ui.dp(ctx, 2)))
        }
        return col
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
            if (LONG_CAST.containsMatchIn(i.activation)) para(card, RITUAL_NOTE, 14f, Ui.RED, 6, bold = true)
            i.description?.let { para(card, it, 14f, Ui.TEXT_DIM, 4) }
        }
        if (enabled || on) Ui.makeTappable(card, ctx, onTap)
        return card
    }

    companion object {
        /** A casting time of a minute or longer: it can already be cast as a Ritual. */
        val LONG_CAST = Regex("(?i)minute|hour")
        const val RITUAL_NOTE = "You can already cast this spell using a ritual. " +
            "Choosing this spell will allow you to cast it without spending gold"
        const val COLUMNS = 4
        /** The spells of the group in view: at most this share of the screen, leaving the rest to the groups. */
        const val SPELLS_MAX = 0.25f
    }
}
