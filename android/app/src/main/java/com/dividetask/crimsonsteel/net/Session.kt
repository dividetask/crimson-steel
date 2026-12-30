package com.dividetask.crimsonsteel.net

import android.content.Context
import android.content.SharedPreferences
import android.os.Handler
import android.os.Looper
import com.dividetask.crimsonsteel.data.GameRules
import com.dividetask.crimsonsteel.data.Hello
import com.dividetask.crimsonsteel.dice.DiceConfig
import com.dividetask.crimsonsteel.debug.DebugLog
import com.dividetask.crimsonsteel.data.Initiative
import com.dividetask.crimsonsteel.data.Notes
import com.dividetask.crimsonsteel.data.Scene
import com.dividetask.crimsonsteel.data.Sheet
import com.dividetask.crimsonsteel.dice.RollResult
import org.json.JSONObject
import java.util.concurrent.Executors

/**
 * The app's connection to the server. All network work runs on one background
 * thread (so requests stay in order); results come back on the main thread.
 */
object Session {
    private const val PREFS = "crimson_steel"
    private const val KEY_COOKIE = "device_cookie"
    private const val KEY_HOST = "last_host"
    private const val KEY_PORT = "last_port"
    private const val KEY_HOTSPOT = "last_hotspot"
    private const val KEY_HOTSPOT_PASSWORD = "last_hotspot_password"
    private const val KEY_HOTSPOT_BSSID = "last_hotspot_bssid"
    private const val TAG = "session"

    private lateinit var prefs: SharedPreferences
    private val io = Executors.newSingleThreadExecutor()
    private val main = Handler(Looper.getMainLooper())

    var api: Api? = null
        private set

    /** This player's dice colour (from /api/hello; changed in Settings). */
    var diceColor: Int = com.dividetask.crimsonsteel.ui.Ui.DICE_DEFAULT

    /** This tablet is the DM tablet (from /api/hello): Settings then has Devices. */
    var dm: Boolean = false
    /** The DM tablet, even while it views as a Character. */
    var dmTablet: Boolean = false
        private set

    /** Last sheet fetched — used for the character name and to label public rolls. */
    var sheet: Sheet? = null

    /**
     * This phone's own id: Android's per-app id (16 hex digits, the same for
     * every install of this app on this phone, different for other apps). The
     * server accepts it as the device id, so the phone is always the same
     * device — never a new one. Null only if Android gives none; then the
     * server-issued id is kept as before.
     */
    private val phoneId: String? by lazy {
        runCatching {
            android.provider.Settings.Secure.getString(appCtx.contentResolver, android.provider.Settings.Secure.ANDROID_ID)
        }.getOrNull()?.lowercase()?.takeIf { it.matches(Regex("[0-9a-f]{16}")) }
    }

    private val cookieStore = object : CookieStore {
        override var deviceCookie: String?
            get() = phoneId ?: prefs.getString(KEY_COOKIE, null)
            // With the phone's own id, a server-issued id is never adopted.
            set(v) { if (phoneId == null) prefs.edit().putString(KEY_COOKIE, v).apply() }

        // The id the server issued before (older app versions): sent until the
        // server has carried its assignment over (see adopt()).
        override val previousDevice: String?
            get() = if (phoneId != null) prefs.getString(KEY_COOKIE, null)?.takeIf { it != phoneId } else null
    }

    private lateinit var appCtx: Context

    /**
     * An API client for [s]. Its connections only go over Wi-Fi ([LanRoute]):
     * on the phone's own route when that leads over Wi-Fi, where a VPN or
     * firewall app (e.g. NetGuard) applies, else on the Wi-Fi itself.
     */
    private fun newApi(s: ServerInfo) =
        Api(s, cookieStore, { LanRoute.open(appCtx, it) }, { LanRoute.failed(appCtx, it) })

    /** True when the phone has a VPN running — often a firewall app such as NetGuard, which may be blocking this app. */
    val vpnActive: Boolean get() = ::appCtx.isInitialized && LocalNetwork.vpnActive(appCtx)

    fun init(ctx: Context) {
        if (::prefs.isInitialized) return
        appCtx = ctx.applicationContext
        prefs = ctx.applicationContext.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        DebugLog.init(ctx.applicationContext.filesDir)
        DebugLog.installCrashHandler()
        DebugLog.i(TAG, "app started: ${appInfo(ctx)}")
    }

    /** Version, Android release and device model — the header of a shared log, and its first line each launch. */
    fun appInfo(ctx: Context): String {
        val version = runCatching { com.dividetask.crimsonsteel.BuildConfig.VERSION_NAME }.getOrDefault("?")
        return "Crimson Steel $version; Android ${android.os.Build.VERSION.RELEASE} (API ${android.os.Build.VERSION.SDK_INT}); " +
            "${android.os.Build.MANUFACTURER} ${android.os.Build.MODEL}"
    }

    private fun <T> background(work: () -> T, done: (Result<T>) -> Unit) {
        io.execute {
            val r = runCatching(work)
            main.post { done(r) }
        }
    }

    /** [withApi] for helpers outside Session (e.g. AppUpdater). */
    fun <T> withApiPublic(work: (Api) -> T, done: (Result<T>) -> Unit) = withApi(work, done)

