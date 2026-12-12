package com.dividetask.crimsonsteel.ui

import android.app.Dialog
import android.content.Context
import android.view.ViewGroup
import android.view.Window
import android.widget.Button
import android.widget.LinearLayout
import com.dividetask.crimsonsteel.net.Session

/**
 * Start Combat asks this tablet to roll Initiative (docs/project/android_app.md
 * → Roll Initiative): one card, one button for every Character it rolls for.
 * The server rolled the dice at Start Combat (the DM may have fudged them);
 * the button throws them here only, not on the other tablets.
 */
object InitiativeRollCard {
    private var open: Dialog? = null

    fun show(ctx: Context, names: List<String>, onRolled: () -> Unit) {
        if (open?.isShowing == true) return
        val dialog = Dialog(ctx, android.R.style.Theme_DeviceDefault_Dialog_NoActionBar)
        dialog.requestWindowFeature(Window.FEATURE_NO_TITLE)
        dialog.setCancelable(false)
        val root = Ui.vertical(ctx, 18).apply {
            background = Ui.rounded(Ui.BG, Ui.dpf(ctx, 14f), Ui.SURFACE_HI, Ui.dp(ctx, 1))
        }
        root.addView(Ui.text(ctx, "Roll Initiative", 22f, Ui.GOLD, bold = true), Ui.matchWidth())
        val rows = Ui.vertical(ctx)
        root.addView(rows, Ui.matchWidth(Ui.dp(ctx, 8)))
        if (names.size > 1) names.forEach { rows.addView(Ui.text(ctx, it, 15f, Ui.TEXT), Ui.matchWidth(Ui.dp(ctx, 4))) }
        val button = Button(ctx).apply { text = "Roll Initiative"; setTextColor(Ui.GOLD) }
        root.addView(button, LinearLayout.LayoutParams(ViewGroup.LayoutParams.WRAP_CONTENT, ViewGroup.LayoutParams.WRAP_CONTENT)
            .apply { topMargin = Ui.dp(ctx, 14) })

        button.setOnClickListener {
            button.isEnabled = false
            Session.rollInitiative { r ->
                val rolls = r.getOrNull()
                if (rolls == null || rolls.isEmpty()) {
                    // Rolled already (the DM's Roll All): nothing left to throw.
                    dialog.dismiss(); open = null; onRolled(); return@rollInitiative
                }
                rows.removeAllViews()
                for ((name, dice) in rolls) {
                    if (rolls.size > 1) rows.addView(Ui.text(ctx, name, 15f, Ui.TEXT, bold = true), Ui.matchWidth(Ui.dp(ctx, 8)))
                    val view = DiceView(ctx).apply { bodyColor = Session.diceColor }
                    rows.addView(view, Ui.matchWidth(Ui.dp(ctx, 4)))
                    // No Target Number: every die shows as rolled.
                    view.roll(dice, 1)
                }
                button.text = "Close"
                button.isEnabled = true
                button.setOnClickListener { dialog.dismiss(); open = null; onRolled() }
            }
        }
        dialog.setContentView(root)
        dialog.window?.setLayout((ctx.resources.displayMetrics.widthPixels * 0.94f).toInt(), ViewGroup.LayoutParams.WRAP_CONTENT)
        dialog.window?.setBackgroundDrawableResource(android.R.color.transparent)
        dialog.show()
        open = dialog
    }
}
