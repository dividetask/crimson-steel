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
import com.dividetask.crimsonsteel.data.Sheet
import com.dividetask.crimsonsteel.data.SpellInfo
import com.dividetask.crimsonsteel.net.ApiException
import com.dividetask.crimsonsteel.net.Session
import org.json.JSONArray
import org.json.JSONObject

private fun JSONArray?.objs(): List<JSONObject> =
    if (this == null) emptyList() else (0 until length()).mapNotNull { optJSONObject(it) }

private fun JSONArray?.strs(): List<String> =
    if (this == null) emptyList() else (0 until length()).map { optString(it) }

private fun JSONObject?.keyList(): List<String> = this?.keys()?.asSequence()?.toList() ?: emptyList()

/** The New Character flow's steps, in order (docs/project/player_creation.md). */
enum class CreationStep { RACE, CLASS, SKILLS, FEATS, DEITY, SPELLS, EQUIPMENT, NAME, REVIEW }

/** A Feat taken from a Slot of [grant]; [choice] is what it asks for, if anything. */
class PickedFeat(val grant: String, val name: String, val choice: MutableList<String> = mutableListOf())

/**
 * Every choice made so far. Held in memory only: it outlives the screen (a
 * rotation, another app) but not the app's process.
 */
object CreationState {
    var catalog: JSONObject? = null
    var step = CreationStep.RACE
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
    /** The spell whose description shows on the Spells step. */
    var spellFocus: String? = null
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

