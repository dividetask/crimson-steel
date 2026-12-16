package com.dividetask.crimsonsteel.ui

import android.content.Context
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.text.SpannableStringBuilder
import android.text.Spanned
import android.text.TextPaint
import android.text.method.LinkMovementMethod
import android.text.style.BackgroundColorSpan
import android.text.style.ClickableSpan
import android.text.style.ForegroundColorSpan
import android.text.style.RelativeSizeSpan
import android.text.style.StyleSpan
import android.text.style.TypefaceSpan
import android.view.Gravity
import android.view.View
import android.view.ViewGroup
import android.widget.HorizontalScrollView
import android.widget.LinearLayout
import android.widget.TableLayout
import android.widget.TableRow
import android.widget.TextView
import com.dividetask.crimsonsteel.data.DocBlock
import com.dividetask.crimsonsteel.data.DocSpan

/**
 * Draws the Compendium's text blocks (lib/doc_blocks.rb) with plain Android
 * views. [onLink] opens another Compendium view: a link to
 * /compendium?view=<key> works as it does on the page; other links are
 * coloured but go nowhere, as the app has no browser.
 */
object DocViews {
    private const val VIEW_LINK = "/compendium?view="

    fun blocks(ctx: Context, blocks: List<DocBlock>, onLink: (String) -> Unit): LinearLayout {
        val col = Ui.vertical(ctx)
        blocks.forEachIndexed { i, b ->
            col.addView(block(ctx, b, onLink), Ui.matchWidth(if (i == 0) 0 else gapBefore(ctx, b)))
        }
        return col
    }

    private fun gapBefore(ctx: Context, b: DocBlock): Int = Ui.dp(ctx, when (b) {
        is DocBlock.Heading -> if (b.level <= 2) 20 else 14
        else -> 8
    })

    private fun block(ctx: Context, b: DocBlock, onLink: (String) -> Unit): View = when (b) {
        is DocBlock.Heading -> spanText(ctx, b.spans, onLink, headSize(b.level), if (b.level >= 3) Ui.GOLD else Ui.TEXT).apply {
            setTypeface(typeface, Typeface.BOLD)
        }
        is DocBlock.Para -> para(ctx, b, onLink)
        is DocBlock.Items -> items(ctx, b, onLink)
        is DocBlock.Table -> table(ctx, b, onLink)
        is DocBlock.Code -> code(ctx, b.text)
        is DocBlock.Terms -> terms(ctx, b, onLink)
        is DocBlock.Box ->
            if (b.style.split(' ').contains("doc-player")) barred(ctx, Ui.GOLD, blocks(ctx, b.blocks, onLink))
            else blocks(ctx, b.blocks, onLink)
        is DocBlock.Quote -> barred(ctx, Ui.TEXT_FAINT, blocks(ctx, b.blocks, onLink))
        DocBlock.Rule -> View(ctx).apply {
            setBackgroundColor(Ui.SURFACE_HI)
            minimumHeight = Ui.dp(ctx, 1)
        }
    }

    private fun headSize(level: Int) = when (level) {
        1 -> 24f
        2 -> 20f
        3 -> 17f
        else -> 15f
    }

    private fun para(ctx: Context, b: DocBlock.Para, onLink: (String) -> Unit): View {
        val style = b.style?.split(' ') ?: emptyList()
        return when {
            "doc-player-tag" in style -> spanText(ctx, b.spans, onLink, 11f, Ui.GOLD).apply {
                setAllCaps(true)
                letterSpacing = 0.08f
                setTypeface(typeface, Typeface.BOLD)
            }
            "lead" in style -> spanText(ctx, b.spans, onLink, 16f, Ui.TEXT_DIM)
            "doc-gap" in style -> spanText(ctx, b.spans, onLink, 14f, Ui.DIE_FAIL)
            "doc-section-note" in style || "doc-crosslink" in style || "chart-note" in style -> spanText(ctx, b.spans, onLink, 13f, Ui.TEXT_DIM)
            else -> spanText(ctx, b.spans, onLink, 15f, Ui.TEXT)
        }
    }

    private fun items(ctx: Context, b: DocBlock.Items, onLink: (String) -> Unit): View {
        val col = Ui.vertical(ctx)
        b.items.forEachIndexed { i, item ->
            val row = Ui.horizontal(ctx).apply { gravity = Gravity.TOP }
            row.addView(Ui.text(ctx, if (b.ordered) "${i + 1}." else "•", 15f, Ui.TEXT_DIM).apply {
                minWidth = Ui.dp(ctx, if (b.ordered) 24 else 14)
                setPadding(0, 0, Ui.dp(ctx, 6), 0)
            })
            row.addView(blocks(ctx, item, onLink), Ui.weighted())
            col.addView(row, Ui.matchWidth(if (i == 0) 0 else Ui.dp(ctx, 4)))
        }
        return col
    }

    /** Wide tables scroll sideways; a long cell wraps rather than stretching its column off screen. */
    private fun table(ctx: Context, b: DocBlock.Table, onLink: (String) -> Unit): View {
        val content: View = if (b.style?.split(' ')?.contains("pairs-table") == true) {
            // Every third column is the empty .pair-gap: each pair becomes a table of its own.
            val width = b.rows.maxOfOrNull { it.cells.size } ?: 0
            Ui.horizontal(ctx).apply {
                gravity = Gravity.TOP
                for ((n, start) in (0 until width step 3).withIndex()) {
                    val pair = b.rows.map { r -> DocBlock.Table.Row(r.head, r.cells.drop(start).take(2)) }
                    addView(tableLayout(ctx, pair, onLink, centered = true),
                        LinearLayout.LayoutParams(ViewGroup.LayoutParams.WRAP_CONTENT, ViewGroup.LayoutParams.WRAP_CONTENT)
                            .apply { if (n > 0) leftMargin = Ui.dp(ctx, 18) })
                }
            }
        } else tableLayout(ctx, b.rows, onLink, centered = false)
        return HorizontalScrollView(ctx).apply { addView(content) }
    }

