package com.dividetask.crimsonsteel.ui

import android.app.AlertDialog
import android.app.Dialog
import android.content.Context
import android.view.ViewGroup
import android.view.Window
import android.widget.Button
import android.widget.LinearLayout
import android.widget.ScrollView
import com.dividetask.crimsonsteel.data.Initiative
import com.dividetask.crimsonsteel.net.Session

/**
 * The DM tablet sets the Phase by tapping the Initiative tab's title
 * (docs/project/android_app.md → Phase). Combat starts a fight after the
 * fudge pop-up; leaving Combat during a fight asks first, and ends it.
 * Social Encounter then asks which Scene, or none (docs/project/scenes.md).
 */
object PhaseDialog {

    fun show(ctx: Context, done: () -> Unit) {
        Session.initiative { r ->
            val d = r.getOrNull()?.first ?: return@initiative
            if (d.phases.isEmpty()) return@initiative
            val labels = d.phases.map { (key, label) -> if (key == d.phase) "$label  ✓" else label }
            AlertDialog.Builder(ctx, android.R.style.Theme_DeviceDefault_Dialog_Alert)
                .setTitle("Phase")
                .setItems(labels.toTypedArray()) { _, i -> pick(ctx, d, d.phases[i].first, done) }
                .setNegativeButton("Cancel", null)
                .show()
        }
    }

    private fun pick(ctx: Context, d: Initiative, phase: String, done: () -> Unit) {
        when {
            phase == "social" && d.scenes.isNotEmpty() -> pickScene(ctx, d, done)
            phase == d.phase && (phase != "combat" || d.combatActive) -> Unit
            phase == "combat" && !d.combatActive -> fudge(ctx, d, done)
            d.combatActive -> AlertDialog.Builder(ctx, android.R.style.Theme_DeviceDefault_Dialog_Alert)
                .setTitle("End combat?")
                .setMessage("Changing the Phase ends the fight.")
                .setPositiveButton("End combat") { _, _ -> send(ctx, phase, emptyMap(), done) }
                .setNegativeButton("Cancel", null)
                .show()
            else -> send(ctx, phase, emptyMap(), done)
        }
    }

    /** None, or one of the active Scenes; the current one is ticked. */
    private fun pickScene(ctx: Context, d: Initiative, done: () -> Unit) {
        val choices = listOf<Int?>(null) + d.scenes.map { it.first }
        val labels = listOf("None") + d.scenes.map { it.second }
        val current = if (d.phase == "social") d.sceneId else -1
        AlertDialog.Builder(ctx, android.R.style.Theme_DeviceDefault_Dialog_Alert)
            .setTitle("Scene")
            .setItems(choices.mapIndexed { i, id -> if (id == current) "${labels[i]}  ✓" else labels[i] }.toTypedArray()) { _, i ->
                val go = { send(ctx, "social", emptyMap(), done, scene = choices[i], withScene = true) }
                if (d.combatActive) AlertDialog.Builder(ctx, android.R.style.Theme_DeviceDefault_Dialog_Alert)
                    .setTitle("End combat?")
                    .setMessage("Changing the Phase ends the fight.")
                    .setPositiveButton("End combat") { _, _ -> go() }
                    .setNegativeButton("Cancel", null)
                    .show()
                else go()
            }
            .setNegativeButton("Cancel", null)
            .show()
    }

    private fun send(ctx: Context, phase: String, places: Map<Int, Int>, done: () -> Unit,
                     scene: Int? = null, withScene: Boolean = false, map: Int? = null) =
        Session.dmPhase(phase, places, scene, withScene, map) { r ->
            r.onFailure { android.widget.Toast.makeText(ctx, "Not sent: ${it.message}", android.widget.Toast.LENGTH_SHORT).show() }
            done()
        }