    private fun <T> withApi(work: (Api) -> T, done: (Result<T>) -> Unit) {
        val a = api ?: return done(Result.failure(java.io.IOException("not connected")))
        background({ work(a) }, done)
    }

    /** True from a search that found the server until the next search starts (a failed request starts one). */
    @Volatile private var connected = false
    @Volatile private var searching = false
    @Volatile private var lastSearch: SearchReport? = null

    /** Called on the main thread when a search starts or ends, so Settings shows it as it happens. */
    var onConnectionChanged: (() -> Unit)? = null

    /**
     * Find the server: try the one used last time, then broadcast on the
     * Wi-Fi network. Succeeds
     * with the server's /api/hello answer. Each step goes to the debug log.
     */
    fun connect(done: (Result<Hello>) -> Unit) {
        connected = false
        searching = true
        onConnectionChanged?.invoke()
        background({
            DebugLog.i(TAG, "searching for the server")
            LanRoute.reset(appCtx)
            var report = SearchReport()
            try {
                val remembered = prefs.getString(KEY_HOST, null)?.let { ServerInfo(it, prefs.getInt(KEY_PORT, ServerLocator.DEFAULT_HTTP_PORT), "") }
                val fromMemory = remembered?.let { s ->
                    DebugLog.i(TAG, "trying last server ${s.baseUrl}")
                    runCatching { adopt(newApi(s)) }
                        .onFailure {
                            report = report.copy(rememberedFailed = s.baseUrl)
                            DebugLog.i(TAG, "last server not reachable: ${DebugLog.describe(it)}")
                        }
                        .getOrNull()
                }
                fromMemory ?: run {
                    DebugLog.i(TAG, "broadcasting a discovery probe on UDP ${ServerLocator.PORT}")
                    val d = ServerLocator.discover(known = LocalNetwork.interfaceKinds(appCtx), everywhere = LanRoute.ownRouteLocal(appCtx))
                    report = report.copy(probed = d.probed, probeError = d.error, found = d.server?.baseUrl)
                    val found = d.server ?: throw java.io.IOException("No reply to the discovery broadcast")
                    DebugLog.i(TAG, "found ${found.name.ifBlank { "server" }} at ${found.baseUrl} by broadcast")
                    adopt(newApi(found))
                }
            } finally {
                lastSearch = report
            }
        }, { r ->
            searching = false
            r.onSuccess { DebugLog.i(TAG, "connected to ${api?.server?.baseUrl}; campaign \"${it.campaign}\", device ${it.device}, character ${it.character?.name ?: "(not assigned)"}") }
             .onFailure { DebugLog.e(TAG, "search failed", it) }
            onConnectionChanged?.invoke()
            done(r)
        })
    }

    private fun helloFrom(j: JSONObject): Hello {
        DiceConfig.update(j.optJSONObject("dice_rules"))
        GameRules.update(j.optJSONObject("rules"))
        return Hello.from(j)
    }

    /** Confirm [a] answers /api/hello, then make it the current server and remember it. */
    private fun adopt(a: Api): Hello {
        val h = helloFrom(a.get("/api/hello"))
        h.diceColor?.let { diceColor = it }
        dm = h.dm
        dmTablet = h.dmTablet
        // The server has seen the phone's own id (and carried over the old one): stop sending the old one.
        if (phoneId != null && prefs.contains(KEY_COOKIE)) {
            DebugLog.i(TAG, "device id is now this phone's own (${phoneId!!.take(8)})")
            prefs.edit().remove(KEY_COOKIE).apply()
        }
        api = a
        connected = true
        prefs.edit().putString(KEY_HOST, a.server.host).putInt(KEY_PORT, a.server.port)
            .put(KEY_HOTSPOT, h.hotspot)
            .put(KEY_HOTSPOT_PASSWORD, h.hotspotPassword.takeIf { h.hotspot != null })
            .put(KEY_HOTSPOT_BSSID, h.hotspotBssid.takeIf { h.hotspot != null })
            .apply()
        return h
    }

    /** The server the app is talking to; null when it is not connected, whatever it remembers. */
    val server: String? get() = api?.takeIf { connected }?.server?.baseUrl

    /** The server used last time, which every search tries first. */
    val lastServer: String?
        get() = if (::prefs.isInitialized) prefs.getString(KEY_HOST, null)?.let { "http://$it:${prefs.getInt(KEY_PORT, ServerLocator.DEFAULT_HTTP_PORT)}" } else null

    /**
     * Title and text for the search-failed screen when the phone is on another
     * network than the server it last reached; null when that is not the case.
     */
    fun otherNetwork(kinds: Map<String, String>): Pair<String, String>? {
        if (!::prefs.isInitialized) return null
        val tried = lastSearch?.rememberedFailed ?: return null
        val host = prefs.getString(KEY_HOST, null)?.takeIf { tried == lastServer } ?: return null
        return ConnectionText.otherNetwork(host, prefs.getString(KEY_HOTSPOT, null), ServerLocator.localNetworks(), kinds)
    }

