package com.dividetask.crimsonsteel.net

import android.app.Activity
import android.app.PendingIntent
import android.content.Intent
import android.content.pm.PackageInstaller
import android.os.Build
import android.os.Handler
import android.os.Looper
import com.dividetask.crimsonsteel.debug.DebugLog
import java.io.File
import java.util.concurrent.Executors

/**
 * Settings → App updates (docs/project/app_updates.md): the server offers the
 * newest app build in its checkout; when it differs from this app, the player
 * can download it from the server and install it. Android shows its own
 * confirmation; the app never updates by itself.
 */
object AppUpdater {
    const val ACTION_STATUS = "com.dividetask.crimsonsteel.INSTALL_STATUS"
    private const val TAG = "update"
    private val io = Executors.newSingleThreadExecutor()
    private val main = Handler(Looper.getMainLooper())

    /** Past this, an install that has not closed the app has gone wrong: Update is offered again. */
    private const val INSTALL_WINDOW_MS = 3 * 60_000L
    private val guard = InstallGuard(INSTALL_WINDOW_MS) { android.os.SystemClock.elapsedRealtime() }

    /** The version Android is installing right now, or null. Kept here, not in an Activity: it outlives a rotation. */
    fun installing(): String? = guard.current()

    /** Shown while Android installs: the app closing is the update, not a crash. */
    fun installingText(version: String) = "Android is installing $version. The app closes when it is done: open it again."

    fun parse(v: String?) = AppVersions.parse(v)
    fun compare(a: Pair<Int, Int>, b: Pair<Int, Int>) = AppVersions.compare(a, b)
    fun needsUpdate(server: com.dividetask.crimsonsteel.data.AppRelease?) = AppVersions.needsUpdate(server)
    fun needsUpdate(server: com.dividetask.crimsonsteel.data.AppRelease?, mine: String) = AppVersions.needsUpdate(server, mine)

    /** The build the server offers, or null when it has none. */
    fun latest(done: (Result<com.dividetask.crimsonsteel.data.AppRelease?>) -> Unit) = Session.withApiPublic({ api ->
        api.get("/api/app/latest").let {
            if (it.isNull("version")) null
            else com.dividetask.crimsonsteel.data.AppRelease(it.optString("version"),
                if (it.isNull("commit")) null else it.optString("commit"),
                if (it.isNull("build")) null else it.optString("build"))
        }
    }, done)

    /** Update to [version]: asks Android to allow installs from this app first, if needed. */
    fun start(activity: Activity, version: String, progress: (String) -> Unit) {
        guard.current()?.let {
            DebugLog.i(TAG, "already installing $it: not starting another")
            return progress(installingText(it))
        }
        if (Build.VERSION.SDK_INT >= 26 && !activity.packageManager.canRequestPackageInstalls()) {
            progress("Allow Crimson Steel to install apps, then tap Update again.")
            activity.startActivity(Intent(android.provider.Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES,
                android.net.Uri.parse("package:${activity.packageName}")))
            return
        }
        DebugLog.i(TAG, "updating to $version")
        install(activity, version, progress)
    }

    /** Download the server's APK and hand it to Android's installer. */
    fun install(activity: Activity, version: String, report: (String) -> Unit) {
        val progress: (String) -> Unit = { msg -> DebugLog.i(TAG, msg); report(msg) }
        val api = Session.api ?: return progress("Not connected to the server.")
        guard.begin(version)
        progress("Downloading $version…")
        io.execute {
            val r = runCatching {
                val file = File(File(activity.cacheDir, "updates").apply { mkdirs() }, "crimson-steel-$version.apk")
                api.download("/api/app/apk", file)
                DebugLog.i(TAG, "downloaded $version (${file.length()} bytes)")
                val pi = activity.packageManager.packageInstaller
                // A session left waiting on the player would install the same build a second time.
                pi.mySessions.forEach { old -> runCatching { pi.abandonSession(old.sessionId) } }
                val params = PackageInstaller.SessionParams(PackageInstaller.SessionParams.MODE_FULL_INSTALL)
                val id = pi.createSession(params)
                guard.carriedBy(id)
                pi.openSession(id).use { session ->
                    file.inputStream().use { input ->
                        session.openWrite("crimson-steel.apk", 0, file.length()).use { out ->
                            input.copyTo(out)
                            session.fsync(out)
                        }
                    }
                    val intent = Intent(activity, activity.javaClass).setAction(ACTION_STATUS)
                    val flags = PendingIntent.FLAG_UPDATE_CURRENT or
                        (if (Build.VERSION.SDK_INT >= 31) PendingIntent.FLAG_MUTABLE else 0)
                    session.commit(PendingIntent.getActivity(activity, 0, intent, flags).intentSender)
                    DebugLog.i(TAG, "install session $id committed; answer goes to ${activity.javaClass.simpleName}")
                }
            }
            main.post {
                r.onSuccess { progress(installingText(version)) }
                 .onFailure { guard.end(); DebugLog.e(TAG, "update failed", it); progress("Could not update: ${it.message}") }
            }
        }
    }

    /**
     * The installer's answer, delivered to the activity that started it: shows
     * Android's confirmation when asked to. Returns a message for the player,
     * or null.
     */
    fun handleStatus(activity: Activity, intent: Intent): String? {
        if (intent.action != ACTION_STATUS) return null
        val status = intent.getIntExtra(PackageInstaller.EXTRA_STATUS, PackageInstaller.STATUS_FAILURE)
        val session = intent.getIntExtra(PackageInstaller.EXTRA_SESSION_ID, -1)
        DebugLog.i(TAG, "installer answered in ${activity.javaClass.simpleName}: session $session status $status " +
            (intent.getStringExtra(PackageInstaller.EXTRA_STATUS_MESSAGE) ?: ""))
        return when (status) {
            PackageInstaller.STATUS_PENDING_USER_ACTION -> {
                @Suppress("DEPRECATION")
                val confirm = intent.getParcelableExtra<Intent>(Intent.EXTRA_INTENT)
                if (confirm == null) DebugLog.i(TAG, "installer asked for confirmation but sent no screen")
                confirm?.let { c ->
                    runCatching { activity.startActivity(c.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)) }
                        .onSuccess { DebugLog.i(TAG, "showing Android's install confirmation") }
                        .onFailure { DebugLog.e(TAG, "could not show Android's install confirmation", it) }
                }
                null
            }
            PackageInstaller.STATUS_SUCCESS -> { guard.end(); "Updated." }
            else -> {
                val msg = intent.getStringExtra(PackageInstaller.EXTRA_STATUS_MESSAGE) ?: "status $status"
                DebugLog.i(TAG, "install did not finish: $msg")
                // A session abandoned for the install now running answers too: that is not this install failing.
                val stale = guard.current() != null && !guard.end(session)
                when {
                    stale -> null
                    // The timestamp versionCode of an APK built earlier than this one: Android refuses it.
                    msg.contains("DOWNGRADE") -> "Not installed: Android refuses a build older than this one. Uninstall the app, then install it from the server's address in the browser."
                    // Built on a machine without the repo's keystore (docs/project/app_updates.md → Signing).
                    msg.contains("signatures do not match") || msg.contains("UPDATE_INCOMPATIBLE") ->
                        "Not installed: the server's build is signed with another key. Uninstall the app, then install it from the server's address in the browser."
                    else -> "Not installed: $msg"
                }
            }
        }
    }
}
