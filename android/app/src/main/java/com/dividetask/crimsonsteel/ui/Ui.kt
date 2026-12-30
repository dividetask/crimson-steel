package com.dividetask.crimsonsteel.ui

import android.content.Context
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.view.Gravity
import android.view.View
import android.view.ViewGroup
import android.widget.LinearLayout
import android.widget.TextView
import kotlin.math.roundToInt

/** Colors and small view builders shared by every screen (the UI is built in code, not XML). */
object Ui {
    const val BG = 0xFF14161A.toInt()
    const val SURFACE = 0xFF22252B.toInt()
    const val SURFACE_HI = 0xFF2E323A.toInt()
    const val CRIMSON = 0xFF9F1D24.toInt()
    const val CRIMSON_DARK = 0xFF5A0E14.toInt()
    const val TEXT = 0xFFE5E7EB.toInt()
    const val TEXT_DIM = 0xFF9CA3AF.toInt()
    const val TEXT_FAINT = 0xFF6B7280.toInt()
    const val GOLD = 0xFFD4A84A.toInt()
    const val AMBER = 0xFFF59E0B.toInt()
    const val RED = 0xFFEF4444.toInt()

    /** Combat Pool dice the selected action would spend. */
    const val POOL_SELECTED = 0xFFFACC15.toInt()
    const val YELLOW = 0xFFFDE68A.toInt()

    /** Tier Colors (docs/common/ui/ui_conventions.md): red, orange, yellow, green, blue, purple — shades for a dark background. */
    private val TIER_COLORS = intArrayOf(
        0xFFEF5350.toInt(), 0xFFFF9800.toInt(), 0xFFFFEB3B.toInt(),
        0xFF66BB6A.toInt(), 0xFF42A5F5.toInt(), 0xFFAB47BC.toInt(),
    )

    fun tierColor(tier: Int): Int = TIER_COLORS.getOrElse(tier) { TEXT }

    /** Each Light Level's name in its glossary entry (the website's: style.css → .light-level). */
    val LIGHT_LEVEL_COLORS = mapOf(
        "Magical Darkness" to 0xFFC084FC.toInt(), "Darkness" to 0xFF7DA2F0.toInt(), "Dim" to 0xFFC99A6B.toInt(),
        "Normal" to 0xFFFFFFFF.toInt(), "Bright" to 0xFFFACC15.toInt(), "Magically Illuminated" to 0xFF67E8F9.toInt(),
    )

    // Die colors match public/style.css (.die.fail / .success / .crit).
    const val DIE_FAIL = 0xFFEF4444.toInt()
    const val DIE_SUCCESS = 0xFF22C55E.toInt()
    const val DIE_CRIT = 0xFF1E3A8A.toInt()
    const val DIE_NEUTRAL = 0xFFF3F4F6.toInt()
    const val DIE_ROLLING = 0xFFD6DCE0.toInt()

    // Dice are light, soft colours (each roller's own, docs/project/dice_colors.md);
    // the number printed on a stopped die shows what it counts for.
    const val NUM_SUCCESS = 0xFF166534.toInt() // dark green
    const val NUM_CRIT = 0xFF1E3A8A.toInt()    // deep blue
    const val NUM_FAIL = 0xFF991B1B.toInt()    // dark red (a 1)
    const val NUM_NEUTRAL = 0xFF374151.toInt() // dark grey (no effect, or still rolling)
    /** Until the server says otherwise: the player's own dice (sky) and the DM's (light grey). */
    const val DICE_DEFAULT = 0xFF93C5FD.toInt()
    const val DICE_DM = 0xFFD4D4D8.toInt()

    fun numberColor(value: Int, tn: Int): Int = when (com.dividetask.crimsonsteel.dice.DiceRules.dieState(value, tn)) {
        com.dividetask.crimsonsteel.dice.DieState.CRITICAL -> NUM_CRIT
        com.dividetask.crimsonsteel.dice.DieState.FAILURE -> NUM_FAIL
        com.dividetask.crimsonsteel.dice.DieState.SUCCESS -> NUM_SUCCESS
        com.dividetask.crimsonsteel.dice.DieState.NEUTRAL -> NUM_NEUTRAL
    }