    /**
     * The hotspot to have Android rejoin: the one this phone last reached the
     * server over, when that server did not answer the last search and the
     * phone is no longer on its network. Null on Android before 10.
     */
    fun hotspotToJoin(kinds: Map<String, String>): HotspotJoin? {
        if (!::prefs.isInitialized || !HotspotHold.supported || HotspotHold.held != null) return null
        val tried = lastSearch?.rememberedFailed ?: return null
        val host = prefs.getString(KEY_HOST, null)?.takeIf { tried == lastServer } ?: return null
        val ssid = prefs.getString(KEY_HOTSPOT, null) ?: return null
        val password = prefs.getString(KEY_HOTSPOT_PASSWORD, null) ?: return null
        if (ConnectionText.onServersNetwork(host, ServerLocator.localNetworks(), kinds)) return null
        return HotspotJoin(ssid, password, prefs.getString(KEY_HOTSPOT_BSSID, null))
    }

    /**
     * The hotspot to hold while connected over it (docs/project/hotspot.md, "The hold"):
     * it has no internet, and Android leaves such a Wi-Fi unless the app holds it.
     */
    fun hotspotToHold(): HotspotJoin? {
        if (!::prefs.isInitialized || !HotspotHold.supported || HotspotHold.held != null) return null
        val ssid = prefs.getString(KEY_HOTSPOT, null) ?: return null
        val password = prefs.getString(KEY_HOTSPOT_PASSWORD, null) ?: return null
        return HotspotJoin(ssid, password, prefs.getString(KEY_HOTSPOT_BSSID, null))
    }

    /** The phone is on the network of the server it last reached (it rejoined the hotspot by itself). */
    fun onServersNetwork(kinds: Map<String, String>): Boolean {
        if (!::prefs.isInitialized) return false
        val host = prefs.getString(KEY_HOST, null) ?: return false
        return ConnectionText.onServersNetwork(host, ServerLocator.localNetworks(), kinds)
    }

    /** The connection rows of Settings, also written at the top of a shared log. */
    fun connectionRows(): List<Pair<String, String>> =
        ConnectionText.rows(server, lastServer, searching, lastSearch) +
            listOfNotNull(HotspotHold.held?.let { "Hotspot" to "\"$it\", held by the app until it closes" },
                LanRoute.direct?.takeIf { server != null }?.let { "Route" to it })

    /** The server answered the last search's broadcast, yet the connection to it failed. */
    val foundButUnreachable: Boolean get() = !connected && lastSearch?.found != null
    val deviceId: String? get() = if (::prefs.isInitialized) cookieStore.deviceCookie?.take(8) else null
    /** The whole device id, for the DM pages' WebView cookie. */
    val deviceCookie: String? get() = if (::prefs.isInitialized) cookieStore.deviceCookie else null

    /** Drop the remembered server so the next search starts from discovery. Keeps the device id. */
    fun forgetServer() {
        DebugLog.i(TAG, "forgetting server ${lastServer ?: "(none)"}")
        api = null
        connected = false
        lastSearch = null
        sheet = null
        HotspotHold.release(appCtx)
        prefs.edit().remove(KEY_HOST).remove(KEY_PORT).remove(KEY_HOTSPOT).remove(KEY_HOTSPOT_PASSWORD).remove(KEY_HOTSPOT_BSSID).apply()
    }

    private fun SharedPreferences.Editor.put(key: String, value: String?): SharedPreferences.Editor =
        if (value != null) putString(key, value) else remove(key)

    fun hello(done: (Result<Hello>) -> Unit) = withApi({ helloFrom(it.get("/api/hello")).also { h -> h.diceColor?.let { c -> diceColor = c }; dm = h.dm; dmTablet = h.dmTablet } }, done)

    /** This player's dice colour and every colour on offer (Settings). */
    fun diceColors(done: (Result<com.dividetask.crimsonsteel.data.DiceColors>) -> Unit) =
        withApi({ com.dividetask.crimsonsteel.data.DiceColors.from(it.get("/api/dice_colors")) }, done)

    /** Change this player's dice colour; refused when someone else has it. */
    fun setDiceColor(key: String, done: (Result<com.dividetask.crimsonsteel.data.DiceColors>) -> Unit) = withApi({
        val d = com.dividetask.crimsonsteel.data.DiceColors.from(it.postJson("/api/dice_color", JSONObject().put("color", key)))
        d.options.find { o -> o.key == d.mine }?.let { o -> diceColor = o.color }
        d
    }, done)

    /** The DM tablet's chosen sheet; null follows the acting creature. */
    var dmSheetId: String? = null

    fun sheet(done: (Result<Pair<Sheet, String>>) -> Unit) = withApi({
        val j = it.get("/api/sheet" + (dmSheetId?.let { id -> "?creature_id=" + java.net.URLEncoder.encode(id, "UTF-8") } ?: ""))
        Pair(Sheet.from(j), j.toString())
    }, { r -> r.onSuccess { sheet = it.first }; done(r) })

    /** The New Character catalogs (docs/project/player_creation.md). */
    fun creationCatalog(done: (Result<JSONObject>) -> Unit) = withApi({ it.get("/api/creation") }, done)

    /** A rebuilt character's old choices: { id, choices, dropped } (docs/project/rebuild_characters.md). */
    fun creationRebuild(done: (Result<JSONObject>) -> Unit) = withApi({ it.get("/api/creation/rebuild") }, done)

