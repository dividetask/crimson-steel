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
            startingValue > 0 -> ", S+$startingValue"
            startingValue < 0 -> ", S−${-startingValue}"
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

        // The title, with the roll's kind and state at the right of the same line, the same size.
        val badgeColor = if (visibility == RollVisibility.PUBLIC) Ui.CRIMSON else Ui.SURFACE_HI
        val badgeText = if (visibility == RollVisibility.TEST) "TEST ROLL" else "PUBLIC ROLL — sending…"
        val head = Ui.horizontal(ctx).apply { gravity = Gravity.CENTER_VERTICAL }
        val titleView = Ui.text(ctx, "", 22f, Ui.TEXT, bold = true)
        head.addView(titleView, Ui.weighted())
        val badge = Ui.text(ctx, badgeText, 22f, Ui.TEXT, bold = true).apply {
            gravity = Gravity.END
            background = Ui.rounded(badgeColor, Ui.dpf(ctx, 12f))
            setPadding(Ui.dp(ctx, 12), Ui.dp(ctx, 4), Ui.dp(ctx, 12), Ui.dp(ctx, 4))
        }
        head.addView(badge, LinearLayout.LayoutParams(ViewGroup.LayoutParams.WRAP_CONTENT, ViewGroup.LayoutParams.WRAP_CONTENT)
            .apply { marginStart = Ui.dp(ctx, 10) })
        root.addView(head, Ui.matchWidth())
        val paramsView = Ui.text(ctx, "", 16f, Ui.TEXT_DIM, bold = true)
        root.addView(paramsView, Ui.matchWidth(Ui.dp(ctx, 2)))

        val diceView = DiceView(ctx).apply { bodyColor = com.dividetask.crimsonsteel.net.Session.diceColor }
        root.addView(diceView, Ui.matchWidth(Ui.dp(ctx, 12)))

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
                    badge.text = if (r.isSuccess) "PUBLIC ROLL" else "NOT sent"
                }
                checkId = null
            }
            titleView.text = title(request.name, spec)
            paramsView.text = params(spec)
            diceView.startingValue = spec.startingValue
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
        titleView.text = title(request.name, request)
        paramsView.text = params(request)
        diceView.startingValue = request.startingValue
        diceView.showBlank(request.diceCount)
        badge.text = "Waiting for DM"
        resultView.text = "Waiting for DM to calculate modifiers"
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
                        badge.text = "Not approved"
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
            r.onFailure { badge.text = "NOT sent"; resultView.text = "Connection problem" }
        }
        dialog.setOnDismissListener {
            handler.removeCallbacksAndMessages(null)
            checkId?.let { Session.cancelCheck(it) }
        }
    }

    private const val POLL_MS = 1500L

    /** "Dungeoneering Check TN 9, S-1" (troubleshooting T-12). */
    private fun title(name: String, spec: RollSpec): String =
        name.split(' ').joinToString(" ") { w -> w.replaceFirstChar { it.uppercaseChar() } } + " TN ${spec.tn}" +
            if (spec.startingValue != 0) ", S${Ui.signed(spec.startingValue)}" else ""

    /** "8 Dice B-2   (Prowess 0, -2 Competency Penalty)". */
    fun params(spec: RollSpec): String {
        val head = "${spec.diceCount} Dice" + if (spec.netBonus != 0) " B${Ui.signed(spec.netBonus)}" else ""
        val parts = listOfNotNull(spec.prowess?.let { "Prowess $it" }) + modifierWords(spec.bonusPenaltyList)
        return if (parts.isEmpty()) head else "$head   (${parts.joinToString(", ")})"
    }

    /** "-2 Competency Penalty", "+1 Circumstance Bonus": each entry of a Bonus/Penalty list. */
    fun modifierWords(list: List<Pair<String, Int>>): List<String> = list.filter { it.second != 0 }.map { (type, v) ->
        "${Ui.signed(v)} $type ${if (v > 0) "Bonus" else "Penalty"}"
    }

    /** "Success (6 total, 7 Rolled - 1 Starting Failure)". */
    private fun tally(r: RollResult): String {
        val sv = r.startingValue
        if (sv == 0) return "${r.dois} total"
        val rolled = r.dois - sv
        val n = kotlin.math.abs(sv)
        val what = if (sv > 0) "Starting Success${if (n == 1) "" else "es"}" else "Starting Failure${if (n == 1) "" else "s"}"
        return "${r.dois} total, $rolled Rolled ${if (sv > 0) "+" else "-"} $n $what"
    }

    private fun showResult(r: RollResult, resultView: android.widget.TextView, detailView: android.widget.TextView) {
        val label = r.outcome.label
        resultView.text = android.text.SpannableString("$label (${tally(r)})").apply {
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
