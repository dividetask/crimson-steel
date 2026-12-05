package com.dividetask.crimsonsteel.net

import android.content.Context
import android.net.ConnectivityManager
import android.net.NetworkCapabilities

/**
 * Whether a VPN is running on the phone. Firewall apps such as NetGuard work
 * as a VPN, so this is shown in Settings, written to the debug log, and used
 * for the hint on the screens of a failed search. The app's connections take the
 * phone's normal route, through such an app, except while the phone is held
 * on the server's hotspot ([HotspotHold]) or would send them to another
 * network than the server's ([LanRoute]).
 */
object LocalNetwork {
    fun vpnActive(ctx: Context): Boolean = runCatching {
        val cm = ctx.getSystemService(Context.CONNECTIVITY_SERVICE) as? ConnectivityManager ?: return false
        @Suppress("DEPRECATION")
        cm.allNetworks.any { n -> cm.getNetworkCapabilities(n)?.hasTransport(NetworkCapabilities.TRANSPORT_VPN) == true }
    }.getOrDefault(false)

    /** What each of the phone's network interfaces is ("Wi-Fi", "Mobile data", "VPN", "Ethernet"), by interface name. */
    fun interfaceKinds(ctx: Context): Map<String, String> = runCatching {
        val cm = ctx.getSystemService(Context.CONNECTIVITY_SERVICE) as? ConnectivityManager ?: return emptyMap()
        @Suppress("DEPRECATION")
        cm.allNetworks.mapNotNull { n ->
            val nic = cm.getLinkProperties(n)?.interfaceName ?: return@mapNotNull null
            val caps = cm.getNetworkCapabilities(n) ?: return@mapNotNull null
            // A VPN also reports the transport of the network under it, so it is asked first.
            val kind = if (caps.hasTransport(NetworkCapabilities.TRANSPORT_VPN)) "VPN" else transport(caps) ?: return@mapNotNull null
            nic to kind
        }.toMap()
    }.getOrDefault(emptyMap())

    /** What carries a network's traffic: for a VPN, the network under it. Null when Android names none of these. */
    fun transport(caps: NetworkCapabilities): String? = when {
        caps.hasTransport(NetworkCapabilities.TRANSPORT_WIFI) -> "Wi-Fi"
        caps.hasTransport(NetworkCapabilities.TRANSPORT_CELLULAR) -> "Mobile data"
        caps.hasTransport(NetworkCapabilities.TRANSPORT_ETHERNET) -> "Ethernet"
        else -> null
    }

    /** Whether the device is on Wi-Fi (or a wired network): the server is only found on the local network. */
    fun onLocalNetwork(ctx: Context): Boolean = runCatching {
        val cm = ctx.getSystemService(Context.CONNECTIVITY_SERVICE) as? ConnectivityManager ?: return true
        @Suppress("DEPRECATION")
        cm.allNetworks.any { n ->
            val caps = cm.getNetworkCapabilities(n)
            caps != null && (caps.hasTransport(NetworkCapabilities.TRANSPORT_WIFI) ||
                caps.hasTransport(NetworkCapabilities.TRANSPORT_ETHERNET))
        }
    }.getOrDefault(true)
}