    /** What the choices so far still lack, by step, and the sheet they make. */
    fun creationPreview(choices: JSONObject, answers: List<String>?, done: (Result<JSONObject>) -> Unit) =
        withApi({
            val body = JSONObject().put("choices", choices)
            answers?.let { a -> body.put("answers", org.json.JSONArray(a)) }
            it.postJson("/api/creation/preview", body)
        }, done)

    /** The levels a new character is built up to: where [answers] lead (player_creation.md → Levels). */
    fun creationLevels(choices: JSONObject, answers: List<String>, done: (Result<com.dividetask.crimsonsteel.data.LevelUpStep>) -> Unit) =
        withApi({
            com.dividetask.crimsonsteel.data.LevelUpStep.from(
                it.postJson("/api/creation/levels", JSONObject().put("choices", choices).put("answers", org.json.JSONArray(answers))))
        }, done)

    /** Every version of a spell series, lowest Tier first (a Cleric knows each). */
    fun creationSpellVersions(name: String, done: (Result<List<com.dividetask.crimsonsteel.data.SpellInfo>>) -> Unit) =
        withApi({ api ->
            val a = api.get("/api/creation/spell_versions?name=" + q(name)).optJSONArray("versions")
            (0 until (a?.length() ?: 0)).mapNotNull { i ->
                com.dividetask.crimsonsteel.data.SpellInfo.from(JSONObject().put("spell", a!!.getJSONObject(i)))
            }
        }, done)

    /** Create the character, with the levels [answers] give; the server gives this device to it. */
    fun createCharacter(choices: JSONObject, answers: List<String>, done: (Result<Int>) -> Unit) =
        withApi({
            it.postJson("/api/creation", JSONObject().put("choices", choices).put("answers", org.json.JSONArray(answers))).optInt("id")
        }, done)

    /** Level up, one question at a time: where [answers] lead (docs/project/level_up.md). */
    fun levelUpStep(answers: List<String>, done: (Result<com.dividetask.crimsonsteel.data.LevelUpStep>) -> Unit) = withApi({
        com.dividetask.crimsonsteel.data.LevelUpStep.from(
            it.postJson("/api/level_up", JSONObject().put("answers", org.json.JSONArray(answers))))
    }, done)

    /** Take the level [answers] add up to. */
    fun takeLevel(answers: List<String>, done: (Result<Unit>) -> Unit) = withApi({
        it.postJson("/api/level_up", JSONObject().put("answers", org.json.JSONArray(answers)).put("commit", true)); Unit
    }, done)

    /** A Spot Check's next question for [aspect] (docs/project/spot_check.md). */
    fun spotCheckStep(aspect: String, answers: List<String>, done: (Result<com.dividetask.crimsonsteel.data.LevelUpStep>) -> Unit) = withApi({
        com.dividetask.crimsonsteel.data.LevelUpStep.from(it.postJson("/api/spot_check",
            JSONObject().put("aspect", aspect).put("answers", org.json.JSONArray(answers))))
    }, done)

    /** Keep the picks [answers] add up to; the aspect's button goes. */
    fun spotCheckTake(aspect: String, answers: List<String>, done: (Result<Unit>) -> Unit) = withApi({
        it.postJson("/api/spot_check", JSONObject().put("aspect", aspect).put("answers", org.json.JSONArray(answers))
            .put("commit", true)); Unit
    }, done)

    /** The DM tablet, out of combat: the creature it acts for (T-08); sent with every request below that acts. */
    @Volatile var dmActorId: Int? = null

    private fun acting(path: String) = dmActorId?.let { "$path?actor_id=$it" } ?: path

    /** Called on the main thread with the first tab's title from each `GET /api/initiative`. */
    var onTabTitle: ((String) -> Unit)? = null

    fun initiative(done: (Result<Pair<Initiative, String>>) -> Unit) =
        withApi({ val j = it.get(acting("/api/initiative")); Pair(Initiative.from(j), j.toString()) }) { r ->
            r.getOrNull()?.let { (d, _) -> onTabTitle?.invoke(d.tabTitle) }
            done(r)
        }

    // --- Out of combat (lib/routes/downtime_api.rb, T-08) ---

    /** Use a Consumable: at once, or as an action for the DM when it rolls. */
    /** [atObject]: a thrown item aimed at an object, not a creature. */
    fun useItem(ref: Int, targetId: Int?, done: (Result<Unit>) -> Unit, atObject: Boolean = false, dice: Int? = null) = withApi({
        it.postJson(acting("/api/downtime/use_item"), JSONObject().put("ref", ref).apply {
            if (atObject) put("target_id", "object") else if (targetId != null) put("target_id", targetId)
            dice?.let { n -> put("dice", n) }
        }); Unit
    }, done)

    /**
     * Throw a thrown item ([targetId] null: at an object) with [dice]. At an
     * object it answers the check to wait on and roll, with what to roll.
     */
    fun throwItem(ref: Int, targetId: Int?, dice: Int, done: (Result<Pair<String, com.dividetask.crimsonsteel.dice.RollSpec>?>) -> Unit) = withApi({
        val j = it.postJson(acting("/api/downtime/use_item"), JSONObject().put("ref", ref).put("dice", dice)
            .put("target_id", targetId ?: "object"))
        val id = j.optString("check_id")
        val spec = com.dividetask.crimsonsteel.data.rollSpecFrom(j.optJSONObject("roll"))
        if (id.isNotEmpty() && spec != null) Pair(id, spec) else null
    }, done)

