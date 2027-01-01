package com.dividetask.crimsonsteel.ui

import android.app.AlertDialog
import android.content.Context
import android.os.Handler
import android.os.Looper
import android.text.Editable
import android.text.InputFilter
import android.text.InputType
import android.text.TextWatcher
import android.view.Gravity
import android.view.View
import android.view.ViewGroup
import android.widget.Button
import android.widget.EditText
import android.widget.FrameLayout
import android.widget.LinearLayout
import android.widget.ScrollView
import android.widget.TextView
import com.dividetask.crimsonsteel.data.DocBlock
import com.dividetask.crimsonsteel.data.Sheet
import com.dividetask.crimsonsteel.net.ApiException
import com.dividetask.crimsonsteel.net.Session
import org.json.JSONArray
import org.json.JSONObject

internal fun JSONArray?.objs(): List<JSONObject> =
    if (this == null) emptyList() else (0 until length()).mapNotNull { optJSONObject(it) }

internal fun JSONArray?.strs(): List<String> =
    if (this == null) emptyList() else (0 until length()).map { optString(it) }

/** A Skill's line on a sheet the server sent, with its Prowess (`prowess_value`). */
internal fun sheetSkill(sheet: JSONObject?, key: String): JSONObject? =
    sheet?.optJSONArray("skills").objs().find { it.optString("key") == key && it.has("prowess_value") }

internal fun JSONObject?.keyList(): List<String> = this?.keys()?.asSequence()?.toList() ?: emptyList()

/** The New Character flow's steps, in order (docs/project/player_creation.md). */
/** In order. BASICS, CLASS_GUIDE, COMBAT_GUIDE and GEAR_GUIDE are the tutorial's pages (player_creation.md → The tutorial). */
enum class CreationStep { BASICS, RACE, CLASS, CLASS_GUIDE, SKILLS, FEATS, DEITY, SPELLS, LEVELS, COMBAT_GUIDE, EQUIPMENT, NAME, GEAR_GUIDE, REVIEW }

/** A Feat taken from a Slot of [grant]; [choice] is what it asks for, if anything. */
class PickedFeat(val grant: String, val name: String, val choice: MutableList<String> = mutableListOf())

/**
 * Every choice made so far. Held in memory only: it outlives the screen (a
 * rotation, another app) but not the app's process.
 */
object CreationState {
    var catalog: JSONObject? = null
    var step = CreationStep.BASICS
    /** The page in view on a tutorial step. */
    var tutorialPage = 0
    var name = ""
    var race: String? = null
    var cls: String? = null
    val attrs = mutableMapOf<String, Int>()
    /** Trained Skills by key; a Set Skill's instance is its family plus a slug (craft_pottery). */
    val skills = mutableListOf<String>()
    /** Skills added because the Class requires them; dropped if the Class changes. */
    val autoSkills = mutableSetOf<String>()
    /** A Set Skill instance's shown name ("Craft (Pottery)"), by key. */
    val skillNames = mutableMapOf<String, String>()
    /** The Skill whose description shows: a catalog key. */
    var focusSkill: String? = null
    /** The deity or domain whose description shows on the Deity step. */
    var deityFocus: String? = null
    /** The Archetype whose Abilities show on the Class step (looked at, never chosen). */
    var archetypeFocus: String? = null
    /** The Feats step's description: "feat:Name" or "spell:Name". */
    var featFocus: String? = null
    val spells = mutableListOf<String>()
    var deity: String? = null
    val domains = mutableListOf<String>()
    /** armor, shield, melee, ranged, instrument → item name. */
    val equipment = mutableMapOf<String, String>()
    val feats = mutableListOf<PickedFeat>()
    /** The Feat Slots the choices so far give, from the server's last preview. */
    var featSlots: List<JSONObject> = emptyList()
    /** The character the DM asked to be rebuilt (docs/project/rebuild_characters.md), its old choices filled in. */
    var rebuildId: Int? = null
    /** What it had that no longer exists. */
    val dropped = mutableListOf<String>()
    /** The levels up to the party's (or a rebuilt character's own): how many, and the answers to their questions. */
    var levelsOwed = 0
    val levelAnswers = mutableListOf<String>()

    fun reset() {
        catalog = null; step = CreationStep.BASICS; tutorialPage = 0; name = ""; race = null; cls = null
        attrs.clear(); skills.clear(); autoSkills.clear(); skillNames.clear(); focusSkill = null; deityFocus = null
        archetypeFocus = null; featFocus = null
        spells.clear(); deity = null; domains.clear(); equipment.clear()
        feats.clear(); featSlots = emptyList()
        rebuildId = null; dropped.clear(); levelsOwed = 0; levelAnswers.clear()
    }

    fun choices(): JSONObject = JSONObject()
        .put("name", name)
        .put("race", race ?: "").put("class", cls ?: "")
        .put("attributes", JSONObject(attrs.toMap()))
        .put("skills", JSONArray(skills))
        .put("spells", JSONArray(spells))
        .put("deity", deity ?: "")
        .put("domains", JSONArray(domains))
        .put("equipment", JSONObject(equipment.toMap()))
        .put("feats", JSONArray(feats.map { f ->
            JSONObject().put("feat", f.name).put("grant", f.grant)
                .put("choice", if (f.choice.size > 1) JSONArray(f.choice) else f.choice.firstOrNull() ?: "")
        }))
}

/**
 * Builds a new Player Character on the device the DM marked "New character".
 * Back and Confirm float at the bottom left over every step; the server
 * creates the character on the last Confirm and gives this device to it.
 */
