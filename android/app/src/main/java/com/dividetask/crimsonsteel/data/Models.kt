package com.dividetask.crimsonsteel.data

import com.dividetask.crimsonsteel.dice.DiceConfig
import com.dividetask.crimsonsteel.dice.RollSpec
import org.json.JSONArray
import org.json.JSONObject

/*
 * What the server sends (lib/routes/api.rb). Each type parses itself from the
 * API's JSON; missing optional fields fall back to empty values so a newer or
 * older server never crashes the app.
 */

private inline fun <T> JSONArray?.mapObjects(f: (JSONObject) -> T): List<T> =
    if (this == null) emptyList() else (0 until length()).mapNotNull { optJSONObject(it) }.map(f)

private fun JSONObject.optIntOrNull(key: String): Int? = if (has(key) && !isNull(key)) optInt(key) else null

private fun JSONObject.optStringOrNull(key: String): String? =
    if (has(key) && !isNull(key)) optString(key).takeIf { it.isNotEmpty() } else null

private fun JSONArray?.stringList(): List<String> =
    if (this == null) emptyList() else (0 until length()).map { optString(it) }

/** [npc]: an NPC in the encounter, on the DM tablet's Character bar. */
data class CharacterRef(val id: Int, val name: String, val npc: Boolean = false)

/** What a tablet that plays nobody may pick (docs/project/device_assignment.md → Picking on the tablet). */
data class DeviceChoice(val key: String, val label: String,
                        /** A Character on another tablet that is on: picking it takes it away. */
                        val taken: Boolean = false)

/** A tablet in the DM tablet's Devices list, and what it plays. */
data class DmDevice(val id: String, val short: String, val label: String, val value: String, val on: Boolean, val mine: Boolean)

data class DmDevices(val devices: List<DmDevice>, val options: List<DeviceChoice>) {
    companion object {
        fun from(j: JSONObject) = DmDevices(
            j.optJSONArray("devices").mapObjects {
                DmDevice(it.optString("id"), it.optString("short"), it.optString("label"), it.optString("value"),
                    it.optBoolean("on", false), it.optBoolean("mine", false))
            },
            j.optJSONArray("options").mapObjects { DeviceChoice(it.optString("key"), it.optString("label")) })
    }
}

/**
 * The newest app build on the server: its file's version ("v0.040"), the commit it was built
 * from when the build automation committed it, and [build], the version name that APK calls
 * itself ("v0.040 a (7bca)"): this app's own when it is that very build.
 */
data class AppRelease(val version: String, val commit: String?, val build: String? = null)

data class Hello(val campaign: String, val device: String, val character: CharacterRef?, val diceColor: Int? = null,
                 /** A DM device: the app shows the website's DM pages. */
                 val dm: Boolean = false,
                 val app: AppRelease? = null,
                 /** The server's own hotspot, by name, when this phone reached it over that hotspot. */
                 val hotspot: String? = null,
                 /** With [hotspot]: what rejoins it (net/HotspotHold). */
                 val hotspotPassword: String? = null, val hotspotBssid: String? = null,
                 /** The DM marked this device "New character": the app builds one (docs/project/player_creation.md). */
                 val newCharacter: Boolean = false,
                 /** Levels the character is below the DM's: the app levels up first (docs/project/level_up.md). */
                 val levelsOwed: Int = 0,
                 /** The DM asked for the character to be rebuilt (docs/project/rebuild_characters.md). */
                 val rebuild: Boolean = false,
                 /** The Initiative tab's title, after the Phase (Initiative, Encounter, Loot…). */
                 val tabTitle: String = "Initiative",
                 /** A Shared tablet: the Characters it plays (docs/project/device_assignment.md → Shared tablets); null otherwise. */
                 val shared: List<CharacterRef>? = null,
                 /** The DM tablet, even while it views as a Character ([dm] is then false). */
                 val dmTablet: Boolean = false,
                 /** The DM tablet's Character bar: every Player Character; null on any other device. */
                 val characters: List<CharacterRef>? = null,
                 /** The tablet plays nobody yet: what it may pick. Null once it plays someone. */
                 val choices: List<DeviceChoice>? = null) {
    companion object {
        fun from(j: JSONObject) = Hello(
            choices = j.optJSONArray("choices")?.let { a ->
                a.mapObjects { DeviceChoice(it.optString("key"), it.optString("label"), it.optBoolean("taken", false)) }
            },
            tabTitle = j.optStringOrNull("tab_title") ?: "Initiative",
            shared = j.optJSONArray("shared")?.let { a -> a.mapObjects { CharacterRef(it.optInt("id"), it.optString("name")) } },
            campaign = j.optString("campaign"),
            device = j.optString("device"),
            character = j.optJSONObject("character")?.let { CharacterRef(it.optInt("id"), it.optString("name")) },
            dm = j.optBoolean("dm", false),
            dmTablet = j.optBoolean("dm_tablet", false),
            characters = j.optJSONArray("characters")?.let { a -> a.mapObjects { CharacterRef(it.optInt("id"), it.optString("name"), it.optBoolean("npc")) } },
            newCharacter = j.optBoolean("new_character", false),
            levelsOwed = j.optInt("levels_owed", 0),
            rebuild = j.optBoolean("rebuild", false),
            diceColor = com.dividetask.crimsonsteel.ui.Ui.parseHex(j.optStringOrNull("dice_color")),
            hotspot = j.optStringOrNull("hotspot"),
            hotspotPassword = j.optStringOrNull("hotspot_password"),
            hotspotBssid = j.optStringOrNull("hotspot_bssid"),
            app = j.optJSONObject("app")?.let { a ->
                a.optStringOrNull("version")?.let { AppRelease(it, a.optStringOrNull("commit"), a.optStringOrNull("build")) }
            },
        )
    }
}

/** A dice colour on offer in Settings; [takenBy] names whoever else has it. */
data class DiceColorOption(val key: String, val name: String, val color: Int, val takenBy: String?)
data class DiceColors(val mine: String, val options: List<DiceColorOption>) {
    companion object {
        fun from(j: JSONObject) = DiceColors(
            mine = j.optString("color"),
            options = j.optJSONArray("options").mapObjects {
                DiceColorOption(it.optString("key"), it.optString("name"),
                    com.dividetask.crimsonsteel.ui.Ui.parseHex(it.optString("hex")) ?: com.dividetask.crimsonsteel.ui.Ui.DICE_DEFAULT,
                    it.optStringOrNull("taken_by"))
            },
        )
    }
}

fun rollSpecFrom(j: JSONObject?): RollSpec? {
    if (j == null) return null
    val bpl = j.optJSONArray("bonus_penalty_list")
    val mods = if (bpl == null) emptyList() else (0 until bpl.length()).mapNotNull { i ->
        bpl.optJSONArray(i)?.let { Pair(it.optString(0), it.optInt(1)) }
    }
    return RollSpec(
        name = j.optString("name"),
        diceCount = j.optInt("dice_count"),
        tn = j.optInt("tn"),
        startingValue = j.optInt("starting_value"),
        baseTn = j.optInt("base_tn"),
        bonusPenaltyList = mods,
        ranks = j.optInt("ranks"),
        prowess = if (j.has("prowess") && !j.isNull("prowess")) j.optInt("prowess") else null,
        loreAny = j.optBoolean("lore_any"),
        fumbleThreshold = if (j.has("fumble_threshold") && !j.isNull("fumble_threshold")) j.optInt("fumble_threshold") else DiceConfig.FUMBLE_THRESHOLD,
    )
}

data class Meter(val current: Int, val max: Int) {
    companion object {
        fun from(j: JSONObject?, maxKey: String = "max") =
            j?.let { Meter(it.optInt("current"), it.optInt(maxKey)) }
    }
}

/** A table inside a [StatMath]: every cell is text. */
data class MathTable(val head: List<String>, val rows: List<List<String>>, val foot: List<String>)

/**
 * The math behind one number on the sheet (the "?" on the Sheet tab). The
 * server writes every line (lib/sheet_math.rb); the app shows it as it comes.
 */
data class StatMath(val title: String, val lines: List<String>, val table: MathTable?, val note: String?) {
    companion object {
        fun from(j: JSONObject?): StatMath? {
            if (j == null) return null
            return StatMath(
                title = j.optString("title"),
                lines = strings(j.optJSONArray("lines")),
                table = j.optJSONObject("table")?.let { t ->
                    val rows = t.optJSONArray("rows")
                    MathTable(
                        head = strings(t.optJSONArray("head")),
                        rows = if (rows == null) emptyList() else (0 until rows.length()).map { strings(rows.optJSONArray(it)) },
                        foot = strings(t.optJSONArray("foot")),
                    )
                },
                note = j.optStringOrNull("note"),
            )
        }

        /** Keyed as the server keys them: "hp", "mana", "combat_pool"… */
        fun mapFrom(j: JSONObject?): Map<String, StatMath> {
            if (j == null) return emptyMap()
            val out = mutableMapOf<String, StatMath>()
            for (key in j.keys()) from(j.optJSONObject(key))?.let { out[key] = it }
            return out
        }

        private fun strings(a: JSONArray?): List<String> =
            if (a == null) emptyList() else (0 until a.length()).map { a.optString(it) }
    }
}

/** One line of a [VitalCard]; style is highlight, small, minor, moderate or major. */
data class CardLine(val text: String, val style: String)

/** level 2: a smaller heading, under the card's first. */
data class CardSection(val title: String, val blurb: String?, val lines: List<CardLine>, val level: Int = 1)

/** A heading and its text from the player's manual, behind a pop-up's "?". */
data class ManualText(val heading: String, val text: String)

/** The pop-up behind a vital on the sheet; the server words it all (lib/sheet_cards.rb). */
data class VitalCard(val sections: List<CardSection>, val manual: ManualText?) {
    companion object {
        fun mapFrom(j: JSONObject?): Map<String, VitalCard> {
            if (j == null) return emptyMap()
            val out = mutableMapOf<String, VitalCard>()
            for (key in j.keys()) {
                val c = j.optJSONObject(key) ?: continue
                out[key] = VitalCard(
                    sections = c.optJSONArray("sections").mapObjects { s ->
                        CardSection(s.optString("title"), s.optStringOrNull("blurb"),
                            s.optJSONArray("lines").mapObjects { CardLine(it.optString("text"), it.optString("style")) },
                            s.optInt("level", 1))
                    },
                    manual = c.optJSONObject("manual")?.let { ManualText(it.optString("heading"), it.optString("text")) },
                )
            }
            return out
        }
    }
}

