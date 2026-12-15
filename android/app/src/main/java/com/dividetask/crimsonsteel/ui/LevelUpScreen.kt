package com.dividetask.crimsonsteel.ui

import android.app.AlertDialog
import android.content.Context
import android.text.InputFilter
import android.text.SpannableStringBuilder
import android.text.style.ForegroundColorSpan
import android.view.Gravity
import android.view.View
import android.view.ViewGroup
import android.widget.Button
import android.widget.EditText
import android.widget.FrameLayout
import android.widget.LinearLayout
import android.widget.TextView
import com.dividetask.crimsonsteel.data.LevelUpOption
import com.dividetask.crimsonsteel.data.LevelUpQuestion
import com.dividetask.crimsonsteel.data.LevelUpStep
import com.dividetask.crimsonsteel.data.Sheet
import com.dividetask.crimsonsteel.net.ApiException
import com.dividetask.crimsonsteel.net.Session
import org.json.JSONObject

/**
 * Every level the character owes, on its sheet (docs/project/level_up.md).
 * It stands in for the whole app until the levels are taken: there is no way
 * out, only Back, which undoes the last answer, however many levels back. The
 * server asks the questions and holds every rule; nothing is kept until the
 * last Level up.
 */
class LevelUpScreen(private val ctx: Context, private val onDone: () -> Unit,
                    private val onError: (Throwable) -> Unit,
                    /** The title's stage: "Level 4: Choose Class". */
                    private val onStage: (String) -> Unit = {}) {

    private val body = FrameLayout(ctx)
    private val back = Button(ctx).apply { text = "Back" }
    private val next = Button(ctx).apply { text = "Next" }
    private val root = FrameLayout(ctx)
    private var step: LevelUpStep? = null
    private var notice: String? = null
    private var busy = false
    /** The creation catalog: the Classes' descriptions and Archetypes, the Skills' text. */
    private var catalog: JSONObject? = null
    private var sheetView: SheetScreen? = null
    /** The question's option in view (a "one" question's pick), and a "many" question's ticks. */
    private var focus: String? = null
    private val ticked = linkedSetOf<String>()
    private var typed = ""

    val view: View get() = root

    init {
        root.addView(body, FrameLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.MATCH_PARENT))
        val bar = Ui.horizontal(ctx).apply {
            background = Ui.rounded(Ui.SURFACE, Ui.dpf(ctx, 10f), Ui.SURFACE_HI, Ui.dp(ctx, 1))
            val p = Ui.dp(ctx, 6)
            setPadding(p, p, p, p)
            isClickable = true
        }
        bar.addView(back)
        bar.addView(next, LinearLayout.LayoutParams(ViewGroup.LayoutParams.WRAP_CONTENT, ViewGroup.LayoutParams.WRAP_CONTENT)
            .apply { marginStart = Ui.dp(ctx, 6) })
        root.addView(bar, FrameLayout.LayoutParams(ViewGroup.LayoutParams.WRAP_CONTENT, ViewGroup.LayoutParams.WRAP_CONTENT).apply {
            gravity = Gravity.BOTTOM or Gravity.START
            val m = Ui.dp(ctx, 10)
            setMargins(m, m, m, m)
        })
        back.setOnClickListener { step?.answers?.takeIf { it.isNotEmpty() }?.let { ask(it.dropLast(1)) } }
        next.setOnClickListener { goNext() }
        Session.creationCatalog { r -> r.onSuccess { catalog = it; redraw() } }
        ask(emptyList())
    }

    // --- Talking to the server ----------------------------------------------------

    private fun ask(answers: List<String>) {
        if (busy) return
        setBusy(true)
        Session.levelUpStep(answers) { r ->
            setBusy(false)
            r.onSuccess { s ->
                step = s
                notice = null
                val q = s.question
                focus = null
                ticked.clear()
                typed = ""
                q?.options?.filter { it.selected }?.forEach { ticked.add(it.value) }
                if (q?.kind == "one" && q.options.size == 1) focus = q.options.first().value
                // A rebuilt character's old pick, ready to keep with Next.
                q?.suggested?.let { hint ->
                    val values = q.options.map { it.value }
                    when (q.kind) {
                        "many" -> { ticked.clear(); hint.split(SEPARATOR).filter { it in values }.take(q.count).forEach { ticked.add(it) } }
                        "text" -> typed = hint
                        else -> if (hint in values) focus = hint
                    }
                }
                redraw(newQuestion = true)
            }.onFailure { fail(it) }
        }
    }

    private fun take() {
        val s = step ?: return
        val levels = if (s.owed == 1) "this level" else "these ${s.owed} levels"
        AlertDialog.Builder(ctx)
            .setTitle("Level up")
            .setMessage("Take $levels? They cannot be taken back.")
            .setPositiveButton("Level up") { _, _ ->
                setBusy(true)
                Session.takeLevel(s.answers) { r ->
                    setBusy(false)
                    r.onSuccess { onDone() }.onFailure { fail(it) }
                }
            }
            .setNegativeButton("Not yet", null)
            .show()
    }

    private fun fail(e: Throwable) {
        val msg = (e as? ApiException)?.error ?: return onError(e)
        // The DM lowered the level, or the levels were taken: the app goes on without this screen.
        if (msg == "no level to take") return onDone()
        notice = msg
        redraw()
    }

    private fun setBusy(on: Boolean) {
        busy = on
        updateButtons()
    }

    private fun goNext() {
        val s = step ?: return
        val q = s.question ?: return take()
        val answer = when (q.kind) {
            "many" -> q.options.filter { it.value in ticked }.takeIf { it.size == q.count }?.joinToString(SEPARATOR) { it.value }
            "text" -> typed.trim().takeIf { it.isNotEmpty() }
            else -> focus
        } ?: return
        ask(s.answers + answer)
    }

    private fun ready(): Boolean {
        val q = step?.question ?: return step != null
        return when (q.kind) {
            "many" -> ticked.size == q.count
            "text" -> typed.isNotBlank()
            else -> focus != null
        }
    }

    private fun updateButtons() {
        back.isEnabled = !busy && step?.answers?.isNotEmpty() == true
        val ok = ready()
        next.isEnabled = !busy && ok
        next.alpha = if (busy || ok) 1f else 0.4f
        next.text = if (step != null && step?.question == null) "Level up" else "Next"
    }

    // --- Drawing -------------------------------------------------------------------

    private fun sheet(): Sheet = Sheet.from(step?.sheet ?: JSONObject().put("name", ""))

    /** One sheet for the whole flow; its places read the question in view. */
    private fun redraw(newQuestion: Boolean = false) {
        updateButtons()
        val s = step ?: return
        val level = s.summary.lastOrNull { LEVEL_LINE.matches(it) }
        onStage(listOfNotNull(level, s.question?.let { it.stage ?: it.title } ?: "Confirm").joinToString(": "))
        val screen = sheetView ?: SheetScreen(ctx, onError, sheet(), slots = slots()).also {
            sheetView = it
            body.removeAllViews()
            body.addView(it.view, FrameLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.MATCH_PARENT))
        }
        screen.showPreview(sheet(), fromTop = newQuestion)
    }

    private fun slots(): SheetSlots = SheetSlots(
        attributes = { if (question()?.attributes?.isNotEmpty() == true) attributePanel(question()!!) else null },
        side = "Level up" to { sidePanel() },
        lower = { if (isSkills()) null else Ui.vertical(ctx).also { details(it) } },
        skills = "Skills" to { skillPanel() },
        abilities = "Description" to { Ui.vertical(ctx).also { details(it) } },
    )

    private fun question(): LevelUpQuestion? = step?.question

    /** A question that picks Skills: drawn in the Skills and Abilities places. */
    private fun isSkills(): Boolean {
        val q = question() ?: return false
        return q.kind == "many" && q.options.any { it.group in RATES }
    }

    /** What the levels are so far, then the question, or the list to pick from. */
    private fun sidePanel(): View {
        val col = Ui.vertical(ctx)
        val s = step ?: return col
        for (line in s.summary) {
            val header = LEVEL_LINE.matches(line)
            col.addView(Ui.text(ctx, line, if (header) 16f else 14f, if (header) Ui.GOLD else Ui.TEXT_DIM, bold = header),
                Ui.matchWidth(Ui.dp(ctx, if (header) 10 else 2)))
        }
        (notice ?: s.error)?.let { col.addView(Ui.text(ctx, it, 14f, Ui.AMBER, bold = true), Ui.matchWidth(Ui.dp(ctx, 10))) }
        val q = s.question
        if (q == null) {
            col.addView(Ui.text(ctx, "Ready to level up.", 16f, Ui.TEXT, bold = true), Ui.matchWidth(Ui.dp(ctx, 14)))
            return col
        }
        col.addView(Ui.text(ctx, q.title, 17f, Ui.TEXT, bold = true), Ui.matchWidth(Ui.dp(ctx, 14)))
        when {
            q.kind == "text" -> col.addView(textInput(), Ui.matchWidth(Ui.dp(ctx, 6)))
            isSkills() -> col.addView(Ui.text(ctx, "${ticked.size} of ${q.count}", 14f, Ui.TEXT_DIM), Ui.matchWidth(Ui.dp(ctx, 4)))
            q.attributes.isNotEmpty() -> col.addView(Ui.text(ctx, "Tap an attribute.", 14f, Ui.TEXT_DIM), Ui.matchWidth(Ui.dp(ctx, 4)))
            q.kind == "many" -> col.addView(optionList(q, many = true), Ui.matchWidth(Ui.dp(ctx, 6)))
            else -> col.addView(optionList(q, many = false), Ui.matchWidth(Ui.dp(ctx, 6)))
        }
        return col
    }

    private fun textInput(): View = EditText(ctx).apply {
        setSingleLine()
        filters = arrayOf<InputFilter>(InputFilter.LengthFilter(40))
        setTextColor(Ui.TEXT)
        setText(typed)
        setSelection(typed.length)
        addTextChangedListener(object : android.text.TextWatcher {
            override fun beforeTextChanged(s: CharSequence?, a: Int, b: Int, c: Int) {}
            override fun onTextChanged(s: CharSequence?, a: Int, b: Int, c: Int) {}
            override fun afterTextChanged(s: android.text.Editable?) {
                typed = s?.toString() ?: ""
                updateButtons()
            }
        })
    }

    /** The options by group. A Class the character has is bold, with its levels. */
    private fun optionList(q: LevelUpQuestion, many: Boolean): View {
        val list = Ui.card(ctx).apply { setPadding(0, Ui.dp(ctx, 4), 0, Ui.dp(ctx, 4)) }
        var group: String? = null
        for (o in q.options) {
            if (o.group != null && o.group != group) list.addView(groupHeader(o.group))
            group = o.group
            val on = if (many) o.value in ticked else o.value == focus
            val label = if (many) "${if (on) "☑" else "☐"}  ${o.label}" else o.label
            val row = Ui.text(ctx, label, 16f, if (on) Ui.GOLD else Ui.TEXT, bold = on || o.held != null).apply {
                setPadding(Ui.dp(ctx, 12), Ui.dp(ctx, 11), Ui.dp(ctx, 12), Ui.dp(ctx, 11))
                if (on) background = Ui.rounded(Ui.SURFACE_HI, 0f)
            }
            Ui.makeTappable(row, ctx) { pick(q, o, many) }
            list.addView(row, Ui.matchWidth())
        }
        return list
    }

    private fun pick(q: LevelUpQuestion, o: LevelUpOption, many: Boolean) {
        if (many) {
            if (o.value in ticked) ticked.remove(o.value) else if (ticked.size < q.count) ticked.add(o.value)
            focus = o.value
        } else focus = o.value
        redraw()
    }

    private fun groupHeader(s: String): TextView =
        Ui.text(ctx, s.uppercase(), 12f, Ui.TEXT_FAINT, bold = true).apply {
            setPadding(Ui.dp(ctx, 12), Ui.dp(ctx, 10), 0, Ui.dp(ctx, 2))
        }

    /**
     * "+2 Attribute": each attribute as it was, the Tier's rise in green, the
     * picks so far on this Tier-Up, and the one picked now. A tap picks it.
     */
    private fun attributePanel(q: LevelUpQuestion): View {
        val panel = Ui.card(ctx)
        val gain = q.options.associate { it.value to it.label }
        for (a in q.attributes) {
            val on = a.key == focus
            val add = if (on) bonusOf(gain[a.key], a) else 0
            val line = Ui.horizontal(ctx).apply {
                setPadding(Ui.dp(ctx, 4), Ui.dp(ctx, 8), Ui.dp(ctx, 4), Ui.dp(ctx, 8))
                if (on) background = Ui.rounded(Ui.SURFACE_HI, Ui.dpf(ctx, 6f), Ui.GOLD, Ui.dp(ctx, 1))
            }
            line.addView(Ui.text(ctx, a.key.uppercase(), 15f, if (on) Ui.GOLD else Ui.TEXT, bold = true),
                LinearLayout.LayoutParams(Ui.dp(ctx, 44), ViewGroup.LayoutParams.WRAP_CONTENT))
            line.addView(Ui.text(ctx, (a.was + a.tier + a.chosen + add).toString(), 16f, Ui.TEXT, bold = true).apply { gravity = Gravity.CENTER },
                LinearLayout.LayoutParams(Ui.dp(ctx, 36), ViewGroup.LayoutParams.WRAP_CONTENT))
            val math = SpannableStringBuilder("(${a.was}")
            for ((n, what) in listOf(a.tier to "Tier", a.chosen + add to "Chosen")) {
                if (n == 0) continue
                out(math, " ${Ui.signed(n)} $what", CreationScreen.BONUS)
            }
            math.append(")")
            line.addView(Ui.text(ctx, math, 13f, Ui.TEXT_FAINT).apply { setPadding(Ui.dp(ctx, 6), 0, 0, 0) }, Ui.weighted())
            Ui.makeTappable(line, ctx) { focus = a.key; redraw() }
            panel.addView(line, Ui.matchWidth())
        }
        return panel
    }

    /** The gain an option names ("Charisma +1": a second pick on one Tier-Up), else the full amount. */
    private fun bonusOf(label: String?, a: com.dividetask.crimsonsteel.data.LevelUpAttribute): Int {
        val n = label?.let { Regex("\\+(\\d+)$").find(it)?.groupValues?.get(1)?.toIntOrNull() }
        return n ?: (BONUS_TITLE.find(question()?.title ?: "")?.groupValues?.get(1)?.toIntOrNull() ?: 0)
    }

    private fun out(b: SpannableStringBuilder, s: String, color: Int) {
        val start = b.length
        b.append(s)
        b.setSpan(ForegroundColorSpan(color), start, b.length, 0)
    }

    /** The Skills to tick, by rate, in the Skills place. */
    private fun skillPanel(): View {
        val q = question() ?: return Ui.vertical(ctx)
        if (!isSkills()) return Ui.vertical(ctx)
        return optionList(q, many = true)
    }

    // --- Below the question: what the option in view is ---------------------------

    private fun details(col: LinearLayout) {
        val q = question() ?: return
        val key = focus ?: return
        val o = q.options.find { it.value == key }
        when {
            q.attributes.isNotEmpty() -> return
            isSkills() -> skillText(col, key, o?.label ?: key)
            q.title == CLASS_QUESTION -> classDetails(col, key)
            q.title.endsWith(" Archetype") -> archetypeDetails(col, key)
            o != null && o.detail != null -> card(col, o.label, o.detail)
        }
    }

    private fun card(col: LinearLayout, title: String, text: String?): LinearLayout {
        val card = Ui.card(ctx)
        card.addView(Ui.text(ctx, title, 18f, Ui.TEXT, bold = true))
        if (!text.isNullOrBlank()) card.addView(Ui.text(ctx, text, 15f, Ui.TEXT_DIM), Ui.matchWidth(Ui.dp(ctx, 6)))
        col.addView(card, Ui.matchWidth(Ui.dp(ctx, 12)))
        return card
    }

    private fun skillText(col: LinearLayout, key: String, label: String) {
        val skills = catalog?.optJSONObject("skills")
        val entry = skills?.optJSONObject(key)
            ?: skills?.keys()?.asSequence()?.firstOrNull { it.endsWith("_") && key.startsWith(it) }?.let { skills.optJSONObject(it) }
        card(col, label, entry?.optString("description"))
    }

    private fun classEntry(key: String): JSONObject? =
        catalog?.optJSONArray("classes")?.let { a -> (0 until a.length()).map { a.getJSONObject(it) } }?.find { it.optString("key") == key }

    /** The Class's summary and its Abilities by level, the next level's first. */
    private fun classDetails(col: LinearLayout, key: String) {
        val c = classEntry(key) ?: return
        val card = card(col, c.optString("label"), c.optString("summary"))
        val held = question()?.options?.find { it.value == key }?.held ?: 0
        features(card, c, held + 1)
        val archetypes = c.optJSONArray("archetypes")
        if (archetypes != null && archetypes.length() > 0) {
            val names = (0 until archetypes.length()).joinToString(", ") { archetypes.getJSONObject(it).optString("label") }
            card.addView(Ui.text(ctx, "Archetypes: $names", 13f, CreationScreen.HIGHLIGHT), Ui.matchWidth(Ui.dp(ctx, 10)))
        }
    }

    private fun archetypeDetails(col: LinearLayout, key: String) {
        val cls = catalog?.optJSONArray("classes") ?: return
        val a = (0 until cls.length()).asSequence().map { cls.getJSONObject(it) }
            .flatMap { c -> c.optJSONArray("archetypes")?.let { l -> (0 until l.length()).map { l.getJSONObject(it) } }.orEmpty() }
            .find { it.optString("key") == key } ?: return
        val card = card(col, a.optString("label"), a.optString("summary"))
        features(card, a, 0)
    }

    /** Abilities by level; [next] (the level being taken) is marked. */
    private fun features(card: LinearLayout, c: JSONObject, next: Int) {
        val levels = c.optJSONArray("features") ?: return
        for (i in 0 until levels.length()) {
            val lvl = levels.getJSONObject(i)
            val abilities = lvl.optJSONArray("abilities") ?: continue
            if (abilities.length() == 0) continue
            val n = lvl.optInt("level")
            val head = Ui.sectionHeader(ctx, if (n == next) "Level $n — this level" else "Level $n")
            if (n == next) head.setTextColor(Ui.GOLD)
            card.addView(head)
            for (j in 0 until abilities.length()) {
                val a = abilities.getJSONObject(j)
                card.addView(Ui.text(ctx, a.optString("name"), 15f, Ui.TEXT, bold = true), Ui.matchWidth(Ui.dp(ctx, 4)))
                a.optString("description").takeIf { it.isNotBlank() }?.let {
                    card.addView(Ui.text(ctx, it, 14f, Ui.TEXT_DIM), Ui.matchWidth(Ui.dp(ctx, 2)))
                }
            }
        }
    }

    private companion object {
        /** Between the values of a "many" answer (WizardAsking::SEPARATOR on the server). */
        const val SEPARATOR = ";"
        const val CLASS_QUESTION = "Which Class gains the level?"
        val RATES = setOf("Aligned", "Unaligned", "Opposed", "Trained now")
        val LEVEL_LINE = Regex("Level \\d+")
        val BONUS_TITLE = Regex("Attribute \\+(\\d+)")
    }
}
