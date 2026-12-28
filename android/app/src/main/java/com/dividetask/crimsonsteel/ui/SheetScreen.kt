package com.dividetask.crimsonsteel.ui

import android.app.AlertDialog
import android.app.Dialog
import android.content.Context
import android.text.TextUtils
import android.view.Gravity
import android.view.View
import android.view.ViewGroup
import android.widget.Button
import android.widget.LinearLayout
import android.widget.NumberPicker
import android.widget.ScrollView
import android.widget.TextView
import com.dividetask.crimsonsteel.data.Inventory
import com.dividetask.crimsonsteel.data.InventoryRow
import com.dividetask.crimsonsteel.data.Sheet
import com.dividetask.crimsonsteel.data.SheetAttribute
import com.dividetask.crimsonsteel.data.SheetSkill
import com.dividetask.crimsonsteel.data.SpellGroup
import com.dividetask.crimsonsteel.data.StatMath
import com.dividetask.crimsonsteel.data.ManualText
import com.dividetask.crimsonsteel.data.VitalCard
import com.dividetask.crimsonsteel.dice.RollSpec
import com.dividetask.crimsonsteel.dice.RollVisibility
import com.dividetask.crimsonsteel.net.Session

/** A Spot Check aspect's button: on the sheet, and the title of its last screen (spot_check.md). */
internal val SPOT_CHECK_LABELS = mapOf("skills" to "Confirm Skills", "feats" to "Confirm Feats", "spells" to "Confirm Spells",
    "archetype" to "Choose Archetype")

/**
 * Character sheet (docs/project/android_app.md → Sheet): name and Tier, the
 * vitals, Attributes beside Conditions, Skills beside Abilities, Spells, and
 * the Items. Tap an Attribute or Skill for its pop-up with Test Roll and
 * Public Roll; tap a vital for its pop-up ([VitalCard]), whose "?" shows the
 * manual; tap an item for its card. Gold numbers in a pop-up open their math
 * ([MathDialog]).
 */