    /** Ask the DM to let this Character give [quantity] of an item to another creature in the encounter. */
    fun giveItem(ref: Int, combatantId: Int, quantity: Int, done: (Result<Unit>) -> Unit) = withApi({
        it.postJson(acting("/api/downtime/give"), JSONObject().put("ref", ref).put("combatant_id", combatantId).put("quantity", quantity)); Unit
    }, done)

    fun dmGive(id: String, approve: Boolean, done: (Result<Unit>) -> Unit) =
        withApi({ it.postJson("/api/dm/gives/$id/${if (approve) "approve" else "deny"}"); Unit }, done)

    /** *Sheathe your weapons?* as the phase left combat: sheathe them all, or keep them drawn. */
    fun answerSheathe(sheathe: Boolean, done: (Result<Unit>) -> Unit) =
        withApi({ it.postJson(acting("/api/downtime/sheathe"), JSONObject().put("sheathe", sheathe)); Unit }, done)

    fun drawRitual(spell: String, done: (Result<Unit>) -> Unit) =
        withApi({ it.postJson(acting("/api/downtime/ritual"), JSONObject().put("spell", spell)); Unit }, done)

    fun lootClaim(index: Int, quantity: Int, done: (Result<Unit>) -> Unit) = withApi({
        it.postJson(acting("/api/loot/claim"), JSONObject().put("index", index).put("quantity", quantity)); Unit
    }, done)

    fun lootGive(index: Int, creatureId: String, quantity: Int, done: (Result<Unit>) -> Unit) = withApi({
        it.postJson("/api/loot/give", JSONObject().put("index", index).put("creature_id", creatureId).put("quantity", quantity)); Unit
    }, done)

    fun lootSweep(done: (Result<Unit>) -> Unit) = withApi({ it.postJson("/api/loot/sweep"); Unit }, done)

    /** The DM tablet's group check (lib/routes/group_checks.rb); [body] as that route takes it. */
    fun dmGroupCheck(body: JSONObject, done: (Result<Unit>) -> Unit) =
        withApi({ it.postJson("/api/dm/group_check", body); Unit }, done)

    fun dmCloseRoll(id: String, done: (Result<Unit>) -> Unit) =
        withApi({ it.postJson("/api/dm/rolls/$id/close"); Unit }, done)

    /** Roll for every player still to roll the DM's public group check; the NPCs roll after. */
    fun dmRollGroupPlayers(id: String, done: (Result<Unit>) -> Unit) =
        withApi({ it.postJson("/api/dm/group_checks/$id/roll_players"); Unit }, done)

    fun dmCloseGroupCheck(id: String, done: (Result<Unit>) -> Unit) =
        withApi({ it.postJson("/api/dm/group_checks/$id/close"); Unit }, done)

    /** Roll this player's part of the DM's public group check. */
    fun rollGroupCheck(id: String, done: (Result<Unit>) -> Unit) =
        withApi({ it.postJson("/api/group_checks/$id/roll"); Unit }, done)

    fun dismissGroupCheck(id: String, done: (Result<Unit>) -> Unit) =
        withApi({ it.postJson("/api/group_checks/$id/dismiss"); Unit }, done)

    /** The DM tablet passes time: [unit] round, minute, hour or night. */
    fun dmTime(unit: String, amount: Int, done: (Result<Unit>) -> Unit) = withApi({
        it.postJson("/api/dm/time", JSONObject().put("unit", unit).put("amount", amount)); Unit
    }, done)

    fun notes(done: (Result<Pair<Notes, String>>) -> Unit) =
        withApi({ val j = it.get("/api/notes"); Pair(Notes.from(j), j.toString()) }, done)

    fun scene(done: (Result<Pair<Scene, String>>) -> Unit) =
        withApi({ val j = it.get("/api/scene"); Pair(Scene.from(j), j.toString()) }, done)

    // The Compendium tab (docs/project/compendium.md → The tablet's Compendium tab).
    private fun q(s: String) = java.net.URLEncoder.encode(s, "UTF-8")

    fun compendium(view: String, done: (Result<Pair<com.dividetask.crimsonsteel.data.Compendium, String>>) -> Unit) =
        withApi({ val j = it.get("/api/compendium?view=" + q(view)); Pair(com.dividetask.crimsonsteel.data.Compendium.from(j), j.toString()) }, done)

    fun compendiumSpell(name: String, done: (Result<com.dividetask.crimsonsteel.data.SpellInfo?>) -> Unit) =
        withApi({ com.dividetask.crimsonsteel.data.SpellInfo.from(it.get("/api/compendium/spell?name=" + q(name))) }, done)

    /** A School's popup: its title and description (null when none is on file). */
    fun compendiumSchool(key: String, done: (Result<Pair<String, String?>>) -> Unit) = withApi({
        val j = it.get("/api/compendium/school?name=" + q(key))
        Pair(j.optString("title"), if (j.isNull("description")) null else j.optString("description"))
    }, done)

    fun compendiumClass(key: String, done: (Result<com.dividetask.crimsonsteel.data.ClassInfo?>) -> Unit) =
        withApi({ com.dividetask.crimsonsteel.data.ClassInfo.from(it.get("/api/compendium/class?name=" + q(key))) }, done)

