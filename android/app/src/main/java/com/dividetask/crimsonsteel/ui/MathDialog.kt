package com.dividetask.crimsonsteel.ui

import android.content.Context
import android.view.Gravity
import android.view.View
import android.view.ViewGroup
import android.widget.LinearLayout
import com.dividetask.crimsonsteel.data.MathTable
import com.dividetask.crimsonsteel.data.StatMath

/** The math behind a number on the sheet ("?" on the Sheet tab), as the server wrote it. */
object MathDialog {

    fun show(ctx: Context, math: StatMath) = Popup.show(ctx, 480) { root, _ ->
        root.addView(Ui.text(ctx, math.title, 20f, Ui.GOLD, bold = true))
        for (line in math.lines) root.addView(Ui.text(ctx, line, 15f, Ui.TEXT), Ui.matchWidth(Ui.dp(ctx, 8)))
        math.table?.let { root.addView(table(ctx, it), Ui.matchWidth(Ui.dp(ctx, 12))) }
        math.note?.let { root.addView(Ui.text(ctx, it, 13f, Ui.TEXT_DIM), Ui.matchWidth(Ui.dp(ctx, 10))) }
    }

    /** First column left and wide, the rest right-aligned numbers; head faint, foot bold. */
    private fun table(ctx: Context, t: MathTable): View {
        val col = Ui.vertical(ctx)
        fun row(cells: List<String>, color: Int, bold: Boolean) {
            val r = Ui.horizontal(ctx).apply { setPadding(0, Ui.dp(ctx, 3), 0, Ui.dp(ctx, 3)) }
            cells.forEachIndexed { i, cell ->
                val tv = Ui.text(ctx, cell, 14f, color, bold)
                if (i == 0) {
                    r.addView(tv, Ui.weighted())
                } else {
                    tv.gravity = Gravity.END
                    r.addView(tv, LinearLayout.LayoutParams(Ui.dp(ctx, 56), ViewGroup.LayoutParams.WRAP_CONTENT))
                }
            }
            col.addView(r, Ui.matchWidth())
        }
        if (t.head.isNotEmpty()) row(t.head, Ui.TEXT_FAINT, false)
        t.rows.forEach { row(it, Ui.TEXT, false) }
        if (t.foot.isNotEmpty()) row(t.foot, Ui.TEXT, true)
        return col
    }
}
