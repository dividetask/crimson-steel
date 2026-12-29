package com.dividetask.crimsonsteel.data

import org.json.JSONArray
import org.json.JSONObject

/*
 * The Compendium as /api/compendium sends it (lib/routes/compendium_api.rb):
 * the web page's own text, as blocks (lib/doc_blocks.rb), and the rows of
 * the Spell and Class lists. docs/project/compendium.md → The tablet's
 * Compendium tab.
 */

private fun JSONArray?.objects(): List<JSONObject> =
    if (this == null) emptyList() else (0 until length()).mapNotNull { optJSONObject(it) }

private fun JSONArray?.strings(): List<String> =
    if (this == null) emptyList() else (0 until length()).map { optString(it) }

private fun JSONObject.str(key: String): String? = if (isNull(key)) null else optString(key, "").ifEmpty { null }

/** A run of text with one style. [href] is a link; [cls] a page class such as doc-missing-key. */
data class DocSpan(
    val text: String,
    val bold: Boolean = false,
    val italic: Boolean = false,
    val code: Boolean = false,
    val href: String? = null,
    val cls: String? = null,
) {
    companion object {
        fun list(a: JSONArray?): List<DocSpan> = a.objects().map {
            DocSpan(it.optString("x"), it.optBoolean("b"), it.optBoolean("i"), it.optBoolean("c"), it.str("h"), it.str("k"))
        }
    }
}

sealed class DocBlock {
    data class Heading(val level: Int, val spans: List<DocSpan>) : DocBlock()
    data class Para(val spans: List<DocSpan>, val style: String?) : DocBlock()
    data class Items(val ordered: Boolean, val items: List<List<DocBlock>>) : DocBlock()
    /** [style] is the page's class for the table, e.g. pairs-table (column pairs set apart). */
    data class Table(val rows: List<Row>, val style: String? = null) : DocBlock() {
        data class Row(val head: Boolean, val cells: List<List<DocSpan>>)
    }
    data class Code(val text: String, val lang: String?) : DocBlock()
    data class Terms(val items: List<Pair<List<DocSpan>, List<DocSpan>>>) : DocBlock()
    data class Box(val style: String, val blocks: List<DocBlock>) : DocBlock()
    data class Quote(val blocks: List<DocBlock>) : DocBlock()
    object Rule : DocBlock()

    companion object {
        fun list(a: JSONArray?): List<DocBlock> = a.objects().mapNotNull { from(it) }

        fun from(o: JSONObject): DocBlock? = when (o.optString("t")) {
            "h" -> Heading(o.optInt("level", 2), DocSpan.list(o.optJSONArray("s")))
            "p" -> Para(DocSpan.list(o.optJSONArray("s")), o.str("style"))
            "ul", "ol" -> Items(o.optString("t") == "ol",
                (0 until (o.optJSONArray("items")?.length() ?: 0)).map { list(o.optJSONArray("items")?.optJSONArray(it)) })
            "table" -> Table(o.optJSONArray("rows").objects().map { r ->
                val cells = r.optJSONArray("cells")
                Table.Row(r.optBoolean("head"), (0 until (cells?.length() ?: 0)).map { DocSpan.list(cells?.optJSONArray(it)) })
            }, o.str("style"))
            "code" -> Code(o.optString("text"), o.str("lang"))
            "dl" -> Terms(o.optJSONArray("items").objects().map {
                Pair(DocSpan.list(it.optJSONArray("term")), DocSpan.list(it.optJSONArray("def")))
            })
            "box" -> Box(o.optString("style"), list(o.optJSONArray("blocks")))
            "quote" -> Quote(list(o.optJSONArray("blocks")))
            "hr" -> Rule
            else -> null
        }
    }
}

data class CompendiumNavItem(val key: String, val label: String, val chapter: Int?, val dupe: Boolean)
data class CompendiumNavGroup(val title: String?, val items: List<CompendiumNavItem>)

data class Choice(val key: String, val label: String)

data class SpellRow(
    val name: String, val school: String, val schoolLabel: String, val tier: Int,
    val skills: List<String>, val skillsLabel: String, val save: String?,
    val range: String, val duration: String, val activation: String,
)

data class ClassRow(val key: String, val name: String, val summary: String)

sealed class CompendiumPage {
    data class Doc(val blocks: List<DocBlock>) : CompendiumPage()
    data class Spells(val title: String, val lead: String, val spells: List<SpellRow>,
                      val schools: List<Choice>, val skills: List<Choice>, val tiers: List<Int>) : CompendiumPage()
    data class Classes(val title: String, val lead: String, val classes: List<ClassRow>) : CompendiumPage()
}

data class Compendium(val view: String, val dm: Boolean, val nav: List<CompendiumNavGroup>, val page: CompendiumPage) {

    /** The nav entry on screen, for the header. */
    val current: CompendiumNavItem? get() = nav.flatMap { it.items }.find { it.key == view }