    /** Ask the DM for an action this turn. An attack also names its target and starts a step-by-step attack. */
    fun requestAction(key: String, dice: Int?, targetId: Int? = null, skill: String? = null, done: (Result<Unit>) -> Unit) = withApi({
        it.postJson(acting("/api/turn/requests"), JSONObject().put("key", key).apply {
            if (dice != null) put("dice", dice)
            if (targetId != null) put("target_id", targetId)
            if (skill != null) put("skill", skill)
        })
        Unit
    }, done)

    /** Steps waiting on this player in any attack (for the tab badge). */
    fun prompts(done: (Result<List<com.dividetask.crimsonsteel.data.Prompt>>) -> Unit) =
        withApi({ com.dividetask.crimsonsteel.data.Prompt.list(it.get("/api/prompts").optJSONArray("prompts")) }, done)

    /** Steps waiting on this player, and what the DM committed lately. */
    fun promptsAndNews(done: (Result<com.dividetask.crimsonsteel.data.PromptsNews>) -> Unit) =
        withApi({ com.dividetask.crimsonsteel.data.PromptsNews.from(it.get("/api/prompts")) }, done)

    /** What has happened so far: the committed actions, newest first. */
    fun history(done: (Result<List<com.dividetask.crimsonsteel.data.HistoryEntry>>) -> Unit) =
        withApi({ com.dividetask.crimsonsteel.data.HistoryEntry.list(it.get("/api/history").optJSONArray("actions")) }, done)

    /** Answer a choice prompt (defense, ally shield, Luck) with one of its option values. */
    fun answerPrompt(flowId: String, taskId: String, value: String, done: (Result<Unit>) -> Unit) = withApi({
        it.postJson("/api/prompts/$flowId/$taskId", JSONObject().put("value", value)); Unit
    }, done)

    /** Send the dice rolled for a roll prompt (as rolled, any Luck rerolls, and the final dice). */
    fun submitRoll(flowId: String, taskId: String, dice: List<Int>, rerolled: List<Int?>, final: List<Int>,
                   done: (Result<Unit>) -> Unit) = withApi({
        val roll = JSONObject()
            .put("dice", org.json.JSONArray(dice))
            .put("rerolled", org.json.JSONArray().apply { rerolled.forEach { v -> put(v ?: JSONObject.NULL) } })
            .put("final", org.json.JSONArray(final))
        it.postJson("/api/prompts/$flowId/$taskId", JSONObject().put("roll", roll)); Unit
    }, done)

    // --- DM tablet (lib/routes/dm_tablet.rb) ---

    /**
     * Approve a player's action; [fudge] lands their own roll in that band and
     * [circumstance], when set, replaces every Circumstance on that roll.
     */
    /** [hold]: the action's own Roll waits for its Approve, asked with its fudge and Circumstance then. */
    fun dmApprove(flowId: String, fudge: String?, done: (Result<Unit>) -> Unit, circumstance: Int? = null, hold: Boolean = false) = withApi({
        it.postJson("/api/dm/flows/$flowId/approve", JSONObject().apply {
            if (fudge != null) put("fudge", fudge)
            if (circumstance != null) put("circumstance", circumstance)
            if (hold) put("hold", true)
        }); Unit
    }, done)

    /** Change a number on the damage screen on the DM's page ([key]: the field's, e.g. damage, bleed). */
    fun dmField(flowId: String, key: String, value: Int, done: (Result<Unit>) -> Unit) =
        withApi({ it.postJson("/api/dm/flows/$flowId/field", JSONObject().put("key", key).put("value", value)); Unit }, done)

    /** Set the Circumstance of a Roll not rolled yet: it replaces every Circumstance Bonus and Penalty the Roll has. */
    fun dmCircumstance(flowId: String, taskId: String, circumstance: Int, done: (Result<Unit>) -> Unit) =
        withApi({ it.postJson("/api/dm/flows/$flowId/rolls/$taskId/circumstance", JSONObject().put("circumstance", circumstance)); Unit }, done)

    /** Deny a player's action, or cancel one in progress. */
    fun dmCancel(flowId: String, done: (Result<Unit>) -> Unit) =
        withApi({ it.postJson("/api/dm/flows/$flowId/cancel"); Unit }, done)

    /** The DM tablet sets the Phase; Combat starts a fight with [places] (Combat ID → place) fudged. */
    /** [scene]: a Social Encounter's Scene id, or null for none; [withScene] false leaves the Scene as it is. */
    /** [map]: Start Combat's Map; null sends none (the Map is left as it is), 0 clears it. */
    fun dmPhase(phase: String, places: Map<Int, Int>, scene: Int? = null, withScene: Boolean = false,
                map: Int? = null, done: (Result<Unit>) -> Unit) = withApi({
        val p = JSONObject().apply { places.forEach { (id, n) -> put(id.toString(), n) } }
        val body = JSONObject().put("phase", phase).put("places", p)
        if (withScene) body.put("scene_id", scene ?: JSONObject.NULL)
        if (map != null) body.put("map_id", if (map == 0) JSONObject.NULL else map)
        it.postJson("/api/dm/phase", body); Unit
    }, done)