class SheetScreen(ctx: Context, onError: (Throwable) -> Unit,
                  /** A character not made yet (New Character): shown, never rolled from. */
                  private var preview: Sheet? = null,
                  /** Added under a [preview] (its equipment). */
                  private val previewExtra: (() -> View)? = null,
                  /** New Character's own content in the sheet's places; the rest of the sheet is left out. */
                  private val slots: SheetSlots? = null,
                  /** The player's own sheet: a Spot Check aspect's Confirm button opens it (spot_check.md). */
                  private val onSpotCheck: ((String) -> Unit)? = null) : LiveScreen<Sheet>(ctx, onError) {

    /** Shows [s] in place of the last preview, keeping the scroll unless [fromTop]. */
    fun showPreview(s: Sheet, fromTop: Boolean = false) {
        preview = s
        if (fromTop) { startAtTop(); boxY.clear() }
        refresh(force = true)
    }

    private companion object {
        const val SPELLBOOK_ICON = "/item_images/ritual_book.svg"
        const val PRAYERS_ICON = "/item_images/holy_symbol.svg"
        /** Room under a fitted sheet for the floating Back and Next. */
        const val BUTTON_ROOM_DP = 66
        /** The Attributes and side row's share of a fitted sheet; the description below has 1. */
        const val UPPER_WEIGHT = 1.4f
        /** On Skills, the description is as tall as its text, at most this share of the screen. */
        const val SKILL_DESCRIPTION_MAX = 0.3f
        val CARD_COLORS = mapOf(
            "highlight" to Ui.YELLOW,
            "minor" to 0xFFF9A8D4.toInt(),
            "moderate" to 0xFFFB923C.toInt(),
            "major" to 0xFFEF4444.toInt(),
        )
    }

    private var allSkills = false
    private var busy = false

    override val fitsScreen: Boolean get() = slots != null

    /** Where each box of [slots] was scrolled to: the sheet is drawn anew on every tap. */
    private val boxY = mutableMapOf<String, Int>()

    /** [content] in a box that scrolls on its own, keeping its place under [key]. */
    private fun boxed(key: String, content: View): InnerScroll {
        val box = InnerScroll(ctx) { boxY[key] = it }.apply { addView(content) }
        box.post { box.scrollTo(0, boxY[key] ?: 0) }
        return box
    }

    override fun fetch(done: (Result<Pair<Sheet, String>>) -> Unit) =
        preview?.let { p -> done(Result.success(Pair(p, ""))) } ?: Session.sheet(done)

    /** DM tablet: which sheet is open, pinned so another can be picked from anywhere. */
    override fun buildHeader(d: Sheet): View? {
        if (!d.dmView) return null
        val pills = Ui.horizontal(ctx).apply { setPadding(Ui.dp(ctx, 12), Ui.dp(ctx, 6), Ui.dp(ctx, 8), Ui.dp(ctx, 6)) }
        if (!d.followingTurn) pills.addView(pill("Current turn") { show(null) }, pillParams())
        pills.addView(pill("Other sheets") { pickSheet() }, pillParams())
        return pills
    }

    /**
     * The portrait on the left third. Beside it: the token, the name in its
     * Tier's colour over the Tier / Level / Race / Class line, and "?"; under
     * those, Speed / Initiative / Perception and the vitals in two columns.
     * Portrait and token open full screen.
     */
    private fun top(d: Sheet): View {
        val row = Ui.horizontal(ctx).apply { gravity = Gravity.TOP }
        // The portrait's third and the token's square are always there; without a
        // picture they hold what the map draws in its place.
        val pic: View = d.portrait?.let { path ->
            remoteImage(ctx, path).apply {
                adjustViewBounds = true
                Ui.makeTappable(this, ctx) { fullScreen(path) }
            }
        } ?: TokenStandIn(ctx, d.name)
        row.addView(pic, Ui.weighted(1f).apply { marginEnd = Ui.dp(ctx, 8) })
        val right = Ui.vertical(ctx)
        val nameRow = Ui.horizontal(ctx)
        val token: View = d.icon?.let { path ->
            remoteImage(ctx, path).apply { Ui.makeTappable(this, ctx) { fullScreen(path) } }
        } ?: TokenStandIn(ctx, d.name)
        nameRow.addView(token, square(48).apply { marginEnd = Ui.dp(ctx, 10) })
        val who = Ui.vertical(ctx)
        who.addView(Ui.text(ctx, d.name, 22f, d.tier?.let { Ui.tierColor(it) } ?: Ui.TEXT, bold = true).apply {
            slots?.onName?.let { onName -> Ui.makeTappable(this, ctx, onName) }
        })
        val line = d.title.ifBlank { d.summary }
        if (line.isNotBlank()) who.addView(Ui.text(ctx, line, 15f, Ui.TEXT_DIM))
        nameRow.addView(who, Ui.weighted())
        right.addView(nameRow, Ui.matchWidth())
        right.addView(quickStats(d), Ui.matchWidth(Ui.dp(ctx, 8)))
        right.addView(vitals(d), Ui.matchWidth(Ui.dp(ctx, 6)))
        row.addView(right, Ui.weighted(2f))
        return row
    }

    /** A picture filling the screen: pinch to zoom, a tap closes it. */
    private fun fullScreen(path: String) = ZoomLayout.picture(ctx, path)

    private fun square(sizeDp: Int) = LinearLayout.LayoutParams(Ui.dp(ctx, sizeDp), Ui.dp(ctx, sizeDp))

    private fun pill(label: String, onTap: () -> Unit) = Ui.text(ctx, label, 13f, Ui.GOLD, bold = true).apply {
        gravity = Gravity.CENTER
        setPadding(Ui.dp(ctx, 12), 0, Ui.dp(ctx, 12), 0)
        background = Ui.rounded(Ui.SURFACE_HI, Ui.dpf(ctx, 20f), Ui.GOLD, Ui.dp(ctx, 1))
        Ui.makeTappable(this, ctx, onTap)
    }

    private fun pillParams() = LinearLayout.LayoutParams(LinearLayout.LayoutParams.WRAP_CONTENT, Ui.dp(ctx, 36)).apply {
        marginEnd = Ui.dp(ctx, 8)
    }

    /** DM tablet: open [creatureId]'s sheet; null follows the acting creature. */
    private fun show(creatureId: String?) {
        Session.dmSheetId = creatureId
        refresh(force = true)
    }

    private fun pickSheet() = Session.dmSheets { r ->
        r.onFailure { onError(it) }
        r.onSuccess { groups ->
            val labels = mutableListOf<CharSequence>()
            val ids = mutableListOf<String?>()
            for (g in groups) {
                if (g.sheets.isEmpty()) continue
                labels += android.text.SpannableString(g.label).apply {
                    setSpan(android.text.style.StyleSpan(android.graphics.Typeface.BOLD), 0, length, 0)
                    setSpan(android.text.style.ForegroundColorSpan(Ui.GOLD), 0, length, 0)
                }
                ids += null
                for ((id, name) in g.sheets) { labels += "   $name"; ids += id }
            }
            AlertDialog.Builder(ctx)
                .setTitle("Open a sheet")
                .setItems(labels.toTypedArray()) { _, i -> ids[i]?.let { show(it) } }
                .setNegativeButton("Cancel", null)
                .showFit()
        }
    }

    override fun build(d: Sheet): View {
        val col = Ui.vertical(ctx, 12)

        col.addView(top(d), Ui.matchWidth())

        if (slots != null) {
            // Held to the screen: nothing here scrolls the page, each box scrolls on its own,
            // and the description below keeps its place (player_creation.md → No page scrolling).
            col.setPadding(col.paddingLeft, col.paddingTop, col.paddingRight, Ui.dp(ctx, BUTTON_ROOM_DP))
            val attrs = Ui.vertical(ctx).apply {
                addView(section("Attributes", slots.attributes?.invoke() ?: attributes(d)), Ui.matchWidth())
                slots.below?.let { (title, body) -> body()?.let { addView(section(title, it), Ui.matchWidth()) } }
                if (slots.items) d.inventory?.let { addView(section("Items", items(it)), Ui.matchWidth()) }
            }
            val side = slots.side
            val row = Ui.horizontal(ctx).apply { isBaselineAligned = false }
            row.addView(boxed("attrs", attrs), LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.MATCH_PARENT, 1f)
                .apply { marginEnd = Ui.dp(ctx, 8) })
            val col2 = Ui.vertical(ctx)
            col2.addView(Ui.sectionHeader(ctx, side?.first ?: "Conditions"))
            val sideBody = side?.second?.invoke() ?: conditions(d)
            col2.addView(if (slots.fitSide()) sideBody else boxed("side", sideBody),
                LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, 0, 1f))
            row.addView(col2, LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.MATCH_PARENT, 1f))
            val lower = slots.lower?.invoke()
            if (slots.fitSide()) {
                // Skills: the description is only as tall as it needs, so the lists get the rest.
                col.addView(row, LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, 0, 1f))
                col.addView(boxed("lower", lower ?: View(ctx)).capTo(SKILL_DESCRIPTION_MAX),
                    LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT)
                        .apply { topMargin = Ui.dp(ctx, 8) })
                return col
            }
            col.addView(row, LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, 0, UPPER_WEIGHT))
            col.addView(boxed("lower", lower ?: View(ctx)), LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, 0, 1f)
                .apply { topMargin = Ui.dp(ctx, 8) })
            return col
        }
        col.addView(columns(
            section("Attributes", attributes(d)),
            section("Conditions", conditions(d)),
        ), Ui.matchWidth())
        col.addView(columns(
            spotChecked(d, "skills", section("Skills", skills(d))),
            spotChecked(d, "feats", section("Abilities", abilities(d)), "archetype"),
        ), Ui.matchWidth())

        if (d.spells.isNotEmpty() || d.spellbooks.isNotEmpty() || d.prayers.isNotEmpty() || "spells" in d.spotChecks)
            col.addView(spotChecked(d, "spells", spellsRow(d)), Ui.matchWidth())
        d.inventory?.let { col.addView(section("Items", items(it)), Ui.matchWidth()) }
        previewExtra?.let { col.addView(it(), Ui.matchWidth()) }
        return col
    }

    // --- Vitals ----------------------------------------------------------------

    private fun vitals(d: Sheet): View {
        val hp = d.hp?.let { "${it.current}/${it.max}" + if (d.tempHp > 0) " +${d.tempHp}" else "" } ?: "—"
        val grid = Ui.vertical(ctx)
        fun pair(left: View, right: View, top: Int = 6) {
            val row = Ui.horizontal(ctx)
            row.addView(left, Ui.weighted().apply { marginEnd = Ui.dp(ctx, 6) })
            row.addView(right, Ui.weighted())
            grid.addView(row, Ui.matchWidth(Ui.dp(ctx, top)))
        }
        pair(vital(d, "hp", "HP", hp), vital(d, "damage_reduction", "Damage Reduction", "${d.damageReduction}"), 0)
        pair(vital(d, "mana", "Mana", d.mana?.let { "${it.current}/${it.max}" } ?: "—"),
            vital(d, "damage_resilience", "Damage Resilience", "${d.damageResilience}"))
        pair(vital(d, "toxicity", "Toxicity", d.toxicity?.let { "${it.current}/${it.max}" } ?: "—"),
            vital(d, "combat_pool", "Combat Pool", d.combatPool?.toString() ?: "—"))
        return grid
    }

    /** A vital: label left, value right; opens its pop-up, or its math from a server without pop-ups. */
    private fun vital(d: Sheet, key: String, label: String, value: String): View {
        val card = d.cards[key]
        val math = d.math[key]
        val row = Ui.horizontal(ctx).apply {
            setPadding(Ui.dp(ctx, 12), Ui.dp(ctx, 10), Ui.dp(ctx, 12), Ui.dp(ctx, 10))
            background = Ui.rounded(Ui.SURFACE, Ui.dpf(ctx, 10f))
        }
        row.addView(Ui.text(ctx, label, 14f, Ui.TEXT_DIM).apply { maxLines = 1; ellipsize = TextUtils.TruncateAt.END },
            Ui.weighted())
        row.addView(Ui.text(ctx, value, 17f, Ui.TEXT, bold = true))
        when {
            card != null -> Ui.makeTappable(row, ctx) { vitalDialog(card) }
            math != null -> Ui.makeTappable(row, ctx) { MathDialog.show(ctx, math) }
        }
        return row
    }

    /** Each section: its heading, the blurb, then the lines in their colours; "?" top right opens the manual. */
    private fun vitalDialog(card: VitalCard) = popup { root, _ ->
        card.sections.forEachIndexed { i, s ->
            val title = if (s.level >= 2) Ui.text(ctx, s.title, 18f, Ui.TEXT, bold = true) else h1(s.title)
            if (i == 0 && card.manual != null) {
                val head = Ui.horizontal(ctx).apply { gravity = Gravity.CENTER_VERTICAL }
                head.addView(title, Ui.weighted())
                head.addView(helpButton { manualDialog(card.manual) }, square(36).apply { marginStart = Ui.dp(ctx, 8) })
                root.addView(head, Ui.matchWidth())
            } else {
                root.addView(title, Ui.matchWidth(Ui.dp(ctx, if (i == 0) 0 else 16)))
            }
            s.blurb?.let { root.addView(Ui.text(ctx, it, 15f, Ui.TEXT_DIM), Ui.matchWidth(Ui.dp(ctx, 4))) }
            s.lines.forEach { l ->
                val small = l.style == "small"
                val color = CARD_COLORS[l.style] ?: Ui.TEXT_DIM
                root.addView(Ui.text(ctx, l.text, if (small) 14f else 17f, color, bold = !small),
                    Ui.matchWidth(Ui.dp(ctx, if (small) 2 else 6)))
            }
        }
    }

    private fun manualDialog(m: ManualText) = popup { root, _ ->
        root.addView(h1(m.heading))
        root.addView(Ui.text(ctx, m.text, 16f, Ui.TEXT), Ui.matchWidth(Ui.dp(ctx, 8)))
    }

    private fun helpButton(onTap: () -> Unit): View {
        val help = Ui.text(ctx, "?", 18f, Ui.GOLD, bold = true).apply {
            gravity = Gravity.CENTER
            contentDescription = "From the manual"
            background = Ui.rounded(Ui.SURFACE_HI, Ui.dpf(ctx, 18f), Ui.GOLD, Ui.dp(ctx, 1))
        }
        Ui.makeTappable(help, ctx) { onTap() }
        return help
    }

    /** Speed, Initiative (dice) and Perception (its Prowess), above the vitals. */
    private fun quickStats(d: Sheet): View {
        val row = Ui.horizontal(ctx)
        val cells = listOf(
            "Speed" to "${d.speed} feet",
            "Initiative" to (d.initiativeDice?.toString() ?: "—"),
            "Perception" to (d.perceptionProwess?.toString() ?: "—"),
        )
        cells.forEachIndexed { i, (label, value) ->
            val cell = Ui.horizontal(ctx).apply {
                setPadding(Ui.dp(ctx, 12), Ui.dp(ctx, 10), Ui.dp(ctx, 12), Ui.dp(ctx, 10))
                background = Ui.rounded(Ui.SURFACE, Ui.dpf(ctx, 10f))
            }
            cell.addView(Ui.text(ctx, label, 14f, Ui.TEXT_DIM).apply { maxLines = 1; ellipsize = TextUtils.TruncateAt.END },
                Ui.weighted())
            cell.addView(Ui.text(ctx, value, 17f, Ui.TEXT, bold = true))
            row.addView(cell, Ui.weighted().apply { if (i < cells.size - 1) marginEnd = Ui.dp(ctx, 6) })
        }
        return row
    }

    // --- Layout ------------------------------------------------------------------

    /** Two columns of equal width, tops aligned. */
    private fun columns(left: View, right: View): View {
        val row = Ui.horizontal(ctx).apply { gravity = Gravity.TOP }
        row.addView(left, Ui.weighted().apply { marginEnd = Ui.dp(ctx, 8) })
        row.addView(right, Ui.weighted())
        return row
    }

    /** [content], with a red button under it for each of [aspects] the Spot Check asks for (Choose Archetype too). */
    private fun spotChecked(d: Sheet, aspect: String, content: View, vararg more: String): View {
        val open = onSpotCheck ?: return content
        val asked = (listOf(aspect) + more).filter { it in d.spotChecks }
        if (asked.isEmpty()) return content
        val col = Ui.vertical(ctx)
        col.addView(content, Ui.matchWidth())
        for (a in asked) col.addView(Button(ctx).apply {
            text = SPOT_CHECK_LABELS.getValue(a)
            setTextColor(Ui.TEXT)
            background = Ui.rounded(Ui.DIE_FAIL, Ui.dpf(ctx, 8f))
            setOnClickListener { open(a) }
        }, Ui.matchWidth(Ui.dp(ctx, 6)))
        return col
    }

    private fun section(title: String, body: View): View {
        val col = Ui.vertical(ctx)
        col.addView(Ui.sectionHeader(ctx, title))
        col.addView(body, Ui.matchWidth())
        return col
    }

    private fun faint(s: String) = Ui.text(ctx, s, 14f, Ui.TEXT_FAINT)

    private fun listRow(): LinearLayout = Ui.horizontal(ctx).apply {
        setPadding(0, Ui.dp(ctx, 7), 0, Ui.dp(ctx, 7))
    }

    // --- Attributes ----------------------------------------------------------------

    private fun attributes(d: Sheet): View {
        val card = Ui.card(ctx).apply { setPadding(Ui.dp(ctx, 12), Ui.dp(ctx, 4), Ui.dp(ctx, 12), Ui.dp(ctx, 4)) }
        for (a in d.attributes) {
            val row = listRow()
            row.addView(Ui.text(ctx, a.label, 15f, Ui.TEXT).apply { maxLines = 1; ellipsize = TextUtils.TruncateAt.END },
                Ui.weighted())
            row.addView(Ui.text(ctx, a.score.toString(), 16f, Ui.TEXT, bold = true))
            row.addView(Ui.text(ctx, changeMark(a), 16f, Ui.TEXT, bold = true).apply {
                layoutParams = LinearLayout.LayoutParams(Ui.dp(ctx, 16), LinearLayout.LayoutParams.WRAP_CONTENT)
            })
            Ui.makeTappable(row, ctx) { attributeDialog(d, a) }
            card.addView(row, Ui.matchWidth())
        }
        return card
    }

    /** A green "*" when spells, items or abilities raise it, a red one when something lowers it. */
    private fun changeMark(a: SheetAttribute): CharSequence {
        val out = android.text.SpannableStringBuilder()
        fun star(color: Int) {
            val start = out.length
            out.append("*")
            out.setSpan(android.text.style.ForegroundColorSpan(color), start, out.length, 0)
        }
        if (a.up) star(Ui.DIE_SUCCESS)
        if (a.down) star(Ui.DIE_FAIL)
        return out
    }

    // --- Conditions ----------------------------------------------------------------

    private fun conditions(d: Sheet): View {
        val card = Ui.card(ctx).apply { setPadding(Ui.dp(ctx, 12), Ui.dp(ctx, 4), Ui.dp(ctx, 12), Ui.dp(ctx, 4)) }
        if (d.conditions.isEmpty()) card.addView(faint("None").apply { setPadding(0, Ui.dp(ctx, 7), 0, Ui.dp(ctx, 7)) })
        for (c in d.conditions) {
            val item = Ui.vertical(ctx).apply { setPadding(0, Ui.dp(ctx, 7), 0, Ui.dp(ctx, 7)) }
            val head = Ui.horizontal(ctx)
            head.addView(Ui.text(ctx, c.name, 15f, Ui.AMBER, bold = true), Ui.weighted())
            if (c.detail.isNotBlank() && c.detail.all { it.isDigit() }) head.addView(Ui.text(ctx, c.detail, 15f, Ui.TEXT, bold = true))
            item.addView(head, Ui.matchWidth())
            if (c.detail.isNotBlank() && !c.detail.all { it.isDigit() }) item.addView(Ui.text(ctx, c.detail, 12f, Ui.TEXT_DIM))
            d.afflictions.find { it.name == c.name }?.let { a ->
                Ui.makeTappable(item, ctx) {
                    val detail = buildString {
                        append(a.save)
                        if (a.effect.isNotBlank()) append("\nA failed save: ").append(a.effect)
                        a.nextRound?.let { append("\nNext at Round ").append(it) }
                    }
                    Popup.alert(ctx)
                        .setTitle("${a.name} — Potency ${a.potency}")
                        .setMessage(detail)
                        .setPositiveButton("Close", null)
                        .showFit()
                }
            }
            card.addView(item, Ui.matchWidth())
        }
        return card
    }

    // --- Skills ----------------------------------------------------------------------

    private fun skills(d: Sheet): View {
        val card = Ui.card(ctx).apply { setPadding(Ui.dp(ctx, 12), Ui.dp(ctx, 4), Ui.dp(ctx, 12), Ui.dp(ctx, 4)) }
        // A–Z by name; untrained after them.
        val trained = d.skills.filter { it.trained }.sortedBy { it.name.lowercase() }
        val shown = if (allSkills) trained + d.skills.filterNot { it.trained }.sortedBy { it.name.lowercase() } else trained
        if (shown.isEmpty()) card.addView(faint("No trained skills").apply { setPadding(0, Ui.dp(ctx, 7), 0, Ui.dp(ctx, 7)) })
        for (s in shown) {
            val color = if (s.trained) Ui.TEXT else Ui.TEXT_DIM
            val row = listRow()
            row.addView(Ui.text(ctx, s.rate ?: "", 13f, rateColor(s.rate), bold = true).apply {
                layoutParams = LinearLayout.LayoutParams(Ui.dp(ctx, 14), LinearLayout.LayoutParams.WRAP_CONTENT)
            })
            // The Skill's ranks, in a lighter shade of its letter's colour.
            row.addView(Ui.text(ctx, if (s.ranks > 0) "${s.ranks}" else "", 13f, lighter(rateColor(s.rate)), bold = true).apply {
                layoutParams = LinearLayout.LayoutParams(Ui.dp(ctx, 26), LinearLayout.LayoutParams.WRAP_CONTENT)
                    .apply { marginStart = Ui.dp(ctx, 10) }
            })
            row.addView(Ui.text(ctx, s.name, 15f, color).apply { maxLines = 1; ellipsize = TextUtils.TruncateAt.END },
                Ui.weighted())
            val dice = android.text.SpannableStringBuilder()
            if (s.benefited) {
                dice.append("*")
                dice.setSpan(android.text.style.ForegroundColorSpan(Ui.DIE_SUCCESS), 0, 1, 0)
            }
            dice.append("${s.dice}d  B${if (s.bonus < 0) "-${-s.bonus}" else "+${s.bonus}"}")
            row.addView(Ui.text(ctx, dice, 15f, color, bold = s.trained))
            Ui.makeTappable(row, ctx) { skillDialog(d, s) }
            card.addView(row, Ui.matchWidth())
        }
        if (d.skills.any { !it.trained }) {
            val toggle = Ui.text(ctx, if (allSkills) "Trained only" else "Show all", 14f, Ui.GOLD, bold = true).apply {
                gravity = Gravity.CENTER
                setPadding(0, Ui.dp(ctx, 10), 0, Ui.dp(ctx, 8))
            }
            Ui.makeTappable(toggle, ctx) {
                allSkills = !allSkills
                render()
            }
            card.addView(toggle, Ui.matchWidth())
        }
        return card
    }

    private fun rateText(rate: String?) = when (rate) {
        "A" -> "Aligned Skill (fast progression)"
        "U" -> "Unaligned Skill (medium progression)"
        "O" -> "Opposed Skill (slow progression)"
        else -> null
    }

    /** Aligned green, Unaligned amber, Opposed red: the faster a Skill advances, the greener. */
    /** Part way to white: the ranks beside a Skill's letter. */
    private fun lighter(color: Int): Int {
        fun mix(c: Int) = c + ((255 - c) * 0.45f).toInt()
        return android.graphics.Color.argb(android.graphics.Color.alpha(color), mix(android.graphics.Color.red(color)),
            mix(android.graphics.Color.green(color)), mix(android.graphics.Color.blue(color)))
    }

    private fun rateColor(rate: String?) = when (rate) {
        "A" -> Ui.DIE_SUCCESS
        "U" -> Ui.AMBER
        "O" -> Ui.DIE_FAIL
        else -> Ui.TEXT_FAINT
    }

    // --- Abilities and Spells ----------------------------------------------------------

    private fun abilities(d: Sheet): View {
        val card = Ui.card(ctx).apply { setPadding(Ui.dp(ctx, 12), Ui.dp(ctx, 4), Ui.dp(ctx, 12), Ui.dp(ctx, 4)) }
        if (d.abilities.isEmpty()) card.addView(faint("None").apply { setPadding(0, Ui.dp(ctx, 7), 0, Ui.dp(ctx, 7)) })
        for (ab in d.abilities) {
            val row = listRow()
            row.addView(Ui.text(ctx, ab.name, 15f, if (ab.pending) Ui.DIE_FAIL else Ui.TEXT, bold = ab.pending), Ui.weighted())
            if (ab.description.isNotBlank()) {
                Ui.makeTappable(row, ctx) {
                    Popup.alert(ctx)
                        .setTitle(ab.name)
                        .setMessage(ab.description)
                        .setPositiveButton("Close", null)
                        .showFit()
                }
            }
            card.addView(row, Ui.matchWidth())
        }
        return card
    }

    /** The known Spells; with a Cleric's Prayers or any Ritual books, narrower, beside an icon for each. */
    private fun spellsRow(d: Sheet): View {
        val known = if (d.spells.isEmpty()) faint("None") else spells(d.spells).also { v ->
            if (d.spells.any { it.details.isNotEmpty() }) Ui.makeTappable(v, ctx) { spellsDialog(d.spells) }
        }
        if (d.spellbooks.isEmpty() && d.prayers.isEmpty()) return section("Spells", known)
        val row = Ui.horizontal(ctx).apply { gravity = Gravity.TOP }
        row.addView(section("Spells", known), Ui.weighted().apply { marginEnd = Ui.dp(ctx, 8) })
        if (d.prayers.isNotEmpty()) row.addView(iconBox("Prayers", PRAYERS_ICON, null) { prayersDialog(d.prayers, d.prayerFamilies) },
            LinearLayout.LayoutParams(Ui.dp(ctx, 110), LinearLayout.LayoutParams.WRAP_CONTENT).apply { marginEnd = Ui.dp(ctx, 8) })
        if (d.spellbooks.isNotEmpty()) row.addView(
            iconBox(if (d.spellbooks.size > 1) "Ritual Books" else "Ritual Book", SPELLBOOK_ICON,
                if (d.spellbooks.size > 1) "×${d.spellbooks.size}" else null) { spellbooksDialog(d) },
            LinearLayout.LayoutParams(Ui.dp(ctx, 110), LinearLayout.LayoutParams.WRAP_CONTENT))
        return row
    }

    /** A titled, gold-edged icon that opens a pop-up. */
    private fun iconBox(title: String, icon: String, count: String?, open: () -> Unit): View {
        val box = Ui.vertical(ctx, 8).apply {
            gravity = Gravity.CENTER_HORIZONTAL
            background = Ui.rounded(Ui.SURFACE, Ui.dpf(ctx, 10f), Ui.GOLD, Ui.dp(ctx, 1))
            contentDescription = title
        }
        box.addView(remoteImage(ctx, icon), square(72))
        count?.let { box.addView(Ui.text(ctx, it, 13f, Ui.GOLD, bold = true)) }
        Ui.makeTappable(box, ctx, open)
        return section(title, box)
    }

    private fun prayersDialog(groups: List<SpellGroup>, families: List<com.dividetask.crimsonsteel.data.SpellFamily>) = popup { root, _ ->
        root.addView(h1("Prayers"))
        if (families.isNotEmpty()) root.addView(Tiles.families(ctx, families) { f -> Tiles.familyPopup(ctx, f) }, Ui.matchWidth(Ui.dp(ctx, 8)))
        else spellCards(root, groups)
    }

    /** Every known Spell by Tier, each as [spellCards] shows it. */
    private fun spellsDialog(groups: List<SpellGroup>) = popup { root, _ ->
        root.addView(h1("Spells"))
        spellCards(root, groups)
    }

    /** Each Spell: its name in its Tier's colour, school, Range / Duration line, casting Skills, description. */
    private fun spellCards(root: LinearLayout, groups: List<SpellGroup>) {
        for (g in groups) {
            root.addView(Ui.text(ctx, "Tier ${g.tier}", 15f, Ui.tierColor(g.tier), bold = true), Ui.matchWidth(Ui.dp(ctx, 16)))
            for (c in g.details) {
                root.addView(Ui.text(ctx, c.name, 17f, Ui.tierColor(g.tier), bold = true), Ui.matchWidth(Ui.dp(ctx, 16)))
                c.school?.let { root.addView(Ui.text(ctx, it, 14f, Ui.TEXT_DIM, bold = true), Ui.matchWidth(Ui.dp(ctx, 2))) }
                if (c.meta.isNotBlank()) root.addView(Ui.text(ctx, c.meta, 13f, Ui.TEXT_DIM), Ui.matchWidth(Ui.dp(ctx, 2)))
                if (c.skills.isNotBlank()) root.addView(Ui.text(ctx, "Cast with ${c.skills}", 13f, Ui.TEXT_DIM), Ui.matchWidth(Ui.dp(ctx, 2)))
                if (c.description.isNotBlank()) root.addView(Ui.text(ctx, c.description, 15f, Ui.TEXT), Ui.matchWidth(Ui.dp(ctx, 6)))
            }
        }
    }

    /** Every Ritual book, each under its own name. */
    private fun spellbooksDialog(d: Sheet) = popup { root, _ ->
        d.spellbooks.forEachIndexed { i, b ->
            if (i > 0) root.addView(View(ctx).apply { setBackgroundColor(Ui.SURFACE_HI) },
                LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, Ui.dp(ctx, 1)).apply {
                    topMargin = Ui.dp(ctx, 14); bottomMargin = Ui.dp(ctx, 10)
                })
            root.addView(h1(b.name))
            when {
                b.groups.isEmpty() -> root.addView(faint("Empty"), Ui.matchWidth(Ui.dp(ctx, 4)))
                // By Spell group, a tile each; a tap shows its versions (author, 2026-12-15).
                b.families.isNotEmpty() -> root.addView(Tiles.families(ctx, b.families) { f -> Tiles.familyPopup(ctx, f) },
                    Ui.matchWidth(Ui.dp(ctx, 8)))
                else -> spellCards(root, b.groups)
            }
        }
    }

    private fun spells(groups: List<SpellGroup>): View {
        val card = Ui.card(ctx)
        for (g in groups) {
            val row = Ui.horizontal(ctx).apply { gravity = Gravity.TOP; setPadding(0, Ui.dp(ctx, 4), 0, Ui.dp(ctx, 4)) }
            row.addView(Ui.text(ctx, "Tier ${g.tier}", 14f, Ui.tierColor(g.tier), bold = true).apply {
                layoutParams = LinearLayout.LayoutParams(Ui.dp(ctx, 64), LinearLayout.LayoutParams.WRAP_CONTENT)
            })
            row.addView(Ui.text(ctx, g.names.joinToString(", "), 15f, Ui.TEXT), Ui.weighted())
            card.addView(row, Ui.matchWidth())
        }
        return card
    }

    // --- Roll pop-ups ----------------------------------------------------------------------

    /** A pop-up's dice line: "8 dice, Bonus +1" (the sheet's own rows say "B+1"). */
    private fun diceText(dice: Int, bonus: Int) = "$dice dice, Bonus ${if (bonus < 0) "-${-bonus}" else "+$bonus"}"

    private fun bonusOf(spec: RollSpec?) = spec?.bonusPenaltyList?.sumOf { it.second } ?: 0

    private fun popup(fill: (LinearLayout, Dialog) -> Unit) = Popup.show(ctx, 520, fill)

    private fun h1(s: CharSequence) = Ui.text(ctx, s, 22f, Ui.TEXT, bold = true)
    private fun h3(s: String) = Ui.text(ctx, s, 15f, Ui.GOLD, bold = true)

    /** A line whose math is known is gold and opens the math. */
    private fun mathLine(view: TextView, math: StatMath?): TextView {
        if (math != null) {
            view.setTextColor(Ui.GOLD)
            Ui.makeTappable(view, ctx) { MathDialog.show(ctx, math) }
        }
        return view
    }

    /** Test Roll and Public Roll side by side; none for a preview or a roll the server did not send. */
    private fun rollButtons(root: LinearLayout, dialog: Dialog, name: String, spec: RollSpec?) {
        if (spec == null || preview != null) return
        val row = Ui.horizontal(ctx)
        for (v in listOf(RollVisibility.TEST, RollVisibility.PUBLIC)) {
            row.addView(Button(ctx).apply {
                text = if (v == RollVisibility.TEST) "Test Roll" else "Public Roll"
                if (v == RollVisibility.PUBLIC) setTextColor(Ui.GOLD)
                setOnClickListener {
                    dialog.dismiss()
                    RollFlow.roll(ctx, name, spec, v)
                }
            }, Ui.weighted().apply { marginEnd = Ui.dp(ctx, 6) })
        }
        root.addView(row, Ui.matchWidth(Ui.dp(ctx, 6)))
    }

    private fun attributeDialog(d: Sheet, a: SheetAttribute) = popup { root, dialog ->
        root.addView(mathLine(h1("${a.label} ${a.score}"), a.math))
        if (a.parts.isNotBlank()) root.addView(Ui.text(ctx, "(${a.parts})", 14f, Ui.TEXT_DIM))
        a.description?.let { root.addView(Ui.text(ctx, it, 15f, Ui.TEXT), Ui.matchWidth(Ui.dp(ctx, 8))) }

        root.addView(h3("Attribute Check"), Ui.matchWidth(Ui.dp(ctx, 16)))
        a.check?.let { c ->
            root.addView(mathLine(Ui.text(ctx, diceText(c.diceCount, bonusOf(c)), 16f, Ui.TEXT), a.checkMath),
                Ui.matchWidth(Ui.dp(ctx, 4)))
        }
        rollButtons(root, dialog, d.name, a.check)

        root.addView(h3("Saving Throw"), Ui.matchWidth(Ui.dp(ctx, 16)))
        a.save?.let { s ->
            // A Save is good unless its Class lists it as Opposed (ClassList.good_saves);
            // a Creature without a Class has no rate, so no tag.
            val good = a.saveRate != "Opposed"
            val line = android.text.SpannableStringBuilder()
            if (a.saveRate != null) {
                val tag = if (good) "Good Save" else "Bad Save"
                line.append(tag)
                line.setSpan(android.text.style.ForegroundColorSpan(if (good) Ui.DIE_SUCCESS else Ui.YELLOW), 0, tag.length, 0)
                line.setSpan(android.text.style.StyleSpan(android.graphics.Typeface.BOLD), 0, tag.length, 0)
                line.append("  ")
            }
            line.append(diceText(s.diceCount, bonusOf(s)))
            root.addView(mathLine(Ui.text(ctx, line, 16f, Ui.TEXT), a.saveMath), Ui.matchWidth(Ui.dp(ctx, 4)))
        }
        rollButtons(root, dialog, d.name, a.save)
    }

    private fun skillDialog(d: Sheet, s: SheetSkill) = popup { root, dialog ->
        root.addView(h1(s.name))
        rateText(s.rate)?.let { root.addView(Ui.text(ctx, it, 15f, rateColor(s.rate), bold = true), Ui.matchWidth(Ui.dp(ctx, 2))) }
        s.prowess?.let { root.addView(h3(it), Ui.matchWidth(Ui.dp(ctx, 8))) }
        val parts = if (s.bonusParts.isNotBlank()) "  (${s.bonusParts})" else ""
        root.addView(mathLine(Ui.text(ctx, diceText(s.dice, s.bonus) + parts, 16f, Ui.TEXT), s.math),
            Ui.matchWidth(Ui.dp(ctx, 4)))
        rollButtons(root, dialog, d.name, s.roll)
    }

    // --- Items -------------------------------------------------------------------------------

    private fun items(inv: Inventory): View {
        val col = Ui.vertical(ctx)
        fun shelved(rows: List<InventoryRow>, shelf: Shelf) = rows.map { it to shelf }
        val all = shelved(inv.equipped, Shelf.EQUIPPED) + shelved(inv.carried, Shelf.CARRIED)
        val (tattoos, gear) = all.partition { it.first.category == "Tattoo" }
        val groups = listOf(
            "Equipped" to gear.filter { it.second == Shelf.EQUIPPED },
            "Carried" to gear.filter { it.second == Shelf.CARRIED },
            "Tattoos" to tattoos,
            "Sell Pile" to shelved(inv.sellPile, Shelf.SELL),
        )
        if (all.isEmpty()) col.addView(faint("Nothing carried."))
        for ((title, rows) in groups) {
            if (rows.isEmpty()) continue
            col.addView(Ui.text(ctx, title, 13f, Ui.TEXT_DIM, bold = true), Ui.matchWidth(Ui.dp(ctx, 8)))
            col.addView(tileGrid(inv, rows), Ui.matchWidth(Ui.dp(ctx, 4)))
        }
        return col
    }

    private enum class Shelf { EQUIPPED, CARRIED, SELL }

    /** Small tiles, as many across as fit (at least four). */
    private fun tileGrid(inv: Inventory, rows: List<Pair<InventoryRow, Shelf>>): View {
        val widthDp = ctx.resources.displayMetrics.run { widthPixels / density }
        val across = maxOf(4, (widthDp / 120).toInt())
        val grid = Ui.vertical(ctx)
        for (chunk in rows.chunked(across)) {
            val line = Ui.horizontal(ctx).apply { gravity = Gravity.TOP }
            // Full row height, so every tile in a row is as tall as the tallest.
            for ((row, shelf) in chunk) line.addView(tile(inv, row, shelf), LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.MATCH_PARENT, 1f)
                .apply { marginEnd = Ui.dp(ctx, 6) })
            // Fillers match the row height too: one wrap-content child among match-parent ones collapses the row to 0.
            repeat(across - chunk.size) { line.addView(View(ctx), LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.MATCH_PARENT, 1f)
                .apply { marginEnd = Ui.dp(ctx, 6) }) }
            grid.addView(line, Ui.matchWidth(Ui.dp(ctx, 6)))
        }
        return grid
    }

    private fun tile(inv: Inventory, row: InventoryRow, shelf: Shelf): View {
        val t = Ui.vertical(ctx, 6).apply {
            gravity = Gravity.CENTER_HORIZONTAL
            background = if (shelf == Shelf.EQUIPPED) Ui.rounded(Ui.SURFACE, Ui.dpf(ctx, 8f), Ui.GOLD, Ui.dp(ctx, 1))
                         else Ui.rounded(Ui.SURFACE, Ui.dpf(ctx, 8f))
        }
        val pic = android.widget.FrameLayout(ctx)
        row.icon?.let { pic.addView(remoteImage(ctx, it).apply { if (row.magic) { background = magicGlow(); val p = Ui.dp(ctx, 3); setPadding(p, p, p, p) } },
            android.widget.FrameLayout.LayoutParams(Ui.dp(ctx, 40), Ui.dp(ctx, 40))) }
        if (row.quantity > 1) {
            pic.addView(Ui.text(ctx, "×${row.quantity}", 12f, Ui.GOLD, bold = true).apply {
                setShadowLayer(3f, 0f, 0f, Ui.BG)
            }, android.widget.FrameLayout.LayoutParams(
                ViewGroup.LayoutParams.WRAP_CONTENT, ViewGroup.LayoutParams.WRAP_CONTENT, Gravity.BOTTOM or Gravity.END))
        }
        t.addView(pic, LinearLayout.LayoutParams(Ui.dp(ctx, 48), Ui.dp(ctx, 40)))
        t.addView(Ui.text(ctx, row.name, 12f, Ui.TEXT).apply {
            gravity = Gravity.CENTER
            maxLines = 2
            ellipsize = TextUtils.TruncateAt.END
        }, Ui.matchWidth(Ui.dp(ctx, 4)))
        Ui.makeTappable(t, ctx) { itemCard(inv, row, shelf) }
        return t
    }

    /** A blue aura behind a magic item's icon: it shows through the icon's transparent parts and fades out at the edge. */
    private fun magicGlow(): android.graphics.drawable.Drawable = object : android.graphics.drawable.GradientDrawable() {
        override fun onBoundsChange(r: android.graphics.Rect) {
            setGradientRadius(minOf(r.width(), r.height()) * 0.5f)
            super.onBoundsChange(r)
        }
    }.apply {
        setGradientType(android.graphics.drawable.GradientDrawable.RADIAL_GRADIENT)
        setColors(intArrayOf(0xAA60A5FA.toInt(), 0x8860A5FA.toInt(), 0x0060A5FA))
        setGradientCenter(0.5f, 0.5f)
    }

    /** The item's picture, name, category and description, with what can be done to it. */
    private fun itemCard(inv: Inventory, row: InventoryRow, shelf: Shelf) = popup { root, dialog ->
        val top = Ui.horizontal(ctx)
        row.icon?.let { top.addView(remoteImage(ctx, it).apply { if (row.magic) { background = magicGlow(); val p = Ui.dp(ctx, 8); setPadding(p, p, p, p) } },
            square(96).apply { marginEnd = Ui.dp(ctx, 14) }) }
        val who = Ui.vertical(ctx)
        who.addView(h1(if (row.quantity > 1) "${row.name} ×${row.quantity}" else row.name))
        row.kind?.let { who.addView(Ui.text(ctx, it, 15f, Ui.GOLD, bold = true)) }
        if (row.category.isNotBlank()) who.addView(Ui.text(ctx, row.category, 14f, Ui.TEXT_DIM))
        top.addView(who, Ui.weighted())
        root.addView(top, Ui.matchWidth())
        if (row.description.isNotBlank()) root.addView(Ui.text(ctx, row.description, 15f, Ui.TEXT), Ui.matchWidth(Ui.dp(ctx, 12)))
        row.mechanics.forEach { root.addView(Ui.text(ctx, it, 15f, Ui.TEXT), Ui.matchWidth(Ui.dp(ctx, 8))) }

        if (!inv.manageable || preview != null) return@popup
        val actions = mutableListOf<Pair<String, () -> Unit>>()
        fun action(label: String, go: () -> Unit) { actions += Pair(label, go) }
        when (shelf) {
            Shelf.EQUIPPED -> action("Unequip") { act(inv, "unequip", row, null) }
            Shelf.CARRIED -> {
                if (row.equippable) action("Equip") { equip(inv, "equip", row) }
                if (row.discardable) action("Discard") { confirmMove(row, "Discard") { q -> act(inv, "discard", row, q) } }
            }
            Shelf.SELL -> {
                action("Claim") { confirmMove(row, "Claim", ask = false) { q -> act(inv, "claim", row, q) } }
                if (row.equippable) action("Equip") { equip(inv, "claim_equip", row) }
            }
        }
        val buttons = Ui.horizontal(ctx)
        for ((label, go) in actions) {
            buttons.addView(Button(ctx).apply {
                text = label
                isEnabled = !busy
                if (label == "Equip") setTextColor(Ui.GOLD)
                setOnClickListener {
                    dialog.dismiss()
                    go()
                }
            }, Ui.weighted().apply { marginEnd = Ui.dp(ctx, 6) })
        }
        root.addView(buttons, Ui.matchWidth(Ui.dp(ctx, 14)))
    }

    /**
     * Discard always asks first; Claim asks only how many. A stack of more
     * than one asks how many in the same dialog.
     */
    private fun confirmMove(row: InventoryRow, verb: String, ask: Boolean = true, then: (Int) -> Unit) {
        if (row.quantity <= 1 && !ask) return then(1)
        val b = Popup.alert(ctx)
        if (row.quantity > 1) {
            val picker = NumberPicker(ctx).apply {
                minValue = 1
                maxValue = row.quantity
                value = row.quantity
                wrapSelectorWheel = false
            }
            b.setTitle("$verb how many ${row.name}?").setView(picker)
                .setPositiveButton(verb) { _, _ -> then(picker.value) }
        } else {
            b.setTitle("$verb ${row.name}?").setPositiveButton(verb) { _, _ -> then(1) }
        }
        b.setNegativeButton("Cancel", null).showFit()
    }

    /**
     * Equip, asking first to unequip what is in the way (equip rules, T-07):
     * one of them when any one is enough, otherwise all of them.
     */
    private fun equip(inv: Inventory, action: String, row: InventoryRow) {
        val b = row.equipBlock ?: return act(inv, action, row, null)
        val names = (inv.equipped + inv.carried).associate { it.index to it.name }
        val d = Popup.alert(ctx).setTitle("Equip ${row.name}?")
        if (b.choose) {
            // One button per item in the way: a dialog has room for only three of its own.
            val box = Ui.vertical(ctx, 20)
            box.addView(Ui.text(ctx, b.message, 15f, Ui.TEXT), Ui.matchWidth())
            var shown: android.app.AlertDialog? = null
            for (idx in b.unequip) {
                box.addView(Ui.bigButton(ctx, "Unequip ${names[idx] ?: "item"}") {
                    shown?.dismiss(); act(inv, action, row, null, listOf(idx))
                }, Ui.matchWidth(Ui.dp(ctx, 8)))
            }
            shown = d.setView(box).setNegativeButton("Cancel", null).showFit()
            return
        } else {
            d.setMessage(b.message).setPositiveButton("Unequip and equip") { _, _ -> act(inv, action, row, null, b.unequip) }
        }
        d.setNegativeButton("Cancel", null).showFit()
    }

    private fun act(inv: Inventory, action: String, row: InventoryRow, quantity: Int?, unequip: List<Int> = emptyList()) {
        busy = true
        Session.inventoryAction(action, inv.creatureId, row.index, quantity, unequip) { r ->
            busy = false
            r.onFailure { e ->
                val refused = (e as? com.dividetask.crimsonsteel.net.ApiException)?.status == 409
                toast(if (refused) "Could not equip: something is in the way" else "Could not ${action.replace('_', ' ')}: connection problem")
            }
            refresh(force = true)
        }
    }
}

