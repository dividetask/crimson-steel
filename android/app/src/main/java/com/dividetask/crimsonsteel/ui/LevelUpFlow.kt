package com.dividetask.crimsonsteel.ui

import android.app.Dialog
import android.content.Context
import android.text.InputFilter
import android.view.Gravity
import android.view.View
import android.view.ViewGroup
import android.view.Window
import android.widget.Button
import android.widget.CheckBox
import android.widget.EditText
import android.widget.LinearLayout
import android.widget.ScrollView
import android.widget.TextView
import com.dividetask.crimsonsteel.data.LevelUpQuestion
import com.dividetask.crimsonsteel.data.LevelUpStep
import com.dividetask.crimsonsteel.net.ApiException
import com.dividetask.crimsonsteel.net.Session

/**
 * Level up on the phone (docs/project/level_up.md). The server asks one
 * question at a time and holds every rule; the app shows the question and
 * sends the answers back.
 */
object LevelUpFlow {
    /** Between the values of a "many" answer (LevelUpWizard::SEPARATOR on the server). */
    private const val SEPARATOR = ";"

    /** [onTaken] runs once the level is taken. */
    fun start(ctx: Context, onTaken: () -> Unit) = Flow(ctx, onTaken).open()

    private class Flow(private val ctx: Context, private val onTaken: () -> Unit) {
        private val dialog = Dialog(ctx, android.R.style.Theme_DeviceDefault_Dialog_NoActionBar)
        private val root = Ui.vertical(ctx, 18).apply {
            background = Ui.rounded(Ui.BG, Ui.dpf(ctx, 14f), Ui.SURFACE_HI, Ui.dp(ctx, 1))
        }

        /** The step on screen; null until the server's first answer. */
        private var step: LevelUpStep? = null
        private var busy = false

        fun open() {
            dialog.requestWindowFeature(Window.FEATURE_NO_TITLE)
            dialog.setContentView(root)
            // A stray tap beside a long list must not lose the answers given so far.
            dialog.setCanceledOnTouchOutside(false)
            val width = minOf((ctx.resources.displayMetrics.widthPixels * 0.94f).toInt(), Ui.dp(ctx, 480))
            dialog.window?.setLayout(width, ViewGroup.LayoutParams.WRAP_CONTENT)
            dialog.window?.setBackgroundDrawableResource(android.R.color.transparent)
            dialog.show()
            show(null)
            ask(emptyList())
        }

        /** Send [answers]; the server answers with the question they lead to. */
        private fun ask(answers: List<String>) {
            if (busy) return
            setBusy(true)
            Session.levelUpStep(answers) { r ->
                setBusy(false)
                if (!dialog.isShowing) return@levelUpStep
                r.onSuccess {
                    step = it
                    show(null)
                }.onFailure { show(reason(it)) }
            }
        }

        private fun take(answers: List<String>) {
            if (busy) return
            setBusy(true)
            Session.takeLevel(answers) { r ->
                setBusy(false)
                r.onSuccess {
                    dialog.dismiss()
                    onTaken()
                }.onFailure { if (dialog.isShowing) show(reason(it)) }
            }
        }

        private fun reason(e: Throwable): String = (e as? ApiException)?.error ?: "Connection problem"

        private fun setBusy(on: Boolean) {
            busy = on
            root.alpha = if (on) 0.5f else 1f
        }

        /** Rebuild the dialog from [step]; [notice] is a request that failed or a level that was refused. */
        private fun show(notice: String?) {
            root.removeAllViews()
            root.addView(Ui.text(ctx, "Level up", 20f, Ui.GOLD, bold = true))
            val s = step
            for (line in s?.summary.orEmpty()) {
                root.addView(Ui.text(ctx, line, 14f, Ui.TEXT_DIM), Ui.matchWidth(Ui.dp(ctx, 4)))
            }
            (notice ?: s?.error)?.let {
                root.addView(Ui.text(ctx, it, 14f, Ui.AMBER, bold = true), Ui.matchWidth(Ui.dp(ctx, 10)))
            }

            val buttons = Ui.horizontal(ctx).apply { gravity = Gravity.END }
            buttons.addView(button("Cancel") { dialog.dismiss() })
            if (s == null) {
                // The first request failed: nothing to go back to.
                if (notice != null) buttons.addView(button("Try again") { ask(emptyList()) })
            } else {
                if (s.answers.isNotEmpty()) buttons.addView(button("Back") { ask(s.answers.dropLast(1)) })
                val q = s.question
                if (q == null) {
                    root.addView(Ui.text(ctx, "Take this level? It cannot be taken back.", 16f, Ui.TEXT, bold = true),
                        Ui.matchWidth(Ui.dp(ctx, 14)))
                    buttons.addView(button("Level up") { take(s.answers) })
                } else {
                    question(q, s.answers, buttons)
                }
            }
            root.addView(buttons, Ui.matchWidth(Ui.dp(ctx, 14)))
        }

