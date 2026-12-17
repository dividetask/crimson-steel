package com.dividetask.crimsonsteel.ui

import android.content.Context
import android.view.Gravity
import android.view.View
import android.widget.ScrollView

/**
 * A screen backed by one server endpoint. [refresh] fetches it; the screen is
 * rebuilt only when the server's answer actually changed, so polling does not
 * reset the scroll position or an in-progress selection.
 */
abstract class LiveScreen<T>(protected val ctx: Context, protected val onError: (Throwable) -> Unit) {

    /**
     * True: the page never scrolls; its content is held to the screen's height,
     * and only the boxes inside it scroll (New Character and level up).
     */
    protected open val fitsScreen: Boolean get() = false

    private val scroll = object : ScrollView(ctx) {
        override fun onMeasure(widthMeasureSpec: Int, heightMeasureSpec: Int) {
            val child = getChildAt(0)
            if (!fitsScreen || child == null) return super.onMeasure(widthMeasureSpec, heightMeasureSpec)
            val w = View.MeasureSpec.getSize(widthMeasureSpec)
            val h = View.MeasureSpec.getSize(heightMeasureSpec)
            child.measure(View.MeasureSpec.makeMeasureSpec(w, View.MeasureSpec.EXACTLY), View.MeasureSpec.makeMeasureSpec(h, View.MeasureSpec.EXACTLY))
            setMeasuredDimension(w, h)
        }

        override fun onInterceptTouchEvent(ev: android.view.MotionEvent): Boolean =
            !fitsScreen && super.onInterceptTouchEvent(ev)

        override fun onTouchEvent(ev: android.view.MotionEvent): Boolean = !fitsScreen && super.onTouchEvent(ev)
    }.apply { isFillViewport = true }
    /** Pinned over the scrolling content, always in view ([buildHeader]). */
    private val header = android.widget.FrameLayout(ctx)
    /** Pinned under the scrolling content, always in view ([buildFooter]). */
    private val footer = android.widget.FrameLayout(ctx)
    private val root = android.widget.LinearLayout(ctx).apply {
        orientation = android.widget.LinearLayout.VERTICAL
        addView(header, Ui.matchWidth())
        addView(scroll, android.widget.LinearLayout.LayoutParams(android.view.ViewGroup.LayoutParams.MATCH_PARENT, 0, 1f))
        addView(footer, Ui.matchWidth())
    }
    private var lastJson: String? = null
    protected var data: T? = null
        private set

    val view: View get() = root

    init {
        scroll.addView(Ui.text(ctx, "Loading…", 15f, Ui.TEXT_DIM).apply {
            gravity = Gravity.CENTER
            setPadding(0, Ui.dp(ctx, 40), 0, 0)
        })
    }

    protected abstract fun fetch(done: (Result<Pair<T, String>>) -> Unit)

    protected abstract fun build(d: T): View

    /** What stays in view over the scrolling content, or null for nothing. */
    protected open fun buildHeader(d: T): View? = null

    /** What stays in view under the scrolling content, or null for nothing. */
    protected open fun buildFooter(d: T): View? = null

    /**
     * While true (e.g. dice are rolling on screen), new data is kept but the
     * screen is not rebuilt; call [releaseRender] when it is safe again.
     */
    protected open fun holdRender(): Boolean = false
    private var renderPending = false

    protected fun releaseRender() {
        if (renderPending && !holdRender()) {
            renderPending = false
            render()
        }
    }

    open fun refresh(force: Boolean = false) {
        fetch { r ->
            r.onSuccess { (d, json) ->
                if (force || json != lastJson) {
                    lastJson = json
                    data = d
                    if (holdRender()) renderPending = true else render()
                }
            }.onFailure(onError)
        }
    }

    /** Rebuild from the current data (e.g. after a local UI state change). */
    private var fromTop = false

    /** The next render starts at the top (a new page) instead of where the reader was. */
    protected fun startAtTop() { fromTop = true }

    protected fun render() {
        val d = data ?: return
        val keepY = if (fromTop) 0 else scroll.scrollY
        fromTop = false
        scroll.removeAllViews()
        scroll.addView(build(d))
        header.removeAllViews()
        buildHeader(d)?.let { header.addView(it) }
        footer.removeAllViews()
        buildFooter(d)?.let { footer.addView(it) }
        scroll.post { scroll.scrollTo(0, keepY) }
    }

    /**
     * After the next layout, smoothly scroll so [v] (somewhere inside the
     * screen) sits at the top — e.g. the action the player just picked.
     */
    protected fun scrollToTop(v: View) {
        // Twice posted: after render()'s own restore of the scroll position.
        scroll.post { scroll.post {
            var y = 0
            var cur: View? = v
            while (cur != null && cur !== scroll) {
                y += cur.top
                cur = cur.parent as? View
            }
            if (cur === scroll) scroll.smoothScrollTo(0, (y - Ui.dp(ctx, 8)).coerceAtLeast(0))
        } }
    }

    protected fun toast(msg: String) {
        android.widget.Toast.makeText(ctx, msg, android.widget.Toast.LENGTH_SHORT).show()
    }
}