/**
 * New Character's Race, Class and Skills steps draw on the sheet: these take
 * the places of its Attributes, Conditions ([side]), Skills and Abilities, or
 * of both of those last two at full width ([lower]). The name taps to [onName].
 */
class SheetSlots(
    /** Null from either: the sheet's own (Attributes), or the Skills and Abilities places (lower). */
    val attributes: (() -> View?)? = null,
    val side: Pair<String, () -> View>? = null,
    val lower: (() -> View?)? = null,
    val skills: Pair<String, () -> View>? = null,
    val abilities: Pair<String, () -> View>? = null,
    val onName: (() -> Unit)? = null,
    /** The side place is exactly as tall as the Attributes (and [below]); its body fills it and scrolls on its own. */
    val fitSide: () -> Boolean = { false },
    /** Under the Attributes, in their column: the trained Skills. */
    val below: Pair<String, () -> View?>? = null,
    /** A rebuild: the character's own Items under the Attributes (new_character.md → Rebuild Character). */
    val items: Boolean = false,
)

/**
 * A ScrollView inside the sheet's: a drag that starts on it scrolls it, not the
 * page. [onScrolled] hears its position, to keep it when it is drawn anew.
 */
class InnerScroll(ctx: android.content.Context, private val onScrolled: (Int) -> Unit) : android.widget.ScrollView(ctx) {
    /** Above 0: never taller than this many pixels, so a long list scrolls instead of running off the screen. */
    var maxHeight = 0