class CreationScreen(private val ctx: Context, private val onCreated: () -> Unit,
                     private val onError: (Throwable) -> Unit,
                     /** Rebuilding this character: its old choices fill the steps in, and Equipment is skipped. */
                     private val rebuild: Int? = null,
                     /** The step's name for the title: "Choose Race". */
                     private val onStage: (String) -> Unit = {}) {

    private val st = CreationState
    private val handler = Handler(Looper.getMainLooper())
    private val scroll = ScrollView(ctx)
    private val body = FrameLayout(ctx)
    private val back = Button(ctx).apply { text = "Back" }
    private val confirm = Button(ctx).apply { text = "Confirm" }
    private val root = FrameLayout(ctx)
    /** Back and Confirm, hidden on the Levels step, which has its own. */
    private lateinit var bar: LinearLayout
    /** The Levels step's screen, kept while the step is. */
    private var levels: LevelUpScreen? = null
    private var shownStep: CreationStep? = null
    /** Where each capped list was scrolled to: they are drawn anew on every tap. */
    private val scrollYs = mutableMapOf<String, Int>()
    private var busy = false
    /** The server's last word on the choices: { errors, sheet }. */
    private var preview: JSONObject? = null
    /** The Race, Class and Skills steps' sheet, kept while the step is: redrawn in place, at its scroll. */
    private var sheetView: SheetScreen? = null
    private var sheetStep: CreationStep? = null
    /** The Skills step's "points remaining" and "Remaining" lines, flashed red by a tap on a greyed Next. */
    private var pointsLine: TextView? = null
    private var skillsLine: TextView? = null
    // Before init: the first render may ask for a preview.
    private val fetchPreview = Runnable { runPreview() }

    val view: View get() = root

    init {
        body.addView(scroll, FrameLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.MATCH_PARENT))
        root.addView(body, FrameLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.MATCH_PARENT))
        // The box hides whatever scrolls under the buttons.
        bar = Ui.horizontal(ctx).apply {
            background = Ui.rounded(Ui.SURFACE, Ui.dpf(ctx, 10f), Ui.SURFACE_HI, Ui.dp(ctx, 1))
            val p = Ui.dp(ctx, 6)
            setPadding(p, p, p, p)
            isClickable = true
        }
        bar.addView(back)
        bar.addView(confirm, LinearLayout.LayoutParams(ViewGroup.LayoutParams.WRAP_CONTENT, ViewGroup.LayoutParams.WRAP_CONTENT)
            .apply { marginStart = Ui.dp(ctx, 6) })
        root.addView(bar, FrameLayout.LayoutParams(ViewGroup.LayoutParams.WRAP_CONTENT, ViewGroup.LayoutParams.WRAP_CONTENT).apply {
            gravity = Gravity.BOTTOM or Gravity.START
            val m = Ui.dp(ctx, 10)
            setMargins(m, m, m, m)
        })
        back.setOnClickListener { goBack() }
        confirm.setOnClickListener { goNext() }
        // Another character's choices are never carried over.
        if (st.rebuildId != rebuild) st.reset()
        if (st.catalog == null) load() else render()
    }

    private fun load() {
        scroll.removeAllViews()
        scroll.addView(Ui.text(ctx, "Loading…", 15f, Ui.TEXT_DIM).apply {
            gravity = Gravity.CENTER
            setPadding(0, Ui.dp(ctx, 40), 0, 0)
        })
        back.isEnabled = false
        confirm.isEnabled = false
        Session.creationCatalog { r ->
            r.onSuccess {
                st.catalog = it
                val alloc = it.optJSONObject("allocation")
                if (st.attrs.isEmpty()) for (a in it.optJSONArray("attributes").objs()) {
                    st.attrs[a.optString("key")] = alloc?.optInt("starting") ?: 0
                }
                if (rebuild != null) prefill() else render()
            }.onFailure(onError)
        }
    }

    /** A rebuilt character's old choices, as the server fills them in. */
    private fun prefill() {
        Session.creationRebuild { r ->
            r.onSuccess { j ->
                val c = j.optJSONObject("choices") ?: JSONObject()
                st.rebuildId = j.optInt("id")
                st.name = c.optString("name")
                st.race = c.optString("race").ifEmpty { null }
                st.cls = c.optString("class").ifEmpty { null }
                c.optJSONObject("attributes")?.let { a -> a.keyList().forEach { k -> st.attrs[k] = a.optInt(k) } }
                st.skills.clear(); st.skills.addAll(c.optJSONArray("skills").strs())
                st.spells.clear(); st.spells.addAll(c.optJSONArray("spells").strs())
                st.deity = c.optString("deity").ifEmpty { null }
                st.domains.clear(); st.domains.addAll(c.optJSONArray("domains").strs())
                st.feats.clear()
                for (f in c.optJSONArray("feats").objs()) {
                    val choice = f.optJSONArray("choice")?.strs() ?: listOfNotNull(f.optString("choice").ifEmpty { null })
                    st.feats.add(PickedFeat(f.optString("grant"), f.optString("feat"), choice.toMutableList()))
                }
                st.dropped.clear(); st.dropped.addAll(j.optJSONArray("dropped").strs())
                render()
            }.onFailure(onError)
        }
    }

    // --- Catalog lookups ---------------------------------------------------------

    private val cat: JSONObject get() = st.catalog ?: JSONObject()
    private val alloc: JSONObject get() = cat.optJSONObject("allocation") ?: JSONObject()
    private val attrDefs: List<JSONObject> get() = cat.optJSONArray("attributes").objs()
    private fun raceObj(): JSONObject? = cat.optJSONArray("races").objs().find { it.optString("key") == st.race }
    private fun classObj(): JSONObject? = cat.optJSONArray("classes").objs().find { it.optString("key") == st.cls }
    private fun skillObj(key: String): JSONObject? = cat.optJSONObject("skills")?.optJSONObject(key)
    private fun spellSel(): JSONObject? = classObj()?.optJSONObject("spell_selection")

    private fun cost(v: Int): Int = alloc.optJSONObject("cost")?.optInt(v.toString(), 0) ?: 0
    private fun pointsLeft(): Int = alloc.optInt("pool") - st.attrs.values.sumOf { cost(it) }
    private fun racial(attr: String): Int = raceObj()?.optJSONObject("adjustments")?.optInt(attr, 0) ?: 0
    private fun effective(attr: String): Int = (st.attrs[attr] ?: 0) + racial(attr) + cat.optInt("inherent_bonus")

    private fun skillPicks(): Int {
        val c = classObj() ?: return 0
        return byInt(c.optJSONObject("skill_picks_by_int"))
    }

    /** A by-Intelligence table's entry, Intelligence clamped to the table's own range. */
    private fun byInt(table: JSONObject?): Int {
        table ?: return 0
        val keys = table.keys().asSequence().mapNotNull { it.toIntOrNull() }.toList()
        if (keys.isEmpty()) return 0
        return table.optInt(effective("int").coerceIn(keys.min(), keys.max()).toString(), 0)
    }

    /** Free Craft / Game / Profession Skills taken, up to the Optional Skill count. */
    private fun optionalUsed(): Int {
        val o = cat.optJSONObject("optional_skill") ?: return 0
        val families = o.optJSONArray("families").strs().toSet()
        return minOf(st.skills.count { k -> families.any { k.startsWith(it) && k.length > it.length } }, o.optInt("count"))
    }

    private fun skillsLeft(): Int = skillPicks() + optionalUsed() - st.skills.size - unmetFamilies().size

    /** The Class's required Skills (character creation config → Required Skills). */
    private fun requiredSkills(): List<String> = classObj()?.optJSONArray("required_skills").strs()

    /** Required Set Skills (`perform_`) with none of theirs trained yet: each holds a "choose one" place. */
    private fun unmetFamilies(): List<String> =
        requiredSkills().filter { it.endsWith("_") && st.skills.none { s -> setFamily(s) == it } }

    /** A required Skill, or the last one trained of a required Set Skill, can't be untrained. */
    private fun locked(key: String): Boolean {
        val req = requiredSkills()
        if (key in req) return true
        val fam = setFamily(key)
        return fam != key && fam in req && st.skills.count { setFamily(it) == fam } == 1
    }

    /** Trains the Class's required plain Skills; drops those an earlier Class required. */
    private fun ensureRequired() {
        val req = requiredSkills().filter { !it.endsWith("_") }
        st.skills.removeAll { it in st.autoSkills && it !in req }
        st.autoSkills.retainAll(req.toSet())
        for (k in req) if (k !in st.skills) { st.skills.add(0, k); st.autoSkills.add(k) }
    }


    /** The Attributes a Class's good saves use: its aligned saves, or every Attribute not opposed. */
    private fun goodSaves(): Set<String> {
        val saves = classObj()?.optJSONObject("saves") ?: return emptySet()
        val aligned = saves.optJSONArray("aligned").strs()
        if (aligned.isNotEmpty()) return aligned.toSet()
        val opposed = saves.optJSONArray("opposed").strs().toSet()
        return attrDefs.map { it.optString("key") }.filter { it !in opposed }.toSet()
    }

    private fun steps(): List<CreationStep> = CreationStep.entries.filter {
        (it !in TUTORIAL || tutorialPages(it).isNotEmpty()) && (it != CreationStep.EQUIPMENT || rebuild == null) && (it != CreationStep.SPELLS || spellMode() != null) && (it != CreationStep.DEITY || spellMode() == "divine") && (it != CreationStep.FEATS || st.featSlots.isNotEmpty()) && (it != CreationStep.LEVELS || st.levelsOwed > 0)
    }

    private fun spellMode(): String? = spellSel()?.optString("mode")?.takeIf { it in SPELL_MODES }

    // --- Navigation ----------------------------------------------------------------

    private fun goBack() {
        if (st.step in TUTORIAL && st.tutorialPage > 0) return turnPage(-1)
        val list = steps()
        val i = list.indexOf(st.step)
        if (i > 0) {
            st.step = list[i - 1]
            st.tutorialPage = (tutorialPages(st.step).size - 1).coerceAtLeast(0)
            render()
        }
    }

    private fun turnPage(by: Int) {
        st.tutorialPage += by
        scrollYs.remove("page:top")
        render()
    }

    private fun goNext() {
        if (busy) return
        if (!canConfirm()) return flashMissing()
        if (st.step == CreationStep.REVIEW) return create()
        goForward()
    }

    private fun goForward() {
        if (st.step in TUTORIAL && st.tutorialPage < tutorialPages(st.step).size - 1) return turnPage(1)
        val list = steps()
        val i = list.indexOf(st.step)
        if (i < list.size - 1) { st.step = list[i + 1]; st.tutorialPage = 0; render() }
    }

    private fun canConfirm(): Boolean = when (st.step) {
        CreationStep.BASICS, CreationStep.CLASS_GUIDE, CreationStep.COMBAT_GUIDE, CreationStep.GEAR_GUIDE -> true
        CreationStep.RACE -> raceObj() != null
        CreationStep.CLASS -> classObj() != null
        CreationStep.SKILLS -> pointsLeft() == 0 && skillsLeft() == 0 && unmetFamilies().isEmpty()
        CreationStep.FEATS -> featsDone()
        CreationStep.DEITY -> deityDone()
        CreationStep.SPELLS -> spellsDone()
        CreationStep.LEVELS -> true
        CreationStep.EQUIPMENT -> true
        CreationStep.NAME -> st.name.isNotBlank()
        CreationStep.REVIEW -> preview?.optJSONObject("errors")?.length() == 0
    }

    private fun flashMissing() {
        if (st.step != CreationStep.SKILLS) return
        val lines = listOfNotNull(pointsLine.takeIf { pointsLeft() != 0 }, skillsLine.takeIf { skillsLeft() != 0 || unmetFamilies().isNotEmpty() })
        for (line in lines) {
            val was = line.currentTextColor
            line.setTextColor(PENALTY)
            line.postDelayed({ line.setTextColor(was) }, 700)
        }
    }

    private fun updateButtons() {
        back.isEnabled = !busy && (steps().indexOf(st.step) > 0 || (st.step in TUTORIAL && st.tutorialPage > 0))
        // On Skills a greyed Next still takes a tap, to flash what is left to do.
        val ready = canConfirm()
        confirm.isEnabled = !busy && (ready || st.step == CreationStep.SKILLS)
        confirm.alpha = if (busy || ready) 1f else 0.4f
        confirm.text = if (st.step == CreationStep.REVIEW) "Confirm" else "Next"
    }

    private fun create() {
        busy = true
        updateButtons()
        Session.createCharacter(st.choices(), st.levelAnswers.toList()) { r ->
            busy = false
            r.onSuccess {
                st.reset()
                onCreated()
            }.onFailure {
                updateButtons()
                val msg = (it as? ApiException)?.error
                if (msg != null) android.widget.Toast.makeText(ctx, msg, android.widget.Toast.LENGTH_LONG).show() else onError(it)
            }
        }
    }

    // --- Preview (the server's numbers) ---------------------------------------------

    private fun wantPreview() {
        handler.removeCallbacks(fetchPreview)
        handler.postDelayed(fetchPreview, 250)
    }

    private var previewSeq = 0

    private fun runPreview() {
        // Past the Levels step the sheet is the one they leave.
        val answers = st.levelAnswers.toList().takeIf { st.levelsOwed > 0 && st.step > CreationStep.LEVELS }
        // Only the newest request's answer is shown: an older one can arrive last.
        val seq = ++previewSeq
        Session.creationPreview(st.choices(), answers) { r ->
            if (seq != previewSeq) return@creationPreview
            r.onSuccess {
                preview = it
                st.levelsOwed = it.optInt("levels_owed")
                st.featSlots = it.optJSONArray("feat_slots").objs()
                val grants = st.featSlots.map { s -> s.optString("grant") }
                st.feats.removeAll { f -> f.grant !in grants }
                if (st.step in PREVIEWED) render()
            }.onFailure(onError)
        }
    }

    // --- Rendering --------------------------------------------------------------------

    private fun render() {
        if (st.catalog == null) return
        // A server without the tutorial, or a Class without a guide: on to the next step shown.
        steps().let { list -> if (st.step !in list) st.step = list.firstOrNull { it > st.step } ?: list.last() }
        val same = shownStep == st.step
        if (!same) scrollYs.keys.removeAll { it.startsWith("page:") }
        if (!same && st.step in PREVIEWED) {
            if (st.step == CreationStep.REVIEW) preview = null
            wantPreview()
        }
        val from = shownStep
        shownStep = st.step
        bar.visibility = if (st.step == CreationStep.LEVELS) View.GONE else View.VISIBLE
        if (st.step != CreationStep.LEVELS) levels = null
        if (st.step == CreationStep.LEVELS) {
            sheetView = null
            body.removeAllViews()
            body.addView(levelsView(backward = from != null && from > CreationStep.LEVELS),
                FrameLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.MATCH_PARENT))
            return
        }
        if (st.step in TUTORIAL) {
            sheetView = null
            body.removeAllViews()
            body.addView(tutorialView(), FrameLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.MATCH_PARENT))
            updateButtons()
            return
        }
        onStage(TITLES.getValue(st.step))
        if (st.step in SHEET_STEPS) {
            showSheet()
            updateButtons()
            return
        }
        sheetView = null
        body.removeAllViews()
        if (st.step == CreationStep.REVIEW) {
            body.addView(review(), FrameLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.MATCH_PARENT))
        } else if (st.step == CreationStep.SPELLS) {
            body.addView(spellsLayout(), FrameLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.MATCH_PARENT))
        } else {
            val col = Ui.vertical(ctx)
            val detail = Ui.vertical(ctx)
            pickedLine()?.let { col.addView(it, Ui.matchWidth()) }
            rebuildItems()?.let { col.addView(it, Ui.matchWidth(Ui.dp(ctx, 4))) }
            when (st.step) {
                CreationStep.FEATS -> { featsStep(col); featDetail(detail) }
                CreationStep.DEITY -> { deityPicker.picks(col); deityPicker.detail(detail) }
                CreationStep.EQUIPMENT -> equipmentStep(col)
                CreationStep.NAME -> textStep(col, "Character’s name", st.name) { st.name = it }
                else -> {}
            }
            body.addView(fitted(col, detail.takeIf { st.step in DETAILED }),
                FrameLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.MATCH_PARENT))
        }
        updateButtons()
    }

    // --- The tutorial (player_creation.md → The tutorial) -----------------------------

    /** A tutorial step's pages, as the server's catalog has them: { title, blocks, items }. */
    private fun tutorialPages(step: CreationStep): List<JSONObject> {
        val all = cat.optJSONObject("tutorial") ?: return emptyList()
        return when (step) {
            CreationStep.BASICS -> all.optJSONArray("fundamentals")
            CreationStep.CLASS_GUIDE -> all.optJSONObject("classes")?.optJSONArray(st.cls ?: "")
            CreationStep.COMBAT_GUIDE -> all.optJSONArray("combat")
            CreationStep.GEAR_GUIDE -> all.optJSONArray("gear")
            else -> null
        }.objs()
    }

    private fun tutorialView(): View {
        val pages = tutorialPages(st.step)
        st.tutorialPage = st.tutorialPage.coerceIn(0, (pages.size - 1).coerceAtLeast(0))
        val page = pages.getOrNull(st.tutorialPage) ?: JSONObject()
        onStage(page.optString("title"))
        val col = Ui.vertical(ctx)
        val part = (if (st.step == CreationStep.CLASS_GUIDE) classObj()?.optString("label") else null) ?: TUTORIAL_PARTS.getValue(st.step)
        col.addView(Ui.sectionHeader(ctx, "$part — ${st.tutorialPage + 1} of ${pages.size}"), Ui.matchWidth())
        col.addView(Ui.text(ctx, page.optString("title"), 22f, Ui.TEXT, bold = true), Ui.matchWidth(Ui.dp(ctx, 6)))
        // A line of text across a whole tablet is too long to read.
        val width = minOf(ctx.resources.displayMetrics.widthPixels - Ui.dp(ctx, 24), Ui.dp(ctx, TUTORIAL_WIDTH_DP))
        val figure = page.optJSONObject("figure")
        val above = figure?.optString("place") == "top"
        if (figure != null && above) addFigure(col, figure, width)
        col.addView(DocViews.blocks(ctx, DocBlock.list(page.optJSONArray("blocks"))) {}, Ui.matchWidth(Ui.dp(ctx, 12)))
        if (figure != null && !above) addFigure(col, figure, width)
        rowGroups(col, page.optJSONArray("groups"))
        if (page.optBoolean("items")) gearRows(col)
        val frame = FrameLayout(ctx).apply { addView(col, FrameLayout.LayoutParams(width, ViewGroup.LayoutParams.WRAP_CONTENT)) }
        return fitted(frame, null)
    }

    /** A page's picture, as wide as the column; a tall one is held to [FIGURE_MAX_DP] high and narrowed to keep its shape. */
    private fun addFigure(col: LinearLayout, figure: JSONObject, width: Int) {
        val ratio = figure.optDouble("h", 1.0) / figure.optDouble("w", 1.0).coerceAtLeast(1.0)
        if (ratio <= 0.0) return
        val height = minOf((width * ratio).toInt(), Ui.dp(ctx, FIGURE_MAX_DP))
        val params = LinearLayout.LayoutParams(minOf((height / ratio).toInt(), width), height).apply { topMargin = Ui.dp(ctx, 12) }
        col.addView(remoteImage(ctx, figure.optString("src")), params)
    }

    /** Rows of a picture, a name and what it is: the Perform skills, the spells to consider, the Archetypes, the character's Items. */
    private fun rowGroups(col: LinearLayout, groups: JSONArray?) {
        val size = Ui.dp(ctx, ROW_ICON_DP)
        for (group in groups.objs()) {
            val heading = group.optString("heading")
            if (heading.isNotEmpty()) col.addView(Ui.text(ctx, heading, 16f, Ui.GOLD, bold = true), Ui.matchWidth(Ui.dp(ctx, 18)))
            for (r in group.optJSONArray("rows").objs()) {
                val row = LinearLayout(ctx).apply { orientation = LinearLayout.HORIZONTAL }
                val icon = r.optString("icon")
                row.addView(if (icon.isNotEmpty()) remoteImage(ctx, icon) else View(ctx), LinearLayout.LayoutParams(size, size))
                val body = Ui.vertical(ctx)
                body.addView(Ui.text(ctx, r.optString("title"), 16f, Ui.TEXT, bold = true), Ui.matchWidth())
                para(body, r.optString("sub"), 13f, Ui.GOLD, top = 0)
                para(body, r.optString("text"), top = 2)
                row.addView(body, LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f).apply { leftMargin = Ui.dp(ctx, 12) })
                col.addView(row, Ui.matchWidth(Ui.dp(ctx, 12)))
            }
        }
    }

    /** The character's Items and what each does, from the server's preview. */
    private fun gearRows(col: LinearLayout) {
        val gear = preview?.optJSONArray("gear")
        if (gear == null) col.addView(Ui.text(ctx, "Loading…", 14f, Ui.TEXT_FAINT), Ui.matchWidth(Ui.dp(ctx, 12)))
        else rowGroups(col, gear)
    }

    /**
     * The levels up to the party's, asked like a level up (player_creation.md →
     * Levels). Coming forward it starts at the first question with the answers
     * given before offered again; coming back, at the last question.
     */
    private fun levelsView(backward: Boolean): View {
        levels?.let { return it.view }
        val start = if (backward) st.levelAnswers.dropLast(1) else emptyList()
        val screen = LevelUpScreen(ctx, onDone = {}, onError = onError, onStage = onStage,
            source = { answers, done -> Session.creationLevels(st.choices(), answers, done) },
            embedded = LevelUpScreen.Embedded(start, st.levelAnswers.toList(),
                onAnswers = { st.levelAnswers.clear(); st.levelAnswers.addAll(it) },
                onBackFirst = { goBack() }, onReady = { goForward() }))
        levels = screen
        return screen.view
    }

    /** A rebuild's Items on a step with no sheet (new_character.md → Rebuild Character): their names. */
    private fun rebuildItems(): View? {
        if (rebuild == null) return null
        val inv = currentSheet().inventory ?: return null
        val names = (inv.equipped + inv.carried).map { if (it.quantity > 1) "${it.name} \u00d7${it.quantity}" else it.name }
        return if (names.isEmpty()) null else Ui.text(ctx, "Items: " + names.joinToString(", "), 13f, Ui.TEXT_DIM)
    }

    /** What was picked on the steps before this one: "Forest Gnome Sorcerer". */
    private fun pickedLine(): View? {
        val picked = listOfNotNull(
            raceObj()?.optString("label")?.takeIf { st.step > CreationStep.RACE },
            classObj()?.optString("label")?.takeIf { st.step > CreationStep.CLASS },
        ).joinToString(" ")
        return if (picked.isEmpty()) null else Ui.text(ctx, picked, 15f, Ui.TEXT_DIM, bold = true)
    }

    private fun textStep(col: LinearLayout, label: String, value: String, onChange: (String) -> Unit) {
        col.addView(Ui.text(ctx, label, 15f, Ui.TEXT_DIM), Ui.matchWidth(Ui.dp(ctx, 16)))
        val input = EditText(ctx).apply {
            setSingleLine()
            inputType = InputType.TYPE_CLASS_TEXT or InputType.TYPE_TEXT_VARIATION_PERSON_NAME or
                InputType.TYPE_TEXT_FLAG_CAP_SENTENCES
            filters = arrayOf<InputFilter>(InputFilter.LengthFilter(40))
            setTextColor(Ui.TEXT)
            textSize = 18f
            setText(value)
            setSelection(value.length)
            addTextChangedListener(object : TextWatcher {
                override fun beforeTextChanged(s: CharSequence?, a: Int, b: Int, c: Int) {}
                override fun onTextChanged(s: CharSequence?, a: Int, b: Int, c: Int) {}
                override fun afterTextChanged(s: Editable?) {
                    onChange(s?.toString()?.trim() ?: "")
                    updateButtons()
                }
            })
        }
        col.addView(input, Ui.matchWidth(Ui.dp(ctx, 4)))
    }

    /**
     * Race, Class and Skills draw on the character sheet (player_creation.md):
     * its top with the server's numbers, the Attributes with their math in the
     * Attributes' place, the step's list in the Conditions', and below them the
     * description (Race, Class) or the trained Skills and the Skill's description.
     */
    private fun showSheet() {
        if (st.step == CreationStep.SKILLS) ensureRequired()
        val screen = sheetView?.takeIf { sheetStep == st.step } ?: SheetScreen(ctx, onError, currentSheet(), slots = slotsFor(st.step)).also {
            sheetView = it
            sheetStep = st.step
            body.removeAllViews()
            body.addView(it.view, FrameLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.MATCH_PARENT))
        }
        screen.showPreview(currentSheet())
    }

    /** The server's sheet for the choices so far; until it answers, a blank one. */
    private fun currentSheet(): Sheet =
        Sheet.from(preview?.optJSONObject("sheet") ?: JSONObject().put("name", "Unnamed"))

    private fun slotsFor(step: CreationStep): SheetSlots {
        val attributes = { attributePanel(editable = true, highlight = attributeHighlight()) }
        return when (step) {
            CreationStep.RACE -> SheetSlots(attributes, side = "Race" to { racePicker() }, lower = { details { droppedLine(it); raceDetails(it) } },
                onName = { askName() }, items = rebuild != null)
            CreationStep.CLASS -> SheetSlots(attributes, side = "Class" to { classPicker() }, lower = { details { classDetails(it) } },
                onName = { askName() }, items = rebuild != null)
            else -> SheetSlots(attributes, side = "Skills" to { picker.listBox() }, below = "Trained Skills" to { chosenSkills() },
                lower = { picker.description() }, onName = { askName() }, fitSide = { true }, items = rebuild != null)
        }
    }

    /** Tinted Attributes: a Class's good saves, or the Attribute of the Skill in view. */
    private fun attributeHighlight(): Set<String> = when (st.step) {
        CreationStep.CLASS -> goodSaves()
        CreationStep.SKILLS -> setOfNotNull(focusedSkill()?.let { skillObj(setFamily(it))?.optString("attribute") })
        else -> emptySet()
    }

    private fun details(fill: (LinearLayout) -> Unit): View = Ui.vertical(ctx).also(fill)

    /** A rebuilt character's choices that no longer exist: picked anew. */
    private fun droppedLine(col: LinearLayout) {
        if (st.dropped.isEmpty()) return
        col.addView(Ui.text(ctx, "No longer exists: " + st.dropped.joinToString(", "), 15f, Ui.AMBER, bold = true),
            Ui.matchWidth(Ui.dp(ctx, 8)))
    }

    /** The name on the sheet: "Unnamed" until given, here or on the Name step. */
    private fun askName() {
        val input = EditText(ctx).apply {
            setSingleLine()
            inputType = InputType.TYPE_CLASS_TEXT or InputType.TYPE_TEXT_VARIATION_PERSON_NAME or InputType.TYPE_TEXT_FLAG_CAP_SENTENCES
            filters = arrayOf<InputFilter>(InputFilter.LengthFilter(40))
            setText(st.name)
            setSelection(st.name.length)
        }
        AlertDialog.Builder(ctx)
            .setTitle("Character’s name")
            .setView(input)
            .setPositiveButton("OK") { _, _ ->
                st.name = input.text.toString().trim()
                updateButtons()
                wantPreview()
            }
            .setNegativeButton("Cancel", null)
            .showFit()
    }

    private fun attributePanel(editable: Boolean, highlight: Set<String>): View {
        val panel = Ui.card(ctx)
        val left = pointsLeft()
        panel.addView(Ui.text(ctx, "$left points remaining", 14f, if (left == 0) Ui.TEXT_DIM else Ui.GOLD, bold = true)
            .also { pointsLine = it })
        val inherent = cat.optInt("inherent_bonus")
        for (a in attrDefs) {
            val key = a.optString("key")
            val base = st.attrs[key] ?: 0
            val lit = key in highlight
            val color = if (lit) HIGHLIGHT else Ui.TEXT
            val line = Ui.horizontal(ctx).apply { setPadding(0, Ui.dp(ctx, 8), 0, 0) }
            line.addView(Ui.text(ctx, key.uppercase(), 15f, color, bold = lit),
                LinearLayout.LayoutParams(Ui.dp(ctx, 44), ViewGroup.LayoutParams.WRAP_CONTENT))
            if (editable) line.addView(stepper("−", base > alloc.optInt("min")) { st.attrs[key] = base - 1; changed() })
            line.addView(Ui.text(ctx, effective(key).toString(), 16f, color, bold = true).apply { gravity = Gravity.CENTER },
                LinearLayout.LayoutParams(Ui.dp(ctx, 30), ViewGroup.LayoutParams.WRAP_CONTENT))
            if (editable) {
                val step = cost(base + 1) - cost(base)
                val canRaise = base < alloc.optInt("max") && step <= left
                line.addView(stepper("+", canRaise) { st.attrs[key] = base + 1; changed() })
                // What the next point costs; a fixed cell, so every row lines up.
                line.addView(cell(if (base < alloc.optInt("max")) "(cost $step)" else "", 62,
                    if (canRaise) Ui.TEXT_DIM else Ui.TEXT_FAINT))
            }
            line.addView(cell(bonuses(base, listOf(inherent to "Tier", racial(key) to "Race")), 0), Ui.weighted())
            panel.addView(line)
        }
        return panel
    }

    /** "(9 Base +1 Tier +2 Race)": the base plain, each bonus green, each penalty red; zeros left out. */
    private fun bonuses(base: Int, parts: List<Pair<Int, String>>): CharSequence {
        val out = android.text.SpannableStringBuilder("($base Base")
        for ((n, what) in parts.filter { it.first != 0 }) {
            out.append(" ")
            val start = out.length
            out.append("${Ui.signed(n)} $what")
            out.setSpan(android.text.style.ForegroundColorSpan(if (n > 0) BONUS else PENALTY), start, out.length, 0)
        }
        return out.append(")")
    }

    private fun cell(s: CharSequence, widthDp: Int, color: Int = Ui.TEXT_FAINT): TextView =
        Ui.text(ctx, s, 13f, color).apply {
            setSingleLine()
            setPadding(Ui.dp(ctx, 6), 0, 0, 0)
            layoutParams = LinearLayout.LayoutParams(Ui.dp(ctx, widthDp), ViewGroup.LayoutParams.WRAP_CONTENT)
        }

    private fun stepper(label: String, enabled: Boolean, onTap: () -> Unit): View =
        Ui.text(ctx, label, 18f, if (enabled) Ui.TEXT else Ui.TEXT_FAINT, bold = true).apply {
            gravity = Gravity.CENTER
            background = Ui.rounded(Ui.SURFACE_HI, Ui.dpf(ctx, 6f))
            layoutParams = LinearLayout.LayoutParams(Ui.dp(ctx, 32), Ui.dp(ctx, 32))
            if (enabled) Ui.makeTappable(this, ctx, onTap)
        }

    /** A choice on a sheet step changed: redraw, and ask for the new numbers. */
    private fun changed() {
        render()
        if (st.step in SHEET_STEPS) wantPreview()
    }

    /**
     * A step held to the screen (player_creation.md → No page scrolling): [top]
     * in a box that scrolls on its own, and [detail], when the step has one, in
     * its own box below at a fixed place.
     */
    private fun fitted(top: View, detail: View?): View {
        val page = Ui.vertical(ctx, 12).apply { setPadding(paddingLeft, paddingTop, paddingRight, Ui.dp(ctx, 66)) }
        fun box(key: String, content: View): View {
            val b = InnerScroll(ctx) { scrollYs[key] = it }.apply { addView(content) }
            b.post { b.scrollTo(0, scrollYs[key] ?: 0) }
            return b
        }
        page.addView(box("page:top", top), LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, 0, if (detail != null) UPPER_WEIGHT else 1f))
        detail?.let {
            page.addView(box("page:detail", it), LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, 0, 1f)
                .apply { topMargin = Ui.dp(ctx, 8) })
        }
        return page
    }

    /** [content] in a box that scrolls once it would pass [fraction] of the screen, keeping its place under [key]. */
    private fun capped(key: String, content: View, fraction: Float = CAP): View {
        val box = InnerScroll(ctx) { scrollYs[key] = it }.capTo(fraction).apply { addView(content) }
        box.post { box.scrollTo(0, scrollYs[key] ?: 0) }
        return box
    }

    private fun pickList(options: List<Pair<String, String>>, selected: String?, onPick: (String) -> Unit): View {
        val card = Ui.card(ctx).apply { setPadding(0, 0, 0, 0) }
        val list = Ui.vertical(ctx).apply { setPadding(0, Ui.dp(ctx, 4), 0, Ui.dp(ctx, 4)) }
        card.addView(capped("pick:${st.step}", list), Ui.matchWidth())
        for ((key, label) in options) {
            val on = key == selected
            val row = Ui.text(ctx, label, 16f, if (on) Ui.GOLD else Ui.TEXT, bold = on).apply {
                setPadding(Ui.dp(ctx, 12), Ui.dp(ctx, 11), Ui.dp(ctx, 12), Ui.dp(ctx, 11))
                if (on) background = Ui.rounded(Ui.SURFACE_HI, 0f)
            }
            Ui.makeTappable(row, ctx) { onPick(key) }
            list.addView(row, Ui.matchWidth())
        }
        return card
    }

    private fun detailCard(col: LinearLayout): LinearLayout {
        val card = Ui.card(ctx)
        col.addView(card, Ui.matchWidth(Ui.dp(ctx, 12)))
        return card
    }

    private fun para(card: LinearLayout, s: String, size: Float = 14f, color: Int = Ui.TEXT_DIM, bold: Boolean = false, top: Int = 6) {
        if (s.isBlank()) return
        card.addView(Ui.text(ctx, s, size, color, bold), Ui.matchWidth(Ui.dp(ctx, top)))
    }

    // --- Race -----------------------------------------------------------------------

    private fun racePicker(): View {
        val races = cat.optJSONArray("races").objs().map { it.optString("key") to it.optString("label") }
        return pickList(races, st.race) {
            st.race = it
            changed()
        }
    }

    /** The race's description, size, speed, adjustments and abilities. */
    private fun raceDetails(col: LinearLayout) {
        val r = raceObj() ?: return
        val card = detailCard(col)
        para(card, r.optString("label"), 18f, Ui.TEXT, bold = true, top = 0)
        val adj = r.optJSONObject("adjustments")
        val adjText = adj.keyList().joinToString(", ") { "${it.uppercase()} ${Ui.signed(adj!!.optInt(it))}" }
        para(card, listOf(r.optString("size").replaceFirstChar { it.uppercase() }, "Speed ${r.optInt("speed")} ft", adjText)
            .filter { it.isNotBlank() }.joinToString(" · "), 13f, Ui.TEXT_FAINT)
        para(card, r.optString("description"), 15f, Ui.TEXT, top = 10)
        for (a in r.optJSONArray("abilities").objs()) {
            para(card, a.optString("name"), 15f, Ui.TEXT, bold = true, top = 12)
            para(card, a.optString("description"), 14f, Ui.TEXT_DIM, top = 2)
            featNames(card, a)
        }
    }

    /** The Feats an Ability's Feat Slots choose from, as one line. */
    private fun featNames(card: LinearLayout, ability: JSONObject) {
        val feats = ability.optJSONArray("feats").strs()
        if (feats.isNotEmpty()) para(card, "Feats: " + feats.joinToString(", "), 13f, HIGHLIGHT, top = 4)
    }

    // --- Class ------------------------------------------------------------------------

    private fun classPicker(): View {
        val classes = cat.optJSONArray("classes").objs().map { it.optString("key") to it.optString("label") }
        return pickList(classes, st.cls) {
            if (it != st.cls) {
                st.cls = it
                st.archetypeFocus = null
                st.skills.removeAll(st.autoSkills); st.autoSkills.clear()
                st.spells.clear(); st.deity = null; st.domains.clear()
                val eq = classObj()?.optJSONObject("equipment")
                st.equipment.keys.toList().forEach { slot ->
                    val names = eq?.optJSONArray(slot).objs().map { o -> o.optString("name") }
                    if (st.equipment[slot] !in names) st.equipment.remove(slot)
                }
            }
            changed()
        }
    }

    /** The class's summary, saves, armor, weapons, abilities and Archetypes. */
    private fun classDetails(col: LinearLayout) {
        val c = classObj() ?: return
        val card = detailCard(col)
        para(card, c.optString("label"), 18f, Ui.TEXT, bold = true, top = 0)
        para(card, c.optString("summary"), 15f, Ui.TEXT, top = 6)
        val saves = attrDefs.filter { it.optString("key") in goodSaves() }.joinToString(", ") { it.optString("label") }
        para(card, "Good saves: $saves", 13f, HIGHLIGHT)
        para(card, "Armor: ${c.optString("armor")}", 13f, Ui.TEXT_DIM)
        para(card, "Weapons: ${c.optString("weapons")}", 13f, Ui.TEXT_DIM, top = 2)
        features(card, c)
        archetypes(col, c)
    }

    /** Class Features by level, with the Feats of any that give Feat Slots. */
    private fun features(card: LinearLayout, c: JSONObject) {
        for (lvl in c.optJSONArray("features").objs()) {
            val abilities = lvl.optJSONArray("abilities").objs()
            if (abilities.isEmpty()) continue
            card.addView(Ui.sectionHeader(ctx, "Level ${lvl.optInt("level")}"))
            for (a in abilities) {
                para(card, a.optString("name"), 15f, Ui.TEXT, bold = true, top = 4)
                para(card, a.optString("description"), 14f, Ui.TEXT_DIM, top = 2)
                featNames(card, a)
            }
        }
    }

    /** The Class's Archetypes, a column each; a tap shows its Abilities below. None is chosen at level 1. */
    private fun archetypes(col: LinearLayout, c: JSONObject) {
        val list = c.optJSONArray("archetypes").objs()
        if (list.isEmpty()) return
        col.addView(Ui.sectionHeader(ctx, "Archetypes"))
        val row = Ui.horizontal(ctx).apply { isBaselineAligned = false; gravity = Gravity.TOP }
        list.forEachIndexed { i, a ->
            val key = a.optString("key")
            val on = st.archetypeFocus == key
            val cell = Ui.card(ctx).apply {
                if (on) background = Ui.rounded(Ui.SURFACE_HI, Ui.dpf(ctx, 10f), Ui.GOLD, Ui.dp(ctx, 1))
            }
            cell.addView(Ui.text(ctx, a.optString("label"), 16f, if (on) Ui.GOLD else Ui.TEXT, bold = true))
            para(cell, a.optString("summary"), 13f, Ui.TEXT_DIM, top = 4)
            Ui.makeTappable(cell, ctx) { st.archetypeFocus = key; render() }
            row.addView(cell, LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.MATCH_PARENT, 1f)
                .apply { if (i < list.size - 1) marginEnd = Ui.dp(ctx, 8) })
        }
        col.addView(row, Ui.matchWidth())
        val a = list.find { it.optString("key") == st.archetypeFocus } ?: return
        val card = detailCard(col)
        para(card, a.optString("label"), 18f, Ui.TEXT, bold = true, top = 0)
        features(card, a)
    }

    // --- Skills -----------------------------------------------------------------------

    private val picker by lazy {
        SkillPicker(ctx, catalog = { cat }, offered = { offeredSkills() }, recommended = { recommendedSkills() },
            required = { requiredSkills().toSet() }, trained = st.skills, names = st.skillNames,
            getFocus = { st.focusSkill }, setFocus = { st.focusSkill = it },
            changed = { changed() }, redraw = { render() }, locked = { locked(it) }, math = { prowess(it) },
            prowess = { key -> sheetSkill(preview?.optJSONObject("sheet"), key)?.optInt("prowess_value") },
            classKey = { st.cls },
            subjectRate = { key -> classObj()?.optJSONObject("skill_rates")?.optString(key)?.takeIf { it.isNotEmpty() } })
    }

    private fun focusedSkill(): String? = picker.focused()

    /** Every Skill the Class can train, with its rate. */
    private fun offeredSkills(): List<Pair<String, String>> {
        val groups = classObj()?.optJSONObject("skill_groups") ?: return emptyList()
        return listOf("aligned", "unaligned", "opposed").flatMap { g ->
            groups.optJSONArray(g).strs().filter { skillObj(it) != null }
                .sortedBy { skillObj(it)?.optString("label") ?: it }.map { it to g }
        }
    }

    private fun recommendedSkills(): Map<String, String?> =
        SkillPicker.recommend(cat, classObj(), attrDefs.map { it.optString("key") }.associateWith { effective(it) })

    /** A trained Skill's Prowess, (ranks + Attribute modifier), where the server's sheet has it. */
    private fun prowess(key: String): String {
        val r = sheetSkill(preview?.optJSONObject("sheet"), key) ?: return ""
        val p = r.optInt("prowess_value")
        val ranks = r.optInt("ranks")
        return "$p ($ranks + ${p - ranks})"
    }

    /** Under the Attributes: "5 Remaining (3 Class + 2 Intelligence)", then each trained Skill. */
    private fun chosenSkills(): View {
        val picks = skillPicks()
        val fromClass = classObj()?.optInt("bonus_skills") ?: 0
        val left = skillsLeft()
        val optional = optionalUsed().takeIf { it > 0 }?.let { " +$it optional" } ?: ""
        val header = Ui.text(ctx, "$left Remaining ($fromClass Class + ${picks - fromClass} Intelligence$optional)", 14f,
            if (left < 0) Ui.AMBER else if (left == 0) Ui.TEXT_DIM else Ui.GOLD, bold = true).also { skillsLine = it }
        val pending = unmetFamilies().map { fam ->
            val famLabel = skillObj(fam)?.optString("label") ?: fam
            picker.trainedRow(fam, "$famLabel (choose one)", "", trainedNow = false, locked = false) { picker.askInstance(fam, famLabel) }
        }
        return picker.trainedCard(header, pending)
    }

    /** The Set Skill (`lore_`) a Defined or custom instance belongs to, or the key itself. */
    private fun setFamily(key: String): String = picker.setFamily(key)

    // --- Feats ------------------------------------------------------------------------

    private fun featsDone(): Boolean = st.featSlots.all { slot ->
        val picks = st.feats.filter { it.grant == slot.optString("grant") }
        picks.size == slot.optInt("count") && picks.all { f ->
            val q = featOption(slot, f.name)?.optJSONObject("question")
            q == null || f.choice.size == q.optInt("count", 1)
        }
    }

    private fun featOption(slot: JSONObject, name: String): JSONObject? =
        slot.optJSONArray("options").objs().find { it.optString("name") == name }

    /** " — 1 of 2" when more than one is picked; a single pick needs no count. */
    private fun progress(done: Int, of: Int) = if (of > 1) " — $done of $of" else ""

    /**
     * Each Feat Slot: its Feats on the left half, what a taken Feat asks for on the
     * right, and the description of the last Feat or Spell tapped at the bottom.
     * A Slot of one swaps its Feat for the one tapped.
     */
    private fun featsStep(col: LinearLayout) {
        for (slot in st.featSlots) {
            val grant = slot.optString("grant")
            val count = slot.optInt("count")
            val picks = st.feats.filter { it.grant == grant }
            col.addView(Ui.sectionHeader(ctx, slot.optString("title") + progress(picks.size, count)))
            // A picked Feat's spell list is held to the Feat list's height, so neither wastes room.
            val spellAsk = slot.optJSONArray("options").objs().any { o ->
                picks.any { it.name == o.optString("name") } && o.optJSONObject("question")?.optBoolean("spells") == true
            }
            val row: ViewGroup = if (spellAsk) FirstHeightRow(ctx, Ui.dp(ctx, 8))
                                 else Ui.horizontal(ctx).apply { isBaselineAligned = false; gravity = Gravity.TOP }
            val card = Ui.card(ctx)
            val feats = Ui.vertical(ctx)
            card.addView(capped("feats:$grant", feats), Ui.matchWidth())
            val asks = Ui.vertical(ctx)
            for (o in slot.optJSONArray("options").objs()) {
                val nm = o.optString("name")
                val fixed = o.optString("choice").takeIf { o.has("choice") && !o.isNull("choice") }
                val label = if (fixed != null) "$nm (${fixed.replaceFirstChar { it.uppercase() }})" else nm
                val pick = picks.find { it.name == nm }
                val refused = o.optString("refused").takeIf { o.has("refused") && !o.isNull("refused") }
                val inspect = { st.featFocus = "feat:$nm"; render() }
                feats.addView(toggleRow(label, refused ?: "", pick != null, enabled = refused == null && (picks.size < count || count == 1),
                    onInspect = inspect) {
                    st.featFocus = "feat:$nm"
                    if (pick != null) st.feats.remove(pick)
                    else {
                        if (count == 1) st.feats.removeAll { it.grant == grant }
                        st.feats.add(PickedFeat(grant, nm, fixed?.let { mutableListOf(it) } ?: mutableListOf()))
                    }
                    render()
                    wantPreview()
                })
                val q = o.optJSONObject("question")
                if (pick != null && q != null) featQuestion(asks, pick, q, fill = spellAsk)
            }
            if (spellAsk) { row.addView(card); row.addView(asks) } else {
                row.addView(card, LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f).apply { marginEnd = Ui.dp(ctx, 8) })
                row.addView(asks, LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f))
            }
            col.addView(row, Ui.matchWidth())
        }
    }

    private fun featDetail(col: LinearLayout) {
        val focus = st.featFocus ?: return
        val (kind, nm) = focus.split(":", limit = 2).let { it[0] to it.getOrElse(1) { "" } }
        if (kind == "spell") return col.addView(spells.card(nm), Ui.matchWidth(Ui.dp(ctx, 12)))
        val o = st.featSlots.flatMap { it.optJSONArray("options").objs() }.find { it.optString("name") == nm } ?: return
        val card = detailCard(col)
        para(card, nm, 17f, Ui.TEXT, bold = true, top = 0)
        para(card, o.optString("description"), 14f, Ui.TEXT_DIM, top = 6)
    }

    /** A taken Feat's choice; with [fill] it takes the height its column has, its list scrolling in it. */
    private fun featQuestion(into: LinearLayout, pick: PickedFeat, q: JSONObject, fill: Boolean = false) {
        val card = Ui.card(ctx)
        val top = if (into.childCount > 0) Ui.dp(ctx, 8) else 0
        into.addView(card, if (fill) LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, 0, 1f).apply { topMargin = top }
                           else Ui.matchWidth(top))
        val box = Ui.vertical(ctx)
        val count = q.optInt("count", 1)
        box.addView(Ui.text(ctx, q.optString("title") + progress(pick.choice.size, count), 14f, Ui.GOLD, bold = true))
        if (q.optString("kind") == "text") {
            val shown = pick.choice.firstOrNull() ?: "Choose…"
            val row = Ui.text(ctx, shown, 15f, Ui.TEXT).apply { setPadding(0, Ui.dp(ctx, 8), 0, Ui.dp(ctx, 8)) }
            Ui.makeTappable(row, ctx) {
                val input = EditText(ctx).apply { setSingleLine(); setText(pick.choice.firstOrNull() ?: "") }
                AlertDialog.Builder(ctx)
                    .setTitle(q.optString("title"))
                    .setView(input)
                    .setPositiveButton("OK") { _, _ ->
                        pick.choice.clear()
                        input.text.toString().trim().takeIf { it.isNotEmpty() }?.let { pick.choice.add(it) }
                        render()
                    }
                    .setNegativeButton("Cancel", null)
                    .showFit()
            }
            box.addView(row)
        } else if (q.optBoolean("spells")) {
            val tiles = q.optJSONArray("options").objs().map { opt ->
                val v = opt.optString("value")
                val on = v in pick.choice
                spells.row(opt.optString("label"), "", on, opt.optInt("tier", -1).takeIf { it >= 0 },
                    enabled = count == 1 || pick.choice.size < count, onInspect = { st.featFocus = "spell:$v"; focusSpell(v); render() }) {
                    st.featFocus = "spell:$v"; focusSpell(v)
                    when {
                        on -> pick.choice.remove(v)
                        count == 1 -> { pick.choice.clear(); pick.choice.add(v) }
                        else -> pick.choice.add(v)
                    }
                    render()
                    wantPreview()
                }
            }
            val list = capped("choice:${pick.grant}:${pick.name}", spells.grid(tiles, FEAT_SPELL_COLUMNS), if (fill) 1f else CAP)
            box.addView(list, if (fill) LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, 0, 1f) else Ui.matchWidth())
        } else {
            val list = Ui.vertical(ctx)
            box.addView(capped("choice:${pick.grant}:${pick.name}", list, CHOICE_CAP), Ui.matchWidth())
            var group: String? = null
            for (opt in q.optJSONArray("options").objs()) {
                val g = opt.optString("group").takeIf { opt.has("group") && !opt.isNull("group") }
                if (g != null && g != group) list.addView(Ui.text(ctx, g.uppercase(), 11f, Ui.TEXT_FAINT, bold = true).apply {
                    setPadding(0, Ui.dp(ctx, 8), 0, 0)
                })
                group = g
                val v = opt.optString("value")
                val on = v in pick.choice
                val spell = q.optBoolean("spells")
                list.addView(toggleRow(opt.optString("label"), "", on, enabled = count == 1 || pick.choice.size < count) {
                    if (spell) { st.featFocus = "spell:$v"; focusSpell(v) }
                    when {
                        on -> pick.choice.remove(v)
                        count == 1 -> { pick.choice.clear(); pick.choice.add(v) }
                        else -> pick.choice.add(v)
                    }
                    render()
                    wantPreview()
                })
            }
        }
        card.addView(box, if (fill) LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, 0, 1f) else Ui.matchWidth())
    }

    // --- Spells -----------------------------------------------------------------------

    private fun spellsDone(): Boolean {
        val sel = spellSel() ?: return true
        return when (spellMode()) {
            "spontaneous", "prepared" -> spellPointsLeft(sel) == 0
            "divine" -> st.spells.size == minOf(sel.optInt("series_picks"), domainCandidates(sel).size)
            "count" -> st.spells.size == sel.optInt("budget")
            else -> true
        }
    }

    private fun spellCosts(sel: JSONObject): Map<String, Int> =
        sel.optJSONArray("series").objs().flatMap { it.optJSONArray("versions").objs() }
            .associate { it.optString("name") to it.optInt("cost") }

    private fun spellBudget(sel: JSONObject): Int =
        byInt(sel.optJSONObject("budget_by_int"))

    private fun spellPointsLeft(sel: JSONObject): Int {
        val costs = spellCosts(sel)
        return spellBudget(sel) - st.spells.sumOf { costs[it] ?: 0 }
    }

    private fun deityDone(): Boolean {
        val d = spellSel()?.optJSONArray("deities").objs().find { it.optString("name") == st.deity } ?: return false
        return d.optBoolean("selectable", true) && st.domains.size == (spellSel()?.optInt("max_domains") ?: 0)
    }

    private val spells by lazy {
        SpellPicker(ctx, tierLevels = { cat.optJSONArray("tier_levels") }, className = { classObj()?.optString("label") },
            redraw = { render() }, icons = { cat.optJSONObject("spell_icons") }, schools = { cat.optJSONObject("spell_schools") },
            schoolTexts = { cat.optJSONObject("spell_school_text") },
            ritualSkills = { ritualSkills(preview?.optJSONObject("sheet")) },
            ritualTier = { preview?.optJSONObject("sheet")?.takeIf { it.has("tier") }?.optInt("tier") },
            castingSkill = { st.cls?.let { cat.optJSONObject("casting_skills")?.optString(it) }?.ifEmpty { null } },
            spellTalents = { st.cls?.let { cat.optJSONObject("spell_talents")?.optJSONObject(it) } })
    }

    /** The Spells step: the spell groups, then the spells of the group in view (SpellPicker.groups). */
    private fun spellsLayout(): View {
        val sel = spellSel() ?: return View(ctx)
        val head = mutableListOf<View>()
        pickedLine()?.let { head += it }
        rebuildItems()?.let { head += it }
        val groups = when (spellMode()) {
            "spontaneous", "prepared" -> pointSpells(head, sel, sel.optString("mode") == "prepared")
            "divine" -> domainSpells(head, sel)
            "count" -> countSpells(head, sel)
            else -> emptyList()
        }
        return spells.groups(head, groups, atLevel = 1)
    }

    /** A Feat's Spell choice: one version's description. */
    private fun focusSpell(name: String) = spells.fetch(name, allVersions = false)

    private fun toggleRow(label: String, detail: String, on: Boolean, enabled: Boolean = true,
                          onInspect: (() -> Unit)? = null, color: Int? = null, onTap: () -> Unit): View {
        val row = Ui.horizontal(ctx).apply { setPadding(Ui.dp(ctx, 6), Ui.dp(ctx, 4), Ui.dp(ctx, 8), Ui.dp(ctx, 4)) }
        row.addView(Ui.text(ctx, if (on) "◉" else "○", 20f, if (on) Ui.GOLD else Ui.TEXT_FAINT).apply {
            gravity = Gravity.CENTER
        }, LinearLayout.LayoutParams(Ui.dp(ctx, 36), Ui.dp(ctx, 36)))
        val text = Ui.vertical(ctx)
        text.addView(Ui.text(ctx, label, 15f, if (enabled || on) color ?: Ui.TEXT else Ui.TEXT_FAINT, bold = on))
        if (detail.isNotBlank()) text.addView(Ui.text(ctx, detail, 12f, Ui.TEXT_FAINT))
        row.addView(text, Ui.weighted())
        if (enabled || on) Ui.makeTappable(row, ctx, onTap) else onInspect?.let { Ui.makeTappable(row, ctx, it) }
        return row
    }

    /**
     * Spell versions bought with points: a Spontaneous Caster one at a time; a
     * Prepared Caster (Arcane Study) a version with its lower versions, and
     * dropping one drops its higher versions.
     */
    private fun pointSpells(head: MutableList<View>, sel: JSONObject, arcane: Boolean): List<SpellPicker.Group> {
        val left = spellPointsLeft(sel)
        head += spells.counter("$left of ${spellBudget(sel)} spell points remaining", left)
        return sel.optJSONArray("series").objs().map { series ->
            val versions = series.optJSONArray("versions").objs()
            val names = versions.map { it.optString("name") }
            val list = versions.mapIndexed { i, v ->
                val nm = names[i]
                val on = nm in st.spells
                val cost = v.optInt("cost")
                val unlock = if (v.optBoolean("locked")) v.optInt("unlock_level").takeIf { it > 0 } ?: 0 else null
                SpellPicker.Spell(nm, v.optInt("tier"), "$cost point" + if (cost == 1) "" else "s", on, enabled = unlock == null,
                    unlock = unlock?.takeIf { it > 0 }) {
                    if (on) {
                        st.spells.remove(nm)
                        if (arcane) st.spells.removeAll(names.drop(i + 1))
                    } else {
                        if (arcane) names.take(i).forEach { n -> if (n !in st.spells) st.spells.add(n) }
                        st.spells.add(nm)
                    }
                    render()
                }
            }
            SpellPicker.Group(series.optString("series"), series.optString("series"), versions.minOfOrNull { it.optInt("tier") },
                picked = list.any { it.on }, spells = list,
                unlock = versions.takeIf { vs -> vs.all { it.optBoolean("locked") } }?.minOfOrNull { it.optInt("unlock_level") })
        }.sortedBy { it.tier ?: 0 }
    }

    private fun domainCandidates(sel: JSONObject): List<String> {
        val fromDomains = sel.optJSONArray("domains").objs().filter { it.optString("name") in st.domains }
            .flatMap { it.optJSONArray("spells").strs() }
        return (sel.optJSONArray("class_candidates").strs() + fromDomains).distinct()
    }

    /** The Cleric: a deity and its domains (none it forbids); the spell series come on the next step. */
    private val deityPicker by lazy {
        DeityPicker(ctx, sel = { spellSel() }, getDeity = { st.deity }, setDeity = { st.deity = it },
            domains = st.domains, getFocus = { st.deityFocus }, setFocus = { st.deityFocus = it },
            changed = { spellSel()?.let { st.spells.retainAll(domainCandidates(it).toSet()) } }, redraw = { render() })
    }

    /** A Divine Caster knows every version of a series: tapping any version picks or drops the series. */
    private fun domainSpells(head: MutableList<View>, sel: JSONObject): List<SpellPicker.Group> {
        val picks = minOf(sel.optInt("series_picks"), domainCandidates(sel).size)
        head += spells.counter("${picks - st.spells.size} of $picks spells remaining", picks - st.spells.size)
        val tiers = sel.optJSONObject("series_tiers")
        return domainCandidates(sel).map { nm ->
            val on = nm in st.spells
            // The series' lowest version's Tier colour (new_character.md → Spells).
            SpellPicker.Group(nm, nm, tiers?.takeIf { it.has(nm) }?.optInt(nm), on, on = on) {
                if (on) st.spells.remove(nm) else st.spells.add(nm)
                render()
            }
        }
    }

    private fun countSpells(head: MutableList<View>, sel: JSONObject): List<SpellPicker.Group> {
        val budget = sel.optInt("budget")
        head += spells.counter("${budget - st.spells.size} of $budget spells remaining", budget - st.spells.size)
        return sel.optJSONArray("spells").objs().map { s ->
            val key = s.optString("key")
            val on = key in st.spells
            SpellPicker.Group(key, s.optString("label"), s.optInt("tier"), on, on = on) {
                if (on) st.spells.remove(key) else st.spells.add(key)
                render()
            }
        }
    }

    // --- Equipment ----------------------------------------------------------------------

    private fun equipmentStep(col: LinearLayout) {
        val eq = classObj()?.optJSONObject("equipment") ?: return
        for ((slot, title) in EQUIPMENT_SLOTS) {
            val options = eq.optJSONArray(slot).objs()
            if (options.isEmpty()) continue
            col.addView(Ui.sectionHeader(ctx, title))
            val card = Ui.card(ctx)
            val rows = mutableListOf(toggleRow("None", "", st.equipment[slot] == null) { st.equipment.remove(slot); render() })
            for (o in options) {
                val nm = o.optString("name")
                rows += toggleRow(nm, o.optString("detail"), st.equipment[slot] == nm) {
                    st.equipment[slot] = nm
                    render()
                }
            }
            grid(card, rows, EQUIPMENT_COLUMNS)
            col.addView(card, Ui.matchWidth())
        }
        col.addView(Ui.sectionHeader(ctx, "Starting gear"))
        col.addView(gearCard(), Ui.matchWidth())
    }

    private fun gearCard(): View {
        val card = Ui.card(ctx)
        grid(card, gearLines().map { Ui.text(ctx, it, 14f, Ui.TEXT_DIM).apply { setPadding(0, Ui.dp(ctx, 2), 0, Ui.dp(ctx, 2)) } },
            EQUIPMENT_COLUMNS)
        return card
    }

    /** [cells] in rows of [cols] equal columns, filled left to right. */
    private fun grid(into: LinearLayout, cells: List<View>, cols: Int) {
        for (chunk in cells.chunked(cols)) {
            val row = Ui.horizontal(ctx).apply { isBaselineAligned = false }
            for (c in chunk) row.addView(c, Ui.weighted())
            repeat(cols - chunk.size) { row.addView(View(ctx), Ui.weighted()) }
            into.addView(row, Ui.matchWidth())
        }
    }

    private fun gearLines(): List<String> {
        val c = classObj() ?: return emptyList()
        val lines = c.optJSONArray("starting_gear").objs().map {
            val q = it.optInt("quantity", 1)
            if (q > 1) "${it.optString("item")} ×$q" else it.optString("item")
        }.toMutableList()
        val ranged = c.optJSONObject("equipment")?.optJSONArray("ranged").objs().find { it.optString("name") == st.equipment["ranged"] }
        val ammo = ranged?.optString("ammo")?.takeIf { it.isNotBlank() && it != "null" }
        if (ranged != null && ammo != null) lines += "$ammo ×${ranged.optInt("ammo_quantity")}"
        return lines
    }

    // --- Review -----------------------------------------------------------------------

    private fun review(): View {
        val p = preview
        val sheetJson = p?.optJSONObject("sheet")
        if (p == null || sheetJson == null) {
            return Ui.text(ctx, "Loading…", 15f, Ui.TEXT_DIM).apply {
                gravity = Gravity.CENTER
                setPadding(0, Ui.dp(ctx, 40), 0, 0)
            }
        }
        val errors = p.optJSONObject("errors")
        val screen = SheetScreen(ctx, onError, Sheet.from(sheetJson), previewExtra = {
            val col = Ui.vertical(ctx)
            for (step in errors.keyList()) {
                for (e in errors!!.optJSONArray(step).strs()) {
                    col.addView(Ui.text(ctx, e, 14f, Ui.AMBER, bold = true), Ui.matchWidth(Ui.dp(ctx, 8)))
                }
            }
            col.addView(View(ctx), LinearLayout.LayoutParams(1, Ui.dp(ctx, 90)))
            col
        })
        screen.refresh(force = true)
        val col = Ui.vertical(ctx)
        col.addView(screen.view, LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, 0, 1f))
        return col
    }

    companion object {
        const val EQUIPMENT_COLUMNS = 3
        /** The most of the screen a list may take before it scrolls; a Feat's choice list less, to keep the description in view. */
        const val CAP = 0.45f
        const val CHOICE_CAP = 0.3f
        const val FEAT_SPELL_COLUMNS = 3
        val SPELL_MODES = setOf("spontaneous", "prepared", "divine", "count")
        /** Steps that show the server's numbers, asked for again on the way in. */
        val PREVIEWED = setOf(CreationStep.RACE, CreationStep.CLASS, CreationStep.SKILLS, CreationStep.FEATS, CreationStep.GEAR_GUIDE, CreationStep.REVIEW)
        /** The tutorial's steps, each a run of pages, and what each is headed (a Class's guide by the Class's name). */
        val TUTORIAL_PARTS = mapOf(
            CreationStep.BASICS to "The basics",
            CreationStep.CLASS_GUIDE to "Your class",
            CreationStep.COMBAT_GUIDE to "In a fight",
            CreationStep.GEAR_GUIDE to "Your gear",
        )
        val TUTORIAL = TUTORIAL_PARTS.keys
        const val TUTORIAL_WIDTH_DP = 760
        const val FIGURE_MAX_DP = 260
        const val ROW_ICON_DP = 48
        /** Steps drawn on the character sheet. */
        val SHEET_STEPS = setOf(CreationStep.RACE, CreationStep.CLASS, CreationStep.SKILLS)
        /** Steps with a description box under their picks. */
        val DETAILED = setOf(CreationStep.FEATS, CreationStep.DEITY)
        /** The picks' share of a fitted step; the description below has 1. */
        const val UPPER_WEIGHT = 1.4f
        val TITLES = mapOf(
            CreationStep.RACE to "Choose Race",
            CreationStep.CLASS to "Choose Class",
            CreationStep.SKILLS to "Choose Attributes and Skills",
            CreationStep.FEATS to "Choose Feats",
            CreationStep.DEITY to "Choose Deity",
            CreationStep.SPELLS to "Choose Spells",
            CreationStep.LEVELS to "Levels",
            CreationStep.EQUIPMENT to "Choose Equipment",
            CreationStep.NAME to "Choose Name",
            CreationStep.REVIEW to "Confirm",
        )
        val EQUIPMENT_SLOTS = listOf(
            "armor" to "Armor", "shield" to "Shield", "melee" to "Melee weapon",
            "ranged" to "Ranged weapon", "instrument" to "Instrument",
        )
        /** A Class's good saves, and the Attribute of the Skill in view. */
        const val HIGHLIGHT = 0xFFF3D9A4.toInt()
        const val BONUS = 0xFF4ADE80.toInt()
        const val PENALTY = 0xFFF87171.toInt()
        /** The sheet's rate letters: Aligned green, Unaligned amber, Opposed red. */
        val RATE_COLORS = mapOf("aligned" to Ui.DIE_SUCCESS, "unaligned" to Ui.AMBER, "opposed" to Ui.DIE_FAIL)
        /** One colour in three close shades: Aligned a touch warmer and brighter, Opposed a touch dimmer. */
        val SKILL_COLORS = mapOf(
            "aligned" to 0xFFF4EDE0.toInt(),
            "unaligned" to 0xFFDCDFE4.toInt(),
            "opposed" to 0xFFB4B9C1.toInt(),
        )
    }
}
