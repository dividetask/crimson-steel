package com.dividetask.crimsonsteel.ui

import android.app.AlertDialog
import android.content.Context
import android.view.Gravity
import android.view.View
import android.widget.Button
import android.widget.LinearLayout
import com.dividetask.crimsonsteel.data.ActionCategory
import com.dividetask.crimsonsteel.data.DiceChoice
import com.dividetask.crimsonsteel.data.Initiative
import com.dividetask.crimsonsteel.data.SkillCategory
import com.dividetask.crimsonsteel.data.SkillChoice
import com.dividetask.crimsonsteel.data.InitiativeEntry
import com.dividetask.crimsonsteel.data.Stat
import com.dividetask.crimsonsteel.data.TurnOption
import com.dividetask.crimsonsteel.net.Session

/**
 * The first tab (Initiative / Encounter), docs/project/android_app.md → Combat and Social Encounter.
 *
 * Combat, top to bottom: pinned, "INITIATIVE — ROUND n" and whose turn it is (a tap shows the
 * turn order with each creature's conditions); the Active Box — one of an Approval Request (DM),
 * a Pending Roll or Choice, Your Turn (Abilities, Mundane, Items) or the Recent Action; pinned at
 * the bottom, the player's own row with *Waiting for …* or End Turn.
 *
 * Social Encounter: the Downtime bar (title, date, the sun or moon), the Scene, the Recent
 * Action, then the second box (an Approval Request, what waits on the player, else Skills and
 * actions without Move; the DM's group checks and time controls).
 *
 * Picking an action and its dice sends a *request* to the DM. Nothing is spent until the DM
 * resolves it, so the pool shown here subtracts this turn's pending requests.
 */
class InitiativeScreen(ctx: Context, onError: (Throwable) -> Unit) : LiveScreen<Initiative>(ctx, onError) {

    private var selectedKey: String? = null
    private var selectedDice: Int? = null
    /** The Skill picked for a spell that offers several; null is the first. */
    private var selectedSkill: String? = null
    private var selectedTarget: Int? = null
    /** The target map is shown; tapping a target on it hides it (the Show map button brings it back). */
    private var mapOpen = true
    /** The option picked on each choice prompt, until it is sent (task id -> value). */
    private val promptPick = mutableMapOf<String, String>()
    /** The Status row opened (combatant id), the whole initiative order shown, the action group opened. */
    private var statusOpen: Int? = null
    private var orderOpen = false
    private var openCategory: String? = null
    private var openGroup: String? = null
    /** What to bring to the top of the screen once rebuilt: an option's key, or "group:<name>". */
    private var scrollTarget: String? = null
    /** Outcomes already seen here, so the player's own resets their options once. */
    private val seenNews = mutableSetOf<String>()
    private var newsPrimed = false
    private var wasMyTurn = false
    private var lastActing: Int? = null
    private var busy = false
    /** The DM tablet: the same screen, for whichever creature the DM is playing (DmView). */
    private var dmMode = false
    /** The fudge picked for each request before it is approved (flow id -> fudge). */
    private val requestFudge = mutableMapOf<String, String>()
    private val requestCircumstance = mutableMapOf<String, Int>()
    private val requestLore = mutableMapOf<String, String>()

    /** The last Initiative state written to the debug log (written only when it changes). */
    private var lastInitLog = ""

    /** History is on screen in place of the live view; [history] is null while it loads. */
    private var historyOpen = false
    private var history: List<com.dividetask.crimsonsteel.data.HistoryEntry>? = null
    private var historyFailed = false
    /** The view just changed (History opened or closed): start it from the top. */
    private var toTop = false

    override fun fetch(done: (Result<Pair<Initiative, String>>) -> Unit) = Session.initiative { r ->
        r.onSuccess { (d, _) ->
            // A step waiting on the player comes before looking back.
            if (historyOpen && d.prompts.any { it.waiting }) { historyOpen = false; toTop = true }
            if (historyOpen) loadHistory()
            // Before any new dice are thrown: a turn that ended takes the old ones off the screen.
            d.tableClears?.let { RollTable.sync(it) }
            throwShared(d)
            // The DM finished this player's action: close what they had open.
            val mineDone = d.news.filter { it.yours && seenNews.add(it.flowId) }
            if (newsPrimed && mineDone.isNotEmpty()) { clearSelection(); openGroup = null; openTile = null; orderOpen = false }
            d.news.forEach { seenNews.add(it.flowId) }
            newsPrimed = true
            // A new turn starts with everything closed and nothing selected.
            // On the DM tablet every creature's turn is "mine": a new acting creature is a new turn.
            val acting = d.order.firstOrNull { it.acting }?.combatantId
            if ((d.myTurn && !wasMyTurn) || (d.dm != null && acting != lastActing)) {
                orderOpen = false; openGroup = null; openTile = null; clearSelection()
            }
            wasMyTurn = d.myTurn
            lastActing = acting
            val initLog = "combat ${d.combatActive}, acting $acting, roll ${d.initiativeRoll}, waiting ${d.initiativeWaiting}"
            if (d.combatActive && acting == null && initLog != lastInitLog) com.dividetask.crimsonsteel.debug.DebugLog.i("initiative", initLog)
            lastInitLog = initLog
        }
        done(r)
    }

    /** Combat Pool asked for this turn but not spent yet: requests, plus attacks in progress (spent when the DM commits). */
    private fun pending(d: Initiative) = d.requests.sumOf { it.poolCost } + d.flows.sumOf { it.poolCost }
    private fun poolLeft(d: Initiative) = (d.pool?.current ?: 0) - pending(d)
    // Out of combat Main Actions are not counted (T-08): only the Combat Pool.
    private fun mainLeft(d: Initiative): Int? = if (!d.combatActive) null else
        d.mainActionsRemaining?.takeIf { it >= 0 }?.let {
            it - d.requests.count { r -> r.category == ActionCategory.MAIN } - d.flows.count { f -> f.isMainAction }
        }

    /** Full round attack still on: nothing but weapon attacks asked for this turn (Move / Main-action spell / Item end it). */
    private fun fullRound(d: Initiative) = d.weaponAttacksOnly &&
        d.requests.none { it.category == ActionCategory.MAIN } && d.flows.none { it.breaksFullRound }
    /** Mana less everything pending, as the pool is: requests, and casts under way (spent when the DM commits). */
    private fun manaLeft(d: Initiative): Int? = d.mana?.let { m -> m.current - d.requests.sumOf { it.manaCost } - d.flows.sumOf { it.manaCost } }

    override fun build(d: Initiative): View {
        dmMode = d.dm != null
        if (historyOpen) return historyView()
        val col = Ui.vertical(ctx, 12)
        if (toTop) { toTop = false; scrollToTop(col) }
        if (!d.combatActive) {
            encounterBody(col, d)
            return col
        }
        d.dm?.let { dmTools(col, d, it) }
        if (d.dm != null && d.initiativePending) {
            // Start Combat waits on the players' tablets; Roll All rolls the rest
            // (encounter_design.md → Rolling Initiative).
            val card = Ui.card(ctx)
            card.addView(Button(ctx).apply {
                text = "Roll Initiative for Players"
                setTextColor(Ui.GOLD)
                isEnabled = !busy
                setOnClickListener { send { Session.dmRollAllInitiative(it) } }
            }, Ui.wrap())
            col.addView(card, Ui.matchWidth())
        }
        if (d.dm != null && d.initiativeReady) {
            // Every roll is up and stays on every screen until the DM hands the first turn over.
            col.addView(Ui.bigButton(ctx, "Start Combat", filled = true, sizeSp = 18f, padDp = 14) {
                send { Session.dmStartFirstTurn(it) }
            }, Ui.matchWidth(Ui.dp(ctx, 10)))
        }
        activeBox(col, d)
        return col
    }

    /**
     * The Active Box (android_app.md → Combat): one thing at a time, first that applies —
     * an Approval Request (DM), a Pending Roll or Pending Choice, the turn's saves before it
     * starts, Your Turn, else the Recent Action. A Recent Action stays until a newer one, the
     * player's turn or a roll of theirs replaces it (author, 2026-12-19).
     */
    private fun activeBox(col: LinearLayout, d: Initiative) {
        if (approvalBox(col, d)) return
        if (pendingBox(col, d)) return
        val acting = d.order.find { it.acting }
        if (acting == null) {
            latestCard(col, d)
            // combat.md → 1. Rolling Initiative ⑦: once this tablet has rolled, who has not.
            if (d.initiativeRoll == null && d.initiativeWaiting.isNotEmpty())
                col.addView(Ui.text(ctx, "Waiting for: ${andList(d.initiativeWaiting)}", 15f, Ui.TEXT_DIM), Ui.matchWidth(Ui.dp(ctx, 6)))
            initiativeRollSection(col, d)
            // ⑥ Free actions are open before the first turn too.
            if (d.options.isNotEmpty()) actionPanel(col, d)
            return
        }
        if (d.awaitingStart) {
            if (d.dm != null) {
                dmTurnSaves(col, d.turnSaves, d.turnEnding)
                // Roll takes Start Turn's place until every save is rolled.
                val toRoll = d.turnSaves.any { !it.rolled }
                col.addView(Ui.bigButton(ctx, if (toRoll) "Roll" else if (d.turnEnding) "End Turn" else "Start Turn", filled = true, sizeSp = 18f, padDp = 14) {
                    send { if (toRoll) Session.dmRollSaves(null, it) else Session.dmStartTurn(it) }
                }, Ui.matchWidth(Ui.dp(ctx, 14)))
                // Saves, start of turn and End Turn in one tap, for a creature that does nothing.
                if (!d.turnEnding) col.addView(Ui.bigButton(ctx, "Automate Turn", sizeSp = 16f) {
                    val go = { send { Session.dmAutomateTurn(it) } }
                    // A player's turn is theirs: never automated by a stray tap.
                    if (acting.isPc) AlertDialog.Builder(ctx).setMessage("Automate ${acting.name}'s turn? Their saves are rolled and their turn ends.")
                        .setPositiveButton("Automate") { _, _ -> go() }.setNegativeButton("Cancel", null).showFit()
                    else go()
                }, Ui.matchWidth(Ui.dp(ctx, 10)))
            } else playerTurnSaves(col, d.turnSaves)
            return
        }
        if (d.myTurn) {
            actionPanel(col, d)
            return
        }
        latestCard(col, d)
        // On another creature's turn: Free actions (Rage…) and the Spells cast as a Reaction.
        if (d.options.isNotEmpty() || d.busy) actionPanel(col, d)
    }

    /** Approve / Deny taken on this tablet, kept until the server answers (ApprovalOutbox). */
    private fun approvalKey(r: com.dividetask.crimsonsteel.data.DmRequest) = "request:${r.id}"

    /** An action changes stage (rolls approved, then damage): each stage is its own approval. */
    private fun approvalKey(a: com.dividetask.crimsonsteel.data.DmAction) =
        "action:${a.flowId}:${a.confirm}:${a.riderConfirm}:${a.commit}:${a.live}:" +
            a.rolls.joinToString(",") { "${it.taskId}/${it.locked}/${it.successes}/${it.status}" }

    /**
     * Approval Request (DM only): the first request or action waiting on the DM, one at a time.
     * Once answered it gives way to the next at once; the answer is sent in the background.
     */
    private fun approvalBox(col: LinearLayout, d: Initiative): Boolean {
        val dm = d.dm ?: return false
        ApprovalOutbox.prune(dm.requests.map { approvalKey(it) } + dm.actions.map { approvalKey(it) })
        val left = dm.requests.filter { !ApprovalOutbox.answered(approvalKey(it)) }.map { requestCard(it) } +
            dm.actions.filter { !ApprovalOutbox.answered(approvalKey(it)) }.map { dmActionCard(it) }
        if (left.isEmpty()) return false
        if (left.size > 1) col.addView(Ui.text(ctx, "1 of ${left.size} waiting", 13f, Ui.TEXT_DIM).apply { gravity = Gravity.END },
            Ui.matchWidth())
        col.addView(left.first(), Ui.matchWidth(Ui.dp(ctx, 4)))
        return true
    }

    /**
     * Pending Roll / Pending Choice: what waits on this tablet's input (a roll; a defense, a
     * shield, Luck). The first one only; the next comes up once it is answered.
     */
    private fun pendingBox(col: LinearLayout, d: Initiative): Boolean {
        if (d.prompts.isEmpty()) return false
        val rolls = d.prompts.filter { it.kind == "roll" && it.roll != null }
        myRollTasks = rolls.map { it.taskId }.toSet()
        val first = d.prompts.firstOrNull { it.waiting } ?: d.prompts.first()
        if (first in rolls && first.step == "roll:save") {
            // Your saves (cards.md → Saves): a line per save, one Roll for them all, then Automate saves.
            val own = rolls.filter { it.step == "roll:save" }
            col.addView(rollCard(own.firstOrNull { it.waiting } ?: own.last(), own), Ui.matchWidth())
            if (d.awaitingStart) playerTurnSaves(col, d.turnSaves)
            return true
        }
        if (first in rolls) {
            val own = rolls.filter { it.flowId == first.flowId }
            val primary = own.firstOrNull { it.waiting } ?: own.last()
            col.addView(pendingRollCard(primary, own) ?: rollCard(primary, own), Ui.matchWidth())
        } else col.addView(promptCard(first), Ui.matchWidth())
        return true
    }

    /**
     * Who this tablet waits on, for the bottom bar; null when it waits on nobody (its own turn,
     * nothing under way: End Turn instead).
     */
    private fun waitingOn(d: Initiative): List<String>? {
        val acting = d.order.find { it.acting }
        if (acting == null) return d.initiativeWaiting.ifEmpty { listOf("the DM") }
        if (!d.myTurn) return listOf(acting.name)
        if (d.awaitingStart) return listOf("the DM")
        val players = d.flows.flatMap { f -> f.steps.filter { it.status == "waiting" }.map { it.owner } }
        val dmToo = d.requests.isNotEmpty() || d.flows.any { f -> f.stage == "declare" || f.steps.any { it.status == "submitted" } }
        val names = (players + if (dmToo || (d.busy && players.isEmpty())) listOf("the DM") else emptyList()).distinct()
        // Waiting on this tablet only: the red first tab says it (frame.md).
        return names.ifEmpty { null }
    }

    /**
     * Start Combat (android_app.md → Roll Initiative): a Roll Initiative button while this
     * tablet has some to roll, thrown over the screen like any roll; then its dice, plain.
     */
    private fun initiativeRollSection(col: LinearLayout, d: Initiative) {
        d.initiativeRoll?.let { names ->
            col.addView(Ui.bigButton(ctx, "Roll Initiative", filled = true, sizeSp = 18f, padDp = 14) {
                if (!busy) {
                    busy = true
                    Session.rollInitiative { r ->
                        busy = false
                        r.onSuccess { rolls -> throwInitiative(rolls) }
                        afterChange(r.map { })
                    }
                }
            }, Ui.matchWidth(Ui.dp(ctx, 14)))
            if (names.size > 1) col.addView(Ui.text(ctx, andList(names), 14f, Ui.TEXT_DIM).apply { gravity = Gravity.CENTER },
                Ui.matchWidth(Ui.dp(ctx, 4)))
        }
        // Every tablet's Rolls, first to last, then who still rolls (greyed dice); a server from before the board sends only its own.
        val board = d.initiativeBoard.ifEmpty { d.initiativeRolled }
        if (board.isEmpty()) return
        val card = Ui.card(ctx)
        for (r in board) {
            val row = Ui.horizontal(ctx).apply { gravity = Gravity.CENTER_VERTICAL }
            row.addView(Ui.text(ctx, r.name, 15f, if (r.rolled) Ui.TEXT else Ui.TEXT_DIM, bold = r.rolled),
                LinearLayout.LayoutParams(Ui.dp(ctx, 120), LinearLayout.LayoutParams.WRAP_CONTENT))
            row.addView(DiceView(ctx).apply {
                neutral = true; perRow = 10; alignStart = true
                if (r.rolled) { bodyColor = r.color ?: Session.diceColor; show(r.dice, 1) }
                else { bodyColor = Ui.SURFACE_HI; showBlank(r.diceCount) }
            }, Ui.weighted())
            r.hpBar?.let { row.addView(HpBarView.row(ctx, it), Ui.wrap().apply { leftMargin = Ui.dp(ctx, 8) }) }
            card.addView(row, Ui.matchWidth(Ui.dp(ctx, 4)))
        }
        col.addView(card, Ui.matchWidth(Ui.dp(ctx, 10)))
    }

    private fun throwInitiative(rolls: List<com.dividetask.crimsonsteel.data.RolledInitiative>) {
        val act = ctx as? android.app.Activity ?: return
        val zones = rolls.map { r -> RollTable.Zone("init:${r.name}", r.name, r.color ?: Session.diceColor, neutral = true) }
        RollTable.clear()
        for (r in rolls)
            RollTable.throwDice(act, "initiative", zones, "init:${r.name}", r.dice, null, r.dice, 1, 0, title = "Initiative")
    }

    /**
     * Recent Action (android_app.md → Combat): one line saying what just happened — no dice; History
     * has those. The player's own roll card (a prompt) already shows its action.
     */
    private fun latestCard(col: LinearLayout, d: Initiative) {
        val l = d.latest ?: return
        if (d.prompts.any { it.flowId == l.action.flowId }) return
        val line = listOf(l.text, l.action.headline, l.action.actionLine).firstOrNull { !it.isNullOrBlank() } ?: return
        val card = Ui.vertical(ctx, 8).apply { background = Ui.rounded(Ui.SURFACE, Ui.dpf(ctx, 8f)) }
        card.addView(Ui.text(ctx, line, 15f, if (l.yours) Ui.GOLD else Ui.TEXT, bold = true), Ui.matchWidth())
        col.addView(card, Ui.matchWidth(Ui.dp(ctx, 6)))
    }

    /** "Olga", "Olga and Stumpy", "Olga, Lysander, and Stumpy". */
    private fun andList(names: List<String>) = when (names.size) {
        1 -> names[0]
        2 -> "${names[0]} and ${names[1]}"
        else -> names.dropLast(1).joinToString(", ") + ", and " + names.last()
    }

    // --- Out of combat (troubleshooting T-08; android_app.md → Social Encounter) ----------

    /**
     * Under the Downtime bar: the Scene, then the Recent Action when there is one, then the
     * second box — an Approval Request (DM), what waits on this tablet, else the skills and
     * actions (the DM's group checks and time controls).
     */
    private fun encounterBody(col: LinearLayout, d: Initiative) {
        d.scene?.let { col.addView(sceneCard(it), Ui.matchWidth()) }
        latestCard(col, d)
        if (approvalBox(col, d)) return
        if (pendingBox(col, d)) return
        outOfCombat(col, d)
    }