data class SheetAttribute(
    val key: String, val label: String, val score: Int, val check: RollSpec?, val save: RollSpec?,
    val math: StatMath? = null, val checkMath: StatMath? = null, val saveMath: StatMath? = null,
    /** Raised / lowered by spells, items or damage (beyond base, racial, inherent and feats). */
    val up: Boolean = false, val down: Boolean = false,
    /** "19 base + 2 inherent + 1 Enhancement - 4 damage". */
    val parts: String = "",
    /** The Save's Proficiency Category ("Aligned") and ranks. */
    val saveRate: String? = null, val saveRanks: Int = 0,
    /** What the Attribute is, from the player's manual. */
    val description: String? = null,
)

data class SheetSkill(
    val key: String, val name: String, val attribute: String, val ranks: Int,
    val trained: Boolean, val dice: Int, val bonus: Int, val roll: RollSpec?,
    val math: StatMath? = null,
    /** Proficiency Category letter: "A", "U" or "O"; null when untrained. */
    val rate: String? = null,
    /** "Prowess 8 (4 Wisdom + 4 ranks)". */
    val prowess: String? = null,
    /** "+1 Competency +1 Guidance". */
    val bonusParts: String = "",
    /** A spell or item adds to it. */
    val benefited: Boolean = false,
    val prowessValue: Int? = null,
)

fun sheetSkillFrom(j: JSONObject) = SheetSkill(
    j.optString("key"), j.optString("name"), j.optString("attribute"),
    j.optInt("ranks"), j.optBoolean("trained"), j.optInt("dice"), j.optInt("bonus"),
    rollSpecFrom(j.optJSONObject("roll")), StatMath.from(j.optJSONObject("math")),
    j.optStringOrNull("rate"), j.optStringOrNull("prowess"), j.optString("bonus_parts"), j.optBoolean("benefited"),
    j.optIntOrNull("prowess_value"),
)

data class SheetCondition(val name: String, val detail: String)

/** A known Spell as its pop-up shows it: Range / Duration / Activation / Save, then the description. */
data class SpellCard(val name: String, val meta: String, val description: String,
                     val school: String? = null, val skills: String = "")

data class SpellGroup(val tier: Int, val names: List<String>, val details: List<SpellCard> = emptyList())

/** A carried Ritual book and the spells inscribed in it; [families]: the same by Spell group. */
data class Spellbook(val name: String, val groups: List<SpellGroup>, val families: List<SpellFamily> = emptyList())

/**
 * A Spell group — the catalog Spell whose versions these are (Lesser Ward,
 * Ward → Ward) — with its description; one of a single version goes by that
 * version's name. A Ritual's versions also carry what drawing it takes.
 */
data class SpellFamily(val key: String, val name: String, val tier: Int, val description: String, val versions: List<FamilyVersion>,
                       val icon: String? = null)

data class FamilyVersion(val card: SpellCard, val tier: Int, val time: String = "", val gold: Int = 0, val mana: Int = 0,
                         val allowed: Boolean = true)

fun spellFamilies(a: JSONArray?): List<SpellFamily> = a.mapObjects { f ->
    SpellFamily(f.optString("key"), f.optString("name"), f.optInt("tier"), f.optString("description"),
        f.optJSONArray("versions").mapObjects { c ->
            FamilyVersion(SpellCard(c.optString("name"), c.optString("meta"), c.optString("description"),
                c.optStringOrNull("school"), c.optString("skills")), c.optInt("tier"), c.optString("time"),
                c.optInt("gold"), c.optInt("mana"), if (c.has("allowed")) c.optBoolean("allowed") else true)
        }, f.optStringOrNull("icon"))
}

private fun spellGroups(a: JSONArray?) = a.mapObjects {
    SpellGroup(it.optInt("tier"), it.optJSONArray("names").stringList(),
        it.optJSONArray("details").mapObjects { c -> SpellCard(c.optString("name"), c.optString("meta"), c.optString("description"),
            c.optStringOrNull("school"), c.optString("skills")) })
}

data class SkillCategory(val name: String, val skills: List<SheetSkill>)

/** [pending]: something still to do, such as Feats left to choose. */
data class Ability(val name: String, val description: String, val pending: Boolean = false)

data class Sheet(
    val id: Int,
    val name: String,
    val player: String,
    val summary: String,
    val tier: Int?,
    val hp: Meter?,
    val tempHp: Int,
    val mana: Meter?,
    val toxicity: Meter?,
    val damageReduction: Int,
    val damageResilience: Int,
    val speed: Int,
    val attributes: List<SheetAttribute>,
    val skills: List<SheetSkill>,
    val abilities: List<Ability>,
    val combatPool: Int? = null,
    /** The math behind each vital, by the server's key ("hp", "mana", "combat_pool"…). */
    val math: Map<String, StatMath> = emptyMap(),
    /** The pop-up behind each vital, keyed as [math]. */
    val cards: Map<String, VitalCard> = emptyMap(),
    /** Levels the DM has granted that this player has yet to take ([LevelUpStep]). */
    val levelsToTake: Int = 0,
    /** The Spot Check's aspects still to confirm on the player's own sheet: skills, feats, spells. */
    val spotChecks: List<String> = emptyList(),
    val afflictions: List<SheetAffliction> = emptyList(),
    /** Opened on the DM tablet: any creature's sheet ([followingTurn]: the acting creature's, by default). */
    val dmView: Boolean = false,
    /** On the DM tablet: the dice colour of a Roll made from this sheet. */
    val diceColor: Int? = null,
    val followingTurn: Boolean = false,
    val initiativeDice: Int? = null,
    /** "Tier 2, Level 6 Halfling Bard 2/Cleric 4". */
    val title: String = "",
    /** Server paths: the map token and the sheet's picture. */
    val icon: String? = null,
    val portrait: String? = null,
    val conditions: List<SheetCondition> = emptyList(),
    val inventory: Inventory? = null,
    val spells: List<SpellGroup> = emptyList(),
    val perceptionDice: Int? = null,
    val perceptionBonus: Int = 0,
    val perceptionProwess: Int? = null,
    val spellbooks: List<Spellbook> = emptyList(),
    /** A Cleric's Sacred Rites: the Invocation rituals they can cast without a book. */
    val prayers: List<SpellGroup> = emptyList(),
    val prayerFamilies: List<SpellFamily> = emptyList(),
) {
    companion object {
        fun from(j: JSONObject): Sheet {
            val v = j.optJSONObject("vitals") ?: JSONObject()
            return Sheet(
                id = j.optInt("id"),
                name = j.optString("name"),
                player = j.optString("player"),
                summary = j.optString("summary"),
                tier = j.optIntOrNull("tier"),
                hp = Meter.from(v.optJSONObject("hp")),
                tempHp = v.optInt("temp_hp"),
                mana = Meter.from(v.optJSONObject("mana")),
                toxicity = Meter.from(v.optJSONObject("toxicity"), maxKey = "threshold"),
                damageReduction = v.optInt("damage_reduction"),
                damageResilience = v.optInt("damage_resilience"),
                speed = j.optInt("speed"),
                attributes = j.optJSONArray("attributes").mapObjects {
                    SheetAttribute(it.optString("key"), it.optString("label"), it.optInt("score"),
                        rollSpecFrom(it.optJSONObject("check")), rollSpecFrom(it.optJSONObject("save")),
                        StatMath.from(it.optJSONObject("math")), StatMath.from(it.optJSONObject("check_math")),
                        StatMath.from(it.optJSONObject("save_math")),
                        it.optBoolean("up"), it.optBoolean("down"), it.optString("parts"),
                        it.optStringOrNull("save_rate"), it.optInt("save_ranks"), it.optStringOrNull("description"))
                },
                skills = j.optJSONArray("skills").mapObjects { sheetSkillFrom(it) },
                abilities = j.optJSONArray("abilities").mapObjects { Ability(it.optString("name"), it.optString("description"), it.optBoolean("pending")) },
                combatPool = v.optIntOrNull("combat_pool"),
                math = StatMath.mapFrom(v.optJSONObject("math")),
                cards = VitalCard.mapFrom(v.optJSONObject("cards")),
                levelsToTake = j.optInt("levels_to_take"),
                spotChecks = j.optJSONArray("spot_checks").stringList(),
                afflictions = j.optJSONArray("afflictions").mapObjects {
                    SheetAffliction(it.optString("name"), it.optString("category"), it.optIntOrNull("tier"),
                        it.optInt("potency"), it.optString("save"), it.optString("effect"), it.optIntOrNull("next_round"))
                },
                dmView = j.optBoolean("dm_view"),
                diceColor = com.dividetask.crimsonsteel.ui.Ui.parseHex(j.optStringOrNull("dice_color")),
                followingTurn = j.optBoolean("following_turn"),
                initiativeDice = j.optIntOrNull("initiative_dice"),
                title = j.optString("title"),
                icon = j.optStringOrNull("icon"),
                portrait = j.optStringOrNull("portrait"),
                conditions = j.optJSONArray("conditions").mapObjects { SheetCondition(it.optString("name"), it.optString("detail")) },
                inventory = j.optJSONObject("inventory")?.let { Inventory.from(it) },
                spells = spellGroups(j.optJSONArray("spells")),
                spellbooks = j.optJSONArray("spellbooks").mapObjects {
                    Spellbook(it.optString("name"), spellGroups(it.optJSONArray("groups")), spellFamilies(it.optJSONArray("families")))
                },
                prayerFamilies = spellFamilies(j.optJSONArray("prayer_families")),
                prayers = spellGroups(j.optJSONArray("prayers")),
                perceptionProwess = j.optIntOrNull("perception_prowess"),
                perceptionDice = j.optJSONObject("perception")?.optIntOrNull("dice"),
                perceptionBonus = j.optJSONObject("perception")?.optInt("bonus") ?: 0,
            )
        }
    }
}

/** The sheets the DM tablet can open, in groups ("In this encounter", "Player Characters", "Everyone else"). */
data class DmSheetGroup(val label: String, val sheets: List<Pair<String, String>>) {
    companion object {
        fun list(j: JSONObject) = j.optJSONArray("groups").mapObjects { g ->
            DmSheetGroup(g.optString("label"), g.optJSONArray("sheets").mapObjects { Pair(it.optString("id"), it.optString("name")) })
        }
    }
}