    fun dmRollAllInitiative(done: (Result<Unit>) -> Unit) =
        withApi({ it.postJson("/api/dm/roll_all_initiative"); Unit }, done)

    /** Start Combat once every Initiative is shown: the first turn begins. */
    fun dmStartFirstTurn(done: (Result<Unit>) -> Unit) =
        withApi({ it.postJson("/api/dm/start_first_turn"); Unit }, done)

    /** Roll this tablet's Initiative: each Character it rolls for, with its dice and its dice colour. */
    fun rollInitiative(done: (Result<List<com.dividetask.crimsonsteel.data.RolledInitiative>>) -> Unit) = withApi({ api ->
        val a = api.postJson("/api/initiative/roll").optJSONArray("rolls") ?: org.json.JSONArray()
        (0 until a.length()).map { i ->
            val r = a.getJSONObject(i)
            val d = r.optJSONArray("dice") ?: org.json.JSONArray()
            com.dividetask.crimsonsteel.data.RolledInitiative(r.optString("name"), "", (0 until d.length()).map { d.optInt(it) },
                com.dividetask.crimsonsteel.ui.Ui.parseHex(if (r.isNull("color")) null else r.optString("color")))
        }
    }, done)

    fun dmStartTurn(done: (Result<Unit>) -> Unit) =
        withApi({ it.postJson("/api/dm/start_turn"); Unit }, done)

    fun dmAutomateTurn(done: (Result<Unit>) -> Unit) =
        withApi({ it.postJson("/api/dm/automate_turn"); Unit }, done)

    /** This tablet, playing nobody, picks [choice] for itself (a key of Hello.choices). */
    fun pick(choice: String, done: (Result<Unit>) -> Unit) =
        withApi({ it.postJson("/api/assignment", JSONObject().put("choice", choice)); Unit }, done)

    /** The DM tablet's Devices: every tablet, and what the DM may set one to. */
    fun dmDevices(done: (Result<com.dividetask.crimsonsteel.data.DmDevices>) -> Unit) =
        withApi({ com.dividetask.crimsonsteel.data.DmDevices.from(it.get("/api/dm/devices")) }, done)

    fun dmSetDevice(id: String, choice: String, done: (Result<Unit>) -> Unit) =
        withApi({ it.postJson("/api/dm/devices/$id", JSONObject().put("choice", choice)); Unit }, done)

    /** Back a Turn: the turn goes back to the creature whose turn ended last. */
    fun dmBackTurn(done: (Result<Unit>) -> Unit) =
        withApi({ it.postJson("/api/dm/back_turn"); Unit }, done)

    /** A creature's numbers as the DM may set them by hand. */
    fun dmAdjustFields(combatantId: Int, done: (Result<com.dividetask.crimsonsteel.data.AdjustView>) -> Unit) =
        withApi({ com.dividetask.crimsonsteel.data.AdjustView.from(it.get("/api/dm/adjust/$combatantId")) }, done)

    /** Set them: [values] holds only the ones the DM changed (the field's key to its new value). */
    fun dmAdjust(combatantId: Int, values: Map<String, Int>, done: (Result<Unit>) -> Unit) = withApi({
        val v = JSONObject().apply { values.forEach { (key, n) -> put(key, n) } }
        it.postJson("/api/dm/adjust/$combatantId", JSONObject().put("values", v)); Unit
    }, done)

    /** Roll, without dice, the saves due before the turn starts: the one named, or all of them. */
    fun dmRollSaves(affliction: String?, done: (Result<Unit>) -> Unit) = withApi({
        it.postJson("/api/dm/turn_saves/roll", JSONObject().apply { if (affliction != null) put("affliction", affliction) })
        Unit
    }, done)

    /** Change what a rolled save does and the Potency it leaves. */
    fun dmSetSave(affliction: String, amount: Int, potency: Int?, done: (Result<Unit>) -> Unit) = withApi({
        it.postJson("/api/dm/turn_saves/set", JSONObject().put("affliction", affliction).put("amount", amount).put("potency", potency))
        Unit
    }, done)

    /** Approve a player's save Roll, with its fudge and the Circumstance set for it. */
    fun dmApproveSave(affliction: String, fudge: String?, circumstance: Int?, done: (Result<Unit>) -> Unit) = withApi({
        it.postJson("/api/dm/turn_saves/approve", JSONObject().apply {
            put("affliction", affliction)
            if (fudge != null) put("fudge", fudge)
            if (circumstance != null) put("circumstance", circumstance)
        })
        Unit
    }, done)

    /** The player's own saves before their turn starts, rolled without dice. */
    fun automateSaves(done: (Result<Unit>) -> Unit) =
        withApi({ it.postJson("/api/turn/saves/automate"); Unit }, done)

    fun dmRequest(id: String, approve: Boolean, done: (Result<Unit>) -> Unit) =
        withApi({ it.postJson("/api/dm/requests/$id/${if (approve) "approve" else "deny"}"); Unit }, done)

    /** Press the builder's Confirm or Commit on the DM's page. */
    fun dmCommand(flowId: String, action: String, done: (Result<Unit>) -> Unit) =
        withApi({ it.postJson("/api/dm/flows/$flowId/command", JSONObject().put("action", action)); Unit }, done)