    private fun outOfCombat(col: LinearLayout, d: Initiative) {
        if (dmMode) {
            d.dm?.let { dmTools(col, d, it) }
            // None in the combat phase; a check made covers the panel until dismissed (author, 2026-12-26).
            if (d.phase != "combat") {
                val made = d.dm?.groupChecks?.lastOrNull()
                if (made != null) {
                    col.addView(Ui.sectionHeader(ctx, "Group checks"))
                    col.addView(dmGroupCheckCard(made), Ui.matchWidth(Ui.dp(ctx, 6)))
                } else d.dm?.groupPanel?.let { groupPanel(col, it) }
            }
            timeControls(col)
        }
        // A public check covers the buttons: its Roll, who is still rolling it, or its result,
        // until rolled and dismissed (author, 2026-12-26).
        val asked = d.groupChecks
        val dt = d.downtime
        dt?.let { vitalsCard(col, d, it.vitals) }
        if (asked.isNotEmpty()) {
            col.addView(Ui.sectionHeader(ctx, "Checks from the DM"))
            for (g in asked) col.addView(groupCheckCard(g), Ui.matchWidth(Ui.dp(ctx, 6)))
            return
        }
        d.loot?.let { lootSection(col, d, it) }
        if (dt == null) {
            if (!dmMode) col.addView(Ui.text(ctx, "Not in the encounter.", 16f, Ui.TEXT_DIM), Ui.matchWidth(Ui.dp(ctx, 6)))
            return
        }
        if (!dmMode && d.skillCategories.isNotEmpty()) skillCategorySection(col, d.skillCategories, d.characterName, oneRow = true)
        if (dt.casting.isNotEmpty()) {
            col.addView(Ui.sectionHeader(ctx, "Casting"))
            val card = Ui.card(ctx)
            for (c in dt.casting) card.addView(Ui.text(ctx, c, 15f, Ui.TEXT), Ui.matchWidth(Ui.dp(ctx, 2)))
            col.addView(card, Ui.matchWidth())
        }
        actionPanel(col, d)
    }

    /** The Ritual pop-up: a tile per Spell group, then its versions, each with Draw. */
    private fun ritualPicker(dt: com.dividetask.crimsonsteel.data.Downtime) = Popup.show(ctx) { root, dialog ->
        root.addView(Ui.text(ctx, "Rituals", 22f, Ui.TEXT, bold = true))
        root.addView(Tiles.families(ctx, dt.ritualFamilies) { f ->
            Tiles.familyPopup(ctx, f, "Draw", { v -> "${v.time} \u00b7 ${v.gold} gp \u00b7 ${v.mana} Mana" + if (v.allowed) "" else " \u00b7 above your Tier" }) { v, inner ->
                Popup.confirm(ctx, "Draw ${v.card.name}?",
                    "Takes ${v.time} and costs ${v.gold} gp (you have ${dt.ritualGold} gp with the Party's) and ${v.mana} Mana. Neither is refunded.", "Draw") {
                    inner.dismiss(); dialog.dismiss()
                    send { Session.drawRitual(v.card.name, it) }
                }
            }
        }, Ui.matchWidth(Ui.dp(ctx, 8)))
    }

    /** The downtime card's numbers, two to a line: HP and Mana, magic toxicity and Combat Pool; then damage, Afflictions and Effects. */
    private fun vitalsCard(col: LinearLayout, d: Initiative, v: com.dividetask.crimsonsteel.data.DowntimeVitals) {
        val card = Ui.card(ctx).apply { setPadding(Ui.dp(ctx, 12), Ui.dp(ctx, 8), Ui.dp(ctx, 12), Ui.dp(ctx, 8)) }
        fun cell(label: String, value: String, color: Int = Ui.TEXT): View = Ui.horizontal(ctx).apply {
            addView(Ui.text(ctx, label, 14f, Ui.TEXT_DIM), Ui.weighted())
            addView(Ui.text(ctx, value, 15f, color, bold = true))
        }
        val cells = buildList {
            add(cell("HP", "${v.hp} / ${v.hpMax}" + if (v.tempHp > 0) " +${v.tempHp}" else "", if (v.hp * 2 < v.hpMax) Ui.DIE_FAIL else Ui.TEXT))
            if (v.manaMax > 0) add(cell("Mana", "${v.mana} / ${v.manaMax}"))
            add(cell("Toxicity", "${v.toxicity} / ${v.toxicityThreshold}",
                if (v.toxicity >= v.toxicityThreshold && v.toxicityThreshold > 0) Ui.DIE_FAIL else Ui.TEXT))
            d.pool?.let { add(cell("Combat Pool", "${poolLeft(d)} / ${it.max}")) }
        }
        for ((i, pair) in cells.chunked(2).withIndex()) {
            val row = Ui.horizontal(ctx)
            row.addView(pair[0], Ui.weighted().apply { marginEnd = Ui.dp(ctx, 24) })
            if (pair.size > 1) row.addView(pair[1], Ui.weighted()) else Ui.filler(ctx).let { (f, lp) -> row.addView(f, lp) }
            card.addView(row, Ui.matchWidth(if (i == 0) 0 else Ui.dp(ctx, 4)))
        }
        val dmg = listOf("Minor" to v.minor, "Moderate" to v.moderate, "Major" to v.major).filter { it.second > 0 }
        val notes = buildList {
            if (dmg.isNotEmpty()) add(Ui.text(ctx, android.text.SpannableStringBuilder("Damage: ").apply {
                // The web HP bar's colours by severity (author, 2026-12-16).
                dmg.forEachIndexed { i, (sev, n) ->
                    if (i > 0) append(", ")
                    val at = length
                    append("$sev $n")
                    setSpan(android.text.style.ForegroundColorSpan(SEVERITY_COLORS.getValue(sev)), at, length, 0)
                }
            }, 13f, Ui.TEXT, bold = true))
            if (v.abilityDamage.isNotEmpty()) add(Ui.text(ctx, v.abilityDamage.joinToString(", "), 13f, Ui.AMBER))
            if (v.afflictions.isNotEmpty()) add(Ui.text(ctx, v.afflictions.joinToString(", "), 13f, Ui.DIE_FAIL))
            if (v.effects.isNotEmpty()) add(Ui.text(ctx, v.effects.joinToString(", "), 13f, Ui.GOLD))
        }
        for (n in notes) card.addView(n, Ui.matchWidth(Ui.dp(ctx, 4)))
        col.addView(card, Ui.matchWidth(Ui.dp(ctx, 8)))
    }

    /** Consumable tiles to a row: four on a phone, more on a tablet. */
    private fun consumablesAcross(): Int = maxOf(4, (ctx.resources.displayMetrics.run { widthPixels / density } / 120).toInt())

    private fun consumableTile(icon: String?, name: String, quantity: Int, dim: Boolean = false, onTap: () -> Unit): View =
        Tiles.tile(ctx, icon, name, count = if (quantity > 1) "\u00d7$quantity" else null, dim = dim, onTap = onTap)

    /** The item's description and its buttons (Quaff, Read, Throw / Apply, Use; Give); then who, then a confirmation. */
    private fun itemDialog(d: Initiative, item: com.dividetask.crimsonsteel.data.DowntimeItem) {
        val body = Ui.vertical(ctx, 20)
        val text = listOf(item.description, item.spellDescription).filter { it.isNotBlank() }.distinct().joinToString("\n\n")
            .ifEmpty { item.spell ?: "" }
        if (text.isNotBlank()) body.addView(Ui.text(ctx, text, 15f, Ui.TEXT))
        d.downtime?.vitals?.takeIf { item.toxicity > 0 }?.let { v ->
            body.addView(Ui.text(ctx, "Magic toxicity: ${v.toxicity} (threshold ${v.toxicityThreshold}) \u2014 this adds ${item.toxicity}",
                13f, if (v.toxicity + item.toxicity > v.toxicityThreshold) Ui.DIE_FAIL else Ui.TEXT, bold = true), Ui.matchWidth(Ui.dp(ctx, 8)))
        }
        val dialog = Popup.alert(ctx)
            .setCustomTitle(itemTitle(item, item.name))
            .setView(android.widget.ScrollView(ctx).apply { addView(body) })
            .setNegativeButton("Cancel", null)
            .create()
        val row = Ui.horizontal(ctx)
        for (v in item.verbs + "Give") row.addView(Button(ctx).apply {
            this.text = v
            setTextColor(Ui.GOLD)
            setOnClickListener {
                dialog.dismiss()
                if (v == "Give") giveItem(d, item) else pickItemTarget(d, item, v)
            }
        }, Ui.weighted().apply { marginEnd = Ui.dp(ctx, 6) })
        body.addView(row, Ui.matchWidth(Ui.dp(ctx, 12)))
        dialog.showFit()
    }

    /** Everyone in the encounter but the creature acting. */
    private fun othersHere(d: Initiative): List<InitiativeEntry> {
        val me = if (dmMode) Session.dmActorId else d.order.find { it.isYou }?.combatantId
        return d.order.filter { it.combatantId != me }
    }

    /** Give it to anyone else in the encounter, a player's Character or an NPC; the DM approves (author, 2026-12-15). */
    private fun giveItem(d: Initiative, item: com.dividetask.crimsonsteel.data.DowntimeItem) {
        val others = othersHere(d)
        if (others.isEmpty()) { toast("Nobody else is in the encounter"); return }
        Popup.pick(ctx, "Give ${item.name} to", others.map { it.name }) { i ->
            val to = others[i]
            Popup.quantity(ctx, "Give how many?", item.quantity, "Give") { q ->
                busy = true
                Session.giveItem(item.ref, to.combatantId, q) { r ->
                    busy = false
                    afterChange(r)
                }
            }
        }
    }

    private fun pickItemTarget(d: Initiative, item: com.dividetask.crimsonsteel.data.DowntimeItem, verb: String) {
        val others = othersHere(d)
        if (item.thrown) {
            Popup.pick(ctx, "$verb ${item.name} at", others.map { it.name } + "An object") { i ->
                if (i == others.size) confirmItem(d, item, verb, null, "an object", atObject = true)
                else confirmItem(d, item, verb, others[i].combatantId, others[i].name)
            }
            return
        }
        if (item.selfOnly || others.isEmpty()) { confirmItem(d, item, verb, null, "yourself"); return }
        Popup.pick(ctx, "$verb ${item.name} on", listOf("Yourself") + others.map { it.name }) { i ->
            if (i == 0) confirmItem(d, item, verb, null, "yourself")
            else confirmItem(d, item, verb, others[i - 1].combatantId, others[i - 1].name)
        }
    }

    /** [title] in the item's Tier colour, *Tier 1* under it (author, 2026-12-16); plain for a mundane item. */
    private fun itemTitle(item: com.dividetask.crimsonsteel.data.DowntimeItem, title: String, sub: String? = null): View = Ui.vertical(ctx).apply {
        setPadding(Ui.dp(ctx, 24), Ui.dp(ctx, 18), Ui.dp(ctx, 24), 0)
        val color = item.tier?.let { Ui.tierColor(it) } ?: Ui.TEXT
        addView(Ui.text(ctx, title, 20f, color, bold = true))
        item.tier?.let { addView(Ui.text(ctx, "Tier $it", 14f, color, bold = true), Ui.matchWidth(Ui.dp(ctx, 2))) }
        sub?.let { addView(Ui.text(ctx, it, 15f, Ui.TEXT_DIM), Ui.matchWidth(Ui.dp(ctx, 8))) }
    }

    /**
     * *How many dice?* out of combat: the same d10 picker as an action card
     * (action_panel.md → How many dice?), then [verb].
     */
    private fun pickDice(title: View, choices: List<com.dividetask.crimsonsteel.data.DiceChoice>, verb: String, go: (Int) -> Unit) {
        val speed = choices.firstOrNull()?.let { it.poolCost - it.dice }?.coerceAtLeast(0) ?: 0
        val box = Ui.vertical(ctx, 20)
        box.addView(Ui.text(ctx, "How many dice?", 13f, Ui.TEXT, bold = true), Ui.matchWidth())
        val stripBox = Ui.vertical(ctx)
        box.addView(stripBox, Ui.matchWidth(Ui.dp(ctx, 4)))
        val cost = Ui.text(ctx, "", 12f, Ui.TEXT_DIM)
        box.addView(cost, Ui.matchWidth(Ui.dp(ctx, 4)))
        var chosen = 0
        var dialog: android.app.AlertDialog? = null
        fun draw() {
            stripBox.removeAllViews()
            stripBox.addView(Ui.diceStrip(ctx, choices.map { c -> Triple(c.dice, c.affordable) { chosen = c.dice; draw() } }, chosen, speed = speed),
                Ui.matchWidth())
            cost.text = if (speed > 0 && chosen > 0) "$chosen dice + Speed $speed = ${chosen + speed} Combat Pool dice" else ""
            dialog?.getButton(android.app.AlertDialog.BUTTON_POSITIVE)?.isEnabled = chosen > 0
        }
        draw()
        dialog = Popup.alert(ctx).setCustomTitle(title).setView(box)
            .setPositiveButton(verb) { _, _ -> go(chosen) }
            .setNegativeButton("Cancel", null).showFit()
        draw()
    }

    private fun confirmItem(d: Initiative, item: com.dividetask.crimsonsteel.data.DowntimeItem, verb: String, targetId: Int?, who: String,
                            atObject: Boolean = false) {
        val line = if (who == "yourself") null else if (item.thrown) "At $who." else "On $who."
        // Thrown: a thrown weapon's attack (author, 2026-12-16) — its dice, then the DM; at an object the roll window waits for the Approve.
        if (item.thrown) {
            if (item.throwDice.none { it.affordable }) { toast("Not enough Combat Pool"); return }
            pickDice(itemTitle(item, "$verb ${item.name}?", line), item.throwDice, verb) { n ->
                busy = true
                Session.throwItem(item.ref, if (atObject) null else targetId, n) { r ->
                    busy = false
                    r.getOrNull()?.let { (id, spec) -> RollFlow.awaiting(ctx, spec, id) }
                    afterChange(r.map { })
                }
            }
            return
        }
        // One that rolls goes to the DM as an action: it needs its dice, as in combat.
        val choices = if (item.rolls) d.options.find { it.key == "item:item:${item.ref}" }?.dice.orEmpty() else emptyList()
        if (choices.any { it.affordable }) {
            pickDice(itemTitle(item, "$verb ${item.name}?", line), choices, verb) { n ->
                send { done -> Session.useItem(item.ref, targetId, done, atObject, n) }
            }
            return
        }
        Popup.alert(ctx)
            .setCustomTitle(itemTitle(item, "$verb ${item.name}?"))
            .setMessage(line)
            .setPositiveButton(verb) { _, _ -> send { done -> Session.useItem(item.ref, targetId, done, atObject) } }
            .setNegativeButton("Cancel", null).showFit()
    }

    private fun lootSection(col: LinearLayout, d: Initiative, loot: com.dividetask.crimsonsteel.data.Loot) {
        col.addView(Ui.sectionHeader(ctx, "Loot"))
        val card = Ui.card(ctx)
        if (loot.items.isEmpty()) card.addView(Ui.text(ctx, "The pile is empty.", 15f, Ui.TEXT_DIM))
        for (item in loot.items) {
            val row = Ui.horizontal(ctx).apply { gravity = Gravity.CENTER_VERTICAL }
            row.addView(Ui.text(ctx, item.name + if (item.quantity > 1) "  \u00d7${item.quantity}" else "", 15f, Ui.TEXT), Ui.weighted())
            if (!dmMode || Session.dmActorId != null) row.addView(pill("Claim") { lootQuantity(item, "Claim") { q ->
                send { done -> Session.lootClaim(item.index, q, done) } } })
            row.addView(View(ctx), LinearLayout.LayoutParams(Ui.dp(ctx, 6), 1))
            row.addView(pill("Give") { giveLoot(loot, item) })
            card.addView(row, Ui.matchWidth(Ui.dp(ctx, 6)))
        }
        if (loot.items.isNotEmpty()) {
            val label = when {
                dmMode -> "Loot"
                loot.voted -> "Loot (${loot.votes}/${loot.voters})"
                else -> "Loot" + if (loot.votes > 0) " (${loot.votes}/${loot.voters})" else ""
            }
            val sweep = Ui.bigButton(ctx, label, filled = true, sizeSp = 16f) {
                if (!loot.voted) Popup.confirm(ctx, "Send what is left to the Sell Pile?",
                    if (dmMode) null else "It goes once every player has pressed Loot.", "Loot") { send { Session.lootSweep(it) } }
            }
            if (loot.voted) sweep.background = Ui.rounded(Ui.TEXT_FAINT, Ui.dpf(ctx, 10f))
            card.addView(sweep, Ui.matchWidth(Ui.dp(ctx, 10)))
        }
        col.addView(card, Ui.matchWidth())
    }

    private fun lootQuantity(item: com.dividetask.crimsonsteel.data.LootItem, verb: String, go: (Int) -> Unit) =
        Popup.quantity(ctx, "$verb how many ${item.name}?", item.quantity, verb, initial = item.quantity, go = go)

    private fun giveLoot(loot: com.dividetask.crimsonsteel.data.Loot, item: com.dividetask.crimsonsteel.data.LootItem) {
        Popup.pick(ctx, "Give ${item.name} to", loot.giveTo.map { it.second }) { i ->
            lootQuantity(item, "Give") { q -> send { done -> Session.lootGive(item.index, loot.giveTo[i].first, q, done) } }
        }
    }

    // --- Group checks (lib/routes/group_checks.rb) ------------------------------------

    /** A player's part of the DM's public check: Roll, then the dice and the outcome. */
    private fun groupCheckCard(g: com.dividetask.crimsonsteel.data.GroupCheckPrompt): View {
        val card = Ui.card(ctx)
        val body = Ui.vertical(ctx)
        if (g.watching) {
            body.addView(Ui.text(ctx, g.title, 18f, Ui.TEXT, bold = true))
            body.addView(Ui.text(ctx, "${waitingLine(g.waitingFor)} to roll", 16f, Ui.TEXT_DIM), Ui.matchWidth(Ui.dp(ctx, 4)))
            body.addView(pill("Dismiss") { send { Session.dismissGroupCheck(g.id, it) } }, Ui.wrap().apply { topMargin = Ui.dp(ctx, 8) })
            card.addView(body)
            return card
        }
        // The name at the left, "TN 7, Bonus +1" in the centre (a Lore check has none).
        val head = Ui.horizontal(ctx).apply { gravity = Gravity.CENTER_VERTICAL }
        head.addView(Ui.text(ctx, g.title, 18f, Ui.TEXT, bold = true), Ui.weighted())
        head.addView(Ui.text(ctx, g.params ?: "", 17f, Ui.TEXT_DIM, bold = true).apply { gravity = Gravity.CENTER }, Ui.weighted())
        head.addView(View(ctx), LinearLayout.LayoutParams(0, 0, 1f))
        body.addView(head, Ui.matchWidth())
        // Small dice, so the whole check fits on the screen (author, 2026-12-21).
        val dv = DiceView(ctx).apply { perRow = 12; alignStart = true; bodyColor = Session.diceColor; colorByResult = true; startingValue = g.startingValue }
        val dice = g.dice
        if (dice == null) dv.showBlank(g.diceCount)
        else if (shownRolling.add("gc:${g.id}")) dv.roll(dice, g.tn) else dv.show(dice, g.tn)
        body.addView(dv, Ui.matchWidth(Ui.dp(ctx, 6)))
        if (dice == null) {
            body.addView(Ui.bigButton(ctx, "Roll", filled = true, sizeSp = 18f) { send { Session.rollGroupCheck(g.id, it) } },
                Ui.matchWidth(Ui.dp(ctx, 8)))
        } else {
            g.outcome?.let { body.addView(Ui.text(ctx, it, 18f, if (it == "Success") Ui.DIE_SUCCESS else Ui.DIE_FAIL, bold = true),
                Ui.matchWidth(Ui.dp(ctx, 6))) }
            for (a in g.against) body.addView(Ui.text(ctx, a, 15f, Ui.TEXT), Ui.matchWidth(Ui.dp(ctx, 2)))
            if (g.waitingFor.isNotEmpty())
                body.addView(Ui.text(ctx, "${waitingLine(g.waitingFor)} to roll", 15f, Ui.TEXT_DIM), Ui.matchWidth(Ui.dp(ctx, 4)))
        }
        if (dice != null) {
            val foot = Ui.horizontal(ctx)
            foot.addView(pill("Replay") { dv.roll(dice, g.tn) })
            foot.addView(pill("Dismiss") { send { Session.dismissGroupCheck(g.id, it) } }, Ui.wrap().apply { leftMargin = Ui.dp(ctx, 8) })
            body.addView(foot, Ui.wrap().apply { topMargin = Ui.dp(ctx, 8) })
        }
        card.addView(body)
        return card
    }

