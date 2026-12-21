package com.dividetask.crimsonsteel.ui

import android.content.Context
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.RectF
import android.view.View
import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.sin

/**
 * The Downtime bar's sky (android_app.md → Social Encounter): the time is never written, it is
 * read from the sun or moon on an arc from the bottom left, over the top middle, to the bottom
 * right. The sun tops the arc at noon and the moon at midnight; each is up for twelve hours, so
 * at 06:00 and 18:00 both sit in opposite corners. The title is centred; the date is on the right.
 */
class SkyBar(ctx: Context, private val title: String, private val date: String, private val minute: Int) : View(ctx) {

    private val density = ctx.resources.displayMetrics.density
    private val fill = Paint(Paint.ANTI_ALIAS_FLAG)
    private val titlePaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
        color = Ui.TEXT; textSize = 20f * ctx.resources.displayMetrics.scaledDensity
        isFakeBoldText = true; textAlign = Paint.Align.CENTER
        setShadowLayer(4f * density, 0f, 0f, Color.BLACK)
    }
    private val datePaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
        color = Ui.TEXT; textSize = 12f * ctx.resources.displayMetrics.scaledDensity
        textAlign = Paint.Align.RIGHT
        setShadowLayer(3f * density, 0f, 0f, Color.BLACK)
    }

    override fun onMeasure(widthMeasureSpec: Int, heightMeasureSpec: Int) {
        setMeasuredDimension(MeasureSpec.getSize(widthMeasureSpec), (72 * density).toInt())
    }

    /** Where on the arc a body is, 0 (bottom left) to 1 (bottom right), given the minute it tops it. */
    private fun place(top: Int): Float {
        val fromRise = ((minute - (top - HALF_DAY / 2)) % DAY + DAY) % DAY
        return fromRise / HALF_DAY.toFloat()
    }

    override fun onDraw(canvas: Canvas) {
        val w = width.toFloat()
        val h = height.toFloat()
        // Day blue at noon, night blue at midnight, dusk red near the corners.
        val sun = place(NOON)
        val daylight = if (sun in 0f..1f) sin(PI * sun).toFloat() else 0f
        // Within an hour and a half of 06:00 or 18:00.
        val twilight = (1f - minOf(abs(minute - DAWN), abs(minute - DUSK_AT)) / 90f).coerceIn(0f, 1f)
        fill.color = blend(blend(NIGHT, DAY_SKY, daylight), DUSK, twilight * 0.6f)
        canvas.drawRoundRect(RectF(0f, 0f, w, h), 10 * density, 10 * density, fill)

        val r = 9 * density
        fun body(t: Float, color: Int, crescent: Boolean = false) {
            if (t < -0.02f || t > 1.02f) return
            val x = r + 4 * density + t * (w - 2 * (r + 4 * density))
            val y = h - r - 3 * density - sin(PI * t.coerceIn(0f, 1f)).toFloat() * (h - 2 * r - 6 * density)
            fill.color = color
            if (!crescent) { canvas.drawCircle(x, y, r, fill); return }
            // A crescent, so it reads as the moon: the disc less one shifted up and right.
            val disc = android.graphics.Path().apply { addCircle(x, y, r, android.graphics.Path.Direction.CW) }
            val bite = android.graphics.Path().apply { addCircle(x + r * 0.5f, y - r * 0.35f, r * 0.85f, android.graphics.Path.Direction.CW) }
            disc.op(bite, android.graphics.Path.Op.DIFFERENCE)
            canvas.drawPath(disc, fill)
        }
        body(sun, SUN)
        body(place(MIDNIGHT), MOON, crescent = true)

        canvas.drawText(title, w / 2, h / 2 - (titlePaint.ascent() + titlePaint.descent()) / 2, titlePaint)
        canvas.drawText(date, w - 10 * density, h - 8 * density, datePaint)
    }

    private fun blend(a: Int, b: Int, t: Float): Int {
        val u = t.coerceIn(0f, 1f)
        fun c(x: Int, y: Int) = (x + (y - x) * u).toInt()
        return Color.rgb(c(Color.red(a), Color.red(b)), c(Color.green(a), Color.green(b)), c(Color.blue(a), Color.blue(b)))
    }

    private companion object {
        const val DAY = 1440
        const val HALF_DAY = 720
        const val NOON = 720
        const val MIDNIGHT = 0
        const val DAWN = 360
        const val DUSK_AT = 1080
        val DAY_SKY = Color.rgb(74, 128, 196)
        val NIGHT = Color.rgb(14, 20, 46)
        val DUSK = Color.rgb(190, 90, 60)
        val SUN = Color.rgb(255, 214, 92)
        val MOON = Color.rgb(226, 232, 240)
    }
}
