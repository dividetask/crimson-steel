package com.dividetask.crimsonsteel.data

import org.json.JSONObject
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

/** The app reads /api/compendium as lib/routes/compendium_api.rb writes it. */
class CompendiumTest {
    private val nav = """[{"title":null,"items":[{"key":"dice_resolution","label":"Dice Resolution","href":"/compendium?view=dice_resolution","chapter":2,"dupe":false},
        {"key":"glossary","label":"Glossary","href":"/compendium?view=glossary","chapter":null,"dupe":false}]},
        {"title":"Common Rules (DM)","items":[{"key":"common","label":"Coverage","href":"/compendium?view=common","chapter":null,"dupe":true}]}]"""

    @Test fun readsTheTextBlocks() {
        val c = Compendium.from(JSONObject("""{"ok":true,"view":"dice_resolution","dm":true,"nav":$nav,"page":{"kind":"doc","blocks":[
            {"t":"h","level":1,"s":[{"x":"Dice"}]},
            {"t":"box","style":"doc-player","blocks":[{"t":"p","style":"doc-player-tag","s":[{"x":"Player-facing"}]},
              {"t":"p","s":[{"x":"Roll "},{"x":"d6","c":true},{"x":" see ","i":true},{"x":"here","h":"/compendium?view=glossary","b":true}]}]},
            {"t":"ul","items":[[{"t":"p","s":[{"x":"one"}]}],[{"t":"p","s":[{"x":"two"}]}]]},
            {"t":"table","rows":[{"head":true,"cells":[[{"x":"A"}],[{"x":"B"}]]},{"head":false,"cells":[[{"x":"1"}],[]]}],"style":"catalog-table pairs-table"},
            {"t":"code","text":"flowchart LR\n  A --> B","lang":"mermaid"},
            {"t":"dl","items":[{"term":[{"x":"Ace"}],"def":[{"x":"a 6"}]}]},
            {"t":"hr"},{"t":"quote","blocks":[]},{"t":"unknown"}]}}"""))

        assertEquals("dice_resolution", c.view)
        assertEquals(2, c.current?.chapter)
        assertEquals(listOf(null, "Common Rules (DM)"), c.nav.map { it.title })
        assertTrue(c.nav[1].items[0].dupe)
        val blocks = (c.page as CompendiumPage.Doc).blocks
        assertEquals(8, blocks.size)
        assertEquals(DocBlock.Heading(1, listOf(DocSpan("Dice"))), blocks[0])
        val box = blocks[1] as DocBlock.Box
        assertEquals("doc-player", box.style)
        assertEquals("doc-player-tag", (box.blocks[0] as DocBlock.Para).style)
        assertEquals(listOf(DocSpan("Roll "), DocSpan("d6", code = true), DocSpan(" see ", italic = true),
            DocSpan("here", bold = true, href = "/compendium?view=glossary")), (box.blocks[1] as DocBlock.Para).spans)
        assertEquals(2, (blocks[2] as DocBlock.Items).items.size)
        val table = blocks[3] as DocBlock.Table
        assertTrue(table.rows[0].head)
        assertEquals("catalog-table pairs-table", table.style)
        assertEquals(emptyList<DocSpan>(), table.rows[1].cells[1])
        assertEquals(DocBlock.Code("flowchart LR\n  A --> B", "mermaid"), blocks[4])
        assertEquals("Ace", (blocks[5] as DocBlock.Terms).items[0].first[0].text)
        assertEquals(DocBlock.Rule, blocks[6])
    }

    @Test fun readsTheSpellList() {
        val c = Compendium.from(JSONObject("""{"view":"spells","dm":false,"nav":$nav,"page":{"kind":"spells","title":"Spells","lead":"Every spell.",
            "spells":[{"name":"Heal Petty Wounds","school":"pneumancy","school_label":"Pneumancy","tier":0,"skills":["healing"],
              "skills_label":"Healing","save":null,"range":"Touch","duration":"","activation":"Main Action"}],
            "schools":[{"key":"pneumancy","label":"Pneumancy"}],"skills":[{"key":"healing","label":"Healing"}],"tiers":[0,1,2,3,4,5]}}"""))
        val p = c.page as CompendiumPage.Spells
        assertEquals("Heal Petty Wounds", p.spells[0].name)
        assertNull(p.spells[0].save)
        assertEquals(listOf("healing"), p.spells[0].skills)
        assertEquals(6, p.tiers.size)
        assertNull(c.current)
    }

    @Test fun readsTheClassPopup() {
        val c = ClassInfo.from(JSONObject("""{"ok":true,"class":{"name":"Wizard","parent_class":null,"armor":"None","weapons":"Simple",
            "saving_throws":"Intelligence","skills_line":"Gain 2.","aligned_skills":["Arcana"],"all_skills":[],
            "table_head":[[{"text":"Level","rows":2},{"text":"Spells Known","span":2}],[{"text":"Tier 1"},{"text":"Tier 2"}]],
            "table_rows":[["1st","2","—"]],"tier_note":"","features":[{"level":1,"abilities":[{"name":"Arcane Study","description":"Study."}]}],
            "archetypes":[{"key":"ranger","name":"Ranger"}],"archetypes_lead":"On reaching level 3…"}}"""))!!
        assertNull(c.parentClass)
        assertEquals(HeadCell("Level", 2, 1), c.head[0][0])
        assertEquals(HeadCell("Spells Known", 1, 2), c.head[0][1])
        assertEquals(listOf("1st", "2", "—"), c.rows[0])
        assertEquals(Pair("Arcane Study", "Study."), c.features[0].second[0])
        assertEquals(Choice("ranger", "Ranger"), c.archetypes[0])
        assertNull(ClassInfo.from(JSONObject("""{"ok":true,"class":null}""")))
    }

    @Test fun readsASpellPopup() {
        val s = SpellInfo.from(JSONObject("""{"ok":true,"name":"X","spell":{"name":"X","school":null,"tier":"0–2","tier_min":0,
            "advanced":true,"range":"—","duration":"—","activation":"Main Action","save":"DEX","damage":null,"skills":[],
            "description":null,"channel":null,"items":["Scroll"]}}"""))!!
        assertNull(s.school)
        assertEquals("0–2", s.tier)
        assertTrue(s.advanced)
        assertNull(SpellInfo.from(JSONObject("""{"ok":true,"name":"Nope","spell":null}""")))
    }
}