    /** "Waiting for Stumpy", "Waiting for Stumpy and Lysander". */
    private fun waitingLine(names: List<String>) = "Waiting for " + when (names.size) {
        0 -> "the others"
        1 -> names[0]
        else -> names.dropLast(1).joinToString(", ") + " and " + names.last()
    }

    /**
     * The DM tablet's group checks: Silent / Public; the first row (All,
     * All PCs, All NPCs, or any creatures); the second row (None, or any creatures); a
     * Circumstance for the first row (its inverse for the second); then a Skill — or, with a
     * second row, an opposed pair (first row's Skill / second row's Skill).
     */
    private fun groupPanel(col: LinearLayout, p: com.dividetask.crimsonsteel.data.GroupPanel) {
        val top = Ui.horizontal(ctx).apply { gravity = Gravity.BOTTOM }
        top.addView(Ui.sectionHeader(ctx, "Group checks"), Ui.weighted())
        col.addView(top, Ui.matchWidth())
        val card = Ui.card(ctx)
        fun chipRows(chips: List<Pair<String, Pair<Boolean, () -> Unit>>>) =
            card.addView(Ui.grid(ctx, 3, chips.map { c ->
                choiceChip(c.first, c.second.first, true, c.second.second).apply { (this as android.widget.TextView).gravity = Gravity.CENTER }
            }), Ui.matchWidth())
        fun divider() = card.addView(View(ctx).apply { setBackgroundColor(Ui.SURFACE_HI) },
            LinearLayout.LayoutParams(LinearLayout.LayoutParams.MATCH_PARENT, Ui.dp(ctx, 2)).apply { topMargin = Ui.dp(ctx, 4); bottomMargin = Ui.dp(ctx, 10) })
        chipRows(listOf("Silent" to (!gcPublic to { gcPublic = false; render() }), "Public" to (gcPublic to { gcPublic = true; render() })))
        val ids = p.creatures.map { it.combatantId }.toSet()
        gcFirst.retainAll(ids)
        gcSecond.retainAll(ids)
        if (gcFirstMode == "pick" && gcFirst.isEmpty()) gcFirstMode = "pcs"
        fun mode(m: String) = (gcFirstMode == m) to { gcFirstMode = m; gcFirst.clear(); render() }
        chipRows(listOf("All" to mode("all"), "All PCs" to mode("pcs"), "All NPCs" to mode("npcs")) +
            p.creatures.map { c ->
                c.name to ((gcFirstMode == "pick" && c.combatantId in gcFirst) to {
                    if (gcFirstMode != "pick") { gcFirstMode = "pick"; gcFirst.clear() }
                    if (!gcFirst.remove(c.combatantId)) gcFirst.add(c.combatantId)
                    render()
                })
            })
        divider()
        val pcIds = p.creatures.filter { it.pc }.map { it.combatantId }.toSet()
        chipRows(listOf("None" to (gcSecond.isEmpty() to { gcSecond.clear(); render() }),
            "All PCs" to ((pcIds.isNotEmpty() && gcSecond == pcIds) to { gcSecond.clear(); gcSecond.addAll(pcIds); render() })) +
            p.creatures.map { c -> c.name to ((c.combatantId in gcSecond) to { if (!gcSecond.remove(c.combatantId)) gcSecond.add(c.combatantId); render() }) })
        // Circumstance: − value +
        val circ = Ui.horizontal(ctx).apply { gravity = Gravity.CENTER_VERTICAL }
        circ.addView(Ui.text(ctx, "Circumstance", 15f, Ui.TEXT_DIM), Ui.weighted())
        circ.addView(pill("\u2212") { gcCircumstance -= 1; render() })
        circ.addView(Ui.text(ctx, Ui.signed(gcCircumstance), 16f, Ui.TEXT, bold = true).apply {
            gravity = Gravity.CENTER; minWidth = Ui.dp(ctx, 48)
        })
        circ.addView(pill("+") { gcCircumstance += 1; render() })
        card.addView(circ, Ui.matchWidth(Ui.dp(ctx, 8)))
        val opposed = gcSecond.isNotEmpty()
        val buttons = if (opposed) p.pairs else p.skills
        card.addView(Ui.grid(ctx, 3, buttons.map { b ->
            Ui.bigButton(ctx, b.second) { if (opposed) askPair(p, b.first, b.second) else askSkill(p, b.first) }
        }), Ui.matchWidth())
        col.addView(card, Ui.matchWidth())
    }

    private fun groupBody(): org.json.JSONObject = org.json.JSONObject()
        .put("public", gcPublic)
        .put("first_mode", gcFirstMode)
        .put("first", org.json.JSONArray(gcFirst.toList()))
        .put("second", org.json.JSONArray(gcSecond.toList()))
        .put("circumstance", gcCircumstance)

    private fun sendGroup(body: org.json.JSONObject) = send { Session.dmGroupCheck(body, it) }

    private fun pickFrom(title: String, list: List<Pair<String, String>>, go: (String) -> Unit) =
        Popup.pick(ctx, title, list.map { it.second }) { i -> go(list[i].first) }

    private fun askSkill(p: com.dividetask.crimsonsteel.data.GroupPanel, key: String) {
        if (key == "lore") pickFrom("Which Lore?", p.loreTypes) { t -> sendGroup(groupBody().put("skill", "lore").put("lore", t)) }
        else sendGroup(groupBody().put("skill", key))
    }

    private fun askPair(p: com.dividetask.crimsonsteel.data.GroupPanel, key: String, label: String) {
        if (!label.startsWith("Any")) { sendGroup(groupBody().put("pair", key.toInt())); return }
        pickFrom("First row rolls", p.allSkills) { mine ->
            pickFrom("Second row rolls", p.allSkills) { theirs ->
                sendGroup(groupBody().put("pair", key.toInt()).put("first_skill", mine).put("second_skill", theirs))
            }
        }
    }

    /** A check made with the panel, everything shown: each roll, and each first-row creature against each second-row one. */
    private fun dmGroupCheckCard(g: com.dividetask.crimsonsteel.data.DmGroupCheck): View {
        val card = Ui.card(ctx)
        val body = Ui.vertical(ctx)
        body.addView(Ui.text(ctx, g.label + if (g.isPublic) "" else "  (silent)", 17f, Ui.TEXT, bold = true))
        for (r in g.rolls) {
            val row = Ui.horizontal(ctx).apply { gravity = Gravity.CENTER_VERTICAL }
            row.addView(Ui.text(ctx, "${r.name}  ${r.skill}  ${r.diceCount} Dice TN ${r.tn}", 14f,
                if (r.side == "npcs") Ui.AMBER else Ui.TEXT), Ui.weighted())
            val result = when {
                r.dois == null -> "Waiting"
                g.opposed -> "${r.dois} DoIS"
                else -> r.outcome?.let { "$it (${r.dois})" } ?: "${r.dois} DoIS"
            }
            row.addView(Ui.text(ctx, result, 14f,
                when { r.dois == null -> Ui.TEXT_FAINT; g.opposed -> Ui.TEXT; r.outcome == "Success" -> Ui.DIE_SUCCESS; else -> Ui.DIE_FAIL }, bold = true))
            body.addView(row, Ui.matchWidth(Ui.dp(ctx, 4)))
            r.dice?.let { dice ->
                val dv = DiceView(ctx).apply { perRow = 12; alignStart = true; colorByResult = true; startingValue = r.startingValue
                    bodyColor = if (r.side == "npcs") Ui.DICE_DM else Ui.DICE_DEFAULT }
                dv.show(dice, r.tn)
                body.addView(dv, Ui.matchWidth(Ui.dp(ctx, 2)))
            }
        }
        for (m in g.matches) {
            val text = when (m.playerWins) {
                null -> "${m.player} vs ${m.npc}: waiting"
                true -> "${m.player} beats ${m.npc} (${Ui.signed(m.net ?: 0)})"
                false -> "${m.npc} beats ${m.player} (${Ui.signed(m.net ?: 0)})"
            }
            body.addView(Ui.text(ctx, text, 15f, Ui.GOLD, bold = true), Ui.matchWidth(Ui.dp(ctx, 4)))
        }
        if (g.waiting > 0) body.addView(Ui.bigButton(ctx, if (g.waiting == 1) "Roll for the player" else "Roll for ${g.waiting} players") {
            send { Session.dmRollGroupPlayers(g.id, it) }
        }, Ui.matchWidth(Ui.dp(ctx, 8)))
        body.addView(pill("Dismiss") { send { Session.dmCloseGroupCheck(g.id, it) } }, Ui.wrap().apply { topMargin = Ui.dp(ctx, 8) })
        card.addView(body)
        return card
    }

    /** The DM tablet passes time; each step gives every Combat Pool back. */
    private fun timeControls(col: LinearLayout) {
        col.addView(Ui.sectionHeader(ctx, "Pass time"))
        val steps = listOf("1 Round" to ("round" to 1), "1 Minute" to ("minute" to 1), "10 Minutes" to ("minute" to 10),
            "1 Hour" to ("hour" to 1), "8 Hours" to ("hour" to 8), "Rest night" to ("night" to 1))
        col.addView(Ui.grid(ctx, 3, steps.map { (label, step) ->
            Ui.bigButton(ctx, label) {
                val go = { send { Session.dmTime(step.first, step.second, it) } }
                if (step.first == "night") Popup.confirm(ctx, "Rest the night?", "Every Character recovers, and the clock moves to ${com.dividetask.crimsonsteel.data.GameRules.restWakeText()} tomorrow.", "Rest", go)
                else go()
            }
        }), Ui.matchWidth())
    }

    /**
     * The Scene the DM brought the party to (docs/project/scenes.md): the picture as a fixed square a
     * quarter of the width (a tap opens it full screen), its text and DM text beside it, then its map.
     */
    private fun sceneCard(s: com.dividetask.crimsonsteel.data.SceneView): View {
        val card = Ui.card(ctx)
        if (s.title.isNotEmpty()) card.addView(Ui.text(ctx, s.title, 20f, Ui.GOLD, bold = true), Ui.matchWidth())
        val row = Ui.horizontal(ctx).apply { gravity = Gravity.TOP }
        s.image?.let { path ->
            val pic = object : android.widget.ImageView(ctx) {
                override fun onMeasure(w: Int, h: Int) = super.onMeasure(w, w)
            }.apply { scaleType = android.widget.ImageView.ScaleType.CENTER_CROP }
            fun load() { MapImages.get(ctx, path) { load() }?.let { pic.setImageBitmap(it) } }
            load()
            Ui.makeTappable(pic, ctx) { ZoomLayout.picture(ctx, path) }
            row.addView(pic, Ui.weighted(1f).apply { marginEnd = Ui.dp(ctx, 10) })
        }
        val text = Ui.vertical(ctx)
        if (s.body.isNotEmpty()) text.addView(Ui.text(ctx, s.body, 16f, Ui.TEXT), Ui.matchWidth())
        s.dmBody?.takeIf { it.isNotEmpty() }?.let {
            text.addView(Ui.text(ctx, "DM", 13f, Ui.TEXT_DIM, bold = true), Ui.matchWidth(Ui.dp(ctx, if (s.body.isEmpty()) 0 else 10)))
            text.addView(Ui.text(ctx, it, 15f, Ui.TEXT_DIM), Ui.matchWidth(Ui.dp(ctx, 2)))
        }
        row.addView(text, Ui.weighted(if (s.image != null) 3f else 1f))
        card.addView(row, Ui.matchWidth(Ui.dp(ctx, 8)))
        // Nothing to pick here: every token is drawn as pickable so none is faded.
        s.map?.let { m ->
            val all = m.tokens.mapNotNull { it.combatantId }.associateWith { false }
            card.addView(MapTargetView(ctx, m, all, null) {}, Ui.matchWidth(Ui.dp(ctx, 10)))
        }
        return card
    }

    private fun skillCategorySection(col: LinearLayout, categories: List<SkillCategory>, characterName: String, oneRow: Boolean = false) {
        col.addView(Ui.sectionHeader(ctx, "Skill checks"))
        // Three to a row, so a phone fits the names; out of combat all in one row (author, 2026-12-15).
        val across = if (oneRow) maxOf(categories.size, 1) else 3
        // A short last row keeps the one-third width (issue 6).
        col.addView(Ui.grid(ctx, across, categories.map { c ->
            val on = c.name == openCategory
            Ui.bigButton(ctx, c.name, filled = on) { openCategory = if (on) null else c.name; render() }
        }), Ui.matchWidth())
        val open = categories.find { it.name == openCategory } ?: return
        val card = Ui.card(ctx).apply { setPadding(0, Ui.dp(ctx, 4), 0, Ui.dp(ctx, 4)) }
        for (s in open.skills) {
            val color = if (s.trained) Ui.TEXT else Ui.TEXT_DIM
            val row = Ui.horizontal(ctx).apply {
                setPadding(Ui.dp(ctx, 12), Ui.dp(ctx, 11), Ui.dp(ctx, 12), Ui.dp(ctx, 11))
            }
            row.addView(Ui.text(ctx, s.name, 15f, color, bold = s.trained), Ui.weighted())
            if (s.roll?.loreAny != true) row.addView(Ui.text(ctx, "${s.dice}d  ${Ui.signed(s.bonus)}", 14f, color))
            s.roll?.let { spec -> Ui.makeTappable(row, ctx) { RollFlow.start(ctx, characterName, spec) } }
            card.addView(row, Ui.matchWidth())
        }
        col.addView(card, Ui.matchWidth(Ui.dp(ctx, 8)))
    }

    private companion object {
        /** Never under Items: worn, not used (Tattoos, Armor, Shields, Clothing). */
        val NOT_ITEMS = setOf("Tattoo", "Light", "Medium", "Heavy", "Shield", "Clothing")
        val SEVERITY_COLORS = mapOf("Minor" to 0xFFFCA5A5.toInt(), "Moderate" to 0xFFEF4444.toInt(), "Major" to 0xFFB91C1C.toInt())
        // The screen is built again on every tab change: what was thrown stays thrown.
        /** Shared Rolls already thrown ("task id:final dice"). */
        val thrownShared = mutableSetOf<String>()
        /** Rolls whose dice have already been shown rolling (task ids). */
        val shownRolling = mutableSetOf<String>()
        const val RITUAL_ICON = "/item_images/ritual_book.svg"
        /** The tile opened onto its action cards: a Spell group's key, or a Consumable's option key. */
        var openTile: String? = null
        /**
         * The DM's group checks panel: Silent / Public, the first row (all, pcs, npcs, or pick:
         * the Combatants in [gcFirst]), the second row's Combatants, the Circumstance.
         */
        var gcPublic = false
        var gcFirstMode = "pcs"
        val gcFirst = mutableSetOf<Int>()
        val gcSecond = mutableSetOf<Int>()
        var gcCircumstance = 0
        val FUDGES = listOf("none" to "No fudge", "success" to "Success", "failure" to "Failure", "crit" to "Critical", "fumble" to "Fumble")
        /** Marks a weapon's extra dice ("Flaming dice"): on their line under the action and on each die on the dice table. */
        const val EXTRA_MARK = "\u2726"
        /** Flavored dice by Damage Type (android_app.md → Pending Roll). */
        val FLAVOR_COLORS = mapOf(
            "fire" to 0xFFF97316.toInt(), "cold" to 0xFF7DD3FC.toInt(), "electricity" to 0xFFFACC15.toInt(),
            "acid" to 0xFF84CC16.toInt(), "emotional" to 0xFFEC4899.toInt(), "radiant" to 0xFFFDE68A.toInt(),
            "demonic" to 0xFF991B1B.toInt(), "force" to 0xFF8B5CF6.toInt(),
        )
        val FLAVOR_DEFAULT = 0xFFA78BFA.toInt()
    }

    // --- DM tablet (docs/project/device_assignment.md → DM devices) ------------------

    private fun dmSections(col: LinearLayout, dm: com.dividetask.crimsonsteel.data.DmView) {
        if (dm.requests.isNotEmpty()) {
            col.addView(Ui.sectionHeader(ctx, "Requests"))
            for (r in dm.requests) col.addView(requestCard(r), Ui.matchWidth(Ui.dp(ctx, 6)))
        }
        if (dm.actions.isNotEmpty()) {
            col.addView(Ui.sectionHeader(ctx, "Being resolved"))
            for (a in dm.actions) col.addView(dmActionCard(a), Ui.matchWidth(Ui.dp(ctx, 6)))
        }
    }

    /**
     * The DM's own corrections (docs/project/device_assignment.md → DM tools): a creature's
     * numbers set by hand, and Back a Turn while there is a turn to give back. Back a Turn
     * changes only whose turn it is and its Main Actions, and End Turn returns from it, so it asks nothing.
     */
    private fun dmTools(col: LinearLayout, d: Initiative, dm: com.dividetask.crimsonsteel.data.DmView) {
        val buttons = mutableListOf<Pair<String, () -> Unit>>()
        if (d.order.isNotEmpty()) {
            val adjust: () -> Unit = {
                // The creature whose turn it is leads the list.
                val creatures = d.order.sortedByDescending { it.acting }
                Popup.pick(ctx, "Adjust", creatures.map { it.name }) { i -> openAdjust(creatures[i].combatantId) }
            }
            buttons.add(Pair("Adjust a creature", adjust))
        }
        dm.backTurn?.let { name ->
            val back: () -> Unit = { send { Session.dmBackTurn(it) } }
            buttons.add(Pair("Back to $name's turn", back))
        }
        if (buttons.isNotEmpty()) col.addView(buttonRow(*buttons.toTypedArray()), Ui.matchWidth(Ui.dp(ctx, 8)))
    }

    private fun openAdjust(combatantId: Int) {
        if (busy) return
        busy = true
        Session.dmAdjustFields(combatantId) { r ->
            busy = false
            r.onSuccess { adjustDialog(it) }
                .onFailure { e -> toast((e as? com.dividetask.crimsonsteel.net.ApiException)?.error ?: "Connection problem") }
        }
    }

    /** A creature's numbers, one field each; Set sends the ones that were changed. */
    private fun adjustDialog(a: com.dividetask.crimsonsteel.data.AdjustView) {
        val box = LinearLayout(ctx).apply {
            orientation = LinearLayout.VERTICAL
            setPadding(Ui.dp(ctx, 20), Ui.dp(ctx, 8), Ui.dp(ctx, 20), 0)
        }
        val inputs = a.fields.map { f ->
            val row = Ui.horizontal(ctx).apply { gravity = Gravity.CENTER_VERTICAL }
            row.addView(android.widget.TextView(ctx).apply { text = f.label + (f.max?.let { " (of $it)" } ?: "") }, Ui.weighted())
            val field = numberField(f.value)
            row.addView(field, LinearLayout.LayoutParams(Ui.dp(ctx, 96), LinearLayout.LayoutParams.WRAP_CONTENT))
            box.addView(row)
            Pair(f, field)
        }
        AlertDialog.Builder(ctx).setTitle(a.name).setView(android.widget.ScrollView(ctx).apply { addView(box) })
            .setPositiveButton("Set") { _, _ ->
                val changed = inputs.mapNotNull { (f, field) ->
                    val n = field.text.toString().trim().toIntOrNull()
                    if (n == null || n == f.value) null else Pair(f.key, n)
                }.toMap()
                if (changed.isNotEmpty()) send { Session.dmAdjust(a.combatantId, changed, it) }
            }
            .setNegativeButton("Cancel", null).showFit()
    }