    /** Each creature, rolled as it falls or placed in the turn order (encounter_design.md → Fudged Initiative). */
    private fun fudge(ctx: Context, d: Initiative, done: () -> Unit) {
        val dialog = Dialog(ctx, android.R.style.Theme_DeviceDefault_Dialog_NoActionBar)
        dialog.requestWindowFeature(Window.FEATURE_NO_TITLE)
        val root = Ui.vertical(ctx, 18).apply {
            background = Ui.rounded(Ui.BG, Ui.dpf(ctx, 14f), Ui.SURFACE_HI, Ui.dp(ctx, 1))
        }
        root.addView(Ui.text(ctx, "Start Combat", 22f, Ui.GOLD, bold = true), Ui.matchWidth())
        // The fight's Map, or none (0); the one shown now is picked to begin with.
        val maps = listOf(0 to "No map") + d.maps
        var map = d.activeMapId?.takeIf { id -> d.maps.any { it.first == id } } ?: 0
        val mapRow = Ui.horizontal(ctx).apply { gravity = android.view.Gravity.CENTER_VERTICAL }
        mapRow.addView(Ui.text(ctx, "Map", 16f, Ui.TEXT), Ui.weighted())
        val mapButton = Ui.text(ctx, maps.first { it.first == map }.second, 16f, Ui.GOLD, bold = true).apply {
            setPadding(Ui.dp(ctx, 12), Ui.dp(ctx, 10), Ui.dp(ctx, 12), Ui.dp(ctx, 10))
            background = Ui.rounded(Ui.SURFACE, Ui.dpf(ctx, 8f), Ui.GOLD, Ui.dp(ctx, 1))
        }
        Ui.makeTappable(mapButton, ctx) {
            AlertDialog.Builder(ctx, android.R.style.Theme_DeviceDefault_Dialog_Alert)
                .setTitle("Map")
                .setItems(maps.map { it.second }.toTypedArray()) { _, i -> map = maps[i].first; mapButton.text = maps[i].second }
                .show()
        }
        mapRow.addView(mapButton)
        root.addView(mapRow, Ui.matchWidth(Ui.dp(ctx, 8)))
        val list = Ui.vertical(ctx)
        val places = mutableMapOf<Int, Int>()
        val n = d.order.size
        // The button fudges the creature's place; unfudged, it is rolled (author, 2026-12-16: "Fudge", not "Roll").
        val choices = listOf("No fudge") + (1..n).map { ordinal(it) }
        for (e in d.order) {
            val row = Ui.horizontal(ctx)
            row.addView(Ui.text(ctx, e.name, 16f, e.tier?.let { Ui.tierColor(it) } ?: Ui.TEXT), Ui.weighted())
            val place = Ui.text(ctx, "Fudge", 16f, Ui.GOLD, bold = true).apply {
                setPadding(Ui.dp(ctx, 12), Ui.dp(ctx, 10), Ui.dp(ctx, 12), Ui.dp(ctx, 10))
                background = Ui.rounded(Ui.SURFACE, Ui.dpf(ctx, 8f), Ui.GOLD, Ui.dp(ctx, 1))
            }
            Ui.makeTappable(place, ctx) {
                AlertDialog.Builder(ctx, android.R.style.Theme_DeviceDefault_Dialog_Alert)
                    .setTitle(e.name)
                    .setItems(choices.toTypedArray()) { _, i ->
                        if (i == 0) places.remove(e.combatantId) else places[e.combatantId] = i
                        place.text = if (i == 0) "Fudge" else choices[i]
                    }
                    .show()
            }
            row.addView(place)
            list.addView(row, Ui.matchWidth(Ui.dp(ctx, 6)))
        }
        val scroll = ScrollView(ctx).apply { addView(list) }
        root.addView(scroll, LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, 0, 1f).apply { topMargin = Ui.dp(ctx, 8) })
        val buttons = Ui.horizontal(ctx).apply { gravity = android.view.Gravity.END }
        buttons.addView(Button(ctx).apply { text = "Cancel"; setOnClickListener { dialog.dismiss() } })
        buttons.addView(Button(ctx).apply {
            text = "Start Combat"
            setTextColor(Ui.GOLD)
            setOnClickListener { dialog.dismiss(); send(ctx, "combat", places, done, map = map) }
        })
        root.addView(buttons, Ui.matchWidth(Ui.dp(ctx, 10)))
        dialog.setContentView(root)
        dialog.window?.setLayout((ctx.resources.displayMetrics.widthPixels * 0.94f).toInt(),
            (ctx.resources.displayMetrics.heightPixels * 0.8f).toInt())
        dialog.window?.setBackgroundDrawableResource(android.R.color.transparent)
        dialog.show()
    }

    private fun ordinal(n: Int): String {
        val suffix = if (n % 100 in 11..13) "th" else when (n % 10) { 1 -> "st"; 2 -> "nd"; 3 -> "rd"; else -> "th" }
        return "$n$suffix"
    }
}
