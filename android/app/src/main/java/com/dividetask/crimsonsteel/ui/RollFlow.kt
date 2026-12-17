package com.dividetask.crimsonsteel.ui

import android.app.Dialog
import android.content.Context
import android.view.Gravity
import android.view.View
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
 * A check's roll window (android_app.md → Rolling): the check's name, its TN
 * and Bonus on the same line, its dice, and Test Roll / Public Roll.
 *
 * A test roll is only shown on this device and may be rolled as often as the
 * player likes; Public Roll stays on offer after any number of them. A
 * player's public roll waits for the DM's Approve (the DM may set a
 * Circumstance or a fudge first); the approval only brings up the Roll
 * button, and the roll is thrown when the player taps it — once: after that
 * Replay throws the same dice again, never new ones. The DM tablet's own
 * public rolls need no approval.
 */
object RollFlow {

    /** Tap a Skill: the window, nothing rolled yet. */
    fun start(ctx: Context, characterName: String, request: RollSpec) = open(ctx, request, null)

    /** The window for a roll the server has already asked the DM about ([checkId]): it waits for the Approve. */
    fun awaiting(ctx: Context, request: RollSpec, checkId: String) = open(ctx, request, null, checkId)

    /** The window, starting [visibility]'s roll at once: for a pop-up that has its own Test Roll / Public Roll buttons. */
    fun roll(ctx: Context, characterName: String, request: RollSpec, visibility: RollVisibility) =
        open(ctx, request, visibility)

    fun paramsLine(dice: Int, tn: Int, startingValue: Int): String {
        val sv = when {
            startingValue > 0 -> ", S+$startingValue"
            startingValue < 0 -> ", S−${-startingValue}"
            else -> ""
        }
        return "$dice dice @ TN $tn$sv"
    }

    /** "TN 7, Bonus +1"; no Bonus when it is 0. */
    fun tnLine(tn: Int, bonus: Int): String =
        "TN $tn" + if (bonus != 0) ", Bonus ${if (bonus < 0) "-${-bonus}" else "+$bonus"}" else ""