    /** The fudge and the Circumstance picked for a player's save before it is approved (Affliction -> value). */
    private val saveFudge = mutableMapOf<String, String>()
    private val saveCircumstance = mutableMapOf<String, Int>()

    /**
     * The saves due before the turn starts (docs/project/device_assignment.md → The DM tablet):
     * each with its own Roll — a player's with its fudge, its Circumstance and Approve — and,
     * once rolled, what it will do, which Change edits.
     */
    private fun dmTurnSaves(col: LinearLayout, saves: List<com.dividetask.crimsonsteel.data.TurnSave>, ending: Boolean) {
        if (saves.isEmpty()) return
        col.addView(Ui.sectionHeader(ctx, if (ending) "End of turn saves" else "Afflictions due"))
        for (s in saves) {
            val card = Ui.card(ctx)
            card.addView(Ui.text(ctx, s.label, 16f, Ui.TEXT, bold = true))
            card.addView(Ui.text(ctx, s.text, 14f, if (s.rolled) Ui.GOLD else Ui.TEXT_DIM), Ui.matchWidth(Ui.dp(ctx, 2)))
            val buttons = mutableListOf<Pair<String, () -> Unit>>()
            if (s.rolled) {
                val change: () -> Unit = { editSave(s) }
                buttons.add(Pair("Change", change))
            } else {
                if (s.phone && !s.approved) {
                    card.addView(rollControls(saveFudge[s.name] ?: "none", saveCircumstance[s.name] ?: s.circumstance, true,
                        { saveFudge[s.name] = it; render() }, { saveCircumstance[s.name] = it; render() }), Ui.matchWidth(Ui.dp(ctx, 8)))
                    val approve: () -> Unit = {
                        val fudge = saveFudge[s.name]?.takeIf { it != "none" }
                        send { done ->
                            Session.dmApproveSave(s.name, fudge, saveCircumstance[s.name]) { res ->
                                saveFudge.remove(s.name); saveCircumstance.remove(s.name); done(res)
                            }
                        }
                    }
                    buttons.add(Pair("Approve", approve))
                } else if (s.phone) {
                    card.addView(Ui.text(ctx, "Waiting for ${s.owner} to roll.", 13f, Ui.GOLD), Ui.matchWidth(Ui.dp(ctx, 4)))
                }
                val roll: () -> Unit = { send { Session.dmRollSaves(s.name, it) } }
                buttons.add(Pair(if (s.phone) "Roll for ${s.owner}" else "Roll", roll))
            }
            card.addView(buttonRow(*buttons.toTypedArray()), Ui.matchWidth(Ui.dp(ctx, 8)))
            col.addView(card, Ui.matchWidth(Ui.dp(ctx, 6)))
        }
    }

    /** Change what a rolled save does and the Potency it leaves: they land when the turn starts. */
    private fun editSave(s: com.dividetask.crimsonsteel.data.TurnSave) {
        val amount = numberField(s.amount)
        val potency = numberField(s.potency)
        val box = LinearLayout(ctx).apply {
            orientation = LinearLayout.VERTICAL
            setPadding(Ui.dp(ctx, 20), Ui.dp(ctx, 8), Ui.dp(ctx, 20), 0)
        }
        box.addView(android.widget.TextView(ctx).apply { text = s.amountLabel })
        box.addView(amount)
        // A save against a Spell has no Potency.
        if (s.potency != null) {
            box.addView(android.widget.TextView(ctx).apply { text = "Potency" })
            box.addView(potency)
        }
        AlertDialog.Builder(ctx).setTitle(s.label).setView(box)
            .setPositiveButton("Set") { _, _ ->
                val a = amount.text.toString().trim().toIntOrNull() ?: return@setPositiveButton
                val p = potency.text.toString().trim().toIntOrNull()
                if (p == null && s.potency != null) return@setPositiveButton
                send { Session.dmSetSave(s.name, a, p, it) }
            }
            .setNegativeButton("Cancel", null).showFit()
        amount.requestFocus()
    }

    private fun numberField(value: Int?) = Popup.numberField(ctx, value)

    /**
     * The player's own saves before their turn starts: what each will do once rolled, and one
     * button that rolls the rest without dice (the others are rolled from "Your move", above).
     */
    private fun playerTurnSaves(col: LinearLayout, saves: List<com.dividetask.crimsonsteel.data.TurnSave>) {
        val rolled = saves.filter { it.rolled }
        if (rolled.isNotEmpty()) {
            val card = Ui.card(ctx)
            for (s in rolled) card.addView(Ui.text(ctx, "${s.label}: ${s.text}", 15f, Ui.TEXT), Ui.matchWidth(Ui.dp(ctx, 3)))
            col.addView(card, Ui.matchWidth(Ui.dp(ctx, 6)))
        }
        if (saves.any { !it.rolled }) {
            val automate: () -> Unit = { send { Session.automateSaves(it) } }
            col.addView(buttonRow(Pair("Automate saves", automate)), Ui.matchWidth(Ui.dp(ctx, 8)))
        }
    }

    private fun requestCard(r: com.dividetask.crimsonsteel.data.DmRequest): View {
        val card = Ui.card(ctx)
        card.addView(Ui.text(ctx, r.actor, 13f, Ui.TEXT_DIM, bold = true))
        card.addView(Ui.text(ctx, r.text, 16f, Ui.TEXT, bold = true), Ui.matchWidth(Ui.dp(ctx, 2)))
        for ((key, label) in r.loreOptions) {
            card.addView(Ui.bigButton(ctx, label, filled = requestLore[r.id] == key, sizeSp = 15f, padDp = 10) { requestLore[r.id] = key; render() },
                Ui.matchWidth(Ui.dp(ctx, 6)))
        }
        // An action's Roll is fudged when it comes up, on its own Approve (author, 2026-12-16): only a check's here.
        if (r.fudge && !r.isAction) {
            // A check's roll is known, so the box starts at its Circumstance.
            card.addView(rollControls(requestFudge[r.id] ?: "none", requestCircumstance[r.id] ?: r.circumstance, true,
                { requestFudge[r.id] = it; render() }, { requestCircumstance[r.id] = it; render() }), Ui.matchWidth(Ui.dp(ctx, 8)))
        }
        val needsLore = r.loreOptions.isNotEmpty() && requestLore[r.id] == null
        val key = approvalKey(r)
        card.addView(buttonRow(
            "Approve" to approve@{
                if (needsLore) { toast("Choose one of the options first"); return@approve }
                val fudge = requestFudge[r.id]?.takeIf { it != "none" }
                val circ = requestCircumstance[r.id]
                answer(key) { sent ->
                    val done: (Result<Unit>) -> Unit = { res ->
                        requestFudge.remove(r.id); requestCircumstance.remove(r.id); requestLore.remove(r.id); sent(res)
                    }
                    when {
                        r.isCheck -> Session.dmCheck(r.id, true, fudge, done, circ, requestLore[r.id])
                        r.isGive -> Session.dmGive(r.id, true, done)
                        r.isAction -> Session.dmApprove(r.id, null, done, hold = true)
                        else -> Session.dmRequest(r.id, true, done)
                    }
                }
            },
            "Deny" to {
                answer(key) { done ->
                    when {
                        r.isCheck -> Session.dmCheck(r.id, false, null, done)
                        r.isGive -> Session.dmGive(r.id, false, done)
                        r.isAction -> Session.dmCancel(r.id, done)
                        else -> Session.dmRequest(r.id, false, done)
                    }
                }
            },
        ), Ui.matchWidth(Ui.dp(ctx, 8)))
        return card
    }

    /** A number the DM may change, as a gold box: a tap asks for the new value (damage, an Affliction's amount, the Threshold…). */
    private fun fieldChip(flowId: String, line: com.dividetask.crimsonsteel.data.DmResultLine, sizeSp: Float = 16f, padDp: Int = 4): View =
        Ui.text(ctx, line.value, sizeSp, Ui.GOLD, bold = true).apply {
            setPadding(Ui.dp(ctx, 10), Ui.dp(ctx, padDp), Ui.dp(ctx, 10), Ui.dp(ctx, padDp))
            background = Ui.rounded(Ui.BG, Ui.dpf(ctx, 8f), Ui.GOLD, Ui.dp(ctx, 1))
            contentDescription = "Change ${line.label}"
            Ui.makeTappable(this, ctx) { editField(flowId, line) }
        }

    private fun confirmCancel(a: com.dividetask.crimsonsteel.data.DmAction) {
        AlertDialog.Builder(ctx).setMessage("Cancel ${a.actionLine}?")
            .setPositiveButton("Cancel it") { _, _ -> answer(approvalKey(a)) { Session.dmCancel(a.flowId, it) } }
            .setNegativeButton("Keep", null).showFit()
    }

    /** An action in the builder on the DM's page: its Rolls, the damage screen's lines, and the buttons to press there. */
    private fun dmActionCard(a: com.dividetask.crimsonsteel.data.DmAction): View {
        if (a.card != null && a.commit && a.live) return damageCard(a, a.card)
        val card = Ui.card(ctx)
        card.addView(Ui.text(ctx, a.actionLine, 16f, Ui.TEXT, bold = true))
        if (a.pageOutdated) card.addView(Ui.text(ctx, "Reload the Encounter page on the DM's computer.", 13f, Ui.DIE_FAIL),
            Ui.matchWidth(Ui.dp(ctx, 4)))
        a.waitingOn?.let { card.addView(Ui.text(ctx, "Waiting on $it.", 13f, Ui.GOLD), Ui.matchWidth(Ui.dp(ctx, 4))) }
        for (r in a.rolls) {
            val state = when {
                r.successes != null -> Ui.successes(r.successes) +
                    if (r.status != "approved") " (not shared)" else ""
                r.locked -> "waiting for your approval"
                else -> "not rolled"
            }
            card.addView(Ui.text(ctx, "\u2022 ${r.owner} \u2014 ${r.name}: $state", 14f, Ui.TEXT), Ui.matchWidth(Ui.dp(ctx, 4)))
            if (r.fudge != null || r.circumstance != null) card.addView(rollControls(r.fudge, r.circumstance, r.circumstance != null, { pick ->
                send { Session.dmFudge(a.flowId, r.taskId, pick, it) }
            }, { n ->
                send { Session.dmCircumstance(a.flowId, r.taskId, n, it) }
            }), Ui.matchWidth(Ui.dp(ctx, 4)))
            if (r.locked) card.addView(buttonRow("Approve ${r.owner}'s roll" to {
                answer(approvalKey(a)) { Session.dmRelease(a.flowId, r.taskId, it) }
            }), Ui.matchWidth(Ui.dp(ctx, 4)))
        }
        for (line in a.result) {
            val row = Ui.horizontal(ctx).apply { gravity = Gravity.CENTER_VERTICAL }
            row.addView(Ui.text(ctx, line.label, 14f, Ui.TEXT_DIM), LinearLayout.LayoutParams(Ui.dp(ctx, 140), LinearLayout.LayoutParams.WRAP_CONTENT))
            if (line.key != null && a.live) {
                row.addView(fieldChip(a.flowId, line, 15f, 6), Ui.wrap())
                row.addView(View(ctx), LinearLayout.LayoutParams(0, 0, 1f))
            } else {
                row.addView(Ui.text(ctx, line.value, 14f, Ui.TEXT, bold = true), Ui.weighted())
            }
            card.addView(row, Ui.matchWidth(Ui.dp(ctx, 3)))
        }
        val command: (String) -> Unit = { action -> answer(approvalKey(a)) { Session.dmCommand(a.flowId, action, it) } }
        val buttons = mutableListOf<Pair<String, () -> Unit>>()
        // Instead of the others when the builder is elsewhere (cards.md → Approval Request ⑫).
        if (!a.live) {
            card.addView(buttonRow(Pair("Open on the DM's page") { send { Session.dmOpen(a.flowId, it) } }), Ui.matchWidth(Ui.dp(ctx, 8)))
            return card
        }
        // Approving the rolls shares them (the builder's Confirm); approving the result applies it (Commit).
        if (a.riderConfirm) buttons.add(Pair("Approve rider rolls") { command("confirm") })
        else if (a.confirm) buttons.add(Pair(if (a.rolls.isEmpty()) "Approve Changes" else "Approve rolls") { command("confirm") })
        val damage = a.result.any { it.label.startsWith("Damage") }
        if (a.commit) buttons.add(Pair(if (damage) "Approve damage" else "Approve") { command("commit") })
        buttons.add(Pair("Cancel") { confirmCancel(a) })
        card.addView(buttonRow(*buttons.toTypedArray()), Ui.matchWidth(Ui.dp(ctx, 8)))
        return card
    }

    /**
     * An attack's damage, for the DM to approve: who hit whom, each damage
     * line with how it was reached and its Minor / Moderate / Major split.
     * Only each line's total and the Threshold may be changed.
     */
    private fun damageCard(a: com.dividetask.crimsonsteel.data.DmAction, d: com.dividetask.crimsonsteel.data.DmDamageCard): View {
        val card = Ui.card(ctx)
        val head = android.text.SpannableStringBuilder(d.title)
        if (d.detail.isNotEmpty()) {
            val start = head.length
            head.append("  (${d.detail})")
            head.setSpan(android.text.style.RelativeSizeSpan(0.7f), start, head.length, 0)
            head.setSpan(android.text.style.ForegroundColorSpan(Ui.TEXT_DIM), start, head.length, 0)
        }
        card.addView(Ui.text(ctx, "", 19f, Ui.TEXT, bold = true).apply { text = head })
        val chip = { value: String, label: String, key: String ->
            fieldChip(a.flowId, com.dividetask.crimsonsteel.data.DmResultLine(label, value, key))
        }
        val wrap = Ui.wrap()
        for (l in d.lines) {
            val row = Ui.horizontal(ctx).apply { gravity = Gravity.CENTER_VERTICAL }
            row.addView(chip(l.amount.toString(), l.label, l.key), wrap)
            row.addView(Ui.text(ctx, "${l.label} (${l.math})", 15f, Ui.TEXT).apply { setPadding(Ui.dp(ctx, 8), 0, 0, 0) }, Ui.weighted())
            card.addView(row, Ui.matchWidth(Ui.dp(ctx, 8)))
            if (l.severity.isNotEmpty()) card.addView(Ui.text(ctx, l.severity, 13f, Ui.TEXT_DIM).apply {
                setPadding(Ui.dp(ctx, 4), 0, 0, 0)
            }, Ui.matchWidth(Ui.dp(ctx, 2)))
        }
        d.threshold?.let { t ->
            val row = Ui.horizontal(ctx).apply { gravity = Gravity.CENTER_VERTICAL }
            row.addView(Ui.text(ctx, "Threshold", 14f, Ui.TEXT_DIM).apply { setPadding(0, 0, Ui.dp(ctx, 8), 0) }, wrap)
            row.addView(chip(t.toString(), "Threshold", "threshold"), wrap)
            d.thresholdMath?.let { row.addView(Ui.text(ctx, it, 14f, Ui.TEXT_DIM).apply { setPadding(Ui.dp(ctx, 8), 0, 0, 0) }, Ui.weighted()) }
            card.addView(row, Ui.matchWidth(Ui.dp(ctx, 8)))
        }
        for (x in d.extras) {
            val row = Ui.horizontal(ctx).apply { gravity = Gravity.CENTER_VERTICAL }
            row.addView(Ui.text(ctx, x.label, 14f, Ui.TEXT_DIM).apply { setPadding(0, 0, Ui.dp(ctx, 8), 0) }, wrap)
            val key = x.key
            row.addView(if (key != null) chip(x.value, x.label, key) else Ui.text(ctx, x.value, 14f, Ui.TEXT, bold = true), wrap)
            card.addView(row, Ui.matchWidth(Ui.dp(ctx, 4)))
        }
        card.addView(buttonRow("Confirm" to { answer(approvalKey(a)) { Session.dmCommand(a.flowId, "commit", it) } }, "Cancel" to { confirmCancel(a) }),
            Ui.matchWidth(Ui.dp(ctx, 10)))
        return card
    }

    /** Change a number on the damage screen: typed here, put into the field on the DM's page. */
    private fun editField(flowId: String, line: com.dividetask.crimsonsteel.data.DmResultLine) {
        val key = line.key ?: return
        val input = Popup.numberField(ctx, null, signed = true).apply {
            setText(line.value.takeWhile { it == '-' || it.isDigit() })
            selectAll()
        }
        AlertDialog.Builder(ctx).setTitle(line.label).setView(input)
            .setPositiveButton("Set") { _, _ ->
                val n = input.text.toString().trim().toIntOrNull() ?: return@setPositiveButton
                send { Session.dmField(flowId, key, n, it) }
            }
            .setNegativeButton("Cancel", null).showFit()
        input.requestFocus()
    }

    /**
     * One line per Roll for the DM: the fudge (a player's Roll) and the Roll's
     * Circumstance (any Roll). Setting it replaces every Circumstance Bonus
     * and Penalty the Roll has; [circumstance] is null while it is not known
     * (an action not opened yet) and left alone.
     */
    private fun rollControls(fudge: String?, circumstance: Int?, showCircumstance: Boolean,
                             onFudge: (String) -> Unit, onCircumstance: (Int) -> Unit): View {
        val row = if (fudge != null) fudgeRow(fudge, onFudge) as LinearLayout else Ui.horizontal(ctx)
        if (showCircumstance) {
            val value = circumstance ?: 0
            val step = { label: String, delta: Int ->
                Ui.text(ctx, label, 16f, Ui.GOLD, bold = true).apply {
                    gravity = Gravity.CENTER
                    background = Ui.rounded(Ui.BG, Ui.dpf(ctx, 8f), Ui.SURFACE_HI, Ui.dp(ctx, 1))
                    contentDescription = if (delta > 0) "Raise the Circumstance" else "Lower the Circumstance"
                    if (!busy) Ui.makeTappable(this, ctx) { onCircumstance(value + delta) }
                }
            }
            if (fudge == null) row.addView(Ui.text(ctx, "Circumstance", 13f, Ui.TEXT_DIM), Ui.weighted())
            row.addView(step("\u2212", -1), LinearLayout.LayoutParams(Ui.dp(ctx, 40), Ui.dp(ctx, 36)))
            val shown = when {
                circumstance == null -> "\u2014"
                value == 0 -> "\u00B10"
                else -> Ui.signed(value)
            }
            row.addView(Ui.text(ctx, shown, 15f, if (value == 0) Ui.TEXT_DIM else Ui.TEXT, bold = value != 0).apply { gravity = Gravity.CENTER },
                LinearLayout.LayoutParams(Ui.dp(ctx, 40), LinearLayout.LayoutParams.WRAP_CONTENT))
            row.addView(step("+", 1), LinearLayout.LayoutParams(Ui.dp(ctx, 40), Ui.dp(ctx, 36)))
        }
        row.gravity = Gravity.CENTER_VERTICAL
        return row
    }