    fun reset() {
        catalog = null; step = CreationStep.RACE; name = ""; race = null; cls = null
        attrs.clear(); skills.clear(); autoSkills.clear(); skillNames.clear(); focusSkill = null; deityFocus = null; spellFocus = null
        archetypeFocus = null; featFocus = null
        spells.clear(); deity = null; domains.clear(); equipment.clear()
        feats.clear(); featSlots = emptyList()
        rebuildId = null; dropped.clear()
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
    private var shownStep: CreationStep? = null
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
        val bar = Ui.horizontal(ctx).apply {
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
                    st.attrs[a.optString("key")] = alloc?.optInt("starting", 9) ?: 9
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
        val int = effective("int").coerceIn(0, 40)
        return c.optJSONObject("skill_picks_by_int")?.optInt(int.toString(), 0) ?: 0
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

    /** The catalog key a picked Skill belongs to (a Set Skill instance → its family). */
    private fun family(key: String): String {
        val skills = cat.optJSONObject("skills") ?: return key
        if (skills.has(key)) return key
        return skills.keyList().find { it.endsWith("_") && key.startsWith(it) } ?: key
    }

    private fun category(key: String): String {
        val groups = classObj()?.optJSONObject("skill_groups") ?: return "unaligned"
        for (g in listOf("aligned", "unaligned", "opposed")) if (groups.optJSONArray(g).strs().contains(key)) return g
        return "unaligned"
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
        (it != CreationStep.EQUIPMENT || rebuild == null) && (it != CreationStep.SPELLS || spellMode() != null) && (it != CreationStep.DEITY || spellMode() == "domain") && (it != CreationStep.FEATS || st.featSlots.isNotEmpty())
    }

    private fun spellMode(): String? = spellSel()?.optString("mode")?.takeIf { it in SPELL_MODES }

    // --- Navigation ----------------------------------------------------------------

    private fun goBack() {
        val list = steps()
        val i = list.indexOf(st.step)
        if (i > 0) { st.step = list[i - 1]; render() }
    }

    private fun goNext() {
        if (busy) return
        if (!canConfirm()) return flashMissing()
        if (st.step == CreationStep.REVIEW) return create()
        val list = steps()
        val i = list.indexOf(st.step)
        if (i < list.size - 1) { st.step = list[i + 1]; render() }
    }

    private fun canConfirm(): Boolean = when (st.step) {
        CreationStep.RACE -> raceObj() != null
        CreationStep.CLASS -> classObj() != null
        CreationStep.SKILLS -> pointsLeft() == 0 && skillsLeft() == 0 && unmetFamilies().isEmpty()
        CreationStep.FEATS -> featsDone()
        CreationStep.DEITY -> deityDone()
        CreationStep.SPELLS -> spellsDone()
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
        back.isEnabled = !busy && steps().indexOf(st.step) > 0
        // On Skills a greyed Next still takes a tap, to flash what is left to do.
        val ready = canConfirm()
        confirm.isEnabled = !busy && (ready || st.step == CreationStep.SKILLS)
        confirm.alpha = if (busy || ready) 1f else 0.4f
        confirm.text = if (st.step == CreationStep.REVIEW) "Confirm" else "Next"
    }

    private fun create() {
        busy = true
        updateButtons()
        Session.createCharacter(st.choices()) { r ->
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

    private fun runPreview() {
        Session.creationPreview(st.choices()) { r ->
            r.onSuccess {
                preview = it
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
        val same = shownStep == st.step
        val keepY = if (same) scroll.scrollY else 0
        if (!same && st.step in PREVIEWED) {
            if (st.step == CreationStep.REVIEW) preview = null
            wantPreview()
        }
        shownStep = st.step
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
        } else {
            val col = Ui.vertical(ctx, 12)
            // What was picked on the steps before this one: "Forest Gnome Sorcerer".
            val picked = listOfNotNull(
                raceObj()?.optString("label")?.takeIf { st.step > CreationStep.RACE },
                classObj()?.optString("label")?.takeIf { st.step > CreationStep.CLASS },
            ).joinToString(" ")
            if (picked.isNotEmpty()) col.addView(Ui.text(ctx, picked, 15f, Ui.TEXT_DIM, bold = true), Ui.matchWidth())
            when (st.step) {
                CreationStep.FEATS -> featsStep(col)
                CreationStep.DEITY -> spellSel()?.let { deityStep(col, it) }
                CreationStep.SPELLS -> spellsStep(col)
                CreationStep.EQUIPMENT -> equipmentStep(col)
                CreationStep.NAME -> textStep(col, "Character’s name", st.name) { st.name = it }
                else -> {}
            }
            // Room to scroll the last line clear of the floating buttons.
            col.addView(View(ctx), LinearLayout.LayoutParams(1, Ui.dp(ctx, 90)))
            scroll.removeAllViews()
            scroll.addView(col)
            body.addView(scroll, FrameLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.MATCH_PARENT))
            scroll.post { scroll.scrollTo(0, keepY) }
        }
        updateButtons()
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
                onName = { askName() })
            CreationStep.CLASS -> SheetSlots(attributes, side = "Class" to { classPicker() }, lower = { details { classDetails(it) } },
                onName = { askName() })
            else -> SheetSlots(attributes, side = "Skills" to { skillChoices() },
                skills = "Trained" to { chosenSkills() }, abilities = "Description" to { skillDescription() }, onName = { askName() },
                fitSide = true)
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
            .show()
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
                val canRaise = base < alloc.optInt("max") && cost(base + 1) - cost(base) <= left
                line.addView(stepper("+", canRaise) { st.attrs[key] = base + 1; changed() })
            }
            // A fixed cell, so every row lines up whether or not the race changes it.
            line.addView(cell(bonuses(base, listOf(inherent to "Tier", racial(key) to "Race")), 190))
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

    private fun pickList(options: List<Pair<String, String>>, selected: String?, onPick: (String) -> Unit): View {
        val list = Ui.card(ctx).apply { setPadding(0, Ui.dp(ctx, 4), 0, Ui.dp(ctx, 4)) }
        for ((key, label) in options) {
            val on = key == selected
            val row = Ui.text(ctx, label, 16f, if (on) Ui.GOLD else Ui.TEXT, bold = on).apply {
                setPadding(Ui.dp(ctx, 12), Ui.dp(ctx, 11), Ui.dp(ctx, 12), Ui.dp(ctx, 11))
                if (on) background = Ui.rounded(Ui.SURFACE_HI, 0f)
            }
            Ui.makeTappable(row, ctx) { onPick(key) }
            list.addView(row, Ui.matchWidth())
        }
        return list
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

    /** The Skill whose description shows: the one tapped last, else the first trained. */
    private fun focusedSkill(): String? = st.focusSkill ?: st.skills.firstOrNull()

    /** Where the Skills box was scrolled to: it is drawn anew on every tap. */
    private var skillListY = 0

    /**
     * Beside the Attributes, as tall as they are: the recommended Skills, then every
     * Skill the class can train, in one box that scrolls on its own, so the trained
     * Skills and the description below stay in place.
     */
    private fun skillChoices(): View {
        val col = Ui.vertical(ctx).apply { setPadding(0, Ui.dp(ctx, 4), 0, Ui.dp(ctx, 4)) }
        val recommended = recommendedSkills()
        if (recommended.isNotEmpty()) {
            col.addView(listHeader("Recommended"))
            recommended.forEach { col.addView(recommendedRow(it), Ui.matchWidth()) }
            col.addView(listHeader("All"))
        }
        allSkillRows().forEach { col.addView(it, Ui.matchWidth()) }
        val box = InnerScroll(ctx) { skillListY = it }.apply { addView(col) }
        box.post { box.scrollTo(0, skillListY) }
        return Ui.card(ctx).apply {
            setPadding(0, 0, 0, 0)
            addView(box, LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.MATCH_PARENT))
        }
    }

    private fun listHeader(s: String): View = Ui.text(ctx, s.uppercase(), 12f, Ui.TEXT_FAINT, bold = true).apply {
        setPadding(Ui.dp(ctx, 10), Ui.dp(ctx, 8), Ui.dp(ctx, 10), Ui.dp(ctx, 2))
    }

    /**
     * In the sheet's Skills place: "5 Remaining (3 Class + 2 Intelligence)", then each
     * trained Skill as the sheet lists it, its rate letter first, with its Prowess
     * (ranks + Attribute modifier) where the sheet has its dice.
     */
    private fun chosenSkills(): View {
        val card = Ui.card(ctx).apply { setPadding(Ui.dp(ctx, 12), Ui.dp(ctx, 8), Ui.dp(ctx, 8), Ui.dp(ctx, 4)) }
        val picks = skillPicks()
        val fromClass = classObj()?.optInt("bonus_skills") ?: 0
        val left = skillsLeft()
        val optional = optionalUsed().takeIf { it > 0 }?.let { " +$it optional" } ?: ""
        card.addView(Ui.text(ctx, "$left Remaining ($fromClass Class + ${picks - fromClass} Intelligence$optional)", 14f,
            if (left < 0) Ui.AMBER else if (left == 0) Ui.TEXT_DIM else Ui.GOLD, bold = true).also { skillsLine = it })
        val rows = preview?.optJSONObject("sheet")?.optJSONArray("skills").objs().associateBy { it.optString("key") }
        for (key in st.skills.toList()) {
            val math = rows[key]?.let { r ->
                val prowess = r.optInt("prowess_value")
                val ranks = r.optInt("ranks")
                "$prowess ($ranks + ${prowess - ranks})"
            } ?: ""
            card.addView(trainedRow(key, skillLabel(key), math, trained = true, locked = locked(key)) { untrain(key) })
        }
        for (fam in unmetFamilies()) {
            val famLabel = skillObj(fam)?.optString("label") ?: fam
            card.addView(trainedRow(fam, "$famLabel (choose one)", "", trained = false, locked = false) { askInstance(fam, famLabel) })
        }
        return card
    }

    /** A sheet Skills line: A / U / O, the name (shows its description), the Prowess math, and the toggle. */
    private fun trainedRow(key: String, label: String, math: String, trained: Boolean, locked: Boolean, onToggle: () -> Unit): View {
        val group = category(setFamily(key))
        val row = Ui.horizontal(ctx)
        row.addView(Ui.text(ctx, group.take(1).uppercase(), 13f, RATE_COLORS.getValue(group), bold = true),
            LinearLayout.LayoutParams(Ui.dp(ctx, 18), ViewGroup.LayoutParams.WRAP_CONTENT))
        val name = Ui.text(ctx, label, 15f, Ui.TEXT).apply {
            setPadding(0, Ui.dp(ctx, 7), 0, Ui.dp(ctx, 7))
            if (focusedSkill() == key) setTypeface(typeface, android.graphics.Typeface.BOLD)
        }
        Ui.makeTappable(name, ctx) { st.focusSkill = key; render() }
        row.addView(name, Ui.weighted())
        row.addView(Ui.text(ctx, math, 15f, Ui.TEXT, bold = true))
        val box = Ui.text(ctx, if (trained) "◉" else "○", 20f, if (locked) Ui.TEXT_DIM else if (trained) Ui.GOLD else Ui.TEXT_FAINT).apply {
            gravity = Gravity.CENTER
            contentDescription = if (locked) "Required" else if (trained) "Trained" else "Untrained"
        }
        if (!locked) Ui.makeTappable(box, ctx, onToggle)
        row.addView(box, LinearLayout.LayoutParams(Ui.dp(ctx, 36), Ui.dp(ctx, 36)))
        return row
    }

    /** In the sheet's Abilities place: the Skill's name, Attribute, category with its text, and description. */
    private fun skillDescription(): View {
        val card = Ui.card(ctx)
        val focus = focusedSkill() ?: return card
        val s = skillObj(setFamily(focus)) ?: return card
        val subject = s.optJSONArray("subjects").objs().find { it.optString("key") == focus }
        val cat3 = category(setFamily(focus))
        para(card, subject?.optString("label") ?: st.skillNames[focus] ?: s.optString("label"), 20f, Ui.TEXT, bold = true, top = 0)
        val attr = s.optString("attribute")
        attrDefs.find { it.optString("key") == attr }?.let { para(card, it.optString("label"), 16f, HIGHLIGHT, bold = true, top = 2) }
        // "Aligned Skill" as a heading, then the category's text on the same line.
        val kind = android.text.SpannableStringBuilder("${cat3.replaceFirstChar { it.uppercase() }} Skill")
        kind.setSpan(android.text.style.StyleSpan(android.graphics.Typeface.BOLD), 0, kind.length, 0)
        kind.setSpan(android.text.style.AbsoluteSizeSpan(16, true), 0, kind.length, 0)
        kind.setSpan(android.text.style.ForegroundColorSpan(SKILL_COLORS.getValue(cat3)), 0, kind.length, 0)
        kind.append("\t").append(cat.optJSONObject("skill_category_text")?.optString(cat3) ?: "")
        card.addView(Ui.text(ctx, kind, 14f, Ui.TEXT_DIM), Ui.matchWidth(Ui.dp(ctx, 4)))
        para(card, s.optString("description"), 14f, Ui.TEXT_DIM, top = 8)
        subject?.let { para(card, it.optString("description"), 14f, Ui.TEXT_DIM, top = 4) }
        return card
    }

    /** A trained Skill's name: "Lore (History)", or the plain Skill's label. */
    private fun skillLabel(key: String): String = st.skillNames[key]
        ?: skillObj(setFamily(key))?.optJSONArray("subjects").objs().find { it.optString("key") == key }?.optString("label")
        ?: skillObj(key)?.optString("label") ?: key

    /** The Set Skill (`lore_`) a Defined or custom instance belongs to, or the key itself. */
    private fun setFamily(key: String): String =
        cat.optJSONObject("skills").keyList().find { it.endsWith("_") && key.startsWith(it) && key.length > it.length } ?: key

    /** Every Skill the Class can train: Aligned first. */
    private fun allSkillRows(): List<View> {
        val groups = classObj()?.optJSONObject("skill_groups")
        val cells = mutableListOf<View>()
        for (g in listOf("aligned", "unaligned", "opposed")) {
            val keys = groups?.optJSONArray(g).strs().sortedBy { skillObj(it)?.optString("label") ?: it }
            for (key in keys) {
                val s = skillObj(key) ?: continue
                cells += if (s.optBoolean("set")) {
                    val taken = st.skills.any { setFamily(it) == key }
                    skillRow(key, s.optString("label") + " (…)", g, taken) { askInstance(key, s.optString("label")) }
                } else {
                    val on = key in st.skills
                    skillRow(key, s.optString("label"), g, on, locked = on && locked(key)) { if (on) untrain(key) else train(key) }
                }
            }
        }
        return cells
    }

    /**
     * The Class's recommended Skills and its required ones, plus every Skill of the
     * highest Attribute, less any recommended Skill of the lowest that isn't required
     * (character creation config → Recommended Skills). Ties count; with every
     * Attribute equal there is no highest or lowest.
     */
    private fun recommendedSkills(): List<String> {
        val c = classObj() ?: return emptyList()
        val req = requiredSkills()
        val values = attrDefs.map { it.optString("key") }.associateWith { effective(it) }
        val hi = values.values.maxOrNull()
        val lo = values.values.minOrNull()
        val even = hi == lo
        val high = if (even) emptySet() else values.filterValues { it == hi }.keys
        val low = if (even) emptySet() else values.filterValues { it == lo }.keys
        fun attr(k: String) = skillObj(setFamily(k))?.optString("attribute")
        // A Set Skill's subjects stand as the Set Skill: "Profession (any)", not each Profession.
        val byAttribute = cat.optJSONObject("skills").keyList().filter { attr(it) in high }.map { setFamily(it) }.distinct()
            .sortedBy { skillObj(it)?.optString("label") ?: it }
        return (c.optJSONArray("recommended_skills").strs() + req + byAttribute).distinct()
            .filter { it in req || attr(it) !in low }
    }

    /** A recommended Skill: a Set Skill opens its list ("Lore (any)"), the rest train like any other. */
    private fun recommendedRow(key: String): View {
        val required = key in requiredSkills()
        val group = category(setFamily(key))
        if (key.endsWith("_")) {
            val label = skillObj(key)?.optString("label") ?: key
            val taken = st.skills.any { setFamily(it) == key }
            return skillRow(key, "$label (${if (required) "required" else "any"})", group, taken) { askInstance(key, label) }
        }
        val on = key in st.skills
        val label = skillLabel(key) + if (required) " (required)" else ""
        return skillRow(key, label, group, on, locked = on && locked(key)) {
            if (on) untrain(key) else {
                if (key != setFamily(key)) st.skillNames[key] = skillLabel(key)
                train(key)
            }
        }
    }

    /** A card of [cells] in [n] columns, read top to bottom. */
    private fun columns(cells: List<View>, n: Int): View {
        val card = Ui.card(ctx).apply { setPadding(0, Ui.dp(ctx, 6), 0, Ui.dp(ctx, 6)) }
        val row = Ui.horizontal(ctx).apply { isBaselineAligned = false }
        val per = maxOf((cells.size + n - 1) / n, 1)
        for (chunk in cells.chunked(per)) {
            val column = Ui.vertical(ctx)
            chunk.forEach { column.addView(it, Ui.matchWidth()) }
            row.addView(column, Ui.weighted())
        }
        repeat(n - (cells.size + per - 1) / per) { row.addView(View(ctx), Ui.weighted()) }
        card.addView(row, Ui.matchWidth())
        return card
    }

    /** A Skill: the toggle trains it, the name shows its description. */
    private fun skillRow(key: String, label: CharSequence, group: String, trained: Boolean, locked: Boolean = false,
                         onToggle: () -> Unit): View {
        val row = Ui.horizontal(ctx).apply { setPadding(Ui.dp(ctx, 6), 0, Ui.dp(ctx, 8), 0) }
        val box = Ui.text(ctx, if (trained) "◉" else "○", 20f,
            if (locked) Ui.TEXT_DIM else if (trained) Ui.GOLD else Ui.TEXT_FAINT).apply {
            gravity = Gravity.CENTER
            contentDescription = if (locked) "Required" else if (trained) "Trained" else "Untrained"
        }
        if (!locked) Ui.makeTappable(box, ctx, onToggle)
        row.addView(box, LinearLayout.LayoutParams(Ui.dp(ctx, 40), Ui.dp(ctx, 40)))
        val focused = st.focusSkill == key
        val name = Ui.text(ctx, label, if (group == "opposed") 13.5f else 15f, SKILL_COLORS.getValue(group),
            bold = group == "aligned").apply {
            setPadding(Ui.dp(ctx, 4), Ui.dp(ctx, 9), Ui.dp(ctx, 4), Ui.dp(ctx, 9))
            if (focused) background = Ui.rounded(Ui.SURFACE_HI, Ui.dpf(ctx, 6f))
        }
        Ui.makeTappable(name, ctx) { st.focusSkill = key; render() }
        row.addView(name, Ui.weighted())
        return row
    }

    private fun train(key: String) {
        st.skills.add(key)
        st.focusSkill = key
        changed()
    }

    private fun untrain(key: String) {
        if (locked(key)) return
        st.skills.remove(key)
        st.skillNames.remove(key)
        changed()
    }

    /** A Set Skill is trained for one subject: one of its own (Lore: History), or any (Craft: Pottery). */
    private fun askInstance(family: String, label: String) {
        val subjects = skillObj(family)?.optJSONArray("subjects").objs().filter { it.optString("key") !in st.skills }
        if (subjects.isEmpty()) return askCustom(family, label)
        val names = subjects.map { it.optString("label") } + "Custom…"
        AlertDialog.Builder(ctx)
            .setTitle(label)
            .setItems(names.toTypedArray()) { _, i ->
                val sub = subjects.getOrNull(i) ?: return@setItems askCustom(family, label)
                st.skillNames[sub.optString("key")] = sub.optString("label")
                train(sub.optString("key"))
            }
            .setNegativeButton("Cancel", null)
            .show()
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
                if (slug.isNotEmpty() && (family + slug) !in st.skills) {
                    st.skillNames[family + slug] = "$label ($subject)"
                    train(family + slug)
                }
            }
            .setNegativeButton("Cancel", null)
            .show()
    }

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
            val row = Ui.horizontal(ctx).apply { isBaselineAligned = false; gravity = Gravity.TOP }
            val card = Ui.card(ctx)
            val asks = Ui.vertical(ctx)
            for (o in slot.optJSONArray("options").objs()) {
                val nm = o.optString("name")
                val fixed = o.optString("choice").takeIf { o.has("choice") && !o.isNull("choice") }
                val label = if (fixed != null) "$nm (${fixed.replaceFirstChar { it.uppercase() }})" else nm
                val pick = picks.find { it.name == nm }
                val refused = o.optString("refused").takeIf { o.has("refused") && !o.isNull("refused") }
                val inspect = { st.featFocus = "feat:$nm"; render() }
                card.addView(toggleRow(label, refused ?: "", pick != null, enabled = refused == null && (picks.size < count || count == 1),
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
                if (pick != null && q != null) featQuestion(asks, pick, q)
            }
            row.addView(card, LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f).apply { marginEnd = Ui.dp(ctx, 8) })
            row.addView(asks, LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f))
            col.addView(row, Ui.matchWidth())
        }
        featDetail(col)
    }

