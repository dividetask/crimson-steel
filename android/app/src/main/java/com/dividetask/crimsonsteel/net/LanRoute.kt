package com.dividetask.crimsonsteel.net

import android.content.Context
import android.net.ConnectivityManager
import android.net.Network
import android.net.NetworkCapabilities
import android.os.Build
import com.dividetask.crimsonsteel.debug.DebugLog
import java.io.IOException
import java.net.Inet4Address
import java.net.URL
import java.net.URLConnection

/** Nothing was sent: the phone is on no Wi-Fi or wired network. */
class NotOnWifiException : IOException("this phone is on no Wi-Fi or wired network, and the app does not use mobile data")

/**
 * Keeps the app's connections on Wi-Fi (docs/project/android_app.md →
 * Connecting, "Wi-Fi only").
 *
 * The server is on the local network, so the app never uses mobile data (the
 * DM's decision, 2026-12-04). Android gives an app's connections to one
 * network: the one it has found to reach the internet. On a phone with
 * mobile data on, that is not a Wi-Fi with no internet — the DM's hotspot
 * while the DM's computer is offline. The phone stays joined to it and still
 * sends everything over mobile data, where the server is not.
 *
 * So each connection is opened where it can only go over Wi-Fi (or a wired
 * network): on the phone's own route when that leads over one, else on the
 * Wi-Fi itself. With no Wi-Fi, nothing is sent.
 *
 * Android refuses the second to an app whose traffic a VPN or firewall app
 * has taken (VpnService.Builder.allowBypass). The connection then fails —
 * it is not made again on the phone's own route, which is mobile data — and
 * [refused] says what the player can change.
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

    /** Where a connection to the server is opened. */
    sealed class Route<out T> {
        /** On this network, which the app names itself. [main]: where the phone would have sent it. */
        data class On<T>(val link: Link<T>, val main: Link<T>?) : Route<T>()

        /** On the phone's own route, which leads over Wi-Fi or a wired network. */
        object Own : Route<Nothing>()

        /** Nowhere: the phone is on no Wi-Fi or wired network. */
        object None : Route<Nothing>()
    }

    /**
     * The route for a connection to [server]. [active] is the network the
     * phone's own route leads to — a VPN's, when one has taken this app's
     * traffic. [hostedHere]: whether the server is on a network the phone
     * hosts itself (the function of that name).
     */
    fun <T> route(server: String, links: List<Link<T>>, active: T?, hostedHere: () -> Boolean = { false }): Route<T> {
        val local = links.filter { it.kind in ConnectionText.LOCAL_KINDS }
        val main = links.firstOrNull { it.handle == active }
        val lan = local.firstOrNull { l -> l.addresses.any { (own, prefix) -> ConnectionText.sameSubnet(own, prefix, server) } }
        return when {
            // Over Wi-Fi already. Through a VPN or firewall app there, the player's own rule for Wi-Fi
            // stands: it is not the app's to go around. Straight, unless the server is on another
            // Wi-Fi or wired network of the phone's.
            main != null && main.carrier in ConnectionText.LOCAL_KINDS &&
                (main.kind == VPN || lan == null || lan.handle == main.handle) -> Route.Own
            lan != null -> Route.On(lan, main)
            hostedHere() -> Route.Own
            // The server is beyond the Wi-Fi's own addresses: through the Wi-Fi all the same, never mobile data.
            local.isNotEmpty() -> Route.On(local.first(), main)
            else -> Route.None
        }
    }

    /**
     * Whether [server] is on a network this phone hosts itself: its own
     * hotspot, Wi-Fi Direct, a cable to a computer. Such a network is none
     * of Android's ([known]: the addresses of those), so there is nothing to
     * name, and the phone sends what is addressed to it straight there.
     */
    fun hostedHere(server: String, nets: List<ServerLocator.LocalNet>, known: Set<String>): Boolean = nets.any { n ->
        val own = n.address.hostAddress ?: return@any false
        own !in known && ServerLocator.kind(n.nic) !in ServerLocator.NOT_LOCAL && ConnectionText.sameSubnet(own, n.prefix, server)
    }

    /**
     * Whether the phone's own route leads over Wi-Fi or a wired network. A
     * broadcast to 255.255.255.255 follows that route.
     */
    fun <T> ownRouteLocal(links: List<Link<T>>, active: T?): Boolean =
        links.firstOrNull { it.handle == active }?.let { it.carrier in ConnectionText.LOCAL_KINDS } ?: false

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

    /** The Settings row while the app names the network itself. */
    fun describe(lan: Link<*>, main: Link<*>?): String =
        "Straight over ${lan.kind}" + (if (!lan.validated) ", which has no internet" else "") + "." +
            (main?.let { " Everything else on the phone uses ${inText(it.carrier)}${if (it.kind == VPN) ", through a VPN" else ""}." } ?: "")

    /**
     * For the screen of a failed search: Android would not open a connection
     * on [lan]. [main]: where the phone sends its connections. [vpn]: one is on.
     */
    fun refusalText(lan: Link<*>, main: Link<*>?, vpn: Boolean): String {
        val mobile = main?.carrier == MOBILE
        val where = when {
            mobile && !lan.validated -> "This phone's ${lan.kind} has no internet, so Android sends the phone's connections over mobile data."
            mobile -> "Android sends this phone's connections over mobile data, not its ${lan.kind}."
            else -> "Android does not send this phone's connections over its ${lan.kind}."
        }
        val who = when {
            vpn && mobile -> " A VPN or firewall app (for example NetGuard) then keeps Crimson Steel off the ${lan.kind}, " +
                "and Crimson Steel does not use mobile data."
            vpn -> " A VPN or firewall app (for example NetGuard) keeps Crimson Steel off the ${lan.kind}."
            else -> " Android would not let Crimson Steel use the ${lan.kind} itself."
        }
        val fix = when {
            mobile && !lan.validated -> "\n\nTurn mobile data off, or choose to stay connected when Android says the ${lan.kind} has no internet."
            mobile -> "\n\nTurn mobile data off."
            vpn -> "\n\nLeave Crimson Steel out of that app."
            else -> ""
        }
        return where + who + fix
    }

    /** A network by name: "Wi-Fi", "VPN over mobile data". No network is "none". */
    fun title(link: Link<*>?): String = link?.let { l -> l.kind + (l.over?.let { " over ${inText(it)}" } ?: "") } ?: "none"

    /** The phone's networks in one line, for the debug log. */
    fun summary(links: List<Link<*>>, active: Any?): String = links.joinToString("; ") { l ->
        title(l) + " " +
            l.addresses.joinToString(" ") { "${it.first}/${it.second}" }.ifEmpty { "(no IPv4 address)" } +
            (if (!l.validated && l.kind != VPN) ", no internet" else "") +
            (if (l.handle == active) ", takes this app's connections" else "")
    }.ifEmpty { "none" }

    /**
     * Android's answer to a socket it will not put on a network
     * (Network.bindSocket), or will not let connect there. A network that
     * has just gone answers ENONET, which is not a refusal.
     */
    fun isRefusal(e: Throwable): Boolean = generateSequence(e) { it.cause }.take(5).any { t ->
        t.message.orEmpty().let { "EPERM" in it && ("Binding socket to network" in it || "connect" in it) }
    }

    private fun inText(kind: String) = if (kind == MOBILE) "mobile data" else kind

    // --- On the phone -----------------------------------------------------------------

    /** How the app reaches the server while it names the network itself, for Settings and a saved log. */
    @Volatile var direct: String? = null
        private set

    /** Why Android would not open a connection on the Wi-Fi, for the screen of a failed search. */
    @Volatile var refused: String? = null
        private set

    @Volatile private var taken: Route<Network>? = null

    /** A new search starts: what an earlier one was refused may be allowed now. */
    fun reset(ctx: Context) {
        refused = null
        runCatching {
            val cm = manager(ctx) ?: return
            DebugLog.i(TAG, "networks: ${summary(links(cm), active(cm))}")
        }
    }

    /** A connection to [url] that can only go over Wi-Fi or a wired network. */
    fun open(ctx: Context, url: URL): URLConnection {
        val route: Route<Network> = when {
            // Held on the hotspot, every connection of the app is on it already (HotspotHold).
            HotspotHold.held != null -> Route.Own
            else -> try {
                choose(ctx, url.host)
            } catch (e: Exception) {
                // Better the phone's own route than no app at all on a phone that will not tell.
                if (taken != Route.Own) DebugLog.e(TAG, "could not read the phone's networks", e)
                Route.Own
            }
        }
        note(route)
        return when (route) {
            is Route.On -> route.link.handle.openConnection(url)
            Route.Own -> url.openConnection()
            Route.None -> throw NotOnWifiException()
        }
    }

    /**
     * A connection [open] gave out failed with [e]. When Android would not
     * put it on the network the app named, [refused] says so.
     */
    fun failed(ctx: Context, e: Throwable) {
        val on = taken as? Route.On ?: return
        if (refused != null || !isRefusal(e)) return
        val vpn = LocalNetwork.vpnActive(ctx)
        refused = refusalText(on.link, on.main, vpn)
        DebugLog.i(TAG, "Android would not open a connection on the ${on.link.kind} itself " +
            "(${DebugLog.describe(e)}; VPN ${if (vpn) "on" else "off"})")
    }

    /** Whether a broadcast to 255.255.255.255 would leave over Wi-Fi or a wired network. */
    fun ownRouteLocal(ctx: Context): Boolean = HotspotHold.held != null || runCatching {
        val cm = manager(ctx) ?: return true
        ownRouteLocal(links(cm), active(cm))
    }.getOrDefault(true)

    /**
     * What the phone's own route leads to, by name. When it changes, a
     * connection Android refused may get through: mobile data went off, or
     * Android was told to stay on a Wi-Fi with no internet.
     */
    fun ownRoute(ctx: Context): String = runCatching {
        val cm = manager(ctx) ?: return "unknown"
        val active = active(cm)
        title(links(cm).firstOrNull { it.handle == active })
    }.getOrDefault("unknown")

    private fun note(route: Route<Network>) {
        val was = taken
        taken = route
        direct = (route as? Route.On)?.let { describe(it.link, it.main) }
        val same = if (was is Route.On && route is Route.On) was.link.handle == route.link.handle else was == route
        if (same) return
        DebugLog.i(TAG, when (route) {
            is Route.On -> "the phone sends its connections over ${inText(route.main?.carrier ?: "no network")}: " +
                "opening them on the ${route.link.kind} itself"
            Route.Own -> "taking the phone's own route"
            Route.None -> "on no Wi-Fi or wired network: nothing is sent"
        })
    }

    private fun manager(ctx: Context) = ctx.getSystemService(Context.CONNECTIVITY_SERVICE) as? ConnectivityManager

    private fun choose(ctx: Context, host: String): Route<Network> {
        val cm = manager(ctx) ?: return Route.Own
        val links = links(cm)
        return route(host, links, active(cm)) {
            hostedHere(host, ServerLocator.localNetworks(), links.flatMap { l -> l.addresses.map { it.first } }.toSet())
        }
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
