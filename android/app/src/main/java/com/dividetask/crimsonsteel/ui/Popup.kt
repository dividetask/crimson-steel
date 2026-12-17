package com.dividetask.crimsonsteel.ui

import android.app.AlertDialog
import android.app.Dialog
import android.content.Context
import android.view.Gravity
import android.view.View
import android.view.ViewGroup
import android.view.Window
import android.widget.Button
import android.widget.LinearLayout
import android.widget.ScrollView

/** Every pop-up the app opens: the rounded panel, and Android's own alerts in the dark style. */
object Popup {
    /** A dialog and the rounded panel it is drawn in; [present] shows it. */
    fun shell(ctx: Context): Pair<Dialog, LinearLayout> {
        val dialog = Dialog(ctx, android.R.style.Theme_DeviceDefault_Dialog_NoActionBar)
        dialog.requestWindowFeature(Window.FEATURE_NO_TITLE)
        val root = Ui.vertical(ctx, 18).apply { background = Ui.rounded(Ui.BG, Ui.dpf(ctx, 14f), Ui.SURFACE_HI, Ui.dp(ctx, 1)) }
        return dialog to root
    }

    /** Shows [dialog] with [content], 94% of the screen wide at most [maxWidthDp]; [heightPx] null fits the content. */
    fun present(ctx: Context, dialog: Dialog, content: View, maxWidthDp: Int? = null, heightPx: Int? = null) {
        dialog.setContentView(content)
        val wide = (ctx.resources.displayMetrics.widthPixels * 0.94f).toInt()
        dialog.window?.setLayout(maxWidthDp?.let { minOf(wide, Ui.dp(ctx, it)) } ?: wide, heightPx ?: ViewGroup.LayoutParams.WRAP_CONTENT)
        dialog.window?.setBackgroundDrawableResource(android.R.color.transparent)
        dialog.show()
    }

    /** A scrolling pop-up, closed by Close or a tap outside. */
    fun show(ctx: Context, maxWidthDp: Int = 620, fill: (LinearLayout, Dialog) -> Unit) {
        val (dialog, root) = shell(ctx)
        fill(root, dialog)
        root.addView(Button(ctx).apply { text = "Close"; setOnClickListener { dialog.dismiss() } },
            Ui.wrap(Ui.dp(ctx, 12)).apply { gravity = Gravity.END })
        dialog.setCanceledOnTouchOutside(true)
        present(ctx, dialog, ScrollView(ctx).apply { addView(root) }, maxWidthDp)
    }

    fun alert(ctx: Context): AlertDialog.Builder = AlertDialog.Builder(ctx, android.R.style.Theme_DeviceDefault_Dialog_Alert)

    /** [title] and [message], with [yes] and Cancel. */
    fun confirm(ctx: Context, title: CharSequence?, message: CharSequence?, yes: String, onYes: () -> Unit) {
        alert(ctx).setTitle(title).setMessage(message)
            .setPositiveButton(yes) { _, _ -> onYes() }.setNegativeButton("Cancel", null).show()
    }

    /** One of [labels], by its place in the list. */
    fun pick(ctx: Context, title: CharSequence, labels: List<String>, onPick: (Int) -> Unit) {
        alert(ctx).setTitle(title).setItems(labels.toTypedArray()) { _, i -> onPick(i) }.setNegativeButton("Cancel", null).show()
    }

    /**
     * How many of [max]: a box per amount, five to a row, under 20 (author,
     * 2026-12-16); a number field from 20, starting at [initial]. One is not asked.
     */
    fun quantity(ctx: Context, title: String, max: Int, verb: String, initial: Int = 1, go: (Int) -> Unit) {
        if (max <= 1) { go(1); return }
        if (max < 20) {
            var dlg: AlertDialog? = null
            val boxes = (1..max).map { q ->
                Ui.bigButton(ctx, q.toString(), sizeSp = 20f, padDp = 14) { dlg?.dismiss(); go(q) }
            }
            val grid = Ui.grid(ctx, 5, boxes).apply { setPadding(Ui.dp(ctx, 20), Ui.dp(ctx, 12), Ui.dp(ctx, 20), 0) }
            dlg = alert(ctx).setTitle(title).setView(grid).setNegativeButton("Cancel", null).show()
            return
        }
        val field = numberField(ctx, initial)
        alert(ctx).setTitle("$title (up to $max)").setView(field)
            .setPositiveButton(verb) { _, _ -> go((field.text.toString().toIntOrNull() ?: initial).coerceIn(1, max)) }
            .setNegativeButton("Cancel", null).show()
    }

    fun numberField(ctx: Context, value: Int?, signed: Boolean = false) = android.widget.EditText(ctx).apply {
        inputType = android.text.InputType.TYPE_CLASS_NUMBER or (if (signed) android.text.InputType.TYPE_NUMBER_FLAG_SIGNED else 0)
        setText((value ?: 0).toString())
        selectAll()
    }
}