    private fun featDetail(col: LinearLayout) {
        val focus = st.featFocus ?: return
        val (kind, nm) = focus.split(":", limit = 2).let { it[0] to it.getOrElse(1) { "" } }
        if (kind == "spell") return spellCard(col, nm, allVersions = false)
        val o = st.featSlots.flatMap { it.optJSONArray("options").objs() }.find { it.optString("name") == nm } ?: return
        val card = detailCard(col)
        para(card, nm, 17f, Ui.TEXT, bold = true, top = 0)
        para(card, o.optString("description"), 14f, Ui.TEXT_DIM, top = 6)
    }

    private fun featQuestion(into: LinearLayout, pick: PickedFeat, q: JSONObject) {
        val card = Ui.card(ctx)
        into.addView(card, Ui.matchWidth(if (into.childCount > 0) Ui.dp(ctx, 8) else 0))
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
                    .show()
            }
            box.addView(row)
        } else {
            var group: String? = null
            for (opt in q.optJSONArray("options").objs()) {
                val g = opt.optString("group").takeIf { opt.has("group") && !opt.isNull("group") }
                if (g != null && g != group) box.addView(Ui.text(ctx, g.uppercase(), 11f, Ui.TEXT_FAINT, bold = true).apply {
                    setPadding(0, Ui.dp(ctx, 8), 0, 0)
                })
                group = g
                val v = opt.optString("value")
                val on = v in pick.choice
                val spell = q.optBoolean("spells")
                box.addView(toggleRow(opt.optString("label"), "", on, enabled = count == 1 || pick.choice.size < count) {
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
        card.addView(box, Ui.matchWidth())
    }

    // --- Spells -----------------------------------------------------------------------

    private fun spellsDone(): Boolean {
        val sel = spellSel() ?: return true
        return when (spellMode()) {
            "points", "arcane_study" -> spellPointsLeft(sel) == 0
            "domain" -> st.spells.size == minOf(sel.optInt("series_picks"), domainCandidates(sel).size)
            "count" -> st.spells.size == sel.optInt("budget")
            else -> true
        }
    }

    private fun spellCosts(sel: JSONObject): Map<String, Int> =
        sel.optJSONArray("series").objs().flatMap { it.optJSONArray("versions").objs() }
            .associate { it.optString("name") to it.optInt("cost") }

    private fun spellBudget(sel: JSONObject): Int =
        sel.optJSONObject("budget_by_int")?.optInt(effective("int").coerceIn(0, 40).toString(), 0) ?: 0

    private fun spellPointsLeft(sel: JSONObject): Int {
        val costs = spellCosts(sel)
        return spellBudget(sel) - st.spells.sumOf { costs[it] ?: 0 }
    }

    private fun deityDone(): Boolean {
        val d = spellSel()?.optJSONArray("deities").objs().find { it.optString("name") == st.deity } ?: return false
        return d.optBoolean("selectable", true) && st.domains.size == (spellSel()?.optInt("max_domains") ?: 0)
    }

    private fun spellsStep(col: LinearLayout) {
        val sel = spellSel() ?: return
        when (spellMode()) {
            "points", "arcane_study" -> pointSpells(col, sel, sel.optString("mode") == "arcane_study")
            "domain" -> domainSpells(col, sel)
            "count" -> countSpells(col, sel)
        }
        st.spellFocus?.let { spellCard(col, it, allVersions = spellMode() == "domain") }
    }

    /** Fetched once per spell, from the Compendium's spell popup. */
    private val spellInfo = mutableMapOf<String, SpellInfo?>()

    /** A Cleric's series, every version: it knows each (deities.yaml → Cleric domain rules). */
    private val spellVersions = mutableMapOf<String, List<SpellInfo>>()

    /** Fetches what the description of [name] needs; a Feat's Spell choice is one version. */
    private fun focusSpell(name: String) {
        val shown = st.step
        if (shown == CreationStep.SPELLS) st.spellFocus = name
        if (shown == CreationStep.SPELLS && spellMode() == "domain") {
            if (spellVersions.containsKey(name)) return
            Session.creationSpellVersions(name) { r ->
                spellVersions[name] = r.getOrNull().orEmpty()
                if (st.step == shown) render()
            }
            return
        }
        if (spellInfo.containsKey(name)) return
        Session.compendiumSpell(name) { r ->
            spellInfo[name] = r.getOrNull()
            if (st.step == shown) render()
        }
    }

    /** "(Unlocked Cleric Level 4)" for a Tier the character doesn't have at level 1 (catalog → tier_levels). */
    private fun unlockNote(tier: Int?): String? {
        val level = cat.optJSONArray("tier_levels")?.optInt(tier ?: return null, 0) ?: return null
        if (level <= 1) return null
        return "(Unlocked ${classObj()?.optString("label") ?: "Class"} Level $level)"
    }

    private fun spellFacts(info: SpellInfo, withTier: Boolean): String = listOfNotNull(
        info.tier?.takeIf { withTier }?.let { "Tier $it" }, info.school, "Range ${info.range}",
        "Duration ${info.duration}", info.activation, info.save.takeIf { it != "—" }?.let { "Save $it" },
    ).joinToString(" · ")

    private fun spellCard(col: LinearLayout, name: String, allVersions: Boolean) {
        val card = detailCard(col)
        para(card, name, 17f, Ui.TEXT, bold = true, top = 0)
        if (allVersions) {
            val versions = spellVersions[name] ?: return para(card, "Loading…", 14f, Ui.TEXT_FAINT, top = 4)
            // Minutes or hours to cast at every version: as quick to draw as a Ritual, so a wasted pick.
            if (versions.isNotEmpty() && versions.all { LONG_CAST.containsMatchIn(it.activation) }) {
                para(card, "These spells take a long time to cast and are not ideal choices: " +
                    "they can be cast as a Ritual without picking them.", 14f, Ui.AMBER, bold = true, top = 6)
            }
            for (v in versions) {
                val line = android.text.SpannableStringBuilder("Tier ${v.tier ?: "?"} — ${v.name}")
                line.setSpan(android.text.style.ForegroundColorSpan(v.tierMin?.let { Ui.tierColor(it) } ?: Ui.TEXT), 0, line.length, 0)
                unlockNote(v.tierMin)?.let { note ->
                    val start = line.length
                    line.append("  $note")
                    line.setSpan(android.text.style.ForegroundColorSpan(Ui.TEXT_FAINT), start, line.length, 0)
                }
                card.addView(Ui.text(ctx, line, 15f, Ui.TEXT, bold = true), Ui.matchWidth(Ui.dp(ctx, 12)))
                para(card, spellFacts(v, withTier = false), 13f, HIGHLIGHT, top = 2)
                v.description?.let { para(card, it, 14f, Ui.TEXT_DIM, top = 4) }
            }
            return
        }
        if (!spellInfo.containsKey(name)) return para(card, "Loading…", 14f, Ui.TEXT_FAINT, top = 4)
        val info = spellInfo[name] ?: return
        info.tierMin?.let { (card.getChildAt(0) as? TextView)?.setTextColor(Ui.tierColor(it)) }
        para(card, spellFacts(info, withTier = true), 13f, HIGHLIGHT, top = 4)
        info.description?.let { para(card, it, 14f, Ui.TEXT_DIM, top = 8) }
        info.damage?.let { para(card, "Damage: $it", 13f, Ui.TEXT_DIM, top = 6) }
        info.channel?.let { para(card, it, 13f, Ui.TEXT_DIM, top = 6) }
    }

    private fun counter(col: LinearLayout, text: String, left: Int) {
        col.addView(Ui.text(ctx, text, 15f, if (left < 0) Ui.AMBER else if (left == 0) Ui.TEXT_DIM else Ui.GOLD, bold = true),
            Ui.matchWidth(Ui.dp(ctx, 10)))
    }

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

    /** Spell versions bought with points; Arcane Study buys a version's lower versions with it. */
    private fun pointSpells(col: LinearLayout, sel: JSONObject, arcane: Boolean) {
        val left = spellPointsLeft(sel)
        counter(col, "$left of ${spellBudget(sel)} spell points remaining", left)
        val card = Ui.card(ctx)
        for (series in sel.optJSONArray("series").objs()) {
            val versions = series.optJSONArray("versions").objs()
            card.addView(Ui.sectionHeader(ctx, series.optString("series")))
            versions.forEachIndexed { i, v ->
                val nm = v.optString("name")
                val on = nm in st.spells
                card.addView(toggleRow(nm, "Tier ${v.optInt("tier")} · ${v.optInt("cost")} point" +
                    if (v.optInt("cost") == 1) "" else "s", on, color = Ui.tierColor(v.optInt("tier"))) {
                    focusSpell(nm)
                    val names = versions.map { it.optString("name") }
                    if (on) {
                        st.spells.remove(nm)
                        if (arcane) st.spells.removeAll(names.drop(i + 1))
                    } else {
                        if (arcane) names.take(i).forEach { n -> if (n !in st.spells) st.spells.add(n) }
                        st.spells.add(nm)
                    }
                    render()
                })
            }
        }
        col.addView(card, Ui.matchWidth(Ui.dp(ctx, 6)))
    }

    private fun domainCandidates(sel: JSONObject): List<String> {
        val fromDomains = sel.optJSONArray("domains").objs().filter { it.optString("name") in st.domains }
            .flatMap { it.optJSONArray("spells").strs() }
        return (sel.optJSONArray("class_candidates").strs() + fromDomains).distinct()
    }

    /** The Cleric: a deity and its domains (none it forbids); the spell series come on the next step. */
    private fun deityStep(col: LinearLayout, sel: JSONObject) {
        val deities = sel.optJSONArray("deities").objs()
        val domains = sel.optJSONArray("domains").objs()
        col.addView(Ui.sectionHeader(ctx, "Deity"))
        col.addView(columns(deities.map { d ->
            val nm = d.optString("name")
            val open = d.optBoolean("selectable", true)
            choiceRow(nm, st.deity == nm, if (open) DOMAIN_UNALIGNED else PENALTY, bold = st.deity == nm, mark = open, strike = !open) {
                st.deityFocus = "deity:$nm"
                if (!open) return@choiceRow render()
                st.deity = nm
                st.domains.removeAll(d.optJSONArray("anathema").strs().toSet())
                st.spells.retainAll(domainCandidates(sel).toSet())
                render()
            }
        }, DEITY_COLUMNS), Ui.matchWidth())

        val deity = deities.find { it.optString("name") == st.deity }
        val favored = deity?.optJSONArray("favored").strs().toSet()
        val forbidden = deity?.optJSONArray("anathema").strs().toSet()
        val max = sel.optInt("max_domains")
        // Favored first and bold, then the rest, then the forbidden in red (shown, never picked).
        val ordered = domains.sortedBy { when (it.optString("name")) { in favored -> 0; in forbidden -> 2; else -> 1 } }
        col.addView(Ui.sectionHeader(ctx, "Domains" + progress(st.domains.size, max)))
        col.addView(columns(ordered.map { dom ->
            val nm = dom.optString("name")
            val on = nm in st.domains
            val color = when (nm) { in favored -> DOMAIN_FAVORED; in forbidden -> PENALTY; else -> DOMAIN_UNALIGNED }
            choiceRow(nm, on, color, bold = nm in favored, mark = nm !in forbidden, sub = domainAbility(dom, nm in favored)) {
                st.deityFocus = "domain:$nm"
                if (nm !in forbidden) {
                    if (on) st.domains.remove(nm) else if (st.domains.size < max) st.domains.add(nm)
                    st.spells.retainAll(domainCandidates(sel).toSet())
                }
                render()
            }
        }, DEITY_COLUMNS), Ui.matchWidth())

        val focus = st.deityFocus ?: return
        val card = detailCard(col)
        val (kind, nm) = focus.split(":", limit = 2).let { it[0] to it.getOrElse(1) { "" } }
        if (kind == "deity") {
            val d = deities.find { it.optString("name") == nm } ?: return
            deityLines(card, d)
            para(card, d.optString("description"), 14f, Ui.TEXT_DIM, top = 8)
        } else {
            val dom = domains.find { it.optString("name") == nm } ?: return
            // The chosen deity first, so its favored and forbidden domains are in view.
            deity?.let { deityLines(card, it); card.addView(View(ctx), LinearLayout.LayoutParams(1, Ui.dp(ctx, 10))) }
            para(card, nm, 17f, Ui.TEXT, bold = true, top = 0)
            when (nm) {
                in favored -> para(card, "Favored by ${st.deity}", 14f, DOMAIN_FAVORED, top = 2)
                in forbidden -> para(card, "Forbidden by ${st.deity}", 14f, PENALTY, top = 2)
            }
            domainAbility(dom, nm in favored)?.let {
                card.addView(Ui.text(ctx, android.text.SpannableStringBuilder("Domain ability: ").append(it), 14f, Ui.TEXT_DIM),
                    Ui.matchWidth(Ui.dp(ctx, 4)))
            }
            para(card, dom.optString("description"), 14f, Ui.TEXT_DIM, top = 6)
            dom.optJSONArray("spells").strs().takeIf { it.isNotEmpty() }
                ?.let { para(card, "Spells: " + it.joinToString(", "), 14f, Ui.TEXT_DIM, top = 6) }
        }
    }

    /** A deity's name, favored and forbidden domains, and its own Channel Divinity. */
    private fun deityLines(card: LinearLayout, d: JSONObject) {
        para(card, d.optString("name"), 17f, Ui.TEXT, bold = true, top = 0)
        para(card, "Favored: " + d.optJSONArray("favored").strs().joinToString(", "), 14f, DOMAIN_FAVORED, top = 4)
        para(card, "Forbidden: " + d.optJSONArray("anathema").strs().joinToString(", "), 14f, PENALTY, top = 2)
        d.optString("channel").takeIf { it.isNotBlank() && it != "null" }
            ?.let { para(card, "Unique ability (level 4): $it", 14f, HIGHLIGHT, top = 2) }
    }

    /** A domain's Channel Divinity, struck through unless the chosen deity favors the domain. */
    private fun domainAbility(dom: JSONObject, granted: Boolean): CharSequence? {
        val name = dom.optString("channel").takeIf { it.isNotBlank() && it != "null" } ?: return null
        val out = android.text.SpannableString(name)
        if (!granted) out.setSpan(android.text.style.StrikethroughSpan(), 0, name.length, 0)
        return out
    }

    /** A compact pick: a mark and a name, with [sub] under it; [onTap] for the whole row. No mark when it can't be picked. */
    private fun choiceRow(label: String, on: Boolean, color: Int, bold: Boolean, mark: Boolean = true,
                          sub: CharSequence? = null, strike: Boolean = false, onTap: () -> Unit): View {
        val row = Ui.horizontal(ctx).apply {
            gravity = Gravity.CENTER_VERTICAL
            setPadding(Ui.dp(ctx, 4), Ui.dp(ctx, 2), Ui.dp(ctx, 4), Ui.dp(ctx, 2))
        }
        row.addView(Ui.text(ctx, if (!mark) "" else if (on) "◉" else "○", 18f, if (on) Ui.GOLD else Ui.TEXT_FAINT).apply {
            gravity = Gravity.CENTER
        }, LinearLayout.LayoutParams(Ui.dp(ctx, 30), Ui.dp(ctx, 36)))
        val text = Ui.vertical(ctx)
        text.addView(Ui.text(ctx, label, 15f, color, bold = bold || on).apply {
            if (strike) paintFlags = paintFlags or android.graphics.Paint.STRIKE_THRU_TEXT_FLAG
        })
        sub?.let { text.addView(Ui.text(ctx, it, 12f, Ui.TEXT_FAINT)) }
        row.addView(text, Ui.weighted())
        Ui.makeTappable(row, ctx, onTap)
        return row
    }

    private fun domainSpells(col: LinearLayout, sel: JSONObject) {
        val picks = minOf(sel.optInt("series_picks"), domainCandidates(sel).size)
        col.addView(Ui.sectionHeader(ctx, "Spells" + progress(st.spells.size, picks)))
        col.addView(columns(domainCandidates(sel).map { nm ->
            val on = nm in st.spells
            toggleRow(nm, "", on, enabled = st.spells.size < picks, onInspect = { focusSpell(nm); render() }) {
                focusSpell(nm)
                if (on) st.spells.remove(nm) else st.spells.add(nm)
                render()
            }
        }, SPELL_COLUMNS), Ui.matchWidth())
    }

    private fun countSpells(col: LinearLayout, sel: JSONObject) {
        val budget = sel.optInt("budget")
        counter(col, "${budget - st.spells.size} of $budget spells remaining", budget - st.spells.size)
        val card = Ui.card(ctx)
        for (s in sel.optJSONArray("spells").objs()) {
            val key = s.optString("key")
            val on = key in st.spells
            val label = s.optString("label")
            card.addView(toggleRow(label, "Tier ${s.optInt("tier")}", on, enabled = st.spells.size < budget,
                onInspect = { focusSpell(label); render() }, color = Ui.tierColor(s.optInt("tier"))) {
                focusSpell(label)
                if (on) st.spells.remove(key) else st.spells.add(key)
                render()
            })
        }
        col.addView(card, Ui.matchWidth(Ui.dp(ctx, 6)))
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
        const val DEITY_COLUMNS = 4
        const val SPELL_COLUMNS = 3
        val LONG_CAST = Regex("(?i)minute|hour")
        val DOMAIN_FAVORED = 0xFFF4EDE0.toInt()
        val DOMAIN_UNALIGNED = 0xFFDCDFE4.toInt()
        val SPELL_MODES = setOf("points", "arcane_study", "domain", "count")
        /** Steps that show the server's numbers, asked for again on the way in. */
        val PREVIEWED = setOf(CreationStep.RACE, CreationStep.CLASS, CreationStep.SKILLS, CreationStep.FEATS, CreationStep.REVIEW)
        /** Steps drawn on the character sheet. */
        val SHEET_STEPS = setOf(CreationStep.RACE, CreationStep.CLASS, CreationStep.SKILLS)
        val TITLES = mapOf(
            CreationStep.RACE to "Choose Race",
            CreationStep.CLASS to "Choose Class",
            CreationStep.SKILLS to "Choose Attributes and Skills",
            CreationStep.FEATS to "Choose Feats",
            CreationStep.DEITY to "Choose Deity",
            CreationStep.SPELLS to "Choose Spells",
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
