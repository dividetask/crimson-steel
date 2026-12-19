package com.dividetask.crimsonsteel.ui

import android.content.Context
import android.view.Gravity
import android.view.View
import android.widget.LinearLayout
import org.json.JSONObject

/**
 * A Cleric's deity and its domains on one screen (player_creation.md → Deity),
 * from a domain spell selection ([sel]: deities, domains, max_domains). Shared
 * by New Character and the Spot Check.
 */
class DeityPicker(private val ctx: Context, private val sel: () -> JSONObject?,
                  private val getDeity: () -> String?, private val setDeity: (String) -> Unit,
                  private val domains: MutableList<String>,
                  private val getFocus: () -> String?, private val setFocus: (String) -> Unit,
                  /** After a pick, with the deity and domains as they now stand. */
                  private val changed: () -> Unit, private val redraw: () -> Unit) {

    /** The deity column, then the domains, into [col]. */
    fun picks(col: LinearLayout) {
        val sel = sel() ?: return
        val deities = sel.optJSONArray("deities").objs()
        col.addView(Ui.sectionHeader(ctx, "Deity"))
        col.addView(columns(deities.map { d ->
            val nm = d.optString("name")
            val open = d.optBoolean("selectable", true)
            choiceRow(nm, getDeity() == nm, if (open) DOMAIN_UNALIGNED else CreationScreen.PENALTY, bold = getDeity() == nm,
                mark = open, strike = !open) {
                setFocus("deity:$nm")
                if (open) {
                    setDeity(nm)
                    domains.removeAll(d.optJSONArray("anathema").strs().toSet())
                    changed()
                }
                redraw()
            }
        }), Ui.matchWidth())

        val deity = deity(sel)
        val favored = deity?.optJSONArray("favored").strs().toSet()
        val forbidden = deity?.optJSONArray("anathema").strs().toSet()
        val max = sel.optInt("max_domains")
        // Favored first and bold, then the rest, then the forbidden in red (shown, never picked).
        val ordered = sel.optJSONArray("domains").objs()
            .sortedBy { when (it.optString("name")) { in favored -> 0; in forbidden -> 2; else -> 1 } }
        col.addView(Ui.sectionHeader(ctx, "Domains" + if (max > 1) " — ${domains.size} of $max" else ""))
        col.addView(columns(ordered.map { dom ->
            val nm = dom.optString("name")
            val on = nm in domains
            val color = when (nm) { in favored -> DOMAIN_FAVORED; in forbidden -> CreationScreen.PENALTY; else -> DOMAIN_UNALIGNED }
            choiceRow(nm, on, color, bold = nm in favored, mark = nm !in forbidden, sub = domainAbility(dom, nm in favored)) {
                setFocus("domain:$nm")
                if (nm !in forbidden) {
                    if (on) domains.remove(nm) else if (domains.size < max) domains.add(nm)
                    changed()
                }
                redraw()
            }
        }), Ui.matchWidth())
    }

    /** The deity or domain last tapped, described into [detail]. */
    fun detail(detail: LinearLayout) {
        val sel = sel() ?: return
        val focus = getFocus() ?: return
        val card = Ui.card(ctx)
        detail.addView(card, Ui.matchWidth(Ui.dp(ctx, 12)))
        val (kind, nm) = focus.split(":", limit = 2).let { it[0] to it.getOrElse(1) { "" } }
        if (kind == "deity") {
            val d = sel.optJSONArray("deities").objs().find { it.optString("name") == nm } ?: return
            deityLines(card, d)
            para(card, d.optString("description"), 14f, Ui.TEXT_DIM, top = 8)
            return
        }
        val dom = sel.optJSONArray("domains").objs().find { it.optString("name") == nm } ?: return
        val deity = deity(sel)
        val favored = deity?.optJSONArray("favored").strs().toSet()
        val forbidden = deity?.optJSONArray("anathema").strs().toSet()
        // The chosen deity first, so its favored and forbidden domains are in view.
        deity?.let { deityLines(card, it); card.addView(View(ctx), LinearLayout.LayoutParams(1, Ui.dp(ctx, 10))) }
        para(card, nm, 17f, Ui.TEXT, bold = true, top = 0)
        when (nm) {
            in favored -> para(card, "Favored by ${getDeity()}", 14f, DOMAIN_FAVORED, top = 2)
            in forbidden -> para(card, "Forbidden by ${getDeity()}", 14f, CreationScreen.PENALTY, top = 2)
        }
        domainAbility(dom, nm in favored)?.let {
            card.addView(Ui.text(ctx, android.text.SpannableStringBuilder("Domain ability: ").append(it), 14f, Ui.TEXT_DIM),
                Ui.matchWidth(Ui.dp(ctx, 4)))
        }
        para(card, dom.optString("description"), 14f, Ui.TEXT_DIM, top = 6)
        dom.optJSONArray("spells").strs().takeIf { it.isNotEmpty() }
            ?.let { para(card, "Spells: " + it.joinToString(", "), 14f, Ui.TEXT_DIM, top = 6) }
    }

    /** The domains the chosen deity allows, and as many as it takes. */
    fun complete(): Boolean {
        val sel = sel() ?: return false
        return getDeity() != null && domains.size == sel.optInt("max_domains")
    }

    private fun deity(sel: JSONObject): JSONObject? =
        sel.optJSONArray("deities").objs().find { it.optString("name") == getDeity() }

    /** A deity's name, favored and forbidden domains, and its own Channel Divinity. */
    private fun deityLines(card: LinearLayout, d: JSONObject) {
        para(card, d.optString("name"), 17f, Ui.TEXT, bold = true, top = 0)
        para(card, "Favored: " + d.optJSONArray("favored").strs().joinToString(", "), 14f, DOMAIN_FAVORED, top = 4)
        para(card, "Forbidden: " + d.optJSONArray("anathema").strs().joinToString(", "), 14f, CreationScreen.PENALTY, top = 2)
        d.optString("channel").takeIf { it.isNotBlank() && it != "null" }
            ?.let { para(card, "Unique ability (level ${com.dividetask.crimsonsteel.data.GameRules.deityChannelDivinityLevel}): $it", 14f, CreationScreen.HIGHLIGHT, top = 2) }
    }

    /** A domain's Channel Divinity, struck through unless the chosen deity favors the domain. */
    private fun domainAbility(dom: JSONObject, granted: Boolean): CharSequence? {
        val name = dom.optString("channel").takeIf { it.isNotBlank() && it != "null" } ?: return null
        val out = android.text.SpannableString(name)
        if (!granted) out.setSpan(android.text.style.StrikethroughSpan(), 0, name.length, 0)
        return out
    }

    private fun para(card: LinearLayout, s: String, size: Float, color: Int, bold: Boolean = false, top: Int = 6) {
        if (s.isBlank()) return
        card.addView(Ui.text(ctx, s, size, color, bold), Ui.matchWidth(Ui.dp(ctx, top)))
    }

    /** A card of [cells] in [COLUMNS] columns, read top to bottom. */
    private fun columns(cells: List<View>): View {
        val card = Ui.card(ctx).apply { setPadding(0, Ui.dp(ctx, 6), 0, Ui.dp(ctx, 6)) }
        val row = Ui.horizontal(ctx).apply { isBaselineAligned = false }
        val per = maxOf((cells.size + COLUMNS - 1) / COLUMNS, 1)
        for (chunk in cells.chunked(per)) {
            val column = Ui.vertical(ctx)
            chunk.forEach { column.addView(it, Ui.matchWidth()) }
            row.addView(column, Ui.weighted())
        }
        repeat(COLUMNS - (cells.size + per - 1) / per) { row.addView(View(ctx), Ui.weighted()) }
        card.addView(row, Ui.matchWidth())
        return card
    }

    /** A compact pick: a mark and a name, with [sub] under it; [onTap] for the whole row. No mark when it can't be picked. */
    private fun choiceRow(label: String, on: Boolean, color: Int, bold: Boolean, mark: Boolean = true,
                          sub: CharSequence? = null, strike: Boolean = false, onTap: () -> Unit): View {
        val row = Ui.horizontal(ctx).apply {
            gravity = Gravity.CENTER_VERTICAL
            setPadding(Ui.dp(ctx, 4), Ui.dp(ctx, 2), Ui.dp(ctx, 4), Ui.dp(ctx, 2))
        }
        row.addView(Ui.text(ctx, if (!mark) "" else if (on) "◉" else "○", 18f, if (on) Ui.GOLD else Ui.TEXT_FAINT).apply {
            gravity = Gravity.CENTER
        }, LinearLayout.LayoutParams(Ui.dp(ctx, 30), Ui.dp(ctx, 36)))
        val text = Ui.vertical(ctx)
        text.addView(Ui.text(ctx, label, 15f, color, bold = bold || on).apply {
            if (strike) paintFlags = paintFlags or android.graphics.Paint.STRIKE_THRU_TEXT_FLAG
        })
        sub?.let { text.addView(Ui.text(ctx, it, 12f, Ui.TEXT_FAINT)) }
        row.addView(text, Ui.weighted())
        Ui.makeTappable(row, ctx, onTap)
        return row
    }

    companion object {
        const val COLUMNS = 4
        val DOMAIN_FAVORED = 0xFFF4EDE0.toInt()
        val DOMAIN_UNALIGNED = 0xFFDCDFE4.toInt()
    }
}
