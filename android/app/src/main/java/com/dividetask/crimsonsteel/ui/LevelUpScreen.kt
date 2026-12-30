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
                    private val onStage: (String) -> Unit = {},
                    /** Where the answers lead: the character's own levels, or a new character's (CreationScreen). */
                    private val source: (List<String>, (Result<LevelUpStep>) -> Unit) -> Unit = { a, done -> Session.levelUpStep(a, done) },
                    /** On a New Character step: nothing is taken here. */
                    private val embedded: Embedded? = null,
                    /** A Spot Check: one aspect, kept with [Confirm.take] in place of a level. */
                    private val confirm: Confirm? = null) {

    /** A Spot Check (spot_check.md): its final button's [label], how it is kept, and Back off its first question. */
    class Confirm(val label: String, val take: (List<String>, (Result<Unit>) -> Unit) -> Unit, val onLeave: () -> Unit)

    /**
     * The levels as one New Character step (player_creation.md → Levels): it
     * starts at [start], offers [remembered] answers again, hands its answers
     * on, and Back before the first question and Next after the last leave it.
     */
    class Embedded(val start: List<String>, val remembered: List<String>, val onAnswers: (List<String>) -> Unit,
                   val onBackFirst: () -> Unit, val onReady: () -> Unit)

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
    /** An "attributes" question's picks, an attribute once per pick. */
    private val attrPicks = mutableListOf<String>()
    /** Where the option list was scrolled to: it is drawn anew on every tap. */
    private var listY = 0
    /** A Skills question's picks, in the order trained, and their shown names. */
    private val skillTicks = mutableListOf<String>()
    private val skillNames = mutableMapOf<String, String>()
    private val skillPicker = SkillPicker(ctx, catalog = { catalog ?: JSONObject() },
        offered = { question()?.options?.map { it.value to (it.rate ?: "unaligned") }.orEmpty() },
        recommended = { recommendedSkills() }, required = { emptySet() }, trained = skillTicks, names = skillNames,
        getFocus = { focus }, setFocus = { focus = it }, changed = { skillsChanged() }, redraw = { redraw() },
        prowess = { key -> sheetSkill(step?.sheet, key)?.optInt("prowess_value") },
        dropped = { question()?.dropped.orEmpty() }, classKey = { question()?.classKey })
    private val spellPicker = SpellPicker(ctx, tierLevels = { catalog?.optJSONArray("tier_levels") },
        className = { question()?.classKey?.let { classEntry(it)?.optString("label") } }, redraw = { redraw() },
        icons = { catalog?.optJSONObject("spell_icons") }, schools = { catalog?.optJSONObject("spell_schools") },
        schoolTexts = { catalog?.optJSONObject("spell_school_text") },
        ritualSkills = { ritualSkills(step?.sheet) },
        ritualTier = { step?.sheet?.takeIf { it.has("tier") }?.optInt("tier") },
        castingSkill = { (question()?.archetype ?: question()?.classKey)?.let { catalog?.optJSONObject("casting_skills")?.optString(it) }?.ifEmpty { null } },
        spellTalents = { (question()?.archetype ?: question()?.classKey)?.let { catalog?.optJSONObject("spell_talents")?.optJSONObject(it) } })
    /** A "deity" question's picks: a deity, then its domains (the Spot Check). */
    private var deity: String? = null
    private val domains = mutableListOf<String>()
    private var deityFocus: String? = null
    private var deityY = 0
    private val deityPicker = DeityPicker(ctx, sel = { question()?.deitySel }, getDeity = { deity }, setDeity = { deity = it },
        domains = domains, getFocus = { deityFocus }, setFocus = { deityFocus = it }, changed = {}, redraw = { redraw() })
    /** The view in the body: the sheet, or the spell screen. */
    private var shown: View? = null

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
        back.setOnClickListener {
            val answers = step?.answers.orEmpty()
            when {
                confirm != null -> confirm.onLeave()
                answers.isNotEmpty() -> ask(answers.dropLast(1))
                else -> embedded?.onBackFirst?.invoke()
            }
        }
        next.setOnClickListener { goNext() }
        if (confirm != null) back.text = "Cancel"
        Session.creationCatalog { r -> r.onSuccess { catalog = it; redraw() } }
        ask(embedded?.start ?: emptyList())
    }

    // --- Talking to the server ----------------------------------------------------

    private fun ask(answers: List<String>) {
        if (busy) return
        setBusy(true)
        source(answers) { r ->
            setBusy(false)
            r.onSuccess { s ->
                step = s
                embedded?.onAnswers?.invoke(s.answers)
                notice = null
                val q = s.question
                focus = null
                ticked.clear()
                skillTicks.clear()
                skillNames.clear()
                attrPicks.clear()
                listY = 0
                typed = ""
                deity = null
                domains.clear()
                deityFocus = null
                deityY = 0
                q?.options?.filter { it.selected }?.forEach { ticked.add(it.value) }
                if (q?.kind == "one" && q.options.size == 1) focus = q.options.first().value
                // The answer given before (New Character), or a rebuilt character's old pick: ready to keep with Next.
                val hint = embedded?.remembered?.getOrNull(s.answers.size) ?: q?.suggested
                if (q != null && hint != null) {
                    val values = q.options.map { it.value }
                    when {
                        q.skills -> { ticked.clear(); hint.split(SEPARATOR).filter { offeredSkill(q, it) }.take(q.count).forEach { ticked.add(it) } }
                        q.kind == "many" -> { ticked.clear(); hint.split(SEPARATOR).filter { it in values }.take(q.count).forEach { ticked.add(it) } }
                        q.kind == "buy" -> { ticked.clear(); hint.split(SEPARATOR).filter { it in values }.forEach { ticked.add(it) } }
                        q.kind == "attributes" -> attrPicks += hint.split(SEPARATOR).filter { it in values }.take(q.count)
                        q.kind == "text" -> typed = hint
                        q.kind == "deity" -> hint.split(SEPARATOR).filter { it.isNotEmpty() }.let { parts ->
                            deity = parts.firstOrNull()
                            deityFocus = deity?.let { "deity:$it" }
                            domains += parts.drop(1).take(q.count)
                        }
                        else -> if (hint in values) focus = hint
                    }
                }
                if (q?.kind == "buy") q.options.filter { it.required }.forEach { ticked.add(it.value) }
                if (q?.skills == true) startSkills(q)
                redraw(newQuestion = true)
                if (q == null && confirm != null) confirmChanges(s)
            }.onFailure { fail(it) }
        }
    }

    /** A Spot Check's last answer given: what it changes, to keep or go back from. */
    private fun confirmChanges(s: LevelUpStep) {
        val c = confirm ?: return
        val lines = s.changes.orEmpty()
        val backOne = { if (s.answers.isNotEmpty()) ask(s.answers.dropLast(1)) }
        AlertDialog.Builder(ctx)
            .setTitle("${c.label}?")
            .setMessage(if (lines.isEmpty()) "No changes." else lines.joinToString("\n\n"))
            .setPositiveButton("Confirm") { _, _ ->
                setBusy(true)
                c.take(s.answers) { r ->
                    setBusy(false)
                    r.onSuccess { onDone() }.onFailure { fail(it) }
                }
            }
            .setNegativeButton("Back") { _, _ -> backOne() }
            .setOnCancelListener { backOne() }
            .showFit()
    }

    private fun take() {
        val s = step ?: return
        if (confirm != null) return confirmChanges(s)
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
            .showFit()
    }

    private fun fail(e: Throwable) {
        val msg = (e as? ApiException)?.error ?: return onError(e)
        // The DM lowered the level, or the levels were taken: the app goes on without this screen.
        if (msg == "no level to take" || msg == "nothing to confirm") return onDone()
        notice = msg
        redraw()
    }

    private fun setBusy(on: Boolean) {
        busy = on
        updateButtons()
    }

    private fun goNext() {
        val s = step ?: return
        val q = s.question ?: return if (embedded != null) embedded.onReady() else take()
        if (!ready()) return
        val answer = when {
            q.skills -> skillTicks.joinToString(SEPARATOR)
            q.kind == "many" -> q.options.filter { it.value in ticked }.joinToString(SEPARATOR) { it.value }
            q.kind == "buy" -> q.options.filter { it.value in ticked }.joinToString(SEPARATOR) { it.value }
            q.kind == "attributes" -> attrPicks.joinToString(SEPARATOR)
            q.kind == "text" -> typed.trim()
            q.kind == "deity" -> (listOfNotNull(deity) + domains).joinToString(SEPARATOR)
            else -> focus
        } ?: return
        ask(s.answers + answer)
    }

    private fun ready(): Boolean {
        val q = step?.question ?: return step != null
        return when {
            q.skills -> skillTicks.size == q.count
            q.kind == "many" -> ticked.size == q.count
            q.kind == "buy" -> pointsLeft(q) >= 0
            q.kind == "attributes" -> attrPicks.size == q.count
            q.kind == "text" -> typed.isNotBlank()
            q.kind == "deity" -> deityPicker.complete()
            else -> focus != null
        }
    }

    private fun updateButtons() {
        back.isEnabled = !busy && (step?.answers?.isNotEmpty() == true || embedded != null || confirm != null)
        val ok = ready()
        next.isEnabled = !busy && ok
        next.alpha = if (busy || ok) 1f else 0.4f
        next.text = when {
            confirm != null -> if (step?.question?.last != false) "Confirm" else "Next"
            step != null && step?.question == null && embedded == null -> "Level up"
            else -> "Next"
        }
    }

    // --- Drawing -------------------------------------------------------------------

    private fun sheet(): Sheet = Sheet.from(step?.sheet ?: JSONObject().put("name", ""))

    /** One sheet for the whole flow; its places read the question in view. */
    private fun redraw(newQuestion: Boolean = false) {
        updateButtons()
        val s = step ?: return
        val level = s.summary.lastOrNull { LEVEL_LINE.matches(it) }
        val stage = s.question?.let { it.stage ?: it.title } ?: if (embedded != null) "Levels" else confirm?.label ?: "Confirm"
        onStage(listOfNotNull(level, stage).joinToString(": "))
        val q = s.question
        if (q?.spells == true) return show(spellsView(q))
        if (q?.kind == "deity") return show(deityView())
        val screen = sheetView ?: SheetScreen(ctx, onError, sheet(), slots = slots()).also { sheetView = it }
        show(screen.view)
        screen.showPreview(sheet(), fromTop = newQuestion)
    }

    private fun show(v: View) {
        if (shown === v) return
        shown = v
        body.removeAllViews()
        body.addView(v, FrameLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.MATCH_PARENT))
    }

    private fun slots(): SheetSlots = SheetSlots(
        attributes = { if (question()?.attributes?.isNotEmpty() == true) attributePanel(question()!!) else null },
        side = (confirm?.label ?: "Level up") to { sidePanel() },
        lower = { if (isSkills()) skillPicker.description() else Ui.vertical(ctx).also { details(it) } },
        below = "Trained Skills" to { if (isSkills()) trainedSkills() else null },
        fitSide = { isSkills() },
    )

    private fun question(): LevelUpQuestion? = step?.question

    /** A question that trains Skills: the New Character Skills screen. */
    private fun isSkills(): Boolean = question()?.skills == true

    /** What the levels are so far, then the question, or the list to pick from. */
    private fun sidePanel(): View {
        val col = Ui.vertical(ctx)
        val s = step ?: return col
        val q = s.question
        // The recap of the levels shows only once every question is answered.
        if (q == null) for (line in s.summary) {
            val header = LEVEL_LINE.matches(line)
            col.addView(Ui.text(ctx, line, if (header) 16f else 14f, if (header) Ui.GOLD else Ui.TEXT_DIM, bold = header),
                Ui.matchWidth(Ui.dp(ctx, if (header) 10 else 2)))
        }
        (notice ?: s.error)?.let { col.addView(Ui.text(ctx, it, 14f, Ui.AMBER, bold = true), Ui.matchWidth(Ui.dp(ctx, 10))) }
        if (q == null) {
            col.addView(Ui.text(ctx, "Ready to level up.", 16f, Ui.TEXT, bold = true), Ui.matchWidth(Ui.dp(ctx, 14)))
            return col
        }
        col.addView(Ui.text(ctx, q.title, 17f, Ui.TEXT, bold = true), Ui.matchWidth(Ui.dp(ctx, if (col.childCount == 0) 0 else 14)))
        when {
            q.kind == "text" -> col.addView(textInput(), Ui.matchWidth(Ui.dp(ctx, 6)))
            isSkills() -> col.addView(skillPicker.listBox(), LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, 0, 1f)
                .apply { topMargin = Ui.dp(ctx, 6) })
            q.kind == "attributes" -> (q.count - attrPicks.size).let { left ->
                col.addView(Ui.text(ctx, "$left remaining", 15f, if (left == 0) Ui.TEXT_DIM else Ui.GOLD, bold = true), Ui.matchWidth(Ui.dp(ctx, 4)))
            }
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
        val card = Ui.card(ctx).apply { setPadding(0, 0, 0, 0) }
        val list = Ui.vertical(ctx).apply { setPadding(0, Ui.dp(ctx, 4), 0, Ui.dp(ctx, 4)) }
        val box = InnerScroll(ctx) { listY = it }.capTo(LIST_CAP).apply { addView(list) }
        box.post { box.scrollTo(0, listY) }
        card.addView(box, Ui.matchWidth())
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
        return card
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
     * Every pick of the Tier-Up at once: each attribute as it was, the Tier's
     * rise in green, then − / + for its picks, the first adding [LevelUpQuestion.bonus]
     * and each more [LevelUpQuestion.again].
     */
    private fun attributePanel(q: LevelUpQuestion): View {
        val panel = Ui.card(ctx)
        for (a in q.attributes) {
            val n = attrPicks.count { it == a.key }
            val add = if (n == 0) 0 else q.bonus + (n - 1) * q.again
            val line = Ui.horizontal(ctx).apply {
                gravity = Gravity.CENTER_VERTICAL
                setPadding(Ui.dp(ctx, 4), Ui.dp(ctx, 2), Ui.dp(ctx, 4), Ui.dp(ctx, 2))
                if (n > 0) background = Ui.rounded(Ui.SURFACE_HI, Ui.dpf(ctx, 6f), Ui.GOLD, Ui.dp(ctx, 1))
            }
            line.addView(Ui.text(ctx, a.key.uppercase(), 15f, if (n > 0) Ui.GOLD else Ui.TEXT, bold = true),
                LinearLayout.LayoutParams(Ui.dp(ctx, 44), ViewGroup.LayoutParams.WRAP_CONTENT))
            line.addView(stepButton("−", n > 0) { attrPicks.removeAt(attrPicks.lastIndexOf(a.key)); redraw() })
            line.addView(Ui.text(ctx, (a.was + a.tier + a.chosen + add).toString(), 16f, Ui.TEXT, bold = true).apply { gravity = Gravity.CENTER },
                LinearLayout.LayoutParams(Ui.dp(ctx, 36), ViewGroup.LayoutParams.WRAP_CONTENT))
            line.addView(stepButton("+", attrPicks.size < q.count) { attrPicks += a.key; redraw() })
            val math = SpannableStringBuilder("(${a.was}")
            for ((v, what) in listOf(a.tier to "Tier", a.chosen + add to "Chosen")) {
                if (v == 0) continue
                out(math, " ${Ui.signed(v)} $what", CreationScreen.BONUS)
            }
            math.append(")")
            line.addView(Ui.text(ctx, math, 13f, Ui.TEXT_FAINT).apply { setPadding(Ui.dp(ctx, 6), 0, 0, 0) }, Ui.weighted())
            panel.addView(line, Ui.matchWidth())
        }
        return panel
    }

    private fun stepButton(label: String, enabled: Boolean, onTap: () -> Unit): View =
        Ui.text(ctx, label, 20f, if (enabled) Ui.GOLD else Ui.TEXT_FAINT, bold = true).apply {
            gravity = Gravity.CENTER
            layoutParams = LinearLayout.LayoutParams(Ui.dp(ctx, 40), Ui.dp(ctx, 40))
            if (enabled) Ui.makeTappable(this, ctx, onTap)
        }

    private fun out(b: SpannableStringBuilder, s: String, color: Int) {
        val start = b.length
        b.append(s)
        b.setSpan(ForegroundColorSpan(color), start, b.length, 0)
    }

    // --- Skills: the New Character Skills screen ----------------------------------

    /** An offered Skill, or an instance of an offered Set Skill (lore_history). */
    private fun offeredSkill(q: LevelUpQuestion, key: String): Boolean =
        q.options.any { it.value == key || (it.set && key.startsWith(it.value) && key.length > it.value.length) }

    /** The picks so far (ticked to start with, or given before) become the trained list, each with its name. */
    private fun startSkills(q: LevelUpQuestion) {
        for (key in ticked) {
            skillTicks += key
            val fam = skillPicker.setFamily(key)
            if (fam == key) continue
            val subject = skillPicker.skillObj(fam)?.optJSONArray("subjects").objs().find { it.optString("key") == key }
            val famLabel = skillPicker.skillObj(fam)?.optString("label") ?: fam
            skillNames[key] = subject?.optString("label")
                ?: "$famLabel (${key.removePrefix(fam).split('_').joinToString(" ") { w -> w.replaceFirstChar { it.uppercase() } }})"
        }
        ticked.clear()
        focus = skillTicks.firstOrNull() ?: q.options.firstOrNull()?.value
    }

    /** No more than the question's count: a pick past it is undone. */
    private fun skillsChanged() {
        val q = question() ?: return
        while (skillTicks.size > q.count) skillNames.remove(skillTicks.removeAt(skillTicks.lastIndex))
        redraw()
    }

    private fun recommendedSkills(): Map<String, String?> {
        val q = question() ?: return emptyMap()
        val scores = sheet().attributes.associate { it.key to it.score }
        val offered = q.options.map { it.value }.toSet()
        return SkillPicker.recommend(catalog ?: return emptyMap(), q.classKey?.let { classEntry(it) }, scores, q.archetype)
            .filterKeys { it in offered || skillPicker.setFamily(it) in offered }
    }

    private fun trainedSkills(): View {
        val q = question() ?: return Ui.vertical(ctx)
        val left = q.count - skillTicks.size
        return skillPicker.trainedCard(Ui.text(ctx, "$left Remaining", 15f, if (left == 0) Ui.TEXT_DIM else Ui.GOLD, bold = true))
    }

    // --- Spells: the New Character spell screen ------------------------------------

    private fun pointsLeft(q: LevelUpQuestion): Int = q.points - q.options.filter { it.value in ticked }.sumOf { it.cost ?: 0 }

    /**
     * The spell screen (SpellPicker.groups). A "buy" lists each series' versions:
     * a Spontaneous Caster picks one at a time, a Prepared Caster a version with
     * its lower ones (see [buy]). A Bloodrager ticks versions the same way, as
     * many as asked. Otherwise an option is a whole group: a Divine Caster's
     * series, every version shown, any of them picking it.
     */
    private fun spellsView(q: LevelUpQuestion): View {
        val head = mutableListOf<View>()
        (notice ?: step?.error)?.let { head += Ui.text(ctx, it, 14f, Ui.AMBER, bold = true) }
        head += Ui.text(ctx, q.title, 17f, Ui.TEXT, bold = true)
        val one = q.kind == "one"
        when {
            q.kind == "buy" -> pointsLeft(q).let { left -> head += spellPicker.counter("$left of ${q.points} points remaining", left) }
            !one -> head += spellPicker.counter("${q.count - ticked.size} of ${q.count} remaining", q.count - ticked.size)
        }
        val counted = q.kind == "many" && q.options.any { it.series != null }
        val groups = if (q.kind == "buy" || counted) {
            (q.options + q.later).groupBy { it.series ?: it.label }.map { (series, opts) ->
                val list = opts.map { o ->
                    val on = o.value in ticked && o.unlockLevel == null
                    val detail = listOfNotNull(
                        "Required".takeIf { o.required },
                        o.cost?.let { "$it point" + if (it == 1) "" else "s" },
                        o.replaces?.let { "in place of $it" },
                    ).joinToString(" · ")
                    SpellPicker.Spell(o.label, o.tier, detail, on,
                        enabled = o.unlockLevel == null && (!counted || on || confirm != null || ticked.size < q.count), unlock = o.unlockLevel) {
                        when {
                            !counted -> buy(q, o)
                            on -> ticked.remove(o.value)
                            else -> ticked.add(o.value)
                        }
                        redraw()
                    }
                }
                SpellPicker.Group(series, series, opts.mapNotNull { it.tier }.minOrNull(), list.any { it.on }, spells = list,
                    unlock = opts.mapNotNull { it.unlockLevel }.minOrNull()?.takeIf { opts.all { o -> o.unlockLevel != null } })
            }.sortedBy { it.tier ?: 0 }
        } else {
            q.options.map { o ->
                val on = if (one) o.value == focus else o.value in ticked
                SpellPicker.Group(o.value, o.label, o.tier, on, on = on, enabled = on || one || confirm != null || ticked.size < q.count) {
                    when {
                        one -> focus = o.value
                        on -> ticked.remove(o.value)
                        else -> ticked.add(o.value)
                    }
                    redraw()
                }
            } + q.later.map { o ->
                SpellPicker.Group(o.value, o.label, o.tier, false, enabled = false, unlock = o.unlockLevel)
            }
        }
        return spellPicker.groups(head, groups, atLevel = q.classLevel)
    }

    /** The deity and its domains on one screen, as on New Character. */
    private fun deityView(): View {
        val page = Ui.vertical(ctx, 12).apply { setPadding(paddingLeft, paddingTop, paddingRight, Ui.dp(ctx, 66)) }
        (notice ?: step?.error)?.let { page.addView(Ui.text(ctx, it, 14f, Ui.AMBER, bold = true), Ui.matchWidth()) }
        val picks = Ui.vertical(ctx).also { deityPicker.picks(it) }
        val top = InnerScroll(ctx) { deityY = it }.apply { addView(picks) }
        top.post { top.scrollTo(0, deityY) }
        page.addView(top, LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, 0, 1.4f))
        val detail = Ui.vertical(ctx).also { deityPicker.detail(it) }
        page.addView(InnerScroll(ctx) {}.apply { addView(detail) },
            LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, 0, 1f).apply { topMargin = Ui.dp(ctx, 8) })
        return page
    }

    /**
     * Ticks or unticks a buy. A version is bought once, and a version is
     * replaced once. Where buying takes the lower versions first (Arcane
     * Study), ticking a version ticks the lower ones of its series, and
     * unticking it unticks the higher ones.
     */
    private fun buy(q: LevelUpQuestion, o: LevelUpOption) {
        val sameSeries = q.options.filter { o.series != null && it.series == o.series }
        if (o.value in ticked) {
            if (o.required) return
            ticked.remove(o.value)
            if (q.lowerFirst) sameSeries.filter { (it.tier ?: 0) > (o.tier ?: 0) }.forEach { ticked.remove(it.value) }
            return
        }
        fun take(x: LevelUpOption) {
            q.options.filter { it.value != x.value && (it.label == x.label || (x.replaces != null && it.replaces == x.replaces)) }
                .forEach { ticked.remove(it.value) }
            ticked.add(x.value)
        }
        if (q.lowerFirst) {
            sameSeries.filter { (it.tier ?: 0) < (o.tier ?: 0) && it.replaces == null }
                .filter { lower -> q.options.none { it.value in ticked && it.label == lower.label } }
                .forEach { take(it) }
        }
        take(o)
    }

    // --- Below the question: what the option in view is ---------------------------

    private fun details(col: LinearLayout) {
        val q = question() ?: return
        val key = focus ?: return
        val o = q.options.find { it.value == key }
        when {
            q.attributes.isNotEmpty() -> return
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

    private fun classEntry(key: String): JSONObject? =
        catalog?.optJSONArray("classes")?.let { a -> (0 until a.length()).map { a.getJSONObject(it) } }?.find { it.optString("key") == key }

    /** The Class's summary and its Abilities: a Class it has shows only the level being taken. */
    private fun classDetails(col: LinearLayout, key: String) {
        val c = classEntry(key) ?: return
        val card = card(col, c.optString("label"), c.optString("summary"))
        val held = question()?.options?.find { it.value == key }?.held ?: 0
        features(card, c, held + 1, only = held > 0)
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

    /** Abilities by level; [next] (the level being taken) is marked, and with [only] the rest are left out. */
    private fun features(card: LinearLayout, c: JSONObject, next: Int, only: Boolean = false) {
        val levels = c.optJSONArray("features") ?: return
        for (i in 0 until levels.length()) {
            val lvl = levels.getJSONObject(i)
            val abilities = lvl.optJSONArray("abilities") ?: continue
            if (abilities.length() == 0) continue
            val n = lvl.optInt("level")
            if (only && n != next) continue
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
        /** The most of the screen an option list may take before it scrolls. */
        const val LIST_CAP = 0.45f
        val LEVEL_LINE = Regex("Level \\d+")
    }
}