    private fun fudgeRow(current: String, onPick: (String) -> Unit): View {
        val row = Ui.horizontal(ctx)
        for ((value, label) in FUDGES) {
            row.addView(Ui.text(ctx, label, 12f, if (value == current) Ui.TEXT else Ui.TEXT_DIM, bold = value == current).apply {
                gravity = Gravity.CENTER
                setPadding(Ui.dp(ctx, 6), Ui.dp(ctx, 8), Ui.dp(ctx, 6), Ui.dp(ctx, 8))
                background = Ui.rounded(if (value == current) Ui.CRIMSON else Ui.BG, Ui.dpf(ctx, 8f),
                    if (value == current) Ui.GOLD else Ui.SURFACE_HI, Ui.dp(ctx, 1))
                if (value != current) Ui.makeTappable(this, ctx) { onPick(value) }
            }, Ui.weighted().apply { marginEnd = Ui.dp(ctx, 4) })
        }
        return row
    }

    private fun buttonRow(vararg buttons: Pair<String, () -> Unit>): View {
        val row = Ui.horizontal(ctx)
        for ((label, onTap) in buttons) {
            row.addView(Button(ctx).apply {
                text = label
                isEnabled = !busy
                setOnClickListener { onTap() }
            }, Ui.weighted().apply { marginEnd = Ui.dp(ctx, 6) })
        }
        return row
    }

    // --- History ------------------------------------------------------------------

    private fun pill(label: String, onTap: () -> Unit): View = Ui.pill(ctx, label, onTap)

    /** From the title bar's History button. */
    fun openHistory() {
        historyOpen = true
        history = null
        historyFailed = false
        toTop = true
        render()
        loadHistory()
    }

    /** Fetch the History; the screen is rebuilt only when it changed. */
    private fun loadHistory() {
        Session.history { r ->
            r.onSuccess {
                historyFailed = false
                if (it != history) { history = it; if (historyOpen) render() }
            }.onFailure {
                if (history == null && !historyFailed) { historyFailed = true; if (historyOpen) render() }
            }
        }
    }

    /**
     * What has happened so far, newest first, under each Round: one card per
     * committed action — what it did, then its Rolls with their dice.
     */
    private fun historyView(): View {
        val col = Ui.vertical(ctx, 12)
        if (toTop) { toTop = false; scrollToTop(col) }
        val top = Ui.horizontal(ctx).apply { gravity = Gravity.BOTTOM }
        top.addView(Ui.sectionHeader(ctx, "History"), Ui.weighted())
        top.addView(pill("Back") { historyOpen = false; toTop = true; render() }, Ui.wrap().apply { bottomMargin = Ui.dp(ctx, 4) })
        col.addView(top, Ui.matchWidth())
        val past = history
        if (past == null || past.isEmpty()) {
            val note = when {
                past != null -> "Nothing has happened yet."
                historyFailed -> "Could not load the history."
                else -> "Loading\u2026"
            }
            col.addView(Ui.text(ctx, note, 15f, Ui.TEXT_DIM), Ui.matchWidth(Ui.dp(ctx, 8)))
            return col
        }
        var round: String? = null
        past.forEachIndexed { i, h ->
            // A public roll has no Round: it neither draws a heading nor ends the Round's run.
            if (h.round != null && h.round != round) {
                col.addView(Ui.text(ctx, h.round, 13f, Ui.TEXT_DIM, bold = true), Ui.matchWidth(Ui.dp(ctx, if (i == 0) 4 else 14)))
                round = h.round
            }
            col.addView(rollCard(pastView(h), past = true), Ui.matchWidth(Ui.dp(ctx, 6)))
        }
        return col
    }

    /** A committed action as a read-only roll card headed by what it did. */
    private fun pastView(h: com.dividetask.crimsonsteel.data.HistoryEntry) = com.dividetask.crimsonsteel.data.Prompt(
        flowId = h.flowId, taskId = "", kind = "view", step = "", title = h.text, body = "", status = "approved",
        summary = null, options = emptyList(), roll = null, allRolls = h.rolls, headline = h.text,
        actionLine = h.actionLine,
    )

    // --- Status -------------------------------------------------------------------

    /** The player's own status, pinned at the bottom of the screen during combat. */
    override fun buildFooter(d: Initiative): View? {
        if (!d.combatActive || historyOpen) return null
        val me = d.order.find { it.isYou } ?: return null
        return Ui.vertical(ctx, 8).apply {
            setBackgroundColor(Ui.SURFACE)
            addView(statusRow(d, me, statusOpen == me.combatantId), Ui.matchWidth())
        }
    }

    /** The Combat Pool a row shows: the player's own less what this turn's requests would spend. */
    private fun poolOf(d: Initiative, e: InitiativeEntry): Stat? =
        if (e.isYou && d.pool != null) d.pool.let { Stat(poolLeft(d).coerceAtLeast(0), it.max) } else e.pool

    private fun statusRow(d: Initiative, e: InitiativeEntry, open: Boolean): View {
        val card = Ui.vertical(ctx, 12).apply {
            background = Ui.rounded(if (e.acting) Ui.CRIMSON_DARK else Ui.SURFACE, Ui.dpf(ctx, 10f),
                if (open) Ui.GOLD else if (e.acting) Ui.CRIMSON else null, Ui.dp(ctx, if (open) 2 else 1))
        }
        val top = Ui.horizontal(ctx)
        val nameColor = e.tier?.let { Ui.tierColor(it) } ?: Ui.TEXT
        top.addView(Ui.text(ctx, e.name + if (e.isYou && !dmMode) "  (you)" else "", 16f, nameColor, bold = true), Ui.weighted())
        if (e.isYou) {
            // Waiting for whoever this tablet waits on; on its own turn with nothing under way, End Turn.
            val names = waitingOn(d)
            val end = d.options.find { it.isEndTurn }
            if (names == null && end != null) {
                top.addView(Ui.pill(ctx, "End Turn") { if (!busy) request(end) })
            } else if (names != null) {
                top.addView(Ui.text(ctx, "Waiting for ${andList(names)}", 13f, Ui.GOLD, bold = true).apply {
                    gravity = Gravity.END
                }, Ui.weighted())
            }
        }
        card.addView(top, Ui.matchWidth())
        val pool = poolOf(d, e)
        if (pool != null && !pool.hidden) {
            card.addView(PoolView(ctx).apply {
                max = pool.max; remaining = pool.current
                if (e.isYou) highlight = selectedCost(d)
            }, Ui.matchWidth(Ui.dp(ctx, 6)))
        }
        if (open) {
            val stats = Ui.vertical(ctx)
            fun line(label: String, value: String) {
                val r = Ui.horizontal(ctx).apply { setPadding(0, Ui.dp(ctx, 3), 0, Ui.dp(ctx, 3)) }
                r.addView(Ui.text(ctx, label, 14f, Ui.TEXT_DIM), LinearLayout.LayoutParams(Ui.dp(ctx, 110), LinearLayout.LayoutParams.WRAP_CONTENT))
                r.addView(Ui.text(ctx, value, 14f, Ui.TEXT, bold = true), Ui.weighted())
                stats.addView(r, Ui.matchWidth())
            }
            fun shown(s: Stat?) = when {
                s == null || s.hidden -> "?"
                else -> "${s.current} / ${s.max}"
            }
            line("HP", shown(e.hp))
            val mana = if (e.isYou) d.mana?.let { Stat(manaLeft(d) ?: it.current, it.max) } ?: e.mana else e.mana
            line("Mana", shown(mana))
            line("Combat Pool", shown(pool))
            if (e.isYou) mainLeft(d)?.let { line("Main Actions", "$it / ${com.dividetask.crimsonsteel.data.GameRules.mainActionsPerTurn}") }
            line("Conditions", e.conditions?.ifEmpty { listOf("None") }?.joinToString(", ") ?: "?")
            if (e.isYou && pending(d) > 0) {
                stats.addView(Ui.text(ctx, "Combat Pool and Mana leave out what this turn's requests would spend (${pending(d)} dice).",
                    12f, Ui.TEXT_FAINT), Ui.matchWidth(Ui.dp(ctx, 4)))
            }
            card.addView(stats, Ui.matchWidth(Ui.dp(ctx, 8)))
        }
        Ui.makeTappable(card, ctx) { statusOpen = if (open) null else e.combatantId; render() }
        return card
    }

    // --- Initiative order ---------------------------------------------------------

    /**
     * Pinned at the top in combat, never pushed down: "INITIATIVE — ROUND 1 0/2", then whose turn it
     * is. A tap on either shows or hides the turn order under them.
     */
    override fun buildHeader(d: Initiative): View? {
        if (historyOpen) return null
        if (!d.combatActive) return d.clock?.let { c ->
            Ui.vertical(ctx, 8).apply { addView(SkyBar(ctx, c.title, c.date, c.minute), Ui.matchWidth()) }
        }
        val col = Ui.vertical(ctx, 12).apply { setBackgroundColor(Ui.BG) }
        val acting = d.order.find { it.acting }
        val title = listOfNotNull("INITIATIVE", d.roundLabel.takeIf { acting != null && it.isNotBlank() }?.uppercase())
            .joinToString(" \u2014 ")
        col.addView(Ui.text(ctx, title, 22f, Ui.GOLD, bold = true), Ui.matchWidth())
        if (acting != null) col.addView(turnCard(d, acting), Ui.matchWidth(Ui.dp(ctx, 6)))
        Ui.makeTappable(col, ctx) { orderOpen = !orderOpen; render() }
        if (orderOpen && d.order.isNotEmpty()) {
            val list = Ui.vertical(ctx)
            fullOrder(list, d)
            // The order scrolls on its own, so a long one leaves the Active Box in view.
            val max = (ctx.resources.displayMetrics.heightPixels * 0.45f).toInt()
            col.addView(object : android.widget.ScrollView(ctx) {
                override fun onMeasure(w: Int, h: Int) =
                    super.onMeasure(w, View.MeasureSpec.makeMeasureSpec(max, View.MeasureSpec.AT_MOST))
            }.apply { addView(list) }, Ui.matchWidth(Ui.dp(ctx, 4)))
        }
        return col
    }

    /** Whose turn it is: their name, what the player has left to act with, and the acting creature's dice. */
    private fun turnCard(d: Initiative, acting: InitiativeEntry): View {
        val card = Ui.vertical(ctx, 12).apply {
            background = Ui.rounded(Ui.SURFACE, Ui.dpf(ctx, 10f), if (orderOpen) Ui.GOLD else null, Ui.dp(ctx, 1))
        }
        val head = Ui.horizontal(ctx)
        val who = if (acting.isYou && !dmMode) "Your Turn" else "${acting.name}'s Turn"
        // On the DM tablet: the creature the DM is playing now.
        val mine = acting.isYou && (!dmMode || d.myTurn)
        head.addView(Ui.text(ctx, who, 16f, if (mine) Ui.GOLD else Ui.TEXT, bold = true), Ui.weighted())
        if (mine) actionsLeft(d)?.let { (text, color) ->
            head.addView(Ui.text(ctx, text, 14f, color, bold = true).apply { setPadding(0, 0, Ui.dp(ctx, 10), 0) })
        }
        head.addView(Ui.text(ctx, if (orderOpen) "\u25b4" else "\u25be", 16f, Ui.TEXT_DIM))
        card.addView(head, Ui.matchWidth())
        if (mine) myStats(d)?.let { card.addView(it, Ui.matchWidth(Ui.dp(ctx, 4))) }
        // The acting creature's Combat Pool dice (combat.md → Turn card ⑥).
        acting.pool?.takeIf { !it.hidden }?.let { pool ->
            card.addView(PoolView(ctx).apply { max = pool.max; remaining = pool.current }, Ui.matchWidth(Ui.dp(ctx, 6)))
        }
        return card
    }

    /** "HP 30/40   Mana 5/8   Toxicity 2/10" under "Your Turn"; what the server does not send is left out. */
    private fun myStats(d: Initiative): View? {
        val parts = listOfNotNull(
            d.order.find { it.isYou }?.hp?.takeIf { !it.hidden }?.let { "HP ${it.current}/${it.max}" },
            d.mana?.takeIf { it.max > 0 }?.let { "Mana ${manaLeft(d) ?: it.current}/${it.max}" },
            d.toxicity?.takeIf { it.max > 0 }?.let { "Toxicity ${it.current}/${it.max}" },
        )
        if (parts.isEmpty()) return null
        return Ui.text(ctx, parts.joinToString("   "), 14f, Ui.TEXT)
    }

    /**
     * What the player still has to act with, for the "Your Turn" line, and its
     * colour. Counted like the action cards do ([mainLeft], [fullRound]), so
     * the line and the cards agree. Null until the turn has begun.
     */
    private fun actionsLeft(d: Initiative): Pair<String, Int>? {
        val left = mainLeft(d) ?: return null
        return when {
            left > 0 -> Pair("$left Main ${if (left == 1) "Action" else "Actions"} Remaining", Ui.TEXT)
            fullRound(d) -> Pair("Full Round Attack", Ui.GOLD)
            else -> Pair("No Actions Remaining", Ui.TEXT_DIM)
        }
    }

    private fun fullOrder(col: LinearLayout, d: Initiative) {
        d.order.forEachIndexed { i, e ->
            val card = Ui.horizontal(ctx).apply {
                setPadding(Ui.dp(ctx, 12), Ui.dp(ctx, 10), Ui.dp(ctx, 12), Ui.dp(ctx, 10))
                background = Ui.rounded(
                    if (e.acting) Ui.CRIMSON_DARK else Ui.SURFACE, Ui.dpf(ctx, 10f),
                    if (e.acting) Ui.CRIMSON else null, Ui.dp(ctx, 2),
                )
            }
            card.addView(Ui.text(ctx, "${i + 1}", 16f, Ui.TEXT_DIM, bold = true),
                LinearLayout.LayoutParams(Ui.dp(ctx, 28), LinearLayout.LayoutParams.WRAP_CONTENT))
            val names = Ui.vertical(ctx)
            names.addView(Ui.text(ctx, e.name + if (e.isYou && !dmMode) "  (you)" else "", 15f,
                e.tier?.let { Ui.tierColor(it) } ?: Ui.TEXT, bold = e.acting || e.isYou))
            names.addView(Ui.text(ctx, if (e.isPc) "Player character" else "Enemy", 12f,
                if (e.isPc) Ui.TEXT_DIM else Ui.DIE_FAIL))
            if (e.states.isNotEmpty()) names.addView(Ui.text(ctx, e.states.joinToString(", "), 12f, Ui.AMBER), Ui.wrap(Ui.dp(ctx, 2)))
            // The DM tablet sees every creature in full (combat.md → DM tablet).
            if (dmMode) listOfNotNull(
                e.mana?.takeIf { !it.hidden && it.max > 0 }?.let { "Mana ${it.current}/${it.max}" },
                e.pool?.takeIf { !it.hidden }?.let { "Combat Pool ${it.current}/${it.max}" },
            ).takeIf { it.isNotEmpty() }?.let { names.addView(Ui.text(ctx, it.joinToString("   "), 12f, Ui.TEXT_DIM), Ui.wrap(Ui.dp(ctx, 2))) }
            card.addView(names, Ui.weighted())
            if (e.initiativeDice.isNotEmpty()) card.addView(DiceView(ctx).apply {
                neutral = true; perRow = e.initiativeDice.size; bodyColor = Ui.SURFACE_HI; show(e.initiativeDice, 1)
            }, LinearLayout.LayoutParams(Ui.dp(ctx, 20) * e.initiativeDice.size, LinearLayout.LayoutParams.WRAP_CONTENT).apply { rightMargin = Ui.dp(ctx, 8) })
            val side = Ui.vertical(ctx).apply { gravity = Gravity.END }
            side.addView(Ui.text(ctx, if (e.acting) "Turn" else if (e.acted) "Acted" else "Waiting", 13f,
                if (e.acting) Ui.GOLD else Ui.TEXT_DIM, bold = e.acting), Ui.wrap())
            e.hpBar?.let { side.addView(HpBarView.row(ctx, it), Ui.wrap(Ui.dp(ctx, 4))) }
            card.addView(side, Ui.wrap())
            Ui.makeTappable(card, ctx) { orderOpen = false; render() }
            col.addView(card, Ui.matchWidth(Ui.dp(ctx, 6)))
        }
    }

    // --- Actions --------------------------------------------------------------------

    /**
     * The groups every action but a Spell, a special action or a Consumable is listed under, in
     * order. What [groupOf] calls "Special" is a tile in the Special section instead (author, 2026-12-17).
     */
    private val groups = listOf("Melee", "Maneuver", "Ranged", "Move", "End Turn")

    private fun groupOf(o: TurnOption): String = when (o.kind) {
        "attack" -> if (o.ranged) "Ranged" else "Melee"
        "draw" -> "Ranged"
        "draw_weapon" -> if (o.ranged) "Ranged" else "Melee"
        "sheathe" -> "Melee"
        "maneuver" -> "Maneuver"
        "move", "five_foot_step" -> "Move"
        "end_turn" -> "End Turn"
        else -> "Special"
    }

    /**
     * Your Turn (android_app.md → Actions), as tiles: **Abilities** (special abilities and
     * Spells), **Mundane** (melee attacks by their weapon's icon, Combat Maneuvers, ranged attacks, Draw, Move, Five-Foot Step) and
     * **Items** (Consumables, then everything else carried). Out of combat Move is left out and
     * Skills come first. End Turn is the bottom bar's.
     */
    private fun actionPanel(col: LinearLayout, d: Initiative) {
        actionMenuStatus(col, d)
        // A die roll waiting on this player comes first: the actions come back once it is rolled.
        if (d.busy) return
        val dt = d.downtime
        dt?.sheathePrompt?.takeIf { it.isNotEmpty() }?.let { sheatheCard(col, it) }
        // On another creature's turn: Free actions and the Spells cast as a Reaction, nothing else.
        val offTurn = d.combatActive && !d.myTurn
        // A cast under way (Finish) and a held cast's channel are actions of their own, not versions to pick.
        val spells = d.options.filter { it.kind == "cast" && it.group != null && !it.label.startsWith("Finish") }
        val items = d.options.filter { it.kind == "item" }
        // The special actions (Abilities, Retarget, a held Spell's channel, Break Free…) are tiles
        // beside the Spells; so is a conjured weapon's strike (author, 2026-12-18).
        val specials = d.options.filter {
            it !in spells && it !in items && (groupOf(it) == "Special" || it.strikeSpell != null)
        }
        val mundane = d.options.filter { it !in spells && it !in items && it !in specials && !it.isEndTurn }
            .filter { d.combatActive || it.kind != "move" }
            .sortedBy { groups.indexOf(groupOf(it)) }
        if (openTile != null && spells.none { it.group == openTile } && specials.none { specialTileKey(it) == openTile } &&
            items.none { it.key == openTile } && mundane.none { it.key == openTile }) openTile = null

        val abilitiesHeader = when {
            !offTurn -> "Abilities"
            specials.isEmpty() -> "Reactions"
            spells.isNotEmpty() -> "Free actions and reactions"
            else -> "Abilities"
        }
        spellSection(col, d, spells, specials, dt, abilitiesHeader)
        if (mundane.isNotEmpty()) {
            col.addView(Ui.sectionHeader(ctx, if (offTurn) "Free actions" else "Mundane"))
            if (d.myTurn && fullRound(d) && (mainLeft(d) ?: 1) <= 0) {
                col.addView(Ui.text(ctx, "Full round attack: keep attacking while your Combat Pool lasts.", 13f, Ui.GOLD),
                    Ui.matchWidth(Ui.dp(ctx, 2)))
            }
            tilePicker(col, d, mundane.map { o ->
                OptionTile(o.key, listOf(o)) { tap ->
                    Tiles.tile(ctx, o.icon, o.name, sub = o.detail.ifBlank { null }, subLines = 2, iconDp = 40,
                        dim = blocker(d, o, null) != null, onTap = tap)
                }
            }, 3)
        }
        if (!offTurn) itemsSection(col, d, items, dt)
    }

