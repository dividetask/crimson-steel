package com.dividetask.crimsonsteel

import android.app.Activity
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.view.Gravity
import android.view.View
import android.view.ViewGroup
import android.widget.Button
import android.widget.FrameLayout
import android.widget.LinearLayout
import android.widget.TextView
import com.dividetask.crimsonsteel.data.Hello
import com.dividetask.crimsonsteel.debug.DebugLog
import com.dividetask.crimsonsteel.net.ApiException
import com.dividetask.crimsonsteel.net.HotspotHold
import com.dividetask.crimsonsteel.net.HotspotJoin
import com.dividetask.crimsonsteel.net.LanRoute
import com.dividetask.crimsonsteel.net.LiveEvents
import com.dividetask.crimsonsteel.net.LocalNetwork
import com.dividetask.crimsonsteel.net.Session
import com.dividetask.crimsonsteel.ui.CompendiumScreen
import com.dividetask.crimsonsteel.ui.InitiativeScreen
import com.dividetask.crimsonsteel.ui.LiveScreen
import com.dividetask.crimsonsteel.ui.NotesScreen
import com.dividetask.crimsonsteel.ui.SheetScreen
import com.dividetask.crimsonsteel.ui.Ui

/**
 * Single-activity app with three states:
 *  1. Searching — looking for the server on the Wi-Fi network (no IP to type).
 *  2. Picking — connected, but the tablet plays nobody yet: it picks its
 *     Character, DM, New Character or Shared (docs/project/device_assignment.md
 *     → Picking on the tablet). Re-checks every few seconds.
 *  3. Playing — the Character's name at the top and five tabs, each refreshed
 *     from the server while it is on screen.
 */
class MainActivity : Activity() {

    private enum class Tab(val label: String, val pollMs: Long) {
        INITIATIVE("Initiative", 2000),
        SHEET("Sheet", 5000),
        NOTES("Notes", 10000),
        // Read only when the tab or one of its pages is opened (docs/tablet_design/frame.md).
        COMPENDIUM("Compendium", Long.MAX_VALUE),
    }

    private val handler = Handler(Looper.getMainLooper())
    private lateinit var root: FrameLayout
    private var current = Tab.INITIATIVE
    private var screen: LiveScreen<*>? = null
    private val tabViews = mutableMapOf<Tab, TextView>()
    private var headerName: TextView? = null
    /** The Initiative tab's title, after the Phase (Initiative, Encounter, Loot…). */
    private var initiativeTitle = Tab.INITIATIVE.label
    /**
     * The Character bar's Characters: a Shared tablet's, or every Player Character on the DM tablet
     * (docs/project/device_assignment.md); null on any other device.
     */
    private var sharedOptions: List<com.dividetask.crimsonsteel.data.CharacterRef>? = null
    /** The DM tablet, also while it views as a Character: the bar's first choice reads DM, not Shared. */
    private var dmTablet = false
    private var content: FrameLayout? = null
    private var playing = false
    private var resumed = false
    private var searching = false
    /** Android is putting the phone back on the server's hotspot (net/HotspotHold). */
    private var joining = false
    /** The app asks for that by itself once per lost connection; after that the player does, with the button. */
    private var joinTried = false
    private var lastMessage: String? = null
    /** The Character on screen, and when the assignment was last checked while playing. */
    private var playingId: Int? = null
    private var lastAssignmentCheck = 0L

    /**
     * Live updates (docs/project/live_updates.md): the server says when
     * something changed, and only then is the screen fetched again.
     */
    private val live = LiveEvents { onLiveChange() }

    /** The audio bar for action sounds, over the bottom of every screen. */
    private var audioBar: com.dividetask.crimsonsteel.ui.AudioBar? = null