    private fun tableLayout(ctx: Context, rows: List<DocBlock.Table.Row>, onLink: (String) -> Unit, centered: Boolean): TableLayout {
        val t = TableLayout(ctx).apply {
            dividerDrawable = GradientDrawable().apply {
                setColor(Ui.SURFACE_HI)
                setSize(1, Ui.dp(ctx, 1))
            }
            showDividers = LinearLayout.SHOW_DIVIDER_MIDDLE or LinearLayout.SHOW_DIVIDER_END
        }
        val p = Ui.dp(ctx, 6)
        for (r in rows) {
            val tr = TableRow(ctx)
            if (r.head) tr.setBackgroundColor(Ui.SURFACE)
            for (cell in r.cells) {
                tr.addView(spanText(ctx, cell, onLink, 14f, if (r.head) Ui.TEXT_DIM else Ui.TEXT).apply {
                    if (r.head) setTypeface(typeface, Typeface.BOLD)
                    if (centered) gravity = Gravity.CENTER_HORIZONTAL
                    maxWidth = Ui.dp(ctx, 340)
                    setPadding(p * if (centered) 2 else 1, p, p * 2, p)
                })
            }
            t.addView(tr)
        }
        return t
    }

    fun code(ctx: Context, text: String): View {
        val p = Ui.dp(ctx, 10)
        val tv = Ui.text(ctx, text, 13f, Ui.TEXT).apply {
            typeface = Typeface.MONOSPACE
            setPadding(p, p, p, p)
        }
        return HorizontalScrollView(ctx).apply {
            background = Ui.rounded(Ui.SURFACE, Ui.dpf(ctx, 6f))
            addView(tv)
        }
    }

    private fun terms(ctx: Context, b: DocBlock.Terms, onLink: (String) -> Unit): View {
        val col = Ui.vertical(ctx)
        b.items.forEachIndexed { i, (term, def) ->
            col.addView(spanText(ctx, term, onLink, 15f, Ui.TEXT).apply { setTypeface(typeface, Typeface.BOLD) },
                Ui.matchWidth(if (i == 0) 0 else Ui.dp(ctx, 10)))
            if (def.isNotEmpty()) col.addView(spanText(ctx, def, onLink, 14f, Ui.TEXT_DIM).apply {
                setPadding(Ui.dp(ctx, 14), Ui.dp(ctx, 2), 0, 0)
            }, Ui.matchWidth())
        }
        return col
    }

    /** [content] with a coloured bar down its left side (a player-facing passage, a quote). */
    private fun barred(ctx: Context, color: Int, content: View): View {
        val row = Ui.horizontal(ctx).apply { gravity = Gravity.TOP }
        row.addView(View(ctx).apply { setBackgroundColor(color) },
            LinearLayout.LayoutParams(Ui.dp(ctx, 3), ViewGroup.LayoutParams.MATCH_PARENT))
        content.setPadding(Ui.dp(ctx, 12), 0, 0, 0)
        row.addView(content, Ui.weighted())
        return row
    }

    fun spanText(ctx: Context, spans: List<DocSpan>, onLink: ((String) -> Unit)?, size: Float, color: Int): TextView {
        val sb = SpannableStringBuilder()
        var links = false
        for (s in spans) {
            val start = sb.length
            sb.append(s.text)
            val end = sb.length
            if (end == start) continue
            fun set(what: Any) = sb.setSpan(what, start, end, Spanned.SPAN_EXCLUSIVE_EXCLUSIVE)
            when {
                s.bold && s.italic -> set(StyleSpan(Typeface.BOLD_ITALIC))
                s.bold -> set(StyleSpan(Typeface.BOLD))
                s.italic -> set(StyleSpan(Typeface.ITALIC))
            }
            if (s.code) {
                set(TypefaceSpan("monospace"))
                set(BackgroundColorSpan(Ui.SURFACE_HI))
            }
            val cls = s.cls?.split(' ') ?: emptyList()
            if ("doc-missing-key" in cls) set(ForegroundColorSpan(Ui.DIE_FAIL))
            if ("config-badge" in cls) {
                set(ForegroundColorSpan(Ui.GOLD))
                set(RelativeSizeSpan(0.8f))
                set(StyleSpan(Typeface.BOLD))
            }
            val key = s.href?.let { viewKey(it) }
            if (key != null && onLink != null) {
                links = true
                set(object : ClickableSpan() {
                    override fun onClick(widget: View) = onLink(key)
                    override fun updateDrawState(ds: TextPaint) {
                        ds.color = Ui.GOLD
                        ds.isUnderlineText = true
                    }
                })
            } else if (s.href != null) set(ForegroundColorSpan(Ui.GOLD))
        }
        return Ui.text(ctx, sb, size, color).apply {
            setLineSpacing(0f, 1.15f)
            if (links) {
                movementMethod = LinkMovementMethod.getInstance()
                highlightColor = 0
            }
        }
    }

    /** The Compendium view a link opens, or null for any other link. */
    fun viewKey(href: String): String? {
        if (!href.startsWith(VIEW_LINK)) return null
        val raw = href.removePrefix(VIEW_LINK).substringBefore('#').substringBefore('&')
        return java.net.URLDecoder.decode(raw, "UTF-8").ifEmpty { null }
    }
}
