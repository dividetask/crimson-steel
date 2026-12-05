package com.dividetask.crimsonsteel.net

/** What a search for the server did, kept for Settings and the header of a shared log. */
data class SearchReport(
    /** The remembered server, when it was tried and did not answer. */
    val rememberedFailed: String? = null,
    /** The broadcast addresses the probe went to. */
    val probed: List<String> = emptyList(),
    /** Why a probe could not be sent. */
    val probeError: String? = null,
    /** The server that answered the broadcast. */
    val found: String? = null,
)

/**
 * The connection as Settings and a shared log's header show it.
 *
 * "Server" is only ever the server the app is talking to. The address
 * remembered from last time is its own row, so an old address never reads as
 * a connection (docs/project/android_app.md → Settings).
 */
object ConnectionText {
    fun rows(server: String?, remembered: String?, searching: Boolean, last: SearchReport?): List<Pair<String, String>> {
        if (server != null) return listOf("Server" to server)
        val rows = mutableListOf("Server" to "Not connected")
        val report = last.takeIf { !searching }
        if (remembered != null) {
            rows += "Last server" to if (report?.rememberedFailed == remembered) "$remembered — did not answer" else remembered
        }
        val search = when {
            searching -> "Searching…"
            report == null -> null
            report.found != null -> "${report.found} answered the broadcast, but the connection failed"
            report.probed.isNotEmpty() -> "No reply to the broadcast on ${report.probed.joinToString(", ")}"
            else -> "Could not send the broadcast" + (report.probeError?.let { ": $it" } ?: "")
        }
        if (search != null) rows += "Search" to search
        return rows
    }

    /**
     * The phone has moved to another network than the server it last reached:
     * title and text for the search-failed screen. Null when [lastHost] is on
     * one of the phone's Wi-Fi (or wired) networks, or nothing tells.
     *
     * [hotspot]: the server's own hotspot, when that is how the phone last
     * reached it. A phone can leave it by itself for another saved network
     * (docs/project/hotspot.md → When a phone drops off it).
     */
    fun otherNetwork(lastHost: String, hotspot: String?, nets: List<ServerLocator.LocalNet>,
                     kinds: Map<String, String> = emptyMap()): Pair<String, String>? {
        if (ipv4(lastHost) == null || onServersNetwork(lastHost, nets, kinds)) return null
        val local = nets.filter { ServerLocator.kind(it.nic, kinds) in LOCAL_KINDS }
        if (local.isEmpty()) return null
        val here = local.joinToString(", ") { it.address.hostAddress ?: "" }
        return if (hotspot != null) {
            "Not on the hotspot" to "This phone last reached the server over the hotspot \"$hotspot\" and is now on " +
                "another Wi-Fi network ($here). Join \"$hotspot\" again: the app reconnects by itself."
        } else {
            "On a different Wi-Fi network" to "The server was last at $lastHost, which is not on this phone's Wi-Fi " +
                "network ($here). Join the Wi-Fi network the DM's computer is on: the app reconnects by itself."
        }
    }

    /** Whether [lastHost] (an IPv4 address) is on one of the phone's Wi-Fi (or wired) networks. */
    fun onServersNetwork(lastHost: String, nets: List<ServerLocator.LocalNet>, kinds: Map<String, String> = emptyMap()): Boolean {
        if (ipv4(lastHost) == null) return false
        return nets.filter { ServerLocator.kind(it.nic, kinds) in LOCAL_KINDS }
            .any { sameSubnet(it.address.hostAddress ?: "", it.prefix, lastHost) }
    }

    /** Whether [other] is inside the network of the address [own]/[prefix] (IPv4). */
    fun sameSubnet(own: String, prefix: Int, other: String): Boolean {
        val a = ipv4(own) ?: return false
        val b = ipv4(other) ?: return false
        val mask = if (prefix <= 0) 0 else -1 shl (32 - prefix.coerceAtMost(32))
        return (a and mask) == (b and mask)
    }

    /** The kinds of network a server is found on. */
    val LOCAL_KINDS = setOf("Wi-Fi", "Ethernet")

    private fun ipv4(text: String): Int? {
        val parts = text.split('.')
        if (parts.size != 4) return null
        return parts.fold(0) { acc, p -> (acc shl 8) or (p.toIntOrNull()?.takeIf { it in 0..255 } ?: return null) }
    }
}
