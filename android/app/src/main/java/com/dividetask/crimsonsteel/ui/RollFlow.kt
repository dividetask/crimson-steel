package com.dividetask.crimsonsteel.ui

import android.app.AlertDialog
import android.app.Dialog
import android.content.Context
import android.view.Gravity
import android.view.ViewGroup
import android.view.Window
import android.widget.Button
import android.widget.LinearLayout
import com.dividetask.crimsonsteel.dice.RollSpec
import com.dividetask.crimsonsteel.dice.RollResult
import com.dividetask.crimsonsteel.dice.RollVisibility
import com.dividetask.crimsonsteel.dice.Roller
import com.dividetask.crimsonsteel.net.Session

/**
 * Tap a Skill / Check / Save -> ask "Public roll or Test roll?" -> show the
 * dice tumbling, then the result.
 *
 * A public roll is rolled once and cannot be re-rolled from the dialog, the
 * same rule as the web sheet's compact roll (so nobody can fish for a better
 * result). A player's public roll waits for the DM's Approve, so the DM may
 * fudge it first; the DM tablet's own rolls do not. A test roll can be rolled
 * again as often as the player likes.
 */
object RollFlow {

    fun start(ctx: Context, characterName: String, request: RollSpec) {
        val params = paramsLine(request.diceCount, request.tn, request.startingValue)
        AlertDialog.Builder(ctx, android.R.style.Theme_DeviceDefault_Dialog_Alert)
            .setTitle("Roll ${request.name}?")
            .setMessage(
                "$params\n\n" +
                    "Public roll: the DM approves it, then it is sent to the DM's Roll Log.\n" +
                    "Test roll: only shown on this device.",
            )
            .setPositiveButton(RollVisibility.PUBLIC.label) { _, _ ->
                showRoll(ctx, characterName, request, RollVisibility.PUBLIC)
            }
            .setNeutralButton(RollVisibility.TEST.label) { _, _ ->
                showRoll(ctx, characterName, request, RollVisibility.TEST)
            }
            .setNegativeButton("Cancel", null)
            .show()
    }

    /** Straight to the roll, for a pop-up that has its own Test Roll / Public Roll buttons. */
    fun roll(ctx: Context, characterName: String, request: RollSpec, visibility: RollVisibility) =
        showRoll(ctx, characterName, request, visibility)

    fun paramsLine(dice: Int, tn: Int, startingValue: Int): String {
        val sv = when {
            startingValue > 0 -> ", R+$startingValue"
            startingValue < 0 -> ", R−${-startingValue}"
            else -> ""
        }
        return "$dice dice @ TN $tn$sv"
    }