    /**
     * Items: Consumables first (an action in combat; their own buttons out of it), then whatever
     * else is carried, for its description — not what is worn or equipped, Tattoos, Armor or the
     * sell pile, nor a weapon already under Mundane.
     */
    private fun itemsSection(col: LinearLayout, d: Initiative, items: List<TurnOption>, dt: com.dividetask.crimsonsteel.data.Downtime?) {
        val consumableNames = (items.map { it.name } + dt?.items.orEmpty().map { it.name }).toSet()
        val weaponNames = d.options.filter { it.kind == "attack" || it.kind == "draw" }.map { it.name }.toSet()
        val carried = if (dmMode) emptyList() else Session.sheet?.inventory?.carried.orEmpty().filter {
            it.category !in NOT_ITEMS && !it.equipped && it.name !in consumableNames && it.name !in weaponNames
        }
        val consumableTiles = if (dt == null) items.map { o ->
            OptionTile(o.key, listOf(o)) { tap -> consumableTile(o.icon, o.name, o.quantity, blocker(d, o, null) != null, tap) }
        } else emptyList()
        val outOfCombat = dt?.items.orEmpty().map { item -> consumableTile(item.icon, item.name, item.quantity) { itemDialog(d, item) } }
        val others = carried.map { row ->
            Tiles.tile(ctx, row.icon, row.name, count = if (row.quantity > 1) "\u00d7${row.quantity}" else null) { carriedDialog(row) }
        }
        if (consumableTiles.isEmpty() && outOfCombat.isEmpty() && others.isEmpty()) return
        col.addView(Ui.sectionHeader(ctx, "Items"))
        tilePicker(col, d, consumableTiles, consumablesAcross(), outOfCombat + others)
    }

    /** Asked as the phase leaves combat (encounter_design.md → Sheathed and drawn weapons). */
    private fun sheatheCard(col: LinearLayout, drawn: List<String>) {
        val card = Ui.card(ctx)
        card.addView(Ui.text(ctx, "Sheathe your weapons?", 18f, Ui.TEXT, bold = true))
        card.addView(Ui.text(ctx, drawn.joinToString(", "), 14f, Ui.TEXT_DIM), Ui.matchWidth(Ui.dp(ctx, 4)))
        val row = Ui.horizontal(ctx)
        fun answer(label: String, sheathe: Boolean) = Button(ctx).apply {
            text = label
            isEnabled = !busy
            setOnClickListener {
                busy = true
                render()
                Session.answerSheathe(sheathe) { r -> busy = false; afterChange(r) }
            }
        }
        row.addView(answer("Sheathe", true), Ui.weighted().apply { marginEnd = Ui.dp(ctx, 8) })
        row.addView(answer("Keep drawn", false), Ui.weighted())
        card.addView(row, Ui.matchWidth(Ui.dp(ctx, 8)))
        col.addView(card, Ui.matchWidth(Ui.dp(ctx, 8)))
    }

    /** A carried Item that is no action: what it is. */
    private fun carriedDialog(row: com.dividetask.crimsonsteel.data.InventoryRow) {
        val text = (listOf(row.description) + row.mechanics).filter { it.isNotBlank() }.joinToString("\n\n")
        Popup.alert(ctx).setTitle(row.kind ?: row.name).setMessage(text.ifBlank { row.category })
            .setPositiveButton("OK", null).showFit()
    }

    /** A tile that opens onto action cards: its key, those options, and the tile itself, given its tap. */
    private class OptionTile(val key: String, val options: List<TurnOption>, val view: (onTap: () -> Unit) -> View)

    /**
     * [tiles] (then [extra]) [across] to a row. A tap moves that tile to the top left with Back
     * under it and hides the others; to its right, its options as action cards, lowest Tier
     * first (author, 2026-12-16). The tile or Back closes it again and unpicks the option.
     */
    private fun tilePicker(col: LinearLayout, d: Initiative, tiles: List<OptionTile>, across: Int,
                           extra: List<View> = emptyList(), meta: Boolean = false) {
        fun toggle(t: OptionTile) {
            val opening = openTile != t.key
            openTile = if (opening) t.key else null
            clearSelection()
            // A tile of one option opens straight onto it.
            if (opening && t.options.size == 1) selectedKey = t.options.first().key
            scrollTarget = if (opening) "tile:${t.key}" else null
            render()
        }
        val open = tiles.find { it.key == openTile }
        if (open == null) {
            col.addView(Tiles.grid(ctx, across, tiles.map { t -> t.view { toggle(t) } } + extra), Ui.matchWidth())
            return
        }
        val row = Ui.horizontal(ctx).apply { gravity = Gravity.TOP }
        val left = Ui.vertical(ctx)
        left.addView(open.view { toggle(open) }.apply {
            background = Ui.rounded(Ui.SURFACE_HI, Ui.dpf(ctx, 8f), Ui.GOLD, Ui.dp(ctx, 1))
        }, Ui.matchWidth())
        left.addView(Button(ctx).apply { text = "Back"; setOnClickListener { toggle(open) } }, Ui.matchWidth(Ui.dp(ctx, 6)))
        row.addView(left, Ui.weighted().apply { marginEnd = Ui.dp(ctx, 8) })
        val right = Ui.vertical(ctx)
        for (o in open.options.sortedBy { it.tier ?: 0 }) right.addView(optionCard(d, o, meta = meta), Ui.matchWidth(Ui.dp(ctx, 4)))
        row.addView(right, Ui.weighted(2f))
        col.addView(row, Ui.matchWidth())
        if (scrollTarget == "tile:${open.key}") { scrollTarget = null; scrollToTop(row) }
    }

    /**
     * Spells: a tile per Spell group with its icon, its description and the Tiers the creature
     * has of it; one of a single version goes by that version's name. Out of combat the Rituals
     * tile sits beside them.
     */
    private fun spellSection(col: LinearLayout, d: Initiative, spells: List<TurnOption>, specials: List<TurnOption>,
                             dt: com.dividetask.crimsonsteel.data.Downtime?, header: String) {
        val rituals = dt?.ritualFamilies.orEmpty()
        if (spells.isEmpty() && specials.isEmpty() && rituals.isEmpty()) return
        col.addView(Ui.sectionHeader(ctx, header))
        val tiles = spells.groupBy { it.group!! }.map { (key, opts) ->
            OptionTile(key, opts) { tap ->
                val one = opts.size == 1
                val first = opts.minByOrNull { it.tier ?: 0 }!!
                Tiles.tile(ctx, if (one) first.icon else first.groupIcon ?: opts.firstNotNullOfOrNull { it.icon },
                    if (one) first.name else first.groupName.ifBlank { first.name }, Ui.tierColor(first.tier ?: 0),
                    first.groupDescription.ifBlank { first.description }, subLines = 2, iconDp = 40,
                    dim = opts.none { blocker(d, it, null) == null }, tiers = opts.mapNotNull { it.tier }, onTap = tap)
            }
        }
        // A special action: a tile of its own, opening straight onto its card. What one active Spell
        // offers (its strike, Retarget, channel, End…) is one tile opening onto all of them (author, 2026-12-18).
        val specialTiles = specials.groupBy { specialTileKey(it) }.map { (key, opts) ->
            val o = opts.first()
            OptionTile(key, opts) { tap ->
                val spell = o.tileSpell
                val tier = opts.firstNotNullOfOrNull { it.tier }
                Tiles.tile(ctx, opts.firstNotNullOfOrNull { it.icon }, spell ?: o.name, tier?.let { Ui.tierColor(it) } ?: Ui.TEXT,
                    if (spell != null) listOfNotNull("Active", opts.firstNotNullOfOrNull { it.strikeCost }).joinToString("\n")
                    else o.detail.ifBlank { o.description }, subLines = 2, iconDp = 40,
                    dim = opts.all { blocker(d, it, null) != null }, iconEnded = spell == null && o.iconEnded, onTap = tap)
            }
        }
        val ritualTile = if (dt == null || rituals.isEmpty()) null else
            Tiles.tile(ctx, RITUAL_ICON, "Rituals", Ui.GOLD, count = "\u00d7${rituals.size}", iconDp = 40) { ritualPicker(dt) }
        tilePicker(col, d, tiles + specialTiles, 3, listOfNotNull(ritualTile), meta = true)
    }

    /** The Special section's tile for a special action: its active Spell's, else its own. */
    private fun specialTileKey(o: TurnOption) = o.tileSpell?.let { "active:$it" } ?: "special:${o.key}"

    /** What the player has asked for and what is under way. */
    private fun actionMenuStatus(col: LinearLayout, d: Initiative) {
        if (d.requests.isNotEmpty() && !dmMode) {
            col.addView(Ui.sectionHeader(ctx, "Sent to the DM this turn"))
            val card = Ui.card(ctx)
            for (r in d.requests) card.addView(Ui.text(ctx, "\u2022 ${r.summary}", 14f, Ui.TEXT), Ui.matchWidth(Ui.dp(ctx, 2)))
            card.addView(Button(ctx).apply {
                text = "Undo last"
                isEnabled = !busy
                setOnClickListener {
                    send { Session.withdrawRequest(d.requests.last().id, it) }
                }
            }, Ui.wrap().apply {
                gravity = Gravity.END
            })
            col.addView(card, Ui.matchWidth())
        }

        flowsSection(col, d)
    }

    /** Why [opt] can't be requested with [dice] right now, or null if it can. */
    private fun blocker(d: Initiative, opt: TurnOption, dice: Int?): String? {
        if (opt.isEndTurn) return null
        opt.disabledReason?.let { return it.replaceFirstChar { c -> c.uppercase() } + "." }
        if (opt.category == ActionCategory.MAIN && (mainLeft(d) ?: 1) <= 0 && !(opt.kind == "attack" && fullRound(d))) {
            return "No Main Actions left."
        }
        if (opt.manaCost > 0 && (manaLeft(d) ?: Int.MAX_VALUE) < opt.manaCost) return "Not enough mana."
        if (opt.dice.isNotEmpty()) {
            if (dice == null) {
                return if (opt.dice.none { affordable(d, it.poolCost, it.affordable) }) "Not enough Combat Pool." else null
            }
            val choice = opt.dice.find { it.dice == dice } ?: return "Choose how many dice."
            if (!affordable(d, choice.poolCost, choice.affordable)) return "Not enough Combat Pool."
        } else if ((opt.poolCost ?: 0) > poolLeft(d)) {
            return "Not enough Combat Pool."
        }
        return null
    }

    private fun affordable(d: Initiative, cost: Int, serverSays: Boolean) = serverSays && cost <= poolLeft(d)

    /** Combat Pool the selected option would spend with the selected dice (0 when nothing is chosen yet). */
    private fun selectedCost(d: Initiative): Int {
        val opt = d.options.find { it.key == selectedKey } ?: return 0
        return if (opt.dice.isEmpty()) opt.poolCost ?: 0
        else opt.dice.find { it.dice == selectedDice }?.poolCost ?: 0
    }

    /** "Nature: 6 dice, +2" — the skill the action rolls. */
    private fun skillLine(opt: TurnOption): String? = opt.skill?.let { "${it.name}: ${it.dice} dice, ${Ui.signed(it.bonus)}" }

    /** [meta]: a Spell's Range, Duration and Save under its dice (the versions of a Spell group). */
    private fun optionCard(d: Initiative, opt: TurnOption, meta: Boolean = false): View {
        val isSelected = opt.key == selectedKey
        val baseBlocker = blocker(d, opt, null)
        val card = Ui.vertical(ctx, 12).apply {
            background = Ui.rounded(
                if (isSelected) Ui.SURFACE_HI else Ui.SURFACE, Ui.dpf(ctx, 10f),
                if (isSelected) Ui.GOLD else null, Ui.dp(ctx, 1),
            )
        }
        // Spells and spell items: the name in its Tier colour, no "Tier n" text.
        val nameColor = when {
            baseBlocker != null -> Ui.TEXT_FAINT
            opt.tier != null -> Ui.tierColor(opt.tier)
            else -> Ui.TEXT
        }
        val title = Ui.horizontal(ctx)
        if (opt.kind == "cast") {
            // "Heal  (Invocation +3)", then "4–7 dice · 2 mana", then what the spell does.
            title.addView(Ui.text(ctx, opt.name, 16f, nameColor, bold = true))
            val picked = chosenSkill(opt)
            if (isSelected && picked != null) {
                title.addView(Ui.text(ctx, "  (${picked.name} ${Ui.signed(picked.bonus)})", 14f, Ui.TEXT_DIM))
            } else opt.skill?.let { sk ->
                title.addView(Ui.text(ctx, "  (${sk.name} ${Ui.signed(sk.bonus)})", 14f, Ui.TEXT_DIM))
            }
            card.addView(title, Ui.matchWidth())
            val facts = listOfNotNull(
                opt.dice.takeIf { it.isNotEmpty() }?.let { dice ->
                    val lo = dice.minOf { it.dice }; val hi = dice.maxOf { it.dice }
                    if (lo == hi) "$lo dice" else "$lo\u2013$hi dice"
                },
                opt.manaCost.takeIf { it > 0 }?.let { "$it mana" },
            )
            if (facts.isNotEmpty()) card.addView(Ui.text(ctx, facts.joinToString(" \u00b7 "), 13f, Ui.TEXT, bold = true), Ui.matchWidth(Ui.dp(ctx, 2)))
            if (meta && opt.meta.isNotBlank()) card.addView(Ui.text(ctx, opt.meta, 12f, Ui.TEXT), Ui.matchWidth(Ui.dp(ctx, 2)))
            if (opt.description.isNotBlank()) card.addView(Ui.text(ctx, opt.description, 12f, Ui.TEXT_DIM), Ui.matchWidth(Ui.dp(ctx, 4)))
        } else {
            title.addView(Ui.text(ctx, opt.name, 16f, nameColor, bold = true), Ui.weighted())
            if (opt.manaCost > 0) title.addView(Ui.text(ctx, "${opt.manaCost} mana", 12f, Ui.TEXT_DIM))
            card.addView(title, Ui.matchWidth())
            skillLine(opt)?.let { card.addView(Ui.text(ctx, it, 13f, Ui.TEXT, bold = true), Ui.matchWidth(Ui.dp(ctx, 2))) }
            if (opt.kind == "item" && opt.meta.isNotBlank()) card.addView(Ui.text(ctx, opt.meta, 12f, Ui.TEXT), Ui.matchWidth(Ui.dp(ctx, 2)))
            if (opt.detail.isNotBlank()) card.addView(Ui.text(ctx, opt.detail, 12f, Ui.TEXT_DIM), Ui.matchWidth(Ui.dp(ctx, 2)))
            if (opt.kind == "item" && opt.description.isNotBlank()) card.addView(Ui.text(ctx, opt.description, 12f, Ui.TEXT_DIM), Ui.matchWidth(Ui.dp(ctx, 4)))
        }
        if (baseBlocker != null && !isSelected) {
            card.addView(Ui.text(ctx, baseBlocker, 12f, Ui.DIE_FAIL), Ui.matchWidth(Ui.dp(ctx, 2)))
        }

        Ui.makeTappable(card, ctx) {
            if (selectedKey == opt.key) clearSelection() else {
                selectedKey = opt.key; selectedDice = null; selectedSkill = null; mapOpen = true
                scrollTarget = opt.key  // the chosen action comes to the top of the screen
            }
            render()
        }

        if (isSelected) {
            if (opt.skills.size > 1) skillPicker(card, opt)
            if (opt.needsTarget) targetPicker(card, d, opt)
            when (opt.target) {
                "self" -> card.addView(Ui.text(ctx, "Target: yourself", 13f, Ui.TEXT_DIM), Ui.matchWidth(Ui.dp(ctx, 8)))
                "object" -> card.addView(Ui.text(ctx, "Target: an object (the DM handles it)", 13f, Ui.TEXT_DIM), Ui.matchWidth(Ui.dp(ctx, 8)))
                "area" -> card.addView(Ui.text(ctx, "An area: the DM places it on the map, and everyone caught in it saves.", 13f, Ui.TEXT_DIM),
                    Ui.matchWidth(Ui.dp(ctx, 8)))
                "point" -> card.addView(Ui.text(ctx, "A point: the DM places it on the map. No save.", 13f, Ui.TEXT_DIM),
                    Ui.matchWidth(Ui.dp(ctx, 8)))
            }
            val cost = selectedCost(d)
            val left = poolLeft(d).coerceAtLeast(0)
            card.addView(Ui.text(ctx, opt.category.label, 13f, Ui.TEXT_DIM), Ui.matchWidth(Ui.dp(ctx, 10)))
            // The Combat Pool only for actions that spend dice, with what this choice would spend in yellow.
            if (opt.dice.isNotEmpty() || (opt.poolCost ?: 0) > 0) {
                card.addView(Ui.text(ctx, "Combat Pool: $left dice" + if (cost > 0) " \u2014 this uses $cost" else "",
                    13f, Ui.TEXT, bold = true), Ui.matchWidth(Ui.dp(ctx, 6)))
                d.pool?.let { pool ->
                    card.addView(PoolView(ctx).apply { max = pool.max; remaining = left; highlight = cost },
                        Ui.matchWidth(Ui.dp(ctx, 4)))
                }
            }
            if (opt.manaCost > 0) d.mana?.let { m ->
                card.addView(Ui.text(ctx, "Mana: ${m.current} of ${m.max} \u2014 this uses ${opt.manaCost}", 13f, Ui.TEXT, bold = true),
                    Ui.matchWidth(Ui.dp(ctx, 6)))
            }
            // What lands on the target: their meter, the player's own on themselves (action_panel.md ⑩).
            val toxTarget = if (opt.needsTarget) d.targets.find { it.combatantId == selectedTarget }?.let { it.toxicity } else d.toxicity
            if (opt.toxicity > 0) toxTarget?.let { t ->
                card.addView(Ui.text(ctx, "Magic toxicity: ${t.current} (threshold ${t.max}) \u2014 this adds ${opt.toxicity}",
                    13f, if (t.current + opt.toxicity > t.max) Ui.DIE_FAIL else Ui.TEXT, bold = true), Ui.matchWidth(Ui.dp(ctx, 6)))
            }
            if (opt.dice.isNotEmpty()) {
                card.addView(Ui.text(ctx, "How many dice?", 13f, Ui.TEXT, bold = true), Ui.matchWidth(Ui.dp(ctx, 10)))
                card.addView(diceStrip(d, opt), Ui.matchWidth(Ui.dp(ctx, 4)))
                if (opt.speed > 0 && selectedDice != null) {
                    card.addView(Ui.text(ctx, "$selectedDice dice + Speed ${opt.speed} = $cost Combat Pool dice", 12f, Ui.TEXT_DIM),
                        Ui.matchWidth(Ui.dp(ctx, 4)))
                }
            }
            val needsDice = opt.dice.isNotEmpty() && selectedDice == null
            val needsTarget = opt.needsTarget && targetsFor(d, opt).none { it.combatantId == selectedTarget }
            val blocker = blocker(d, opt, selectedDice)
            val targetName = d.targets.find { it.combatantId == selectedTarget }?.name
            val confirm = Button(ctx).apply {
                text = when {
                    needsTarget -> "Choose a target"
                    needsDice -> "Choose dice"
                    opt.kind == "attack" -> "Attack $targetName with ${opt.strikeSpell ?: opt.name}"
                    opt.kind == "retarget" -> "${opt.name} to ${targetWord(d)}"
                    opt.needsTarget -> "${opt.actionText} on ${targetWord(d)}"
                    else -> opt.actionText
                }
                isEnabled = blocker == null && !needsDice && !needsTarget && !busy
                setOnClickListener { request(opt) }
            }
            if (blocker != null && !needsDice) card.addView(Ui.text(ctx, blocker, 12f, Ui.DIE_FAIL), Ui.matchWidth(Ui.dp(ctx, 6)))
            card.addView(confirm, Ui.matchWidth(Ui.dp(ctx, 8)))
        }
        if (isSelected && scrollTarget == opt.key) { scrollTarget = null; scrollToTop(card) }
        return card
    }