/** An Affliction on the Character: "a failed save: [effect]"; [nextRound] when it next resolves. */
data class SheetAffliction(val name: String, val category: String, val tier: Int?, val potency: Int,
                           val save: String, val effect: String, val nextRound: Int?)

// --- Level up ------------------------------------------------------------------

data class LevelUpOption(val value: String, val label: String, val group: String?,
                         /** A Class the character has levels in: how many. */
                         val held: Int? = null,
                         /** Ticked to start with (the Skills an Archetype picks anew). */
                         val selected: Boolean = false,
                         /** A Feat's text. */
                         val detail: String? = null,
                         /** A Skill's rate for the Class: aligned, unaligned, opposed. */
                         val rate: String? = null,
                         /** A Set Skill (lore_): trained for a subject. */
                         val set: Boolean = false,
                         /** A spell's Tier; what buying it costs, its series and the version it replaces. */
                         val tier: Int? = null, val cost: Int? = null, val series: String? = null,
                         val replaces: String? = null,
                         /** A spell learned later: the class level it opens at. */
                         val unlockLevel: Int? = null,
                         /** A spell the Class must buy: ticked from the start and never unticked. */
                         val required: Boolean = false)

/** An attribute on an "Attribute +N" question: before the level, the Tier's rise and the picks so far. */
data class LevelUpAttribute(val key: String, val label: String, val was: Int, val tier: Int, val chosen: Int)

/** [kind]: "one" (one of [options]), "many" (exactly [count] of them) or "text" (a typed name). */
data class LevelUpQuestion(val title: String, val kind: String, val count: Int, val options: List<LevelUpOption>,
                           val attributes: List<LevelUpAttribute> = emptyList(),
                           /** A rebuilt character's old pick ("many": joined by ";"). */
                           val suggested: String? = null,
                           /** What the question belongs to, for the title: "Choose Class". */
                           val stage: String? = null,
                           /** Skills to train (the Skills screen), spells to pick or buy (the spell screen). */
                           val skills: Boolean = false, val spells: Boolean = false,
                           /** A "buy" question: the points to spend; buying a version takes its lower ones too. */
                           val points: Int = 0, val lowerFirst: Boolean = false,
                           /** The Class the Skills or spells are for, and the level of it being taken. */
                           val classKey: String? = null, val classLevel: Int = 1,
                           /** The Archetype of [classKey] the character has, if any. */
                           val archetype: String? = null,
                           /** An "attributes" question: what a pick adds, and what a second pick of one attribute adds. */
                           val bonus: Int = 0, val again: Int = 0,
                           /** Versatile Performance: the trained Skills its Perform covers, recommended to drop. */
                           val dropped: List<String> = emptyList(),
                           /** A "deity" question: the deities, domains and max_domains, as New Character has them. */
                           val deitySel: JSONObject? = null,
                           /** A Spot Check: answering with the pick shown first ends it (its button reads Confirm). */
                           val last: Boolean = false,
                           /** Spells the Class learns at later levels: shown greyed, never picked. */
                           val later: List<LevelUpOption> = emptyList())

/**
 * Where the answers so far lead (POST /api/level_up): the next [question], or
 * none once the levels can be taken. [answers] are those the server let stand;
 * [sheet] is the character as they leave it.
 */
data class LevelUpStep(val answers: List<String>, val summary: List<String>, val question: LevelUpQuestion?,
                       val error: String?, val owed: Int = 1, val sheet: JSONObject? = null,
                       /** A Spot Check with nothing left to ask: what confirming would change, a line each. */
                       val changes: List<String>? = null) {
    companion object {
        fun from(j: JSONObject) = LevelUpStep(
            answers = j.optJSONArray("answers").stringList(),
            summary = j.optJSONArray("summary").stringList(),
            question = j.optJSONObject("question")?.let { q ->
                LevelUpQuestion(q.optString("title"), q.optString("kind"), q.optInt("count", 1),
                    q.optJSONArray("options").mapObjects { option(it) },
                    q.optJSONArray("attributes").mapObjects {
                        LevelUpAttribute(it.optString("key"), it.optString("label"), it.optInt("was"), it.optInt("tier"), it.optInt("chosen"))
                    },
                    q.optStringOrNull("suggested"), q.optStringOrNull("stage"),
                    skills = q.optBoolean("skills", false), spells = q.optBoolean("spells", false),
                    points = q.optInt("points", 0), lowerFirst = q.optBoolean("lower_first", false),
                    classKey = q.optStringOrNull("class_key"), classLevel = q.optInt("class_level", 1),
                    archetype = q.optStringOrNull("archetype"),
                    bonus = q.optInt("bonus", 0), again = q.optInt("again", 0),
                    dropped = q.optJSONArray("dropped").stringList(),
                    deitySel = q.optJSONObject("deity_sel"), last = q.optBoolean("last", false),
                    later = q.optJSONArray("later").mapObjects { option(it) })
            },
            error = j.optStringOrNull("error"),
            owed = j.optInt("owed", 1),
            sheet = j.optJSONObject("sheet"),
            changes = if (j.has("changes") && !j.isNull("changes")) j.optJSONArray("changes").stringList() else null,
        )

        private fun option(it: JSONObject) = LevelUpOption(it.optString("value"), it.optString("label"), it.optStringOrNull("group"),
            held = if (it.has("held")) it.optInt("held") else null,
            selected = it.optBoolean("selected", false), detail = it.optStringOrNull("detail"),
            rate = it.optStringOrNull("rate"), set = it.optBoolean("set", false),
            tier = if (it.has("tier")) it.optInt("tier") else null,
            cost = if (it.has("cost")) it.optInt("cost") else null,
            series = it.optStringOrNull("series"), replaces = it.optStringOrNull("replaces"),
            unlockLevel = if (it.has("unlock_level")) it.optInt("unlock_level") else null,
            required = it.optBoolean("required", false))
    }
}

// --- Inventory -----------------------------------------------------------------

data class InventoryRow(
    val index: Int, val name: String, val category: String, val quantity: Int,
    val equipped: Boolean, val equippable: Boolean,
    /** Server path of the item's picture. */
    val icon: String? = null,
    val description: String = "",
    /** "+1 Wrathful Longbow" for an Item with a name of its own; null otherwise. */
    val kind: String? = null,
    /** What it does by the rules: a magic weapon's +X and enchantment, an Armor's reduction ([ItemMechanics]). */
    val mechanics: List<String> = emptyList(),
    /** Magic items get a blue glow behind their icon. */
    val magic: Boolean = false,
    /** What an Equip must unequip first (equip rules, T-07); null when nothing is in the way. */
    val equipBlock: EquipBlock? = null,
) {
    /** Tattoos are part of the skin: never discarded. */
    val discardable: Boolean get() = category != "Tattoo"
}

/** [choose]: unequipping any one of [unequip] is enough; otherwise all of them. */
data class EquipBlock(val message: String, val choose: Boolean, val unequip: List<Int>) {
    companion object {
        fun from(j: JSONObject?) = j?.let { b ->
            EquipBlock(b.optString("message"), b.optBoolean("choose"),
                b.optJSONArray("unequip")?.let { a -> (0 until a.length()).map { a.optInt(it) } } ?: emptyList())
        }
    }
}

data class Inventory(
    val creatureId: Int,
    val manageable: Boolean,
    val equipped: List<InventoryRow>,
    val carried: List<InventoryRow>,
    val sellPile: List<InventoryRow>,
) {
    companion object {
        private fun rows(a: JSONArray?) = a.mapObjects {
            InventoryRow(it.optInt("index"), it.optString("name"), it.optString("category"),
                it.optInt("quantity", 1), it.optBoolean("equipped"), it.optBoolean("equippable"),
                it.optStringOrNull("icon"), it.optString("description"), it.optStringOrNull("kind"),
                it.optJSONArray("mechanics").stringList(), it.optBoolean("magic"),
                EquipBlock.from(it.optJSONObject("equip_block")))
        }

        fun from(j: JSONObject) = Inventory(
            creatureId = j.optInt("creature_id"),
            manageable = j.optBoolean("manageable", true),
            equipped = rows(j.optJSONArray("equipped")),
            carried = rows(j.optJSONArray("inventory")),
            sellPile = rows(j.optJSONArray("sell")),
        )
    }
}

// --- Initiative and turn ---------------------------------------------------------

enum class ActionCategory(val key: String, val label: String) {
    MAIN("main", "Main Action"),
    BONUS("bonus", "Bonus Action"),
    FREE("free", "Free Action"),
    /** A Spell cast as a Reaction: also offered on the other creatures' turns. */
    REACTION("reaction", "Reaction"),
    MINUTE("minute", "1 minute");

    companion object {
        fun of(key: String) = entries.find { it.key == key } ?: MAIN
    }
}

data class DiceChoice(val dice: Int, val poolCost: Int, val affordable: Boolean)

/** The skill a turn option rolls: e.g. Nature, 6 dice, +2. */
data class SkillView(val name: String, val dice: Int, val bonus: Int)

/** A Skill a spell may be cast with: [key] is sent back with the request. */
data class SkillChoice(val key: String, val name: String, val dice: Int, val bonus: Int)

