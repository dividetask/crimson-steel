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
}
