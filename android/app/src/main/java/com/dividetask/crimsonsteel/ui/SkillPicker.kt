package com.dividetask.crimsonsteel.ui

import android.app.AlertDialog
import android.content.Context
import android.graphics.Typeface
import android.text.InputFilter
import android.text.SpannableStringBuilder
import android.text.style.AbsoluteSizeSpan
import android.text.style.ForegroundColorSpan
import android.text.style.StyleSpan
import android.view.Gravity
import android.view.View
import android.view.ViewGroup
import android.widget.EditText
import android.widget.LinearLayout
import org.json.JSONObject

/**
 * The Skills screen's parts, for New Character and for every level-up that
 * trains Skills (docs/project/player_creation.md → Skills): the Skills to
 * train, Recommended then All, in a box that scrolls on its own; the trained
 * Skills; and the description of the Skill in view.
 */
class SkillPicker(
    private val ctx: Context,
    private val catalog: () -> JSONObject,
    /** Each Skill offered, in order, with its rate for the Class; a Set Skill by its own key (lore_). */
    private val offered: () -> List<Pair<String, String>>,
    /** Each recommended Skill, with the Archetypes it is recommended for ("Arcane Trickster") when it is theirs alone. */
    private val recommended: () -> Map<String, String?>,
    private val required: () -> Set<String>,
    val trained: MutableList<String>,
    val names: MutableMap<String, String>,
    private val getFocus: () -> String?,
    private val setFocus: (String) -> Unit,
    /** A Skill was trained or untrained. */
    private val changed: () -> Unit,
    /** Only the Skill in view changed. */
    private val redraw: () -> Unit,
    private val locked: (String) -> Boolean = { false },
    /** The Prowess math after a trained Skill: "4 (1 + 3)". */
    private val math: (String) -> String = { "" },
    /** A Skill's Prowess as the sheet has it, if it does. */
    private val prowess: (String) -> Int? = { null },
    /** Versatile Performance: the trained Skills its Perform covers, no longer needed. */
    private val dropped: () -> List<String> = { emptyList() },
    /** The Class picking the Skills (an Archetype by its parent): its advice, and a Bard's Perform details. */
    private val classKey: () -> String? = { null },
    /** A Set Skill's subject with a rate of its own for the Class (Lore: Religion), else null. */
    private val subjectRate: (String) -> String? = { null },
) {
    /** Where the list was scrolled to: it is drawn anew on every tap. */
    private var listY = 0

    private val skills: JSONObject? get() = catalog().optJSONObject("skills")

    fun skillObj(key: String): JSONObject? = skills?.optJSONObject(key)

    /** The Set Skill (`lore_`) an instance belongs to, or the key itself. */
    fun setFamily(key: String): String =
        skills.keyList().find { it.endsWith("_") && key.startsWith(it) && key.length > it.length } ?: key

    fun rate(key: String): String =
        offered().find { it.first == key }?.second ?: subjectRate(key)
            ?: offered().find { it.first == setFamily(key) }?.second ?: "unaligned"

    /** The Skill whose description shows: the one tapped last, else the first trained. */
    fun focused(): String? = getFocus() ?: trained.firstOrNull()

    /** "Lore (History)", or the plain Skill's label. */
    fun label(key: String): String = names[key]
        ?: skillObj(setFamily(key))?.optJSONArray("subjects").objs().find { it.optString("key") == key }?.optString("label")
        ?: skillObj(key)?.optString("label") ?: key

    // --- The list ----------------------------------------------------------------

    /** Every Skill list is A–Z by its shown name; a Set Skill ("Lore (…)") by its own. */
    fun alphabetical(keys: List<String>): List<String> =
        keys.sortedBy { (if (it.endsWith("_")) skillObj(it)?.optString("label") ?: it else label(it)).lowercase() }

    /** Recommended, then All, in one box that scrolls on its own and keeps its place. */
    fun listBox(): View {
        val col = Ui.vertical(ctx).apply { setPadding(0, Ui.dp(ctx, 4), 0, Ui.dp(ctx, 4)) }
        val drop = dropped()
        if (drop.isNotEmpty()) {
            col.addView(listHeader("Recommended Dropped Skills"))
            alphabetical(drop).forEach { col.addView(row(it, inRecommended = false), Ui.matchWidth()) }
        }
        // A trained Skill leaves Recommended and comes back once untrained; a Set Skill stays, for another subject.
        val rec = recommended().filterKeys { it.endsWith("_") || it !in trained }
        if (rec.isNotEmpty()) {
            col.addView(listHeader("Recommended"))
            alphabetical(rec.keys.toList()).forEach { col.addView(row(it, inRecommended = true, tag = rec[it]), Ui.matchWidth()) }
        }
        if (rec.isNotEmpty() || drop.isNotEmpty()) col.addView(listHeader("All"))
        alphabetical(offered().map { it.first }).forEach { col.addView(row(it, inRecommended = false), Ui.matchWidth()) }
        val box = InnerScroll(ctx) { listY = it }.apply { addView(col) }
        box.post { box.scrollTo(0, listY) }
        return Ui.card(ctx).apply {
            setPadding(0, 0, 0, 0)
            addView(box, LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.MATCH_PARENT))
        }
    }

    private fun listHeader(s: String): View = Ui.text(ctx, s.uppercase(), 12f, Ui.TEXT_FAINT, bold = true).apply {
        setPadding(Ui.dp(ctx, 10), Ui.dp(ctx, 8), Ui.dp(ctx, 10), Ui.dp(ctx, 2))
    }

    /** A Set Skill opens its list ("Lore (any)", "Lore (…)"); the rest train like any other. */
    private fun row(key: String, inRecommended: Boolean, tag: String? = null): View {
        val req = key in required()
        val group = rate(key)
        if (key.endsWith("_")) {
            val label = skillObj(key)?.optString("label") ?: key
            val taken = trained.any { setFamily(it) == key }
            val shown = (if (inRecommended) "$label (${if (req) "required" else "any"})" else "$label (…)") + (tag?.let { " ($it)" } ?: "")
            return skillRow(key, shown, group, taken) { askInstance(key, label) }
        }
        val on = key in trained
        val shown = label(key) + (if (inRecommended && req) " (required)" else "") + (tag?.let { " ($it)" } ?: "")
        return skillRow(key, shown, group, on, locked = on && locked(key)) {
            if (on) untrain(key) else {
                if (key != setFamily(key)) names[key] = label(key)
                train(key)
            }
        }
    }

    /** A Skill: the toggle trains it, the name shows its description. */
    private fun skillRow(key: String, label: CharSequence, group: String, trainedNow: Boolean, locked: Boolean = false,
                         onToggle: () -> Unit): View {
        val row = Ui.horizontal(ctx).apply { setPadding(Ui.dp(ctx, 6), 0, Ui.dp(ctx, 8), 0) }
        val box = Ui.text(ctx, if (trainedNow) "◉" else "○", 20f,
            if (locked) Ui.TEXT_DIM else if (trainedNow) Ui.GOLD else Ui.TEXT_FAINT).apply {
            gravity = Gravity.CENTER
            contentDescription = if (locked) "Required" else if (trainedNow) "Trained" else "Untrained"
        }
        if (!locked) Ui.makeTappable(box, ctx, onToggle)
        row.addView(box, LinearLayout.LayoutParams(Ui.dp(ctx, 40), Ui.dp(ctx, 40)))
        val name = Ui.text(ctx, label, if (group == "opposed") 13.5f else 15f, CreationScreen.SKILL_COLORS.getValue(colorKey(group)),
            bold = group == "aligned").apply {
            setPadding(Ui.dp(ctx, 4), Ui.dp(ctx, 9), Ui.dp(ctx, 4), Ui.dp(ctx, 9))
            if (getFocus() == key) background = Ui.rounded(Ui.SURFACE_HI, Ui.dpf(ctx, 6f))
        }
        Ui.makeTappable(name, ctx) { setFocus(key); redraw() }
        row.addView(name, Ui.weighted())
        return row
    }

    private fun colorKey(group: String) = if (group in CreationScreen.SKILL_COLORS) group else "unaligned"

    // --- Trained ----------------------------------------------------------------------

    /** [header] ("5 Remaining …"), each trained Skill, then [pending] rows (a required "choose one"). */
    fun trainedCard(header: View, pending: List<View> = emptyList()): View {
        val card = Ui.card(ctx).apply { setPadding(Ui.dp(ctx, 12), Ui.dp(ctx, 8), Ui.dp(ctx, 8), Ui.dp(ctx, 4)) }
        card.addView(header)
        for (key in alphabetical(trained.toList())) {
            card.addView(trainedRow(key, label(key), math(key), trainedNow = true, locked = locked(key)) { untrain(key) })
        }
        pending.forEach { card.addView(it) }
        return card
    }

    /** A sheet Skills line: A / U / O, the name (shows its description), the Prowess math, and the toggle. */
    fun trainedRow(key: String, label: String, math: String, trainedNow: Boolean, locked: Boolean, onToggle: () -> Unit): View {
        val group = colorKey(rate(key))
        val row = Ui.horizontal(ctx)
        row.addView(Ui.text(ctx, group.take(1).uppercase(), 13f, CreationScreen.RATE_COLORS.getValue(group), bold = true),
            LinearLayout.LayoutParams(Ui.dp(ctx, 18), ViewGroup.LayoutParams.WRAP_CONTENT))
        val name = Ui.text(ctx, label, 15f, Ui.TEXT).apply {
            setPadding(0, Ui.dp(ctx, 7), 0, Ui.dp(ctx, 7))
            if (focused() == key) setTypeface(typeface, Typeface.BOLD)
        }
        Ui.makeTappable(name, ctx) { setFocus(key); redraw() }
        row.addView(name, Ui.weighted())
        // "4", a gap, then "(1 + 3)".
        val (prowess, parts) = math.split(" ", limit = 2).let { it[0] to it.getOrElse(1) { "" } }
        row.addView(Ui.text(ctx, prowess, 15f, Ui.TEXT, bold = true))
        if (parts.isNotEmpty()) row.addView(Ui.text(ctx, parts, 14f, Ui.TEXT_DIM).apply { setPadding(Ui.dp(ctx, 28), 0, 0, 0) })
        val box = Ui.text(ctx, if (trainedNow) "◉" else "○", 20f, if (locked) Ui.TEXT_DIM else if (trainedNow) Ui.GOLD else Ui.TEXT_FAINT).apply {
            gravity = Gravity.CENTER
            contentDescription = if (locked) "Required" else if (trainedNow) "Trained" else "Untrained"
        }
        if (!locked) Ui.makeTappable(box, ctx, onToggle)
        row.addView(box, LinearLayout.LayoutParams(Ui.dp(ctx, 36), Ui.dp(ctx, 36)))
        return row
    }

    // --- Description --------------------------------------------------------------------

    /** The Skill's name, Attribute, category with its text, then "Description" and its text. */
    fun description(): View {
        val advice = classKey()?.let { catalog().optJSONObject("skill_advice")?.optString(it) }?.takeIf { it.isNotBlank() }
            ?: return skillCard()
        val col = Ui.vertical(ctx)
        col.addView(Ui.card(ctx).apply { addView(Ui.text(ctx, advice, 14f, CreationScreen.HIGHLIGHT)) }, Ui.matchWidth())
        col.addView(skillCard(), Ui.matchWidth(Ui.dp(ctx, 8)))
        return col
    }

    private fun skillCard(): View {
        val card = Ui.card(ctx)
        val focus = focused() ?: return card
        val s = skillObj(setFamily(focus)) ?: return card
        val subject = s.optJSONArray("subjects").objs().find { it.optString("key") == focus }
        val group = colorKey(rate(focus))
        card.addView(Ui.text(ctx, subject?.optString("label") ?: names[focus] ?: s.optString("label"), 20f, Ui.TEXT, bold = true))
        val attr = s.optString("attribute")
        catalog().optJSONArray("attributes").objs().find { it.optString("key") == attr }?.let {
            card.addView(Ui.text(ctx, it.optString("label"), 16f, CreationScreen.HIGHLIGHT, bold = true), Ui.matchWidth(Ui.dp(ctx, 2)))
        }
        val category = catalog().optJSONObject("skill_category_text")?.optString(group) ?: ""
        card.addView(Ui.text(ctx, headed("${group.replaceFirstChar { it.uppercase() }} Skill", category,
            CreationScreen.RATE_COLORS.getValue(group)), 14f, Ui.TEXT_DIM), Ui.matchWidth(Ui.dp(ctx, 4)))
        prowessLine(focus, group, attr)?.let { card.addView(Ui.text(ctx, it, 14f, Ui.TEXT_DIM), Ui.matchWidth(Ui.dp(ctx, 6))) }
        val text = listOfNotNull(s.optString("description").takeIf { it.isNotBlank() },
            subject?.optString("description")?.takeIf { it.isNotBlank() }).joinToString("\n\n")
        if (text.isNotEmpty()) card.addView(Ui.text(ctx, headed("Description", text, CreationScreen.RATE_COLORS.getValue(group)), 14f, Ui.TEXT_DIM),
            Ui.matchWidth(Ui.dp(ctx, 8)))
        performDetails(card, focus, CreationScreen.SKILL_COLORS.getValue(group))
        return card
    }

    /** A Bard's Perform type: the Skills Versatile Performance lets it stand in for, and its own spells. */
    private fun performDetails(card: LinearLayout, key: String, color: Int) {
        if (classKey() != "bard") return
        val d = catalog().optJSONObject("perform_details")?.optJSONObject(key) ?: return
        d.optJSONArray("versatile").strs().takeIf { it.isNotEmpty() }?.let {
            card.addView(Ui.text(ctx, headed("Versatile Performance", it.joinToString(", "), color), 14f, Ui.TEXT_DIM),
                Ui.matchWidth(Ui.dp(ctx, 8)))
        }
        val spells = d.optJSONArray("spells").objs()
        if (spells.isEmpty()) return
        card.addView(Ui.text(ctx, headed("Spells", "", color), 14f, Ui.TEXT_DIM), Ui.matchWidth(Ui.dp(ctx, 8)))
        for (sp in spells) {
            val line = SpannableStringBuilder(sp.optString("name"))
            line.setSpan(StyleSpan(Typeface.BOLD), 0, line.length, 0)
            sp.optString("description").takeIf { it.isNotBlank() }?.let { line.append(" — ").append(it) }
            card.addView(Ui.text(ctx, line, 14f, Ui.TEXT_DIM), Ui.matchWidth(Ui.dp(ctx, 4)))
        }
    }

    /**
     * "Prowess 4   (5 × level / 3, rounded down) + ((Wisdom − 10) / 2, rounded
     * down)": the number from the sheet, the words from the server's formulas
     * (catalog → prowess), so a changed formula needs no change here.
     */
    private fun prowessLine(key: String, group: String, attr: String): CharSequence? {
        val words = catalog().optJSONObject("prowess") ?: return null
        val rate = words.optString(group).ifEmpty { return null }
        val attrName = catalog().optJSONArray("attributes").objs().find { it.optString("key") == attr }?.optString("label") ?: attr.uppercase()
        val formula = "$rate + " + words.optString("attribute").replace("{attribute}", attrName)
        val value = prowess(key)?.toString()?.let { "$it   " } ?: ""
        return headed("Prowess", value + formula, CreationScreen.RATE_COLORS.getValue(group))
    }

    /** [head] as a heading in [color], then [text] on the same line. */
    private fun headed(head: String, text: String, color: Int): CharSequence {
        val out = SpannableStringBuilder(head)
        out.setSpan(StyleSpan(Typeface.BOLD), 0, out.length, 0)
        out.setSpan(AbsoluteSizeSpan(16, true), 0, out.length, 0)
        out.setSpan(ForegroundColorSpan(color), 0, out.length, 0)
        return out.append("\t").append(text)
    }

    // --- Training ------------------------------------------------------------------------

    fun train(key: String) {
        trained.add(key)
        setFocus(key)
        changed()
    }

    fun untrain(key: String) {
        if (locked(key)) return
        trained.remove(key)
        names.remove(key)
        changed()
    }

    /** A Set Skill is trained for one subject: one of its own (Lore: History), or any (Craft: Pottery). */
    fun askInstance(family: String, label: String) {
        val subjects = skillObj(family)?.optJSONArray("subjects").objs().filter { it.optString("key") !in trained }
        if (subjects.isEmpty()) return askCustom(family, label)
        val shown = subjects.map { it.optString("label") } + "Custom…"
        AlertDialog.Builder(ctx)
            .setTitle(label)
            .setItems(shown.toTypedArray()) { _, i ->
                val sub = subjects.getOrNull(i) ?: return@setItems askCustom(family, label)
                names[sub.optString("key")] = sub.optString("label")
                train(sub.optString("key"))
            }
            .setNegativeButton("Cancel", null)
            .showFit()
    }

    private fun askCustom(family: String, label: String) {
        val input = EditText(ctx).apply {
            setSingleLine()
            filters = arrayOf<InputFilter>(InputFilter.LengthFilter(30))
        }
        AlertDialog.Builder(ctx)
            .setTitle(label)
            .setView(input)
            .setPositiveButton("Train") { _, _ ->
                val subject = input.text.toString().trim()
                val slug = subject.lowercase().replace(Regex("[^a-z0-9]+"), "_").trim('_')
                if (slug.isNotEmpty() && (family + slug) !in trained) {
                    names[family + slug] = "$label ($subject)"
                    train(family + slug)
                }
            }
            .setNegativeButton("Cancel", null)
            .showFit()
    }

    companion object {
        /**
         * The Class's recommended Skills and its required ones, plus every Skill of the
         * highest Attribute (a Set Skill once, as itself), less any recommended Skill of
         * the lowest that isn't required (character creation config → Recommended
         * Skills). Ties count; with every Attribute equal there is no highest or lowest.
         * An [archetype] adds its own list; with none yet, every Archetype's Skills the
         * Class doesn't already recommend come tagged with the Archetypes' names.
         */
        fun recommend(catalog: JSONObject, cls: JSONObject?, scores: Map<String, Int>, archetype: String? = null): Map<String, String?> {
            if (cls == null) return emptyMap()
            val skills = catalog.optJSONObject("skills")
            fun family(k: String) = skills.keyList().find { it.endsWith("_") && k.startsWith(it) && k.length > it.length } ?: k
            fun attr(k: String) = skills?.optJSONObject(family(k))?.optString("attribute")
            val req = cls.optJSONArray("required_skills").strs()
            val hi = scores.values.maxOrNull()
            val lo = scores.values.minOrNull()
            val even = hi == lo
            val high = if (even) emptySet() else scores.filterValues { it == hi }.keys
            val low = if (even) emptySet() else scores.filterValues { it == lo }.keys
            val byAttribute = skills.keyList().filter { attr(it) in high }.map { family(it) }.distinct()
                .sortedBy { skills?.optJSONObject(it)?.optString("label") ?: it }
            val archetypes = cls.optJSONArray("archetypes").objs()
            val chosen = archetypes.find { it.optString("key") == archetype }
            val own = (cls.optJSONArray("recommended_skills").strs() + chosen?.optJSONArray("recommended_skills").strs() +
                req + byAttribute).distinct()
            val tagged = if (chosen != null) emptyMap() else archetypes
                .flatMap { a -> a.optJSONArray("recommended_skills").strs().map { it to a.optString("label") } }
                .filter { it.first !in own }
                .groupBy({ it.first }, { it.second }).mapValues { it.value.joinToString(", ") }
            return (own.associateWith { null as String? } + tagged).filterKeys { it in req || attr(it) !in low }
        }
    }
}