data class TurnOption(
    val key: String,
    val label: String,
    /** The action's own name without a verb (e.g. "Fire Dart", "Longbow"). */
    val name: String,
    /** Spell Tier for casts and items (the name is coloured by it); null otherwise. */
    val tier: Int?,
    val skill: SkillView?,
    /** Flat Combat Pool surcharge on top of one die per die (a weapon's Speed). */
    val speed: Int,
    /** Spells and Items: what it is pointed at — "creature", "self", "object", "area" or "point" (no save). Null otherwise. */
    val target: String? = null,
    val kind: String,
    val category: ActionCategory,
    val detail: String,
    val dice: List<DiceChoice>,
    val poolCost: Int?,
    val manaCost: Int,
    val disabledReason: String?,
    /** Attacks: a ranged weapon (listed under Ranged, not Melee). */
    val ranged: Boolean = false,
    /** A sound tied to the action (e.g. "/sounds/RAGE_AGAIN.mp3"), played on the device by a button. */
    val sound: String? = null,
    /** Magic toxicity it adds to the user (a potion); 0 when none. */
    val toxicity: Int = 0,
    /** Spells: the catalog description, shown on the card. */
    val description: String = "",
    /** Combatants the target picker leaves out: whom a Spell being retargeted is aimed at now, and a strike's own caster. */
    val notTargets: List<Int> = emptyList(),
    /** A Bard's spell: the Perform Skills it may be cast with (the first is the default); empty when there is no choice. */
    val skills: List<SkillChoice> = emptyList(),
    /** Spells: the Spell group it is a version of, for the grid of Spell tiles ([groupName], [groupDescription]). */
    val group: String? = null,
    val groupName: String = "",
    val groupDescription: String = "",
    /** Spells: its own icon and its Spell group's (spell_icons.yaml); Consumables: the item's; null when it has none. */
    val icon: String? = null,
    val groupIcon: String? = null,
    /** Spells: "Range 30 ft · Duration 1 minute · Save Wisdom", under each version of a Spell group. */
    val meta: String = "",
    /** Consumables: how many are carried (the tile's ×N). */
    val quantity: Int = 1,
    /** An active Spell's own actions (strike, Retarget, channel, End…): that Spell, whose one tile they share. */
    val tileSpell: String? = null,
    /** An active Spell's strike: what it costs now ("Free attack", "2 left", "Main Action"). */
    val strikeCost: String? = null,
    /** An action ending an Ability (End Rage): [icon] is the Ability's, shown greyed. */
    val iconEnded: Boolean = false,
) {
    val isEndTurn: Boolean get() = kind == "end_turn"

    /** A conjured weapon's attack (Spiritual Weapon): the Spell it strikes with, or null. */
    val strikeSpell: String? get() = key.takeIf { it.startsWith("strike:") }?.removePrefix("strike:")

    /** Needs a creature picked in the app: an Attack, or a Spell / Item aimed at someone. */
    val needsTarget: Boolean get() = kind == "attack" || target == "creature"

    /** What the confirm button says: "Cast Fire Dart", "Attack with Longbow", "Move"… */
    val actionText: String
        get() = when (kind) {
            "cast" -> "Cast $name"
            "attack" -> "Attack with $name"
            "item", "special" -> "Use $name"
            "end_turn" -> "End my turn"
            else -> name
        }
}

data class TurnRequest(
    val id: String, val label: String, val category: ActionCategory,
    val dice: Int?, val poolCost: Int, val manaCost: Int,
) {
    val summary: String
        get() = buildString {
            append(label)
            if (dice != null) append(" — $dice dice")
            append(" (pool $poolCost")
            if (manaCost > 0) append(", mana $manaCost")
            append(")")
        }

    companion object {
        fun list(a: JSONArray?) = a.mapObjects {
            TurnRequest(it.optString("id"), it.optString("label"), ActionCategory.of(it.optString("category")),
                it.optIntOrNull("dice"), it.optInt("pool_cost"), it.optInt("mana_cost"))
        }
    }
}

/** Someone an attack can target (enemies first). */
data class TargetChoice(val combatantId: Int, val name: String, val enemy: Boolean, val dying: Boolean, val self: Boolean = false,
                        /** An ally's magic toxicity, against their threshold; null for an enemy. */
                        val toxicity: Meter? = null)

/** One answer a prompt offers. Options sharing a [group] with a [dice] count form one dice picker. */
data class PromptOption(
    val value: String, val label: String, val summary: String,
    val group: String, val groupLabel: String, val dice: Int?, val disabled: Boolean,
    /** Luck: "help" (a reroll for them) or "hinder" (against them); null otherwise. */
    val tone: String? = null,
    /** Combat Pool dice spent on top of [dice]: a parrying weapon's Speed. */
    val speed: Int = 0,
    /** Why it cannot be picked, when the server says ("Your reaction on this action went to …"). */
    val reason: String? = null,
)

/** GET /api/prompts, asked from any tab: the steps waiting on this player and what the DM committed lately. */
data class PromptsNews(val prompts: List<Prompt>, val news: List<NewsItem>, val tableClears: Int? = null,
                       val damage: List<DamageItem> = emptyList(),
                       /** DM tablet: requests and players' Rolls waiting on the DM's Approve. */
                       val dmWaiting: Int = 0) {
    companion object {
        fun from(j: JSONObject) = PromptsNews(Prompt.list(j.optJSONArray("prompts")), NewsItem.list(j.optJSONArray("news")),
            j.optIntOrNull("table_clears"), DamageItem.list(j.optJSONArray("damage")), j.optInt("dm_waiting"))
    }
}

/** Damage done in the last minute, for the damage cards (docs/project/action_flow.md → Damage cards). */
data class DamageItem(val id: Int, val text: String, val afflictions: List<String>, val ageSeconds: Int, val yours: Boolean) {
    companion object {
        fun list(a: JSONArray?) = a.mapObjects {
            val aff = it.optJSONArray("afflictions")
            DamageItem(it.optInt("id"), it.optString("text"),
                if (aff == null) emptyList() else (0 until aff.length()).map { i -> aff.optString(i) },
                it.optInt("age_seconds"), it.optBoolean("yours"))
        }
    }
}

/** The dice a roll prompt asks for, already worked out by the server (TN after both sides' bonuses). */
data class PromptRoll(
    val name: String, val diceCount: Int, val tn: Int, val startingValue: Int,
    val positiveReroll: Int, val negativeReroll: Int,
    /** The DM's fudge (never shown): the dice are landed in that band before Luck. */
    val fudge: String? = null,
    /** A Condition's reroll: "successes" (every Success) or "criticals" (every Ace), and the Condition's name. */
    val conditionReroll: String? = null, val conditionRerollLabel: String? = null,
    /** The DM has not approved it yet: it cannot be rolled (docs/project/action_flow.md → Fudging). */
    val locked: Boolean = false,
    /** Shown before the builder reaches the Rolls: the TN is not known yet ("TN ?"). */
    val tnUnknown: Boolean = false,
)

/** One Roll of an action, for the overview on a roll prompt: who rolls what, how many dice, at what TN. */
data class RollLine(
    val taskId: String, val owner: String, val name: String, val diceCount: Int, val tn: Int,
    val startingValue: Int, val positiveReroll: Int, val negativeReroll: Int, val status: String, val summary: String?,
    /** What is rolled in words ("Arcana", "Dodging", "Wisdom save") and its own bonus. */
    val what: String = "", val bonus: Int = 0,
    /** Once rolled: the dice as thrown, any Luck rerolls (null where unchanged), the final dice and Successes. */
    val dice: List<Int>? = null, val rerolled: List<Int?>? = null, val final: List<Int>? = null, val successes: Int? = null,
    /** The roller's dice colour, the same on every phone (null from an older server). */
    val color: Int? = null,
    /** What a 1 counts for: −1, or 0 for a Damage Rider. */
    val failureModifier: Int = -1,
    /** What an Ace counts for; null is the usual (an emotional effect's count more). */
    val criticalModifier: Int? = null,
    /** A weapon's Damage Rider (e.g. Vicious), rolled after the attack lands. */
    val rider: Boolean = false,
    /** A weapon's extra dice ("Flaming dice", "+1 dice"): thrown with the attack, by the same Roll button. */
    val extra: Boolean = false,
    /** A Condition's reroll: "successes" (every Success) or "criticals" (every Ace), and the Condition's name. */
    val conditionReroll: String? = null, val conditionRerollLabel: String? = null,
    /** The Roll's Circumstance (the DM's modifier included), shown to its roller (T-13). */
    val circumstance: Int = 0,
    /** The DM has yet to approve it (and set its modifiers). */
    val locked: Boolean = false,
    /** The weapon an attack's Roll is made with ("Gary Axe"); null for other Rolls. */
    val title: String? = null,
    /** Its Bonuses and Penalties but Circumstance, by Type, for the Pending Roll card's breakdown. */
    val bonuses: List<Pair<String, Int>> = emptyList(),
    /** A weapon's extra dice: their flavor (an enchantment's Damage Type), or Enhancement when plain. */
    val flavor: DiceFlavor? = null,
) {
    val rolled: Boolean get() = final != null
}

/** [type] null: Enhancement dice (no enchantment). [note]: what the Damage Type does, in a line. */
data class DiceFlavor(val type: String?, val label: String, val note: String?)

private fun JSONArray?.ints(): List<Int>? = this?.let { a -> (0 until a.length()).map { a.optInt(it) } }
private fun JSONArray?.intsOrNull(): List<Int?>? = this?.let { a -> (0 until a.length()).map { if (a.isNull(it)) null else a.optInt(it) } }

/** One Roll of an action as the server sends it (a roll prompt's all_rolls, or a shared action). */
fun rollLine(it: JSONObject) = RollLine(it.optString("task_id"), it.optString("owner"), it.optString("name"), it.optInt("dice_count"),
    it.optInt("tn"), it.optInt("starting_value"), it.optInt("positive_reroll"), it.optInt("negative_reroll"),
    it.optString("status"), it.optStringOrNull("summary"),
    what = it.optString("what"), bonus = it.optInt("bonus"),
    dice = it.optJSONArray("dice").ints(), rerolled = it.optJSONArray("rerolled").intsOrNull(),
    final = it.optJSONArray("final").ints(), successes = it.optIntOrNull("successes"),
    color = com.dividetask.crimsonsteel.ui.Ui.parseHex(it.optStringOrNull("color")),
    failureModifier = if (it.has("failure_modifier") && !it.isNull("failure_modifier")) it.optInt("failure_modifier") else -1,
    criticalModifier = it.optIntOrNull("critical_modifier"),
    rider = it.optBoolean("rider"), extra = it.optBoolean("extra"),
    conditionReroll = it.optStringOrNull("condition_reroll"), conditionRerollLabel = it.optStringOrNull("condition_reroll_label"),
    circumstance = it.optInt("circumstance"), locked = it.optBoolean("locked"),
    title = it.optStringOrNull("title"),
    bonuses = it.optJSONArray("bonuses")?.let { a ->
        (0 until a.length()).mapNotNull { i -> a.optJSONArray(i)?.let { p -> p.optString(0) to p.optInt(1) } }
    } ?: emptyList(),
    flavor = it.optJSONObject("flavor")?.let { f -> DiceFlavor(f.optStringOrNull("type"), f.optString("label"), f.optStringOrNull("note")) })