    companion object {
        fun from(j: JSONObject): Compendium {
            val p = j.optJSONObject("page") ?: JSONObject()
            val choices = { a: JSONArray? -> a.objects().map { Choice(it.optString("key"), it.optString("label")) } }
            val page = when (p.optString("kind")) {
                "spells" -> CompendiumPage.Spells(
                    p.optString("title"), p.optString("lead"),
                    p.optJSONArray("spells").objects().map {
                        SpellRow(it.optString("name"), it.optString("school"), it.optString("school_label"), it.optInt("tier"),
                            it.optJSONArray("skills").strings(), it.optString("skills_label"), it.str("save"),
                            it.optString("range"), it.optString("duration"), it.optString("activation"))
                    },
                    choices(p.optJSONArray("schools")), choices(p.optJSONArray("skills")),
                    p.optJSONArray("tiers").let { a -> (0 until (a?.length() ?: 0)).map { a!!.optInt(it) } })
                "classes" -> CompendiumPage.Classes(p.optString("title"), p.optString("lead"),
                    p.optJSONArray("classes").objects().map { ClassRow(it.optString("key"), it.optString("name"), it.optString("summary")) })
                else -> CompendiumPage.Doc(DocBlock.list(p.optJSONArray("blocks")))
            }
            val nav = j.optJSONArray("nav").objects().map { g ->
                CompendiumNavGroup(g.str("title"), g.optJSONArray("items").objects().map {
                    CompendiumNavItem(it.optString("key"), it.optString("label"),
                        if (it.isNull("chapter")) null else it.optInt("chapter"), it.optBoolean("dupe"))
                })
            }
            return Compendium(j.optString("view"), j.optBoolean("dm"), nav, page)
        }
    }
}

/** A Spell's popup (lib/spell_detail.rb); null [name] lookups answer with no spell. */
/** [{name, description}, …] as pairs. */
private fun JSONArray?.named(): List<Pair<String, String>> = this?.let { a ->
    (0 until a.length()).mapNotNull { a.optJSONObject(it) }.map { it.optString("name") to it.optString("description") }
}.orEmpty()

data class SpellInfo(
    val name: String, val school: String?, val tier: String?, val tierMin: Int?, val advanced: Boolean,
    val range: String, val duration: String, val activation: String, val save: String, val damage: String?,
    val skills: List<String>, val description: String?, val channel: String?, val items: List<String>,
    /** The School, then the Subschool: name to description. */
    val schools: List<Pair<String, String>> = emptyList(),
    /** The conditions it inflicts: name to what each does. */
    val conditions: List<Pair<String, String>> = emptyList(),
) {
    companion object {
        fun from(j: JSONObject): SpellInfo? {
            val s = j.optJSONObject("spell") ?: return null
            return SpellInfo(s.optString("name"), s.str("school"), s.str("tier"),
                if (s.isNull("tier_min")) null else s.optInt("tier_min"), s.optBoolean("advanced"),
                s.optString("range"), s.optString("duration"), s.optString("activation"), s.optString("save"),
                s.str("damage"), s.optJSONArray("skills").strings(), s.str("description"), s.str("channel"),
                s.optJSONArray("items").strings(),
                s.optJSONArray("schools").named(),
                s.optJSONArray("conditions").named())
        }
    }
}

/** A head cell of the class table: [rows] 2 fills both head rows; [span] covers that many columns. */
data class HeadCell(val text: String, val rows: Int, val span: Int)

data class ClassInfo(
    val name: String, val parentClass: String?, val armor: String, val weapons: String, val savingThrows: String,
    val skillsLine: String, val alignedSkills: List<String>, val allSkills: List<String>,
    val head: List<List<HeadCell>>, val rows: List<List<String>>, val tierNote: String,
    val features: List<Pair<Int, List<Pair<String, String>>>>, val archetypes: List<Choice>, val archetypesLead: String,
) {
    companion object {
        fun from(j: JSONObject): ClassInfo? {
            val c = j.optJSONObject("class") ?: return null
            val head = c.optJSONArray("table_head")
            val rows = c.optJSONArray("table_rows")
            return ClassInfo(c.optString("name"), c.str("parent_class"), c.optString("armor"), c.optString("weapons"),
                c.optString("saving_throws"), c.optString("skills_line"), c.optJSONArray("aligned_skills").strings(),
                c.optJSONArray("all_skills").strings(),
                (0 until (head?.length() ?: 0)).map { i ->
                    head!!.optJSONArray(i).objects().map { HeadCell(it.optString("text"), it.optInt("rows", 1), it.optInt("span", 1)) }
                },
                (0 until (rows?.length() ?: 0)).map { rows!!.optJSONArray(it).strings() },
                c.optString("tier_note"),
                c.optJSONArray("features").objects().map { g ->
                    Pair(g.optInt("level"), g.optJSONArray("abilities").objects().map { Pair(it.optString("name"), it.optString("description")) })
                },
                c.optJSONArray("archetypes").objects().map { Choice(it.optString("key"), it.optString("name")) },
                c.optString("archetypes_lead"))
        }
    }
}
