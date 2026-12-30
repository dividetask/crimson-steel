package com.dividetask.crimsonsteel.ui

import android.annotation.SuppressLint
import android.app.Dialog
import android.content.Context
import android.view.GestureDetector
import android.view.MotionEvent
import android.view.ScaleGestureDetector
import android.view.View
import android.view.ViewGroup
import android.widget.FrameLayout

/**
 * Holds one child and lets it be pinched to zoom (1×–5×) and dragged to pan
 * while zoomed; a double tap goes back to 1×. A single tap goes to [onTap].
 */
@SuppressLint("ViewConstructor")
class ZoomLayout(ctx: Context, private val onTap: (() -> Unit)? = null) : FrameLayout(ctx) {
    private var scale = 1f
    private var panX = 0f
    private var panY = 0f
    private var lastX = 0f
    private var lastY = 0f
    private var dragging = false

    private val scaler = ScaleGestureDetector(ctx, object : ScaleGestureDetector.SimpleOnScaleGestureListener() {
        override fun onScale(d: ScaleGestureDetector): Boolean {
            val next = (scale * d.scaleFactor).coerceIn(1f, 5f)
            // Zoom about the fingers.
            val f = next / scale
            panX = d.focusX - (d.focusX - panX) * f
            panY = d.focusY - (d.focusY - panY) * f
            scale = next
            apply()
            return true
        }
    })

    private val taps = GestureDetector(ctx, object : GestureDetector.SimpleOnGestureListener() {
        override fun onSingleTapConfirmed(e: MotionEvent): Boolean { onTap?.invoke(); return onTap != null }
        override fun onDoubleTap(e: MotionEvent): Boolean { scale = 1f; panX = 0f; panY = 0f; apply(); return true }
    })

    private fun child(): View? = if (childCount > 0) getChildAt(0) else null

    private fun apply() {
        val c = child() ?: return
        // Keep the zoomed child covering the frame: no panning past its edges.
        val w = c.width * scale
        val h = c.height * scale
        panX = if (w <= width) 0f else panX.coerceIn(width - w, 0f)
        panY = if (h <= height) 0f else panY.coerceIn(height - h, 0f)
        c.pivotX = 0f; c.pivotY = 0f
        c.scaleX = scale; c.scaleY = scale
        c.translationX = panX; c.translationY = panY
    }

    /** A child of WRAP_CONTENT height may be taller than the frame: it is panned, not clipped. */
    override fun onMeasure(widthMeasureSpec: Int, heightMeasureSpec: Int) {
        val w = MeasureSpec.getSize(widthMeasureSpec)
        val h = MeasureSpec.getSize(heightMeasureSpec)
        setMeasuredDimension(w, h)
        val c = child() ?: return
        val tall = c.layoutParams?.height == ViewGroup.LayoutParams.WRAP_CONTENT
        c.measure(MeasureSpec.makeMeasureSpec(w, MeasureSpec.EXACTLY),
            if (tall) MeasureSpec.makeMeasureSpec(0, MeasureSpec.UNSPECIFIED) else MeasureSpec.makeMeasureSpec(h, MeasureSpec.EXACTLY))
    }

    override fun onInterceptTouchEvent(ev: MotionEvent): Boolean = true

    @SuppressLint("ClickableViewAccessibility")
    override fun onTouchEvent(ev: MotionEvent): Boolean {
        scaler.onTouchEvent(ev)
        taps.onTouchEvent(ev)
        when (ev.actionMasked) {
            MotionEvent.ACTION_DOWN -> { lastX = ev.x; lastY = ev.y; dragging = true }
            MotionEvent.ACTION_POINTER_DOWN -> dragging = false
            MotionEvent.ACTION_MOVE -> if (dragging && !scaler.isInProgress && ev.pointerCount == 1) {
                panX += ev.x - lastX; panY += ev.y - lastY
                lastX = ev.x; lastY = ev.y
                apply()
            }
            MotionEvent.ACTION_UP, MotionEvent.ACTION_CANCEL -> dragging = false
        }
        return true
    }

    companion object {
        /** [content] full screen, zoomable; a tap closes it. [tall]: as high as it needs, panned when taller than the screen. */
        fun show(ctx: Context, content: View, background: Int = Ui.BG, tall: Boolean = false) {
            val dialog = Dialog(ctx, android.R.style.Theme_Black_NoTitleBar_Fullscreen)
            val zoom = ZoomLayout(ctx) { dialog.dismiss() }.apply { setBackgroundColor(background) }
            zoom.addView(content, LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT,
                if (tall) ViewGroup.LayoutParams.WRAP_CONTENT else ViewGroup.LayoutParams.MATCH_PARENT))
            dialog.setContentView(zoom)
            dialog.show()
        }

        /**
         * [content] in a panel over most of the screen, the screen dimmed
         * around it: a tap outside it or on ✕ closes it. [title] and ✕ stay
         * at the top; under them [content] is dragged to scroll and pinched to zoom.
         */
        fun panel(ctx: Context, title: String, content: View) {
            val dialog = Dialog(ctx, android.R.style.Theme_Translucent_NoTitleBar_Fullscreen)
            val margin = Ui.dp(ctx, 36)
            val root = FrameLayout(ctx).apply {
                setBackgroundColor(0xB3000000.toInt())
                setOnClickListener { dialog.dismiss() }
            }
            val box = Ui.vertical(ctx).apply {
                background = Ui.rounded(Ui.BG, Ui.dpf(ctx, 14f), Ui.GOLD, Ui.dp(ctx, 1))
                isClickable = true
            }
            val head = Ui.horizontal(ctx).apply { setPadding(Ui.dp(ctx, 20), Ui.dp(ctx, 10), Ui.dp(ctx, 8), Ui.dp(ctx, 10)) }
            head.addView(Ui.text(ctx, title, 26f, Ui.TEXT, bold = true), Ui.weighted())
            head.addView(Ui.text(ctx, "\u2715", 26f, Ui.TEXT, bold = true).apply {
                contentDescription = "Close"
                setPadding(Ui.dp(ctx, 16), Ui.dp(ctx, 8), Ui.dp(ctx, 16), Ui.dp(ctx, 8))
                background = Ui.rounded(Ui.SURFACE_HI, Ui.dpf(ctx, 10f))
                Ui.makeTappable(this, ctx) { dialog.dismiss() }
            })
            box.addView(head, Ui.matchWidth())
            val zoom = ZoomLayout(ctx).apply { clipChildren = true }
            zoom.addView(content, LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT))
            box.addView(zoom, android.widget.LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, 0, 1f))
            root.addView(box, LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.MATCH_PARENT)
                .apply { setMargins(margin, margin, margin, margin) })
            dialog.setContentView(root)
            dialog.show()
        }

        /** A picture full screen: pinch to zoom, drag to pan, a tap closes it. */
        fun picture(ctx: Context, path: String) = show(ctx, remoteImage(ctx, path), android.graphics.Color.BLACK)
    }
}