/** What a committed action did ("Garroth Vask hit Wolf…"); [yours] when this player took it. */
data class NewsItem(val flowId: String, val text: String, val yours: Boolean) {
    companion object {
        fun list(a: JSONArray?) = a.mapObjects { NewsItem(it.optString("flow_id"), it.optString("text"), it.optBoolean("yours")) }
    }
}

/**
 * A committed action in the History (GET /api/history): what it did, and its
 * Rolls as this player was shown them. [round]: "Round 2", or null outside combat.
 */
data class HistoryEntry(val flowId: String, val text: String, val actionLine: String, val round: String?,
                        val yours: Boolean, val rolls: List<RollLine>) {
    companion object {
        fun list(a: JSONArray?) = a.mapObjects {
            HistoryEntry(it.optString("flow_id"), it.optString("text"), it.optString("action_line"), it.optStringOrNull("round"),
                it.optBoolean("yours"), it.optJSONArray("rolls").mapObjects { r -> rollLine(r) })
        }
    }
}

/**
 * An action whose Rolls the DM just shared (Confirm): every phone in combat
 * throws them once. [version] goes up each time the DM shares again.
 */
/** What just happened (docs/project/action_flow.md → Latest): an action and its dice, and what it did once committed. */
data class Latest(val action: SharedAction, val text: String?, val yours: Boolean)

data class SharedAction(val flowId: String, val version: Int, val actionLine: String, val rolls: List<RollLine>,
                        val headline: String? = null,
                        /** The DM committed it: nothing more will happen in it (its card may be closed). */
                        val done: Boolean = false)

/**
 * A step of an attack waiting on this player (docs/project/action_flow.md):
 * choose a defense, shield an ally, use Luck, or roll. [status] is "waiting"
 * (answer it) or "submitted" (sent; the DM's Confirm shares it).
 */
data class Prompt(
    val flowId: String, val taskId: String, val kind: String, val step: String,
    val title: String, val body: String, val status: String, val summary: String?,
    val options: List<PromptOption>, val roll: PromptRoll?,
    /** Every Roll of the action (roll prompts only), the player's own included. */
    val allRolls: List<RollLine> = emptyList(),
    /** Roll prompts: the action from this player's side, e.g. "Casting Fire Dart at Wolf". */
    val headline: String? = null,
    /** The prompt's heading: "Garroth Vask Attacks Wolf with Great Sword". */
    val actionLine: String? = null,
    /** Luck prompts: how much Luck the player has. */
    val luckRemaining: Int? = null,
    /** Roll prompts not rollable yet: what they wait on ("Goblin deciding on defence"). */
    val waitingFor: String? = null,
    /** A defense prompt with nothing to pick: "Cannot dodge (flatfooted)" / "(no dice)". */
    val cannot: String? = null,
) {
    val waiting: Boolean get() = status == "waiting"

    companion object {
        fun list(a: JSONArray?) = a.mapObjects { p ->
            Prompt(
                flowId = p.optString("flow_id"), taskId = p.optString("task_id"), kind = p.optString("kind"),
                step = p.optString("step"), title = p.optString("title"), body = p.optString("body"),
                status = p.optString("status"), summary = p.optStringOrNull("summary"),
                options = p.optJSONArray("options").mapObjects {
                    PromptOption(it.optString("value"), it.optString("label"), it.optString("summary"),
                        it.optString("group"), it.optString("group_label"), it.optIntOrNull("dice"), it.optBoolean("disabled"),
                        it.optStringOrNull("tone"), it.optInt("speed"), it.optStringOrNull("disabled_reason"))
                },
                roll = p.optJSONObject("roll")?.let {
                    PromptRoll(it.optString("name"), it.optInt("dice_count"), it.optInt("tn"), it.optInt("starting_value"),
                        it.optInt("positive_reroll"), it.optInt("negative_reroll"), it.optStringOrNull("fudge"),
                        it.optStringOrNull("condition_reroll"), it.optStringOrNull("condition_reroll_label"),
                        it.optBoolean("locked"), it.optBoolean("tn_unknown"))
                },
                allRolls = p.optJSONArray("all_rolls").mapObjects { rollLine(it) },
                headline = p.optStringOrNull("headline"),
                actionLine = p.optStringOrNull("action_line"),
                luckRemaining = p.optIntOrNull("luck_remaining"),
                waitingFor = p.optStringOrNull("waiting_for"),
                cannot = p.optStringOrNull("cannot"),
            )
        }
    }
}

/** One of this player's own attacks in progress, for the status lines. */
data class FlowStatus(val flowId: String, val stage: String, val summary: String, val poolCost: Int, val steps: List<FlowStep>,
                      val kind: String = "", val category: String? = null,
                      /** Mana a cast spends once committed. */
                      val manaCost: Int = 0) {
    /** A Main Action that is not a weapon attack: ends a full round attack. */
    val breaksFullRound: Boolean get() = kind != "attack" && category in setOf("main", "minute")
    val isMainAction: Boolean get() = category == "main" || category == "minute"
}
data class FlowStep(
    val step: String, val owner: String, val status: String, val summary: String?,
    /** A roll's dice once it is in (drawn coloured by result). */
    val dice: List<Int>? = null, val rerolled: List<Int?>? = null, val final: List<Int>? = null,
    val successes: Int? = null, val tn: Int = 0, val startingValue: Int = 0,
)

/** The game's date and time of day for the Downtime bar; [title] is the Scene's name, else the Phase's. */
data class Clock(val date: String, val minute: Int, val title: String) {
    companion object {
        fun from(j: JSONObject?) = j?.let { Clock(it.optString("date"), it.optInt("minute"), it.optString("title")) }
    }
}

data class InitiativeEntry(
    val combatantId: Int, val name: String, val isPc: Boolean,
    val acting: Boolean, val isYou: Boolean, val initiative: String?,
    /** Player Characters' Tier, for the name's colour (null for others). */
    val tier: Int? = null,
    /** Their turn is over this Round. */
    val acted: Boolean = false,
    val pool: Stat? = null, val hp: Stat? = null, val mana: Stat? = null,
    /** Conditions, or null when they are hidden from players. */
    val conditions: List<String>? = null,
    val hpBar: HpBar? = null,
    val initiativeDice: List<Int> = emptyList(),
    /** The turn order's conditions, shown to everyone: Afflictions without Potency, Unaware, Helpless, Flatfooted… */
    val states: List<String> = emptyList(),
)

/**
 * The Combat Tracker's HP bar: what is left, then Minor, Moderate and Major
 * damage, each a percent of max HP. [hp] / [max] only on the DM tablet.
 */
data class HpBar(val current: Float, val minor: Float, val moderate: Float, val major: Float,
                 val hp: Int? = null, val max: Int? = null) {
    companion object {
        fun from(j: JSONObject?): HpBar? = j?.let {
            HpBar(it.optDouble("current").toFloat(), it.optDouble("minor").toFloat(),
                it.optDouble("moderate").toFloat(), it.optDouble("major").toFloat(),
                it.optIntOrNull("hp"), it.optIntOrNull("max"))
        }
    }
}

/** A value on a Status row; [hidden] when players may not see it (shown as "?"). */
data class Stat(val current: Int, val max: Int, val hidden: Boolean = false) {
    companion object {
        fun from(j: JSONObject?): Stat? = j?.let {
            if (it.optBoolean("hidden")) Stat(0, 0, true)
            else Stat(if (it.has("current")) it.optInt("current") else it.optInt("remaining"), it.optInt("max"))
        }
    }
}

/** A rectangle or ellipse between two corners, in grid squares. */
data class MapShape(val ellipse: Boolean, val x0: Float, val y0: Float, val x1: Float, val y1: Float, val texture: String? = null) {
    companion object {
        fun from(j: JSONObject): MapShape? {
            val p = j.optJSONArray("points") ?: return null
            if (p.length() < 2) return null
            val a = p.optJSONArray(0) ?: return null
            val b = p.optJSONArray(1) ?: return null
            return MapShape(j.optString("shape") == "ellipse",
                minOf(a.optDouble(0), b.optDouble(0)).toFloat(), minOf(a.optDouble(1), b.optDouble(1)).toFloat(),
                maxOf(a.optDouble(0), b.optDouble(0)).toFloat(), maxOf(a.optDouble(1), b.optDouble(1)).toFloat(),
                j.optStringOrNull("texture"))
        }
    }
}

/** [color]: the ring — the owning player's dice colour, or the DM's. */
data class MapToken(val x: Float, val y: Float, val size: Float, val label: String, val image: String?, val combatantId: Int?,
                    val color: Int? = null, val tier: Int? = null,
                    /** Taken out by damage (Dying, Dead, an attribute at 0): drawn with an X. */
                    val down: Boolean = false)

/** The Scene card on the Initiative tab (GET /api/initiative → scene). [dmBody] on the DM tablet only. */
data class SceneView(
    val title: String, val image: String?, val body: String, val dmBody: String?, val map: MapSnapshot?,
) {
    companion object {
        fun from(j: JSONObject) = SceneView(
            j.optString("title"), j.optStringOrNull("image"), j.optString("body"), j.optStringOrNull("dm_body"),
            j.optJSONObject("map")?.let { MapSnapshot.from(it) },
        )
    }
}

/** The Active Map as a player sees it (GET /api/initiative → map). Units are grid squares. */
data class MapSnapshot(
    val width: Int, val height: Int, val image: String?,
    val tokens: List<MapToken>, val terrain: List<MapShape>, val fog: List<MapShape>,
) {
    companion object {
        fun from(j: JSONObject) = MapSnapshot(
            width = j.optInt("width").coerceAtLeast(1), height = j.optInt("height").coerceAtLeast(1),
            image = j.optStringOrNull("image"),
            tokens = j.optJSONArray("tokens").mapObjects {
                MapToken(it.optDouble("x").toFloat(), it.optDouble("y").toFloat(), it.optDouble("size", 1.0).toFloat(),
                    it.optString("label"), it.optStringOrNull("image"), it.optIntOrNull("combatant_id"),
                    com.dividetask.crimsonsteel.ui.Ui.parseHex(it.optStringOrNull("color")), it.optIntOrNull("tier"),
                    it.optBoolean("down"))
            },
            terrain = j.optJSONArray("terrain").mapObjects { MapShape.from(it) }.filterNotNull(),
            fog = j.optJSONArray("fog").mapObjects { MapShape.from(it) }.filterNotNull(),
        )
    }
}

