package com.dividetask.crimsonsteel.ui

import android.app.Dialog
import android.content.Context
import android.text.TextUtils
import android.view.Gravity
import android.view.View
import android.view.ViewGroup
import android.view.Window
import android.widget.Button
import android.widget.FrameLayout
import android.widget.LinearLayout
import android.widget.ScrollView
import com.dividetask.crimsonsteel.data.FamilyVersion
import com.dividetask.crimsonsteel.data.SpellFamily

/**
 * Icon tiles in columns, as the sheet's Items are shown: the out-of-combat
 * screen's Consumables and Spell groups, and the Ritual pop-ups.
 */
object Tiles {
    /** [tiles], [across] to a row; every tile in a row as tall as the tallest. */
    fun grid(ctx: Context, across: Int, tiles: List<View>): View {
        val grid = Ui.vertical(ctx)
        for (chunk in tiles.chunked(across)) {
            val line = Ui.horizontal(ctx).apply { gravity = Gravity.TOP }
            for (t in chunk) line.addView(t, LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.MATCH_PARENT, 1f)
                .apply { marginEnd = Ui.dp(ctx, 6) })
            // Height 0: a bare View asked to match or wrap takes all the height on offer.
            repeat(across - chunk.size) { Ui.filler(ctx, Ui.dp(ctx, 6)).let { (v, lp) -> line.addView(v, lp) } }
            grid.addView(line, Ui.matchWidth(Ui.dp(ctx, 6)))
        }
        return grid
    }

    /**
     * One tile: the icon ([icon] null: an empty frame where one will go), its
     * name, and under it up to [subLines] of [sub]; [count] in the icon's corner;
     * [tiers] at the tile's top right, each in its Tier colour.
     */
    fun tile(ctx: Context, icon: String?, title: String, titleColor: Int = Ui.TEXT, sub: String? = null,
             subLines: Int = 3, count: String? = null, iconDp: Int = 40, dim: Boolean = false,
             tiers: List<Int> = emptyList(), onTap: () -> Unit): View {
        val t = Ui.vertical(ctx, 6).apply {
            gravity = Gravity.CENTER_HORIZONTAL
            background = Ui.rounded(Ui.SURFACE, Ui.dpf(ctx, 8f))
            if (dim) alpha = 0.5f
        }
        val pic = FrameLayout(ctx)
        if (icon != null) pic.addView(remoteImage(ctx, icon), FrameLayout.LayoutParams(Ui.dp(ctx, iconDp), Ui.dp(ctx, iconDp), Gravity.CENTER))
        else pic.addView(View(ctx).apply { background = Ui.rounded(Ui.BG, Ui.dpf(ctx, 6f), Ui.SURFACE_HI, Ui.dp(ctx, 1)) },
            FrameLayout.LayoutParams(Ui.dp(ctx, iconDp), Ui.dp(ctx, iconDp), Gravity.CENTER))
        count?.let {
            pic.addView(Ui.text(ctx, it, 12f, Ui.GOLD, bold = true).apply { setShadowLayer(3f, 0f, 0f, Ui.BG) },
                FrameLayout.LayoutParams(ViewGroup.LayoutParams.WRAP_CONTENT, ViewGroup.LayoutParams.WRAP_CONTENT, Gravity.BOTTOM or Gravity.END))
        }
        t.addView(pic, LinearLayout.LayoutParams(Ui.dp(ctx, iconDp + 8), Ui.dp(ctx, iconDp)))
        t.addView(Ui.text(ctx, title, 13f, titleColor, bold = true).apply {
            gravity = Gravity.CENTER; maxLines = 2; ellipsize = TextUtils.TruncateAt.END
        }, Ui.matchWidth(Ui.dp(ctx, 4)))
        if (!sub.isNullOrBlank()) t.addView(Ui.text(ctx, sub, 11f, Ui.TEXT_DIM).apply {
            gravity = Gravity.CENTER; maxLines = subLines; ellipsize = TextUtils.TruncateAt.END
        }, Ui.matchWidth(Ui.dp(ctx, 2)))
        if (tiers.isEmpty()) {
            Ui.makeTappable(t, ctx, onTap)
            return t
        }
        // In a frame, so the Tiers sit in the tile's corner; the frame takes the tile's background.
        val frame = FrameLayout(ctx).apply { background = t.background; alpha = t.alpha }
        t.background = null; t.alpha = 1f
        frame.addView(t, FrameLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.MATCH_PARENT))
        frame.addView(Ui.text(ctx, tierTag(tiers), 13f, Ui.TEXT, bold = true),
            FrameLayout.LayoutParams(ViewGroup.LayoutParams.WRAP_CONTENT, ViewGroup.LayoutParams.WRAP_CONTENT, Gravity.TOP or Gravity.END)
                .apply { topMargin = Ui.dp(ctx, 4); marginEnd = Ui.dp(ctx, 7) })
        Ui.makeTappable(frame, ctx, onTap)
        return frame
    }

    /** "0 2 3", each number in its Tier's colour (author, 2026-12-16). */
    fun tierTag(tiers: List<Int>): CharSequence = android.text.SpannableStringBuilder().apply {
        for ((i, tier) in tiers.distinct().sorted().withIndex()) {
            if (i > 0) append(" ")
            val at = length
            append(tier.toString())
            setSpan(android.text.style.ForegroundColorSpan(Ui.tierColor(tier)), at, length, 0)
        }
    }

    /** Spell groups as tiles (three across: a Spell needs more room than an Item), each with its description. */
    fun families(ctx: Context, families: List<SpellFamily>, onTap: (SpellFamily) -> Unit): View =
        grid(ctx, 3, families.map { f ->
            tile(ctx, f.icon, f.name, Ui.tierColor(f.tier), f.description, iconDp = 48,
                tiers = f.versions.map { it.tier }) { onTap(f) }
        })

    /** A pop-up as the sheet's: rounded, scrolling, closed by Close or a tap outside. */
    fun popup(ctx: Context, fill: (LinearLayout, Dialog) -> Unit) {
        val dialog = Dialog(ctx, android.R.style.Theme_DeviceDefault_Dialog_NoActionBar)
        dialog.requestWindowFeature(Window.FEATURE_NO_TITLE)
        val root = Ui.vertical(ctx, 18).apply { background = Ui.rounded(Ui.BG, Ui.dpf(ctx, 14f), Ui.SURFACE_HI, Ui.dp(ctx, 1)) }
        fill(root, dialog)
        root.addView(Button(ctx).apply { text = "Close"; setOnClickListener { dialog.dismiss() } },
            LinearLayout.LayoutParams(ViewGroup.LayoutParams.WRAP_CONTENT, ViewGroup.LayoutParams.WRAP_CONTENT)
                .apply { gravity = Gravity.END; topMargin = Ui.dp(ctx, 12) })
        dialog.setContentView(ScrollView(ctx).apply { addView(root) })
        dialog.setCanceledOnTouchOutside(true)
        val width = minOf((ctx.resources.displayMetrics.widthPixels * 0.94f).toInt(), Ui.dp(ctx, 620))
        dialog.window?.setLayout(width, ViewGroup.LayoutParams.WRAP_CONTENT)
        dialog.window?.setBackgroundDrawableResource(android.R.color.transparent)
        dialog.show()
    }

    /**
     * A Spell group's versions, each as the sheet's spell cards show it. With
     * [actionLabel], each version has that button ([action]); a version not
     * [FamilyVersion.allowed] has it greyed.
     */
    fun familyPopup(ctx: Context, f: SpellFamily, actionLabel: String? = null, detail: ((FamilyVersion) -> String)? = null,
                    action: ((FamilyVersion, Dialog) -> Unit)? = null) = popup(ctx) { root, dialog ->
        root.addView(Ui.text(ctx, f.name, 22f, Ui.tierColor(f.tier), bold = true))
        if (f.description.isNotBlank() && f.versions.size > 1)
            root.addView(Ui.text(ctx, f.description, 15f, Ui.TEXT_DIM), Ui.matchWidth(Ui.dp(ctx, 4)))
        for (v in f.versions) {
            val c = v.card
            root.addView(Ui.text(ctx, "${c.name}  ·  Tier ${v.tier}", 17f, Ui.tierColor(v.tier), bold = true), Ui.matchWidth(Ui.dp(ctx, 16)))
            c.school?.let { root.addView(Ui.text(ctx, it, 14f, Ui.TEXT_DIM, bold = true), Ui.matchWidth(Ui.dp(ctx, 2))) }
            if (c.meta.isNotBlank()) root.addView(Ui.text(ctx, c.meta, 13f, Ui.TEXT_DIM), Ui.matchWidth(Ui.dp(ctx, 2)))
            if (c.skills.isNotBlank()) root.addView(Ui.text(ctx, "Cast with ${c.skills}", 13f, Ui.TEXT_DIM), Ui.matchWidth(Ui.dp(ctx, 2)))
            if (c.description.isNotBlank()) root.addView(Ui.text(ctx, c.description, 15f, Ui.TEXT), Ui.matchWidth(Ui.dp(ctx, 6)))
            detail?.invoke(v)?.let { root.addView(Ui.text(ctx, it, 13f, Ui.GOLD), Ui.matchWidth(Ui.dp(ctx, 4))) }
            if (actionLabel != null && action != null) root.addView(Button(ctx).apply {
                text = actionLabel
                isEnabled = v.allowed
                setTextColor(if (v.allowed) Ui.GOLD else Ui.TEXT_FAINT)
                setOnClickListener { action(v, dialog) }
            }, LinearLayout.LayoutParams(ViewGroup.LayoutParams.WRAP_CONTENT, ViewGroup.LayoutParams.WRAP_CONTENT)
                .apply { gravity = Gravity.END; topMargin = Ui.dp(ctx, 4) })
        }
    }
}
