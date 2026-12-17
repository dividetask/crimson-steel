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
 * The spell screen, for New Character and for every level-up that picks or
 * buys spells (docs/project/player_creation.md → Spells): the spells in
 * columns, in a box that scrolls, and the description of the spell in view
 * fixed below it, so it is always in sight.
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
) {
    /** Fetched once per spell, from the Compendium's spell popup. */
    private val info = mutableMapOf<String, SpellInfo?>()
    /** A Cleric's series, every version: it knows each (deities.yaml → Cleric domain rules). */
    private val versions = mutableMapOf<String, List<SpellInfo>>()
    private var listY = 0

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

    /**
     * [head] at the top, [cells] in [columns] columns read top to bottom in a box
     * that scrolls on its own, and [description] fixed below it. Room is left at
     * the bottom for the floating Back and Next.
     */
    fun layout(head: List<View>, cells: List<View>, columns: Int, description: View?): View {
        val col = Ui.vertical(ctx, 12).apply { setPadding(paddingLeft, paddingTop, paddingRight, Ui.dp(ctx, 66)) }
        head.forEach { col.addView(it, Ui.matchWidth()) }
        val list = InnerScroll(ctx) { listY = it }.apply { addView(grid(cells, columns)) }
        list.post { list.scrollTo(0, listY) }
        col.addView(Ui.card(ctx).apply {
            setPadding(0, 0, 0, 0)
            addView(list, LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.MATCH_PARENT))
        }, LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, 0, 1.3f).apply { topMargin = Ui.dp(ctx, 8) })
        val below = InnerScroll(ctx) {}.apply { description?.let { addView(it) } }
        col.addView(below, LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, 0, 1f).apply { topMargin = Ui.dp(ctx, 8) })
        return col
    }

    /** Tiles [n] to a row, left to right; a header ([header]) runs the full width and starts a new row. */
    fun grid(cells: List<View>, n: Int): View {
        val col = Ui.vertical(ctx).apply { setPadding(0, Ui.dp(ctx, 4), 0, Ui.dp(ctx, 4)) }
        val run = mutableListOf<View>()
        fun flush() {
            for (chunk in run.chunked(n)) {
                val row = Ui.horizontal(ctx).apply { isBaselineAligned = false }
                chunk.forEach { row.addView(it, LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f)) }
                repeat(n - chunk.size) { row.addView(View(ctx), Ui.weighted()) }
                col.addView(row, Ui.matchWidth())
            }
            run.clear()
        }
        for (c in cells) if (c.tag == HEADER) { flush(); col.addView(c, Ui.matchWidth()) } else run += c
        flush()
        return col
    }

    fun counter(text: String, left: Int): TextView =
        Ui.text(ctx, text, 15f, if (left < 0) Ui.AMBER else if (left == 0) Ui.TEXT_DIM else Ui.GOLD, bold = true)

    fun header(text: String): View = Ui.sectionHeader(ctx, text).apply { tag = HEADER }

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

    private fun facts(i: SpellInfo, withTier: Boolean): String = listOfNotNull(
        i.tier?.takeIf { withTier }?.let { "Tier $it" }, i.school, "Range ${i.range}",
        "Duration ${i.duration}", i.activation, i.save.takeIf { it != "—" }?.let { "Save $it" },
    ).joinToString(" · ")

    /** The spell's description; for a series, every version, lowest Tier first. */
    fun card(name: String, allVersions: Boolean, atLevel: Int = 1): View {
        val card = Ui.card(ctx)
        val title = Ui.text(ctx, name, 17f, Ui.TEXT, bold = true)
        card.addView(title)
        fun para(s: String, size: Float, color: Int, top: Int, bold: Boolean = false) {
            if (s.isNotBlank()) card.addView(Ui.text(ctx, s, size, color, bold), Ui.matchWidth(Ui.dp(ctx, top)))
        }
        if (allVersions) {
            val list = versions[name] ?: return card.also { para("Loading…", 14f, Ui.TEXT_FAINT, 4) }
            // Minutes or hours to cast at every version: as quick to draw as a Ritual, so a wasted pick.
            if (list.isNotEmpty() && list.all { LONG_CAST.containsMatchIn(it.activation) }) {
                para("These spells take a long time to cast and are not ideal choices: " +
                    "they can be cast as a Ritual without picking them.", 14f, Ui.AMBER, 6, bold = true)
            }
            for (v in list) {
                val line = SpannableStringBuilder("Tier ${v.tier ?: "?"} — ${v.name}")
                line.setSpan(ForegroundColorSpan(v.tierMin?.let { Ui.tierColor(it) } ?: Ui.TEXT), 0, line.length, 0)
                unlockNote(v.tierMin, atLevel)?.let { note ->
                    val start = line.length
                    line.append("  $note")
                    line.setSpan(ForegroundColorSpan(Ui.TEXT_FAINT), start, line.length, 0)
                }
                card.addView(Ui.text(ctx, line, 15f, Ui.TEXT, bold = true), Ui.matchWidth(Ui.dp(ctx, 12)))
                para(facts(v, withTier = false), 13f, CreationScreen.HIGHLIGHT, 2)
                v.description?.let { para(it, 14f, Ui.TEXT_DIM, 4) }
            }
            return card
        }
        if (!info.containsKey(name)) return card.also { para("Loading…", 14f, Ui.TEXT_FAINT, 4) }
        val i = info[name] ?: return card
        i.tierMin?.let { title.setTextColor(Ui.tierColor(it)) }
        para(facts(i, withTier = true), 13f, CreationScreen.HIGHLIGHT, 4)
        i.description?.let { para(it, 14f, Ui.TEXT_DIM, 8) }
        i.damage?.let { para("Damage: $it", 13f, Ui.TEXT_DIM, 6) }
        i.channel?.let { para(it, 13f, Ui.TEXT_DIM, 6) }
        return card
    }

    companion object {
        val LONG_CAST = Regex("(?i)minute|hour")
        private const val HEADER = "spell-header"
    }
}