/** A player's request waiting on the DM tablet: an action (with a fudge for its roll) or a plain request (a Move). */
data class DmRequest(val kind: String, val id: String, val actor: String, val text: String, val fudge: Boolean,
                     /** A public check: what its roll's Circumstance amounts to (null: not known yet — an action). */
                     val circumstance: Int? = null,
                     /** Lore (any): the Lores the DM picks from (key to label); the player never sees which. */
                     val loreOptions: List<Pair<String, String>> = emptyList()) {
    val isAction: Boolean get() = kind == "action"
    /** A public check from a player's sheet: approving lets their phone roll it. */
    val isCheck: Boolean get() = kind == "check"
    val isGive: Boolean get() = kind == "give"
}

/** A Roll of an action in progress as the DM sees it; [fudge] is set while a player's Roll may still be fudged. */
data class DmRoll(val taskId: String, val owner: String, val name: String, val status: String, val by: String?,
                  val successes: Int?, val final: List<Int>?, val tn: Int, val fudge: String?,
                  /** The player cannot roll it until the DM approves. */
                  val locked: Boolean = false,
                  /** The Roll's Circumstance, while the DM may still set it (null after). */
                  val circumstance: Int? = null)

/** A line of the damage screen on the DM's page; [key] is set when the tablet may change its number. */
data class DmResultLine(val label: String, val value: String, val key: String? = null)

/** An action open in the builder on the DM's page, and which of its buttons the tablet may press. */
data class DmAction(val flowId: String, val actionLine: String, val live: Boolean, val waitingOn: String?,
                    val rolls: List<DmRoll>, val confirm: Boolean, val riderConfirm: Boolean, val commit: Boolean,
                    val result: List<DmResultLine>,
                    /** Open on the DM's page, but its scripts are too old to be driven from here: reload it. */
                    val pageOutdated: Boolean = false,
                    val card: DmDamageCard? = null)

/** One damage line of an attack's card: "30 Damage (8 Strength + 4 Bonus + 13 successes)". */
data class DmDamageLine(val amount: Int, val key: String, val label: String, val math: String, val severity: String)

/** The attack's damage card (lib/routes/dm_tablet.rb damage_card_view). */
/** A Character's Initiative rolled on this tablet: "Olga rolled XX21 for Initiative". */
data class RolledInitiative(val name: String, val string: String, val dice: List<Int>, val color: Int? = null,
                            val rolled: Boolean = true, val diceCount: Int = 0, val hpBar: HpBar? = null)

data class DmDamageCard(val title: String, val detail: String, val lines: List<DmDamageLine>, val threshold: Int?,
                        val extras: List<DmResultLine>, val thresholdMath: String? = null) {
    companion object {
        fun from(j: JSONObject?): DmDamageCard? = j?.let { c ->
            DmDamageCard(c.optString("title"), c.optString("detail"),
                c.optJSONArray("lines").mapObjects {
                    DmDamageLine(it.optInt("amount"), it.optString("key"), it.optString("label"), it.optString("math"), it.optString("severity"))
                },
                c.optIntOrNull("threshold"),
                c.optJSONArray("extras").mapObjects { DmResultLine(it.optString("label"), it.optString("value"), it.optStringOrNull("key")) },
                c.optStringOrNull("threshold_math"))
        }
    }
}

/** A number the DM may set on a creature by hand; [max] null where there is no upper limit. */
data class AdjustField(val key: String, val label: String, val value: Int, val max: Int?)

/** A creature's numbers as the DM may set them (GET /api/dm/adjust/<combatant id>). */
data class AdjustView(val combatantId: Int, val name: String, val fields: List<AdjustField>) {
    companion object {
        fun from(j: JSONObject) = AdjustView(j.optInt("combatant_id"), j.optString("name"),
            j.optJSONArray("fields").mapObjects { AdjustField(it.optString("key"), it.optString("label"), it.optInt("value"), it.optIntOrNull("max")) })
    }
}

/** What only the DM tablet gets (docs/project/device_assignment.md → DM devices). */
data class DmView(val requests: List<DmRequest>, val actions: List<DmAction>,
                  /** Out of combat: the group checks panel, and the checks made with it. */
                  val groupPanel: GroupPanel? = null, val groupChecks: List<DmGroupCheck> = emptyList(),
                  /** The players' public rolls the DM has yet to close (flow id "roll-<id>"). */
                  val rolls: List<HistoryEntry> = emptyList(),
                  /** Back a Turn: the creature the turn goes back to; null when there is none. */
                  val backTurn: String? = null) {
    companion object {
        fun from(j: JSONObject?): DmView? = j?.let { d ->
            DmView(
                requests = d.optJSONArray("requests").mapObjects {
                    DmRequest(it.optString("kind"), it.optString("id"), it.optString("actor"), it.optString("text"), it.optBoolean("fudge"),
                        it.optIntOrNull("circumstance"),
                        it.optJSONArray("lore_options").mapObjects { o -> o.optString("key") to o.optString("name") })
                },
                actions = d.optJSONArray("actions").mapObjects { a ->
                    DmAction(a.optString("flow_id"), a.optString("action_line"), a.optBoolean("live"), a.optStringOrNull("waiting_on"),
                        a.optJSONArray("rolls").mapObjects {
                            DmRoll(it.optString("task_id"), it.optString("owner"), it.optString("name"), it.optString("status"),
                                it.optStringOrNull("by"), it.optIntOrNull("successes"), it.optJSONArray("final")?.ints(),
                                it.optInt("tn"), it.optStringOrNull("fudge"), it.optBoolean("locked"), it.optIntOrNull("circumstance"))
                        },
                        a.optBoolean("confirm"), a.optBoolean("rider_confirm"), a.optBoolean("commit"),
                        a.optJSONArray("result").mapObjects { DmResultLine(it.optString("label"), it.optString("value"), it.optStringOrNull("key")) },
                        a.optBoolean("page_outdated"),
                        DmDamageCard.from(a.optJSONObject("card")))
                },
                groupPanel = GroupPanel.from(d.optJSONObject("group_panel")),
                groupChecks = d.optJSONArray("group_checks").mapObjects { g ->
                    DmGroupCheck(g.optString("id"), g.optString("label"), g.optBoolean("public"),
                        g.optJSONArray("rolls").mapObjects { r ->
                            GroupRoll(r.optString("name"), r.optString("side"), r.optString("skill"), r.optInt("dice_count"),
                                r.optInt("tn"), r.optInt("starting_value"), r.optInt("bonus"), r.optJSONArray("dice")?.ints(),
                                r.optIntOrNull("dois"), r.optStringOrNull("outcome"))
                        },
                        g.optJSONArray("matches").mapObjects { m ->
                            GroupMatch(m.optString("player"), m.optString("npc"), m.optIntOrNull("net"),
                                if (m.isNull("player_wins")) null else m.optBoolean("player_wins"))
                        },
                        g.optInt("waiting"), g.optBoolean("opposed"))
                },
                rolls = HistoryEntry.list(d.optJSONArray("rolls")),
                backTurn = d.optJSONObject("back_turn")?.optString("name"),
            )
        }
    }
}

/**
 * A save due before a turn starts (docs/project/android_app.md → Saves before a turn):
 * [text] says what is rolled or, once rolled, what it will do. The rest is the DM tablet's.
 */
data class TurnSave(
    val name: String, val label: String, val rolled: Boolean, val text: String,
    val owner: String = "",
    /** A player's phone rolls it, once the DM approves the Roll. */
    val phone: Boolean = false, val approved: Boolean = false,
    val fudge: String = "none", val circumstance: Int? = null,
    /** Once rolled: what the save does ([amount] of [amountLabel]) and the Potency it leaves. */
    val amount: Int? = null, val amountLabel: String = "", val potency: Int? = null,
) {
    companion object {
        fun list(a: JSONArray?) = a.mapObjects {
            TurnSave(it.optString("name"), it.optString("label"), it.optBoolean("rolled"), it.optString("text"),
                it.optString("owner"), it.optBoolean("phone"), it.optBoolean("approved"),
                it.optStringOrNull("fudge") ?: "none", it.optIntOrNull("circumstance"),
                it.optIntOrNull("amount"), it.optString("amount_label"), it.optIntOrNull("potency"))
        }
    }
}

