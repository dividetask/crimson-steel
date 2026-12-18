package com.dividetask.crimsonsteel.ui

import android.content.Context
import android.graphics.Canvas
import android.graphics.Paint
import android.graphics.Path
import android.graphics.RectF
import android.view.Gravity
import android.view.View
import android.widget.LinearLayout
import com.dividetask.crimsonsteel.data.HpBar

/** The Combat Tracker's HP bar (public/style.css .hp-bar): what is left, then Minor, Moderate and Major damage. */
class HpBarView(ctx: Context, private val bar: HpBar) : View(ctx) {
    private val paint = Paint(Paint.ANTI_ALIAS_FLAG)
    private val clip = Path()

    override fun onDraw(canvas: Canvas) {
        val w = width.toFloat()
        val h = height.toFloat()
        val r = h / 2
        clip.reset()
        clip.addRoundRect(RectF(0f, 0f, w, h), r, r, Path.Direction.CW)
        canvas.save()
        canvas.clipPath(clip)
        paint.color = Ui.SURFACE_HI
        canvas.drawRect(0f, 0f, w, h, paint)
        var x = 0f
        for ((pct, color) in listOf(bar.current to CURRENT, bar.minor to MINOR, bar.moderate to MODERATE, bar.major to MAJOR)) {
            val seg = w * pct.coerceIn(0f, 100f) / 100f
            paint.color = color
            canvas.drawRect(x, 0f, x + seg, h, paint)
            x += seg
        }
        canvas.restore()
    }

    companion object {
        const val CURRENT = 0xFF16A34A.toInt()
        const val MINOR = 0xFFFCA5A5.toInt()
        const val MODERATE = 0xFFEF4444.toInt()
        const val MAJOR = 0xFF7F1D1D.toInt()

        /** "HP" and the bar; the numbers after it only when the server sends them (the DM tablet). */
        fun row(ctx: Context, bar: HpBar): View = Ui.horizontal(ctx).apply {
            gravity = Gravity.CENTER_VERTICAL
            addView(Ui.text(ctx, "HP", 12f, Ui.TEXT_DIM, bold = true), Ui.wrap())
            addView(HpBarView(ctx, bar), LinearLayout.LayoutParams(Ui.dp(ctx, 70), Ui.dp(ctx, 9)).apply { leftMargin = Ui.dp(ctx, 5) })
            if (bar.hp != null && bar.max != null)
                addView(Ui.text(ctx, "${bar.hp}/${bar.max}", 11f, Ui.TEXT_DIM), Ui.wrap().apply { leftMargin = Ui.dp(ctx, 5) })
        }
    }
}