    /**
     * The dice picker: one die for each die below the action's minimum (always
     * included), then one die button per count. Choosing a count lights every
     * die up to it — choosing 6 lights the 5 dice to its left and the 6 button.
     */
    private fun diceStrip(d: Initiative, opt: TurnOption): View =
        Ui.diceStrip(ctx, diceFor(opt).map { c ->
            Triple(c.dice, affordable(d, c.poolCost, c.affordable)) { selectedDice = c.dice; render() }
        }, selectedDice ?: 0, speed = opt.speed)

    private fun request(opt: TurnOption) {
        val ask = {
            busy = true
            render()
            val target = if (opt.needsTarget) selectedTarget else null
            val skill = if (opt.skills.size > 1) chosenSkill(opt)?.key else null
            Session.requestAction(opt.key, if (opt.dice.isEmpty()) null else selectedDice, target, skill) { r ->
                busy = false
                if (r.isSuccess) {
                    clearSelection()
                    // A draw leaves its group open: the attack it readies is listed there.
                    if (opt.kind != "draw") { openGroup = null; openTile = null }
                    // Taken: its sound (if any) is offered in the audio bar at the bottom.
                    opt.sound?.let { SoundPlayer.offer(opt.name, it) }
                }
                afterChange(r)
            }
        }
        if (opt.isEndTurn) Popup.confirm(ctx, "End your turn?", null, "End turn") { ask() } else ask()
    }

    /** An Approval Request answered: the next shows at once; the answer goes out through [ApprovalOutbox]. */
    private fun answer(key: String, call: ((Result<Unit>) -> Unit) -> Unit) {
        ApprovalOutbox.add(key, call) { r -> afterChange(r) }
        render()
    }

    /** One request at a time: [call] is handed the callback that ends it and refreshes the screen. */
    private fun send(call: ((Result<Unit>) -> Unit) -> Unit) {
        if (busy) return
        busy = true
        call { r -> busy = false; afterChange(r) }
    }

    private fun afterChange(r: Result<Unit>) {
        r.onFailure { e ->
            val msg = (e as? com.dividetask.crimsonsteel.net.ApiException)?.error ?: "Connection problem"
            toast("Not sent: $msg")
        }
        refresh(force = true)
    }

    private fun clearSelection() {
        selectedKey = null
        selectedDice = null
        selectedSkill = null
        selectedTarget = null
        mapOpen = true
    }

    // --- Attacks: target, prompts, status -------------------------------------------

    /** The chosen target in a sentence: "yourself" or their name. */
    private fun targetWord(d: Initiative): String =
        d.targets.find { it.combatantId == selectedTarget }?.let { if (it.self) "yourself" else it.name } ?: ""

    /** Who an option may target: attacks never yourself; Spells and Items anyone but those the option leaves out. */
    private fun targetsFor(d: Initiative, opt: TurnOption) =
        d.targets.filter { (opt.kind != "attack" || !it.self) && it.combatantId !in opt.notTargets }

    /** Who to target: one chip per Combatant, enemies first (yourself last, for Spells / Items). */
    private fun chosenSkill(opt: TurnOption): SkillChoice? =
        opt.skills.find { it.key == selectedSkill } ?: opt.skills.firstOrNull()

    /** The dice counts the chosen Skill's Dice Cap allows. */
    private fun diceFor(opt: TurnOption): List<DiceChoice> {
        val cap = chosenSkill(opt)?.dice ?: return opt.dice
        return opt.dice.filter { it.dice <= cap }
    }

    /** A Bard's spell: which Perform Skill casts it (each may carry its own bonus). */
    private fun skillPicker(card: LinearLayout, opt: TurnOption) {
        card.addView(Ui.text(ctx, "Which skill?", 13f, Ui.TEXT, bold = true), Ui.matchWidth(Ui.dp(ctx, 10)))
        val current = chosenSkill(opt)
        card.addView(Ui.grid(ctx, 2, opt.skills.map { sk ->
            Ui.chip(ctx, "${sk.name} ${Ui.signed(sk.bonus)}", sk.key == current?.key) {
                selectedSkill = sk.key
                if ((selectedDice ?: 0) > sk.dice) selectedDice = null
                render()
            }.apply { gravity = Gravity.CENTER; maxLines = 1 }
        }, gapDp = 4), Ui.matchWidth())
    }

    private fun targetPicker(
card: LinearLayout, d: Initiative, opt: TurnOption) {
        val all = targetsFor(d, opt)
        // A conjured weapon already aimed strikes its own target: picked for the player.
        if (selectedTarget == null && all.size == 1 && opt.key.startsWith("strike:")) selectedTarget = all.first().combatantId
        val map = d.map
        val onMap = map?.tokens?.mapNotNull { it.combatantId }?.toSet().orEmpty()
        val mapped = all.filter { it.combatantId in onMap }
        if (map != null && mapped.isNotEmpty()) {
            val picked = all.find { it.combatantId == selectedTarget }
            card.addView(Ui.text(ctx, "Target: " + (picked?.name ?: if (mapOpen) "tap one on the map" else "choose one"),
                13f, Ui.TEXT, bold = true), Ui.matchWidth(Ui.dp(ctx, 10)))
            // Picking a target (here or with its button) puts the map away, so the rest of the action is in view.
            if (mapOpen) card.addView(MapTargetView(ctx, map, mapped.associate { it.combatantId to it.enemy }, selectedTarget) { id ->
                selectedTarget = id; mapOpen = false; render()
            }, Ui.matchWidth(Ui.dp(ctx, 6)))
            card.addView(pill(if (mapOpen) "Hide map" else "Show map") { mapOpen = !mapOpen; render() },
                Ui.wrap()
                    .apply { topMargin = Ui.dp(ctx, 8) })
        } else {
            card.addView(Ui.text(ctx, "Target", 13f, Ui.TEXT, bold = true), Ui.matchWidth(Ui.dp(ctx, 10)))
        }
        // A button for every target as well, under the map.
        card.addView(Ui.grid(ctx, 2, all.map { t ->
            Ui.chip(ctx, t.name + if (t.dying) " (dying)" else "", t.combatantId == selectedTarget,
                color = if (t.enemy) Ui.TEXT else Ui.TEXT_DIM, edge = if (t.enemy) Ui.DIE_FAIL else Ui.SURFACE_HI) {
                selectedTarget = t.combatantId; mapOpen = false; render()
            }.apply { gravity = Gravity.CENTER; maxLines = 1; ellipsize = android.text.TextUtils.TruncateAt.END }
        }, gapDp = 4), Ui.matchWidth())
        if (all.isEmpty()) card.addView(Ui.text(ctx, "No one to target.", 13f, Ui.TEXT_DIM))
    }

    /** This player's own attacks in progress, one line per step. */
    private fun flowsSection(col: LinearLayout, d: Initiative) {
        if (d.flows.isEmpty()) return
        col.addView(Ui.sectionHeader(ctx, "In progress"))
        for (f in d.flows) {
            val card = Ui.card(ctx)
            card.addView(Ui.text(ctx, f.summary, 15f, Ui.TEXT, bold = true))
            card.addView(Ui.text(ctx, stageText(f.stage), 12f, Ui.GOLD), Ui.matchWidth(Ui.dp(ctx, 2)))
            for (st in f.steps) {
                val what = when {
                    st.step == "declare" -> "Your request"
                    st.step == "defense" -> "${st.owner}'s defense"
                    st.step == "ally_defense" -> "${st.owner}'s shield"
                    st.step.startsWith("luck:") -> "${st.owner}'s Luck"
                    st.step.startsWith("inspire:") -> "${st.owner}'s Timely Inspiration"
                    st.step.startsWith("roll:") -> "${st.owner} rolls"
                    else -> st.step
                }
                val state = when (st.status) {
                    "waiting" -> "waiting"
                    "submitted" -> "${st.summary ?: "answered"} \u2014 waiting for the DM"
                    else -> st.summary ?: "done"
                }
                val fin = st.final
                if (st.step.startsWith("roll:") && fin != null) {
                    // Dice, coloured by what each counts for — never a list of numbers.
                    val n = st.successes ?: com.dividetask.crimsonsteel.dice.DiceRules.dois(fin, st.tn, st.startingValue)
                    val crits = fin.count { it == com.dividetask.crimsonsteel.dice.DiceConfig.DIE_SIZE }
                    card.addView(Ui.text(ctx, "\u2022 $what: ${Ui.successes(n)}" +
                        (if (crits > 0) ", $crits crit${if (crits == 1) "" else "s"}" else "") +
                        (if (st.status == "submitted") " \u2014 waiting for the DM" else ""), 13f, Ui.TEXT),
                        Ui.matchWidth(Ui.dp(ctx, 4)))
                    card.addView(DiceView(ctx).apply {
                        perRow = 8; bodyColor = CARD_BLANK; colorByResult = true; startingValue = st.startingValue
                        showHistory(st.dice ?: fin, st.rerolled, fin, st.tn)
                    }, Ui.matchWidth(Ui.dp(ctx, 2)))
                    continue
                }
                card.addView(Ui.text(ctx, "\u2022 $what: $state", 13f, if (st.status == "approved") Ui.TEXT_DIM else Ui.TEXT),
                    Ui.matchWidth(Ui.dp(ctx, 3)))
            }
            col.addView(card, Ui.matchWidth(Ui.dp(ctx, 4)))
        }
    }

    private fun stageText(stage: String) = when (stage) {
        "declare" -> "Waiting for the DM to approve"
        "builder" -> "The DM is running it"
        else -> stage
    }

    /** Every roll this player owns in the actions on screen (task ids): "You", Roll buttons. */
    private var myRollTasks: Set<String> = emptySet()

    /**
     * A choice waiting on the player (a defense, an ally's shield, Luck):
     *
     *   Garroth Vask Attacks Wolf with Great Sword        (the action)
     *   Use your luck?  3 Luck remaining                  (the question)
     *   Help Garroth Vask's Attack      [dice]            (each group, bold,
     *   Hinder Garroth Vask's Attack    [dice]             with its dice)
     *   …
     *   [ Help Garroth Vask's Attack — reroll 2 dice ]    (green to help, red to hinder)
     */
    private fun promptCard(p: com.dividetask.crimsonsteel.data.Prompt): View {
        if (p.kind == "roll" && p.roll != null) return rollCard(p)
        val card = Ui.vertical(ctx, 12).apply {
            background = Ui.rounded(Ui.CRIMSON_DARK, Ui.dpf(ctx, 10f), if (p.waiting) Ui.GOLD else Ui.SURFACE_HI, Ui.dp(ctx, 2))
        }
        card.addView(Ui.text(ctx, p.actionLine ?: p.body, 20f, Ui.TEXT, bold = true))
        val question = Ui.horizontal(ctx).apply { gravity = Gravity.BOTTOM }
        question.addView(Ui.text(ctx, p.title, 17f, Ui.GOLD, bold = true))
        p.luckRemaining?.let {
            question.addView(Ui.text(ctx, "   $it Luck remaining", 14f, Ui.TEXT_DIM))
        }
        card.addView(question, Ui.matchWidth(Ui.dp(ctx, 4)))
        if (!p.waiting) {
            card.addView(Ui.text(ctx, if (dmMode) "Sent: ${p.summary ?: ""}." else "Sent: ${p.summary ?: ""} \u2014 waiting for the DM.", 13f, Ui.TEXT_DIM),
                Ui.matchWidth(Ui.dp(ctx, 8)))
            return card
        }

        p.cannot?.let { why ->
            card.addView(Ui.text(ctx, why, 16f, Ui.TEXT, bold = true), Ui.matchWidth(Ui.dp(ctx, 10)))
            val none = p.options.firstOrNull { it.group == "none" } ?: return card
            card.addView(Button(ctx).apply {
                text = "Confirm"
                isEnabled = !busy
                setOnClickListener {
                    busy = true
                    render()
                    Session.answerPrompt(p.flowId, p.taskId, none.value) { r -> busy = false; afterChange(r) }
                }
            }, Ui.matchWidth(Ui.dp(ctx, 12)))
            return card
        }
        // The groups with dice, each under its bold name (Help / Hinder …, Dodge,
        // Parry…), then the plain choices (No luck, No defense) last.
        val picked = promptPick[p.taskId]
        val groups = p.options.groupBy { it.group }
        for ((_, opts) in groups) {
            val withDice = opts.filter { it.dice != null }
            if (withDice.isEmpty()) continue
            // A parrying weapon's Speed is spent on top of the dice: in the name, and as the amber S dice.
            val speed = withDice.maxOf { it.speed }
            card.addView(Ui.text(ctx, opts.first().groupLabel + if (speed > 0) " (Speed $speed)" else "", 15f, Ui.TEXT, bold = true),
                Ui.matchWidth(Ui.dp(ctx, 12)))
            val chosen = withDice.find { it.value == picked }?.dice ?: 0
            card.addView(Ui.diceStrip(ctx, withDice.map { o ->
                Triple(o.dice!!, !o.disabled) { promptPick[p.taskId] = o.value; render() }
            }, chosen, speed = speed), Ui.matchWidth(Ui.dp(ctx, 4)))
            if (speed > 0 && chosen > 0) {
                card.addView(Ui.text(ctx, "$chosen dice + Speed $speed = ${chosen + speed} Combat Pool dice", 12f, Ui.TEXT_DIM),
                    Ui.matchWidth(Ui.dp(ctx, 4)))
            }
            // The server's own reason when it gives one (Luck never costs Combat Pool).
            if (withDice.all { it.disabled }) {
                val why = withDice.firstNotNullOfOrNull { it.reason } ?: "Not enough Combat Pool."
                card.addView(Ui.text(ctx, why, 12f, Ui.DIE_FAIL), Ui.matchWidth(Ui.dp(ctx, 2)))
            }
        }
        for ((_, opts) in groups) {
            if (opts.any { it.dice != null }) continue
            for (o in opts) card.addView(choiceChip(o.summary, o.value == picked, !o.disabled) {
                promptPick[p.taskId] = o.value; render()
            }, Ui.matchWidth(Ui.dp(ctx, 10)))
        }
        val pick = p.options.find { it.value == picked }
        card.addView(Button(ctx).apply {
            text = pick?.summary ?: "Choose one"
            isEnabled = pick != null && !busy
            // Helping is green, hindering red.
            when (pick?.tone) {
                "help" -> { setBackgroundColor(Ui.NUM_SUCCESS); setTextColor(android.graphics.Color.WHITE) }
                "hinder" -> { setBackgroundColor(Ui.NUM_FAIL); setTextColor(android.graphics.Color.WHITE) }
            }
            setOnClickListener {
                busy = true
                render()
                Session.answerPrompt(p.flowId, p.taskId, pick!!.value) { r ->
                    busy = false
                    if (r.isSuccess) promptPick.remove(p.taskId)
                    afterChange(r)
                }
            }
        }, Ui.matchWidth(Ui.dp(ctx, 12)))
        return card
    }

    /**
     * An action the DM just shared (Confirm): throw every Roll this phone has
     * not thrown yet onto the dice table — the first throw as rolled, then
     * the Luck rerolls and nudges, marked — with the action as its title.
     */
    private fun throwShared(d: Initiative) {
        val act = ctx as? android.app.Activity ?: return
        for (a in d.shared) {
            val fresh = a.rolls.filter { r -> r.final != null && "${r.taskId}:${r.final}" !in thrownShared && r.taskId !in shownRolling }
            if (fresh.isEmpty()) continue
            // The player's own Rolls first (docs/tablet_design/rolling.md → The dice table ③).
            val (mine, others) = a.rolls.withIndex().partition { (_, r) -> r.taskId in myRollTasks || r.owner == d.characterName }
            val zones = (mine + others).map { (i, r) ->
                RollTable.Zone(r.taskId, zoneLabel(r), r.color ?: RollTable.colorFor(i), r.extra)
            }
            for (r in fresh) {
                thrownShared += "${r.taskId}:${r.final}"
                shownRolling += r.taskId
                RollTable.throwDice(act, a.flowId, zones, r.taskId, r.dice ?: r.final!!, r.rerolled, r.final!!, r.tn, r.startingValue,
                    title = a.actionLine, failureModifier = r.failureModifier)
            }
        }
    }


    // --- Rolls ----------------------------------------------------------------------

    /**
     * The player's own Rolls thrown here whose dice the server has not sent back
     * yet (task ids). Per screen: leaving the tab clears a throw that never finished.
     */
    private val inFlightRolls = mutableSetOf<String>()

    /** Not-yet-rolled dice under an action: plain light grey. */
    private val CARD_BLANK = 0xFFE5E7EB.toInt()

    /** The dice table's parts of the screen for an action: one per Roll, the player's own first. */
    private fun zonesFor(p: com.dividetask.crimsonsteel.data.Prompt): List<RollTable.Zone> {
        val mine = p.allRolls.filter { it.taskId in myRollTasks || it.taskId == p.taskId }
        val others = p.allRolls.filter { it !in mine }
        return (mine + others).mapIndexed { i, r ->
            RollTable.Zone(r.taskId, zoneLabel(r), diceColorOf(p, r, i), r.extra)
        }
    }

    /**
     * A Roll's label on the dice table: the character's name and the Roll's
     * TN — "Wolf (TN 9)" — or, for a Damage Rider, its kind — "Garroth Vask
     * (Vicious Damage)" — or, for a weapon's extra dice, their name —
     * "Garroth Vask (✦ Flaming dice)".
     */
    private fun zoneLabel(r: com.dividetask.crimsonsteel.data.RollLine): String = when {
        r.rider -> "${r.owner} (${r.what.ifBlank { r.name }} Damage)"
        r.extra -> "${r.owner} ($EXTRA_MARK ${r.what.ifBlank { r.name }})"
        else -> "${r.owner} (TN ${r.tn})"
    }

    /** Each roller's own dice colour, as the server sends it (the same on every phone). */
    private fun diceColorOf(p: com.dividetask.crimsonsteel.data.Prompt, r: com.dividetask.crimsonsteel.data.RollLine, i: Int): Int =
        flavorColor(r) ?: r.color ?: if (r.taskId in myRollTasks || r.taskId == p.taskId) com.dividetask.crimsonsteel.net.Session.diceColor else RollTable.colorFor(i)