data class Initiative(
    /** Set on the DM tablet only: the requests to approve and the actions in progress. */
    val dm: DmView? = null,
    val combatActive: Boolean,
    val roundLabel: String,
    val myTurn: Boolean,
    /** The turn has not begun: the DM starts it (a player's own turn; on the DM tablet, anyone's). */
    val awaitingStart: Boolean = false,
    /** With [awaitingStart]: the turn is over but for its end of turn saves. */
    val turnEnding: Boolean = false,
    /** The saves due before that turn starts: the player's own, or — on the DM tablet — the acting creature's. */
    val turnSaves: List<TurnSave> = emptyList(),
    val pool: Meter?,
    val mainActionsRemaining: Int?,
    /** Full round attack: only weapon attacks so far this turn, so they need no Main Action left. */
    val weaponAttacksOnly: Boolean = false,
    val mana: Meter?,
    /** The player's magic toxicity now, against their threshold (max). */
    val toxicity: Meter? = null,
    /** The Active Map, to pick targets on; null when there is none. */
    val map: MapSnapshot? = null,
    val order: List<InitiativeEntry>,
    val options: List<TurnOption>,
    val requests: List<TurnRequest>,
    val targets: List<TargetChoice> = emptyList(),
    val prompts: List<Prompt> = emptyList(),
    val flows: List<FlowStatus> = emptyList(),
    /** One of the player's actions waits on other players or dice: hide the action list until it is finished. */
    val busy: Boolean = false,
    /** Actions the DM just shared the Rolls of: thrown on the dice table once each. */
    val shared: List<SharedAction> = emptyList(),
    /** Every action with Rolls on the table, whether or not this player rolls in it. */
    val actions: List<SharedAction> = emptyList(),
    /** What the DM committed lately. */
    val news: List<NewsItem> = emptyList(),
    /** The one thing shown under whose turn it is: the newest action, roll or damage; null after a turn ends. */
    val latest: Latest? = null,
    /** How many creatures act before the player's next turn; null when the server cannot say. */
    val creaturesBefore: Int? = null,
    /** The server's count of table clears: it moves on when a turn ends ([com.dividetask.crimsonsteel.ui.RollTable.sync]). */
    val tableClears: Int? = null,
    val characterName: String = "",
    val skillCategories: List<SkillCategory> = emptyList(),
    val tabTitle: String = "Initiative",
    val phase: String = "",
    /** The DM tablet: the Phases it can pick. */
    val phases: List<Pair<String, String>> = emptyList(),
    /** DM tablet: the Maps Start Combat may pick (id, name), and the one shown now. */
    val maps: List<Pair<Int, String>> = emptyList(),
    val activeMapId: Int? = null,
    /** The DM tablet: Start Combat waits on the players' tablets (Roll All). */
    val initiativePending: Boolean = false,
    /** The DM tablet: every Initiative is shown; Start Combat hands the first turn over. */
    val initiativeReady: Boolean = false,
    /** Start Combat asks this tablet to roll Initiative for these Characters; null when nothing to roll. */
    val initiativeRoll: List<String>? = null,
    /** Start Combat: the Characters whose tablets have yet to roll Initiative. */
    val initiativeWaiting: List<String> = emptyList(),
    /** Start Combat: this tablet's rolled Initiative while others still roll. */
    val initiativeRolled: List<RolledInitiative> = emptyList(),
    /** Start Combat, on every tablet: who has rolled, first to last, then who has not. */
    val initiativeBoard: List<RolledInitiative> = emptyList(),
    /** Out of combat (T-08): the actor's vitals, Consumables, Rituals and casts. */
    val downtime: Downtime? = null,
    /** The DM tablet, out of combat: the creatures it may act for (combatant id, name). */
    val dmActors: List<Pair<Int, String>> = emptyList(),
    /** The Looting Phase: the pile, with Claim / Give and the Loot vote. */
    val loot: Loot? = null,
    /** The DM's public group checks this player is asked to roll (or has rolled). */
    val groupChecks: List<GroupCheckPrompt> = emptyList(),
    /** The Scene of a Social Encounter (docs/project/scenes.md); null when none is shown. */
    val scene: SceneView? = null,
    /** The DM tablet: the Scenes it can pick, and the one the party is in. */
    val scenes: List<Pair<Int, String>> = emptyList(),
    val sceneId: Int? = null,
    /** The Downtime bar's clock: date, minute of the day and title; null from an older server. */
    val clock: Clock? = null,
) {
    companion object {
        fun from(j: JSONObject): Initiative {
            val me = j.optJSONObject("me")
            val pool = me?.optJSONObject("pool")?.let { Meter(it.optInt("remaining"), it.optInt("max")) }
            return Initiative(
                dm = DmView.from(j.optJSONObject("dm")),
                clock = Clock.from(j.optJSONObject("clock")),
                tabTitle = j.optStringOrNull("tab_title") ?: "Initiative",
                phase = j.optString("phase"),
                phases = j.optJSONArray("phases").mapObjects { it.optString("key") to it.optString("label") },
                maps = j.optJSONArray("maps").mapObjects { it.optInt("id") to it.optString("name") },
                activeMapId = j.optIntOrNull("active_map_id"),
                initiativePending = j.optBoolean("initiative_pending"),
                initiativeReady = j.optBoolean("initiative_ready"),
                initiativeRoll = j.optJSONObject("initiative_roll")?.optJSONArray("names")?.stringList(),
                initiativeWaiting = j.optJSONArray("initiative_waiting").stringList(),
                initiativeBoard = j.optJSONArray("initiative_board").mapObjects { o ->
                    val dice = o.optJSONArray("dice") ?: JSONArray()
                    RolledInitiative(o.optString("name"), o.optString("string"), (0 until dice.length()).map { dice.optInt(it) },
                        com.dividetask.crimsonsteel.ui.Ui.parseHex(o.optStringOrNull("color")),
                        o.optBoolean("rolled", true), o.optInt("dice_count"), HpBar.from(o.optJSONObject("hp_bar")))
                },
                initiativeRolled = j.optJSONArray("initiative_rolled").mapObjects { o ->
                    val dice = o.optJSONArray("dice") ?: JSONArray()
                    RolledInitiative(o.optString("name"), o.optString("string"), (0 until dice.length()).map { dice.optInt(it) },
                        com.dividetask.crimsonsteel.ui.Ui.parseHex(o.optStringOrNull("color")))
                },
                scene = j.optJSONObject("scene")?.let { SceneView.from(it) },
                scenes = j.optJSONArray("scenes").mapObjects { it.optInt("id") to it.optString("title") },
                sceneId = j.optIntOrNull("scene_id"),
                combatActive = j.optBoolean("combat_active"),
                roundLabel = j.optString("round_label"),
                myTurn = j.optBoolean("my_turn"),
                awaitingStart = j.optBoolean("awaiting_start"),
                turnEnding = j.optBoolean("turn_ending"),
                turnSaves = TurnSave.list(j.optJSONArray("turn_saves")),
                pool = pool,
                mainActionsRemaining = me?.optIntOrNull("main_actions_remaining"),
                weaponAttacksOnly = me?.optBoolean("weapon_attacks_only") ?: false,
                mana = Meter.from(me?.optJSONObject("mana")),
                toxicity = Meter.from(me?.optJSONObject("toxicity"), maxKey = "threshold"),
                map = j.optJSONObject("map")?.let { MapSnapshot.from(it) },
                order = j.optJSONArray("order").mapObjects {
                    InitiativeEntry(it.optInt("combatant_id"), it.optString("name"), it.optBoolean("is_pc"),
                        it.optBoolean("acting"), it.optBoolean("is_you"), it.optStringOrNull("initiative"),
                        tier = it.optIntOrNull("tier"), acted = it.optBoolean("acted"),
                        pool = Stat.from(it.optJSONObject("pool")), hp = Stat.from(it.optJSONObject("hp")),
                        mana = Stat.from(it.optJSONObject("mana")),
                        conditions = it.optJSONArray("conditions")?.let { a -> (0 until a.length()).map { i -> a.optString(i) } },
                        states = it.optJSONArray("states")?.let { a -> (0 until a.length()).map { i -> a.optString(i) } } ?: emptyList(),
                        hpBar = HpBar.from(it.optJSONObject("hp_bar")),
                        initiativeDice = it.optJSONArray("initiative_dice")?.let { a -> (0 until a.length()).map { i -> a.optInt(i) } } ?: emptyList())
                },
                options = j.optJSONArray("options").mapObjects { o ->
                    TurnOption(
                        key = o.optString("key"),
                        label = o.optString("label"),
                        name = o.optStringOrNull("name") ?: o.optString("label"),
                        tier = o.optIntOrNull("tier"),
                        skill = o.optJSONObject("skill")?.let {
                            SkillView(it.optString("name"), it.optInt("dice"), it.optInt("bonus"))
                        },
                        speed = o.optInt("speed"),
                        target = o.optStringOrNull("target"),
                        kind = o.optString("kind"),
                        category = ActionCategory.of(o.optString("category")),
                        detail = o.optString("detail"),
                        dice = o.optJSONArray("dice").mapObjects {
                            DiceChoice(it.optInt("dice"), it.optInt("pool_cost"), it.optBoolean("affordable"))
                        },
                        poolCost = o.optIntOrNull("pool_cost"),
                        manaCost = o.optInt("mana_cost"),
                        disabledReason = o.optStringOrNull("disabled_reason"),
                        ranged = o.optBoolean("ranged"),
                        sound = o.optStringOrNull("sound"),
                        toxicity = o.optInt("toxicity"),
                        description = o.optStringOrNull("description") ?: "",
                        notTargets = o.optJSONArray("not_targets")?.let { a -> (0 until a.length()).map { i -> a.optInt(i) } } ?: emptyList(),
                        skills = o.optJSONArray("skills").mapObjects {
                            SkillChoice(it.optString("key"), it.optString("name"), it.optInt("dice"), it.optInt("bonus"))
                        },
                        group = o.optStringOrNull("group"),
                        groupName = o.optString("group_name"),
                        groupDescription = o.optString("group_description"),
                        icon = o.optStringOrNull("icon"),
                        groupIcon = o.optStringOrNull("group_icon"),
                        meta = o.optString("meta"),
                        quantity = o.optInt("quantity", 1),
                        tileSpell = o.optStringOrNull("tile_spell"),
                        strikeCost = o.optStringOrNull("strike_cost"),
                        iconEnded = o.optBoolean("icon_ended"),
                    )
                },
                requests = TurnRequest.list(j.optJSONArray("requests")),
                targets = j.optJSONArray("targets").mapObjects {
                    TargetChoice(it.optInt("combatant_id"), it.optString("name"), it.optBoolean("enemy"), it.optBoolean("dying"), it.optBoolean("self"),
                        Meter.from(it.optJSONObject("toxicity"), maxKey = "threshold"))
                },
                prompts = Prompt.list(j.optJSONArray("prompts")),
                downtime = Downtime.from(j.optJSONObject("downtime")),
                dmActors = j.optJSONArray("dm_actors").mapObjects { it.optInt("combatant_id") to it.optString("name") },
                loot = Loot.from(j.optJSONObject("loot")),
                groupChecks = j.optJSONArray("group_checks").mapObjects { g ->
                    GroupCheckPrompt(g.optString("id"), g.optString("title"), g.optBoolean("lore"), g.optInt("dice_count"),
                        g.optInt("tn"), g.optInt("starting_value"), g.optStringOrNull("params"), g.optJSONArray("dice")?.ints(),
                        g.optStringOrNull("outcome"), g.optJSONArray("against").stringList(),
                        g.optBoolean("watching"), g.optJSONArray("waiting_for").stringList())
                },
                busy = j.optBoolean("busy"),
                creaturesBefore = me?.optIntOrNull("creatures_before"),
                tableClears = j.optIntOrNull("table_clears"),
                characterName = j.optString("character_name"),
                skillCategories = j.optJSONArray("skill_categories").mapObjects { c ->
                    SkillCategory(c.optString("name"), c.optJSONArray("skills").mapObjects { sheetSkillFrom(it) })
                },
                news = NewsItem.list(j.optJSONArray("news")),
                latest = j.optJSONObject("latest")?.let { a ->
                    Latest(SharedAction(a.optString("flow_id"), 0, a.optString("action_line"),
                        a.optJSONArray("rolls").mapObjects { rollLine(it) }, a.optStringOrNull("headline"), a.optBoolean("done")),
                        a.optStringOrNull("text"), a.optBoolean("yours"))
                },
                actions = j.optJSONArray("actions").mapObjects { a ->
                    SharedAction(a.optString("flow_id"), 0, a.optString("action_line"),
                        a.optJSONArray("rolls").mapObjects { rollLine(it) }, a.optStringOrNull("headline"), a.optBoolean("done"))
                },
                shared = j.optJSONArray("shared").mapObjects { a ->
                    SharedAction(a.optString("flow_id"), a.optInt("version"), a.optString("action_line"),
                        a.optJSONArray("rolls").mapObjects { rollLine(it) })
                },
                flows = j.optJSONArray("flows").mapObjects { f ->
                    FlowStatus(f.optString("flow_id"), f.optString("stage"), f.optString("summary"), f.optInt("pool_cost"),
                        f.optJSONArray("tasks").mapObjects {
                            FlowStep(it.optString("step"), it.optString("owner"), it.optString("status"), it.optStringOrNull("summary"),
                                dice = it.optJSONArray("dice").ints(), rerolled = it.optJSONArray("rerolled").intsOrNull(),
                                final = it.optJSONArray("final").ints(), successes = it.optIntOrNull("successes"),
                                tn = it.optInt("tn"), startingValue = it.optInt("starting_value"))
                        }, kind = f.optString("kind"), category = f.optStringOrNull("category"), manaCost = f.optInt("mana_cost"))
                },
            )
        }
    }
}

