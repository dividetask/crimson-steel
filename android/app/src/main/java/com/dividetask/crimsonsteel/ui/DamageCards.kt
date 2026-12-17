package com.dividetask.crimsonsteel.ui

import android.content.Context
import android.os.Handler
import android.os.Looper
import android.view.Gravity
import android.view.View
import android.view.ViewGroup
import android.widget.LinearLayout
import com.dividetask.crimsonsteel.data.DamageItem

/**
 * Damage cards over every screen (docs/project/action_flow.md → Damage cards):
 * "Garroth Vask did 7 slashing damage to Wolf", newest on top. Each stays
 * until tapped or until a minute after the damage was done.
 */
class DamageCards(private val ctx: Context) {
    val view: LinearLayout = Ui.vertical(ctx).apply { gravity = Gravity.CENTER_HORIZONTAL }
    private val handler = Handler(Looper.getMainLooper())
    private val shown = mutableMapOf<Int, View>()
    /** Every card ever put up, so a tapped one does not come back on the next refresh. */
    private val seen = mutableSetOf<Int>()

    /** Marks these as seen without showing them: the damage done before the app opened. */
    fun skip(items: List<DamageItem>) { items.forEach { seen.add(it.id) } }

    /** Shows the ones not seen yet; true when any was new. */
    fun show(items: List<DamageItem>): Boolean {
        val fresh = items.filter { seen.add(it.id) }
        fresh.forEach { com.dividetask.crimsonsteel.debug.DebugLog.i("DamageCards", "card: ${it.text}"); add(it) }
        return fresh.isNotEmpty()
    }

    private fun add(d: DamageItem) {
        val left = LIFE_MS - d.ageSeconds * 1000L
        if (left <= 0) return
        val card = Ui.vertical(ctx, 14).apply {
            background = Ui.rounded(Ui.SURFACE_HI, Ui.dpf(ctx, 12f), if (d.yours) Ui.GOLD else Ui.CRIMSON, Ui.dp(ctx, 2))
            elevation = Ui.dpf(ctx, 8f)
            addView(Ui.text(ctx, d.text, 20f, Ui.TEXT, bold = true))
            if (d.afflictions.isNotEmpty()) addView(Ui.text(ctx, d.afflictions.joinToString(" · "), 16f, Ui.AMBER))
            setOnClickListener { dismiss(d.id) }
        }
        view.addView(card, 0, LinearLayout.LayoutParams(
            ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT).apply {
            val m = Ui.dp(ctx, 6)
            setMargins(m, m, m, m)
        })
        shown[d.id] = card
        // Room for the screen behind: the oldest goes first.
        while (shown.size > MAX_SHOWN) dismiss(shown.keys.first())
        handler.postDelayed({ dismiss(d.id) }, left)
    }

    private fun dismiss(id: Int) {
        shown.remove(id)?.let { view.removeView(it) }
    }

    companion object {
        private const val LIFE_MS = 60_000L
        private const val MAX_SHOWN = 4
    }
}