    fun dmSheets(done: (Result<List<com.dividetask.crimsonsteel.data.DmSheetGroup>>) -> Unit) =
        withApi({ com.dividetask.crimsonsteel.data.DmSheetGroup.list(it.get("/api/dm/sheets")) }, done)

    /** Open an approved action in its builder on the DM's page again. */
    fun dmOpen(flowId: String, done: (Result<Unit>) -> Unit) =
        withApi({ it.postJson("/api/dm/flows/$flowId/open"); Unit }, done)

    fun dmFudge(flowId: String, taskId: String, fudge: String, done: (Result<Unit>) -> Unit) =
        withApi({ it.postJson("/api/dm/flows/$flowId/rolls/$taskId/fudge", JSONObject().put("fudge", fudge)); Unit }, done)

    /** Approve a player's Roll: their phone may roll it (with the fudge already chosen). */
    fun dmRelease(flowId: String, taskId: String, done: (Result<Unit>) -> Unit) =
        withApi({ it.postJson("/api/dm/flows/$flowId/rolls/$taskId/release", JSONObject()); Unit }, done)

    fun withdrawRequest(id: String, done: (Result<Unit>) -> Unit) =
        withApi({ it.postJson("/api/turn/requests/$id/delete"); Unit }, done)

    /**
     * One of the web inventory actions (equip, unequip, discard, claim,
     * claim_equip) for this Character, through the same route the web sheet posts to.
     */
    fun inventoryAction(action: String, creatureId: Int, index: Int, quantity: Int?,
                        unequip: List<Int> = emptyList(), done: (Result<Unit>) -> Unit) =
        withApi({
            val fields = mutableMapOf(
                "creature_id" to creatureId.toString(),
                "index" to index.toString(),
                "detail" to "minimal",
                // A refused Equip answers 409 with its reason, instead of a redirect.
                "reply" to "json",
            )
            if (quantity != null) fields["quantity"] = quantity.toString()
            if (unequip.isNotEmpty()) fields["unequip"] = unequip.joinToString(",")
            it.postForm("/inventory/$action", fields)
        }, done)

    /** Send a public roll to the DM's Roll Log; [checkId] is the DM's approval it was rolled under. */
    fun sendRoll(result: RollResult, checkId: String? = null, done: (Result<Unit>) -> Unit) {
        val s = sheet ?: return done(Result.failure(java.io.IOException("no character")))
        withApi({ it.postJson("/dm/roll", result.toRollLogJson(s.id, s.name).apply { checkId?.let { id -> put("check_id", id) } }); Unit }, done)
    }

    /** Ask the DM to approve a public check (docs/project/android_app.md → Rolling). Gives its id. */
    fun askCheck(spec: com.dividetask.crimsonsteel.dice.RollSpec, done: (Result<String>) -> Unit) = withApi({
        it.postJson("/api/checks", JSONObject().put("roll", JSONObject().put("name", spec.name)
            .put("dice_count", spec.diceCount).put("tn", spec.tn).put("starting_value", spec.startingValue)
            .apply { if (spec.loreAny) put("lore_any", true) }
            .put("bonus_penalty_list", org.json.JSONArray().apply {
                spec.bonusPenaltyList.forEach { (type, v) -> put(org.json.JSONArray().put(type).put(v)) }
            }))).getString("id")
    }, done)

    /**
     * Where an ask stands: "waiting", "approved" (with the DM's fudge and what
     * to roll at — the DM may have set the roll's Circumstance) or "denied".
     */
    data class CheckStatus(val status: String, val fudge: String? = null,
                           val tn: Int? = null, val startingValue: Int? = null,
                           val bonusPenaltyList: List<Pair<String, Int>>? = null,
                           val diceCount: Int? = null,
                           /** Lore (any): the picked Lore's Methodical (null: keep the ask's). */
                           val fumbleThreshold: Int? = null)

    fun checkStatus(id: String, done: (Result<CheckStatus>) -> Unit) = withApi({
        val j = it.get("/api/checks/$id")
        val list = j.optJSONArray("bonus_penalty_list")?.let { a ->
            (0 until a.length()).mapNotNull { i -> a.optJSONArray(i)?.let { e -> Pair(e.optString(0), e.optInt(1)) } }
        }
        CheckStatus(j.optString("status"), j.optString("fudge").takeIf { f -> f.isNotEmpty() && f != "null" },
            if (j.isNull("tn")) null else j.optInt("tn"),
            if (j.isNull("starting_value")) null else j.optInt("starting_value"), list,
            if (j.isNull("dice_count")) null else j.optInt("dice_count"),
            if (j.isNull("fumble_threshold")) null else j.optInt("fumble_threshold"))
    }, done)

    fun cancelCheck(id: String) = withApi({ it.postJson("/api/checks/$id/cancel"); Unit }) { }

    fun dmCheck(id: String, approve: Boolean, fudge: String?, done: (Result<Unit>) -> Unit, circumstance: Int? = null,
                lore: String? = null) = withApi({
        it.postJson("/api/dm/checks/$id/${if (approve) "approve" else "deny"}", JSONObject().apply {
            fudge?.let { f -> put("fudge", f) }
            if (circumstance != null) put("circumstance", circumstance)
            lore?.let { put("lore", it) }
        })
        Unit
    }, done)
}