    /** Never taller than [fraction] of the screen. */
    fun capTo(fraction: Float): InnerScroll = apply { maxHeight = (resources.displayMetrics.heightPixels * fraction).toInt() }

    override fun onMeasure(widthMeasureSpec: Int, heightMeasureSpec: Int) {
        if (maxHeight <= 0) return super.onMeasure(widthMeasureSpec, heightMeasureSpec)
        val size = View.MeasureSpec.getSize(heightMeasureSpec)
        val cap = if (View.MeasureSpec.getMode(heightMeasureSpec) == View.MeasureSpec.UNSPECIFIED) maxHeight else minOf(size, maxHeight)
        super.onMeasure(widthMeasureSpec, View.MeasureSpec.makeMeasureSpec(cap, View.MeasureSpec.AT_MOST))
    }

    init {
        // More above or below shows: the edge fades, and the scrollbar stays.
        isVerticalFadingEdgeEnabled = true
        setFadingEdgeLength(Ui.dp(ctx, 28))
        isScrollbarFadingEnabled = false
        isVerticalScrollBarEnabled = true
    }

    override fun onInterceptTouchEvent(ev: android.view.MotionEvent): Boolean {
        if (ev.actionMasked == android.view.MotionEvent.ACTION_DOWN) parent?.requestDisallowInterceptTouchEvent(true)
        return super.onInterceptTouchEvent(ev)
    }

