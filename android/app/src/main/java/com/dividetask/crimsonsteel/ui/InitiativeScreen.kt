package com.dividetask.crimsonsteel.ui

import android.app.AlertDialog
import android.content.Context
import android.view.Gravity
import android.view.View
import android.widget.Button
import android.widget.LinearLayout
import android.widget.Toast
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
 * Combat screen. Top to bottom:
 *  - anything waiting on this player (a defense, Luck, a roll), on anyone's turn;
 *  - **Status**: the player's own row — the name in its Tier colour, the
 *    Combat Pool dice, and *Acted* or *Waiting*. Tap it to open HP, Mana,
 *    Combat Pool and Conditions; tap again to close it;
 *  - **Initiative**: "<name>'s Turn" with that Combatant's Combat Pool dice
 *    under it; tap for the whole order, tap again to close;
 *  - **Actions** (on the player's turn): Melee, Ranged, Spell, Item, Move,
 *    Special and End Turn. Tap one to open its options.
 *
 * Picking an action and its dice sends a *request* to the DM (it appears on
 * the DM's turn panel). Nothing is spent until the DM resolves it, so the
 * pool shown here subtracts this turn's pending requests.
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
    /** Spell: the Tier picked before its spells are listed. */
    private var openTier: Int? = null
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
            if (newsPrimed && mineDone.isNotEmpty()) { clearSelection(); openGroup = null; openTier = null; orderOpen = false }
            d.news.forEach { seenNews.add(it.flowId) }
            newsPrimed = true
            // A new turn starts with everything closed and nothing selected.
            // On the DM tablet every creature's turn is "mine": a new acting creature is a new turn.
            val acting = d.order.firstOrNull { it.acting }?.combatantId
            if ((d.myTurn && !wasMyTurn) || (d.dm != null && acting != lastActing)) {
                orderOpen = false; openGroup = null; openTier = null; clearSelection()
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
    private fun manaLeft(d: Initiative): Int? = d.mana?.let { m -> m.current - d.requests.sumOf { it.manaCost } }

    override fun build(d: Initiative): View {
        dmMode = d.dm != null
        if (historyOpen) return historyView()
        val col = Ui.vertical(ctx, 12)
        if (toTop) { toTop = false; scrollToTop(col) }
        // Whose turn always comes first; Rolls and news go under it (author, 2026-12-16).
        if (d.combatActive) initiativeSection(col, d)
        // What the DM just committed, for everyone — until the player closes it (or a couple of minutes pass).
        val news = d.news.filter { it.flowId !in closedNews }
        if (news.isNotEmpty()) {
            col.addView(Ui.sectionHeader(ctx, "Just happened"))
            val card = Ui.card(ctx)
            val lines = Ui.vertical(ctx)
            for (n in news.reversed()) lines.addView(Ui.text(ctx, n.text, 15f, if (n.yours) Ui.GOLD else Ui.TEXT, bold = n.yours),
                Ui.matchWidth(Ui.dp(ctx, 3)))
            card.addView(withClose(lines) { closedNews += news.map { it.flowId }; render() })
            col.addView(card, Ui.matchWidth())
        }
        if (d.dm != null && d.initiativePending) {
            // Start Combat waits on the players' tablets (the "Waiting for:" line); Roll All rolls the rest
            // (encounter_design.md → Rolling Initiative).
            val card = Ui.card(ctx)
            card.addView(Button(ctx).apply {
                text = "Roll Initiative for Players"
                setTextColor(Ui.GOLD)
                isEnabled = !busy
                setOnClickListener { busy = true; Session.dmRollAllInitiative { res -> busy = false; afterChange(res) } }
            }, LinearLayout.LayoutParams(LinearLayout.LayoutParams.WRAP_CONTENT, LinearLayout.LayoutParams.WRAP_CONTENT))
            col.addView(card, Ui.matchWidth())
        }
        d.dm?.let { dmSections(col, it) }
        // Steps of an action waiting on this player — on anyone's turn.
        if (d.prompts.isNotEmpty()) promptsSection(col, d)
        // Every other action with dice on the table: everyone sees it, rolling or not.
        val asked = d.prompts.map { it.flowId }.toSet()
        val watching = d.actions.filter { it.flowId !in asked && it.rolls.isNotEmpty() && it.flowId !in closedActions }
        if (watching.isNotEmpty()) {
            col.addView(Ui.sectionHeader(ctx, "In play"))
            // A finished action (the DM committed it) may be closed; one still under way stays.
            for (a in watching) col.addView(
                rollCard(viewOf(a), onClose = if (a.done) ({ closedActions += a.flowId; render() }) else null),
                Ui.matchWidth(Ui.dp(ctx, 6)))
        }
        d.scene?.let { col.addView(sceneCard(it), Ui.matchWidth()) }
        if (!d.combatActive) {
            historyShown = false
            outOfCombat(col, d)
            if (!historyShown) col.addView(historyPill(), LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.WRAP_CONTENT, LinearLayout.LayoutParams.WRAP_CONTENT).apply { topMargin = Ui.dp(ctx, 14) })
            return col
        }
        if (d.awaitingStart) {
            if (d.dm != null) {
                dmTurnSaves(col, d.turnSaves)
                // Roll takes Start Turn's place until every save is rolled.
                val toRoll = d.turnSaves.any { !it.rolled }
                val b = Ui.text(ctx, if (toRoll) "Roll" else "Start Turn", 18f, Ui.BG, bold = true).apply {
                    gravity = Gravity.CENTER
                    background = Ui.rounded(Ui.GOLD, Ui.dpf(ctx, 10f), Ui.GOLD, Ui.dp(ctx, 1))
                    setPadding(Ui.dp(ctx, 6), Ui.dp(ctx, 14), Ui.dp(ctx, 6), Ui.dp(ctx, 14))
                }
                Ui.makeTappable(b, ctx) {
                    if (!busy) {
                        busy = true
                        if (toRoll) Session.dmRollSaves(null) { r -> busy = false; afterChange(r) }
                        else Session.dmStartTurn { r -> busy = false; afterChange(r) }
                    }
                }
                col.addView(b, Ui.matchWidth(Ui.dp(ctx, 14)))
                // Saves, start of turn and End Turn in one tap, for a creature that does nothing.
                val auto = Ui.text(ctx, "Automate Turn", 16f, Ui.GOLD, bold = true).apply {
                    gravity = Gravity.CENTER
                    background = Ui.rounded(Ui.SURFACE_HI, Ui.dpf(ctx, 10f), Ui.GOLD, Ui.dp(ctx, 1))
                    setPadding(Ui.dp(ctx, 6), Ui.dp(ctx, 12), Ui.dp(ctx, 6), Ui.dp(ctx, 12))
                }
                Ui.makeTappable(auto, ctx) {
                    val go = {
                        if (!busy) {
                            busy = true
                            Session.dmAutomateTurn { r -> busy = false; afterChange(r) }
                        }
                    }
                    // A player's turn is theirs: never automated by a stray tap.
                    val pc = d.order.find { it.acting }
                    if (pc?.isPc == true) AlertDialog.Builder(ctx).setMessage("Automate ${pc.name}'s turn? Their saves are rolled and their turn ends.")
                        .setPositiveButton("Automate") { _, _ -> go() }.setNegativeButton("Cancel", null).show()
                    else go()
                }
                col.addView(auto, Ui.matchWidth(Ui.dp(ctx, 10)))
            } else {
                playerTurnSaves(col, d.turnSaves)
                col.addView(Ui.text(ctx, "Waiting for the DM to start your turn.", 22f, Ui.TEXT, bold = true).apply { gravity = Gravity.CENTER },
                    Ui.matchWidth(Ui.dp(ctx, 14)))
            }
            return col
        }
        if (!d.myTurn) {
            // Large: no mistaking that it is not this player's turn.
            val acting = d.order.find { it.acting }
            val ahead = d.creaturesBefore
            val waiting = when {
                acting == null && d.initiativeWaiting.isNotEmpty() -> "Waiting for: ${andList(d.initiativeWaiting)}"
                acting == null -> "Waiting for the DM."
                ahead != null && ahead > 0 -> "$ahead ${if (ahead == 1) "creature" else "creatures"} before you"
                else -> "Waiting for ${acting.name}."
            }
            // A tablet still to roll Initiative shows only its button: it is not waiting on anyone yet.
            if (d.initiativeRoll == null) col.addView(Ui.text(ctx, waiting, 22f, Ui.TEXT, bold = true).apply { gravity = Gravity.CENTER },
                Ui.matchWidth(Ui.dp(ctx, 14)))
            if (acting == null) initiativeRollSection(col, d)
        }
        // Everything on the player's turn; on anyone else's, their Free actions (Rage…) and Reaction Spells.
        if (d.myTurn || d.options.isNotEmpty() || d.busy) actionMenu(col, d)
        return col
    }

    /**
     * Start Combat (android_app.md → Roll Initiative): a Roll Initiative button while this
     * tablet has some to roll, thrown over the screen like any roll; then its dice, plain.
     */
    private fun initiativeRollSection(col: LinearLayout, d: Initiative) {
        d.initiativeRoll?.let { names ->
            val b = Ui.text(ctx, "Roll Initiative", 18f, Ui.BG, bold = true).apply {
                gravity = Gravity.CENTER
                background = Ui.rounded(Ui.GOLD, Ui.dpf(ctx, 10f), Ui.GOLD, Ui.dp(ctx, 1))
                setPadding(Ui.dp(ctx, 6), Ui.dp(ctx, 14), Ui.dp(ctx, 6), Ui.dp(ctx, 14))
            }
            Ui.makeTappable(b, ctx) {
                if (!busy) {
                    busy = true
                    Session.rollInitiative { r ->
                        busy = false
                        r.onSuccess { rolls -> throwInitiative(rolls) }
                        afterChange(r.map { })
                    }
                }
            }
            col.addView(b, Ui.matchWidth(Ui.dp(ctx, 14)))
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
                LinearLayout.LayoutParams(Ui.dp(ctx, 130), LinearLayout.LayoutParams.WRAP_CONTENT))
            row.addView(DiceView(ctx).apply {
                neutral = true; perRow = 10
                if (r.rolled) { bodyColor = r.color ?: Session.diceColor; show(r.dice, 1) }
                else { bodyColor = Ui.SURFACE_HI; showBlank(r.diceCount) }
            }, Ui.weighted())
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

    /** "Olga", "Olga and Stumpy", "Olga, Lysander, and Stumpy". */
    private fun andList(names: List<String>) = when (names.size) {
        1 -> names[0]
        2 -> "${names[0]} and ${names[1]}"
        else -> names.dropLast(1).joinToString(", ") + ", and " + names.last()
    }

    // --- Out of combat (troubleshooting T-08; android_app.md → Out of combat) ----------

    private fun outOfCombat(col: LinearLayout, d: Initiative) {
        if (dmMode) {
            d.dm?.groupPanel?.let { groupPanel(col, it) }
            d.dm?.groupChecks?.let { checks -> for (g in checks.reversed()) col.addView(dmGroupCheckCard(g), Ui.matchWidth(Ui.dp(ctx, 6))) }
            timeControls(col)
            actorPicker(col, d)
        }
        val asked = d.groupChecks.filter { it.id !in closedGroupChecks }
        // A check the DM asked for and not yet rolled: the vitals, the check, and nothing else (author, 2026-12-16).
        val mustRoll = asked.any { it.dice == null }
        val dt = d.downtime
        dt?.let { vitalsCard(col, d, it.vitals) }
        if (asked.isNotEmpty()) {
            col.addView(Ui.sectionHeader(ctx, "Checks from the DM"))
            for (g in asked) col.addView(groupCheckCard(g), Ui.matchWidth(Ui.dp(ctx, 6)))
        }
        if (mustRoll) return
        d.loot?.let { lootSection(col, d, it) }
        if (dt == null) {
            if (!dmMode) col.addView(Ui.text(ctx, "Not in the encounter.", 16f, Ui.TEXT_DIM), Ui.matchWidth(Ui.dp(ctx, 6)))
            else if (Session.dmActorId == null && d.dmActors.isNotEmpty())
                col.addView(Ui.text(ctx, "Pick a creature to act for.", 16f, Ui.TEXT_DIM), Ui.matchWidth(Ui.dp(ctx, 6)))
            return
        }
        if (!dmMode && d.skillCategories.isNotEmpty()) skillCategorySection(col, d.skillCategories, d.characterName, oneRow = true)
        if (dt.casting.isNotEmpty()) {
            col.addView(Ui.sectionHeader(ctx, "Casting"))
            val card = Ui.card(ctx)
            for (c in dt.casting) card.addView(Ui.text(ctx, c, 15f, Ui.TEXT), Ui.matchWidth(Ui.dp(ctx, 2)))
            col.addView(card, Ui.matchWidth())
        }
        downtimeActions(col, d, dt)
        if (dt.items.isNotEmpty()) consumableSection(col, d, dt)
    }

    /** Spells by Spell group (with the Rituals beside them), then every other action on its own (author, 2026-12-15). */
    private fun downtimeActions(col: LinearLayout, d: Initiative, dt: com.dividetask.crimsonsteel.data.Downtime) {
        if (d.requests.isNotEmpty() || d.flows.isNotEmpty()) actionMenuStatus(col, d)
        if (d.busy) {
            col.addView(Ui.card(ctx).apply {
                addView(Ui.text(ctx, "Roll your dice first (under Your move). Your actions come back once it is rolled.", 14f, Ui.TEXT_DIM))
            }, Ui.matchWidth(Ui.dp(ctx, 8)))
            return
        }
        val grouped = d.options.filter { it.kind == "cast" && it.group != null && !it.label.startsWith("Finish") }
        val byGroup = grouped.groupBy { it.group!! }
        val rituals = dt.ritualFamilies.isNotEmpty()
        if (byGroup.isNotEmpty() || rituals) {
            col.addView(Ui.sectionHeader(ctx, "Spells"))
            if (openSpellGroup?.let { it !in byGroup.keys } == true) openSpellGroup = null
            fun closeGroup() { openSpellGroup = null; clearSelection(); render() }
            fun groupTile(key: String, opts: List<TurnOption>): View {
                val one = opts.size == 1
                val first = opts.minByOrNull { it.tier ?: 0 }!!
                val name = if (one) first.name else first.groupName.ifBlank { first.name }
                val usable = opts.any { blocker(d, it, null) == null }
                return Tiles.tile(ctx, if (one) first.icon else first.groupIcon ?: opts.firstNotNullOfOrNull { it.icon }, name, Ui.tierColor(first.tier ?: 0),
                    first.groupDescription.ifBlank { first.description }, subLines = 2, iconDp = 40, dim = !usable,
                    tiers = opts.mapNotNull { it.tier }) {
                    if (openSpellGroup == key) closeGroup() else { openSpellGroup = key; clearSelection(); render() }
                }
            }
            val open = openSpellGroup?.let { k -> byGroup[k]?.let { k to it } }
            if (open == null) {
                val tiles = byGroup.map { (key, opts) -> groupTile(key, opts) } +
                    listOfNotNull(if (rituals) Tiles.tile(ctx, RITUAL_ICON, "Rituals", Ui.GOLD,
                        count = "\u00d7${dt.ritualFamilies.size}", iconDp = 40) { ritualPicker(dt) } else null)
                col.addView(Tiles.grid(ctx, 3, tiles), Ui.matchWidth())
            } else {
                // The chosen Spell group at the top left with Back under it, its versions to the right;
                // the other tiles hidden until either is tapped (author, 2026-12-16).
                val row = Ui.horizontal(ctx).apply { gravity = Gravity.TOP }
                val left = Ui.vertical(ctx)
                left.addView(groupTile(open.first, open.second).apply {
                    background = Ui.rounded(Ui.SURFACE_HI, Ui.dpf(ctx, 8f), Ui.GOLD, Ui.dp(ctx, 1))
                }, Ui.matchWidth())
                left.addView(Button(ctx).apply { text = "Back"; setOnClickListener { closeGroup() } }, Ui.matchWidth(Ui.dp(ctx, 6)))
                row.addView(left, Ui.weighted().apply { marginEnd = Ui.dp(ctx, 8) })
                val right = Ui.vertical(ctx)
                for (o in open.second.sortedBy { it.tier ?: 0 }) right.addView(optionCard(d, o, meta = true), Ui.matchWidth(Ui.dp(ctx, 4)))
                row.addView(right, LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 2f))
                col.addView(row, Ui.matchWidth())
            }
        }
        val others = d.options.filter { it !in grouped && it.kind != "item" }
        if (others.isNotEmpty()) {
            col.addView(Ui.sectionHeader(ctx, "Actions"))
            for (o in others) col.addView(optionCard(d, o), Ui.matchWidth(Ui.dp(ctx, 4)))
        }
    }

    /** The Ritual pop-up: a tile per Spell group, then its versions, each with Draw. */
    private fun ritualPicker(dt: com.dividetask.crimsonsteel.data.Downtime) = Tiles.popup(ctx) { root, dialog ->
        root.addView(Ui.text(ctx, "Rituals", 22f, Ui.TEXT, bold = true))
        root.addView(Tiles.families(ctx, dt.ritualFamilies) { f ->
            Tiles.familyPopup(ctx, f, "Draw", { v -> "${v.time} \u00b7 ${v.gold} gp \u00b7 ${v.mana} Mana" + if (v.allowed) "" else " \u00b7 above your Tier" }) { v, inner ->
                AlertDialog.Builder(ctx, android.R.style.Theme_DeviceDefault_Dialog_Alert)
                    .setTitle("Draw ${v.card.name}?")
                    .setMessage("Takes ${v.time} and costs ${v.gold} gp (you have ${dt.ritualGold} gp with the Party's) and ${v.mana} Mana. Neither is refunded.")
                    .setPositiveButton("Draw") { _, _ ->
                        inner.dismiss(); dialog.dismiss()
                        busy = true
                        Session.drawRitual(v.card.name) { res -> busy = false; afterChange(res) }
                    }
                    .setNegativeButton("Cancel", null).show()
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
        // History at the top right, beside the vitals (author, 2026-12-16); the DM's is beside Group checks.
        val row = Ui.horizontal(ctx).apply { gravity = Gravity.TOP }
        row.addView(card, Ui.weighted())
        if (!dmMode) {
            row.addView(historyPill(), LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.WRAP_CONTENT, LinearLayout.LayoutParams.WRAP_CONTENT).apply { marginStart = Ui.dp(ctx, 10) })
            historyShown = true
        }
        col.addView(row, Ui.matchWidth(Ui.dp(ctx, 8)))
    }

    /** Set while a screen is built, once it has its History button. */
    private var historyShown = false

    /** History; on the DM tablet, Phase to its left (author, 2026-12-16). */
    private fun historyPill(): View {
        val history = pill("History") { openHistory() }
        if (!dmMode) return history
        return Ui.horizontal(ctx).apply {
            addView(pill("Phase") { (ctx as? com.dividetask.crimsonsteel.MainActivity)?.showPhaseDialog() })
            addView(history, LinearLayout.LayoutParams(LinearLayout.LayoutParams.WRAP_CONTENT,
                LinearLayout.LayoutParams.WRAP_CONTENT).apply { marginStart = Ui.dp(ctx, 8) })
        }
    }

    private fun consumableSection(col: LinearLayout, d: Initiative, dt: com.dividetask.crimsonsteel.data.Downtime) {
        col.addView(Ui.sectionHeader(ctx, "Consumables"))
        val widthDp = ctx.resources.displayMetrics.run { widthPixels / density }
        val across = maxOf(4, (widthDp / 120).toInt())
        col.addView(Tiles.grid(ctx, across, dt.items.map { it ->
            Tiles.tile(ctx, it.icon, it.name, count = if (it.quantity > 1) "\u00d7${it.quantity}" else null) { itemDialog(d, it) }
        }), Ui.matchWidth())
    }

    /** The item's description and its buttons (Quaff, Read, Throw / Apply, Use; Give); then who, then a confirmation. */
    private fun itemDialog(d: Initiative, item: com.dividetask.crimsonsteel.data.DowntimeItem) {
        val body = Ui.vertical(ctx, 20)
        val text = listOf(item.description, item.spellDescription).filter { it.isNotBlank() }.distinct().joinToString("\n\n")
            .ifEmpty { item.spell ?: "" }
        if (text.isNotBlank()) body.addView(Ui.text(ctx, text, 15f, Ui.TEXT))
        val dialog = AlertDialog.Builder(ctx, android.R.style.Theme_DeviceDefault_Dialog_Alert)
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
        dialog.show()
    }

    /** Give it to anyone else in the encounter, a player's Character or an NPC; the DM approves (author, 2026-12-15). */
    private fun giveItem(d: Initiative, item: com.dividetask.crimsonsteel.data.DowntimeItem) {
        val me = if (dmMode) Session.dmActorId else d.order.find { it.isYou }?.combatantId
        val others = d.order.filter { it.combatantId != me }
        if (others.isEmpty()) { toast("Nobody else is in the encounter"); return }
        AlertDialog.Builder(ctx, android.R.style.Theme_DeviceDefault_Dialog_Alert)
            .setTitle("Give ${item.name} to")
            .setItems(others.map { it.name }.toTypedArray()) { _, i ->
                val to = others[i]
                val send = { q: Int ->
                    busy = true
                    Session.giveItem(item.ref, to.combatantId, q) { r ->
                        busy = false
                        if (r.isSuccess) toast("Asked the DM to give ${to.name} ${if (q > 1) "$q \u00d7 " else ""}${item.name}")
                        afterChange(r)
                    }
                }
                if (item.quantity <= 1) send(1)
                else if (item.quantity < 20) {
                    // A box per amount, five to a row (author, 2026-12-16).
                    var dlg: AlertDialog? = null
                    val boxes = (1..item.quantity).map { q ->
                        Ui.text(ctx, q.toString(), 20f, Ui.GOLD, bold = true).apply {
                            gravity = Gravity.CENTER
                            background = Ui.rounded(Ui.SURFACE_HI, Ui.dpf(ctx, 10f), Ui.GOLD, Ui.dp(ctx, 1))
                            setPadding(0, Ui.dp(ctx, 14), 0, Ui.dp(ctx, 14))
                            Ui.makeTappable(this, ctx) { dlg?.dismiss(); send(q) }
                        }
                    }
                    val grid = Tiles.grid(ctx, 5, boxes).apply { setPadding(Ui.dp(ctx, 20), Ui.dp(ctx, 12), Ui.dp(ctx, 14), 0) }
                    dlg = AlertDialog.Builder(ctx, android.R.style.Theme_DeviceDefault_Dialog_Alert)
                        .setTitle("Give how many?")
                        .setView(grid)
                        .setNegativeButton("Cancel", null).show()
                } else {
                    val field = numberField(1)
                    AlertDialog.Builder(ctx, android.R.style.Theme_DeviceDefault_Dialog_Alert)
                        .setTitle("Give how many? (up to ${item.quantity})")
                        .setView(field)
                        .setPositiveButton("Give") { _, _ -> send((field.text.toString().toIntOrNull() ?: 1).coerceIn(1, item.quantity)) }
                        .setNegativeButton("Cancel", null).show()
                }
            }
            .setNegativeButton("Cancel", null).show()
    }

    private fun pickItemTarget(d: Initiative, item: com.dividetask.crimsonsteel.data.DowntimeItem, verb: String) {
        val me = if (dmMode) Session.dmActorId else d.order.find { it.isYou }?.combatantId
        val others = d.order.filter { it.combatantId != me }
        if (item.thrown) {
            val names = others.map { it.name } + "An object"
            AlertDialog.Builder(ctx, android.R.style.Theme_DeviceDefault_Dialog_Alert)
                .setTitle("$verb ${item.name} at")
                .setItems(names.toTypedArray()) { _, i ->
                    if (i == others.size) confirmItem(d, item, verb, null, "an object", atObject = true)
                    else confirmItem(d, item, verb, others[i].combatantId, others[i].name)
                }
                .setNegativeButton("Cancel", null).show()
            return
        }
        if (item.selfOnly || others.isEmpty()) { confirmItem(d, item, verb, null, "yourself"); return }
        val names = listOf("Yourself") + others.map { it.name }
        AlertDialog.Builder(ctx, android.R.style.Theme_DeviceDefault_Dialog_Alert)
            .setTitle("$verb ${item.name} on")
            .setItems(names.toTypedArray()) { _, i ->
                if (i == 0) confirmItem(d, item, verb, null, "yourself")
                else confirmItem(d, item, verb, others[i - 1].combatantId, others[i - 1].name)
            }
            .setNegativeButton("Cancel", null).show()
    }

    /** [title] in the item's Tier colour, *Tier 1* under it (author, 2026-12-16); plain for a mundane item. */
    private fun itemTitle(item: com.dividetask.crimsonsteel.data.DowntimeItem, title: String, sub: String? = null): View = Ui.vertical(ctx).apply {
        setPadding(Ui.dp(ctx, 24), Ui.dp(ctx, 18), Ui.dp(ctx, 24), 0)
        val color = item.tier?.let { Ui.tierColor(it) } ?: Ui.TEXT
        addView(Ui.text(ctx, title, 20f, color, bold = true))
        item.tier?.let { addView(Ui.text(ctx, "Tier $it", 14f, color, bold = true), Ui.matchWidth(Ui.dp(ctx, 2))) }
        sub?.let { addView(Ui.text(ctx, it, 15f, Ui.TEXT_DIM), Ui.matchWidth(Ui.dp(ctx, 8))) }
    }

    private fun confirmItem(d: Initiative, item: com.dividetask.crimsonsteel.data.DowntimeItem, verb: String, targetId: Int?, who: String,
                            atObject: Boolean = false) {
        val line = if (who == "yourself") null else if (item.thrown) "At $who." else "On $who."
        // Thrown: a thrown weapon's attack (author, 2026-12-16) — its dice, then the DM; at an object the roll window waits for the Approve.
        if (item.thrown) {
            val dice = item.throwDice.filter { it.affordable }
            if (dice.isEmpty()) { toast("Not enough Combat Pool"); return }
            AlertDialog.Builder(ctx, android.R.style.Theme_DeviceDefault_Dialog_Alert)
                .setCustomTitle(itemTitle(item, "$verb ${item.name}?", listOfNotNull(line, "How many dice?").joinToString(" ")))
                .setItems(dice.map { if (it.poolCost != it.dice) "${it.dice} dice (${it.poolCost} Combat Pool)" else "${it.dice} dice" }.toTypedArray()) { _, i ->
                    busy = true
                    Session.throwItem(item.ref, if (atObject) null else targetId, dice[i].dice) { r ->
                        busy = false
                        r.getOrNull()?.let { (id, spec) -> RollFlow.awaiting(ctx, spec, id) }
                        afterChange(r.map { })
                    }
                }
                .setNegativeButton("Cancel", null).show()
            return
        }
        // One that rolls goes to the DM as an action: it needs its dice, as in combat.
        val choices = if (item.rolls) d.options.find { it.key == "item:item:${item.ref}" }?.dice?.filter { it.affordable }.orEmpty() else emptyList()
        if (item.rolls && choices.isNotEmpty()) {
            AlertDialog.Builder(ctx, android.R.style.Theme_DeviceDefault_Dialog_Alert)
                .setCustomTitle(itemTitle(item, "$verb ${item.name}?", listOfNotNull(line, "How many dice?").joinToString(" ")))
                .setItems(choices.map { "${it.dice} dice" }.toTypedArray()) { _, i ->
                    busy = true
                    Session.useItem(item.ref, targetId, { r -> busy = false; afterChange(r) }, atObject, choices[i].dice)
                }
                .setNegativeButton("Cancel", null).show()
            return
        }
        AlertDialog.Builder(ctx, android.R.style.Theme_DeviceDefault_Dialog_Alert)
            .setCustomTitle(itemTitle(item, "$verb ${item.name}?"))
            .setMessage(line)
            .setPositiveButton(verb) { _, _ ->
                busy = true
                Session.useItem(item.ref, targetId, { r -> busy = false; afterChange(r) }, atObject)
            }
            .setNegativeButton("Cancel", null).show()
    }

    private fun lootSection(col: LinearLayout, d: Initiative, loot: com.dividetask.crimsonsteel.data.Loot) {
        col.addView(Ui.sectionHeader(ctx, "Loot"))
        val card = Ui.card(ctx)
        if (loot.items.isEmpty()) card.addView(Ui.text(ctx, "The pile is empty.", 15f, Ui.TEXT_DIM))
        for (it in loot.items) {
            val row = Ui.horizontal(ctx).apply { gravity = Gravity.CENTER_VERTICAL }
            row.addView(Ui.text(ctx, it.name + if (it.quantity > 1) "  \u00d7${it.quantity}" else "", 15f, Ui.TEXT), Ui.weighted())
            if (!dmMode || Session.dmActorId != null) row.addView(pill("Claim") { lootQuantity(it, "Claim") { q ->
                busy = true; Session.lootClaim(it.index, q) { r -> busy = false; afterChange(r) } } })
            row.addView(View(ctx), LinearLayout.LayoutParams(Ui.dp(ctx, 6), 1))
            row.addView(pill("Give") { giveLoot(loot, it) })
            card.addView(row, Ui.matchWidth(Ui.dp(ctx, 6)))
        }
        if (loot.items.isNotEmpty()) {
            val label = when {
                dmMode -> "Loot"
                loot.voted -> "Loot (${loot.votes}/${loot.voters})"
                else -> "Loot" + if (loot.votes > 0) " (${loot.votes}/${loot.voters})" else ""
            }
            val sweep = Ui.text(ctx, label, 16f, Ui.BG, bold = true).apply {
                gravity = Gravity.CENTER
                background = Ui.rounded(if (loot.voted) Ui.TEXT_FAINT else Ui.GOLD, Ui.dpf(ctx, 10f))
                setPadding(Ui.dp(ctx, 6), Ui.dp(ctx, 12), Ui.dp(ctx, 6), Ui.dp(ctx, 12))
            }
            Ui.makeTappable(sweep, ctx) {
                if (loot.voted) return@makeTappable
                AlertDialog.Builder(ctx, android.R.style.Theme_DeviceDefault_Dialog_Alert)
                    .setTitle("Send what is left to the Sell Pile?")
                    .setMessage(if (dmMode) null else "It goes once every player has pressed Loot.")
                    .setPositiveButton("Loot") { _, _ -> busy = true; Session.lootSweep { r -> busy = false; afterChange(r) } }
                    .setNegativeButton("Cancel", null).show()
            }
            card.addView(sweep, Ui.matchWidth(Ui.dp(ctx, 10)))
        }
        col.addView(card, Ui.matchWidth())
    }

    private fun lootQuantity(item: com.dividetask.crimsonsteel.data.LootItem, verb: String, go: (Int) -> Unit) {
        if (item.quantity <= 1) { go(1); return }
        val field = numberField(item.quantity)
        AlertDialog.Builder(ctx, android.R.style.Theme_DeviceDefault_Dialog_Alert)
            .setTitle("$verb how many ${item.name}?")
            .setView(field)
            .setPositiveButton(verb) { _, _ -> go((field.text.toString().toIntOrNull() ?: item.quantity).coerceIn(1, item.quantity)) }
            .setNegativeButton("Cancel", null).show()
    }

    private fun giveLoot(loot: com.dividetask.crimsonsteel.data.Loot, item: com.dividetask.crimsonsteel.data.LootItem) {
        AlertDialog.Builder(ctx, android.R.style.Theme_DeviceDefault_Dialog_Alert)
            .setTitle("Give ${item.name} to")
            .setItems(loot.giveTo.map { it.second }.toTypedArray()) { _, i ->
                lootQuantity(item, "Give") { q ->
                    busy = true
                    Session.lootGive(item.index, loot.giveTo[i].first, q) { r -> busy = false; afterChange(r) }
                }
            }
            .setNegativeButton("Cancel", null).show()
    }

    /** The DM tablet: whom it acts for out of combat — a player's Character or an NPC. */
    private fun actorPicker(col: LinearLayout, d: Initiative) {
        if (d.dmActors.isEmpty()) return
        if (Session.dmActorId != null && d.dmActors.none { it.first == Session.dmActorId }) Session.dmActorId = null
        col.addView(Ui.sectionHeader(ctx, "Act for"))
        val wrap = Ui.vertical(ctx)
        for (chunk in d.dmActors.chunked(3)) {
            val row = Ui.horizontal(ctx)
            for ((i, a) in chunk.withIndex()) {
                val on = a.first == Session.dmActorId
                row.addView(choiceChip(a.second, on, true) {
                    Session.dmActorId = if (on) null else a.first
                    clearSelection(); openGroup = null; openTier = null
                    refresh(force = true)
                }, Ui.weighted().apply { if (i < 2) marginEnd = Ui.dp(ctx, 6) })
            }
            for (i in chunk.size until 3) Ui.filler(ctx, if (i < 2) Ui.dp(ctx, 6) else 0).let { (v, lp) -> row.addView(v, lp) }
            wrap.addView(row, Ui.matchWidth(Ui.dp(ctx, 6)))
        }
        col.addView(wrap, Ui.matchWidth())
    }

    // --- Group checks (lib/routes/group_checks.rb) ------------------------------------

    /** A player's part of the DM's public check: Roll, then the dice and the outcome. */
    private fun groupCheckCard(g: com.dividetask.crimsonsteel.data.GroupCheckPrompt): View {
        val card = Ui.card(ctx)
        val body = Ui.vertical(ctx)
        // The name at the left, "TN 7, Bonus +1" in the centre (a Lore check has none).
        val head = Ui.horizontal(ctx).apply { gravity = Gravity.CENTER_VERTICAL }
        head.addView(Ui.text(ctx, g.title, 18f, Ui.TEXT, bold = true), Ui.weighted())
        head.addView(Ui.text(ctx, g.params ?: "", 17f, Ui.TEXT_DIM, bold = true).apply { gravity = Gravity.CENTER }, Ui.weighted())
        head.addView(View(ctx), LinearLayout.LayoutParams(0, 0, 1f))
        body.addView(head, Ui.matchWidth())
        val dv = DiceView(ctx).apply { bodyColor = Session.diceColor; colorByResult = true; startingValue = g.startingValue }
        val dice = g.dice
        if (dice == null) dv.showBlank(g.diceCount)
        else if (shownRolling.add("gc:${g.id}")) dv.roll(dice, g.tn) else dv.show(dice, g.tn)
        body.addView(dv, Ui.matchWidth(Ui.dp(ctx, 6)))
        if (dice == null) {
            val roll = Ui.text(ctx, "Roll", 18f, Ui.BG, bold = true).apply {
                gravity = Gravity.CENTER
                background = Ui.rounded(Ui.GOLD, Ui.dpf(ctx, 10f))
                setPadding(Ui.dp(ctx, 6), Ui.dp(ctx, 12), Ui.dp(ctx, 6), Ui.dp(ctx, 12))
            }
            Ui.makeTappable(roll, ctx) {
                if (!busy) { busy = true; Session.rollGroupCheck(g.id) { r -> busy = false; afterChange(r) } }
            }
            body.addView(roll, Ui.matchWidth(Ui.dp(ctx, 8)))
        } else {
            g.outcome?.let { body.addView(Ui.text(ctx, it, 18f, if (it == "Success") Ui.DIE_SUCCESS else Ui.DIE_FAIL, bold = true),
                Ui.matchWidth(Ui.dp(ctx, 6))) }
            for (a in g.against) body.addView(Ui.text(ctx, a, 15f, Ui.TEXT), Ui.matchWidth(Ui.dp(ctx, 2)))
            body.addView(pill("Replay") { dv.roll(dice, g.tn) }, LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.WRAP_CONTENT, LinearLayout.LayoutParams.WRAP_CONTENT).apply { topMargin = Ui.dp(ctx, 8) })
        }
        card.addView(if (dice == null) body else withClose(body) { closedGroupChecks += g.id; render() })
        return card
    }

    /**
     * The DM tablet's group checks: Silent / Public, the players (All or some),
     * the NPCs (None or some), a Circumstance, then a Skill — or, with NPCs, an
     * opposed pair (players' Skill / NPCs' Skill).
     */
    private fun groupPanel(col: LinearLayout, p: com.dividetask.crimsonsteel.data.GroupPanel) {
        val top = Ui.horizontal(ctx).apply { gravity = Gravity.BOTTOM }
        top.addView(Ui.sectionHeader(ctx, "Group checks"), Ui.weighted())
        top.addView(historyPill(), LinearLayout.LayoutParams(
            LinearLayout.LayoutParams.WRAP_CONTENT, LinearLayout.LayoutParams.WRAP_CONTENT).apply { bottomMargin = Ui.dp(ctx, 4) })
        historyShown = true
        col.addView(top, Ui.matchWidth())
        val card = Ui.card(ctx)
        fun chipRows(chips: List<Pair<String, Pair<Boolean, () -> Unit>>>) {
            for (chunk in chips.chunked(3)) {
                val row = Ui.horizontal(ctx)
                for ((i, c) in chunk.withIndex())
                    row.addView(choiceChip(c.first, c.second.first, true, c.second.second).apply { (this as android.widget.TextView).gravity = Gravity.CENTER },
                        Ui.weighted().apply { if (i < 2) marginEnd = Ui.dp(ctx, 6) })
                for (i in chunk.size until 3) Ui.filler(ctx, if (i < 2) Ui.dp(ctx, 6) else 0).let { (v, lp) -> row.addView(v, lp) }
                card.addView(row, Ui.matchWidth(Ui.dp(ctx, 6)))
            }
        }
        chipRows(listOf("Silent" to (!gcPublic to { gcPublic = false; render() }), "Public" to (gcPublic to { gcPublic = true; render() })))
        gcPlayers.retainAll(p.players.map { it.first }.toSet())
        chipRows(listOf("All" to (gcPlayers.isEmpty() to { gcPlayers.clear(); render() })) +
            p.players.map { (id, name) -> name to ((id in gcPlayers) to { if (!gcPlayers.remove(id)) gcPlayers.add(id); render() }) })
        gcNpcs.retainAll(p.npcs.map { it.first }.toSet())
        if (p.npcs.isNotEmpty()) card.addView(View(ctx).apply { setBackgroundColor(Ui.SURFACE_HI) },
            LinearLayout.LayoutParams(LinearLayout.LayoutParams.MATCH_PARENT, Ui.dp(ctx, 2)).apply { topMargin = Ui.dp(ctx, 4); bottomMargin = Ui.dp(ctx, 10) })
        if (p.npcs.isNotEmpty())
            chipRows(listOf("None" to (gcNpcs.isEmpty() to { gcNpcs.clear(); render() })) +
                p.npcs.map { (id, name) -> name to ((id in gcNpcs) to { if (!gcNpcs.remove(id)) gcNpcs.add(id); render() }) })
        // Circumstance: − value +
        val circ = Ui.horizontal(ctx).apply { gravity = Gravity.CENTER_VERTICAL }
        circ.addView(Ui.text(ctx, "Circumstance", 15f, Ui.TEXT_DIM), Ui.weighted())
        circ.addView(pill("\u2212") { gcCircumstance -= 1; render() })
        circ.addView(Ui.text(ctx, Ui.signed(gcCircumstance), 16f, Ui.TEXT, bold = true).apply {
            gravity = Gravity.CENTER; minWidth = Ui.dp(ctx, 48)
        })
        circ.addView(pill("+") { gcCircumstance += 1; render() })
        card.addView(circ, Ui.matchWidth(Ui.dp(ctx, 8)))
        val opposed = gcNpcs.isNotEmpty()
        val buttons = if (opposed) p.pairs else p.skills
        for (chunk in buttons.chunked(3)) {
            val row = Ui.horizontal(ctx)
            for ((i, b) in chunk.withIndex()) {
                val v = Ui.text(ctx, b.second, 14f, Ui.GOLD, bold = true).apply {
                    gravity = Gravity.CENTER
                    background = Ui.rounded(Ui.SURFACE_HI, Ui.dpf(ctx, 10f), Ui.GOLD, Ui.dp(ctx, 1))
                    setPadding(Ui.dp(ctx, 6), Ui.dp(ctx, 12), Ui.dp(ctx, 6), Ui.dp(ctx, 12))
                }
                Ui.makeTappable(v, ctx) { if (opposed) askPair(p, b.first, b.second) else askSkill(p, b.first) }
                row.addView(v, Ui.weighted().apply { if (i < 2) marginEnd = Ui.dp(ctx, 6) })
            }
            for (i in chunk.size until 3) Ui.filler(ctx, if (i < 2) Ui.dp(ctx, 6) else 0).let { (v, lp) -> row.addView(v, lp) }
            card.addView(row, Ui.matchWidth(Ui.dp(ctx, 6)))
        }
        col.addView(card, Ui.matchWidth())
    }

    private fun groupBody(): org.json.JSONObject = org.json.JSONObject()
        .put("public", gcPublic)
        .put("players", org.json.JSONArray(gcPlayers.toList()))
        .put("npcs", org.json.JSONArray(gcNpcs.toList()))
        .put("circumstance", gcCircumstance)

    private fun sendGroup(body: org.json.JSONObject) {
        if (busy) return
        busy = true
        Session.dmGroupCheck(body) { r -> busy = false; afterChange(r) }
    }

    private fun pickFrom(title: String, list: List<Pair<String, String>>, go: (String) -> Unit) {
        AlertDialog.Builder(ctx, android.R.style.Theme_DeviceDefault_Dialog_Alert)
            .setTitle(title)
            .setItems(list.map { it.second }.toTypedArray()) { _, i -> go(list[i].first) }
            .setNegativeButton("Cancel", null).show()
    }

    private fun askSkill(p: com.dividetask.crimsonsteel.data.GroupPanel, key: String) {
        if (key == "lore") pickFrom("Which Lore?", p.loreTypes) { t -> sendGroup(groupBody().put("skill", "lore").put("lore", t)) }
        else sendGroup(groupBody().put("skill", key))
    }

    private fun askPair(p: com.dividetask.crimsonsteel.data.GroupPanel, key: String, label: String) {
        if (!label.startsWith("Any")) { sendGroup(groupBody().put("pair", key.toInt())); return }
        pickFrom("Players roll", p.allSkills) { mine ->
            pickFrom("NPCs roll", p.allSkills) { theirs ->
                sendGroup(groupBody().put("pair", key.toInt()).put("player_skill", mine).put("npc_skill", theirs))
            }
        }
    }

    /** A check made with the panel, everything shown: each roll, and each player against each NPC. */
    private fun dmGroupCheckCard(g: com.dividetask.crimsonsteel.data.DmGroupCheck): View {
        val card = Ui.card(ctx)
        val body = Ui.vertical(ctx)
        body.addView(Ui.text(ctx, g.label + if (g.isPublic) "" else "  (silent)", 17f, Ui.TEXT, bold = true))
        for (r in g.rolls) {
            val row = Ui.horizontal(ctx).apply { gravity = Gravity.CENTER_VERTICAL }
            row.addView(Ui.text(ctx, "${r.name}  ${r.skill}  ${r.diceCount} Dice TN ${r.tn}", 14f,
                if (r.side == "npcs") Ui.AMBER else Ui.TEXT), Ui.weighted())
            row.addView(Ui.text(ctx, r.outcome?.let { "$it (${r.dois})" } ?: "Waiting", 14f,
                when (r.outcome) { null -> Ui.TEXT_FAINT; "Success" -> Ui.DIE_SUCCESS; else -> Ui.DIE_FAIL }, bold = true))
            body.addView(row, Ui.matchWidth(Ui.dp(ctx, 4)))
            r.dice?.let { dice ->
                val dv = DiceView(ctx).apply { colorByResult = true; startingValue = r.startingValue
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
        card.addView(withClose(body) { Session.dmCloseGroupCheck(g.id) { r -> afterChange(r) } })
        return card
    }

    /** The DM tablet passes time; each step gives every Combat Pool back. */
    private fun timeControls(col: LinearLayout) {
        col.addView(Ui.sectionHeader(ctx, "Pass time"))
        val steps = listOf("1 Round" to ("round" to 1), "1 Minute" to ("minute" to 1), "10 Minutes" to ("minute" to 10),
            "1 Hour" to ("hour" to 1), "8 Hours" to ("hour" to 8), "Rest night" to ("night" to 1))
        for (chunk in steps.chunked(3)) {
            val row = Ui.horizontal(ctx)
            for ((i, st) in chunk.withIndex()) {
                val b = Ui.text(ctx, st.first, 14f, Ui.GOLD, bold = true).apply {
                    gravity = Gravity.CENTER
                    background = Ui.rounded(Ui.SURFACE_HI, Ui.dpf(ctx, 10f), Ui.GOLD, Ui.dp(ctx, 1))
                    setPadding(Ui.dp(ctx, 6), Ui.dp(ctx, 12), Ui.dp(ctx, 6), Ui.dp(ctx, 12))
                }
                Ui.makeTappable(b, ctx) {
                    val go = { busy = true; Session.dmTime(st.second.first, st.second.second) { r -> busy = false; afterChange(r) } }
                    if (st.second.first == "night") AlertDialog.Builder(ctx, android.R.style.Theme_DeviceDefault_Dialog_Alert)
                        .setTitle("Rest the night?").setMessage("Every Character recovers, and the clock moves to 8 AM tomorrow.")
                        .setPositiveButton("Rest") { _, _ -> go() }.setNegativeButton("Cancel", null).show()
                    else go()
                }
                row.addView(b, Ui.weighted().apply { if (i < 2) marginEnd = Ui.dp(ctx, 6) })
            }
            col.addView(row, Ui.matchWidth(Ui.dp(ctx, 6)))
        }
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
        for (group in categories.chunked(across)) {
            val buttons = Ui.horizontal(ctx)
            for ((i, c) in group.withIndex()) {
                val on = c.name == openCategory
                val b = Ui.text(ctx, c.name, 14f, if (on) Ui.BG else Ui.GOLD, bold = true).apply {
                    gravity = Gravity.CENTER
                    background = Ui.rounded(if (on) Ui.GOLD else Ui.SURFACE_HI, Ui.dpf(ctx, 10f), Ui.GOLD, Ui.dp(ctx, 1))
                    setPadding(Ui.dp(ctx, 6), Ui.dp(ctx, 12), Ui.dp(ctx, 6), Ui.dp(ctx, 12))
                }
                Ui.makeTappable(b, ctx) {
                    openCategory = if (on) null else c.name
                    render()
                }
                buttons.addView(b, Ui.weighted().apply { if (i < across - 1) marginEnd = Ui.dp(ctx, 6) })
            }
            // A short last row keeps the one-third width (issue 6).
            for (i in group.size until across)
                Ui.filler(ctx, if (i < across - 1) Ui.dp(ctx, 6) else 0).let { (v, lp) -> buttons.addView(v, lp) }
            col.addView(buttons, Ui.matchWidth(Ui.dp(ctx, 6)))
        }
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

    /** [content] with a close button to its right: a finished card the player may put away. */
    private fun withClose(content: View, onClose: () -> Unit): View = Ui.horizontal(ctx).apply {
        gravity = Gravity.TOP
        addView(content, Ui.weighted())
        addView(Ui.text(ctx, "\u2715", 18f, Ui.TEXT_DIM, bold = true).apply {
            contentDescription = "Close"
            setPadding(Ui.dp(ctx, 14), Ui.dp(ctx, 2), Ui.dp(ctx, 4), Ui.dp(ctx, 10))
            Ui.makeTappable(this, ctx, onClose)
        })
    }

    private companion object {
        val SEVERITY_COLORS = mapOf("Minor" to 0xFFFCA5A5.toInt(), "Moderate" to 0xFFEF4444.toInt(), "Major" to 0xFFB91C1C.toInt())
        // Kept for as long as the app runs, so a closed card stays closed when the tab is left and reopened.
        /** "Just happened" lines the player closed (flow ids). */
        val closedNews = mutableSetOf<String>()
        /** Finished "In play" cards the player closed (flow ids). */
        val closedActions = mutableSetOf<String>()
        // The screen is built again on every tab change: what was thrown stays thrown.
        /** Shared Rolls already thrown ("task id:final dice"). */
        val thrownShared = mutableSetOf<String>()
        /** Rolls whose dice have already been shown rolling (task ids). */
        val shownRolling = mutableSetOf<String>()
        const val RITUAL_ICON = "/item_images/ritual_book.svg"
        /** Out of combat: the Spell group opened in the grid (its key). */
        var openSpellGroup: String? = null
        /** Group checks the player closed (ids). */
        val closedGroupChecks = mutableSetOf<String>()
        /** The DM's group checks panel: Silent / Public, the players picked (none: All), the NPCs picked, the Circumstance. */
        var gcPublic = false
        val gcPlayers = mutableSetOf<String>()
        val gcNpcs = mutableSetOf<Int>()
        var gcCircumstance = 0
        val FUDGES = listOf("none" to "No fudge", "success" to "Success", "failure" to "Failure", "crit" to "Critical", "fumble" to "Fumble")
        /** Marks a weapon's extra dice ("Flaming dice"): on their line under the action and on each die on the dice table. */
        const val EXTRA_MARK = "\u2726"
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
        }        // A player's public roll, once rolled (author, 2026-12-16).
        if (dm.rolls.isNotEmpty()) {
            col.addView(Ui.sectionHeader(ctx, "Rolled"))
            for (h in dm.rolls) col.addView(rollCard(pastView(h), past = true,
                onClose = { Session.dmCloseRoll(h.flowId.removePrefix("roll-")) { r -> afterChange(r) } }), Ui.matchWidth(Ui.dp(ctx, 6)))
        }
    }

    /** The fudge and the Circumstance picked for a player's save before it is approved (Affliction -> value). */
    private val saveFudge = mutableMapOf<String, String>()
    private val saveCircumstance = mutableMapOf<String, Int>()

    /**
     * The saves due before the turn starts (docs/project/device_assignment.md → The DM tablet):
     * each with its own Roll — a player's with its fudge, its Circumstance and Approve — and,
     * once rolled, what it will do, which Change edits.
     */
    private fun dmTurnSaves(col: LinearLayout, saves: List<com.dividetask.crimsonsteel.data.TurnSave>) {
        if (saves.isEmpty()) return
        col.addView(Ui.sectionHeader(ctx, "Afflictions due"))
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
                        busy = true
                        val fudge = saveFudge[s.name]?.takeIf { it != "none" }
                        Session.dmApproveSave(s.name, fudge, saveCircumstance[s.name]) { res ->
                            busy = false; saveFudge.remove(s.name); saveCircumstance.remove(s.name); afterChange(res)
                        }
                    }
                    buttons.add(Pair("Approve", approve))
                } else if (s.phone) {
                    card.addView(Ui.text(ctx, "Waiting for ${s.owner} to roll.", 13f, Ui.GOLD), Ui.matchWidth(Ui.dp(ctx, 4)))
                }
                val roll: () -> Unit = {
                    busy = true
                    Session.dmRollSaves(s.name) { res -> busy = false; afterChange(res) }
                }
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
        box.addView(android.widget.TextView(ctx).apply { text = "Potency" })
        box.addView(potency)
        AlertDialog.Builder(ctx).setTitle(s.label).setView(box)
            .setPositiveButton("Set") { _, _ ->
                val a = amount.text.toString().trim().toIntOrNull() ?: return@setPositiveButton
                val p = potency.text.toString().trim().toIntOrNull() ?: return@setPositiveButton
                busy = true
                Session.dmSetSave(s.name, a, p) { res -> busy = false; afterChange(res) }
            }
            .setNegativeButton("Cancel", null).show()
        amount.requestFocus()
    }

    private fun numberField(value: Int?) = android.widget.EditText(ctx).apply {
        inputType = android.text.InputType.TYPE_CLASS_NUMBER
        setText((value ?: 0).toString())
        selectAll()
    }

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
            val automate: () -> Unit = {
                busy = true
                Session.automateSaves { res -> busy = false; afterChange(res) }
            }
            col.addView(buttonRow(Pair("Automate saves", automate)), Ui.matchWidth(Ui.dp(ctx, 8)))
        }
    }

    private fun requestCard(r: com.dividetask.crimsonsteel.data.DmRequest): View {
        val card = Ui.card(ctx)
        card.addView(Ui.text(ctx, r.actor, 13f, Ui.TEXT_DIM, bold = true))
        card.addView(Ui.text(ctx, r.text, 16f, Ui.TEXT, bold = true), Ui.matchWidth(Ui.dp(ctx, 2)))
        for ((key, label) in r.loreOptions) {
            val on = requestLore[r.id] == key
            card.addView(Ui.text(ctx, label, 15f, if (on) Ui.BG else Ui.GOLD, bold = true).apply {
                background = Ui.rounded(if (on) Ui.GOLD else Ui.SURFACE_HI, Ui.dpf(ctx, 10f), Ui.GOLD, Ui.dp(ctx, 1))
                setPadding(Ui.dp(ctx, 12), Ui.dp(ctx, 10), Ui.dp(ctx, 12), Ui.dp(ctx, 10))
                Ui.makeTappable(this, ctx) { requestLore[r.id] = key; render() }
            }, Ui.matchWidth(Ui.dp(ctx, 6)))
        }
        // An action's Roll is fudged when it comes up, on its own Approve (author, 2026-12-16): only a check's here.
        if (r.fudge && !r.isAction) {
            // A check's roll is known, so the box starts at its Circumstance.
            card.addView(rollControls(requestFudge[r.id] ?: "none", requestCircumstance[r.id] ?: r.circumstance, true,
                { requestFudge[r.id] = it; render() }, { requestCircumstance[r.id] = it; render() }), Ui.matchWidth(Ui.dp(ctx, 8)))
        }
        val needsLore = r.loreOptions.isNotEmpty() && requestLore[r.id] == null
        card.addView(buttonRow(
            "Approve" to approve@{
                if (needsLore) { Toast.makeText(ctx, "Choose the Lore first", Toast.LENGTH_SHORT).show(); return@approve }
                busy = true
                val fudge = requestFudge[r.id]?.takeIf { it != "none" }
                val circ = requestCircumstance[r.id]
                val done: (Result<Unit>) -> Unit = { res ->
                    busy = false; requestFudge.remove(r.id); requestCircumstance.remove(r.id); requestLore.remove(r.id); afterChange(res)
                }
                when {
                    r.isCheck -> Session.dmCheck(r.id, true, fudge, done, circ, requestLore[r.id])
                    r.isGive -> Session.dmGive(r.id, true, done)
                    r.isAction -> Session.dmApprove(r.id, null, done, hold = true)
                    else -> Session.dmRequest(r.id, true, done)
                }
                Unit
            },
            "Deny" to {
                busy = true
                val done: (Result<Unit>) -> Unit = { res -> busy = false; afterChange(res) }
                when {
                    r.isCheck -> Session.dmCheck(r.id, false, null, done)
                    r.isGive -> Session.dmGive(r.id, false, done)
                    r.isAction -> Session.dmCancel(r.id, done)
                    else -> Session.dmRequest(r.id, false, done)
                }
                Unit
            },
        ), Ui.matchWidth(Ui.dp(ctx, 8)))
        return card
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
                r.successes != null -> "${r.successes} ${if (kotlin.math.abs(r.successes) == 1) "success" else "successes"}" +
                    if (r.status != "approved") " (not shared)" else ""
                r.locked -> "waiting for your approval"
                else -> "not rolled"
            }
            card.addView(Ui.text(ctx, "\u2022 ${r.owner} \u2014 ${r.name}: $state", 14f, Ui.TEXT), Ui.matchWidth(Ui.dp(ctx, 4)))
            if (r.fudge != null || r.circumstance != null) card.addView(rollControls(r.fudge, r.circumstance, r.circumstance != null, { pick ->
                busy = true
                Session.dmFudge(a.flowId, r.taskId, pick) { res -> busy = false; afterChange(res) }
            }, { n ->
                busy = true
                Session.dmCircumstance(a.flowId, r.taskId, n) { res -> busy = false; afterChange(res) }
            }), Ui.matchWidth(Ui.dp(ctx, 4)))
            if (r.locked) card.addView(buttonRow("Approve ${r.owner}'s roll" to {
                busy = true
                Session.dmRelease(a.flowId, r.taskId) { res -> busy = false; afterChange(res) }
            }), Ui.matchWidth(Ui.dp(ctx, 4)))
        }
        for (line in a.result) {
            val row = Ui.horizontal(ctx).apply { gravity = Gravity.CENTER_VERTICAL }
            row.addView(Ui.text(ctx, line.label, 14f, Ui.TEXT_DIM), LinearLayout.LayoutParams(Ui.dp(ctx, 140), LinearLayout.LayoutParams.WRAP_CONTENT))
            val key = line.key
            if (key != null && a.live) {
                // A number the DM may change (damage, an affliction's amount, Combat Pool…): it goes into the page's field.
                row.addView(Ui.text(ctx, line.value, 15f, Ui.GOLD, bold = true).apply {
                    setPadding(Ui.dp(ctx, 10), Ui.dp(ctx, 6), Ui.dp(ctx, 10), Ui.dp(ctx, 6))
                    background = Ui.rounded(Ui.BG, Ui.dpf(ctx, 8f), Ui.GOLD, Ui.dp(ctx, 1))
                    contentDescription = "Change ${line.label}"
                    Ui.makeTappable(this, ctx) { editField(a.flowId, line) }
                }, LinearLayout.LayoutParams(LinearLayout.LayoutParams.WRAP_CONTENT, LinearLayout.LayoutParams.WRAP_CONTENT))
                row.addView(View(ctx), LinearLayout.LayoutParams(0, 0, 1f))
            } else {
                row.addView(Ui.text(ctx, line.value, 14f, Ui.TEXT, bold = true), Ui.weighted())
            }
            card.addView(row, Ui.matchWidth(Ui.dp(ctx, 3)))
        }
        val command: (String) -> Unit = { action ->
            busy = true
            Session.dmCommand(a.flowId, action) { res -> busy = false; afterChange(res) }
        }
        val cancel: () -> Unit = {
            AlertDialog.Builder(ctx).setMessage("Cancel ${a.actionLine}?")
                .setPositiveButton("Cancel it") { _, _ ->
                    busy = true
                    Session.dmCancel(a.flowId) { res -> busy = false; afterChange(res) }
                }
                .setNegativeButton("Keep", null).show()
        }
        val buttons = mutableListOf<Pair<String, () -> Unit>>()
        if (!a.live) buttons.add(Pair("Open on the DM's page") {
            busy = true
            Session.dmOpen(a.flowId) { res -> busy = false; afterChange(res) }
        })
        // Approving the rolls shares them (the builder's Confirm); approving the result applies it (Commit).
        if (a.riderConfirm) buttons.add(Pair("Approve rider rolls") { command("confirm") })
        else if (a.confirm) buttons.add(Pair(if (a.rolls.isEmpty()) "Approve Changes" else "Approve rolls") { command("confirm") })
        val damage = a.result.any { it.label.startsWith("Damage") }
        if (a.commit) buttons.add(Pair(if (damage) "Approve damage" else "Approve") { command("commit") })
        buttons.add(Pair("Cancel", cancel))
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
            Ui.text(ctx, value, 16f, Ui.GOLD, bold = true).apply {
                setPadding(Ui.dp(ctx, 10), Ui.dp(ctx, 4), Ui.dp(ctx, 10), Ui.dp(ctx, 4))
                background = Ui.rounded(Ui.BG, Ui.dpf(ctx, 8f), Ui.GOLD, Ui.dp(ctx, 1))
                contentDescription = "Change $label"
                Ui.makeTappable(this, ctx) { editField(a.flowId, com.dividetask.crimsonsteel.data.DmResultLine(label, value, key)) }
            }
        }
        val wrap = LinearLayout.LayoutParams(LinearLayout.LayoutParams.WRAP_CONTENT, LinearLayout.LayoutParams.WRAP_CONTENT)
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
        val cancel: () -> Unit = {
            AlertDialog.Builder(ctx).setMessage("Cancel ${a.actionLine}?")
                .setPositiveButton("Cancel it") { _, _ ->
                    busy = true
                    Session.dmCancel(a.flowId) { res -> busy = false; afterChange(res) }
                }
                .setNegativeButton("Keep", null).show()
        }
        card.addView(buttonRow("Confirm" to {
            busy = true
            Session.dmCommand(a.flowId, "commit") { res -> busy = false; afterChange(res) }
        }, "Cancel" to cancel), Ui.matchWidth(Ui.dp(ctx, 10)))
        return card
    }

    /** Change a number on the damage screen: typed here, put into the field on the DM's page. */
    private fun editField(flowId: String, line: com.dividetask.crimsonsteel.data.DmResultLine) {
        val input = android.widget.EditText(ctx).apply {
            inputType = android.text.InputType.TYPE_CLASS_NUMBER or android.text.InputType.TYPE_NUMBER_FLAG_SIGNED
            setText(line.value.takeWhile { it == '-' || it.isDigit() })
            selectAll()
        }
        AlertDialog.Builder(ctx).setTitle(line.label).setView(input)
            .setPositiveButton("Set") { _, _ ->
                val n = input.text.toString().trim().toIntOrNull() ?: return@setPositiveButton
                busy = true
                Session.dmField(flowId, line.key ?: return@setPositiveButton, n) { res -> busy = false; afterChange(res) }
            }
            .setNegativeButton("Cancel", null).show()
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

    /** A small text button ("History", "Back"). */
    private fun pill(label: String, onTap: () -> Unit): View =
        Ui.text(ctx, label, 13f, Ui.GOLD, bold = true).apply {
            background = Ui.rounded(Ui.SURFACE_HI, Ui.dpf(ctx, 16f), Ui.GOLD, Ui.dp(ctx, 1))
            setPadding(Ui.dp(ctx, 14), Ui.dp(ctx, 8), Ui.dp(ctx, 14), Ui.dp(ctx, 8))
            Ui.makeTappable(this, ctx, onTap)
        }

    private fun openHistory() {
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
        top.addView(pill("Back") { historyOpen = false; toTop = true; render() }, LinearLayout.LayoutParams(
            LinearLayout.LayoutParams.WRAP_CONTENT, LinearLayout.LayoutParams.WRAP_CONTENT).apply { bottomMargin = Ui.dp(ctx, 4) })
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
            if (h.round != null && (i == 0 || h.round != round)) {
                col.addView(Ui.text(ctx, h.round, 13f, Ui.TEXT_DIM, bold = true), Ui.matchWidth(Ui.dp(ctx, if (i == 0) 4 else 14)))
            }
            round = h.round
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
        if (!d.combatActive) return null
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
        top.addView(Ui.text(ctx, if (e.acted) "Acted" else "Waiting", 13f, if (e.acted) Ui.TEXT_DIM else Ui.GOLD, bold = true))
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
            if (e.isYou) mainLeft(d)?.let { line("Main Actions", "$it / 2") }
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

    private fun initiativeSection(col: LinearLayout, d: Initiative) {
        val acting = d.order.find { it.acting }
        val top = Ui.horizontal(ctx).apply { gravity = Gravity.BOTTOM }
        // Before Initiative is rolled there is no Round and no turn: only History.
        // A bare View would take all the height it is offered: zero height pushes History to the right only.
        if (acting == null) top.addView(View(ctx), LinearLayout.LayoutParams(0, 0, 1f))
        else top.addView(Ui.sectionHeader(ctx, "Initiative \u2014 ${d.roundLabel}"), Ui.weighted())
        top.addView(historyPill(), LinearLayout.LayoutParams(
            LinearLayout.LayoutParams.WRAP_CONTENT, LinearLayout.LayoutParams.WRAP_CONTENT).apply { bottomMargin = Ui.dp(ctx, 4) })
        col.addView(top, Ui.matchWidth())
        if (acting == null) return
        val card = Ui.vertical(ctx, 12).apply {
            background = Ui.rounded(Ui.SURFACE, Ui.dpf(ctx, 10f), if (orderOpen) Ui.GOLD else null, Ui.dp(ctx, 1))
        }
        val head = Ui.horizontal(ctx)
        val who = when {
            acting.isYou && !dmMode -> "Your Turn"
            else -> "${acting.name}'s Turn"
        }
        // On the DM tablet: the creature the DM is playing now.
        val mine = acting.isYou && (!dmMode || d.myTurn)
        head.addView(Ui.text(ctx, who, 16f, if (mine) Ui.GOLD else Ui.TEXT, bold = true), Ui.weighted())
        if (mine) actionsLeft(d)?.let { (text, color) ->
            head.addView(Ui.text(ctx, text, 14f, color, bold = true).apply { setPadding(0, 0, Ui.dp(ctx, 10), 0) })
        }
        head.addView(Ui.text(ctx, if (orderOpen) "\u25b4" else "\u25be", 16f, Ui.TEXT_DIM))
        card.addView(head, Ui.matchWidth())
        if (mine) myStats(d)?.let { card.addView(it, Ui.matchWidth(Ui.dp(ctx, 4))) }
        // The acting Combatant's Combat Pool dice (the player's own are in Status).
        acting.takeIf { !it.isYou }?.pool?.takeIf { !it.hidden }?.let { pool ->
            card.addView(PoolView(ctx).apply { max = pool.max; remaining = pool.current }, Ui.matchWidth(Ui.dp(ctx, 6)))
        }
        Ui.makeTappable(card, ctx) { orderOpen = !orderOpen; render() }
        col.addView(card, Ui.matchWidth())
        if (orderOpen) fullOrder(col, d)
    }

    /** "HP 30/40   Mana 5/8   Toxicity 2/10" under "Your Turn"; what the server does not send is left out. */
    private fun myStats(d: Initiative): View? {
        val parts = listOfNotNull(
            d.order.find { it.isYou }?.hp?.takeIf { !it.hidden }?.let { "HP ${it.current}/${it.max}" },
            d.mana?.takeIf { it.max > 0 }?.let { "Mana ${it.current}/${it.max}" },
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
            card.addView(names, Ui.weighted())
            card.addView(Ui.text(ctx, if (e.acting) "Turn" else if (e.acted) "Acted" else "Waiting", 13f,
                if (e.acting) Ui.GOLD else Ui.TEXT_DIM, bold = e.acting))
            Ui.makeTappable(card, ctx) { orderOpen = false; render() }
            col.addView(card, Ui.matchWidth(Ui.dp(ctx, 6)))
        }
    }

    // --- Actions --------------------------------------------------------------------

    /** The action groups, in order, and which group an option belongs to. */
    private val groups = listOf("Melee", "Ranged", "Spell", "Item", "Move", "Special", "End Turn")

    private fun groupOf(o: TurnOption): String = when (o.kind) {
        // A conjured weapon's strike is activated like a channeled Spell (author, 2026-12-17).
        "attack" -> if (o.key.startsWith("strike:")) "Spell" else if (o.ranged) "Ranged" else "Melee"
        "draw" -> "Ranged"
        "cast" -> "Spell"
        "item" -> "Item"
        "move" -> "Move"
        "end_turn" -> "End Turn"
        else -> "Special"
    }

    private fun actionMenu(col: LinearLayout, d: Initiative) {
        actionMenuStatus(col, d)
        actionGroups(col, d)
    }

    /** What the player has asked for and what is under way. */
    private fun actionMenuStatus(col: LinearLayout, d: Initiative) {
        if (d.requests.isNotEmpty() && !dmMode) {
            col.addView(Ui.sectionHeader(ctx, "Sent to the DM this turn"))
            val card = Ui.card(ctx)
            for (r in d.requests) card.addView(Ui.text(ctx, "\u2022 ${r.summary}", 14f, Ui.TEXT), Ui.matchWidth(Ui.dp(ctx, 2)))
            card.addView(Ui.text(ctx, "Shown on the DM's turn panel. The DM resolves each one.", 12f, Ui.TEXT_FAINT),
                Ui.matchWidth(Ui.dp(ctx, 6)))
            card.addView(Button(ctx).apply {
                text = "Undo last"
                isEnabled = !busy
                setOnClickListener {
                    busy = true
                    Session.withdrawRequest(d.requests.last().id) { r -> busy = false; afterChange(r) }
                }
            }, LinearLayout.LayoutParams(LinearLayout.LayoutParams.WRAP_CONTENT, LinearLayout.LayoutParams.WRAP_CONTENT).apply {
                gravity = Gravity.END
            })
            col.addView(card, Ui.matchWidth())
        }

        flowsSection(col, d)
    }

    private fun actionGroups(col: LinearLayout, d: Initiative) {
        val reactions = d.options.count { it.category == ActionCategory.REACTION }
        col.addView(Ui.sectionHeader(ctx, when {
            d.myTurn || !d.combatActive -> "Actions"
            reactions == 0 -> "Free actions"
            reactions == d.options.size -> "Reactions"
            else -> "Free actions and reactions"
        }))
        if (d.myTurn && fullRound(d) && (mainLeft(d) ?: 1) <= 0) {
            col.addView(Ui.text(ctx, "Full round attack: keep attacking while your Combat Pool lasts.", 13f, Ui.GOLD),
                Ui.matchWidth(Ui.dp(ctx, 2)))
        }
        // A die roll waiting on this player comes first: the actions come back
        // once it is rolled.
        if (d.busy) {
            col.addView(Ui.card(ctx).apply {
                addView(Ui.text(ctx, "Roll your dice first (under Your move). Your actions come back once it is rolled.", 14f, Ui.TEXT_DIM))
            }, Ui.matchWidth(Ui.dp(ctx, 8)))
            return
        }

        // Out of combat Consumables have their own section (Quaff, Read…).
        val byGroup = d.options.filter { d.combatActive || it.kind != "item" }.groupBy { groupOf(it) }
        if (openGroup != null && byGroup[openGroup].isNullOrEmpty()) openGroup = null
        for (g in groups) {
            val opts = byGroup[g].orEmpty()
            if (opts.isEmpty()) continue
            val open = g == openGroup
            val usable = opts.any { blocker(d, it, null) == null }
            val head = Ui.horizontal(ctx).apply {
                setPadding(Ui.dp(ctx, 14), Ui.dp(ctx, 12), Ui.dp(ctx, 14), Ui.dp(ctx, 12))
                background = Ui.rounded(if (open) Ui.SURFACE_HI else Ui.SURFACE, Ui.dpf(ctx, 10f),
                    if (open) Ui.GOLD else null, Ui.dp(ctx, 1))
            }
            head.addView(Ui.text(ctx, g, 16f, if (usable) Ui.TEXT else Ui.TEXT_FAINT, bold = true), Ui.weighted())
            if (opts.size > 1) head.addView(Ui.text(ctx, "${opts.size}", 13f, Ui.TEXT_DIM))
            head.addView(Ui.text(ctx, if (open) "  \u25b4" else "  \u25be", 16f, Ui.TEXT_DIM))
            Ui.makeTappable(head, ctx) {
                openGroup = if (open) null else g
                openTier = null
                if (open || opts.none { it.key == selectedKey }) clearSelection()
                // A group of one opens straight onto its option.
                if (!open && opts.size == 1) { selectedKey = opts.first().key; selectedDice = null; selectedSkill = null }
                // Opening a group brings it to the top of the screen.
                scrollTarget = when { open -> null; opts.size == 1 -> opts.first().key; else -> "group:$g" }
                render()
            }
            col.addView(head, Ui.matchWidth(Ui.dp(ctx, 6)))
            if (scrollTarget == "group:$g") { scrollTarget = null; scrollToTop(head) }
            if (open && g == "Spell") spellTiers(col, d, opts)
            else if (open) for (opt in opts) col.addView(optionCard(d, opt), Ui.matchWidth(Ui.dp(ctx, 4)))
        }
    }

    /** Spell: one row per Tier with its Mana cost; the picked Tier lists its spells. */
    private fun spellTiers(col: LinearLayout, d: Initiative, opts: List<TurnOption>) {
        val byTier = opts.groupBy { it.tier ?: 0 }.toSortedMap()
        if (byTier.size == 1) openTier = byTier.firstKey()
        if (openTier != null && openTier !in byTier) openTier = null
        for ((tier, spells) in byTier) {
            val on = tier == openTier
            val row = Ui.horizontal(ctx).apply {
                setPadding(Ui.dp(ctx, 14), Ui.dp(ctx, 10), Ui.dp(ctx, 14), Ui.dp(ctx, 10))
                background = Ui.rounded(if (on) Ui.SURFACE_HI else Ui.SURFACE, Ui.dpf(ctx, 8f),
                    if (on) Ui.tierColor(tier) else null, Ui.dp(ctx, 1))
            }
            row.addView(Ui.text(ctx, "Tier $tier", 15f, Ui.tierColor(tier), bold = true), Ui.weighted())
            val mana = spells.maxOf { it.manaCost }
            if (mana > 0) row.addView(Ui.text(ctx, "$mana mana", 13f, Ui.TEXT_DIM))
            row.addView(Ui.text(ctx, "   ${spells.size}", 13f, Ui.TEXT_FAINT))
            Ui.makeTappable(row, ctx) {
                openTier = if (on) null else tier
                clearSelection()
                render()
            }
            col.addView(row, Ui.matchWidth(Ui.dp(ctx, 4)).apply { marginStart = Ui.dp(ctx, 10) })
            if (on) for (opt in spells) col.addView(optionCard(d, opt), Ui.matchWidth(Ui.dp(ctx, 4)).apply { marginStart = Ui.dp(ctx, 10) })
        }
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

    /** [meta]: a Spell's Range, Duration and Save under its dice (the out-of-combat versions). */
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
            // "Heal  (Invocation +3)", then "4–7 dice", then what the spell does. Mana is on the Tier row.
            title.addView(Ui.text(ctx, opt.name, 16f, nameColor, bold = true))
            val picked = chosenSkill(opt)
            if (isSelected && picked != null) {
                title.addView(Ui.text(ctx, "  (${picked.name} ${Ui.signed(picked.bonus)})", 14f, Ui.TEXT_DIM))
            } else opt.skill?.let { sk ->
                title.addView(Ui.text(ctx, "  (${sk.name} ${Ui.signed(sk.bonus)})", 14f, Ui.TEXT_DIM))
            }
            card.addView(title, Ui.matchWidth())
            if (opt.dice.isNotEmpty()) {
                val lo = opt.dice.minOf { it.dice }; val hi = opt.dice.maxOf { it.dice }
                card.addView(Ui.text(ctx, if (lo == hi) "$lo dice" else "$lo\u2013$hi dice", 13f, Ui.TEXT, bold = true),
                    Ui.matchWidth(Ui.dp(ctx, 2)))
            }
            if (meta && opt.meta.isNotBlank()) card.addView(Ui.text(ctx, opt.meta, 12f, Ui.TEXT), Ui.matchWidth(Ui.dp(ctx, 2)))
            if (opt.description.isNotBlank()) card.addView(Ui.text(ctx, opt.description, 12f, Ui.TEXT_DIM), Ui.matchWidth(Ui.dp(ctx, 4)))
        } else {
            title.addView(Ui.text(ctx, opt.name, 16f, nameColor, bold = true), Ui.weighted())
            if (opt.manaCost > 0) title.addView(Ui.text(ctx, "${opt.manaCost} mana", 12f, Ui.TEXT_DIM))
            card.addView(title, Ui.matchWidth())
            skillLine(opt)?.let { card.addView(Ui.text(ctx, it, 13f, Ui.TEXT, bold = true), Ui.matchWidth(Ui.dp(ctx, 2))) }
            if (opt.detail.isNotBlank()) card.addView(Ui.text(ctx, opt.detail, 12f, Ui.TEXT_DIM), Ui.matchWidth(Ui.dp(ctx, 2)))
        }
        if (baseBlocker != null && !isSelected) {
            card.addView(Ui.text(ctx, baseBlocker, 12f, Ui.DIE_FAIL), Ui.matchWidth(Ui.dp(ctx, 2)))
        }

        Ui.makeTappable(card, ctx) {
            if (selectedKey == opt.key) clearSelection() else {
                selectedKey = opt.key; selectedDice = null; selectedSkill = null
                scrollTarget = opt.key  // the chosen action comes to the top of the screen
            }
            render()
        }

        if (isSelected) {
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
            if (opt.toxicity > 0) d.toxicity?.let { t ->
                card.addView(Ui.text(ctx, "Magic toxicity: ${t.current} (threshold ${t.max}) \u2014 this adds ${opt.toxicity}",
                    13f, if (t.current + opt.toxicity > t.max) Ui.DIE_FAIL else Ui.TEXT, bold = true), Ui.matchWidth(Ui.dp(ctx, 6)))
            }
            if (opt.skills.size > 1) skillPicker(card, opt)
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
                    opt.kind == "attack" -> "Attack $targetName with ${opt.name}"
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
        val send = {
            busy = true
            render()
            val target = if (opt.needsTarget) selectedTarget else null
            val skill = if (opt.skills.size > 1) chosenSkill(opt)?.key else null
            Session.requestAction(opt.key, if (opt.dice.isEmpty()) null else selectedDice, target, skill) { r ->
                busy = false
                if (r.isSuccess) {
                    clearSelection()
                    // A draw leaves its group open: the attack it readies is listed there.
                    if (opt.kind != "draw") { openGroup = null; openTier = null }
                    // Taken: its sound (if any) is offered in the audio bar at the bottom.
                    opt.sound?.let { SoundPlayer.offer(opt.name, it) }
                }
                afterChange(r)
            }
        }
        if (opt.isEndTurn) {
            AlertDialog.Builder(ctx, android.R.style.Theme_DeviceDefault_Dialog_Alert)
                .setTitle("End your turn?")
                .setPositiveButton("End turn") { _, _ -> send() }
                .setNegativeButton("Cancel", null)
                .show()
        } else {
            send()
        }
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
        var row: LinearLayout? = null
        opt.skills.forEachIndexed { i, sk ->
            if (i % 2 == 0) {
                row = Ui.horizontal(ctx)
                card.addView(row, Ui.matchWidth(Ui.dp(ctx, 4)))
            }
            val on = sk.key == current?.key
            val chip = Ui.text(ctx, "${sk.name} ${Ui.signed(sk.bonus)}", 14f, Ui.TEXT, bold = on).apply {
                gravity = Gravity.CENTER
                maxLines = 1
                setPadding(Ui.dp(ctx, 8), Ui.dp(ctx, 9), Ui.dp(ctx, 8), Ui.dp(ctx, 9))
                background = Ui.rounded(if (on) Ui.CRIMSON else Ui.BG, Ui.dpf(ctx, 8f),
                    if (on) Ui.GOLD else Ui.SURFACE_HI, Ui.dp(ctx, 1))
            }
            Ui.makeTappable(chip, ctx) {
                selectedSkill = sk.key
                if ((selectedDice ?: 0) > sk.dice) selectedDice = null
                render()
            }
            row!!.addView(chip, Ui.weighted().apply { marginEnd = Ui.dp(ctx, 6) })
        }
        if (opt.skills.size % 2 == 1) row?.addView(View(ctx), LinearLayout.LayoutParams(0, 1, 1f))
    }

    private fun targetPicker(card: LinearLayout, d: Initiative, opt: TurnOption) {
        val all = targetsFor(d, opt)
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
                LinearLayout.LayoutParams(LinearLayout.LayoutParams.WRAP_CONTENT, LinearLayout.LayoutParams.WRAP_CONTENT)
                    .apply { topMargin = Ui.dp(ctx, 8) })
        } else {
            card.addView(Ui.text(ctx, "Target", 13f, Ui.TEXT, bold = true), Ui.matchWidth(Ui.dp(ctx, 10)))
        }
        // A button for every target as well, under the map.
        val targets = all
        var row: LinearLayout? = null
        targets.forEachIndexed { i, t ->
            if (i % 2 == 0) {
                row = Ui.horizontal(ctx)
                card.addView(row, Ui.matchWidth(Ui.dp(ctx, 4)))
            }
            val on = t.combatantId == selectedTarget
            val chip = Ui.text(ctx, t.name + if (t.dying) " (dying)" else "", 14f,
                if (t.enemy) Ui.TEXT else Ui.TEXT_DIM, bold = on).apply {
                gravity = Gravity.CENTER
                maxLines = 1
                ellipsize = android.text.TextUtils.TruncateAt.END
                setPadding(Ui.dp(ctx, 8), Ui.dp(ctx, 9), Ui.dp(ctx, 8), Ui.dp(ctx, 9))
                background = Ui.rounded(if (on) Ui.CRIMSON else Ui.BG, Ui.dpf(ctx, 8f),
                    if (on) Ui.GOLD else if (t.enemy) Ui.DIE_FAIL else Ui.SURFACE_HI, Ui.dp(ctx, 1))
            }
            Ui.makeTappable(chip, ctx) { selectedTarget = t.combatantId; mapOpen = false; render() }
            row!!.addView(chip, Ui.weighted().apply { marginEnd = Ui.dp(ctx, 6) })
        }
        if (targets.size % 2 == 1) row?.addView(View(ctx), LinearLayout.LayoutParams(0, 1, 1f)) // 1 px: a plain View grows to all the height on offer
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
                    card.addView(Ui.text(ctx, "\u2022 $what: $n ${if (kotlin.math.abs(n) == 1) "success" else "successes"}" +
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

    /** Steps waiting on this player: defense, ally shield, Luck, or a roll. */
    /** Every roll this player owns in the actions on screen (task ids): "You", Roll buttons. */
    private var myRollTasks: Set<String> = emptySet()

    private fun promptsSection(col: LinearLayout, d: Initiative) {
        col.addView(Ui.sectionHeader(ctx, "Your move"))
        val rolls = d.prompts.filter { it.kind == "roll" && it.roll != null }
        myRollTasks = rolls.map { it.taskId }.toSet()
        for (p in d.prompts.filter { it !in rolls }) col.addView(promptCard(p), Ui.matchWidth(Ui.dp(ctx, 6)))
        // One card per action, however many of its rolls are this player's
        // (the attack roll, then its Damage Riders…): a Roll button under each.
        for ((_, own) in rolls.groupBy { it.flowId }) {
            val primary = own.firstOrNull { it.waiting } ?: own.last()
            col.addView(rollCard(primary, own), Ui.matchWidth(Ui.dp(ctx, 6)))
        }
    }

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
            val zones = a.rolls.mapIndexed { i, r ->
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
        r.color ?: if (r.taskId in myRollTasks || r.taskId == p.taskId) com.dividetask.crimsonsteel.net.Session.diceColor else RollTable.colorFor(i)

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

    private fun rollCard(p: com.dividetask.crimsonsteel.data.Prompt,
                         own: List<com.dividetask.crimsonsteel.data.Prompt> = listOf(p),
                         /** From the History: its dice are only drawn, never thrown again. */
                         past: Boolean = false,
                         /** A finished action: a close button beside its header. */
                         onClose: (() -> Unit)? = null): View {
        val ownById = own.associateBy { it.taskId }
        val card = Ui.vertical(ctx, 12).apply {
            background = Ui.rounded(Ui.CRIMSON_DARK, Ui.dpf(ctx, 10f), if (p.waiting) Ui.GOLD else Ui.SURFACE_HI, Ui.dp(ctx, 2))
        }
        val head = Ui.text(ctx, p.headline ?: p.title, 19f, Ui.GOLD, bold = true)
        card.addView(if (onClose != null) withClose(head, onClose) else head)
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
            val label = (if (mine) "" else "${line.owner} ") + (if (line.extra) "$EXTRA_MARK " else "") +
                listOf(line.what.ifBlank { line.name }, Ui.signed(line.bonus)).joinToString(" ")
            card.addView(Ui.text(ctx, label, 16f, if (mine) Ui.TEXT else Ui.TEXT_DIM, bold = true), Ui.matchWidth(Ui.dp(ctx, 12)))
            val params = RollFlow.paramsLine(line.diceCount, line.tn, line.startingValue)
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
        val n = line.successes ?: com.dividetask.crimsonsteel.dice.DiceRules.dois(final, line.tn, line.startingValue, line.failureModifier)
        val crits = final.count { it == com.dividetask.crimsonsteel.dice.DiceConfig.DIE_SIZE }
        val waiting = if (line.status == "submitted") " (waiting for the DM)" else ""
        return "$n ${if (kotlin.math.abs(n) == 1) "success" else "successes"}" +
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
            List(line.diceCount) { die() }, line.tn, line.startingValue, p.roll?.fudge)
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

    private fun choiceChip(label: String, on: Boolean, enabled: Boolean, onTap: () -> Unit): View =
        Ui.text(ctx, label, 14f, if (enabled) Ui.TEXT else Ui.TEXT_FAINT, bold = on).apply {
            setPadding(Ui.dp(ctx, 12), Ui.dp(ctx, 10), Ui.dp(ctx, 12), Ui.dp(ctx, 10))
            background = Ui.rounded(if (on) Ui.CRIMSON else Ui.BG, Ui.dpf(ctx, 8f), if (on) Ui.GOLD else Ui.SURFACE_HI, Ui.dp(ctx, 1))
            if (enabled) Ui.makeTappable(this, ctx, onTap)
        }
}
