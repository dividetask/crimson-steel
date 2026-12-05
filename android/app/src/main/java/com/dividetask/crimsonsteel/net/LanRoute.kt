package com.dividetask.crimsonsteel.net

import android.content.Context
import android.net.ConnectivityManager
import android.net.Network
import android.net.NetworkCapabilities
import android.os.Build
import com.dividetask.crimsonsteel.debug.DebugLog
import java.net.Inet4Address
import java.net.URL
import java.net.URLConnection

/**
 * Opens the app's connections on the network the server is on, when the
 * phone would send them somewhere else (docs/project/android_app.md →
 * Connecting, "A Wi-Fi with no internet").
 *
 * Android gives an app's connections to one network: the one it trusts to
 * reach the internet. A Wi-Fi with no internet — the DM's hotspot while the
 * DM's computer is offline — is not that network on a phone with mobile
 * data. The phone stays joined to it and still sends everything over mobile
 * data, where the server is not. A connection opened on the Wi-Fi itself
 * arrives.
 *
 * Android refuses that to an app whose traffic a VPN or firewall app has
 * taken (VpnService.Builder.allowBypass). The request is then made again on
 * the normal route, and [refused] says what the player can change.
 */
object LanRoute {
    private const val TAG = "route"
    const val VPN = "VPN"
    const val MOBILE = "Mobile data"

    /** One of the phone's networks, as Android describes it. [T] is Android's Network; a test brings its own. */
    data class Link<T>(
        val handle: T,
        /** "Wi-Fi", "Ethernet", "Mobile data" or "VPN". */
        val kind: String,
        /** IPv4 addresses with their prefix length. */
        val addresses: List<Pair<String, Int>>,
        /** A VPN: the kind of network it runs over, when Android says. */
        val over: String? = null,
        /** Android has reached the internet through it. */
        val validated: Boolean = true,
    ) {
        /** Where a connection given to this network ends up: for a VPN, the network under it. */
        val carrier: String get() = over ?: kind
    }

    /**
     * The network to open a connection to [server] on, or null to leave it to
     * the phone: the Wi-Fi or wired network [server] is on, unless the
     * phone's connections go there already. [active] is the network they go
     * to — a VPN's, when one has taken this app's traffic.
     */
    fun <T> pick(server: String, links: List<Link<T>>, active: T?): Link<T>? {
        val lan = links.firstOrNull { l ->
            l.kind in ConnectionText.LOCAL_KINDS && l.addresses.any { (own, prefix) -> ConnectionText.sameSubnet(own, prefix, server) }
        } ?: return null
        val main = links.firstOrNull { it.handle == active } ?: return lan
        return when {
            main.handle == lan.handle -> null
            // A firewall app over Wi-Fi is applying the player's own rule for Wi-Fi: not the app's to go around.
            main.kind == VPN && main.over in ConnectionText.LOCAL_KINDS -> null
            else -> lan
        }
    }

    /**
     * Android 9 and up say what a VPN runs over. Before that it is worked
     * out: Android uses a Wi-Fi or wired network that has internet, and mobile
     * data when that one has none.
     */
    fun <T> nameCarriers(links: List<Link<T>>): List<Link<T>> {
        if (links.none { it.kind == VPN && it.over == null }) return links
        val real = links.filter { it.kind != VPN }
        val under = (real.firstOrNull { it.kind in ConnectionText.LOCAL_KINDS && it.validated }
            ?: real.firstOrNull { it.kind == MOBILE } ?: real.firstOrNull())?.kind
        return links.map { if (it.kind == VPN && it.over == null) it.copy(over = under) else it }
    }

    /** The Settings row: how the app reaches the server while it does not take the phone's normal route. */
    fun describe(lan: Link<*>, main: Link<*>?): String =
        "Straight over ${lan.kind}" + (if (!lan.validated) ", which has no internet" else "") + "." +
            (main?.let { " Everything else on the phone uses ${inText(it.carrier)}${if (it.kind == VPN) ", through a VPN" else ""}." } ?: "")

    /** For the screen of a failed search: Android would not open a connection on [lan]. [vpn]: one is on. */
    fun refusalText(lan: Link<*>, main: Link<*>?, vpn: Boolean): String {
        val mobile = main?.carrier == MOBILE
        val where = "This phone sends its connections over ${inText(main?.carrier ?: "another network")}, not the ${lan.kind} " +
            "the server is on" + (if (!lan.validated) ", because that ${lan.kind} has no internet" else "") + "."
        val how = when {
            vpn && mobile -> " A VPN or firewall app (for example NetGuard) keeps Crimson Steel from using it directly: " +
                "allow Crimson Steel on mobile data in that app, or turn mobile data off."
            vpn -> " A VPN or firewall app (for example NetGuard) keeps Crimson Steel from using it directly: leave Crimson Steel out of that app."
            mobile -> " Android would not let Crimson Steel use it directly. Turn mobile data off."
            else -> " Android would not let Crimson Steel use it directly."
        }
        return where + how
    }