// --- Notes and scene ---------------------------------------------------------------

data class Note(val id: Int, val type: String, val chapter: Int?, val chapterName: String?, val title: String, val body: String,
                /** The DM tablet's notes carry the DM's own text too. */
                val dmBody: String = "",
                /** Server paths of the note's pictures (its own; a creature's portrait). */
                val images: List<String> = emptyList())

data class Notes(val currentChapter: Int?, val notes: List<Note>) {
    companion object {
        fun from(j: JSONObject) = Notes(
            currentChapter = j.optIntOrNull("current_chapter"),
            notes = j.optJSONArray("notes").mapObjects {
                Note(it.optInt("id"), it.optString("type"), it.optIntOrNull("chapter"),
                    it.optStringOrNull("chapter_name"), it.optString("title"), it.optString("body"), it.optStringOrNull("dm_body") ?: "",
                    it.optJSONArray("images").stringList())
            },
        )
    }
}

data class SceneEntry(val id: Int, val type: String, val title: String, val body: String)

data class Scene(
    val campaign: String?, val chapter: String?, val time: String?,
    val combatActive: Boolean, val entries: List<SceneEntry>,
) {
    companion object {
        fun from(j: JSONObject) = Scene(
            campaign = j.optStringOrNull("campaign"),
            chapter = j.optStringOrNull("chapter"),
            time = j.optStringOrNull("time"),
            combatActive = j.optBoolean("combat_active"),
            entries = j.optJSONArray("entries").mapObjects {
                SceneEntry(it.optInt("id"), it.optString("type"), it.optString("title"), it.optString("body"))
            },
        )
    }
}

/** The out-of-combat view (lib/routes/downtime_api.rb). */
data class Downtime(
    val vitals: DowntimeVitals,
    val items: List<DowntimeItem>,
    val rituals: List<Ritual>,
    val casting: List<String>,
    val ritualGold: Int,
    val ritualFamilies: List<SpellFamily> = emptyList(),
    /** The drawn weapons to ask about as the phase left combat; empty once answered. */
    val sheathePrompt: List<String> = emptyList(),
) {
    companion object {
        fun from(j: JSONObject?): Downtime? = j?.let {
            val v = it.optJSONObject("vitals") ?: JSONObject()
            Downtime(
                vitals = DowntimeVitals(
                    hp = v.optInt("hp"), hpMax = v.optInt("hp_max"),
                    minor = v.optInt("minor"), moderate = v.optInt("moderate"), major = v.optInt("major"),
                    tempHp = v.optInt("temp_hp"), mana = v.optInt("mana"), manaMax = v.optInt("mana_max"),
                    toxicity = v.optInt("toxicity"), toxicityThreshold = v.optInt("toxicity_threshold"),
                    abilityDamage = v.optJSONArray("ability_damage").stringList(),
                    effects = v.optJSONArray("effects").stringList(),
                    afflictions = v.optJSONArray("afflictions").mapObjects { a ->
                        a.optString("name") + (a.optInt("potency").takeIf { p -> p > 0 }?.let { p -> " $p" } ?: "")
                    },
                ),
                items = it.optJSONArray("items").mapObjects { o ->
                    DowntimeItem(o.optInt("ref"), o.optString("name"), o.optInt("quantity"), o.optString("description"),
                        o.optString("form"), o.optJSONArray("verbs").stringList(), o.optBoolean("self_only"),
                        o.optStringOrNull("spell"), o.optBoolean("rolls"), o.optStringOrNull("icon"),
                        o.optString("spell_description"), o.optBoolean("thrown"),
                        o.optInt("tier").takeIf { t -> t > 0 || !o.isNull("spell") },
                        o.optJSONArray("throw_dice").mapObjects { c -> DiceChoice(c.optInt("dice"), c.optInt("pool_cost"), c.optBoolean("affordable")) },
                        o.optInt("toxicity"))
                },
                rituals = it.optJSONArray("rituals").mapObjects { o ->
                    Ritual(o.optString("spell"), o.optInt("tier"), o.optString("time"), o.optInt("gold"), o.optBoolean("allowed"), o.optInt("mana"))
                },
                casting = it.optJSONArray("casting").mapObjects { o -> o.optString("text") },
                ritualGold = it.optInt("ritual_gold"),
                sheathePrompt = it.optJSONArray("sheathe_prompt")?.let { a -> (0 until a.length()).map { i -> a.optString(i) } }.orEmpty(),
                ritualFamilies = spellFamilies(it.optJSONArray("ritual_families")),
            )
        }
    }
}

data class DowntimeVitals(
    val hp: Int, val hpMax: Int, val minor: Int, val moderate: Int, val major: Int, val tempHp: Int,
    val mana: Int, val manaMax: Int, val toxicity: Int, val toxicityThreshold: Int,
    val abilityDamage: List<String>, val effects: List<String>, val afflictions: List<String>,
)

data class DowntimeItem(
    val ref: Int, val name: String, val quantity: Int, val description: String, val form: String,
    val verbs: List<String>, val selfOnly: Boolean, val spell: String?, val rolls: Boolean, val icon: String? = null,
    /** A Potion's or Scroll's Spell, as its Tier reads. */
    val spellDescription: String = "",
    /** Thrown (Alchemist's fire, Acid jar): at another creature or an object, never its thrower. */
    val thrown: Boolean = false,
    /** Its Tier, or null for a mundane one (no Spell, Tier 0). */
    val tier: Int? = null,
    /** Thrown: the dice it may be thrown with, as a thrown weapon's attack. */
    val throwDice: List<DiceChoice> = emptyList(),
    /** Magic toxicity it adds to its user (a Potion, an Oil); 0 when none. */
    val toxicity: Int = 0,
)

data class Ritual(val spell: String, val tier: Int, val time: String, val gold: Int, val allowed: Boolean, val mana: Int = 0)

data class Loot(
    val items: List<LootItem>,
    val votes: Int,
    val voters: Int,
    val voted: Boolean,
    /** Whom Give may hand an item to (creature id, name). */
    val giveTo: List<Pair<String, String>>,
) {
    companion object {
        fun from(j: JSONObject?): Loot? = j?.let {
            Loot(
                items = it.optJSONArray("items").mapObjects { o -> LootItem(o.optInt("index"), o.optString("name"), o.optInt("quantity")) },
                votes = it.optInt("votes"), voters = it.optInt("voters"), voted = it.optBoolean("voted"),
                giveTo = it.optJSONArray("give_to").mapObjects { o -> o.optString("creature_id") to o.optString("name") },
            )
        }
    }
}

data class LootItem(val index: Int, val name: String, val quantity: Int)

/** The DM tablet's group checks panel (lib/routes/group_checks.rb). Pairs: (index, label). */
data class GroupPanel(
    /** Everyone a check can hold, Player Characters first: either row may take any of them. */
    val creatures: List<GroupCreature>,
    val skills: List<Pair<String, String>>,
    val pairs: List<Pair<String, String>>,
    val loreTypes: List<Pair<String, String>>,
    val allSkills: List<Pair<String, String>>,
) {
    companion object {
        private fun keyed(a: JSONArray?) = a.mapObjects { it.optString("key") to it.optString("name") }
        fun from(j: JSONObject?): GroupPanel? = j?.let {
            GroupPanel(
                creatures = it.optJSONArray("creatures").mapObjects { c ->
                    GroupCreature(c.optInt("combatant_id"), c.optString("name"), c.optBoolean("pc"))
                },
                skills = keyed(it.optJSONArray("skills")), pairs = keyed(it.optJSONArray("pairs")),
                loreTypes = keyed(it.optJSONArray("lore_types")), allSkills = keyed(it.optJSONArray("all_skills")),
            )
        }
    }
}

data class GroupCreature(val combatantId: Int, val name: String, val pc: Boolean)

/** [waiting]: the Player Characters still to roll a public check on their tablets. */
data class DmGroupCheck(val id: String, val label: String, val isPublic: Boolean, val rolls: List<GroupRoll>, val matches: List<GroupMatch>,
                        val waiting: Int = 0,
                        /** Two rows: a roll alone neither succeeds nor fails, the matches say who won. */
                        val opposed: Boolean = false)

data class GroupRoll(
    val name: String, val side: String, val skill: String, val diceCount: Int, val tn: Int, val startingValue: Int,
    val bonus: Int, val dice: List<Int>?, val dois: Int?, val outcome: String?,
)

data class GroupMatch(val player: String, val npc: String, val net: Int?, val playerWins: Boolean?)

/** A public group check on a player's tablet: a Lore check carries no parameters line. */
data class GroupCheckPrompt(
    val id: String, val title: String, val lore: Boolean, val diceCount: Int, val tn: Int, val startingValue: Int,
    val params: String?, val dice: List<Int>?, val outcome: String?, val against: List<String>,
    /** A check this player is not in: only who is still rolling it. */
    val watching: Boolean = false,
    /** The Player Characters still to roll. */
    val waitingFor: List<String> = emptyList(),
)