    private fun showRoll(ctx: Context, characterName: String, request: RollSpec, visibility: RollVisibility) {
        val dialog = Dialog(ctx, android.R.style.Theme_DeviceDefault_Dialog_NoActionBar)
        dialog.requestWindowFeature(Window.FEATURE_NO_TITLE)

        val root = Ui.vertical(ctx, 18).apply {
            background = Ui.rounded(Ui.BG, Ui.dpf(ctx, 14f), Ui.SURFACE_HI, Ui.dp(ctx, 1))
        }

        val badgeColor = if (visibility == RollVisibility.PUBLIC) Ui.CRIMSON else Ui.SURFACE_HI
        val badgeText = if (visibility == RollVisibility.TEST) "TEST ROLL — not sent" else "PUBLIC ROLL — sending…"
        val badge = Ui.text(ctx, badgeText, 12f, Ui.TEXT, bold = true).apply {
            background = Ui.rounded(badgeColor, Ui.dpf(ctx, 12f))
            setPadding(Ui.dp(ctx, 10), Ui.dp(ctx, 4), Ui.dp(ctx, 10), Ui.dp(ctx, 4))
        }
        root.addView(badge, LinearLayout.LayoutParams(
            ViewGroup.LayoutParams.WRAP_CONTENT, ViewGroup.LayoutParams.WRAP_CONTENT,
        ))

        val titleView = Ui.text(ctx, "", 22f, Ui.TEXT, bold = true)
        root.addView(titleView, Ui.matchWidth(Ui.dp(ctx, 12)))

        val diceView = DiceView(ctx).apply { bodyColor = com.dividetask.crimsonsteel.net.Session.diceColor }
        root.addView(diceView, Ui.matchWidth(Ui.dp(ctx, 12)))

        val startingView = Ui.text(ctx, "", 13f, Ui.TEXT_DIM).apply { gravity = Gravity.CENTER }
        root.addView(startingView, Ui.matchWidth())

        val resultView = Ui.text(ctx, " ", 18f, Ui.TEXT, bold = true).apply { gravity = Gravity.CENTER }
        root.addView(resultView, Ui.matchWidth(Ui.dp(ctx, 6)))
        val detailView = Ui.text(ctx, " ", 14f, Ui.TEXT_DIM).apply { gravity = Gravity.CENTER }
        root.addView(detailView, Ui.matchWidth())

        val buttons = Ui.horizontal(ctx).apply { gravity = Gravity.END }
        val again = Button(ctx).apply { text = "Roll again" }
        val close = Button(ctx).apply { text = "Close" }
        if (visibility == RollVisibility.TEST) buttons.addView(again)
        buttons.addView(close)
        root.addView(buttons, Ui.matchWidth(Ui.dp(ctx, 14)))

        var checkId: String? = null
        var spec = request
        fun doRoll(fudge: String? = null) {
            val result = Roller.roll(spec, visibility, fudge = fudge)
            if (visibility == RollVisibility.PUBLIC) {
                // Rolled once, then logged for the DM (POST /dm/roll), like the web compact roll.
                Session.sendRoll(result, checkId) { r ->
                    badge.text = if (r.isSuccess) "PUBLIC ROLL — sent to DM" else "PUBLIC ROLL — NOT sent (connection problem)"
                }
                checkId = null
            }
            titleView.text = title(request.name, result.tn)
            startingView.text = startingText(result.startingValue)
            resultView.text = " "
            detailView.text = " "
            again.isEnabled = false
            diceView.onSettled = {
                showResult(result, resultView, detailView)
                again.isEnabled = true
            }
            diceView.roll(result.dice, result.tn)
        }

        again.setOnClickListener { doRoll() }
        close.setOnClickListener { dialog.dismiss() }

        dialog.setContentView(root)
        dialog.window?.setLayout(
            (ctx.resources.displayMetrics.widthPixels * 0.94f).toInt(),
            ViewGroup.LayoutParams.WRAP_CONTENT,
        )
        dialog.window?.setBackgroundDrawableResource(android.R.color.transparent)
        dialog.show()

        if (visibility == RollVisibility.TEST || Session.sheet?.dmView == true) {
            doRoll()
            return
        }
        // A player's public roll: the DM approves it (maybe with a fudge), then the phone rolls.
        val handler = android.os.Handler(android.os.Looper.getMainLooper())
        titleView.text = title(request.name, request.tn)
        diceView.showBlank(request.diceCount)
        badge.text = "PUBLIC ROLL — waiting for the DM"
        var poll: Runnable? = null
        poll = Runnable {
            val id = checkId ?: return@Runnable
            Session.checkStatus(id) { r ->
                if (!dialog.isShowing) return@checkStatus
                val st = r.getOrNull() ?: Session.CheckStatus("waiting")
                when (st.status) {
                    "approved" -> {
                        // The DM may have set the roll's Circumstance: roll at what the server sent.
                        if (st.tn != null) spec = request.copy(tn = st.tn,
                            startingValue = st.startingValue ?: request.startingValue,
                            bonusPenaltyList = st.bonusPenaltyList ?: request.bonusPenaltyList)
                        doRoll(st.fudge)
                    }
                    "denied" -> {
                        checkId = null
                        badge.text = "PUBLIC ROLL — not approved"
                        resultView.text = "The DM did not approve this roll."
                    }
                    else -> handler.postDelayed(poll!!, POLL_MS)
                }
            }
        }
        Session.askCheck(request) { r ->
            r.onSuccess { id ->
                checkId = id
                if (dialog.isShowing) handler.postDelayed(poll!!, POLL_MS) else Session.cancelCheck(id)
            }
            r.onFailure { badge.text = "PUBLIC ROLL — NOT sent (connection problem)" }
        }
        dialog.setOnDismissListener {
            handler.removeCallbacksAndMessages(null)
            checkId?.let { Session.cancelCheck(it) }
        }
    }

    private const val POLL_MS = 1500L

    /** "Wisdom Check (TN 6)". */
    private fun title(name: String, tn: Int): String =
        name.split(' ').joinToString(" ") { w -> w.replaceFirstChar { it.uppercaseChar() } } + " (TN $tn)"

    private fun startingText(sv: Int): String = when {
        sv > 0 -> "Starts with $sv free success${if (sv == 1) "" else "es"}"
        sv < 0 -> "Starts with ${-sv} failure${if (sv == -1) "" else "s"}"
        else -> ""
    }

    private fun showResult(r: RollResult, resultView: android.widget.TextView, detailView: android.widget.TextView) {
        val noun = if (kotlin.math.abs(r.dois) == 1) "success" else "successes"
        // "Success (5 successes)", the outcome larger.
        val label = r.outcome.label
        resultView.text = android.text.SpannableString("$label (${r.dois} $noun)").apply {
            setSpan(android.text.style.RelativeSizeSpan(1.6f), 0, label.length, 0)
        }
        resultView.setTextColor(
            when (r.outcome) {
                com.dividetask.crimsonsteel.dice.Outcome.SUCCESS -> Ui.DIE_SUCCESS
                com.dividetask.crimsonsteel.dice.Outcome.FUMBLE -> Ui.DIE_FAIL
                com.dividetask.crimsonsteel.dice.Outcome.FAILURE -> Ui.TEXT
            },
        )
        val crits = if (r.criticalCount > 0) " · ${r.criticalCount} crit${if (r.criticalCount == 1) "" else "s"}" else ""
        detailView.text = crits.removePrefix(" · ").ifEmpty { " " }
    }
}