    /** The phone's networks in one line, for the debug log. */
    fun summary(links: List<Link<*>>, active: Any?): String = links.joinToString("; ") { l ->
        l.kind + (l.over?.let { " over ${inText(it)}" } ?: "") + " " +
            l.addresses.joinToString(" ") { "${it.first}/${it.second}" }.ifEmpty { "(no IPv4 address)" } +
            (if (!l.validated && l.kind != VPN) ", no internet" else "") +
            (if (l.handle == active) ", takes this app's connections" else "")
    }.ifEmpty { "none" }

    /**
     * Android's answer to a socket it will not put on a network
     * (Network.bindSocket), or will not let connect there. Both come before
     * anything is sent, so the request can be made again. A network that has
     * just gone answers ENONET, which is not a refusal.
     */
    fun isRefusal(e: Throwable): Boolean = generateSequence(e) { it.cause }.take(5).any { t ->
        t.message.orEmpty().let { "EPERM" in it && ("Binding socket to network" in it || "connect" in it) }
    }

    private fun inText(kind: String) = if (kind == MOBILE) "mobile data" else kind

    // --- On the phone -----------------------------------------------------------------

    private class Choice(val lan: Link<Network>, val main: Link<Network>?)

    /** The route in use, for Settings and a saved log. Null on the phone's normal route. */
    @Volatile var direct: String? = null
        private set

    /** Why the app could not use the server's own network, for the screen of a failed search. */
    @Volatile var refused: String? = null
        private set

    @Volatile private var chosen: Choice? = null
    /** A network Android refused: left alone until the next search. */
    @Volatile private var barred: Network? = null

    /** A new search starts: what an earlier one was refused may be allowed now. */
    fun reset(ctx: Context) {
        barred = null
        refused = null
        runCatching {
            val cm = manager(ctx) ?: return
            DebugLog.i(TAG, "networks: ${summary(links(cm), active(cm))}")
        }
    }

    /** A connection to [url], on the server's own network when the phone would not use it. */
    fun open(ctx: Context, url: URL): URLConnection {
        // Held on the hotspot, every connection of the app is on it already (HotspotHold).
        val choice = if (HotspotHold.held != null) null else runCatching { choose(ctx, url.host) }.getOrNull()
        val use = choice?.takeIf { it.lan.handle != barred }
        val changed = use?.lan?.handle != chosen?.lan?.handle
        chosen = use
        direct = use?.let { describe(it.lan, it.main) }
        if (changed) {
            DebugLog.i(TAG, if (use == null) "taking the phone's normal route" else
                "the server is on this phone's ${use.lan.kind}, and the phone sends its connections over " +
                    "${inText(use.main?.carrier ?: "no network")}: opening them on the ${use.lan.kind} itself")
        }
        return use?.lan?.handle?.openConnection(url) ?: url.openConnection()
    }

    /**
     * A connection [open] gave out failed with [e]. True when Android would
     * not put it on the chosen network: the caller makes the request again,
     * and [open] then takes the normal route.
     */
    fun refusedBy(ctx: Context, e: Throwable): Boolean {
        val was = chosen ?: return false
        if (!isRefusal(e)) return false
        val vpn = LocalNetwork.vpnActive(ctx)
        barred = was.lan.handle
        refused = refusalText(was.lan, was.main, vpn)
        DebugLog.i(TAG, "Android would not open a connection on the ${was.lan.kind} itself " +
            "(${DebugLog.describe(e)}; VPN ${if (vpn) "on" else "off"})")
        return true
    }

    private fun manager(ctx: Context) = ctx.getSystemService(Context.CONNECTIVITY_SERVICE) as? ConnectivityManager

    private fun choose(ctx: Context, host: String): Choice? {
        val cm = manager(ctx) ?: return null
        val links = links(cm)
        val active = active(cm)
        val lan = pick(host, links, active) ?: return null
        return Choice(lan, links.firstOrNull { it.handle == active })
    }

    private fun links(cm: ConnectivityManager): List<Link<Network>> {
        @Suppress("DEPRECATION")
        return nameCarriers(cm.allNetworks.mapNotNull { n ->
            val caps = cm.getNetworkCapabilities(n) ?: return@mapNotNull null
            val vpn = caps.hasTransport(NetworkCapabilities.TRANSPORT_VPN)
            val under = LocalNetwork.transport(caps)
            val addresses = cm.getLinkProperties(n)?.linkAddresses.orEmpty().mapNotNull { la ->
                (la.address as? Inet4Address)?.hostAddress?.let { it to la.prefixLength }
            }
            Link(n, if (vpn) VPN else under ?: return@mapNotNull null, addresses, over = under.takeIf { vpn },
                validated = Build.VERSION.SDK_INT < Build.VERSION_CODES.M ||
                    caps.hasCapability(NetworkCapabilities.NET_CAPABILITY_VALIDATED))
        })
    }

    /** The network this app's connections go to when it does not choose. */
    private fun active(cm: ConnectivityManager): Network? {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) return cm.activeNetwork
        @Suppress("DEPRECATION")
        val type = cm.activeNetworkInfo?.type ?: return null
        @Suppress("DEPRECATION")
        return cm.allNetworks.firstOrNull { cm.getNetworkInfo(it)?.type == type }
    }
}
