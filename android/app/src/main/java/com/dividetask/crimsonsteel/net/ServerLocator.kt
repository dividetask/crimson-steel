package com.dividetask.crimsonsteel.net

import com.dividetask.crimsonsteel.debug.DebugLog
import org.json.JSONObject
import java.net.DatagramPacket
import java.net.DatagramSocket
import java.net.Inet4Address
import java.net.InetAddress
import java.net.NetworkInterface
import java.net.SocketTimeoutException

/** A Crimson Steel server found on the network. */
data class ServerInfo(val host: String, val port: Int, val name: String) {
    val baseUrl: String get() = "http://$host:$port"
}

/** What one [ServerLocator.discover] run did: the server that answered (if any) and where its probe went. */
data class Discovery(val server: ServerInfo?, val probed: List<String>, val error: String? = null)

/**
 * Finds the Crimson Steel server on the same Wi-Fi network without asking for
 * an IP address.
 *
 * [discover] broadcasts a UDP probe and takes the first valid reply
 * (lib/lan_discovery.rb on the server). The reply's source address is the
 * server's address; the reply body carries its HTTP port. There is no
 * fallback that probes other devices on the network.
 *
 * Every step is written to the debug log.
 */
object ServerLocator {
    const val PORT = 47567
    const val DEFAULT_HTTP_PORT = 4567
    const val PROBE = "CRIMSON_STEEL_DISCOVER 1"
    const val SERVICE = "crimson-steel"
    private const val TAG = "discovery"

    /** Parse a discovery reply; null if it is not from a Crimson Steel server. */
    fun parseReply(body: String, fromHost: String): ServerInfo? = runCatching {
        val j = JSONObject(body)
        if (j.optString("service") != SERVICE) return null
        val port = j.getInt("http_port")
        if (port !in 1..65535) return null
        ServerInfo(fromHost, port, j.optString("name"))
    }.getOrNull()

    /** This phone's IPv4 addresses with their prefix length and broadcast address (for the log and Settings). */
    data class LocalNet(val nic: String, val address: Inet4Address, val prefix: Int, val broadcast: InetAddress?)

    fun localNetworks(): List<LocalNet> = runCatching {
        NetworkInterface.getNetworkInterfaces().toList()
            .filter { it.isUp && !it.isLoopback }
            .flatMap { nic ->
                nic.interfaceAddresses.mapNotNull { ia ->
                    (ia.address as? Inet4Address)?.let { LocalNet(nic.name, it, ia.networkPrefixLength.toInt(), ia.broadcast) }
                }
            }
    }.onFailure { DebugLog.e(TAG, "listing network interfaces failed", it) }.getOrDefault(emptyList())

    /**
     * What a network interface is, for people: Android's own answer ([known],
     * LocalNetwork.interfaceKinds) or, failing that, its name. Null when
     * neither says. A mobile network's IPv4 side is a second interface named
     * after the first (v4-rmnet2 for rmnet2).
     */
    fun kind(nic: String, known: Map<String, String> = emptyMap()): String? =
        known[nic] ?: known[nic.removePrefix("v4-")] ?: when {
            nic.startsWith("wlan") -> WIFI
            nic.startsWith("eth") -> "Ethernet"
            nic.startsWith("rmnet") || nic.startsWith("v4-") || nic.startsWith("ccmni") -> "Mobile data"
            nic.startsWith("tun") || nic.startsWith("ppp") -> "VPN"
            else -> null
        }

    private const val WIFI = "Wi-Fi"
    /** The kinds of interface the app sends nothing over. */
    val NOT_LOCAL = setOf("Mobile data", "VPN")
    private val KIND_ORDER = listOf(WIFI, "Ethernet", "Mobile data", "VPN")

    /**
     * One line per address for Settings, e.g. "Wi-Fi 10.0.41.126/23". A phone
     * has several at once (Wi-Fi, mobile data, a VPN's tunnel), so each says
     * which it is; the local network — where the server is found — comes first.
     */
    fun describe(nets: List<LocalNet>, known: Map<String, String> = emptyMap()): List<String> =
        nets.map { (kind(it.nic, known) ?: it.nic) to "${it.address.hostAddress}/${it.prefix}" }
            .sortedBy { (k, _) -> KIND_ORDER.indexOf(k).let { i -> if (i < 0) KIND_ORDER.size else i } }
            .map { (k, address) -> "$k $address" }

    /**
     * Where the probe goes: the broadcast address of every network the phone
     * is on except mobile data and a VPN's tunnel, which the app does not
     * use. A broadcast to such an address leaves on its own network whatever
     * the phone's route is. [everywhere] adds 255.255.255.255, which follows
     * that route: for when it leads over Wi-Fi.
     */
    fun targets(nets: List<LocalNet>, known: Map<String, String> = emptyMap(), everywhere: Boolean = true): List<InetAddress> =
        (nets.filter { kind(it.nic, known) !in NOT_LOCAL }.mapNotNull { it.broadcast } +
            listOfNotNull(InetAddress.getByName("255.255.255.255").takeIf { everywhere })).distinct()

    /** Blocking. Call from a background thread. [known], [everywhere]: see [targets]. */
    fun discover(attempts: Int = 3, listenMs: Long = 1200, known: Map<String, String> = emptyMap(), everywhere: Boolean = true): Discovery {
        val probe = PROBE.toByteArray()
        val nets = localNetworks()
        if (nets.isEmpty()) DebugLog.i(TAG, "no active IPv4 network interface (is Wi-Fi on?)")
        nets.forEach { DebugLog.i(TAG, "interface ${it.nic}: ${it.address.hostAddress}/${it.prefix} broadcast ${it.broadcast?.hostAddress}") }
        val targets = targets(nets, known, everywhere)
        if (targets.isEmpty()) {
            DebugLog.i(TAG, "no Wi-Fi or wired network to search on")
            return Discovery(null, emptyList(), "not on Wi-Fi")
        }
        val probed = LinkedHashSet<String>()
        var error: String? = null
        try {
            DatagramSocket().use { socket ->
                socket.broadcast = true
                socket.soTimeout = 250
                val buf = ByteArray(1024)
                for (attempt in 1..attempts) {
                    for (t in targets) {
                        runCatching { socket.send(DatagramPacket(probe, probe.size, t, PORT)) }
                            .onSuccess {
                                t.hostAddress?.let { a -> probed += a }
                                DebugLog.i(TAG, "attempt $attempt: probe sent to ${t.hostAddress}:$PORT")
                            }
                            .onFailure {
                                error = DebugLog.describe(it)
                                DebugLog.e(TAG, "attempt $attempt: probe to ${t.hostAddress}:$PORT failed", it)
                            }
                    }
                    val deadline = System.currentTimeMillis() + listenMs
                    while (System.currentTimeMillis() < deadline) {
                        val packet = DatagramPacket(buf, buf.size)
                        try {
                            socket.receive(packet)
                        } catch (_: SocketTimeoutException) {
                            continue
                        }
                        val body = String(packet.data, 0, packet.length, Charsets.UTF_8)
                        val host = packet.address?.hostAddress ?: continue
                        val found = parseReply(body, host)
                        DebugLog.i(TAG, "reply from $host: ${body.take(200)}${if (found == null) " (ignored)" else ""}")
                        if (found != null) return Discovery(found, probed.toList())
                    }
                    DebugLog.i(TAG, "attempt $attempt: no reply within ${listenMs}ms")
                }
            }
        } catch (e: Exception) {
            DebugLog.e(TAG, "UDP discovery failed", e)
            error = DebugLog.describe(e)
        }
        return Discovery(null, probed.toList(), error)
    }
}