        private fun question(q: LevelUpQuestion, answers: List<String>, buttons: LinearLayout) {
            val title = Ui.text(ctx, q.title, 17f, Ui.TEXT, bold = true)
            when (q.kind) {
                "text" -> {
                    root.addView(title, Ui.matchWidth(Ui.dp(ctx, 14)))
                    val input = EditText(ctx).apply {
                        setSingleLine()
                        filters = arrayOf<InputFilter>(InputFilter.LengthFilter(40))
                        setTextColor(Ui.TEXT)
                    }
                    root.addView(input, Ui.matchWidth(Ui.dp(ctx, 6)))
                    buttons.addView(button("Next") {
                        val typed = input.text.toString().trim()
                        if (typed.isNotEmpty()) ask(answers + typed)
                    })
                }
                "many" -> {
                    val picked = mutableSetOf<String>()
                    val boxes = mutableListOf<CheckBox>()
                    val tally = Ui.text(ctx, "", 14f, Ui.TEXT_DIM)
                    val next = button("Next") {
                        ask(answers + q.options.filter { it.value in picked }.joinToString(SEPARATOR) { it.value })
                    }
                    // Exactly the count: at the count the other boxes lock, and only then does Next open.
                    fun sync() {
                        val full = picked.size >= q.count
                        boxes.forEach { it.isEnabled = it.isChecked || !full }
                        next.isEnabled = picked.size == q.count
                        tally.text = "${picked.size} of ${q.count}"
                    }
                    val head = Ui.horizontal(ctx)
                    head.addView(title, Ui.weighted())
                    head.addView(tally)
                    root.addView(head, Ui.matchWidth(Ui.dp(ctx, 14)))
                    val list = Ui.vertical(ctx)
                    var group: String? = null
                    for (o in q.options) {
                        val g = o.group
                        if (g != null && g != group) list.addView(groupHeader(g))
                        group = g
                        val box = CheckBox(ctx).apply {
                            text = o.label
                            textSize = 16f
                            setTextColor(Ui.TEXT)
                            setOnCheckedChangeListener { _, on ->
                                if (on) picked.add(o.value) else picked.remove(o.value)
                                sync()
                            }
                        }
                        boxes.add(box)
                        list.addView(box, Ui.matchWidth())
                    }
                    root.addView(scrolling(list), shrinking())
                    buttons.addView(next)
                    sync()
                }
                else -> {
                    root.addView(title, Ui.matchWidth(Ui.dp(ctx, 14)))
                    val list = Ui.vertical(ctx)
                    var group: String? = null
                    for (o in q.options) {
                        val g = o.group
                        if (g != null && g != group) list.addView(groupHeader(g))
                        group = g
                        val row = Ui.text(ctx, o.label, 16f, Ui.TEXT).apply {
                            setPadding(Ui.dp(ctx, 8), Ui.dp(ctx, 12), Ui.dp(ctx, 8), Ui.dp(ctx, 12))
                        }
                        Ui.makeTappable(row, ctx) { ask(answers + o.value) }
                        list.addView(row, Ui.matchWidth())
                    }
                    root.addView(scrolling(list), shrinking())
                }
            }
        }

        private fun button(label: String, onTap: () -> Unit): Button = Button(ctx).apply {
            text = label
            setOnClickListener { onTap() }
        }

        private fun groupHeader(s: String): TextView =
            Ui.text(ctx, s.uppercase(), 12f, Ui.TEXT_FAINT, bold = true).apply {
                setPadding(Ui.dp(ctx, 8), Ui.dp(ctx, 12), 0, Ui.dp(ctx, 2))
            }

        private fun scrolling(content: View): ScrollView = ScrollView(ctx).apply { addView(content) }

        /** As tall as its list, giving way (the list then scrolls) when the dialog would outgrow the screen. */
        private fun shrinking(): LinearLayout.LayoutParams =
            LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT, 1f)
                .apply { topMargin = Ui.dp(ctx, 6) }
    }
}