    private fun attachAudioBar() {
        val bar = audioBar ?: com.dividetask.crimsonsteel.ui.AudioBar(this).also { audioBar = it }
        (bar.view.parent as? ViewGroup)?.removeView(bar.view)
        root.addView(bar.view, FrameLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT).apply {
            gravity = Gravity.BOTTOM
            val m = Ui.dp(this@MainActivity, 8)
            setMargins(m, m, m, m)
        })
    }

    private fun onLiveChange() {
        if (!resumed) return
        if (playing) {
            screen?.refresh()
            checkAssignment()   // the DM may have moved this device to another Character
            checkPrompts()
        } else checkAssignment()
    }

    /**
     * How long until the next refresh by itself: a slow fallback while the
     * live-updates connection is open, the screen's own pace (as before live
     * updates) while it is not — e.g. a server without them.
     */
    private fun pollDelay(): Long = when {
        live.connected -> FALLBACK_MS
        playing -> minOf(current.pollMs, 3000)
        else -> 3000
    }

    private var lastScreenRefresh = 0L

    private val poll = object : Runnable {
        override fun run() {
            if (!resumed) return
            if (playing) {
                // The loop runs at least every 3 s for the prompts; the screen keeps its own pace.
                val at = System.currentTimeMillis()
                if (current != Tab.COMPENDIUM && (live.connected || at - lastScreenRefresh >= current.pollMs)) {
                    lastScreenRefresh = at
                    screen?.refresh()
                }
                // The DM may move this device to another Character at any time:
                // without live updates, check every few seconds.
                val now = System.currentTimeMillis()
                if (live.connected || now - lastAssignmentCheck >= ASSIGNMENT_CHECK_MS) {
                    lastAssignmentCheck = now
                    checkAssignment()
                }
                checkPrompts()
            } else checkAssignment()
            handler.postDelayed(this, pollDelay())
        }
    }

    /** Prompt ids already announced, so each "your move" is announced once. */
    private val announced = mutableSetOf<String>()

    /**
     * From any tab: when an attack step waits on this player (choose a defense,
     * roll…), badge the Initiative tab and say so once.
     */
    /** Outcomes already announced (flow ids), so each is announced once. */
    private val announcedNews = mutableSetOf<String>()

    /**
     * From any tab: when a step waits on this player (choose a defense,
     * roll…), badge the Initiative tab and say so once; and when the DM
     * commits an action, say what happened, once.
     */
    private fun checkPrompts() {
        Session.promptsAndNews { r ->
            val now = r.getOrNull() ?: return@promptsAndNews
            now.tableClears?.let { com.dividetask.crimsonsteel.ui.RollTable.sync(it) }
            val (prompts, news) = now
            val waiting = prompts.filter { it.waiting }
            waitingCount = waiting.size + now.dmWaiting
            paintFirstTab()
            if (current != Tab.INITIATIVE) {
                val fresh = waiting.filter { announced.add(it.taskId) }
                if (fresh.isNotEmpty()) {
                    DebugLog.i(TAG, "prompt: ${fresh.joinToString { it.title }}")
                    android.widget.Toast.makeText(this, "Your move: ${fresh.first().title} ($initiativeTitle tab)",
                        android.widget.Toast.LENGTH_LONG).show()
                }
            }
            // What happened is on the Initiative screen (Latest), not in a pop-up.
            news.filter { announcedNews.add(it.flowId) }.forEach { DebugLog.i(TAG, "news: ${it.text}") }
        }
    }

    /** Steps waiting on this tablet's input (or the DM's Approve): the first tab turns red. */
    private var waitingCount = 0

    private fun setTabTitle(title: String) {
        if (title == initiativeTitle) return
        initiativeTitle = title
        paintFirstTab()
    }

    private fun paintFirstTab() {
        val tv = tabViews[Tab.INITIATIVE] ?: return
        tv.text = initiativeTitle
        tv.setTextColor(when {
            waitingCount > 0 -> Ui.RED
            current == Tab.INITIATIVE -> Ui.TEXT
            else -> Ui.TEXT_DIM
        })
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // The installer's answer can arrive after this screen was closed: it is reopened with it.
        com.dividetask.crimsonsteel.net.AppUpdater.handleStatus(this, intent)?.let { updateStatus = it }
        Session.init(this)
        Session.onTabTitle = ::setTabTitle
        savedInstanceState?.getString(KEY_TAB)?.let { n -> Tab.entries.find { it.name == n }?.let { current = it } }
        root = FrameLayout(this).apply {
            setBackgroundColor(Ui.BG)
            fitsSystemWindows = true
        }
        setContentView(root)
    }

    /** A screenshot taken in the app is copied to the server's device-logs/ (Android 14+). */
    private val screenshots by lazy { com.dividetask.crimsonsteel.debug.ScreenshotWatcher(this) }

    override fun onStart() {
        super.onStart()
        screenshots.start()
    }

    override fun onStop() {
        screenshots.stop()
        super.onStop()
    }

    override fun onResume() {
        super.onResume()
        resumed = true
        HotspotHold.onLost = { if (!searching && !joining) search() }
        live.start()
        if (Session.api == null) search() else checkAssignment()
    }

    override fun onPause() {
        super.onPause()
        resumed = false
        HotspotHold.onLost = null   // off screen, the next request finds the server gone
        live.stop()   // the connection is held only while the app is on screen
        handler.removeCallbacks(poll)
        handler.removeCallbacks(networkWatch)
        stopHotspotWait()
        // joinWatch keeps running: Android's join dialog is what paused this screen.
    }

    override fun onDestroy() {
        if (Session.onTabTitle == (::setTabTitle as Any)) Session.onTabTitle = null
        audioBar?.detach()
        handler.removeCallbacks(joinWatch)
        HotspotHold.cancel(this)
        // Closing the app gives the phone back to its own Wi-Fi.
        if (isFinishing) HotspotHold.release(this)
        super.onDestroy()
    }

    override fun onSaveInstanceState(outState: Bundle) {
        super.onSaveInstanceState(outState)
        outState.putString(KEY_TAB, current.name)
    }

    // --- Connection states ------------------------------------------------------------

    private fun search() {
        if (searching || joining) return
        stopHotspotWait()
        searching = true
        playing = false
        handler.removeCallbacks(poll)
        handler.removeCallbacks(networkWatch)
        failedOn = null
        showMessage("Looking for the Crimson Steel server…",
            "Searching this Wi-Fi network. Make sure the DM's server is running and this phone is on the same Wi-Fi.")
        Session.connect { r ->
            searching = false
            r.onSuccess { onHello(it) }
             .onFailure {
                 val spot = Session.hotspotToJoin(LocalNetwork.interfaceKinds(this))
                 // Android only takes the request from the app on screen.
                 when {
                     spot == null || joinTried || !resumed -> showSearchFailed()
                     // The hotspot was likely off the air for a moment: give Android the
                     // chance to rejoin it by itself before its own join dialog finds nothing.
                     !LocalNetwork.onLocalNetwork(this) -> waitForHotspot(spot)
                     else -> joinHotspot(spot)
                 }
             }
        }
    }

    private fun showSearchFailed() {
        val kinds = LocalNetwork.interfaceKinds(this)
        val spot = Session.hotspotToJoin(kinds)
        if (!LocalNetwork.onLocalNetwork(this)) {
            DebugLog.i(TAG, "not on Wi-Fi")
            watchNetwork()
            showOffNetwork("Not on Wi-Fi",
                "This device isn't connected to Wi-Fi. Connect it to the same Wi-Fi network as the DM's computer: " +
                    "the app reconnects by itself.", spot)
            return
        }
        watchNetwork()
        // The phone has left the network the server is on (Android moves
        // between saved networks by itself): say which to rejoin. Not when a
        // server answered on this one.
        if (!Session.foundButUnreachable) Session.otherNetwork(kinds)?.let { (title, text) ->
            DebugLog.i(TAG, "on another network than the last server")
            showOffNetwork(title, text, spot)
            return
        }
        val vpnHint = if (Session.vpnActive) {
            "\n\nThis phone has a VPN or firewall app turned on (for example NetGuard). If it blocks " +
                "Crimson Steel, allow the app in it, then try again."
        } else ""
        // Android kept the app off the Wi-Fi, or the broadcast reached the
        // server and the connection after it did not.
        val refused = LanRoute.refused
        if (refused != null || Session.foundButUnreachable) {
            val lead = if (Session.foundButUnreachable) "The DM's server answered on this network, but the connection to it did not get through."
                else "The connection to the DM's server did not get through."
            val why = refused?.let { "\n\n$it" } ?: vpnHint.ifEmpty { "\n\nA firewall on the DM's computer may be blocking port 4567." }
            DebugLog.i(TAG, if (refused != null) "Android kept the app off the Wi-Fi"
                else "the server answered the search, but the connection failed")
            // A refusal is fixed with the mobile data switch.
            val internet = ("Internet settings" to { openInternetSettings() }).takeIf { refused != null }
            showMessage("Can't reach the server", lead + why, action = "Search again", second = internet) { search() }
            return
        }
        showMessage("No server found",
            "Couldn't reach a Crimson Steel server on this Wi-Fi network. Check the server is running " +
                "and the phone is on the same network, then try again." + vpnHint,
            action = "Search again") { search() }
    }

    /** [spot]: the server's hotspot, when Android can put the phone back on it. */
    private fun showOffNetwork(title: String, text: String, spot: HotspotJoin?) {
        val wifi = "Wi-Fi settings" to { openWifiSettings() }
        val again = "Search again" to { search() }
        if (spot == null) return showMessage(title, text, action = wifi.first, second = again, onAction = wifi.second)
        val why = HotspotHold.failure?.let { "\n\n$it" } ?: ""
        showMessage(title, text + why, action = "Join \"${spot.ssid}\"", second = wifi, third = again) { joinHotspot(spot) }
    }

    /** When [waitForHotspot] gives up and asks Android instead; 0 when not waiting. */
    private var waitUntil = 0L
    private var waitSpot: HotspotJoin? = null

    private val hotspotWait = object : Runnable {
        override fun run() {
            val spot = waitSpot ?: return
            if (!resumed) return
            when {
                Session.onServersNetwork(LocalNetwork.interfaceKinds(this@MainActivity)) -> {
                    DebugLog.i(TAG, "back on the hotspot by itself: searching again")
                    stopHotspotWait()
                    joinTried = true
                    search()
                }
                LocalNetwork.onLocalNetwork(this@MainActivity) -> {
                    DebugLog.i(TAG, "moved to another Wi-Fi: asking Android to join the hotspot")
                    joinHotspot(spot)
                }
                android.os.SystemClock.elapsedRealtime() >= waitUntil -> {
                    DebugLog.i(TAG, "still on no Wi-Fi: asking Android to join the hotspot")
                    joinHotspot(spot)
                }
                else -> handler.postDelayed(this, WATCH_STEP_MS)
            }
        }
    }

    private fun waitForHotspot(spot: HotspotJoin) {
        DebugLog.i(TAG, "on no Wi-Fi: waiting up to ${HOTSPOT_GRACE_MS / 1000}s for Android to rejoin \"${spot.ssid}\" by itself")
        waitSpot = spot
        waitUntil = android.os.SystemClock.elapsedRealtime() + HOTSPOT_GRACE_MS
        showMessage("Waiting for the hotspot\u2026",
            "This device dropped off \"${spot.ssid}\" and usually rejoins it by itself.",
            action = "Join now") { joinHotspot(spot) }
        handler.removeCallbacks(hotspotWait)
        handler.postDelayed(hotspotWait, WATCH_STEP_MS)
    }

    private fun stopHotspotWait() {
        waitSpot = null
        handler.removeCallbacks(hotspotWait)
    }

    /** True when a join was given up because the phone got back on the hotspot by itself. */
    private var rejoinedByItself = false
    /** Seconds in a row the phone has been on the hotspot while the join had no answer. */
    private var onHotspotFor = 0

    /** While Android's join dialog is up: the phone may rejoin the hotspot by itself (it is saved), which the dialog does not notice. */
    private val joinWatch = object : Runnable {
        override fun run() {
            if (!joining) return
            onHotspotFor = if (Session.onServersNetwork(LocalNetwork.interfaceKinds(this@MainActivity))) onHotspotFor + 1 else 0
            // Android's own join also lands the phone there, a moment before it answers.
            if (onHotspotFor >= 3) {
                DebugLog.i(TAG, "back on the hotspot by itself: closing Android's join request")
                rejoinedByItself = true
                HotspotHold.cancel(this@MainActivity)
            } else {
                handler.postDelayed(this, WATCH_STEP_MS)
            }
        }
    }

    private fun joinHotspot(spot: HotspotJoin) {
        if (joining) return
        stopHotspotWait()
        joining = true
        joinTried = true
        rejoinedByItself = false
        onHotspotFor = 0
        handler.removeCallbacks(networkWatch)
        failedOn = null
        showMessage("Joining the hotspot\u2026",
            "Android is putting this phone on \"${spot.ssid}\". Allow it if Android asks.",
            action = "Cancel") { HotspotHold.cancel(this) }
        HotspotHold.join(this, spot) { ok ->
            joining = false
            handler.removeCallbacks(joinWatch)
            if (isDestroyed) return@join
            if (ok || rejoinedByItself) search() else showSearchFailed()
        }
        if (joining) handler.postDelayed(joinWatch, WATCH_STEP_MS)
    }

    /** The phone's addresses, and where its own route led, when the last search failed. */
    private var failedOn: List<String>? = null

    private fun addresses() = com.dividetask.crimsonsteel.net.ServerLocator.localNetworks()
        .map { "${it.nic} ${it.address.hostAddress}" }.sorted() + "own route: ${LanRoute.ownRoute(this)}"

    /**
     * After a failed search: search again by itself once the phone's network
     * changes (it joined another Wi-Fi) or its own route does (mobile data
     * went off), so getting back to the server's network is all it takes.
     */
    private val networkWatch = object : Runnable {
        override fun run() {
            val was = failedOn ?: return
            if (!resumed || searching || playing) return
            val now = addresses()
            if (now == was) {
                handler.postDelayed(this, NETWORK_WATCH_MS)
            } else {
                DebugLog.i(TAG, "the phone's network changed ($was -> $now): searching again")
                search()
            }
        }
    }

    private fun watchNetwork() {
        failedOn = addresses()
        handler.removeCallbacks(networkWatch)
        handler.postDelayed(networkWatch, NETWORK_WATCH_MS)
    }

    /** Android's Wi-Fi list: over the app where it has a panel for it (Android 10+), else its settings page. */
    private fun openWifiSettings() {
        val panel = android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.Q &&
            runCatching { startActivity(android.content.Intent(android.provider.Settings.Panel.ACTION_WIFI)) }.isSuccess
        if (!panel) runCatching { startActivity(android.content.Intent(android.provider.Settings.ACTION_WIFI_SETTINGS)) }
            .onFailure { DebugLog.e(TAG, "could not open Wi-Fi settings", it) }
    }

    /** Android's panel with the mobile data and Wi-Fi switches (Android 10 and up); before that, its network settings. */
    private fun openInternetSettings() {
        val panel = android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.Q &&
            runCatching { startActivity(android.content.Intent(android.provider.Settings.Panel.ACTION_INTERNET_CONNECTIVITY)) }.isSuccess
        if (!panel) runCatching { startActivity(android.content.Intent(android.provider.Settings.ACTION_WIRELESS_SETTINGS)) }
            .onFailure { DebugLog.e(TAG, "could not open the internet settings", it) }
    }

    private fun checkAssignment() {
        Session.hello { r -> r.onSuccess { onHello(it) }.onFailure { onApiError(it) } }
    }

    /** The update in progress on the "Update required" screen: what Android or the download last said. */
    private var updateStatus: String? = null

    /** The server's build is newer than this app: every tab waits until it is installed. */
    private fun showUpdateRequired(version: String) {
        val updater = com.dividetask.crimsonsteel.net.AppUpdater
        // No button while Android installs: a second install closes the app a second time.
        updater.installing()?.let { v -> return showMessage("Update required", updater.installingText(v)) }
        showMessage("Update required",
            updateStatus ?: "The server has Crimson Steel $version. Install it to keep playing.",
            action = "Update to $version") {
            updater.start(this, version) { msg ->
                // While it installs the screen says so by itself; only what went wrong is kept for later.
                updateStatus = msg.takeIf { updater.installing() == null }
                showUpdateRequired(version)
            }
        }
    }

    override fun onNewIntent(intent: android.content.Intent) {
        super.onNewIntent(intent)
        com.dividetask.crimsonsteel.net.AppUpdater.handleStatus(this, intent)?.let { msg ->
            updateStatus = msg
            checkAssignment()
        }
    }

    private fun onHello(h: Hello) {
        joinTried = false
        if (com.dividetask.crimsonsteel.net.AppUpdater.needsUpdate(h.app)) {
            playing = false
            showUpdateRequired(h.app!!.version)
            handler.removeCallbacks(poll)
            handler.postDelayed(poll, pollDelay())
            return
        }
        updateStatus = null
        setTabTitle(h.tabTitle)
        val options = h.shared ?: h.characters?.takeIf { h.dmTablet }
        val sharedChanged = options?.map { it.id } != sharedOptions?.map { it.id } || h.dmTablet != dmTablet
        sharedOptions = options
        dmTablet = h.dmTablet
        // The Character picked on the bar left it (assigned a device of its own): back to DM / Shared.
        if (options == null || options.none { it.id == com.dividetask.crimsonsteel.net.Api.sharedAs }) {
            com.dividetask.crimsonsteel.net.Api.sharedAs = null
        }
        val c = h.character
        if (!h.dm && h.newCharacter) {
            if (creation == null || creationFor != null) showCreation()
            handler.removeCallbacks(poll)
            handler.postDelayed(poll, pollDelay())
            return
        }
        if (!h.dm && c != null && h.rebuild) {
            if (creation == null || creationFor != c.id) showCreation(rebuild = c.id)
            handler.removeCallbacks(poll)
            handler.postDelayed(poll, pollDelay())
            return
        }
        if (!h.dm && c != null && h.levelsOwed > 0) {
            if (levelUp == null || spotCheck) showLevelUp(c.name)
            handler.removeCallbacks(poll)
            handler.postDelayed(poll, pollDelay())
            return
        }
        // A Spot Check stays open until it is confirmed or left.
        if (!h.dm && c != null && levelUp != null && spotCheck) {
            handler.removeCallbacks(poll)
            handler.postDelayed(poll, pollDelay())
            return
        }
        if (h.dm) {
            if (!playing || !playingDm) { playingId = null; showPlaying("DM", dm = true) }
        } else if (c == null && h.choices != null) {
            if (h.choices != picking) showPicker(h.choices)
        } else if (c == null && h.shared != null) {
            showMessage("Shared tablet", "Every Character is on a tablet of its own.")
        } else if (c == null) {
            showMessage("Connected to ${h.campaign.ifBlank { "Crimson Steel" }}", "This tablet plays nobody yet.")
        } else if (!playing || playingDm || sharedChanged) {
            playingId = c.id
            showPlaying(c.name)
        } else if (c.id != playingId && options != null) {
            // A Shared tablet moved to whoever's turn it is, or the one picked on it.
            DebugLog.i(TAG, "shared tablet shows ${c.name} (#${c.id})")
            val followed = com.dividetask.crimsonsteel.net.Api.sharedAs == null
            playingId = c.id
            Session.sheet = null
            showPlaying(c.name)
            if (followed && !dmTablet) flashName()
            return
        } else if (c.id != playingId) {
            // Assigned another Character: start over as them, on the same tab.
            DebugLog.i(TAG, "device moved to ${c.name} (#${c.id})")
            playingId = c.id
            Session.sheet = null
            android.widget.Toast.makeText(this, "You are now ${c.name}", android.widget.Toast.LENGTH_SHORT).show()
            showPlaying(c.name)
            return
        } else {
            headerName?.text = c.name
        }
        handler.removeCallbacks(poll)
        handler.postDelayed(poll, pollDelay())
        if (h.hotspot != null && !holdDeclined && resumed) Session.hotspotToHold()?.let { holdHotspot(it) }
    }

    /** The player said no to Android's question, or Android could not hold it: not asked again until the app restarts. */
    private var holdDeclined = false

    /**
     * Connected over the hotspot: have Android hold the phone on it, so it does
     * not leave it for having no internet. Android asks the player the first
     * time; meanwhile the screen stays as it is.
     */
    private fun holdHotspot(spot: HotspotJoin) {
        if (joining) return
        joining = true
        DebugLog.i(TAG, "connected over the hotspot: asking Android to hold it")
        HotspotHold.join(this, spot) { ok ->
            joining = false
            if (isDestroyed) return@join
            if (ok) {
                search()
            } else {
                holdDeclined = true
                DebugLog.i(TAG, "the hotspot is not held: ${HotspotHold.failure ?: "declined"}")
                if (!playing) search()
            }
        }
    }

    /** A screen's request failed: lost the server, or the device was unassigned. */
    private fun onApiError(e: Throwable) {
        if (!resumed) return
        when {
            e is ApiException && e.error == "unassigned" -> { DebugLog.i(TAG, "device is no longer assigned"); checkAssignment() }
            e is ApiException && e.error == "not creating" -> { DebugLog.i(TAG, "device is no longer making a character"); checkAssignment() }
            e is ApiException -> android.widget.Toast.makeText(this, "Server error: ${e.error}", android.widget.Toast.LENGTH_SHORT).show()
            else -> { DebugLog.e(TAG, "lost the server; searching again", e); search() }   // network gone: find the server again
        }
    }

    /** The choices the picker on screen shows; null while another screen is up. */
    private var picking: List<com.dividetask.crimsonsteel.data.DeviceChoice>? = null

    /**
     * The tablet plays nobody: it picks for itself, with no approval. After
     * that only the DM changes it (docs/project/device_assignment.md → Picking on the tablet).
     */
    private fun showPicker(choices: List<com.dividetask.crimsonsteel.data.DeviceChoice>) {
        playing = false
        screen = null
        creation = null
        levelUp = null
        spotCheck = false
        if (picking == null) DebugLog.i(TAG, "screen: picking who plays")
        lastMessage = null
        picking = choices
        val col = Ui.vertical(this, 20)
        col.addView(Ui.text(this, "Who plays on this tablet?", 20f, Ui.GOLD, bold = true).apply { gravity = Gravity.CENTER },
            Ui.matchWidth(Ui.dp(this, 8)))
        var roles = false
        for (choice in choices) {
            // Characters first; DM, New Character and Shared set apart below them.
            val role = choice.key.toIntOrNull() == null
            val gap = if (role && !roles) 28 else 10
            roles = roles || role
            val label = if (choice.taken) "${choice.label}  (on another tablet)" else choice.label
            col.addView(Ui.bigButton(this, label, filled = !role, sizeSp = 18f, padDp = 16) { confirmPick(choice) },
                Ui.matchWidth(Ui.dp(this, gap)))
        }
        val page = LinearLayout(this).apply { orientation = LinearLayout.VERTICAL }
        page.addView(Ui.topBar(this, "Crimson Steel", ::openSettings).first, Ui.matchWidth())
        page.addView(android.widget.ScrollView(this).apply { addView(col) },
            LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, 0, 1f))
        root.removeAllViews()
        root.addView(page, FrameLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.MATCH_PARENT))
        attachAudioBar()
        tabViews.clear()
        headerName = null
        content = null
    }

    /** One tap too many is the DM's to undo, so every pick is confirmed. */
    private fun confirmPick(choice: com.dividetask.crimsonsteel.data.DeviceChoice) {
        val note = if (choice.taken) "${choice.label} is on another tablet, which will pick again." else null
        com.dividetask.crimsonsteel.ui.Popup.confirm(this, "This tablet: ${choice.label}?", note, choice.label) {
            DebugLog.i(TAG, "picked ${choice.label} (${choice.key})")
            Session.pick(choice.key) { r ->
                r.onFailure { e ->
                    val why = (e as? ApiException)?.error
                    android.widget.Toast.makeText(this, if (why == null) "Connection problem" else "Not available any more",
                        android.widget.Toast.LENGTH_SHORT).show()
                }
                picking = null
                checkAssignment()
            }
        }
    }

    private fun showMessage(title: String, body: String, action: String? = null,
                            second: Pair<String, () -> Unit>? = null, third: Pair<String, () -> Unit>? = null,
                            onAction: (() -> Unit)? = null) {
        playing = false
        picking = null
        screen = null
        creation = null
        levelUp = null
        spotCheck = false
        if (title != lastMessage) DebugLog.i(TAG, "screen: $title")
        lastMessage = title
        val page = LinearLayout(this).apply { orientation = LinearLayout.VERTICAL }
        page.addView(Ui.topBar(this, "Crimson Steel", ::openSettings).first, Ui.matchWidth())
        val col = Ui.vertical(this, 28).apply { gravity = Gravity.CENTER }
        page.addView(col, LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, 0, 1f))
        col.addView(Ui.text(this, title, 18f, Ui.GOLD, bold = true).apply { gravity = Gravity.CENTER },
            Ui.matchWidth())
        col.addView(Ui.text(this, body, 15f, Ui.TEXT_DIM).apply { gravity = Gravity.CENTER },
            Ui.matchWidth(Ui.dp(this, 10)))
        if (action != null && onAction != null) {
            col.addView(Button(this).apply { text = action; setOnClickListener { onAction() } },
                LinearLayout.LayoutParams(ViewGroup.LayoutParams.WRAP_CONTENT, ViewGroup.LayoutParams.WRAP_CONTENT).apply {
                    gravity = Gravity.CENTER_HORIZONTAL
                    topMargin = Ui.dp(this@MainActivity, 20)
                })
        }
        for (more in listOfNotNull(second, third)) {
            col.addView(Button(this).apply { text = more.first; setOnClickListener { more.second() } },
                LinearLayout.LayoutParams(ViewGroup.LayoutParams.WRAP_CONTENT, ViewGroup.LayoutParams.WRAP_CONTENT).apply {
                    gravity = Gravity.CENTER_HORIZONTAL
                    topMargin = Ui.dp(this@MainActivity, 8)
                })
        }
        if (action == "Search again" || second?.first == "Search again" || third?.first == "Search again") {
            col.addView(Ui.text(this, "Settings (\u2699\uFE0E) \u2192 Save debug log saves what the app tried to Downloads.", 12f, Ui.TEXT_FAINT).apply {
                gravity = Gravity.CENTER
            }, Ui.matchWidth(Ui.dp(this, 16)))
        }
        root.removeAllViews()
        root.addView(page, FrameLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.MATCH_PARENT))
        attachAudioBar()
        tabViews.clear()
        headerName = null
        content = null
    }

    // --- New Character (docs/project/player_creation.md) ---------------------------------

    /** The New Character flow on screen; its choices live in CreationState. */
    private var creation: com.dividetask.crimsonsteel.ui.CreationScreen? = null
    /** The character being rebuilt on [creation]; null for a new one. */
    private var creationFor: Int? = null

    private fun showCreation(rebuild: Int? = null) {
        playing = false
        picking = null
        screen = null
        DebugLog.i(TAG, "screen: new character")
        levelUp = null
        spotCheck = false
        lastMessage = null
        val page = LinearLayout(this).apply { orientation = LinearLayout.VERTICAL }
        val flow = if (rebuild != null) "Rebuild Character" else "New Character"
        val (bar, title) = Ui.topBar(this, flow, ::openSettings)
        page.addView(bar, Ui.matchWidth())
        creationFor = rebuild
        val c = com.dividetask.crimsonsteel.ui.CreationScreen(this, onCreated = { Session.sheet = null; checkAssignment() },
            onError = { onApiError(it) }, rebuild = rebuild, onStage = { title.text = "$flow — $it" })
        page.addView(c.view, LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, 0, 1f))
        root.removeAllViews()
        root.addView(page, FrameLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.MATCH_PARENT))
        tabViews.clear()
        headerName = null
        content = null
        creation = c
    }

    // --- Level up (docs/project/level_up.md) ------------------------------------------------

    /** The levels the character owes, on screen until they are taken; nothing else can be reached. */
    private var levelUp: com.dividetask.crimsonsteel.ui.LevelUpScreen? = null
    /** [levelUp] is a Spot Check (docs/project/spot_check.md), not a level. */
    private var spotCheck = false

    private fun showLevelUp(characterName: String, aspect: String? = null) {
        playing = false
        picking = null
        screen = null
        creation = null
        DebugLog.i(TAG, "screen: " + (aspect?.let { "spot check $it" } ?: "level up"))
        lastMessage = null
        val page = LinearLayout(this).apply { orientation = LinearLayout.VERTICAL }
        val heading = if (aspect != null) "$characterName — Spot Check" else "$characterName — Level Up"
        val (bar, title) = Ui.topBar(this, heading, ::openSettings)
        page.addView(bar, Ui.matchWidth())
        val leave: () -> Unit = { levelUp = null; spotCheck = false; Session.sheet = null; checkAssignment() }
        val l = com.dividetask.crimsonsteel.ui.LevelUpScreen(this,
            onDone = leave, onError = { onApiError(it) },
            onStage = { title.text = "$heading — $it" },
            source = { a, done -> if (aspect == null) Session.levelUpStep(a, done) else Session.spotCheckStep(aspect, a, done) },
            confirm = aspect?.let {
                com.dividetask.crimsonsteel.ui.LevelUpScreen.Confirm(com.dividetask.crimsonsteel.ui.SPOT_CHECK_LABELS.getValue(it),
                    take = { a, done -> Session.spotCheckTake(it, a, done) }, onLeave = leave)
            })
        page.addView(l.view, LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, 0, 1f))
        root.removeAllViews()
        root.addView(page, FrameLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.MATCH_PARENT))
        tabViews.clear()
        headerName = null
        content = null
        levelUp = l
        spotCheck = aspect != null
    }

    // --- Playing -------------------------------------------------------------------------

    /** The DM tablet plays as the DM: Initiative, any creature's Sheet, and the Compendium (docs/project/device_assignment.md → DM devices). */
    private var playingDm = false

    private fun showPlaying(characterName: String, dm: Boolean = false) {
        playing = true
        picking = null
        creation = null
        levelUp = null
        spotCheck = false
        // The DM's Sheet tab views other creatures' sheets, and rolls are sent as Session.sheet.
        if (playingDm != dm) Session.sheet = null
        playingDm = dm
        if (dm && current !in DM_TABS) current = Tab.INITIATIVE
        if (!dm) Session.dmSheetId = null
        val col = LinearLayout(this).apply { orientation = LinearLayout.VERTICAL }

        DebugLog.i(TAG, "screen: playing as $characterName")
        lastMessage = null
        // The DM tablet's title bar stays the DM's while it views as a Character.
        val (header, nameView) = Ui.topBar(this, if (dmTablet) "DM" else characterName, ::openSettings,
            onHistory = ::openHistory, onPhase = if (dmTablet) ::showPhaseDialog else null)
        headerName = nameView.takeIf { !dmTablet }
        col.addView(header, Ui.matchWidth())
        sharedOptions?.let { col.addView(sharedRow(it), Ui.matchWidth()) }

        val tabs = Ui.horizontal(this).apply { setBackgroundColor(Ui.SURFACE) }
        tabViews.clear()
        for (tab in if (dm) DM_TABS else Tab.entries) {
            val tv = Ui.text(this, if (tab == Tab.INITIATIVE) initiativeTitle else tab.label, 13f, Ui.TEXT_DIM, bold = true).apply {
                gravity = Gravity.CENTER
                setPadding(0, Ui.dp(context, 12), 0, Ui.dp(context, 12))
            }
            Ui.makeTappable(tv, this) { select(tab) }
            tabViews[tab] = tv
            tabs.addView(tv, Ui.weighted())
        }
        col.addView(tabs, Ui.matchWidth())

        content = FrameLayout(this)
        col.addView(content, LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, 0, 1f))

        root.removeAllViews()
        root.addView(col, FrameLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.MATCH_PARENT))
        attachAudioBar()
        select(current)
    }

    /**
     * The DM tablet's Phase list (android_app.md → Phase). Viewing as a Character, the tablet
     * first goes back to DM: only the DM's view knows the Phases and Scenes.
     */
    fun showPhaseDialog() {
        if (dmTablet && com.dividetask.crimsonsteel.net.Api.sharedAs != null) {
            com.dividetask.crimsonsteel.net.Api.sharedAs = null
            playingId = null
            checkAssignment()
        }
        com.dividetask.crimsonsteel.ui.PhaseDialog.show(this) { checkAssignment(); screen?.refresh(force = true) }
    }

    /** History, from the title bar: shown on the first tab, in place of its live view. */
    private fun openHistory() {
        if (current != Tab.INITIATIVE) select(Tab.INITIATIVE)
        (screen as? InitiativeScreen)?.openHistory()
    }

    /**
     * The Character bar (docs/project/device_assignment.md): DM (the DM tablet) or Shared (a Shared
     * tablet, following the turn) first, then each Character. A Character picked here makes the
     * tablet behave exactly as that Character's own.
     */
    private fun sharedRow(options: List<com.dividetask.crimsonsteel.data.CharacterRef>): View {
        val row = Ui.horizontal(this).apply {
            setBackgroundColor(Ui.SURFACE)
            setPadding(Ui.dp(context, 8), Ui.dp(context, 6), Ui.dp(context, 8), Ui.dp(context, 6))
        }
        val picked = com.dividetask.crimsonsteel.net.Api.sharedAs
        val choices = listOf<Triple<Int?, String, Boolean>>(Triple(null, if (dmTablet) "DM" else "Shared", false)) +
            options.map { Triple(it.id, it.name, it.npc) }
        // More than fit: each chip its own width, and the bar scrolls sideways.
        val scrolls = choices.size > 6
        for ((id, label, npc) in choices) {
            val on = id == picked
            val chip = Ui.text(this, label, 14f, if (on) Ui.GOLD else if (npc) Ui.AMBER else Ui.TEXT_DIM, bold = on).apply {
                gravity = Gravity.CENTER
                setPadding(Ui.dp(context, 12), Ui.dp(context, 8), Ui.dp(context, 12), Ui.dp(context, 8))
                background = if (on) Ui.rounded(Ui.SURFACE_HI, Ui.dpf(context, 8f), Ui.GOLD, Ui.dp(context, 1)) else null
            }
            Ui.makeTappable(chip, this) {
                com.dividetask.crimsonsteel.net.Api.sharedAs = id
                // Rebuilt for the pick: the server answers as that Character from now on.
                playingId = null
                checkAssignment()
            }
            if (scrolls) row.addView(chip, Ui.wrap()) else row.addView(chip, Ui.weighted())
        }
        if (!scrolls) return row
        return android.widget.HorizontalScrollView(this).apply {
            isHorizontalScrollBarEnabled = false
            setBackgroundColor(Ui.SURFACE)
            row.layoutParams = android.view.ViewGroup.LayoutParams(android.view.ViewGroup.LayoutParams.WRAP_CONTENT,
                android.view.ViewGroup.LayoutParams.WRAP_CONTENT)
            addView(row)
        }
    }

    /** The name at the top flashes when a Shared tablet moves to another Character by itself. */
    private fun flashName() {
        val v = headerName ?: return
        android.animation.ObjectAnimator.ofFloat(v, "alpha", 1f, 0.15f, 1f, 0.15f, 1f, 0.15f, 1f).apply {
            duration = 1800
            start()
        }
        v.setTextColor(Ui.GOLD)
        handler.postDelayed({ headerName?.setTextColor(Ui.TEXT) }, 2400)
    }

    private fun select(tab: Tab) {
        current = tab
        for ((t, tv) in tabViews) {
            val on = t == tab
            tv.setTextColor(if (on) Ui.TEXT else Ui.TEXT_DIM)
            tv.background = if (on) Ui.rounded(Ui.SURFACE_HI, 0f) else null
        }
        paintFirstTab()
        val onError: (Throwable) -> Unit = { onApiError(it) }
        val s: LiveScreen<*> = when (tab) {
            Tab.SHEET -> SheetScreen(this, onError, onSpotCheck = { aspect ->
                headerName?.text?.toString()?.let { showLevelUp(it, aspect) }
            })
            Tab.INITIATIVE -> InitiativeScreen(this, onError)
            Tab.NOTES -> NotesScreen(this, onError)
            Tab.COMPENDIUM -> CompendiumScreen(this, onError)
        }
        screen = s
        content?.removeAllViews()
        content?.addView(s.view, FrameLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.MATCH_PARENT))
        s.refresh(force = true)
        lastScreenRefresh = System.currentTimeMillis()
        // The sheet also feeds public rolls (character id + name), so make sure it is loaded once.
        if (tab != Tab.SHEET && Session.sheet == null && !playingDm) Session.sheet { }
        handler.removeCallbacks(poll)
        handler.postDelayed(poll, pollDelay())
    }

    private fun openSettings() {
        startActivity(android.content.Intent(this, SettingsActivity::class.java))
    }

    private companion object {
        const val KEY_TAB = "tab"
        val DM_TABS = listOf(Tab.INITIATIVE, Tab.SHEET, Tab.NOTES, Tab.COMPENDIUM)
        const val ASSIGNMENT_CHECK_MS = 4000L
        /** With live updates on: refresh by itself this rarely, just in case. */
        const val FALLBACK_MS = 30_000L
        const val NETWORK_WATCH_MS = 3000L
        const val WATCH_STEP_MS = 1000L
        /** The hotspot drops off the air for ~20 s when the computer's Wi-Fi region flips (hotspot.log, 2026-12-09). */
        const val HOTSPOT_GRACE_MS = 30_000L
        const val TAG = "main"
    }
}