    private fun open(ctx: Context, request: RollSpec, first: RollVisibility?, askedId: String? = null) {
        val dialog = Dialog(ctx, android.R.style.Theme_DeviceDefault_Dialog_NoActionBar)
        dialog.requestWindowFeature(Window.FEATURE_NO_TITLE)

        val root = Ui.vertical(ctx, 18).apply {
            background = Ui.rounded(Ui.BG, Ui.dpf(ctx, 14f), Ui.SURFACE_HI, Ui.dp(ctx, 1))
        }

        // The name at the left, the TN and Bonus in the centre, the roll's kind and state at the right.
        val head = Ui.horizontal(ctx).apply { gravity = Gravity.CENTER_VERTICAL }
        val titleView = Ui.text(ctx, titleCase(request.name), 22f, Ui.TEXT, bold = true)
        head.addView(titleView, Ui.weighted())
        val tnView = Ui.text(ctx, "", 20f, Ui.TEXT_DIM, bold = true).apply { gravity = Gravity.CENTER }
        head.addView(tnView, Ui.weighted())
        val badgeBox = LinearLayout(ctx).apply { gravity = Gravity.END or Gravity.CENTER_VERTICAL }
        val badgeView = Ui.text(ctx, "", 20f, Ui.TEXT, bold = true).apply {
            setPadding(Ui.dp(ctx, 12), Ui.dp(ctx, 4), Ui.dp(ctx, 12), Ui.dp(ctx, 4))
        }
        badgeBox.addView(badgeView)
        head.addView(badgeBox, Ui.weighted())
        root.addView(head, Ui.matchWidth())

        val diceView = DiceView(ctx).apply { bodyColor = Session.diceColor }
        root.addView(diceView, Ui.matchWidth(Ui.dp(ctx, 12)))

        val resultView = Ui.text(ctx, " ", 18f, Ui.TEXT, bold = true).apply { gravity = Gravity.CENTER }
        root.addView(resultView, Ui.matchWidth(Ui.dp(ctx, 6)))
        val detailView = Ui.text(ctx, " ", 14f, Ui.TEXT_DIM).apply { gravity = Gravity.CENTER }
        root.addView(detailView, Ui.matchWidth())

        val buttons = Ui.horizontal(ctx).apply { gravity = Gravity.END }
        val testB = Button(ctx).apply { text = "Test Roll" }
        val publicB = Button(ctx).apply { text = "Public Roll"; setTextColor(Ui.GOLD) }
        val rollB = Button(ctx).apply { text = "Roll"; setTextColor(Ui.GOLD) }
        val replayB = Button(ctx).apply { text = "Replay" }
        val close = Button(ctx).apply { text = "Close" }
        for (b in listOf(testB, publicB, rollB, replayB, close)) buttons.addView(b)
        root.addView(buttons, Ui.matchWidth(Ui.dp(ctx, 14)))

        fun show(vararg on: Button) {
            for (b in listOf(testB, publicB, rollB, replayB)) b.visibility = if (b in on && !(b == testB && request.loreAny)) View.VISIBLE else View.GONE
        }
        fun badge(text: String?, color: Int = Ui.SURFACE_HI) {
            badgeView.visibility = if (text == null) View.INVISIBLE else View.VISIBLE
            badgeView.text = text ?: ""
            badgeView.background = Ui.rounded(color, Ui.dpf(ctx, 12f))
        }

        var spec = request
        fun blank() {
            tnView.text = if (spec.loreAny && spec.diceCount == 0) "" else tnLine(spec.tn, spec.netBonus)
            diceView.startingValue = spec.startingValue
            diceView.showBlank(spec.diceCount)
            resultView.text = " "
            detailView.text = " "
        }
        var last: RollResult? = null
        fun throwDice(result: RollResult, then: () -> Unit) {
            last = result
            tnView.text = tnLine(spec.tn, spec.netBonus)
            diceView.startingValue = spec.startingValue
            resultView.text = " "
            detailView.text = " "
            for (b in listOf(testB, publicB, replayB)) b.isEnabled = false
            diceView.onSettled = {
                showResult(result, resultView, detailView)
                for (b in listOf(testB, publicB, replayB)) b.isEnabled = true
                then()
            }
            diceView.roll(result.dice, result.tn)
        }

        var checkId: String? = null
        var fudge: String? = null
        val handler = android.os.Handler(android.os.Looper.getMainLooper())

        fun testRoll() {
            spec = request
            badge("TEST ROLL", Ui.CRIMSON)
            show(testB, publicB)
            throwDice(Roller.roll(spec, RollVisibility.TEST)) {}
        }

        // Rolled once and logged for the DM (POST /dm/roll); from then on only Replay.
        fun publicRoll() {
            val result = Roller.roll(spec, RollVisibility.PUBLIC, fudge = fudge)
            badge("PUBLIC ROLL — sending…", Ui.CRIMSON)
            show(replayB)
            Session.sendRoll(result, checkId) { r -> badge(if (r.isSuccess) "PUBLIC ROLL" else "NOT sent", Ui.CRIMSON) }
            checkId = null
            throwDice(result) {}
        }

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
                            diceCount = st.diceCount ?: request.diceCount,
                            startingValue = st.startingValue ?: request.startingValue,
                            bonusPenaltyList = st.bonusPenaltyList ?: request.bonusPenaltyList)
                        fudge = st.fudge
                        badge("Approved", Ui.CRIMSON)
                        blank()
                        show(rollB)
                    }
                    "denied" -> {
                        checkId = null
                        badge("Not approved")
                        resultView.text = "The DM did not approve this roll."
                        show(testB, publicB)
                    }
                    else -> handler.postDelayed(poll!!, POLL_MS)
                }
            }
        }

        fun askPublic() {
            if (Session.sheet?.dmView == true) { spec = request; fudge = null; blank(); publicRoll(); return }
            spec = request
            blank()
            badge("Waiting for DM", Ui.CRIMSON)
            resultView.text = "Waiting for DM to calculate modifiers"
            show()
            Session.askCheck(request) { r ->
                r.onSuccess { id ->
                    checkId = id
                    if (dialog.isShowing) handler.postDelayed(poll!!, POLL_MS) else Session.cancelCheck(id)
                }
                r.onFailure { badge("NOT sent"); resultView.text = "Connection problem"; show(testB, publicB) }
            }
        }

        testB.setOnClickListener { testRoll() }
        publicB.setOnClickListener { askPublic() }
        rollB.setOnClickListener { publicRoll() }
        replayB.setOnClickListener { last?.let { throwDice(it) {} } }
        close.setOnClickListener { dialog.dismiss() }
        dialog.setOnDismissListener {
            handler.removeCallbacksAndMessages(null)
            checkId?.let { Session.cancelCheck(it) }
        }

        dialog.setContentView(root)
        dialog.window?.setLayout(
            (ctx.resources.displayMetrics.widthPixels * 0.94f).toInt(),
            ViewGroup.LayoutParams.WRAP_CONTENT,
        )
        dialog.window?.setBackgroundDrawableResource(android.R.color.transparent)
        dialog.show()

        badge(null)
        blank()
        show(testB, publicB)
        if (askedId != null) {
            checkId = askedId
            badge("Waiting for DM", Ui.CRIMSON)
            resultView.text = "Waiting for DM to calculate modifiers"
            show()
            handler.postDelayed(poll!!, POLL_MS)
            return
        }
        when (first) {
            RollVisibility.TEST -> if (request.loreAny) askPublic() else testRoll()
            RollVisibility.PUBLIC -> askPublic()
            null -> {}
        }
    }

    private const val POLL_MS = 1500L

    private fun titleCase(name: String) = name.split(' ').joinToString(" ") { w -> w.replaceFirstChar { it.uppercaseChar() } }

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