    /**
     * The roll card: the action as a header ("Casting Fire Dart"), then each
     * Roll — the player's own first label ("Arcana +3"), the others by name
     * ("Wolf Dodging +2") — with one die per die. The player's Roll button
     * sits under their dice. Every Roll's dice roll on screen when its result
     * arrives (the player's own the moment they press Roll), then stay showing.
     */
    /** An action this player watches (rolls nothing in it), shown as a read-only roll card. */
    private fun viewOf(a: com.dividetask.crimsonsteel.data.SharedAction) = com.dividetask.crimsonsteel.data.Prompt(
        flowId = a.flowId, taskId = "", kind = "view", step = "", title = a.actionLine, body = "", status = "approved",
        summary = null, options = emptyList(), roll = null, allRolls = a.rolls, headline = a.headline ?: a.actionLine,
        actionLine = a.actionLine,
    )

    /** A weapon's flavored extra dice take their Damage Type's colour; Enhancement dice the roller's own. */
    private fun flavorColor(r: com.dividetask.crimsonsteel.data.RollLine): Int? =
        r.flavor?.type?.let { FLAVOR_COLORS[it] ?: FLAVOR_DEFAULT }.takeIf { r.extra }

    /**
     * Pending Roll (android_app.md → Pending Roll): this player's own Roll of an action, e.g.
     *
     *   Ash attacks The Banshee with Gary Axe                     (the action)
     *   Gary Axe (TN 4)          Bonus +4 (+1 Competency +1 Guidance +2 Circumstance)
     *   2 Additional Fire Dice (Fire does 1 more damage on a hit)
     *   [dice in the player's colour][dice in Fire's colour]
     *   [ Roll ]
     *
     * Null when the action has no Roll of this player's but its extra dice (the old card shows it).
     */
    private fun pendingRollCard(p: com.dividetask.crimsonsteel.data.Prompt,
                                own: List<com.dividetask.crimsonsteel.data.Prompt>): View? {
        val ownIds = own.map { it.taskId }.toSet()
        val lines = p.allRolls.filter { it.taskId in ownIds }
        val main = lines.firstOrNull { !it.extra } ?: return null
        val extras = lines.filter { it.extra && it.diceCount > 0 }
        val ownById = own.associateBy { it.taskId }
        val card = Ui.vertical(ctx, 14).apply {
            background = Ui.rounded(Ui.CRIMSON_DARK, Ui.dpf(ctx, 10f), if (p.waiting) Ui.GOLD else Ui.SURFACE_HI, Ui.dp(ctx, 2))
        }
        // From the player's side (cards.md → Pending Roll ①): *Attacking The Banshee with Greataxe*.
        card.addView(Ui.text(ctx, p.headline ?: p.actionLine ?: p.title, 22f, Ui.GOLD, bold = true))
        val locked = own.any { it.roll?.locked == true }
        // One waiting line, at the top (②).
        (if (locked) "Waiting for DM to calculate modifiers" else own.firstNotNullOfOrNull { it.waitingFor })
            ?.let { card.addView(Ui.text(ctx, it, 14f, Ui.TEXT), Ui.matchWidth(Ui.dp(ctx, 4))) }

        val tnUnknown = own.any { it.roll?.tnUnknown == true }
        val head = Ui.horizontal(ctx).apply { gravity = Gravity.BOTTOM }
        val name = main.title ?: main.what.ifBlank { main.name }
        head.addView(Ui.text(ctx, "$name (TN ${if (tnUnknown) "?" else main.tn})", 18f, Ui.TEXT, bold = true),
            Ui.wrap().apply { marginEnd = Ui.dp(ctx, 24) })
        val parts = main.bonuses + listOf("Circumstance" to main.circumstance).filter { it.second != 0 }
        val total = parts.sumOf { it.second }
        val bonus = android.text.SpannableStringBuilder("${if (total < 0) "Penalty" else "Bonus"} ${Ui.signed(total)}")
        if (parts.isNotEmpty()) {
            val at = bonus.length
            bonus.append("  (" + parts.joinToString(" ") { (type, n) -> "${Ui.signed(n)} $type" } + ")")
            bonus.setSpan(android.text.style.RelativeSizeSpan(0.75f), at, bonus.length, 0)
            bonus.setSpan(android.text.style.ForegroundColorSpan(Ui.TEXT_DIM), at, bonus.length, 0)
        }
        if (parts.isNotEmpty()) head.addView(Ui.text(ctx, "", 16f, Ui.TEXT, bold = true).apply { text = bonus }, Ui.weighted())
        card.addView(head, Ui.matchWidth(Ui.dp(ctx, 10)))
        if (main.positiveReroll > 0 || main.negativeReroll > 0 || main.conditionReroll != null) {
            card.addView(Ui.text(ctx, (conditionText(main) + luckText(main.positiveReroll, main.negativeReroll)).removePrefix(", "), 12f, Ui.TEXT_FAINT), Ui.matchWidth(Ui.dp(ctx, 2)))
        }
        for (x in extras) {
            val f = x.flavor
            val label = f?.label ?: x.what.ifBlank { x.name }.removeSuffix(" dice")
            val line = android.text.SpannableStringBuilder(
                "${x.diceCount} Additional $label ${if (x.diceCount == 1) "Die" else "Dice"}")
            f?.note?.let {
                val at = line.length
                line.append("  ($it)")
                line.setSpan(android.text.style.ForegroundColorSpan(Ui.TEXT_DIM), at, line.length, 0)
                line.setSpan(android.text.style.RelativeSizeSpan(0.85f), at, line.length, 0)
            }
            card.addView(Ui.text(ctx, "", 15f, flavorColor(x) ?: Ui.TEXT, bold = true).apply { text = line },
                Ui.matchWidth(Ui.dp(ctx, 6)))
        }

        // Both sets of dice in one row, each die the same size.
        val row = Ui.horizontal(ctx)
        val result = Ui.text(ctx, "", 14f, Ui.TEXT_DIM)
        val toRoll = mutableListOf<() -> Unit>()
        val shown = listOf(main) + extras
        val across = maxOf(8, shown.sumOf { it.diceCount })
        for (line in shown) {
            val dice = DiceView(ctx).apply {
                perRow = line.diceCount.coerceAtLeast(1); alignStart = true; startingValue = line.startingValue
                bodyColor = diceColorOf(p, line, 0)
            }
            row.addView(dice, LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, line.diceCount.coerceAtLeast(1).toFloat()))
            val fin = line.final
            if (fin != null) {
                inFlightRolls -= line.taskId
                dice.colorByResult = true
                dice.showHistory(line.dice ?: fin, line.rerolled, fin, line.tn)
                if (line === main) result.text = resultText(line, fin)
                continue
            }
            dice.showBlank(line.diceCount)
            val mineP = ownById[line.taskId]
            val inFlight = line.taskId in inFlightRolls
            if (!inFlight) shownRolling -= line.taskId
            if (line === main) result.text = if (inFlight) "Rolling\u2026" else ""
            if (mineP != null && mineP.waiting && !inFlight && !locked) {
                val out = if (line === main) result else Ui.text(ctx, "", 1f, Ui.TEXT_DIM)
                toRoll += { dice.colorByResult = true; rollMine(mineP, line, dice, out) }
            }
        }
        val used = shown.sumOf { it.diceCount.coerceAtLeast(1) }
        if (across > used) row.addView(View(ctx), LinearLayout.LayoutParams(0, 0, (across - used).toFloat()))
        card.addView(row, Ui.matchWidth(Ui.dp(ctx, 10)))
        card.addView(result, Ui.matchWidth(Ui.dp(ctx, 2)))
        if (main.final != null) rerollLine(main)?.let { card.addView(Ui.text(ctx, it, 12f, Ui.TEXT_FAINT), Ui.matchWidth()) }
        if (toRoll.isNotEmpty() || (p.waiting && locked)) card.addView(Button(ctx).apply {
            text = "Roll"
            isEnabled = !busy && toRoll.isNotEmpty()
            setOnClickListener { isEnabled = false; toRoll.forEach { it() } }
        }, Ui.matchWidth(Ui.dp(ctx, 8)))
        // ⑪ Watch the dice again: the same results, a fresh throw.
        if (shown.any { it.final != null }) card.addView(Button(ctx).apply {
            text = "Repeat"
            setOnClickListener { repeatThrow(p, shown) }
        }, Ui.matchWidth(Ui.dp(ctx, 10)))
        return card
    }

    private fun rollCard(p: com.dividetask.crimsonsteel.data.Prompt,
                         own: List<com.dividetask.crimsonsteel.data.Prompt> = listOf(p),
                         /** From the History: its dice are only drawn, never thrown again. */
                         past: Boolean = false): View {
        val ownById = own.associateBy { it.taskId }
        val card = Ui.vertical(ctx, 12).apply {
            background = Ui.rounded(Ui.CRIMSON_DARK, Ui.dpf(ctx, 10f), if (p.waiting) Ui.GOLD else Ui.SURFACE_HI, Ui.dp(ctx, 2))
        }
        val head = Ui.text(ctx, p.headline ?: p.title, 19f, Ui.GOLD, bold = true)
        card.addView(head)
        val waitingFor = own.firstNotNullOfOrNull { it.waitingFor }
        if (!past) waitingFor?.let { card.addView(Ui.text(ctx, it, 14f, Ui.TEXT), Ui.matchWidth(Ui.dp(ctx, 4))) }
        val tnUnknown = own.any { it.roll?.tnUnknown == true }
        val lines = p.allRolls.ifEmpty {
            val r = p.roll ?: return card // an action with no dice
            listOf(com.dividetask.crimsonsteel.data.RollLine(p.taskId, "", r.name, r.diceCount, r.tn, r.startingValue,
                r.positiveReroll, r.negativeReroll, p.status, p.summary, what = r.name,
                conditionReroll = r.conditionReroll, conditionRerollLabel = r.conditionRerollLabel))
        }
        // The player's own Rolls still to throw: one Roll button throws them
        // all — an attack and its weapon's extra dice go together.
        val toRoll = mutableListOf<() -> Unit>()
        var rollAt = -1
        // The DM approves a Roll before it is rolled (and its extra dice go with it).
        val locked = own.any { it.roll?.locked == true }
        for (line in lines) {
            val mineP = ownById[line.taskId]
            val mine = mineP != null
            // The server sends a Lore check's TN as 0: neither the TN nor the bonus is shown.
            val lore = line.tn == 0
            val label = (if (mine) "" else "${line.owner} ") + (if (line.extra) "$EXTRA_MARK " else "") +
                (listOf(line.what.ifBlank { line.name }) + if (lore) emptyList() else listOf(Ui.signed(line.bonus))).joinToString(" ")
            card.addView(Ui.text(ctx, label, 16f, if (mine) Ui.TEXT else Ui.TEXT_DIM, bold = true), Ui.matchWidth(Ui.dp(ctx, 12)))
            val params = if (lore) "${line.diceCount} dice" else RollFlow.paramsLine(line.diceCount, line.tn, line.startingValue)
            // The DM's Circumstance is shown to the roller; a fudge never is (T-13).
            val circ = RollFlow.modifierWords(listOf("Circumstance" to line.circumstance)).joinToString("") { " · $it" }
            card.addView(Ui.text(ctx, (if (mine && tnUnknown) params.replace("TN ${line.tn}", "TN ?") else params) + circ +
                conditionText(line) + luckText(line.positiveReroll, line.negativeReroll), 12f, Ui.TEXT_FAINT))
            // Under the action the dice read by result (Success green, Critical blue,
            // a 1 red); the roller's own colour is for dice rolled on the dice table.
            val dice = DiceView(ctx).apply { perRow = 8; bodyColor = CARD_BLANK; colorByResult = true; startingValue = line.startingValue }
            card.addView(dice, Ui.matchWidth(Ui.dp(ctx, 4)))
            val result = Ui.text(ctx, "", 13f, Ui.TEXT_DIM)
            card.addView(result, Ui.matchWidth())

            val final = line.final
            if (final != null) {
                inFlightRolls -= line.taskId
                // One row of final dice; small dice in the corners show the first throw / pre-nudge values.
                dice.showHistory(line.dice ?: final, line.rerolled, final, line.tn)
                result.text = resultText(line, final)
                rerollLine(line)?.let { card.addView(Ui.text(ctx, it, 12f, Ui.TEXT_FAINT), Ui.matchWidth()) }
                // Someone else's dice just arrived: throw them on the dice table in their colour.
                if (!past && line.taskId !in shownRolling) {
                    shownRolling += line.taskId
                    (ctx as? android.app.Activity)?.let { act ->
                        RollTable.throwDice(act, p.flowId, zonesFor(p), line.taskId, line.dice ?: final, line.rerolled,
                            final, line.tn, line.startingValue, title = p.actionLine ?: p.headline, failureModifier = line.failureModifier)
                    }
                }
            } else {
                dice.showBlank(line.diceCount)
                val inFlight = mine && line.taskId in inFlightRolls
                // The dice this phone showed are gone again: the DM rolled over them
                // (hidden until Confirm). The next dice to arrive are thrown as new.
                if (mine && !inFlight) shownRolling -= line.taskId
                result.text = when {
                    inFlight -> "Rolling\u2026"
                    mine && locked -> "Waiting for DM to calculate modifiers"
                    mine -> ""
                    else -> "waiting to roll"
                }
                if (mineP != null && mineP.waiting && !inFlight && !locked) {
                    toRoll += { rollMine(mineP, line, dice, result) }
                    rollAt = card.childCount
                } else if (mineP != null && mineP.waiting && !inFlight) rollAt = card.childCount
            }
        }
        if (rollAt >= 0) {
            // Under the last of the player's dice it throws; greyed out while the action waits (locked).
            card.addView(Button(ctx).apply {
                text = "Roll"
                isEnabled = !busy && toRoll.isNotEmpty()
                setOnClickListener { isEnabled = false; toRoll.forEach { it() } }
            }, rollAt, Ui.matchWidth(Ui.dp(ctx, 6)))
        }
        // Watch the dice again: the same results, a fresh throw.
        if (!past && lines.any { it.final != null }) {
            card.addView(Button(ctx).apply {
                text = "Repeat"
                setOnClickListener { repeatThrow(p, lines) }
            }, Ui.matchWidth(Ui.dp(ctx, 10)))
        }
        return card
    }

    /**
     * What a Roll's Luck rerolls did, under its dice: "Luck rerolled 2 dice"
     * (the small dice in the corners show which, and from what) — or that none
     * were, and why. Null for a Roll with no Luck on it.
     */
    private fun rerollLine(line: com.dividetask.crimsonsteel.data.RollLine): String? {
        val luck = line.positiveReroll > 0 || line.negativeReroll > 0
        val condition = line.conditionReroll != null
        if (!luck && !condition) return null
        val who = listOfNotNull(line.conditionRerollLabel ?: if (condition) "A condition" else null,
            if (luck) "Luck" else null).joinToString(" and ")
        val n = line.rerolled.orEmpty().count { it != null }
        if (n > 0) return "$who rerolled $n ${if (n == 1) "die" else "dice"}"
        val why = when {
            line.conditionReroll == "criticals" && !luck -> " (no Aces)"
            line.conditionReroll == "successes" && line.positiveReroll <= 0 -> " (no Successes)"
            condition -> ""
            line.negativeReroll <= 0 -> " (none below the TN)"
            line.positiveReroll <= 0 -> " (no Successes)"
            else -> ""
        }
        return "$who: no dice rerolled$why"
    }

    /** Throw every Roll of the action that has its dice again, on a fresh dice table. */
    private fun repeatThrow(p: com.dividetask.crimsonsteel.data.Prompt, lines: List<com.dividetask.crimsonsteel.data.RollLine>) {
        val act = ctx as? android.app.Activity ?: return
        RollTable.clear()
        val zones = zonesFor(p)
        for (line in lines) {
            val final = line.final ?: continue
            RollTable.throwDice(act, p.flowId, zones, line.taskId, line.dice ?: final, line.rerolled, final,
                line.tn, line.startingValue, title = p.actionLine ?: p.headline, failureModifier = line.failureModifier)
        }
    }

    private fun resultText(line: com.dividetask.crimsonsteel.data.RollLine, final: List<Int>): String {
        val n = line.successes ?: com.dividetask.crimsonsteel.dice.DiceRules.dois(final, line.tn, line.startingValue, line.failureModifier,
            line.criticalModifier ?: com.dividetask.crimsonsteel.dice.DiceConfig.CRITICAL_MODIFIER)
        val crits = final.count { it == com.dividetask.crimsonsteel.dice.DiceConfig.DIE_SIZE }
        val waiting = if (line.status == "submitted") " (waiting for the DM)" else ""
        return Ui.successes(n) +
            (if (crits > 0) " \u00b7 $crits crit${if (crits == 1) "" else "s"}" else "") + waiting
    }

    /**
     * The player throws their dice across the dice table (then any Luck
     * rerolls); when they stop, the result goes to the DM.
     */
    private fun rollMine(p: com.dividetask.crimsonsteel.data.Prompt, line: com.dividetask.crimsonsteel.data.RollLine,
                         view: DiceView, result: android.widget.TextView) {
        val rng = kotlin.random.Random.Default
        val die = { rng.nextInt(1, com.dividetask.crimsonsteel.dice.DiceConfig.DIE_SIZE + 1) }
        // Rolled as usual, then — before Luck — landed where the DM wants it, if anywhere.
        val initial = com.dividetask.crimsonsteel.dice.DiceRules.fudge(
            List(line.diceCount) { die() }, line.tn, line.startingValue, p.roll?.fudge,
            ace = line.criticalModifier ?: com.dividetask.crimsonsteel.dice.DiceConfig.CRITICAL_MODIFIER)
        val (final, rerolled) = com.dividetask.crimsonsteel.dice.DiceRules.applyRerolls(
            initial, line.tn, line.positiveReroll, line.negativeReroll, line.conditionReroll, die)
        shownRolling += line.taskId
        inFlightRolls += line.taskId
        result.text = "Rolling\u2026"
        val act = ctx as? android.app.Activity ?: return
        RollTable.throwDice(act, p.flowId, zonesFor(p), line.taskId, initial, rerolled, final, line.tn, line.startingValue,
            title = p.actionLine ?: p.headline, failureModifier = line.failureModifier) {
            view.showHistory(initial, rerolled, final, line.tn)
            result.text = resultText(line, final) + " \u2014 sending to the DM\u2026"
            Session.submitRoll(p.flowId, p.taskId, initial, rerolled, final) { r ->
                if (r.isFailure) { shownRolling -= line.taskId; inFlightRolls -= line.taskId } // not sent: let them try again
                afterChange(r)
            }
        }
    }

    /** ", Full Concealment rerolls every Success" for a Condition's reroll on a roll, or "". */
    private fun conditionText(line: com.dividetask.crimsonsteel.data.RollLine): String {
        val what = when (line.conditionReroll) {
            "successes" -> "every Success"
            "criticals" -> "every Ace"
            else -> return ""
        }
        return ", ${line.conditionRerollLabel ?: "a condition"} rerolls $what"
    }

    /** ", reroll +1 / −2" for Luck on a roll, or "". */
    private fun luckText(positive: Int, negative: Int): String = buildList {
        if (positive > 0) add("+$positive")
        if (negative > 0) add("\u2212$negative")
    }.let { if (it.isEmpty()) "" else ", Luck reroll ${it.joinToString(" / ")}" }

    private fun choiceChip(label: String, on: Boolean, enabled: Boolean, onTap: () -> Unit): View = Ui.chip(ctx, label, on, enabled, onTap = onTap)
}