    /**
     * A stopped die's border, so what it counts for reads at a glance: a
     * Success green, a Critical blue, a 1 red. A die with no effect has none.
     */
    fun resultBorder(value: Int, tn: Int): Int? = when (com.dividetask.crimsonsteel.dice.DiceRules.dieState(value, tn)) {
        com.dividetask.crimsonsteel.dice.DieState.CRITICAL -> 0xFF2563EB.toInt()
        com.dividetask.crimsonsteel.dice.DieState.FAILURE -> 0xFFDC2626.toInt()
        com.dividetask.crimsonsteel.dice.DieState.SUCCESS -> 0xFF16A34A.toInt()
        com.dividetask.crimsonsteel.dice.DieState.NEUTRAL -> null
    }

    /** "#RRGGBB" from the server, or null. */
    fun parseHex(s: String?): Int? =
        if (s == null || !Regex("#[0-9a-fA-F]{6}").matches(s)) null else (0xFF000000 or s.substring(1).toLong(16)).toInt()

    fun dp(ctx: Context, v: Int): Int = (v * ctx.resources.displayMetrics.density).roundToInt()
    fun dpf(ctx: Context, v: Float): Float = v * ctx.resources.displayMetrics.density

    fun text(
        ctx: Context,
        s: CharSequence,
        sizeSp: Float = 15f,
        color: Int = TEXT,
        bold: Boolean = false,
    ): TextView = TextView(ctx).apply {
        text = s
        textSize = sizeSp
        setTextColor(color)
        if (bold) setTypeface(typeface, Typeface.BOLD)
    }

    fun rounded(color: Int, radiusPx: Float, strokeColor: Int? = null, strokePx: Int = 0) =
        GradientDrawable().apply {
            setColor(color)
            cornerRadius = radiusPx
            if (strokeColor != null) setStroke(strokePx, strokeColor)
        }

    fun vertical(ctx: Context, padDp: Int = 0): LinearLayout = LinearLayout(ctx).apply {
        orientation = LinearLayout.VERTICAL
        val p = dp(ctx, padDp)
        setPadding(p, p, p, p)
    }

    fun horizontal(ctx: Context): LinearLayout = LinearLayout(ctx).apply {
        orientation = LinearLayout.HORIZONTAL
        gravity = Gravity.CENTER_VERTICAL
    }

    fun card(ctx: Context): LinearLayout = vertical(ctx, 12).apply {
        background = rounded(SURFACE, dpf(ctx, 10f))
    }

    fun sectionHeader(ctx: Context, s: String): TextView =
        text(ctx, s.uppercase(), 14f, GOLD, bold = true).apply {
            setPadding(dp(ctx, 4), dp(ctx, 18), 0, dp(ctx, 6))
        }

