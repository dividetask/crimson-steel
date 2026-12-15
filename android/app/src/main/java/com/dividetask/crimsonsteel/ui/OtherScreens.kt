package com.dividetask.crimsonsteel.ui

import android.content.Context
import android.view.View
import com.dividetask.crimsonsteel.data.Notes
import com.dividetask.crimsonsteel.data.Scene
import com.dividetask.crimsonsteel.net.Session

/**
 * Chronicle notes this Character can see, grouped by chapter, each with its
 * pictures. Tap a note to read it full screen in large type (pinch to zoom,
 * drag to pan); tap a picture to see it full screen (T-02).
 */
class NotesScreen(ctx: Context, onError: (Throwable) -> Unit) : LiveScreen<Notes>(ctx, onError) {

    override fun fetch(done: (Result<Pair<Notes, String>>) -> Unit) = Session.notes(done)

    override fun build(d: Notes): View {
        val col = Ui.vertical(ctx, 12)
        if (d.notes.isEmpty()) {
            col.addView(Ui.text(ctx, "No notes yet.", 15f, Ui.TEXT_DIM))
            return col
        }
        var chapter: Int? = -1
        for (n in d.notes) {
            if (n.chapter != chapter) {
                chapter = n.chapter
                val label = n.chapterName?.let { "Chapter ${n.chapter}: $it" } ?: n.chapter?.let { "Chapter $it" } ?: "Unfiled"
                col.addView(Ui.sectionHeader(ctx, label + if (n.chapter == d.currentChapter) " (current)" else ""))
            }
            val card = Ui.card(ctx)
            card.addView(Ui.text(ctx, n.title.ifBlank { "(untitled)" }, 16f, Ui.TEXT, bold = true))
            if (n.type == "creature") card.addView(Ui.text(ctx, "Character of interest", 12f, Ui.GOLD))
            if (n.body.isNotBlank()) {
                card.addView(Ui.text(ctx, n.body, 14f, Ui.TEXT_DIM).apply {
                    maxLines = 2
                    ellipsize = android.text.TextUtils.TruncateAt.END
                    setPadding(0, Ui.dp(ctx, 6), 0, 0)
                })
            }
            if (n.images.isNotEmpty()) {
                val pics = Ui.horizontal(ctx)
                for (path in n.images) {
                    pics.addView(remoteImage(ctx, path).apply {
                        Ui.makeTappable(this, ctx) { ZoomLayout.picture(ctx, path) }
                    }, android.widget.LinearLayout.LayoutParams(Ui.dp(ctx, 96), Ui.dp(ctx, 96)).apply { marginEnd = Ui.dp(ctx, 8) })
                }
                card.addView(pics, Ui.matchWidth(Ui.dp(ctx, 8)))
            }
            Ui.makeTappable(card, ctx) { openNote(n) }
            col.addView(card, Ui.matchWidth(Ui.dp(ctx, 8)))
        }
        return col
    }

    /** The whole note in large type, its pictures under it; the DM tablet adds the DM's text. */
    private fun openNote(n: com.dividetask.crimsonsteel.data.Note) {
        val page = Ui.vertical(ctx, 20)
        page.addView(Ui.text(ctx, n.title.ifBlank { "(untitled)" }, 28f, Ui.TEXT, bold = true))
        if (n.body.isNotBlank()) page.addView(Ui.text(ctx, n.body, 21f, Ui.TEXT).apply { setLineSpacing(0f, 1.2f) },
            Ui.matchWidth(Ui.dp(ctx, 12)))
        if (n.dmBody.isNotBlank()) {
            page.addView(Ui.text(ctx, "DM", 15f, Ui.GOLD, bold = true), Ui.matchWidth(Ui.dp(ctx, 16)))
            page.addView(Ui.text(ctx, n.dmBody, 21f, Ui.TEXT).apply { setLineSpacing(0f, 1.2f) }, Ui.matchWidth(Ui.dp(ctx, 4)))
        }
        for (path in n.images) page.addView(remoteImage(ctx, path).apply { adjustViewBounds = true }, Ui.matchWidth(Ui.dp(ctx, 16)))
        ZoomLayout.show(ctx, page, tall = true)
    }
}

/** What is in play right now: the Chronicle entries the DM has made active, plus the in-game time. */
class SceneScreen(ctx: Context, onError: (Throwable) -> Unit) : LiveScreen<Scene>(ctx, onError) {

    override fun fetch(done: (Result<Pair<Scene, String>>) -> Unit) = Session.scene(done)

    override fun build(d: Scene): View {
        val col = Ui.vertical(ctx, 12)
        col.addView(Ui.text(ctx, d.chapter ?: d.campaign ?: "Current scene", 22f, Ui.TEXT, bold = true))
        d.time?.let { col.addView(Ui.text(ctx, it, 13f, Ui.GOLD), Ui.matchWidth(Ui.dp(ctx, 2))) }
        if (d.combatActive) col.addView(Ui.text(ctx, "In combat — see Initiative", 13f, Ui.DIE_FAIL, bold = true),
            Ui.matchWidth(Ui.dp(ctx, 4)))

        if (d.entries.isEmpty()) {
            col.addView(Ui.text(ctx, "Nothing in the scene yet.", 15f, Ui.TEXT_DIM), Ui.matchWidth(Ui.dp(ctx, 14)))
            return col
        }
        val people = d.entries.filter { it.type == "creature" }
        val things = d.entries.filter { it.type != "creature" }
        if (things.isNotEmpty()) {
            col.addView(Ui.sectionHeader(ctx, "Scene"))
            for (e in things) col.addView(entryCard(e.title, e.body), Ui.matchWidth(Ui.dp(ctx, 6)))
        }
        if (people.isNotEmpty()) {
            col.addView(Ui.sectionHeader(ctx, "Present"))
            for (e in people) col.addView(entryCard(e.title, e.body), Ui.matchWidth(Ui.dp(ctx, 6)))
        }
        return col
    }

    private fun entryCard(title: String, body: String): View = Ui.card(ctx).apply {
        if (title.isNotBlank()) addView(Ui.text(ctx, title, 16f, Ui.TEXT, bold = true))
        if (body.isNotBlank()) addView(Ui.text(ctx, body, 14f, Ui.TEXT_DIM).apply { setLineSpacing(0f, 1.15f) })
    }
}