    override fun onScrollChanged(l: Int, t: Int, oldl: Int, oldt: Int) {
        super.onScrollChanged(l, t, oldl, oldt)
        onScrolled(t)
    }

    /** Where to scroll once laid out: a post can run before the content is measured, and then lands at the top. */
    private var keepY = -1

    fun restore(y: Int): InnerScroll = apply { keepY = y }

    override fun onLayout(changed: Boolean, l: Int, t: Int, r: Int, b: Int) {
        super.onLayout(changed, l, t, r, b)
        if (keepY >= 0) { val y = keepY; keepY = -1; scrollTo(0, y) }
    }

    private val arrowPaint = android.graphics.Paint(android.graphics.Paint.ANTI_ALIAS_FLAG).apply {
        color = Ui.GOLD
        textAlign = android.graphics.Paint.Align.CENTER
        textSize = Ui.dpf(ctx, 16f)
    }
    private val arrowBack = android.graphics.Paint(android.graphics.Paint.ANTI_ALIAS_FLAG).apply { color = 0xCC000000.toInt() }

    /** ▲ at the top while more is above, ▼ at the bottom while more is below. */
    override fun draw(canvas: android.graphics.Canvas) {
        super.draw(canvas)
        val r = Ui.dpf(context, 12f)
        val cx = width / 2f
        fun arrow(cy: Float, glyph: String) {
            canvas.drawCircle(cx, cy, r, arrowBack)
            canvas.drawText(glyph, cx, cy - (arrowPaint.descent() + arrowPaint.ascent()) / 2, arrowPaint)
        }
        if (canScrollVertically(-1)) arrow(scrollY + r + Ui.dpf(context, 2f), "▲")
        if (canScrollVertically(1)) arrow(scrollY + height - r - Ui.dpf(context, 2f), "▼")
    }
}

