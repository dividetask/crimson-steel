package com.dividetask.crimsonsteel.net

import android.content.Context
import android.net.ConnectivityManager
import android.net.MacAddress
import android.net.Network
import android.net.NetworkCapabilities
import android.net.NetworkRequest
import android.net.wifi.WifiNetworkSpecifier
import android.os.Build
import android.os.Handler
import android.os.Looper
import com.dividetask.crimsonsteel.debug.DebugLog

/** What rejoins the server's hotspot. /api/hello gives it to a phone that is on that hotspot. */
data class HotspotJoin(val ssid: String, val password: String, val bssid: String?)

/**
 * Has Android put the phone back on the server's hotspot and keep it there
 * (docs/project/hotspot.md, "When a phone drops off it"). Android 10 and up.
 *
 * Android makes the connection for this app alone (WifiNetworkSpecifier) and
 * keeps it until the app lets go or closes, so the phone does not move to
 * another saved network meanwhile. Nothing uses such a network unless told
 * to: the process is bound to it, and its connections then go over the
 * hotspot instead of the phone's normal route. That route is also where a VPN
 * or firewall app sits. Android refuses the binding when such an app captures
 * this app's traffic (VpnService.Builder.allowBypass); [join] then fails.
 *
 * Everything here runs on the main thread. The password and the access
 * point's address are never logged: logs are sent to the server and kept.
 */
object HotspotHold {
    private const val TAG = "hotspot"

    /** Android scans, may ask the player, and connects. Longer than this counts as a no. */
    private const val TIMEOUT_MS = 45_000

    const val NOT_JOINED = "Android did not join it: it is out of range, switched off, or the request was not allowed."
    const val BLOCKED = "A VPN or firewall app on this phone (for example NetGuard) keeps Crimson Steel off the " +
        "hotspot. Leave Crimson Steel out of it, or join the hotspot in Wi-Fi settings."

    // Off: Android never matched the hotspot (Android 10 and 16, 2026-12-09/10), so every
    // request only showed its "No devices found" dialog. docs/project/hotspot.md → The hold.
    val supported: Boolean get() = false && Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q

    /** The hotspot's name while the phone is held on it. */
    @Volatile var held: String? = null
        private set

    /** Why the last [join] failed, for the screen. Null once one worked. */
    @Volatile var failure: String? = null
        private set

    /** A held hotspot ended: it was stopped, or went out of range. */
    var onLost: (() -> Unit)? = null

    private var callback: ConnectivityManager.NetworkCallback? = null
    private var pending: ((Boolean) -> Unit)? = null

    private fun answer(ok: Boolean) {
        val done = pending
        pending = null
        done?.invoke(ok)
    }

    /** [done] is called once: true when the phone is on the hotspot and this app's connections use it. */
    fun join(ctx: Context, spot: HotspotJoin, done: (Boolean) -> Unit) {
        if (!supported) return done(false)
        release(ctx)
        answer(false)   // a join still waiting is over
        pending = done
        request(ctx.applicationContext, spot)
    }

    /** Give up a [join] that has not answered yet. */
    fun cancel(ctx: Context) {
        if (pending == null) return
        DebugLog.i(TAG, "joining the hotspot was cancelled")
        release(ctx)
        failure = null
        answer(false)
    }

    /** Let go: [LanRoute] decides for each of this app's connections again, and Android returns the phone to its own Wi-Fi. */
    fun release(ctx: Context) {
        val cb = callback ?: return
        callback = null
        held = null
        val cm = ctx.applicationContext.getSystemService(Context.CONNECTIVITY_SERVICE) as? ConnectivityManager ?: return
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) runCatching { cm.bindProcessToNetwork(null) }
        runCatching { cm.unregisterNetworkCallback(cb) }
    }

    @android.annotation.TargetApi(Build.VERSION_CODES.Q)
    private fun request(app: Context, spot: HotspotJoin) {
        val cm = app.getSystemService(Context.CONNECTIVITY_SERVICE) as? ConnectivityManager
        if (cm == null) {
            failure = NOT_JOINED
            return answer(false)
        }
        val cb = object : ConnectivityManager.NetworkCallback() {
            override fun onAvailable(network: Network) {
                if (callback !== this) return
                if (cm.bindProcessToNetwork(network)) {
                    held = spot.ssid
                    failure = null
                    DebugLog.i(TAG, "on the hotspot \"${spot.ssid}\": this app's connections now go over it")
                    answer(true)
                } else {
                    val vpn = LocalNetwork.vpnActive(app)
                    DebugLog.i(TAG, "Android refused to send this app's connections over the hotspot (VPN ${if (vpn) "on" else "off"})")
                    release(app)
                    failure = if (vpn) BLOCKED else NOT_JOINED
                    answer(false)
                }
            }

            override fun onUnavailable() {
                if (callback !== this) return
                DebugLog.i(TAG, "Android did not join \"${spot.ssid}\"")
                release(app)
                failure = NOT_JOINED
                answer(false)
            }

            override fun onLost(network: Network) {
                if (callback !== this) return
                val wasHeld = held != null
                DebugLog.i(TAG, "the connection to the hotspot \"${spot.ssid}\" ended")
                release(app)
                if (wasHeld) {
                    onLost?.invoke()
                } else {
                    failure = NOT_JOINED
                    answer(false)
                }
            }
        }
        try {
            val specifier = WifiNetworkSpecifier.Builder().setSsid(spot.ssid).setWpa2Passphrase(spot.password)
            // Naming the access point as well lets Android skip its question once the player has allowed it.
            spot.bssid?.let { runCatching { MacAddress.fromString(it) }.getOrNull() }?.let { specifier.setBssid(it) }
            val request = NetworkRequest.Builder()
                .addTransportType(NetworkCapabilities.TRANSPORT_WIFI)
                .removeCapability(NetworkCapabilities.NET_CAPABILITY_INTERNET)
                .setNetworkSpecifier(specifier.build())
                .build()
            callback = cb
            DebugLog.i(TAG, "asking Android to join the hotspot \"${spot.ssid}\"")
            cm.requestNetwork(request, cb, Handler(Looper.getMainLooper()), TIMEOUT_MS)
        } catch (e: Exception) {
            callback = null
            DebugLog.e(TAG, "could not ask Android for the hotspot", e)
            failure = NOT_JOINED
            answer(false)
        }
    }
}