    fun matchWidth(topMarginPx: Int = 0) =
        LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT)
            .apply { topMargin = topMarginPx }

    fun weighted(weight: Float = 1f) =
        LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, weight)

    fun wrap(topMarginPx: Int = 0) =
        LinearLayout.LayoutParams(ViewGroup.LayoutParams.WRAP_CONTENT, ViewGroup.LayoutParams.WRAP_CONTENT)
            .apply { topMargin = topMarginPx }

    /**
     * [cells], [across] to a row, each the same width and [gapDp] apart; a short
     * last row keeps that width. [equalHeight]: every cell as tall as the
     * tallest in its row (tiles).
     */
    fun grid(ctx: Context, across: Int, cells: List<View>, gapDp: Int = 6, equalHeight: Boolean = false): LinearLayout {
        val grid = vertical(ctx)
        val gap = dp(ctx, gapDp)
        for (chunk in cells.chunked(across)) {
            val row = horizontal(ctx).apply { gravity = Gravity.TOP }
            if (equalHeight) {
                // A LinearLayout sizes a row of MATCH_PARENT cells only when every child is one: a
                // blank filler collapses a short row to nothing (Olga's lone Rage tile), and a
                // MATCH_PARENT filler stretches it down the screen. So no fillers: weightSum keeps
                // each cell a full row's width, the end padding stands for the missing gaps.
                row.weightSum = across.toFloat()
                if (chunk.size < across) row.setPaddingRelative(0, 0, (across - 1 - chunk.size) * gap, 0)
                for ((i, cell) in chunk.withIndex()) row.addView(cell, LinearLayout.LayoutParams(0,
                    ViewGroup.LayoutParams.MATCH_PARENT, 1f).apply { marginEnd = if (i < across - 1) gap else 0 })
            } else for (i in 0 until across) {
                val end = if (i < across - 1) gap else 0
                val cell = chunk.getOrNull(i)
                if (cell == null) filler(ctx, end).let { (v, lp) -> row.addView(v, lp) }
                else row.addView(cell, LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f).apply { marginEnd = end })
            }
            grid.addView(row, matchWidth(gap))
        }
        return grid
    }

    /**
     * A wide button drawn as text: gold-filled ([filled]) for the one thing to
     * do next or the choice that is on, outlined in gold otherwise.
     */
    fun bigButton(ctx: Context, label: CharSequence, filled: Boolean = false, sizeSp: Float = 14f, padDp: Int = 12,
                  onTap: () -> Unit): TextView =
        text(ctx, label, sizeSp, if (filled) BG else GOLD, bold = true).apply {
            gravity = Gravity.CENTER
            background = rounded(if (filled) GOLD else SURFACE_HI, dpf(ctx, 10f), GOLD, dp(ctx, 1))
            setPadding(dp(ctx, 6), dp(ctx, padDp), dp(ctx, 6), dp(ctx, padDp))
            makeTappable(this, ctx, onTap)
        }

    /** A small rounded text button ("History", "Back", "Claim"). */
    fun pill(ctx: Context, label: String, onTap: () -> Unit): TextView =
        text(ctx, label, 13f, GOLD, bold = true).apply {
            background = rounded(SURFACE_HI, dpf(ctx, 16f), GOLD, dp(ctx, 1))
            setPadding(dp(ctx, 14), dp(ctx, 8), dp(ctx, 14), dp(ctx, 8))
            makeTappable(this, ctx, onTap)
        }

    /** A choice among several: crimson with a gold edge when [on], faint and dead when not [enabled]. */
    fun chip(ctx: Context, label: String, on: Boolean, enabled: Boolean = true, color: Int = TEXT, edge: Int = SURFACE_HI,
             onTap: () -> Unit): TextView =
        text(ctx, label, 14f, if (enabled) color else TEXT_FAINT, bold = on).apply {
            setPadding(dp(ctx, 12), dp(ctx, 10), dp(ctx, 12), dp(ctx, 10))
            background = rounded(if (on) CRIMSON else BG, dpf(ctx, 8f), if (on) GOLD else edge, dp(ctx, 1))
            if (enabled) makeTappable(this, ctx, onTap)
        }

    /** "1 success", "3 successes", "-1 success". */
    fun successes(n: Int): String = "$n ${if (kotlin.math.abs(n) == 1) "success" else "successes"}"

    /**
     * An empty weighted cell that keeps a short row's buttons their width. Its
     * height is fixed at 0: a bare View asked to wrap its content takes all
     * the height on offer, which pushed the rows after it off the screen.
     */
    fun filler(ctx: Context, marginEndPx: Int = 0): Pair<View, LinearLayout.LayoutParams> =
        View(ctx) to LinearLayout.LayoutParams(0, 0, 1f).apply { marginEnd = marginEndPx }

    /** A tappable surface with a pressed state. */
    fun makeTappable(v: View, ctx: Context, onTap: () -> Unit) {
        v.isClickable = true
        v.isFocusable = true
        // The pressed ripple needs Android 6 (View.foreground); older devices (Fire 7) go without.
        if (android.os.Build.VERSION.SDK_INT >= 23) {
            val ta = ctx.obtainStyledAttributes(intArrayOf(android.R.attr.selectableItemBackground))
            v.foreground = ta.getDrawable(0)
            ta.recycle()
        }
        v.setOnClickListener { onTap() }
    }

    fun signed(n: Int): String = if (n >= 0) "+$n" else "−${-n}"

    /** The app version, as built (BuildConfig.VERSION_NAME, e.g. "v0.006 a (1a2b)"). */
    val versionName: String
        get() = runCatching { com.dividetask.crimsonsteel.BuildConfig.VERSION_NAME }.getOrDefault("?")

    /**
     * The bar at the top of every screen: [title] on the left, the app version
     * small and grey (so screenshots show which build they came from), and a
     * gear button that opens Settings when [onSettings] is given.
     */
    /**
     * Every screen's title bar: the title on the left; then, right-aligned,
     * Phase (DM tablet only), History, the build number and Settings.
     */
    fun topBar(ctx: Context, title: String, onSettings: (() -> Unit)?,
               onHistory: (() -> Unit)? = null, onPhase: (() -> Unit)? = null): Pair<LinearLayout, TextView> {
        val bar = horizontal(ctx).apply {
            setBackgroundColor(CRIMSON_DARK)
            setPadding(dp(ctx, 16), dp(ctx, 10), dp(ctx, 4), dp(ctx, 10))
            gravity = Gravity.CENTER_VERTICAL
        }
        val titleView = text(ctx, title, 24f, TEXT, bold = true).apply {
            maxLines = 1
            ellipsize = android.text.TextUtils.TruncateAt.END
        }
        bar.addView(titleView, weighted())
        for ((label, onTap) in listOfNotNull(onPhase?.let { "Phase" to it }, onHistory?.let { "History" to it })) {
            bar.addView(pill(ctx, label, onTap), LinearLayout.LayoutParams(LinearLayout.LayoutParams.WRAP_CONTENT,
                LinearLayout.LayoutParams.WRAP_CONTENT).apply { marginStart = dp(ctx, 8) })
        }
        bar.addView(text(ctx, versionName, 11f, 0xFF9E9E9E.toInt()).apply {
            setPadding(dp(ctx, 8), 0, dp(ctx, 4), 0)
        })
        if (onSettings != null) {
            val gear = text(ctx, "\u2699\uFE0E", 26f, TEXT).apply {
                gravity = Gravity.CENTER
                contentDescription = "Settings"
                setPadding(dp(ctx, 10), 0, dp(ctx, 10), 0)
            }
            makeTappable(gear, ctx, onSettings)
            bar.addView(gear, LinearLayout.LayoutParams(dp(ctx, 48), dp(ctx, 48)))
        }
        return Pair(bar, titleView)
    }

    /**
     * A dice-count picker: (lowest count − 1) plain dice, then one die button
     * per count. Every die up to [chosen] is lit. [choices]: (count, enabled, onTap).
     */
    fun diceStrip(ctx: Context, choices: List<Triple<Int, Boolean, () -> Unit>>, chosen: Int, speed: Int = 0,
                  perRow: Int = 10): View {
        val chips = mutableListOf<View>()
        // One die on the left for each die the action's Speed costs: lit with
        // the count, so 5 dice at Speed 1 shows 6 dice lit (the count still says 5).
        // A die that cannot be picked (the Speed, below the minimum, or
        // unaffordable) flashes red when tapped and does nothing else — the
        // tap must not reach the action card underneath (that would close it).
        fun refuse(chip: DieChip) = chip.setOnClickListener { chip.flash() }
        repeat(speed) { chips += DieChip(ctx, null, speed = true).apply { lit = chosen > 0; contentDescription = "Speed"; refuse(this) } }
        val first = choices.minOfOrNull { it.first } ?: 1
        for (n in 1 until first) chips += DieChip(ctx, null).apply { lit = n <= chosen; refuse(this) }
        for ((n, enabled, onTap) in choices.sortedBy { it.first }) {
            chips += DieChip(ctx, n).apply {
                lit = n <= chosen
                available = enabled
                contentDescription = "$n dice"
                if (enabled) makeTappable(this, ctx, onTap) else refuse(this)
            }
        }
        val grid = vertical(ctx)
        chips.chunked(perRow).forEach { rowChips ->
            val row = horizontal(ctx)
            rowChips.forEach { row.addView(it, weighted().apply { marginEnd = dp(ctx, 2) }) }
            // Empty places keep the dice their usual size in a short row. They are
            // 1 px tall: a plain View would grow to all the height on offer
            // (a huge empty box on a tablet).
            repeat(perRow - rowChips.size) {
                row.addView(View(ctx), LinearLayout.LayoutParams(0, 1, 1f).apply { marginEnd = dp(ctx, 2) })
            }
            grid.addView(row, matchWidth(dp(ctx, 2)))
        }
        return grid
    }
}