/** Two equal columns, [gap] apart, as tall as the first: the second is held to its height. */
internal class FirstHeightRow(ctx: android.content.Context, private val gap: Int) : ViewGroup(ctx) {
    override fun onMeasure(widthMeasureSpec: Int, heightMeasureSpec: Int) {
        val w = View.MeasureSpec.getSize(widthMeasureSpec)
        val cw = maxOf((w - gap) / 2, 0)
        val first = getChildAt(0)
        val second = getChildAt(1)
        first.measure(View.MeasureSpec.makeMeasureSpec(cw, View.MeasureSpec.EXACTLY), View.MeasureSpec.makeMeasureSpec(0, View.MeasureSpec.UNSPECIFIED))
        val h = first.measuredHeight
        second.measure(View.MeasureSpec.makeMeasureSpec(cw, View.MeasureSpec.EXACTLY), View.MeasureSpec.makeMeasureSpec(h, View.MeasureSpec.EXACTLY))
        setMeasuredDimension(w, h)
    }

    override fun onLayout(changed: Boolean, l: Int, t: Int, r: Int, b: Int) {
        val first = getChildAt(0)
        val second = getChildAt(1)
        first.layout(0, 0, first.measuredWidth, first.measuredHeight)
        val x = first.measuredWidth + gap
        second.layout(x, 0, x + second.measuredWidth, second.measuredHeight)
    }
}
